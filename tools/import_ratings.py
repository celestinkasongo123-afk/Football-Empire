#!/usr/bin/env python3
"""Writes data/ratings.json: overall, potential and six attributes per real player.

    python3 -I tools/import_ratings.py FC27_JSONL FC26_PLAYERS_CSV EFOOTBALL_JSONL...

FC27_JSONL holds one man per line from ea.com/games/ea-sports-fc/ratings (id, ovr,
name, common, dob, pos, team, nat, stats). FC26_PLAYERS_CSV is data/players.csv
from github.com/ismailoksuz/EAFC26-DataHub. It gives the potential, which EA does
not publish, and the ratings of men who left the game. EFOOTBALL_JSONL holds
ordinary cards from pesdb.net (league, name, pos, ovr) for leagues EA lacks.
All of them are matched to data/squads.json by birth date and name, or by name
and league for eFootball.

Last number of a row: 0 FC 27, 1 FC 26 moved on by a year, 2 estimate, 3 eFootball.
"""
import csv, json, re, statistics as st, sys, unicodedata
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
DATE = (2026, 7, 19)
FLAT = str.maketrans({"ø": "o", "Ø": "O", "ı": "i", "ł": "l", "Ł": "L", "ß": "ss", "đ": "d", "Đ": "D", "ð": "d", "æ": "ae", "Æ": "Ae"})
# Leagues on pesdb.net and the country code in club keys.
CARDS = {"18": "br", "17": "co", "21": "ar", "26": "jp", "27": "jp", "14": "tr", "1": "sco", "3": "nl", "15": "pt", "24": "mx"}
MIXED = {"16": ("gr", "at", "sco", "be")}	# one list for several countries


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
for p in people:
    p["words"] = set(plain(p["name"]))


def match(entries):
    """uid to entry. Entries carry id, dob and the set of name words."""
    born, named, used, found = defaultdict(list), defaultdict(list), set(), {}
    for x in entries:
        born[x["dob"]].append(x)
        for w in x["words"]: named[w].append(x)
    for p in people:
        long = {w for w in p["words"] if len(w) > 2} or p["words"]
        best = max(born[p["dob"]], key=lambda x: len(long & x["words"]), default=None)
        if not (best and long & best["words"]):
            # The date can be a day or a typing error off. Then the whole name counts.
            best = None
            if len(p["words"]) > 1:
                pool = [x for x in named[max(p["words"], key=len)] if p["words"] <= x["words"] and abs(int(x["dob"][:4]) - int(p["dob"][:4])) <= 1]
                if len(pool) == 1: best = pool[0]
        if best and best["id"] not in used:
            used.add(best["id"])
            found[p["uid"]] = best
    # Other spellings: same surname, nearly the same birth date, same club.
    for p in people:
        if p["uid"] in found or not p["key"]: continue
        last = plain(p["name"])[-1:]
        club = {w for w in p["key"].split(".")[1].split("-") if len(w) > 3}
        near = lambda x: club & set(plain(x["club"]))
        pool = [x for x in named.get(last[0] if last else "", []) if x["id"] not in used and days(x["dob"], p["dob"]) <= 400 and near(x)]
        # Two men of one club on one birthday are nearly always the same man.
        if not pool: pool = [x for x in born[p["dob"]] if x["id"] not in used and near(x) and set("".join(plain(x["name"]))[:1] + "".join(plain(x["name"])[-1:])[:1]) & set(w[0] for w in p["words"])]
        if len(pool) == 1:
            used.add(pool[0]["id"])
            found[p["uid"]] = pool[0]
    return found


def days(a, b):
    from datetime import date
    return abs((date(*map(int, a.split("-"))) - date(*map(int, b.split("-")))).days)


now, seen = [], set()
for line in open(sys.argv[1], encoding="utf-8"):
    x = json.loads(line)
    if x["id"] in seen or not x["dob"]: continue
    seen.add(x["id"])
    m, d, y = x["dob"].split(" ")[0].split("/")
    x["dob"] = "%s-%02d-%02d" % (y, int(m), int(d))
    x["words"] = set(plain(x["name"] + " " + (x["common"] or "")))
    x["club"] = x["team"]
    now.append(x)
before = []
for x in csv.DictReader(open(sys.argv[2], encoding="utf-8-sig")):
    x["club"], x["name"] = x["club_name"], x["long_name"]
    x["id"], x["words"] = x["player_id"], set(plain(x["long_name"] + " " + x["short_name"]))
    before.append(x)
new, old = match(now), match(before)
taken = {x["id"]: uid for uid, x in new.items()}
who = {p["uid"]: p for p in people}
for p in people:
    for x in now if p["uid"] not in new and p["key"] else []:
        if p["words"] <= x["words"] and len(p["words"]) > 1 and x["id"] in taken and who[taken[x["id"]]]["key"] == p["key"] and days(x["dob"], p["dob"]) <= 400:
            print("listed twice:", p["key"], p["uid"], p["name"], p["dob"], "and", taken[x["id"]], who[taken[x["id"]]]["name"])
last_year = {int(x["id"]): x for x in before}	# the same numbers in both games
for uid, x in new.items():
    if x["id"] in last_year: old[uid] = last_year[x["id"]]

cards = defaultdict(list)
for path in sys.argv[3:]:
    for line in open(path, encoding="utf-8"):
        x = json.loads(line)
        for land in MIXED.get(x["league"], ()): cards[land, " ".join(sorted(plain(x["name"])))].append(x)
        if x["league"] in CARDS: cards[CARDS[x["league"]], " ".join(sorted(plain(x["name"])))].append(x)
ROLE = {"GK": "GK", "CB": "D", "LB": "D", "RB": "D", "DMF": "M", "CMF": "M", "AMF": "M", "LMF": "W", "RMF": "W", "LWF": "W", "RWF": "W", "SS": "W", "CF": "F"}
SIDE = {"GK": "GK", "CB": "D", "LB": "D", "RB": "D", "DM": "MD", "CM": "M", "AM": "MWF", "LW": "WFM", "RW": "WFM", "ST": "FW", "DEF": "D", "MID": "MW", "FWD": "FW"}
card = {}
short = defaultdict(list)
for (land, words), xs in cards.items():
    for w in set(plain(xs[0]["name"])[-1:]): short[land, w].append(((land, words), xs))
for p in people:
    pool = cards.get((p["key"].split(".")[0], " ".join(sorted(p["words"]))), [])
    if len(pool) > 1 or len(p["words"]) == 1: pool = [x for x in pool if ROLE.get(x["pos"], "") in SIDE[p["role"]]]
    if not pool and len(p["words"]) > 1 and p["key"]:
        # Initials instead of the first name, or a shorter name.
        order = plain(p["name"])
        pool = [x for (land, words), xs in short[p["key"].split(".")[0], order[-1]] for x in xs if set(plain(x["name"])) <= p["words"] or plain(x["name"])[0] == order[0][0]]
        pool = [x for x in pool if len(plain(x["name"])) > 1 and ROLE.get(x["pos"], "") in SIDE[p["role"]]]
    if len({x["ovr"] for x in pool}) == 1: card[p["uid"]] = pool[0]["ovr"]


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
    if p["uid"] in new and p["worth"] > 0: steps[p["worth"] // 4].append(new[p["uid"]]["ovr"])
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


def moved(p):
    value = int(old[p["uid"]]["overall"]) + drift(p, old[p["uid"]])
    if p["worth"] > 0: value += clamp((market(p) - value) * (.38 if age(p["dob"]) <= 27 else .15), -3, 4)
    return value


# Straight line from eFootball to FC 27 through men who are in both.
both = [(card[u], new[u]["ovr"]) for u in card if u in new]
mx, my = st.mean(a for a, _ in both), st.mean(b for _, b in both)
slope = sum((a - mx) * (b - my) for a, b in both) / sum((a - mx) ** 2 for a, _ in both)
convert = lambda v: my + (v - mx) * slope
print("eFootball %.1f is FC %.1f, slope %.2f, average distance %.2f over %d men" % (mx, my, slope, st.mean(abs(convert(a) - b) for a, b in both), len(both)))
check = [round(moved(p)) - new[p["uid"]]["ovr"] for p in people if p["uid"] in new and p["uid"] in old]
print("FC 26 moved on against FC 27: average distance %.2f, mean error %.2f over %d men" % (st.mean(map(abs, check)), st.mean(check), len(check)))
guess = [round(market(p)) - new[p["uid"]]["ovr"] for p in people if p["uid"] in new and p["worth"] > 0]
print("market estimate against FC 27: average distance %.2f over %d men" % (st.mean(map(abs, guess)), len(guess)))


def sheet27(v, keeper):
    m = lambda *keys: sum(v.get(k) or 0 for k in keys) / len(keys)
    if keeper: return [m("sprintSpeed", "acceleration"), 22, m("gkKicking"), m("gkHandling"), m("gkDiving", "gkReflexes", "gkPositioning", "gkHandling"), m("stamina")]
    return [m("pac"), m("finishing", "sho"), m("pas"), m("ballControl", "dri"), m("def"), m("stamina")]


def sheet26(x, keeper):
    m = lambda *keys: sum(float(x[k] or 0) for k in keys) / len(keys)
    if keeper: return [m("goalkeeping_speed") or 45, 22, m("goalkeeping_kicking"), m("goalkeeping_handling"),
        m("goalkeeping_diving", "goalkeeping_reflexes", "goalkeeping_positioning", "goalkeeping_handling"), m("power_stamina")]
    return [m("pace"), m("attacking_finishing", "shooting"), m("passing"), m("skill_ball_control", "dribbling"), m("defending"), m("power_stamina")]


def known(p):
    u = p["uid"]
    return new[u]["ovr"] if u in new else convert(card[u]) if u in card and u not in old else moved(p) if u in old else None


level = {}
for key in data["clubs"]:
    values = [v for v in (known(p) for p in people if p["key"] == key) if v is not None]
    if len(values) > 4: level[key] = st.median(values)
nation = defaultdict(list)
for key, v in level.items(): nation[key.split(".")[0]].append(v)
usual = st.median(x["ovr"] for x in new.values())

out, count = {}, [0, 0, 0, 0]
for p in people:
    u, a, keeper = p["uid"], age(p["dob"]), p["role"] == "GK"
    rating, kind = known(p), 0 if u in new else 1 if u in old else 3 if u in card else 2
    if rating is None:
        # Worth says how he compares, the club or country says at which level.
        here = level.get(p["key"], st.median(nation.get(p["key"].split(".")[0], [usual - 2])))
        rating = here - 3 - max(0, 21 - a) - max(0, a - 34)
        if p["worth"] > 0: rating = market(p) - max(0, 19 - a)
    rating = round(clamp(rating, 45, 93))
    if u in old: best = int(old[u]["potential"]) + max(0, rating - int(old[u]["overall"]) - 2) // 2
    else: best = rating + round(max(0, 27 - a) * .9)
    # From the late twenties on there is little left to come.
    best = round(clamp(best, rating, 95 if a < 26 else rating + (2 if a < 29 else 0)))
    count[kind] += 1
    row = [rating, best]
    if u in new and (new[u]["pos"] == "GK") == keeper and new[u]["stats"].get("stamina"):
        row += [round(clamp(v, 20, 97)) for v in sheet27(new[u]["stats"], keeper)]
    elif u in old and ("GK" in old[u]["player_positions"]) == keeper:
        row += [round(clamp(v + rating - int(old[u]["overall"]), 20, 97)) for v in sheet26(old[u], keeper)]
    out[u] = row + [kind]
note = "Overall, potential, then pace, finishing, passing, control, defending, stamina where known. Last number: 0 FC 27, 1 FC 26 moved on by a year, 2 estimate, 3 eFootball converted to the same scale."
text = '{"note":%s,"players":{\n%s\n}}\n' % (json.dumps(note), ",\n".join("%s:%s" % (json.dumps(k), json.dumps(v, separators=(",", ":"))) for k, v in sorted(out.items())))
(HERE / "data/ratings.json").write_text(text)
print("FC 27 %d, FC 26 %d, estimates %d, eFootball %d, %d KB" % (*count, len(text) // 1024))
if "FE_SHOW" in __import__("os").environ:
    teams = sorted(((st.mean(sorted((out[p["uid"]][0] for p in people if p["key"] == k), reverse=True)[:11]), k) for k in data["clubs"] if len(data["clubs"][k]) > 10), reverse=True)
    print([f"{k} {v:.0f}" for v, k in teams[:16]], [f"{k} {v:.0f}" for v, k in teams[-8:]])
    left = [p for p in people if out[p["uid"]][-1] != 0 and p["worth"] > 60]
    print("valuable men without an FC 27 rating:", [(p["name"], p["dob"], p["key"], out[p["uid"]]) for p in sorted(left, key=lambda p: -p["worth"])[:30]])
