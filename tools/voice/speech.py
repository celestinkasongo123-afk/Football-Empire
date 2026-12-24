"""Kokoro speech (Apache-2.0 model) with onnxruntime, and a louder, higher delivery for big moments.

VOICE_MODEL names a directory with model/model.onnx, model/tokenizer.json and voices/*.bin from
huggingface.co/onnx-community/Kokoro-82M-v1.0-ONNX. Needs numpy, scipy, onnxruntime, phonemizer-fork,
espeakng-loader and pyworld.
"""
import json, os
import numpy as np, onnxruntime as ort, pyworld as pw, espeakng_loader
from scipy.signal import butter, sosfilt
from phonemizer.backend.espeak.wrapper import EspeakWrapper
EspeakWrapper.set_library(espeakng_loader.get_library_path())
EspeakWrapper.set_data_path(espeakng_loader.get_data_path())
from phonemizer.backend import EspeakBackend

HOME = os.environ["VOICE_MODEL"]
RATE = 24000
VOCAB = json.load(open(f"{HOME}/model/tokenizer.json"))["model"]["vocab"]
LEAD, CO = "bm_george*.55+bm_fable*.45", "bm_lewis*.6+am_michael*.4"
TONE = {0: dict(speed=1.12), 1: dict(speed=1.16, up=1.16, wide=1.25, bright=.5), 2: dict(speed=1.12, up=1.52, wide=1.3, bright=1.0)}
_backends, _voices, _session = {}, {}, None


def phonemes(text, lang):
    if lang not in _backends: _backends[lang] = EspeakBackend(lang, preserve_punctuation=True, with_stress=True, language_switch="remove-flags")
    return _backends[lang].phonemize([text], strip=True)[0]


def g2p(text):
    p = phonemes(text, "en-gb")
    for a, b in (("ʲ", "j"), ("r", "ɹ"), ("x", "k"), ("ɬ", "l"), ("ɚ", "əɹ"), ("ɐ", "ə"), ("ɾ", "ɹ"), ("ʔ", ""), ("tʃ", "ʧ"), ("dʒ", "ʤ"), ("eɪ", "A"), ("aɪ", "I"), ("aʊ", "W"), ("ɔɪ", "Y"), ("əʊ", "Q"), ("oʊ", "O")): p = p.replace(a, b)
    return "".join(c for c in p if c in VOCAB)


def _voice(name):
    if name not in _voices: _voices[name] = np.fromfile(f"{HOME}/voices/{name}.bin", np.float32).reshape(-1, 1, 256)
    return _voices[name]


def raw(ph, who, speed):
    global _session
    if _session is None:
        o = ort.SessionOptions(); o.intra_op_num_threads = int(os.environ.get("VOICE_THREADS", "4"))
        _session = ort.InferenceSession(f"{HOME}/model/model.onnx", o)
    ids = [VOCAB[c] for c in ph][:508]
    style = sum(_voice(p.split("*")[0])[min(len(ids), 509)] * float(p.split("*")[1]) for p in who.split("+"))
    out = _session.run(None, {"input_ids": np.array([[0, *ids, 0]], np.int64), "style": style.astype(np.float32), "speed": np.array([speed], np.float32)})
    return out[0].reshape(-1)


def trim(x, db=-40):
    n = int(.005 * RATE); e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same")); on = np.where(e > e.max() * 10 ** (db / 20))[0]
    y = x[max(0, on[0] - int(.012 * RATE)):on[-1] + int(.04 * RATE)].copy(); f = int(.006 * RATE)
    y[:f] *= np.linspace(0, 1, f); y[-f:] *= np.linspace(1, 0, f)
    return y


def lift(x, up, wide, bright, hold=None):
    """Raises pitch, widens its range and brightens the tone the way a raised voice does. hold=(from, to, factor) stretches a vowel."""
    x = x.astype(np.float64); f0, t = pw.harvest(x, RATE, f0_floor=60, f0_ceil=420); sp = pw.cheaptrick(x, f0, t, RATE); ap = pw.d4c(x, f0, t, RATE)
    v = f0 > 0
    if v.any(): f0 = np.where(v, np.exp(np.log(f0[v]).mean()) * up * (np.maximum(f0, 1) / np.exp(np.log(f0[v]).mean())) ** wide, 0)
    f0 = np.minimum(f0, 430)
    f = np.linspace(0, RATE / 2, sp.shape[1]); gain = np.interp(f, [0, 300, 900, 1500, 3500, 5000, 12000], [-4, -3, 0, 3, 5, 3, 1])
    warp = np.interp(f, [0, 300, 900, 2000, 12000], [0, 300, 900 / (1 + .10 * bright), 2000 / (1 + .03 * bright), 12000])
    sp = np.stack([np.interp(warp, f, r) for r in sp]) * 10 ** (gain * bright / 10)
    if hold:
        n = len(f0); a, b = int(hold[0] * n), int(hold[1] * n)
        j = np.concatenate([np.arange(a), np.linspace(a, b, int((b - a) * hold[2])), np.arange(b, n)]).round().astype(int).clip(0, n - 1); f0, sp, ap = f0[j], sp[j], ap[j]
    return pw.synthesize(np.ascontiguousarray(f0), np.ascontiguousarray(sp), np.ascontiguousarray(ap), RATE).astype(np.float32)


def finish(x, drive):
    x = sosfilt(butter(2, 85, "high", fs=RATE, output="sos"), x); x = x / np.sqrt((x ** 2).mean() + 1e-9) * .12
    n = int(.02 * RATE); e = np.sqrt(np.convolve(x ** 2, np.ones(n) / n, "same")) + 1e-4
    x = np.tanh(x * (np.maximum(e, .03) / .12) ** -.35 * drive) / np.tanh(drive)
    return (x / np.abs(x).max() * .86).astype(np.float32)


def say(ph, who=LEAD, tone=0, hold=None):
    t = dict(TONE[tone]); x = trim(raw(ph, who, t.pop("speed")))
    if t: x = trim(lift(x, hold=hold, **t))
    return finish(x, 1.4 + .4 * tone)
