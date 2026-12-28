# Palladium for Windows · experimental

This desktop client uses Rust and [Rune](https://github.com/anomalyco/rune) for the UI, queue, settings and cancellation. A local Python worker uses yt-dlp and gallery-dl. FFmpeg handles audio conversion and silent video. The Windows build shares the iOS logo and has its own build process.

<img src="assets/preview.png" width="320" alt="The German download screen showing the four media modes and navigation bar">

## Build and run

Use a Windows x64 checkout of this repository, including the original Palladium assets. Install the following tools.

- Stable Rust for x86_64-pc-windows-msvc with Cargo (tested with Rust 1.100.1)
- Visual Studio C++ Build Tools and a Windows 10 or 11 SDK containing rc.exe
- CPython 3.12 x64 with venv and pip

From the Windows directory run

```powershell
py -3.12 build.py --test
.\App\Palladium.exe
```

The first build needs network access to GitHub, crates.io and PyPI. The script resolves Rune from Cargo.lock, prepares the shader, creates a local virtual environment under runtime, installs wheels and copies FFmpeg from imageio-ffmpeg. It then builds the release executable and copies it into App. Keep App, worker.py and runtime together in the Windows directory. Rebuild the environment after moving the checkout. The executable has an embedded Windows icon. There is no signed installer.

The optional `--test` flag serves a synthetic clip and the repository logo on loopback. A Rust integration test launches the same worker as the app in each mode. The Python harness checks the resulting streams with FFmpeg and compares the downloaded image byte for byte. It does not contact external media sites.

## Use

The current UI is in German. Paste an HTTP(S) link, choose Video, Stumm (silent), Audio or Galerie and click Herunterladen. Additional URLs join a sequential queue. Weitere Optionen controls maximum height, audio format, German and English subtitles, thumbnails and playlist handling where supported. The clock shows up to 25 links from this session. Downloads lists up to 500 recent files from the chosen folder.

Settings live in `%LOCALAPPDATA%\PalladiumWindows\settings.txt`. A Netscape cookie file is optional and its path is kept in memory for the session. Use a copy since downloaders may update the file. URLs and paths can appear in the console and worker arguments. Closing the window stops active work and discards queued jobs.

The preview does not include integrated login, plugin management or an updater. Some extractors require additional tools. The worker detects Node.js at its default Windows location. There is no separate ffprobe executable.

## Renderer and attribution

- [Rune revision fe9b5cf](https://github.com/anomalyco/rune/tree/fe9b5cfd5409a32d66958d3ecad4645197ae2c75) supplies the window, layout, springs and GPU renderer. The compositor adapts its showreel example under the [MIT license](rune-fx/LICENSE).
- The build copies the pinned rune-fx sources into the ignored rune-fx/src directory, then replaces only the lens sampling block with [refraction.wgsl](rune-fx/refraction.wgsl). The shared Cargo checkout remains untouched.
- The WGSL code adapts edge refraction, magnification and color separation from [LiquidGlass content.sksl](https://github.com/shayann07/liquidglass/blob/4a71394804dcc39130c6b8386f7e4f2a06d36094/ports/skia/shaders/content.sksl). See [Apache 2.0 notices](LiquidGlass-NOTICE.txt). Rune handles motion. The effect samples the rendered bar and its labels together.

After preparing the project with build.py, developers can render the scripted drag sequence using `cargo run --release --locked --features rune/tooling -- --script drag.json --out frames --frames 132 --fps 60 --scale 1`.
