#!/usr/bin/env python3
"""Import settings for generated 3D textures: mipmaps on, no silent recompression."""
import glob
import os
import re

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
BADGES = ["*.svg", "flags/*.png"]
DATA = ["sponsors_*", "backdrop_soft", "menu_*", "turf", "leaves", "cloth", "prints", "crowd", "boards", "athlete/kit", "athlete/head_masks", "athlete/head_detail", "athlete/head_fields", "athlete/head_ink", "athlete/arm_ink", "athlete/strands"]
COLOUR = ["athlete/head_light", "athlete/head_mature", "athlete/head_olive", "athlete/head_dark", "athlete/head_deep", "athlete/hair_*", "athlete/limbs_*", "ground/turf_photo", "ground/earth", "ground/building"]
# Small lettering inside the badges and smooth skies need the better of the two block formats.
SHARP = ["club_marks"]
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


for names, mode in ((DATA, 0), (COLOUR, 2), (SHARP, 2), (SKIES, 1)):
    for name in names:
        for path in glob.glob(os.path.join(ROOT, "art", name + ".*")):
            if path.endswith((".png", ".webp")) and os.path.exists(path + ".import"):
                write(path, mode, names is SHARP, 0.95 if "normal" in path else 0.92 if names is SKIES else 0.7)
for name in BADGES:
    for path in glob.glob(os.path.join(ROOT, "art", name)):
        if os.path.exists(path + ".import"):
            write(path, 0)
