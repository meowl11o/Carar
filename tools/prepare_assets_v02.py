"""Regenerate the original My Spring Carar assets from tracked source on Linux.
Requires Python 3, numpy, scipy, Pillow, DejaVu fonts. No network downloads.
Release source archive already contains finished assets; this step is only
needed for a source-only Git checkout."""
from pathlib import Path
import shutil
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
art = root / "project" / "art"
art.mkdir(parents=True, exist_ok=True)
fonts = Path("/usr/share/fonts/truetype/dejavu")
for src, dst in [("DejaVuSans.ttf", "body.ttf"), ("DejaVuSans-Bold.ttf", "display.ttf")]:
    f = fonts / src
    if not f.exists():
        raise SystemExit("Install fonts-dejavu-core before generating assets.")
    shutil.copyfile(f, art / dst)
shutil.copyfile(root / "licenses" / "DejaVu.txt", art / "FONT-LICENSE.txt")
# Preserve exact layout/instance data tracked from the verified release.
layout = {p: p.read_bytes() for p in (art / name for name in
          ("colliders.json", "routes.json", "instances.json")) if p.exists()}
for script in ("world.py", "car.py", "sfx.py", "car_v2.py", "district_v2.py", "foliage_v2.py"):
    subprocess.run([sys.executable, str(root / "tools" / script)], cwd=root, check=True)
for path, data in layout.items():
    path.write_bytes(data)
print("Assets available. Import project/project.godot in Godot 4.8.")
