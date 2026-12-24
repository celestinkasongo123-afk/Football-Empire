"""Takes from local speech models, and checks of what was really said.

Two llama.cpp servers (github.com/ggml-org/llama.cpp, tools/server, POST /tts) do the talking:

    8098  ZONOS3-Mini (Zyphra, Apache-2.0)         talk and names, preset voices Rupert and Cillian
    8097  Chatterbox Turbo (Resemble AI, MIT)      shouting, from the samples in refs/
    8099  VoxCPM2 (OpenBMB, Apache-2.0)            laughing, it follows a direction in brackets

The samples in refs/ are synthetic as well. VoxCPM2 made the two excited ones from the calm ones.

VOICE_WORK names a directory with whisper/ (faster-whisper base.en) and phon/ (model.onnx and
vocab.json of onnx-community/wav2vec2-lv-60-espeak-cv-ft-ONNX). Needs numpy, scipy, soundfile,
pyworld, onnxruntime, faster-whisper, phonemizer-fork and espeakng-loader.
"""
import base64, difflib, io, json, os, re, urllib.request
from math import gcd
from pathlib import Path
import numpy as np, soundfile as sf
from scipy.signal import resample_poly
import espeakng_loader
from phonemizer.backend.espeak.wrapper import EspeakWrapper
EspeakWrapper.set_library(espeakng_loader.get_library_path())
EspeakWrapper.set_data_path(espeakng_loader.get_data_path())
from phonemizer.backend import EspeakBackend

WORK = Path(os.environ.get("VOICE_WORK", "."))
REFS = Path(__file__).parent / "refs"
VOICES = {"R": "Rupert_en-British_M_1", "C": "Cillian_en-Irish_M_1", "I": "Imogen_en-British_F_1"}
_backends = {}


def phonemes(text, lang):
    if lang not in _backends: _backends[lang] = EspeakBackend(lang, preserve_punctuation=True, with_stress=True, language_switch="remove-flags")
    return _backends[lang].phonemize([text], strip=True)[0]


def g2p(text):
    p = phonemes(text, "en-gb")
    for a, b in (("ʲ", "j"), ("r", "ɹ"), ("x", "k"), ("ɬ", "l"), ("ɚ", "əɹ"), ("ɐ", "ə"), ("ɾ", "ɹ"), ("ʔ", ""), ("tʃ", "ʧ"), ("dʒ", "ʤ"), ("eɪ", "A"), ("aɪ", "I"), ("aʊ", "W"), ("ɔɪ", "Y"), ("əʊ", "Q"), ("oʊ", "O")): p = p.replace(a, b)
    return p


def _ask(port, query):
    r = urllib.request.Request(f"http://127.0.0.1:{port + int(os.environ.get('VOICE_PORT', 0))}/tts", json.dumps(query).encode(), {"Content-Type": "application/json"})
    x, rate = sf.read(io.BytesIO(urllib.request.urlopen(r, timeout=170).read()), dtype="float32")
    return (x if x.ndim == 1 else x.mean(1)), rate


def talk(text, who="R", seed=3, lively=False, **more):
    return _ask(8098, {"input": text, "seed": seed, "voice": VOICES[who], "lang": "en", **({"loudness": -14} if lively else {}), **more})


def act(text, who="R", seed=3, tone=2):
    ref = REFS / f"{'rupert' if who == 'R' else 'cormac'}_{('calm', 'lively', 'excited')[tone]}.flac"
    return _ask(8097, {"input": text, "seed": seed, "speaker_ref_b64": base64.b64encode(_wav(ref)).decode()})


def laugh(text, who="R", seed=3):
    """A laugh without words. It never comes off with the calm sample of Cormac, so his are Rupert's, set higher."""
    ref = REFS / "rupert_calm.flac"
    x, r = _ask(8099, {"input": "(bursts out laughing, laughing while speaking)" + re.sub(r"\[[^\]]+\] *", "", text), "seed": seed + (20 if who == "C" else 0), "flow_steps": 6, "speaker_ref_b64": base64.b64encode(_wav(ref)).decode()})
    return (x if who == "R" else resample_poly(x, 100, 107).astype(np.float32)), r


def _wav(path):
    x, r = sf.read(path); b = io.BytesIO(); sf.write(b, x, r, format="WAV"); return b.getvalue()


def at16(x, r):
    if r == 16000: return x
    g = gcd(16000, r); return resample_poly(x, 16000 // g, r // g).astype(np.float32)


# ---- checks ----
_ear = _phon = _names = _laughs = None
DIGITS = {"412": "four hundred and twelve", "400": "four hundred", "53": "fifty three", "98": "ninety eight", "45": "forty five", "10": "ten", "15": "fifteen", "50": "fifty", "40": "forty", "3": "three", "1": "one", "2": "two", "5": "five", "4": "four", "7": "seven", "11": "eleven", "20": "twenty"}
_digits = lambda t: re.sub(r"\d+", lambda m: DIGITS.get(m[0], m[0]), t)
plain = lambda t: re.sub(r"[^a-z0-9 ]", "", _digits(re.sub(r"\[[^\]]+\]", "", t)).lower().replace("-", " ")).split()


def understood(x, r, text):
    """Share of the text that speech recognition gets back, 0 to 1."""
    global _ear
    if _ear is None:
        from faster_whisper import WhisperModel
        _ear = WhisperModel(str(WORK / "whisper"), device="cpu", compute_type="int8", cpu_threads=2, local_files_only=True)
    pad = np.zeros(4000, np.float32); y = np.concatenate([pad, at16(x, r), pad])
    said, _ = _ear.transcribe(y, beam_size=1, temperature=0.0, language="en", without_timestamps=True, max_new_tokens=60, condition_on_previous_text=False)
    return difflib.SequenceMatcher(None, " ".join(plain(text)), " ".join(plain(" ".join(s.text for s in said)))).ratio()


def laughter(x, r):
    """How sure a sound classifier (YAMNet, Apache-2.0) is that somebody laughs, 0 to 1."""
    global _laughs
    if _laughs is None:
        import csv, onnxruntime as ort
        rows = [q["display_name"] for q in csv.DictReader(open(WORK / "yamnet/classes.csv"))]
        _laughs = ort.InferenceSession(str(WORK / "yamnet/yamnet.onnx")), [rows.index(k) for k in ("Laughter", "Chuckle, chortle", "Giggle", "Belly laugh", "Snicker")]
    return float(_laughs[0].run(None, {"waveform": np.concatenate([at16(x, r), np.zeros(16000, np.float32)])})[0][:, _laughs[1]].max())


def pitch(x, r):
    """Low, middle and high pitch in Hz."""
    import pyworld as pw
    f, _ = pw.harvest(x.astype(np.float64), r, f0_floor=60, f0_ceil=500); v = f[f > 0]
    return [int(q) for q in np.percentile(v, [10, 50, 90])] if len(v) > 5 else [0, 0, 0]


def sounds_heard(x, r):
    """The phonemes in a clip."""
    global _phon, _names
    if _phon is None:
        import onnxruntime as ort
        o = ort.SessionOptions(); o.intra_op_num_threads = 2
        _phon = ort.InferenceSession(str(WORK / "phon/model.onnx"), o); _names = {v: k for k, v in json.loads((WORK / "phon/vocab.json").read_text()).items()}
    y = at16(x, r); y = (y - y.mean()) / (y.std() + 1e-7); out, last = [], -1
    for i in _phon.run(None, {_phon.get_inputs()[0].name: y[None].astype(np.float32)})[0][0].argmax(-1):
        if i != last and not _names[i].startswith("<") and _names[i] != "|": out.append(_names[i])
        last = i
    return "".join(out)


# Coarse classes: an accent is not a mistake, another sound is.
SAME = [("ʤ", "dʒ"), ("ʧ", "tʃ"), ("Q", "oʊ"), ("O", "oʊ"), ("A", "eɪ"), ("I", "aɪ"), ("W", "aʊ"), ("Y", "ɔɪ"), ("əʊ", "oʊ"), ("ː", ""), ("ˈ", ""), ("ˌ", ""), ("ɡ", "g"), ("ɹ", "r"), ("ɾ", "r"), ("ɻ", "r"), ("ʁ", "r"), ("ɚ", "ə"), ("ɝ", "ə"), ("ᵻ", "ɪ"), ("ʔ", ""), ("θ", "t"), ("ð", "d"), ("ŋ", "n"), ("ɲ", "nj"), ("ɫ", "l"), ("z", "s"), ("ʒ", "ʃ"), ("v", "f"), ("b", "p"), ("d", "t"), ("g", "k"), ("x", "h"), ("ç", "h"), ("ɣ", "k"), ("ɬ", "l"), ("ʝ", "j"), ("w", "u"), ("j", "i"), (".", ""), ("!", ""), (" ", "")]
OPEN = {"a": "a", "æ": "a", "ɑ": "a", "ʌ": "a", "ɐ": "a", "ɒ": "o", "ɔ": "o", "o": "o", "ʊ": "u", "u": "u", "ʉ": "u", "y": "u", "ɯ": "u", "ø": "e", "œ": "e", "ɜ": "e", "ə": "e", "ɛ": "e", "e": "e", "ɪ": "i", "i": "i", "ɨ": "i"}


def coarse(p):
    for a, b in SAME: p = p.replace(a, b)
    return re.sub(r"(.)\1+", r"\1", "".join(OPEN.get(c, c) for c in p))


def off(want, got):
    """How far two pronunciations are apart: 0 the same, above .2 worth another try."""
    a, b = coarse(want), coarse(got); vowels = set("aeiou")
    cost = lambda c: .5 if c in vowels or c == "r" else 1
    d = np.zeros((len(a) + 1, len(b) + 1)); d[1:, 0] = np.cumsum([cost(c) for c in a]); d[0, 1:] = np.cumsum([cost(c) for c in b])
    for i, x in enumerate(a):
        for j, y in enumerate(b):
            d[i + 1, j + 1] = min(d[i, j] + (0 if x == y else .4 if x in vowels and y in vowels else 1), d[i, j + 1] + cost(x), d[i + 1, j] + cost(y))
    return d[-1, -1] / max(2, len(a), len(b))
