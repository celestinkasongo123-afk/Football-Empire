"""Tailors the suits: jacket, trousers, shirt, lapels in three cuts, tie and shoes.

usage: suit.py <makehuman data dir> <CC0 system assets dir> <work dir>

The body of the jacket, the sleeves, the trousers and the shoes start from the CC0
garments `male_elegantsuit01` and `shoes04`. Lapels, collar, shirt, tie, pocket
square and the double-breasted front are cut here, on the surface of that jacket.
COLOR: r part / 20, g ambient light, b edge or fold.
UV: metres on the cloth, for weave, stripes, buttons and pleats.
"""
import os
import sys
import bpy  # noqa: F401  mathutils comes with it
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.spatial import Delaunay
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import export
from body import ANCESTRY, BONES, BUILD, Body
from human import Human, macro
from proxy import Proxy

CLOTH, TROUSERS, LAPEL, SHIRT, BUTTON, TIE, SQUARE, SHOE, SOLE, TEE, SKIN = range(11)
unit = export.unit


class Piece:
    def __init__(self, verts, faces, weights, art, code, edge=None):
        self.v, self.f, self.w, self.art = np.asarray(verts, float), [tuple(int(i) for i in q) for q in faces], weights, np.asarray(art, float)
        n = len(self.v)
        self.code = np.full(n, code, float)
        self.edge = np.zeros(n) if edge is None else edge

    def plus(self, other):
        k = len(self.v)
        out = Piece(np.concatenate([self.v, other.v]), self.f + [tuple(i + k for i in q) for q in other.f], np.concatenate([self.w, other.w]), np.concatenate([self.art, other.art]), 0)
        out.code, out.edge = np.concatenate([self.code, other.code]), np.concatenate([self.edge, other.edge])
        return out


def neighbours(n, faces):
    link = [set() for _ in range(n)]
    for q in faces:
        for i in range(len(q)):
            link[q[i]].add(q[i - 1])
            link[q[i - 1]].add(q[i])
    return link


def relax(v, faces, amount, steps):
    """Laplacian smoothing by vertex, `amount` 0 to 1 for each of them."""
    from scipy.sparse import csr_matrix
    link = neighbours(len(v), faces)
    row = np.concatenate([np.full(len(l), i) for i, l in enumerate(link)]).astype(int)
    col = np.concatenate([np.fromiter(l, int, len(l)) for l in link])
    m = csr_matrix((np.ones(len(row)), (row, col)), (len(v), len(v)))
    many = np.maximum(np.asarray(m.sum(1)).ravel(), 1)[:, None]
    out = v.copy()
    for _ in range(steps):
        for k in (.55, -.565):
            out += (m @ out / many - out) * k * amount[:, None]
    return out


class Cloth:
    """A surface to cut on: nearest point, normal and weights."""
    def __init__(self, v, faces, weights):
        self.v, self.t, self.w = v, export.triangles(faces), weights
        self.n = export.vertex_normals(v, self.t)
        self.tree = BVHTree.FromPolygons(v.tolist(), self.t.tolist())

    def near(self, points):
        at, k = [], []
        for p in np.atleast_2d(points).tolist():
            hit = self.tree.find_nearest(p)
            at.append(hit[0])
            k.append(hit[2])
        at, tri = np.array(at), self.t[k]
        b = np.clip(export.barycentric(at, self.v[tri[:, 0]], self.v[tri[:, 1]], self.v[tri[:, 2]]), 0, 1)
        b /= b.sum(1, keepdims=True)
        return at, unit(np.einsum("nk,nkd->nd", b, self.n[tri])), np.einsum("nk,nkd->nd", b, self.w[tri])

    def front(self, x, y):
        """Depth of the surface seen from the front, not through an opening."""
        hit = self.tree.ray_cast(Vector((x, y, -.6)), Vector((0, 0, 1)), 1.0)
        return None if hit[0] is None or hit[0][2] > -.028 else hit[0][2]


def polyline(points, step):
    points = np.asarray(points, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))])
    n = max(2, int(round(d[-1] / step)) + 1)
    s = np.linspace(0, d[-1], n)
    return np.stack([np.interp(s, d, points[:, k]) for k in range(points.shape[1])], -1), s


def inside(poly, p):
    x, y = p[:, 0], p[:, 1]
    out = np.zeros(len(p), bool)
    for (x1, y1), (x2, y2) in zip(poly, np.roll(poly, -1, 0)):
        hit = (y1 > y) != (y2 > y)
        with np.errstate(divide="ignore", invalid="ignore"):
            out ^= hit & (x < (x2 - x1) * (y - y1) / (y2 - y1) + x1)
    return out


def away(poly, p):
    """Distance to the outline."""
    best = np.full(len(p), 9.)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        ab = b - a
        t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
        best = np.minimum(best, np.linalg.norm(p - a - t[:, None] * ab, axis=1))
    return best


def rounded(poly, corner=.004):
    """Rounds the corners of an outline just enough to look sewn."""
    out = []
    n = len(poly)
    for i in range(n):
        a, b, c = poly[i - 1], poly[i], poly[(i + 1) % n]
        r = min(corner, np.linalg.norm(b - a) * .4, np.linalg.norm(c - b) * .4)
        p, q = b + (a - b) / np.linalg.norm(a - b) * r, b + (c - b) / np.linalg.norm(c - b) * r
        out += [p, .25 * p + .5 * b + .25 * q, q]
    return np.array(out)


def cut(outline, spread, code, step=.0092, thick=.0026, lift=None, corner=.0035):
    """Cuts a piece of cloth. `spread(points)` places flat points in space and
    returns (position, normal, weights). The rim is folded down to the surface."""
    poly = rounded(np.asarray(outline, float), corner)
    rim, _ = polyline(np.concatenate([poly, poly[:1]]), step * .74)
    rim = rim[:-1]
    lo, hi = poly.min(0), poly.max(0)
    gx, gy = np.meshgrid(np.arange(lo[0], hi[0], step), np.arange(lo[1], hi[1], step * .87))
    gx = gx + (np.arange(gx.shape[0]) % 2)[:, None] * step * .5
    grid = np.stack([gx.ravel(), gy.ravel()], -1)
    grid = grid[inside(poly, grid)]
    grid = grid[away(poly, grid) > step * .55]
    inner = rim + 0
    flat = np.concatenate([inner, grid])
    tri = Delaunay(flat).simplices
    tri = tri[inside(poly, flat[tri].mean(1))]
    p, q, r = flat[tri[:, 0]], flat[tri[:, 1]], flat[tri[:, 2]]
    turn = (q[:, 0] - p[:, 0]) * (r[:, 1] - p[:, 1]) - (q[:, 1] - p[:, 1]) * (r[:, 0] - p[:, 0])
    tri = tri[np.abs(turn) > 1e-9]
    turn = turn[np.abs(turn) > 1e-9]
    tri[turn < 0] = tri[turn < 0][:, ::-1]
    at, n, w = spread(flat)
    h = np.full(len(flat), thick)
    if lift is not None:
        h = h + lift(flat)
    d = away(poly, flat)
    h = h * np.clip(.62 + d / .006, 0, 1)
    top = at + n * h[:, None]
    m = len(rim)
    skirt = at[:m] - n[:m] * .0022
    verts = np.concatenate([top, top[:m], skirt])
    k = len(flat)
    faces = [tuple(t) for t in tri]
    # Which way round the outline runs decides how the rim is stitched on.
    a = np.sum(poly[:, 0] * np.roll(poly[:, 1], -1) - np.roll(poly[:, 0], -1) * poly[:, 1])
    for i in range(m):
        j = (i + 1) % m
        quad = (k + i, k + m + i, k + m + j, k + j)
        faces.append(quad if a > 0 else quad[::-1])
    # Faces must look outwards.
    f0 = faces[len(tri) // 2]
    if np.cross(verts[f0[1]] - verts[f0[0]], verts[f0[2]] - verts[f0[0]]) @ n[f0[0]] < 0:
        faces = [q[::-1] for q in faces]
    edge = np.concatenate([1 - np.clip(d / .004, 0, 1), np.ones(2 * m)])
    art = np.concatenate([flat, flat[:m], flat[:m]])
    return Piece(verts, faces, np.concatenate([w, w[:m], w[:m]]), art, code, edge)


def disc(centre, normal, weights, radius, code, thick=.0032, sides=14):
    x = unit(np.cross([0, 1., 0], normal))
    y = np.cross(normal, x)
    rows = [(0, thick * .72), (radius * .55, thick * .80), (radius * .82, thick), (radius, thick * .7), (radius, 0)]
    v, art = [centre + normal * rows[0][1]], [(0, 0)]
    for r, h in rows[1:]:
        for s in range(sides):
            a = 2 * np.pi * s / sides
            v.append(centre + (x * np.cos(a) + y * np.sin(a)) * r + normal * h)
            art.append((np.cos(a) * r, np.sin(a) * r))
    f = [(0, 1 + s, 1 + (s + 1) % sides) for s in range(sides)]
    for k in range(len(rows) - 2):
        a, b = 1 + k * sides, 1 + (k + 1) * sides
        f += [(a + s, b + s, b + (s + 1) % sides, a + (s + 1) % sides) for s in range(sides)]
    v = np.array(v)
    if np.cross(v[f[0][1]] - v[0], v[f[0][2]] - v[0]) @ normal < 0:
        f = [q[::-1] for q in f]
    return Piece(v, f, np.tile(weights, (len(v), 1)), art, code)


class Tailor:
    def __init__(self, data, pack):
        self.body = b = Body(Human(data))
        self.pack = pack
        self.raw = b.human.morph(macro(ANCESTRY, **BUILD))
        n = b.count
        self.skin = Cloth(b.verts[:n], [f for f in b.faces if max(f) < n], b.weights[:n])
        p = Proxy(os.path.join(pack, "clothes/male_elegantsuit01/male_elegantsuit01.mhclo"))
        self.v = b.place(p.fit(self.raw))
        w = np.einsum("nk,nkd->nd", np.abs(p.bary), b.weights[p.ids])
        self.w = w / np.maximum(w.sum(1, keepdims=True), 1e-9)
        self.f = [tuple(q) for q in p.faces]
        self.uv, self.fuv = p.uvs, p.face_uvs
        self.panels()
        self.press()

    def panels(self):
        """The garment is one mesh. Its texture layout tells the panels apart."""
        n = len(self.uv)
        up = list(range(n))

        def find(i):
            while up[i] != i:
                up[i] = up[up[i]]
                i = up[i]
            return i
        for q in self.fuv:
            for i in q[1:]:
                up[find(i)] = find(q[0])
        self.panel = np.unique([find(q[0]) for q in self.fuv], return_inverse=True)[1]
        self.legs, self.back, self.fronts = (0, 1), (2,), (3, 21)
        self.sleeves, self.studs, self.cuffs = (4, 5, 6, 7), (8, 9, 10, 11, 12, 13, 18, 19), (14, 15, 16, 17)

    def take(self, ids):
        return [q for q, k in zip(self.f, self.panel) if k in ids]

    def press(self):
        """Irons lapels and lumps out of the garment, takes in the waist, squares
        the shoulders and gives the trousers a crease."""
        v = self.v
        near, n, _ = self.skin.near(v)
        jacket = np.zeros(len(v), bool)
        jacket[[i for q in self.take(self.back + self.fronts + self.sleeves) for i in q]] = True
        legs = np.zeros(len(v), bool)
        legs[[i for q in self.take(self.legs) for i in q]] = True
        front = np.zeros(len(v), bool)
        front[[i for q in self.take(self.fronts) for i in q]] = True
        # The sculpted lapels go, new ones are laid over the smooth front.
        soft = front * np.clip((v[:, 1] - 1.13) / .05, 0, 1) * np.clip((.215 - np.abs(v[:, 0])) / .05, 0, 1)
        rim = self.open_edges(self.take(self.fronts + self.back + self.sleeves))
        soft[list(rim)] *= .0
        faces = self.take(self.fronts + self.back + self.sleeves)
        v = relax(v, faces, soft * .9, 60)
        v = relax(v, faces, jacket * .22, 6)
        ends = self.open_edges(self.take(self.legs))
        calm = legs * 1.0
        calm[list(ends)] = 0
        v = relax(v, self.take(self.legs), calm, 70)
        # Slim: what stands further off the body than the lining needs comes in.
        d = np.linalg.norm(v - near, axis=1)
        waist = np.exp(-((v[:, 1] - 1.13) / .085) ** 2) * jacket * (np.abs(v[:, 0]) < .26)
        v = v + (near - v) * (np.clip(d - .010, 0, 1) / np.maximum(d, 1e-6) * .42 * waist)[:, None]
        # A little padding squares the shoulder.
        for side in (-1, 1):
            top = np.array([.185 * side, 1.512, .005])
            g = np.exp(-(((v - top) / [.050, .040, .07]) ** 2).sum(1)) * jacket
            v = v + g[:, None] * [.006 * side, .010, 0]
        # Trousers: straight from the knee, with a pressed line in front.
        for side in ("Left", "Right"):
            sign = -1 if side == "Left" else 1
            hip, knee, ankle = (self.body.at[side + k] for k in ("UpperLeg", "LowerLeg", "Foot"))
            mine = legs & (v[:, 0] * sign > 0) & (v[:, 1] < .90)
            t = np.clip((knee[1] - v[:, 1]) / (knee[1] - ankle[1]), 0, 1.3)
            up = np.clip((v[:, 1] - knee[1]) / (hip[1] - knee[1]), 0, 1)
            axis = np.where((v[:, 1] < knee[1])[:, None], knee + (ankle - knee) * t[:, None], knee + (hip - knee) * up[:, None])
            r = v - axis
            r[:, 1] = 0
            angle = np.arctan2(r[:, 0], -r[:, 2])
            crease = np.exp(-(angle / .20) ** 2) + .6 * np.exp(-((np.abs(angle) - np.pi) / .20) ** 2)
            size = np.linalg.norm(r, axis=1)
            low = np.clip((knee[1] + .06 - v[:, 1]) / .16, 0, 1)
            straight = .083 - .010 * np.clip(t, 0, 1)
            goal = size + (np.maximum(straight, .066) - size) * .72 * low
            goal = goal + .0055 * crease * np.clip((.86 - v[:, 1]) / .12, 0, 1)
            v = np.where(mine[:, None], axis * [1, 0, 1] + v * [0, 1, 0] + r / np.maximum(size, 1e-6)[:, None] * goal[:, None], v)
        self.v = v
        self.jacket = Cloth(v, self.take(self.fronts + self.back + self.sleeves), self.w)
        # The opening: how far the edge of each front is from the middle.
        self.gap = {}
        ys = np.linspace(1.150, 1.556, 60)
        for sign in (-1, 1):
            edge = []
            for y in ys:
                x = next((k * .001 for k in range(0, 110) if self.jacket.front(k * .001 * sign, y) is not None), .11)
                edge.append(x)
            edge = np.maximum.accumulate(np.array(edge))
            for _ in range(10):
                edge[1:-1] = .25 * edge[:-2] + .5 * edge[1:-1] + .25 * edge[2:]
            self.gap[sign] = (ys, edge)

    @staticmethod
    def open_edges(faces):
        seen = {}
        for q in faces:
            for i in range(len(q)):
                key = tuple(sorted((q[i - 1], q[i])))
                seen[key] = seen.get(key, 0) + 1
        return {i for k, c in seen.items() if c == 1 for i in k}

    # ---- base garment ----

    def garment(self):
        whole = self.fronts + self.back + self.sleeves
        smooth = export.vertex_normals(self.v, export.triangles(self.take(whole + self.legs)))
        out = None
        for ids, code in ((whole, CLOTH), (self.legs, TROUSERS), (self.cuffs, SHIRT), (self.studs, BUTTON)):
            keys, faces, art = {}, [], []
            grain = {k: self.grain(k) for k in ids} if code in (CLOTH, TROUSERS) else {}
            for q, u, k in zip(self.f, self.fuv, self.panel):
                if k not in ids:
                    continue
                face = []
                for i, c in zip(q, u):
                    key = (i, k) if grain else i
                    if key not in keys:
                        keys[key] = len(keys)
                        art.append(grain[k](self.uv[c]) if grain else self.v[i, :2])
                    face.append(keys[key])
                faces.append(tuple(face))
            used = [k[0] if isinstance(k, tuple) else k for k in keys]
            piece = Piece(self.v[used], faces, self.w[used], art, code)
            piece.n = smooth[used] if grain else export.vertex_normals(piece.v, export.triangles(faces))
            if code == CLOTH:
                rim = self.open_edges(self.take(ids))
                piece.edge = np.array([1. if i in rim else 0. for i in used])
            if out is None:
                out = piece
            else:
                n = np.concatenate([out.n, piece.n])
                out = out.plus(piece)
                out.n = n
        return out

    def grain(self, k):
        """The panels of the CC0 garment were unfolded like real cloth. Turns one of
        them so that its thread runs down the body or down the arm, in metres."""
        at, uv, solid, flat = [], [], 0., 0.
        for q, u, p in zip(self.f, self.fuv, self.panel):
            if p == k:
                a, b = self.v[list(q)], self.uv[list(u)]
                at.append(a)
                uv.append(b)
                for t in range(1, len(q) - 1):
                    solid += np.linalg.norm(np.cross(a[t] - a[0], a[t + 1] - a[0]))
                    c, d = b[t] - b[0], b[t + 1] - b[0]
                    flat += abs(c[0] * d[1] - c[1] * d[0])
        at, uv = np.concatenate(at), np.concatenate(uv)
        down = at[:, 1]
        if k in self.sleeves:
            side = "Left" if at[:, 0].mean() < 0 else "Right"
            s, h = self.body.at[side + "UpperArm"], self.body.at[side + "Hand"]
            down = -(at - s) @ ((h - s) / np.linalg.norm(h - s))
        middle = uv.mean(0)
        slope = np.linalg.lstsq(np.c_[uv - middle, np.ones(len(uv))], down, rcond=None)[0][:2]
        y = slope / np.linalg.norm(slope)
        x = np.array([y[1], -y[0]])
        size = np.sqrt(solid / max(flat, 1e-9))
        return lambda c: [(c - middle) @ x * size, (c - middle) @ y * size + 1.2]

    # ---- the roll line: where the front folds back ----

    def depth(self, x, y):
        """Front of the closed jacket, also where it is open."""
        z = self.jacket.front(x, y)
        if z is not None:
            return z
        got = []
        for sign in (-1, 1):
            e = np.interp(y, *self.gap[sign]) + .004
            z = self.jacket.front(e * sign, y)
            if z is not None:
                got.append((abs(x - e * sign), z))
        if not got:
            return -.10
        if len(got) == 1:
            return got[0][1]
        (a, p), (b, q) = got
        return (p * b + q * a) / max(a + b, 1e-9)

    def roll(self, sign, deep=1.158, wide=None):
        """Runs from the button up to the neck and round to the middle of the back."""
        ys, edge = self.gap[sign]
        take = np.linspace(deep, 1.528, 32)
        # A soft curve just inside the opening, so nothing shows beside it.
        line = np.interp(take, ys, edge) - .0035
        fit = np.polyfit(take, line, 3)
        calm = np.polyval(fit, take)
        calm = np.minimum(calm, line + .001)
        for _ in range(4):
            calm[1:-1] = .25 * calm[:-2] + .5 * calm[1:-1] + .25 * calm[2:]
        if wide is not None:
            t = np.clip((take - deep) / .10, 0, 1)
            calm = wide + (calm - wide) * t ** 1.1
        front = np.array([[x * sign, y, self.depth(x * sign, y)] for x, y in zip(calm, take)])
        front[:, 2] = np.convolve(np.pad(front[:, 2], 3, mode="edge"), np.ones(7) / 7, "valid")
        # Over the shoulder the line follows the collar of the shirt.
        neck = np.array([[.087 * sign, 1.553, -.052], [.090 * sign, 1.573, -.022], [.084 * sign, 1.584, .012], [.062 * sign, 1.592, .040], [.032 * sign, 1.596, .055], [0, 1.597, .060]])
        line = np.concatenate([front, neck])
        for _ in range(6):
            line[1:-1] = .25 * line[:-2] + .5 * line[1:-1] + .25 * line[2:]
        return polyline(line, .006)

    def table(self, sign, deep=1.158, wide=None, reach=.125, step=.005, ground=None):
        """Marches outwards from the roll line over the jacket. Gives a map from
        (length, distance) on the flat pattern to the surface."""
        ground = ground or self.jacket
        line, s = self.roll(sign, deep, wide)
        along = unit(np.gradient(line, axis=0))
        at, n, w = ground.near(line)
        out = unit(np.cross(along, n) * -sign)
        # Outwards means away from the opening.
        flip = np.where((out * [sign, 0, 0]).sum(1) + (out * [0, -.4, .5]).sum(1) < 0, -1, 1)[:, None]
        out = out * flip
        for _ in range(8):
            out[1:-1] = unit(out[:-2] + 2 * out[1:-1] + out[2:])
        rows_p, rows_n, rows_w = [line * .35 + at * .65], [n], [w]
        p, d = at, out
        for _ in range(int(reach / step)):
            goal, n, w = ground.near(p + d * step)
            d = unit(d - (d * n).sum(1, keepdims=True) * n)
            p = goal
            rows_p.append(p)
            rows_n.append(n)
            rows_w.append(w)
        P, N, W = (np.stack(r, 1) for r in (rows_p, rows_n, rows_w))
        from scipy.ndimage import gaussian_filter1d
        P = gaussian_filter1d(gaussian_filter1d(P, 2.6, axis=0, mode="nearest"), .9, axis=1, mode="nearest")
        N = unit(gaussian_filter1d(gaussian_filter1d(N, 4.0, axis=0, mode="nearest"), 1.6, axis=1, mode="nearest"))
        W = gaussian_filter1d(W, 2.0, axis=0, mode="nearest")

        def spread(flat):
            i = np.clip(flat[:, 0] / (s[1] - s[0]), 0, len(s) - 1.001)
            j = np.clip(flat[:, 1] / step, 0, P.shape[1] - 1.001)
            a, b = i.astype(int), j.astype(int)
            u, v = (i - a)[:, None], (j - b)[:, None]
            mix = lambda t: (t[a, b] * (1 - u) + t[a + 1, b] * u) * (1 - v) + (t[a, b + 1] * (1 - u) + t[a + 1, b + 1] * u) * v
            return mix(P), unit(mix(N)), mix(W)
        return spread, s[-1]

    CUTS = {
        # The flat pattern: length along the roll line, distance from it.
        "notch": {"lapel": [(0, 0), (.05, .024), (.13, .054), (.22, .074), (.292, .084), (.318, .040), (.326, .0)],
            "collar": [(.3265, 0), (.3190, .0385), (.350, .0560), (.385, .0500), (.430, .0440), (None, .0400), (None, 0)]},
        "peak": {"lapel": [(0, 0), (.05, .028), (.13, .062), (.215, .084), (.268, .095), (.362, .108), (.326, .050), (.330, .0)],
            "collar": [(.3315, 0), (.3300, .0480), (.352, .0560), (.385, .0500), (.430, .0440), (None, .0400), (None, 0)]},
        "shawl": {"lapel": [(0, 0), (.04, .026), (.11, .050), (.19, .064), (.27, .067), (.34, .061), (.40, .052), (.45, .046), (None, .0420), (None, 0)]},
    }

    def lapels(self, cutting, code=LAPEL, starts=((-1, 1.158, None), (1, 1.158, None)), ground=None):
        out = None
        for sign, deep, wide in starts:
            spread, long = self.table(sign, deep, wide, ground=ground)
            for name, pattern in self.CUTS[cutting].items():
                poly = [(long if a is None else a, b) for a, b in pattern]
                # The cloth rolls softly out of the front near the fold.
                lift = lambda f: .0050 * np.exp(-(f[:, 1] / .016) ** 2) * np.clip(f[:, 0] / .05, 0, 1) + .0008
                piece = cut(poly, spread, code if name == "lapel" else code, lift=lift)
                piece.edge = np.maximum(piece.edge, 0)
                if name == "collar":
                    piece.code[:] = LAPEL
                    piece.art[:, 0] += 3.0      # the shader can keep the collar in plain cloth
                piece.v = piece.v + unit(export.vertex_normals(piece.v, export.triangles(piece.f))) * (.0012 if name == "collar" else 0)
                out = piece if out is None else out.plus(piece)
        return out

    # ---- shirt ----

    def chest(self, x, y, off):
        """A calm shirt front over the chest."""
        z = self.skin.front(x, y)
        return -.02 if z is None else z - off

    def front_of_shirt(self, slit=False):
        """`slit` leaves the upper buttons open."""
        half, ys = np.linspace(0, 1, 11), np.linspace(1.105, 1.552, 34)
        free = np.clip((ys - 1.405) * .40, 0, .054) if slit else np.zeros(len(ys))
        xs = np.linspace(-.105, .105, 19)
        from scipy.ndimage import gaussian_filter
        z = np.array([[self.chest(x, y, .0085) for x in xs] for y in ys])
        z = gaussian_filter(z, (2.4, 1.8), mode="nearest")
        # Never through the jacket in front of it.
        for i, y in enumerate(ys):
            for j, x in enumerate(xs):
                j_z = self.jacket.front(x, y)
                if j_z is not None:
                    z[i, j] = max(z[i, j], j_z + .006)
        z = gaussian_filter(z, (.7, .7), mode="nearest")
        X, Y = np.meshgrid(xs, ys)
        v = np.stack([X, Y, z], -1).reshape(-1, 3)
        n = len(xs)
        if slit:
            from scipy.interpolate import RegularGridInterpolator
            deep = RegularGridInterpolator((ys, xs), z, bounds_error=False, fill_value=None)
            v, f = [], []
            for side in (-1, 1):
                k = len(v)
                for y, a in zip(ys, free):
                    for h in half:
                        x = side * (a + (.105 - a) * h)
                        # The edges fold outwards a little.
                        curl = .006 * np.exp(-(h / .12) ** 2) * min(1, a / .012)
                        v.append([x, y, float(deep((y, x))) - curl])
                m = len(half)
                for r in range(len(ys) - 1):
                    f += [(k + r * m + c, k + r * m + c + 1, k + (r + 1) * m + c + 1, k + (r + 1) * m + c)[::side] for c in range(m - 1)]
            v = np.array(v)
            if np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])[2] > 0:
                f = [q[::-1] for q in f]
            w = self.torso(v)
            self.bib = Cloth(v, f, w)
            return v, f, w
        f = [(r * n + c, r * n + c + 1, (r + 1) * n + c + 1, (r + 1) * n + c) for r in range(len(ys) - 1) for c in range(n - 1)]
        w = self.torso(v)
        if np.cross(v[f[0][1]] - v[f[0][0]], v[f[0][2]] - v[f[0][0]])[2] > 0:
            f = [q[::-1] for q in f]
        self.bib = Cloth(v, f, w)
        return v, f, w

    def torso(self, v):
        """Weights of the jacket nearby, without the arms."""
        w = self.jacket.near(v)[2].copy()
        for side in ("Left", "Right"):
            for k in ("UpperArm", "LowerArm", "Hand"):
                w[:, BONES.index(side + k)] = 0
        return w / w.sum(1, keepdims=True)

    def neck_ring(self, at, height, off):
        """Points round the neck, 0 in front, on a plane that rises to the back."""
        out = []
        for a in at:
            d = np.array([np.sin(a), 0, -np.cos(a)])
            back = .5 - .5 * np.cos(a)
            c = np.array([0, height + .046 * back, -.012 + .010 * back])
            hit = self.skin.tree.ray_cast(Vector(c + d * .25), Vector(-d), .25)
            p = np.array(hit[0]) if hit[0] is not None else c + d * .065
            out.append(p + d * off)
        out = np.array(out)
        for _ in range(5):
            out[1:-1] = .25 * out[:-2] + .5 * out[1:-1] + .25 * out[2:]
        return out

    def collar(self, opened):
        """Stand and leaf. The open one lies flatter and leaves the throat free."""
        gap = .34 if opened else .045
        at = np.linspace(gap, 2 * np.pi - gap, 45)
        ring = self.neck_ring(at, 1.532, .0040)
        out = np.stack([np.sin(at), np.zeros_like(at), -np.cos(at)], -1)
        up = np.array([0, 1., 0])
        near_front = np.clip(1 - np.minimum(at, 2 * np.pi - at) / 1.15, 0, 1) ** 1.15
        side = np.sign(np.sin(at))[:, None]
        tall = .034 - .006 * near_front - (.004 if opened else 0) * near_front
        lean = .0020 + (.010 if opened else .002) * near_front
        fold = ring + up * tall[:, None] + out * lean[:, None]
        rows = [ring - up * .010, ring + up * (tall * .5)[:, None] + out * (lean * .5)[:, None], fold, fold + out * .0035 + up * .0012]
        reach = .040 + (.034 if opened else .031) * near_front
        spread = (.55 if opened else .42) * near_front
        for t in (.25, .5, .75, 1.0):
            p = fold + out * (.0062 + .0085 * t)[:, None] if False else fold + out * (.0060 + .0075 * t)
            p = p - up * (reach * t)[:, None] + side * np.array([1., 0, 0]) * (spread * reach * t)[:, None]
            # The points lie on the shirt.
            low = self.bib.near(p)
            z = low[0][:, 2] - .0055
            down = np.clip((1.560 - p[:, 1]) / .045, 0, 1) * np.clip(near_front / .12, 0, 1)
            p[:, 2] += (np.minimum(p[:, 2], z) - p[:, 2]) * down
            rows.append(p)
        m = len(at)
        v = np.concatenate(rows)
        f = [(r * m + k, r * m + k + 1, (r + 1) * m + k + 1, (r + 1) * m + k) for r in range(len(rows) - 1) for k in range(m - 1)]
        art = np.concatenate([np.stack([(at - np.pi) * .07 + 2.0, np.full(m, 2.0 + r * .008)], -1) for r in range(len(rows))])
        edge = np.concatenate([np.full(m, 1. if r in (3, len(rows) - 1) else 0) for r in range(len(rows))])
        w = np.zeros((len(v), len(BONES)))
        w[:, BONES.index("Chest")] = .62
        w[:, BONES.index("Neck")] = .38
        piece = Piece(v, f, w, art, SHIRT, edge)
        c = ring.mean(0)
        q = f[2 * (m - 1) + m // 2]
        # Leaf faces outwards at the back.
        q = f[(len(rows) - 2) * (m - 1) + m // 2]
        if np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]]) @ (v[q[0]] - c) < 0:
            piece.f = [q[::-1] for q in piece.f]
        return piece

    def shirt(self, opened):
        v, f, w = self.front_of_shirt(opened)
        bib = Piece(v, f, w, v[:, :2], SHIRT)
        return bib.plus(self.collar(opened))

    def tee(self):
        """A plain crew neck."""
        v, f, w = self.front_of_shirt()
        bib = Piece(v, f, w, v[:, :2], TEE)
        at = np.linspace(0, 2 * np.pi, 41)
        rows = [self.neck_ring(at, 1.512, o) + np.array([0, h, 0]) for o, h in ((.0015, -.012), (.0075, -.010), (.0085, .002), (.0065, .010), (.0025, .0115), (.0005, .004))]
        for r in rows:
            r[-1] = r[0] = (r[0] + r[-1]) * .5
        m = len(at)
        rv = np.concatenate(rows)
        rf = [(r * m + k, r * m + k + 1, (r + 1) * m + k + 1, (r + 1) * m + k) for r in range(len(rows) - 1) for k in range(m - 1)]
        rw = np.zeros((len(rv), len(BONES)))
        rw[:, BONES.index("Chest")], rw[:, BONES.index("Neck")] = .7, .3
        c = rows[0].mean(0)
        q = rf[m + m // 4]
        if np.cross(rv[q[1]] - rv[q[0]], rv[q[2]] - rv[q[0]]) @ (rv[q[0]] - c) < 0:
            rf = [q[::-1] for q in rf]
        return bib.plus(Piece(rv, rf, rw, np.concatenate([np.stack([at * .07, np.full(m, 2 + r * .01)], -1) for r in range(len(rows))]), TEE, np.concatenate([np.full(m, .6 if r in (1, 4) else 0) for r in range(len(rows))])))

    def throat(self):
        """Skin below the head for an open collar."""
        b = self.body
        n = b.count
        keep = (np.abs(b.verts[:n, 0]) < .085) & (b.verts[:n, 1] > 1.37) & (b.verts[:n, 1] < 1.585) & (b.verts[:n, 2] < -.02)
        faces = [q for q in b.faces if max(q) < n and all(keep[i] for i in q)]
        used = sorted({i for q in faces for i in q})
        at = {k: i for i, k in enumerate(used)}
        return Piece(b.verts[used] - self.skin.n[used] * .0008, [tuple(at[i] for i in q) for q in faces], b.weights[used], b.verts[used][:, :2], SKIN)

    # ---- neckwear ----

    def tie(self):
        """A long tie with a half Windsor knot, over the shirt."""
        front = lambda x, y: self.bib.near(np.array([[x, y, -.15]]))[0][0]
        blade, art, edge = [], [], []
        ys = np.linspace(1.503, 1.090, 46)
        ribs = np.linspace(-1, 1, 11)
        centre = np.array([self.bib.near([[0, y, -.2]])[0][0][2] for y in ys])
        from scipy.ndimage import gaussian_filter1d
        centre = gaussian_filter1d(centre, 3, mode="nearest")
        for y, z in zip(ys, centre):
            t = (1.503 - y) / .413
            half = .0135 + .0255 * np.clip(t / .72, 0, 1) ** .9
            dimple = np.exp(-(t / .10) ** 2)
            for r in ribs:
                x = r * half
                bulge = .0082 * (1 - np.abs(r) ** 3.2) - .0052 * dimple * np.exp(-(r / .30) ** 2)
                blade.append([x, y, z - .0035 - bulge])
                art.append([x, y])
                edge.append(1. if abs(r) == 1 else 0)
        m = len(ribs)
        f = [(r * m + k, r * m + k + 1, (r + 1) * m + k + 1, (r + 1) * m + k) for r in range(len(ys) - 1) for k in range(m - 1)]
        v = np.array(blade)
        # The lower end is tucked behind the closed jacket.
        for p in v:
            if p[1] < 1.24:
                hidden = self.depth(p[0], p[1]) + .007
                p[2] = max(p[2], hidden) if self.jacket.front(p[0], p[1]) is not None or p[1] < 1.175 else p[2]
        piece = Piece(v, f, self.torso(v), art, TIE, np.array(edge))
        # The knot: a soft wedge, wider at the top.
        kv, ka = [], []
        rows = 9
        sides = 18
        z0 = self.bib.near([[0, 1.515, -.2]])[0][0][2]
        for r in range(rows):
            t = r / (rows - 1)
            y = 1.494 + .046 * t
            half = .0125 + .0085 * t ** .8
            deep = .0105 + .0030 * np.sin(t * np.pi)
            pinch = np.clip(np.sin(np.clip(t * 1.08, 0, 1) * np.pi), 0, 1) ** .28
            for s in range(sides):
                a = 2 * np.pi * s / sides
                c, d = np.cos(a), np.sin(a)
                kv.append([np.sign(c) * abs(c) ** .75 * half * (.75 + .25 * pinch), y + .004 * abs(c) * t, z0 - .0065 + .012 * t - np.sign(d) * abs(d) ** .8 * deep * (.62 + .38 * pinch)])
                ka.append([c * half + (y - 1.5) * .55, y * .85 + c * half * .55])
        kf = [(r * sides + s, r * sides + (s + 1) % sides, (r + 1) * sides + (s + 1) % sides, (r + 1) * sides + s) for r in range(rows - 1) for s in range(sides)]
        kf += [tuple(range(sides)), tuple((rows - 1) * sides + s for s in reversed(range(sides)))]
        kv = np.array(kv)
        c = kv.mean(0)
        q = kf[4 * sides + sides // 4]
        if np.cross(kv[q[1]] - kv[q[0]], kv[q[2]] - kv[q[0]]) @ (kv[q[0]] - c) < 0:
            kf = [q[::-1] for q in kf]
        knot = Piece(kv, kf, self.torso(kv), ka, TIE)
        q = piece.f[5]
        if np.cross(piece.v[q[1]] - piece.v[q[0]], piece.v[q[2]] - piece.v[q[0]])[2] > 0:
            piece.f = [q[::-1] for q in piece.f]
        return piece.plus(knot)

    # ---- details on the front ----

    def onto(self, off=.0):
        def spread(flat):
            out = []
            for x, y in flat:
                out.append([x, y, self.depth(x, y)])
            _, n, w = self.jacket.near(out)
            return np.array(out) + n * off, n, w
        return spread

    def square(self):
        """A folded handkerchief and the welt of the breast pocket."""
        y = lambda x: 1.306 + (x - .070) * .13      # the pocket sits on the player's left
        s = -1
        band = [(s * .070, y(.070) - .011), (s * .158, y(.158) - .011), (s * .158, y(.158) + .010), (s * .070, y(.070) + .010)]
        welt = cut(band, self.onto(), CLOTH, thick=.0022, corner=.002)
        fold = [(s * .078, y(.078) + .0092), (s * .150, y(.150) + .0092), (s * .150, y(.150) + .021), (s * .078, y(.078) + .021)]
        cloth = cut(fold, self.onto(), SQUARE, thick=.0016, corner=.0015)
        return welt.plus(cloth)

    def double(self):
        """The overlapping front of a double-breasted jacket with six buttons and
        its own peak lapels. The left front crosses over to the player's right."""
        from scipy.interpolate import RegularGridInterpolator
        from scipy.ndimage import gaussian_filter
        xs, ys = np.linspace(-.17, .17, 69), np.linspace(.895, 1.36, 94)
        z = np.array([[self.depth(x, y) for x in xs] for y in ys])
        # Hard over the closing, soft at the sides where it meets the jacket.
        calm = gaussian_filter(z, (3.5, 4.5), mode="nearest")
        far = np.clip((np.abs(xs) - .10) / .05, 0, 1)
        z = np.minimum(calm, z * .5 + calm * .5) * (1 - far) + z * far
        deep = RegularGridInterpolator((ys, xs), z, bounds_error=False, fill_value=None)
        slope = [RegularGridInterpolator((ys, xs), g, bounds_error=False, fill_value=None) for g in np.gradient(z, ys, xs)]
        outline = [(-.040, 1.300), (-.030, 1.262), (-.002, 1.222), (.036, 1.184), (.071, 1.152), (.074, 1.06), (.074, .912), (-.030, .905), (-.040, 1.0)]
        outline = np.array(outline)

        class Front:
            """The crossed front below, the jacket above."""
            @staticmethod
            def near(points):
                points = np.atleast_2d(points)
                at, n, w = self.jacket.near(points)
                q = points[:, [1, 0]]
                p = np.stack([points[:, 0], points[:, 1], deep(q)], -1)
                m = unit(np.stack([slope[1](q), slope[0](q), -np.ones(len(q))], -1))
                over = np.where(inside(outline, points[:, :2]), 1, np.clip(1 - away(outline, points[:, :2]) / .012, 0, 1))
                p = p + m * (.0046 * over)[:, None]
                low = np.clip((1.335 - points[:, 1]) / .06, 0, 1) * np.clip((.165 - np.abs(points[:, 0])) / .04, 0, 1)
                low = low[:, None]
                return at * (1 - low) + p * low, unit(n * (1 - low) + m * low), self.torso(at) * low + w * (1 - low)

        def lay(flat):
            q = flat[:, ::-1]
            p = np.stack([flat[:, 0], flat[:, 1], deep(q)], -1)
            return p, unit(np.stack([slope[1](q), slope[0](q), -np.ones(len(q))], -1)), self.torso(p)
        out = cut(outline, lay, CLOTH, thick=.0042, corner=.005)
        out = out.plus(self.lapels("peak", starts=((-1, 1.152, -.066),), ground=Front)).plus(self.lapels("peak", starts=((1, 1.205, None),)))
        for y, x in ((1.118, .047), (1.022, .047), (1.226, .104)):
            for side in (-1, 1):
                q, n, w = Front.near([[x * side, y, float(deep((y, x * side)))]])
                out = out.plus(disc(q[0], n[0], w[0], .0108, BUTTON))
        return out

    def shoes(self):
        p = Proxy(os.path.join(self.pack, "clothes/shoes04/shoes04.mhclo"))
        v = self.body.place(p.fit(self.raw))
        w = np.einsum("nk,nkd->nd", np.abs(p.bary), self.body.weights[p.ids])
        w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
        # Socks end under the trousers.
        faces = [tuple(q) for q in p.faces if v[list(q), 1].max() < .155]
        used = sorted({i for q in faces for i in q})
        at = {k: i for i, k in enumerate(used)}
        out = Piece(v[used], [tuple(at[i] for i in q) for q in faces], w[used], v[used][:, [0, 2]], SHOE)
        out.code = np.where(out.v[:, 1] < .016, SOLE, SHOE).astype(float)
        out.edge = np.clip((out.v[:, 1] - .095) / .01, 0, 1)
        return out


def write(writer, name, piece, scene):
    tri = export.triangles(piece.f)
    n = getattr(piece, "n", None)
    if n is None:
        n = export.vertex_normals(piece.v, tri)
    ao = export.occlusion(piece.v + n * .001, n, scene, rays=36, reach=.10)
    colour = np.stack([piece.code / 20, ao, piece.edge, np.ones(len(ao))], -1)
    writer.mesh(name, piece.v, n, tri, piece.art, None, colour, piece.w)
    # The weave takes its direction from the pattern itself.
    del writer.meta[name]["tangent"]


def pieces(t):
    out = {"suit": t.garment()}
    out["suit_shirt"] = t.shirt(False)
    out["suit_open"] = t.shirt(True)
    out["suit_tee"] = t.tee()
    out["suit_throat"] = t.throat()
    for name in t.CUTS:
        out["suit_" + name] = t.lapels(name)
    out["suit_tie"] = t.tie()
    out["suit_square"] = t.square()
    out["suit_double"] = t.double()
    out["suit_shoes"] = t.shoes()
    return out


def main():
    data, pack, work = sys.argv[1:4]
    os.makedirs(work, exist_ok=True)
    t = Tailor(data, pack)
    parts = pieces(t)
    import pickle
    with open(os.path.join(work, "suit.pkl"), "wb") as f:
        pickle.dump({k: (p.v, p.f, p.code) for k, p in parts.items()}, f)
    if "look" in sys.argv:
        return
    writer = export.Writer(work)
    whole = [(p.v, export.triangles(p.f)) for k, p in parts.items() if k in ("suit", "suit_shirt", "suit_notch")]
    for name, piece in parts.items():
        write(writer, name, piece, whole if name in ("suit", "suit_shirt", "suit_notch") else whole + [(piece.v, export.triangles(piece.f))])
    writer.close({"bones": BONES, "at": {k: v.tolist() for k, v in t.body.at.items()}, "rot": {k: v.T.tolist() for k, v in t.body.rot.items()}})


if __name__ == "__main__":
    main()
