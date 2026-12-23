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
    people.ropes(writer, "hair_twists", spiral(130, .30), .052, .0056, steps=4)
    people.ropes(writer, "hair_tails", [d for d in spiral(60, -.55) if d[1] < -.02 and d[2] > .35], .16, .0052, flow=.10, steps=8)
    people.bun(writer, "hair_bun", np.array([0, .118, .082]), .030)
    people.bun(writer, "hair_topknot", np.array([0, .152, .020]), .026)
    people.headband(writer, "headband")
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
    skins.save(os.path.join(ART, f"head_{which}.webp"), atlas.assemble(which))
    skins.save(os.path.join(ART, f"limbs_{which}.webp"), skins.limbs(body, pack, which))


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
    jobs = sys.argv[5:] or ["mesh", "kit", "hair", "masks", *skins.SETS]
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
        elif job == "masks" or job in skins.SETS:
            textures(body, pack, job)


main()
