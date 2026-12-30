#!/usr/bin/env python3
"""Writes data/positions.json: the other positions real players are known for.

    python3 -I tools/import_positions.py FC26_PLAYERS_CSV

FC26_PLAYERS_CSV is data/players.csv from github.com/ismailoksuz/EAFC26-DataHub, the
table import_ratings.py uses as well. Its `player_positions` names up to four
positions, best first. Players are matched to data/squads.json by birth date and a
shared word of the name; somebody who could be two people is left out.

Only positions that differ from the one in the squad list are written.
"""
import csv, json, re, sys, unicodedata
from collections import Counter, defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
FLAT = str.maketrans({"ø": "o", "Ø": "O", "ı": "i", "ł": "l", "Ł": "L", "ß": "ss", "đ": "d", "Đ": "D", "ð": "d", "æ": "ae", "Æ": "Ae"})
OURS = {"CDM": "DM", "CM": "CM", "CAM": "AM", "CF": "AM", "LM": "LW", "RM": "RW", "LW": "LW", "RW": "RW", "ST": "ST", "LB": "LB", "LWB": "LB", "RB": "RB", "RWB": "RB", "CB": "CB"}


def plain(text):
    return {w for w in re.sub("[^a-z]+", " ", unicodedata.normalize("NFKD", text.translate(FLAT)).encode("ascii", "ignore").decode().lower()).split() if len(w) > 2}


data = json.loads((HERE / "data/squads.json").read_text())
people = [dict(zip(data["fields"], row)) for key in data["clubs"] for row in data["clubs"][key]] + [dict(zip(data["fields"], row)) for row in data["free"]]
born = defaultdict(list)
with open(sys.argv[1], newline="", encoding="utf-8") as f:
    for r in csv.DictReader(f):
        born[r["dob"][:10]].append((plain(r["short_name"] + " " + r["long_name"]), r["player_positions"]))
out, seen = {}, 0
for p in people:
    if p["role"] == "GK": continue
    words = plain(p["name"])
    pool = [(len(words & w), jobs) for w, jobs in born[p["dob"]] if words & w]
    pool.sort(key=lambda x: -x[0])
    if not pool or len(pool) > 1 and pool[0][0] == pool[1][0]: continue
    jobs = [OURS[j.strip()] for j in pool[0][1].split(",") if j.strip() in OURS]
    if not jobs: continue
    seen += 1
    also = [j for j in dict.fromkeys(jobs) if j != p["role"]]
    if also: out[p["uid"]] = ",".join(also[:3])
note = "Other positions of real players, best first, from the positions listed in FC 26. Players without a second one or without a safe match are left out. See tools/import_positions.py."
text = '{"note":%s,"players":{\n%s\n}}\n' % (json.dumps(note), ",\n".join("%s:%s" % (json.dumps(k), json.dumps(v)) for k, v in sorted(out.items())))
(HERE / "data/positions.json").write_text(text)
print("%d outfield players, %d matched, %d with other positions, %d KB" % (sum(p["role"] != "GK" for p in people), seen, len(out), len(text) // 1024), Counter(v.count(",") + 1 for v in out.values()))
for name in sys.argv[2:]: print(name, [(p["role"], out.get(p["uid"])) for p in people if name in p["name"]])
