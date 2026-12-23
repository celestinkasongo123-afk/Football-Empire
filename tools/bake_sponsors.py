#!/usr/bin/env python3
"""Draws the shirt sponsors and kit makers into art/sponsors.png and lists them
in data/sponsors.json. Every brand is invented for Football Empire.

    python3 tools/bake_sponsors.py FONT_DIR

FONT_DIR holds unpacked @fontsource packages (SIL OFL, Syncopate is Apache 2.0).
"""
import json, math, sys
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FINE, WIDE, TALL = 3, 2048, 2048
FACES = {"mont": ("montserrat", 900), "monb": ("montserrat", 700), "orb": ("orbitron", 900), "right": ("righteous", 400), "pac": ("pacifico", 400), "play": ("playfair-display", 900),
    "auto": ("audiowide", 400), "comf": ("comfortaa", 700), "mich": ("michroma", 400), "abril": ("abril-fatface", 400), "kan": ("kanit", 800), "sync": ("syncopate", 700),
    "quick": ("quicksand", 700), "space": ("space-grotesk", 700), "race": ("racing-sans-one", 400), "unb": ("unbounded", 800)}
# id, words, second line, face, layout, symbol, trade, home countries ("" is worldwide)
BRANDS = """
aerovanta|AEROVANTA|AIRLINES|mont|side|wing|Airline|
skylume|skylume||quick|side|sun|Airline|
northwind|NORTHWIND|AIR|sync|top|chevrons|Airline|en sco nl
volanta|Volanta||race|side|swoosh|Airline|it es
azurair|AZURAIR||mich|top|wave|Airline|fr ma dz
halden|HALDEN|BANK|play|side|column|Bank|en de at
cobalt|cobalt||unb|word||Bank|
solera|Banco Solera||abril|word||Bank|es ar mx co
orvia|ORVIA||orb|side|ring|Payments|
paylark|paylark||comf|side|bird|Payments|
vaultis|VAULTIS|WEALTH|sync|under||Wealth|
telvio|telvio||right|side|signal|Telecom|
fibrana|FIBRANA||mich|word||Telecom|br pt es
nexwave|NEXWAVE||orb|side|wave|Telecom|
lumacell|LumaCell||monb|side|drop|Telecom|tr gr
ventara|VENTARA|ENERGY|mont|side|turbine|Energy|
solarque|solarque||comf|top|sun|Energy|
hydrona|HYDRONA||auto|side|drop|Energy|
kairo|KAIRO|MOTORS|race|under||Cars|jp
velmont|VELMONT||mich|top|shield|Cars|de fr
tarvos|TARVOS||kan|side|bull|Tyres|it es
quantic|QUANTIC|LABS|space|side|hex|Software|
pixelforge|pixelforge||space|side|grid|Games|
byteharbor|byteharbor||monb|side|anchor|Cloud|
orbitra|ORBITRA||orb|top|orbit|Satellites|
visitazura|Visit Azura||pac|word||Tourism|gr tr eg
islaverde|Isla Verde||pac|side|palm|Tourism|br co mx
wanderly|wanderly||right|side|pin|Travel|
fulltime|FULLTIME|COFFEE|mont|side|cup|Coffee|
ninety|NINETY+|ENERGY|kan|under||Sports drinks|
zestino|Zestino||pac|side|leaf|Juice|it es br
olivanta|OLIVANTA||play|top|leaf|Food|es it gr
crispco|Crisp & Co.||abril|word||Snacks|en
farpost|FAR POST|INSURANCE|mont|side|post|Insurance|
fortia|FORTIA||sync|side|shield|Insurance|
safehaven|safehaven||quick|top|roof|Insurance|
terrace|TERRACE||kan|box||Clothing|
overlap|OVERLAP||unb|side|twin|Sportswear|
casabruna|Casa Bruna||play|word||Homeware|it pt br
tendoro|tendoro||right|box||Online shop|
swiftcargo|SWIFTCARGO||race|side|arrow|Logistics|
portline|PORTLINE||mont|side|anchor|Shipping|nl be de
haulix|HAULIX||auto|word||Logistics|
brickline|BRICKLINE||kan|side|bricks|Building|en de
domusnova|DOMUS NOVA||sync|top|roof|Property|it
lakeford|Lakeford|HOMES|play|under||Property|en sco
medora|MEDORA||comf|side|cross|Health|
pulsewell|pulsewell||comf|side|pulse|Health|
touchline|TOUCHLINE|RADIO|mont|side|signal|Radio|
arcadium|ARCADIUM||orb|box||Games|
playverse|playverse||unb|side|play|Streaming|
cronova|CRONOVA||mich|top|dial|Watches|
ateliernord|ATELIER NORD||abril|word||Fashion|fr be
tradely|tradely||space|side|bars|Investing|
lumen|LUMEN|UNIVERSITY|play|top|sun|Education|
kestrel|KESTREL||kan|side|bird|Drones|
montblau|MONTBLAU|WATER|sync|side|peak|Water|fr at de
sakurane|SAKURANE||mich|side|flower|Electronics|jp
copperfox|Copperfox||right|side|fox|Browser|
gridiron|GRIDSON|STEEL|kan|box||Steel|de at
"""
MAKERS = ["slant", "peakmark", "loop", "spark", "kite", "waveform"]


def face(fonts, key, size):
    family, weight = FACES[key]
    return ImageFont.truetype(str(fonts / family / "package/files" / f"{family}-latin-{weight}-normal.woff"), size)


def words(fonts, key, text, height, limit):
    """Text as a mask whose capitals are `height` tall, shrunk to fit `limit`."""
    size = height * 2
    for _ in range(3):
        font = face(fonts, key, round(size))
        box = font.getbbox("H" if text.upper() == text else "h")
        size *= height / max(1, box[3] - box[1])
    font = face(fonts, key, round(size))
    x0, y0, x1, y1 = font.getbbox(text)
    image = Image.new("L", (x1 - x0 + 8, y1 - y0 + 8))
    ImageDraw.Draw(image).text((4 - x0, 4 - y0), text, 255, font)
    if image.width > limit: image = image.resize((round(limit), round(image.height * limit / image.width)), Image.LANCZOS)
    return image


def symbol(kind, n):
    """Square mark, n pixels a side."""
    im = Image.new("L", (n, n))
    d = ImageDraw.Draw(im)
    p = lambda *q: [(x * n, y * n) for x, y in q]
    w = lambda v: max(1, round(v * n))
    box = lambda x0, y0, x1, y1: (x0 * n, y0 * n, x1 * n, y1 * n)
    at = lambda a, r, cx=.5, cy=.5: ((cx + math.cos(a) * r) * n, (cy + math.sin(a) * r) * n)
    if kind == "wing":
        for k in range(3): d.polygon(p((.02 + .10 * k, .22 + .22 * k), (.98 - .06 * k, .08 + .24 * k), (.60 - .04 * k, .30 + .22 * k), (.16 + .10 * k, .36 + .22 * k)), 255)
    elif kind == "sun":
        d.ellipse(box(.30, .30, .70, .70), 255)
        for k in range(12):
            a = k * math.pi / 6
            d.line([at(a, .28), at(a, .48)], 255, w(.055))
    elif kind == "chevrons":
        for k in range(3): d.line(p((.08, .30 + .22 * k), (.5, .08 + .22 * k), (.92, .30 + .22 * k)), 255, w(.11), joint="curve")
    elif kind == "swoosh":
        d.chord(box(-.1, -.35, 1.1, .85), 10, 170, 255)
        d.ellipse(box(-.05, -.55, 1.15, .62), 0)
    elif kind == "wave":
        for k in range(3): d.line([((x / 40) * n, (.28 + .23 * k + .08 * math.sin(x / 40 * 2 * math.pi)) * n) for x in range(41)], 255, w(.10), joint="curve")
    elif kind == "column":
        d.polygon(p((.05, .30), (.5, .05), (.95, .30)), 255)
        for k in range(4): d.rectangle(box(.12 + .21 * k, .38, .24 + .21 * k, .80), 255)
        d.rectangle(box(.05, .86, .95, .96), 255)
    elif kind == "ring":
        d.ellipse(box(.04, .04, .96, .96), 255)
        d.ellipse(box(.24, .24, .76, .76), 0)
        d.polygon(p((.5, .5), (1.1, .15), (1.1, .5)), 0)
    elif kind == "bird":
        d.polygon(p((.02, .42), (.42, .46), (.62, .10), (.72, .44), (.98, .36), (.70, .70), (.38, .92), (.46, .66)), 255)
    elif kind == "signal":
        d.ellipse(box(.06, .70, .28, .92), 255)
        for k in range(3): d.arc(box(-.22 - .26 * k, .42 - .26 * k, .56 + .26 * k, 1.20 + .26 * k), 272, 358, 255, w(.11))
    elif kind == "drop":
        d.ellipse(box(.18, .36, .82, .98), 255)
        d.polygon(p((.5, .0), (.22, .56), (.78, .56)), 255)
        d.arc(box(.32, .50, .68, .86), 30, 120, 0, w(.07))
    elif kind == "turbine":
        for k in range(3):
            a = -math.pi / 2 + k * 2 * math.pi / 3
            d.polygon([at(a, .48), at(a + .55, .16), at(a - .18, .08)], 255)
        d.ellipse(box(.42, .42, .58, .58), 255)
    elif kind == "shield":
        d.polygon(p((.5, .02), (.92, .16), (.88, .60), (.5, .98), (.12, .60), (.08, .16)), 255)
        d.line(p((.30, .48), (.46, .64), (.72, .32)), 0, w(.10), joint="curve")
    elif kind == "bull":
        d.polygon(p((.04, .08), (.22, .34), (.78, .34), (.96, .08), (.90, .46), (.66, .60), (.58, .94), (.42, .94), (.34, .60), (.10, .46)), 255)
    elif kind == "hex":
        for r, c in ((.50, 255), (.34, 0), (.19, 255)): d.polygon([at(math.pi / 6 + k * math.pi / 3, r) for k in range(6)], c)
    elif kind == "grid":
        for x in range(3):
            for y in range(3):
                if (x, y) not in ((2, 0), (0, 2)): d.rounded_rectangle(box(.04 + .33 * x, .04 + .33 * y, .28 + .33 * x, .28 + .33 * y), w(.04), 255)
    elif kind == "anchor":
        d.ellipse(box(.38, .02, .62, .26), 255); d.ellipse(box(.45, .09, .55, .19), 0)
        d.rectangle(box(.45, .24, .55, .92), 255); d.rectangle(box(.26, .34, .74, .43), 255)
        d.arc(box(.10, .22, .90, .96), 12, 168, 255, w(.11))
    elif kind == "orbit":
        d.ellipse(box(.34, .34, .66, .66), 255)
        ring = Image.new("L", (n, n)); ImageDraw.Draw(ring).ellipse(box(.02, .32, .98, .68), outline=255, width=w(.06))
        im = ImageChops.lighter(im, ring.rotate(28, Image.BICUBIC))
    elif kind == "palm":
        d.line(p((.50, .98), (.46, .70), (.52, .42)), 255, w(.08), joint="curve")
        for a in (-2.9, -2.3, -1.6, -.9, -.25): d.polygon([(.52 * n, .42 * n), at(a - .22, .26, .52, .42), at(a, .46, .52, .42 + .10), at(a + .18, .24, .52, .42)], 255)
    elif kind == "pin":
        d.ellipse(box(.18, .02, .82, .66), 255); d.polygon(p((.22, .46), (.78, .46), (.5, 1.0)), 255); d.ellipse(box(.38, .22, .62, .46), 0)
    elif kind == "cup":
        d.rounded_rectangle(box(.10, .34, .70, .86), w(.12), 255); d.arc(box(.58, .42, .94, .74), 270, 90, 255, w(.09))
        for x in (.26, .44, .62): d.line([(x * n + math.sin(t * .8) * .03 * n, (.28 - t * .028) * n) for t in range(9)], 255, w(.05))
    elif kind == "leaf":
        d.polygon([((.5 + .44 * math.sin(t * math.pi / 20) * (1 if t <= 20 else 1)) * n if t <= 20 else (.5 - .44 * math.sin((t - 20) * math.pi / 20)) * n, (.02 + .96 * (t / 20 if t <= 20 else 1 - (t - 20) / 20)) * n) for t in range(41)], 255)
        im = im.rotate(-35, Image.BICUBIC); d = ImageDraw.Draw(im); d.line(p((.24, .84), (.72, .20)), 0, w(.05))
    elif kind == "post":
        d.line(p((.08, .96), (.08, .14), (.92, .14), (.92, .96)), 255, w(.11), joint="curve"); d.ellipse(box(.52, .44, .78, .70), 255)
    elif kind == "roof":
        d.line(p((.03, .56), (.5, .12), (.97, .56)), 255, w(.13), joint="curve"); d.rectangle(box(.22, .60, .78, .94), 255); d.rectangle(box(.42, .68, .58, .94), 0)
    elif kind == "twin":
        d.ellipse(box(.0, .18, .64, .82), 255); d.ellipse(box(.16, .34, .48, .66), 0)
        over = Image.new("L", (n, n)); e = ImageDraw.Draw(over); e.ellipse(box(.36, .18, 1., .82), 255); e.ellipse(box(.52, .34, .84, .66), 0)
        im = ImageChops.difference(im, over)
    elif kind == "arrow":
        d.polygon(p((.0, .30), (.55, .30), (.42, .06), (1., .5), (.42, .94), (.55, .70), (.0, .70), (.22, .5)), 255)
    elif kind == "bricks":
        for y in range(3):
            for x in range(3):
                left = .02 + x * .34 - (.17 if y % 2 else 0)
                d.rectangle(box(max(0, left), .12 + .27 * y, min(1, left + .29), .33 + .27 * y), 255)
    elif kind == "cross":
        d.rounded_rectangle(box(.34, .04, .66, .96), w(.10), 255); d.rounded_rectangle(box(.04, .34, .96, .66), w(.10), 255)
    elif kind == "pulse":
        d.line(p((.0, .55), (.26, .55), (.38, .16), (.56, .90), (.68, .55), (1., .55)), 255, w(.11), joint="curve")
    elif kind == "play":
        d.ellipse(box(.02, .02, .98, .98), 255); d.polygon(p((.38, .26), (.78, .5), (.38, .74)), 0)
    elif kind == "dial":
        d.ellipse(box(.04, .04, .96, .96), outline=255, width=w(.08)); d.line(p((.5, .22), (.5, .5), (.70, .62)), 255, w(.08), joint="curve")
    elif kind == "bars":
        for k in range(4): d.rounded_rectangle(box(.04 + .25 * k, .72 - .20 * k, .20 + .25 * k, .96), w(.03), 255)
    elif kind == "peak":
        d.polygon(p((.0, .92), (.36, .16), (.56, .54), (.68, .34), (1., .92)), 255); d.polygon(p((.36, .16), (.25, .40), (.35, .48), (.46, .37)), 0)
    elif kind == "flower":
        for k in range(5): d.ellipse([c - r for c, r in zip(at(-math.pi / 2 + k * 2 * math.pi / 5, .27), (.21 * n,) * 2)] + [c + r for c, r in zip(at(-math.pi / 2 + k * 2 * math.pi / 5, .27), (.21 * n,) * 2)], 255)
        d.ellipse(box(.40, .40, .60, .60), 0)
    elif kind == "fox":
        d.polygon(p((.04, .06), (.36, .28), (.64, .28), (.96, .06), (.88, .56), (.5, .96), (.12, .56)), 255); d.polygon(p((.5, .96), (.36, .62), (.64, .62)), 0)
    # Kit makers
    elif kind == "slant":
        for k in range(3): d.polygon(p((.20 + .16 * k, .2), (.30 + .16 * k, .2), (.10 + .16 * k, .8), (.0 + .16 * k, .8)), 255)
        d.polygon(p((.70, .2), (1., .2), (.80, .8), (.50, .8)), 255)
    elif kind == "peakmark":
        d.polygon(p((.0, .84), (.34, .16), (.48, .44), (.28, .84)), 255); d.polygon(p((.42, .84), (.72, .24), (1., .84)), 255)
    elif kind == "loop":
        d.arc(box(.02, .22, .58, .78), 40, 320, 255, w(.13)); d.arc(box(.42, .22, .98, .78), 220, 140, 255, w(.13))
    elif kind == "spark":
        d.polygon([at(k * math.pi / 4, .5 if k % 2 == 0 else .15) for k in range(8)], 255)
    elif kind == "kite":
        d.polygon(p((.5, .02), (.9, .40), (.5, .98), (.1, .40)), 255); d.line(p((.1, .40), (.9, .40)), 0, w(.07)); d.line(p((.5, .02), (.5, .98)), 0, w(.05))
    elif kind == "waveform":
        for k, h in enumerate((.30, .62, .95, .62, .30)): d.rounded_rectangle(box(.05 + .19 * k, .5 - h / 2, .17 + .19 * k, .5 + h / 2), w(.05), 255)
    return im


def logo(fonts, text, second, key, layout, mark):
    f = FINE
    if layout == "top":
        name = words(fonts, key, text, 40 * f, 470 * f)
        sign = symbol(mark, 78 * f)
        im = Image.new("L", (max(name.width, sign.width), sign.height + 12 * f + name.height))
        im.paste(sign, ((im.width - sign.width) // 2, 0))
        im.paste(name, ((im.width - name.width) // 2, sign.height + 12 * f))
    else:
        name = words(fonts, key, text, 62 * f, (470 if layout in ("word", "box", "under") else 400) * f)
        if second:
            low = words(fonts, "monb", " ".join(second), 19 * f, name.width)
            both = Image.new("L", (name.width, name.height + 9 * f + low.height))
            both.paste(name, (0, 0))
            both.paste(low, ((name.width - low.width) // 2 if layout == "under" else 0, name.height + 9 * f))
            name = both
        im = name
        if layout == "side":
            sign = symbol(mark, round(max(74 * f, min(name.height * .96, 104 * f))))
            im = Image.new("L", (sign.width + 18 * f + name.width, max(sign.height, name.height)))
            im.paste(sign, (0, (im.height - sign.height) // 2))
            im.paste(name, (sign.width + 18 * f, (im.height - name.height) // 2))
        elif layout == "box":
            pad = 17 * f
            im = Image.new("L", (name.width + pad * 3, name.height + pad * 2))
            ImageDraw.Draw(im).rounded_rectangle((0, 0, im.width - 1, im.height - 1), 12 * f, 255)
            hole = Image.new("L", im.size)
            hole.paste(name, (pad * 3 // 2, pad))
            im = ImageChops.subtract(im, hole)
    im = im.crop(im.getbbox())
    return im.resize((max(1, round(im.width / f)), max(1, round(im.height / f))), Image.LANCZOS)


def main(folder):
    fonts = Path(folder)
    sheet = Image.new("L", (WIDE, TALL))
    out = {"note": "Invented brands. No real sponsor is shown.", "brands": [], "makers": []}
    x, y, row = 8, 8, 0

    def place(im):
        nonlocal x, y, row
        if x + im.width + 10 > WIDE: x, y, row = 8, y + row + 10, 0
        sheet.paste(im, (x, y))
        rect = [x / WIDE, y / TALL, im.width / WIDE, im.height / TALL]
        x += im.width + 10
        row = max(row, im.height)
        assert y + row < TALL
        return [round(v, 6) for v in rect]
    for line in BRANDS.strip().splitlines():
        key, text, second, font, layout, mark, trade, home = line.split("|")
        name = " ".join(filter(None, [text, second]))
        name = name if text != text.lower() and text != text.upper() else name.title()
        out["brands"].append({"id": key, "name": name.replace("+ Energy", "+ Energy"), "trade": trade, "home": home.split(), "rect": place(logo(fonts, text, second, font, layout, mark))})
    for mark in MAKERS: out["makers"].append({"id": mark, "rect": place(symbol(mark, 110 * FINE).resize((110, 110), Image.LANCZOS))})
    bottom = y + row + 8
    sheet.save(ROOT / "art/sponsors.png", optimize=True)
    lines = ",\n".join(json.dumps(b, ensure_ascii=False, separators=(",", ":")) for b in out["brands"])
    (ROOT / "data/sponsors.json").write_text('{"note":%s,\n"brands":[\n%s],\n"makers":%s}\n' % (json.dumps(out["note"]), lines, json.dumps(out["makers"], separators=(",", ":"))), encoding="utf8")
    print(len(out["brands"]), "brands,", len(MAKERS), "makers, used", bottom, "of", TALL)


main(sys.argv[1])
