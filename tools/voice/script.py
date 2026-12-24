"""Everything that has to be recorded, from lines.txt, chat.txt, clubs.py and the squads.

A clip is (who, tone, text, how). who: R Rupert, C Cormac. tone: 0 relaxed, 1 lively, 2 shouting.
how: "" for a sentence, "name" for a single name whose sounds are checked against `sounds`.
"""
import hashlib, json, re
from pathlib import Path
from clubs import *
from people import *

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).parent
RATED = 73   # opening rating a real player in a career league needs to be called by name
ABROAD = 78  # and one of a club outside them
LOUD = 83    # and to have the name shouted as well
ACTED = re.compile(r"\[[^\]]+\]")
sounds_of = {}   # text -> phonemes a name should have


def key(who, tone, text): return hashlib.sha1(f"5|{who}|{tone}|{text}".encode()).hexdigest()[:16]


def respell(text):
    for shown, heard in RESPELL.items(): text = text.replace(shown, heard)
    return text


def pieces(text):
    """A line as slots ("p") and recorded parts (text). [laugh] in front of words is the slot "ha", any laugh."""
    out = []
    if ACTED.match(text) and not re.search(r"[b-dfgi-lnp-z]", ACTED.sub("", text).lower()): return [(None, text)]
    for part in re.split(r"(\{[^}]+\}|\[[^\]]+\])", text):
        if part.startswith("{"): out.append((part[1:-1], None)); continue
        if part.startswith("["): out.append(("ha", None)); continue
        part = part.strip(" ,")
        if re.search(r"[a-zA-Z]", part): out.append((None, respell(part.lstrip(".!? "))))
    return out


def lines():
    """event -> [(tone, text)], and topic -> [[(who, tone, text)]]"""
    events, chat, now, talk = {}, {}, None, []
    for row in (HERE / "lines.txt").read_text().splitlines():
        if row.startswith("["): now = events.setdefault(row[1:-1], [])
        elif re.match(r"\d ", row): now.append((int(row[0]), row[2:]))
    for row in (HERE / "chat.txt").read_text().splitlines() + [""]:
        if row.startswith("["): now = chat.setdefault(row[1:-1], []); talk = []
        elif re.match(r"[RC]\d ", row): talk.append((row[0], int(row[1]), row[3:].removesuffix(" ^")))
        elif not row and now is not None and talk: now.append(talk); talk = []
    # The reporter's questions are written next to the answers.
    events["ask"] = [(0, q["ask"]) for q in json.loads((ROOT / "data/interviews.json").read_text())["questions"]]
    return events, chat


def laughed_at():
    """Turns that make the other one laugh."""
    return {row[3:-2] for row in (HERE / "chat.txt").read_text().splitlines() if row.endswith(" ^")}


def speaker(event): return "I" if event == "ask" else "C" if event.endswith(".co") or event.startswith("yell") else "R"


def sentences():
    events, chat = lines()
    for rows in chat.values():
        for talk in rows:
            for who, tone, text in talk:
                for slot, part in pieces(text):
                    if part: yield who, tone, part
    for event, rows in events.items():
        for tone, text in rows:
            for slot, part in pieces(text):
                if part: yield speaker(event), tone, part


def _said(text):
    if text.startswith("/"): return text.strip("/"), None
    lang, _, word = text.rpartition("|")
    return (sounds(word, lang) if lang else K.g2p(word)), word


def _show(k): return " ".join(w if w in PART else "-".join(z.capitalize() for z in w.split("-")) for w in k.split())


def names():
    """name -> (text, phonemes, rating, shouted), the best known first."""
    leagues = {club for c in json.loads((ROOT / "data/world.json").read_text())["competitions"] for club in c["clubs"]}
    squads = json.loads((ROOT / "data/squads.json").read_text()); ratings = json.loads((ROOT / "data/ratings.json").read_text())["players"]
    top, where = {}, {}
    for club, rows in [*squads["clubs"].items(), ("", squads["free"])]:
        for uid, name, dob, nation, *_ in rows:
            k = spoken(name); r = (ratings.get(uid) or [0])[0]
            if k and r >= (RATED if club in leagues else ABROAD) and r > top.get(k, 0): top[k] = r; where[k] = nation
    made = [w.lower() for w in re.findall(r'"([^"]+)"', re.search(r"const LAST := \[(.*?)\]", (ROOT / "career/career.gd").read_text(), re.S)[1])]
    common = [w.replace("_", " ").lower() for w in COMMON] + [w.lower() for w in NICK]
    out = {}
    for k in made: out[k] = 99
    for k, r in top.items(): out[k] = max(out.get(k, 0), r)
    for k in common: out.setdefault(k, 74)
    shouted = {k for k, r in out.items() if r >= LOUD} | set(common)
    return {k: (_show(k), SAID.get(k) or sounds(k, LANG.get(where.get(k), "en-gb")), r, k in shouted) for k, r in sorted(out.items(), key=lambda x: (-x[1], x[0]))}


def places():
    """(kind, key) -> (text, phonemes)"""
    world = json.loads((ROOT / "data/world.json").read_text())["clubs"]
    country = {"es": "es", "pt": "pt", "br": "pt-br", "fr": "fr-fr", "de": "de", "it": "it", "nl": "nl"}
    out = {}
    def put(kind, k, text):
        ph, word = _said(text); out[kind, k] = (word or {"/ˈIæks/": "Ajax", "/ˈuːtɹɛkt/": "Utrecht", "/fˈInɔːd/": "Feyenoord"}[text], ph)
    for k, text in CLUBS.items(): put("clubs", k, text)
    for k, c in world.items():
        if k in CLUBS or k.split(".")[0] not in {"en", "sco", *country}: continue
        words = [w for w in re.sub(r"\(.*?\)", "", c["name"]).replace("&", "and").split() if w not in DROP and not re.fullmatch(r"\d+\.?|'\d+", w)] or c["name"].split()
        lang = country.get(k.split(".")[0]); name = " ".join(words[:3]); put("clubs", k, f"{lang}|{name}" if lang else name)
    for n in NATIONS: put("nations", n, NATION_SAY.get(n, n))
    for n, text in GROUNDS.items(): put("grounds", n, text)
    for n, text in FIXTURES.items(): put("fixtures", n, text)
    for i, w in enumerate("nil one two three four five six seven eight nine ten".split()): put("numbers", str(i), w)
    return out


# ---- a spelling that leads an English reader to the right sounds ----
LETTERS = [("ʧ", "ch"), ("ʤ", "j"), ("ʃ", "sh"), ("ʒ", "zh"), ("θ", "th"), ("ŋɡ", "ng"), ("ŋ", "ng"), ("ɡ", "g"), ("ɹ", "r"), ("j", "y"), ("Q", "oh"), ("O", "oh"), ("A", "ay"), ("I", "eye"), ("W", "ow"), ("Y", "oy"), ("ɑː", "ah"), ("iː", "ee"), ("uː", "oo"), ("ɔː", "or"), ("ɜː", "er"), ("ɛː", "air"), ("æ", "a"), ("ɑ", "ah"), ("ɛ", "e"), ("ɪ", "i"), ("ɒ", "o"), ("ʊ", "oo"), ("ʌ", "u"), ("ə", "a"), ("ɔ", "o"), ("ː", ""), ("ʰ", "")]


def spell(ph):
    q = re.sub(r"[ˈˌ.!]", "", ph)
    for a, b in LETTERS: q = q.replace(a, b)
    return " ".join(w.capitalize() for w in q.split())
