"""Build the offline historical player directory from openfootball/players."""
import datetime
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import unicodedata

REV = "125d20f7cc06cac7e758b40df535a7695632680a"
BASE = "https://github.com/openfootball/players/blob/" + REV + "/"

def fold(name):
    return "".join(c for c in unicodedata.normalize("NFKD", name.lower())
                   if not unicodedata.combining(c))

def build(root):
    def git(*args):
        return subprocess.check_output(["git", "-C", root, *args]).decode()
    if git("rev-parse", "HEAD").strip() != REV or git("status", "--porcelain"):
        raise ValueError("Use a clean checkout of " + REV)
    players, sources = {}, {}
    rejected = 0
    for path in sorted(root.glob("*/*/*.players.txt")):
        if path.relative_to(root).parts[0] == "attic":
            continue
        lines = path.read_text(encoding="utf-8-sig").splitlines()
        country = next(x[1:].strip() for x in lines if re.match(r"^=\s+\S", x))
        sources[country] = BASE + path.relative_to(root).as_posix()
        for number, line in enumerate(lines, 1):
            if "b." not in line or line.startswith("#"):
                continue
            match = re.fullmatch(r"([^,]+),\s*([GDMF]),[^,]*,\s*b\.\s*(\d+ \w+ \d{4})(?:\s*@.*)?", line.strip())
            if not match:
                rejected += 1
                continue
            name, role, birthday = match.groups()
            name = name.strip()
            try:
                dob = datetime.datetime.strptime(birthday, "%d %b %Y").date().isoformat()
            except ValueError:
                rejected += 1
                continue
            key = hashlib.sha256((fold(name)+"|"+dob).encode()).hexdigest()[:20]
            players.setdefault(key, [name, country, role, dob, fold(name+" "+country), key, number])
    print(len(players), "name/date records,", len(sources), "source groups,", rejected, "unparsed")
    return dict(revision=REV, date="2024-06-17", license="CC0-1.0",
                status="Single-source historical data", sources=sources,
                players=sorted(players.values(), key=lambda row: row[4]))

if __name__ == "__main__":
    data = build(Path(sys.argv[1]))
    # Where every row comes from stays in the repository. The game never reads it, so it is not in the download.
    origin = dict(note="Source of every row of players.json, in the same order: id made from the source line, line number in the file of the country.",
                  revision=REV, rows=[row[5:] for row in data["players"]])
    data["players"] = [row[:5] for row in data["players"]]
    Path("data/players_origin.json").write_text(json.dumps(origin, ensure_ascii=False, separators=(",", ":")))
    Path("data/players.json").write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":"))+"\n")
