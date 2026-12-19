"""Offline regression checks. Run python3 -B tools/test_world.py."""
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from import_world import ACTIVE, OUTPUT, check_schedule
from results import read, validate, write


class SnapshotTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.world = json.loads(OUTPUT.read_text(encoding="utf-8"))
        cls.rows = read(OUTPUT)

    def test_schedules(self):
        clubs = set()
        for item in self.world["competitions"]:
            key = item["id"]
            rows = self.world["fixtures"][key]
            check_schedule(rows, ACTIVE[key][2])
            members = set(item["clubs"])
            self.assertFalse(clubs & members)
            clubs.update(members)
            self.assertEqual({(h, a) for h in members for a in members if h != a},
                             {(h, a) for _, h, a in rows})
        self.assertEqual(len(clubs), 176)

    def test_sources(self):
        sources = self.world["sources"]
        for club in self.world["clubs"].values():
            self.assertEqual(sources[club["source"]]["license"], "CC0-1.0")
        self.assertEqual(sum(s["outside_season"] for s in sources.values()), 85)
        for league, info in self.world["archive"].items():
            self.assertEqual(sum(sources[s]["records"] for s in info["sources"]),
                             len(self.world["history"][league]))

    def test_details(self):
        scores = {"/".join(row[1:4]): row[4:] for row in self.rows}
        self.assertEqual(len(self.world["details"]), 881)
        for key, details in self.world["details"].items():
            self.assertEqual(scores[key], [sum(g[0] == i for g in details["goals"]) for i in (0, 1)])
        self.assertEqual(scores["2024-08-16/en.manchester-united-fc/en.fulham-fc"], [1, 0])

    def test_conversions(self):
        validate(self.rows, self.world)
        self.assertEqual(len(self.rows), 17120)
        rows = self.rows
        with TemporaryDirectory() as folder:
            for ext in ("csv", "sqlite", "json"):
                path = Path(folder, "history." + ext)
                write(path, rows)
                rows = read(path)
                validate(rows, self.world)
            self.assertEqual(self.rows, rows)
        for broken in ([rows[0], rows[0]], [[*rows[0][:4], -1, 0]]):
            with self.assertRaises(ValueError):
                validate(broken, self.world)


if __name__ == "__main__":
    unittest.main()
