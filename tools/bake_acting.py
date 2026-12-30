#!/usr/bin/env python3
"""Turns recorded acting into art/athlete/acting.bin for world/actor.gd.

    python tools/bake_acting.py CMU_DIR ACCAD_DIR [--sheet NAME OUT.png]

CMU_DIR holds skeleton files of the CMU Graphics Lab Motion Capture Database
(mocap.cs.cmu.edu, free for all uses) as published in huggingface.co/datasets/codepawl/cmu-mocap-glb,
renamed to subject_trial.glb. ACCAD_DIR holds the BVH packs of the Ohio State University (CC BY 3.0).

A frame is the place of the hips and thirteen quaternions in the order of the joints of
world/athlete.gd, each relative to its parent, for a figure facing -Z whose limbs hang
down when all rotations are zero. Stored as 16 bit numbers, 20 frames a second.
"""
import json, struct, sys
from pathlib import Path
import numpy as np

HIP, THIGH, SHIN, ANKLE, SPREAD, RATE = .978, .4406, .4685, .081, .1137, 20
DOWN = np.array([0., -1, 0])
TURN = np.diag([-1., 1, -1])	# sources face +Z, ours face -Z
ORDER = ["hips", "chest", "head", "thigh0", "shin0", "foot0", "arm0", "fore0", "thigh1", "shin1", "foot1", "arm1", "fore1"]
PARENT = {"chest": "hips", "head": "chest", **{k: v for i in "01" for k, v in {"thigh" + i: "hips", "shin" + i: "thigh" + i, "foot" + i: "shin" + i, "arm" + i: "chest", "fore" + i: "arm" + i}.items()}}
CMU = {"hips": "root", "chest": "thorax", "head": "head", "arm": "%shumerus", "fore": "%sradius", "hand": "%swrist", "thigh": "%sfemur", "shin": "%stibia", "foot": "%sfoot", "toes": "%stoes", "side": ("l", "r")}
BVH = {"hips": "Hips", "chest": "Spine1", "head": "Head", "arm": "%sArm", "fore": "%sForeArm", "hand": "%sHand", "thigh": "%sUpLeg", "shin": "%sLeg", "foot": "%sFoot", "toes": "%sToeBase", "side": ("Left", "Right")}


def turn_of(q):
    x, y, z, w = np.moveaxis(np.asarray(q, float), -1, 0); n = x * x + y * y + z * z + w * w; s = 2 / n
    return np.stack([np.stack([1 - s * (y * y + z * z), s * (x * y - z * w), s * (x * z + y * w)], -1), np.stack([s * (x * y + z * w), 1 - s * (x * x + z * z), s * (y * z - x * w)], -1), np.stack([s * (x * z - y * w), s * (y * z + x * w), 1 - s * (x * x + y * y)], -1)], -2)


def quat_of(m):
    out = np.zeros(m.shape[:-2] + (4,))
    k = np.stack([1 + m[..., 0, 0] - m[..., 1, 1] - m[..., 2, 2], 1 - m[..., 0, 0] + m[..., 1, 1] - m[..., 2, 2], 1 - m[..., 0, 0] - m[..., 1, 1] + m[..., 2, 2], 1 + m[..., 0, 0] + m[..., 1, 1] + m[..., 2, 2]], -1)
    a = [m[..., 2, 1] - m[..., 1, 2], m[..., 0, 2] - m[..., 2, 0], m[..., 1, 0] - m[..., 0, 1]]; b = [m[..., 0, 1] + m[..., 1, 0], m[..., 0, 2] + m[..., 2, 0], m[..., 1, 2] + m[..., 2, 1]]
    rows = [np.stack([k[..., 0], b[0], b[1], a[0]], -1), np.stack([b[0], k[..., 1], b[2], a[1]], -1), np.stack([b[1], b[2], k[..., 2], a[2]], -1), np.stack([a[0], a[1], a[2], k[..., 3]], -1)]
    best = k.argmax(-1)
    for i in range(4): out[best == i] = rows[i][best == i]
    return out / np.linalg.norm(out, axis=-1, keepdims=True)


def between(a, b):
    """Shortest turn from direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b); v, c = np.cross(a, b), a @ b
    if c < -.9999: return np.diag([1., -1, -1])
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + k + k @ k / (1 + c)


def glb(path):
    """Names, parents, resting places and turns, and both for every frame of the first animation."""
    raw = path.read_bytes(); n = struct.unpack("<I", raw[12:16])[0]; g = json.loads(raw[20:20 + n]); blob = raw[28 + n:]
    kinds = {5126: ("<f4", 1), 5122: ("<i2", 32767), 5120: ("i1", 127)}

    def read(i):
        a = g["accessors"][i]; v = g["bufferViews"][a["bufferView"]]; kind, one = kinds[a["componentType"]]; wide = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(blob, kind, a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide).astype(float) / one
    nodes = g["nodes"]; up = [-1] * len(nodes)
    for i, node in enumerate(nodes):
        for c in node.get("children", []): up[c] = i
    move = {}; times = None
    for c in g["animations"][0]["channels"]:
        s = g["animations"][0]["samplers"][c["sampler"]]; t = read(s["input"])[:, 0]; move[c["target"]["node"], c["target"]["path"]] = (t, read(s["output"])); times = t if times is None or t[-1] > times[-1] else times
    grid = np.arange(0, times[-1], 1 / RATE)

    def track(i, what, rest):
        if (i, what) not in move: return np.repeat(np.array([rest], float), len(grid), 0)
        t, x = move[i, what]
        if what == "rotation":
            x = x.copy()
            for k in range(1, len(x)):
                if x[k] @ x[k - 1] < 0: x[k] = -x[k]
        return np.stack([np.interp(grid, t, x[:, k]) for k in range(x.shape[1])], -1)
    names = [n.get("name", "") for n in nodes]
    rest = [(np.array(n.get("translation", [0, 0, 0]), float), turn_of(n.get("rotation", [0, 0, 0, 1])), np.array(n.get("scale", [1, 1, 1]), float)) for n in nodes]
    local = [(track(i, "translation", n.get("translation", [0, 0, 0])), turn_of(track(i, "rotation", n.get("rotation", [0, 0, 0, 1])))) for i, n in enumerate(nodes)]
    return names, up, rest, local, grid


def bvh(path):
    lines = path.read_text().split("\n"); names, up, shift, chans, stack, at = [], [], [], [], [], 0
    for at, line in enumerate(lines):
        w = line.split()
        if not w: continue
        if w[0] in ("ROOT", "JOINT", "End"): names.append(w[1] if w[0] != "End" else "end"); up.append(stack[-1] if stack else -1); shift.append(None); chans.append([]); cur = len(names) - 1
        elif w[0] == "{": stack.append(cur)
        elif w[0] == "}": stack.pop()
        elif w[0] == "OFFSET": shift[stack[-1]] = np.array(list(map(float, w[1:4])))
        elif w[0] == "CHANNELS": chans[stack[-1]] = w[2:]
        elif w[0] == "MOTION": break
    step = float(lines[at + 2].split()[-1]); data = np.array([list(map(float, l.split())) for l in lines[at + 3:] if l.strip()])
    grid = np.arange(0, (len(data) - 1) * step, 1 / RATE); data = np.stack([np.interp(grid, np.arange(len(data)) * step, np.unwrap(data[:, k], period=360) if k > 2 else data[:, k]) for k in range(data.shape[1])], -1)
    local, k = [], 0
    for i, ch in enumerate(chans):
        t = np.repeat([shift[i]], len(grid), 0).astype(float); r = np.repeat([np.eye(3)], len(grid), 0)
        for c in ch:
            x = data[:, k]; k += 1
            if c.endswith("position"): t[:, "XYZ".index(c[0])] = x
            else:
                a = np.radians(x); m = np.zeros((len(a), 3, 3)); j = "XYZ".index(c[0]); u, v = (j + 1) % 3, (j + 2) % 3
                m[:, j, j] = 1; m[:, u, u] = m[:, v, v] = np.cos(a); m[:, v, u] = np.sin(a); m[:, u, v] = -np.sin(a); r = r @ m
        local.append((t, r))
    return names, up, [(s, np.eye(3), np.ones(3)) for s in shift], local, grid


def world(names, up, rest, local):
    still, moving = {}, {}
    order = sorted(range(len(names)), key=lambda i: depth(up, i))
    for i in order:
        t, r, _ = rest[i]; lt, lr = local[i]
        if up[i] < 0: still[i], moving[i] = (t, r), (lt, lr)
        else:
            pt, pr = still[up[i]]; still[i] = (pt + pr @ t, pr @ r)
            mt, mr = moving[up[i]]; moving[i] = (mt + np.einsum("nij,nj->ni", mr, lt), mr @ lr)
    return still, moving


def depth(up, i): return 0 if up[i] < 0 else 1 + depth(up, up[i])


def rows(path):
    """Every frame as place of the hips and thirteen local quaternions."""
    cmu = path.suffix == ".glb"; names, up, rest, local, grid = glb(path) if cmu else bvh(path); still, moving = world(names, up, rest, local); plan = CMU if cmu else BVH
    find = lambda n: next(i for i, x in enumerate(names) if x.lower().split(":")[-1] == n.lower())
    ids = {k: find(plan[k]) for k in ("hips", "chest", "head")}
    for i, side in enumerate(plan["side"]):
        for k in ("arm", "fore", "hand", "thigh", "shin", "foot"): ids[k + str(i)] = find(plan[k] % side)
    place = lambda k: still[ids[k]][0]
    aim = {}
    for i in "01":
        for a, b in (("arm", "fore"), ("fore", "hand"), ("thigh", "shin"), ("shin", "foot")): aim[a + i] = between(TURN @ DOWN, place(b + i) - place(a + i))
    spin = {}
    for k in ORDER:
        r = moving[ids[k]][1] @ still[ids[k]][1].T
        spin[k] = TURN @ (r @ aim[k] if k in aim else r) @ TURN
    ground = min(place("foot0")[1], place("foot1")[1]); scale = (HIP - ANKLE) / (place("hips")[1] - ground)
    hips = np.einsum("ij,nj->ni", TURN, moving[ids["hips"]][0]); feet = [moving[ids["foot" + i]][0][:, 1] for i in "01"]; floor = np.percentile(np.minimum(*feet), 5)
    low = np.min([(spin["hips"] @ np.array([SPREAD * s, 0, 0]) + spin["thigh" + i] @ (DOWN * THIGH) + spin["shin" + i] @ (DOWN * SHIN))[:, 1] for i, s in (("0", -1), ("1", 1))], 0)
    out = [np.stack([hips[:, 0] * scale, ANKLE + np.maximum(0, np.minimum(*feet) - floor) * scale - low, hips[:, 2] * scale], -1)]
    for k in ORDER:
        q = quat_of(np.swapaxes(spin[PARENT[k]], 1, 2) @ spin[k] if k in PARENT else spin[k])
        for n in range(1, len(q)):
            if q[n] @ q[n - 1] < 0: q[n] = -q[n]
        out.append(q)
    return np.concatenate(out, 1)


def joints(row):
    """Points of the figure, for looking at a clip."""
    q = [turn_of(row[3 + i * 4:7 + i * 4]) for i in range(13)]; hip = row[:3]; pts = {"hip": hip}; chest = q[0] @ q[1]; pts["neck"] = hip + chest @ np.array([0, .50, 0]); pts["top"] = pts["neck"] + chest @ q[2] @ np.array([0, .24, -.02]); pts["nose"] = pts["neck"] + chest @ q[2] @ np.array([0, .14, -.13])
    for i, s in enumerate((-1, 1)):
        k = 3 + i * 5; t = q[0] @ q[k]; pts[f"h{i}"] = hip + q[0] @ np.array([SPREAD * s, 0, 0]); pts[f"k{i}"] = pts[f"h{i}"] + t @ (DOWN * THIGH); pts[f"f{i}"] = pts[f"k{i}"] + t @ q[k + 1] @ (DOWN * SHIN); pts[f"t{i}"] = pts[f"f{i}"] + t @ q[k + 1] @ q[k + 2] @ np.array([0, -.05, -.16])
        a = chest @ q[k + 3]; pts[f"s{i}"] = hip + chest @ np.array([.19 * s, .44, 0]); pts[f"e{i}"] = pts[f"s{i}"] + a @ (DOWN * .29); pts[f"w{i}"] = pts[f"e{i}"] + a @ q[k + 4] @ (DOWN * .27)
    return pts


BONES = [("hip", "neck"), ("neck", "top"), ("top", "nose"), *[(a + i, b + i) for i in "01" for a, b in (("h", "k"), ("k", "f"), ("f", "t"), ("s", "e"), ("e", "w"))], ("h0", "h1"), ("s0", "s1")]


def sheet(clips, out, many=16):
    from PIL import Image, ImageDraw
    im = Image.new("RGB", (many * 100, len(clips) * 240), "white"); d = ImageDraw.Draw(im)
    for y, (name, r) in enumerate(clips):
        d.text((4, y * 240 + 2), f"{name}  {len(r) / RATE:.1f}s", fill="black")
        for n in range(many):
            k = int((len(r) - 1) * n / (many - 1)); p = joints(r[k])
            for view, oy in ((0, 8), (1, 122)):
                f = lambda v: ((v[0] - r[k][0]) if view == 0 else -(v[2] - r[k][2]), v[1]); P = {a: (n * 100 + 50 - f(b)[0] * 58 * (1 if view == 0 else 1), y * 240 + oy + 108 - f(b)[1] * 58) for a, b in p.items()}
                for a, b in BONES: d.line([P[a], P[b]], fill=("#c33" if a[-1] == "1" else "#36c" if a[-1] == "0" else "#222"), width=3)
            d.text((n * 100 + 36, y * 240 + 226), f"{k / RATE:.1f}", fill="gray")
    im.save(out)


if __name__ == "__main__":
    cmu, accad = Path(sys.argv[1]), Path(sys.argv[2])
    if "--sheet" in sys.argv:
        i = sys.argv.index("--sheet"); names = sys.argv[i + 1].split(","); find = lambda n: cmu / f"{n}.glb" if (cmu / f"{n}.glb").exists() else next(accad.rglob(n + ".bvh"))
        sheet([(n, rows(find(n))) for n in names], sys.argv[i + 2]); sys.exit()

    # Name: source, first and last second. Two sources are two people who were recorded together.
    CLIPS = {
        "talk_a": ("19_08", .8, 5.3), "talk_b": ("19_08", 5.0, 10.8), "talk_c": ("19_08", 10.6, 17.2), "talk_d": ("Female1_D3_ConversationGestures", 28.5, 35.8), "talk_e": ("18_08", 8.6, 14.0), "tell_a": ("Female1_D3_ConversationGestures", 21.1, 24.2), "tell_b": ("Female1_D3_ConversationGestures", 28.4, 32.3), "whisper": ("Female1_D3_ConversationGestures", 25.0, 27.9), "scold": ("Female1_D3_ConversationGestures", 16.9, 19.9), "open": ("Female1_D3_ConversationGestures", 33.0, 36.0),
        "listen_a": ("18_08", 1.6, 8.6), "listen_b": ("137_28", 16.6, 24.4), "listen_c": ("40_10", 21.2, 27.0), "listen_d": ("137_41", 17.2, 24.0), "listen_e": ("137_23", 14.6, 23.6),
        "angry_a": ("19_10", .5, 7.4), "angry_b": ("18_10", 1.3, 5.9), "angry_c": ("19_11", 1.0, 8.0), "point": ("13_27", 4.0, 10.0),
        "laugh_a": ("13_14", 4.2, 9.3), "laugh_b": ("14_17", 12.6, 17.6), "drink": ("13_09", 0, 9.1), "glass": ("62_12", 4.4, 13.0), "shrug": ("141_21", .2, 1.6), "wave": ("141_16", 0, 2.2), "stretch": ("113_23", .4, 7.0),
        "shake": (("18_01", "19_01"), .3, 1.9), "comfort": (("22_05", "23_05"), .2, 4.0), "shoulder": (("22_07", "23_07"), .2, 2.5), "kneel": (("22_03", "23_03"), 1.0, 4.4),
        "sit_cross": ("114_05", 5.7, 11.0), "sit_side": ("114_05", 2.5, 5.0), "sit_up": ("114_05", 11.5, 13.8), "sit_lean": ("18_12", 3.4, 9.9), "sit_talk": ("18_12", .4, 3.4), "sit_chin": ("13_04", 12.6, 17.0), "sit_worry": ("13_05", 3.8, 10.4), "sit_elbow": ("13_05", 30.6, 35.4), "sit_bang": ("22_21", 0, 3.2), "sit_table": ("23_21", 0, 3.2),
        "think": ("74_12", 2.6, 5.0), "rise": ("143_18", 4.6, 6.2), "bow": ("111_02", 0, 3.4)}
    find = lambda n: cmu / f"{n}.glb" if (cmu / f"{n}.glb").exists() else next(accad.rglob(n + ".bvh"))
    known, index, blob = {}, {}, b""

    def facing(r):
        a = turn_of(r[:, 3:7])[:, :, 2]; return np.arctan2(a[:, 0].mean(), a[:, 2].mean())	# yaw that a figure looking along -Z has

    def about(r, yaw, at):
        c, s = np.cos(-yaw), np.sin(-yaw); m = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]); out = r.copy()
        out[:, :3] = (r[:, :3] - np.array([at[0], 0, at[1]])) @ m.T; out[:, 3:7] = quat_of(m @ turn_of(r[:, 3:7])); return out
    for name, (source, a, b) in CLIPS.items():
        who = [source] if isinstance(source, str) else list(source); parts = []
        for n in who:
            if n not in known: known[n] = rows(find(n))
            parts.append(known[n][int(a * RATE):int(b * RATE) + 1])
        if len(parts) == 1: made = [about(parts[0], facing(parts[0]), parts[0][:, [0, 2]].mean(0))]
        else:
            # The first one stands at +Z and looks at the second one.
            p, q = (x[:, [0, 2]].mean(0) for x in parts); mid = (p + q) / 2; yaw = np.arctan2(*(p - q)); made = [about(x, yaw, mid) for x in parts]
        for k, r in enumerate(made):
            row = [np.round(r[:, :3] * 8192)]
            for j in range(13):
                v = r[:, 3 + j * 4:7 + j * 4]; v = v * np.where(v[:, 3:] < 0, -1, 1); row.append(np.round(v[:, :3] * 32767))
            data = np.concatenate(row, 1).astype("<i2"); index[name + ("" if len(made) == 1 else "." + "ab"[k])] = [len(blob) // 84, len(data)]; blob += data.tobytes()
            print(f"{name + ('' if len(made) == 1 else '.' + 'ab'[k]):12} {len(data) / RATE:5.1f} s  hips {r[:, 1].mean():.2f} m  at {r[:, 0].mean():.2f} {r[:, 2].mean():.2f}")
    head = json.dumps({"fps": RATE, "clips": index}).encode(); out = Path(__file__).parent.parent / "art/athlete/acting.bin"
    out.write_bytes(struct.pack("<I", len(head)) + head + blob); print(out, out.stat().st_size)
