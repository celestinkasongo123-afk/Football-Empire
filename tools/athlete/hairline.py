"""The line where hair begins, smooth and to a tenth of a millimetre.

The head model knows only at its corners whether they belong to the scalp, which makes a
hairline of straight pieces. This rounds it, brings it closer to the ears and measures
the distance to it, for groom.py and for the picture of the head:

    python tools/athlete/hairline.py <folder with face0.txt>

writes the distance into the green channel of art/athlete/head_masks.png, .5 on the line
and one step for a tenth of a millimetre, and the places on the skull into the third
picture of art/athlete/head_fields.png."""
import sys
import numpy as np
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree

SPAN = .0255	# metres between black and white


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Hairline:
    def __init__(self, head, count=110000):
        rng = np.random.default_rng(5)
        f = head.f
        a, b, c = head.p[f[:, 0]], head.p[f[:, 1]], head.p[f[:, 2]]
        area = np.linalg.norm(np.cross(b - a, c - a), axis=1) * (a[:, 1] > -.09)
        pick = rng.choice(len(f), count, p=area / area.sum())
        u, v = rng.random(count), rng.random(count)
        flip = u + v > 1
        u[flip], v[flip] = 1 - u[flip], 1 - v[flip]
        w = np.stack([1 - u - v, u, v], -1)
        p = (head.p[f[pick]] * w[..., None]).sum(1)
        inside = (head.edge[f[pick]] * w).sum(1) > 0
        _, r, skin = head.reach(p)
        skull = r < skin + .0035	# ears stand away from it, and what is inside the mouth is left out
        skull &= r > skin - .006
        p, inside = p[skull], inside[skull]
        tree = cKDTree(p)
        near, who = tree.query(p, k=260, workers=-1)
        weight = np.exp(-(near / .0062) ** 2)
        share = (inside[who] * weight).sum(1) / weight.sum(1)
        # Hair grows up to a finger's breadth from the ear, not three.
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
        ear = smooth(.056, .066, x) * smooth(-.012, .004, y) * smooth(.092, .074, y) * smooth(-.030, -.016, z) * smooth(.062, .044, z)
        field = share - .5 + .34 * ear
        hair = field > 0
        far = np.where(hair, cKDTree(p[~hair]).query(p, workers=-1)[0], -cKDTree(p[hair]).query(p, workers=-1)[0])
        # Evens out the steps between the measured places.
        near, who = tree.query(p, k=24, workers=-1)
        weight = np.exp(-(near / .0022) ** 2)
        self.far = (far[who] * weight).sum(1) / weight.sum(1)
        self.tree = tree
        self.head = head

    def __call__(self, p):
        near, who = self.tree.query(p, k=6, workers=-1)
        weight = 1 / (near + 2e-4) ** 2
        return (self.far[who] * weight).sum(-1) / weight.sum(-1)


def spread(head, uv, w, h):
    """Which place of the head each pixel of its picture shows, carried over the edges."""
    place = np.zeros((h, w, 3))
    known = np.zeros((h, w), bool)
    for t in head.f:
        q = uv[t] * [w, h] - .5
        if q[:, 0].max() > w * .7155: continue	# eyes and teeth
        x0, y0 = np.maximum(np.floor(q.min(0)).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(q.max(0)).astype(int) + 1, [w, h])
        if x1 <= x0 or y1 <= y0: continue
        X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
        (ax, ay), (bx, by), (cx, cy) = q
        area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
        if abs(area) < 1e-9: continue
        k1 = ((X - ax) * (cy - ay) - (cx - ax) * (Y - ay)) / area
        k2 = ((bx - ax) * (Y - ay) - (X - ax) * (by - ay)) / area
        ok = (k1 >= -.02) & (k2 >= -.02) & (k1 + k2 <= 1.02)
        place[Y[ok], X[ok]] = (np.stack([1 - k1 - k2, k1, k2], -1)[ok][:, :, None] * head.p[t][None]).sum(1)
        known[Y[ok], X[ok]] = True
    away, at = distance_transform_edt(~known, return_indices=True)
    return place[at[0], at[1]], away


def paint(line, uv):
    from PIL import Image
    head = line.head
    path = "art/athlete/head_masks.png"
    masks = np.asarray(Image.open(path)).copy()
    h, w = masks.shape[:2]
    place, away = spread(head, uv, w, h)
    near = away < 40
    p = place[near]
    d = line(p)
    _, r, skin = head.reach(p)
    d = np.where((r > skin + .0045) & (np.abs(p[:, 0]) > .055) | (p[:, 1] < -.085), -SPAN, d)	# ears and shoulders
    full = np.full((h, w), -SPAN)
    full[near] = d
    masks[..., 1] = np.clip(np.round((full / SPAN + .5) * 255), 0, 255).astype(np.uint8)
    Image.fromarray(masks).save(path, optimize=True)
    # The third picture of the fields: how far to the side, how high and how far in front.
    path = "art/athlete/head_fields.png"
    fields = np.asarray(Image.open(path)).copy()
    h, w = fields.shape[0], fields.shape[1] // 3
    place, away = spread(head, uv, w, h)
    code = np.stack([np.abs(place[..., 0]) / .2, (place[..., 1] + .1257) / .2, (.0497 - place[..., 2]) / .2], -1)
    ok = away < 16
    fields[:, 2 * w:, 1:][ok] = np.clip(np.round(code[ok] * 255), 0, 255).astype(np.uint8)
    Image.fromarray(fields).save(path, optimize=True)


if __name__ == "__main__":
    import groom
    folder = sys.argv[1]
    head = groom.Head(folder + "/face0.txt")
    uv = np.array([[float(x) for x in l.split()[11:13]] for l in open(folder + "/face0.txt") if l.startswith("v ")])
    paint(Hairline(head), uv)
