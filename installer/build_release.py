"""Build a windowed app and a self-contained setup.exe from an explicit payload."""
import argparse
from pathlib import Path
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build" / "release"
SKILLS = ("automation-mode", "workspace-writing", "trip-planner", "world-monitor-news", "native-projects",
          "pc-control", "web-research", "self-improving", "memory-ops")


def freeze(spec, output):
    subprocess.run([sys.executable, "-m", "PyInstaller", "--noconfirm", "--log-level", "WARN",
                    "--workpath", str(BUILD/"freeze"), "--distpath", str(output), spec], cwd=ROOT, check=True)


def package():
    app = BUILD / "app" / "Nexa"
    temp = BUILD / "payload.pending"
    if not (app / "Nexa.exe").is_file():
        raise FileNotFoundError("Build the application first.")
    with zipfile.ZipFile(temp, "w", zipfile.ZIP_DEFLATED, compresslevel=3) as archive:
        for base in (app/"_internal",):
            for file in sorted(base.rglob("*")):
                if file.is_file() and "__pycache__" not in file.parts:
                    archive.write(file, file.relative_to(app))
        archive.write(app/"Nexa.exe", "Nexa.exe")
        for rel in ("assets/nexa_logo.ico", "assets/nexa_logo.png", "assets/nexa_squishy.cur",
                    "models/keywords.txt", "models/kws/tokens.txt", "models/kws/bpe.model"):
            archive.write(ROOT/rel, rel)
        for component in ("encoder", "decoder", "joiner"):
            model, = (ROOT/"models"/"kws").glob(component+"*.int8.onnx")
            archive.write(model, model.relative_to(ROOT))
        for skill in SKILLS:
            rel = Path("skills")/skill/"SKILL.md"
            archive.write(ROOT/rel, rel)
        archive.write(ROOT/"installer"/"defaults.json", "config.json")
    temp.replace(BUILD/"payload.zip")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reuse-app", action="store_true", help="Package the existing frozen app from build/release/app")
    args = parser.parse_args()
    if not args.reuse_app:
        freeze("Nexa.spec", BUILD/"app")
    package()
    stage = BUILD/"installer"
    freeze("Nexa_V1_Setup.spec", stage)
    exe = stage/"setup.exe"
    subprocess.run([str(exe), "--verify-payload"], check=True, timeout=360)
    output = ROOT/"dist"/"setup.exe"
    output.parent.mkdir(exist_ok=True)
    exe.replace(output)
    print(f"Verified {output}")
