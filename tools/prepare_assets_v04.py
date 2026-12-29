"""Restore the verified v0.4 ready-made assets from the official release archive.

Usage: python3 tools/prepare_assets.py --archive /path/to/source.zip
The package contains original assets and CC0 derivatives. Existing files are
left untouched; the exact full source ZIP can also be opened independently.
"""
from pathlib import Path, PurePosixPath
import argparse
import hashlib
import shutil
import zipfile

EXPECTED = "f2317ab641ab1ff964a55d7dabbc3e985dab41683ff58716c040ab1ff1f126b5"
root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--archive", required=True, type=Path, help="Local verified v0.4 Godot source ZIP from GitHub Releases")
args = parser.parse_args()
with args.archive.open("rb") as f:
    h = hashlib.sha256()
    for chunk in iter(lambda: f.read(1024 * 1024), b""):
        h.update(chunk)
if h.hexdigest() != EXPECTED:
    raise SystemExit("Incorrect archive SHA-256. Download the official v0.4 Godot-source ZIP.")
restored = 0
with zipfile.ZipFile(args.archive) as z:
    for info in z.infolist():
        path = PurePosixPath(info.filename)
        if info.is_dir() or path.is_absolute() or ".." in path.parts or path.parts[:2] != ("project", "art"):
            continue
        target = root.joinpath(*path.parts)
        if target.exists():
            continue
        target.parent.mkdir(parents=True, exist_ok=True)
        with z.open(info) as source, target.open("xb") as dest:
            shutil.copyfileobj(source, dest)
        restored += 1
print(f"Restored {restored} missing resources. Open project/project.godot in Godot 4.8.")
