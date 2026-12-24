"""Packs the pictures of bake_photos.gd into art/photos.

python tools/bake_photos.py FOLDER   (needs Pillow)
"""
import sys
from pathlib import Path
from PIL import Image

source = Path(sys.argv[1])
target = Path(__file__).resolve().parent.parent / "art" / "photos"
target.mkdir(parents=True, exist_ok=True)
total = 0
for path in sorted(source.glob("*.png")):
    picture = Image.open(path).convert("RGB")
    # Places that are out of focus need neither size nor quality.
    soft = path.stem.startswith("half_")
    picture = picture.resize((640, 360) if soft else (960, 540), Image.LANCZOS)
    out = target / (path.stem + ".webp")
    picture.save(out, "WEBP", quality=80 if soft else 74, method=6)
    total += out.stat().st_size
print(f"{len(list(target.glob('*.webp')))} pictures, {total / 1e6:.2f} MB")
