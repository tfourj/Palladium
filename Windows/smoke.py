"""Exercise Rust queue workers using temporary files and loopback HTTP."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import threading

ROOT = Path(__file__).resolve().parent
FFMPEG = ROOT / "runtime/tools/ffmpeg.exe"
LOGO = ROOT / "../Palladium/Resources/Assets.xcassets/palladium_dark.imageset/palladium_dark.png"


def check_media(tmp):
    for mode, ext in (("Video", "mp4"), ("Audio", "mp3"), ("Stumm", "mp4"), ("Galerie", "png")):
        path, = (tmp / mode).rglob("*." + ext)
        if mode == "Galerie":
            if path.read_bytes() != (tmp / "sample.png").read_bytes():
                raise RuntimeError("Gallery image changed")
        else:
            for stream, expected in (("a", mode != "Stumm"), ("v", mode != "Audio")):
                result = subprocess.run([
                    FFMPEG, "-nostdin", "-v", "error", "-i", path, "-map", f"0:{stream}:0",
                    "-f", "null", "-",
                ], capture_output=True)
                if (result.returncode == 0) != expected:
                    raise RuntimeError(f"{mode}: unexpected stream {stream}: {result.stderr!r}")
        print(mode, "OK")


def run(tmp):
    shutil.copy(LOGO, tmp / "sample.png")
    subprocess.run([
        FFMPEG, "-nostdin", "-v", "error", "-f", "lavfi", "-i", "color=blue:s=320x240:d=1",
        "-f", "lavfi", "-i", "sine=frequency=440:duration=1", tmp / "sample.mp4",
    ], check=True)
    handler = partial(SimpleHTTPRequestHandler, directory=str(tmp))
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        env = dict(os.environ, PALLADIUM_TEST_PORT=str(server.server_port), PALLADIUM_TEST_DIR=str(tmp))
        try:
            subprocess.run([
                "cargo", "test", "--release", "--locked", "--offline", "--target-dir", "target",
                "tests::local_media", "--", "--ignored", "--exact",
            ], cwd=ROOT, env=env, check=True)
        finally:
            server.shutdown()
    check_media(tmp)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as work:
        run(Path(work))
