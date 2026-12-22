#!/usr/bin/env python3
"""Shirt numerals and name capitals as a CPU-side glyph sheet.

Drawn from the bundled Barlow Condensed font (SIL OFL). Numbers get a heavier
cut and a slim inline so they read as printed kit numerals, not interface text.
"""
import json
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
FONT = os.path.join(ROOT, "art", "Display.ttf")
DIGIT, CAPITAL = 288, 96


def glyph(character, height, embolden):
    scale = 3
    probe = ImageFont.truetype(FONT, 1000)
    box = probe.getbbox("H")
    size = round(height * scale * 1000 / (box[3] - box[1]))
    font = ImageFont.truetype(FONT, size)
    x0, y0, x1, y1 = font.getbbox(character)
    pad = 12 * scale
    top = font.getbbox("H")[1]
    accent = max(0, top - y0)
    image = Image.new("L", (x1 - x0 + pad * 2, height * scale + accent + pad * 2))
    ImageDraw.Draw(image).text((pad - x0, pad + accent - top), character, 255, font)
    if embolden:
        image = image.filter(ImageFilter.MaxFilter(embolden * scale // 2 * 2 + 1))
    box = image.getbbox()
    image = image.crop((box[0], 0, box[2], image.height))
    return image.resize((round(image.width / scale), round(image.height / scale)), Image.LANCZOS), 12


def main():
    sheet = Image.new("L", (2048, 1024))
    rects, x, y, row = {}, 4, 4, 0
    order = list("0123456789") + list("ABCDEFGHIJKLMNOPQRSTUVWXYZ'-.ÁÀÂÃÄÅÆÇÉÈÊËÍÌÎÏÑÓÒÔÕÖØÚÙÛÜÝŠŽĆČĐŁŃŚŹŻĞŞİ")
    for c in order:
        digit = c.isdigit()
        image, pad = glyph(c, DIGIT if digit else CAPITAL, 9 if digit else 2)
        if x + image.width + 6 > sheet.width:
            x, y, row = 4, y + row + 6, 0
        sheet.paste(image, (x, y))
        # x, y, width, height, overshoot above the capital line plus padding
        cap = DIGIT if digit else CAPITAL
        rects[c] = [x, y, image.width, image.height, image.height - pad - cap]
        x += image.width + 6
        row = max(row, image.height)
    assert y + row < sheet.height, y + row
    folder = os.path.join(ROOT, "art", "athlete")
    os.makedirs(folder, exist_ok=True)
    sheet.crop((0, 0, 2048, y + row + 4)).save(os.path.join(folder, "letters.png"), optimize=True)
    with open(os.path.join(ROOT, "data", "letters.json"), "w") as f:
        json.dump(rects, f, separators=(",", ":"), ensure_ascii=True)
    print("letters", 2048, y + row + 4, len(rects))


main()
