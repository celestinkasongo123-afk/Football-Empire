"""Original tattoo designs, drawn from curves: roses, swallows, leaves, stars and
ornaments. Nothing here copies a real person's tattoo."""
import numpy as np
from PIL import Image, ImageDraw

FINE = 3


class Sheet:
    def __init__(self, size, bold=1.0):
        self.size, self.bold = size, bold
        self.image = Image.new("L", (size * FINE, size * FINE), 0)
        self.draw = ImageDraw.Draw(self.image)

    def line(self, points, width=2.2, tone=235, wrap=False):
        for dx in (-1, 0, 1) if wrap else (0,):
            for dy in (-1, 0, 1) if wrap else (0,):
                p = [((x + dx) * self.size * FINE, (y + dy) * self.size * FINE) for x, y in points]
                self.draw.line(p, fill=tone, width=max(1, round(width * self.bold * FINE)), joint="curve")

    def fill(self, points, tone, wrap=False):
        for dx in (-1, 0, 1) if wrap else (0,):
            for dy in (-1, 0, 1) if wrap else (0,):
                self.draw.polygon([((x + dx) * self.size * FINE, (y + dy) * self.size * FINE) for x, y in points], fill=tone)

    def done(self):
        return np.asarray(self.image.resize((self.size, self.size), Image.LANCZOS), float) / 255


def turn(points, at, size, angle):
    c, s = np.cos(angle), np.sin(angle)
    return [(at[0] + (x * c - y * s) * size, at[1] + (x * s + y * c) * size) for x, y in points]


def rose(sheet, at, size, angle=0, wrap=False, width=2.2):
    a = np.linspace(0, 2 * np.pi, 90)
    for ring, (r, petals, tone) in enumerate([(1.0, 5, 70), (.74, 5, 105), (.50, 4, 140), (.28, 3, 185)]):
        shape = r * (1 + .13 * np.abs(np.sin(a * petals / 2 + ring * .9)) - .06)
        p = turn(list(zip(np.cos(a) * shape, np.sin(a) * shape)), at, size, angle)
        sheet.fill(p, tone, wrap)
        sheet.line(p, width, wrap=wrap)
        # Folds inside each petal.
        for k in range(petals):
            b = 2 * np.pi * (k + .5) / petals - ring * 1.8 / petals
            t = np.linspace(-.35, .35, 12)
            sheet.line(turn([(np.cos(b + v) * r * (.86 - .5 * v * v), np.sin(b + v) * r * (.86 - .5 * v * v)) for v in t], at, size, angle), width * .7, wrap=wrap)
    s = np.linspace(0, 9, 60)
    sheet.line(turn([(np.cos(v) * .022 * v, np.sin(v) * .022 * v) for v in s], at, size, angle), width * .8, wrap=wrap)


def leaf(sheet, at, size, angle, wrap=False, width=1.8):
    t = np.linspace(0, 1, 24)
    half = .24 * np.sin(np.pi * t ** .8)
    p = [(v, h) for v, h in zip(t, half)] + [(v, -h) for v, h in zip(t[::-1], half[::-1])]
    sheet.fill(turn(p, at, size, angle), 90, wrap)
    sheet.line(turn(p, at, size, angle), width, wrap=wrap)
    sheet.line(turn([(0, 0), (1, 0)], at, size, angle), width * .7, wrap=wrap)
    for v in (.25, .42, .58, .74):
        for side in (-1, 1): sheet.line(turn([(v, 0), (v + .12, side * .17 * np.sin(np.pi * v))], at, size, angle), width * .5, wrap=wrap)


def swallow(sheet, at, size, angle=0, wrap=False):
    body = [(-.62, -.02), (-.50, -.11), (-.30, -.13), (.10, -.10), (.42, -.02), (.98, -.24), (.62, .03), (1.0, .20), (.40, .08), (.05, .12), (-.30, .08), (-.50, .05)]
    wing = [(-.28, -.10), (-.18, -.45), (.10, -.80), (.52, -1.02), (.40, -.70), (.30, -.42), (.14, -.10)]
    low = [(-.22, .08), (-.10, .40), (.18, .72), (.55, .86), (.40, .55), (.26, .30), (.10, .10)]
    for shape, tone in ((wing, 150), (low, 150), (body, 215)):
        sheet.fill(turn(shape, at, size, angle), tone, wrap)
        sheet.line(turn(shape + shape[:1], at, size, angle), 2, wrap=wrap)
    for k in range(4):
        sheet.line(turn([(-.12 + .09 * k, -.16), (.06 + .11 * k, -.62 - .07 * k)], at, size, angle), 1.4, 20, wrap)
        sheet.line(turn([(-.10 + .08 * k, .14), (.10 + .10 * k, .50 + .06 * k)], at, size, angle), 1.4, 20, wrap)


def star(sheet, at, size, points=8, wrap=False):
    p = []
    for k in range(points * 2):
        r = 1 if k % 4 == 0 else .62 if k % 2 == 0 else .20
        p.append((np.sin(np.pi * k / points) * r, -np.cos(np.pi * k / points) * r))
    sheet.fill(turn(p, at, size, 0), 80, wrap)
    sheet.line(turn(p + p[:1], at, size, 0), 1.8, wrap=wrap)
    for k in range(0, points * 2, 2):
        half = [(0, 0), p[k], p[(k + 1) % len(p)]]
        sheet.fill(turn(half, at, size, 0), 210, wrap)


def flourish(sheet, at, size, angle, wrap=False):
    """A running ornament that reads like handwriting without spelling anything."""
    t = np.linspace(0, 1, 160)
    p = [(v * 2 - 1, -.16 * np.sin(v * 31) * (1 - .4 * v) - .10 * np.sin(v * 11)) for v in t]
    p = [(x + .055 * np.sin(i * .39), y) for i, (x, y) in enumerate(p)]
    sheet.line(turn(p, at, size, angle), 2.4, wrap=wrap)
    sheet.line(turn([(-1.05 + 2.1 * v, .30 + .07 * np.sin(v * 6)) for v in t], at, size, angle), 1.6, wrap=wrap)


def feathers(sheet, at, size, side):
    for row, (count, reach) in enumerate([(7, 1.0), (6, .70), (5, .44)]):
        for k in range(count):
            a = -1.25 + 1.55 * k / count
            leaf(sheet, (at[0] + side * .06 * size * row, at[1]), size * reach * (1 - .06 * k), a if side > 0 else np.pi - a, width=1.6)


def neck(points, chin, centre):
    """Four neck designs laid onto the head atlas through its surface points."""
    x, y, z = points[..., 0], points[..., 1], points[..., 2]
    around = np.arctan2(x, centre - z)

    def place(sheet, angle, height, size):
        u = (around - angle) * .062 / size + .5
        v = (height - y) / size + .5
        n = sheet.shape[0]
        inside = (u > 0) & (u < 1) & (v > 0) & (v < 1)
        out = np.zeros_like(x)
        out[inside] = sheet[(v[inside] * (n - 1)).astype(int), (u[inside] * (n - 1)).astype(int)]
        return out

    def tile(job, size=420):
        # Skin on the neck has few texels, so lines are drawn heavy.
        s = Sheet(size, 3.2)
        job(s)
        return s.done()

    def stem(s):
        t = np.linspace(0, 1, 30)
        s.line([(.5 + .07 * np.sin(v * 4), .42 + .52 * v) for v in t], 3.2)
        leaf(s, (.53, .62), .30, -.5)
        leaf(s, (.51, .74), .30, np.pi + .5)
        rose(s, (.5, .30), .22)
    bird = tile(lambda s: swallow(s, (.45, .5), .38, -.35))
    bloom = tile(stem)
    mark = tile(lambda s: [star(s, (.5, .34), .26), star(s, (.28, .74), .13), star(s, (.70, .76), .16)])
    words = tile(lambda s: flourish(s, (.5, .5), .46, 0))
    wing = tile(lambda s: feathers(s, (.10, .62), .84, 1))
    low = chin - .024
    one = np.maximum(place(bloom, .98, low, .074), place(bird, -.92, low + .002, .066))
    two = np.maximum(place(words, .95, low + .004, .074), place(mark, -1.25, low + .010, .044))
    three = np.maximum.reduce([place(wing, .62, low - .010, .064), place(wing[:, ::-1], -.62, low - .010, .064), place(bloom, 1.55, low + .006, .066), place(bird, -1.60, low + .008, .056)])
    four = place(mark, 1.30, low + .010, .048)
    return np.stack([one, two, three, four], -1)


def sleeve(size=640):
    """A collage that tiles, for the arms."""
    s = Sheet(size)
    rng = np.random.default_rng(4)
    for k in range(26):
        leaf(s, rng.uniform(0, 1, 2), rng.uniform(.11, .17), rng.uniform(0, 6.28), True)
    for at, r in (((.22, .20), .125), ((.70, .12), .10), ((.52, .50), .135), ((.10, .66), .105), ((.84, .70), .125), ((.38, .88), .105)): rose(s, at, r, rng.uniform(0, 6), True)
    for at, r in (((.46, .22), .085), ((.86, .40), .095), ((.24, .46), .075), ((.62, .78), .075)): star(s, at, r, wrap=True)
    swallow(s, (.08, .90), .10, .4, True)
    swallow(s, (.72, .30), .09, -.6, True)
    return s.done()
