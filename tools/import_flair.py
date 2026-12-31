#!/usr/bin/env python3
"""Writes data/flair.json: stars for skill moves and for the weaker foot of real players.

    python3 -I tools/import_flair.py FC26_PLAYERS_CSV

FC26_PLAYERS_CSV is data/players.csv from github.com/ismailoksuz/EAFC26-DataHub, the
table import_positions.py uses as well. Its columns `skill_moves` and `weak_foot` go
from 1 to 5, `player_traits` names those who are known as tricksters or acrobats.
Players are matched to data/squads.json by birth date and a shared word of the name;
somebody who could be two people is left out and gets an estimate in career/flair.gd.
"""
import csv, json, sys
from collections import Counter, defaultdict
from pathlib import Path
import re, unicodedata

HERE = Path(__file__).resolve().parent.parent
FLAT = str.maketrans({"ø": "o", "Ø": "O", "ı": "i", "ł": "l", "Ł": "L", "ß": "ss", "đ": "d", "Đ": "D", "ð": "d", "æ": "ae", "Æ": "Ae"})


def plain(text):
    return {w for w in re.sub("[^a-z]+", " ", unicodedata.normalize("NFKD", text.translate(FLAT)).encode("ascii", "ignore").decode().lower()).split() if len(w) > 2}


data = json.loads((HERE / "data/squads.json").read_text())
people = [dict(zip(data["fields"], row)) for key in data["clubs"] for row in data["clubs"][key]] + [dict(zip(data["fields"], row)) for row in data["free"]]
born = defaultdict(list)
with open(sys.argv[1], newline="", encoding="utf-8") as f:
    for r in csv.DictReader(f):
        traits = r["player_traits"] or ""
        code = r["skill_moves"] + r["weak_foot"] + ("T" if "Trickster" in traits else "") + ("A" if "Acrobatic" in traits else "")
        born[r["dob"][:10]].append((plain(r["short_name"] + " " + r["long_name"]), code))
groups, count = defaultdict(list), 0
for p in people:
    words = plain(p["name"])
    pool = sorted(((len(words & w), code) for w, code in born[p["dob"]] if words & w), key=lambda x: -x[0])
    if not pool or len(pool) > 1 and pool[0][0] == pool[1][0]: continue
    groups[pool[0][1]].append(p["uid"])
    count += 1
note = "Stars for skill moves, stars for the weaker foot, T trickster, A acrobat, from FC 26. Players without a safe match are estimated in career/flair.gd. See tools/import_flair.py."
text = '{"note":%s,"players":{\n%s\n}}\n' % (json.dumps(note), ",\n".join('"%s":"%s"' % (k, " ".join(sorted(v))) for k, v in sorted(groups.items())))
(HERE / "data/flair.json").write_text(text)
print("%d of %d matched, %d KB" % (count, len(people), len(text) // 1024), Counter({k[:1]: 0 for k in groups}) and {s: sum(len(v) for k, v in groups.items() if k[0] == s) for s in "12345"})
