#!/usr/bin/env python3
"""The file format of furnished places, read by world/film_set.gd.

A file is the length of its content and the content packed with Zstandard: a JSON head with its length in front,
then for every group of triangles these rows of numbers. Points, texture and light coordinates are differences to
the point before, folded to positive numbers, first all high bytes and then all low ones. Neighbours are alike,
so that this packs a third tighter than plain numbers. Points come in the order in which triangles first need them,
and a corner is written as its distance to the newest point.

    python tools/sets/pack.py FILE...      converts files of the first format
"""
import json, struct, sys
from pathlib import Path
import numpy as np, zstandard

FINE = {"p": 4, "t": 4, "l": 8, "n": 3}     # what is given away: a point stands within half a millimetre


def planes(a): a = np.asarray(a, np.int64); a = np.where(a >= 0, a * 2, -a * 2 - 1); assert a.max(initial=0) < 65536; return (a >> 8).astype(np.uint8).tobytes() + (a & 255).astype(np.uint8).tobytes()
def steps(a): return np.diff(np.asarray(a, np.int64), prepend=0)


def group(P, N, T, L, K, I):
    """Whole numbers: P, T within 16 bits with a sign, N within 8, L 16 without, K colours, I corners."""
    _, first, back = np.unique(I, return_index=True, return_inverse=True); order = np.argsort(first); place = np.empty(len(order), np.int64); place[order] = np.arange(len(order)); J = place[back.reshape(-1)]; used = np.unique(I)[order]
    P, N, T, L, K = np.round(P[used] / FINE["p"]), np.round(N[used] / FINE["n"]), np.round(T[used] / FINE["t"]), np.round(L[used] / FINE["l"]), K[used]
    newest = np.maximum.accumulate(np.concatenate([[-1], J[:-1]])) + 1; code = newest - J; assert code.min() >= 0
    out = b"".join(planes(steps(a[:, c])) for a, many in ((P, 3), (T, 2), (L, 2)) for c in range(many))
    out += (N.astype(np.int8)).T.tobytes() + b"".join(steps(K[:, c]).astype(np.uint8).tobytes() for c in range(4))
    return len(used), out + bytes((code >> 16).astype(np.uint8).tobytes() if len(used) > 65535 else b"") + ((code >> 8) & 255).astype(np.uint8).tobytes() + (code & 255).astype(np.uint8).tobytes()


def save(path, head, blob):
    text = json.dumps(head | {"fine": FINE}, separators=(",", ":")).encode(); raw = struct.pack("<I", len(text)) + text + blob; Path(path).write_bytes(struct.pack("<I", len(raw)) + zstandard.ZstdCompressor(22).compress(raw)); return Path(path).stat().st_size


if __name__ == "__main__":
    for path in sys.argv[1:]:
        b = Path(path).read_bytes(); raw = zstandard.ZstdDecompressor().decompress(b[4:], max_output_size=struct.unpack("<I", b[:4])[0]); size = struct.unpack("<I", raw[:4])[0]; head = json.loads(raw[4:4 + size]); at = 4 + size; blob = b""
        if "fine" in head: continue
        def take(kind, count, width):
            global at
            a = np.frombuffer(raw, kind, count * width, at).reshape(count, width); at += a.nbytes; return a.astype(np.int64)
        for g in head["groups"]:
            n = g["verts"]; rows = [take("<i2", n, 3), take("i1", n, 3), take("<i2", n, 2), take("<u2", n, 2), take("u1", n, 4)]; g["verts"], data = group(*rows, take("<u4" if g["wide"] else "<u2", g["faces"], 3).reshape(-1)); g["wide"] = g["verts"] > 65535; blob += data
        print(path, len(b), "->", save(path, head, blob))
