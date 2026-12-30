"""Builds a film set from boxes and Poly Haven furniture, bakes its light with Cycles and stores it for the game.

Everything is written in game coordinates: metres, +Y up, people look along -Z when their yaw is 0.
A set becomes art/sets/NAME.bin (geometry, marks) and art/sets/NAME.webp (light). Furniture shares one
picture sheet, art/sets/props.webp, floors and walls use art/sets/tile_*.webp. See world/film_set.gd.
"""
import json, math, struct
import pack
from pathlib import Path
import bpy, cv2, numpy as np, pyoidn, xatlas, zstandard

ROOT = Path(__file__).resolve().parents[2]; OUT = ROOT / "art/sets"
BRIGHT = 6.0	# the light map holds values from 0 to this, as square roots
# Tile: file at Poly Haven, metres per repeat, grey (its colour is taken out, so that any tint fits).
TILES = {"plain": None, "oak": ("wood_floor", 2.0, 0), "laminate": ("laminate_floor_02", 2.4, 0), "parquet": ("herringbone_parquet", 1.6, 0), "ply": ("plywood", 1.2, 0), "dark": ("dark_wood", 1.4, 0), "panel": ("wooden_panels", 1.6, 0),
         "carpet": ("dirty_carpet", .9, 1), "plaster": ("painted_plaster_wall", 2.6, 1), "leather": ("leather_white", .8, 1), "brick": ("factory_brick", 1.7, 0), "white_brick": ("painted_brick", 1.8, 1), "concrete": ("concrete_wall_008", 3.0, 1), "screed": ("concrete_floor_02", 3.0, 1),
         "rubber": ("rubber_tiles", 1.6, 0), "tiles": ("long_white_tiles", 1.3, 1), "slabs": ("large_floor_tiles_02", 1.8, 1), "asphalt": ("asphalt_02", 3.0, 1), "cobbles": ("cobblestone_floor_04", 2.0, 0), "sand": ("coast_sand_01", 3.0, 0)}


def turn(yaw, pitch=0.0, roll=0.0):
    c, s = math.cos(yaw), math.sin(yaw); y = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]); c, s = math.cos(pitch), math.sin(pitch); x = np.array([[1, 0, 0], [0, c, -s], [0, s, c]]); c, s = math.cos(roll), math.sin(roll)
    return y @ x @ np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def rgb(tint):
    """Colour as written on the web to linear light."""
    if isinstance(tint, str): tint = [int(tint[i:i + 2], 16) / 255 for i in (0, 2, 4)]; return np.array([c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4 for c in tint])
    return np.array(tint, float)


class Store:
    """The furniture, thinned out, with its pictures on one sheet."""
    SIDE = 2048

    def __init__(self, folder, wishes):
        self.items, self.folder = {}, Path(folder); self.sheet = np.zeros((self.SIDE, self.SIDE, 3), np.uint8); self.spots = []; wants = []
        for name, (tris, size, parts) in wishes.items():
            made = self.load(name, tris, parts); self.items[name] = made
            for k, (_, picture) in enumerate(made): wants.append((size if k == 0 or len(made) == 1 else max(64, size // 2), name, k, picture))
        x = y = row = 0
        wants = [(int(w[0] * 1.34), *w[1:]) for w in wants]
        for size, name, k, picture in sorted(wants, key=lambda w: (-w[0], w[1])):
            if x + size > self.SIDE: x, y, row = 0, y + row, 0
            if y + size > self.SIDE: raise SystemExit(f"The sheet is full at {name}")
            image = cv2.imread(str(picture)) if picture else np.full((8, 8, 3), 128, np.uint8)
            self.sheet[y:y + size, x:x + size] = cv2.resize(image, (size, size), interpolation=cv2.INTER_AREA)[:, :, ::-1]
            mesh = self.items[name][k][0]; edge = 1.5 / size; uv = np.clip(mesh["uv"] - np.floor(mesh["uv"].reshape(-1, 3, 2).mean(1)).repeat(3, 0), edge, 1 - edge)
            mesh["uv"] = np.stack([(x + uv[:, 0] * size) / self.SIDE, (y + (1 - uv[:, 1]) * size) / self.SIDE], 1); x += size; row = max(row, size)
        self.used = y + row

    def loose(self, names):
        """Furniture that is put up on its own, outside or in somebody's hands, lit by the lamps of the moment."""
        groups, blob = [], b""
        for name in names:
            P = np.concatenate([m["at"] for m, _ in self.items[name]]).astype(np.float32); N = np.concatenate([m["n"] for m, _ in self.items[name]]); T = np.concatenate([m["uv"] for m, _ in self.items[name]])
            key = np.concatenate([np.round(P * 4096), np.round(N * 64), np.round(T * 8192)], 1).astype(np.int64); _, first, idx = np.unique(key, axis=0, return_index=True, return_inverse=True); idx = idx.reshape(-1); P, N, T = P[first], N[first], T[first]
            n, data = pack.group(np.round(P / 6 * 32767), np.round(N * 127), np.round(T * 32767), np.zeros((len(P), 2)), np.tile([255, 255, 255, 0], (len(P), 1)), idx); groups.append({"tile": "props", "name": name, "verts": n, "faces": len(idx) // 3, "span": 1.0, "wide": n > 65535}); blob += data
        pack.save(OUT / "loose.bin", {"reach": 6.0, "groups": groups, "marks": {}, "sheets": {}, "lights": []}, blob); print("loose things:", (OUT / "loose.bin").stat().st_size // 1024, "KB")

    def load(self, name, tris, parts):
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        bpy.ops.import_scene.gltf(filepath=str(self.folder / name / f"{name}.gltf")); found = [o for o in bpy.data.objects if o.type == "MESH" and (not parts or any(p in o.name for p in parts))]
        if parts and not found: raise SystemExit(f"{name} has {[o.name for o in bpy.data.objects]}")
        total = sum(len(o.data.polygons) for o in found); groups = {}
        for o in found:
            if total > tris and len(o.data.polygons) > 60: w = o.modifiers.new("weld", "WELD"); w.merge_threshold = .0006; m = o.modifiers.new("thin", "DECIMATE"); m.ratio = max(.005, tris / total)
            mesh = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); mesh.calc_loop_triangles(); mw = np.array(o.matrix_world); nw = np.linalg.inv(mw[:3, :3]).T
            co = np.array([v.co[:] for v in mesh.vertices]) @ mw[:3, :3].T + mw[:3, 3]; no = np.array([n.vector[:] for n in mesh.corner_normals]) @ nw.T; layer = mesh.uv_layers.active; uv = np.array([l.uv[:] for l in layer.data]) if layer else np.zeros((len(mesh.loops), 2))
            for mat in range(max(1, len(mesh.materials))):
                loops = np.array([t.loops[:] for t in mesh.loop_triangles if t.material_index == mat]).reshape(-1)
                if len(loops) == 0: continue
                verts = np.array([mesh.loops[int(l)].vertex_index for l in loops]); material = mesh.materials[mat] if mesh.materials else None
                picture = next((bpy.path.abspath(n.image.filepath) for n in (material.node_tree.nodes if material and material.node_tree else []) if n.type == "TEX_IMAGE" and n.image and any(k in n.image.filepath for k in ("diff", "col", "alb"))), None)
                g = groups.setdefault(picture, {"at": [], "n": [], "uv": []}); g["at"].append(co[verts]); g["n"].append(no[loops]); g["uv"].append(uv[loops])
        out = []; low = np.min([np.concatenate(g["at"]).min(0) for g in groups.values()], 0); high = np.max([np.concatenate(g["at"]).max(0) for g in groups.values()], 0); mid = (low + high) / 2; mid[2] = low[2]
        for picture, g in groups.items():
            # Blender has Z up, the game Y. Furniture stands on the floor, in the middle of its base.
            at = np.concatenate(g["at"]) - mid; n = np.concatenate(g["n"]); n /= np.maximum(1e-6, np.linalg.norm(n, axis=1, keepdims=True)); swap = lambda v: np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1); out.append(({"at": swap(at), "n": swap(n), "uv": np.concatenate(g["uv"])}, picture))
        size = high - low; print(f"{name:28} {sum(len(m['at']) for m, _ in out) // 3:6} triangles, {size[0]:.2f} x {size[2]:.2f} x {size[1]:.2f}"); return out


class Set:
    def __init__(self, name, store, sky=(.0, .0, .0), samples=96, side=1024):
        self.name, self.store, self.sky, self.samples, self.side = name, store, sky, samples, side; self.level = .62  # how bright it is on average
        self.parts, self.lamps, self.marks, self.sheets, self.lights = [], [], {}, {}, []

    # ---- geometry ----
    def add(self, tile, at, n, uv, tint="ffffff", club=0, glow=0.0):
        """Loose triangles. club: 1 and 2 are painted in the colours of the club. glow: shines by itself."""
        self.parts.append({"tile": tile, "at": np.asarray(at, float), "n": np.asarray(n, float), "uv": np.asarray(uv, float), "tint": rgb(tint), "club": club, "glow": glow})

    def quad(self, corners, tile="plain", tint="ffffff", club=0, glow=0.0, uv=None):
        """Four corners, counter-clockwise from the side that is seen."""
        a, b, c, d = map(np.array, corners); n = np.cross(b - a, d - a); n = n / np.linalg.norm(n); w, h = np.linalg.norm(b - a), np.linalg.norm(d - a); size = TILES[tile][1] if TILES.get(tile) else 1.0
        t = uv if uv is not None else [(0, h / size), (w / size, h / size), (w / size, 0), (0, 0)]; self.add(tile, [a, b, c, a, c, d], [n] * 6, [t[0], t[1], t[2], t[0], t[2], t[3]], tint, club, glow)

    def box(self, size, at, tile="plain", tint="ffffff", yaw=0.0, pitch=0.0, roll=0.0, bevel=0.0, club=0, glow=0.0, skip=""):
        """at is the middle of the box. skip leaves faces out, letters of l r d u b f."""
        x, y, z = np.array(size) / 2; m = turn(yaw, pitch, roll); at = np.array(at, float); b = min(bevel, x * .9, y * .9, z * .9); X, Y, Z = x - b, y - b, z - b; faces = []
        for key, n, u, v, w, h, o in (("f", (0, 0, 1), (1, 0, 0), (0, 1, 0), X, Y, z), ("b", (0, 0, -1), (-1, 0, 0), (0, 1, 0), X, Y, z), ("r", (1, 0, 0), (0, 0, -1), (0, 1, 0), Z, Y, x), ("l", (-1, 0, 0), (0, 0, 1), (0, 1, 0), Z, Y, x), ("u", (0, 1, 0), (1, 0, 0), (0, 0, -1), X, Z, y), ("d", (0, -1, 0), (1, 0, 0), (0, 0, 1), X, Z, y)):
            if key not in skip: n, u, v = map(np.array, (n, u, v)); faces.append([n * o - u * w - v * h, n * o + u * w - v * h, n * o + u * w + v * h, n * o - u * w + v * h])
        for f in faces: self.quad([m @ c + at for c in f], tile, tint, club, glow)
        if b > 0:
            # Bevelled edges catch the light. They are what makes a box look like furniture.
            for i, j, k, A, B, C in ((0, 1, 2, x, y, Z), (1, 2, 0, y, z, X), (2, 0, 1, z, x, Y)):
                for si in (-1, 1):
                    for sj in (-1, 1):
                        def pt(p, q, r): v = np.zeros(3); v[i], v[j], v[k] = si * p, sj * q, r; return m @ v + at
                        c = [pt(A, B - b, -C), pt(A, B - b, C), pt(A - b, B, C), pt(A - b, B, -C)]; out = np.cross(c[1] - c[0], c[3] - c[0]) @ (sum(c) / 4 - pt(0, 0, 0)); self.quad(c if out > 0 else c[::-1], tile, tint, club, glow)

    def tube(self, r, tall, at, tile="plain", tint="ffffff", sides=20, yaw=0.0, pitch=0.0, roll=0.0, top=None, caps=True, club=0, glow=0.0):
        m = turn(yaw, pitch, roll); at = np.array(at, float); q = r if top is None else top; ring = [(math.cos(2 * math.pi * k / sides), math.sin(2 * math.pi * k / sides)) for k in range(sides + 1)]; P, N, U = [], [], []
        for (c, s), (d, t) in zip(ring, ring[1:]):
            k = ring.index((c, s)) / sides; a, b, e, f = (r * c, -tall / 2, r * s), (r * d, -tall / 2, r * t), (q * d, tall / 2, q * t), (q * c, tall / 2, q * s)
            P += [a, f, e, a, e, b]; N += [(c, 0, s), (c, 0, s), (d, 0, t), (c, 0, s), (d, 0, t), (d, 0, t)]; U += [(k * 6 * r, 0), (k * 6 * r, tall), (k * 6 * r + .3, tall), (k * 6 * r, 0), (k * 6 * r + .3, tall), (k * 6 * r + .3, 0)]
            if caps: P += [f, (0, tall / 2, 0), e, a, b, (0, -tall / 2, 0)]; N += [(0, 1, 0)] * 3 + [(0, -1, 0)] * 3; U += [(c, s), (0, 0), (d, t)] * 2
        self.add(tile, np.array(P, float) @ m.T + at, np.array(N, float) @ m.T, U, tint, club, glow)

    def ball(self, r, at, tile="plain", tint="ffffff", sides=16, squash=1.0, glow=0.0, club=0):
        P, N, U = [], [], []; rows = sides // 2
        for i in range(rows):
            for k in range(sides):
                f = lambda a, b: np.array([math.sin(math.pi * a / rows) * math.cos(2 * math.pi * b / sides), math.cos(math.pi * a / rows), math.sin(math.pi * a / rows) * math.sin(2 * math.pi * b / sides)]); a, b, c, d = f(i, k), f(i, k + 1), f(i + 1, k + 1), f(i + 1, k)
                for t in ((a, b, c), (a, c, d)): P += t; N += t; U += [(v[0], v[1]) for v in t]
        self.add(tile, np.array(P) * [r, r * squash, r] + np.array(at), N, U, tint, club, glow)

    def prop(self, name, at, yaw=0.0, scale=1.0, tint="ffffff", pitch=0.0, roll=0.0):
        m = turn(yaw, pitch, roll)
        for mesh, _ in self.store.items[name]: self.add("props", mesh["at"] * scale @ m.T + np.array(at, float), mesh["n"] @ m.T, mesh["uv"], tint)

    def room(self, wide, deep, tall, floor=("oak", "ffffff"), wall=("plaster", "ffffff"), ceiling=("plain", "e8e8e6"), at=(0, 0), skirting="e9e6df", holes={}):
        """Walls look inwards only, so a camera may stand behind them. holes: wall letter to [left, right, bottom, top] as seen from inside."""
        x0, x1, z0, z1 = at[0] - wide / 2, at[0] + wide / 2, at[1] - deep / 2, at[1] + deep / 2
        self.quad([(x0, 0, z1), (x1, 0, z1), (x1, 0, z0), (x0, 0, z0)], *floor[:2]); walls = {"n": ((x0, z0), (x1, z0)), "e": ((x1, z0), (x1, z1)), "s": ((x1, z1), (x0, z1)), "w": ((x0, z1), (x0, z0))}
        if ceiling: self.quad([(x0, tall, z0), (x1, tall, z0), (x1, tall, z1), (x0, tall, z1)], *ceiling[:2])
        for key, (a, b) in walls.items():
            a, b = np.array(a), np.array(b); long = np.linalg.norm(b - a); d = (b - a) / long; look = wall[key] if isinstance(wall, dict) else wall; size = TILES[look[0]][1] if TILES.get(look[0]) else 1.0
            if look is None: continue
            cuts = [(0, long, 0, tall)]
            for l, r, lo, hi in holes.get(key, []):
                new = []
                for A, B, C, D in cuts:
                    if r <= A or l >= B or hi <= C or lo >= D: new.append((A, B, C, D)); continue
                    new += [(A, max(A, l), C, D), (min(B, r), B, C, D), (max(A, l), min(B, r), C, max(C, lo)), (max(A, l), min(B, r), min(D, hi), D)]
                cuts = [c for c in new if c[1] - c[0] > 1e-3 and c[3] - c[2] > 1e-3]
            for A, B, C, D in cuts: p = lambda u, y: (a[0] + d[0] * u, y, a[1] + d[1] * u); self.quad([p(A, C), p(B, C), p(B, D), p(A, D)], look[0], look[1], look[2] if len(look) > 2 else 0, uv=[(A / size, -C / size), (B / size, -C / size), (B / size, -D / size), (A / size, -D / size)])
            if skirting:
                inward = np.array([-d[1], d[0]]); free = [(0, long)]
                for l, r, lo, hi in holes.get(key, []):
                    if lo < .1: free = [q for A, B in free for q in ((A, min(B, l)), (max(A, r), B)) if q[1] - q[0] > .01]
                for A, B in free: mid = a + d * (A + B) / 2 + inward * .012; self.box((B - A, .10, .024), (mid[0], .05, mid[1]), tint=skirting, yaw=-math.atan2(d[1], d[0]), skip="bd")

    # ---- light and people ----
    def area(self, at, aim, size, power, tint="ffffff"): self.lamps.append(("AREA", at, aim, size, power, rgb(tint)))
    def bulb(self, at, power, tint="ffd9a8", size=.06): self.lamps.append(("POINT", at, None, size, power, rgb(tint)))
    def spot(self, at, aim, power, tint="fff0dc", angle=50, size=.05): self.lamps.append(("SPOT", at, aim, (angle, size), power, rgb(tint)))
    def sun(self, aim, power, tint="fff2dc", size=2.0): self.lamps.append(("SUN", None, aim, size, power, rgb(tint)))
    def mark(self, name, at, yaw=0.0, seat=None): self.marks[name] = [round(float(v), 3) for v in at] + [round(yaw, 3), -1 if seat is None else seat]
    def sheet(self, name, at, size, yaw=0.0, pitch=0.0, bright=True): self.sheets[name] = {"at": list(at), "size": list(size), "yaw": yaw, "pitch": pitch, "bright": bright}
    def live(self, kind, at, aim, power, tint, reach=6.0, shadow=False, angle=50): self.lights.append({"kind": kind, "at": at, "aim": aim, "power": power, "tint": tint, "reach": reach, "shadow": shadow, "angle": angle})

    # ---- baking ----
    def bake(self):
        P = np.concatenate([p["at"] for p in self.parts]).astype(np.float32); N = np.concatenate([p["n"] for p in self.parts]).astype(np.float32); T = np.concatenate([p["uv"] for p in self.parts]).astype(np.float32); which = np.concatenate([np.full(len(p["at"]), k) for k, p in enumerate(self.parts)])
        # Weld what is the same, then ask xatlas for a flat map of everything.
        key = np.concatenate([np.round(P * 4096), np.round(N * 64), np.round(T * 4096), which[:, None]], 1).astype(np.int64); _, first, inverse = np.unique(key, axis=0, return_index=True, return_inverse=True); inverse = inverse.reshape(-1); P, N, T, which = P[first], N[first], T[first], which[first]; faces = inverse.reshape(-1, 3).astype(np.uint32)
        good = (faces[:, 0] != faces[:, 1]) & (faces[:, 1] != faces[:, 2]) & (faces[:, 0] != faces[:, 2]) & (np.linalg.norm(np.cross(P[faces[:, 1]] - P[faces[:, 0]], P[faces[:, 2]] - P[faces[:, 0]]), axis=1) > 1e-7); faces = faces[good]
        # Small things get less room on the light map than walls and floors.
        room = np.ones(len(P)); atlas = xatlas.Atlas(); atlas.add_mesh(P, faces, N); chart = xatlas.ChartOptions(); chart.max_iterations = 1; chart.max_cost = 3.0; chart.normal_deviation_weight = 1.0; pack = xatlas.PackOptions(); pack.resolution = self.side; pack.padding = 2; pack.bilinear = True; pack.bruteForce = False
        area = np.linalg.norm(np.cross(P[faces[:, 1]] - P[faces[:, 0]], P[faces[:, 2]] - P[faces[:, 0]]), axis=1).sum() / 2; dense = self.side * math.sqrt(.62 / area)
        for _ in range(9):
            pack.texels_per_unit = dense; trial = xatlas.Atlas(); trial.add_mesh(P, faces, N); trial.generate(chart, pack)
            if trial.atlas_count <= 1 and max(trial.width, trial.height) <= self.side: break
            dense *= .90
        vmap, F, L = trial[0]; L = L * np.array([trial.width, trial.height]) / self.side; P, N, T, which = P[vmap], N[vmap], T[vmap], which[vmap]
        for o in list(bpy.data.objects): bpy.data.objects.remove(o)
        for m in list(bpy.data.materials): bpy.data.materials.remove(m)
        up = lambda v: np.stack([v[..., 0], -v[..., 2], v[..., 1]], -1); mesh = bpy.data.meshes.new(self.name); mesh.from_pydata(up(P).tolist(), [], F.tolist()); lay = mesh.uv_layers.new(name="base"); lit = mesh.uv_layers.new(name="light"); loops = F.reshape(-1)
        flip = lambda t: np.stack([t[:, 0], 1 - t[:, 1]], 1); lay.data.foreach_set("uv", flip(T)[loops].astype(np.float32).ravel()); lit.data.foreach_set("uv", flip(L)[loops].astype(np.float32).ravel()); mesh.normals_split_custom_set_from_vertices(up(N).tolist())
        ob = bpy.data.objects.new(self.name, mesh); bpy.context.scene.collection.objects.link(ob); image = bpy.data.images.new("light", self.side, self.side, float_buffer=True); image.colorspace_settings.name = "Non-Color"; slots = {}
        for k, p in enumerate(self.parts):
            look = (p["tile"], tuple(np.round(p["tint"], 3)), p["glow"], p["club"])
            if look in slots: continue
            m = bpy.data.materials.new(str(len(slots))); m.use_nodes = True; nodes, links = m.node_tree.nodes, m.node_tree.links; b = nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = .75; b.inputs["Specular IOR Level"].default_value = .25; tint = p["tint"] if not p["club"] else np.array([.18, .20, .26])
            path = str(OUT / "props.webp") if p["tile"] == "props" else str(OUT / f"tile_{p['tile']}.webp") if TILES.get(p["tile"]) else None
            if path:
                t = nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(path, check_existing=True); u = nodes.new("ShaderNodeUVMap"); u.uv_map = "base"; links.new(u.outputs[0], t.inputs[0]); x = nodes.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; x.inputs[0].default_value = 1; x.inputs[7].default_value = (*tint, 1); links.new(t.outputs[0], x.inputs[6]); links.new(x.outputs[2], b.inputs["Base Color"])
            else: b.inputs["Base Color"].default_value = (*tint, 1)
            if p["glow"]: b.inputs["Emission Color"].default_value = (*tint, 1); b.inputs["Emission Strength"].default_value = p["glow"]
            target = nodes.new("ShaderNodeTexImage"); target.image = image; u = nodes.new("ShaderNodeUVMap"); u.uv_map = "light"; links.new(u.outputs[0], target.inputs[0]); nodes.active = target; mesh.materials.append(m); slots[look] = len(slots)
        mesh.polygons.foreach_set("material_index", np.array([slots[(self.parts[k]["tile"], tuple(np.round(self.parts[k]["tint"], 3)), self.parts[k]["glow"], self.parts[k]["club"])] for k in which[F[:, 0]]], np.int32)); scene = bpy.context.scene; scene.render.engine = "CYCLES"; scene.cycles.device = "CPU"; scene.cycles.samples = self.samples; scene.cycles.max_bounces = 6; scene.cycles.diffuse_bounces = 5; scene.cycles.sample_clamp_indirect = 4; scene.cycles.caustics_reflective = False; scene.cycles.caustics_refractive = False; scene.render.threads_mode = "FIXED"; scene.render.threads = THREADS
        world = bpy.data.worlds.new("w"); scene.world = world; world.use_nodes = True; world.node_tree.nodes["Background"].inputs[0].default_value = (*self.sky, 1)
        from mathutils import Vector
        for kind, at, aim, size, power, tint in self.lamps:
            d = bpy.data.lights.new("l", kind); d.energy = power; d.color = tint; o = bpy.data.objects.new("l", d); scene.collection.objects.link(o)
            if kind == "AREA": d.shape = "RECTANGLE"; d.size, d.size_y = size
            elif kind == "POINT": d.shadow_soft_size = size
            elif kind == "SPOT": d.spot_size = math.radians(size[0]); d.spot_blend = .6; d.shadow_soft_size = size[1]
            else: d.angle = math.radians(size)
            g = lambda v: Vector((v[0], -v[2], v[1]))
            if at is not None: o.location = g(at)
            if aim is not None: o.rotation_mode = "QUATERNION"; o.rotation_quaternion = ((g(aim) - g(at)) if at is not None else g(aim)).to_track_quat("-Z", "Y")
        bpy.context.view_layer.objects.active = ob; ob.select_set(True); mesh.uv_layers.active = lit; scene.render.bake.margin = 4; scene.render.bake.use_pass_direct = True; scene.render.bake.use_pass_indirect = True; scene.render.bake.use_pass_color = False
        bpy.ops.object.bake(type="DIFFUSE", pass_filter={"DIRECT", "INDIRECT"}, uv_layer="light", margin=4)
        px = np.empty(self.side * self.side * 4, np.float32); image.pixels.foreach_get(px); light = px.reshape(self.side, self.side, 4)[::-1, :, :3]; self.keep(light, P, N, T, L, F, which); return light

    def keep(self, light, P, N, T, L, F, which):
        # Intel Open Image Denoise takes out the grain. Then the lamps are set so that the whole room has its level.
        light = pyoidn.denoise(np.ascontiguousarray(light.astype(np.float32)), hdr=True, filter_type="RTLightmap"); grey = light.mean(2); lit = grey[grey > .002]; light = light * (self.level / np.clip(lit, 0, np.percentile(lit, 96)).mean()); code = np.sqrt(np.clip(light, 0, BRIGHT) / BRIGHT).astype(np.float32); cv2.imwrite(str(OUT / f"{self.name}.webp"), (code[:, :, ::-1] * 255 + .5).clip(0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 86])
        tiles = sorted({p["tile"] for p in self.parts}); groups, blob = [], b""; reach = float(np.abs(P).max()) * 1.001
        for tile in tiles:
            f = F[np.array([self.parts[k]["tile"] == tile for k in which[F[:, 0]]])]; used, idx = np.unique(f, return_inverse=True); idx = idx.reshape(-1); parts = [self.parts[k] for k in which[used]]
            tint = np.array([np.append(np.clip(p["tint"] if not p["glow"] else p["tint"], 0, 1) ** (1 / 2.2), 0) for p in parts]); code = np.array([p["club"] * 40 + min(39, round(p["glow"] * 4)) for p in parts]); c = np.concatenate([(tint[:, :3] * 255).round(), code[:, None]], 1).astype(np.uint8); span = float(max(1.0, np.abs(T[used]).max()))
            n, data = pack.group(np.round(P[used] / reach * 32767), np.round(N[used] * 127), np.round(T[used] / span * 32767), np.round(L[used] * 65535).clip(0, 65535), c.astype(np.int64), idx.astype(np.int64))
            groups.append({"tile": tile, "verts": n, "faces": len(idx) // 3, "span": span, "wide": n > 65535}); blob += data
        size = pack.save(OUT / f"{self.name}.bin", {"reach": reach, "groups": groups, "marks": self.marks, "sheets": self.sheets, "lights": self.lights}, blob)
        print(f"{self.name}: {len(P)} points, {len(F)} triangles, {size // 1024} KB and {(OUT / (self.name + '.webp')).stat().st_size // 1024} KB of light")


THREADS = 2


def tiles(folder, side=512):
    for name, plan in TILES.items():
        if not plan: continue
        x = cv2.imread(str(Path(folder) / f"{plan[0]}.jpg")); x = cv2.resize(x, (side, side), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
        if plan[2]:
            g = cv2.cvtColor(x, cv2.COLOR_BGR2GRAY)[:, :, None]; low = cv2.GaussianBlur(np.tile(g[:, :, 0], (3, 3)), (0, 0), 90)[side:2 * side, side:2 * side, None]; x = np.repeat(np.clip(.82 + (g - low) * (.45 if name == 'plaster' else 1.15), 0, 1), 3, 2)
        cv2.imwrite(str(OUT / f"tile_{name}.webp"), (x * 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 72])
