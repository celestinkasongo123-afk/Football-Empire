#!/usr/bin/env python3
"""Packs the recordings of record.py into art/voice/voice.bank and their index data/voice.json.

    python tools/voice/bake_voice.py CACHE

The bank is a row of Ogg Vorbis streams, each with a few dozen clips. A clip is [stream, start, length] in ms,
and a list of the pauses in it if there are any.
"""
import json, subprocess, sys, tempfile
from pathlib import Path
import numpy as np, soundfile as sf
from booth import RATE, breaths, seat
from script import *

cache = Path(sys.argv[1]); STORED = 18000   # the voices hold next to nothing above 9 kHz
GAP = np.zeros(int(.13 * RATE), "<i2")
events, chat = lines(); order, seen, how, lost = [], set(), {}, []


def want(file, tone, level=0.0):
    """Puts a clip in line and returns its name, or None if it was never recorded."""
    if not (cache / f"{file}.flac").exists(): lost.append(file); return None
    if file not in seen: seen.add(file); order.append(file); how[file] = (tone, level)
    return file


def row(who, tone, text):
    parts = [slot if slot else [want(key(who, tone, part), tone)] for slot, part in pieces(text)]
    if any(isinstance(p, list) and p[0] is None for p in parts): return None
    return {"text": re.sub(r"\s+", " ", ACTED.sub("", text)).strip().replace("!}", "}"), "tone": tone, "parts": parts}


index = {"lines": {}, "chat": {}, "names": {}, "loud": {}, "clubs": {}, "nations": {}, "grounds": {}, "fixtures": {}, "numbers": [[], []]}
for event, rows in events.items():
    index["lines"][event] = [r for r in (row(speaker(event), tone, text) for tone, text in rows) if r]
order.append(None); funny = laughed_at()
for topic, talks in chat.items():
    index["chat"][topic] = []
    for talk in talks:
        turns = [row(*turn) for turn in talk]
        if all(turns): index["chat"][topic].append([dict(t, who=w, **({"funny": True} if text in funny else {})) for t, (w, _, text) in zip(turns, talk)])
order.append(None)
flat = lambda k: k.replace("/", "_").replace(" ", "_")
for (kind, k) in places():
    f = want(f"{kind}_{flat(k)}", 0)
    if kind == "numbers":
        for side in index["numbers"]: side.append(f)
    elif f: index[kind][k] = f
order.append(None)
everyone = names()
for k in sorted(everyone):
    f = want(f"name_{flat(k)}", 0)
    if f: index["names"][k] = f
order.append(None)
for k in sorted(everyone):
    if everyone[k][3]:
        f = want(f"loud_{flat(k)}", 2)
        if f: index["loud"][k] = f

bank, place, streams = bytearray(), {}, []


def close(files):
    sound, at = [], 0
    for f in files:
        x, r = sf.read(cache / f"{f}.flac"); x = seat(x, r, *how[f]); stops = breaths(x) if len(x) > 1.2 * RATE else []; x = (x * 32000).astype("<i2")
        place[f] = [len(streams), round(at / RATE * 1000), round(len(x) / RATE * 1000)] + ([stops] if stops else [])
        sound += [x, GAP]; at += len(x) + len(GAP)
    with tempfile.TemporaryDirectory() as d:
        sf.write(f"{d}/in.wav", np.concatenate(sound), RATE)
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f"{d}/in.wav", "-ar", str(STORED), "-c:a", "libvorbis", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact+qscale", "-global_quality:a", "-59", f"{d}/out.ogg"], check=True)
        data = Path(f"{d}/out.ogg").read_bytes()
    streams.append([len(bank), len(data)]); bank.extend(data)


held = []
for f in [*order, None]:
    if f: held.append(f)
    if held and (len(held) >= 24 or f is None and len(held) >= 8): close(held); held = []
if held: close(held)

for rows in index["lines"].values():
    for r in rows: r["parts"] = [p if isinstance(p, str) else place[p[0]] for p in r["parts"]]
for talks in index["chat"].values():
    for talk in talks:
        for r in talk: r["parts"] = [p if isinstance(p, str) else place[p[0]] for p in r["parts"]]
for part in ("names", "loud", "clubs", "nations", "grounds", "fixtures"): index[part] = {k: place[f] for k, f in index[part].items()}
index["numbers"] = [[place[f] for f in side] for side in index["numbers"]]
index["groups"] = streams
index["note"] = "Stream, start and length in ms of every clip in art/voice/voice.bank, made by tools/voice. Synthetic voices of invented people."
(ROOT / "art/voice").mkdir(exist_ok=True); (ROOT / "art/voice/voice.bank").write_bytes(bank)
(ROOT / "data/voice.json").write_text(json.dumps(index, ensure_ascii=False, separators=(",", ":")))
size = {k: len(index[k]) for k in ("names", "loud", "clubs", "nations", "grounds", "fixtures")}
print("bank %.1f MB in %d streams, %d lines, %d conversations" % (len(bank) / 1e6, len(streams), sum(map(len, index["lines"].values())), sum(map(len, index["chat"].values()))), size)
print("not recorded:", len(lost), lost[:8])
