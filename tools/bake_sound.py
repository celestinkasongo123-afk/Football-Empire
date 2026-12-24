#!/usr/bin/env python3
"""Cuts and mixes the stadium sounds in art/sound.

    python tools/bake_sound.py RAW_DIR

RAW_DIR holds the recordings listed in DATA_SOURCES.md (public domain or CC0) as
benfica, sunderland, cheers, oohs and rubber .wav. Whistle and net are synthesised here.
Needs numpy, scipy, soundfile and ffmpeg with libvorbis.
"""
import subprocess, sys, tempfile
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import butter, resample_poly, sosfilt

OUT = Path(__file__).resolve().parent.parent / "art" / "sound"
RATE = 44100
raw = Path(sys.argv[1])


def cut(name, start, end, wide=True):
    x, r = sf.read(raw / f"{name}.wav", dtype="float32", always_2d=True)
    x = x[int(start * r):int(end * r)]
    if r != RATE: x = resample_poly(x, 147, 160, axis=0) if r == 48000 else x
    if x.shape[1] == 1 and wide:
        # A mono crowd gets width from a slightly later copy on the other side.
        late = int(.017 * RATE)
        x = np.stack([x[late:, 0] * .8 + x[:-late, 0] * .35, x[late:, 0] * .35 + x[:-late, 0] * .8], 1)
    return x if wide else x.mean(1, keepdims=True)


def band(x, low, high=None):
    sos = butter(2, [low, high] if high else low, "band" if high else "high", fs=RATE, output="sos")
    return sosfilt(sos, x, axis=0)


def loop(x, fade):
    """Folds the end over the beginning, so it repeats without a seam."""
    n = int(fade * RATE)
    k = np.linspace(0, np.pi / 2, n)[:, None]
    head = x[:n] * np.sin(k) + x[-n:] * np.cos(k)
    return np.concatenate([head, x[n:-n]])


def shape(x, rise, fall):
    a, b = int(rise * RATE), int(fall * RATE)
    x = x.copy()
    if a: x[:a] *= np.linspace(0, 1, a)[:, None] ** 1.5
    if b: x[-b:] *= np.linspace(1, 0, b)[:, None] ** 1.5
    return x


def level(x, rms_db, ceiling=.94):
    x = x * 10 ** (rms_db / 20) / np.sqrt((x ** 2).mean())
    # Soft ceiling instead of clipping.
    return np.tanh(x / ceiling) * ceiling


def save(name, x, quality):
    OUT.mkdir(exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        sf.write(f.name, x, RATE, subtype="PCM_16")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", str(OUT / f"{name}.ogg")], check=True)
    print("%-10s %5.1f s  %4d KB  peak %.2f" % (name, len(x) / RATE, (OUT / f"{name}.ogg").stat().st_size >> 10, np.abs(x).max()))


rng = np.random.default_rng(7)
# Beds: a full ground waiting, singing, and on its feet.
save("hum", level(loop(band(cut("benfica", 61.5, 95), 70), 3), -25), 2)
save("sing", level(loop(band(cut("sunderland", 206, 229.5), 70), 2.5), -21), 2)
save("chant", level(loop(band(cut("sunderland", 100.5, 117), 70), 2), -21), 2)
save("roar", level(loop(band(cut("cheers", 80, 112), 70), 3), -20), 2)
# Reactions.
save("goal", level(shape(band(cut("benfica", 109.35, 134), 60), .02, 7), -13), 3)
save("swell", level(shape(band(cut("benfica", 15.3, 31), 70), .5, 5), -20), 2)
save("ooh1", level(shape(band(cut("oohs", 13.05, 17.6), 90), .05, 1.6), -19), 2)
save("ooh2", level(shape(band(cut("oohs", 50.7, 54.9), 90), .05, 1.6), -19), 2)
n = int(7.4 * RATE)
near, far = (shape(band(cut(*spec), low)[:n], .8, 3) for spec, low in ((("sunderland", 109.5, 117), 90), (("oohs", 104.6, 112.1), 200)))
save("clap", level(near + far * 1.5, -22), 2)
# Ball: a rubber ball, slowed down for a harder kick, with a thud underneath.
for i, at in enumerate((5.26, 10.37, 18.33, 19.57)):
    hit = cut("rubber", at - .012, at + .30, False)
    hit /= np.abs(hit).max()
    slow = resample_poly(hit, 6, 5, axis=0)[:int(.30 * RATE)]
    t = np.arange(len(slow))[:, None] / RATE
    thud = np.sin(2 * np.pi * (96 * t - 90 * t * t)) * np.exp(-26 * t)
    click = band(rng.normal(size=slow.shape), 1800, 5200) * np.exp(-190 * t)
    x = shape(slow * .75 + thud * .55 + click * .10, .001, .08)
    save(f"kick{i + 1}", x / np.abs(x).max() * .88, 3)
    if i < 2: save(f"bounce{i + 1}", shape(hit, .001, .1) * .6, 3)


def whistle(blasts):
    parts = []
    for length in blasts:
        t = np.arange(int(length * RATE)) / RATE
        trill = 1 + .45 * np.sin(2 * np.pi * 41 * t + .6 * np.sin(2 * np.pi * 7 * t))
        drift = 1 + .006 * np.sin(2 * np.pi * 5.1 * t) - .02 * np.exp(-t * 40)
        phase = np.cumsum(drift) / RATE
        tone = np.sin(2 * np.pi * 2870 * phase) + .8 * np.sin(2 * np.pi * 3110 * phase) + .35 * np.sin(2 * np.pi * 5760 * phase)
        breath = band(rng.normal(size=(len(t), 1)), 2300, 7000)[:, 0] * .35
        env = np.minimum(1, t * 90) * np.minimum(1, (length - t) * 60)
        parts += [(tone * trill * .28 + breath) * env, np.zeros(int(.09 * RATE))]
    x = np.concatenate(parts + [np.zeros(int(.7 * RATE))])
    # Open air echo from the stands.
    wet = x.copy()
    for delay, gain in ((.071, .22), (.113, .17), (.187, .12), (.29, .07), (.43, .04)):
        n = int(delay * RATE)
        wet[n:] += x[:-n] * gain
    return wet[:, None] / np.abs(wet).max() * .55


save("whistle", whistle([.42]), 3)
save("whistle2", whistle([.32, .75]), 3)
save("whistle3", whistle([.30, .30, 1.1]), 3)
t = np.arange(int(.55 * RATE))[:, None] / RATE
net = band(rng.normal(size=t.shape), 900, 6500) * np.minimum(1, t * 60) * np.exp(-9 * t) + band(rng.normal(size=t.shape), 120, 500) * np.exp(-14 * t) * .8
save("net", net / np.abs(net).max() * .5, 2)
