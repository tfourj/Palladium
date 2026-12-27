"""Build the experimental Windows client from the Windows directory."""
from pathlib import Path
import shutil
import subprocess
import sys
import venv

root = Path(__file__).resolve().parent
runtime = root / "runtime"
python = runtime / "Scripts" / "python.exe"


def run(*args):
    subprocess.run(args, cwd=root, check=True)


if __name__ == "__main__":
    if sys.platform != "win32" or sys.version_info[:2] != (3, 12):
        sys.exit("Use Python 3.12 on Windows x64.")
    if not python.exists():
        venv.create(runtime, with_pip=True)
    run(python, "-I", "-m", "pip", "install", "--only-binary=:all:", "-r", "requirements.txt")
    tools = runtime / "tools"
    tools.mkdir(exist_ok=True)
    binaries = runtime / "Lib/site-packages/imageio_ffmpeg/binaries"
    shutil.copyfile(next(binaries.glob("ffmpeg-win-x86_64-*.exe")), tools / "ffmpeg.exe")
    run("dotnet", "publish", "Palladium.csproj", "-c", "Release", "-o", "App", "--disable-build-servers")
    if "--test" in sys.argv:
        run(python, "-I", "-X", "utf8", "test.py")
