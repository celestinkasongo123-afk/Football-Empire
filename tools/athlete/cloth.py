"""Original match kit, draped over the body with Blender's cloth solver.

Patterns are boxy shells grown around the torso and thighs, cut with planes
for the neck, cuffs and hems, then simulated so the folds are physical.
"""
import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def b3(v):
    """Game space to Blender space (Z up)."""
    v = np.asarray(v, float)
    return np.stack([v[..., 0], -v[..., 2], v[..., 1]], -1)


def g3(v):
    v = np.asarray(v, float)
    return np.stack([v[..., 0], v[..., 2], -v[..., 1]], -1)


def new_object(name, verts, faces):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(b3(verts).tolist(), [], [list(map(int, f)) for f in faces])
    mesh.update()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def activate(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def apply_all(ob):
    activate(ob)
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def arrays(ob):
    mesh = ob.data
    v = np.zeros(len(mesh.vertices) * 3)
    mesh.vertices.foreach_get("co", v)
    return g3(v.reshape(-1, 3)), [tuple(p.vertices) for p in mesh.polygons]


def cut(ob, point, normal, cap=False):
    """Remove everything on the positive side of a plane (game space)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    out = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=Vector(b3(point)), plane_no=Vector(b3(normal)),
        clear_outer=True, clear_inner=False)
    if cap:
        bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


def hull(name, points):
    bm = bmesh.new()
    for p in b3(points):
        bm.verts.new(p)
    res = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=list({g for g in res["geom_interior"] if isinstance(g, bmesh.types.BMVert)}), context="VERTS")
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def fuse(objects, name, voxel, smooth):
    activate(objects[0])
    for o in objects:
        o.select_set(True)
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    m = ob.modifiers.new("remesh", "REMESH")
    m.mode, m.voxel_size, m.use_smooth_shade = "VOXEL", voxel, True
    apply_all(ob)
    s = ob.modifiers.new("smooth", "SMOOTH")
    s.factor, s.iterations = .5, smooth
    apply_all(ob)
    return ob


def inflate(verts, faces, amount):
    """Offset along area-weighted vertex normals. `amount` may vary by vertex."""
    n = np.zeros_like(verts)
    for f in faces:
        p = verts[list(f)]
        c = np.cross(p[1] - p[0], p[-1] - p[0]) if len(f) == 3 else np.cross(p[2] - p[0], p[3] - p[1])
        for i in f:
            n[i] += c
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    return verts + n * np.asarray(amount).reshape(-1, 1)


def collider(body, cap_y):
    """Closed body without the head, used as the collision surface."""
    ob = new_object("collider", body.verts[:body.count], body.faces)
    cut(ob, (0, cap_y, 0), (0, 1, 0), cap=True)
    ob.modifiers.new("collision", "COLLISION")
    c = ob.collision
    c.thickness_outer, c.thickness_inner, c.cloth_friction = .0035, .02, 6
    return ob


def simulate(ob, frames, pin=None, **options):
    if pin is not None:
        group = ob.vertex_groups.new(name="pin")
        for i, w in enumerate(pin):
            if w > 0:
                group.add([i], float(w), "REPLACE")
    m = ob.modifiers.new("cloth", "CLOTH")
    s, c = m.settings, m.collision_settings
    s.quality = options.get("quality", 7)
    s.mass = options.get("mass", .22)
    s.air_damping = 1.2
    s.tension_stiffness = s.compression_stiffness = options.get("tension", 22)
    s.shear_stiffness = options.get("shear", 8)
    s.bending_stiffness = options.get("bending", .12)
    s.tension_damping = s.compression_damping = 6
    s.bending_damping = .6
    s.shrink_min = options.get("shrink", -.02)
    if pin is not None:
        s.vertex_group_mass = "pin"
        s.pin_stiffness = 1
    c.use_collision, c.distance_min, c.collision_quality = True, .003, 2
    c.use_self_collision, c.self_distance_min = options.get("self_collision", False), .004
    m.point_cache.frame_start, m.point_cache.frame_end = 1, frames
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = 1, frames
    scene.render.fps = 25
    for f in range(1, frames + 1):
        scene.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    out = bpy.data.objects.new(ob.name + "_draped", mesh)
    scene.collection.objects.link(out)
    return out


def refine(ob, levels=2):
    """Smooth limit surface of the draped cloth, used as the bake source."""
    m = ob.modifiers.new("limit", "SUBSURF")
    m.levels = m.render_levels = levels
    m.boundary_smooth = "PRESERVE_CORNERS"
    apply_all(ob)
    return ob


def boundary_loops(ob):
    """Boundary vertices grouped by connected opening."""
    count = {}
    for p in ob.data.polygons:
        for k in p.edge_keys:
            count[k] = count.get(k, 0) + 1
    links = {}
    for (a, b), n in count.items():
        if n == 1:
            links.setdefault(a, []).append(b)
            links.setdefault(b, []).append(a)
    seen, loops = set(), []
    for start in links:
        if start in seen:
            continue
        stack, loop = [start], []
        while stack:
            v = stack.pop()
            if v in seen:
                continue
            seen.add(v)
            loop.append(v)
            stack += links[v]
        loops.append(loop)
    return loops


# Crew neck: an elliptical cylinder around the base of the neck.
NECK = dict(centre=(0, 1.53, -.012), axis=(0, .93, -.36), radius=(.0735, .078))
SLEEVE = .72
HEM = .872
SHORT_HEM = .632
WAIST = 1.055


def shirt_pattern(body, voxel=.0085):
    v, n = body.verts[:body.count], body.count
    w = body.weights[:n]
    from body import BONES
    col = lambda name: w[:, BONES.index(name)]
    ease = np.full(n, .012)
    arm = col("LeftUpperArm") + col("RightUpperArm")
    ease += .010 * arm
    parts = [new_object("skin", inflate(v, body.faces, ease), body.faces)]
    cut(parts[0], (0, 1.60, 0), (0, 1, 0), cap=True)
    # Boxy trunk: hulls bridging chest, waist and hips.
    trunk = col("Hips") + col("Spine") + col("Chest") + col("LeftUpperLeg") + col("RightUpperLeg")
    slabs = [(.80, .90), (.87, 1.00), (.96, 1.10), (1.05, 1.20), (1.14, 1.29)]
    for i, (lo, hi) in enumerate(slabs):
        pick = (trunk > .75) & (v[:, 1] > lo) & (v[:, 1] < hi)
        pts = v[pick]
        centre = np.array([0, 0, pts[:, 2].mean()])
        flat = (pts - centre) * [1, 0, 1]
        out = pts + flat / np.maximum(np.linalg.norm(flat, axis=1, keepdims=True), 1e-6) * [.020, .020, .019, .017, .014][i]
        parts.append(hull("slab%d" % i, out))
    ob = fuse(parts, "shirt", voxel, 14)
    crew(ob)
    cut(ob, (0, HEM, 0), (0, -1, 0))
    for side in ("Left", "Right"):
        s, e = body.at[side + "UpperArm"], body.at[side + "LowerArm"]
        d = (e - s) / np.linalg.norm(e - s)
        bisect_side(ob, s + (e - s) * SLEEVE, d, -1 if side == "Left" else 1)
    return ob


def bisect_side(ob, point, normal, sign):
    """Cut one arm only: faces across the centre line are left alone."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    p, n = Vector(b3(point)), Vector(b3(normal))
    near = [f for f in bm.faces if f.calc_center_median().x * sign > .235]
    geom = list({v for f in near for v in f.verts}) + list({e for f in near for e in f.edges}) + near
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=p, plane_no=n)
    kill = [f for f in bm.faces if f.calc_center_median().x * sign > .235 and (f.calc_center_median() - p).dot(n) > 1e-5]
    bmesh.ops.delete(bm, geom=kill, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(ob.data)
    bm.free()


def crew(ob):
    """Open the collar and round its edge onto the cylinder."""
    c, a = np.array(NECK["centre"]), np.array(NECK["axis"])
    a = a / np.linalg.norm(a)
    x = np.array([1., 0, 0])
    z = np.cross(x, a)
    rx, rz = NECK["radius"]

    def ring(p):
        d = p - c
        return np.stack([d @ x / rx, d @ z / rz, d @ a], -1)
    v, _ = arrays(ob)
    q = ring(v)
    inside = (np.hypot(q[:, 0], q[:, 1]) < 1) & (q[:, 2] > -.024) | (v[:, 1] > 1.56)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.nonzero(inside)[0]], context="VERTS")
    # Drop spikes, then slide the open edge onto the ellipse.
    for _ in range(3):
        spikes = [f for f in bm.faces if sum(e.is_boundary for e in f.edges) >= 3]
        bmesh.ops.delete(bm, geom=spikes, context="FACES")
    bmesh.ops.delete(bm, geom=[w for w in bm.verts if not w.link_faces], context="VERTS")
    for w in bm.verts:
        if w.is_boundary and w.co.z > 1.3:
            p = g3(np.array(w.co))
            r = ring(p)
            k = np.hypot(r[0], r[1])
            if k < 1.6:
                p = c + x * rx * r[0] / k + z * rz * r[1] / k + a * r[2]
                w.co = Vector(b3(p))
    edge = [w for w in bm.verts if w.is_boundary and w.co.z > 1.3]
    for _ in range(12):
        moved = {}
        for w in edge:
            near = [e.other_vert(w) for e in w.link_edges if e.is_boundary]
            if len(near) == 2:
                moved[w] = w.co * .5 + (near[0].co + near[1].co) * .25
        for w, co in moved.items():
            w.co = co
    near = [w for w in bm.verts if not w.is_boundary and w.co.z > 1.42 and abs(w.co.x) < .12]
    for _ in range(4):
        bmesh.ops.smooth_vert(bm, verts=near, factor=.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(ob.data)
    bm.free()


def shorts_pattern(body, voxel=.0085):
    v, n = body.verts[:body.count], body.count
    from body import BONES
    w = body.weights[:n]
    parts = []
    trunk = w[:, BONES.index("Hips")] + w[:, BONES.index("Spine")] + w[:, BONES.index("LeftUpperLeg")] + w[:, BONES.index("RightUpperLeg")]
    pick = (trunk > .7) & (v[:, 1] > .60) & (v[:, 1] < 1.12)
    ease = np.where(pick, .012, .004)
    parts.append(new_object("skin", inflate(v, body.faces, ease), body.faces))
    cut(parts[0], (0, 1.10, 0), (0, 1, 0), cap=True)
    cut(parts[0], (0, .58, 0), (0, -1, 0), cap=True)
    cut(parts[0], (.33, 0, 0), (1, 0, 0), cap=True)
    cut(parts[0], (-.33, 0, 0), (-1, 0, 0), cap=True)
    # Seat and hip block.
    for i, (lo, hi) in enumerate([(.90, .99), (.95, 1.06)]):
        pts = v[(trunk > .8) & (v[:, 1] > lo) & (v[:, 1] < hi)]
        centre = np.array([0, 0, pts[:, 2].mean()])
        flat = (pts - centre) * [1, 0, 1]
        parts.append(hull("seat%d" % i, pts + flat / np.maximum(np.linalg.norm(flat, axis=1, keepdims=True), 1e-6) * .012))
    # Each leg flares towards the hem.
    for side in ("Left", "Right"):
        leg = w[:, BONES.index(side + "UpperLeg")]
        hip, knee = body.at[side + "UpperLeg"], body.at[side + "LowerLeg"]
        for lo, hi, out in [(.59, .68, .036), (.65, .75, .032), (.72, .83, .026), (.80, .90, .018)]:
            pts = v[(leg > .6) & (v[:, 1] > lo) & (v[:, 1] < hi)]
            t = (hip[1] - pts[:, 1:2]) / (hip[1] - knee[1])
            axis = hip + (knee - hip) * t
            flat = pts - axis
            grow = flat / np.maximum(np.linalg.norm(flat, axis=1, keepdims=True), 1e-6) * out
            moved = pts + grow
            limit = -.013 if side == "Left" else .013
            moved[:, 0] = np.minimum(moved[:, 0], limit) if side == "Left" else np.maximum(moved[:, 0], limit)
            parts.append(hull("leg", moved))
    ob = fuse(parts, "shorts", voxel, 9)
    cut(ob, (0, WAIST, 0), (0, 1, 0))
    cut(ob, (0, SHORT_HEM, 0), (0, -1, 0))
    return ob


def rotation(axis, angle):
    axis = np.asarray(axis, float)
    axis = axis / np.linalg.norm(axis)
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k


def between(a, b, amount=1.0):
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    axis = np.cross(a, b)
    angle = np.arctan2(np.linalg.norm(axis), a @ b)
    return rotation(axis, angle * amount) if angle > 1e-6 else np.eye(3)


def playing_stance(body, amount=1.0):
    """Arms lowered and elbows flexed, the pose most often seen in a match."""
    out = {}
    for side, sign in (("Left", -1), ("Right", 1)):
        down = -body.rot[side + "UpperArm"][:, 1]
        out[side + "UpperArm"] = between(down, np.array([sign * .25, -.96, -.10]), amount)
        out[side + "LowerArm"] = rotation(body.rot[side + "LowerArm"][:, 0], .35 * amount)
    return out


def moving_collider(body, cap_y, start, end, steps=5):
    bpy.context.preferences.edit.keyframe_new_interpolation_type = "LINEAR"
    n = body.count
    ob = new_object("collider", body.verts[:n], body.faces)
    ob.shape_key_add(name="Basis")
    keys = []
    for i in range(1, steps + 1):
        posed = body.pose(body.verts[:n], body.weights[:n], playing_stance(body, i / steps))
        key = ob.shape_key_add(name="step%d" % i)
        key.data.foreach_set("co", b3(posed).ravel())
        keys.append(key)
    for i, key in enumerate(keys):
        frame = lambda j: start + (end - start) * j / steps
        for j, value in ((i, 0), (i + 1, 1), (i + 2, 0)):
            if j <= steps:
                key.value = value
                key.keyframe_insert("value", frame=frame(j))
    ob.modifiers.new("collision", "COLLISION")
    c = ob.collision
    c.thickness_outer, c.thickness_inner, c.cloth_friction = .004, .02, 8
    return ob


def static_collider(name, verts, faces, gap=.004):
    ob = new_object(name, verts, faces)
    ob.modifiers.new("collision", "COLLISION")
    c = ob.collision
    c.thickness_outer, c.thickness_inner, c.cloth_friction = gap, .01, 6
    return ob


def body_weights(body, points, spread, loops=3, exclude=()):
    """Weights sampled from the nearest skin, averaged over `spread` metres
    so loose cloth bridges joints instead of creasing at them."""
    from scipy.spatial import cKDTree
    from body import BONES
    n = body.count
    use = np.ones(n, bool)
    for bone in exclude:
        use &= body.weights[:n, BONES.index(bone)] < .35
    ids = np.nonzero(use)[0]
    tree = cKDTree(body.verts[ids])
    d, i = tree.query(points, k=24)
    w = np.exp(-((d - d[:, :1]) / spread) ** 2)
    w /= w.sum(1, keepdims=True)
    out = np.einsum("nk,nkb->nb", w, body.weights[ids][i])
    return out / out.sum(1, keepdims=True)


def smooth_weights(weights, faces, rounds):
    n = len(weights)
    from scipy.sparse import coo_matrix
    a, b = [], []
    for f in faces:
        for i in range(len(f)):
            a += [f[i], f[i - 1]]
            b += [f[i - 1], f[i]]
    m = coo_matrix((np.ones(len(a)), (a, b)), shape=(n, n)).tocsr()
    m.data[:] = 1
    deg = np.asarray(m.sum(1)).ravel()
    for _ in range(rounds):
        weights = .5 * weights + .5 * (m @ weights) / np.maximum(deg, 1)[:, None]
    return weights


def unpose(body, points, weights, rotations):
    """Inverse of Body.pose for draped cloth."""
    from body import BONES
    mats = {}
    for bone in BONES:
        parent = body.parent(bone)
        m = np.eye(4)
        if bone in rotations:
            m[:3, :3] = rotations[bone]
            m[:3, 3] = body.at[bone] - rotations[bone] @ body.at[bone]
        mats[bone] = (mats[parent] if parent else np.eye(4)) @ m
    blend = np.tensordot(weights, np.stack([mats[b] for b in BONES]), 1)
    return np.linalg.solve(blend[:, :3, :3], (points - blend[:, :3, 3])[..., None])[..., 0]
