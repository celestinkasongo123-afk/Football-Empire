#!/usr/bin/env python3
"""Import settings for generated 3D textures: mipmaps on, no silent recompression."""
import glob
import os
import re

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
BADGES = ["*.svg", "flags/*.png"]
DATA = ["backdrop_soft", "turf", "leaves", "cloth", "prints", "crowd", "boards", "athlete/kit", "athlete/head_masks", "athlete/head_detail", "athlete/head_fields", "athlete/head_ink", "athlete/arm_ink", "athlete/groom"]
COLOUR = ["ground/turf_photo", "ground/earth"]
# Large sheets of small drawings. Block formats blur their lettering and take twice the room in the download.
SHEETS = {"club_marks": 0.74, "menu_cup": 0.76, "menu_great": 0.76, "menu_practice": 0.93, "sponsors_*": 0.82, "sets/tile_*": 0.8, "sets/props": 0.74,
          "athlete/head_light": 0.88, "athlete/head_mature": 0.88, "athlete/head_olive": 0.88, "athlete/head_dark": 0.88, "athlete/head_deep": 0.88, "athlete/limbs_*": 0.88, "ground/building": 0.85}
# Large pictures of which only one is in memory at a time. Small on disk, full quality there.
# The turf relief is lossy at the source already, a second careful pass costs nothing visible.
SKIES = ["sky/*", "backdrop", "matchday", "ground/turf_normal"]


def write(path, mode, fine=False, quality=0.7):
    file = path + ".import"
    text = open(file).read()
    text = re.sub(r"compress/mode=\d", f"compress/mode={mode}", text)
    text = re.sub(r"compress/high_quality=\w+", f"compress/high_quality={str(fine).lower()}", text)
    text = re.sub(r"compress/lossy_quality=[\d.]+", f"compress/lossy_quality={quality}", text)
    text = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", text)
    text = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", text)
    open(file, "w").write(text)


for names, mode in ((DATA, 0), (COLOUR, 2), (SHEETS, 1), (SKIES, 1)):
    for name in names:
        for path in glob.glob(os.path.join(ROOT, "art", name + ".*")):
            if path.endswith((".png", ".webp")) and os.path.exists(path + ".import"):
                write(path, mode, False, SHEETS[name] if names is SHEETS else 0.95 if "normal" in path else 0.86 if names is SKIES else 0.7)
# The baked light of film sets is smooth and needs neither small versions nor block formats.
for path in glob.glob(os.path.join(ROOT, "art/sets/*.webp")):
    if not re.search(r"tile_|props", path) and os.path.exists(path + ".import"):
        write(path, 1, False, 0.66 if "/far_" in path else 0.88)
        text = open(path + ".import").read()
        open(path + ".import", "w").write(text.replace("mipmaps/generate=true", "mipmaps/generate=false"))
for name in BADGES:
    for path in glob.glob(os.path.join(ROOT, "art", name)):
        if os.path.exists(path + ".import"):
            write(path, 0)
