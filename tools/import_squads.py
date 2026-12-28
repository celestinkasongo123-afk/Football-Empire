#!/usr/bin/env python3
"""Turns open player tables into data/squads.json.

    python3 -I tools/import_squads.py WORLD_CUP_DIR [TRANSFERMARKT_DIR]
    python3 -I tools/import_squads.py --looks-only
    python3 -I tools/import_squads.py --check-looks

WORLD_CUP_DIR holds squads_and_players.csv and teams.csv from
github.com/mominullptr/FIFA-World-Cup-2026-Dataset (CC0-1.0).
TRANSFERMARKT_DIR, when given, holds players.csv from
github.com/dcaribou/transfermarkt-datasets (CC0-1.0) and completes club squads.

Names, birth dates, nations, clubs, heights and caps are copied. Nothing about
ratings is copied: "worth" is a rough guide from 0 to 100 that the game turns
into an estimate, and the file says so.
"""
import csv, json, math, re, sys, unicodedata
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
DATE = "2026-07-19"
DROP = "fc cf sc ac afc sk cd as sv club de 1 fk ssc rc kv the football".split()
# Source names that are written differently in data/world.json.
CLUBS = {"Real Madrid C. F.": "es.real-madrid-cf", "TSG Hoffenheim": "de.tsg-1899-hoffenheim", "Atalanta Bergamo": "it.atalanta-bc",
    "SL Benfica": "pt.sport-lisboa-e-benfica", "RC Strasbourg": "fr.rc-strasbourg-alsace", "Sporting CP": "pt.sporting-clube-de-portugal",
    "Real Betis": "es.real-betis-balompie", "CD Guadalajara": "mx.deportivo-guadalajara", "Bologna FC": "it.bologna-fc-1909",
    "Başakşehir FK": "tr.istanbul-basaksehir", "CA River Plate": "ar.river-plate", "Real Sociedad": "es.real-sociedad-de-futbol",
    "Beşiktaş JK": "tr.besiktas", "SC Braga": "pt.sporting-clube-de-braga", "US Sassuolo": "it.us-sassuolo-calcio",
    "FC St. Pauli": "de.fc-st-pauli-1910", "Stade Rennais FC": "fr.stade-rennais-fc-1901", "Atlético Mineiro": "br.ca-mineiro",
    "Royale Union Saint-Gilloise": "be.union-saint-gilloise", "RC Lens": "fr.racing-club-de-lens", "Como": "it.como-1907",
    "FC Red Bull Salzburg": "at.rb-salzburg", "CA Independiente": "ar.independiente", "Parma": "it.parma-calcio-1913",
    "AE Kifisia FC": "gr.ae-kifisias", "SC Telstar": "nl.telstar-1963", "Shefield United FC": "en.sheffield-united-fc",
    "CA Huracán": "ar.huracan", "Sint-Truiden VV": "be.sint-truidense-vv", "Rayo Vallecano": "es.rayo-vallecano-de-madrid",
    "LASK Linz": "at.lask", "AEK Athens": "gr.aek-athen", "Zhejiang FC": "cn.zhejiang-professional", "UC Sampdoria": "it.sampdoria",
    "Pisa SC": "it.ac-pisa-1909", "Botafogo": "br.botafogo-fr", "AS Nancy": "fr.as-nancy-lorraine", "CA San Lorenzo": "ar.san-lorenzo",
    "CA Lanús": "ar.lanus", "CS Independiente Rivadavia": "ar.independiente-rivadavia", "Red Bull Bragantino": "br.rb-bragantino",
    "CA Talleres": "ar.talleres-de-cordoba", "SC Corinthians": "br.sc-corinthians-paulista", "Udinese": "it.udinese-calcio",
    "Vitória SC": "pt.vitoria-guimaraes", "Tigres UANL": "mx.uanl-tigres", "Estudiantes LP": "ar.estudiantes",
    "CA Boca Juniors": "ar.boca-juniors", "FC Twente": "nl.fc-twente-65", "Frosinone": "it.frosinone-calcio",
    "RCD Espanyol": "es.rcd-espanyol-de-barcelona", "Atlas FC": "mx.atlas-guadalajara", "Cagliari": "it.cagliari-calcio",
    "Racing Santander": "es.real-racing-club-de-santander", "Athletico Paranaense": "br.ca-paranaense",
    "CA Rosario Central": "ar.rosario-central", "CA Vélez Sarsfield": "ar.velez-sarsfield"}
# Same words, different club.
APART = {"Al Ahli FC", "Al Ittihad", "Aris Limassol FC", "Randers FC"}
NATIONS = {"United States": "USA", "United States of America": "USA", "Czechia": "Czech Republic", "Türkiye": "Turkey", "Turkiye": "Turkey",
    "Korea Republic": "South Korea", "Korea, South": "South Korea", "IR Iran": "Iran", "Cabo Verde": "Cape Verde", "Ivory Coast": "Côte d'Ivoire", "Cote d'Ivoire": "Côte d'Ivoire",
    "Congo DR": "DR Congo", "Democratic Republic of the Congo": "DR Congo", "Curacao": "Curaçao", "Bosnia-Herzegovina": "Bosnia and Herzegovina",
    "Bosnia & Herzegovina": "Bosnia and Herzegovina", "The Gambia": "Gambia"}
# Detailed positions, best first. The last is where a spare player is used.
FINE = {"Goalkeeper": "GK", "Right-Back": "RB", "Left-Back": "LB", "Centre-Back": "CB", "Defensive Midfield": "DM", "Central Midfield": "CM",
    "Attacking Midfield": "AM", "Right Midfield": "RW", "Left Midfield": "LW", "Right Winger": "RW", "Left Winger": "LW",
    "Centre-Forward": "ST", "Second Striker": "AM"}


def plain(text):
    text = unicodedata.normalize("NFKD", text.replace("ø", "o").replace("Ø", "O").replace("ı", "i").replace("ł", "l").replace("ß", "ss").replace("đ", "d"))
    return re.sub("[^a-z0-9]+", " ", text.encode("ascii", "ignore").decode().lower()).strip()


def club_words(text):
    return " ".join(w for w in plain(text).split() if w not in DROP)


def table(path):
    with open(path, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def worth(value, age):
    """0 to 100 from a market value, or 0 when the source has no real one."""
    if value < 50_000: return 0
    # Values fall with age much faster than ability does.
    return round(max(1, min(100, 100 * (math.log10(value) - 4.7) / 3.6 + max(0, age - 28) * 2.6)))


def guess_worth(people, looks):
    """Players without a usable value are placed by their club's level and caps."""
    levels = defaultdict(list)
    for p in people.values():
        if p["worth"] and p["club"]: levels[p["club"]].append(p["worth"])
    for key, p in people.items():
        if p["worth"]: continue
        # No value in a full club table means a youth or reserve player.
        if not p["squad"]:
            p["worth"] = 30
            continue
        known = sorted(levels.get(p["club"], []))
        share = .8 if p["caps"] >= 40 else .6 if p["caps"] >= 15 else .35
        p["worth"] = looks.get(key, {}).get("worth") or (known[int(share * (len(known) - 1))] if len(known) >= 4 else round(38 + 11 * math.log10(1 + p["caps"])))


def read_looks(people):
    """tools/looks.txt as profile fields, matched to people by name."""
    by_name = defaultdict(list)
    for key, p in people.items(): by_name[p["name"]].append(key)
    # The market table spells some names without accents.
    for key, p in people.items():
        if plain(p["name"]) != p["name"]: by_name[plain(p["name"])].append(key)
    out, missing = {}, []
    for line in (HERE / "tools/looks.txt").read_text().splitlines():
        if line.startswith("#") or "|" not in line: continue
        who, text = line.rsplit("|", 1)
        name, _, year = who.strip().partition("|")
        found = [k for k in dict.fromkeys(by_name.get(name.strip()) or by_name.get(plain(name), [])) if k[0].startswith(year.strip())]
        if not found:
            missing.append(name.strip())
            continue
        # Common names belong to the best known player who carries them.
        found.sort(key=lambda k: (-people[k]["squad"], -people[k]["worth"]))
        words = text.split()
        look = {"role": words[0], "shade": int(words[1]), "look": int(words[2]), "cut": int(words[3]), "hair_colour": int(words[4]), "beard": int(words[5]), "eyes": 0}
        pulls = [0.0] * 25
        for word in words[6:]:
            slider = re.fullmatch(r"(\d+)([+-]\d+)", word)
            if slider: pulls[int(slider[1])] = int(slider[2]) / 10
            elif word == "f": look["freckles"] = 1
            else:
                field, scale = {"p": ("physique", 1), "e": ("eyes", 1), "b": ("brows", 2), "r": ("recede", 3), "l": ("lines", 3), "t": ("tips", 1), "c": ("beard_colour", 1), "h": ("headband", 1), "n": ("neck_ink", 1), "a": ("arm_ink", 1), "w": ("worth", 1)}[word[0]]
                look[field] = int(word[1:]) / scale if scale > 1 else int(word[1:])
        if any(pulls): look["pulls"] = pulls
        out[found[0]] = look
    return out, missing


def write_looks(out, people, looks, missing, check=False):
    listed = {row[0] for rows in [*out["clubs"].values(), out["free"]] for row in rows}
    faces = {people[k]["uid"]: {f: v for f, v in look.items() if f not in ("role", "worth")} for k, look in looks.items() if people[k]["uid"] in listed}
    lines = ",\n".join(json.dumps(uid) + ":" + json.dumps(look, separators=(",", ":")) for uid, look in sorted(faces.items()))
    path = HERE / "data/looks.json"
    contents = "{\n" + lines + "\n}\n"
    if check:
        if path.read_text() != contents:
            raise SystemExit("Outdated data/looks.json. Run tools/import_squads.py --looks-only.")
    else:
        path.write_text(contents)
    print(f"{len(faces)} described looks. Not in the tables: {', '.join(missing) or 'none'}")


def refresh_looks(check=False):
    """Use the shipped IDs without revisiting transfers, squad limits or ratings."""
    squads = json.loads((HERE / "data/squads.json").read_text())
    people = {(r[2], r[0]): dict(zip(squads["fields"], r))
              for rows in [*squads["clubs"].values(), squads["free"]] for r in rows}
    looks, missing = read_looks(people)
    write_looks(squads, people, looks, missing, check)


def main(cup, market=None):
    world = json.loads((HERE / "data/world.json").read_text())
    known = json.loads((HERE / "data/registrations.json").read_text())
    by_name = {club_words(c["name"]): key for key, c in world["clubs"].items()}
    source_ids = {}
    for key, rows in known["clubs"].items():
        for row in rows: source_ids[(row["dob"], plain(row["name"]).split()[-1])] = row["uid"]

    def club(name):
        if name in APART: return ""
        return CLUBS.get(name) or by_name.get(club_words(name), "")

    people = {}
    teams = {t["team_id"]: NATIONS.get(t["team_name"], t["team_name"]) for t in table(Path(cup) / "teams.csv")}
    for r in table(Path(cup) / "squads_and_players.csv"):
        name, dob = r["player_name"].strip(), r["date_of_birth"]
        age = 2026 - int(dob[:4]) - (dob[5:] > "08-01")
        value = float(r["market_value_eur"] or 0)
        # Some rows carry invented values: never round, often absurd. Skip those.
        if value % 50_000: value = 0
        uid = source_ids.get((dob, plain(name).split()[-1]), "fwc26-" + r["player_id"])
        people[(dob, plain(name).split()[-1])] = {"uid": uid, "name": name, "dob": dob, "nation": teams[r["team_id"]], "club": club(r["club_team"]),
            "group": r["position"], "role": "", "foot": "", "height": int(float(r["height_cm"] or 0)), "caps": int(r["caps"] or 0),
            "worth": worth(value, age), "squad": True}
    if market:
        merge_market(people, Path(market), club)
    looks, missing = read_looks(people)
    for key, look in looks.items(): people[key]["role"] = people[key]["role"] or look["role"]
    guess_worth(people, looks)
    shirts = HERE / "tools/shirt_numbers.json"
    shirts = json.loads(shirts.read_text()) if shirts.exists() else {}
    out = {"license": "CC0-1.0", "date": DATE, "note": "Names, birth dates, nations, clubs, heights, feet and caps are source facts. Worth is an estimate made by tools/import_squads.py.",
        "sources": ["https://github.com/mominullptr/FIFA-World-Cup-2026-Dataset"] + (["https://github.com/dcaribou/transfermarkt-datasets"] if market else []),
        "fields": ["uid", "name", "dob", "nation", "role", "foot", "height", "caps", "worth", "squad", "shirt"], "clubs": defaultdict(list), "free": []}
    known_looks = {people[k]["uid"] for k in looks}
    for p in sorted(people.values(), key=lambda p: (-p["worth"], p["uid"])):
        row = [p["uid"], p["name"], p["dob"], p["nation"], p["role"] or p["group"], p["foot"], p["height"], p["caps"], p["worth"], int(p["squad"]), shirts.get(p["uid"], 0) if p["club"] else 0]
        # Eighteen places and some cover are enough for a club.
        if p["club"] and (len(out["clubs"][p["club"]]) < 24 or p["squad"] or p["uid"] in known_looks or (p["role"] == "GK" and sum(q[4] == "GK" for q in out["clubs"][p["club"]]) < 2)): out["clubs"][p["club"]].append(row)
        elif p["squad"]: out["free"].append(row)
    out["clubs"] = dict(sorted(out["clubs"].items()))
    text = json.dumps(out, ensure_ascii=False, separators=(",", ":")).replace("]],", "]],\n").replace("],[", "],\n[")
    (HERE / "data/squads.json").write_text(text + "\n")
    write_looks(out, people, looks, missing)
    used = sum(len(v) for v in out["clubs"].values())
    print(f"{used} players at {len(out['clubs'])} clubs in the game, {len(out['free'])} more in national squads only")


def merge_market(people, folder, club):
    """Adds every active player of a club in the game, and fills in what the cup
    squads lack. Club names are paired by hand in tools/market_clubs.json."""
    pairs = json.loads((HERE / "tools/market_clubs.json").read_text())
    born = defaultdict(list)
    for key, p in people.items(): born[p["dob"]].append(key)
    rows = [r for r in table(folder / "players.csv") if int(r["last_season"] or 0) >= 2025 and r["date_of_birth"]]
    for r in rows:
        dob = r["date_of_birth"][:10]
        name = r["name"].strip()
        words = {w for w in plain(name).split() if len(w) > 2}
        where = pairs.get(r["current_club_name"]) or club(r["current_club_name"])
        value = float(r["market_value_in_eur"] or 0)
        age = 2026 - int(dob[:4]) - (dob[5:] > "08-01")
        nation = r["country_of_citizenship"] or r["country_of_birth"]
        nation = NATIONS.get(nation, nation)
        height = int(float(r["height_in_cm"] or 0))
        # The same birth date and a shared name, or the same date, club and country.
        near = [k for k in born[dob] if words & {w for w in plain(people[k]["name"]).split() if len(w) > 2}]
        near = near or [k for k in born[dob] if where and people[k]["club"] == where and people[k]["nation"] == nation]
        # Two sources can disagree on the birth date of one man at one club.
        near = near or [k for k, p in people.items() if where and p["club"] == where and plain(p["name"]) == plain(name) and len(plain(name).split()) > 1 and p["nation"] == nation and abs(int(p["dob"][:4]) - int(dob[:4])) <= 1]
        if near:
            p = people[near[0]]
        else:
            if not where or age > 41: continue
            key = (dob, "tm" + r["player_id"])
            p = people[key] = {"uid": "tm-" + r["player_id"], "name": name, "dob": dob, "nation": nation, "club": where, "group": "MID", "role": "", "foot": "",
                "height": 0, "caps": int(float(r["international_caps"] or 0)), "worth": 0, "squad": False}
        # A newer club outside the game takes the player off the club lists.
        if r["current_club_name"]: p["club"] = where
        p["role"] = FINE.get(r["sub_position"], "") or p["role"]
        p["foot"] = {"left": "Left", "right": "Right", "both": "Right"}.get(r["foot"], "") or p["foot"]
        p["height"] = p["height"] or height
        if value: p["worth"] = worth(value, age)


if __name__ == "__main__":
    if sys.argv[1:] in (["--looks-only"], ["--check-looks"]):
        refresh_looks(check=sys.argv[1] == "--check-looks")
    else:
        main(*sys.argv[1:])
