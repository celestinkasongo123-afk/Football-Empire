"""Twelve original faces built from anatomical morphs, plus expressions.

No face is modelled on a real person. Morph amounts below are arbitrary
combinations. Every head keeps the same cranium, so any hair fits any face.
"""
import numpy as np
from human import macro
from body import ANCESTRY, BUILD, HEIGHT, to_game


def both(name, amount):
    part, target = name.split("/")
    return {f"{part}/l-{target}": amount, f"{part}/r-{target}": amount}


def mix(races, *parts, **single):
    out = {"races": races}
    for p in parts:
        for k, v in p.items():
            out[k] = out.get(k, 0) + v
    return out


C, A, S = "caucasian", "african", "asian"
IDENTITIES = [
    mix({C: 1}, {"chin/chin-width-incr": .35, "chin/chin-prominent-incr": .3, "nose/nose-hump-incr": .15, "head/head-square": .25}, both("cheek/cheek-bones-incr", .3)),
    mix({C: .8, A: .2}, {"head/head-oval": .5, "nose/nose-scale-vert-incr": .2, "mouth/mouth-scale-horiz-incr": .25, "chin/chin-height-incr": .2}, both("eyes/eye-scale-incr", .15)),
    mix({A: 1}, {"head/head-rectangular": .3, "chin/chin-prominent-incr": .25, "nose/nose-scale-horiz-incr": .15, "mouth/mouth-lowerlip-volume-incr": .2}, both("cheek/cheek-bones-incr", .45)),
    mix({A: .8, C: .2}, {"head/head-oval": .4, "chin/chin-width-decr": .15, "nose/nose-flaring-incr": .2, "chin/chin-jaw-drop-incr": .15}, both("eyes/eye-scale-incr", .2)),
    mix({S: 1}, {"head/head-square": .2, "chin/chin-width-incr": .2, "nose/nose-point-up": .1}, both("cheek/cheek-bones-incr", .25)),
    mix({C: .55, A: .45}, {"head/head-diamond": .3, "chin/chin-prominent-incr": .3, "nose/nose-hump-incr": .2, "mouth/mouth-scale-horiz-incr": .15}, both("cheek/cheek-volume-decr", .4)),
    mix({C: 1}, {"head/head-triangular": .2, "nose/nose-scale-horiz-incr": .3, "nose/nose-curve-convex": .3, "chin/chin-height-incr": .25, "forehead/forehead-trans-forward": .2}, both("eyes/eye-bag-incr", .25)),
    mix({A: .65, S: .35}, {"head/head-round": .3, "nose/nose-scale-vert-decr": .2, "mouth/mouth-upperlip-volume-incr": .2, "chin/chin-width-incr": .25}, both("cheek/cheek-volume-incr", .2)),
    mix({C: .6, S: .4}, {"head/head-oval": .35, "nose/nose-scale-horiz-decr": .2, "chin/chin-prominent-incr": .15, "mouth/mouth-cupidsbow-incr": .3}, both("cheek/cheek-inner-decr", .3)),
    mix({A: 1}, {"head/head-invertedtriangular": .35, "nose/nose-hump-incr": .2, "nose/nose-scale-vert-incr": .2, "chin/chin-jaw-drop-incr": .25, "forehead/forehead-nubian-incr": .2}, both("cheek/cheek-volume-decr", .35)),
    mix({S: .7, C: .3}, {"head/head-rectangular": .3, "nose/nose-scale-vert-incr": .15, "chin/chin-height-incr": .2, "mouth/mouth-scale-horiz-incr": .2}, both("eyes/eye-height2-incr", .2)),
    mix({C: .5, A: .3, S: .2}, {"head/head-square": .3, "chin/chin-cleft-incr": .4, "chin/chin-width-incr": .3, "nose/nose-curve-concave": .15}, both("cheek/cheek-bones-incr", .35)),
]

EXPRESSIONS = {
    "Blink": {"expression/units/{r}/eye-left-closure": 1, "expression/units/{r}/eye-right-closure": 1},
    "Smile": {"expression/units/{r}/mouth-corner-puller": .85, "expression/units/{r}/eye-left-slit": .25, "expression/units/{r}/eye-right-slit": .25,
        "expression/units/{r}/eyebrows-left-inner-up": .15, "expression/units/{r}/eyebrows-right-inner-up": .15},
    "Focus": {"expression/units/{r}/eyebrows-left-down": .9, "expression/units/{r}/eyebrows-right-down": .9, "expression/units/{r}/eye-left-slit": .3,
        "expression/units/{r}/eye-right-slit": .3, "expression/units/{r}/mouth-compression": .3},
    "Shout": {"expression/units/{r}/mouth-open": 1, "expression/units/{r}/mouth-corner-puller": .35, "expression/units/{r}/mouth-upward-retraction": .3,
        "expression/units/{r}/eyebrows-left-up": .35, "expression/units/{r}/eyebrows-right-up": .35},
}


class Heads:
    def __init__(self, body):
        self.body = body
        h = body.human
        self.neutral = body.verts
        # Face mask: 1 across the face, 0 on the cranium, ears' rear and collar.
        v = body.verts
        head = body.at["Head"]
        up, front = v[:, 1] - head[1], head[2] - v[:, 2]
        s = lambda a, b, x: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
        self.mask = s(-.045, .045, front) * (1 - s(.085, .135, up)) * s(-.115, -.045, up)

    def identity(self, index):
        spec = dict(IDENTITIES[index])
        races = spec.pop("races")
        h, b = self.body.human, self.body
        raw = h.morph({**macro(races, **BUILD), **spec})
        # Align on the average skull before masking so only shape differs.
        moved = to_game((raw - [0, b.floor, 0]) * b.scale)
        ring = (self.mask > .02) & (self.mask < .5) & (np.arange(len(moved)) < b.count)
        moved = moved + (b.verts[ring] - moved[ring]).mean(0)
        return b.verts + (moved - b.verts) * self.mask[:, None]

    def expression(self, name, races):
        """Displacement in game space for one facial action."""
        total = sum(races.values())
        out = 0
        for race, amount in races.items():
            for target, value in EXPRESSIONS[name].items():
                out = out + self.body.human.target(target.format(r=race)) * value * amount / total
        return to_game(out * self.body.scale)
