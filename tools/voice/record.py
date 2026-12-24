#!/usr/bin/env python3
"""Records what is still missing into a cache of FLAC files.

    VOICE_WORK=dir python tools/voice/record.py CACHE talk|act|laugh|places|names|loud|shouts

talk, places and names need ZONOS3-Mini on port 8098, act and loud need Chatterbox Turbo on 8097,
see speech.py. VOICE_PORT moves both by its value. Sentences get up to three takes, names up to five with other spellings.
shouts does the same as loud with four names in one take. Names that fail three times stay without a shout.
"""
import sys, time
from pathlib import Path
import numpy as np, soundfile as sf
import speech
from script import *

cache = Path(sys.argv[1]); mode = sys.argv[2]; turn = 0
part, parts = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (0, 1)
cache.mkdir(parents=True, exist_ok=True)


def mine():
    """With PART PARTS at the end of the command several processes share the work."""
    global turn
    turn += 1; return turn % parts == part


def keep(path, x, rate): sf.write(path, (x * 32000).clip(-32767, 32767).astype("<i2"), rate)


def sentence(who, tone, text):
    acted = tone == 2; best = None; words = max(1, len(speech.plain(text)))
    for seed in (3, 4, 5):
        x, r = speech.act(text, who, seed, tone) if acted else speech.talk(text, who, seed, tone == 1)
        right = speech.understood(x, r, text); low, mid, high = speech.pitch(x, r); length = len(x) / r
        # Takes that move are better than flat ones, and shouts have to be high.
        life = min(1.2, mid / 120 if tone == 2 else (high - low) / 100) * (.35 if tone == 0 else .8)
        score = 2.2 * right + life - (.6 if words > 3 and length / words > 1.1 else 0) - (.5 if length > 14 else 0)
        if best is None or score > best[0]: best = (score, x, r, right)
        if best[3] >= .9 and (tone == 0 or seed >= 4) or seed >= 4 and best[3] >= .8: break
    keep(cache / f"{key(who, tone, text)}.flac", best[1], best[2]); return best[3]


def laughing(who, tone, text):
    best = None
    for seed in range(1, 9):
        x, r = speech.laugh(text, who, seed); fun = speech.laughter(x, r); score = fun - (.5 if len(x) / r > 3 else 0)
        if best is None or score > best[0]: best = (score, x, r, fun)
        if fun > .45: break
    keep(cache / f"{key(who, tone, text)}.flac", best[1], best[2]); return "laughter %.2f" % best[3]


def name(path, text, want, loud=False):
    best = None; other = spell(want); end = "!" if loud else "."
    for spelling, seed in ((text, 5), (other, 5), (text, 6), (other, 6), (other, 7)):
        x, r = speech.act(spelling + end, "R", seed) if loud else speech.talk(spelling + end, "R", seed, temperature=.6)
        length = len(x) / r; miss = speech.off(want, speech.sounds_heard(x, r)) + (.4 if length > 1.6 + .06 * len(text) else 0) + (.2 if length < .3 else 0)
        if best is None or miss < best[0]: best = (miss, x, r, spelling)
        if miss <= .17: break
    keep(path, best[1], best[2]); return best[0], best[3]


def apart(x, rate, count):
    """Cuts a row of shouts at its longest silences, or nothing if there are not enough."""
    n = int(.01 * rate); e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same"))[::n]; quiet = e < e.max() * .045
    gaps, start = [], None
    for i, q in enumerate([*quiet, False]):
        if q and start is None: start = i
        if not q and start is not None: gaps.append((i - start, start, i)); start = None
    inner = sorted((g for g in gaps if g[1] > 0 and g[2] < len(quiet)), reverse=True)[:count - 1]
    if len(inner) < count - 1 or inner and inner[-1][0] < 6: return []
    cuts = [0, *sorted((a + b) // 2 * n for _, a, b in inner), len(x)]
    return [x[a:b] for a, b in zip(cuts, cuts[1:])]


def together(rows):
    """Shouts several names in one take, which is much quicker. Returns those that came out right."""
    left = dict(rows)
    for seed, plain_spelling in ((5, True), (6, False), (7, True)):
        todo = list(left.items())
        if not todo: break
        x, r = speech.act(" ... ".join((text if plain_spelling else spell(want)) + "!" for _, (text, want) in todo), "R", seed); takes = apart(x, r, len(todo))
        for (f, (text, want)), y in zip(todo, takes):
            length = len(y) / r
            if .25 < length < 2.4 and speech.off(want, speech.sounds_heard(y, r)) <= .24 and speech.pitch(y, r)[1] > 140: keep(f, y, r); del left[f]
    return [f for f, _ in rows if f not in left], [f for f in left]


started = time.time(); made = 0
if mode in ("talk", "act", "laugh"):
    seen = set()
    for clip in sentences():
        if clip in seen or ("laugh" if ACTED.search(clip[2]) else "act" if clip[1] == 2 else "talk") != mode: continue
        seen.add(clip)
        if not mine() or (cache / f"{key(*clip)}.flac").exists(): continue
        print(laughing(*clip) if mode == "laugh" else "%.2f" % sentence(*clip), *clip, flush=True); made += 1
elif mode == "places":
    for (kind, k), (text, want) in places().items():
        f = cache / f"{kind}_{k.replace('/', '_').replace(' ', '_')}.flac"
        if mine() and not f.exists(): print(kind, k, *name(f, text, want), flush=True); made += 1
elif mode == "shouts":
    rows = [(cache / f"loud_{k.replace('/', '_').replace(' ', '_')}.flac", v[:2]) for k, v in names().items() if v[3]]
    for i in range(0, len(rows), 4):
        group = [r for r in rows[i:i + 4] if not r[0].exists()] if mine() else []
        if group: good, bad = together(group); made += len(good); print(len(good), "of", len(group), *(f.stem for f in bad), flush=True)
else:
    loud = mode == "loud"
    for k, (text, want, rating, shouted) in names().items():
        f = cache / f"{'loud' if loud else 'name'}_{k.replace('/', '_').replace(' ', '_')}.flac"
        if loud and (not shouted or rating < LOUD) or not mine() or f.exists(): continue
        print(k, "%.2f %s" % name(f, text, want, loud), flush=True); made += 1
print("recorded", made, "in %.0f s" % (time.time() - started))
