#!/usr/bin/env python3
"""Builds the movement library that world/stride.gd searches while players run.

    python tools/bake_matching.py ACCAD_DIR MOTION_JSON OUT_BIN

ACCAD_DIR holds the unpacked BVH packs Female1_bvh, Male1_bvh and Male2_bvh of the
Advanced Computing Center for the Arts and Design, The Ohio State University (CC BY
3.0). MOTION_JSON is the output of tools/bake_motion.py, whose loops add the sprint,
the sideways and the backward steps. Needs numpy and scipy.

Every frame holds a pose for the figure of athlete.gd (see tools/bake_motion.py), the
place of the hips above a smooth path along the ground, and which foot stands. Every
entry of the search table points to a frame and says where the path leads over the
next 0.6 seconds and how the feet and the hips move. Mirrored entries are made by the
game.
"""
import json, struct, sys, zlib
from pathlib import Path
import numpy as np
from scipy.signal import savgol_filter
from scipy.spatial.transform import Rotation

HIP, THIGH, SHIN, ANKLE, SPREAD = .978, .4406, .4685, .081, .1137
BALL = np.array([0, -.052, -.128])	# ball of the foot seen from the ankle
FPS = 30
AHEAD = (6, 12, 18)	# frames between the points of the path
UP = np.array([0., 1, 0])

# ---- reading ----

def turn(axis, deg):
    return Rotation.from_rotvec(np.radians(np.asarray(deg, float))[..., None] * np.eye(3)["XYZ".index(axis)]).as_matrix()


def read_bvh(path):
    """Names, seconds per frame, world rotation and place of every joint."""
    t = Path(path).read_text(errors="replace").split()
    names, parent, offset, channels, cur, i = [], [], [], [], -1, 0
    while t[i] != "MOTION":
        w = t[i]
        if w in ("ROOT", "JOINT", "End"):
            names.append(t[i + 1] if w != "End" else names[cur] + "End")
            parent.append(cur)
            offset.append([0, 0, 0])
            channels.append([])
            cur = len(names) - 1
            i += 2
        elif w == "OFFSET":
            offset[cur] = [float(x) for x in t[i + 1:i + 4]]
            i += 4
        elif w == "CHANNELS":
            n = int(t[i + 1])
            channels[cur] = t[i + 2:i + 2 + n]
            i += 2 + n
        else:
            if w == "}": cur = parent[cur]
            i += 1
    i = t.index("Time:", i)
    step = float(t[i + 1])
    wide = sum(map(len, channels))
    data = np.array(t[i + 2:], float)
    data = data[:len(data) // wide * wide].reshape(-1, wide)
    n = len(data)
    world, place, at = np.zeros((n, len(names), 3, 3)), np.zeros((n, len(names), 3)), 0
    for j in range(len(names)):
        r, p = np.broadcast_to(np.eye(3), (n, 3, 3)), np.broadcast_to(np.array(offset[j], float), (n, 3)).copy()
        for c in channels[j]:
            v = data[:, at]
            at += 1
            if c.endswith("position"): p[:, "XYZ".index(c[0])] = v
            else: r = r @ turn(c[0], v)
        if parent[j] < 0: world[:, j], place[:, j] = r, p
        else:
            world[:, j] = world[:, parent[j]] @ r
            place[:, j] = place[:, parent[j]] + np.einsum("nij,nj->ni", world[:, parent[j]], p)
    return names, step, world, place


JOINTS = ["Hips", "Spine1", "Head", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftArm", "LeftForeArm", "RightUpLeg", "RightLeg", "RightFoot", "RightArm", "RightForeArm"]
NEXT = {"LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "RightUpLeg": "RightLeg", "RightLeg": "RightFoot", "RightArm": "RightForeArm", "RightForeArm": "RightHand"}
PARENT = [-1, 0, 1, 0, 3, 4, 1, 6, 0, 8, 9, 1, 11]


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def facing(right):
    """Rotation of our upright figure (right +X, front -Z) whose right hand points there."""
    r = unit(right * [1, 0, 1])
    return np.stack([r, np.broadcast_to(UP, r.shape), np.cross(r, UP)], -1)


def arc(a, b):
    """Shortest rotation from a to b."""
    a, b = unit(np.asarray(a, float)), unit(np.asarray(b, float))
    v, c = np.cross(a, b), a @ b
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


class Actor:
    """Somebody standing upright. Every other pose is measured from there."""

    def __init__(self, path):
        names, _, world, place = read_bvh(path)
        at = {n: k for k, n in enumerate(names)}
        k = min(range(len(world)), key=lambda k: -place[k, at["Hips"], 1])
        w, p = world[k], place[k]
        self.front = facing(p[at["RightUpLeg"]] - p[at["LeftUpLeg"]])
        self.rest = [w[at[j]] for j in JOINTS]
        self.fit = []
        for j in JOINTS:
            if j in NEXT: self.fit.append(arc([0, -1, 0], self.front.T @ (p[at[NEXT[j]]] - p[at[j]])))
            elif j.endswith("Foot"):
                d = self.front.T @ (p[at[j[:-4] + "ToeBase"]] - p[at[j]])
                a = np.arctan2(-d[0], -d[2])
                self.fit.append(turn("Y", np.degrees(a)))
            else: self.fit.append(np.eye(3))
        ankle = (p[at["LeftFoot"], 1] + p[at["RightFoot"], 1]) / 2
        self.floor = min(p[at["LeftFoot"], 1], p[at["RightFoot"], 1])
        self.scale = (HIP - ANKLE) / (p[at["Hips"], 1] - ankle)


def even(world, place, step):
    """Thirty pictures a second."""
    n = len(place)
    if abs(step * FPS - 1) < .02: return world, place
    at = np.arange(0, (n - 1) * step, 1 / FPS) / step
    k = np.minimum(at.astype(int), n - 2)
    f = (at - k)[:, None, None]
    return world[np.round(at).astype(int)], place[k] * (1 - f) + place[k + 1] * f


def clean(local):
    """Takes out frames where a marker jumped, and the trembling of the rest."""
    q = np.stack([Rotation.from_matrix(local[:, k]).as_quat() for k in range(13)], 1)
    n = len(q)
    for k in range(1, n): q[k][(q[k] * q[k - 1]).sum(-1) < 0] *= -1
    for _ in range(3):
        bend = np.zeros((n, 13))
        bend[1:-1] = np.linalg.norm(q[2:] - 2 * q[1:-1] + q[:-2], axis=-1) * 114.6
        bad = bend > 42
        for j in range(13):
            for k in np.where(bad[:, j])[0]:
                a, b = max(0, k - 2), min(n - 1, k + 2)
                for m in range(a + 1, b): q[m, j] = q[a, j] + (q[b, j] - q[a, j]) * (m - a) / (b - a)
    if n > 7: q = savgol_filter(q, 5, 2, axis=0)
    q /= np.linalg.norm(q, axis=-1, keepdims=True)
    return np.stack([Rotation.from_quat(q[:, k]).as_matrix() for k in range(13)], 1)


def legs(local, hips):
    """Ankles and balls of the feet from rotations relative to the parent joint."""
    out = []
    for i, s in enumerate((-1, 1)):
        k = 3 + i * 5
        thigh = local[:, 0] @ local[:, k]
        shin = thigh @ local[:, k + 1]
        ankle = hips + local[:, 0] @ np.array([SPREAD * s, 0, 0]) + thigh @ np.array([0, -THIGH, 0]) + shin @ np.array([0, -SHIN, 0])
        out.append((ankle, ankle + shin @ local[:, k + 2] @ BALL))
    return out


def clip(actor, path):
    """One recording on our figure: rotations, hips and the path along the ground."""
    names, step, world, place = read_bvh(path)
    at = {n: k for k, n in enumerate(names)}
    world, place = even(world, place, step)
    n = len(place)
    turns = np.stack([world[:, at[j]] @ actor.rest[k].T @ actor.front @ actor.fit[k] for k, j in enumerate(JOINTS)], 1)
    scale = actor.scale
    hips = place[:, at["Hips"]] * scale
    floor = actor.floor * scale - ANKLE
    wide = min(15, n - 1 + n % 2 - 1) | 1
    ground = savgol_filter(hips[:, [0, 2]], wide, 3, axis=0)
    # Where the body points: hips and shoulders together, without the swing of each step.
    right = unit((place[:, at["RightUpLeg"]] - place[:, at["LeftUpLeg"]]) * [1, 0, 1]) + unit((place[:, at["RightArm"]] - place[:, at["LeftArm"]]) * [1, 0, 1])
    yaw = np.unwrap(np.arctan2(-right[:, 2], right[:, 0]))
    yaw = savgol_filter(yaw, min(21, wide + 6 if n > 24 else wide) | 1, 2)
    root = turn("Y", np.degrees(yaw))
    local = np.empty((n, 13, 3, 3))
    for k in range(13):
        local[:, k] = (np.swapaxes(root, 1, 2) if PARENT[k] < 0 else np.swapaxes(turns[:, PARENT[k]], 1, 2)) @ turns[:, k]
    local = clean(local)
    # Hips relative to the path, at the height that keeps the lower foot where it was.
    away = np.stack([hips[:, 0] - ground[:, 0], np.zeros(n), hips[:, 2] - ground[:, 1]], -1)
    seat = np.einsum("nji,nj->ni", root, away)
    low = np.minimum(place[:, at["LeftFoot"], 1], place[:, at["RightFoot"], 1]) * scale - floor
    feet = legs(local, np.zeros((n, 3)))
    # Feet that point down stand on their toes: measure from the ball as well.
    seat[:, 1] = low - np.minimum(feet[0][0][:, 1], feet[1][0][:, 1])
    toes = np.minimum(feet[0][1][:, 1], feet[1][1][:, 1]) + seat[:, 1]
    seat[:, 1] += np.maximum(0, .029 - toes)
    seat = savgol_filter(seat, 5, 2, axis=0)
    return dict(local=local, hips=seat, path=np.stack([ground[:, 0], ground[:, 1], yaw], -1), loop=False)


def loop(rows, span, speed, way=(0, -1)):
    """A gait that repeats. Its frames are spread over the time a cycle takes."""
    rows = np.array(rows)
    count = max(8, round(span / speed * FPS))
    at = np.arange(count) * len(rows) / count
    a, f = at.astype(int) % len(rows), (at - at.astype(int))[:, None]
    b = (a + 1) % len(rows)
    q = [Rotation.from_quat(rows[:, 3 + k * 4:7 + k * 4]).as_quat() for k in range(13)]
    local = np.empty((count, 13, 3, 3))
    for k in range(13):
        x, y = q[k][a], q[k][b]
        y = np.where((x * y).sum(-1, keepdims=True) < 0, -y, y)
        local[:, k] = Rotation.from_quat(x * (1 - f) + y * f).as_matrix()
    hips = rows[a, :3] * (1 - f) + rows[b, :3] * f
    d = np.array(way, float) / np.linalg.norm(way)
    path = np.stack([d[0] * speed * np.arange(count) / FPS, d[1] * speed * np.arange(count) / FPS, np.zeros(count)], -1)
    return dict(local=local, hips=hips * [0, 1, 0] + hips * [1, 0, 1] * .5, path=path, loop=True, speed=speed, way=d)


# ---- what is searched ----

def world_feet(c):
    """Balls of the feet along the path, over the seam of a loop as well."""
    n = len(c["hips"])
    root = turn("Y", np.degrees(c["path"][:, 2]))
    base = np.stack([c["path"][:, 0], np.zeros(n), c["path"][:, 1]], -1)
    out = []
    for ankle, ball in legs(c["local"], c["hips"]): out.append((base + np.einsum("nij,nj->ni", root, ankle), base + np.einsum("nij,nj->ni", root, ball)))
    return root, base, out


def rate(p, c):
    """Metres per second along time, round the seam of a loop."""
    v = np.gradient(p, axis=0) * FPS
    if c["loop"]:
        gap = np.array([c["way"][0], 0, c["way"][1]]) * c["speed"] * len(p) / FPS
        v[0] = (p[1] - (p[-1] - gap)) * FPS / 2
        v[-1] = ((p[0] + gap) - p[-2]) * FPS / 2
    return v


def contacts(c, feet):
    out = []
    for ankle, ball in feet:
        speed = np.linalg.norm(rate(ball, c) * [1, 1, 1], axis=-1)
        pace = max(1.0, np.linalg.norm(np.gradient(c["path"][:, :2], axis=0), axis=-1).max() * FPS)
        on = (speed < .16 * pace + .45) & (ball[:, 1] < .075)
        if c["loop"]:
            # These gaits were made for a treadmill: the lowest part of the way back counts.
            back = -(rate(ball, c) - np.array([c["way"][0], 0, c["way"][1]]) * c["speed"]) @ np.array([c["way"][0], 0, c["way"][1]])
            on = (ball[:, 1] < ball[:, 1].min() + .026) & (back > 0)
        # Single frames in or out of a step are noise.
        n = len(on)
        for k in range(1, n - 1):
            if on[k - 1] == on[k + 1]: on[k] = on[k - 1]
        out.append(on)
    return np.stack(out, -1)


def path_ahead(c, k, bend=0.0, fast=1.0):
    """Places and directions of the body in 0.2, 0.4 and 0.6 seconds, seen from now, when
    the recording plays `fast` times its speed."""
    out = []
    for step in AHEAD:
        step = round(step * fast)
        if c["loop"]:
            t = step / FPS
            # A loop can also be run along a curve.
            a = bend * t
            v = c["speed"] * c["way"]
            if abs(bend) > 1e-6: x = np.array([[np.sin(a), np.cos(a) - 1], [1 - np.cos(a), np.sin(a)]]) @ v / bend
            else: x = v * t
            out += [x[0], x[1], -np.sin(a), -np.cos(a)]
            continue
        m = min(k + step, len(c["path"]) - 1)
        d = c["path"][m, :2] - c["path"][k, :2]
        if k + step > m and m > 0: d = d + (c["path"][m, :2] - c["path"][m - 1, :2]) * (k + step - m)
        y = c["path"][k, 2]
        a = c["path"][m, 2] - y
        out += [np.cos(y) * d[0] - np.sin(y) * d[1], np.sin(y) * d[0] + np.cos(y) * d[1], -np.sin(a), -np.cos(a)]
    return out


def features(c):
    """27 numbers for every frame: path (12), feet (6), speed of the feet (6) and of the hips (3)."""
    root, base, feet = world_feet(c)
    back = np.swapaxes(root, 1, 2)
    hips = base + np.einsum("nij,nj->ni", root, c["hips"])
    parts = []
    for _, ball in feet: parts.append(np.einsum("nij,nj->ni", back, ball - base))
    for _, ball in feet: parts.append(np.einsum("nij,nj->ni", back, rate(ball, c)))
    parts.append(np.einsum("nij,nj->ni", back, rate(hips, c)))
    body = np.concatenate(parts, -1)
    last = len(body) if c["loop"] else max(1, len(body) - 7)
    rows = []
    pace = np.linalg.norm(np.gradient(c["path"][:, :2], axis=0), axis=-1) * FPS if not c["loop"] else np.full(len(body), c["speed"])
    for bend in c.get("bends", [0.0]):
        for fast in (.8, 1.0, 1.2, 1.4):
            for k in range(last):
                ahead = path_ahead(c, k, bend, fast)
                if fast != 1.0:
                    # Runs may be played slower or faster, walks and turns on the spot may not.
                    p = np.hypot(ahead[0], ahead[1]) / .2 / fast
                    front = ahead[1] < 0 or fast == 1.2
                    if c["loop"] and c["name"] in ("walk", "sprint") and fast != 1.2 or p > 8: continue
                    if fast < 1 and not 2.2 < p < 4.2 or fast > 1 and p < (2.6 if fast < 1.3 else 3.4) or not front: continue
                v = body[k].copy()
                v[6:] *= fast
                rows.append((k, bend, fast, np.concatenate([ahead, v])))
    return rows, contacts(c, feet), pace


# Which part of a recording is worth having: name, first and last second (None: whole).
RUNS = {
    "Female1": ["C02_RunToStand", "C03_Run", "C04_RunToWalk1", "C05_WalkToRun", "C07_RunBackwards", "C08_RunBackwardsToStand", "C09_RunBackwardsTurnRunForward", "C10_RunBackwardsStopRunForward",
                "C11_RunTurnLeft90", "C12_RunTurnLeft45", "C13_RunTurnLeft135", "C14_RunTurnRight90", "C15_RunTurnRight45", "C16_RunTurnRight135", "C17_RunTurnAround", "C18_RunChangeDirection", "C24_SideStepLeft", "C25_SideStepRight"],
    "Male1": ["C01_StandToRun", "C02_RunToStand", "C03_Run", "C04_RunToWalk", "C05_WalkToRun", "C06_StandToRunBack", "C07_RunBack", "C08_RunBackToStand", "C09_RunBackTurnRunForward", "C10_RunBackStopRunForward",
              "C11_RunTurnLeft90", "C12_RunTurnLeft45", "C13_RunTurnLeft135", "C14_RunTurnRight90", "C15_RunTurnRight45", "C16_RunTurnRight135", "C17_RunTurnAround", "C18_RunTurnChangeDirection", "C24_QuickSideStepLeft", "C25_QuickSideStepRight", "C27_CrouchToRun",
              "B1_StandToWalk", "B2_WalkToStand", "B22_SideStepLeft", "B23_SideStepRight"],
    "Male2": ["C1_StandToRun", "C2_RunToStand", "C3_Run", "C4_RunToWalk", "C5_WalkToRun", "C6_StandToRunBackwards", "C7_RunBackwards", "C8_RunBackwardsToStand", "C9_RunBackwardsTurnRunForward", "C10_RunBackwardsStopRunForward",
              "C11_RunTurnLeft90", "C12_RunTurnLeft45", "C13_RunTurnLeft135", "C14_RunTurnRight90", "C15_RunTurnRight45", "C16_RunTurnRight135", "C16_RunTurnAround", "C17_RunChangeDirection", "C24_QuickSidestepLeft", "C25_QuickSidestepRight", "C27_CrouchToRun",
              "B1_StandToWalk", "B2_WalkToStand", "B3_Walk", "B5_WalkBackwards", "B8_WalkBackwardsStopForward", "B9_WalkTurnLeft90", "B11_WalkTurnLeft135", "B15_WalkTurnAround", "B22_SideStepLeft", "B23_SideStepRight"]}
STAND = {"Female1": "A01_Stand", "Male1": "A1_Stand", "Male2": "A1_Stand"}
# Loops of motion.json: which way they go and how fast.
LOOPS = {"walk": ((0, -1), 1.25), "jog": ((0, -1), 2.9), "run": ((0, -1), 4.6), "sprint": ((0, -1), 7.6), "slant": ((1, -1), None), "side": ((1, 0), None), "backslant": ((1, 1), None), "back": ((0, 1), None)}


def trimmed(c, name):
    """Leaves out long waits, and crouching before a sprint."""
    speed = np.linalg.norm(np.gradient(c["path"][:, :2], axis=0), axis=-1) * FPS
    turning = np.abs(np.gradient(c["path"][:, 2])) * FPS
    busy = np.where((speed > .25) | (turning > .5))[0]
    if len(busy) == 0: return c
    a, b = max(0, busy[0] - 9), min(len(speed), busy[-1] + 14)
    if "Crouch" in name: a = max(a, int(np.argmax(c["hips"][:, 1] > .80)))
    if "Sway" in name: a, b = 0, min(len(speed), 90)
    return dict(c, local=c["local"][a:b], hips=c["hips"][a:b], path=c["path"][a:b])


def collect(folder, table):
    out = []
    for who, (actor_name, names) in enumerate(RUNS.items()):
        actor = Actor(Path(folder) / (actor_name + "_bvh") / ("%s_%s.bvh" % (actor_name, STAND[actor_name])))
        for name in names:
            c = trimmed(clip(actor, Path(folder) / (actor_name + "_bvh") / ("%s_%s.bvh" % (actor_name, name))), name)
            out.append(dict(c, name=actor_name + " " + name, who=who))
    data = json.loads(Path(table).read_text())
    for name, (way, speed) in LOOPS.items():
        span = data[name]["span"]
        c = dict(loop(data[name]["rows"], span, speed or max(1.6, span / 32 * FPS * 1.05), way), name=name)
        c["bends"] = [0, .5, -.5, 1.1, -1.1, 2.0, -2.0] if name in ("jog", "run", "sprint") else [0, .8, -.8]
        out.append(dict(c, who=3))
    return out


# ---- the table ----

MIRROR = np.array([-1, 1, -1, 1] * 3 + [1] * 15, float)
SWAP = np.array(list(range(12)) + [15, 16, 17, 12, 13, 14, 21, 22, 23, 18, 19, 20, 24, 25, 26])
MIRROR[[12, 15, 18, 21, 24]] = -1	# sideways places and speeds of feet and hips
# How much each part counts: places ahead, directions ahead, feet, their speed, speed of the hips.
WEIGHT = {"to": 1.35, "front": 1.15, "feet": .85, "steps": .85, "hips": 1.0}
PART = np.array((["to", "to", "front", "front"] * 3) + ["feet"] * 6 + ["steps"] * 6 + ["hips"] * 3)
KEPT = 12
GROUPS = 200
MOST = 130


def main(folder, table, target):
    from scipy.cluster.vq import kmeans2
    clips = collect(folder, table)
    rows, frames = [], 0
    for c in clips:
        found, on, pace = features(c)
        c["on"], c["pace"], c["start"] = on, pace, frames
        for k, bend, fast, f in found: rows.append((frames + k, c["who"], bend, fast, f))
        frames += len(c["hips"])
        print("%-42s %4d frames, speed %.1f to %.1f, feet down %.0f%% %.0f%%, hips %.2f to %.2f" % (c["name"], len(c["hips"]), pace.min(), pace.max(), on[:, 0].mean() * 100, on[:, 1].mean() * 100, c["hips"][:, 1].min(), c["hips"][:, 1].max()))
    x = np.array([r[4] for r in rows])
    x = np.concatenate([x, (x * MIRROR)[:, SWAP]])
    many = len(rows)
    middle = x.mean(0)
    size = np.empty(27)
    for part in WEIGHT: size[PART == part] = np.sqrt(x[:, PART == part].var(0).mean()) / WEIGHT[part]
    y = (x - middle) / size
    values, axes = np.linalg.eigh(np.cov(y.T))
    axes = axes[:, ::-1][:, :KEPT].T	# rows
    print("%d clips, %d frames, %d entries and their mirror images, %.1f%% of the difference in %d numbers" % (len(clips), frames, many, values[::-1][:KEPT].sum() / values.sum() * 100, KEPT))
    full = y @ axes.T
    pose = y[:, 12:] @ axes[:, 12:].T	# what feet and hips add; the path is put in by the game
    # Path to table: the game multiplies the twelve numbers ahead with this.
    lead = axes[:, :12] / size[:12]
    base = -(middle[:12] / size[:12]) @ axes[:, :12].T
    rng = np.random.default_rng(3)
    centre, group = kmeans2(full, GROUPS, iter=40, minit="++", seed=rng)
    # Searching a crowded group takes long, so those are divided again.
    while np.bincount(group, minlength=len(centre)).max() > MOST:
        big = int(np.bincount(group, minlength=len(centre)).argmax())
        inside = np.where(group == big)[0]
        parts = int(np.ceil(len(inside) / MOST * 1.4))
        near, sub = kmeans2(full[inside], parts, iter=30, minit="++", seed=rng)
        group[inside] = np.where(sub == 0, big, len(centre) + sub - 1)
        centre = np.concatenate([centre, near[1:]])
        centre[big] = near[0]
    used = np.unique(group)
    centre, group = np.array([full[group == g].mean(0) for g in used]), np.searchsorted(used, group)
    order = np.lexsort((np.arange(len(full)), group))
    place = np.empty(len(order), int)
    place[order] = np.arange(len(order))
    count = np.bincount(group, minlength=len(centre))
    # The entry that follows when a recording simply goes on.
    key = {}
    for i, r in enumerate(rows): key[(r[0], r[2], r[3])] = i
    follow = np.full(2 * many, -1)
    for i, r in enumerate(rows):
        c = next(c for c in reversed(clips) if c["start"] <= r[0])
        k = r[0] + 1
        if k == c["start"] + len(c["hips"]): k = c["start"] if c["loop"] else -1
        j = key.get((k, r[2], r[3]), -1)
        if j >= 0: follow[i], follow[i + many] = j, j + many
    # Everything in the order of the groups.
    frame = np.array([r[0] for r in rows] * 2)[order]
    who = np.array([r[1] for r in rows] * 2)[order]
    bend = np.array([r[2] for r in rows] + [-r[2] for r in rows])[order]
    fast = np.array([r[3] for r in rows] * 2)[order]
    flip = (order >= many).astype(int)
    follow = np.where(follow[order] >= 0, place[follow[order]], -1)
    reach = max(np.abs(full).max(), np.abs(pose).max())	# one measure for all, so that distances stay distances
    level = lambda v: np.round((v / reach * .5 + .5) * 255).astype("u1").tobytes()
    out = struct.pack("<4If", frames, len(order), len(centre), len(clips), reach)
    out += lead.astype("<f4").tobytes() + base.astype("<f4").tobytes()
    out += centre.astype("<f4").tobytes() + count.astype("<u2").tobytes()
    out += np.array([(c["start"], len(c["hips"]), int(c["loop"]), c["who"]) for c in clips], "<u2").tobytes()
    local, hips, on = np.concatenate([c["local"] for c in clips]), np.concatenate([c["hips"] for c in clips]), np.concatenate([c["on"] for c in clips])
    pace = np.concatenate([c["pace"] for c in clips])
    quat = np.stack([Rotation.from_matrix(local[:, k]).as_quat() for k in range(13)], 1)
    for k in range(1, frames):
        # Neighbours share a sign, so that the game can draw a straight line between them.
        away = (quat[k] * quat[k - 1]).sum(-1) < 0
        quat[k][away] *= -1
    out += quat.astype("<f2").tobytes()
    out += np.concatenate([hips, pace[:, None]], -1).astype("<f2").tobytes()
    out += (on[:, 0] + 2 * on[:, 1]).astype("u1").tobytes()
    out += frame.astype("<i4").tobytes() + follow.astype("<i4").tobytes()
    out += (flip + 2 * who + 8 * np.round(fast / .2).astype(int)).astype("u1").tobytes()
    out += level(full[order]) + level(pose[order])
    packed = zlib.compress(out, 9)
    Path(target).write_bytes(struct.pack("<I", len(out)) + packed)
    print("groups of", count.min(), "to", count.max(), "| bytes", len(out), len(packed))
    np.savez("/tmp/stride_check.npz" if len(sys.argv) < 5 else sys.argv[4], full=full[order], pose=pose[order], frame=frame, follow=follow, flip=flip, fast=fast, bend=bend, who=who, x=x[order], centre=centre, count=count, start=np.array([c["start"] for c in clips]), names=np.array([c["name"] for c in clips]))


if __name__ == "__main__":
    main(*sys.argv[1:4])
