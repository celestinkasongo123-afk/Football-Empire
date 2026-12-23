#!/usr/bin/env python3
"""Writes data/club_kits.json, the colours every club's kits are designed from.

    python3 tools/build_kits.py [ARTICLE_CACHE]

1. tools/club_colours.txt: home identity and past change colours, by hand.
2. tools/article_kits.json: 2026-27 shirt, shorts and sock colours from the kit
   boxes of club articles on English Wikipedia. Refreshed when ARTICLE_CACHE
   (made by import_numbers.py) is given. Only the colour values are kept.
3. The two strongest colours of the club badge for everyone else.
"""
import colorsys, json, re, sys
from collections import Counter
from pathlib import Path
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from import_numbers import TITLES
HERE = Path(__file__).resolve().parent.parent
NAMES = {"white": "f7f8fc", "cream": "f3ead2", "silver": "c4cad4", "grey": "8b95a5", "charcoal": "343a46", "black": "14161d", "navy": "142250", "royal": "1b49c4", "blue": "2167d8", "azure": "2ba6e8",
    "sky": "7cc4ee", "turquoise": "18b7b4", "teal": "0d7c80", "mint": "a6ecce", "green": "0c8a48", "olive": "6d7440", "lime": "b9ee2e", "yellow": "ffdc1f", "gold": "d6ae4e", "amber": "f8a51b",
    "orange": "f9731c", "tangerine": "f56a1d", "salmon": "fb8b7a", "pink": "f59cc0", "hotpink": "ee2f86", "red": "d8152c", "crimson": "b3102f", "burgundy": "7a1530", "maroon": "7b1a33", "claret": "74163c",
    "purple": "5c2a94", "lilac": "c3aae6", "brown": "5d3a26", "bronze": "a1683a", "sand": "dcc49a", "coral": "ff6257", "blaugrana": "1d3f94"}


def hexes(text):
    return [NAMES[w] for w in text.split()]


def articles(cache):
    """Kit colours by game club key."""
    clubs = json.loads((HERE / "data/world.json").read_text())["clubs"]
    text, alias = {}, {}
    for file in sorted(Path(cache).glob("part*.json")):
        q = json.loads(file.read_text()).get("query", {})
        for kind in ("normalized", "redirects"):
            for r in q.get(kind, []): alias[r["from"]] = r["to"]
        for page in q.get("pages", []):
            if "revisions" in page: text[page["title"]] = page["revisions"][0]["slots"]["main"]["content"]
    out = {}
    for key, club in clubs.items():
        name = TITLES.get(key, club["name"])
        for _ in range(3): name = alias.get(name, name)
        found = dict(re.findall(r"\|\s*((?:body|shorts|socks|leftarm)[123])\s*=\s*#?([0-9a-fA-F]{6})\s*(?=[|\n}<])", text.get(name, "")))
        sets = [[found.get(part + n, "").lower() for part in ("body", "leftarm", "shorts", "socks")] for n in "123"]
        if sets[0][0]: out[key] = sets
    return out


def badge_colours():
    order = json.loads((HERE / "data/club_marks.json").read_text())
    sheet = Image.open(HERE / "art/club_marks.png").convert("RGBA")
    out = {}
    for slot, key in enumerate(order):
        x, y = slot % 22 * 160, slot // 22 * 160
        tile = sheet.crop((x, y, x + 160, y + 160)).resize((48, 48), Image.LANCZOS)
        votes = Counter()
        for r, g, b, a in tile.getdata():
            if a < 200: continue
            votes[(r // 40, g // 40, b // 40)] += 1
        tones = []
        for (r, g, b), n in votes.most_common(14):
            rgb = tuple(min(255, v * 40 + 20) for v in (r, g, b))
            if n < 24 or any(sum(abs(p - q) for p, q in zip(rgb, t)) < 150 for t in tones): continue
            tones.append(rgb)
        # A strong colour leads. White and black are only used when nothing else is there.
        tones.sort(key=lambda c: -(colorsys.rgb_to_hsv(*(v / 255 for v in c))[1] > .35))
        out[key] = ["%02x%02x%02x" % t for t in tones[:3]]
    return out


def main(cache=""):
    known = HERE / "tools/article_kits.json"
    if cache:
        rows = articles(cache)
        known.write_text("{\n" + ",\n".join(json.dumps(k) + ":" + json.dumps(v, separators=(",", ":")) for k, v in sorted(rows.items())) + "\n}\n")
    current = json.loads(known.read_text())
    world = json.loads((HERE / "data/world.json").read_text())["clubs"]
    art = json.loads((HERE / "data/club_art.json").read_text())
    badges = badge_colours()
    out, tally = {}, Counter()
    for line in (HERE / "tools/club_colours.txt").read_text().splitlines():
        if line.startswith("#") or "|" not in line: continue
        key, home, past = (part.strip() for part in line.split("|"))
        *tones, layout = home.split()
        assert key in world, key
        out[key] = {"home": hexes(" ".join(tones)), "layout": layout, "past": hexes(past)}
        tally["hand"] += 1
    for key in world:
        row = out.get(key)
        now = current.get(key)
        if row is None:
            tones = badges.get(key) or [art.get(key, {}).get("color", "2a4a8c")]
            if now:
                body, arm, shorts, socks = now[0]
                second = arm if arm and arm != body else next((t for t in tones if t != body), "ffffff")
                row = {"home": [body, second, shorts or body, socks or body], "layout": "sleeves" if arm and arm != body else "", "past": []}
                tally["article"] += 1
            else:
                main_tone = art.get(key, {}).get("color") or tones[0]
                second = next((t for t in tones if sum(abs(int(t[i:i + 2], 16) - int(main_tone[i:i + 2], 16)) for i in (0, 2, 4)) > 170), "ffffff")
                row = {"home": [main_tone, second, "", ""], "layout": "", "past": []}
                tally["badge"] += 1
            out[key] = row
        if now:
            row["now"] = [s for s in now[1:] if s[0]]
            if row["now"]: tally["change kits"] += 1
    # How well known a club is, from the squad estimates. Big sponsors look at it.
    squads = json.loads((HERE / "data/squads.json").read_text())["clubs"]
    hand = {line.split("|")[0].strip() for line in (HERE / "tools/club_colours.txt").read_text().splitlines() if "|" in line and not line.startswith("#")}
    for key, row in out.items():
        best = sorted((p[8] for p in squads.get(key, [])), reverse=True)[:11]
        level = round(max(0, min(100, (sum(best) / 11 - 40) * 2.1))) if len(best) >= 8 else 0
        row["fame"] = max(level, 42 if key in hand else 12)
    (HERE / "data/club_kits.json").write_text("{\n" + ",\n".join(json.dumps(k) + ":" + json.dumps(v, separators=(",", ":")) for k, v in sorted(out.items())) + "\n}\n")
    print(len(out), dict(tally))


main(*sys.argv[1:2])
