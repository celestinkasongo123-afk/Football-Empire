"""Build Football Empire's offline snapshot from a pinned OpenFootball archive."""
import argparse
from datetime import date
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import re
import unicodedata
from urllib.request import urlopen
from zipfile import ZipFile

REV = "254520874b77d916d77ce64888e7889963b4efc6"
ARCHIVE = f"https://codeload.github.com/openfootball/football.json/zip/{REV}"
UPDATE = "2026-12-15"  # Upstream revision date
OUTPUT = Path(__file__).resolve().parents[1] / "data/world.json"
ACTIVE = {
    "en.1": ("England", "Premier League", 20),
    "en.2": ("England", "Championship", 24),
    "de.1": ("Germany", "Bundesliga", 18),
    "es.1": ("Spain", "La Liga", 20),
    "fr.1": ("France", "Ligue 1", 18),
    "it.1": ("Italy", "Serie A", 20),
    "nl.1": ("Netherlands", "Eredivisie", 18),
    "pt.1": ("Portugal", "Primeira Liga", 18),
    "br.1": ("Brazil", "Campeonato Brasileiro Série A", 20),
}
EXTRA = {
    "at.1": ("Austria", "Bundesliga"), "at.2": ("Austria", "2. Liga"),
    "en.3": ("England", "League One"), "en.4": ("England", "League Two"),
    "de.2": ("Germany", "2. Bundesliga"), "es.2": ("Spain", "Segunda División"),
    "it.2": ("Italy", "Serie B"), "fr.2": ("France", "Ligue 2"),
    "be.1": ("Belgium", "First Division A"), "sco.1": ("Scotland", "Premiership"),
    "gr.1": ("Greece", "Super League"), "tr.1": ("Turkey", "Süper Lig"),
    "ar.1": ("Argentina", "Primera División"), "br.2": ("Brazil", "Série B"),
    "jp.1": ("Japan", "J1 League"), "co.1": ("Colombia", "Primera A"),
    "cn.1": ("China", "Super League"), "mx.1": ("Mexico", "Liga MX"),
    "ma.1": ("Morocco", "Botola Pro 1"), "dz.1": ("Algeria", "Ligue 1"),
    "eg.1": ("Egypt", "Premier League"),
}
# Alternate spellings across divisions and feeds. Keep IDs stable on refresh.
ALIASES = {
    "es": {"Real Valladolid": "Real Valladolid CF", "Deportivo La Coruña": "RC Deportivo La Coruña",
           "Racing Santander": "Real Racing Club de Santander"},
    "br": {"Athletico Paranaense": "CA Paranaense", "Chapecoense": "Chapecoense AF",
           "Coritiba PR": "Coritiba FBC", "Remo PA": "Clube do Remo"},
    "fr": {"ESTAC Troyes": "ES Troyes AC"},
    "it": {"Pisa SC": "AC Pisa 1909", "Sassuolo Calcio": "US Sassuolo Calcio"},
    "de": {"FC St. Pauli": "FC St. Pauli 1910", "VfL Bochum": "VfL Bochum 1848",
           "Bayer Leverkusen": "Bayer 04 Leverkusen", "Borussia M'gladbach": "Borussia Mönchengladbach",
           "Heidenheim": "1. FC Heidenheim 1846", "St. Pauli": "FC St. Pauli 1910",
           "Union Berlin": "1. FC Union Berlin", "Werder Bremen": "SV Werder Bremen",
           "Wolfsburg": "VfL Wolfsburg"},
    "at": {"Blau-Weiß Linz": "FC Blau Weiß Linz", "FC Salzburg": "RB Salzburg", "LASK Linz": "LASK"},
    "en": {"Bournemouth": "AFC Bournemouth", "Sunderland": "Sunderland AFC",
           "Huddersfield Town": "Huddersfield Town AFC",
           **{name: name + " FC" for name in ("Birmingham City", "Bolton Wanderers", "Cardiff City",
              "Charlton Athletic", "Lincoln City", "Luton Town", "Plymouth Argyle", "Rotherham United")}},
}


def canonical(code, name, detailed):
    if detailed and code == "en" and name not in ALIASES["en"] and not name.endswith(" FC"):
        return name + " FC"
    return ALIASES.get(code, {}).get(name, name)


def club_id(code, name):
    ascii_name = unicodedata.normalize("NFKD", name.casefold()).encode("ascii", "ignore").decode()
    slug = re.sub("[^a-z0-9]+", "-", ascii_name).strip("-")
    if not slug:
        raise ValueError(name)
    return code + "." + slug


def check_schedule(rows, size):
    if size % 2 or len(rows) != size * (size - 1):
        raise ValueError("Incomplete league schedule")
    pairs = {(h, a) for _, h, a in rows}
    if len(pairs) != len(rows):
        raise ValueError("Duplicate scheduled pairing")
    for i in range(0, len(rows), size // 2):
        if len({team for _, h, a in rows[i:i+size//2] for team in (h, a)}) != size:
            raise ValueError(f"Invalid matchday at offset {i}")


def build(z):
    world = dict(version=1, revision=REV, competitions=[], clubs={}, fixtures={}, history={},
                 sources={}, archive={}, details={})
    used = set()
    paths = {path.split("/", 1)[1]: path for path in z.namelist() if "/" in path}
    for league, (country, name, *size) in {**ACTIVE, **EXTRA}.items():
        code, tier = league.split(".")
        meta = dict(id=league, name=name, country=country, tier=int(tier))
        history = []
        world["archive"][league] = dict(meta, sources=[])
        for season in ["2026-27", "2026", "2025-26", "2025", "2024-25", "2023-24"]:
            source = season + "/" + league
            detailed = source + "-full.json" in paths
            path = source + ("-full.json" if detailed else ".json")
            if path not in paths:
                continue
            raw = z.read(paths[path])
            matches = json.loads(raw)["matches"]
            active = season.startswith("2026")
            if active:
                matches.sort(key=lambda m: int(m["round"].split()[-1]))
            members, rows = set(), []
            rejected = 0
            for match in matches:
                score = match.get("score")
                if isinstance(score, dict):
                    score = score.get("ft")
                if not active and score is None:
                    continue
                when = match["date"]
                day = date.fromisoformat(when)
                year = day.year - int("-" in season and day.month < 7)
                if year != int(season[:4]):
                    if active:
                        raise ValueError((source, when))
                    rejected += 1
                    continue
                row = [when]
                for key in ("team1", "team2"):
                    team = canonical(code, match[key], detailed)
                    cid = club_id(code, team)
                    club = world["clubs"].setdefault(cid, dict(name=team, source=source))
                    if club["name"] != team:
                        raise ValueError((club, team))
                    members.add(cid)
                    row.append(cid)
                if row[1] == row[2]:
                    raise ValueError(row)
                if not active:
                    if len(score) != 2 or any(type(n) is not int or n < 0 for n in score):
                        raise ValueError(score)
                    row.extend(score)
                    if detailed:
                        events = []
                        for side, total in enumerate(score):
                            goals = match.get("goals" + str(side+1), [])
                            if len(goals) != total:
                                raise ValueError((row, goals))
                            for goal in goals:
                                events.append([side, goal["name"], goal["minute"],
                                               bool(goal.get("penalty")), bool(goal.get("owngoal"))])
                        world["details"]["/".join(row[:3])] = dict(ground=match.get("ground", ""), goals=events)
                rows.append(row)
            world["sources"][source] = dict(
                url=f"https://github.com/openfootball/football.json/blob/{REV}/{path}",
                license="CC0-1.0", updated=UPDATE, season=season,
                verification="source-reported, structurally checked",
                sha256=sha256(raw).hexdigest(), records=len(rows), outside_season=rejected,
                omitted=len(matches)-len(rows))
            if active:
                if len(members) != size[0] or used & members:
                    raise ValueError((source, members & used))
                used.update(members)
                check_schedule(rows, size[0])
                world["competitions"].append(dict(meta, season=season, source=source, clubs=sorted(members)))
                world["fixtures"][league] = rows
            else:
                world["archive"][league]["sources"].append(source)
                history.extend(rows)
        if not history or len(history) != len({tuple(r[:3]) for r in history}):
            raise ValueError(f"Missing or duplicate history for {league}")
        world["history"][league] = sorted(history)
    if set(world["fixtures"]) != set(ACTIVE):
        raise ValueError("Missing active competition")
    return world


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path, help="Use an offline upstream ZIP")
    parser.add_argument("--output", type=Path, default=OUTPUT)
    parser.add_argument("--check", action="store_true", help="Compare rebuilt data with installed JSON")
    args = parser.parse_args()
    with ZipFile(args.archive or BytesIO(urlopen(ARCHIVE, timeout=60).read())) as z:
        if z.comment.decode() != REV:
            raise ValueError("Expected OpenFootball snapshot " + REV)
        world = build(z)
    encoded = json.dumps(world, ensure_ascii=False, separators=(",", ":")).encode() + b"\n"
    if args.check:
        if args.output.read_bytes() != encoded:
            raise SystemExit("Snapshot differs")
    else:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_bytes(encoded)
    print(len(world["clubs"]), "clubs,", sum(map(len, world["history"].values())), "results")


if __name__ == "__main__":
    main()
