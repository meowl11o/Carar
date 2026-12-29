"""Restore exact ready-made v1.0.1 assets from the verified release archive.

Usage: python3 tools/prepare_assets.py --archive /path/to/source.zip
The package contains original assets and CC0 derivatives. Existing text files
are preserved. A clean clone is recommended; --refresh-assets explicitly
replaces differing generated binary resources in an upgrade.
"""
from pathlib import Path, PurePosixPath
import argparse
import hashlib
import shutil
import zipfile
import zlib

EXPECTED = "c0a06423e1fbfca814b0305a16ce776a3dc8ce62f86e1856fe45f4bfe967b6fc"
root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--archive", required=True, type=Path, help="Local verified v1.0.1 Godot source ZIP from GitHub Releases")
parser.add_argument("--refresh-assets", action="store_true", help="Replace differing prepared binary assets; back up local custom assets first")
args = parser.parse_args()
with args.archive.open("rb") as f:
    h = hashlib.sha256()
    for chunk in iter(lambda: f.read(1024 * 1024), b""):
        h.update(chunk)
if h.hexdigest() != EXPECTED:
    raise SystemExit("Incorrect archive SHA-256. Download the official v1.0.1 Godot-source ZIP.")

def matches(target, info):
    if target.stat().st_size != info.file_size:
        return False
    crc = 0
    with target.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            crc = zlib.crc32(chunk, crc)
    return (crc & 0xFFFFFFFF) == info.CRC

generated_suffixes = {".glb", ".png", ".jpg", ".jpeg", ".wav", ".ogg", ".ttf", ".hdr", ".import"}
restored = refreshed = 0
mismatches = []
with zipfile.ZipFile(args.archive) as z:
    for info in z.infolist():
        path = PurePosixPath(info.filename)
        if info.is_dir() or path.is_absolute() or ".." in path.parts or path.parts[:2] != ("project", "art"):
            continue
        target = root.joinpath(*path.parts)
        if target.exists():
            if matches(target, info):
                continue
            if not args.refresh_assets or path.suffix not in generated_suffixes:
                mismatches.append(str(path))
                continue
            temp = target.with_name(target.name + ".carar-v101.tmp")
            with z.open(info) as source, temp.open("xb") as dest:
                shutil.copyfileobj(source, dest)
            temp.replace(target)
            refreshed += 1
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            with z.open(info) as source, target.open("xb") as dest:
                shutil.copyfileobj(source, dest)
            restored += 1
print(f"Restored {restored} missing resources; refreshed {refreshed}.")
if mismatches:
    print("Existing files differ from v1.0.1:")
    print("\n".join(mismatches))
    raise SystemExit("Use a clean clone, or --refresh-assets for generated binary assets after backing up custom work. Existing source text was not overwritten.")
print("Open project/project.godot in Godot 4.8.")


