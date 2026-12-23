"""Builds every footballer asset. See README.md in this folder.

usage: build.py <makehuman data dir> <CC0 system assets dir> <cloth cache dir> <work dir> [mesh|kit|skin ...]
"""
import os
import pickle
import sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cloth
import export
import garments
import skins
from body import BONES, HEIGHT, Body
from human import Human
from raster import noise

ART = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "art", "athlete"))
STYLES = {"textured": "short01", "fringe": "short02", "long": "short03", "swept": "short04", "ponytail": "ponytail01"}


def cached(folder, name, make):
    path = os.path.join(folder, name + ".pkl")
    if os.path.exists(path):
        with open(path, "rb") as f:
            return pickle.load(f)
    out = make()
    with open(path, "wb") as f:
        pickle.dump(out, f)
    return out


def drape(body, name):
    """Runs the cloth simulation once; results are cached as (rest, draped, faces)."""
    raise SystemExit(f"{name}_raw.pkl is missing: run drape.py first")


def parts_of(body, cache):
    raw = {k: cached(cache, k + "_raw", lambda k=k: drape(body, k)) for k in ("shirt", "shorts")}
    out = {"shirt": garments.make_shirt(body, raw["shirt"]), "shorts": garments.make_shorts(body, raw["shorts"])}
    out["collar"] = garments.make_collar(body, out["shirt"][0])
    out["socks"] = garments.make_socks(body)
    out["boots"] = garments.make_boots(body)
    out["gloves"] = garments.make_gloves(body)
    return out


def kit(body, parts):
    k = export.Kit(body, parts)
    k.split()
    return k


def bake(k, parts):
    boots = parts["boots"][1]
    both, base = [], 0
    verts = np.concatenate([b[0] for b in boots])
    for v, f in boots:
        both += [tuple(i + base for i in q) for q in f]
        base += len(v)
    image = k.bake({0: parts["shirt"][1], 1: parts["shorts"][1], 5: (verts, both)})
    skins.save(os.path.join(ART, "kit.png"), image)


def meshes(body, parts, k, pack, work):
    from people import People
    from skins import smoothstep
    writer = export.Writer(work)
    p, o = k.part, k.origin
    tri = k.tri
    skin = body.verts[:body.count]
    skin_tri = export.triangles(body.faces)
    ao = export.occlusion(p.verts, k.normal, [(p.verts, tri), (skin, skin_tri)], reach=.20)
    seam = np.where(p.code == 0, np.clip(.5 + export.armhole(p.rest) / .2, 0, 1), 0)
    colour = np.stack([np.zeros(len(ao)), p.loose, seam, ao], -1)[o]
    colour[:, 0] = export.pack(p.code[o], k.vpanel)
    writer.mesh("kit", p.verts[o], k.normal[o], k.index, k.vuv, k.vart, colour, p.weights[o])

    g = parts["gloves"]
    gt = export.triangles(g.faces)
    gn = export.vertex_normals(g.verts, gt)
    gao = export.occlusion(g.verts, gn, [(g.verts, gt)], reach=.08)
    flat = np.tile(export.FLAT, (len(g.verts), 1)) + g.verts[:, :2] * .01
    art = np.zeros((len(g.verts), 2))
    for side in ("Left", "Right"):
        mine = (g.verts[:, 0] < 0) == (side == "Left")
        r = body.rot[side + "Hand"]
        local = (g.verts - body.at[side + "Hand"]) @ r
        art[mine] = np.stack([-local[:, 1], local[:, 2]], -1)[mine]
        # Palm faces the thigh in the bind pose.
    panel = np.where(g.verts[:, 0] < 0, .25, .5)
    # The wrist strap is its own part.
    colour = np.stack([export.pack(np.floor(g.code + .5), panel), np.zeros(len(gao)), np.zeros(len(gao)), gao], -1)
    writer.mesh("gloves", g.verts, gn, gt, flat, art, colour, g.weights)

    atlas = skins.HeadAtlas(body, pack)
    people = People(body, pack, atlas)
    shirt = (p.verts, tri)
    people.write_heads(writer, people.head(parts["collar"], detailed=True), "face", shirt)
    people.write_heads(writer, people.head(parts["collar"], target=1150), "head", shirt)
    people.write_limbs(writer, people.limbs(1900), [shirt])
    for key, name in STYLES.items():
        people.strands(writer, name, key)
    people.scalp(writer, "scalp", 1)
    people.scalp(writer, "scalp_low", 0)
    # Roots spread evenly over the upper scalp by a golden spiral.
    spiral = lambda n, low: [d for d in (np.array([np.cos(i * 2.39996) * np.sqrt(1 - y * y), y, np.sin(i * 2.39996) * np.sqrt(1 - y * y)])
        for i, y in ((i, 1 - (1 - low) * (i + .5) / n) for i in range(n))) if d[1] > .62 or d[2] > -.30 - .55 * d[1]]
    people.ropes(writer, "hair_locs", spiral(132, -.24), .200, .0064, steps=9)
    people.ropes(writer, "hair_twists", spiral(190, .16), .036, .0052, steps=4)
    people.ropes(writer, "hair_tails", [d for d in spiral(60, -.55) if d[1] < -.02 and d[2] > .35], .16, .0052, flow=.10, steps=8)
    people.bun(writer, "hair_bun", np.array([0, .118, .082]), .030)
    people.bun(writer, "hair_topknot", np.array([0, .152, .020]), .026)
    people.headband(writer, "headband")
    people.polo(writer, "polo", parts["collar"])
    # Strips root anywhere on the scalp, the hairline test drops the rest. Extra
    # rows along the front keep the scalp from showing through.
    whole = lambda n, low: [np.array([np.cos(i * 2.39996) * np.sqrt(1 - y * y), y, np.sin(i * 2.39996) * np.sqrt(1 - y * y)]) for i, y in ((i, 1 - (1 - low) * (i + .5) / n) for i in range(n))]
    rim = [np.array([np.sin(a), h, -np.cos(a)]) / np.sqrt(1 + h * h) for h in (1.02, .90, .78) for a in np.linspace(-1.25, 1.25, 30) + h]
    rim = [d for d in rim if d[2] < -.1]
    everywhere = whole(470, -.62) + rim
    sweep = lambda x: np.tanh((x - .022) * 40)      # which side of a parting a root is on

    def wavy(p, rng):
        """Ear length, parted off centre, loose waves over the forehead."""
        x, y, z = p
        front = smoothstep(-.02, -.08, z)
        low = smoothstep(.05, -.03, y)
        return {"length": .088 - .044 * low - .006 * front, "lift": .95 * front + .42 * (1 - low), "flow": (sweep(x + rng.uniform(-.012, .012)) * (1.0 + .5 * front), -.25, .55 - 1.25 * front),
            "drop": .55 + .25 * low, "wave": .0065, "turns": 1.35, "width": .021, "layer": .011, "columns": (0, 6), "stray": .22, "steps": 7}

    def quiff(p, rng):
        """Long on top, pushed up and across from the forehead. Sides are cut to a fade."""
        x, y, z = p
        front = smoothstep(.0, -.075, z)
        side = smoothstep(.030, .060, abs(x))
        return {"length": .040 + .022 * front - .012 * side, "lift": (.40 + 1.30 * front) * (1 - .75 * side), "flow": (.55 * (1 - side), .12, .80 + .35 * side), "drop": .16 + .2 * side,
            "wave": .0028, "turns": .8, "width": .019, "layer": .009 + .008 * front - .005 * side, "columns": (0, 4), "stray": .10, "edge": .002, "steps": 6}

    def flowing(p, rng):
        """Down to the collar, parted in the middle and tucked behind the ears."""
        x, y, z = p
        front = smoothstep(-.02, -.08, z)
        low = smoothstep(.05, -.04, y)
        return {"length": .185 - .085 * low + rng.uniform(-.02, .02), "lift": .50 * (1 - low) + .25 * front, "flow": (np.sign(x + rng.uniform(-.012, .012) * (1 - front)) * 1.0, -.2, .95 - .5 * front),
            "drop": 1.0, "wave": .0075, "turns": 2.3, "width": .022, "layer": .012, "columns": (0, 6), "stray": .15, "steps": 10}

    def curtains(p, rng):
        """Straight, parted in the middle, falling to the cheekbones at the front."""
        x, y, z = p
        front = smoothstep(-.02, -.08, z)
        low = smoothstep(.05, -.03, y)
        return {"length": .090 - .040 * low + .012 * front, "lift": .62 * front + .30 * (1 - low), "flow": (np.sign(x + rng.uniform(-.009, .009) * (1 - front)), -.35, .45 - .75 * front),
            "drop": .85, "wave": .0022, "turns": .8, "width": .021, "layer": .008, "columns": (0, 4), "stray": .10, "steps": 7}

    def ringlets(p, rng):
        """Springy curls that stand off the head on top, short at the sides."""
        x, y, z = p
        low = smoothstep(.06, -.02, y)
        turn = rng.uniform(0, 2 * np.pi)
        return {"length": .050 - .024 * low + rng.uniform(-.006, .006), "lift": 1.7 - .6 * low, "flow": (np.cos(turn), -.25, np.sin(turn) - .25), "drop": .75,
            "wave": .0050, "turns": 1.2, "width": .021, "layer": .013, "columns": (6, 8), "stray": .4, "steps": 5}

    people.cards(writer, "hair_wavy", everywhere, wavy)
    people.cards(writer, "hair_quiff", [d for d in whole(420, .20) + rim if d[1] > .42 + .22 * smoothstep(-.2, .5, d[2])], quiff)
    # A parting needs strips that start right beside it.
    part = [np.array([side * w, np.cos(a), np.sin(a)]) / np.sqrt(1 + w * w) for side in (-1, 1) for w in (.03, .11) for a in np.linspace(-.95, .75, 20) + w]
    people.cards(writer, "hair_flowing", everywhere + part, flowing)
    people.cards(writer, "hair_curtains", everywhere + part, curtains)
    people.cards(writer, "hair_ringlets", whole(760, -.42) + rim, ringlets)
    people.cap(writer, "crop", .0085, .0010)
    people.cap(writer, "curls", .021, .0065, bumps=.55, levels=2)
    people.cap(writer, "afro", .066, .030, bumps=.10, levels=2, globe=.143, grain=.06)
    writer.close({"bones": BONES, "height": HEIGHT, "at": {b: body.at[b].tolist() for b in BONES}, "rot": {b: np.asarray(body.rot[b]).T.tolist() for b in BONES}})


def textures(body, pack, which):
    atlas = skins.HeadAtlas(body, pack)
    if which == "masks":
        skins.save(os.path.join(ART, "head_masks.png"), atlas.masks())
        skins.save(os.path.join(ART, "head_detail.png"), atlas.detail())
        skins.save(os.path.join(ART, "head_fields.png"), atlas.fields())
        return
    if which == "ink":
        import ink
        skins.save(os.path.join(ART, "head_ink.png"), ink.neck(atlas.points, atlas.chin_y, body.at["Head"][2] + .020) * atlas.mask[..., None])
        skins.save(os.path.join(ART, "arm_ink.png"), ink.sleeve())
        return
    skins.save(os.path.join(ART, f"head_{which}.webp"), atlas.assemble(which))
    skins.save(os.path.join(ART, f"limbs_{which}.webp"), skins.limbs(body, pack, which))


def strand_cards():
    """Eight strips of drawn strands: straight, wavy and two of ringlets."""
    from PIL import ImageDraw
    rng = np.random.default_rng(21)
    wide, tall, fine = 128, 768, 3
    sheet = np.zeros((tall, wide * 8, 4))
    for column in range(8):
        ringlet = column >= 6
        lum = Image.new("L", (wide * fine, tall * fine), 0)
        mask = Image.new("L", lum.size, 0)
        ink, cut = ImageDraw.Draw(lum), ImageDraw.Draw(mask)
        v = np.linspace(0, 1, 120)
        if ringlet:
            # Each curl is a band that winds round itself: bright in front, dark behind.
            for n in range(7):
                centre, size, turns, start = wide * fine * rng.uniform(.28, .72), wide * fine * rng.uniform(.13, .22), rng.uniform(3.2, 4.6), rng.uniform(0, 6.28)
                end = rng.uniform(.80, 1.0)
                for strand in range(16):
                    slip = (strand / 15 - .5) * .95
                    angle = start + turns * 2 * np.pi * v + slip
                    x = centre + np.sin(angle) * size * (1 - .35 * v)
                    y = v * tall * fine * end
                    glow = .5 + .5 * np.cos(angle)
                    shine = rng.uniform(.8, 1.15)
                    for i in range(len(v) - 1):
                        tone = int(255 * np.clip((.14 + .62 * glow[i] ** 1.5) * shine, 0, 1))
                        ink.line((x[i], y[i], x[i + 1], y[i + 1]), fill=tone, width=4)
                        cut.line((x[i], y[i], x[i + 1], y[i + 1]), fill=255, width=4)
        else:
            sway = .02 if column < 4 else .07
            count = 74
            order = rng.permutation(count)
            for n in order:
                at = .08 + .84 * n / (count - 1)
                pull = (at - .5) * rng.uniform(-.30, .16)
                bend = sway * rng.uniform(.6, 1.3) * np.sin(v * rng.uniform(3, 6) + rng.uniform(0, .9) + column)
                x = (at + pull * v ** 1.6 + bend * v + rng.normal(0, .02) * v) * wide * fine
                end = rng.uniform(.66, 1.0)
                y = (rng.uniform(0, .07) + v * (end - .07)) * tall * fine
                shine = np.clip(rng.normal(.50, .17), .12, .95)
                for i in range(len(v) - 1):
                    taper = 1 - max(0, v[i] - .55) / .45
                    size = max(1, round(5.5 * taper))
                    tone = int(255 * np.clip(shine * (.80 + .30 * np.sin(v[i] * 9 + n)), 0, 1))
                    ink.line((x[i], y[i], x[i + 1], y[i + 1]), fill=tone, width=size)
                    cut.line((x[i], y[i], x[i + 1], y[i + 1]), fill=255, width=size)
        shrink = lambda im: np.asarray(im.resize((wide, tall), Image.LANCZOS), float) / 255
        a, l = shrink(mask), shrink(lum)
        l = np.where(a > .02, l / np.maximum(a, .02), .5)
        # Strips end inside their own column, so neighbours never bleed in.
        a[:, :3] = a[:, -3:] = 0
        sheet[:, column * wide:(column + 1) * wide] = np.stack([np.clip(l, 0, 1)] * 3 + [a], -1)
    return sheet


def hair(pack):
    for key, name in STYLES.items():
        folder = os.path.join(pack, "hair", name)
        file = [f for f in os.listdir(folder) if f.endswith("_diffuse.png") and not f.startswith(("dariush", "toigo", "mtknife"))][0]
        image = Image.open(os.path.join(folder, file)).convert("RGBA").resize((1024, 1024), Image.LANCZOS)
        a = np.asarray(image, float) / 255
        lum = a[..., :3].mean(-1)
        solid = a[..., 3] > .5
        # Normalise brightness: the game supplies the colour.
        lum = np.clip(.5 + (lum - lum[solid].mean()) / max(lum[solid].std(), .02) * .16, .05, 1)
        lum = np.where(a[..., 3] > .02, lum, .5)
        skins.save(os.path.join(ART, f"hair_{key}.webp"), np.stack([lum] * 3 + [a[..., 3]], -1))
    skins.save(os.path.join(ART, "hair_cards.webp"), strand_cards())
    size = 512
    # Short strands: streaked noise that tiles.
    rng = np.random.default_rng(3)
    from scipy.ndimage import gaussian_filter
    white = rng.random((size, size))
    streak = gaussian_filter(white, (7, .8), mode="wrap")
    streak = (streak - streak.min()) / (streak.max() - streak.min())
    dots = gaussian_filter(rng.random((size, size)), 1.3, mode="wrap")
    dots = (dots - dots.min()) / (dots.max() - dots.min())
    clump = gaussian_filter(rng.random((size, size)), 9, mode="wrap")
    clump = (clump - clump.min()) / (clump.max() - clump.min())
    skins.save(os.path.join(ART, "strands.png"), np.stack([streak, dots, clump], -1))


def main():
    data, pack, cache, work = sys.argv[1:5]
    jobs = sys.argv[5:] or ["mesh", "kit", "hair", "masks", "ink", *skins.SETS]
    os.makedirs(ART, exist_ok=True)
    os.makedirs(work, exist_ok=True)
    body = Body(Human(data))
    if "mesh" in jobs or "kit" in jobs:
        parts = parts_of(body, cache)
        k = kit(body, parts)
        if "kit" in jobs:
            bake(k, parts)
        if "mesh" in jobs:
            meshes(body, parts, k, pack, work)
    for job in jobs:
        if job == "hair":
            hair(pack)
        elif job in ("masks", "ink") or job in skins.SETS:
            textures(body, pack, job)


main()
