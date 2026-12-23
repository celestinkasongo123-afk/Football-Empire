#!/usr/bin/env python3
"""Moves the players of data/squads.json to their clubs in FC 27 and adds real
players that were missing.

    python3 -I tools/import_transfers.py FC27_JSONL FC26_PLAYERS_CSV

Both files are described in tools/import_ratings.py. EA teams are tied to clubs by
the players both lists share, or by name. Run this after tools/import_squads.py and
before tools/import_numbers.py and tools/import_ratings.py. A second run changes
nothing. Clubs EA has no licence for keep their players, except those who are listed
elsewhere now.
"""
import csv, json, re, sys, unicodedata
from collections import Counter, defaultdict
from datetime import date
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
FLAT = str.maketrans({"ø": "o", "Ø": "O", "ı": "i", "ł": "l", "Ł": "L", "ß": "ss", "đ": "d", "Đ": "D", "ð": "d", "æ": "ae", "Æ": "Ae"})
PLAIN = set("fc cf sc ac afc sk cd as sv club de fk ssc rc kv the football sp ud ad us ca".split())
# Shortened or different names in the game.
TEAMS = {"Preston": "en.preston-north-end-fc", "Charlton Ath": "en.charlton-athletic-fc", "Cambridge Utd": "en.cambridge-united", "MK Dons": "en.milton-keynes-dons",
    "Sheffield Utd": "en.sheffield-united-fc", "Qingdao W. Coast": "cn.qingdao-west-coast", "SZ Peng City": "cn.shenzhen-peng-city", "Tianjin JMT FC": "cn.tianjin-jinmen-tiger",
    "Zhejiang Pro": "cn.zhejiang-professional", "R. Racing Club": "es.real-racing-club-de-santander", "ESTAC Troyes": "fr.es-troyes-ac", "Marítimo da Madeira": "pt.cs-maritimo",
    "SC Austria": "at.austria-lustenau", "QPR": "en.queens-park-rangers-fc", "Chengdu FC": "cn.chengdu-rongcheng", "Beijing FC": "cn.beijing-guoan"}
NATIONS = {"Holland": "Netherlands", "United States": "USA", "Korea Republic": "South Korea", "Congo DR": "DR Congo", "Republic of Ireland": "Ireland", "Cape Verde Islands": "Cape Verde", "China PR": "China"}
ROLES = {"GK": "GK", "RB": "RB", "RWB": "RB", "LB": "LB", "LWB": "LB", "CB": "CB", "CDM": "DM", "CM": "CM", "CAM": "AM", "RM": "RW", "RW": "RW", "LM": "LW", "LW": "LW", "ST": "ST", "CF": "ST"}
LANDS = {"en": "England", "cn": "China PR", "at": "Austria", "de": "Germany", "es": "Spain", "fr": "France", "it": "Italy", "pt": "Portugal", "nl": "Holland", "tr": "Türkiye", "sco": "Scotland",
    "gr": "Greece", "ar": "Argentina", "co": "Colombia", "br": "Brazil", "jp": "Japan", "mx": "Mexico", "eg": "Egypt", "ma": "Morocco", "dz": "Algeria", "be": "Belgium"}
IBERIA = {"Spain", "Argentina", "Colombia", "Mexico", "Uruguay", "Paraguay", "Chile", "Peru", "Ecuador", "Venezuela", "Bolivia", "Costa Rica", "Honduras", "Panama", "Guatemala", "El Salvador"}
MOST = 25


def plain(text):
    return re.sub("[^a-z0-9]+", " ", unicodedata.normalize("NFKD", text.translate(FLAT)).encode("ascii", "ignore").decode().lower()).split()


def days(a, b):
    return abs((date(*map(int, a.split("-"))) - date(*map(int, b.split("-")))).days)


data = json.loads((HERE / "data/squads.json").read_text())
world = json.loads((HERE / "data/world.json").read_text())
names = {k: v["name"] for k, v in world["clubs"].items()}
FIELDS = data["fields"]
people = [dict(zip(FIELDS, row), key=key) for key in data["clubs"] for row in data["clubs"][key]] + [dict(zip(FIELDS, row), key="") for row in data["free"]]
old = {int(r["player_id"]): r for r in csv.DictReader(open(sys.argv[2], encoding="utf-8-sig"))}
ea, seen = [], set()
for line in open(sys.argv[1], encoding="utf-8"):
    x = json.loads(line)
    if x["id"] in seen or not x["dob"]: continue
    seen.add(x["id"])
    m, d, y = x["dob"].split(" ")[0].split("/")
    x["dob"] = "%s-%02d-%02d" % (y, int(m), int(d))
    x["words"] = set(plain(x["name"] + " " + (x["common"] or "") + " " + (old[x["id"]]["short_name"] if x["id"] in old else "")))
    ea.append(x)

born, named, taken, card = defaultdict(list), defaultdict(list), {}, {}
for x in ea:
    born[x["dob"]].append(x)
    for w in x["words"]: named[w].append(x)
for p in people:
    words = set(plain(p["name"]))
    long = {w for w in words if len(w) > 2} or words
    best = max(born[p["dob"]], key=lambda x: len(long & x["words"]), default=None)
    if p["uid"].startswith("ea-"): best = next((x for x in ea if "ea-%d" % x["id"] == p["uid"]), None)
    elif not (best and long & best["words"]):
        pool = [x for x in named[max(words, key=len)] if words <= x["words"] and abs(int(x["dob"][:4]) - int(p["dob"][:4])) <= 1] if len(words) > 1 else []
        best = pool[0] if len(pool) == 1 else None
    if best and best["id"] not in taken:
        taken[best["id"]] = p
        card[p["uid"]] = best

votes = defaultdict(Counter)
for p in people:
    if p["uid"] in card and p["key"]: votes[card[p["uid"]]["team"]][p["key"]] += 1
team = dict(TEAMS)
for t, c in votes.items():
    k, n = c.most_common(1)[0]
    if t not in team and n >= 5 and n >= .45 * sum(c.values()): team[t] = k
locals_, core = defaultdict(Counter), lambda t: {w for w in plain(t) if w not in PLAIN}
for x in ea: locals_[x["team"]][x["nat"]] += 1
for key in names:
    if key in team.values(): continue
    mine = core(key.split(".", 1)[1].replace("-", " ")) | core(names[key])
    pool = [t for t in locals_ if t not in team and core(t) and core(t) <= mine and locals_[t][LANDS.get(key.split(".")[0], "")] >= 5 and not key.endswith("-ii")]
    if len(pool) == 1: team[pool[0]] = key
print(len(team), "EA teams are clubs of the game")

# Another spelling: same club, same birthday, same first letter.
for p in people:
    if p["uid"] in card or not p["key"]: continue
    pool = [x for x in born[p["dob"]] if x["id"] not in taken and team.get(x["team"]) == p["key"] and plain(x["name"])[:1] and plain(p["name"])[:1] and plain(x["name"])[0][0] == plain(p["name"])[0][0]]
    if len(pool) == 1: taken[pool[0]["id"]], card[p["uid"]] = p, pool[0]

gone = moved = came = 0
for p in people:
    if p["uid"] not in card or not card[p["uid"]]["team"]: continue
    key = team.get(card[p["uid"]]["team"], "")
    if key == p["key"]: continue
    # Free transfers and clubs outside the game leave a gap.
    moved, gone, came = moved + bool(key and p["key"]), gone + (not key), came + bool(key and not p["key"])
    p["key"], p["shirt"] = key, 0

# Men EA does not list at a licensed club: they stay when the club's squad list on
# Wikipedia gives them a number, otherwise they have left.
shirts = json.loads((HERE / "tools/shirt_numbers.json").read_text())
numbered = Counter(p["key"] for p in people if p["uid"] in shirts)
left = [p for p in people if p["uid"] not in card and p["key"] in team.values() and numbered[p["key"]] >= 11 and p["uid"] not in shirts]
print(len(left), "no longer listed anywhere at their club:", ", ".join(p["name"] for p in sorted(left, key=lambda p: -p["worth"])[:40]))
for p in left: p["key"] = ""


def short(x):
    """The name he goes by: from FC 26 when known, else first name and surname."""
    full = x["common"] or x["name"]
    words = full.split()
    if x["common"]: return full
    if x["id"] in old:
        s = old[x["id"]]["short_name"]
        if "." not in s: return s
        last = s.split(". ", 1)[-1]
        if last.split()[0] in words: return words[0] + " " + last
    if len(words) > 2 and x["nat"] in IBERIA: return words[0] + " " + words[-2 if len(words) < 5 else -2]
    return words[0] + " " + words[-1] if len(words) > 3 else full


STEPS = [(55, 6), (64, 14), (67, 32), (70, 40), (72, 48), (76, 64), (78, 72), (80, 80), (84, 88), (88, 96), (92, 100)]


def worth(v):
    for (a, x), (b, y) in zip(STEPS, STEPS[1:]):
        if v <= b: return round(max(1, x + (y - x) * (v - a) / (b - a)))
    return 100


# Clubs that play in one of the leagues of the game.
code = (HERE / "career/universe.gd").read_text()
extra = re.findall(r'"([^"]+)"', re.search(r"const EXTRA\s*:?=\s*\[(.*?)\]", code, re.S)[1]) + ["be.1", "sco.1", "at.1", "gr.1", "tr.1"]
active = {k for c in world["competitions"] for k in c["clubs"]} | {k for key in extra for r in world["history"][key] if r[0] >= "2025-" for k in r[1:3]}
new = 0
for x in ea:
    if x["id"] in taken or x["team"] not in team or team[x["team"]] not in active or x["pos"] not in ROLES: continue
    height = int(old[x["id"]]["height_cm"]) if x["id"] in old else 0
    people.append({"uid": "ea-%d" % x["id"], "name": short(x), "dob": x["dob"], "nation": NATIONS.get(x["nat"], x["nat"]), "role": ROLES[x["pos"]], "foot": "Left" if x["foot"] == 2 else "Right",
        "height": height, "caps": 0, "worth": worth(x["ovr"]), "squad": 0, "shirt": 0, "key": team[x["team"]]})
    card["ea-%d" % x["id"]] = x
    new += 1

looks = json.loads((HERE / "data/looks.json").read_text())
clubs, free, out = defaultdict(list), [], 0
level = lambda p: (card[p["uid"]]["ovr"] if p["uid"] in card else 0, p["worth"])
for p in sorted(people, key=lambda p: (-p["worth"], p["uid"])):
    if p["key"]: clubs[p["key"]].append(p)
    elif p["squad"] or p["uid"] in looks: free.append(p)
    else: out += 1
rows = {}
for key in sorted(clubs):
    keep = sorted(clubs[key], key=lambda p: (p["squad"] or p["uid"] in looks, level(p)), reverse=True)[:MOST]
    if sum(p["role"] == "GK" for p in keep) < 2:
        spare = [p for p in sorted(clubs[key], key=level, reverse=True) if p["role"] == "GK" and p not in keep]
        keep = keep[:MOST - 1] + spare[:1] if spare and len(keep) == MOST else keep + spare[:1]
    out += len(clubs[key]) - len(keep)
    rows[key] = [p for p in clubs[key] if p in keep]
line = lambda p: [shirts.get(p["uid"], 0) if f == "shirt" and p["key"] else 0 if f == "shirt" else p[f] for f in FIELDS]
data["clubs"] = {k: [line(p) for p in v] for k, v in rows.items()}
data["free"] = [line(p) for p in free]
data["date"] = "2026-12-23"
data["note"] = "Names, birth dates, nations, clubs, heights, feet and caps are source facts. Clubs follow FC 27 where it lists the player, see tools/import_transfers.py. Worth is an estimate."
if "https://www.ea.com/games/ea-sports-fc/ratings" not in data["sources"]: data["sources"].append("https://www.ea.com/games/ea-sports-fc/ratings")
text = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("]],", "]],\n").replace("],[", "],\n[")
(HERE / "data/squads.json").write_text(text + "\n")
print(f"{moved} moved inside the game, {gone} left it, {came} joined from outside, {new} new men, {out} without a place")
print(f"{sum(map(len, rows.values()))} players at {len(rows)} clubs, {len(free)} more in national squads only")
