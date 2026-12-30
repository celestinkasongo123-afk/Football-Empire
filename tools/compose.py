#!/usr/bin/env python3
"""Film music for the scenes: four loops, made note by note, without any samples.

    python tools/compose.py            writes art/sound/score_*.ogg (needs numpy, scipy, soundfile and ffmpeg)

Everything is written into a ring, also the echo of the room, so that the end runs into the beginning.
"""
import subprocess, tempfile
from pathlib import Path
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt

RATE = 32000; OUT = Path(__file__).parent.parent / "art/sound"; dice = np.random.default_rng(44)
hz = lambda n: 440 * 2 ** ((n - 69) / 12)


class Tape:
    def __init__(self, bpm, bars): self.beat = 60 / bpm; self.n = int(bars * 4 * self.beat * RATE); self.dry = np.zeros((self.n, 2)); self.wet = np.zeros((self.n, 2))
    def put(self, x, beat, gain=1.0, pan=0.0, room=.35):
        at = (int(beat * self.beat * RATE) + np.arange(len(x))) % self.n; both = np.stack([x * np.cos((pan + 1) * np.pi / 4), x * np.sin((pan + 1) * np.pi / 4)], 1) * gain
        np.add.at(self.dry, at, both); np.add.at(self.wet, at, both * room)
    def finish(self, seconds=2.6, level=-21):
        t = np.arange(int(seconds * RATE)) / RATE; out = self.dry.copy()
        for c in (0, 1):
            tail = dice.normal(size=t.size) * np.exp(-t * 6.9 / seconds) * np.minimum(1, t / .012); tail = sosfilt(butter(2, [180, 5200], "band", fs=RATE, output="sos"), tail); tail /= np.sqrt((tail ** 2).sum())
            ring = np.zeros(self.n); np.add.at(ring, np.arange(len(tail)) % self.n, tail); out[:, c] += np.fft.irfft(np.fft.rfft(self.wet[:, c]) * np.fft.rfft(ring), self.n) * 1.6
        out *= 10 ** (level / 20) / np.sqrt((out ** 2).mean()); return np.tanh(out * 1.05) / 1.05


def low(x, f, order=2): return sosfilt(butter(order, min(f, RATE * .45), "low", fs=RATE, output="sos"), x)
def shape(n, rise, fall): e = np.ones(n); a, b = min(n, int(rise * RATE)), min(n, int(fall * RATE)); e[:a] *= .5 - .5 * np.cos(np.pi * np.arange(a) / a); e[-b:] *= .5 + .5 * np.cos(np.pi * np.arange(b) / b); return e


def piano(note, long=3.2, force=.6):
    """A felt piano: a few partials that die away one after the other, and the touch of the hammer."""
    f = hz(note); t = np.arange(int(long * RATE)) / RATE; x = np.zeros(t.size)
    for k in range(1, 9):
        g = f * k * np.sqrt(1 + .0004 * k * k)
        if g > 9000: break
        for d in (-.35, .3): x += np.sin(2 * np.pi * (g + d * .4) * t + dice.uniform(0, 6.28)) * np.exp(-t * (.9 + .55 * k + f / 900)) * force ** (k - 1) / k ** .8
    knock = low(dice.normal(size=t.size), 900) * np.exp(-t * 90) * .5
    return (x + knock) * shape(t.size, .004, .3) * .5


def strings(note, long, bright=1400, rise=.9, fall=1.1, wide=.0045):
    n = int(long * RATE); t = np.arange(n) / RATE; x = np.zeros(n)
    for d in (-1, -.45, .1, .55, 1): p = np.cumsum(hz(note) * (1 + d * wide + .0016 * np.sin(2 * np.pi * (4.6 + d * .4) * t + d * 9))) / RATE + dice.uniform(); x += 2 * (p % 1) - 1
    return low(low(x, bright), bright * 1.8) * shape(n, rise, fall) * .16


def brass(note, long, rise=.10):
    n = int(long * RATE); t = np.arange(n) / RATE; x = np.zeros(n)
    for d in (-1, 0, 1): x += 2 * ((np.cumsum(np.full(n, hz(note) * (1 + d * .0025))) / RATE + dice.uniform()) % 1) - 1
    open_ = shape(n, rise * 2.2, .5); return (low(x, 700) * (1 - .55 * open_) + low(x, 2300) * .75 * open_) * shape(n, rise, .35) * .17


def bass(note, long): n = int(long * RATE); t = np.arange(n) / RATE; return low(np.sin(2 * np.pi * hz(note) * t) + .35 * np.sin(4 * np.pi * hz(note) * t) + .15 * np.sin(6 * np.pi * hz(note) * t), 700) * shape(n, .02, .12) * .5
def drum(f=58, long=.9, slap=.3): t = np.arange(int(long * RATE)) / RATE; return (np.sin(2 * np.pi * np.cumsum(f * (1 + 1.6 * np.exp(-t * 26))) / RATE) * np.exp(-t * 5.2) + low(dice.normal(size=t.size), 1900) * np.exp(-t * 42) * slap) * shape(t.size, .002, .1)
def brush(long=.16): t = np.arange(int(long * RATE)) / RATE; return sosfilt(butter(2, [2600, 9000], "band", fs=RATE, output="sos"), dice.normal(size=t.size)) * np.exp(-t * 26) * .30


def calm():
    a = Tape(66, 8); chords = [(38, 57, 61, 66), (35, 54, 57, 62), (43, 54, 59, 62), (45, 52, 59, 62), (38, 57, 61, 66), (42, 57, 61, 64), (43, 55, 59, 66), (45, 55, 59, 64)]
    tune = [(0, 78), (2.5, 76), (4, 74), (8, 73), (10.5, 74), (12, 71), (16, 78), (18.5, 81), (20, 76), (24, 74), (26, 76), (28, 71), (30, 73)]
    for b, (root, *rest) in enumerate(chords):
        a.put(bass(root, a.beat * 3.8), b * 4, .30, 0, .2)
        for i, n in enumerate(rest): a.put(strings(n, a.beat * 4.6, 900, 1.4, 1.5), b * 4, .50, (-.5, .1, .5)[i], .5)
        for i, n in enumerate((rest[0], rest[1], rest[2], rest[1] + 12, rest[2], rest[1])): a.put(piano(n, 3, .5), b * 4 + i * .5 + dice.normal() * .012, .42 + .1 * (i == 0), -.25 + i * .08, .45)
    for at, n in tune: a.put(piano(n, 4, .55), at, .62, .15, .6)
    return a.finish(3.0)


def hope():
    a = Tape(84, 8); chords = [(36, 60, 64, 67), (43, 59, 62, 67), (45, 60, 64, 69), (41, 57, 60, 65), (36, 60, 64, 67), (40, 59, 64, 67), (41, 57, 60, 69), (43, 59, 62, 67)]
    tune = [(0, 72, 1.5), (1.5, 74, .5), (2, 76, 2), (4, 74, 1.5), (5.5, 72, .5), (6, 71, 2), (8, 72, 1.5), (9.5, 74, .5), (10, 76, 1), (11, 79, 1), (12, 77, 3), (16, 79, 1.5), (17.5, 77, .5), (18, 76, 2), (20, 79, 1.5), (21.5, 81, .5), (22, 83, 2), (24, 84, 3), (27, 81, 1), (28, 79, 2), (30, 74, 2)]
    for b, (root, *rest) in enumerate(chords):
        for i in range(8): a.put(bass(root, a.beat * .42), b * 4 + i * .5, .20 + .05 * (i % 2 == 0), 0, .15); a.put(piano(rest[(0, 1, 2, 1)[i % 4]] + 12 * (i > 3), 1.6, .5), b * 4 + i * .5, .34, .3 * (-1) ** i, .4)
        for i, n in enumerate(rest): a.put(strings(n, a.beat * 4.4, 1300 + b * 60, .5, .8), b * 4, .55, (-.5, .1, .5)[i], .5)
        a.put(drum(52, .8, .1), b * 4, .42, 0, .3); a.put(drum(52, .8, .1), b * 4 + 2.5, .26, 0, .3)
        if b >= 4: [a.put(brush(), b * 4 + i * .5, .5 if i % 2 else .28, .4, .3) for i in range(8)]
    for at, n, long in tune: a.put(strings(n, long * a.beat + .35, 2600, .10, .35), at, .72, -.1, .6)
    return a.finish(2.4)


def tension():
    a = Tape(92, 8)
    for b in range(8):
        for i in range(8): a.put(bass((38, 38, 38, 39, 38, 38, 36, 37)[b], a.beat * .30), b * 4 + i * .5, (.42, .22, .28, .22, .36, .22, .28, .30)[i], 0, .2)
        a.put(drum(44, 1.3, .15), b * 4, .55, 0, .5); a.put(drum(44, 1.0, .1), b * 4 + (3 if b % 2 else 1.5), .30, .1, .5)
        a.put(strings((62, 62, 63, 63, 62, 65, 64, 61)[b], a.beat * 4.5, 1100, .8, .9), b * 4, .50, -.4, .7); a.put(strings((69, 70, 69, 68, 69, 70, 73, 70)[b], a.beat * 4.5, 1000, 1.2, .9), b * 4, .34, .45, .7)
        for i in range(16):
            if (b * 16 + i) % 7 in (0, 3): a.put(brush(.07), b * 4 + i * .25, .34, .5 * (-1) ** i, .35)
        if b % 2: a.put(piano((86, 0, 87, 0, 86, 0, 85, 0)[b - 1] or 86, 2.6, .5), b * 4 + 2, .22, .5, 1.0)
    return a.finish(3.4)


def triumph():
    a = Tape(98, 8); chords = [(38, 57, 62, 66), (45, 57, 61, 64), (47, 59, 62, 66), (43, 55, 59, 62), (38, 57, 62, 66), (42, 57, 61, 66), (43, 59, 62, 67), (45, 57, 61, 69)]
    tune = [(0, 69, 1), (1, 74, 2), (3, 76, 1), (4, 78, 1.5), (5.5, 76, .5), (6, 73, 2), (8, 74, 1), (9, 78, 2), (11, 81, 1), (12, 79, 1.5), (13.5, 78, .5), (14, 74, 2), (16, 81, 2), (18, 78, 1), (19, 74, 1), (20, 73, 1.5), (21.5, 74, .5), (22, 76, 2), (24, 79, 2), (26, 78, 1), (27, 76, 1), (28, 76, 1.5), (29.5, 74, .5), (30, 73, 2)]
    for b, (root, *rest) in enumerate(chords):
        a.put(bass(root, a.beat * 3.7), b * 4, .42, 0, .2); a.put(brass(root + 12, a.beat * 3.6, .06), b * 4, .55, 0, .5)
        for i, n in enumerate(rest): a.put(strings(n, a.beat * 4.4, 1900, .35, .7), b * 4, .62, (-.6, .1, .6)[i], .5); [a.put(brass(n, a.beat * .8, .05), b * 4 + k, .30, (-.3, 0, .3)[i], .5) for k in (0, 1.5, 3)]
        for at, g in ((0, .9), (1.5, .5), (2, .7), (3, .5), (3.5, .6)): a.put(drum(62, .8, .35), b * 4 + at, g * .60, 0, .45)
        for i in range(8): a.put(brush(.09), b * 4 + i * .5, .34 if i % 2 else .2, .35, .3)
    for at, n, long in tune: a.put(brass(n, long * a.beat + .2, .05), at, .78, -.15, .6); a.put(strings(n + 12, long * a.beat + .3, 3200, .08, .3), at, .34, .3, .6)
    return a.finish(2.6, -19.5)


if __name__ == "__main__":
    for name, piece in {"calm": calm, "hope": hope, "tension": tension, "triumph": triumph}.items():
        x = piece()
        with tempfile.TemporaryDirectory() as d:
            sf.write(f"{d}/x.wav", x, RATE)
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", f"{d}/x.wav", "-c:a", "libvorbis", "-q:a", "1", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(OUT / f"score_{name}.ogg")], check=True)
        jump = np.abs(x[0] - x[-1]).max(); print("%-8s %.1f s  peak %.2f  loudness %.1f dB  step at the seam %.3f (usual %.3f)  %d KB" % (name, len(x) / RATE, np.abs(x).max(), 20 * np.log10(np.sqrt((x ** 2).mean())), jump, np.abs(np.diff(x, axis=0)).max(), (OUT / f"score_{name}.ogg").stat().st_size // 1024))
