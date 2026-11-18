//
//  ContentView+DownloadFlow.swift
//  Palladium
//

import SwiftUI
import Foundation
import OSLog

extension ContentView {
    var shareSheetDefaultPreset: DownloadPreset {
        shareSheetDownloadMode.preset ?? .autoVideo
    }

    var shareSheetModePickerSheet: some View {
        VStack(spacing: 20) {
            Text("download.mode.sheet.title")
                .font(.title2)
                .fontWeight(.bold)
                .padding(.top)

            Text("download.mode.sheet.subtitle")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(visibleDownloadPresets) { preset in
                            let meta = shareSheetModeMetadata(for: preset)
                            shareSheetModeButton(
                                title: meta.title,
                                subtitle: meta.subtitle,
                                icon: meta.icon,
                                color: meta.color,
                                preset: preset
                            )
                        }

                        if showShareSheetFormatButton {
                            Button(action: handleShareSheetFormatSelection) {
                                HStack {
                                    Image(systemName: "list.bullet.rectangle")
                                        .font(.title3)
                                    Text("download.formats.title")
                                        .font(.headline)
                                    Spacer()
                                    Text("download.formats.share_sheet_help")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.teal.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }

                        if showShareSheetFillURLButton {
                            Button(action: handleShareSheetFillURLSelection) {
                                HStack {
                                    Image(systemName: "link.badge.plus")
                                        .font(.title3)
                                    Text("download.share.fill_url")
                                        .font(.headline)
                                    Spacer()
                                    Text("download.share.fill_url_help")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color.indigo.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                    .padding(.horizontal)
                    .frame(
                        maxWidth: .infinity,
                        minHeight: geometry.size.height,
                        alignment: .center
                    )
                }
            }

            Button(action: {
                showShareSheetDownloadPicker = false
                shareSheetURL = ""
            }) {
                Text("common.cancel")
                    .font(.headline)
                    .foregroundStyle(.red)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(10)
            }
            .padding(.horizontal)
            .padding(.bottom)
        }
        .padding()
    }

    func shareSheetModeMetadata(
        for preset: DownloadPreset
    ) -> (title: String, subtitle: String, icon: String, color: Color) {
        switch preset {
        case .autoVideo:
            return (String(localized: "download.preset.video", bundle: .app),
                    String(localized: "download.mode.video.help", bundle: .app),
                    "wand.and.stars", .blue)
        case .mute:
            return (String(localized: "download.mode.mute.title", bundle: .app),
                    String(localized: "download.mode.mute.help", bundle: .app),
                    "speaker.slash", .orange)
        case .audio:
            return (String(localized: "download.mode.audio.title", bundle: .app),
                    String(localized: "download.mode.audio.help", bundle: .app),
                    "music.note", .green)
        case .images:
            return (String(localized: "download.preset.images", bundle: .app),
                    String(localized: "download.mode.images.help", bundle: .app),
                    "photo.on.rectangle", .purple)
        case .custom:
            return (String(localized: "common.custom", bundle: .app),
                    String(localized: "download.mode.custom.help", bundle: .app),
                    "slider.horizontal.3", .indigo)
        }
    }

    func shareSheetModeButton(
        title: String,
        subtitle: String,
        icon: String,
        color: Color,
        preset: DownloadPreset
    ) -> some View {
        Button(action: {
            handleShareSheetModeSelection(preset)
        }) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.headline)
                Spacer()
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .background(color.opacity(0.1))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(shareSheetDefaultPreset == preset ? color.opacity(0.55) : .clear, lineWidth: 1)
            )
            .cornerRadius(10)
        }
    }

    func handleShareSheetModeSelection(_ preset: DownloadPreset) {
        let sharedLink = shareSheetURL.trimmingCharacters(in: .whitespacesAndNewlines)
        showShareSheetDownloadPicker = false
        shareSheetURL = ""
        guard !sharedLink.isEmpty else { return }
        startDownloadFromSharedURL(sharedLink, preset: preset)
    }

    func handleShareSheetFormatSelection() {
        let sharedLink = shareSheetURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sharedLink.isEmpty else { return }

        pendingSharedFormatURL = sharedLink
        shareSheetURL = ""
        showShareSheetDownloadPicker = false
    }

    func handleShareSheetFillURLSelection() {
        let sharedLink = shareSheetURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sharedLink.isEmpty else { return }

        pendingSharedDownloadURL = ""
        pendingSharedDownloadPreset = nil
        pendingSharedFormatURL = ""
        shareSheetURL = ""
        selectedTab = .download
        urlText = sharedLink
        showShareSheetDownloadPicker = false
        appendConsoleText("[palladium] shared link filled without starting a download\n")
    }

    func resolvePendingSharedFormatSelection() {
        let sharedLink = pendingSharedFormatURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sharedLink.isEmpty else { return }

        pendingSharedFormatURL = ""
        selectedTab = .download
        urlText = sharedLink
        resolveFormatSelection(url: sharedLink, preset: .autoVideo)
    }

    func startDownloadFromSharedURL(_ sharedLink: String, preset: DownloadPreset) {
        selectedTab = .download
        urlText = sharedLink
        guard !isPackageRunning else {
            queuePendingSharedDownload(sharedLink, preset: preset)
            return
        }
        appendConsoleText("[palladium] starting shared-link download preset=\(preset.rawValue)\n")
        runDownloadFlow(urlOverride: sharedLink, presetOverride: preset)
    }

    func queuePendingSharedDownload(_ sharedLink: String, preset: DownloadPreset?) {
        let trimmedLink = sharedLink.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedLink.isEmpty else { return }

        pendingSharedDownloadURL = trimmedLink
        pendingSharedDownloadPreset = preset
        urlText = trimmedLink
        appendConsoleText("[palladium] shared-link download queued until package task finishes\n")
    }

    func consumePendingSharedDownloadIfNeeded() {
        guard !isPackageRunning, !isRunning else { return }

        let sharedLink = pendingSharedDownloadURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sharedLink.isEmpty else { return }

        let preset = pendingSharedDownloadPreset
        pendingSharedDownloadURL = ""
        pendingSharedDownloadPreset = nil

        selectedTab = .download
        urlText = sharedLink
        appendConsoleText("[palladium] starting queued shared-link download\n")

        if let preset {
            startDownloadFromSharedURL(sharedLink, preset: preset)
        } else {
            shareSheetURL = sharedLink
            showShareSheetDownloadPicker = true
        }
    }

    func handlePastedURL(_ pastedURL: String) {
        guard autoDownloadOnPaste else { return }
        if isRunning {
            appendConsoleText("[palladium] paste detected while download is already running\n")
            return
        }
        appendConsoleText("[palladium] auto download started from pasted url\n")
        runDownloadFlow(urlOverride: pastedURL, presetOverride: selectedPreset)
    }

    func runDownloadFlow(
        urlOverride: String? = nil,
        presetOverride: DownloadPreset? = nil,
        afterDownloadOverride: AfterDownloadBehavior? = nil,
        gallerySelectionOverride: Set<Int>? = nil,
        formatOverride: YTDLPFormat? = nil,
        queuedItemID: UUID? = nil,
        queuedConfiguration: QueuedDownloadConfiguration? = nil,
        shouldClearConsole: Bool = true
    ) {
        guard !isRunning, !isPackageRunning else { return }
        let targetURL = (urlOverride ?? urlText).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !targetURL.isEmpty else { return }
        // Starting a run clears the temporary downloads folder, which holds the background run's files.
        guard !BackgroundShortcutDownloader.shared.isRunning else {
            alertMessage = String(localized: "shortcuts.background_download.busy", bundle: .app)
            showAlert = true
            return
        }

        let effectiveDownloadPreset: DownloadPreset
        if let formatOverride {
            effectiveDownloadPreset = formatOverride.hasVideo ? .autoVideo : .audio
        } else {
            effectiveDownloadPreset = presetOverride ?? selectedPreset
        }
        if effectiveDownloadPreset == .images, gallerySelectionOverride == nil {
            resolveGallerySelection(url: targetURL)
            return
        }
        guard effectiveDownloadPreset != .images || !(gallerySelectionOverride ?? []).isEmpty else { return }

        if shouldClearConsole {
            consoleLogStore.clearAll()
        }
        downloadErrorText = nil
        completedDownloadResult = nil
        pendingPostDownloadResults = []
        advancePostDownloadAfterActionSheetDismissal = false
        advancePostDownloadAfterSharing = false
        sharedPostDownloadFolderID = nil
        sharedPostDownloadFolderURL = nil
        playlistProgress = nil

        // Gallery runs keep a fresh folder so earlier image selections are not reported again.
        let runFolderName = effectiveDownloadPreset == .images
            ? DownloadRunFolder.namePrefix + UUID().uuidString
            : DownloadRunFolder.name(for: targetURL)
        do {
            let removedCount = try clearDownloadsDirectoryContents(keeping: runFolderName)
            appendConsoleText("[palladium] cleared downloads folder entries: \(removedCount)\n")
        } catch {
            appendConsoleText("[palladium] failed to clear downloads folder: \(error.localizedDescription)\n")
        }

        let runOutputURL: URL
        do {
            runOutputURL = try makeDownloadRunDirectory(named: runFolderName)
            appendConsoleText("[palladium] run output folder: \(runOutputURL.lastPathComponent)\n")
        } catch {
            appendConsoleText("[palladium] failed to create run output folder: \(error.localizedDescription)\n")
            downloadErrorText = String(localized: "download.error.prepare_folder", bundle: .app)
            progressText = String(localized: "download.status.failed", bundle: .app)
            if let queuedItemID {
                queuedDownloadFailed(itemID: queuedItemID, errorMessage: downloadErrorText)
            }
            return
        }

        isRunning = true
        syncIdleTimerDisabled()
        statusText = "running"
        progressText = String(localized: "download.status.running", bundle: .app)
        downloadCancelRequested = false
        downloadStoppedByBackgroundTask = false
        lastDownloadProgressPercent = nil
        backgroundDownloadProgress = BackgroundDownloadProgress()
        ffmpegProgressDurationSeconds = nil
        pendingDownloadProgressLine = ""
        isInstallingPackagesDuringDownload = false
        galleryDownloadExpectedCount = effectiveDownloadPreset == .images ? gallerySelectionOverride?.count ?? 0 : 0
        galleryDownloadCompletedCount = 0
        galleryDownloadFailedCount = 0
        galleryDownloadFailedItems = []
        galleryDownloadedOutputPaths = []
        if effectiveDownloadPreset == .images {
            playlistProgress = PlaylistProgressSnapshot(
                title: effectiveDownloadPreset.title,
                expectedCount: galleryDownloadExpectedCount,
                completedCount: 0,
                failedCount: 0,
                failedItems: [],
                currentItemIndex: galleryDownloadExpectedCount > 0 ? 1 : nil,
                currentItemTitle: nil,
                resultKind: "running"
            )
        }

        let logPipe = Pipe()
        let readHandle = logPipe.fileHandleForReading
        let writeFD = logPipe.fileHandleForWriting.fileDescriptor
        let liveLogFD: Int32? = writeFD
        let queuedBatchQuality = queuedConfiguration?.batchQuality
        let isExplicitFormatSelection = formatOverride != nil || queuedBatchQuality != nil
        let overrideFormatListExportAtStart = isExplicitFormatSelection
            && DownloadQualityPreferences.load().overrideFormatListExport
        let usesQualitySettings = !isExplicitFormatSelection || overrideFormatListExportAtStart
        let presetAtStart: String
        if let formatOverride {
            let formatPreset: DownloadPreset = formatOverride.hasVideo ? .autoVideo : .audio
            presetAtStart = overrideFormatListExportAtStart
                ? formatPreset.pythonValue
                : DownloadPreset.custom.pythonValue
        } else if let queuedBatchQuality {
            let qualityPreset: DownloadPreset = queuedBatchQuality.kind == .video ? .autoVideo : .audio
            presetAtStart = overrideFormatListExportAtStart
                ? qualityPreset.pythonValue
                : DownloadPreset.custom.pythonValue
        } else {
            presetAtStart = effectiveDownloadPreset.pythonValue
        }
        let gallerySelectionRangeAtStart = gallerySelectionOverride.map(gallerySelectionRange)
        let gallerySelectionCountAtStart = gallerySelectionOverride?.count ?? 0
        let globalExtraArgs = queuedConfiguration?.extraArguments
            ?? extraArgsText.trimmingCharacters(in: .whitespacesAndNewlines)
        let websiteArgumentRule = WebsiteArgumentRules.matchingRule(
            for: targetURL,
            in: WebsiteArgumentRules.load()
        )
        if let websiteArgumentRule, effectiveDownloadPreset != .images {
            appendConsoleText("[palladium] website arguments: \(websiteArgumentRule.pattern)\n")
        }
        let baseExtraArgs = [globalExtraArgs, websiteArgumentRule?.trimmedArguments ?? ""]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        let extraArgsAtStart: String
        if let formatOverride {
            let formatArguments = formatOverride.downloadOverrideArguments(
                usesQualitySettings: overrideFormatListExportAtStart
            )
            extraArgsAtStart = baseExtraArgs.isEmpty
                ? formatArguments
                : "\(baseExtraArgs) \(formatArguments)"
        } else if let queuedBatchQuality {
            let qualityArguments = queuedBatchQuality.formatArguments(
                usesQualitySettings: overrideFormatListExportAtStart
            )
            extraArgsAtStart = baseExtraArgs.isEmpty
                ? qualityArguments
                : "\(baseExtraArgs) \(qualityArguments)"
        } else {
            extraArgsAtStart = baseExtraArgs
        }
        let presetArgsJSONAtStart = usesQualitySettings
            ? queuedConfiguration?.presetArgumentsJSON ?? buildPresetArgumentsJSON()
            : "{}"
        let postProcessing = queuedConfiguration.map { $0.postProcessing ?? PostProcessingPreferences() }
            ?? PostProcessingPreferences.load()
        let postProcessingPreset: DownloadPreset
        if let formatOverride {
            postProcessingPreset = formatOverride.hasVideo ? .autoVideo : .audio
        } else if let queuedBatchQuality {
            postProcessingPreset = queuedBatchQuality.kind == .video ? .autoVideo : .audio
        } else {
            postProcessingPreset = effectiveDownloadPreset
        }
        let postProcessingJSONAtStart = postProcessing.configurationJSON(for: postProcessingPreset)
        let removeSponsorSegmentsAtStart = postProcessingPreset.supportsSponsorBlock
            && (queuedConfiguration?.removeSponsorSegments ?? removeSponsorSegments)
        let afterDownloadBehaviorAtStart = afterDownloadOverride
            ?? queuedConfiguration?.afterDownloadBehavior
            ?? afterDownloadBehavior
        let linkHistoryEnabledAtStart = linkHistoryEnabled
        if linkHistoryEnabledAtStart, saveIncompleteDownloadsToHistory {
            addLinkHistoryEntry(
                url: targetURL,
                presetRawValue: presetAtStart
            )
        }
        let downloadPlaylistAtStart = queuedConfiguration?.downloadPlaylist ?? downloadPlaylist
        let filenameExportPresetAtStart = queuedConfiguration?.filenameExportPreset ?? filenameExportPreset
        let customFilenameTemplateAtStart = queuedConfiguration?.customFilenameTemplate ?? customFilenameTemplate
        let downloadSubtitlesAtStart = queuedConfiguration?.downloadSubtitles ?? downloadSubtitles
        let embedSubtitlesAtStart = postProcessingPreset.supportsEmbeddedSubtitles
            && (queuedConfiguration?.embedSubtitles ?? embedSubtitles)
        let embedThumbnailAtStart = queuedConfiguration?.embedThumbnail ?? embedThumbnail
        let autoRetryFailedDownloadsAtStart = queuedConfiguration?.autoRetryFailedDownloads
            ?? autoRetryFailedDownloads
        let subtitleLanguagePatternAtStart = queuedConfiguration?.subtitleLanguagePattern
            ?? resolvedSubtitleLanguagePattern
        let useCookiesAtStart = queuedConfiguration?.useCookies ?? useCookies
        let cookieFilePathAtStart: String?
        if let queuedConfiguration, useCookiesAtStart {
            cookieFilePathAtStart = resolvedCookieFilePath(
                named: queuedConfiguration.cookieFileName,
                clearsCurrentSelectionIfMissing: false
            )
        } else {
            cookieFilePathAtStart = useCookiesAtStart ? resolvedSelectedCookieFilePath() : nil
        }
        var receivedPythonLiveOutput = false
        let liveLogDecoder = StreamingUTF8Decoder()
        let cancelMarker = makeCancelMarkerURL()
        cancelMarkerURL = cancelMarker
        FFmpegBridgeControl.setLiveLogFD(liveLogFD)
        if let cancelMarker {
            setenv("PALLADIUM_CANCEL_FILE", cancelMarker.path, 1)
            try? FileManager.default.removeItem(at: cancelMarker)
        } else {
            unsetenv("PALLADIUM_CANCEL_FILE")
        }

        readHandle.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }
            processLiveLogData(data, decoder: liveLogDecoder, didReceiveLiveOutput: &receivedPythonLiveOutput)
        }

        BackgroundDownloadTask.shared.begin(
            subtitle: backgroundDownloadSubtitle,
            mode: backgroundDownloadsEnabled ? backgroundDownloadMode : nil,
            log: { appendConsoleText($0) },
            onStop: {
                downloadStoppedByBackgroundTask = true
                cancelDownloadFlow()
            }
        )
        if effectiveDownloadPreset == .images {
            appendConsoleText("[palladium] gallery-dl download started for \(gallerySelectionCountAtStart) image(s)\n")
        }

        let task = Task {
            let outcome: PythonFlowOutcome
            if effectiveDownloadPreset == .images, let gallerySelectionRangeAtStart {
                outcome = await PythonFlowRunner.executeGalleryDownloadFlow(
                    url: targetURL,
                    selectionRange: gallerySelectionRangeAtStart,
                    cookieFilePath: cookieFilePathAtStart,
                    runOutputDir: runOutputURL.path,
                    packageSourceJSON: buildPackageSourceJSON(),
                    liveLogFD: liveLogFD
                )
            } else {
                outcome = await PythonFlowRunner.executeDownloadFlow(
                    url: targetURL,
                    preset: presetAtStart,
                    presetArgsJSON: presetArgsJSONAtStart,
                    extraArgs: extraArgsAtStart,
                    postProcessingJSON: postProcessingJSONAtStart,
                    downloadPlaylist: downloadPlaylistAtStart,
                    downloadSubtitles: downloadSubtitlesAtStart,
                    embedThumbnail: embedThumbnailAtStart,
                    autoRetryFailedDownloads: autoRetryFailedDownloadsAtStart,
                    subtitleLanguagePattern: subtitleLanguagePatternAtStart,
                    cookieFilePath: cookieFilePathAtStart,
                    runOutputDir: runOutputURL.path,
                    packageSourceJSON: buildPackageSourceJSON(),
                    liveLogFD: liveLogFD,
                    filenameExportPreset: filenameExportPresetAtStart,
                    customFilenameTemplate: customFilenameTemplateAtStart,
                    removeSponsorSegments: removeSponsorSegmentsAtStart,
                    embedSubtitles: embedSubtitlesAtStart
                )
            }

            FFmpegBridgeControl.setLiveLogFD(nil)
            unsetenv("PALLADIUM_CANCEL_FILE")
            readHandle.readabilityHandler = nil
            try? logPipe.fileHandleForWriting.close()
            drainLiveLogPipe(readHandle, decoder: liveLogDecoder, didReceiveLiveOutput: &receivedPythonLiveOutput)
            try? readHandle.close()
            let trailingChunk = liveLogDecoder.finish()
            await MainActor.run {
                if !trailingChunk.isEmpty {
                    receivedPythonLiveOutput = true
                    enqueueConsoleChunk(trailingChunk, trackProgress: true)
                }
                flushConsoleChunks()
            }
            if let cancelMarkerURL {
                try? FileManager.default.removeItem(at: cancelMarkerURL)
            }
            self.cancelMarkerURL = nil
            self.currentDownloadTask = nil

            let outcomeResultKind = outcome.resultKind ?? outcome.statusText
            let keepsResultAfterBackgroundStop = downloadStoppedByBackgroundTask
                && BackgroundDownloadTask.keepsResult(
                    afterStopWithResultKind: outcomeResultKind,
                    downloadedPathCount: outcome.downloadedPaths.count
                )
            let cancelWasRequested = downloadCancelRequested && !keepsResultAfterBackgroundStop
            if keepsResultAfterBackgroundStop {
                appendConsoleText("[palladium] download finished before the background stop; keeping result\n")
            }
            let galleryExpectedCountAtFinish = galleryDownloadExpectedCount
            let galleryCompletedCountAtFinish = max(
                galleryDownloadCompletedCount,
                min(outcome.downloadedPaths.count, galleryDownloadExpectedCount)
            )
            let galleryFailedCountAtFinish = max(
                galleryDownloadFailedCount,
                max(0, galleryExpectedCountAtFinish - galleryCompletedCountAtFinish)
            )
            let galleryFailedItemsAtFinish = galleryDownloadFailedItems
            isRunning = false
            syncIdleTimerDisabled()
            downloadCancelRequested = false
            downloadStoppedByBackgroundTask = false
            lastDownloadProgressPercent = nil
            ffmpegProgressDurationSeconds = nil
            pendingDownloadProgressLine = ""
            isInstallingPackagesDuringDownload = false
            galleryDownloadExpectedCount = 0
            galleryDownloadCompletedCount = 0
            galleryDownloadFailedCount = 0
            galleryDownloadFailedItems = []
            galleryDownloadedOutputPaths = []

            if restoreDownloadDefaults {
                downloadPlaylist = defaultDownloadPlaylist
                downloadSubtitles = defaultDownloadSubtitles
                embedThumbnail = defaultEmbedThumbnail
                removeSponsorSegments = defaultRemoveSponsorSegments
                useCookies = defaultUseCookies
            }

            let finalResultKind = cancelWasRequested ? "cancelled" : outcomeResultKind
            statusText = finalResultKind
            let nextDownloadExpected = queuedItemID != nil
                && finalResultKind != "cancelled"
                && downloadQueue.isActive
                && downloadQueue.hasPendingItems
            // The system progress UI announces completion itself when its task ends.
            let systemAnnouncesCompletion = BackgroundDownloadTask.shared.isShowingSystemProgress
                && !nextDownloadExpected
            BackgroundDownloadTask.shared.end(
                success: finalResultKind == "success" || finalResultKind == "partial",
                nextDownloadExpected: nextDownloadExpected
            )
            if effectiveDownloadPreset == .images {
                playlistProgress = PlaylistProgressSnapshot(
                    title: effectiveDownloadPreset.title,
                    expectedCount: galleryExpectedCountAtFinish,
                    completedCount: galleryCompletedCountAtFinish,
                    failedCount: finalResultKind == "success" ? 0 : galleryFailedCountAtFinish,
                    failedItems: finalResultKind == "success" ? [] : galleryFailedItemsAtFinish,
                    currentItemIndex: nil,
                    currentItemTitle: nil,
                    resultKind: finalResultKind
                )
            } else {
                playlistProgress = outcome.playlistProgress ?? playlistProgress
            }
            if finalResultKind == "cancelled" {
                progressText = String(localized: "download.status.cancelled", bundle: .app)
                showDownloadActionSheet = false
                completedDownloadResult = nil
                pendingPostDownloadResults = []
                sharedPostDownloadFolderID = nil
                sharedPostDownloadFolderURL = nil
                completedDownloadAllowsSaveToApplicationFolder = true
                completedPhotosCompatibility = .checking
                reopenDownloadActionAfterAlert = false
                if let queuedItemID {
                    queuedDownloadCancelled(itemID: queuedItemID)
                }
            } else if finalResultKind == "partial" {
                progressText = String(localized: "download.status.partial", bundle: .app)
            } else {
                progressText = finalResultKind == "success"
                    ? String(localized: "download.status.complete", bundle: .app)
                    : String(localized: "download.status.failed", bundle: .app)
            }
            if finalResultKind == "error" {
                downloadErrorText = downloadErrorDetails(from: outcome)
            } else {
                downloadErrorText = nil
            }
            appendBufferedConsoleOutputIfNeeded(outcome.outputText, receivedLiveOutput: receivedPythonLiveOutput)
            appendConsoleText("\n\(outcome.summaryText)\n")
            Self.logger.info("yt-dlp flow finished with status: \(finalResultKind, privacy: .public)")

            if (finalResultKind == "success" || finalResultKind == "partial"), !outcome.downloadedPaths.isEmpty {
                let resultTitle = LinkHistory.title(
                    playlistTitle: outcome.playlistProgress?.title,
                    downloadedPaths: outcome.downloadedPaths,
                    primaryDownloadedPath: outcome.primaryDownloadedPath,
                    outputText: outcome.outputText
                )
                let result = CompletedDownloadResult(
                    items: outcome.downloadedPaths.map { URL(fileURLWithPath: $0) },
                    primaryMediaURL: outcome.primaryDownloadedPath.map { URL(fileURLWithPath: $0) },
                    folderURL: runOutputURL,
                    titleHint: resultTitle,
                    sourceURL: URL(string: targetURL)
                )
                completedDownloadAllowsSaveToApplicationFolder = true
                if linkHistoryEnabledAtStart {
                    addLinkHistoryEntry(
                        url: targetURL,
                        presetRawValue: presetAtStart,
                        playlistTitle: outcome.playlistProgress?.title,
                        downloadedPaths: outcome.downloadedPaths,
                        primaryDownloadedPath: outcome.primaryDownloadedPath,
                        outputText: outcome.outputText
                    )
                }
                if AutoPastePolicy.shouldClearLinkField(
                    linkText: urlText,
                    finishedURL: targetURL,
                    resultKind: finalResultKind
                ) {
                    urlText = ""
                }
                completedDownloadResult = result
                downloadErrorText = nil
                if let queuedItemID {
                    queuedDownloadAwaitingAction(
                        itemID: queuedItemID,
                        title: resultTitle,
                        partial: finalResultKind == "partial"
                    )
                }
                if let notificationTarget = result.notificationTargetURL, !systemAnnouncesCompletion {
                    notifyDownloadCompletionIfNeeded(fileURL: notificationTarget)
                }

                let queueActionCompletion: ((Bool) -> Void)?
                if queuedItemID == nil {
                    queueActionCompletion = nil
                } else {
                    queueActionCompletion = { succeeded in
                        handleQueuePostDownloadActionCompletion(succeeded)
                    }
                }
                if afterDownloadBehaviorAtStart == .ask {
                    let promptResults = effectiveDownloadPreset == .images
                        ? result.separatedByMediaGroup()
                        : [result]
                    beginPostDownloadPromptSequence(with: promptResults)
                } else if afterDownloadBehaviorAtStart.postDownloadAction == .saveToPhotos {
                    let groupedGalleryResults = effectiveDownloadPreset == .images
                        ? result.separatedByMediaGroup()
                        : []
                    let galleryNeedsPrompts = effectiveDownloadPreset == .images
                        && (
                            groupedGalleryResults.count > 1
                                || groupedGalleryResults.first?.mediaGroup?.supportsPhotos == false
                        )
                    if galleryNeedsPrompts {
                        beginPostDownloadPromptSequence(with: groupedGalleryResults)
                    } else {
                        completedPhotosCompatibility = await evaluatePhotosCompatibility(for: result)
                    }

                    if !galleryNeedsPrompts, completedPhotosCompatibility.isCompatible {
                        handlePostDownloadAction(
                            .saveToPhotos,
                            for: result,
                            completion: queueActionCompletion
                        )
                    } else if !galleryNeedsPrompts {
                        showDownloadActionSheet = true
                    }
                } else if let action = afterDownloadBehaviorAtStart.postDownloadAction {
                    handlePostDownloadAction(
                        action,
                        for: result,
                        completion: queueActionCompletion
                    )
                }
            } else if finalResultKind == "success" || finalResultKind == "partial" {
                downloadErrorText = String(localized: "download.error.no_files_found", bundle: .app)
                if let queuedItemID {
                    queuedDownloadFailed(itemID: queuedItemID, errorMessage: downloadErrorText)
                }
            } else if finalResultKind != "cancelled", let queuedItemID {
                if formatOverride == nil,
                   queuedConfiguration?.batchQuality != nil,
                   BatchQualitySelection.outputIndicatesUnavailableFormat(outcome.outputText) {
                    handleQueuedQualityUnavailable(itemID: queuedItemID, url: targetURL)
                } else {
                    queuedDownloadFailed(
                        itemID: queuedItemID,
                        errorMessage: downloadErrorText ?? outcome.summaryText
                    )
                }
            }
        }
        currentDownloadTask = task
    }

    func resolveFormatSelection() {
        resolveFormatSelection(url: urlText, preset: selectedPreset)
    }

    func resolveFormatSelection(
        url: String,
        preset: DownloadPreset
    ) {
        let targetURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !targetURL.isEmpty,
              !isRunning,
              !isResolvingFormats,
              pendingBatchRepickItemID == nil,
              pendingPerLinkQualityItemID == nil else { return }
        guard preset != .images else {
            runDownloadFlow(urlOverride: targetURL, presetOverride: preset)
            return
        }

        isResolvingFormats = true
        downloadErrorText = nil
        progressText = String(localized: "download.formats.loading", bundle: .app)
        let cookiePath = useCookies ? resolvedSelectedCookieFilePath() : nil
        Task {
            let resolution = await PythonFlowRunner.resolveFormats(
                url: targetURL,
                cookieFilePath: cookiePath
            )
            await MainActor.run {
                isResolvingFormats = false
                progressText = String(localized: "download.prompt.idle", bundle: .app)
                if resolution.success, !resolution.formats.isEmpty {
                    availableFormats = resolution.formats
                    formatPickerTitle = resolution.title
                    showFormatPicker = true
                } else {
                    downloadErrorText = resolution.errorMessage
                        ?? String(localized: "download.formats.empty", bundle: .app)
                    if !resolution.outputText.isEmpty {
                        appendConsoleText(resolution.outputText)
                    }
                }
            }
        }
    }

    func resolveGallerySelection(url: String) {
        guard !isResolvingGallery, !isRunning, !isPackageRunning else { return }
        isResolvingGallery = true
        isRunning = true
        syncIdleTimerDisabled()
        statusText = "running"
        progressText = String(localized: "gallery.status.resolving", bundle: .app)
        downloadCancelRequested = false
        appendConsoleText("[palladium] resolving items with gallery-dl\n")
        let cookieFilePath = useCookies ? resolvedSelectedCookieFilePath() : nil
        let task = Task {
            let resolution = await PythonFlowRunner.resolveGallery(
                url: url,
                cookieFilePath: cookieFilePath,
                packageSourceJSON: buildPackageSourceJSON(),
                liveLogFD: nil
            )
            await MainActor.run {
                isResolvingGallery = false
                isRunning = false
                syncIdleTimerDisabled()
                currentDownloadTask = nil
                let cancelWasRequested = downloadCancelRequested
                downloadCancelRequested = false
                if !resolution.outputText.isEmpty {
                    appendConsoleText(resolution.outputText.hasSuffix("\n") ? resolution.outputText : resolution.outputText + "\n")
                }
                if cancelWasRequested {
                    statusText = "cancelled"
                    progressText = String(localized: "download.status.cancelled", bundle: .app)
                } else if resolution.success {
                    galleryItems = resolution.items
                    selectedGalleryItemIndices = []
                    showGalleryPicker = true
                    statusText = "idle"
                    progressText = String(localized: "download.prompt.idle", bundle: .app)
                } else {
                    downloadErrorText = galleryResolutionErrorText(for: resolution)
                    statusText = "error"
                    progressText = String(localized: "download.status.failed", bundle: .app)
                }
            }
        }
        currentDownloadTask = task
    }

    func galleryResolutionErrorText(for resolution: GalleryResolution) -> String {
        if let errorMessage = resolution.errorMessage, !errorMessage.isEmpty {
            return errorMessage
        }
        let errorLine = resolution.outputText
            .split(whereSeparator: \.isNewline)
            .reversed()
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { $0.localizedCaseInsensitiveContains("[error]") }
        return errorLine ?? String(localized: "gallery.error.no_items_found", bundle: .app)
    }

    func gallerySelectionRange(_ indices: Set<Int>) -> String {
        indices.sorted().map(String.init).joined(separator: ",")
    }

    func consumePendingShortcutDownloadRequestIfNeeded() {
        ShortcutDownloadRequestStore.clearStaleRequest()

        guard let request = ShortcutDownloadRequestStore.consumePendingRequest() else {
            return
        }
        guard lastConsumedShortcutRequestID != request.id else {
            return
        }

        lastConsumedShortcutRequestID = request.id
        runShortcutDownload(request)
    }

    func runShortcutDownload(_ request: PendingShortcutDownloadRequest) {
        let trimmedURL = request.url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedURL.isEmpty else {
            appendConsoleText("[palladium] shortcut request ignored because url was empty\n")
            return
        }

        let preset = request.preset.downloadPreset
        let destinationBehavior: AfterDownloadBehavior = switch request.destination {
        case .appFolder:
            .saveToApplicationFolder
        case .photos:
            .saveToPhotos
        }

        selectedTab = .download
        urlText = trimmedURL
        selectedPreset = preset

        if isRunning || isPackageRunning {
            appendConsoleText("[palladium] shortcut request received while another operation is running\n")
            alertMessage = String(localized: "shortcuts.error.busy", bundle: .app)
            showAlert = true
            showTemporaryToast(String(localized: "shortcuts.toast.received", bundle: .app))
            return
        }

        appendConsoleText(
            "[palladium] running shortcut download preset=\(preset.rawValue) destination=\(request.destination.rawValue)\n"
        )
        runDownloadFlow(
            urlOverride: trimmedURL,
            presetOverride: preset,
            afterDownloadOverride: destinationBehavior
        )
    }

    func handleIncomingURL(_ incomingURL: URL) {
        guard incomingURL.scheme?.lowercased() == "palladium" else {
            return
        }

        switch incomingURL.host?.lowercased() {
        case "download":
            handleIncomingDownloadURL(incomingURL)
        default:
            return
        }
    }

    func handleIncomingDownloadURL(_ incomingURL: URL) {
        guard incomingURL.scheme?.lowercased() == "palladium",
              incomingURL.host?.lowercased() == "download" else {
            return
        }

        guard let components = URLComponents(url: incomingURL, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems,
              let linkItem = queryItems.first(where: { $0.name == "url" }),
              let sharedLink = linkItem.value,
              !sharedLink.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            appendConsoleText("[palladium] url scheme received but missing url query param\n")
            return
        }

        appendConsoleText("[palladium] app opened via url scheme. link: \(sharedLink)\n")
        routeExternalLink(sharedLink, mode: shareSheetDownloadMode)
    }

    func routeExternalLink(_ sharedLink: String, mode: ShareSheetDownloadMode) {
        selectedTab = .download
        urlText = sharedLink

        if isRunning {
            appendConsoleText("[palladium] download already running, queued link in input field only\n")
            return
        }

        if isPackageRunning {
            let presetToUse = mode == .ask ? nil : mode.preset ?? .autoVideo
            queuePendingSharedDownload(sharedLink, preset: presetToUse)
            if mode == .ask {
                shareSheetURL = sharedLink
                showShareSheetDownloadPicker = true
            }
            return
        }

        if mode == .ask {
            shareSheetURL = sharedLink
            showShareSheetDownloadPicker = true
            return
        }

        let presetToUse = mode.preset ?? .autoVideo
        startDownloadFromSharedURL(sharedLink, preset: presetToUse)
    }

    func cancelDownloadFlow() {
        guard isRunning else { return }
        if downloadQueue.currentItem != nil {
            downloadQueue.pause()
            persistDownloadQueue()
        }
        downloadCancelRequested = true
        requestActiveOperationCancellation()
        currentDownloadTask?.cancel()
        pendingDownloadProgressLine = ""
        ffmpegProgressDurationSeconds = nil
        isInstallingPackagesDuringDownload = false
        progressText = String(localized: "download.status.cancelling", bundle: .app)
    }

    var backgroundDownloadFraction: Double {
        let itemFraction = backgroundDownloadProgress.fraction
        guard let playlistProgress,
              let expectedCount = playlistProgress.expectedCount,
              expectedCount > 1 else {
            return itemFraction
        }
        let finishedCount = playlistProgress.completedCount + playlistProgress.failedCount
        return min((Double(finishedCount) + itemFraction) / Double(expectedCount), 1)
    }

    /// Shows the live progress line when verbose progress is on, otherwise the completion percentage.
    var backgroundDownloadSubtitle: String {
        if detailedProgressEnabled {
            return progressText
        }
        let percentText = backgroundDownloadFraction.formatted(.percent.precision(.fractionLength(0)))
        let itemText = backgroundDownloadProgress.isProcessing
            ? "\(String(localized: "download.status.processing", bundle: .app)) \(percentText)"
            : percentText
        guard let playlistProgress,
              let expectedCount = playlistProgress.expectedCount,
              expectedCount > 1,
              let currentItemIndex = playlistProgress.currentItemIndex else {
            return itemText
        }
        let playlistItemText = String(
            format: String(localized: "download.background.playlist_item", bundle: .app),
            currentItemIndex,
            expectedCount
        )
        return "\(playlistItemText) · \(itemText)"
    }

    func syncBackgroundDownloadProgress() {
        guard isRunning else { return }
        BackgroundDownloadTask.shared.update(
            fraction: backgroundDownloadFraction,
            subtitle: backgroundDownloadSubtitle
        )
    }

    func updateProgress(from chunk: String) {
        let normalized = chunk
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let combined = pendingDownloadProgressLine + normalized
        guard !combined.isEmpty else { return }

        var lines = combined.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        if combined.hasSuffix("\n") {
            pendingDownloadProgressLine = ""
        } else {
            pendingDownloadProgressLine = lines.popLast() ?? ""
        }

        for line in lines {
            updateProgressLine(line)
        }
        // SwiftUI skips view updates in the background, so progress is reported here instead of from onChange.
        syncBackgroundDownloadProgress()
    }

    func updateProgressLine(_ line: String) {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard !downloadCancelRequested else { return }
        backgroundDownloadProgress.handleLine(trimmed)

        if handlePlaylistProgressMarkerLine(trimmed) {
            return
        }

        if handleGalleryProgressMarkerLine(trimmed) {
            return
        }

        if handlePackageInstallProgressLine(trimmed) {
            return
        }

        if trimmed.hasPrefix("[palladium][ffmpeg-progress] duration=") {
            ffmpegProgressDurationSeconds = parseFFmpegDuration(from: trimmed)
        } else if trimmed.hasPrefix("[palladium][ffmpeg-progress] time=") {
            if let update = parseFFmpegProgressUpdate(from: trimmed) {
                if let progressPercent = update.percent {
                    lastDownloadProgressPercent = progressPercent
                    backgroundDownloadProgress.updateProcessing(percent: progressPercent)
                    let clampedPercent = min(max(progressPercent, 0), 100)
                    let baseProcessingText = String(localized: "download.status.processing", bundle: .app)
                    let percentText = String(format: "%.1f%%", locale: .current, clampedPercent)
                    if let speedText = update.speedText {
                        progressText = "\(baseProcessingText) \(percentText) (\(speedText))"
                    } else {
                        progressText = "\(baseProcessingText) \(percentText)"
                    }
                } else {
                    progressText = String(localized: "download.status.processing", bundle: .app)
                }
            }
        } else if trimmed.hasPrefix("[download] Destination:") {
            // A new stream or side file starts at 0%, so the previous stream's percent no longer applies.
            lastDownloadProgressPercent = nil
            progressText = trimmed
        } else if detailedProgressEnabled, shouldShowDetailedProgressLine(trimmed) {
            progressText = trimmed
        } else if trimmed.contains("[download]") {
            guard shouldAcceptDownloadProgressLine(trimmed) else { return }
            progressText = trimmed
        } else if trimmed.contains("[Merger]") {
            progressText = trimmed
        } else if trimmed.contains("[VideoRemuxer]") {
            if trimmed.localizedCaseInsensitiveContains("already is in target format") {
                progressText = String(localized: "download.status.merge_finished", bundle: .app)
            } else {
                progressText = trimmed
            }
        } else if trimmed.contains("[palladium] downloaded files detected:")
            || trimmed.contains("[palladium] primary downloaded file:") {
            progressText = String(localized: "download.status.complete", bundle: .app)
        } else if trimmed.contains("[palladium] downloaded file:") {
            progressText = String(localized: "download.status.complete", bundle: .app)
        } else if trimmed.hasPrefix("[ExtractAudio]") {
            progressText = trimmed
        } else if trimmed.hasPrefix("[palladium] running yt-dlp") {
            isInstallingPackagesDuringDownload = false
            progressText = String(localized: "download.status.running", bundle: .app)
            lastDownloadProgressPercent = nil
        }
    }

    private func handleGalleryProgressMarkerLine(_ line: String) -> Bool {
        let prefix = "[palladium][gallery-progress] "
        guard line.hasPrefix(prefix) else { return false }
        let payload = String(line.dropFirst(prefix.count))
        guard let data = payload.data(using: .utf8),
              let marker = try? JSONDecoder().decode(GalleryProgressMarker.self, from: data) else {
            return true
        }

        if marker.expectedCount > 0 {
            galleryDownloadExpectedCount = marker.expectedCount
        }
        switch marker.event {
        case "started":
            updateGalleryProgressSnapshot(
                currentItemIndex: marker.index,
                currentItemTitle: marker.title
            )
        case "completed":
            recordGalleryDownloadCompletion(
                identifier: marker.path.isEmpty ? "completed:\(marker.index)" : marker.path,
                completedTitle: marker.title
            )
        case "failed":
            galleryDownloadFailedCount += 1
            if !marker.title.isEmpty {
                galleryDownloadFailedItems.append(marker.title)
            }
            updateGalleryProgressSnapshot(currentItemIndex: nil, currentItemTitle: nil)
        default:
            break
        }
        return true
    }

    private func recordGalleryDownloadCompletion(identifier: String, completedTitle: String) {
        guard galleryDownloadedOutputPaths.insert(identifier).inserted else { return }

        galleryDownloadCompletedCount += 1
        updateGalleryProgressSnapshot(currentItemIndex: nil, currentItemTitle: completedTitle)
    }

    private func updateGalleryProgressSnapshot(currentItemIndex: Int?, currentItemTitle: String?) {
        let completed = galleryDownloadExpectedCount > 0
            ? min(galleryDownloadCompletedCount, galleryDownloadExpectedCount)
            : galleryDownloadCompletedCount
        playlistProgress = PlaylistProgressSnapshot(
            title: DownloadPreset.images.title,
            expectedCount: galleryDownloadExpectedCount > 0 ? galleryDownloadExpectedCount : nil,
            completedCount: completed,
            failedCount: galleryDownloadFailedCount,
            failedItems: galleryDownloadFailedItems,
            currentItemIndex: currentItemIndex,
            currentItemTitle: currentItemTitle,
            resultKind: "running"
        )
        if galleryDownloadExpectedCount > 0 {
            progressText = String(
                format: String(localized: "gallery.status.downloading_progress", bundle: .app),
                completed,
                galleryDownloadExpectedCount
            )
        } else {
            progressText = String(localized: "gallery.status.downloading", bundle: .app)
        }
    }

    private func handlePackageInstallProgressLine(_ line: String) -> Bool {
        let lower = line.lowercased()
        let missingPackage = line.hasPrefix("[palladium]") && lower.contains("package missing")
        let activeInstallStep = lower.contains("before pip install")
            || lower.hasPrefix("collecting ")
            || lower.hasPrefix("downloading ")
            || lower.hasPrefix("installing collected packages")
        let installFinished = lower.hasPrefix("successfully installed ")
            || lower.contains("pip installed into target")
            || lower.contains("pip exit code")
            || lower.contains("after install")
        let verbosePackageLine = line.hasPrefix("[palladium]") && (
            lower.contains("package install target")
                || lower.contains("checking yt-dlp package metadata")
                || lower.contains("checking yt-dlp-apple-webkit-jsi package metadata")
                || lower.contains("already installed")
                || lower.contains("pip module missing")
                || lower.contains("ensurepip")
        )

        if missingPackage || activeInstallStep {
            isInstallingPackagesDuringDownload = true
            progressText = line
            return true
        }

        if installFinished {
            if isInstallingPackagesDuringDownload || detailedProgressEnabled {
                progressText = line
            }
            return true
        }

        if verbosePackageLine || lower.hasPrefix("requirement already satisfied:") {
            if detailedProgressEnabled {
                progressText = line
                return true
            }
        }

        return false
    }

    private func shouldShowDetailedProgressLine(_ line: String) -> Bool {
        if line.hasPrefix("[palladium][ffmpeg-progress]")
            || line.hasPrefix("[palladium][playlist-progress]") {
            return false
        }
        return true
    }

    private func handlePlaylistProgressMarkerLine(_ line: String) -> Bool {
        let prefix = "[palladium][playlist-progress] "
        guard line.hasPrefix(prefix) else { return false }
        let payload = String(line.dropFirst(prefix.count))
        guard let data = payload.data(using: .utf8),
              let raw = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let snapshot = playlistProgressSnapshot(from: raw, fallbackResultKind: playlistProgress?.resultKind ?? "running") else {
            return true
        }

        playlistProgress = snapshot
        return true
    }

    private func playlistProgressSnapshot(
        from raw: [String: Any],
        fallbackResultKind: String
    ) -> PlaylistProgressSnapshot? {
        let title = normalizedOptionalString(raw["playlist_title"])
        let expectedCount = raw["playlist_expected_count"] as? Int
        let completedCount = raw["playlist_completed_count"] as? Int ?? 0
        let failedCount = raw["playlist_failed_count"] as? Int ?? 0
        let failedItems = (raw["playlist_failed_items"] as? [String]) ?? []
        let currentItemIndex = raw["current_item_index"] as? Int
        let currentItemTitle = normalizedOptionalString(raw["current_item_title"])
        let resultKind = normalizedOptionalString(raw["result_kind"]) ?? fallbackResultKind

        let hasPlaylistData = title != nil
            || expectedCount != nil
            || completedCount > 0
            || failedCount > 0
            || currentItemIndex != nil
            || !failedItems.isEmpty

        guard hasPlaylistData else { return nil }

        return PlaylistProgressSnapshot(
            title: title,
            expectedCount: expectedCount,
            completedCount: completedCount,
            failedCount: failedCount,
            failedItems: failedItems,
            currentItemIndex: currentItemIndex,
            currentItemTitle: currentItemTitle,
            resultKind: resultKind
        )
    }

    private func normalizedOptionalString(_ value: Any?) -> String? {
        guard let text = value as? String else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func downloadErrorDetails(from outcome: PythonFlowOutcome) -> String? {
        var lines: [String] = []

        let errorLines = outcome.outputText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0.hasPrefix("ERROR:") }
        if let lastErrorLine = errorLines.last {
            lines.append(lastErrorLine)
        }

        if let ytDlpExitCode = outcome.ytDlpExitCode {
            lines.append("yt-dlp exit code: \(ytDlpExitCode)")
        }
        if let pipExitCode = outcome.pipExitCode, pipExitCode != 0 {
            lines.append("pip exit code: \(pipExitCode)")
        }

        if lines.isEmpty {
            return nil
        }
        return lines.joined(separator: "\n")
    }

    func enqueueConsoleChunk(_ chunk: String, trackProgress: Bool) {
        if trackProgress {
            updateProgress(from: chunk)
        }
        guard !chunk.isEmpty else { return }
        pendingConsoleChunks.append(chunk)
        guard !isConsoleFlushScheduled else { return }
        isConsoleFlushScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            flushConsoleChunks()
        }
    }

    func flushConsoleChunks() {
        isConsoleFlushScheduled = false
        guard !pendingConsoleChunks.isEmpty else { return }
        appendConsoleText(pendingConsoleChunks)
        pendingConsoleChunks = ""
    }

    private func processLiveLogData(
        _ data: Data,
        decoder: StreamingUTF8Decoder,
        didReceiveLiveOutput: inout Bool
    ) {
        let chunk = decoder.append(data)
        guard !chunk.isEmpty else { return }
        didReceiveLiveOutput = true
        Task { @MainActor in
            enqueueConsoleChunk(chunk, trackProgress: true)
        }
    }

    private func drainLiveLogPipe(
        _ readHandle: FileHandle,
        decoder: StreamingUTF8Decoder,
        didReceiveLiveOutput: inout Bool
    ) {
        while true {
            let data = readHandle.availableData
            guard !data.isEmpty else { return }
            processLiveLogData(data, decoder: decoder, didReceiveLiveOutput: &didReceiveLiveOutput)
        }
    }

    private func appendBufferedConsoleOutputIfNeeded(_ outputText: String, receivedLiveOutput: Bool) {
        let bufferedLines = outputText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !bufferedLines.isEmpty else { return }

        if !receivedLiveOutput {
            appendConsoleText(
                "[palladium] live python log stream produced no decodable chunks; using buffered output fallback\n",
                source: .app
            )
            appendConsoleText(bufferedLines.joined(separator: "\n") + "\n")
            return
        }

        let streamedLines = consoleLogStore.entries
            .filter { $0.source != .ffmpeg }
            .map(\.text)

        var matchedPrefixCount = 0
        while matchedPrefixCount < streamedLines.count,
              matchedPrefixCount < bufferedLines.count,
              streamedLines[matchedPrefixCount] == bufferedLines[matchedPrefixCount] {
            matchedPrefixCount += 1
        }

        guard matchedPrefixCount < bufferedLines.count else { return }

        let missingLines = bufferedLines.dropFirst(matchedPrefixCount)
        appendConsoleText(missingLines.joined(separator: "\n") + "\n")
    }

    private func shouldAcceptDownloadProgressLine(_ line: String) -> Bool {
        guard let newPercent = extractDownloadPercent(from: line) else {
            return true
        }

        guard let lastPercent = lastDownloadProgressPercent else {
            lastDownloadProgressPercent = newPercent
            return true
        }

        if newPercent + 0.05 >= lastPercent {
            lastDownloadProgressPercent = newPercent
            return true
        }

        if lastPercent >= 99.5 && newPercent <= 5 {
            lastDownloadProgressPercent = newPercent
            return true
        }

        return false
    }

    private func parseFFmpegDuration(from line: String) -> Double? {
        guard let value = line.split(separator: "=", maxSplits: 1).last else {
            return nil
        }
        return parseFFmpegTimestamp(String(value))
    }

    private func parseFFmpegProgressUpdate(from line: String) -> (percent: Double?, speedText: String?)? {
        let payload = line.replacingOccurrences(of: "[palladium][ffmpeg-progress] ", with: "")
        let fields = payload.split(separator: " ").map(String.init)
        var currentTimeText: String?
        var speedText: String?

        for field in fields {
            if field.hasPrefix("time=") {
                currentTimeText = String(field.dropFirst(5))
            } else if field.hasPrefix("speed=") {
                speedText = String(field.dropFirst(6))
            }
        }

        guard let currentTimeText else {
            return nil
        }

        let currentTimeSeconds = parseFFmpegTimestamp(currentTimeText)
        let percent: Double?
        if let currentTimeSeconds,
           let durationSeconds = ffmpegProgressDurationSeconds,
           durationSeconds > 0 {
            percent = (currentTimeSeconds / durationSeconds) * 100
        } else {
            percent = nil
        }

        return (percent, speedText)
    }

    private func parseFFmpegTimestamp(_ text: String) -> Double? {
        let parts = text.split(separator: ":")
        guard parts.count == 3,
              let hours = Double(parts[0]),
              let minutes = Double(parts[1]),
              let seconds = Double(parts[2]) else {
            return nil
        }
        return (hours * 3600) + (minutes * 60) + seconds
    }

    private func extractDownloadPercent(from line: String) -> Double? {
        guard let range = line.range(of: #"(\d+(?:\.\d+)?)%"#, options: .regularExpression) else {
            return nil
        }
        let rawValue = line[range].dropLast()
        return Double(rawValue)
    }
}

private struct GalleryProgressMarker: Decodable {
    let event: String
    let index: Int
    let expectedCount: Int
    let title: String
    let path: String

    enum CodingKeys: String, CodingKey {
        case event
        case index
        case expectedCount = "expected_count"
        case title
        case path
    }
}
