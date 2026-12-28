"""Build the local universal Mac apps with the matching Godot export template."""
import os
import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.getenv("GODOT", "/Applications/Godot.app/Contents/MacOS/Godot")


def run_godot(*args):
    result = subprocess.run([GODOT, "--headless", "--path", str(ROOT/"game"), *args],
                            text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    print(result.stdout, flush=True)
    if result.returncode or "ERROR:" in result.stdout:
        raise SystemExit("Godot export failed")


def main():
    dist = ROOT/"build"
    dist.mkdir(exist_ok=True)
    run_godot("--import", "--quiet")
    with TemporaryDirectory(dir=dist) as stage:
        for preset, name in (("macOS", "Tidewake.app"),
                             ("macOS Prologue", "Tidewake-Prologue.app"),
                             ("macOS Biomes", "Tidewake-Biomes.app"),
                             ("macOS Ocean", "Tidewake-Ocean.app"),
                             ("macOS Arsenal", "Tidewake-Arsenal.app"),
                             ("macOS Trial", "Tidewake-Trial.app"),
                             ("macOS Cabin", "Tidewake-Cabin.app"),
                             ("macOS Gear", "Tidewake-Gear.app"),
                             ("macOS Mining", "Tidewake-Mining.app")):
            app = Path(stage)/name
            run_godot("--export-release", preset, str(app), "--quiet")
            resources = app/"Contents"/"Resources"
            if not list(resources.glob("*.pck")):
                raise SystemExit(f"Missing resource pack: {name}")
            shutil.copytree(ROOT/"notices", resources/"notices")
            subprocess.run(["codesign", "--force", "--sign", "-", "--timestamp=none", app], check=True)
            subprocess.run(["codesign", "--verify", "--deep", "--strict", app], check=True)
            dest = dist/name
            previous = Path(stage)/("previous-"+name)
            if dest.exists():
                dest.rename(previous)
            try:
                app.rename(dest)
            except OSError:
                if previous.exists():
                    previous.rename(dest)
                raise
            print(dest, flush=True)


if __name__ == "__main__":
    main()
