#!/usr/bin/env python3
"""Turns motion clips into joint tables for world/athlete.gd.

    python tools/bake_motion.py MIXAMO_DIR UAL_GLTF OUT_JSON

MIXAMO_DIR holds the FBX files "With Skin", UAL_GLTF is the glTF of Quaternius'
Universal Animation Library (CC0). Needs bpy 5. tools/build_motion.gd then writes
art/athlete/motion.res.

Every frame is the hip offset (3 numbers) and thirteen quaternions (x, y, z, w) in
the order the joints are made in athlete.gd, each relative to its parent joint, for
a figure facing -Z whose limbs hang down when all rotations are zero. Lengths are
scaled to our figure and the hips are set so that the lower foot has the height it
has in the source.
"""
import json, sys
from pathlib import Path
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

HIP, THIGH, SHIN, ANKLE, SPREAD = .978, .4406, .4685, .081, .1137
FPS = 30
# Blender figures face -Y with their left at +X. Ours face -Z with their right at +X.
TURN = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
MIX = {"hips": "Hips", "chest": "Spine2", "head": "Head", "arm": "%sArm", "fore": "%sForeArm", "thigh": "%sUpLeg", "shin": "%sLeg", "foot": "%sFoot", "side": ("Left", "Right")}
UAL = {"hips": "DEF-hips", "chest": "DEF-spine.003", "head": "DEF-head", "arm": "DEF-upper_arm.%s", "fore": "DEF-forearm.%s", "thigh": "DEF-thigh.%s", "shin": "DEF-shin.%s", "foot": "DEF-foot.%s", "side": ("L", "R")}
ARMS = [Matrix.Rotation(-np.pi / 2, 3, "Z"), Matrix.Rotation(np.pi / 2, 3, "Z")]


def bones(rig, names):
    find = lambda n: next(b for b in rig.pose.bones if b.name == n or b.name.split(":")[-1] == n)
    out = {k: find(names[k]) for k in ("hips", "chest", "head")}
    for i, side in enumerate(names["side"]):
        for k in ("arm", "fore", "thigh", "shin", "foot"): out[k + str(i)] = find(names[k] % side)
    return out


def pose(rig, b):
    out = {}
    for k, bone in b.items():
        m = rig.matrix_world @ bone.matrix
        out[k] = (TURN @ m.to_3x3().normalized(), TURN @ m.translation)
    return out


def bake(rig, names, start, end, rate, rest=None):
    """All frames from start to end (scene frames at `rate`) as rows of 55 numbers."""
    scene, b = bpy.context.scene, bones(rig, names)
    if rest is None:
        rest = {k: (TURN @ (rig.matrix_world @ bone.bone.matrix_local).to_3x3().normalized(), TURN @ (rig.matrix_world @ bone.bone.matrix_local).translation) for k, bone in b.items()}
    ground = min(rest["foot0"][1].y, rest["foot1"][1].y)
    scale = (HIP - ANKLE) / (rest["hips"][1].y - ground)
    rows, first = [], None
    count = max(1, round((end - start) / rate * FPS))
    for n in range(count + 1):
        at = start + (end - start) * n / count
        scene.frame_set(int(at), subframe=at - int(at))
        now = pose(rig, b)
        world = {k: now[k][0] @ rest[k][0].transposed() for k in now}
        for i in range(2):
            for k in ("arm", "fore"): world[k + str(i)] = world[k + str(i)] @ ARMS[i]
        parent = {"chest": "hips", "head": "chest"}
        for i in "01": parent |= {"thigh" + i: "hips", "shin" + i: "thigh" + i, "foot" + i: "shin" + i, "arm" + i: "chest", "fore" + i: "arm" + i}
        local = {k: (world[parent[k]].transposed() @ world[k] if k in parent else world[k]) for k in world}
        # Height of the lower ankle below the hips on our own legs.
        low = min((world["hips"] @ Vector((SPREAD * s, 0, 0)) + world["thigh%d" % i] @ Vector((0, -THIGH, 0)) + world["shin%d" % i] @ Vector((0, -SHIN, 0))).y for i, s in enumerate((-1, 1)))
        lift = min(now["foot0"][1].y, now["foot1"][1].y) - ground
        stand = ANKLE + lift * scale - low
        hip = now["hips"][1]
        plain = ANKLE + (hip.y - ground) * scale
        # Lying down the hips themselves are the measure.
        upright = min(1, max(0, (plain / HIP - .45) / .25)) * min(1, max(0, ((world["hips"] @ Vector((0, 1, 0))).y - .55) / .3))
        if first is None: first = hip.copy()
        row = [(hip.x - first.x) * scale, plain + (stand - plain) * upright, (hip.z - first.z) * scale]
        for k in ("hips", "chest", "head", "thigh0", "shin0", "foot0", "arm0", "fore0", "thigh1", "shin1", "foot1", "arm1", "fore1"):
            q = local[k].to_quaternion().normalized()
            if rows:
                last = rows[-1][len(row):len(row) + 4]
                if q.x * last[0] + q.y * last[1] + q.z * last[2] + q.w * last[3] < 0: q.negate()
            elif q.w < 0: q.negate()
            row += [q.x, q.y, q.z, q.w]
        rows.append(row)
    return rows


# Name in the game: source clip, first and last frame. Actions start a frame before
# the ball is met, because the match releases it at that moment.
ACTIONS = {"instep": ("Soccer Penalty Kick", 23, 45), "cross": ("Soccer Pass", 13, 38), "finesse": ("Soccer Pass", 13, 34), "inside": ("Kick Soccerball", 4, 17),
    "receive": ("Receive Soccerball", 25, 47), "control": ("Kneeing Soccerball", 10, 26), "header": ("Header", 13, 36), "slide": ("Soccer Tackle", 18, 82), "fall": ("Soccer Tackle (1)", 7, 66),
    "dive": ("Goalkeeper Diving Save", 20, 102), "catch": ("Goalkeeper Catch", 6, 36), "claim": ("Goalkeeper Catch (1)", 17, 50), "hurl": ("Goalkeeper Overhand Throw", 43, 80),
    "direct": ("Goalkeeper Directing", 0, 230), "place": ("Goalkeeper Placing Ball", 0, 62), "spin": ("Soccer Spin", 0, 38)}
KICKS = ("instep", "cross", "finesse", "inside", "receive", "control")
STILL = {"idle": "ual Idle_Loop", "guard": "Goalkeeper Idle"}
# Gaits from slow to fast. They are cut so that every one starts with the left foot
# on the ground right below the hips.
GAITS = {"walk": "ual Walk_Loop", "jog": "Jog Forward", "run": "ual Jog_Fwd_Loop", "sprint": "ual Sprint_Loop", "slant": "Jog Forward Diagonal"}
STEPS = 32


def ankles(row):
    """Position of both ankles relative to the hips."""
    q = [Quaternion((row[6 + i * 4], row[3 + i * 4], row[4 + i * 4], row[5 + i * 4])) for i in range(13)]
    out = []
    for i, s in enumerate((-1, 1)):
        k = 3 + i * 5
        thigh = q[0] @ q[k]
        out.append(q[0] @ Vector((SPREAD * s, 0, 0)) + thigh @ Vector((0, -THIGH, 0)) + (thigh @ q[k + 1]) @ Vector((0, -SHIN, 0)))
    return out


def between(rows, at):
    """The pose between two frames of a loop whose last frame repeats the first."""
    n = len(rows) - 1
    a, f = int(at) % n, at - int(at)
    x, y = rows[a], rows[a + 1]
    out = [u + (v - u) * f for u, v in zip(x[:3], y[:3])]
    for k in range(3, 55, 4):
        p, q = np.array(x[k:k + 4]), np.array(y[k:k + 4])
        m = p * (1 - f) + q * (f if p @ q >= 0 else -f)
        out += list(m / np.linalg.norm(m))
    return out


def gait(rows):
    n = len(rows) - 1
    feet = [ankles(r) for r in rows]
    # Travel comes from the planted foot, which moves back under the body at ground speed.
    height = [[rows[k][1] + feet[k][i].y for k in range(n)] for i in range(2)]
    speed = []
    for i in range(2):
        low = min(height[i])
        for k in range(n):
            step = feet[(k + 1) % n][i] - feet[k][i] if k + 1 < n else feet[k + 1][i] - feet[k][i]
            if height[i][k] < low + .03 and step.z > 0: speed.append(Vector((step.x, 0, step.z)).length)
    span = float(np.median(speed)) * n
    start = min((k for k in range(n) if height[0][k] < min(height[0]) + .04 and feet[(k + 1) % n][0].z >= feet[k][0].z), key=lambda k: abs(feet[k][0].z))
    f = 0.0
    here, there = feet[start][0].z, feet[start + 1][0].z
    if here < 0 < there: f = -here / (there - here)
    out = [between(rows, start + f + n * k / STEPS) for k in range(STEPS)]
    mean = [np.mean([r[0] for r in out]), np.mean([r[2] for r in out])]
    for k, r in enumerate(out): r[0], r[2] = (0.0, 0.0) if abs(rows[-1][2] - rows[0][2]) > .5 else (r[0] - mean[0], r[2] - mean[1])
    return out, span, n / FPS


def smooth(rows):
    """Neighbouring quaternions share a sign, so blending never goes the long way."""
    for a, b in zip(rows, rows[1:]):
        for k in range(3, 55, 4):
            if sum(a[k + j] * b[k + j] for j in range(4)) < 0:
                for j in range(4): b[k + j] = -b[k + j]
    return rows


def main(folder, library, target):
    raw = {}
    for path in sorted(Path(folder).glob("*.fbx")):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=str(path))
        rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
        a, b = rig.animation_data.action.frame_range
        raw[path.stem] = bake(rig, MIX, a, b, bpy.context.scene.render.fps)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(library))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    for track in rig.animation_data.nla_tracks: track.mute = True
    def play(name):
        action = next(a for a in bpy.data.actions if a.name.startswith(name))
        rig.animation_data.action = action
        if action.slots: rig.animation_data.action_slot = action.slots[0]
        return action.frame_range
    play("A_TPose")
    bpy.context.scene.frame_set(1)
    rest = pose(rig, bones(rig, UAL))
    for name in ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop"]:
        a, b = play(name)
        raw["ual " + name] = bake(rig, UAL, a, b, bpy.context.scene.render.fps, rest)
    out = {}
    for name, (source, a, b) in ACTIONS.items():
        rows = [list(r) for r in raw[source][a:b + 1]]
        x, z = rows[0][0], rows[0][2]
        for r in rows: r[0], r[2] = r[0] - x, r[2] - z
        out[name] = {"rows": smooth(rows), "leg": 0}
        if name in KICKS:
            near = ankles(rows[min(3, len(rows) - 1)])
            out[name]["leg"] = int(near[1].z < near[0].z)
    for name, source in STILL.items(): out[name] = {"rows": smooth([list(r) for r in raw[source][:-1]]), "leg": 0}
    for name, source in GAITS.items():
        rows, span, seconds = gait(raw[source])
        out[name] = {"rows": smooth(rows), "leg": 0, "span": span}
        print("GAIT %s %.2f m a cycle, %.1f m/s" % (name, span, span / seconds))
    Path(target).write_text(json.dumps({k: dict(v, rows=[[round(x, 4) for x in r] for r in v["rows"]]) for k, v in out.items()}))
    print("BAKED", {k: (len(v["rows"]), v["leg"]) for k, v in out.items()})


if __name__ == "__main__":
    main(*sys.argv[1:4])
