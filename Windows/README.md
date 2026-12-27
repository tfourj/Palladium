# Palladium for Windows (experimental)

This standalone WPF client follows the iOS download screen and reuses the repository's logo. The UI is currently in German. It has a separate Python worker and does not change the iOS app or its release process.

## Build and test

Install the .NET 10 SDK and CPython 3.12 (both Windows x64, with pip). From this directory run:

    py -3.12 build.py --test

The script creates a local virtual environment under `runtime`, installs binary wheels from PyPI, copies the FFmpeg executable supplied by imageio-ffmpeg, and publishes the app to `App`. Omit `--test` to skip the smoke test. Keep the checkout and Python installation in place. Start `App/Palladium.exe` after building. This is a source build, not a portable release.

The smoke test serves synthetic media and the project's logo over loopback. It checks streams in video, silent video and MP3 output, exercises gallery-dl, then queues an MP4 and a PNG through the WPF window and compares the saved bytes. The window opens briefly. No third-party media site is needed to run the test.

## Scope

- Paste an HTTP(S) URL, pick Video, Stumm (silent), Audio or Galerie, then select Herunterladen. More links can be queued during a download.
- Quality limits, subtitle and thumbnail downloads depend on the extractor. The playlist switch controls yt-dlp's single-video preference for links that include a playlist.
- The clock shows up to 25 recent links for this session. Downloads lists up to 500 recent files in the chosen directory.
- Settings are stored under %LOCALAPPDATA%/PalladiumWindows. The optional Netscape cookie file is selected per session and may be updated by the downloader. Use a disposable copy. URLs and paths can appear in the console and worker arguments.
- Closing the window stops active work and discards pending items. There is no package manager, plugin UI, integrated login, localization system or signed installer yet. Node.js at its default Windows location is optional for yt-dlp. No separate ffprobe is included.
