import AppIntents
import Foundation
import UIKit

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

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .busy:
            return "shortcuts.background_download.busy"
        case .imagesUnsupported:
            return "shortcuts.background_download.images_unsupported"
        }
    }
}

/// Starts a download without opening Palladium.
///
/// When the app already has a scene, the open app runs the download so its UI stays in sync. Otherwise
/// `BackgroundShortcutDownloader` runs it without UI.
struct StartBackgroundDownloadIntent: AppIntent {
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

        if !UIApplication.shared.connectedScenes.isEmpty {
            ShortcutDownloadRequestStore.savePendingRequest(request)
            NotificationCenter.default.post(name: .pendingShortcutDownloadRequest, object: nil)
        } else if !BackgroundShortcutDownloader.shared.start(request) {
            throw BackgroundDownloadIntentError.busy
        }
        return .result(dialog: IntentDialog("shortcuts.background_download.dialog"))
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
