#!/usr/bin/env python3
"""The voices of the storylines: every line that an invented character speaks.

    python tools/story/build.py --voices LINES.json
    VOICE_WORK=dir python tools/voice/story.py record LINES.json CACHE [PART PARTS]
    python tools/voice/story.py bake LINES.json CACHE

record needs ZONOS3-Mini on port 8098 (VOICE_PORT moves it, see speech.py), bake writes art/voice/story.bank
and data/story_voice.json. Who has which voice stands in VOICES of world/cast.gd. The preset voices are synthetic
and belong to nobody. Lines with a name in them are only written, as nobody can record them in advance.
"""
import hashlib, json, os, re, subprocess, sys, tempfile, time
from pathlib import Path
import numpy as np, soundfile as sf
from booth import RATE, _band, edges
from scipy.signal import butter, resample_poly, sosfilt
from math import gcd

ROOT = Path(__file__).parent.parent.parent
CAST = (ROOT / "world/cast.gd").read_text()
VOICES = {k: v for k, v in re.findall(r'"(\w+)":\["([^"]+_[MF]_1)",', CAST.split("const VOICES")[1].split("const FAMILY")[0])}
VOICE_OF = {k: v for k, v in re.findall(r'\n\t"(\w+)":\{"label":"[^"]*","voice":"(\w+)"', CAST)}
LOUD = {"lively", "laugh", "angry", "scold", "open", "glad", "proud"}


def presets(who): return ["Ginevra_it_F_1", "Minjun_ko_M_1", "Morgana_en-witch_F_1"] if who == "family" else [VOICES[VOICE_OF[who]]]
def key(preset, text): return hashlib.md5((preset + "|" + text).encode()).hexdigest()[:12]
def spoken(text): return re.sub(r"\b[A-Z]{2,}\b", lambda m: m[0].capitalize() if m[0].lower() not in ("ps", "tv") else m[0], text)


def clips(path):
    seen = {}
    for who, do, text, scene in json.loads(Path(path).read_text()):
        for preset in presets(who): seen.setdefault(key(preset, text), (preset, bool(LOUD & set(do.split(","))), text, scene))
    return seen


def record(rows, cache, part, parts):
    import speech
    started = time.time(); made = 0
    for n, (k, (preset, loud, text, _)) in enumerate(rows.items()):
        if n % parts != part or (cache / f"{k}.flac").exists(): continue
        best = None; speech.VOICES["story"] = preset
        for seed in (3, 4, 5, 6):
            try: x, r = speech.talk(spoken(text), "story", seed, loud)
            except Exception as e: print("again", e, flush=True); time.sleep(1); continue
            right = speech.understood(x, r, text); score = right - (.5 if len(x) / r > 2.5 + len(text) * .13 else 0)
            if best is None or score > best[0]: best = (score, x, r)
            if score >= .88: break
        if best: sf.write(cache / f"{k}.flac", (best[1] * 32000).clip(-32767, 32767).astype("<i2"), best[2]); made += 1; print("%.2f" % best[0], preset.split("_")[0], text, flush=True)
    print("recorded", made, "in %.0f s" % (time.time() - started))


def seat(x, rate, loud):
    """A microphone over the actor: no booth, no room, even levels."""
    g = gcd(RATE, rate); x = edges(resample_poly(np.asarray(x, np.float64), RATE // g, rate // g))
    x = _band(sosfilt(butter(2, 85, "high", fs=RATE, output="sos"), x), 2200, 5000, 1.5)
    n = int(.12 * RATE); e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same")) + 1e-6; ref = np.sqrt((x ** 2).mean()); x = x * np.clip(e / ref, .3, 4) ** -.25
    top = np.sort(np.abs(x))[-int(len(x) * .5):]; x *= 10 ** ((-16.5 if loud else -18.0) / 20) / np.sqrt((top ** 2).mean()) * 1.25
    return ((np.tanh(x / .9) * .9) * 32000).astype("<i2")


def bake(rows, cache, quality=-1.0):
    bank, streams, index, missing, total = bytearray(), [], {}, [], 0; groups = {}
    for k, row in rows.items(): groups.setdefault((row[3], row[0] if row[0] in ("Ginevra_it_F_1", "Minjun_ko_M_1", "Morgana_en-witch_F_1") else ""), []).append((k, row))
    piles, pile = [], []   # a stream holds the lines of one or two scenes, so that little has to be read for one of them
    for lines in groups.values():
        pile += lines
        if len(pile) >= 8: piles.append(pile); pile = []
    if pile: piles.append(pile)
    for pile in piles:
        sound, at = [], 0
        for k, (preset, loud, text, _) in pile:
            if not (cache / f"{k}.flac").exists(): missing.append(text); continue
            x, r = sf.read(cache / f"{k}.flac"); x = seat(x, r, loud); index[k] = [len(streams), round(at / RATE * 1000), round(len(x) / RATE * 1000)]; sound += [x, np.zeros(int(.12 * RATE), "<i2")]; at += len(x) + int(.12 * RATE); total += len(x) / RATE
        if not sound: continue
        with tempfile.TemporaryDirectory() as d:
            sf.write(f"{d}/in.wav", np.concatenate(sound), RATE)
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f"{d}/in.wav", "-ar", "18000", "-c:a", "libvorbis", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact+qscale", "-global_quality:a", str(int(quality * 118)), f"{d}/out.ogg"], check=True)
            data = Path(f"{d}/out.ogg").read_bytes()
        streams.append([len(bank), len(data)]); bank.extend(data)
    (ROOT / "art/voice/story.bank").write_bytes(bank)
    (ROOT / "data/story_voice.json").write_text(json.dumps({"note": "Stream, start and length in ms of every spoken line of data/story.json, by the first 12 digits of the MD5 of voice|line. Synthetic voices of invented people, made by tools/voice/story.py.", "groups": streams, "clips": index}, separators=(",", ":")))
    print("%d lines, %.0f s, %.2f MB, missing %d" % (len(index), total, len(bank) / 1e6, len(missing)), missing[:5])


if __name__ == "__main__":
    rows, cache = clips(sys.argv[2]), Path(sys.argv[3]); cache.mkdir(parents=True, exist_ok=True)
    if sys.argv[1] == "record": record(rows, cache, *(int(v) for v in sys.argv[4:6] or (0, 1)))
    else: bake(rows, cache)
