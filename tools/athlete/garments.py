"""Turns draped cloth and body shells into game-ready kit parts."""
import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import cloth
from body import BONES, HEIGHT


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Part:
    """Triangle soup-free mesh with the attributes the kit shader reads."""
    def __init__(self, name, verts, faces, rest=None, weights=None, code=0, loose=0.):
        self.name, self.verts, self.faces = name, np.asarray(verts, float), [tuple(map(int, f)) for f in faces]
        self.rest = np.array(self.verts if rest is None else rest, float)
        self.weights = weights
        n = len(self.verts)
        self.code = np.full(n, code, float)
        self.loose = np.full(n, loose, float) if np.isscalar(loose) else np.asarray(loose, float)

    def join(self, other):
        base = len(self.verts)
        self.verts = np.concatenate([self.verts, other.verts])
        self.rest = np.concatenate([self.rest, other.rest])
        self.weights = np.concatenate([self.weights, other.weights])
        self.code = np.concatenate([self.code, other.code])
        self.loose = np.concatenate([self.loose, other.loose])
        self.faces += [tuple(i + base for i in f) for f in other.faces]
        return self


def sample(source_verts, source_faces, points, *fields):
    """Interpolate per-vertex fields from the closest point on a surface."""
    tris = [t for f in source_faces for t in ([f] if len(f) == 3 else [(f[0], f[i], f[i + 1]) for i in range(1, len(f) - 1)])]
    tree = BVHTree.FromPolygons([Vector(v) for v in source_verts], tris)
    out = [np.zeros((len(points),) + np.asarray(f).shape[1:]) for f in fields]
    for i, p in enumerate(points):
        near, _, index, _ = tree.find_nearest(Vector(p))
        a, b, c = tris[index]
        pa, pb, pc = (np.asarray(source_verts[k]) for k in (a, b, c))
        v0, v1, v2 = pb - pa, pc - pa, np.asarray(near) - pa
        d00, d01, d11, d20, d21 = v0 @ v0, v0 @ v1, v1 @ v1, v2 @ v0, v2 @ v1
        den = d00 * d11 - d01 * d01
        v, w = ((d11 * d20 - d01 * d21) / den, (d00 * d21 - d01 * d20) / den) if abs(den) > 1e-16 else (0, 0)
        for o, f in zip(out, fields):
            o[i] = f[a] * (1 - v - w) + f[b] * v + f[c] * w
    return out


def decimate(verts, faces, target, name="low", keep=None):
    ob = cloth.new_object(name, verts, faces)
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = min(1, target / max(1, len(verts)))
    if keep is not None:
        group = ob.vertex_groups.new(name="keep")
        for i, w in enumerate(keep):
            group.add([i], float(w), "REPLACE")
        m.vertex_group, m.vertex_group_factor, m.invert_vertex_group = "keep", 2., True
    m.use_collapse_triangulate = True
    cloth.apply_all(ob)
    v, f = cloth.arrays(ob)
    bpy.data.objects.remove(ob)
    return v, f


def subdivide(verts, faces, levels=2):
    ob = cloth.new_object("hi", verts, faces)
    cloth.refine(ob, levels)
    out = cloth.arrays(ob)
    bpy.data.objects.remove(ob)
    return out


def loops_of(faces):
    count, nxt = {}, {}
    for f in faces:
        for i in range(len(f)):
            a, b = f[i], f[(i + 1) % len(f)]
            count[frozenset((a, b))] = count.get(frozenset((a, b)), 0) + 1
    for f in faces:
        for i in range(len(f)):
            a, b = f[i], f[(i + 1) % len(f)]
            if count[frozenset((a, b))] == 1:
                nxt[a] = b
    loops, seen = [], set()
    for s in list(nxt):
        if s in seen:
            continue
        loop, v = [], s
        while v is not None and v not in seen:
            seen.add(v)
            loop.append(v)
            v = nxt.get(v)
        if len(loop) > 6:
            loops.append(loop)
    return loops


def resample(points, count):
    p = np.vstack([points, points[:1]])
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    t = np.linspace(0, d[-1], count, endpoint=False)
    return np.stack([np.interp(t, d, p[:, k]) for k in range(3)], 1)


def smooth_ring(points, rounds=4):
    for _ in range(rounds):
        points = .5 * points + .25 * (np.roll(points, 1, 0) + np.roll(points, -1, 0))
    return points


def band(name, rings, code, weights_of, closed_top=False, rest=None):
    """Stitch matching rings of points into a strip."""
    n = len(rings[0])
    verts = np.concatenate(rings)
    faces = []
    for r in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((r * n + i, r * n + j, (r + 1) * n + j, (r + 1) * n + i))
    p = Part(name, verts, faces, rest if rest is not None else verts, weights_of(verts), code)
    return p


def lip(part, loop, inward, depth, code=None):
    """Fold an open edge back inside so sleeves and hems have thickness."""
    ring = part.verts[loop]
    centre = ring.mean(0)
    out = ring - centre
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
    base = len(part.verts)
    n = len(loop)
    for amount, along in ((inward * .8, depth * .08), (inward * 3.2, depth)):
        part.verts = np.concatenate([part.verts, ring - out * amount + along_dir(part, loop) * along])
        for field in ("rest", "weights", "code", "loose"):
            setattr(part, field, np.concatenate([getattr(part, field), getattr(part, field)[loop]]))
    for i in range(n):
        j = (i + 1) % n
        a, b = loop[i], loop[j]
        part.faces.append((b, a, base + i, base + j))
        part.faces.append((base + j, base + i, base + n + i, base + n + j))


def along_dir(part, loop):
    """Direction back into the garment from an opening."""
    ring = set(loop)
    near = [i for f in part.faces if ring & set(f) for i in f if i not in ring and i < len(part.verts)]
    d = part.verts[near].mean(0) - part.verts[loop].mean(0)
    return d / np.linalg.norm(d)


def shell(body, pick, amount, target=None):
    """Offset copy of selected body faces."""
    n = body.count
    faces = [f for f in body.faces if all(pick[i] for i in f)]
    used = sorted({i for f in faces for i in f})
    remap = {v: k for k, v in enumerate(used)}
    grown = cloth.inflate(body.verts[:n], body.faces, np.broadcast_to(amount, (n,)))
    verts = grown[used]
    out = [tuple(remap[i] for i in f) for f in faces]
    return verts, out, np.array(used)


def tidy(part, loop, flat, rounds=5):
    """Straighten an opening that decimation left ragged."""
    for field in ("verts", "rest"):
        array = getattr(part, field)
        ring = smooth_ring(array[loop], rounds)
        # Undo the shrink that smoothing causes.
        centre = ring.mean(0)
        before = np.linalg.norm(array[loop] - centre, axis=1).mean()
        ring = centre + (ring - centre) * before / np.linalg.norm(ring - centre, axis=1).mean()
        if flat:
            _, _, axes = np.linalg.svd(ring - centre)
            ring = ring - np.outer((ring - centre) @ axes[2], axes[2]) * flat
        array[loop] = ring
    part.weights[loop] = smooth_ring(part.weights[loop], rounds)


def finish_edges(verts, rest, weights, faces, rules):
    """Trim simulated openings into clean seams before any reduction.

    `rules` pairs a loop's rank from the lowest opening with its flatness.
    Returns a mask that asks the decimator to keep those seams.
    """
    part = Part("edges", verts, faces, rest, weights)
    loops = openings(part)
    keep = np.zeros(len(part.verts))
    links = [[] for _ in part.verts]
    for f in part.faces:
        for i in range(len(f)):
            links[f[i]] += [f[i - 1], f[(i + 1) % len(f)]]
    for rank, flat in rules:
        loop = loops[rank]
        tidy(part, loop, flat)
        keep[loop] = .93
        # Let the next rows settle behind the new edge.
        near = set(loop)
        band = []
        for _ in range(3):
            near = {j for i in near for j in links[i]} - set(loop)
            band += [i for i in near if i not in band]
        for _ in range(12):
            for field in ("verts", "rest"):
                array = getattr(part, field)
                array[band] = [.4 * array[i] + .6 * array[links[i]].mean(0) for i in band]
    return part.verts, part.rest, part.weights, keep


def openings(part):
    """Boundary loops from lowest to highest."""
    return sorted(loops_of(part.faces), key=lambda l: part.verts[l, 1].mean())


def make_shirt(body, raw, target=2500):
    rest, draped, faces = raw
    skin = cloth.body_weights(body, rest, .030, exclude=("LeftHand", "RightHand", "LeftFingers", "RightFingers", "LeftTips", "RightTips", "LeftThumb", "RightThumb"))
    for side in ("Left", "Right"):
        # Loose cloth follows the thigh only part of the way.
        leg = BONES.index(side + "UpperLeg")
        skin[:, 0] += skin[:, leg] * .22
        skin[:, leg] *= .78
        # Sleeves hang from the upper arm, not the elbow.
        low = BONES.index(side + "LowerArm")
        skin[:, BONES.index(side + "UpperArm")] += skin[:, low]
        skin[:, low] = 0
    head = BONES.index("Head")
    skin[:, BONES.index("Neck")] += skin[:, head]
    skin[:, head] = 0
    skin = cloth.smooth_weights(skin, faces, 9)
    bind = cloth.unpose(body, draped, skin, cloth.playing_stance(body))
    # Hem, both cuffs, then the neck.
    bind, rest, skin, keep = finish_edges(bind, rest, skin, faces, [(0, 0), (1, .9), (2, .9), (3, 0)])
    hi = subdivide(bind, faces, 2)
    v, f = decimate(bind, faces, target, "shirt", keep)
    r, w = sample(bind, faces, v, rest, skin)
    hem = smoothstep(1.12, .86, r[:, 1])
    arm = np.zeros(len(r))
    for side in ("Left", "Right"):
        s, e = body.at[side + "UpperArm"], body.at[side + "LowerArm"]
        d = (e - s) / np.linalg.norm(e - s)
        sign = -1 if side == "Left" else 1
        arm = np.maximum(arm, smoothstep(.03, .19, (r - s) @ d) * (r[:, 0] * sign > .2))
    part = Part("shirt", v, f, r, w, 0, np.maximum(hem, .75 * arm))
    loops = openings(part)
    lip(part, loops[0], .003, .016)
    for loop in loops[1:3]:
        lip(part, loop, .003, .014)
    return part, hi


def make_shorts(body, raw, target=1150):
    rest, draped, faces = raw
    skin = cloth.body_weights(body, rest, .028)
    for side in ("Left", "Right"):
        low = BONES.index(side + "LowerLeg")
        up = BONES.index(side + "UpperLeg")
        skin[:, up] += skin[:, low]
        skin[:, low] = 0
        skin[:, 0] += skin[:, up] * .08
        skin[:, up] *= .92
    skin = cloth.smooth_weights(skin, faces, 10)
    draped, rest, skin, keep = finish_edges(np.asarray(draped, float), rest, skin, faces, [(0, .7), (1, .7)])
    hi = subdivide(draped, faces, 2)
    v, f = decimate(draped, faces, target, "shorts", keep)
    r, w = sample(draped, faces, v, rest, skin)
    part = Part("shorts", v, f, r, w, 1, .8 * smoothstep(.86, .64, r[:, 1]))
    # Tuck everything the shirt covers so moving hips never break through it.
    from export import triangles, vertex_normals
    part.verts -= vertex_normals(part.verts, triangles(part.faces)) * (.020 * smoothstep(.80, .90, r[:, 1]))[:, None]
    legs = openings(part)[:2]
    for loop in legs:
        lip(part, loop, .003, .016)
    return part, hi


def make_collar(body, shirt, count=44):
    loop = max(loops_of(shirt.faces), key=lambda l: shirt.verts[l, 1].mean())
    ring = smooth_ring(resample(shirt.verts[loop], count), 5)
    centre = ring.mean(0)
    out = (ring - centre) * [1, 0, 1]
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    axis = np.array(cloth.NECK["axis"]) / np.linalg.norm(cloth.NECK["axis"])
    rings = [ring + out * .0035 - axis * .004, ring + out * .0045 + axis * .003, ring + out * .001 + axis * .0125,
        ring - out * .0022 + axis * .0135, ring - out * .0035 + axis * .003, ring - out * .003 - axis * .008]
    w = lambda v: cloth.smooth_weights(cloth.body_weights(body, v, .03, exclude=("Head",)), [], 0)
    part = band("collar", rings, 2, w)
    # Follow the shirt edge so the seam cannot open in motion.
    edge = sample(shirt.verts, shirt.faces, ring, shirt.weights)[0]
    part.weights = np.tile(edge, (len(rings), 1))
    if orientation(part, centre) < 0:
        part.faces = [f[::-1] for f in part.faces]
    return part


def orientation(part, centre):
    f = part.faces[0]
    p = part.verts[list(f)]
    n = np.cross(p[1] - p[0], p[2] - p[0])
    return n @ (p.mean(0) - centre)


def make_socks(body):
    n = body.count
    v = body.verts[:n]
    w = body.weights[:n]
    out = None
    for side in ("Left", "Right"):
        leg = w[:, BONES.index(side + "LowerLeg")] + w[:, BONES.index(side + "Foot")]
        pick = (leg > .5) & (v[:, 1] > .062) & (v[:, 1] < .486)
        ankle, knee = body.at[side + "Foot"], body.at[side + "LowerLeg"]
        t = (v[:, 1:2] - ankle[1]) / (knee[1] - ankle[1])
        axis = ankle + (knee - ankle) * t
        front = smoothstep(.2, .9, -(v - axis)[:, 2] / np.maximum(np.linalg.norm((v - axis)[:, [0, 2]], axis=1), 1e-6))
        guard = front * smoothstep(.17, .23, v[:, 1]) * (1 - smoothstep(.38, .43, v[:, 1]))
        verts, faces, used = shell(body, pick, .0032 + .0055 * guard)
        # Relax muscle definition: knit fabric bridges hollows.
        verts = outside(relax(verts, faces, 5), v, body.faces, .0026)
        loop = max(loops_of(faces), key=lambda l: verts[l, 1].mean())
        level = np.sort(verts[loop, 1])[len(loop) // 2]
        verts[loop, 1] = level
        verts[:, 1] = np.minimum(verts[:, 1], level)
        hidden = level - .010
        part = Part("sock", np.stack([verts[:, 0], np.minimum(verts[:, 1], hidden), verts[:, 2]], 1), faces, None, w[used].copy(), 3)
        ring = smooth_ring(resample(verts[loop], 24), 3)
        c = ring.mean(0)
        flat = (ring - c) * [1, 0, 1]
        flat /= np.linalg.norm(flat, axis=1, keepdims=True)
        up = np.array([0, 1., 0])
        rings = [ring + flat * .001 - up * .030, ring + flat * .0075 - up * .029, ring + flat * .0070 + up * .002,
            ring + flat * .001 + up * .004, ring - flat * .0025 - up * .010]
        # Trace the calf's taper beneath the turn-over.
        for k, drop in ((0, .030), (1, .029)):
            rings[k] = ring_at(verts, faces, ring, drop) + flat * (.001 if k == 0 else .0078)
        inner = ring_at(v, body.faces, ring, .004)
        rings[4] = inner + flat * .0012
        rings[3] = .5 * (rings[2] + rings[4]) + up * .004
        cuff = band("cuff", rings, 4, lambda q: sample(verts, faces, q, w[used])[0])
        if orientation(cuff, c) < 0:
            cuff.faces = [f[::-1] for f in cuff.faces]
        part.join(cuff)
        out = part if out is None else out.join(part)
    return out


def ring_at(verts, faces, ring, drop):
    tree = BVHTree.FromPolygons([Vector(p) for p in verts], [list(f) for f in faces])
    c = ring.mean(0)
    out = []
    for p in ring:
        low = p - [0, drop, 0]
        near = tree.find_nearest(Vector(low))[0]
        out.append([near.x, low[1], near.z])
    return np.array(out)


def outside(points, verts, faces, gap):
    """Push points that sank into the skin back out along its normal."""
    tree = BVHTree.FromPolygons([Vector(p) for p in verts], [list(f) for f in faces])
    out = points.copy()
    for i, p in enumerate(points):
        near, normal, _, _ = tree.find_nearest(Vector(p))
        depth = (Vector(p) - near).dot(normal)
        if depth < gap:
            out[i] = p + np.array(normal) * (gap - depth)
    return out


def relax(verts, faces, rounds):
    ob = cloth.new_object("relax", verts, faces)
    m = ob.modifiers.new("s", "SMOOTH")
    m.factor, m.iterations = .5, rounds
    cloth.apply_all(ob)
    v, _ = cloth.arrays(ob)
    bpy.data.objects.remove(ob)
    return v


def make_boots(body, target=620):
    """Boots grown from the foot so they always fit the ankle joint."""
    n = body.count
    v, w = body.verts[:n], body.weights[:n]
    parts, his = [], []
    for side in ("Left", "Right"):
        foot = w[:, BONES.index(side + "Foot")] + w[:, BONES.index(side + "Toes")] + w[:, BONES.index(side + "LowerLeg")]
        pick = (foot > .5) & (v[:, 1] < .20)
        faces = [f for f in body.faces if all(pick[i] for i in f)]
        used = sorted({i for f in faces for i in f})
        remap = {a: b for b, a in enumerate(used)}
        grown = cloth.inflate(v, body.faces, np.where(v[:, 1] < .05, .0055, .0065))[used]
        faces = [tuple(remap[i] for i in f) for f in faces]
        ob = cloth.new_object("foot", grown, faces)
        cloth.cut(ob, (0, .17, 0), (0, 1, 0), cap=True)
        # A toe box and heel counter smooth over the anatomy.
        toes = v[(w[:, BONES.index(side + "Toes")] > .5)]
        cx = toes[:, 0].mean()
        inner = 1 if side == "Left" else -1
        tip = toes[:, 2].min()
        box = []
        for z, half, top in ((tip - .010, .018, .030), (tip + .012, .036, .040), (tip + .045, .046, .051), (tip + .085, .050, .064)):
            for a in np.linspace(0, np.pi, 9):
                box.append([cx + inner * .004 + np.cos(a) * half, .006 + np.sin(a) * (top - .006), z])
            box += [[cx + inner * .004 - half * .9, .004, z], [cx + inner * .004 + half * .9, .004, z]]
        ob = cloth.fuse([ob, cloth.hull("toe", np.array(box))], "boot", .0042, 16)
        hv, hf = cloth.arrays(ob)
        # Flat outsole with a slight toe spring.
        spring = .010 * smoothstep(tip + .06, tip, hv[:, 2])
        floor = .011 + spring
        hv[:, 1] = np.where(hv[:, 1] < floor + .006, floor + np.maximum(0, hv[:, 1] - floor) * .5, hv[:, 1])
        ob.data.vertices.foreach_set("co", cloth.b3(hv).ravel())
        ankle = body.at[side + "Foot"]
        cloth.cut(ob, ankle + [0, .030, 0], np.array([0, .97, .22]))
        hv, hf = cloth.arrays(ob)
        lv, lf = decimate(hv, hf, target, "boot")
        weights = cloth.body_weights(body, lv, .02)
        # Rigid boot: blend only towards the shin at the collar and the toes at the flex line.
        out = np.zeros_like(weights)
        flex = smoothstep(body.at[side + "Toes"][2] + .02, body.at[side + "Toes"][2] - .03, lv[:, 2])
        shin = .5 * smoothstep(ankle[1] - .005, ankle[1] + .045, lv[:, 1]) * smoothstep(-.06, .0, lv[:, 2])
        out[:, BONES.index(side + "Toes")] = flex
        out[:, BONES.index(side + "LowerLeg")] = shin
        out[:, BONES.index(side + "Foot")] = 1 - flex - shin
        part = Part("boot", lv, lf, None, out, 5)
        loop = max(loops_of(part.faces), key=lambda l: part.verts[l, 1].mean())
        lip(part, loop, .003, .010)
        studs = [(-.022, .040), (.022, .040), (-.024, .012), (.024, .012), (-.030, -.095), (.030, -.098),
            (-.034, -.128), (.033, -.130), (-.024, -.162), (.021, -.164), (0, -.186)]
        for sx, sz in studs:
            z = ankle[2] + sz
            x0 = np.interp(z, [tip, toes[:, 2].max(), ankle[2] + .05], [cx, cx, ankle[0]]) + sx * .92
            ring = [[x0 + np.cos(a) * r, y, z + np.sin(a) * r] for y, r in ((.016, .0085), (-.0005, .0052)) for a in np.arange(6) * np.pi / 3]
            f = [(i, i + 6, (i + 1) % 6 + 6, (i + 1) % 6) for i in range(6)] + [(11, 10, 9, 8, 7, 6)]
            sw = np.zeros((12, len(BONES)))
            sw[:, BONES.index(side + ("Toes" if z < body.at[side + "Toes"][2] else "Foot"))] = 1
            stud = Part("stud", ring, f, None, sw, 6)
            if orientation(stud, np.mean(ring, 0)) < 0:
                stud.faces = [q[::-1] for q in stud.faces]
            part.join(stud)
        parts.append(part)
        his.append((hv, hf))
        bpy.data.objects.remove(ob)
    return parts[0].join(parts[1]), his


def make_gloves(body, target=640):
    n = body.count
    v, w = body.verts[:n], body.weights[:n]
    out = None
    for side in ("Left", "Right"):
        hand = sum(w[:, BONES.index(side + b)] for b in ("Hand", "Fingers", "Tips", "Thumb"))
        wrist, elbow = body.at[side + "Hand"], body.at[side + "LowerArm"]
        d = (elbow - wrist) / np.linalg.norm(elbow - wrist)
        along = (v - wrist) @ d
        near = (hand + w[:, BONES.index(side + "LowerArm")]) > .5
        pick = near & (along < .075)
        faces = [f for f in body.faces if all(pick[i] for i in f)]
        used = sorted({i for f in faces for i in f})
        remap = {a: b for b, a in enumerate(used)}
        tips = w[:, BONES.index(side + "Tips")] + w[:, BONES.index(side + "Fingers")]
        grown = cloth.inflate(v, body.faces, .0048 + .0022 * tips)[used]
        ob = cloth.new_object("hand", grown, [tuple(remap[i] for i in f) for f in faces])
        cloth.cut(ob, wrist + d * .066, d, cap=True)
        ob = cloth.fuse([ob], "glove", .0036, 5)
        cloth.cut(ob, wrist + d * .055, d)
        gv, gf = cloth.arrays(ob)
        lv, lf = decimate(gv, gf, target, "glove")
        weights = cloth.body_weights(body, lv, .008)
        part = Part("glove", lv, lf, None, weights, 7)
        part.code += .5 * (((lv - wrist) @ d) > .012)
        loop = max(loops_of(part.faces), key=len)
        lip(part, loop, .003, .012)
        out = part if out is None else out.join(part)
        bpy.data.objects.remove(ob)
    return out
