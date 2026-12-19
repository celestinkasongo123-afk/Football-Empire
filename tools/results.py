"""Convert the historical match table between JSON, CSV and SQLite."""
import argparse
import csv
from datetime import date
import json
from pathlib import Path
import sqlite3

FIELDS = ("competition", "date", "home", "away", "home_goals", "away_goals")
DEFAULT = Path(__file__).resolve().parents[1] / "data/world.json"


def read(path):
    if path.suffix == ".json":
        table = json.loads(path.read_text(encoding="utf-8"))
        if isinstance(table, dict):
            if table.get("version") != 1:
                raise ValueError("Unsupported world version")
            return [[league, *row] for league, rows in table["history"].items() for row in rows]
        return table
    if path.suffix == ".csv":
        with path.open(encoding="utf-8", newline="") as stream:
            reader = csv.reader(stream)
            if tuple(next(reader)) != FIELDS:
                raise ValueError("Expected " + ",".join(FIELDS))
            return [[*row[:4], *map(int, row[4:])] for row in reader]
    if path.suffix == ".sqlite" and path.exists():
        db = sqlite3.connect(path.resolve().as_uri() + "?mode=ro", uri=True)
        try:
            return db.execute(f"SELECT {','.join(FIELDS)} FROM results ORDER BY rowid").fetchall()
        finally:
            db.close()
    raise ValueError(path)


def validate(rows, world):
    seen = set()
    for league, when, home, away, hg, ag in rows:
        date.fromisoformat(when)
        key = league, when, home, away
        if league not in world["archive"] or home == away or key in seen:
            raise ValueError(key)
        for team in (home, away):
            if team not in world["clubs"] or team.split(".")[0] != league.split(".")[0]:
                raise ValueError(team)
        if any(type(n) is not int or n < 0 for n in (hg, ag)):
            raise ValueError(key)
        seen.add(key)


def write(path, rows):
    if path.suffix == ".json":
        path.write_text(json.dumps(rows, separators=(",", ":")), encoding="utf-8")
    elif path.suffix == ".csv":
        with path.open("w", encoding="utf-8", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow(FIELDS)
            writer.writerows(rows)
    elif path.suffix == ".sqlite":
        db = sqlite3.connect(path)
        try:
            with db:
                db.execute("""CREATE TABLE results(
                    competition TEXT, date TEXT, home TEXT, away TEXT,
                    home_goals INTEGER, away_goals INTEGER, PRIMARY KEY(competition,date,home,away))""")
                db.executemany("INSERT INTO results VALUES(?,?,?,?,?,?)", rows)
        finally:
            db.close()
    else:
        raise ValueError(path)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    if args.destination.exists():
        parser.error("Choose a new destination")
    records = read(args.source)
    validate(records, json.loads(DEFAULT.read_text(encoding="utf-8")))
    write(args.destination, records)
    print(len(records), "historical results")
