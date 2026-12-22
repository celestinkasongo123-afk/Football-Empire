"""Bake the original procedural textures used by the match renderer.

Everything here is drawn from code and the bundled OFL typeface. Run from the
repository root with Pillow and NumPy installed. Output is deterministic.
"""
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFont

rng = np.random.default_rng(1904)
DISPLAY = "art/Display.ttf"
UI = "art/Interface.ttf"


def smooth_noise(size, cells, seed):
    """Tileable value noise with a smoothstep falloff."""
    r = np.random.default_rng(seed)
    grid = r.random((cells, cells))
    t = np.arange(size) * cells / size
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    j = (i + 1) % cells
    a = grid[np.ix_(i, i)] * (1 - f) + grid[np.ix_(i, j)] * f
    b = grid[np.ix_(j, i)] * (1 - f) + grid[np.ix_(j, j)] * f
    return a * (1 - f[:, None]) + b * f[:, None]


def fractal(size, cells, octaves, seed):
    total, weight = np.zeros((size, size)), 0
    for n in range(octaves):
        total += smooth_noise(size, cells * 2**n, seed + n) * 0.5**n
        weight += 0.5**n
    return total / weight


def normals(height, strength):
    dx = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    dy = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    n = np.dstack([-dx * strength, -dy * strength, np.ones_like(height)])
    return n / np.linalg.norm(n, axis=2, keepdims=True)


def save(path, *channels, mode):
    data = np.dstack([np.clip(c, 0, 1) for c in channels])
    Image.fromarray((data * 255 + 0.5).astype(np.uint8).squeeze(), mode).save(path, optimize=True)


def turf():
    """1.4 m tile of cut grass. R brightness, G hue shift, B occlusion."""
    size, over = 512, 2
    big = size * over
    height = Image.new("L", (big, big), 26)
    hue = Image.new("L", (big, big), 128)
    dh, dc = ImageDraw.Draw(height), ImageDraw.Draw(hue)
    count = 21000
    for n in range(count):
        depth = n / count
        x, y = rng.random(2) * big
        angle = rng.normal(0, 0.62) + (np.pi if rng.random() < 0.28 else 0)
        length = rng.uniform(18, 46)
        bend = rng.normal(0, 7)
        top = (x + np.sin(angle) * length, y - np.cos(angle) * length)
        mid = ((x + top[0]) / 2 + bend, (y + top[1]) / 2)
        tone = int(38 + 175 * depth**0.8 + rng.normal(0, 21))
        tint = int(np.clip(128 + rng.normal(0, 34), 0, 255))
        for ox in (-big, 0, big):
            for oy in (-big, 0, big):
                pts = [(px + ox, py + oy) for px, py in ((x, y), mid, top)]
                if all(px < -60 or px > big + 60 or py < -60 or py > big + 60 for px, py in pts):
                    continue
                dh.line(pts[:2], fill=int(tone * 0.76), width=5)
                dh.line(pts[1:], fill=tone, width=3)
                dc.line(pts, fill=tint, width=4)
    h = np.asarray(height.resize((size, size), Image.BOX)) / 255.0
    c = np.asarray(hue.resize((size, size), Image.BOX)) / 255.0
    h = 0.5 + (h - h.mean()) * 0.95
    clump = fractal(size, 7, 3, 21)
    save("art/turf.png", h * 0.86 + clump * 0.14, c, clump, mode="RGB")


def cloth():
    """Drape folds in RG as a normal map. B fine weave, A fold height."""
    size = 512
    warp = fractal(size, 3, 3, 71)
    v, u = np.mgrid[0:size, 0:size] / size
    folds = np.zeros((size, size))
    for k, (fx, fy, bend, weight) in enumerate([(2, 1, 1.9, 1), (-3, 2, 1.5, 0.7), (5, 2, 1.2, 0.42)]):
        phase = 2 * np.pi * (fx * u + fy * v) + bend * 2 * np.pi * np.roll(warp, 97 * k, 1)
        crest = 0.5 + 0.5 * np.sin(phase)
        folds += weight * crest**2.4 * (0.35 + np.roll(warp, 61 * k, 0))
    folds = (folds - folds.min()) / (folds.max() - folds.min())
    blurred = folds.copy()
    for step in (1, 2, 4):
        blurred = (blurred + np.roll(blurred, step, 0) + np.roll(blurred, -step, 0)
                   + np.roll(blurred, step, 1) + np.roll(blurred, -step, 1)) / 5
    n = normals(blurred, 26)
    weave = 0.5 + 0.25 * np.sin(2 * np.pi * 64 * u) * np.sin(2 * np.pi * 64 * v) + 0.1 * (rng.random((size, size)) - 0.5)
    save("art/cloth.png", n[..., 0] * 0.5 + 0.5, n[..., 1] * 0.5 + 0.5, weave, blurred, mode="RGBA")


LETTERS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ'-.ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖØÙÚÛÜÝĆČĐĞİŁŃŌŘŚŞŠŽŹŻ"
SPONSORS = ["TOUCHLINE", "FULLTIME", "TERRACE", "OVERLAP", "NINETY+", "FLOODLIT", "KICKOFF", "FAR POST"]


def fit(text, path, width, height):
    size = height * 2
    while True:
        font = ImageFont.truetype(path, size)
        box = font.getbbox(text)
        if box[2] - box[0] <= width and box[3] - box[1] <= height:
            return font, box
        size -= 1


def prints():
    """Kit numbers, names, wordmarks and badge shapes, one channel."""
    w, h = 2048, 1024
    sheet = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(sheet)
    layout = {}

    def place(key, x, y, cw, ch, painter):
        painter(x, y)
        layout[key] = [x / w, y / h, cw / w, ch / h]

    font = ImageFont.truetype(DISPLAY, 230)
    top = min(font.getbbox(d)[1] for d in "0123456789")
    for n in range(10):
        box = font.getbbox(str(n))
        cw = box[2] - box[0]
        x = 14 + n * 150
        draw.text((x - box[0], 14 - top), str(n), 255, font)
        bottom = font.getbbox("0")[3] - top
        layout[str(n)] = [x / w, 14 / h, cw / w, bottom / h]
    font = ImageFont.truetype(DISPLAY, 84)
    x, y = 14, 250
    for c in LETTERS:
        box = font.getbbox(c)
        cw = max(6, box[2] - box[0])
        if x + cw + 16 > w:
            x, y = 14, y + 116
        draw.text((x - box[0], y), c, 255, font)
        layout[c] = [x / w, y / h, cw / w, 104 / h]
        x += cw + 16
    for n, name in enumerate(SPONSORS):
        f, box = fit(name, DISPLAY if n % 2 else UI, 440, 84)
        x, y = 14 + (n % 4) * 500, 520 + (n // 4) * 120
        tw, th = box[2] - box[0], box[3] - box[1]
        draw.text((x - box[0], y - box[1]), name, 255, f)
        if n % 3 == 0:
            draw.rectangle([x, y + th + 7, x + tw, y + th + 13], 255)
            th += 14
        layout["sponsor%d" % n] = [x / w, y / h, tw / w, th / h]

    def shield(x, y, s, grow=0):
        pts = [(64, 4), (118, 16), (112, 82), (94, 108), (64, 124), (34, 108), (16, 82), (10, 16)]
        c = np.array([64, 62])
        return [tuple(np.array([x, y]) + (c + (np.array(p) - c) * (1 - grow)) * s) for p in pts]

    s = 1.2
    for n in range(4):
        x, y = 14 + n * 320, 780
        draw.polygon(shield(x, y, s), 255)
        layout["badge%d" % n] = [x / w, y / h, 128 * s / w, 128 * s / h]
        ex = x + 160
        mask = Image.new("L", (w, h), 0)
        m = ImageDraw.Draw(mask)
        m.polygon(shield(ex, y, s, 0.17), 255)
        cut = Image.new("L", (w, h), 0)
        k = ImageDraw.Draw(cut)
        if n == 0:
            for i in range(3):
                k.rectangle([ex + 30 + i * 38, y, ex + 47 + i * 38, y + 160], fill=255)
        elif n == 1:
            k.polygon([(ex, y + 86), (ex + 77, y + 34), (ex + 154, y + 86), (ex + 154, y + 116), (ex + 77, y + 64), (ex, y + 116)], 255)
        elif n == 2:
            k.ellipse([ex + 38, y + 36, ex + 116, y + 114], fill=255)
            k.ellipse([ex + 56, y + 54, ex + 98, y + 96], fill=0)
        else:
            k.polygon([(ex, y), (ex + 154, y), (ex, y + 154)], 255)
        both = np.minimum(np.asarray(mask), np.asarray(cut))
        sheet.paste(Image.fromarray(np.maximum(np.asarray(sheet), both)))
        draw = ImageDraw.Draw(sheet)
        layout["emblem%d" % n] = [ex / w, y / h, 128 * s / w, 128 * s / h]
    # The slanted mark from the title screen doubles as the kit maker.
    x, y = 1330, 790
    for i in range(3):
        u = x + i * 30
        draw.polygon([(u + 34, y), (u + 52, y), (u + 18, y + 80), (u, y + 80)], 255)
    draw.polygon([(x + 124, y), (x + 206, y), (x + 172, y + 80), (x + 90, y + 80)], 255)
    layout["maker"] = [x / w, y / h, 206 / w, 80 / h]
    sheet.save("art/prints.png", optimize=True)
    with open("data/prints.json", "w", encoding="utf8") as out:
        json.dump({k: [round(q, 6) for q in v] for k, v in layout.items()}, out, ensure_ascii=False, separators=(",", ":"))


def boards():
    """Eight LED board loops, each 24 m by 1 m when mapped to the pitch side."""
    w, row = 3072, 128
    sheet = Image.new("RGB", (w, row * 8))
    draw = ImageDraw.Draw(sheet)
    designs = [
        ("FOOTBALL EMPIRE", "#0b2fd0", "#ffffff", "#cbff40"),
        ("TOUCHLINE  RADIO", "#05070f", "#ffcf3f", "#ffcf3f"),
        ("BUILD YOUR LEGACY", "#cbff40", "#061533", "#061533"),
        ("FULLTIME  COFFEE", "#0a5c46", "#ffffff", "#8affcf"),
        ("OVERLAP  SPORTSWEAR", "#f5f7ff", "#101a38", "#ff4a36"),
        ("NINETY+  ENERGY", "#c41230", "#ffffff", "#ffd34a"),
        ("EVERY ROUND COUNTS", "#071a3c", "#7fd0ff", "#7fd0ff"),
        ("FAR POST  INSURANCE", "#3b1378", "#ffffff", "#ff7ad9"),
    ]
    for n, (text, back, ink, accent) in enumerate(designs):
        y = n * row
        draw.rectangle([0, y, w, y + row], fill=back)
        font, box = fit(text, DISPLAY, 790, 76)
        tw, th = box[2] - box[0], box[3] - box[1]
        for k in range(3):
            x = k * 1024
            for i in range(5):
                u = x + i * 21
                draw.polygon([(u + 40, y), (u + 50, y), (u + 12, y + row), (u + 2, y + row)], fill=accent)
            draw.text((x + 160 + (824 - tw) / 2 - box[0], y + (row - th) / 2 - box[1]), text, ink, font)
    sheet.save("art/boards.png", optimize=True)


if __name__ == "__main__":
    turf()
    cloth()
    prints()
    boards()
