# Project Structure

This map covers tracked source and configuration files. Generated build products and locally installed frameworks are summarized by directory rather than listed file by file.

## Top Level

```text
Palladium/
├── .github/                 GitHub funding, build automation, and README assets
├── docs/                    Project documentation
├── Palladium/               Main iOS app target
├── Palladium.xcodeproj/     Xcode project and Swift Package resolution
├── ShareExtension/          iOS share extension target
├── Version.xcconfig         Shared app version, build, and release-status settings
├── privacy-manifests/       Privacy manifests copied into the Python runtime
├── scripts/                 Build and validation helper scripts
├── Frameworks/              Local, untracked Python, FFmpeg, and curl-cffi dependencies
├── build_ipa.sh             Command-line IPA build script
├── LICENSE                  GPLv3 license text
└── README.md                Project overview and contributor entry point
```

## Automation and Project Configuration

| Path | Purpose |
| --- | --- |
| `.github/FUNDING.yml` | GitHub Sponsors configuration. |
| `.github/assets/fmhy.svg` | FMHY badge shown in the README. |
| `.github/workflows/build_ipa.yml` | GitHub Actions workflow that runs Python tests, downloads dependencies, and builds the IPA. |
| `.gitignore` | Files and local dependencies excluded from Git. |
| `Palladium.xcodeproj/project.pbxproj` | Targets, build phases, build settings, and file references for Xcode. |
| `Version.xcconfig` | Single source for the app version, build number, and final-build flag. |
| `Palladium.xcodeproj/project.xcworkspace/contents.xcworkspacedata` | Workspace definition. |
| `Palladium.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` | Pinned Swift Package dependencies. |
| `build_ipa.sh` | Builds and exports an IPA outside Xcode. |
| `scripts/install_python_runtime.sh` | Copies Python runtime files and privacy manifests into the app bundle during builds. |
| `scripts/python_tests/` | Split Python unittest modules and shared helpers for package/runtime behavior. |
| `scripts/swift_tests/` | Native XCTest sources synchronized with the `PalladiumTests` target. |
| `scripts/update_build_metadata.sh` | Writes Git commit and final-build metadata into the built app Info.plist. |
| `scripts/test_package_source_modes.py` | Compatibility runner for split Python package/runtime tests. |

## Main App: `Palladium/`

| Path | Purpose |
| --- | --- |
| `PalladiumApp.swift` | SwiftUI app entry point and root app configuration. |
| `Info.plist` | Main app bundle metadata and iOS configuration. |
| `PalladiumDebug.entitlements` | Debug signing capabilities. |
| `Resources/ManagedPipPackages.txt` | Single manifest for managed pip packages and optional `[version]` locks. |
| `AppIntents/ShortcutDownloadIntents.swift` | App Shortcuts intents for starting downloads. |
| `Models/AppAppearanceMode.swift` | Appearance-mode setting model. |
| `Models/AppLanguageSettings.swift` | Persisted app language, system-language resolution, and observable localization bundle. |
| `Models/AutoPastePolicy.swift` | Decides when the link field clears after a download. |
| `Models/BackgroundDownloadMode.swift` | Background download mode setting and LiveContainer detection. |
| `Models/BackgroundDownloadProgress.swift` | Combines yt-dlp stream and ffmpeg progress into one fraction for the system background task UI. |
| `Models/ClipboardLinkDetector.swift` | Finds the first web link in clipboard text for auto paste downloads. |
| `Models/DownloadServiceDomain.swift` | Canonical source-service domain resolver for saved-download folders. |
| `Models/DownloadRunFolder.swift` | Link-based temporary run folder names and cleanup that keeps the current run folder. |
| `Models/WebsiteArgumentRule.swift` | Persisted per-website yt-dlp argument rules and link matching priority. |
| `Models/DownloadOptions.swift` | Download option model and persisted settings. |
| `Models/PostProcessingPreferences.swift` | Persisted video conversion settings and download configuration snapshots. |
| `Models/DownloadQueue.swift` | Sequential download queue models, batch quality selection, state transitions, and persistence. |
| `Models/ImportedCookieFile.swift` | Imported cookie-file model. |
| `Models/LinkHistory.swift` | Previously used link model, plus entry ordering and title parsing shared with background downloads. |
| `Models/LinkPreview.swift` | Link preview details, fetch request identity and cache entries, and link, typing, and history checks. |
| `Models/PackageSourceMode.swift` | Package-source selection model. |
| `Models/PackageIndexMirror.swift` | Persisted pip repository choice, preset mirror URLs, and custom URL validation. |
| `Models/PackageActivityLine.swift` | Picks the latest readable package install step from log output. |
| `Models/SavedDownloadLocation.swift` | Saved-files folder choice, Files folder bookmarks, and fallback to Documents/Saved. |
| `Models/TemporaryDownloadRetentionPolicy.swift` | Decides whether completed temporary downloads are removed after saving. |
| `Models/JavaScriptRuntime.swift` | Persisted JavaScript runtime choice, defaulting to Apple WebKit. |
| `Models/YouTubePatchMode.swift` | Patch target setting model. |
| `Models/YTDLPPlugin.swift` | Installed yt-dlp plugin archive or folder and the plugin types it contains. |

### Views

| Path | Purpose |
| --- | --- |
| `Views/ContentView.swift` | Root UI, tab layout, and shared view state. |
| `Views/ContentView+AutoPaste.swift` | Clipboard link checks that start downloads when the app opens. |
| `Views/ContentView+Cookies.swift` | Cookie import and management UI logic. |
| `Views/ContentView+DownloadFlow.swift` | Download initiation and progress flow. |
| `Views/ContentView+DownloadQueue.swift` | Persistent sequential queue coordination and queue state actions. |
| `Views/ContentView+History.swift` | Download and link history behavior. |
| `Views/ContentView+LinkPreview.swift` | Debounced link preview fetching, caching, and history checks. |
| `Views/ContentView+Notifications.swift` | Local notification handling. |
| `Views/ContentView+Packages.swift` | Python package management behavior. |
| `Views/ContentView+PostDownload.swift` | Actions performed after a download completes. |
| `Views/ContentView+Preferences.swift` | Shared preference access and updates. |
| `Views/ContentView+Storage.swift` | Download storage and file-management behavior. |
| `Views/ContentView+Support.swift` | Support, diagnostics, and helper UI behavior. |
| `Views/Debug/DeveloperDebugMenuPresenter.swift` | Opens the developer menu on device shake in debug builds. |
| `Views/Debug/DeveloperDebugMenuView.swift` | Debug-only developer menu, check results, and shared diagnostic result views. |
| `Views/Debug/DeveloperFrameworkDebugView.swift` | Per-framework version info, checks, and Python, FFmpeg, curl-cffi, and QuickJS playgrounds. |
| `Views/Tabs/DownloadTabView.swift` | Main download screen. |
| `Views/Tabs/LinkPreviewCardView.swift` | Link preview card with thumbnail, title, length, size, and history badge. |
| `Views/Tabs/GalleryVideoPreview.swift` | Gallery picker video thumbnail, loading state, and fallback icon. |
| `Views/Tabs/FormatPickerSheetView.swift` | Shared yt-dlp format and quality picker sheet. |
| `Views/Tabs/DownloadQueueSheetView.swift` | Multiline queue editor, controls, ordering, and item statuses. |
| `Views/Tabs/PackagesTabView.swift` | Python package management screen. |
| `Views/Tabs/SavedDownloadsTabView.swift` | Saved-downloads browser. |
| `Views/Tabs/ConsoleTabView.swift` | In-app log console. |
| `Views/Tabs/SettingsTabView.swift` | Settings tab container and navigation. |
| `Views/Tabs/Settings/AfterDownloadSettingsView.swift` | Post-download settings screen. |
| `Views/Tabs/Settings/AdvancedSettingsView.swift` | Advanced runtime settings screen. |
| `Views/Tabs/Settings/AppearanceSettingsView.swift` | Appearance settings screen. |
| `Views/Tabs/Settings/CookiesSettingsView.swift` | Cookie settings screen. |
| `Views/Tabs/Settings/CookieWebsiteImportView.swift` | Private website login flow for importing browser cookies. |
| `Views/Tabs/Settings/DownloadArgumentsSettingsView.swift` | Custom yt-dlp argument settings screen. |
| `Views/Tabs/Settings/WebsiteArgumentsSettingsView.swift` | Per-website yt-dlp argument rule list, editor, and link tester. |
| `Views/Tabs/Settings/DownloadBehaviorSettingsView.swift` | Download behavior settings screen. |
| `Views/Tabs/Settings/BackgroundDownloadSettingsView.swift` | Background download toggle, mode picker, install status, and patched IPA tools for sideloaded installs. |
| `Views/Tabs/Settings/DownloadModesSettingsView.swift` | Download-mode settings screen. |
| `Views/Tabs/Settings/DownloadOptionsSettingsView.swift` | Download option settings screen. |
| `Views/Tabs/Settings/DownloadQualitySettingsView.swift` | Default video and audio quality settings screen. |
| `Views/Tabs/Settings/FilenameSettingsView.swift` | yt-dlp output filename preset and custom template settings screen. |
| `Views/Tabs/Settings/PostProcessingSettingsView.swift` | Optional final video re-encoding, codec, encoder, and remux settings. |
| `Views/Tabs/Settings/DownloadsTabSettingsView.swift` | Downloads-tab settings screen. |
| `Views/Tabs/Settings/HistorySettingsView.swift` | History settings screen. |
| `Views/Tabs/Settings/LanguageSettingsView.swift` | In-app language picker with a system default and fully translated language choices. |
| `Views/Tabs/Settings/NotificationsSettingsView.swift` | Notification settings screen. |
| `Views/Tabs/Settings/PackageManagerSettingsView.swift` | Package-manager settings screen. |
| `Views/Tabs/Settings/PackagesSettingsView.swift` | Package source and package settings screen. |
| `Views/Tabs/Settings/PluginsSettingsView.swift` | yt-dlp plugin list, file and link import, and delete screen for Documents/Plugins. |
| `Views/Tabs/Settings/ShareSheetSettingsView.swift` | Incoming share behavior and picker-button settings screen. |
| `Views/Tabs/Settings/StorageSettingsView.swift` | Storage settings screen. |
| `Views/Tabs/Settings/UseInterfaceSettingsView.swift` | Interface-use settings screen. |
| `Views/Tabs/Settings/about.swift` | About screen. |

### Services

| Path | Purpose |
| --- | --- |
| `Services/Background/BackgroundDownloadTask.swift` | Keeps downloads running in the background with iOS 26 continued processing tasks or UIKit background time. |
| `Services/Background/IPABackgroundPatcher.swift` | Adds a background task identifier to an .ipa's Info.plist without touching other archive entries. |
| `Services/Background/InstalledAppExporter.swift` | Packages the installed app bundle into a patched .ipa with Palladium's original bundle IDs. |
| `Services/Background/PatchedIPABuilder.swift` | Downloads the latest stable release and patches it for the bundle ID this install runs with. |
| `Services/Background/SilentAudioKeepAlive.swift` | Plays silent audio to keep downloads running where background tasks are unavailable, such as LiveContainer. |
| `Services/Cookies/NetscapeCookieExporter.swift` | Converts browser cookies into Netscape cookie-file records. |
| `Services/Debug/DeveloperDiagnostics.swift` | Debug-only version probes and framework checks for the developer menu. |
| `Services/FFmpeg/SwiftFFmpegBridge.swift` | Swift interface to bundled FFmpeg functionality. |
| `Services/QuickJS/` | Bounded JavaScript evaluation and the Foundation JSON bridge callable from Python. |
| `Services/Logging/ConsoleLogStore.swift` | Store backing the in-app console. |
| `Services/Plugins/YTDLPPluginLibrary.swift` | Lists, validates, imports from files, links, or GitHub repositories, unpacks source archives, and deletes yt-dlp plugins in Documents/Plugins. |
| `Services/Media/GalleryVideoThumbnailLoader.swift` | Cached remote video previews using metadata thumbnails or generated frames. |
| `Services/Shortcuts/ShortcutDownloadRequestStore.swift` | Transfers download requests from App Shortcuts into the app. |
| `Services/Shortcuts/BackgroundShortcutDownloader.swift` | Runs shortcut downloads without the app UI and logs them to Logs/background-shortcut.log. |
| `Services/Python/PythonFlowRunner.swift` | Runs bundled Python flows from Swift. |
| `Services/Python/PythonScripts.swift` | Locates and prepares bundled Python scripts. |
| `Services/Python/yt_dlp_flow.py` | Python flow that invokes yt-dlp for downloads. |
| `Services/Python/palladium_ytdlp/__init__.py` | Python package marker and exports. |
| `Services/Python/palladium_ytdlp/args.py` | Builds yt-dlp command arguments, including final video conversion overrides. |
| `Services/Python/palladium_ytdlp/diagnostics.py` | Debug menu probes for Python, curl-cffi, and the FFmpeg and QuickJS bridges. |
| `Services/Python/palladium_ytdlp/entrypoints.py` | Stable public Python entry point facade used by Swift. |
| `Services/Python/palladium_ytdlp/ffmpeg_bridge.py` | Connects Python download work to FFmpeg. |
| `Services/Python/palladium_ytdlp/files.py` | Download file and path helpers. |
| `Services/Python/palladium_ytdlp/gallery.py` | gallery-dl installation, resolution, and download flows. |
| `Services/Python/palladium_ytdlp/maintenance.py` | Python runtime package maintenance flow. |
| `Services/Python/palladium_ytdlp/packages.py` | Python package installation and source helpers. |
| `Services/Python/palladium_ytdlp/patching.py` | EJS solver script patcher and patch mode dispatcher. |
| `Services/Python/palladium_ytdlp/plugins.py` | yt-dlp plugin folder arguments and plugin import cache resets between runs. |
| `Services/Python/palladium_ytdlp/quickjs_bridge.py` | Embedded QuickJS runtime detection, evaluation, and scoped yt-dlp provider hooks. |
| `Services/Python/palladium_ytdlp/runtime.py` | Runtime reset, module invalidation, and cancellation helpers. |
| `Services/Python/palladium_ytdlp/shared.py` | Shared Python helpers and constants. |
| `Services/Python/palladium_ytdlp/video_conversion.py` | Final video codec, encoder, and quality settings mapped to FFmpeg arguments. |
| `Services/Python/palladium_ytdlp/webkit_jsi.py` | WebKit JavaScript integration used by yt-dlp. |
| `Services/Python/palladium_ytdlp/ytdlp.py` | yt-dlp download flow and playlist progress tracking. |

### Resources

| Path | Purpose |
| --- | --- |
| `Resources/Assets.xcassets/Contents.json` | Asset catalog metadata. |
| `Resources/Assets.xcassets/AccentColor.colorset/Contents.json` | Accent color definition. |
| `Resources/Assets.xcassets/palladium_dark.imageset/Contents.json` | Dark logo metadata. |
| `Resources/Assets.xcassets/palladium_dark.imageset/palladium_dark.png` | Dark logo image. |
| `Resources/Assets.xcassets/palladium_light.imageset/Contents.json` | Light logo metadata. |
| `Resources/Assets.xcassets/palladium_light.imageset/palladium_light.png` | Light logo image. |
| `Resources/Localizable.xcstrings` | Localized app strings. |
| `Resources/Palladium.icon` | Icon Composer app icon. |

## Share Extension: `ShareExtension/`

| Path | Purpose |
| --- | --- |
| `ShareViewController.swift` | Receives shared URLs and forwards them to Palladium. |
| `Info.plist` | Share extension bundle metadata. |
| `ShareExtension.entitlements` | Share extension signing capabilities and app-group access. |
| `Base.lproj/MainInterface.storyboard` | Share extension interface definition. |

## Tests

| Path | Purpose |
| --- | --- |
| `scripts/test_quickjs_runtime.py` | Offline native QuickJS and real yt-dlp/EJS integration tests on arm64 macOS. |
| `scripts/fixtures/quickjs_player.js` | Synthetic player fixture for EJS preprocessing and signature/n challenge tests. |
| `scripts/python_tests/test_quickjs_bridge.py` | Bridge error handling, response ownership, cancellation, and default option tests. |
| `scripts/swift_tests/QuickJSBridgeTests.swift` | App-hosted bridge export, staging, and evaluation tests. |
| `scripts/test_format_resolution.py` | Offline yt-dlp integration tests for format resolution, link previews, codec-aware conversion, and output paths. |
| `scripts/test_plugin_loading.py` | Offline yt-dlp integration tests for zip plugins being added, replaced, and removed between runs. |
| `scripts/python_tests/test_plugins.py` | Plugin folder arguments, change detection, and plugin import cache reset tests. |
| `scripts/python_tests/test_output_templates.py` | Filename preset selection and output-argument priority tests. |
| `scripts/python_tests/test_post_processing.py` | Conversion override, codec and encoder resolution, stream-copy, and audio extraction tests. |
| `scripts/python_tests/test_sponsorblock.py` | SponsorBlock removal argument, preset skipping, and user override tests. |
| `scripts/python_tests/test_embed_subtitles.py` | Subtitle embedding arguments, preset skipping, and audio extraction tests. |
| `scripts/python_tests/test_package_index.py` | Package index URL parsing and pip `--index-url` argument tests. |
| `scripts/python_tests/test_staged_scripts.py` | Checks every Python package module is staged by `PythonScripts.swift`. |
| `scripts/swift_tests/PostProcessingPreferencesTests.swift` | Video conversion defaults, codec and encoder resolution, and persistence. |
| `scripts/swift_tests/LinkHistoryTests.swift` | Link history ordering, limit, and title parsing tests. |
| `scripts/swift_tests/LinkPreviewTests.swift` | Link preview link and typing checks, history matching, duration formatting, and payload decoding. |
| `scripts/swift_tests/AppLanguageSettingsTests.swift` | Language persistence, regional matching, English fallback, and view invalidation. |
| `scripts/swift_tests/DeveloperDiagnosticsTests.swift` | Native FFmpeg encode and probe smoke test through the developer diagnostics. |
| `scripts/swift_tests/BackgroundDownloadProgressTests.swift` | Background download stream ordering, side-file, processing, and playlist progress tests. |
| `scripts/swift_tests/BackgroundDownloadTaskTests.swift` | Stalled-progress heartbeat tests that keep progress below complete. |
| `scripts/swift_tests/DownloadServiceDomainTests.swift` | Saved-download service-domain canonicalization tests. |
| `scripts/swift_tests/AutoPastePolicyTests.swift` | Link field clearing tests after downloads. |
| `scripts/swift_tests/ClipboardLinkDetectorTests.swift` | Clipboard text link detection tests for auto paste downloads. |
| `scripts/swift_tests/WebsiteArgumentRuleTests.swift` | Website argument rule matching priority, normalization, and persistence tests. |
| `scripts/swift_tests/DownloadQueueTests.swift` | Download queue parsing, state transition, ordering, and persistence tests. |
| `scripts/swift_tests/YTDLPFormatTests.swift` | Resolved format selection, Photos compatibility, and exact download argument tests. |
| `scripts/swift_tests/IPABackgroundPatcherTests.swift` | .ipa Info.plist patching, already-patched detection, and archive preservation tests. |
| `scripts/swift_tests/InstalledAppExporterTests.swift` | Installed-bundle .ipa layout, permissions, plist patching, and original bundle ID tests. |
| `scripts/swift_tests/DownloadRunFolderTests.swift` | Link-based run folder names and Temp cleanup that keeps the current run folder tests. |
| `scripts/swift_tests/SavedDownloadLocationTests.swift` | Saved-files folder defaults, chosen folder bookmarks, persistence, reset, and unavailable fallback tests. |
| `scripts/swift_tests/PackageActivityLineTests.swift` | Package install step parsing tests for the update overlay. |
| `scripts/swift_tests/YTDLPPluginLibraryTests.swift` | Plugin archive and folder detection, file, link, and GitHub repository import, source archive unpacking, and replacement tests. |
| `scripts/swift_tests/PackageIndexMirrorTests.swift` | Package index mirror defaults and custom URL validation tests. |

## Other Files and Directories

| Path | Purpose |
| --- | --- |
| `docs/ALLOWLISTS.md` | Legacy URL allowlist instructions for versions earlier than 1.3.2. |
| `docs/BUILD.md` | Local dependency setup and Xcode build instructions. |
| `docs/STRUCTURE.md` | This project map. |
| `privacy-manifests/python/_hashlib.xcprivacy` | Required-reason API declaration for Python's hashlib module. |
| `privacy-manifests/python/_ssl.xcprivacy` | Required-reason API declaration for Python's SSL module. |
| `LICENSE` | GPLv3 terms. |
| `Frameworks/QuickJS/` | Manually downloaded QuickJS-NG engine sources; required to build and intentionally untracked. |
| `Frameworks/Python.xcframework` | Locally installed Python runtime; required to build and intentionally untracked. |
| `Frameworks/SwiftFFmpeg-iOS` | Locally installed SwiftFFmpeg package and FFmpeg framework; required to build and intentionally untracked. |
| `Frameworks/SwiftCurlCffi-iOS` | Locally installed Swift package containing the iOS curl-cffi payload; required to build and intentionally untracked. |

## Typical Change Locations

- Download behavior: start with `Palladium/Views/ContentView+DownloadFlow.swift` and `Palladium/Services/Python/yt_dlp_flow.py`.
- yt-dlp options or package behavior: use `Palladium/Services/Python/palladium_ytdlp/`.
- UI screens: use `Palladium/Views/Tabs/`; settings screens are in `Palladium/Views/Tabs/Settings/`.
- Persistent app settings and models: use `Palladium/Models/` and `Palladium/Views/ContentView+Preferences.swift`.
- Build dependencies or build phases: use `docs/BUILD.md`, `scripts/install_python_runtime.sh`, and `Palladium.xcodeproj/project.pbxproj`.
