"""Reads the CC0 MakeHuman base mesh, morph targets, rig and proxies.

Only data files are used (base mesh, targets, weights, proxies), all released
under CC0 1.0 by the MakeHuman team. No MakeHuman program code is involved.
Units are converted from decimetres to metres; +Y is up and the figure
faces +Z in the source data.
"""
import json
import os
import numpy as np


class Human:
    def __init__(self, data):
        self.data = data
        self.groups = {}
        verts, uvs, faces, face_uvs, group = [], [], [], [], None
        for line in open(os.path.join(data, "3dobjs/base.obj")):
            if line.startswith("v "):
                verts.append([float(v) for v in line.split()[1:4]])
            elif line.startswith("vt "):
                uvs.append([float(v) for v in line.split()[1:3]])
            elif line.startswith("g "):
                group = line.split()[1]
            elif line.startswith("f "):
                corners = [c.split("/") for c in line.split()[1:]]
                self.groups.setdefault(group, []).append(len(faces))
                faces.append([int(c[0]) - 1 for c in corners])
                face_uvs.append([int(c[1]) - 1 for c in corners])
        self.base = np.array(verts)
        self.uvs = np.array(uvs)
        self.faces = faces
        self.face_uvs = face_uvs
        self.rig = json.load(open(os.path.join(data, "rigs/default.mhskel")))
        self.weights = json.load(open(os.path.join(data, "rigs/default_weights.mhw")))["weights"]
        self.cache = {}

    def target(self, name):
        """Sparse displacement as a dense (n, 3) array."""
        if name not in self.cache:
            out = np.zeros_like(self.base)
            path = os.path.join(self.data, "targets", name + ".target")
            for line in open(path):
                part = line.split()
                if len(part) == 4 and part[0].isdigit():
                    out[int(part[0])] = [float(v) for v in part[1:]]
            self.cache[name] = out
        return self.cache[name]

    def morph(self, recipe):
        out = self.base.copy()
        for name, amount in recipe.items():
            if amount:
                out += amount * self.target(name)
        return out

    def joint(self, verts, name):
        return verts[self.rig["joints"][name]].mean(axis=0)

    def bone(self, verts, name):
        spec = self.rig["bones"][name]
        return self.joint(verts, spec["head"]), self.joint(verts, spec["tail"])


def macro(races, muscle=.76, weight=.42, height=.5, ideal=.65):
    """Macro recipe for a young man. `races` maps the three source ancestries
    to blend weights; muscle/weight/height follow the 0..1 source sliders."""
    recipe = {}
    total = sum(races.values())
    for race, amount in races.items():
        recipe[f"macrodetails/{race}-male-young"] = amount / total
    muscles = {"averagemuscle": 1 - max(0, muscle - .5) * 2 - max(0, .5 - muscle) * 2,
        "maxmuscle": max(0, muscle - .5) * 2, "minmuscle": max(0, .5 - muscle) * 2}
    weights = {"averageweight": 1 - max(0, weight - .5) * 2 - max(0, .5 - weight) * 2,
        "maxweight": max(0, weight - .5) * 2, "minweight": max(0, .5 - weight) * 2}
    for m, a in muscles.items():
        for w, b in weights.items():
            if a * b <= 0:
                continue
            recipe[f"macrodetails/universal-male-young-{m}-{w}"] = a * b
            if height > .5:
                recipe[f"macrodetails/height/male-young-{m}-{w}-maxheight"] = a * b * (height - .5) * 2
            elif height < .5:
                recipe[f"macrodetails/height/male-young-{m}-{w}-minheight"] = a * b * (.5 - height) * 2
            if ideal > .5:
                recipe[f"macrodetails/proportions/male-young-{m}-{w}-idealproportions"] = a * b * (ideal - .5) * 2
    return recipe
