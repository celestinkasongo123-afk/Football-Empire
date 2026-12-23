"""Heads with expressions, bare limbs and hair, ready for export."""
import os
import bpy
import numpy as np
import cloth
import skins
from body import BONES
from export import occlusion, triangles, vertex_normals, unit
from heads import EXPRESSIONS, IDENTITIES, Heads
from proxy import Proxy
from skins import EYES, HEAD_SIZE, MOUTH, TEETH, island, smoothstep, to_atlas


# Bones that move the neck, the collar and the skin between them.
RIG = ("Chest", "Neck", "Head", "LeftShoulder", "RightShoulder", "LeftUpperArm", "RightUpperArm")
SKULL = np.eye(len(RIG))[RIG.index("Head")]


class Soup:
    """Mesh with per-corner UVs and any number of per-vertex fields."""
    def __init__(self, verts, faces, corner_uv, fields):
        self.verts, self.faces, self.corner_uv, self.fields = np.asarray(verts, float), faces, corner_uv, np.asarray(fields, float)

    def add(self, other):
        base = len(self.verts)
        self.verts = np.concatenate([self.verts, other.verts])
        self.faces = list(self.faces) + [tuple(i + base for i in f) for f in other.faces]
        self.corner_uv = list(self.corner_uv) + list(other.corner_uv)
        self.fields = np.concatenate([self.fields, other.fields])
        return self

    def reduce(self, target, keep=None):
        """Edge collapse that carries UVs and every field along."""
        ob = cloth.new_object("soup", self.verts, self.faces)
        me = ob.data
        uv = me.uv_layers.new(name="uv")
        uv.data.foreach_set("uv", np.concatenate(self.corner_uv).ravel())
        k = self.fields.shape[1]
        pad = np.zeros((len(self.verts), -(-k // 3) * 3))
        pad[:, :k] = self.fields
        for i in range(pad.shape[1] // 3):
            me.attributes.new(f"f{i}", "FLOAT_VECTOR", "POINT").data.foreach_set("vector", pad[:, i * 3:i * 3 + 3].ravel())
        m = ob.modifiers.new("d", "DECIMATE")
        m.ratio, m.use_collapse_triangulate = min(1, target / len(self.verts)), True
        if keep is not None:
            group = ob.vertex_groups.new(name="keep")
            for i, w in enumerate(keep):
                group.add([i], float(w), "REPLACE")
            m.vertex_group, m.vertex_group_factor, m.invert_vertex_group = "keep", 1.4, True
        cloth.apply_all(ob)
        verts, faces = cloth.arrays(ob)
        me = ob.data
        uvs = np.zeros(len(me.loops) * 2)
        me.uv_layers["uv"].data.foreach_get("uv", uvs)
        uvs = uvs.reshape(-1, 2)
        corner, at = [], 0
        for f in faces:
            corner.append(uvs[at:at + len(f)])
            at += len(f)
        out = np.zeros((len(verts), pad.shape[1]))
        for i in range(pad.shape[1] // 3):
            b = np.zeros(len(verts) * 3)
            me.attributes[f"f{i}"].data.foreach_get("vector", b)
            out[:, i * 3:i * 3 + 3] = b.reshape(-1, 3)
        bpy.data.objects.remove(ob)
        return Soup(verts, faces, corner, out[:, :k])

    def split(self):
        """Indexed vertices, duplicated along UV seams."""
        tri, uv = [], []
        for f, c in zip(self.faces, self.corner_uv):
            for i in range(1, len(f) - 1):
                tri.append((f[0], f[i], f[i + 1]))
                uv.append((c[0], c[i], c[i + 1]))
        self.tri = np.array(tri)
        uv = np.array(uv)
        flat = np.concatenate([self.tri.reshape(-1, 1), np.round(uv.reshape(-1, 2), 5)], 1)
        _, first, index = np.unique(flat, axis=0, return_index=True, return_inverse=True)
        self.index = index.reshape(-1, 3)
        self.origin = self.tri.reshape(-1)[first]
        self.uv = uv.reshape(-1, 2)[first]
        return self


def fitted(proxy, body, verts):
    raw = np.stack([-verts[:, 0], verts[:, 1], -verts[:, 2]], -1) / body.scale + [0, body.floor, 0]
    out = (proxy.fit(raw) - [0, body.floor, 0]) * body.scale
    return np.stack([-out[:, 0], out[:, 1], -out[:, 2]], -1)


class People:
    def __init__(self, body, pack, atlas):
        self.body, self.pack, self.atlas = body, pack, atlas
        heads = Heads(body)
        self.shapes = [heads.identity(i) for i in range(len(IDENTITIES))]
        moves = {}
        for i, spec in enumerate(IDENTITIES):
            for name in EXPRESSIONS:
                moves[i, name] = heads.expression(name, spec["races"])
        self.moves = moves
        self.names = list(EXPRESSIONS)

    def stack(self, get):
        """Neutral then expression positions for every identity, per vertex."""
        columns = []
        for i, shape in enumerate(self.shapes):
            columns.append(get(shape))
            for name in self.names:
                columns.append(get(shape + self.moves[i, name]))
        return np.concatenate(columns, 1)

    def tuck(self, at, w, collar):
        """Draws the neck inside the collar and makes both bend together, so no
        skin can show through when the arms drop or the head turns."""
        n = len(collar.verts) // 6
        inner, top = collar.verts[n * 4:n * 5], collar.verts[n * 3:n * 4, 1]
        middle = inner.mean(0)
        polar = lambda p: (np.arctan2(p[:, 0] - middle[0], middle[2] - p[:, 2]), np.hypot(p[:, 0] - middle[0], p[:, 2] - middle[2]))
        angle, radius = polar(inner)
        order = np.argsort(angle)
        wrap = lambda a: np.concatenate([a[order][-1:], a[order], a[order][:1]])
        ring = np.concatenate([angle[order][-1:] - 2 * np.pi, angle[order], angle[order][:1] + 2 * np.pi])
        turn, reach = polar(at)
        follow = lambda a: np.interp(turn, ring, wrap(a))
        height = at[:, 1] - follow(top)
        limit = follow(radius) - .0040 + np.maximum(0, height) * .30 + np.maximum(0, height - .016) * 5
        near = height < .05
        k = np.where(near, np.minimum(1, limit / np.maximum(reach, 1e-6)), 1)
        moved = at.copy()
        moved[:, [0, 2]] = middle[[0, 2]] + (at[:, [0, 2]] - middle[[0, 2]]) * k[:, None]
        cloth_w = collar.weights[:n][:, [BONES.index(b) for b in RIG]]
        cloth_w = np.stack([follow(cloth_w[:, i]) for i in range(len(RIG))], 1)
        cloth_w /= cloth_w.sum(1, keepdims=True)
        mix = smoothstep(.030, .002, height)[:, None]
        return at - moved, w * (1 - mix) + cloth_w * mix

    def head(self, collar, target=None, detailed=False):
        b, h = self.body, self.body.human
        faces, corner = [], []
        for f, c in zip(b.faces, b.face_uvs):
            uv = h.uvs[c]
            name = island(uv.mean(0))
            low = b.verts[f, 1].min()
            if name in ("face", "neck") and low > 1.497 or name == "mouth" and low > 1.56:
                faces.append(tuple(f))
                corner.append(to_atlas(uv, name))
            elif low > 1.66 and .54 < uv[:, 1].mean() < .64 and uv[:, 0].mean() < .16 and (detailed or b.verts[f, 2].max() < -.128):
                # Inner lids and tear ducts.
                faces.append(tuple(f))
                corner.append(np.tile([(MOUTH[0] + 14) / HEAD_SIZE[0], (MOUTH[1] + 12) / HEAD_SIZE[1]], (len(f), 1)))
        used = sorted({i for f in faces for i in f})
        remap = {v: k for k, v in enumerate(used)}
        faces = [tuple(remap[i] for i in f) for f in faces]
        w = b.weights[used][:, [BONES.index(n) for n in RIG]]
        w = np.concatenate([w[:, :1] + (1 - w.sum(1, keepdims=True)), w[:, 1:]], 1)
        sink, w = self.tuck(b.verts[used], w, collar)
        positions = self.stack(lambda v: v[used] - sink)
        soup = Soup(np.mean(self.shapes, 0)[used] - sink, faces, corner, np.concatenate([w, positions], 1))
        if target:
            p = soup.verts
            top = self.atlas.eye[1]
            face = smoothstep(-.045, -.095, p[:, 2]) * smoothstep(top + .085, top + .045, p[:, 1]) * smoothstep(1.585, 1.60, p[:, 1])
            soup = soup.reduce(target, .05 + .70 * face)
        soup.add(self.eyes("high-poly" if detailed else "low-poly"))
        soup.add(self.teeth())
        return soup.split()

    def eyes(self, name):
        proxy = Proxy(os.path.join(self.pack, f"eyes/{name}/{name}.mhclo"))
        # The clear cornea shell is mapped to the lower right corner; the
        # shader supplies its reflection instead.
        solid = [i for i, c in enumerate(proxy.face_uvs) if not (proxy.uvs[c][:, 0].mean() > .85 and proxy.uvs[c][:, 1].mean() < .15)]
        proxy.faces, proxy.face_uvs = [proxy.faces[i] for i in solid], [proxy.face_uvs[i] for i in solid]
        x, y, w, h = EYES[0]
        corner = [np.stack([(x + proxy.uvs[c][:, 0] * w) / HEAD_SIZE[0], (y + (1 - proxy.uvs[c][:, 1]) * h) / HEAD_SIZE[1]], -1) for c in proxy.face_uvs]
        positions = self.stack(lambda v: fitted(proxy, self.body, v))
        weight = np.tile(SKULL, (len(positions), 1))
        return Soup(fitted(proxy, self.body, np.mean(self.shapes, 0)), [tuple(f) for f in proxy.faces], corner, np.concatenate([weight, positions], 1))

    def teeth(self):
        h, b = self.body.human, self.body
        faces, corner = [], []
        x, y, w, t = TEETH
        for group in ("helper-upper-teeth", "helper-lower-teeth"):
            fs = [h.faces[i] for i in h.groups[group]]
            pts = b.verts[np.concatenate(fs)]
            lo, hi, back = pts[:, 1].min(), pts[:, 1].max(), pts[:, 2].max()
            for f in fs:
                p = b.verts[f]
                u = .5 + np.arctan2(p[:, 0], back + .004 - p[:, 2]) / np.pi
                v = (hi - p[:, 1]) / (hi - lo)
                faces.append(tuple(f))
                corner.append(np.stack([(x + np.clip(u, .01, .99) * w) / HEAD_SIZE[0], (y + np.clip(v, .02, .98) * t) / HEAD_SIZE[1]], -1))
        used = sorted({i for f in faces for i in f})
        remap = {v: k for k, v in enumerate(used)}
        positions = self.stack(lambda v: v[used])
        weight = np.tile(SKULL, (len(used), 1))
        return Soup(np.mean(self.shapes, 0)[used], [tuple(remap[i] for i in f) for f in faces], corner, np.concatenate([weight, positions], 1))

    def write_heads(self, writer, soup, prefix, shirt):
        tri = triangles(soup.faces)
        n = len(IDENTITIES)
        weights = np.zeros((len(soup.verts), len(BONES)))
        weights[:, [BONES.index(k) for k in RIG]] = np.clip(soup.fields[:, :len(RIG)], 0, 1)
        stack = soup.fields[:, len(RIG):].reshape(len(soup.verts), n, len(self.names) + 1, 3)
        base = stack[:, 0, 0]
        ao = occlusion(base, vertex_normals(base, tri), [(base, tri), shirt], reach=.16)
        o, idx = soup.origin, soup.index
        colour = np.ones((len(o), 4))
        colour[:, 0] = ao[o]
        colour[:, 1] = self.atlas.scalp_at(base)[o]
        for i in range(n):
            v = stack[:, i, 0]
            normal = vertex_normals(v, tri)
            shapes = {name: (stack[o, i, k + 1], vertex_normals(stack[:, i, k + 1], tri)[o]) for k, name in enumerate(self.names)}
            writer.mesh(f"{prefix}{i}", v[o], normal[o], idx, soup.uv, color=colour, weights=weights[o], shapes=shapes)

    def limbs(self, target):
        b, h = self.body, self.body.human
        n = b.count
        arm = [BONES.index(s + p) for s in ("Left", "Right") for p in ("UpperArm", "LowerArm", "Hand", "Fingers", "Tips", "Thumb")]
        leg = [BONES.index(s + p) for s in ("Left", "Right") for p in ("UpperLeg", "LowerLeg")]
        v, w = b.verts[:n], b.weights[:n]
        keep = np.zeros(n, bool)
        along = np.zeros(n)
        for side in ("Left", "Right"):
            s, e, hand = (b.at[side + k] for k in ("UpperArm", "LowerArm", "Hand"))
            sign = -1 if side == "Left" else 1
            t = (v - s) @ (e - s) / ((e - s) @ (e - s))
            mine = (w[:, arm].sum(1) > .5) & (v[:, 0] * sign > 0)
            keep |= mine & (t > .30)
            f = (v - e) @ (hand - e) / ((hand - e) @ (hand - e))
            along = np.where(mine, np.where(t < 1, np.clip(t, 0, 1) * .4, .4 + np.clip(f, 0, 1.4) * .43), along)
        keep |= (w[:, leg].sum(1) > .5) & (v[:, 1] > .400) & (v[:, 1] < .80)
        faces, corner = [], []
        for f, c in zip(b.faces, b.face_uvs):
            if all(keep[i] for i in f):
                faces.append(tuple(f))
                uv = h.uvs[c]
                corner.append(np.stack([uv[:, 0], 1 - uv[:, 1]], -1))
        used = sorted({i for f in faces for i in f})
        remap = {k: i for i, k in enumerate(used)}
        fields = np.concatenate([w[used], along[used][:, None], (w[used][:, arm].sum(1) > .5)[:, None]], 1)
        soup = Soup(v[used], [tuple(remap[i] for i in f) for f in faces], corner, fields)
        # Knees and elbows must keep enough rings to bend.
        near = np.minimum(np.linalg.norm((v[used][:, None] - np.array([b.at[s + j] for s in ("Left", "Right") for j in ("LowerArm", "LowerLeg")])[None]), axis=2).min(1) / .10, 1)
        # Skin under cloth shrinks away so bent limbs stay inside the kit.
        shrink = vertex_normals(v, triangles(b.faces)[(triangles(b.faces) < n).all(1)])[used]
        bare = np.where(w[used][:, arm].sum(1) > .5, .014 * smoothstep(.285, .235, along[used]), .024 * smoothstep(.645, .73, v[used][:, 1]))
        soup.verts = soup.verts - shrink * bare[:, None]
        hands = w[used][:, [i for i in arm if BONES[i][-4:] in ("Hand", "gers", "Tips", "humb")]].sum(1) > .5
        return soup.reduce(target, np.where(hands, .55, 1 - .75 * near)).split()

    def write_limbs(self, writer, soup, cover):
        tri = triangles(soup.faces)
        normal = vertex_normals(soup.verts, tri)
        ao = occlusion(soup.verts, normal, [(soup.verts, tri)] + cover, reach=.12)
        o = soup.origin
        colour = np.stack([ao, soup.fields[:, 27].clip(0, 1), soup.fields[:, 28].clip(0, 1), np.ones(len(ao))], -1)
        writer.mesh("limbs", soup.verts[o], normal[o], soup.index, soup.uv, color=colour[o], weights=np.clip(soup.fields[:, :27], 0, 1)[o])

    def strands(self, writer, name, key):
        """A card hairstyle in head space."""
        proxy = Proxy(os.path.join(self.pack, f"hair/{name}/{name}.mhclo"))
        verts = fitted(proxy, self.body, self.body.verts) - self.body.at["Head"]
        soup = Soup(verts, [tuple(f) for f in proxy.faces], [np.stack([proxy.uvs[c][:, 0], 1 - proxy.uvs[c][:, 1]], -1) for c in proxy.face_uvs], np.zeros((len(verts), 1))).split()
        tri = triangles(soup.faces)
        normal = vertex_normals(verts, tri)
        # Bend shading towards a smooth skull so cards read as one mass.
        centre = np.array([0, .065, .005])
        skull = unit(verts - centre)
        flip = np.where((normal * skull).sum(1) < 0, -1, 1)[:, None]
        normal = unit(normal * flip * .55 + skull * .65)
        depth = np.linalg.norm(verts - centre, axis=1)
        ao = np.clip(.45 + .55 * smoothstep(.080, .118, depth), 0, 1) * (.72 + .28 * smoothstep(-.04, .05, verts[:, 1]))
        o = soup.origin
        colour = np.stack([ao, np.zeros(len(ao)), np.ones(len(ao)), np.ones(len(ao))], -1)
        writer.mesh(f"hair_{key}", verts[o], normal[o], soup.index, soup.uv, color=colour[o])

    def cap(self, writer, key, top, side, bumps=0., levels=1, globe=0., grain=.085):
        """Hair grown out of the scalp, faded at the sides. A globe radius fills
        the cut out to a sphere, which gives an afro its volume."""
        b, h = self.body, self.body.human
        faces, corner = [], []
        v = b.verts[:b.count]
        region = self.atlas.scalp_at(v)
        for f, c in zip(b.faces, b.face_uvs):
            uv = h.uvs[c]
            if island(uv.mean(0)) == "face" and region[f].max() > .12:
                faces.append(tuple(f))
                corner.append(to_atlas(uv, "face"))
        used = sorted({i for f in faces for i in f})
        remap = {k: i for i, k in enumerate(used)}
        faces = [tuple(remap[i] for i in f) for f in faces]
        ob = cloth.new_object("cap", v[used], faces)
        layer = ob.data.uv_layers.new(name="uv")
        layer.data.foreach_set("uv", np.concatenate(corner).ravel())
        if levels:
            m = ob.modifiers.new("s", "SUBSURF")
            m.levels = m.render_levels = levels
            cloth.apply_all(ob)
        verts, faces = cloth.arrays(ob)
        uvs = np.zeros(len(ob.data.loops) * 2)
        ob.data.uv_layers["uv"].data.foreach_get("uv", uvs)
        uvs, corner, at = uvs.reshape(-1, 2), [], 0
        for f in faces:
            corner.append(uvs[at:at + len(f)])
            at += len(f)
        bpy.data.objects.remove(ob)
        tri = triangles(faces)
        normal = vertex_normals(verts, tri)
        eye = self.atlas.eye[1]
        crown = smoothstep(eye - .012, eye + .085, verts[:, 1])
        inside = self.atlas.hairline(verts)
        # Rise out of the skin just outside the hairline, which the shader cuts.
        root = .0010 * smoothstep(-.012, -.005, inside)
        middle = b.at["Head"] + [0, .072, .016]
        away = unit(verts - middle)
        if globe:
            room = globe - np.linalg.norm(verts - middle, axis=1)
            thick = np.clip(room, side, top) * smoothstep(-.002, .010, inside)
        else:
            thick = (side + (top - side) * crown) * smoothstep(-.005, .015, inside)
        if bumps:
            rng = np.random.default_rng(11)
            seeds = unit(rng.normal(size=(420, 3)))
            d = unit(verts - (b.at["Head"] + [0, .065, .005]))
            dots = np.sort(d @ seeds.T, axis=1)[:, -2:]
            cell = np.arccos(np.clip(dots, -1, 1))
            thick = thick * (1 + bumps * (.9 - np.clip(cell[:, 1] / grain, 0, 1.6)))
        grow = unit(normal * .35 + away) if globe else normal
        lifted = verts + grow * (thick + root - .0006)[:, None]
        shade = vertex_normals(lifted, tri)
        soup = Soup(lifted, faces, corner, np.zeros((len(verts), 1))).split()
        o = soup.origin
        full = max(top, side)
        colour = np.stack([np.ones(len(verts)), np.clip(.5 + inside / .05, 0, 1), np.clip(thick / full, 0, 1), np.ones(len(verts))], -1)
        writer.mesh(f"hair_{key}", lifted[o] - b.at["Head"], shade[o], soup.index, soup.uv, color=colour[o])
