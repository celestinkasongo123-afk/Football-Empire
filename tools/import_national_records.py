#!/usr/bin/env python3
"""Record goalscorers of national teams for data/national_records.json.

Reads a saved copy of the Wikipedia page "List of top international men's
association football goal scorers by country" (text under CC BY-SA 4.0). Only
facts are kept: country, name, goals and caps. Run with python3 -I.

    python3 -I tools/import_national_records.py page.html data/national_records.json 2026-12-25
"""
import json, re, sys
from html.parser import HTMLParser

NAMES = {"United States": "USA", "Ivory Coast": "Côte d'Ivoire", "Republic of Ireland": "Ireland", "Türkiye": "Turkey", "Czechia": "Czech Republic", "China PR": "China"}


class Tables(HTMLParser):
    """All tables as rows of cells, with cells that span rows repeated."""
    def __init__(self):
        super().__init__()
        self.tables, self.row, self.cell, self.skip, self.open = [], None, None, 0, {}

    def handle_starttag(self, tag, attrs):
        if tag in ("sup", "style", "script"): self.skip += 1
        if tag == "table":
            self.tables.append([]); self.open = {}
        elif tag == "tr" and self.tables: self.row = []
        elif tag in ("td", "th") and self.row is not None:
            self.fill()
            self.cell, self.span = [], int(re.sub(r"\D", "", dict(attrs).get("rowspan") or "1") or 1)

    def fill(self):
        while self.open.get(len(self.row), (0, ""))[0] > 0:
            left, words = self.open[len(self.row)]
            self.open[len(self.row)] = (left - 1, words)
            self.row.append(words)

    def handle_endtag(self, tag):
        if tag in ("sup", "style", "script"): self.skip = max(0, self.skip - 1)
        elif tag in ("td", "th") and self.cell is not None:
            words = re.sub(r"\s+", " ", "".join(self.cell)).strip()
            if self.span > 1: self.open[len(self.row)] = (self.span - 1, words)
            self.row.append(words); self.cell = None
        elif tag == "tr" and self.row is not None:
            self.fill(); self.tables[-1].append(self.row); self.row = None

    def handle_data(self, data):
        if self.cell is not None and not self.skip: self.cell.append(data)


def main(page, target, day):
    reader = Tables()
    reader.feed(open(page, encoding="utf8").read())
    out = {}
    for table in reader.tables:
        if not table or table[0][:5] != ["Rank", "Player", "Country", "Goals", "Caps"]: continue
        for row in table[1:]:
            if len(row) < 5 or not row[3].isdigit(): continue
            nation = NAMES.get(row[2], row[2])
            caps = int(re.sub(r"\D", "", row[4]) or 0)
            if nation in out: out[nation][0] += " and " + row[1]
            else: out[nation] = [row[1], int(row[3]), caps]
    head = {"note": "Record goalscorers of men's national teams. Facts from Wikipedia, List of top international men's association football goal scorers by country, CC BY-SA 4.0.", "as_of": day}
    lines = ",\n".join("  %s:%s" % (json.dumps(k, ensure_ascii=False), json.dumps(out[k], ensure_ascii=False)) for k in sorted(out))
    open(target, "w", encoding="utf8").write('{"note":%s,"as_of":%s,"records":{\n%s\n}}\n' % (json.dumps(head["note"], ensure_ascii=False), json.dumps(day), lines))
    print(len(out), "countries")


if __name__ == "__main__": main(*sys.argv[1:4])
