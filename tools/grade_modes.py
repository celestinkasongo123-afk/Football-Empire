#!/usr/bin/env python3
"""Grades the frames from tools/bake_modes.gd into art/menu_cup.webp and art/menu_great.webp.

usage: grade_modes.py <folder with cup.png and great.png>
"""
import os
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ART = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art"))
SIZE = (836, 452)


def crop(path, x, y, w):
    im = Image.open(path).convert("RGB")
    wide = int(im.width * w)
    high = int(wide * SIZE[1] / SIZE[0])
    left, top = int(im.width * x), int(im.height * y)
    return np.asarray(im.crop((left, top, left + wide, top + high)).resize(SIZE, Image.LANCZOS), float) / 255


def blur(x, s): return np.stack([gaussian_filter(x[..., i], s) for i in range(3)], -1)


def vignette(shape, power):
    y, x = np.linspace(-1, 1, shape[0])[:, None], np.linspace(-1, 1, shape[1])[None]
    return (1 - power * np.clip(x * x * .7 + y * y * .6, 0, 1))[..., None]


def save(x, name, quality):
    Image.fromarray((np.clip(x, 0, 1) * 255 + .5).astype("uint8")).save(os.path.join(ART, name), quality=quality, method=6)


def main(folder):
    cup = crop(os.path.join(folder, "cup.png"), *CUP)
    hot = np.clip(cup.mean(-1, keepdims=True) - .55, 0, 1) * cup
    cup = np.clip(cup + blur(hot, 18) * 1.3, 0, 1) ** 1.12 * np.array([1.05, 1.0, .95])
    save(cup * vignette(cup.shape, .5), "menu_cup.webp", 80)
    old = crop(os.path.join(folder, "great.png"), *GREAT)
    grey = (old @ np.array([.30, .56, .14]))[..., None]
    old = grey * np.array([1.10, .95, .72]) * .62 + old * .38 * np.array([1.08, .98, .8])
    old = .06 + .92 * np.clip(old, 0, 1) ** 1.05
    grain = np.random.default_rng(4).normal(0, .022, old.shape[:2] + (1,))
    save((old + gaussian_filter(grain, (.7, .7, 0))) * vignette(old.shape, .62), "menu_great.webp", 78)


CUP = (.06, .06, .86)
GREAT = (.27, .33, .63)
main(sys.argv[1])
