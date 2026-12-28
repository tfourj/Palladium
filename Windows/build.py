"""Build the Rust/Rune preview in Windows/App. Run with CPython 3.12 x64."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import venv

root = Path(__file__).resolve().parent
runtime = root / "runtime"
python = runtime / "Scripts/python.exe"


def run(*args):
    subprocess.run(args, cwd=root, check=True)


def prepare_effects():
    # Keep only our small shader change in the PR. Cargo resolves the exact
    # Rune checkout from Cargo.lock. Never modify the shared Cargo checkout.
    graph = json.loads(subprocess.check_output(
        ["cargo", "metadata", "--locked", "--format-version", "1"], cwd=root
    ))
    manifest = next(Path(p["manifest_path"]) for p in graph["packages"] if p["name"] == "rune")
    upstream = manifest.parent.parent / "rune-fx/src"
    effects = root / "rune-fx"
    shader = Path("shaders/distort.wgsl")
    source = (upstream / shader).read_text(encoding="utf-8")
    start = source.index("        let bend = i.p0.y")
    end = source.index("        var col = vec3f(bd(srcr", start)
    replacement = (effects / "refraction.wgsl").read_text(encoding="utf-8")
    shutil.copytree(upstream, effects / "src", dirs_exist_ok=True,
                    ignore=shutil.ignore_patterns("*.metallib", "*.spv"))
    (effects / "src" / shader).write_text(source[:start] + replacement + source[end:], encoding="utf-8")


if __name__ == "__main__":
    if sys.platform != "win32" or sys.version_info[:2] != (3, 12) or sys.maxsize < 2**32:
        sys.exit("Use Python 3.12 on Windows x64.")
    prepare_effects()
    if not python.exists():
        venv.create(runtime, with_pip=True)
    run(python, "-I", "-m", "pip", "install", "-q", "--disable-pip-version-check",
        "--only-binary=:all:", "-r", "requirements.txt")
    tools = runtime / "tools"
    tools.mkdir(exist_ok=True)
    binaries = runtime / "Lib/site-packages/imageio_ffmpeg/binaries"
    shutil.copyfile(next(binaries.glob("ffmpeg-win-x86_64-*.exe")), tools / "ffmpeg.exe")
    run("cargo", "build", "--release", "--locked", "--target-dir", "target", "--quiet")
    app = root / "App"
    app.mkdir(exist_ok=True)
    shutil.copyfile(root / "target/release/Palladium.exe", app / "Palladium.exe")
    if "--test" in sys.argv:
        run(python, "-I", "-X", "utf8", "smoke.py")
