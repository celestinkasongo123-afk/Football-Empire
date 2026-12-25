"""Fits MakeHuman proxy meshes (hair, brows, lashes, eyes) to a morphed base."""
import os
import numpy as np


class Proxy:
    def __init__(self, path):
        self.rows, self.scales, self.offsets = [], {}, []
        obj, reading = None, False
        for line in open(path, errors="replace"):
            part = line.split()
            if not part or part[0].startswith("#"):
                continue
            if part[0] == "obj_file":
                obj = part[1]
            elif part[0] in ("x_scale", "y_scale", "z_scale"):
                self.scales["xyz".index(part[0][0])] = (int(part[1]), int(part[2]), float(part[3]))
            elif part[0] == "verts":
                reading = True
            elif part[0] == "delete_verts":
                reading = False
            elif reading:
                # Settings may be interleaved with the vertex table.
                if not part[0].isdigit():
                    continue
                if len(part) >= 9:
                    self.rows.append(([int(p) for p in part[:3]], [float(p) for p in part[3:6]], [float(p) for p in part[6:9]]))
                elif len(part) == 1:
                    self.rows.append(([int(part[0])] * 3, [1, 0, 0], [0, 0, 0]))
        self.ids = np.array([r[0] for r in self.rows])
        self.bary = np.array([r[1] for r in self.rows])
        self.offs = np.array([r[2] for r in self.rows])
        self.uvs, self.faces, self.face_uvs = [], [], []
        count = 0
        for line in open(os.path.join(os.path.dirname(path), obj), errors="replace"):
            part = line.split()
            if not part:
                continue
            if part[0] == "v":
                count += 1
            elif part[0] == "vt":
                self.uvs.append([float(part[1]), float(part[2])])
            elif part[0] == "f":
                corner = [c.split("/") for c in part[1:]]
                self.faces.append([int(c[0]) - 1 for c in corner])
                self.face_uvs.append([int(c[1]) - 1 for c in corner])
        self.uvs = np.array(self.uvs)
        assert count == len(self.rows), (path, count, len(self.rows))

    def fit(self, raw):
        """`raw` is the morphed base in source units (decimetres)."""
        scale = np.ones(3)
        for axis, (a, b, ref) in self.scales.items():
            scale[axis] = abs(raw[a, axis] - raw[b, axis]) / ref
        return np.einsum("nk,nkd->nd", self.bary, raw[self.ids]) + self.offs * scale
