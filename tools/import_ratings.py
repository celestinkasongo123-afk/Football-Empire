#!/usr/bin/env python3
"""Writes data/ratings.json: overall, potential and six attributes per real player.

    python3 -I tools/import_ratings.py FC26_PLAYERS_CSV

FC26_PLAYERS_CSV is data/players.csv from github.com/ismailoksuz/EAFC26-DataHub,
a copy of the Kaggle set "FC 26 (FIFA 26) Player Data" (September 2025).
tools/fc27_top.txt adds published FC 27 overalls. Players are matched to
data/squads.json by birth date and name. FC 26 numbers are moved on by a year
with age, potential and market worth. Everybody else gets an estimate from
players of similar worth, or from his club.

Last number of a row: 0 published FC 27, 1 FC 26 moved on, 2 estimate.
"""
import csv, json, re, statistics as st, sys, unicodedata
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
DATE = (2026, 7, 19)
FLAT = str.maketrans({"ø": "o", "Ø": "O", "ı": "i", "ł": "l", "Ł": "L", "ß": "ss", "đ": "d", "Đ": "D", "ð": "d", "æ": "ae", "Æ": "Ae"})


def plain(text):
    return re.sub("[^a-z]+", " ", unicodedata.normalize("NFKD", text.translate(FLAT)).encode("ascii", "ignore").decode().lower()).split()


def clamp(v, low, high):
    return max(low, min(high, v))


def age(dob):
    y, m, d = map(int, dob.split("-"))
    return DATE[0] - y - ((m, d) > DATE[1:])


data = json.loads((HERE / "data/squads.json").read_text())
people = [dict(zip(data["fields"], row), key=key) for key in data["clubs"] for row in data["clubs"][key]]
people += [dict(zip(data["fields"], row), key="") for row in data["free"]]
source = list(csv.DictReader(open(sys.argv[1], encoding="utf-8-sig")))
born, named = defaultdict(list), defaultdict(list)
for x in source:
    x["words"] = set(plain(x["long_name"] + " " + x["short_name"]))
    born[x["dob"]].append(x)
    for w in x["words"]:
        named[w].append(x)

used, found = set(), {}
for p in people:
    words = set(plain(p["name"]))
    long = {w for w in words if len(w) > 2} or words
    best = max(born[p["dob"]], key=lambda x: (len(long & x["words"]), x["club_name"] != ""), default=None)
    if not (best and long & best["words"]):
        # The date can be a day or a typing error off. Then the whole name counts.
        best = None
        if len(words) > 1:
            pool = [x for x in named[max(words, key=len)] if words <= x["words"] and abs(int(x["dob"][:4]) - int(p["dob"][:4])) <= 1]
            if len(pool) == 1:
                best = pool[0]
    if best and best["player_id"] not in used:
        used.add(best["player_id"])
        found[p["uid"]] = best


def drift(p, x):
    """Expected change of the overall within a year."""
    a, gap = age(p["dob"]), int(x["potential"]) - int(x["overall"])
    if a <= 21: return .24 * gap
    if a <= 24: return .20 * gap
    if a <= 27: return .12 * gap
    return 0 if a <= 31 else -.7 if a <= 33 else -1.3 if a <= 35 else -2


# What the market usually pays for a rating, by worth in steps of four.
steps = defaultdict(list)
for p in people:
    if p["uid"] in found and p["worth"] > 0:
        steps[p["worth"] // 4].append(int(found[p["uid"]]["overall"]) + drift(p, found[p["uid"]]))
curve, top = {}, 0
for s in range(26):
    near = [v for k in (s - 1, s, s + 1) for v in steps.get(k, [])]
    top = max(top, st.median(near) if len(near) > 7 else top)
    curve[s] = top
floor = min(v for v in curve.values() if v)
curve = {s: v or floor - 1 for s, v in curve.items()}


def market(p):
    s = p["worth"] / 4
    low = int(s)
    return curve[low] + (curve[min(25, low + 1)] - curve[low]) * (s - low)


def moved(p, x):
    now = int(x["overall"]) + drift(p, x)
    if p["worth"] > 0:
        now += clamp((market(p) - now) * (.38 if age(p["dob"]) <= 27 else .15), -3, 4)
    return now


def sheet(x, by, keeper):
    v = lambda *keys: sum(float(x[k] or 0) for k in keys) / len(keys)
    if keeper:
        out = [v("goalkeeping_speed") or 45, 22, v("goalkeeping_kicking"), v("goalkeeping_handling"),
            v("goalkeeping_diving", "goalkeeping_reflexes", "goalkeeping_positioning", "goalkeeping_handling"), v("power_stamina")]
    else:
        out = [v("pace"), v("attacking_finishing", "shooting"), v("passing"), v("skill_ball_control", "dribbling"), v("defending"), v("power_stamina")]
    return [round(clamp(n + by, 20, 97)) for n in out]


official = {}
for line in (HERE / "tools/fc27_top.txt").read_text().splitlines():
    if not line or line[0] == "#": continue
    value, names = line.split(":", 1)
    for name in names.split("|"):
        name, _, club = name.strip().partition(" @")
        words = set(plain(name))
        pool = [p for p in people if words <= set(plain(p["name"])) or words <= found.get(p["uid"], {"words": set()})["words"]]
        if club and any(p["key"] == club for p in pool): pool = [p for p in pool if p["key"] == club]
        pool.sort(key=lambda p: (p["worth"], int(found.get(p["uid"], {"overall": 0})["overall"])), reverse=True)
        if pool: official[pool[0]["uid"]] = int(value)
        else: print("not in the game:", name)

# How good the forecast is where the real FC 27 number is known.
errors = [round(moved(p, found[p["uid"]])) - official[p["uid"]] for p in people if p["uid"] in official and p["uid"] in found]
print("forecast against %d published ratings: mean error %.2f, average distance %.2f, worst %d" % (len(errors), st.mean(errors), st.mean(map(abs, errors)), max(errors, key=abs)))

level = {}
for key in data["clubs"]:
    known = [moved(p, found[p["uid"]]) for p in people if p["key"] == key and p["uid"] in found]
    if len(known) > 4: level[key] = st.median(known)
usual = st.median(moved(p, found[p["uid"]]) for p in people if p["uid"] in found)

out, count = {}, [0, 0, 0]
for p in people:
    a, x, keeper = age(p["dob"]), found.get(p["uid"]), p["role"] == "GK"
    if x: rating = moved(p, x)
    elif p["worth"] > 0: rating = market(p) - max(0, 19 - a)
    else: rating = level.get(p["key"], usual - 2) - 3 - max(0, 21 - a) - max(0, a - 34)
    kind = 1 if x else 2
    if p["uid"] in official: rating, kind = official[p["uid"]], 0
    rating = round(clamp(rating, 45, 93))
    if x: best = int(x["potential"]) + max(0, rating - int(x["overall"]) - 2) // 2
    else: best = rating + round(max(0, 27 - a) * .9)
    # From the late twenties on there is little left to come.
    best = round(clamp(best, rating, 95 if a < 26 else rating + (2 if a < 29 else 0)))
    count[kind] += 1
    row = [rating, best]
    if x and ("GK" in x["player_positions"]) == keeper: row += sheet(x, rating - int(x["overall"]), keeper)
    out[p["uid"]] = row + [kind]
note = "Overall, potential, then pace, finishing, passing, control, defending, stamina where known. Last number: 0 published FC 27 overall, 1 FC 26 (September 2025) moved on by a year, 2 estimate."
text = '{"note":%s,"players":{\n%s\n}}\n' % (json.dumps(note), ",\n".join("%s:%s" % (json.dumps(k), json.dumps(v, separators=(",", ":"))) for k, v in sorted(out.items())))
(HERE / "data/ratings.json").write_text(text)
print("published %d, moved on %d, estimated %d, %d KB" % (*count, len(text) // 1024))
if len(sys.argv) > 2:
    teams = sorted(((st.mean(sorted((out[p["uid"]][0] for p in people if p["key"] == k), reverse=True)[:11]), k) for k in data["clubs"] if len(data["clubs"][k]) > 10), reverse=True)
    print([f"{k} {v:.0f}" for v, k in teams[:16]], [f"{k} {v:.0f}" for v, k in teams[-8:]])
    print(curve)
    for p in sorted(people, key=lambda p: -out[p["uid"]][0])[:110]: print(p["name"], out[p["uid"]], end="; ")
