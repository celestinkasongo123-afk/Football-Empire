"""Simulates the original shirt and shorts over the body with Blender's cloth solver.

usage: drape.py <makehuman data dir> <cloth cache dir>

Writes shirt_raw.pkl and shorts_raw.pkl (rest, draped, faces) for build.py.
Shorts come first because the shirt hangs over them. Allow a few minutes.
"""
import os
import pickle
import sys
import bpy
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cloth
from body import Body
from human import Human

# frames, voxel size and solver options chosen by eye from rendered sheets.
SHORTS = (50, .0145, dict(bending=.35, tension=18, shrink=-.02))
SHIRT = (56, .0142, dict(bending=.28, tension=18, shrink=-.045))


def run(body, pattern, settings):
    frames, voxel, options = settings
    ob = pattern(body, voxel)
    rest, faces = cloth.arrays(ob)
    # Only the neck or the waistband is held; every other edge hangs free.
    top = max(cloth.boundary_loops(ob), key=lambda loop: rest[loop, 1].mean())
    pin = np.zeros(len(rest))
    pin[top] = 1
    out = cloth.simulate(ob, frames, pin, **options)
    return out, rest, faces


def main(data, cache):
    os.makedirs(cache, exist_ok=True)
    body = Body(Human(data))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cloth.collider(body, 1.60)
    out, rest, faces = run(body, cloth.shorts_pattern, SHORTS)
    pickle.dump((rest, cloth.arrays(out)[0], faces), open(os.path.join(cache, "shorts_raw.pkl"), "wb"))
    cloth.refine(out, 2)
    fine = cloth.arrays(out)

    # The arms start in the bind pose and are lowered while the cloth falls.
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cloth.moving_collider(body, 1.6, 4, 26)
    cloth.static_collider("shorts", *fine, .005)
    out, rest, faces = run(body, cloth.shirt_pattern, SHIRT)
    pickle.dump((rest, cloth.arrays(out)[0], faces), open(os.path.join(cache, "shirt_raw.pkl"), "wb"))


if __name__ == "__main__":
    main(*sys.argv[1:3])
