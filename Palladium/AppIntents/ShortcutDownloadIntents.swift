import AppIntents
import Foundation

enum ShortcutDownloadPreset: String, Codable, CaseIterable, AppEnum {
    case video
    case audio
    case mute
    case images
    case custom

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: LocalizedStringResource("shortcuts.download_type.title"))
    }

    static var caseDisplayRepresentations: [ShortcutDownloadPreset: DisplayRepresentation] {
        [
            .video: DisplayRepresentation(title: LocalizedStringResource("download.preset.video")),
            .audio: DisplayRepresentation(title: LocalizedStringResource("download.preset.audio")),
            .mute: DisplayRepresentation(title: LocalizedStringResource("download.preset.mute")),
            .images: DisplayRepresentation(title: LocalizedStringResource("download.preset.images")),
            .custom: DisplayRepresentation(title: LocalizedStringResource("common.custom"))
        ]
    }

    var downloadPreset: DownloadPreset {
        switch self {
        case .video:
            return .autoVideo
        case .audio:
            return .audio
        case .mute:
            return .mute
        case .images:
            return .images
        case .custom:
            return .custom
        }
    }
}

enum ShortcutSaveDestination: String, Codable, CaseIterable, AppEnum {
    case appFolder
    case photos

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: LocalizedStringResource("shortcuts.save_destination.title"))
    }

    static var caseDisplayRepresentations: [ShortcutSaveDestination: DisplayRepresentation] {
        [
            .appFolder: DisplayRepresentation(title: LocalizedStringResource("post_download.action.save_folder.title")),
            .photos: DisplayRepresentation(title: LocalizedStringResource("photos.action.save"))
        ]
    }
}

struct StartDownloadIntent: AppIntent {
    static var title: LocalizedStringResource = "shortcuts.start_download.title"
    static var description = IntentDescription("shortcuts.start_download.description")
    static var openAppWhenRun = true

    @Parameter(title: "shortcuts.parameter.url")
    var url: String

    @Parameter(title: "shortcuts.parameter.download_type")
    var downloadType: ShortcutDownloadPreset

    @Parameter(title: "shortcuts.parameter.save_destination")
    var saveDestination: ShortcutSaveDestination

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let trimmedURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        let request = PendingShortcutDownloadRequest(
            url: trimmedURL,
            preset: downloadType,
            destination: saveDestination
        )
        ShortcutDownloadRequestStore.savePendingRequest(request)
        return .result(dialog: IntentDialog("shortcuts.start_download.dialog"))
    }
}

enum BackgroundDownloadIntentError: Error, CustomLocalizedStringResourceConvertible {
    case busy
    case imagesUnsupported
    case failed(reason: String?)

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .busy:
            return "shortcuts.background_download.busy"
        case .imagesUnsupported:
            return "shortcuts.background_download.images_unsupported"
        case .failed(let reason):
            guard let reason else {
                return "shortcuts.background_download.failed_no_details"
            }
            let format = String(localized: "shortcuts.background_download.failed", bundle: .app)
            return LocalizedStringResource(stringLiteral: String(format: format, reason))
        }
    }
}

/// Downloads without opening Palladium, using `BackgroundShortcutDownloader` even when the app is open.
///
/// The action runs until the file is saved, so Shortcuts shows its progress and the shortcut can use the result.
struct StartBackgroundDownloadIntent: AppIntent, ProgressReportingIntent {
    static var title: LocalizedStringResource = "shortcuts.background_download.title"
    static var description = IntentDescription("shortcuts.background_download.description")
    static var openAppWhenRun = false

    @Parameter(title: "shortcuts.parameter.url")
    var url: String

    @Parameter(title: "shortcuts.parameter.download_type")
    var downloadType: ShortcutDownloadPreset

    @Parameter(title: "shortcuts.parameter.save_destination")
    var saveDestination: ShortcutSaveDestination

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        // The images preset asks which items to download, which needs the app UI.
        guard downloadType != .images else {
            throw BackgroundDownloadIntentError.imagesUnsupported
        }
        let request = PendingShortcutDownloadRequest(
            url: url.trimmingCharacters(in: .whitespacesAndNewlines),
            preset: downloadType,
            destination: saveDestination
        )

        let downloader = BackgroundShortcutDownloader.shared
        guard downloader.canStart else {
            throw BackgroundDownloadIntentError.busy
        }

        let progress = self.progress
        progress.totalUnitCount = 100
        let outcome = await withTaskCancellationHandler {
            await downloader.run(request) { fraction in
                // Each stream and playlist item restarts at 0%, so the bar only moves forward.
                progress.completedUnitCount = max(progress.completedUnitCount, Int64(fraction * 100))
            }
        } onCancel: {
            Task { @MainActor in
                downloader.cancel()
            }
        }

        switch outcome {
        case .saved(let fileName):
            progress.completedUnitCount = progress.totalUnitCount
            let format = String(localized: "shortcuts.background_download.finished", bundle: .app)
            return .result(dialog: IntentDialog(stringLiteral: String(format: format, fileName)))
        case .failed(let reason):
            throw BackgroundDownloadIntentError.failed(reason: reason)
        }
    }
}

struct PalladiumShortcutsProvider: AppShortcutsProvider {
    static let appShortcuts: [AppShortcut] = [
        AppShortcut(
            intent: StartDownloadIntent(),
            phrases: [
                "Start download in \(.applicationName)",
                "Download media with \(.applicationName)"
            ],
            shortTitle: LocalizedStringResource("shortcuts.start_download.title"),
            systemImageName: "arrow.down.circle"
        ),
        AppShortcut(
            intent: StartBackgroundDownloadIntent(),
            phrases: [
                "Download in the background with \(.applicationName)"
            ],
            shortTitle: LocalizedStringResource("shortcuts.background_download.title"),
            systemImageName: "arrow.down.circle.dotted"
        )
    ]
}
