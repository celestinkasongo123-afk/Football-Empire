"""Heads with expressions, bare limbs and hair, ready for export."""
import os
import bpy
import numpy as np
import cloth
import skins
from body import BONES
from export import occlusion, triangles, vertex_normals, unit
from heads import EXPRESSIONS, IDENTITIES, SLIDERS, Heads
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
        self.pulls = [heads.slider(end) for _, ends in SLIDERS for end in ends]

    def stack(self, get):
        """Neutral then expression positions for every identity, per vertex."""
        columns = []
        for i, shape in enumerate(self.shapes):
            columns.append(get(shape))
            for name in self.names:
                columns.append(get(shape + self.moves[i, name]))
        # Slider ends follow as displacements of the average face.
        middle = np.mean(self.shapes, 0)
        still = get(middle)
        for pull in self.pulls:
            columns.append(get(middle + pull) - still)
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
        # The source has the upper row up behind the lip, where a smile never
        # shows it. Lower and a little longer, it fills the gap between the lips.
        upper = {i for k in h.groups["helper-upper-teeth"] for i in h.faces[k]}
        row = np.array([i in upper for i in used])

        def place(v):
            at = v[used].copy()
            top = at[row][:, 1].max()
            at[row, 1] = top - (top - at[row, 1]) * 1.12 - .0062
            at[row, 2] -= .0006
            return at
        rest = place(np.mean(self.shapes, 0))
        positions = self.stack(place)
        weight = np.tile(SKULL, (len(used), 1))
        return Soup(rest, [tuple(remap[i] for i in f) for f in faces], corner, np.concatenate([weight, positions], 1))

    def write_heads(self, writer, soup, prefix, shirt):
        tri = triangles(soup.faces)
        n = len(IDENTITIES)
        weights = np.zeros((len(soup.verts), len(BONES)))
        weights[:, [BONES.index(k) for k in RIG]] = np.clip(soup.fields[:, :len(RIG)], 0, 1)
        faces = n * (len(self.names) + 1) * 3
        pulls = soup.fields[:, len(RIG) + faces:].reshape(len(soup.verts), len(self.pulls), 3)
        stack = soup.fields[:, len(RIG):len(RIG) + faces].reshape(len(soup.verts), n, len(self.names) + 1, 3)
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
        # Displacement and change of normal for both ends of every slider.
        middle = stack[:, :, 0].mean(1)
        rest = vertex_normals(middle, tri)
        rows = []
        for k in range(len(self.pulls)):
            move = pulls[:, k]
            bend = vertex_normals(middle + move, tri) - rest
            rows += [move[o], bend[o]]
        writer.table(f"sliders_{prefix}", np.stack(rows))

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

    def scalp(self, writer, key, levels):
        """Bare hair-bearing skin in head space. The game stacks copies of it into
        layers of standing hair. Green carries the distance to the hairline."""
        b, h = self.body, self.body.human
        v = b.verts[:b.count]
        region = self.atlas.hairline(v)
        faces, corner = [], []
        for f, c in zip(b.faces, b.face_uvs):
            uv = h.uvs[c]
            if island(uv.mean(0)) == "face" and region[f].max() > -.012:
                faces.append(tuple(f))
                corner.append(to_atlas(uv, "face"))
        used = sorted({i for f in faces for i in f})
        remap = {k: i for i, k in enumerate(used)}
        faces = [tuple(remap[i] for i in f) for f in faces]
        ob = cloth.new_object("scalp", v[used], faces)
        ob.data.uv_layers.new(name="uv").data.foreach_set("uv", np.concatenate(corner).ravel())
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
        normal = vertex_normals(verts, triangles(faces))
        inside = self.atlas.hairline(verts)
        soup = Soup(verts, faces, corner, np.zeros((len(verts), 1))).split()
        o = soup.origin
        colour = np.stack([np.ones(len(verts)), np.clip(.5 + inside / .05, 0, 1), np.zeros(len(verts)), np.ones(len(verts))], -1)
        writer.mesh(key, verts[o] - b.at["Head"], normal[o], soup.index, soup.uv, color=colour[o])

    def surface(self, away):
        """Where rays from the middle of the skull leave the skin, and which way it faces."""
        b = self.body
        from mathutils.bvhtree import BVHTree
        if not hasattr(self, "tree"):
            v = b.verts[:b.count]
            self.tree = BVHTree.FromPolygons([tuple(p) for p in v], [tuple(f) for f in b.faces if v[f, 1].min() > 1.55])
        middle = b.at["Head"] + [0, .058, .012]
        out = []
        for d in away:
            hit, normal, _, _ = self.tree.ray_cast(tuple(middle + np.array(d) * .3), tuple(-np.array(d)))
            out.append((np.array(hit), np.array(normal)))
        return out

    def ropes(self, writer, key, roots, length, radius, sides=5, steps=7, flow=.0, tuft=1.0):
        """Locks and braids: tubes that leave the scalp and hang under their own weight."""
        b = self.body
        rng = np.random.default_rng(5)
        verts, faces, uv, shade = [], [], [], []
        middle = b.at["Head"] + [0, .058, .012]
        neck = b.at["Head"] + [0, -.060, .024]
        for index, (root, normal) in enumerate(self.surface(roots)):
            reach = length * rng.uniform(.84, 1.06)
            # Roots near the crown lie on top of the ones further down.
            layer = .004 + .020 * smoothstep(.02, .10, root[1] - middle[1]) * rng.uniform(.55, 1.0)
            p = root - normal * .003
            # Everything falls away from the face and the parting on the crown.
            away = np.array([np.sign(root[0] + rng.uniform(-.01, .01)) * .55, .0, .75 if root[2] < middle[2] else .45])
            way = unit((normal * 1.1 + away * .5)[None])[0]
            wobble = rng.uniform(-1, 1, 3) * .16
            path = [p]
            for s in range(steps):
                t = (s + 1) / steps
                way = unit((way * .42 + np.array([0, -1.0, flow]) * (.35 + .75 * t) + away * .34 * (1 - t) + wobble * .3)[None])[0]
                p = p + way * reach / steps
                gap = p - middle
                far = np.linalg.norm(gap)
                hit = self.surface([gap / far])[0][0]
                room = np.linalg.norm(hit - middle) + layer * min(1, t * 2.2) + radius * .7
                if far < room and p[1] > middle[1] - .085: p = middle + gap / far * room
                # Then outside the neck.
                if p[1] < middle[1] - .07:
                    gap = (p - neck) * [1, 0, 1]
                    far = np.linalg.norm(gap)
                    if far < .078 + layer * .5: p = p + gap / max(far, 1e-5) * (.078 + layer * .5 - far)
                path.append(p)
            path = np.array(path)
            base = len(verts)
            along = unit(np.gradient(path, axis=0))
            side = unit(np.cross(along, normal + [.01, .02, .03]))
            up = np.cross(side, along)
            for s in range(steps + 1):
                t = s / steps
                r = radius * (1 - .30 * t) * (.35 if s == steps else 1) * tuft
                for k in range(sides):
                    a = 2 * np.pi * k / sides
                    verts.append(path[s] + (side[s] * np.cos(a) + up[s] * np.sin(a)) * r)
                    uv.append((k / sides * .25 + root[0] * 3, t * reach * 16))
                    shade.append(.42 + .58 * smoothstep(0, .35, t))
            for s in range(steps):
                for k in range(sides):
                    q = base + s * sides + k, base + s * sides + (k + 1) % sides
                    faces.append((q[0], q[1], q[1] + sides, q[0] + sides))
        verts, uv, shade = np.array(verts), np.array(uv), np.array(shade)
        tri = triangles(faces)
        normal = vertex_normals(verts, tri)
        colour = np.stack([shade, np.ones(len(verts)), np.ones(len(verts)), np.ones(len(verts))], -1)
        writer.mesh(key, verts - b.at["Head"], normal, tri, uv, color=colour)

    def cards(self, writer, key, roots, plan, seed=11):
        """Layered strips of strands for styles with length and movement.

        plan(root, rng) describes one strip from its root, relative to the skull:
        length, lift off the scalp, flow direction, drop under gravity, wave
        size and count, width and the column of hair_cards.webp to use."""
        from skins import smoothstep
        b = self.body
        rng = np.random.default_rng(seed)
        middle = b.at["Head"] + [0, .058, .012]
        neck = b.at["Head"] + [0, -.060, .024]
        spots = self.surface(roots)
        edge = self.atlas.hairline(np.array([p for p, _ in spots]))
        verts, faces, uv, colour, normals = [], [], [], [], []
        for (root, normal), inside in zip(spots, edge):
            spec = plan(root - middle, rng)
            if inside < spec.get("edge", .002): continue
            steps = spec.get("steps", 6)
            reach, lift, drop = spec["length"], spec["lift"], spec["drop"]
            flow = np.array(spec["flow"], float) + rng.normal(0, spec.get("stray", .12), 3)
            flow = flow - normal * flow.dot(normal)
            flow = flow / max(np.linalg.norm(flow), 1e-5)
            way = unit((normal * lift + flow)[None])[0]
            layer = spec.get("layer", .006) * rng.uniform(.5, 1.25)
            phase, turns, wave = rng.uniform(0, 2 * np.pi), spec.get("turns", 1.5) * rng.uniform(.8, 1.2), spec.get("wave", .004)
            path, outs = [root - normal * .002], [normal]
            for s in range(steps):
                t = (s + 1) / steps
                here = path[-1] - middle
                out = here / np.linalg.norm(here)
                along = flow - out * flow.dot(out)
                fall = np.array([0, -1., 0])
                way = unit((way * .55 + along * .55 + fall * drop * t + out * lift * .30 * (1 - 1.6 * t))[None])[0]
                p = path[-1] + way * reach / steps
                gap = p - middle
                far = np.linalg.norm(gap)
                hit = self.surface([gap / far])[0]
                room = np.linalg.norm(hit[0] - middle) + layer * min(1, t * 2.5) + .0015
                if far < room and p[1] > middle[1] - .100: p = middle + gap / far * room
                if p[1] < middle[1] - .075:
                    gap = (p - neck) * [1, 0, 1]
                    far = np.linalg.norm(gap)
                    if far < .074 + layer: p = p + gap / max(far, 1e-5) * (.074 + layer - far)
                path.append(p)
                outs.append(out)
            path, outs = np.array(path), np.array(outs)
            along = unit(np.gradient(path, axis=0))
            side = unit(np.cross(along, outs))
            t = np.linspace(0, 1, steps + 1)
            path = path + side * (np.sin(phase + t * turns * 2 * np.pi) * wave * smoothstep(0, .35, t))[:, None] + outs * (np.cos(phase * 1.7 + t * turns * 2 * np.pi) * wave * .6 * smoothstep(0, .35, t))[:, None]
            half = spec["width"] * .5 * rng.uniform(.8, 1.2)
            column = rng.integers(*spec.get("columns", (0, 6)))
            flip = rng.random() < .5
            tone = rng.uniform(0, 1)
            under = np.clip(.52 + .48 * smoothstep(0, .30, t) + .1 * (layer / .010 - .6), .35, 1)
            base = len(verts)
            for s in range(steps + 1):
                w = half * (.42 + .58 * smoothstep(0, .28, t[s])) * (1 - .25 * t[s])
                for k, u in enumerate((-1, 0, 1)):
                    # A slight arch across the strip rounds each lock.
                    verts.append(path[s] + side[s] * u * w + outs[s] * (.22 * w * (1 - u * u)))
                    normals.append(outs[s] + side[s] * u * .55)
                    uv.append(((column + .5 + (.5 if not flip else -.5) * u * .96) / 8, .01 + .98 * t[s]))
                    colour.append((under[s], tone, 1 - t[s], 1))
            for s in range(steps):
                for k in range(2):
                    q = base + s * 3 + k
                    faces.append((q, q + 1, q + 4, q + 3))
        verts = np.array(verts)
        writer.mesh(key, verts - b.at["Head"], unit(np.array(normals)), triangles(faces), np.array(uv), color=np.array(colour, float))

    def bun(self, writer, key, at, size):
        """A tied knot of hair with a wound surface."""
        b = self.body
        verts, faces, uv, shade = [], [], [], []
        rings, sides = 13, 18
        for i in range(rings):
            v = np.pi * i / (rings - 1)
            for k in range(sides):
                u = 2 * np.pi * k / sides
                wind = 1 + .055 * np.cos(3 * u + 5 * v)
                verts.append(np.array([np.sin(v) * np.cos(u), np.cos(v) * .80, np.sin(v) * np.sin(u)]) * size * wind)
                uv.append((k / sides * 1.6 + v * .35, i / rings * .9))
                shade.append(.55 + .45 * np.sin(v))
        for i in range(rings - 1):
            for k in range(sides):
                n = (k + 1) % sides
                faces.append((i * sides + k, i * sides + n, (i + 1) * sides + n, (i + 1) * sides + k))
        verts = np.array(verts)
        tilt = np.array([[1, 0, 0], [0, np.cos(.7), -np.sin(.7)], [0, np.sin(.7), np.cos(.7)]])
        verts = verts @ tilt.T + at
        tri = triangles(faces)
        normal = vertex_normals(verts, tri)
        if ((verts - at) * normal).sum() < 0:
            tri, normal = tri[:, ::-1], -normal
        colour = np.stack([np.array(shade), np.ones(len(verts)), np.ones(len(verts)), np.ones(len(verts))], -1)
        writer.mesh(key, verts, normal, tri, np.array(uv), color=colour)

    def polo(self, writer, key, collar):
        """A fold-down collar that follows the neck of the shirt and opens at the
        front. Red runs from the fold to the free edge, for the trim lines."""
        b = self.body
        n = len(collar.verts) // 6
        ring = collar.verts[:n]
        centre = ring.mean(0)
        around = np.arctan2(ring[:, 0] - centre[0], -(ring[:, 2] - centre[2]))
        # Even steps from one side of the opening round the back to the other.
        order = np.argsort(around)
        steps = np.linspace(.15, 2 * np.pi - .15, 53)
        at = np.where(steps > np.pi, steps - 2 * np.pi, steps)
        wrap = lambda k: np.interp(at, np.concatenate([around[order] - 2 * np.pi, around[order], around[order] + 2 * np.pi]), np.tile(ring[order, k], 3))
        base = np.stack([wrap(0), wrap(1), wrap(2)], -1)
        out = np.stack([np.sin(at), np.zeros_like(at), -np.cos(at)], -1)
        # Longer points at the front, a shallower leaf at the back.
        front = np.clip((np.abs(np.abs(at)) < 1.2) * (1 - np.abs(at) / 1.2), 0, 1) ** .8
        leaf = .034 + .020 * front
        lean = np.stack([np.sign(np.sin(at)) * .30 * front, -np.ones_like(at), np.zeros_like(at)], -1)
        up = np.array([0, 1., 0])
        rows = [base + out * .002 + up * .006, base + out * .001 + up * .022, base + out * .003 + up * .0295, base + out * .009 + up * .0300]
        rows += [base + out * (.009 + .012 * t + .010 * t * front)[:, None] * 1.0 + up * .0300 + lean * (leaf * t)[:, None] for t in (.35, .70, 1.0)]
        tone = [0, 0, 0, .08, .35, .70, 1.0]
        verts = np.concatenate(rows)
        faces, m = [], len(at)
        for r in range(len(rows) - 1):
            for k in range(m - 1): faces.append((r * m + k, r * m + k + 1, (r + 1) * m + k + 1, (r + 1) * m + k))
        tri = triangles(faces)
        ends = np.minimum(np.abs(np.arange(m)), m - 1 - np.arange(m)) / 3.0
        colour = np.concatenate([np.stack([np.full(m, v), np.clip(ends, 0, 1), np.ones(m), np.ones(m)], -1) for v in tone])
        uv = np.concatenate([np.stack([steps * .8, np.full(m, v)], -1) for v in tone])
        writer.mesh(key, verts - b.at["Head"], vertex_normals(verts, tri), tri, uv, color=colour)

    def headband(self, writer, key):
        """Elastic band around the hairline. Fits over every short cut."""
        b = self.body
        turns = 56
        verts, faces, uv = [], [], []
        rows = [(-.012, .0012), (-.012, .0050), (.0, .0066), (.012, .0050), (.012, .0012)]
        base = b.at["Head"] + [0, 0, 0]
        for k in range(turns):
            a = 2 * np.pi * k / turns
            d = np.array([np.sin(a), 0, -np.cos(a)])
            height = self.atlas.eye[1] + .050 - .034 * (1 - np.cos(a)) * .5
            ray = np.array([0, height, -.045])
            hit = self.outline(ray, d)
            for lift, out in rows:
                verts.append(hit + d * out + [0, lift, 0])
                uv.append((k / turns * 8, lift * 30 + .5))
        n = len(rows)
        for k in range(turns):
            m = (k + 1) % turns
            for r in range(n - 1):
                faces.append((k * n + r, m * n + r, m * n + r + 1, k * n + r + 1))
        verts = np.array(verts)
        tri = triangles(faces)
        normal = vertex_normals(verts, tri)
        if ((verts - verts.mean(0)) * [1, 0, 1] * normal).sum() < 0:
            tri, normal = tri[:, ::-1], -normal
        writer.mesh(key, verts - base, normal, tri, np.array(uv), color=np.ones((len(verts), 4)))

    def outline(self, origin, away):
        self.surface([])
        hit = self.tree.ray_cast(tuple(origin + away * .3), tuple(-away))[0]
        return np.array(hit)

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
