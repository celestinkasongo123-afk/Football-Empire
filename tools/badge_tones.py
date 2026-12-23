#!/usr/bin/env python3
"""Lists the club badges that vanish on the dark interface, so the menus can put
a pale disc behind them. Writes data/badge_tones.json. Needs Pillow and NumPy.
"""
import json
import os

import numpy as np
from PIL import Image

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
keys = json.load(open(os.path.join(ROOT, "data", "club_marks.json")))
sheet = np.asarray(Image.open(os.path.join(ROOT, "art", "club_marks.png")).convert("RGBA"), float) / 255
# Vector badges are not on the sheet. Juventus is solid black.
dark = ["it.juventus-fc"]
for i, key in enumerate(keys):
    cell = sheet[i // 22 * 160:i // 22 * 160 + 160, i % 22 * 160:i % 22 * 160 + 160]
    seen = cell[..., 3] > .5
    if not seen.any():
        continue
    light = ((cell[..., :3] ** 2.2) @ np.array([.2126, .7152, .0722]))[seen]
    # A badge reads when enough of it stands out from navy, purple or maroon.
    if (light > .19).mean() < .16 and key not in dark:
        dark.append(key)
json.dump(sorted(dark), open(os.path.join(ROOT, "data", "badge_tones.json"), "w"), indent=0)
print(len(dark), "of", len(keys), "badges need a disc")
