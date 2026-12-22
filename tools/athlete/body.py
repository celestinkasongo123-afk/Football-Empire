"""Canonical footballer: athletic body, simplified rig and skin weights.

Everything here is returned in game space: metres, +Y up, facing -Z, the
player's left at -X, feet on y = 0 and exactly HEIGHT tall.
"""
import re
import numpy as np
from human import macro

HEIGHT = 1.82
ANCESTRY = {"caucasian": 1, "african": 1, "asian": .5}
BUILD = dict(muscle=.86, weight=.42, height=.5, ideal=.8)

SIDES = ("Left", "Right")
BONES = ["Hips", "Spine", "Chest", "Neck", "Head"]
for _s in SIDES:
    BONES += [_s + n for n in ("Shoulder", "UpperArm", "LowerArm", "Hand", "Fingers", "Tips", "Thumb")]
for _s in SIDES:
    BONES += [_s + n for n in ("UpperLeg", "LowerLeg", "Foot", "Toes")]

RULES = [(r"root|pelvis|spine05", "Hips"), (r"spine0[43]", "Spine"), (r"spine0[21]|breast", "Chest"),
    (r"neck0[12]", "Neck"), (r"clavicle|shoulder01", "*Shoulder"), (r"upperarm", "*UpperArm"),
    (r"lowerarm", "*LowerArm"), (r"wrist|metacarpal", "*Hand"), (r"finger1", "*Thumb"),
    (r"finger\d-1", "*Fingers"), (r"finger\d-[23]", "*Tips"), (r"upperleg", "*UpperLeg"),
    (r"lowerleg", "*LowerLeg"), (r"foot", "*Foot"), (r"toe", "*Toes")]


def to_game(v):
    return np.stack([-v[..., 0], v[..., 1], -v[..., 2]], -1)


def frame(y, x):
    """Right-handed basis with the given +Y and approximate +X axes."""
    y = y / np.linalg.norm(y)
    x = x - y * np.dot(x, y)
    x = x / np.linalg.norm(x)
    return np.stack([x, y, np.cross(x, y)], 1)


class Body:
    def __init__(self, human):
        self.human = human
        raw = human.morph(macro(ANCESTRY, **BUILD))
        count = 13380
        self.count = count
        self.floor = raw[:count, 1].min()
        self.scale = HEIGHT / np.ptp(raw[:count, 1])
        self.verts = self.place(raw)
        self.faces = [human.faces[f] for f in human.groups["body"]]
        self.face_uvs = [human.face_uvs[f] for f in human.groups["body"]]
        self._joints()
        self._weights()

    def place(self, raw):
        return to_game((raw - [0, self.floor, 0]) * self.scale)

    def _joints(self):
        h, v = self.human, self.verts
        j = lambda name: h.joint(v, name)
        hips = (j("upperleg01.L____head") + j("upperleg01.R____head")) * .5
        at = {"Hips": hips, "Spine": hips + [0, .09, 0], "Chest": hips + [0, .09, 0],
            "Neck": j("neck01____head") * [0, 1, 1], "Head": j("head____head") * [0, 1, 1]}
        rot = {b: np.eye(3) for b in ("Hips", "Spine", "Chest", "Neck", "Head")}
        for side, tag, sign in (("Left", ".L", -1), ("Right", ".R", 1)):
            s, e, w = (j(n + tag + "____head") for n in ("upperarm01", "lowerarm01", "wrist"))
            hinge = np.cross(e - s, w - e)
            if hinge[0] < 0:
                hinge = -hinge
            up = frame(s - e, hinge)
            low = frame(e - w, hinge)
            at[side + "Shoulder"], rot[side + "Shoulder"] = j("clavicle" + tag + "____head"), np.eye(3)
            at[side + "UpperArm"], rot[side + "UpperArm"] = s, up
            at[side + "LowerArm"], rot[side + "LowerArm"] = e, low
            knuckle = np.mean([j(f"finger{f}-1{tag}____head") for f in (2, 3, 4, 5)], 0)
            middle = np.mean([j(f"finger{f}-2{tag}____head") for f in (2, 3, 4, 5)], 0)
            across = j("finger2-1" + tag + "____head") - j("finger5-1" + tag + "____head")
            # Finger flexion rotates about the knuckle line, thumb side leading.
            hand = frame(w - knuckle, across * -sign)
            at[side + "Hand"], rot[side + "Hand"] = w, low
            at[side + "Fingers"], rot[side + "Fingers"] = knuckle, hand
            at[side + "Tips"], rot[side + "Tips"] = middle, frame(knuckle - middle, across * -sign)
            thumb, tip = h.bone(v, "finger1-2" + tag)
            at[side + "Thumb"], rot[side + "Thumb"] = thumb, frame(thumb - tip, across * -sign)
            hip, knee, ankle = (j(n + tag + "____head") for n in ("upperleg01", "lowerleg01", "foot"))
            x = np.array([1., 0, 0])
            at[side + "UpperLeg"], rot[side + "UpperLeg"] = hip, frame(hip - knee, x)
            at[side + "LowerLeg"], rot[side + "LowerLeg"] = knee, frame(knee - ankle, x)
            at[side + "Foot"], rot[side + "Foot"] = ankle, np.eye(3)
            toe = np.mean([j(f"toe{t}-1{tag}____head") for t in (1, 2, 3)], 0)
            at[side + "Toes"], rot[side + "Toes"] = toe, np.eye(3)
        self.at, self.rot = at, rot

    def _weights(self):
        out = np.zeros((len(self.verts), len(BONES)))
        for bone, pairs in self.human.weights.items():
            name = "Head"
            for pattern, target in RULES:
                if re.match(pattern, bone):
                    name = target.replace("*", "Left" if bone.endswith(".L") else "Right")
                    break
            column = BONES.index(name)
            for vertex, amount in pairs:
                out[vertex, column] += amount
        total = out.sum(1, keepdims=True)
        self.weights = np.divide(out, total, out=np.zeros_like(out), where=total > 0)

    def pose(self, points, weights, rotations, shift=None):
        """Linear blend skinning with extra world rotations keyed by bone,
        applied about each joint and inherited along the chain."""
        mats = {}
        for i, bone in enumerate(BONES):
            parent = self.parent(bone)
            base = mats[parent] if parent else np.eye(4)
            m = np.eye(4)
            if bone in rotations:
                r = rotations[bone]
                m[:3, :3] = r
                m[:3, 3] = self.at[bone] - r @ self.at[bone]
            mats[bone] = base @ m
        stack = np.stack([mats[b] for b in BONES])
        blend = np.tensordot(weights, stack, 1)
        return np.einsum("nij,nj->ni", blend[:, :3, :3], points) + blend[:, :3, 3]

    @staticmethod
    def parent(bone):
        chain = {"Hips": None, "Spine": "Hips", "Chest": "Spine", "Neck": "Chest", "Head": "Neck"}
        if bone in chain:
            return chain[bone]
        side = "Left" if bone.startswith("Left") else "Right"
        return {"Shoulder": "Chest", "UpperArm": side + "Shoulder", "LowerArm": side + "UpperArm",
            "Hand": side + "LowerArm", "Fingers": side + "Hand", "Tips": side + "Fingers", "Thumb": side + "Hand",
            "UpperLeg": "Hips", "LowerLeg": side + "UpperLeg", "Foot": side + "LowerLeg",
            "Toes": side + "Foot"}[bone[len(side):]]
