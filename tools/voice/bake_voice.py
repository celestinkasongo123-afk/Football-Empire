#!/usr/bin/env python3
"""Records the commentary into art/voice/voice.bank and its index data/voice.json.

    VOICE_MODEL=dir python tools/voice/bake_voice.py CACHE_DIR [part parts]

Run several parts side by side to fill the cache, then once without a part to pack it.
The bank is a row of Ogg Vorbis streams, each with a few dozen clips.
"""
import hashlib, json, re, subprocess, sys, tempfile, time
from pathlib import Path
import numpy as np, soundfile as sf
ROOT = Path(__file__).resolve().parents[2]
cache = Path(sys.argv[1]); cache.mkdir(parents=True, exist_ok=True)
part, parts = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, 1)
from clubs import *
from people import *
import speech
VERSION = "4"
RATED = 73   # the opening ratings a real player needs to be called by name
LOUD = 79    # and to have the name shouted as well

RATE = 18000 # stored sample rate; the voices hold next to nothing above 9 kHz
jobs = {}    # key -> (phonemes, voice, tone, options)
index = {"lines": {}, "names": {}, "loud": {}, "clubs": {}, "nations": {}, "grounds": {}, "fixtures": {}, "numbers": [[], []]}


def job(ph, who, tone, **more):
    key = hashlib.sha1(json.dumps([VERSION, ph, who, speech.TONE[tone], more], sort_keys=True).encode()).hexdigest()[:20]
    jobs[key] = (ph, who, tone, more)
    return key


def said(text):
    """Table entry to phonemes: English spelling, language|spelling or /symbols/."""
    if text.startswith("/"): return text.strip("/")
    lang, _, word = text.rpartition("|")
    return sounds(word, lang) if lang else speech.g2p(word)


event = None
for row in (Path(__file__).parent / "lines.txt").read_text().splitlines():
    if not row or row[0] == "#": continue
    if row[0] == "[": event = row[1:-1]; index["lines"][event] = []; continue
    tone, text = int(row[0]), row[2:]
    who = speech.CO if event.endswith(".co") else speech.LEAD
    parts_out = []
    for piece in re.split(r"(\{[^}]+\})", text):
        if not piece.strip(" .,!?"): continue
        if piece[0] == "{": parts_out.append(piece[1:-1]); continue
        words = piece.strip()
        for shown, heard in RESPELL.items(): words = words.replace(shown, heard)
        # What comes before a name must not sound finished.
        before = text.split(piece, 1)[1].startswith("{")
        if before and words[-1] not in ",.!?": words += ","
        more = {}
        if tone == 2 and re.match(r"(Goal|Penalty)!", words): more = {"hold": True}
        parts_out.append([job(speech.g2p(words.lstrip(".,! ")), who, tone, **more)])
    index["lines"][event].append({"text": text.replace("!}", "}"), "tone": tone, "parts": parts_out})

squads = json.loads((ROOT / "data/squads.json").read_text()); ratings = json.loads((ROOT / "data/ratings.json").read_text())["players"]
career = (ROOT / "career/career.gd").read_text()
top, where = {}, {}
for rows in [*squads["clubs"].values(), squads["free"]]:
    for uid, name, dob, nation, *_ in rows:
        k = spoken(name); r = (ratings.get(uid) or [0])[0]
        if k and r > top.get(k, 0): top[k] = r; where[k] = nation
made = re.findall(r'"([^"]+)"', re.search(r"const LAST := \[(.*?)\]", career, re.S)[1])
wanted = {k: LANG.get(where[k], "en-gb") for k, r in top.items() if r >= RATED}
for w in [*made, *(c.replace("_", " ") for c in COMMON), *NICK]: wanted.setdefault(w.lower(), LANG.get(where.get(w.lower()), "en-gb"))
loud = {k for k in wanted if top.get(k, 0) >= LOUD} | {w.lower() for w in [*made, *(c.replace("_", " ") for c in COMMON), *NICK]}
for k, lang in sorted(wanted.items()):
    ph = SAID.get(k) or sounds(k, lang)
    if not ph: continue
    index["names"][k] = job(ph + ".", speech.LEAD, 0)
    if k in loud: index["loud"][k] = job(ph + "!", speech.LEAD, 2)

world = json.loads((ROOT / "data/world.json").read_text())["clubs"]
COUNTRY = {"en": "en-gb", "sco": "en-gb", "es": "es", "ar": "es-419", "co": "es-419", "mx": "es-419", "pt": "pt", "br": "pt-br", "fr": "fr-fr", "de": "de", "at": "de", "it": "it", "nl": "nl", "be": "nl", "tr": "tr", "jp": "en-gb", "cn": "en-gb", "gr": "en-gb"}
HEARD = {"en", "es", "de", "it", "fr", "nl", "pt", "br", "sco"}
for k, c in world.items():
    if k not in CLUBS and k.split(".")[0] not in HEARD: continue
    if k in CLUBS: text = CLUBS[k]
    else:
        words = [w for w in re.sub(r"\(.*?\)", "", c["name"]).replace("&", "and").split() if w not in DROP and not re.fullmatch(r"\d+\.?|'\d+", w)] or c["name"].split()
        name = " ".join(words[:3]); lang = COUNTRY.get(k.split(".")[0], "en-gb"); text = name if lang == "en-gb" else f"{lang}|{name}"
    index["clubs"][k] = job(said(text) + ".", speech.LEAD, 0)
for n in NATIONS: index["nations"][n] = job(speech.g2p(NATION_SAY.get(n, n)) + ".", speech.LEAD, 0)
for n, text in GROUNDS.items(): index["grounds"][n] = job(said(text) + ".", speech.LEAD, 0)
for n, text in FIXTURES.items(): index["fixtures"][n] = job(said(text) + ".", speech.LEAD, 1)
for i, w in enumerate("nil one two three four five six seven eight nine ten".split()):
    for end in (0, 1): index["numbers"][end].append(job(speech.g2p(w) + ".," [end], speech.LEAD, 0))

print(len(jobs), "clips", {k: len(v) for k, v in index.items()})
t = time.time(); made_now = 0
for n, (key, (ph, who, tone, more)) in enumerate(sorted(jobs.items())):
    f = cache / f"{key}.flac"
    if f.exists() or n % parts != part: continue
    x = speech.say(ph, who, tone, (.10, .62, 2.3) if more.get("hold") and len(ph) < 9 else None)
    sf.write(cache / f"{key}.tmp", (x * 32000).astype("<i2"), speech.RATE, format="FLAC")
    (cache / f"{key}.tmp").rename(f)
    made_now += 1
print("made", made_now, "in %.0f s" % (time.time() - t))
if len(sys.argv) > 3: sys.exit()

# Clips that are used together share one Ogg stream of up to about 24 clips, which spares thousands
# of codec headers. A short silence between them lets the game stop without cutting into the next one.
order, seen = [], set()
def queue(key):
    if key not in seen: seen.add(key); order.append(key)
for rows in index["lines"].values():
    for row in rows:
        for p in row["parts"]:
            if not isinstance(p, str): queue(p[0])
    order.append(None)
for part_name in ("numbers", "fixtures", "clubs", "nations", "grounds", "names", "loud"):
    rows = index[part_name]
    for key in (sum(rows, []) if part_name == "numbers" else [rows[k] for k in sorted(rows)]): queue(key)
    order.append(None)
bank, place, streams = bytearray(), {}, []
GAP = np.zeros(int(.13 * speech.RATE), "<i2")


def close(keys):
    sound, at = [], 0
    for key in keys:
        x, _ = sf.read(cache / f"{key}.flac", dtype="int16")
        place[key] = [len(streams), round(at / speech.RATE * 1000), round(len(x) / speech.RATE * 1000)]
        sound += [x, GAP]; at += len(x) + len(GAP)
    with tempfile.TemporaryDirectory() as d:
        sf.write(f"{d}/in.wav", np.concatenate(sound), speech.RATE)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f"{d}/in.wav", "-ar", str(RATE), "-c:a", "libvorbis", "-q:a", "0", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", f"{d}/out.ogg"], check=True)
        data = Path(f"{d}/out.ogg").read_bytes()
    streams.append([len(bank), len(data)]); bank.extend(data)


held = []
for key in [*order, None]:
    if key: held.append(key)
    # Lines of one event may share a stream with the next event, names start a new one.
    if held and (len(held) >= 24 or key is None and len(held) >= 10): close(held); held = []
if held: close(held)
for event in index["lines"].values():
    for row in event: row["parts"] = [p if isinstance(p, str) else place[p[0]] for p in row["parts"]]
for part_name in ("names", "loud", "clubs", "nations", "grounds", "fixtures"): index[part_name] = {k: place[v] for k, v in index[part_name].items()}
index["numbers"] = [[place[k] for k in row] for row in index["numbers"]]
index["groups"] = streams
index["note"] = "Stream, start and length in ms of every clip in art/voice/voice.bank, made by tools/voice/bake_voice.py. Synthetic voices, not a real commentator."
(ROOT / "art/voice").mkdir(exist_ok=True); (ROOT / "art/voice/voice.bank").write_bytes(bank)
(ROOT / "data/voice.json").write_text(json.dumps(index, ensure_ascii=False, separators=(",", ":")))
print("bank %.1f MB in %d streams, %d lines" % (len(bank) / 1e6, len(streams), sum(map(len, index["lines"].values()))))
