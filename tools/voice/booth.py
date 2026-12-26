"""Puts every take into the same commentary booth: trimmed, one microphone, one small room, natural levels."""
import numpy as np
from math import gcd
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

RATE = 24000
LEVEL = {0: -18.3, 1: -16.8, 2: -14.8}   # dB for relaxed, lively and shouted speech
_rng = np.random.default_rng(11)
_t = np.arange(int(.16 * RATE)) / RATE
_room = _rng.normal(size=_t.size) * np.exp(-_t * 38) * .020
for _at, _gain in ((.0061, .11), (.0097, -.08), (.0149, .07), (.0213, -.045)): _room[int(_at * RATE)] += _gain
_room[0] = 1.0


def _band(x, low, high, gain):
    """A gentle bell, gain in dB."""
    return x + (10 ** (gain / 20) - 1) * sosfilt(butter(1, [low, high], "band", fs=RATE, output="sos"), x)


def edges(x, db=-44):
    n = int(.005 * RATE); e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same")); on = np.where(e > e.max() * 10 ** (db / 20))[0]
    y = x[max(0, on[0] - int(.015 * RATE)):on[-1] + int(.05 * RATE)].copy(); f = int(.008 * RATE)
    y[:f] *= np.linspace(0, 1, f); y[-f:] *= np.linspace(1, 0, f)
    return y


def seat(x, rate, tone=0, level=0.0):
    g = gcd(RATE, rate); x = edges(resample_poly(np.asarray(x, np.float64), RATE // g, rate // g))
    x = sosfilt(butter(2, 95, "high", fs=RATE, output="sos"), x)
    # The lip microphone of a commentator: close, a little forward in the middle.
    x = _band(_band(x, 180, 420, -1.5), 1800, 4200, 2.5)
    x = fftconvolve(np.concatenate([x, np.zeros(int(.09 * RATE))]), _room)[:len(x) + int(.09 * RATE)]
    f = int(.05 * RATE); x[-f:] *= np.linspace(1, 0, f)
    # Slow and light compression only, so that loud words stay louder than quiet ones.
    n = int(.12 * RATE); e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same")) + 1e-6; ref = np.sqrt((x ** 2).mean()); x = x * np.clip(e / ref, .3, 4) ** -.22
    loud = np.sort(np.abs(x))[-int(len(x) * .5):]; x *= 10 ** ((LEVEL[tone] + level) / 20) / np.sqrt((loud ** 2).mean()) * 1.25
    return (np.tanh(x / .9) * .9).astype(np.float32)


def breaths(x):
    """Pauses inside a clip where somebody can stop, in ms: at least 80 ms of near silence."""
    n = int(.01 * RATE); e = np.sqrt(np.convolve(x ** 2, np.ones(2 * n) / (2 * n), "same"))[::n]; quiet = e < np.sort(e)[-max(1, len(e) // 4):].mean() * .06
    out, start = [], None
    for i, q in enumerate([*quiet, False]):
        if q and start is None: start = i
        if not q and start is not None:
            if i - start >= 8 and start * 10 > 250 and (len(e) - i) * 10 > 250: out.append(start * 10 + 30)
            start = None
    return out
