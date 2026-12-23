#!/usr/bin/env python3
"""Bakes the photographed ground, building and sky textures (all CC0).

    python tools/bake_ground.py AMBIENTCG_DIR POLYHAVEN_DIR HDR_DIR

AMBIENTCG_DIR holds one folder per material with the unpacked 1K-JPG files
(Grass005, Grass004, Concrete034, Concrete044D), POLYHAVEN_DIR the 1k JPG files of
brown_mud_dry and corrugated_iron_02, HDR_DIR the 4k pure skies. Writes art/ground/*.webp
and art/sky/*.webp. Needs numpy, scipy and Pillow.
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parent.parent
SKIES = {"sunny": "kloofendal_48d_partly_cloudy", "overcast": "kloofendal_overcast", "rain": "overcast_soil", "evening": "belfast_sunset", "night": "kloppenheim_02"}


def linear(path):
    v = np.asarray(Image.open(path).convert("RGB"), np.float32) / 255
    return np.where(v <= .04045, v / 12.92, ((v + .055) / 1.055) ** 2.4)


def grey(path):
    return np.asarray(Image.open(path).convert("L").resize((1024, 1024)), np.float32) / 255


def level(v, wide=90):
    """Removes slow brightness changes, which would show as a grid once repeated."""
    slow = np.stack([gaussian_filter(v[..., c], wide, mode="wrap") for c in range(3)], -1) if v.ndim == 3 else gaussian_filter(v, wide, mode="wrap")
    return v / np.maximum(slow, 1e-4)


def save(name, v, quality=90, **more):
    path = ROOT / "art" / name
    path.parent.mkdir(exist_ok=True)
    Image.fromarray((np.clip(v, 0, 1) * 255 + .5).astype(np.uint8)).save(path, quality=quality, method=6, **more)
    print(path.name, path.stat().st_size >> 10, "KB")


def ground(folder, haven):
    a = folder / "Grass005" / "Grass005_1K-JPG_"
    b = folder / "Grass004" / "Grass004_1K-JPG_"
    # Relative to its own mean, so that the shader keeps charge of the green.
    lawn = level(linear(f"{a}Color.jpg"))
    rough = level(linear(f"{b}Color.jpg"))
    mix = lawn * .72 + np.roll(rough, (311, 177), (0, 1)) * .28
    hollow = grey(f"{a}AmbientOcclusion.jpg")
    mix *= (.62 + .38 * hollow / hollow.mean())[..., None]
    save("ground/turf_photo.webp", np.sqrt(np.clip(mix / mix.mean((0, 1)) / 4, 0, 1)), 88)
    n = np.asarray(Image.open(f"{a}NormalGL.jpg").convert("RGB"), np.float32) / 255
    height = grey(f"{a}Displacement.jpg")
    height = (height - height.min()) / (height.max() - height.min())
    save("ground/turf_normal.webp", np.stack([n[..., 0], n[..., 1], height], -1), 88)
    save("ground/earth.webp", np.sqrt(np.clip(level(linear(haven / "brown_mud_dry_diff_1k.jpg"), 140) / 4, 0, 1)), 84)
    wall = level(grey(folder / "Concrete034" / "Concrete034_1K-JPG_Color.jpg"), 160)
    floor = level(grey(folder / "Concrete044D" / "Concrete044D_1K-JPG_Color.jpg"), 160)
    iron = level(grey(haven / "corrugated_iron_02_disp_1k.jpg"), 200) * .55 + level(grey(haven / "corrugated_iron_02_diff_1k.jpg"), 200) * .45
    # Red: cast walls. Green: worn floors. Blue: roof sheets.
    save("ground/building.webp", np.stack([wall, floor, iron], -1) * .5, 88)


def radiance(path, share=.5):
    """The top `share` of an equirectangular Radiance picture."""
    data = path.read_bytes()
    at = data.index(b"\n\n") + 2
    end = data.index(b"\n", at)
    size = data[at:end].split()
    high, wide = int(size[1]), int(size[3])
    at = end + 1
    lines = int(high * share)
    out = np.empty((lines, wide, 4), np.uint8)
    for y in range(lines):
        assert data[at] == 2 and data[at + 1] == 2
        at += 4
        for c in range(4):
            x = 0
            row = bytearray()
            while x < wide:
                n = data[at]
                if n > 128:
                    row += bytes([data[at + 1]]) * (n - 128)
                    x += n - 128
                    at += 2
                else:
                    row += data[at + 1:at + 1 + n]
                    x += n
                    at += n + 1
            out[y, :, c] = np.frombuffer(bytes(row), np.uint8)
    scale = np.ldexp(1.0, out[..., 3].astype(int) - 136).astype(np.float32)
    return out[..., :3] * scale[..., None]


def sky(folder):
    for name, source in SKIES.items():
        v = radiance(folder / f"{source}.hdr")
        v /= np.median(v.max(-1)) * 2.4
        # A soft shoulder keeps the colour of bright clouds near the sun.
        top = v.max(-1, keepdims=True)
        v = v / np.maximum(top, 1e-5) * (1 - np.exp(-top * 1.25))
        v = np.where(v <= .0031308, v * 12.92, 1.055 * np.maximum(v, 1e-6) ** (1 / 2.4) - .055)
        save(f"sky/{name}.webp", v, 84)


if __name__ == "__main__":
    ground(Path(sys.argv[1]), Path(sys.argv[2]))
    if len(sys.argv) > 3: sky(Path(sys.argv[3]))
