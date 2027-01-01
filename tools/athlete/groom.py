"""Grows every hairstyle strand by strand and writes art/athlete/groom.bin and
art/athlete/groom.png. Run it from the repository:

    python tools/athlete/groom.py <folder with face0.txt and head0.txt> [style ...]

They are the head as the game loads it, close and light, written by tools/dump_head.gd. A style is a
set of rules: where strands stand, how long they are, which way they are combed, how
far they rise and how they curl. Each strand becomes a narrow strip that carries the
picture of a few dozen hairs. The game builds meshes from the strips, a dense one for
portraits and a light one for matches (world/groom.gd)."""
import struct, sys, zlib
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

JOINT = np.array([0.0, 1.664853, -0.049658])	# skull joint of the game
BOX = .56	# metres covered by a stored coordinate, from -.28 to .28 around the joint
TALL, WIDE, COLUMNS = 512, 1024, 8
GRAIN = 8	# steps in which points are stored, .07 millimetres: finer than a hair is thick, and the file is a fifth smaller


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


class Head:
    """Scalp with hairline, and the distance to the skin in every direction."""

    def __init__(self, path):
        verts, faces = [], []
        for line in open(path):
            p = line.split()
            (verts if p[0] == "v" else faces).append([float(x) for x in p[1:]])
        v, f = np.array(verts), np.array(faces, int)
        self.p, self.n = v[:, :3] - JOINT, v[:, 3:6]
        self.edge = (v[:, 7] - .5) * .05
        self.f = f
        self.mid = np.array([0, .066, .008])
        self._rays()
        self._line = None

    def hairline(self, p):
        """Metres from the line where hair begins, see hairline.py."""
        if self._line is None:
            from hairline import Hairline
            self._line = Hairline(self)
        return self._line(p)

    def _rays(self):
        """Distance from the middle to the skin, without the ears."""
        a, b, c = (self.p[self.f[:, k]] - self.mid for k in range(3))
        centre = (a + b + c) / 3 + self.mid
        keep = (np.abs(centre[:, 0]) < .0755) & (centre[:, 1] > -.075)
        a, b, c = a[keep], b[keep], c[keep]
        nt, np_ = 90, 180
        th = np.linspace(0, np.pi, nt)
        ph = np.linspace(-np.pi, np.pi, np_)
        T, P = np.meshgrid(th, ph, indexing="ij")
        d = np.stack([np.sin(T) * np.sin(P), np.cos(T), -np.sin(T) * np.cos(P)], -1).reshape(-1, 3)
        e1, e2 = b - a, c - a
        far = np.zeros(len(d))
        for s in range(0, len(d), 400):
            q = d[s:s + 400, None]
            h = np.cross(q, e2[None])
            det = (e1[None] * h).sum(-1)
            inv = 1 / np.where(np.abs(det) < 1e-12, 1e-12, det)
            u = -(a[None] * h).sum(-1) * inv
            w = np.cross(-a, e1)[None]
            v = (q * w).sum(-1) * inv
            t = (e2[None] * w).sum(-1) * inv
            t = np.where((u >= -1e-4) & (v >= -1e-4) & (u + v <= 1.0002) & (t > .02), t, 0)
            far[s:s + 400] = t.max(1)
        far = far.reshape(nt, np_)
        hole = far <= 0
        if hole.any():
            grid = np.argwhere(~hole)
            far[hole] = far[~hole][cKDTree(grid).query(np.argwhere(hole))[1]]
        self.far = gaussian_filter(far, 1.0, mode=("nearest", "wrap"))

    def reach(self, p):
        """Direction from the middle, own distance and distance of the skin there."""
        q = p - self.mid
        r = np.linalg.norm(q, axis=-1)
        d = q / np.maximum(r, 1e-9)[..., None]
        th = np.arccos(np.clip(d[..., 1], -1, 1)) / np.pi * 89
        ph = (np.arctan2(d[..., 0], -d[..., 2]) + np.pi) / (2 * np.pi) * 179
        return d, r, map_coordinates(self.far, [th, ph], order=1, mode="nearest")

    def roots(self, count, rng, weight, inside):
        """Evenly spread places on the scalp with normals and hairline distance."""
        tri = self.f[(self.hairline(self.p)[self.f].max(1) > -.012) & (self.p[self.f][..., 1].max(1) > -.09)]
        a, b, c = self.p[tri[:, 0]], self.p[tri[:, 1]], self.p[tri[:, 2]]
        area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
        many = count * 14
        pick = rng.choice(len(tri), many, p=area / area.sum())
        u, v = rng.random(many), rng.random(many)
        flip = u + v > 1
        u[flip], v[flip] = 1 - u[flip], 1 - v[flip]
        w = np.stack([1 - u - v, u, v], -1)
        pos = (self.p[tri[pick]] * w[..., None]).sum(1)
        nor = unit((self.n[tri[pick]] * w[..., None]).sum(1))
        edge = line(pos, self.hairline(pos))
        _, r, skin = self.reach(pos)
        edge = np.where(np.abs(r - skin) < .005, edge, -1)	# not on the ears
        temple = np.exp(-((np.abs(pos[:, 0]) - .052) / .016) ** 2 - ((pos[:, 1] - .098) / .026) ** 2) * smooth(-.015, -.035, pos[:, 2])
        ok = edge > inside + rng.normal(0, .0012, many) + np.abs(rng.normal(0, .0022, many)) * smooth(-.040, -.075, pos[:, 2]) + .0045 * temple
        pos, nor, edge = pos[ok], nor[ok], edge[ok]
        want = weight(pos, edge)
        ok = rng.random(len(pos)) < want
        pos, nor, edge = pos[ok], nor[ok], edge[ok]
        # Thin the crowd to an even spread: drop whoever stands closest to a neighbour.
        while len(pos) > count:
            near = cKDTree(pos).query(pos, k=2)[0][:, 1] * np.sqrt(np.clip(weight(pos, edge), .05, 1))
            drop = min(len(pos) - count, max(1, len(pos) // 6))
            order = np.argsort(near + rng.random(len(near)) * 1e-5)
            keep = np.ones(len(pos), bool)
            keep[order[:drop]] = False
            pos, nor, edge = pos[keep], nor[keep], edge[keep]
        return pos, nor, edge


def line(p, edge, recede=0.0):
    """A hairline as people have it: rounded at the temples, uneven by a millimetre or
    two, a hint of a peak in the middle. `edge` is the distance from hairline.py."""
    x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
    front = smooth(-.045, -.080, z)
    corner = np.exp(-((x - .049) / .015) ** 2 - ((y - .104) / .020) ** 2)
    peak = np.exp(-(x / .012) ** 2)
    wild = .0011 * np.sin(p[..., 0] * 410 + 1.3) + .0008 * np.sin(p[..., 0] * 970) + .0007 * np.sin(y * 700 + p[..., 0] * 300)
    temple = smooth(.018, .050, x) * smooth(-.030, -.075, z) + .45 * smooth(-.055, -.085, z)
    return edge - front * (.0050 * corner - .0025 * peak) + wild - recede * temple * .034


# ---- the picture on the strips ----

def atlas(path):
    """Eight columns: three dense, two loose, one wispy, one with curls, one with coils.
    Red is the tone of a hair, green how much of it is there."""
    from PIL import Image
    rng = np.random.default_rng(5)
    step = WIDE // COLUMNS
    over = 3
    tone = np.zeros((TALL, WIDE * over))
    cover = np.zeros((TALL, WIDE * over))
    t = np.linspace(0, 1, TALL)
    xs = np.arange(step * over)
    kinds = [("dense", 62), ("dense", 62), ("dense", 54), ("loose", 34), ("loose", 30), ("wisp", 15), ("curl", 52), ("coil", 44)]
    for k, (kind, many) in enumerate(kinds):
        part_t = np.zeros((TALL, step * over))
        part_c = np.zeros((TALL, step * over))
        for h in range(many):
            u = rng.uniform(-1, 1)
            spread = {"dense": .86, "loose": .84, "wisp": .80, "curl": .70, "coil": .56}[kind]
            start = u * spread * rng.uniform(.80, 1)
            # Hairs of a lock lean towards its tip.
            pull = rng.uniform(.25, .70) if kind in ("dense", "loose") else rng.uniform(.1, .4)
            path_x = start * (1 - pull * t ** 1.6)
            path_x = path_x + rng.uniform(-.10, .10) * np.sin(t * rng.uniform(2, 5) + rng.uniform(0, 6))
            if kind == "curl":
                group = h // 8
                path_x += .24 * smooth(0, .15, t) * np.sin(t * 15 + group * 1.9 + rng.normal(0, .22))
            if kind == "coil":
                group = h // 5
                path_x += .40 * smooth(0, .10, t) * np.sin(t * 31 + group * 2.4 + rng.normal(0, .12))
            end = {"dense": rng.uniform(.62, 1.0), "loose": rng.uniform(.50, 1.0), "wisp": rng.uniform(.45, 1.0), "curl": rng.uniform(.70, 1.0), "coil": rng.uniform(.72, 1.0)}[kind]
            thick = rng.uniform(1.5, 2.6) * over / 3 * (.8 if kind == "wisp" else 1.5 if kind == "coil" else 1.15 if kind == "curl" else 1)
            wide = thick * np.clip((end - t) / .30, 0, 1) ** .55 * (.75 + .25 * smooth(0, .05, t))
            at = (path_x * .5 + .5) * step * over
            gap = np.abs(xs[None] - at[:, None])
            here = np.clip(wide[:, None] - gap + .5, 0, 1) * (t < end)[:, None]
            # Round hairs: light in the middle, dark at the rim, later ones on top.
            shade = np.clip(rng.normal(.55, .13), .22, .92) * (1 - .30 * np.clip(gap / np.maximum(wide[:, None], .3), 0, 1) ** 2)
            part_t = part_t * (1 - here) + shade * here
            part_c = np.maximum(part_c, here)
        s = np.s_[:, k * step * over:(k + 1) * step * over]
        tone[s], cover[s] = part_t, part_c
    shrink = lambda m: m.reshape(TALL, WIDE, over).mean(-1)
    c = shrink(cover)
    t2 = shrink(tone * (cover > 0)) / np.maximum(shrink((cover > 0).astype(float)), 1e-3)
    # Bleed the tone into empty places, so that smaller pictures have no dark rims.
    blur = gaussian_filter(np.where(c > .02, t2, 0), (6, 3)) / np.maximum(gaussian_filter((c > .02).astype(float), (6, 3)), 1e-3)
    t2 = np.where(c > .02, t2, np.where(blur > 0, blur, .5))
    out = np.stack([np.clip(t2, 0, 1), np.clip(c, 0, 1), np.zeros_like(c)], -1)
    Image.fromarray((out * 255 + .5).astype(np.uint8), "RGB").save(path, optimize=True)


# ---- growing ----

class Style:
    """Rules of a hairstyle. Functions get the place on the scalp relative to the joint."""

    def __init__(self, count, length, comb, lift=.25, layer=.008, width=.0085, drop=.15, wave=0.0, turns=2.0, stray=.10, columns=(0, 3), steps=5, inside=.0030,
                 weight=None, cling=1.0, taper=.35, clump=0.0, stiff=.5, shape=None, target=None, open_face=0.0, lean=.42, parted=None):
        self.__dict__.update(locals())
        # Many fine hairs make a hairline, few thick locks make a mask.
        self.weight = weight or (lambda p, e: 1 - .38 * smooth(.004, .014, e))


def side_length(top, side, back=None, low=.050, high=.105):
    """Longer on top, shorter at the sides, as a barber would cut it."""
    back = side if back is None else back
    def length(p):
        line_ = p[..., 1] + .30 * np.maximum(0, p[..., 2] - .01)
        around = side + (back - side) * smooth(.010, .050, p[..., 2])
        return around + (top - around) * smooth(low, high, line_)
    return length


def off_eyes(length, most):
    """No longer than this over the forehead."""
    return lambda p: np.minimum(length(p), most + .060 * smooth(-.062, -.020, p[..., 2]))


def comb(x=0.0, y=0.0, z=0.0, part=None, whorl=False, down=.0):
    """Which way hair is combed. `part` parts it at this place from left to right, `whorl`
    lets it turn around the crown and lie forward from there."""
    def way(p):
        out = np.zeros_like(p)
        out += np.array([x, y, z])
        if part is not None:
            out[..., 0] += np.tanh((p[..., 0] - part) / .006) * 1.0
        if whorl:
            crown = np.array([.012, .150, .050])
            q = p - crown
            away = unit(q * [1, .2, 1])
            turn = np.stack([-away[..., 2], np.zeros(len(p)), away[..., 0]], -1)
            near = np.exp(-(np.linalg.norm(q, axis=-1) / .045) ** 2)[..., None]
            out = out * (1 - .75 * near) + (away * .9 + turn * .55) * (.35 + .65 * near)
        out[..., 1] -= down + .9 * smooth(.095, .040, p[..., 1])
        return out
    return way


def grow(head, st, rng):
    pos, nor, edge = head.roots(st.count, rng, st.weight, st.inside)
    m = len(pos)
    length = st.length(pos) * rng.normal(1, .10, m).clip(.7, 1.3) * (.42 + .58 * smooth(0, .010, edge))
    flow = st.comb(pos) + rng.normal(0, st.stray, (m, 3))
    if st.clump > 0:
        # Neighbours are gathered into locks that share a direction.
        seats = pos[rng.choice(m, max(4, int(m / st.clump)), replace=False)]
        near = cKDTree(seats).query(pos)[1]
        lean = rng.normal(0, st.lean, (len(seats), 3))
        # Short hair keeps its direction, longer hair falls apart into locks.
        flow = flow + lean[near] * smooth(.004, .036, length)[:, None]
        aim = seats[near] - pos
    else: aim = np.zeros_like(pos)
    # Whoever stands at the parting belongs to one side of it from root to tip.
    side_ = np.where(np.abs(pos[:, 0]) > .002, np.sign(pos[:, 0]), np.where(rng.random(m) < .5, -1, 1))
    if st.open_face > 0: flow[:, 0] = np.where(np.abs(pos[:, 0]) < .014, np.maximum(.35, np.abs(flow[:, 0])) * side_, flow[:, 0])
    flow = flow - nor * (flow * nor).sum(-1, keepdims=True)
    flow = unit(flow)
    # Short sides: in front of the ear hair lies downwards, and around it none reaches the skin.
    x, y, z = np.abs(pos[:, 0]), pos[:, 1], pos[:, 2]
    short = smooth(.030, .018, length)
    beside = smooth(.054, .064, x) * smooth(.088, .068, y) * short
    length = length * (1 - .55 * smooth(.030, .044, x) * smooth(-.020, -.040, z) * smooth(.009, .002, edge) * short)
    length = length * (1 - beside) + np.minimum(length, .0040 + edge * .95) * beside
    burns = smooth(.074, .052, y) * smooth(.030, .008, z) * smooth(.050, .060, x) * short
    flow = unit(flow * (1 - burns)[:, None] + np.array([0, -1., .10]) * burns[:, None])
    lift = st.lift(pos) if callable(st.lift) else np.full(m, st.lift)
    layer = (st.layer(pos) if callable(st.layer) else np.full(m, st.layer)) * rng.uniform(.25, 1.0, m)
    drop = st.drop(pos) if callable(st.drop) else np.full(m, st.drop)
    if st.open_face > 0 or st.parted is not None:
        # Beside the parting hair lies flat and only rises further out. Otherwise one looks
        # under it from both sides and sees a bare strip.
        close = np.exp(-((pos[:, 0] - (st.parted or 0)) / .017) ** 2) * smooth(.060, .100, y)
        lift, layer = lift * (1 - .80 * close), layer * (1 - .72 * close)
    way = unit(nor * lift[:, None] + flow)
    path = [pos - nor * .0012]
    outs = [nor]
    steps = st.steps
    for s in range(steps):
        t = (s + 1) / steps
        here = path[-1]
        out = head.reach(here)[0]
        if st.target is None: out = unit(out * .6 + nor * .4 * (1 - t) + out * .4 * t)
        if st.target is not None:
            # Pulled tight towards a knot, along the skull.
            to = np.array(st.target) - here
            flow = unit(to + rng.normal(0, .0015, (m, 3)))
        along = flow - out * (flow * out).sum(-1, keepdims=True)
        way = unit(way * (st.stiff if st.target is None else .12) + along * (1 - (st.stiff if st.target is None else .12)) + np.array([0, -1., 0]) * (drop * t)[:, None] + out * (lift * .35 * (1 - 1.7 * t))[:, None])
        fall = np.ones(m)
        if st.open_face > 0:
            # From the parting over the temple first, then down.
            centre = smooth(.068, .052, np.abs(here[:, 0])) * smooth(-.015, -.045, here[:, 2]) * smooth(.060, .085, here[:, 1])
            over = np.stack([side_, np.full(m, .12), np.full(m, .55)], -1)
            over = unit(over - out * (over * out).sum(-1, keepdims=True))
            way = unit(way * (1 - centre * .92)[:, None] + over * (centre * .92)[:, None])
        p = here + way * (length / steps)[:, None]
        if st.clump > 0 and st.target is None: p = p + aim * .16 * t
        d, r, skin = head.reach(p)
        room = skin + .0010 + layer * np.minimum(1, t * 2.0) * st.cling
        low = (p[:, 1] > -.050)
        push = np.where((r < room) & low, room - r, 0)
        if st.target is not None:
            # Tight on the skull until the last bit in front of the knot.
            loose = smooth(.034, .012, np.linalg.norm(p - np.array(st.target), axis=-1))
            push = (room - r) * (1 - loose)
        p = p + d * push[:, None]
        if st.open_face > 0:
            # Long hair falls beside the face, not over it.
            ahead = smooth(-.040, -.062, p[:, 2]) * smooth(.100, .070, p[:, 1])
            want = (.0700 + layer * .6) * st.open_face
            p[:, 0] = np.where(ahead > 0, p[:, 0] + side_ * np.maximum(0, want - p[:, 0] * side_) * ahead, p[:, 0])
            p[:, 2] = p[:, 2] + ahead * st.open_face * .012
        # Below the ears hair rests on the neck and the collar.
        neck = ~low
        if neck.any():
            gap = p[neck] - np.array([0, 0, .020])
            gap[:, 1] = 0
            far = np.linalg.norm(gap, axis=-1)
            want = .064 + layer[neck] + .035 * smooth(-.09, -.17, p[neck, 1])
            p[neck] += gap / np.maximum(far, 1e-6)[:, None] * np.maximum(0, want - far)[:, None]
        path.append(p)
        outs.append(out)
    path, outs = np.stack(path, 1), np.stack(outs, 1)
    if st.shape is not None: path = st.shape(path, pos, rng)
    if st.wave > 0:
        t = np.linspace(0, 1, steps + 1)[None]
        phase = rng.uniform(0, 2 * np.pi, m)[:, None]
        if st.clump > 0: phase = rng.uniform(0, 2 * np.pi, len(seats))[near][:, None] + rng.normal(0, .3, (m, 1))
        along = unit(np.gradient(path, axis=1))
        side = unit(np.cross(along, outs))
        size = st.wave * smooth(0, .3, t)
        path = path + side * (np.sin(phase + t * st.turns * 2 * np.pi) * size)[..., None] + outs * ((np.cos(phase + t * st.turns * 2 * np.pi) * .6 + .4) * size)[..., None]
    width = st.width * rng.uniform(.75, 1.25, m) * (.36 + .64 * smooth(0, .010, edge)) * (.34 + .66 * smooth(.003, .016, length))	# no blocks in front of the ears
    column = rng.integers(st.columns[0], st.columns[1], m)
    # Single hairs stand at the hairline.
    column = np.where(edge < .0045, rng.integers(4, 6, m) if st.columns[1] <= 6 else column, column)
    high = np.clip(layer / max(1e-5, (st.layer(pos) if callable(st.layer) else np.full(m, st.layer)).max()), 0, 1)
    tone = .5 + (rng.random(m) - .5) * (.35 + .65 * smooth(.006, .030, length))
    ok = tidy(path) if st.open_face > 0 else np.ones(m, bool)
    ok &= (beside < .5) | (length > .0070) & (edge > .0060)	# what is shorter around the ear is painted
    return dict(path=path[ok], width=width[ok], column=column[ok], tone=tone[ok], high=high[ok], order=rng.permutation(int(ok.sum())), edge=edge[ok])


def tidy(path):
    """Sorts out long strands with kinks and those that hang into the face."""
    step = np.diff(path, axis=1)
    way = unit(step)
    kinks = ((way[:, 1:] * way[:, :-1]).sum(-1) < .45).sum(1)
    x, y, z = np.abs(path[:, 2:, 0]), path[:, 2:, 1], path[:, 2:, 2]
    face = ((x < .066) & (y > -.06) & (y < .090) & (z < -.050)).any(1)
    return (kinks < 2) & ~face


def locks(head, st, rng, guides, fan=.20, wave=0.0, turns=2.0, curl=0.0, steps=None):
    """Hair that falls in locks. A few strands are grown with the rules of the style, and
    everybody around them follows the nearest one, closer and closer towards its end."""
    import copy
    lead = copy.copy(st)
    lead.count, lead.clump, lead.wave, lead.stray = guides, 0.0, 0.0, st.stray
    g = grow(head, lead, rng)
    path, steps = g["path"], g["path"].shape[1] - 1
    n = len(path)
    t = np.linspace(0, 1, steps + 1)
    along = unit(np.gradient(path, axis=1))
    out = head.reach(path.reshape(-1, 3))[0].reshape(path.shape)
    side = unit(np.cross(along, out))
    up = unit(np.cross(side, along))
    size = np.linalg.norm(np.diff(path, axis=1), axis=-1).sum(1)
    beat = rng.uniform(0, 2 * np.pi, n)[:, None] + t[None] * turns * 2 * np.pi * (size / .15)[:, None]
    swing = wave * rng.uniform(.65, 1.25, n)[:, None] * smooth(.05, .40, t)[None]
    path = path + side * (np.sin(beat) * swing)[..., None] + up * (np.cos(beat) * swing * (.35 + .65 * curl))[..., None]
    pos, nor, edge = head.roots(st.count, rng, st.weight, st.inside)
    m = len(pos)
    # Both sides of a parting follow their own.
    half = lambda p: np.where(p[:, 0] >= (st.parted or 0), 1, -1)[:, None] * .05
    dist, near = cKDTree(np.hstack([path[:, 0], half(path[:, 0])])).query(np.hstack([pos, half(pos)]))
    away = pos - path[near, 0]
    # Across the lock they keep their place, along it they start where they stand.
    gather = 1 - (1 - fan) * smooth(.0, .62, t)
    mine = path[near] + away[:, None] * gather[None, :, None]
    ring = rng.normal(0, 1, (m, 2)) * .0016
    mine = mine + (side[near] * ring[:, :1, None] + up[near] * np.abs(ring[:, 1:, None])) * smooth(0, .3, t)[None, :, None]
    cut = rng.uniform(.86, 1.0, m)	# not all end together
    at = np.linspace(0, 1, steps + 1)[None] * cut[:, None] * steps
    k = np.minimum(at.astype(int), steps - 1)
    f = (at - k)[..., None]
    row = np.arange(m)[:, None]
    mine = mine[row, k] * (1 - f) + mine[row, k + 1] * f
    mine[:, 0] = pos - nor * .0012
    # None below the skin.
    d, r, skin = head.reach(mine.reshape(-1, 3))
    room = np.maximum(0, skin + .0012 + np.tile(t, m) * .002 - r) * (mine.reshape(-1, 3)[:, 1] > -.050)
    mine = (mine.reshape(-1, 3) + d * room[:, None]).reshape(mine.shape)
    lay = np.linalg.norm(ring, axis=1)
    column = rng.integers(st.columns[0], st.columns[1], m)
    column = np.where(edge < .0045, rng.integers(4, 6, m) if st.columns[1] <= 6 else column, column)
    tone = np.clip(.5 + (rng.random(n) - .5)[near] * .55 + rng.normal(0, .10, m), 0, 1)	# a lock has one tone
    width = st.width * rng.uniform(.75, 1.25, m) * (.36 + .64 * smooth(0, .010, edge))
    high = np.clip(.35 + g["high"][near] * .5 + lay / .0045 * .3, 0, 1)
    ok = tidy(mine) if st.open_face > 0 else np.ones(m, bool)
    return dict(path=mine[ok], width=width[ok], column=column[ok], tone=tone[ok], high=high[ok], order=rng.permutation(int(ok.sum())), edge=edge[ok])


# ---- beards ----

REACH = .050	# metres of a whisker that are stored; styles use the first part of it
BEND = 1.5	# points stand closer together near the skin


def load_head(path):
    verts, faces = [], []
    for row in open(path):
        p = row.split()
        (verts if p[0] == "v" else faces).append([float(x) for x in p[1:]])
    return np.array(verts), np.array(faces, int)


def seat(points, place, tris):
    """Closest triangle of a mesh for every point, and the weights of its corners."""
    near = cKDTree(place[tris].mean(1)).query(points, k=12)[1]
    best = np.full(len(points), 9.0)
    index, share = np.zeros((len(points), 3), int), np.zeros((len(points), 3))
    for k in range(near.shape[1]):
        t = tris[near[:, k]]
        a, b, c = place[t[:, 0]], place[t[:, 1]], place[t[:, 2]]
        e1, e2, q = b - a, c - a, points - a
        d11, d12, d22 = (e1 * e1).sum(-1), (e1 * e2).sum(-1), (e2 * e2).sum(-1)
        d1, d2 = (q * e1).sum(-1), (q * e2).sum(-1)
        det = np.maximum(d11 * d22 - d12 * d12, 1e-18)
        w = np.stack([np.zeros(len(q)), (d22 * d1 - d12 * d2) / det, (d11 * d2 - d12 * d1) / det], -1)
        w[:, 0] = 1 - w[:, 1] - w[:, 2]
        w = np.clip(w, 0, 1)
        w /= w.sum(-1, keepdims=True)
        gap = np.linalg.norm((place[t] * w[..., None]).sum(1) - points, axis=-1)
        ok = gap < best
        best[ok], index[ok], share[ok] = gap[ok], t[ok], w[ok]
    return index, share


def beard(folder, head, count, rng):
    """Whiskers wherever any style can have them. The game shortens each one by the style
    and by its place in head_fields.png, so all beards share these strips."""
    from PIL import Image
    chart = np.asarray(Image.open("art/athlete/head_fields.png")).astype(float) / 255
    wide = chart.shape[1] // 3

    def field(uv, tile):
        x, y = uv[:, 0] * wide - .5, uv[:, 1] * chart.shape[0] - .5
        return np.stack([map_coordinates(chart[:, tile * wide:(tile + 1) * wide, k], [y, x], order=1, mode="nearest") for k in range(4)], -1)

    v, f = load_head(folder + "/face0.txt")
    low, low_f = load_head(folder + "/head0.txt")
    p, n, uv = v[:, :3] - JOINT, v[:, 3:6], v[:, 10:12]
    tri = f[(uv[f][..., 0] < .7155).all(1) & (p[f][..., 1] < .060).all(1) & (v[f][..., 12] > .6).all(1)]
    size = np.linalg.norm(np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]]), axis=1)
    many = count * 30
    pick = rng.choice(len(tri), many, p=size / size.sum())
    a, b = rng.random(many), rng.random(many)
    flip = a + b > 1
    a[flip], b[flip] = 1 - a[flip], 1 - b[flip]
    w = np.stack([1 - a - b, a, b], -1)
    mix = lambda q: (q[tri[pick]] * w[..., None]).sum(1)
    at, pos, nor = mix(uv), mix(p), unit(mix(n))
    one, two, three = ((field(at, k) - .5) * .06 for k in range(3))
    inside = np.max([np.min([one[:, 0] + .006, one[:, 1], one[:, 2]], 0) + .002, np.minimum(one[:, 3] + .0004, two[:, 2] * 0 + 1), np.minimum(two[:, 0] + .002, one[:, 2]),
                     np.minimum(two[:, 1] + .001, one[:, 2]), two[:, 2], two[:, 3] + .004, three[:, 0] + .001], 0)
    ok = inside > .0002
    tache = np.clip(one[:, 3] / .004 + .5, 0, 1)[ok]
    pos, nor, at, tri_, w = pos[ok], nor[ok], at[ok], tri[pick][ok], w[ok]
    # The moustache needs finer and closer hairs.
    want = np.where(tache > .4, 1.0, .62)
    while len(pos) > count:
        near = cKDTree(pos).query(pos, k=2)[0][:, 1] * np.sqrt(want)
        order = np.argsort(near + rng.random(len(near)) * 1e-6)
        keep = np.ones(len(pos), bool)
        keep[order[:min(len(pos) - count, max(1, len(pos) // 6))]] = False
        pos, nor, at, tri_, w, tache, want = pos[keep], nor[keep], at[keep], tri_[keep], w[keep], tache[keep], want[keep]
    m = len(pos)
    x, y, z = pos.T
    # Down the cheeks and a little forward, over the chin, from the nose to the corners of the mouth.
    chin = smooth(.032, .012, np.abs(x)) * smooth(-.030, -.050, y)
    flow = np.stack([x * 0, -np.ones(m), -.30 * smooth(-.06, -.02, z)], -1)
    flow[:, 0] -= np.sign(x) * .25 * smooth(.030, .060, np.abs(x)) * smooth(0, -.040, y)
    flow[:, 0] += x * 7 * chin
    lip = np.stack([np.sign(x) * (.25 + 34 * np.abs(x)), -np.ones(m), np.zeros(m)], -1)
    flow = flow * (1 - tache)[:, None] + unit(lip) * tache[:, None]
    beneath = smooth(-.35, -.85, nor[:, 1])
    flow = flow * (1 - beneath)[:, None] + np.stack([x * 4, -np.ones(m) * .2, -np.ones(m) * .8], -1) * beneath[:, None]
    seats = pos[rng.choice(m, m // 7, replace=False)]
    near = cKDTree(seats).query(pos)[1]
    flow = unit(flow) + rng.normal(0, .16, (len(seats), 3))[near] + rng.normal(0, .12, (m, 3))
    flow = unit(flow - nor * (flow * nor).sum(-1, keepdims=True))
    lift = rng.uniform(.30, .62, m) * (1 - .35 * tache)
    way = unit(flow + nor * lift[:, None])
    layer = rng.random(m)
    steps = 8
    s = REACH * (np.arange(steps + 1) / steps) ** BEND
    path = [pos - nor * .0006]
    for k in range(steps):
        t = s[k + 1] / REACH
        # Long whiskers hang, the outer ones further away from the chin.
        hang = np.stack([-x * 3.0 * chin * t, -np.ones(m), -.42 * (1 - t) * (.2 + layer) * smooth(-.02, -.06, z)], -1)
        way = unit(way + hang * (.30 + 1.1 * t) * (s[k + 1] - s[k]) / .008 * .55)
        path.append(path[-1] + way * (s[k + 1] - s[k]))
        d, r, skin = head.reach(path[-1])
        above = path[-1][:, 1] > -.070
        path[-1] += d * np.where(above, np.maximum(0, skin + .0006 + .10 * s[k + 1] * layer - r), 0)[:, None]
    move = [(v[:, 13 + 3 * k:16 + 3 * k][tri_] * w[..., None]).sum(1) for k in range(3)]
    order = rng.permutation(m)
    near_i, near_w = seat(pos, low[:, :3] - JOINT, low_f)
    return dict(path=np.stack(path, 1), width=np.where(tache > .4, .0021, .0030) * rng.uniform(.75, 1.25, m), column=np.where(tache > .4, rng.integers(4, 6, m), rng.integers(2, 6, m)), tone=rng.random(m), high=.35 + .65 * layer,
                order=order, kind=4, at=at, move=move, seats=[(tri_, w), (near_i, near_w)])


def store(parts):
    """Strips of one style as pixels, one column for each strip, in random order so that
    the game can take the first third for a light version. Two pixels hold a point: x and
    y with sixteen bits each, then z and, for the root, the distance to the hairline. The
    last row has width, column of the picture, tone and height above the skin."""
    out = struct.pack("<B", len(parts))
    for g in parts:
        o = g["order"]
        path = g["path"][o]
        m, s = path.shape[:2]
        q = np.clip(np.round((path / BOX + .5) * 65535 / GRAIN) * GRAIN, 0, 65535 // GRAIN * GRAIN).astype(np.uint16)
        pix = np.zeros((2 * s + 1, m, 4), np.uint8)
        for k in range(s):
            pix[2 * k, :, 0], pix[2 * k, :, 1] = q[:, k, 0] >> 8, q[:, k, 0] & 255
            pix[2 * k, :, 2], pix[2 * k, :, 3] = q[:, k, 1] >> 8, q[:, k, 1] & 255
            pix[2 * k + 1, :, 0], pix[2 * k + 1, :, 1] = q[:, k, 2] >> 8, q[:, k, 2] & 255
        pix[1, :, 2] = np.clip(g.get("edge", np.full(m, .03))[o] / .03 * 255, 0, 255)
        pix[2 * s] = np.stack([np.clip(g["width"][o] * 1e4, 0, 255), g["column"][o] * 16, g["tone"][o] * 255, np.clip(g["high"][o], 0, 1) * 255], -1).astype(np.uint8)
        out += struct.pack("<HBB", m, s, int(g.get("kind", 0))) + pix.tobytes()
        if g.get("kind", 0) == 4:
            # A beard also keeps where it is in the pictures, its moves with the face, and
            # its triangle in both meshes of the head.
            more = np.zeros((7, m, 4), np.uint8)
            u = np.clip(np.round(g["at"][o] * 65535), 0, 65535).astype(np.uint16)
            more[0] = np.stack([u[:, 0] >> 8, u[:, 0] & 255, u[:, 1] >> 8, u[:, 1] & 255], -1)
            for k, move in enumerate(g["move"]):
                q = np.clip(np.round((move[o] / BOX + .5) * 65535), 0, 65535).astype(np.uint16)
                more[1 + 2 * k] = np.stack([q[:, 0] >> 8, q[:, 0] & 255, q[:, 1] >> 8, q[:, 1] & 255], -1)
                more[2 + 2 * k, :, 0], more[2 + 2 * k, :, 1] = q[:, 2] >> 8, q[:, 2] & 255
            out += more.tobytes()
            for index, share in g["seats"]:
                out += index[o].astype("<u2").tobytes() + np.round(share[o, 1:] * 65535).astype("<u2").tobytes()
    return out


# ---- the styles ----

def top_only(low=.075, high=.100, rest=.0):
    """Strands on the crown, few or none below. The skin carries the fade."""
    def weight(p, e):
        line_ = p[..., 1] + .30 * np.maximum(0, p[..., 2] - .01)
        return (rest + (1 - rest) * smooth(low, high, line_)) * np.clip(.35 + e / .012, .35, 1)
    return weight


def raised(top, side, low=.07, high=.12):
    return lambda p: side + (top - side) * smooth(low, high, p[..., 1])


def front(p, a=-.030, b=-.075):
    return smooth(a, b, p[..., 2])


def quiff_way(p):
    # Up and back at the front, back on the crown, down and back at the sides.
    out = np.zeros_like(p)
    f = front(p)
    out[..., 2] = 1.0
    out[..., 0] = .25
    out[..., 1] = .9 * f - 1.0 * smooth(.095, .040, p[..., 1])
    return out


def curtain_way(p):
    out = np.zeros_like(p)
    f = front(p, .02, -.05)
    out[..., 0] = np.tanh(p[..., 0] / .005) * (.12 + .88 * f)	# at the back it falls straight
    out[..., 2] = -.55 * f + .55 * (1 - f)
    out[..., 1] = -.35 - .8 * smooth(.100, .050, p[..., 1])
    return out


def back_way(p):
    out = np.zeros_like(p)
    out[..., 2] = 1.0
    out[..., 1] = -.15 - .75 * smooth(.10, .04, p[..., 1])
    return out


def to_point(at):
    """Pulled to one place, for tails and knots."""
    def way(p):
        return unit(np.array(at) - p)
    return way


def tail(count, start, length, spread, rng, width=.010, wave=.002, steps=8, down=1.0, columns=(0, 3)):
    """A bundle of long strands from a knot, falling over the back of the neck."""
    a = rng.uniform(0, 2 * np.pi, count)
    r = np.sqrt(rng.random(count)) * .0145
    pos = np.array(start) + np.stack([np.cos(a) * r, np.sin(a) * r, np.zeros(count)], -1)
    way = unit(np.stack([np.cos(a) * .25, .30 + np.sin(a) * .2, np.ones(count)], -1))
    path = [pos]
    size = length * rng.uniform(.86, 1.05, count)
    for s in range(steps):
        t = (s + 1) / steps
        way = unit(way + np.array([0, -1.0 * down, -.20 * t]) * .62)
        p = path[-1] + way * (size / steps)[:, None]
        fan = spread * np.sin(np.pi * min(1, t * .85)) + .3
        centre_x = p[:, 0]
        p[:, 0] = centre_x * (1 + .06 * fan)
        gap = p - np.array([0, 0, .020])
        gap[:, 1] = 0
        far = np.linalg.norm(gap, axis=-1)
        want = np.where(p[:, 1] < -.03, .070, 0)
        p += gap / np.maximum(far, 1e-6)[:, None] * np.maximum(0, want - far)[:, None]
        path.append(p)
    path = np.stack(path, 1)
    t = np.linspace(0, 1, steps + 1)[None]
    path[..., 0] += np.sin(t * 9 + a[:, None]) * wave * t
    path[..., 2] += np.cos(t * 7 + a[:, None] * 2) * wave * t
    return dict(path=path, width=np.full(count, width) * rng.uniform(.8, 1.2, count), column=rng.integers(*columns, count), tone=rng.random(count), high=np.sqrt(rng.random(count)), order=rng.permutation(count), kind=1)


def knot(count, at, size, rng, tilt=.7):
    """A bun: strands wound around a ball."""
    parts = []
    steps = 7
    u0, v0 = rng.uniform(0, 2 * np.pi, count), np.arccos(rng.uniform(-.92, .92, count))
    lay = rng.uniform(.80, 1.08, count)
    t = np.linspace(0, 1, steps + 1)[None]
    u = u0[:, None] + t * rng.uniform(1.4, 2.4, count)[:, None]
    v = v0[:, None] + np.sin(t * np.pi) * rng.uniform(-.5, .5, count)[:, None]
    ball = np.stack([np.sin(v) * np.cos(u), np.cos(v) * .82, np.sin(v) * np.sin(u)], -1) * size * lay[:, None, None]
    c, s = np.cos(tilt), np.sin(tilt)
    ball = np.stack([ball[..., 0], ball[..., 1] * c - ball[..., 2] * s, ball[..., 1] * s + ball[..., 2] * c], -1)
    return dict(path=ball + np.array(at), width=np.full(count, .0105), column=rng.integers(0, 3, count), tone=rng.random(count), high=(lay - .8) / .28, order=rng.permutation(count), kind=1)


def tufts(head, count, radius, rng, length=.020, width=.017, weight=None, columns=(7, 8), inner=.0, middle=(0, .078, .014), jitter=.35, squash=None, layers=(.80, 1.0), roots=None):
    """Volume of small coils that stand away from the head: afros and curls."""
    pos, nor, edge = head.roots(count, rng, weight or (lambda p, e: np.clip(.45 + e / .010, .45, 1)), .0015)
    m = len(pos)
    d = unit(pos - np.array(middle))
    skin = np.linalg.norm(pos - np.array(middle), axis=-1)
    grown = radius(pos) if callable(radius) else np.full(m, radius)
    depth = rng.uniform(layers[0], layers[1], m)
    # Volume builds up over the first centimetre behind the hairline.
    grown = grown * (.25 + .75 * smooth(0, .014, edge))
    base = pos + d * np.maximum(0, grown * depth - length * .75)[:, None]
    way = unit(d + rng.normal(0, jitter, (m, 3)))
    if squash is not None: base = squash(base)
    path = np.stack([base + way * length * k for k in (0.0, .35, .70, 1.0)], 1)
    bend = np.cross(way, rng.normal(0, 1, (m, 3)))
    path = path + unit(bend)[:, None] * (np.array([0, .06, .14, .10]) * length)[None, :, None]
    if squash is not None: path = squash(path)
    return dict(path=path, width=np.full(m, width) * rng.uniform(.8, 1.2, m), column=rng.integers(*columns, m), tone=rng.random(m), high=(depth - layers[0]) / max(1e-3, layers[1] - layers[0]), order=rng.permutation(m), kind=2, edge=edge)


def tied(head, at, rng):
    """Locks pulled up to a knot, where their ends fall over each other."""
    at = np.array(at)
    spots = grid(head, .0125, rng)
    pos = np.array([p for p, _ in spots])
    nor = np.array([n for _, n in spots])
    m, steps, thick = len(pos), 9, .0042
    path = [pos - nor * .002]
    size = np.linalg.norm(pos - at, axis=-1) * 1.06
    for s in range(steps):
        here = path[-1]
        d = head.reach(here)[0]
        to = unit(at - here)
        way = unit(to - d * (to * d).sum(-1, keepdims=True) * .9)
        p = here + way * np.minimum(size / steps, np.linalg.norm(at - here, axis=-1))[:, None]
        d, r, skin = head.reach(p)
        loose = smooth(.030, .010, np.linalg.norm(p - at, axis=-1))
        p = p + d * ((skin + thick * 1.1 - r) * (1 - loose))[:, None]
        path.append(p)
    first = dict(path=np.stack(path, 1), width=np.full(m, thick * 2), column=np.zeros(m, int), tone=rng.random(m), high=rng.uniform(.4, 1, m), order=np.arange(m), kind=3)
    n, steps = 46, 9
    a = rng.uniform(0, 2 * np.pi, n)
    up = rng.uniform(.5, 1.5, n)
    way = unit(np.stack([np.cos(a), up, np.sin(a) + .25], -1))
    path = [at + np.stack([np.cos(a) * .006, np.full(n, .004), np.sin(a) * .006], -1)]
    length = rng.uniform(.060, .095, n)
    for s in range(steps):
        way = unit(way + np.array([0, -.55, .06]) * (.35 + s / steps))
        p = path[-1] + way * (length / steps)[:, None]
        d, r, skin = head.reach(p)
        p = p + d * np.maximum(0, skin + thick * 2.2 - r)[:, None]
        path.append(p)
    second = dict(path=np.stack(path, 1), width=np.full(n, thick * 2), column=np.zeros(n, int), tone=rng.random(n), high=rng.uniform(.5, 1, n), order=np.arange(n), kind=3)
    return [first, second]


def rows(head, rng, gather=None, count=13, thick=.0098, steps=17):
    """Braids that lie on the head in rows, from the hairline to the neck."""
    near = cKDTree(head.p)
    edge = lambda p: line(p, head.hairline(p))
    axis = np.array([0, .040, .004])
    paths = []
    for a in np.linspace(-1.42, 1.42, count):
        phi = np.linspace(.30, 3.75, 200)
        d = np.cos(phi)[:, None] * np.array([0, 0, -1.0]) + np.sin(phi)[:, None] * np.array([np.sin(a), np.cos(a), 0])
        # From the axis outwards until the skin is met.
        t = np.linspace(.04, .14, 160)
        q = axis + d[:, None] * t[None, :, None]
        _, r, skin = head.reach(q.reshape(-1, 3))
        out = (r > skin).reshape(200, 160).argmax(1)
        p = q[np.arange(200), out]
        ok = edge(p) > .0035
        ok &= (np.abs(p[:, 0]) < .0745)
        if ok.sum() < 30: continue
        first = ok.argmax()
        last = 199 - ok[::-1].argmax()
        p = p[first:last + 1]
        if gather is not None:
            pull = smooth(.55, 1.0, np.linspace(0, 1, len(p)))[:, None]
            p = p * (1 - pull) + np.array(gather) * pull
            d_, r, skin = head.reach(p)
            p = p + d_ * np.maximum(0, skin + .001 - r)[:, None]
        at = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        paths.append(np.stack([np.interp(np.linspace(0, at[-1], steps + 1), at, p[:, k]) for k in range(3)], -1))
    path = np.stack(paths)
    m = len(path)
    return dict(path=path, width=np.full(m, thick), column=np.full(m, 1), tone=rng.random(m) * .3 + .35, high=np.full(m, .9), order=np.arange(m), kind=3)


def tails(at, count, length, thick, rng, steps=11):
    """Thin braids from one place at the back of the head down to the shoulders."""
    at = np.array(at)
    x = np.linspace(-1, 1, count) + rng.normal(0, .06, count)
    way = unit(np.stack([x * .5, np.full(count, -.05), np.ones(count) * .8], -1))
    path = [at + np.stack([x * .012, np.zeros(count), np.zeros(count)], -1)]
    size = length * rng.uniform(.85, 1.1, count)
    for s in range(steps):
        t = (s + 1) / steps
        way = unit(way * .55 + np.stack([x * .10, np.full(count, -.9), np.full(count, .02)], -1))
        p = path[-1] + way * (size / steps)[:, None]
        gap = p - np.array([0, 0, .020])
        gap[:, 1] = 0
        far = np.linalg.norm(gap, axis=-1)
        p += gap / np.maximum(far, 1e-6)[:, None] * np.maximum(0, .072 + .020 * smooth(-.09, -.17, p[:, 1]) - far)[:, None]
        path.append(p)
    return dict(path=np.stack(path, 1), width=np.full(count, thick), column=np.full(count, 1), tone=rng.random(count), high=np.full(count, .9), order=np.arange(count), kind=3)


def core(head, count, radius, rng, depth, middle=(0, .078, .014), weight=None, squash=None):
    """Wide strips that lie inside a volume, so that nobody looks through it."""
    pos, nor, edge = head.roots(count, rng, weight or (lambda p, e: np.clip(.45 + e / .010, .45, 1)), .004)
    m = len(pos)
    d = unit(pos - np.array(middle))
    grown = (radius(pos) if callable(radius) else np.full(m, radius)) * (.2 + .8 * smooth(0, .016, edge))
    here = pos + d * (grown * depth * rng.uniform(.85, 1.0, m))[:, None]
    side = unit(np.cross(d, rng.normal(0, 1, (m, 3))))
    size = .018 + .5 * grown[:, None] * .5
    path = np.stack([here + side * size * k - d * size * (.30 * k * k) for k in (-1.0, -.33, .33, 1.0)], 1)
    if squash is not None: path = squash(path)
    return dict(path=path, width=np.full(m, .0255), column=np.full(m, 8), tone=rng.random(m), high=np.zeros(m), order=rng.permutation(m), kind=2, edge=edge)


def ropes(head, spots, length, thick, rng, steps=9, stiff=.55, hang=.6, rise=.6, column=0, open_face=0.0, bend=.12, hug=0.0, wave=0.0):
    """Locks and twists: round strands that keep their distance to the head."""
    out = []
    pos = np.array([p for p, _ in spots])
    nor = np.array([n for _, n in spots])
    m = len(pos)
    size = np.array([length(p) for p in pos]) * rng.uniform(.88, 1.12, m)
    # Away from the crown, and from the front to the sides and back.
    flow = unit((pos - np.array([0, .150, .030])) * [1.3, .15, 1] + rng.normal(0, .010, (m, 3)))
    # On top they choose a side and not the forehead.
    if open_face > 0: flow = unit(flow + np.stack([np.sign(pos[:, 0]) * .9, np.zeros(m), np.ones(m) * .7], -1) * smooth(.060, .030, np.hypot(pos[:, 0], pos[:, 2] - .030))[:, None])
    # At the front they go back over the head, further out more and more to the side.
    if open_face > 0: flow = unit(flow + np.stack([np.sign(pos[:, 0]) * (.22 + .75 * smooth(.018, .052, np.abs(pos[:, 0]))), np.ones(m) * .25, np.ones(m) * 1.5], -1) * smooth(-.01, -.06, pos[:, 2])[:, None])
    twist = rng.normal(0, bend, (m, 3))
    way = unit(nor * rise + flow * .5 + rng.normal(0, .10, (m, 3)))
    path = [pos - nor * .002]
    layer = rng.uniform(.4, 1.0, m)
    for s in range(steps):
        t = (s + 1) / steps
        d = head.reach(path[-1])[0]
        if hug > 0:
            # They lie on the head before they hang, and never stand away from it.
            flow = unit(flow - d * (flow * d).sum(-1, keepdims=True))
            way = unit(way - d * np.maximum(0, (way * d).sum(-1, keepdims=True)) * hug * .9)
        way = unit(way * stiff + d * .12 * (1 - t) * (1 - hug) + np.array([0, -1., 0]) * hang * t + flow * (.40 * (1 - t) + .05) + twist * (1 - .5 * t))
        p = path[-1] + way * (size / steps)[:, None]
        d, r, skin = head.reach(p)
        room = skin + thick * (1.0 + 1.6 * layer)
        low = p[:, 1] > -.050
        p = p + d * np.where((r < room) & low, room - r, 0)[:, None]
        if open_face > 0:
            ahead = smooth(-.040, -.062, p[:, 2]) * smooth(.112, .080, p[:, 1])
            side_ = np.where(pos[:, 0] >= 0, 1, -1)
            p[:, 0] += side_ * np.maximum(0, .072 + thick * layer - p[:, 0] * side_) * ahead
        neck = ~low
        if neck.any():
            gap = p[neck] - np.array([0, 0, .020])
            gap[:, 1] = 0
            far = np.linalg.norm(gap, axis=-1)
            want = .068 + thick * (1 + 1.5 * layer[neck]) + .018 * smooth(-.09, -.17, p[neck, 1])
            p[neck] += gap / np.maximum(far, 1e-6)[:, None] * np.maximum(0, want - far)[:, None]
        path.append(p)
    path = np.stack(path, 1)
    if wave > 0:
        # None of them is straight.
        k = np.linspace(0, 1, steps + 1)[None]
        a, b = rng.uniform(0, 2 * np.pi, (2, m, 1))
        much = wave * smooth(.10, .45, k) * rng.uniform(.4, 1.3, (m, 1))
        path[..., 0] += np.sin(a + k * rng.uniform(5, 11, (m, 1))) * much
        path[..., 2] += np.sin(b + k * rng.uniform(5, 11, (m, 1))) * much
    if hug > 0:
        # Leave out what stands away from the head.
        _, r, skin = head.reach(path.reshape(-1, 3))
        away = np.where(path[..., 1].reshape(-1) > -.045, r - skin, 0).reshape(m, -1).max(1)
        ok = (away < .036) & (tidy(path) if open_face > 0 else True)
        # None lies across the forehead.
        brow = (path[:, 3:, 2] < -.062) & (np.abs(path[:, 3:, 0]) < .060) & (path[:, 3:, 1] < .128)
        if open_face > 0: ok &= ~brow.any(1)
        path, layer = path[ok], layer[ok]
        m = len(path)
    return dict(path=path, width=np.full(m, thick * 2) * rng.uniform(.88, 1.12, m), column=np.full(m, column), tone=rng.random(m), high=layer, order=np.arange(m), kind=3)


def grid(head, gap, rng, low=.0, inside=.004, keep=None):
    """Parted scalp: places at an even distance from each other."""
    pos, nor, edge = head.roots(2600, rng, lambda p, e: np.ones(len(p)), inside)
    out = []
    for i in rng.permutation(len(pos)):
        if keep is not None and not keep(pos[i]): continue
        if all(np.linalg.norm(pos[i] - q) > gap for q, _ in out): out.append((pos[i], nor[i]))
    return out


def styles(head):
    r = lambda n: np.random.default_rng(n)
    S = {}
    short_way = comb(z=-1.0, whorl=True, down=.10)
    S["cropped"] = lambda: [grow(head, Style(2300, side_length(.0175, .0085, .0095), short_way, lift=raised(.55, .20), layer=raised(.0060, .0020), width=.0062, drop=.05, stray=.22, steps=3, clump=5, columns=(0, 5)), r(1))]
    S["fade"] = lambda: [grow(head, Style(1500, side_length(.0200, .0070, low=.075, high=.112), short_way, lift=raised(.60, .15, .09, .125), layer=raised(.0070, .0010, .08, .115), width=.0062, drop=.04, stray=.22, steps=3, clump=5, weight=top_only(.070, .098), columns=(0, 5)), r(2))]
    S["swept"] = lambda: [grow(head, Style(1900, side_length(.058, .012, .015, .070, .108), quiff_way, lift=lambda p: .15 + 1.0 * front(p) * smooth(.09, .12, p[..., 1]), layer=raised(.017, .0025, .08, .13), width=.0070, drop=.03, stray=.10, steps=5, clump=9, columns=(0, 5)), r(3))]
    S["textured"] = lambda: [grow(head, Style(2100, side_length(.036, .011, .014, .065, .108), comb(x=.25, z=-1.0, whorl=True), lift=raised(.70, .20, .08, .12), layer=raised(.0135, .0022), width=.0070, drop=.12, stray=.30, steps=4, clump=11, wave=.0010, turns=.7, columns=(0, 5)), r(4))]
    S["fringe"] = lambda: [grow(head, Style(2200, side_length(.050, .020, .022, .060, .105), comb(x=.18, z=-1.0, whorl=True, down=.12), lift=raised(.42, .16, .08, .12), layer=raised(.0110, .0040), width=.0078, drop=.38, stray=.12, steps=5, clump=10, columns=(0, 5)), r(5))]
    S["long"] = lambda: [locks(head, Style(2500, side_length(.200, .165, .175, .05, .10), curtain_way, lift=.10, layer=raised(.0110, .0085), width=.0112, drop=1.55, stray=.06, steps=9, columns=(0, 4), open_face=.97, stiff=.26), r(6), 230, fan=.52, wave=.0036, turns=1.0)]
    S["ponytail"] = lambda: [grow(head, Style(1500, lambda p: np.linalg.norm(p - [0, .098, .112], axis=-1) * 1.02, to_point([0, .098, .112]), lift=.05, layer=.0040, width=.0088, drop=0, stray=.02, steps=7, clump=14, columns=(0, 3), target=[0, .098, .108], lean=.05), r(7)), tail(420, [0, .097, .104], .215, .35, r(8), width=.0120, wave=.004)]
    S["bun"] = lambda: [grow(head, Style(1500, lambda p: np.linalg.norm(p - [0, .150, .078], axis=-1) * 1.0, to_point([0, .150, .078]), lift=.05, layer=.0038, width=.0085, drop=0, stray=.02, steps=7, clump=14, columns=(0, 3), target=[0, .152, .080], lean=.05), r(9)), knot(210, [0, .160, .086], .0265, r(10))]
    S["slick"] = lambda: [grow(head, Style(1800, side_length(.085, .034, .040, .055, .105), back_way, lift=lambda p: .06 + .10 * front(p), layer=raised(.0060, .0028), width=.0084, drop=.06, stray=.025, steps=7, clump=18, columns=(0, 3), lean=.06, stiff=.25), r(11))]
    S["sidepart"] = lambda: [grow(head, Style(2100, side_length(.056, .013, .016, .060, .104), comb(z=.30, part=-.030), lift=lambda p: .22 + .25 * smooth(.09, .12, p[..., 1]), layer=raised(.0105, .0024), width=.0076, drop=.16, stray=.05, steps=5, clump=13, columns=(0, 5), lean=.24, parted=-.030), r(12))]
    S["mohawk"] = lambda: [grow(head, Style(1500, lambda p: .012 + .048 * smooth(.030, .012, np.abs(p[..., 0])), lambda p: np.stack([-p[..., 0] * 9, np.full(len(p), .6), np.full(len(p), .45)], -1), lift=lambda p: .5 + 1.5 * smooth(.032, .014, np.abs(p[..., 0])), layer=.003, width=.0070, drop=0, stray=.14, steps=4, clump=9, columns=(0, 5), weight=lambda p, e: smooth(.036, .024, np.abs(p[..., 0])) * smooth(.02, .06, p[..., 1] + .5 * np.maximum(0, p[..., 2]))), r(13))]
    S["wavy"] = lambda: [locks(head, Style(2300, off_eyes(side_length(.070, .032, .042, .055, .105), .044), comb(x=.45, z=-.75, whorl=True, down=.15), lift=raised(.55, .24, .08, .12), layer=raised(.0160, .0080), width=.0084, drop=.34, stray=.18, steps=8, columns=(0, 5)), r(14), 250, fan=.24, wave=.0058, turns=3.4, curl=.5)]
    S["quiff"] = lambda: [grow(head, Style(1500, side_length(.064, .010, low=.080, high=.112), quiff_way, lift=lambda p: .25 + 1.1 * front(p) * smooth(.09, .12, p[..., 1]), layer=raised(.022, .0020, .09, .13), width=.0074, drop=.02, stray=.10, steps=5, clump=10, wave=.0012, turns=.6, weight=top_only(.078, .100), columns=(0, 5)), r(15))]
    S["flowing"] = lambda: [locks(head, Style(2500, side_length(.190, .150, .160, .05, .10), curtain_way, lift=.15, layer=raised(.0140, .0115), width=.0112, drop=1.40, stray=.07, steps=10, columns=(0, 4), open_face=1.0, stiff=.28), r(16), 200, fan=.38, wave=.0092, turns=1.9, curl=.5)]
    S["curtains"] = lambda: [locks(head, Style(2200, side_length(.092, .030, .034, .060, .105), curtain_way, lift=lambda p: .36 + .25 * front(p), layer=raised(.0150, .0048), width=.0092, drop=.46, stray=.06, steps=7, columns=(0, 4), open_face=.96), r(17), 200, fan=.30, wave=.0036, turns=1.2)]
    curl_len = side_length(.034, .017, .020)
    S["curls"] = lambda: [locks(head, Style(2700, off_eyes(side_length(.050, .026, .032, .055, .110), .036), comb(z=-.30, whorl=True, down=.10), lift=raised(1.5, 1.0, .07, .12), layer=raised(.0200, .0105), width=.0058, drop=.08, stray=.50, steps=10, columns=(0, 4)), r(18), 300, fan=.36, wave=.0050, turns=8.4, curl=1.0)]
    S["curlyfade"] = lambda: [core(head, 320, side_length(.030, .004, low=.078, high=.112), r(124), .58, weight=top_only(.074, .100)), tufts(head, 1300, side_length(.034, .006, low=.078, high=.112), r(19), length=.018, width=.0150, columns=(7, 8), jitter=.50, layers=(.60, 1.05), weight=top_only(.074, .100))]
    S["ringlets"] = lambda: [locks(head, Style(2400, off_eyes(side_length(.078, .050, .058, .05, .105), .040), comb(z=-.25, whorl=True, down=.30), lift=raised(1.0, .60, .07, .12), layer=raised(.0200, .0130), width=.0062, drop=.50, stray=.28, steps=11, columns=(0, 4)), r(20), 210, fan=.30, wave=.0060, turns=6.2, curl=1.0)]
    ball = lambda p: np.maximum(.010, .138 - np.linalg.norm(p - [0, .076, .014], axis=-1))
    S["afro"] = lambda: [core(head, 700, ball, r(122), .80), tufts(head, 2300, ball, r(22), length=.0165, width=.0165, jitter=.50, layers=(.84, 1.02))]
    S["shortafro"] = lambda: [core(head, 500, side_length(.019, .0125, .0135), r(123), .60), tufts(head, 2100, side_length(.019, .0125, .0135), r(23), length=.0115, width=.0125, jitter=.50, layers=(.72, 1.04))]
    def level(q):
        q = q.copy()
        high = .180
        over = q[..., 1] > high
        q[..., 1] = np.where(over, high + (q[..., 1] - high) * .10, q[..., 1])
        return q
    brush = lambda p: np.where(p[..., 1] > .085, np.clip((.188 - p[..., 1]) / np.maximum(.35, unit(p - np.array([0, -.02, .014]))[..., 1]), .012, .050) * smooth(.080, .106, p[..., 1]) + .004, .004)
    S["flattop"] = lambda: [core(head, 420, brush, r(125), .78, middle=(0, -.02, .014), weight=top_only(.076, .098), squash=level), tufts(head, 2000, brush, r(24), length=.0120, width=.0125, jitter=.34, middle=(0, -.02, .014), layers=(.70, 1.0), weight=top_only(.076, .098), squash=level)]
    S["twists"] = lambda: [ropes(head, grid(head, .0098, r(25), keep=lambda p: p[1] + .3 * max(0, p[2] - .01) > .080), lambda p: .030, .0033, r(26), steps=7, stiff=.60, hang=.42, rise=.95, bend=.62, column=1)]
    S["cornrows"] = lambda: [rows(head, r(30))]
    S["braids"] = lambda: [rows(head, r(31), gather=[0, .012, .098]), tails([0, .010, .100], 11, .19, .0082, r(32))]
    S["tiedlocs"] = lambda: tied(head, [0, .158, .040], r(29))
    S["locs"] = lambda: [ropes(head, grid(head, .0100, r(27)), lambda p: .170 + .045 * smooth(.02, .13, p[1]), .0036, r(28), steps=15, stiff=.38, hang=1.05, rise=.10, open_face=1.0, bend=.16, hug=1.0, wave=.0030)]
    return S


def main():
    folder = sys.argv[1]
    want = sys.argv[2:]
    head = Head(folder + "/face0.txt")
    atlas("art/athlete/groom.png")
    out = {}
    list_ = styles(head)
    list_["beard"] = lambda: [beard(folder, head, 3400, np.random.default_rng(40))]
    for name, make in list_.items():
        if want and name not in want: continue
        parts = make()
        out[name] = store(parts)
        print(name, [(p["path"].shape[0], p["path"].shape[1]) for p in parts], len(out[name]), len(zlib.compress(out[name], 9)))
    blob = struct.pack("<H", len(out))
    for name, data in out.items(): blob += struct.pack("<B", len(name)) + name.encode() + struct.pack("<I", len(data)) + data
    packed = zlib.compress(blob, 9)
    open("art/athlete/groom.bin", "wb").write(struct.pack("<I", len(blob)) + packed)
    print("total", len(blob), len(packed))


if __name__ == "__main__":
    main()
