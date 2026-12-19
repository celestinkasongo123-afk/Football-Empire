"""Audit the shipped overlay and reject unsupported or ambiguous imports."""
import json
from pathlib import Path
from unittest import TestCase, main
from registrations import active, CLUBS

class RegistrationTests(TestCase):
    def test_boundaries(self):
        def stamp(d):
            return [{"snaktype":"value","datavalue":{"value":{"time":"+"+d+"T00:00:00Z"}}}]
        q = {"P580": stamp("2025-09-01")}
        self.assertTrue(active({"qualifiers":q}))
        for end in [stamp("2025-12-30"),[{"snaktype":"somevalue"}]]:
            self.assertFalse(active({"qualifiers":dict(q,P582=end)}))
        self.assertFalse(active({"qualifiers":{"P580":stamp("2026-01-01")}}))
        self.assertFalse(active({}))

    def test_snapshot(self):
        data = json.loads(Path("data/registrations.json").read_text())
        plan = json.loads(Path("tools/squad_slots.json").read_text())
        seen = set()
        for key, squad in data["clubs"].items():
            self.assertEqual(len(squad),len({p["slot"] for p in squad}))
            for p in squad:
                self.assertNotIn(p["uid"],seen)
                seen.add(p["uid"])
                self.assertEqual(plan[p["uid"]],p["slot"])
                self.assertEqual(CLUBS[p["team"]],key)
                self.assertTrue(p["revision"] and p["claim"] and p["source"].endswith(p["uid"]))
                self.assertTrue(any(h["team"]==p["team"] and h["start"]<=data["date"]
                                    and (not h["end"] or h["end"]>data["date"]) for h in p["history"]))
        self.assertEqual(set(plan),seen)

if __name__=="__main__":
    main()
