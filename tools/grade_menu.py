#!/usr/bin/env python3
"""Grades the frames from tools/bake_menu.gd into menu art.

usage: grade_menu.py <folder with bowl.png, field.png and cross.png>
"""
import os
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ART = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art"))
LUMA = np.array([.2126, .7152, .0722])


def load(path):
    return (np.asarray(Image.open(path).convert("RGB"), float) / 255) ** 2.2


def blur(x, s):
    return np.stack([gaussian_filter(x[..., i], s) for i in range(3)], -1)


def finish(linear, seed):
    out = np.clip(linear / (1 + linear * .28) * 1.12, 0, 1) ** (1 / 2.2)
    return np.clip(out + np.random.default_rng(seed).normal(0, .0045, out.shape[:2] + (1,)), 0, 1)


def save(image, name, quality, size=None):
    picture = Image.fromarray((np.clip(image, 0, 1) * 255 + .5).astype("uint8"))
    if size:
        picture = picture.resize(size, Image.LANCZOS)
    picture.save(os.path.join(ART, name), quality=quality, method=6)


def glow(f, lens):
    lum = f @ LUMA
    hot = np.clip((lum - .42) / .5, 0, 1)[..., None] * f
    return f + (blur(hot, 16) * .9 + blur(hot, 60) * 1.6 + blur(hot, 190) * 2.4) * lens


def bowl(folder):
    f = load(os.path.join(folder, "bowl.png"))
    h, w, _ = f.shape
    y, x = np.linspace(0, 1, h)[:, None, None], np.linspace(0, 1, w)[None, :, None]
    # Depth of field: the stands melt, the nearest turf stays crisp.
    near, mid = np.clip((y - .80) / .16, 0, 1), np.clip(1 - np.abs(y - .74) / .09, 0, 1) * .6
    soft = blur(f, 7) * (1 - near) + f * near
    f = glow(soft * (1 - mid) + blur(f, 4) * mid, np.array([.62, .82, 1.12]))
    # Haze in the bowl, then a cool grade that keeps the turf green.
    f = f + np.exp(-((y - .36) / .26) ** 2) * .026 * np.array([.35, .7, 1.5])
    turf = np.clip((y - .70) / .06, 0, 1)
    f = f * (1 - .18 * turf) + (f @ LUMA)[..., None] * .18 * turf
    f = f * (np.array([.78, .92, 1.12]) * (1 - turf) + np.array([.50, .80, .62]) * turf)
    f = f * (1 - .55 * np.clip((x - .5) ** 2 * 2.6 + (y - .55) ** 2 * 1.9, 0, 1))
    g = finish(f, 2)
    save(g, "backdrop.webp", 88)
    save(blur(g, 26) * np.array([.60, .66, .78]), "backdrop_soft.webp", 84, (960, 540))


def practice(folder):
    field, cross = load(os.path.join(folder, "field.png")), load(os.path.join(folder, "cross.png"))
    h, w, _ = cross.shape
    y = np.linspace(0, 1, h)[:, None, None]
    # The player is whatever changed between the two frames.
    cut = gaussian_filter((np.abs(cross - field).max(-1) > .006).astype(float), 1.1)[..., None]
    near = np.clip((y - .80) / .14, 0, 1)
    f = (blur(field, 9) * (1 - near) + field * near) * (1 - cut) + cross * cut
    f = glow(f, np.array([.16, .17, .20])) * np.array([.92, .96, 1.06])
    save(finish(f, 3)[int(h * .03):int(h * .84), int(w * .11):int(w * .67)], "menu_practice.webp", 88)


bowl(sys.argv[1])
practice(sys.argv[1])
