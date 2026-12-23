#!/usr/bin/env python3
"""Reads shirt numbers from the current squad lists of club articles on English
Wikipedia into tools/shirt_numbers.json. Only the number is kept, as a fact.

    python3 tools/import_numbers.py CACHE_DIR [offline]

CACHE_DIR may hold wikidata.csv with dob, n, name and team columns. "offline" only
uses what is already there.
"""
import json, re, sys, time, urllib.error, urllib.parse, urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from import_squads import HERE, club_words, plain

API = "https://en.wikipedia.org/w/api.php"
TITLES = {"es.athletic-club": "Athletic Bilbao", "de.fc-bayern-munchen": "FC Bayern Munich", "it.fc-internazionale-milano": "Inter Milan", "nl.psv": "PSV Eindhoven", "nl.az": "AZ Alkmaar",
    "nl.nec": "NEC Nijmegen", "pt.sporting-clube-de-portugal": "Sporting CP", "pt.sport-lisboa-e-benfica": "S.L. Benfica", "pt.sporting-clube-de-braga": "S.C. Braga", "tr.istanbul-basaksehir": "İstanbul Başakşehir F.K.",
    "es.club-atletico-de-madrid": "Atlético Madrid", "nl.fc-twente-65": "FC Twente", "gr.olympiakos-piraeus": "Olympiacos F.C.", "gr.paok-saloniki": "PAOK FC", "gr.aek-athen": "AEK Athens F.C.", "gr.panathinaikos": "Panathinaikos F.C.",
    "ar.river-plate": "Club Atlético River Plate", "ar.boca-juniors": "Boca Juniors", "ar.racing-club": "Racing Club de Avellaneda", "ar.independiente": "Club Atlético Independiente", "br.ca-mineiro": "Clube Atlético Mineiro",
    "br.ca-paranaense": "Club Athletico Paranaense", "mx.cf-america": "Club América", "mx.uanl-tigres": "Tigres UANL", "mx.deportivo-guadalajara": "C.D. Guadalajara", "at.rb-salzburg": "FC Red Bull Salzburg",
    "at.rapid-wien": "SK Rapid Wien", "at.austria-wien": "FK Austria Wien", "at.sturm-graz": "SK Sturm Graz", "fr.olympique-lyonnais": "Olympique Lyonnais", "es.real-sociedad-de-futbol": "Real Sociedad", "es.rcd-espanyol-de-barcelona": "RCD Espanyol",
    "es.rayo-vallecano-de-madrid": "Rayo Vallecano", "it.genoa-cfc": "Genoa CFC", "tr.galatasaray": "Galatasaray S.K. (football)", "tr.fenerbahce": "Fenerbahçe S.K. (football)", "tr.besiktas": "Beşiktaş J.K. (football)", "tr.trabzonspor": "Trabzonspor"}


def fetch(titles, cache, n, offline=""):
    store = cache / f"part{n}.json"
    if store.exists(): return json.loads(store.read_text())
    if offline: return {}
    query = {"action": "query", "prop": "revisions", "rvprop": "content", "rvslots": "main", "redirects": 1, "format": "json", "formatversion": 2, "titles": "|".join(titles)}
    ask = urllib.request.Request(API + "?" + urllib.parse.urlencode(query), headers={"User-Agent": "squad-number-importer/1.0 (python-urllib)"})
    # One request at a time with a pause, and longer when the site asks for it.
    for attempt in range(6):
        try:
            data = json.loads(urllib.request.urlopen(ask, timeout=40).read())
            store.write_text(json.dumps(data))
            time.sleep(8)
            return data
        except urllib.error.HTTPError as error:
            pause = int(error.headers.get("Retry-After") or 0) if error.code == 429 else 0
            time.sleep(min(120, max(pause, 20 * (attempt + 1))))
        except OSError:
            time.sleep(15)
    return {}


def main(cache, offline=""):
    cache = Path(cache)
    clubs = json.loads((HERE / "data/squads.json").read_text())["clubs"]
    names = json.loads((HERE / "data/world.json").read_text())["clubs"]
    title = {key: TITLES.get(key, names[key]["name"]) for key in clubs}
    todo = sorted(set(title.values()))
    parts = [todo[i:i + 12] for i in range(0, len(todo), 12)]
    answers = [fetch(part, cache, n, offline) for n, part in enumerate(parts)]
    text, alias = {}, {}
    for a in answers:
        q = a.get("query", {})
        for kind in ("normalized", "redirects"):
            for r in q.get(kind, []): alias[r["from"]] = r["to"]
        for page in q.get("pages", []):
            if "revisions" in page: text[page["title"]] = page["revisions"][0]["slots"]["main"]["content"]
    out, found = {}, 0
    for key, rows in clubs.items():
        name = title[key]
        for _ in range(3): name = alias.get(name, name)
        squad = {}
        for line in re.findall(r"\{\{\s*(?:fs player|football squad player|efs player)\s*\|(.*?)\}\}", re.sub(r"\{\{(?:sortname|nowrap)\|([^{}|]*)\|?([^{}|]*)[^{}]*\}\}", r"\1 \2", text.get(name, "")), re.I | re.S):
            number = re.search(r"no\s*=\s*(\d+)", line)
            who = re.search(r"name\s*=\s*(.+?)(?:\|\s*(?:pos|nat|other|no)\s*=|$)", line, re.S)
            if not number or not who: continue
            label = re.sub(r"\[\[(?:[^|\]]*\|)?([^\]]*)\]\]", r"\1", who[1])
            squad[plain(label)] = int(number[1])
        if len(squad) < 8: continue
        found += 1
        for row in rows:
            mine = plain(row[1])
            hit = squad.get(mine)
            if hit is None:
                near = [v for k, v in squad.items() if k.split() and mine.split() and (k.split()[-1] == mine.split()[-1] or set(k.split()) == set(mine.split()))]
                hit = near[0] if len(near) == 1 else None
            if hit and hit < 100: out[row[0]] = hit
    # Wikidata fills gaps when birth date, surname and club all agree.
    table = cache / "wikidata.csv"
    if table.exists():
        import csv
        pairs = json.loads((HERE / "tools/market_clubs.json").read_text())
        by_words = {club_words(names[k]["name"]): k for k in clubs} | {club_words(n): k for n, k in pairs.items()}
        born = {}
        for key, rows in clubs.items():
            for row in rows: born.setdefault((row[2], plain(row[1]).split()[-1] if plain(row[1]) else ""), []).append((key, row[0]))
        extra = 0
        for r in csv.DictReader(open(table, encoding="utf-8")):
            if not r["name"] or not r["team"]: continue  # cut-off last line
            words = plain(r["name"]).split()
            for key, uid in born.get((r["dob"][:10], words[-1] if words else ""), []):
                if uid not in out and by_words.get(club_words(r["team"])) == key and r["n"].isdigit() and 0 < int(r["n"]) < 100:
                    out[uid] = int(r["n"])
                    extra += 1
        print(extra, "more from Wikidata")
    (HERE / "tools/shirt_numbers.json").write_text(json.dumps(out, separators=(",", ":")).replace(",", ",\n") + "\n")
    # The game reads them from the squad file.
    store = HERE / "data/squads.json"
    data = json.loads(store.read_text())
    place = data["fields"].index("shirt")
    for rows in data["clubs"].values():
        for row in rows: row[place] = out.get(row[0], 0)
    store.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("]],", "]],\n").replace("],[", "],\n[") + "\n")
    print(f"{len(out)} numbers from {found} of {len(clubs)} club articles")
    print("no list:", ", ".join(title[k] for k in clubs if not any(r[0] in out for r in clubs[k]))[:900])


if __name__ == "__main__":
    main(*sys.argv[1:3])
