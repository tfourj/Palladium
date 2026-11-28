import Foundation
import Photos
import UIKit
import UserNotifications

/// What a background shortcut download ended with.
enum BackgroundShortcutOutcome {
    case saved(fileName: String)
    /// The reason is the downloader's error line, when it printed one.
    case failed(reason: String?)
}

/// Runs a shortcut download without the app UI, for Shortcuts actions that do not open Palladium.
///
/// This is an experiment to learn which background modes iOS grants when Shortcuts launches Palladium in the
/// background. It reads the saved download settings directly, since `ContentView` is never created without a
/// scene, and logs each step to `Logs/background-shortcut.log` in the app's documents folder.
@MainActor
final class BackgroundShortcutDownloader {
    static let shared = BackgroundShortcutDownloader()

    private static let progressPattern = #/\[download\]\s+(\d+(?:\.\d+)?)%/#
    /// How often the log records the app state, so a gap shows when iOS suspended the app.
    private static let heartbeatInterval: Duration = .seconds(10)

    private(set) var isRunning = false
    /// Set by the app UI while it runs a download or package task, which shares the Python runtime and temp folder.
    var isAppBusy = false
    private let logWriter = BackgroundShortcutLogWriter()
    private var cancelMarker: URL?
    private var onProgress: (Double) -> Void = { _ in }

    private init() {}

    /// Whether a download can start now.
    var canStart: Bool {
        !isRunning && !isAppBusy
    }

    /// Runs a download and saves the result, reporting the download fraction to `onProgress`.
    func run(
        _ request: PendingShortcutDownloadRequest,
        onProgress: @escaping (Double) -> Void
    ) async -> BackgroundShortcutOutcome {
        isRunning = true
        self.onProgress = onProgress
        let startedAt = ContinuousClock.now
        logWriter.startSession()
        log("[shortcut] background download requested preset=\(request.preset.rawValue) "
            + "destination=\(request.destination.rawValue)\n")
        logAppState(label: "start")
        let heartbeat = startHeartbeat()
        defer {
            heartbeat.cancel()
            self.onProgress = { _ in }
            isRunning = false
        }

        let runOutputURL: URL
        do {
            runOutputURL = try Self.makeRunDirectory()
        } catch {
            log("[shortcut] failed to create run output folder: \(error.localizedDescription)\n")
            notifyFailure(url: request.url)
            return .failed(reason: error.localizedDescription)
        }

        let settings = BackgroundShortcutSettings.load(preset: request.preset.downloadPreset)
        let historyEnabled = ContentView.loadLinkHistoryEnabled()
        if historyEnabled, ContentView.loadSaveIncompleteDownloadsToHistory() {
            addHistoryEntry(url: request.url, presetRawValue: settings.preset, outcome: nil)
        }
        let mode = ContentView.loadBackgroundDownloadsEnabled() ? ContentView.loadBackgroundDownloadMode() : nil
        log("[shortcut] keep-alive mode setting: \(mode?.rawValue ?? "off")\n")

        let logPipe = Pipe()
        let readHandle = logPipe.fileHandleForReading
        let writeFD = logPipe.fileHandleForWriting.fileDescriptor
        let cancelMarker = runOutputURL.deletingLastPathComponent()
            .appendingPathComponent(".palladium-cancel-\(UUID().uuidString)")
        self.cancelMarker = cancelMarker
        setenv("PALLADIUM_CANCEL_FILE", cancelMarker.path, 1)
        FFmpegBridgeControl.setLiveLogFD(writeFD)
        readHandle.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let text = String(data: data, encoding: .utf8) else { return }
            Task { @MainActor in
                self?.handleLiveLog(text)
            }
        }

        BackgroundDownloadTask.shared.begin(
            subtitle: request.url,
            mode: mode,
            log: { [weak self] in self?.log($0) },
            onStop: { [weak self] in
                self?.log("[shortcut] stop requested from system progress UI\n")
                self?.cancel()
            }
        )
        logKeepAliveState(label: "after begin")

        let outcome = await PythonFlowRunner.executeDownloadFlow(
            url: request.url,
            preset: settings.preset,
            presetArgsJSON: settings.presetArgsJSON,
            extraArgs: settings.extraArgs,
            postProcessingJSON: settings.postProcessingJSON,
            downloadPlaylist: settings.downloadPlaylist,
            downloadSubtitles: settings.downloadSubtitles,
            embedThumbnail: settings.embedThumbnail,
            autoRetryFailedDownloads: settings.autoRetryFailedDownloads,
            subtitleLanguagePattern: settings.subtitleLanguagePattern,
            cookieFilePath: settings.cookieFilePath,
            runOutputDir: runOutputURL.path,
            packageSourceJSON: settings.packageSourceJSON,
            liveLogFD: writeFD,
            filenameExportPreset: settings.filenameExportPreset,
            customFilenameTemplate: settings.customFilenameTemplate,
            removeSponsorSegments: settings.removeSponsorSegments,
            embedSubtitles: settings.embedSubtitles
        )

        FFmpegBridgeControl.setLiveLogFD(nil)
        unsetenv("PALLADIUM_CANCEL_FILE")
        try? FileManager.default.removeItem(at: cancelMarker)
        self.cancelMarker = nil
        readHandle.readabilityHandler = nil
        try? logPipe.fileHandleForWriting.close()
        try? readHandle.close()

        let elapsed = ContinuousClock.now - startedAt
        log("[shortcut] download finished result=\(outcome.resultKind ?? "unknown") "
            + "files=\(outcome.downloadedPaths.count) elapsed=\(elapsed)\n")
        logAppState(label: "finish")
        logKeepAliveState(label: "finish")

        let downloadedURLs = outcome.downloadedPaths.map { URL(fileURLWithPath: $0) }
        let succeeded = !downloadedURLs.isEmpty && (outcome.resultKind == "success" || outcome.resultKind == "partial")
        let result: BackgroundShortcutOutcome
        if succeeded {
            if historyEnabled {
                addHistoryEntry(url: request.url, presetRawValue: settings.preset, outcome: outcome)
            }
            result = await save(downloadedURLs, primaryPath: outcome.primaryDownloadedPath, to: request.destination)
            if case .saved = result {
                removeRunFolderIfNeeded(runOutputURL)
            }
        } else {
            log("[shortcut] \(outcome.summaryText)\n")
            notifyFailure(url: request.url)
            result = .failed(reason: Self.errorLine(in: outcome.outputText))
        }

        BackgroundDownloadTask.shared.end(success: succeeded, nextDownloadExpected: false)
        log("[shortcut] background download done\n")
        return result
    }

    /// Stops the running download, for example when the shortcut is stopped.
    func cancel() {
        guard isRunning else { return }
        log("[shortcut] cancel requested\n")
        if let cancelMarker {
            try? "cancel".write(to: cancelMarker, atomically: true, encoding: .utf8)
        }
        FFmpegBridgeControl.requestCancellation()
        PythonFlowRunner.interruptActiveFlow()
    }

    private func handleLiveLog(_ text: String) {
        log(text)
        guard let match = text.matches(of: Self.progressPattern).last,
              let percent = Double(match.output.1) else { return }
        BackgroundDownloadTask.shared.update(fraction: percent / 100, subtitle: nil)
        onProgress(percent / 100)
    }

    private func startHeartbeat() -> Task<Void, Never> {
        Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.heartbeatInterval)
                guard !Task.isCancelled else { return }
                self?.logAppState(label: "heartbeat")
            }
        }
    }

    /// The last yt-dlp error line, without its prefix.
    private static func errorLine(in output: String) -> String? {
        guard let line = output.split(whereSeparator: \.isNewline).last(where: { $0.hasPrefix("ERROR:") }) else {
            return nil
        }
        return line.dropFirst("ERROR:".count).trimmingCharacters(in: .whitespaces)
    }

    // MARK: History

    /// Adds the link to history like a download from the app, titled from `outcome` when the download finished.
    private func addHistoryEntry(url: String, presetRawValue: String, outcome: PythonFlowOutcome?) {
        let trimmedURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty else { return }
        let title = outcome.flatMap {
            LinkHistory.title(
                playlistTitle: $0.playlistProgress?.title,
                downloadedPaths: $0.downloadedPaths,
                primaryDownloadedPath: $0.primaryDownloadedPath,
                outputText: $0.outputText
            )
        }
        let entry = LinkHistoryEntry(
            id: UUID(),
            url: trimmedURL,
            presetRawValue: presetRawValue,
            title: title,
            timestamp: Date()
        )
        let limit = ContentView.loadLinkHistoryLimit()
        let entries = LinkHistory.inserting(entry, into: ContentView.loadLinkHistoryEntries(limit: limit), limit: limit)
        ContentView.saveLinkHistoryEntries(entries)
        NotificationCenter.default.post(name: .linkHistoryDidChange, object: nil)
        log("[shortcut] added link history entry title=\(title ?? "none")\n")
    }

    // MARK: Saving

    private func save(
        _ urls: [URL],
        primaryPath: String?,
        to destination: ShortcutSaveDestination
    ) async -> BackgroundShortcutOutcome {
        let primaryURL = primaryPath.map { URL(fileURLWithPath: $0) } ?? urls[0]
        if destination == .photos {
            if await saveToPhotos(urls) {
                notifySuccess(fileURL: primaryURL)
                return .saved(fileName: primaryURL.lastPathComponent)
            }
            log("[shortcut] saving to Photos failed; saving to the app folder instead\n")
        }
        if saveToApplicationFolder(urls) {
            notifySuccess(fileURL: primaryURL)
            return .saved(fileName: primaryURL.lastPathComponent)
        }
        notifyFailure(url: primaryURL.lastPathComponent)
        return .failed(reason: nil)
    }

    /// Saves files Photos accepts as is. Photos access cannot be requested without UI, so it must be granted.
    private func saveToPhotos(_ urls: [URL]) async -> Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        guard status == .authorized || status == .limited else {
            log("[shortcut] Photos access not granted (status \(status.rawValue))\n")
            return false
        }
        let imageExtensions: Set<String> = ["jpg", "jpeg", "png", "gif", "heif", "heic"]
        let videos = urls.filter { UIVideoAtPathIsCompatibleWithSavedPhotosAlbum($0.path) }
        let images = urls.filter { imageExtensions.contains($0.pathExtension.lowercased()) }
        guard !videos.isEmpty || !images.isEmpty else {
            log("[shortcut] no Photos compatible files\n")
            return false
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                videos.forEach { PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: $0) }
                images.forEach { PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: $0) }
            }
            log("[shortcut] saved \(videos.count + images.count) file(s) to Photos\n")
            return true
        } catch {
            log("[shortcut] Photos save failed: \(error.localizedDescription)\n")
            return false
        }
    }

    /// Copies files into the saved downloads folder, without the service and folder layout settings.
    private func saveToApplicationFolder(_ urls: [URL]) -> Bool {
        do {
            let folder = SavedDownloadLocationStore.shared.directoryURL
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for url in urls {
                try FileManager.default.copyItem(at: url, to: Self.uniqueURL(in: folder, for: url.lastPathComponent))
            }
            log("[shortcut] saved \(urls.count) file(s) to the app folder\n")
            return true
        } catch {
            log("[shortcut] app folder save failed: \(error.localizedDescription)\n")
            return false
        }
    }

    /// Removes the temporary copy once the files are saved, unless temporary downloads are kept, like the app does.
    private func removeRunFolderIfNeeded(_ runOutputURL: URL) {
        guard TemporaryDownloadRetentionPolicy.shouldRemoveSource(
            showsTemporaryDownloads: ContentView.loadShowTemporaryDownloads(),
            resultAllowsCleanup: true
        ) else {
            log("[shortcut] kept temporary download folder\n")
            return
        }
        do {
            try FileManager.default.removeItem(at: runOutputURL)
            log("[shortcut] removed temporary download folder\n")
        } catch {
            log("[shortcut] failed to remove temporary download folder: \(error.localizedDescription)\n")
        }
    }

    private static func uniqueURL(in folder: URL, for fileName: String) -> URL {
        let base = (fileName as NSString).deletingPathExtension
        let ext = (fileName as NSString).pathExtension
        var candidate = folder.appendingPathComponent(fileName)
        var index = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            let name = ext.isEmpty ? "\(base) \(index)" : "\(base) \(index).\(ext)"
            candidate = folder.appendingPathComponent(name)
            index += 1
        }
        return candidate
    }

    private static func makeRunDirectory() throws -> URL {
        let downloadsURL: URL
        if let path = ProcessInfo.processInfo.environment["PALLADIUM_DOWNLOADS"], !path.isEmpty {
            downloadsURL = URL(fileURLWithPath: path, isDirectory: true)
        } else {
            downloadsURL = URL.documentsDirectory.appendingPathComponent("Temp", isDirectory: true)
        }
        let runDirectory = downloadsURL.appendingPathComponent("run-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: runDirectory, withIntermediateDirectories: true)
        return runDirectory
    }

    // MARK: Notifications

    private func notifySuccess(fileURL: URL) {
        notify(title: String(localized: "post_download.title", bundle: .app), body: fileURL.lastPathComponent)
    }

    private func notifyFailure(url: String) {
        notify(title: String(localized: "download.status.failed", bundle: .app), body: url)
    }

    private func notify(title: String, body: String) {
        guard ContentView.loadNotificationsEnabled() else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "palladium-shortcut-\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request) { [weak self] error in
            guard let error else { return }
            Task { @MainActor in
                self?.log("[shortcut] notification failed: \(error.localizedDescription)\n")
            }
        }
    }

    // MARK: Logging

    private func log(_ text: String) {
        logWriter.append(text)
    }

    private func logAppState(label: String) {
        let state = switch UIApplication.shared.applicationState {
        case .active: "active"
        case .inactive: "inactive"
        case .background: "background"
        @unknown default: "unknown"
        }
        let remaining = UIApplication.shared.backgroundTimeRemaining
        let remainingText = remaining > 1e6 ? "unlimited" : String(format: "%.0fs", remaining)
        let scenes = UIApplication.shared.connectedScenes.count
        log("[shortcut] \(label): app state=\(state) background time=\(remainingText) scenes=\(scenes)\n")
    }

    private func logKeepAliveState(label: String) {
        log("[shortcut] \(label): system task=\(BackgroundDownloadTask.shared.isShowingSystemProgress) "
            + "silent audio=\(SilentAudioKeepAlive.shared.isActive)\n")
    }
}

/// Download settings read from the saved preferences, matching what the download tab uses by default.
private struct BackgroundShortcutSettings {
    let preset: String
    let presetArgsJSON: String
    let extraArgs: String
    let postProcessingJSON: String
    let downloadPlaylist: Bool
    let downloadSubtitles: Bool
    let embedSubtitles: Bool
    let embedThumbnail: Bool
    let removeSponsorSegments: Bool
    let autoRetryFailedDownloads: Bool
    let subtitleLanguagePattern: String
    let cookieFilePath: String?
    let packageSourceJSON: String
    let filenameExportPreset: FilenameExportPreset
    let customFilenameTemplate: String

    @MainActor
    static func load(preset: DownloadPreset) -> BackgroundShortcutSettings {
        let restoreDefaults = ContentView.loadRestoreDownloadDefaults()
        let useCookies = restoreDefaults ? ContentView.loadDefaultUseCookies() : ContentView.loadUseCookies()
        let removeSponsorSegments = restoreDefaults
            ? ContentView.loadDefaultRemoveSponsorSegments()
            : ContentView.loadRemoveSponsorSegments()
        return BackgroundShortcutSettings(
            preset: preset.pythonValue,
            presetArgsJSON: presetArgumentsJSON(),
            extraArgs: extraArguments(),
            postProcessingJSON: PostProcessingPreferences.load().configurationJSON(for: preset),
            downloadPlaylist: restoreDefaults
                ? ContentView.loadDefaultDownloadPlaylist()
                : ContentView.loadDownloadPlaylist(),
            downloadSubtitles: restoreDefaults
                ? ContentView.loadDefaultDownloadSubtitles()
                : ContentView.loadDownloadSubtitles(),
            embedSubtitles: preset.supportsEmbeddedSubtitles && ContentView.loadEmbedSubtitles(),
            embedThumbnail: restoreDefaults
                ? ContentView.loadDefaultEmbedThumbnail()
                : ContentView.loadEmbedThumbnail(),
            removeSponsorSegments: preset.supportsSponsorBlock && removeSponsorSegments,
            autoRetryFailedDownloads: ContentView.loadAutoRetryFailedDownloads(),
            subtitleLanguagePattern: subtitleLanguagePattern(),
            cookieFilePath: useCookies ? cookieFilePath() : nil,
            packageSourceJSON: packageSourceJSON(),
            filenameExportPreset: ContentView.loadFilenameExportPreset(),
            customFilenameTemplate: ContentView.loadCustomFilenameTemplate()
        )
    }

    @MainActor
    private static func presetArgumentsJSON() -> String {
        var payload = DownloadQualityPreferences.load().presetArguments()
        payload["custom"] = ContentView.loadCustomArgs()
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let json = String(data: data, encoding: .utf8) else { return "{}" }
        return json
    }

    @MainActor
    private static func extraArguments() -> String {
        ContentView.loadExtraArgs().trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @MainActor
    private static func subtitleLanguagePattern() -> String {
        let pattern = ContentView.loadSubtitleLanguagePattern()
        guard pattern == SubtitleLanguageOption.custom.subtitlePattern else { return pattern }
        let custom = ContentView.loadCustomSubtitleLanguagePattern().trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? SubtitleLanguageOption.english.subtitlePattern : custom
    }

    @MainActor
    private static func cookieFilePath() -> String? {
        let fileName = ContentView.loadSelectedCookieFileName().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !fileName.isEmpty else { return nil }
        let fileURL = URL.documentsDirectory.appendingPathComponent("Cookies", isDirectory: true)
            .appendingPathComponent(fileName)
        return FileManager.default.fileExists(atPath: fileURL.path) ? fileURL.path : nil
    }

    @MainActor
    private static func packageSourceJSON() -> String {
        let specs = ContentView.loadCustomPackageSpecsText()
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
        let additionalPackages = PackageSourceDefaults.normalizedAdditionalPackageNames(
            ContentView.loadAdditionalManagedPackageNames()
        )
        let lockedVersions = ContentView.loadLockedPackageVersions(additionalManagedPackageNames: additionalPackages)
        var payload: [String: Any] = [
            "mode": ContentView.loadPackageSourceMode().rawValue,
            "custom_specs": specs,
            "additional_packages": additionalPackages,
            "locked_versions": ContentView.normalizedLockedPackageVersions(
                lockedVersions,
                additionalManagedPackageNames: additionalPackages
            ),
            "youtube_patch_mode": ContentView.loadYouTubePatchMode().rawValue
        ]
        if let indexURL = PackageIndexMirror.selectedIndexURL() {
            payload["index_url"] = indexURL
        }
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let text = String(data: data, encoding: .utf8) else {
            return "{\"mode\":\"stable\",\"custom_specs\":[]}"
        }
        return text
    }
}

/// Appends background shortcut runs to their own log file, apart from the console's `latest.log`.
private final class BackgroundShortcutLogWriter {
    private static let maxBytes = 2 * 1024 * 1024

    private let fileURL = URL.documentsDirectory
        .appendingPathComponent("Logs", isDirectory: true)
        .appendingPathComponent("background-shortcut.log")
    private let queue = DispatchQueue(label: "com.tfourj.Palladium.background-shortcut-log")

    func startSession() {
        let header = "\n===== \(Date().formatted(.iso8601)) =====\n"
        queue.async { [fileURL] in
            let manager = FileManager.default
            try? manager.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            let size = (try? manager.attributesOfItem(atPath: fileURL.path)[.size] as? Int) ?? 0
            if size > Self.maxBytes {
                try? manager.removeItem(at: fileURL)
            }
            Self.write(header, to: fileURL)
        }
    }

    func append(_ text: String) {
        queue.async { [fileURL] in
            Self.write(text, to: fileURL)
        }
    }

    private static func write(_ text: String, to fileURL: URL) {
        let data = Data(text.utf8)
        if let handle = try? FileHandle(forWritingTo: fileURL) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: fileURL)
        }
    }
}
