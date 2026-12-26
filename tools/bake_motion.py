#!/usr/bin/env python3
"""Turns motion clips into joint tables for world/athlete.gd.

    python tools/bake_motion.py MIXAMO_DIR[,MIXAMO_DIR...] UAL_GLTF OUT_JSON ACCAD_DIR

Each MIXAMO_DIR holds FBX files "With Skin", UAL_GLTF is the glTF of Quaternius'
Universal Animation Library (CC0), ACCAD_DIR the BVH packs of tools/bake_matching.py
(CC BY 3.0) for tackles, stumbles and jumps. Needs bpy 5. tools/build_motion.gd then
writes art/athlete/motion.res.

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


# Name in the game: source clip, first and last frame. Kicks begin with the swing of the
# leg; HITS in world/athlete.gd says when they meet the ball. Throws and saves start a
# frame before that, because the match lets go of the ball at once.
ACTIONS = {"instep": ("Soccer Penalty Kick", 15, 45), "approach": ("Soccer Penalty Kick", 0, 23), "strike": ("strike foward jog", 2, 36), "cross": ("Soccer Pass", 7, 38), "finesse": ("Soccer Pass", 7, 34), "inside": ("Kick Soccerball", 0, 17),
    "receive": ("Receive Soccerball", 25, 47), "control": ("Kneeing Soccerball", 10, 26), "cushion": ("stall soccerball (2)", 3, 15), "flick": ("kick up soccerball", 13, 33), "header": ("Header", 13, 36), "slide": ("soccer tackle (2)", 1, 53),
    "lunge": ("Male2_C20_RunToPickupBox", 24, 52), "reach": ("Male1_C21_RunToPickupBox", 8, 40), "poke": ("stall soccerball (2)", 2, 14),
    "hurdle": ("Male2_C19_RunToJumpToWalk", 10, 42), "hop": ("Female1_C19_RunToHopToWalk", 30, 51), "stumble": ("Male1_C21_RunToPickupBox", 13, 47), "stumble2": ("Male2_C20_RunToPickupBox", 26, 55), "hurt": ("fallen idle", 0, 39),
    "dive": ("Goalkeeper Diving Save", 20, 102), "stretch": ("goalkeeper diving save", 17, 92), "fly": ("goalkeeper diving save (2)", 15, 92), "block": ("goalkeeper body block (3)", 9, 98), "smother": ("goalkeeper body block (2)", 8, 70),
    "catch": ("Goalkeeper Catch", 6, 36), "claim": ("Goalkeeper Catch (1)", 17, 50), "leap": ("goalkeeper catch (3)", 36, 66), "scoop": ("goalkeeper scoop", 13, 58),
    "hurl": ("Goalkeeper Overhand Throw", 43, 80), "bowl": ("goalkeeper pass", 30, 74), "punt": ("goalkeeper drop kick", 65, 100),
    "direct": ("Goalkeeper Directing", 0, 230), "place": ("Goalkeeper Placing Ball", 0, 62), "beaten": ("goalkeeper miss", 38, 84), "spin": ("Soccer Spin", 0, 38),
    "throw": ("throw in", 41, 72), "volley": ("strike foward jog", 8, 37), "scissor": ("scissor kick", 18, 82), "tumble": ("soccer tackle (3)", 5, 69),
    "dance": ("Dancing", 0, 242), "hiphop": ("Hip_Hop_Dancing", 0, 412)}
# The foot that plays the ball: 0 left, 1 right.
LEGS = {"lunge": 0, "reach": 1, "poke": 1, "slide": 1, "instep": 1, "approach": 1, "strike": 1, "cross": 1, "finesse": 1, "inside": 0, "receive": 0, "control": 0, "cushion": 1, "flick": 0, "volley": 1, "scissor": 1, "punt": 1}
# Two clips played after each other, the second one turned to fit the first.
JOINED = {"fall": (("soccer trip", 3, 44), ("standing up", 3, 50), 7)}
STILL = {"idle": "ual Idle_Loop", "guard": "Goalkeeper Idle", "restless": "offensive idle"}
# Standing about while nothing happens: recordings of ACCAD, closed to a loop.
RELAXED = {"sway": ("Male1_A2_Sway", 0, 281), "lean": ("Female1_A02_Sway", 60, 330), "wait": ("Female1_D2_Wait", 1000, 1156)}
# Gaits are cut so that every one starts with the left foot on the ground right
# below the hips. Those that go sideways go to the right.
GAITS = {"walk": "ual Walk_Loop", "jog": "Jog Forward", "run": "ual Jog_Fwd_Loop", "sprint": "ual Sprint_Loop", "slant": "jog forward diagonal",
    "side": "jog strafe right", "backslant": "jog backward diagonal", "back": "jog backward", "shuffle": "goalkeeper sidestep (2)"}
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
    way = Vector((rows[-1][0] - rows[0][0], 0, rows[-1][2] - rows[0][2]))
    moves = way.length > .5
    way = way.normalized() if moves else Vector((0, 0, -1))
    # Travel comes from the planted foot, which moves back under the body at ground speed.
    height = [[rows[k][1] + feet[k][i].y for k in range(n)] for i in range(2)]
    along = [[-feet[k][i].dot(way) for k in range(n + 1)] for i in range(2)]
    speed = []
    for i in range(2):
        low = min(height[i])
        for k in range(n):
            step = along[i][k + 1] - along[i][k]
            if height[i][k] < low + .03 and step > 0: speed.append(step)
    span = float(np.median(speed)) * n
    if moves: span = Vector((rows[-1][0] - rows[0][0], 0, rows[-1][2] - rows[0][2])).length
    middle = (min(along[0]) + max(along[0])) / 2 if moves and abs(way.x) > .5 else 0.0
    start = min((k for k in range(n) if height[0][k] < min(height[0]) + .04 and along[0][k + 1] >= along[0][k]), key=lambda k: abs(along[0][k] - middle))
    out = [between(rows, start + n * k / STEPS) for k in range(STEPS)]
    mean = [np.mean([r[0] for r in out]), np.mean([r[2] for r in out])]
    for k, r in enumerate(out): r[0], r[2] = (0.0, 0.0) if moves else (r[0] - mean[0], r[2] - mean[1])
    return out, span, n / FPS


def yaw_of(row):
    q = Quaternion((row[6], row[3], row[4], row[5]))
    ahead = q @ Vector((0, 0, -1))
    if abs(ahead.y) > .8: ahead = q @ Vector((0, 1, 0)) * (1 if ahead.y < 0 else -1)
    return np.arctan2(-ahead.x, -ahead.z)


def turned(row, yaw):
    r = Quaternion((0, 1, 0), yaw)
    q = r @ Quaternion((row[6], row[3], row[4], row[5]))
    at = r @ Vector(row[:3])
    return [at.x, at.y, at.z, q.x, q.y, q.z, q.w] + list(row[7:])


def join(first, second, over):
    """Fades from the end of one clip into the start of the next."""
    yaw = yaw_of(first[-1]) - yaw_of(second[0])
    second = [turned(r, yaw) for r in second]
    out = [list(r) for r in first[:-over]]
    for k in range(over):
        f = (k + 1) / (over + 1)
        x, y = first[len(first) - over + k], second[k]
        row = [u + (v - u) * f for u, v in zip(x[:3], y[:3])]
        for j in range(3, 55, 4):
            p, q = np.array(x[j:j + 4]), np.array(y[j:j + 4])
            m = p * (1 - f) + q * (f if p @ q >= 0 else -f)
            row += list(m / np.linalg.norm(m))
        out.append(row)
    return out + [list(r) for r in second[over:]]


def closed(rows, over=24):
    """A loop. The end fades into the beginning, and the hips sway over feet that stay."""
    out = [list(r) for r in rows]
    for r in out:
        a, b = ankles(r)
        r[0], r[2] = -(a.x + b.x) / 2, -(a.z + b.z) / 2
    middle = [np.mean([r[k] for r in out]) for k in (0, 2)]
    for r in out: r[0], r[2] = r[0] - middle[0], r[2] - middle[1]
    end = [between([out[len(out) - over + k], out[k]], (k + 1) / (over + 1)) for k in range(over)]
    return out[over:-over] + end


def standing(rows):
    """Which foot carries weight in each frame: 1 left, 2 right."""
    balls = []
    for r in rows:
        q = [Quaternion((r[6 + i * 4], r[3 + i * 4], r[4 + i * 4], r[5 + i * 4])) for i in range(13)]
        for i, at in enumerate(ankles(r)):
            k = 3 + i * 5
            balls.append(Vector(r[:3]) + at + (q[0] @ q[k] @ q[k + 1] @ q[k + 2]) @ Vector((0, -.052, -.128)))
    out = []
    for n in range(len(rows)):
        bits = 0
        for i in range(2):
            a, b = balls[2 * max(0, n - 1) + i], balls[2 * min(len(rows) - 1, n + 1) + i]
            if balls[2 * n + i].y < .062 and abs(b.y - a.y) < .035: bits |= 1 << i
        out.append(bits)
    return out


def recorded(folder, name):
    """A recording of ACCAD in the format of the others."""
    import bake_matching as other
    from scipy.spatial.transform import Rotation
    who = name.split("_")[0]
    pack = Path(folder) / (who + "_bvh")
    c = other.clip(other.Actor(pack / ("%s_%s.bvh" % (who, other.STAND[who]))), pack / (name + ".bvh"))
    turns = [Rotation.from_matrix(c["local"][:, k]).as_quat() for k in range(13)]
    return [[float(x) for x in c["hips"][n]] + [float(x) for t in turns for x in t[n]] for n in range(len(c["hips"]))]


def smooth(rows):
    """Neighbouring quaternions share a sign, so blending never goes the long way."""
    for a, b in zip(rows, rows[1:]):
        for k in range(3, 55, 4):
            if sum(a[k + j] * b[k + j] for j in range(4)) < 0:
                for j in range(4): b[k + j] = -b[k + j]
    return rows


def main(folders, library, target, accad):
    raw = {}
    for path in sorted(p for folder in folders.split(",") for p in Path(folder).glob("*.fbx")):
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
    for source, _, _ in ACTIONS.values():
        if source not in raw: raw[source] = recorded(accad, source)
    out = {}
    for name, (source, a, b) in ACTIONS.items():
        rows = [list(r) for r in raw[source][a:b + 1]]
        x, z = rows[0][0], rows[0][2]
        for r in rows: r[0], r[2] = r[0] - x, r[2] - z
        out[name] = {"rows": smooth(rows), "leg": LEGS.get(name, 0)}
    for name, (one, two, over) in JOINED.items():
        rows = join(*[[list(r) for r in raw[k][a:b + 1]] for k, a, b in (one, two)], over)
        for r in rows: r[0] = r[2] = 0.0
        out[name] = {"rows": smooth(rows), "leg": 0}
    for name, source in STILL.items(): out[name] = {"rows": smooth([list(r) for r in raw[source][:-1]]), "leg": 0}
    for name, (source, a, b) in RELAXED.items(): out[name] = {"rows": smooth(closed(recorded(accad, source)[a:b + 1])), "leg": 0}
    for name, source in GAITS.items():
        rows, span, seconds = gait(raw[source])
        out[name] = {"rows": smooth(rows), "leg": 0, "span": span}
        print("GAIT %s %.2f m a cycle, %.1f m/s" % (name, span, span / seconds))
    for v in out.values(): v["stands"] = standing(v["rows"])
    Path(target).write_text(json.dumps({k: dict(v, rows=[[round(x, 4) for x in r] for r in v["rows"]]) for k, v in out.items()}))
    print("BAKED", {k: (len(v["rows"]), v["leg"]) for k, v in out.items()})


if __name__ == "__main__":
    main(*sys.argv[1:5])
