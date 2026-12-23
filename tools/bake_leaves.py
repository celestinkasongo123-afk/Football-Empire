#!/usr/bin/env python3
"""Draws the leaf cluster used by the training ground trees. Original artwork."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art"))
SIZE, SCALE = 256, 4
rng = np.random.default_rng(12)
edge = SIZE * SCALE
image = Image.new("RGBA", (edge, edge), (120, 120, 120, 0))
for i in range(520):
    # Back leaves are darker, front leaves catch the light.
    r = .43 * rng.random() ** .62 * edge
    a = rng.random() * 2 * np.pi
    x, y = edge / 2 + r * np.cos(a), edge / 2 + r * np.sin(a) * .92
    length, width = rng.uniform(.040, .068) * edge, rng.uniform(.018, .028) * edge
    turn = a + rng.normal(0, .8)
    t = np.linspace(0, np.pi, 9)
    side = np.stack([np.linspace(-.5, .5, 9) * length, np.sin(t) * width * .5], -1)
    shape = np.concatenate([side, side[::-1] * [1, -1]])
    c, s = np.cos(turn), np.sin(turn)
    points = shape @ np.array([[c, s], [-s, c]]) + [x, y]
    tone = int(np.clip(70 + 150 * i / 520 + rng.normal(0, 18), 40, 250))
    ImageDraw.Draw(image).polygon([tuple(p) for p in points], fill=(tone, tone, tone, 255))
image = image.resize((SIZE, SIZE), Image.LANCZOS)
rgb = image.convert("RGB").filter(ImageFilter.GaussianBlur(.4))
rgb.putalpha(image.split()[-1])
rgb.save(os.path.join(ART, "leaves.png"), optimize=True)
