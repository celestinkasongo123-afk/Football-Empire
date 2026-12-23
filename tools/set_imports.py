#!/usr/bin/env python3
"""Import settings for generated 3D textures: mipmaps on, no silent recompression."""
import glob
import os
import re

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
DATA = ["backdrop", "backdrop_soft", "menu_*", "turf", "leaves", "cloth", "prints", "crowd", "boards", "athlete/kit", "athlete/head_masks", "athlete/head_detail", "athlete/strands"]
COLOUR = ["athlete/head_light", "athlete/head_mature", "athlete/head_olive", "athlete/head_dark", "athlete/head_deep", "athlete/hair_*", "athlete/limbs_*"]


def write(path, mode):
    file = path + ".import"
    text = open(file).read()
    text = re.sub(r"compress/mode=\d", f"compress/mode={mode}", text)
    text = re.sub(r"mipmaps/generate=\w+", "mipmaps/generate=true", text)
    text = re.sub(r"detect_3d/compress_to=\d", "detect_3d/compress_to=0", text)
    open(file, "w").write(text)


for names, mode in ((DATA, 0), (COLOUR, 2)):
    for name in names:
        for path in glob.glob(os.path.join(ROOT, "art", name + ".*")):
            if path.endswith((".png", ".webp")) and os.path.exists(path + ".import"):
                write(path, mode)
