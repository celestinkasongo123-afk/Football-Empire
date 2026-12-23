"""Assembles the footballer meshes and writes them for the Godot builder."""
import json
import os
import pickle
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import cloth
import garments
import skins
from body import BONES
from garments import Part, smoothstep
from raster import Raster, dilate, noise

KIT_SIZE = 1024
RECT = {"front": (8, 8, 352, 492), "back": (368, 8, 352, 492), "left": (728, 8, 288, 162), "right": (728, 178, 288, 162),
    "shortsF": (8, 508, 352, 322), "shortsB": (368, 508, 352, 322), "sock": (728, 348, 288, 312), "boot": (728, 668, 288, 348),
    "gloveF": (8, 838, 200, 178), "gloveB": (216, 838, 200, 178)}
FLAT = (.55, .92)


def triangles(faces):
    return np.array([(f[0], f[i], f[i + 1]) for f in faces for i in range(1, len(f) - 1)])


def vertex_normals(verts, tri):
    n = np.zeros_like(verts)
    a, b, c = verts[tri[:, 0]], verts[tri[:, 1]], verts[tri[:, 2]]
    face = np.cross(b - a, c - a)
    for k in range(3):
        np.add.at(n, tri[:, k], face)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def armhole(rest):
    """Signed distance in metres from the shoulder seam, positive on the sleeve."""
    y = rest[..., 1]
    return np.where(y > 1.16, np.abs(rest[..., 0]) - (.200 - .10 * (y - 1.30)), -.1)


def pack(code, panel):
    """Part (0-8) and cutting panel (quarters) share one 8-bit channel."""
    return (np.round(code) * 5 + np.round(np.asarray(panel) * 4)) / 50


def rect_uv(name, u, v):
    x, y, w, h = RECT[name]
    return np.stack([(x + u * w) / KIT_SIZE, (y + v * h) / KIT_SIZE], -1)


class Kit:
    """Combines the parts and lays out cutting panels."""
    def __init__(self, body, parts):
        self.body = body
        whole = None
        self.spans = {}
        for name in ("shirt", "collar", "shorts", "socks", "boots"):
            p = parts[name]
            p = p[0] if isinstance(p, tuple) else p
            q = Part(name, p.verts, p.faces, p.rest, p.weights)
            q.code, q.loose = p.code.copy(), p.loose.copy()
            whole = q if whole is None else whole.join(q)
        self.part = whole
        self.tri = triangles(whole.faces)
        self.normal = vertex_normals(whole.verts, self.tri)
        self.rest_normal = vertex_normals(whole.rest, self.tri)
        self.layout()

    def settle(self, reach=.034):
        """Tailoring coordinates without the creep of the draped cloth. Printed
        lines follow the garment evenly instead of wavering at every fold: each
        point takes the local linear trend of its neighbours on the panel."""
        p, soft = self.part, self.part.rest.copy()
        point = np.zeros((len(p.verts), 3))
        for i in range(3):
            np.add.at(point, self.tri[:, i], self.rest_normal[self.tri].mean(1))
        out, front = armhole(p.rest), point[:, 2] < 0
        left, code = p.rest[:, 0] < 0, np.round(p.code)
        for zone in ((code == 0) & (out < 0) & front, (code == 0) & (out < 0) & ~front, (code == 0) & (out >= 0) & left, (code == 0) & (out >= 0) & ~left, (code == 1) & front, (code == 1) & ~front):
            at, value = p.verts[zone], p.rest[zone]
            d = at[None] - at[:, None]
            w = np.exp(-(d ** 2).sum(-1) / (2 * reach ** 2))
            a = np.concatenate([d / reach, np.ones(d.shape[:2] + (1,))], -1)
            normal = np.einsum("nki,nk,nkj->nij", a, w, a) + np.diag([.05, .05, .05, 0])
            right = np.einsum("nki,nk,kj->nij", a, w, value)
            soft[zone] = np.linalg.solve(normal, right)[:, 3]
        return soft

    def arm(self, side, p):
        b = self.body
        s, e = b.at[side + "UpperArm"], b.at[side + "LowerArm"]
        r = b.rot[side + "UpperArm"]
        d = p - s
        along = -(d @ r[:, 1]) / np.linalg.norm(e - s)
        x, z = d @ r[:, 0], d @ r[:, 2]
        # Angle 0 faces outwards from the body, so the seam runs inside.
        sign = -1 if side == "Left" else 1
        return along, np.arctan2(z, x * sign) / (2 * np.pi)

    def layout(self):
        """Per-corner atlas UVs, print coordinates and panel flags."""
        p, r = self.part, self.part.rest
        soft = self.settle()
        t = self.tri
        code = np.round(p.code[t]).astype(int)
        uv, art, panel = np.zeros(t.shape + (2,)), np.zeros(t.shape + (2,)), np.zeros(t.shape)
        centre = r[t].mean(1)
        fn = self.rest_normal[t].mean(1)
        side_at = {"Left": self.arm("Left", centre), "Right": self.arm("Right", centre)}
        for k in range(len(t)):
            c = code[k, 0]
            q, s = r[t[k]], soft[t[k]]
            m = centre[k]
            if c == 0:
                side = "Left" if m[0] < 0 else "Right"
                if (armhole(q) > -.004).all():
                    a, turn = self.arm(side, q)
                    turn = np.where(turn - side_at[side][1][k] > .5, turn - 1, np.where(turn - side_at[side][1][k] < -.5, turn + 1, turn))
                    uv[k] = rect_uv(side.lower(), np.clip(.5 + turn * .96, 0, 1), np.clip((a + .05) / .87, 0, 1))
                    a, turn = self.arm(side, s)
                    turn = np.where(turn - side_at[side][1][k] > .5, turn - 1, np.where(turn - side_at[side][1][k] < -.5, turn + 1, turn))
                    art[k] = np.stack([turn, a], -1)
                    panel[k] = .25 if side == "Left" else .5
                else:
                    front = fn[k][2] < 0
                    u = .5 + q[:, 0] / .50 * (1 if not front else -1)
                    uv[k] = rect_uv("front" if front else "back", np.clip(u, 0, 1), np.clip((1.555 - q[:, 1]) / .69, 0, 1))
                    # Print space reads left to right for a viewer.
                    art[k] = np.stack([s[:, 0] * (-1 if front else 1), s[:, 1]], -1)
                    panel[k] = 1 if front else .75
            elif c == 1:
                front = fn[k][2] < 0
                u = .5 + q[:, 0] / .50 * (1 if not front else -1)
                uv[k] = rect_uv("shortsF" if front else "shortsB", np.clip(u, 0, 1), np.clip((1.06 - q[:, 1]) / .455, 0, 1))
                art[k] = np.stack([s[:, 0] * (-1 if front else 1), s[:, 1]], -1)
                panel[k] = 1 if front else .75
            elif c in (3, 4):
                side = "Left" if m[0] < 0 else "Right"
                sign = -1 if side == "Left" else 1
                a, b = self.body.at[side + "Foot"], self.body.at[side + "LowerLeg"]
                f = lambda pt: a + (b - a) * ((pt[..., 1:2] - a[1]) / (b[1] - a[1]))
                angle = lambda pt: np.arctan2((pt - f(pt))[..., 0] * sign, -(pt - f(pt))[..., 2]) / (2 * np.pi)
                turn, base = angle(q), angle(m)
                turn = np.where(turn - base > .5, turn - 1, np.where(turn - base < -.5, turn + 1, turn))
                uv[k] = rect_uv("sock", np.clip(.5 + turn * .96, 0, 1), np.clip((.50 - q[:, 1]) / .45, 0, 1)) if c == 3 else np.array(FLAT)
                art[k] = np.stack([turn, q[:, 1]], -1)
                panel[k] = .25 if side == "Left" else .5
            elif c == 5:
                side = "Left" if m[0] < 0 else "Right"
                sign = -1 if side == "Left" else 1
                uv[k], art[k] = self.boot_uv(side, sign, q)
                panel[k] = .25 if side == "Left" else .5
            else:
                uv[k] = FLAT
                art[k] = 0
        self.uv, self.art, self.panel = uv, art, panel

    def boot_uv(self, side, sign, q):
        """Unfolds the upper from its lace line; mirrored between feet."""
        ankle, toe = self.body.at[side + "Foot"], self.body.at[side + "Toes"]
        z = np.clip(q[:, 2], toe[2] - .02, ankle[2] + .02)
        x = np.interp(z, [toe[2] - .02, ankle[2]], [toe[0], ankle[0]])
        d = np.stack([(q[:, 0] - x) * sign, q[:, 2] - z], -1)
        length = np.linalg.norm(d, axis=1, keepdims=True)
        out = d / np.maximum(length, 1e-5) * (length + np.maximum(0, .115 - q[:, 1])[:, None])
        flat = np.stack([out[:, 0], (z + out[:, 1]) - ankle[2]], -1)
        uv = rect_uv("boot", np.clip(.5 + flat[:, 0] / .36, 0, 1), np.clip((flat[:, 1] + .33) / .50, 0, 1))
        art = np.stack([(q[:, 0] - x) * sign, q[:, 2] - ankle[2]], -1)
        return uv, art

    def split(self):
        """Duplicate vertices along panel seams."""
        keys, index, source = {}, np.zeros(self.tri.shape, int), []
        for k in range(len(self.tri)):
            for c in range(3):
                key = (self.tri[k, c], *np.round(self.uv[k, c], 5), round(self.panel[k, c], 2))
                if key not in keys:
                    keys[key] = len(source)
                    source.append((k, c))
                index[k, c] = keys[key]
        s = np.array(source)
        v = self.tri[s[:, 0], s[:, 1]]
        self.index, self.origin = index, v
        self.vuv, self.vart, self.vpanel = self.uv[s[:, 0], s[:, 1]], self.art[s[:, 0], s[:, 1]], self.panel[s[:, 0], s[:, 1]]

    def bake(self, highs):
        """Fold normals from the subdivided drape, plus drawn details."""
        verts, normal = self.part.verts[self.origin], self.normal[self.origin]
        tangent = tangents(verts, normal, self.vuv, self.index)
        raster = Raster(self.vuv[self.index], KIT_SIZE, KIT_SIZE)
        point = raster.field(verts[self.index])
        n = unit(raster.field(normal[self.index]))
        t = unit(raster.field(tangent[self.index][..., :3]))
        w = raster.field(tangent[self.index][..., 3:])[..., 0]
        code = raster.field(self.part.code[self.origin][self.index][..., None])[..., 0].round().astype(int)
        out = np.tile(np.array([.5, .5, 1., 0]), (KIT_SIZE, KIT_SIZE, 1))
        for c, (hv, hf) in highs.items():
            ht = triangles(hf)
            hn = vertex_normals(hv, ht)
            tree = BVHTree.FromPolygons(hv.tolist(), ht.tolist())
            pick = raster.mask & (code == c)
            ys, xs = np.nonzero(pick)
            hit, idx = np.zeros((len(ys), 3)), np.zeros(len(ys), int)
            pts = point[pick]
            for i, p in enumerate(pts.tolist()):
                loc, _, k, _ = tree.find_nearest(p)
                hit[i], idx[i] = loc, k
            tri = ht[idx]
            bary = barycentric(hit, hv[tri[:, 0]], hv[tri[:, 1]], hv[tri[:, 2]])
            fine = unit(np.einsum("nk,nkd->nd", bary, hn[tri]))
            low = n[pick]
            fine = np.where(((fine * low).sum(-1) < .25)[:, None], low, fine)
            tt = t[pick]
            bb = np.cross(low, tt) * np.sign(w[pick])[:, None]
            local = np.stack([(fine * tt).sum(-1), (fine * bb).sum(-1)], -1)
            # Cavities: how far the fine surface sinks below the coarse one.
            sink = ((pts - hit) * low).sum(-1)
            out[ys, xs, 0], out[ys, xs, 1] = local[:, 0] * .5 + .5, local[:, 1] * .5 + .5
            out[ys, xs, 2] = np.clip(1 - np.clip(sink, 0, .006) * 60, .55, 1)
        # Reduction noise reads as stains under floodlights: keep only the
        # broad folds and hold their slope to what cloth can show.
        from scipy.ndimage import gaussian_filter
        solid = raster.mask.astype(float)
        weight = np.maximum(gaussian_filter(solid, 2.2), 1e-3)
        for c in range(3):
            rest_value = 1. if c == 2 else .5
            blurred = gaussian_filter((out[..., c] - rest_value) * solid, 2.2) / weight
            if c < 2:
                blurred = np.tanh(blurred / .26) * .26
            out[..., c] = np.where(raster.mask, rest_value + blurred, out[..., c])
        out[..., 3] = self.draw(raster, code)
        self.raster_mask = raster.mask
        return dilate(out, raster.mask, 6)

    def draw(self, raster, code):
        """Stitching, ribs and boot graphics; 0 none, 1 full strength."""
        art = raster.field(self.art_corners())
        panel = raster.field(self.vpanel[self.index][..., None])[..., 0]
        line = lambda d, w: np.exp(-(d / w) ** 2)
        x, y = art[..., 0], art[..., 1]
        out = np.zeros(code.shape)
        torso = (code == 0) & (panel > .7)
        sleeve = (code == 0) & (panel < .7)
        rest = raster.field(self.part.rest[self.origin][self.index])
        hem = np.maximum(line(y - cloth.HEM - .016, .0011), line(y - cloth.HEM - .019, .0011))
        out = np.where(torso, np.maximum(out, hem), out)
        cuff = line(y - cloth.SLEEVE + .062, .004)
        out = np.where(sleeve, np.maximum(out, cuff), out)
        arm_hole = line(y - .045, .006)
        out = np.where(sleeve, np.maximum(out, arm_hole * .8), out)
        leg = np.maximum(line(y - cloth.SHORT_HEM - .017, .0012), line(y - cloth.SHORT_HEM - .020, .0012))
        waist = (y > 1.02) * (.5 + .5 * np.sin(x * 1400)) * .7
        out = np.where(code == 1, np.maximum(leg, waist), out)
        ribs = (.5 + .5 * np.sin(x * 2 * np.pi * 46)) ** 2 * .55
        out = np.where(code == 3, ribs, out)
        boot = code == 5
        bx, bz = x, y
        lace_zone = (np.abs(bx) < .021) & (bz < -.040) & (bz > -.142)
        laces = lace_zone * smoothstep(.55, .85, np.abs(np.sin((bz + np.abs(bx) * .25) * 2 * np.pi / .030)))
        tongue = line(np.abs(bx) - .024, .0014) * (bz < -.036) * (bz > -.146)
        height = rest[..., 1]
        sole_edge = line(height - .0215, .0016)
        out = np.where(boot, np.maximum.reduce([laces, tongue * .9, sole_edge * .7]), out)
        return np.clip(out, 0, 1) * raster.mask

    def art_corners(self):
        return self.vart[self.index]


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def barycentric(p, a, b, c):
    v0, v1, v2 = b - a, c - a, p - a
    d = lambda u, w: (u * w).sum(-1)
    den = d(v0, v0) * d(v1, v1) - d(v0, v1) ** 2
    den = np.where(np.abs(den) < 1e-18, 1, den)
    v = (d(v1, v1) * d(v2, v0) - d(v0, v1) * d(v2, v1)) / den
    w = (d(v0, v0) * d(v2, v1) - d(v0, v1) * d(v2, v0)) / den
    return np.stack([1 - v - w, v, w], -1)


def tangents(verts, normal, uv, tri):
    """Per-vertex tangents for a top-left origin UV; w holds handedness."""
    a, b, c = (verts[tri[:, k]] for k in range(3))
    ua, ub, uc = (uv[tri[:, k]] for k in range(3))
    e1, e2, d1, d2 = b - a, c - a, ub - ua, uc - ua
    det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
    r = np.where(np.abs(det) < 1e-12, 0, 1 / np.where(np.abs(det) < 1e-12, 1, det))[:, None]
    t = (e1 * d2[:, 1:] - e2 * d1[:, 1:]) * r
    # Texture v runs downwards, the bitangent points up the image.
    s = -(e2 * d1[:, :1] - e1 * d2[:, :1]) * r
    tt, bb = np.zeros_like(verts), np.zeros_like(verts)
    area = np.linalg.norm(np.cross(e1, e2), axis=1, keepdims=True)
    for k in range(3):
        np.add.at(tt, tri[:, k], unit(t) * area)
        np.add.at(bb, tri[:, k], unit(s) * area)
    tt = tt - normal * (tt * normal).sum(1, keepdims=True)
    short = np.linalg.norm(tt, axis=1) < 1e-9
    fallback = np.cross(normal, [0.31, .9, .2])
    tt[short] = fallback[short]
    tt = unit(tt)
    w = np.where((np.cross(normal, tt) * bb).sum(1) < 0, -1., 1.)
    return np.concatenate([tt, w[:, None]], 1)


def occlusion(points, normals, scene, rays=44, reach=.30, seed=5):
    """Ambient visibility per vertex against (verts, tris) meshes."""
    verts, tris, base = [], [], 0
    for v, t in scene:
        verts.append(v)
        tris.append(t + base)
        base += len(v)
    tree = BVHTree.FromPolygons(np.concatenate(verts).tolist(), np.concatenate(tris).tolist())
    rng = np.random.default_rng(seed)
    u, a = rng.random(rays), np.arange(rays) * 2.39996
    disc = np.stack([np.sqrt(u) * np.cos(a), np.sqrt(u) * np.sin(a), np.sqrt(1 - u)], 1)
    out = np.zeros(len(points))
    for i, (p, n) in enumerate(zip(points, normals)):
        if n @ n < .5:
            out[i] = 1
            continue
        side = np.cross(n, [0, 0, 1.] if abs(n[2]) < .9 else [1., 0, 0])
        side /= np.linalg.norm(side)
        up = np.cross(n, side)
        dirs = disc @ np.stack([side, up, n])
        origin = Vector(p + n * .0025)
        open_sky = 0.
        for d in dirs.tolist():
            hit = tree.ray_cast(origin, d, reach)
            open_sky += 1. if hit[0] is None else min(1., (hit[3] / reach) ** .7)
        out[i] = open_sky / rays
    return out


def top4(weights):
    order = np.argsort(-weights, axis=1)[:, :4]
    w = np.take_along_axis(weights, order, 1)
    w = np.where(w < .01, 0, w)
    return order, w / w.sum(1, keepdims=True)


class Writer:
    def __init__(self, folder):
        self.folder, self.meta, self.blob = folder, {}, bytearray()

    def array(self, values, kind):
        data = np.ascontiguousarray(values, {"f": "<f4", "i": "<i4"}[kind]).tobytes()
        at = len(self.blob)
        self.blob += data
        return [at, len(data)]

    def mesh(self, name, verts, normal, tri, uv, uv2=None, color=None, weights=None, shapes=None, tangent=None):
        entry = {"vertex": self.array(verts, "f"), "normal": self.array(normal, "f"), "uv": self.array(uv, "f"),
            "tangent": self.array(tangents(verts, normal, uv, tri) if tangent is None else tangent, "f"),
            # Godot treats clockwise triangles as front facing.
            "index": self.array(tri[:, [0, 2, 1]], "i")}
        if uv2 is not None:
            entry["uv2"] = self.array(uv2, "f")
        if color is not None:
            entry["color"] = self.array(color, "f")
        if weights is not None:
            b, w = top4(weights)
            entry["bones"], entry["weights"] = self.array(b, "i"), self.array(w, "f")
        if shapes:
            entry["shapes"] = {k: [self.array(v, "f"), self.array(n, "f")] for k, (v, n) in shapes.items()}
        self.meta[name] = entry
        print(name, len(verts), "verts", len(tri), "tris", flush=True)

    def table(self, name, values):
        """Rows of vectors that are not a mesh, such as slider displacements."""
        self.meta[name] = {"table": self.array(values, "f"), "rows": len(values), "columns": values.shape[1]}
        print(name, values.shape, flush=True)

    def close(self, extra):
        self.meta["_"] = extra
        with open(os.path.join(self.folder, "athlete.bin"), "wb") as f:
            f.write(self.blob)
        with open(os.path.join(self.folder, "athlete.json"), "w") as f:
            json.dump(self.meta, f)
