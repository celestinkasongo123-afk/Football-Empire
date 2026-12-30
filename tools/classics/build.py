#!/usr/bin/env python3
"""matches.txt and people.txt -> data/classics.json

    python3 tools/classics/build.py [--worldcup DIR] [--reports DIR]

With --worldcup (a clone of github.com/jfjelstul/worldcup, CC BY-SA 4.0) and --reports
(match reports saved as ev_*.json) every line-up is compared with who was on the pitch in
that minute.

= key | title | group | occasion | date | ground | minute | score, own side first | after 90 minutes
  after 90 minutes: league (nothing), cup (extra time and penalties), margin a-b (nothing,
  the first leg was a-b), aggregate a-b (extra time if level over both)
Team | club key or nation, then the usual nation of its players | shirt trim shorts socks pattern | base N | star Name
number Name~Nation=rating; ...   GK RB LB CB CB DM RW CM ST AM LW, "!" was sent off before
* goals so far, + for the first team and - for the other: +12 Name; -40 Name (pen)
: before   : after
> goals of the first team   < goals of the other one. The first goal has to be reached.
"""
import json, sys, unicodedata, re, csv, glob, os, hashlib
here = os.path.dirname(os.path.abspath(__file__))
root = os.path.join(here, "..", "..")
GOALS = {"win": 0, "draw": 0, "margin": 1, "score": 1, "star": 1, "assist": 1, "clean": 0, "nopens": 0, "early": 1,
         "level": 1, "back": 0, "header": 0, "long": 1, "dribbles": 1}
GROUPS = ["World Cup", "Europe", "World", "Clubs"]

def plain(text):
    text = unicodedata.normalize("NFD", text.replace("ø", "o").replace("Ø", "O").replace("ı", "i").replace("đ", "d").replace("ß", "ss").replace("ł", "l"))
    return re.sub(r"[^a-z ]", "", "".join(c for c in text if not unicodedata.combining(c)).lower().replace("-", " ")).strip()

def read():
    out, now = [], None
    for number, line in enumerate(open(os.path.join(here, "matches.txt"), encoding="utf8"), 1):
        line = line.strip()
        if not line or line[0] == "#": continue
        try:
            if line[0] == "=":
                cells = [c.strip() for c in line[1:].split("|")]
                assert len(cells) == 9 and cells[2] in GROUPS, "nine cells and a known group"
                score = [int(n) for n in cells[7].split("-")]
                rule = cells[8].split()
                assert rule[0] in ("league", "cup", "margin", "aggregate"), rule
                now = {"key": cells[0], "title": cells[1], "group": cells[2], "occasion": cells[3], "date": cells[4], "ground": cells[5],
                       "minute": int(cells[6]), "score": score, "rule": rule[0], "teams": [], "text": [], "goals": []}
                if len(rule) > 1: now["carry"] = [int(n) for n in rule[1].split("-")]
                out.append(now)
            elif line[0] == "*":
                now["before"] = [[int(c.split()[0][1:]), 0 if c.strip()[0] == "+" else 1, c.strip().split(" ", 1)[1]] for c in line[1:].split(";")]
                assert [sum(1 for g in now["before"] if g[1] == k) for k in (0, 1)] == now["score"], "goals and score"
            elif line[0] == ":": now["text"].append(line[1:].strip())
            elif line[0] in "<>":
                goals = []
                for cell in line[1:].split("|"):
                    parts = cell.split()
                    assert parts[0] in GOALS and len(parts) == 1+GOALS[parts[0]], cell
                    goals.append([parts[0]]+[int(n) for n in parts[1:]])
                assert len(goals) == 3
                now["goals"].append(goals)
            elif re.match(r"\d", line):
                team = now["teams"][-1]
                for cell in line.split(";"):
                    m = re.match(r"(\d+) ([^=~!]+)(!?)(?:~([^=]+))?(!?)(?:=(\d+))?$", cell.strip())
                    assert m, cell
                    p = {"n": int(m[1]), "name": m[2].strip()}
                    if m[4] and m[4] != team["nation"]: p["nation"] = m[4].strip()
                    if m[6]: p["r"] = int(m[6])
                    if m[3] or m[5]: p["off"] = True
                    team["players"].append(p)
                assert len(team["players"]) == 11, "%d players" % len(team["players"])
                assert len({p["n"] for p in team["players"]}) == 11, "a number twice"
                assert any(p["name"] == team["star"] and "off" not in p for p in team["players"]), team["star"]
            else:
                cells = [c.strip() for c in line.split("|")]
                kind, _, usual = cells[1].partition(" ")
                kit = cells[2].split()
                assert len(cells) == 5 and cells[3].startswith("base ") and cells[4].startswith("star ") and len(kit) in (4, 5), line
                team = {"name": cells[0], "nation": usual or cells[0], "kit": kit, "base": int(cells[3][5:]), "star": cells[4][5:], "players": []}
                if kind != "nation": team["club"] = kind
                now["teams"].append(team)
        except AssertionError as e: sys.exit("line %d: %s" % (number, e))
    for m in out: assert "before" in m or m["score"] == [0, 0], m["key"]
    for m in out: assert len(m["teams"]) == 2 and len(m["text"]) == 2 and len(m["goals"]) == 2, m["key"]
    assert len({m["key"] for m in out}) == len(out)
    return out

def looks():
    """Players of today have their look already, the others are described in people.txt."""
    table = json.load(open(os.path.join(root, "data/looks.json"), encoding="utf8"))
    names = {}
    squads = json.load(open(os.path.join(root, "data/squads.json"), encoding="utf8"))
    def walk(v):
        if isinstance(v, list):
            if len(v) > 3 and isinstance(v[0], str) and isinstance(v[1], str) and v[0] in table: names[plain(v[1])] = {k: x for k, x in table[v[0]].items() if k != "lines"}
            for x in v: walk(x)
        elif isinstance(v, dict):
            if v.get("uid") in table: names[plain(v.get("name", ""))] = {k: x for k, x in table[v["uid"]].items() if k != "lines"}
            for x in v.values(): walk(x)
    walk(squads)
    walk(json.load(open(os.path.join(root, "data/registrations.json"), encoding="utf8")))
    path = os.path.join(here, "people.txt")
    hand = {}
    if os.path.exists(path):
        for number, line in enumerate(open(path, encoding="utf8"), 1):
            line = line.strip()
            if not line or line[0] == "#": continue
            rest, _, names_of = line.partition("|")
            cells = rest.split()
            assert len(cells) >= 4, (number, line)
            row = {"shade": int(cells[0]), "cut": int(cells[1]), "hair_colour": int(cells[2]), "beard": int(cells[3])}
            assert row["shade"] < 10 and row["cut"] < 33 and row["hair_colour"] < 15 and row["beard"] < 19, line
            for extra in cells[4:]:
                if extra[0] == "e": row["eyes"] = int(extra[1:])
                elif extra[0] == "h": row["height_cm"] = int(extra[1:])
                elif extra[0] == "p": row["physique"] = int(extra[1:])
            for name in names_of.split(";"):
                assert name.strip()
                hand[plain(name)] = row
    return names, hand

def check(matches, cup, reports):
    def words(name): return set(plain(name).split())
    seen = 0
    book = {}
    if cup:
        load = lambda n: list(csv.DictReader(open(os.path.join(cup, "data-csv", n+".csv"), encoding="utf8")))
        games, apps, subs, goals, reds, squads = [load(n) for n in ("matches", "player_appearances", "substitutions", "goals", "bookings", "squads")]
        for m in matches:
            if m["group"] != "World Cup": continue
            game = [g for g in games if g["match_date"] == m["date"] and {plain(g["home_team_name"]), plain(g["away_team_name"])} == {plain(t["name"]) for t in m["teams"]}]
            if len(game) != 1: print(m["key"], "not found"); continue
            i = game[0]["match_id"]
            for side, t in enumerate(m["teams"]):
                fits = lambda r: plain(r["team_name"]) == plain(t["name"])
                on = {p["player_id"]: p for p in apps if p["match_id"] == i and fits(p) and p["starter"] == "1"}
                every = {p["player_id"]: p for p in apps if p["match_id"] == i and fits(p)}
                if not on: every = on = {p["player_id"]: p for p in squads if p["tournament_id"] == game[0]["tournament_id"] and fits(p)}
                for s in subs:
                    if s["match_id"] == i and fits(s) and int(s["minute_regulation"]) <= m["minute"]:
                        if s["going_off"] == "1": on.pop(s["player_id"], None)
                        else: on[s["player_id"]] = every[s["player_id"]]
                scored = sum(1 for g in goals if g["match_id"] == i and fits(g) and int(g["minute_regulation"]) <= m["minute"] and not (int(g["minute_regulation"]) == 90 and m["minute"] < 90))
                book[(m["key"], side)] = ([(int(p["shirt_number"]), " ".join(x for x in (p["given_name"], p["family_name"]) if x != "not applicable")) for p in on.values()], scored,
                    sum(1 for b in reds if b["match_id"] == i and fits(b) and b["sending_off"] == "1" and int(b["minute_regulation"]) <= m["minute"]))
    for path in glob.glob(os.path.join(reports or "/nowhere", "ev_*.json")):
        d = json.load(open(path))
        day = d["header"]["competitions"][0]["date"][:10]
        for m in matches:
            if m["group"] == "World Cup" or abs(int(day.replace("-", ""))-int(m["date"].replace("-", ""))) > 1: continue
            squads = {plain(r["team"]["displayName"]): r for r in d.get("rosters", [])}
            for side, t in enumerate(m["teams"]):
                mine = [r for n, r in squads.items() if words(n) & words(t["name"])-{"fc", "real"} or n == plain(t["name"])]
                if len(mine) != 1 or not mine[0].get("roster"): continue
                roster = mine[0]["roster"]
                on = {p["athlete"]["displayName"]: int(p.get("jersey", 0)) for p in roster if p.get("starter")}
                number = {p["athlete"]["displayName"]: int(p.get("jersey", 0)) for p in roster}
                score = 0
                for k in d.get("keyEvents", []):
                    when = k.get("clock", {}).get("displayValue", "0").split("'")[0]
                    if not when.isdigit() or int(when) > m["minute"]: continue
                    kind = k["type"]["text"]
                    who = [a["athlete"]["displayName"] for a in k.get("participants", [])]
                    if kind == "Substitution" and who[0] in number:
                        on.pop(who[1], None); on[who[0]] = number[who[0]]
                    if kind.startswith(("Goal", "Penalty - Scored")) and who and who[0] in number: score += 1
                    if kind == "Own Goal" and who and who[0] not in number: score += 1
                book[(m["key"], side)] = ([(n, name) for name, n in on.items()], score, None)
    for m in matches:
        for side, t in enumerate(m["teams"]):
            if (m["key"], side) not in book:
                print("  no source file:", m["key"], t["name"])
                continue
            seen += 1
            there, score, off = book[(m["key"], side)]
            for p in t["players"]:
                hit = [n for n, name in there if words(p["name"]) & words(name) or plain(p["name"]).replace(" ", "") == plain(name).replace(" ", "")]
                if not hit: print("  %s %s: %s is not in the report" % (m["key"], t["name"], p["name"]))
                elif p["n"] not in hit and any(hit): print("  %s %s: %s wore %s, not %d" % (m["key"], t["name"], p["name"], hit, p["n"]))
            if len(there) == 11:
                for n, name in there:
                    if not any(words(name) & words(p["name"]) for p in t["players"]): print("  %s %s: %d %s is missing" % (m["key"], t["name"], n, name))
            if score != m["score"][side]: print("  %s %s: score %d, report %d" % (m["key"], t["name"], m["score"][side], score))
            if off is not None and off != sum("off" in p for p in t["players"]): print("  %s %s: sent off %d" % (m["key"], t["name"], off))
    print("%d of %d line-ups compared" % (seen, len(matches)*2))

def main():
    args = sys.argv[1:]
    matches = read()
    known, hand = looks()
    people, missing = {}, []
    year = lambda m: int(m["date"][:4])
    for m in matches:
        for t in m["teams"]:
            for p in t["players"]:
                key = plain(p["name"])
                look = hand.get(key) or known.get(key)
                if look: people[p["name"]] = look
                elif p["name"] not in missing: missing.append(p["name"])
                if "r" not in p: p["r"] = t["base"]-2-int(hashlib.md5(p["name"].encode()).hexdigest(), 16) % 3
    data = {"matches": matches, "people": people}
    json.dump(data, open(os.path.join(root, "data/classics.json"), "w", encoding="utf8"), ensure_ascii=False, separators=(",", ":"))
    everybody = {p["name"] for m in matches for t in m["teams"] for p in t["players"]}
    print("%d matches, %d people, %d with a described look" % (len(matches), len(everybody), len(people)))
    here_ = {plain(p["name"]) for m in matches for t in m["teams"] for p in t["players"]}
    for name in hand:
        if name not in here_: print("  described but not in a match:", name)
    if "-m" in args: print("without a look:", "; ".join(missing))
    if "--worldcup" in args or "--reports" in args:
        get = lambda a: args[args.index(a)+1] if a in args else ""
        check(matches, get("--worldcup"), get("--reports"))

main()
