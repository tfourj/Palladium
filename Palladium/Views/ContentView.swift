//
//  ContentView.swift
//  Palladium
//
//  Created by TfourJ on 3. 3. 26.
//

import SwiftUI
import OSLog
import Foundation

struct ContentView: View {
    enum AppTab: Hashable {
        case download
        case downloads
        case settings
        case console
    }

    enum PhotosMediaType: Equatable {
        case video
        case image
    }

    enum PhotosCompatibilityState: Equatable {
        case checking
        case compatible(PhotosMediaType)
        case incompatible(String)

        var isCompatible: Bool {
            if case .compatible = self {
                return true
            }
            return false
        }
    }

    static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "com.tfourj.Palladium",
        category: "python"
    )

    static let presetDefaultsKey = "palladium.selectedPreset"
    static let customArgsDefaultsKey = "palladium.customArgs"
    static let showCustomDownloadOptionDefaultsKey = "palladium.showCustomDownloadOption"
    static let downloadPresetSettingsDefaultsKey = "palladium.downloadPresetSettings"
    static let extraArgsDefaultsKey = "palladium.extraArgs"
    static let filenameExportPresetDefaultsKey = "palladium.filenameExportPreset"
    static let customFilenameTemplateDefaultsKey = "palladium.customFilenameTemplate"
    static let afterDownloadBehaviorDefaultsKey = "palladium.afterDownloadBehavior"
    static let askUserAfterDownloadDefaultsKey = "palladium.askUserAfterDownload"
    static let selectedPostDownloadActionDefaultsKey = "palladium.selectedPostDownloadAction"
    static let notificationsEnabledDefaultsKey = "palladium.notificationsEnabled"
    static let rememberSelectedPresetDefaultsKey = "palladium.rememberSelectedPreset"
    static let autoDownloadOnPasteDefaultsKey = "palladium.autoDownloadOnPaste"
    static let shareSheetDownloadModeDefaultsKey = "palladium.shareSheetDownloadMode"
    static let showShareSheetFormatButtonDefaultsKey = "palladium.showShareSheetFormatButton"
    static let showShareSheetFillURLButtonDefaultsKey = "palladium.showShareSheetFillURLButton"
    static let autoPasteLinkEnabledDefaultsKey = "palladium.autoPasteLinkEnabled"
    static let autoPasteDownloadModeDefaultsKey = "palladium.autoPasteDownloadMode"
    static let autoPasteLastChangeCountDefaultsKey = "palladium.autoPasteLastChangeCount"
    static let autoPasteLastLinkDefaultsKey = "palladium.autoPasteLastLink"
    static let downloadPlaylistDefaultsKey = "palladium.downloadPlaylist"
    static let downloadSubtitlesDefaultsKey = "palladium.downloadSubtitles"
    static let embedSubtitlesDefaultsKey = "palladium.embedSubtitles"
    static let embedThumbnailDefaultsKey = "palladium.embedThumbnail"
    static let removeSponsorSegmentsDefaultsKey = "palladium.removeSponsorSegments"
    static let defaultDownloadPlaylistDefaultsKey = "palladium.defaultDownloadPlaylist"
    static let defaultDownloadSubtitlesDefaultsKey = "palladium.defaultDownloadSubtitles"
    static let defaultEmbedThumbnailDefaultsKey = "palladium.defaultEmbedThumbnail"
    static let defaultRemoveSponsorSegmentsDefaultsKey = "palladium.defaultRemoveSponsorSegments"
    static let defaultUseCookiesDefaultsKey = "palladium.defaultUseCookies"
    static let restoreDownloadDefaultsDefaultsKey = "palladium.restoreDownloadDefaults"
    static let autoRetryFailedDownloadsDefaultsKey = "palladium.autoRetryFailedDownloads"
    static let saveIncompleteDownloadsToHistoryDefaultsKey = "palladium.saveIncompleteDownloadsToHistory"
    static let detailedProgressEnabledDefaultsKey = "palladium.detailedProgressEnabled"
    static let linkPreviewEnabledDefaultsKey = "palladium.linkPreviewEnabled"
    static let overwriteDownloadFolderDefaultsKey = "palladium.overwriteDownloadFolder"
    static let backgroundDownloadsEnabledDefaultsKey = "palladium.backgroundDownloadsEnabled"
    static let backgroundDownloadModeDefaultsKey = "palladium.backgroundDownloadMode"
    static let subtitleLanguagePatternDefaultsKey = "palladium.subtitleLanguagePattern"
    static let customSubtitleLanguagePatternDefaultsKey = "palladium.customSubtitleLanguagePattern"
    static let useCookiesDefaultsKey = "palladium.useCookies"
    static let selectedCookieFileNameDefaultsKey = "palladium.selectedCookieFileName"
    static let linkHistoryEnabledDefaultsKey = "palladium.linkHistoryEnabled"
    static let linkHistoryLimitDefaultsKey = "palladium.linkHistoryLimit"
    static let linkHistoryEntriesDefaultsKey = "palladium.linkHistoryEntries"
    static let hideHistoryCountDefaultsKey = "palladium.hideHistoryCount"
    static let appAppearanceModeDefaultsKey = "palladium.appAppearanceMode"
    static let showTemporaryDownloadsDefaultsKey = "palladium.showTemporaryDownloads"
    static let packageVersionsTextDefaultsKey = "palladium.packageVersionsText"
    static let checkPackageUpdatesOnLaunchDefaultsKey = "palladium.checkPackageUpdatesOnLaunch"
    static let autoUpdatePackagesOnLaunchDefaultsKey = "palladium.autoUpdatePackagesOnLaunch"
    static let packageSourceModeDefaultsKey = "palladium.packageSourceMode"
    static let customPackageSpecsDefaultsKey = "palladium.customPackageSpecs"
    static let additionalManagedPackagesDefaultsKey = "palladium.additionalManagedPackages"
    static let lockedPackageVersionsDefaultsKey = "palladium.lockedPackageVersions"
    static let disableWebKitJSIPatchDefaultsKey = "palladium.disableWebKitJSIPatch"
    static let youtubePatchModeDefaultsKey = "palladium.youtubePatchMode"
    static let defaultLinkHistoryLimit = 10
    static let maxLinkHistoryLimit = 50

    @Environment(\.scenePhase) var scenePhase
    @Environment(\.locale) var appLocale
    @State var isRunning = false
    @State var statusText = "idle"
    @State var urlText: String
    @State var progressText = String(localized: "download.prompt.idle", bundle: .app)
    @State var playlistProgress: PlaylistProgressSnapshot?
    @State var downloadErrorText: String?
    @State var selectedPreset: DownloadPreset
    @State var customArgsText: String
    @State var downloadPresetSettings: [DownloadPresetSetting]
    @State var extraArgsText: String
    @State var filenameExportPreset: FilenameExportPreset
    @State var customFilenameTemplate: String
    @State var afterDownloadBehavior: AfterDownloadBehavior
    @State var notificationsEnabled: Bool
    @State var rememberSelectedPreset: Bool
    @State var autoDownloadOnPaste: Bool
    @State var shareSheetDownloadMode: ShareSheetDownloadMode
    @State var showShareSheetFormatButton: Bool
    @State var showShareSheetFillURLButton: Bool
    @State var autoPasteLinkEnabled: Bool
    @State var autoPasteDownloadMode: ShareSheetDownloadMode
    @State var downloadPlaylist: Bool
    @State var downloadSubtitles: Bool
    @State var embedSubtitles: Bool
    @State var embedThumbnail: Bool
    @State var removeSponsorSegments: Bool
    @State var defaultDownloadPlaylist: Bool
    @State var defaultDownloadSubtitles: Bool
    @State var defaultEmbedThumbnail: Bool
    @State var defaultRemoveSponsorSegments: Bool
    @State var defaultUseCookies: Bool
    @State var restoreDownloadDefaults: Bool
    @State var autoRetryFailedDownloads: Bool
    @State var saveIncompleteDownloadsToHistory: Bool
    @State var detailedProgressEnabled: Bool
    @State var linkPreviewEnabled: Bool
    @State var overwriteDownloadFolder: Bool
    @State var backgroundDownloadsEnabled: Bool
    @State var backgroundDownloadMode: BackgroundDownloadMode
    @State var subtitleLanguagePattern: String
    @State var customSubtitleLanguagePattern: String
    @State var useCookies: Bool
    @State var selectedCookieFileName: String
    @State var importedCookieFiles: [ImportedCookieFile]
    @State var linkHistoryEnabled: Bool
    @State var linkHistoryLimit: Int
    @State var linkHistoryEntries: [LinkHistoryEntry]
    @State var hideHistoryCount: Bool
    @State var appAppearanceMode: AppAppearanceMode
    @State var showTemporaryDownloads: Bool
    @State var selectedTab: AppTab = .download
    @State var packageStatusText = "idle"
    @State var versionsText: String
    @State var packageUpdatesAvailable = false
    @State var runtimePackagesMissing = false
    @State var packageUpdatesSummaryText = String(localized: "packages.summary.idle", bundle: .app)
    @State var availablePackageVersions: [String: [String]] = [:]
    @State var isLoadingPackageVersions = false
    @State var isPackageRunning = false
    @State var isAutomaticallyUpdatingPackages = false
    @State var packageActivityText: String?
    @State var packageFlowStartDate: Date?
    @State var showsSlowPackageUpdateActions = false
    @State var hasLoadedPackageStatus = false
    @State var checkPackageUpdatesOnLaunch: Bool
    @State var autoUpdatePackagesOnLaunch: Bool
    @State var packageSourceMode: PackageSourceMode
    @State var customPackageSpecsText: String
    @State var additionalManagedPackageNames: [String]
    @State var lockedPackageVersions: [String: String]
    @State var youtubePatchMode: YouTubePatchMode
    @State var storageSummary: StorageManagementSummary = .empty
    @StateObject var consoleLogStore: ConsoleLogStore
    @State var completedDownloadResult: CompletedDownloadResult?
    @State var pendingPostDownloadResults: [CompletedDownloadResult] = []
    @State var completedDownloadAllowsSaveToApplicationFolder = true
    @State var completedPhotosCompatibility: PhotosCompatibilityState = .checking
    @State var showDownloadActionSheet = false
    @State var advancePostDownloadAfterActionSheetDismissal = false
    @State var advancePostDownloadAfterSharing = false
    @State var sharedPostDownloadFolderID: UUID?
    @State var sharedPostDownloadFolderURL: URL?
    @State var alertMessage: String?
    @State var showAlert = false
    @State var reopenDownloadActionAfterAlert = false
    @State var toastMessage: String?
    @State var showToastMessage = false
    @State var sharePayload: SharePayload?
    @State var currentDownloadTask: Task<Void, Never>?
    @State var currentPackageTask: Task<Void, Never>?
    @State var cancelMarkerURL: URL?
    @State var downloadCancelRequested = false
    @State var downloadStoppedByBackgroundTask = false
    @State var lastDownloadProgressPercent: Double?
    @State var backgroundDownloadProgress = BackgroundDownloadProgress()
    @State var ffmpegProgressDurationSeconds: Double?
    @State var pendingDownloadProgressLine = ""
    @State var isInstallingPackagesDuringDownload = false
    @State var galleryDownloadExpectedCount = 0
    @State var galleryDownloadCompletedCount = 0
    @State var galleryDownloadFailedCount = 0
    @State var galleryDownloadFailedItems: [String] = []
    @State var galleryDownloadedOutputPaths = Set<String>()
    @State var pendingConsoleChunks = ""
    @State var isConsoleFlushScheduled = false
    @State var keyboardDismissTapInstalled = false
    @State var showShareSheetDownloadPicker = false
    @State var shareSheetURL = ""
    @State var pendingSharedFormatURL = ""
    @State var pendingSharedDownloadURL = ""
    @State var pendingSharedDownloadPreset: DownloadPreset?
    @State var lastConsumedShortcutRequestID: UUID?
    @State var galleryItems: [GalleryItem] = []
    @State var selectedGalleryItemIndices = Set<Int>()
    @State var showGalleryPicker = false
    @State var isResolvingGallery = false
    @State var availableFormats: [YTDLPFormat] = []
    @State var formatPickerTitle = ""
    @State var showFormatPicker = false
    @State var isResolvingFormats = false
    @State var linkPreviewState: LinkPreviewState?
    @State var linkPreviewTask: Task<Void, Never>?
    @State var linkPreviewCache: [LinkPreviewRequest: CachedLinkPreview] = [:]
    @State var downloadQueue: DownloadQueue
    @State var awaitingQueueItemID: UUID?
    @State var awaitingQueueItemWasPartial = false
    @State var queueConsoleInitialized = false
    @State var shareSheetCompletion: (() -> Void)?
    @State var showDownloadQueueSheet = false
    @State var isResolvingQueueQuality = false
    @State var queueQualityFormats: [YTDLPFormat] = []
    @State var queueQualityPickerTitle = ""
    @State var showQueueQualityPicker = false
    @State var pendingBatchRepickItemID: UUID?
    @State var perLinkQualityActive = false
    @State var pendingPerLinkQualityItemID: UUID?

    init() {
        let rememberPreset = Self.loadRememberSelectedPreset()
        let downloadPresetSettings = Self.loadDownloadPresetSettings()
        let visiblePresets = DownloadOptions.visiblePresets(from: downloadPresetSettings)
        let selectedPreset = Self.loadSelectedPreset(rememberSelection: rememberPreset)
        let shareSheetDownloadMode = Self.loadShareSheetDownloadMode()
        _urlText = State(initialValue: Self.isDebuggerAttached() ? "https://www.youtube.com/watch?v=jNQXAC9IVRw" : "")
        _selectedPreset = State(initialValue: visiblePresets.contains(selectedPreset) ? selectedPreset : (visiblePresets.first ?? .autoVideo))
        _customArgsText = State(initialValue: Self.loadCustomArgs())
        _downloadPresetSettings = State(initialValue: downloadPresetSettings)
        _extraArgsText = State(initialValue: Self.loadExtraArgs())
        _filenameExportPreset = State(initialValue: Self.loadFilenameExportPreset())
        _customFilenameTemplate = State(initialValue: Self.loadCustomFilenameTemplate())
        _afterDownloadBehavior = State(initialValue: Self.loadAfterDownloadBehavior())
        _notificationsEnabled = State(initialValue: Self.loadNotificationsEnabled())
        _rememberSelectedPreset = State(initialValue: rememberPreset)
        _autoDownloadOnPaste = State(initialValue: Self.loadAutoDownloadOnPaste())
        _shareSheetDownloadMode = State(initialValue: Self.clampShareSheetMode(shareSheetDownloadMode, visiblePresets: visiblePresets))
        _showShareSheetFormatButton = State(initialValue: Self.loadShowShareSheetFormatButton())
        _showShareSheetFillURLButton = State(initialValue: Self.loadShowShareSheetFillURLButton())
        _autoPasteLinkEnabled = State(initialValue: Self.loadAutoPasteLinkEnabled())
        _autoPasteDownloadMode = State(
            initialValue: Self.clampShareSheetMode(Self.loadAutoPasteDownloadMode(), visiblePresets: visiblePresets)
        )
        let restoreDefaults = Self.loadRestoreDownloadDefaults()
        let defPlaylist = Self.loadDefaultDownloadPlaylist()
        let defSubtitles = Self.loadDefaultDownloadSubtitles()
        let defThumbnail = Self.loadDefaultEmbedThumbnail()
        let defSponsorBlock = Self.loadDefaultRemoveSponsorSegments()
        let defCookies = Self.loadDefaultUseCookies()
        _downloadPlaylist = State(initialValue: restoreDefaults ? defPlaylist : Self.loadDownloadPlaylist())
        _downloadSubtitles = State(initialValue: restoreDefaults ? defSubtitles : Self.loadDownloadSubtitles())
        _embedSubtitles = State(initialValue: Self.loadEmbedSubtitles())
        _embedThumbnail = State(initialValue: restoreDefaults ? defThumbnail : Self.loadEmbedThumbnail())
        _removeSponsorSegments = State(
            initialValue: restoreDefaults ? defSponsorBlock : Self.loadRemoveSponsorSegments()
        )
        _defaultDownloadPlaylist = State(initialValue: defPlaylist)
        _defaultDownloadSubtitles = State(initialValue: defSubtitles)
        _defaultEmbedThumbnail = State(initialValue: defThumbnail)
        _defaultRemoveSponsorSegments = State(initialValue: defSponsorBlock)
        _defaultUseCookies = State(initialValue: defCookies)
        _restoreDownloadDefaults = State(initialValue: restoreDefaults)
        _autoRetryFailedDownloads = State(initialValue: Self.loadAutoRetryFailedDownloads())
        _saveIncompleteDownloadsToHistory = State(initialValue: Self.loadSaveIncompleteDownloadsToHistory())
        _detailedProgressEnabled = State(initialValue: Self.loadDetailedProgressEnabled())
        _linkPreviewEnabled = State(initialValue: Self.loadLinkPreviewEnabled())
        _overwriteDownloadFolder = State(initialValue: Self.loadOverwriteDownloadFolder())
        _backgroundDownloadsEnabled = State(initialValue: Self.loadBackgroundDownloadsEnabled())
        _backgroundDownloadMode = State(initialValue: Self.loadBackgroundDownloadMode())
        _subtitleLanguagePattern = State(initialValue: Self.loadSubtitleLanguagePattern())
        _customSubtitleLanguagePattern = State(initialValue: Self.loadCustomSubtitleLanguagePattern())
        _useCookies = State(initialValue: restoreDefaults ? defCookies : Self.loadUseCookies())
        _selectedCookieFileName = State(initialValue: Self.loadSelectedCookieFileName())
        _importedCookieFiles = State(initialValue: [])
        _linkHistoryEnabled = State(initialValue: Self.loadLinkHistoryEnabled())
        let linkHistoryLimit = Self.loadLinkHistoryLimit()
        _linkHistoryLimit = State(initialValue: linkHistoryLimit)
        _linkHistoryEntries = State(initialValue: Self.loadLinkHistoryEntries(limit: linkHistoryLimit))
        _hideHistoryCount = State(initialValue: Self.loadHideHistoryCount())
        _appAppearanceMode = State(initialValue: Self.loadAppAppearanceMode())
        _showTemporaryDownloads = State(initialValue: Self.loadShowTemporaryDownloads())
        _versionsText = State(initialValue: Self.loadCachedPackageVersionsText())
        _checkPackageUpdatesOnLaunch = State(initialValue: Self.loadCheckPackageUpdatesOnLaunch())
        _autoUpdatePackagesOnLaunch = State(initialValue: Self.loadAutoUpdatePackagesOnLaunch())
        _packageSourceMode = State(initialValue: Self.loadPackageSourceMode())
        _customPackageSpecsText = State(initialValue: Self.loadCustomPackageSpecsText())
        let additionalManagedPackageNames = Self.loadAdditionalManagedPackageNames()
        _additionalManagedPackageNames = State(initialValue: additionalManagedPackageNames)
        _lockedPackageVersions = State(
            initialValue: Self.loadLockedPackageVersions(
                additionalManagedPackageNames: additionalManagedPackageNames
            )
        )
        _youtubePatchMode = State(initialValue: Self.loadYouTubePatchMode())
        _consoleLogStore = StateObject(wrappedValue: ConsoleLogStore())
        _downloadQueue = State(initialValue: DownloadQueuePersistence.load())
        _awaitingQueueItemID = State(initialValue: nil)
        _shareSheetCompletion = State(initialValue: nil)
    }

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $selectedTab) {
                DownloadTabView(
                    statusText: $statusText,
                    urlText: $urlText,
                    selectedPreset: $selectedPreset,
                    visibleDownloadPresets: visibleDownloadPresets,
                    downloadPlaylist: $downloadPlaylist,
                    downloadSubtitles: $downloadSubtitles,
                    embedSubtitles: $embedSubtitles,
                    embedThumbnail: $embedThumbnail,
                    removeSponsorSegments: $removeSponsorSegments,
                    subtitleLanguagePattern: $subtitleLanguagePattern,
                    customSubtitleLanguagePattern: $customSubtitleLanguagePattern,
                    useCookies: $useCookies,
                    selectedCookieFileName: $selectedCookieFileName,
                    importedCookieFiles: importedCookieFiles,
                    isRunning: isRunning,
                    progressText: progressText,
                    playlistProgress: playlistProgress,
                    downloadErrorText: downloadErrorText,
                    linkPreviewState: linkPreviewState,
                    linkPreviewIsInHistory: linkPreviewIsInHistory,
                    onDownload: { runDownloadFlow() },
                    onChooseFormat: resolveFormatSelection,
                    onCancel: cancelDownloadFlow,
                    onPastedURL: handlePastedURL,
                    linkHistoryEnabled: linkHistoryEnabled,
                    historyEntries: linkHistoryEntries,
                    hideHistoryCount: hideHistoryCount,
                    onSelectHistoryEntry: handleHistoryEntrySelection,
                    onDeleteHistoryEntry: removeHistoryEntry,
                    onCopyHistoryLink: copyHistoryLink,
                    downloadQueue: downloadQueue,
                    showDownloadQueueSheet: $showDownloadQueueSheet,
                    galleryItems: galleryItems,
                    selectedGalleryItemIndices: $selectedGalleryItemIndices,
                    showGalleryPicker: $showGalleryPicker,
                    isResolvingGallery: isResolvingGallery,
                    onDownloadGallerySelection: { runDownloadFlow(gallerySelectionOverride: selectedGalleryItemIndices) },
                    availableFormats: availableFormats,
                    formatPickerTitle: formatPickerTitle,
                    formatPickerEmbedsThumbnail: formatPickerEmbedsThumbnail,
                    showFormatPicker: $showFormatPicker,
                    isResolvingFormats: isResolvingFormats || isResolvingQueueQuality,
                    onDownloadFormat: { format in
                        handleDownloadFormatSelection(format)
                    },
                    onPreviewLoadFailure: { item, message in
                        appendConsoleText(
                            "[palladium] gallery preview failed to load item \(item.index): \(item.url) (\(message))\n"
                        )
                    }
                )
                .tabItem {
                    Label(String(localized: "tab.download", bundle: .app), systemImage: "arrow.down.circle")
                }
                .tag(AppTab.download)

                SavedDownloadsTabView(
                    savedDirectory: savedDownloadsDirectoryForView(),
                    temporaryDirectory: temporaryDownloadsDirectoryForView(),
                    showsTemporaryDownloads: showTemporaryDownloads,
                    onOpenOptions: openSavedDownloadActions
                )
                .tabItem {
                    Label(String(localized: "tab.downloads", bundle: .app), systemImage: "tray.and.arrow.down")
                }
                .tag(AppTab.downloads)

                SettingsTabView(
                    checkPackageUpdatesOnLaunch: $checkPackageUpdatesOnLaunch,
                    autoUpdatePackagesOnLaunch: $autoUpdatePackagesOnLaunch,
                    customArgsText: $customArgsText,
                    extraArgsText: $extraArgsText,
                    filenameExportPreset: $filenameExportPreset,
                    customFilenameTemplate: $customFilenameTemplate,
                    selectedPreset: $selectedPreset,
                    afterDownloadBehavior: $afterDownloadBehavior,
                    notificationsEnabled: $notificationsEnabled,
                    rememberSelectedPreset: $rememberSelectedPreset,
                    autoDownloadOnPaste: $autoDownloadOnPaste,
                    autoPasteLinkEnabled: $autoPasteLinkEnabled,
                    autoPasteDownloadMode: $autoPasteDownloadMode,
                    autoRetryFailedDownloads: $autoRetryFailedDownloads,
                    saveIncompleteDownloadsToHistory: $saveIncompleteDownloadsToHistory,
                    detailedProgressEnabled: $detailedProgressEnabled,
                    linkPreviewEnabled: $linkPreviewEnabled,
                    overwriteDownloadFolder: $overwriteDownloadFolder,
                    backgroundDownloadsEnabled: $backgroundDownloadsEnabled,
                    backgroundDownloadMode: $backgroundDownloadMode,
                    downloadPresetSettings: $downloadPresetSettings,
                    shareSheetDownloadMode: $shareSheetDownloadMode,
                    showShareSheetFormatButton: $showShareSheetFormatButton,
                    showShareSheetFillURLButton: $showShareSheetFillURLButton,
                    linkHistoryEnabled: $linkHistoryEnabled,
                    linkHistoryLimit: $linkHistoryLimit,
                    hideHistoryCount: $hideHistoryCount,
                    appAppearanceMode: $appAppearanceMode,
                    showTemporaryDownloads: $showTemporaryDownloads,
                    useCookies: $useCookies,
                    selectedCookieFileName: $selectedCookieFileName,
                    defaultDownloadPlaylist: $defaultDownloadPlaylist,
                    defaultDownloadSubtitles: $defaultDownloadSubtitles,
                    defaultEmbedThumbnail: $defaultEmbedThumbnail,
                    defaultRemoveSponsorSegments: $defaultRemoveSponsorSegments,
                    defaultUseCookies: $defaultUseCookies,
                    restoreDownloadDefaults: $restoreDownloadDefaults,
                    importedCookieFiles: importedCookieFiles,
                    storageSummary: storageSummary,
                    packageSourceMode: $packageSourceMode,
                    customPackageSpecsText: $customPackageSpecsText,
                    additionalManagedPackageNames: $additionalManagedPackageNames,
                    lockedPackageVersions: $lockedPackageVersions,
                    youtubePatchMode: $youtubePatchMode,
                    packageStatusText: packageStatusText,
                    versionsText: versionsText,
                    updatesSummaryText: packageUpdatesSummaryText,
                    updatesAvailable: packageUpdatesAvailable,
                    runtimePackagesMissing: runtimePackagesMissing,
                    availablePackageVersions: availablePackageVersions,
                    isLoadingPackageVersions: isLoadingPackageVersions,
                    isRunning: isRunning,
                    isPackageRunning: isPackageRunning,
                    onRefreshVersions: refreshPackageVersions,
                    onCancelPackages: cancelPackageFlow,
                    onUpdatePackages: updatePackages,
                    onInstallPackagePayloadZip: installPackagePayloadZip,
                    onRestorePipPackages: restorePipPackages,
                    onRemoveManagedPackage: removeManagedPackage,
                    onReinstallPackages: reinstallPackages,
                    onCustomUpdatePackages: updatePackagesWithCustomVersions,
                    onFetchPackageVersions: fetchPackageIndexVersions,
                    onOpenPackageManager: loadPackageStatusIfNeeded,
                    onRefreshStorage: refreshStorageSummary,
                    onClearDownloadsStorage: clearTemporaryDownloadsStorage,
                    onClearSavedStorage: clearSavedDownloadsStorage,
                    onClearCacheStorage: clearYtDlpCacheStorage,
                    onPruneDownloadsStorage: pruneTemporaryDownloadsStorage,
                    onPruneSavedStorage: pruneSavedDownloadsStorage,
                    onPruneCacheStorage: pruneYtDlpCacheStorage,
                    onOpenStorageManager: refreshStorageSummary,
                    onRefreshCookieFiles: refreshImportedCookieFiles,
                    onImportCookieFile: importCookieFile,
                    onImportCookiesFromWebsite: importBrowserCookies,
                    onPasteCookieFile: pasteCookieFile,
                    onRenameCookieFile: renameImportedCookieFile,
                    onDeleteCookieFile: deleteImportedCookieFile
                )
                .tabItem {
                    Label(String(localized: "tab.settings", bundle: .app), systemImage: "slider.horizontal.3")
                }
                .badge(packageUpdatesAvailable ? Text(verbatim: "!") : nil)
                .tag(AppTab.settings)

                ConsoleTabView(logStore: consoleLogStore)
                    .tabItem {
                        Label(String(localized: "tab.console", bundle: .app), systemImage: "terminal")
                    }
                    .tag(AppTab.console)
            }

            if showToastMessage, let toastMessage {
                Text(toastMessage)
                    .font(.headline)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial, in: Capsule())
                    .shadow(radius: 8)
                    .padding(.top, 18)
                    .transition(.opacity)
            }

            if isAutomaticallyUpdatingPackages {
                automaticPackageUpdateOverlay
            }
        }
        .onChange(of: selectedPreset, initial: false) {
            persistPreferences()
        }
        .onChange(of: rememberSelectedPreset, initial: false) { _, isEnabled in
            if !isEnabled {
                UserDefaults.standard.removeObject(forKey: Self.presetDefaultsKey)
            }
            persistPreferences()
        }
        .onChange(of: customArgsText, initial: false) {
            persistPreferences()
        }
        .onChange(of: extraArgsText, initial: false) {
            persistPreferences()
        }
        .onChange(of: filenameExportPreset, initial: false) {
            persistPreferences()
        }
        .onChange(of: customFilenameTemplate, initial: false) {
            persistPreferences()
        }
        .onChange(of: downloadPresetSettings, initial: false) {
            let visiblePresets = DownloadOptions.visiblePresets(from: downloadPresetSettings)
            if !visiblePresets.contains(selectedPreset) {
                selectedPreset = visiblePresets.first ?? .autoVideo
            }
            if let mode = shareSheetDownloadMode.preset, !visiblePresets.contains(mode) {
                shareSheetDownloadMode = .ask
            }
            if let mode = autoPasteDownloadMode.preset, !visiblePresets.contains(mode) {
                autoPasteDownloadMode = .ask
            }
            persistPreferences()
        }
        .onChange(of: afterDownloadBehavior, initial: false) {
            persistPreferences()
        }
        .onChange(of: notificationsEnabled, initial: false) {
            persistPreferences()
            debugNotification("setting changed notificationsEnabled=\(notificationsEnabled)")
            if notificationsEnabled {
                requestNotificationAuthorizationIfNeeded()
            }
        }
        .onChange(of: autoDownloadOnPaste, initial: false) {
            persistPreferences()
        }
        .onChange(of: detailedProgressEnabled, initial: false) {
            persistPreferences()
        }
        .onChange(of: linkPreviewEnabled, initial: false) {
            persistPreferences()
        }
        .onChange(of: overwriteDownloadFolder, initial: false) {
            persistPreferences()
        }
        .onChange(of: linkPreviewInput, initial: true) { oldInput, newInput in
            refreshLinkPreview(debounce: LinkPreviewPolicy.shouldDebounce(from: oldInput.text, to: newInput.text))
        }
        .onChange(of: backgroundDownloadsEnabled, initial: false) {
            persistPreferences()
        }
        .onChange(of: backgroundDownloadMode, initial: false) {
            persistPreferences()
        }
        .onChange(of: shareSheetDownloadMode, initial: false) {
            persistPreferences()
        }
        .onChange(of: showShareSheetFormatButton, initial: false) {
            persistPreferences()
        }
        .onChange(of: showShareSheetFillURLButton, initial: false) {
            persistPreferences()
        }
        .onChange(of: autoPasteLinkEnabled, initial: false) {
            persistPreferences()
        }
        .onChange(of: autoPasteDownloadMode, initial: false) {
            persistPreferences()
        }
        .onChange(of: downloadPlaylist, initial: false) {
            persistPreferences()
        }
        .onChange(of: downloadSubtitles, initial: false) {
            persistPreferences()
        }
        .onChange(of: embedSubtitles, initial: false) {
            persistPreferences()
        }
        .onChange(of: embedThumbnail, initial: false) {
            persistPreferences()
        }
        .onChange(of: removeSponsorSegments, initial: false) {
            persistPreferences()
        }
        .onChange(of: defaultDownloadPlaylist, initial: false) {
            if restoreDownloadDefaults { downloadPlaylist = defaultDownloadPlaylist }
            persistPreferences()
        }
        .onChange(of: defaultDownloadSubtitles, initial: false) {
            if restoreDownloadDefaults { downloadSubtitles = defaultDownloadSubtitles }
            persistPreferences()
        }
        .onChange(of: defaultEmbedThumbnail, initial: false) {
            if restoreDownloadDefaults { embedThumbnail = defaultEmbedThumbnail }
            persistPreferences()
        }
        .onChange(of: defaultRemoveSponsorSegments, initial: false) {
            if restoreDownloadDefaults { removeSponsorSegments = defaultRemoveSponsorSegments }
            persistPreferences()
        }
        .onChange(of: defaultUseCookies, initial: false) {
            if restoreDownloadDefaults { useCookies = defaultUseCookies }
            persistPreferences()
        }
        .onChange(of: restoreDownloadDefaults, initial: false) {
            if restoreDownloadDefaults {
                downloadPlaylist = defaultDownloadPlaylist
                downloadSubtitles = defaultDownloadSubtitles
                embedThumbnail = defaultEmbedThumbnail
                removeSponsorSegments = defaultRemoveSponsorSegments
                useCookies = defaultUseCookies
            }
            persistPreferences()
        }
        .onChange(of: autoRetryFailedDownloads, initial: false) {
            persistPreferences()
        }
        .onChange(of: saveIncompleteDownloadsToHistory, initial: false) {
            persistPreferences()
        }
        .onChange(of: subtitleLanguagePattern, initial: false) {
            persistPreferences()
        }
        .onChange(of: customSubtitleLanguagePattern, initial: false) {
            persistPreferences()
        }
        .onChange(of: useCookies, initial: false) {
            persistPreferences()
        }
        .onChange(of: selectedCookieFileName, initial: false) {
            persistPreferences()
        }
        .onChange(of: linkHistoryEnabled, initial: false) {
            persistPreferences()
        }
        .onChange(of: linkHistoryLimit, initial: false) {
            trimLinkHistoryEntriesIfNeeded()
            persistPreferences()
        }
        .onChange(of: hideHistoryCount, initial: false) {
            persistPreferences()
        }
        .onChange(of: appAppearanceMode, initial: false) {
            persistPreferences()
        }
        .onChange(of: showTemporaryDownloads, initial: false) {
            persistPreferences()
        }
        .onChange(of: checkPackageUpdatesOnLaunch, initial: false) {
            persistPreferences()
        }
        .onChange(of: autoUpdatePackagesOnLaunch, initial: false) {
            persistPreferences()
        }
        .onChange(of: packageSourceMode, initial: false) {
            persistPreferences()
        }
        .onChange(of: customPackageSpecsText, initial: false) {
            persistPreferences()
        }
        .onChange(of: additionalManagedPackageNames, initial: false) {
            persistPreferences()
        }
        .onChange(of: lockedPackageVersions, initial: false) {
            persistPreferences()
        }
        .onChange(of: youtubePatchMode, initial: false) {
            persistPreferences()
        }
        .sheet(item: $sharePayload, onDismiss: handleShareSheetDismissal) { payload in
            ShareSheet(activityItems: payload.activityItems)
        }
        .sheet(isPresented: $showDownloadQueueSheet) {
            DownloadQueueSheetView(
                queue: downloadQueue,
                selectedPreset: selectedPreset,
                isOperationBusy: isRunning || isPackageRunning || completedDownloadResult != nil,
                isResolvingQuality: isResolvingQueueQuality,
                showQualityPicker: $showQueueQualityPicker,
                qualityFormats: queueQualityFormats,
                qualityPickerTitle: queueQualityPickerTitle,
                onPickQualityStart: handlePickQualityAndStart,
                onSelectQuality: applyQueueStartQuality,
                onAddLinks: addLinksToDownloadQueue,
                onStart: startDownloadQueue,
                onPause: pauseDownloadQueue,
                onRetry: retryDownloadQueueItem,
                onDelete: removeDownloadQueueItem,
                onMovePending: movePendingDownloadQueueItems,
                onClearFinished: clearFinishedDownloadQueueItems
            )
        }
        .sheet(isPresented: $showShareSheetDownloadPicker, onDismiss: {
            resolvePendingSharedFormatSelection()
        }) {
            shareSheetModePickerSheet
        }
        .sheet(isPresented: $showDownloadActionSheet, onDismiss: {
            guard advancePostDownloadAfterActionSheetDismissal else { return }
            advancePostDownloadAfterActionSheetDismissal = false
            advancePostDownloadPromptSequence()
        }) {
            downloadCompleteActionSheet
                .interactiveDismissDisabled(true)
        }
        .alert(String(localized: "common.result", bundle: .app), isPresented: $showAlert) {
            Button(String(localized: "common.ok", bundle: .app), role: .cancel) {
                if reopenDownloadActionAfterAlert, completedDownloadResult != nil {
                    reopenDownloadActionAfterAlert = false
                    showDownloadActionSheet = true
                } else {
                    reopenDownloadActionAfterAlert = false
                }
            }
        } message: {
            Text(alertMessage ?? "")
        }
        .onAppear {
            installKeyboardDismissTapIfNeeded()
            syncIdleTimerDisabled()
            if notificationsEnabled {
                requestNotificationAuthorizationIfNeeded()
            }
            refreshImportedCookieFiles()
            consumePendingShortcutDownloadRequestIfNeeded()
            if checkPackageUpdatesOnLaunch {
                runPackageFlow(action: .check, updateWhenAvailable: autoUpdatePackagesOnLaunch)
            }
        }
        .onDisappear {
            clearIdleTimerOverride()
        }
        .onChange(of: isRunning, initial: true) { _, _ in
            syncIdleTimerDisabled()
            BackgroundShortcutDownloader.shared.isAppBusy = isRunning || isPackageRunning
        }
        .onChange(of: isPackageRunning, initial: true) { _, _ in
            syncIdleTimerDisabled()
            BackgroundShortcutDownloader.shared.isAppBusy = isRunning || isPackageRunning
            consumePendingSharedDownloadIfNeeded()
        }
        .onChange(of: appLocale) { _, _ in
            if statusText == "idle" {
                progressText = String(localized: "download.prompt.idle", bundle: .app)
            }
        }
        .onChange(of: scenePhase, initial: true) { _, newPhase in
            if newPhase == .background {
                rememberClipboardChangeCount()
            }
            guard newPhase == .active else { return }
            SavedDownloadLocationStore.shared.reloadIfUnavailable()
            syncIdleTimerDisabled()
            consumePendingShortcutDownloadRequestIfNeeded()
            checkClipboardForAutoPasteLink()
        }
        .onReceive(NotificationCenter.default.publisher(for: .linkHistoryDidChange)) { _ in
            linkHistoryEntries = Self.loadLinkHistoryEntries(limit: linkHistoryLimit)
        }
        .onOpenURL { incomingURL in
            handleIncomingURL(incomingURL)
            consumePendingShortcutDownloadRequestIfNeeded()
        }
        .preferredColorScheme(appAppearanceMode.preferredColorScheme)
    }
}

private extension ContentView {
    var automaticPackageUpdateOverlay: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()

            VStack(spacing: 16) {
                automaticPackageUpdateDetails

                if showsSlowPackageUpdateActions {
                    automaticPackageUpdateSlowActions
                        .transition(.opacity)
                }
            }
            .padding(24)
            .frame(maxWidth: 280)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
            .shadow(radius: 18)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .animation(.default, value: showsSlowPackageUpdateActions)
        }
        .contentShape(Rectangle())
        .accessibilityIdentifier("automaticPackageUpdateOverlay")
        .task {
            try? await Task.sleep(for: Self.slowPackageUpdateDelay)
            guard !Task.isCancelled else { return }
            showsSlowPackageUpdateActions = true
        }
    }

    var automaticPackageUpdateDetails: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)

            Text("packages.auto_update.title")
                .font(.headline)

            Text("packages.auto_update.message")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if let packageNames = automaticPackageUpdatePackageNamesText {
                Text(
                    String(
                        format: String(localized: "packages.auto_update.packages", bundle: .app),
                        packageNames
                    )
                )
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity)
            }

            if let packageActivityText {
                Text(verbatim: packageActivityText)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity)
            }

            if let packageFlowStartDate {
                Label {
                    Text(packageFlowStartDate, style: .timer)
                        .monospacedDigit()
                } icon: {
                    Image(systemName: "clock")
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    var automaticPackageUpdateSlowActions: some View {
        VStack(spacing: 10) {
            Text(String(localized: "packages.auto_update.slow_message", bundle: .app))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                hideAutomaticPackageUpdate()
            } label: {
                Text(String(localized: "packages.auto_update.continue_in_background", bundle: .app))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("automaticPackageUpdateContinueInBackgroundButton")

            Button(role: .destructive) {
                cancelAutomaticPackageUpdate()
            } label: {
                Text(String(localized: "common.cancel", bundle: .app))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("automaticPackageUpdateCancelButton")
        }
    }

    var automaticPackageUpdatePackageNamesText: String? {
        let updatePackageNames = packageUpdatesSummaryText
            .components(separatedBy: .newlines)
            .compactMap { updateLinePackageName($0) }

        let packageNames: [String]
        if packageSourceMode == .custom {
            packageNames = customPackageSpecs().compactMap { customSpecPackageName($0) }
        } else {
            packageNames = updatePackageNames
        }

        var seenPackageNames = Set<String>()
        let uniqueNames = packageNames.filter { seenPackageNames.insert($0).inserted }
        guard !uniqueNames.isEmpty else { return nil }
        return uniqueNames.joined(separator: ", ")
    }

    func updateLinePackageName(_ line: String) -> String? {
        let prefix = line.split(separator: ":", maxSplits: 1).first
            .map(String.init)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let prefix, allManagedPackageNames.contains(prefix) else {
            return nil
        }
        return prefix
    }

    func customSpecPackageName(_ spec: String) -> String? {
        let trimmed = spec.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        var nameEnd = trimmed.endIndex
        for delimiter in ["==", ">=", "<=", "~=", "!=", ">", "<", " @ ", "[", ";"] {
            if let range = trimmed.range(of: delimiter), range.lowerBound < nameEnd {
                nameEnd = range.lowerBound
            }
        }

        let name = trimmed[..<nameEnd].trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : String(name)
    }
}

#Preview {
    ContentView()
}
