"""Run one queue entry. Rust reads '@ N' lines as percentage updates."""
import os
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile

tools = Path(__file__).resolve().parent / "runtime/tools"
os.environ["PATH"] = str(tools) + os.pathsep + os.environ["PATH"]


def progress(event):
    total = event.get("total_bytes") or event.get("total_bytes_estimate")
    if event["status"] == "downloading" and total:
        print("@", round(100 * event.get("downloaded_bytes", 0) / total), flush=True)


def mute(path):
    original = Path(path)
    with tempfile.TemporaryDirectory(dir=original.parent) as temp:
        output = Path(temp) / ("silent" + original.suffix)
        subprocess.run([
            tools / "ffmpeg.exe", "-nostdin", "-v", "error", "-i", original,
            "-map", "0:v:0", "-c", "copy", "-an", output,
        ], check=True)
        os.replace(output, original)


def main(mode, height, fmt, subs, cover, playlist, folder, cookies, url):
    Path(folder).mkdir(parents=True, exist_ok=True)
    if mode == "Galerie":
        sys.argv = ["gallery-dl", "--config-ignore", "-d", folder]
        if cookies:
            sys.argv.extend(["--cookies", cookies])
        sys.argv.extend(["--", url])
        runpy.run_module("gallery_dl", run_name="__main__")
        return

    import yt_dlp

    limit = "" if height == "Beste" else f"[height<=?{height}]"
    formats = {
        "Video": f"bv{limit}+ba/b{limit}",
        "Audio": "ba/b",
        "Stumm": f"bv{limit}/b{limit}",
    }
    options = {
        "format": formats[mode],
        "paths": {"home": folder},
        "outtmpl": {"default": f"%(title).120B [%(id)s] - {mode}.%(ext)s"},
        "windowsfilenames": True,
        "noplaylist": playlist != "1",
        "ffmpeg_location": str(tools),
        "writesubtitles": subs == "1",
        "subtitleslangs": ["de", "en"],
        "writethumbnail": cover == "1",
        "cookiefile": cookies or None,
        "overwrites": False,
        "progress_with_newline": True,
        "progress_hooks": [progress],
    }
    node = Path(os.environ.get("ProgramFiles", "C:/Program Files")) / "nodejs/node.exe"
    if node.is_file():
        options["js_runtimes"] = {"node": {"path": str(node)}}
    if mode == "Audio":
        options["postprocessors"] = [{
            "key": "FFmpegExtractAudio", "preferredcodec": fmt, "preferredquality": "192",
        }]
    if mode == "Stumm":
        options["post_hooks"] = [mute]
    with yt_dlp.YoutubeDL(options) as client:
        return client.download([url])


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
