"""Head and limb texture atlases derived from CC0 MakeHuman skins."""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from body import BONES
from proxy import Proxy
from raster import Raster, bilinear, dilate, noise

HEAD_SIZE = (1024, 1536)
# Atlas rectangles in texels: x, y, w, h (top-left origin).
FACE = (8, 8, 724, 1372)
NECK = (8, 1390, 288, 140)
MOUTH = (740, 1180, 276, 206)
TEETH = (740, 1396, 276, 132)
EYES = [(740, 8 + 284 * i, 276, 276) for i in range(4)]
SOURCE = {"face": (.638, .146, .997, .8205), "neck": (.250, .845, .512, .980), "mouth": (.754, .008, .928, .140)}

SETS = {
    "light": "skins/young_caucasian_male/young_lightskinned_male_diffuse.png",
    "mature": "skins/middleage_caucasian_male/middleage_lightskinned_male_diffuse.png",
    "olive": "skins/young_asian_male/young_lightskinned_male_diffuse3.png",
    "dark": "skins/young_african_male/young_darkskinned_male_diffuse.png",
    "deep": "skins/middleage_african_male/middleage_darkskinned_male_diffuse.png",
}
EYE_SOURCE = "eyes/materials/green_eye.png"
# Shadow and light of each iris: dark brown, blue-grey, green-grey, hazel.
IRISES = [("#24130b", "#7a4f2c"), ("#27394a", "#93adbf"), ("#2e3a2c", "#8f9b74"), ("#2c1a0c", "#8c6334")]


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def island(uv):
    """Which source island a base-mesh UV belongs to."""
    for name, (x0, y0, x1, y1) in SOURCE.items():
        if x0 <= uv[0] <= x1 and y0 <= uv[1] <= y1:
            return name
    return None


def to_atlas(uv, name):
    """Base UV (bottom-left origin) to head atlas UV (top-left origin)."""
    x0, y0, x1, y1 = SOURCE[name]
    rx, ry, rw, rh = {"face": FACE, "neck": NECK, "mouth": MOUTH}[name]
    u = (uv[..., 0] - x0) / (x1 - x0)
    v = 1 - (uv[..., 1] - y0) / (y1 - y0)
    return np.stack([(rx + u * rw) / HEAD_SIZE[0], (ry + v * rh) / HEAD_SIZE[1]], -1)


def load(path):
    Image.MAX_IMAGE_PIXELS = None
    return np.asarray(Image.open(path).convert("RGBA"), float) / 255


def save(path, array):
    image = Image.fromarray((np.clip(array, 0, 1) * 255 + .5).astype(np.uint8))
    if path.endswith(".webp"):
        image.save(path, quality=92, method=4)
    else:
        image.save(path, optimize=True)


def iris(path, size, low, high):
    """Recolour the painted iris. The source greens are far too saturated."""
    image = np.asarray(Image.open(path).convert("RGB").resize((size, size), Image.LANCZOS), float) / 255
    tone = lambda code: np.array([int(code[i:i + 2], 16) for i in (1, 3, 5)]) / 255
    lum = image.mean(-1)
    yy, xx = np.mgrid[0:size, 0:size] + .5
    for cx, cy in ((.2895, .7070), (.7055, .2970)):
        r = np.hypot(xx / size - cx, yy / size - cy) / .1165
        inside = smoothstep(1.03, .93, r)[..., None]
        # Fibres brighten towards the pupil and end in a dark outer ring.
        t = np.clip((lum - .16) / .30, 0, 1) * .75 + .30 * smoothstep(.95, .45, r)
        colour = tone(low) + (tone(high) - tone(low)) * np.clip(t, 0, 1)[..., None]
        colour = colour * (1 - .55 * smoothstep(.80, .99, r))[..., None] * smoothstep(.27, .35, r)[..., None]
        image = image * (1 - inside) + colour * inside
    return image


class HeadAtlas:
    def __init__(self, body, pack):
        self.body, self.pack = body, pack
        h = body.human
        corners, points = [], []
        for f, c in zip(body.faces, body.face_uvs):
            name = island(h.uvs[c].mean(0))
            if name not in ("face", "neck") or body.verts[f, 1].min() < 1.49:
                continue
            uv = to_atlas(h.uvs[c], name)
            for k in range(1, len(f) - 1):
                corners.append(uv[[0, k, k + 1]])
                points.append(body.verts[[f[0], f[k], f[k + 1]]])
        self.raster = Raster(np.array(corners), *HEAD_SIZE)
        self.points = self.raster.field(np.array(points))
        self.mask = self.raster.mask
        self.edge = None
        self._landmarks()

    def _landmarks(self):
        b = self.body
        j = lambda n: b.human.joint(b.verts, n)
        self.eye = np.abs((j("eye.L____head")))
        self.mouth = j("oris05____tail")
        self.chin_y = self.mouth[1] - .040
        ear = b.weights[:b.count, BONES.index("Head")] > .95
        self.ear_x = np.abs(b.verts[:b.count][ear][:, 0]).max()

    def assemble(self, key):
        """Resample one skin into the atlas without its painted scalp."""
        src = load(os.path.join(self.pack, SETS[key]))[..., :3]
        out = np.zeros(HEAD_SIZE[::-1] + (3,))
        for name, rect in (("face", FACE), ("neck", NECK), ("mouth", MOUTH)):
            x0, y0, x1, y1 = SOURCE[name]
            u = x0 + (np.arange(rect[2]) + .5) / rect[2] * (x1 - x0)
            v = 1 - (y1 - (np.arange(rect[3]) + .5) / rect[3] * (y1 - y0))
            uu, vv = np.meshgrid(u, v)
            out[rect[1]:rect[1] + rect[3], rect[0]:rect[0] + rect[2]] = bilinear(src, uu, vv)
        skin = out.copy()
        p = self.points
        forehead = self.mask & (np.abs(p[..., 0]) < .035) & (np.abs(p[..., 1] - self.eye[1] - .045) < .012) & (p[..., 2] < -.10)
        tone = skin[forehead].mean(0)
        cover = smoothstep(-.016, -.004, self.hairline(p)) * self.mask
        if key in ("dark", "deep"):
            # Painted hair strays below the ears and across the temples.
            painted = smoothstep(.88, .60, gaussian_filter(skin.mean(-1), 2) / tone.mean())
            feature = (np.abs(p[..., 0]) < .054) & (p[..., 2] < -.085) & (p[..., 1] < self.eye[1] + .024)
            inner = np.abs(p[..., 0]) > .0785
            cover = np.maximum(cover, gaussian_filter((painted * ~feature * ~inner).astype(float), 4) * 1.9).clip(0, 1)
        cover = gaussian_filter(cover, 6)[..., None] * self.mask[..., None]
        blur = np.stack([gaussian_filter(skin[..., k], 9) for k in range(3)], -1)
        grain = np.clip(skin / np.maximum(blur, .02), .8, 1.25)
        clean = tone * (1 + (grain - 1) * .30)
        skin = skin * (1 - cover) + clean * cover
        for name, rect in (("face", FACE), ("neck", NECK)):
            window = (slice(rect[1] - 8, rect[1] + rect[3] + 6), slice(rect[0] - 8, rect[0] + rect[2] + 6))
            skin[window] = np.where(self.mask[window][..., None], skin[window], tone)
        face = dilate(skin, self.mask, 6)
        for (x, y, w, h), (low, high) in zip(EYES, IRISES):
            face[y:y + h, x:x + w] = iris(os.path.join(self.pack, EYE_SOURCE), w, low, high)
        x, y, w, h = TEETH
        # Individual teeth: thin shadows between crowns, darker towards the gum.
        crown = np.abs(np.sin(np.arange(w) / w * np.pi * 14)) ** .35
        shade = np.linspace(.70, .93, h)[:, None, None] * (.55 + .45 * crown)[None, :, None] * np.array([1, .97, .90])
        x, y, w, h = TEETH
        face[y:y + h, x:x + w] = shade
        x, y, w, h = MOUTH
        gum = np.array([.42, .13, .12]) if key not in ("dark", "deep") else np.array([.30, .10, .10])
        face[y:y + h, x:x + w] = face[y:y + h, x:x + w] * .35 + gum * .65
        return face

    def scalp_region(self):
        return self.scalp_at(self.points) * self.mask

    def scalp_at(self, p):
        """Anatomical hair-bearing area with temples, sideburns and nape."""
        return smoothstep(-.005, .006, self.hairline(p))

    def hairline(self, p):
        """Metres inside the hair-bearing area, negative on bare skin. It varies
        evenly, so a coarse mesh can carry it and still cut a clean line."""
        if self.edge is None:
            inside = self._hair(self.points) > 0
            rim = []
            for a, b in ((np.s_[1:], np.s_[:-1]), (np.s_[:, 1:], np.s_[:, :-1])):
                flip = (inside[a] != inside[b]) & self.mask[a] & self.mask[b]
                rim.append((self.points[a][flip] + self.points[b][flip]) * .5)
            self.edge = cKDTree(np.concatenate(rim))
        away = self.edge.query(p.reshape(-1, 3), workers=-1)[0].reshape(p.shape[:-1])
        return np.where(self._hair(p) > 0, away, -away)

    def _hair(self, p):
        x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
        top = self.eye[1]
        # Height across the forehead, receding slightly at the temples.
        line = lambda x: top + .058 + .008 * smoothstep(.012, .047, x) - .081 * smoothstep(.054, .0765, x)
        front = y - line(x)
        # Behind the ears the edge drops in a curve towards the nape.
        nape = top + np.interp(z, [-.030, -.012, .004, .020, .036, .050], [.034, .010, -.020, -.046, -.062, -.068]) - .006 * smoothstep(.02, .05, x)
        back = np.minimum(y - nape, z + .030)
        burn = np.minimum.reduce([z + .0865, -.0665 - z, y - top + .012, x - .056])
        round_ear = (1 - np.sqrt(((y - top + .011) / .0435) ** 2 + ((z + .0400) / .0285) ** 2)) * .03
        ear = np.minimum(x - .0728, round_ear)
        return np.minimum(np.maximum.reduce([front, back, burn]), -ear)

    def masks(self):
        """R scalp hair, G beard, B moustache and goatee, A brows."""
        size = HEAD_SIZE[::-1]
        fine = noise(size, 2.3, 4)
        # Fine stubble keeps skin showing between the hairs of a close cut.
        stubs = gaussian_filter(np.random.default_rng(7).random(size), (1.5, .8), mode="wrap")
        stubs = np.clip(.5 + (stubs - stubs.mean()) / stubs.std() * .22, 0, 1)
        # Close cuts fade in over the first two centimetres.
        region = self.mask * smoothstep(-.004, .010, self.hairline(self.points)) * (.45 + .55 * smoothstep(.0, .026, self.hairline(self.points)))
        scalp = np.clip(region * (.72 + .22 * fine) * (.66 + .62 * stubs), 0, 1)

        p = self.points
        x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
        my = self.mouth[1]
        eye = self.eye[1]
        wob = (noise(size, 26, 9) - .5) * .010
        # Cheek line falls from the sideburn to the corner of the mouth.
        cheek = np.interp(z, [-.150, -.128, -.085, -.050, -.020], [my + .004, my + .010, my + .028, my + .052, eye + .004]) + wob
        low = np.interp(z, [-.150, -.10, -.05, -.02], [self.chin_y - .006, self.chin_y - .004, self.chin_y + .010, self.chin_y + .034]) + wob
        jaw = smoothstep(.004, -.010, y - cheek) * smoothstep(-.006, .010, y - low) * smoothstep(.008, -.010, z + .026)
        lips = np.exp(-((x / .0285) ** 4 + ((y - my) / .0105) ** 4))
        soul = smoothstep(.004, .011, x) * np.exp(-(((y - my + .0165) / .0055) ** 2)) * (x < .022)
        beard = np.clip(jaw * (1 - lips) * (1 - .55 * soul), 0, 1)
        slope = .34 * np.maximum(0, x - .007)
        tache = smoothstep(.0335, .025, x) * smoothstep(my + .0010, my + .0055, y + .6 * slope) * smoothstep(my + .0215, my + .0150, y + slope + wob * .4) * (z < -.10)
        # A ring around the mouth that fills the chin, clear of the lips.
        blob = lambda rx, ry, cy, k: ((x / rx) ** k + (np.abs(y - cy + wob * .35) / ry) ** k) ** (1 / k)
        goat = smoothstep(1.10, .78, blob(.0315, .0350, my - .0150, 2.15)) * smoothstep(.88, 1.12, blob(.0258, .0118, my - .0015, 2.2))
        goat = goat * (1 - .6 * soul) * (y < my + .012) * (z < -.095)
        hairs = np.clip(.52 + .9 * (noise(size, 2.0, 21) - .5) + .5 * (noise(size, 5.0, 22) - .5), 0, 1)
        grow = lambda m: np.clip(m * 1.45 - .45 * (1 - hairs) * (m < .98), 0, 1) * (.62 + .45 * hairs)
        out = np.stack([scalp, grow(beard), grow(np.clip(np.maximum(tache, goat), 0, 1)), self.brows()], -1)
        return dilate(out, self.mask, 4)

    def fields(self):
        """Where facial hair may grow, as signed distances in metres that the
        shaders combine into styles. Three tiles side by side, one byte per
        channel, covering 30 mm either way:
          1  R below the cheek line   G above the neck line   B clear of lips and ears   A moustache
          2  R chin patch   G ring around the mouth   B along the jawline   A sideburn
          3  R soul patch   G across   B up   A forwards (the last three over 200 mm)"""
        p = self.points[::2, ::2]
        mask = self.mask[::2, ::2]
        x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
        my, eye, chin = self.mouth[1], self.eye[1], self.chin_y
        cheek = np.interp(z, [-.170, -.150, -.128, -.105, -.090, -.080, -.070], [my + .002, my + .004, my + .009, my + .022, my + .038, my + .062, eye + .010]) - y
        neck = y - np.interp(z, [-.165, -.140, -.110, -.080, -.055, -.030], [chin - .012, chin - .020, chin - .024, chin - .016, chin + .002, chin + .020])
        lips = (((x / .0262) ** 3 + (np.abs(y - my + .0016) / .0086) ** 3) ** (1 / 3) - 1) * .0086
        lips = np.where(z < -.11, lips, .03)
        # The ear and the hollow behind it stay bare.
        ear = np.maximum(np.maximum(.0735 - x, -.0670 - z), np.maximum(y - eye - .040, eye - .056 - y))
        back = np.interp(y, [chin - .010, chin + .015, chin + .040, eye - .045, eye], [-.046, -.050, -.058, -.066, -.066]) - z
        clear = np.minimum(np.minimum(lips, ear + .001), back)
        slope = .42 * np.maximum(0, x - .009)
        tache = np.minimum(np.minimum(.0350 - x, y - (my + .0012 - .62 * np.maximum(0, x - .012))), my + .0205 - slope - y)
        tache = np.minimum(tache, np.where(z < -.115, .03, -.03))
        blob = lambda rx, ry, cy, k: (((x / rx) ** k + (np.abs(y - cy) / ry) ** k) ** (1 / k) - 1) * min(rx, ry)
        patch = np.minimum(-blob(.0265, .0270, my - .0355, 2.6), my - .0135 - y)
        patch = np.minimum(patch, np.where(z < -.085, .03, -.03))
        ring = np.minimum(-blob(.0350, .0400, my - .0165, 2.4), lips)
        ring = np.minimum(np.minimum(ring, my + .012 - y), np.where(z < -.095, .03, -.03))
        jaw = np.interp(z, [-.165, -.140, -.110, -.090, -.076, -.066], [chin + .004, chin + .003, chin + .004, chin + .009, chin + .020, chin + .040])
        strap = .0055 - np.abs(y - jaw)
        upright = np.minimum(.0062 - np.abs(z + .0745), y - chin - .024)
        strap = np.maximum(np.where(z > -.066, -.03, strap), upright)
        strap = np.minimum(np.minimum(strap, eye + .010 - y), x + .03)
        burn = np.minimum(np.minimum(np.minimum(z + .0865, -.0665 - z), y - (my + .026)), np.minimum(eye + .014 - y, x - .054))
        soul = np.minimum(np.minimum(.0085 - x, my - .0125 - y), y - (my - .0265))
        soul = np.minimum(soul, np.where(z < -.13, .03, -.03))
        near = lambda d: np.clip(.5 + d / .06, 0, 1)
        tiles = [np.stack([near(d) for d in group], -1) for group in ((cheek, neck, clear, tache), (patch, ring, strap, burn))]
        tiles.append(np.stack([near(soul), np.clip(x / .2, 0, 1), np.clip((y - my + .1) / .2, 0, 1), np.clip(-z / .2, 0, 1)], -1))
        # Smooth the coarse mesh steps out of the lines before storing them.
        out = [dilate(np.stack([gaussian_filter(np.where(mask, t[..., k], t[..., k]), 1.1) for k in range(4)], -1), mask, 6) for t in tiles]
        return np.concatenate(out, 1)

    def brows(self, name="eyebrow001"):
        """Draw the CC0 brow strands onto the skin."""
        from garments import sample
        b, h = self.body, self.body.human
        proxy = Proxy(os.path.join(self.pack, f"eyebrows/{name}/{name}.mhclo"))
        raw = np.stack([-b.verts[:, 0], b.verts[:, 1], -b.verts[:, 2]], -1) / b.scale + [0, b.floor, 0]
        fit = proxy.fit(raw)
        fit = np.stack([-fit[:, 0], fit[:, 1], -fit[:, 2]], -1) + 0
        fit[:, 1] -= b.floor
        fit *= b.scale
        verts, uvs, faces = [], [], []
        for f, c in zip(b.faces, b.face_uvs):
            if island(h.uvs[c].mean(0)) == "face" and b.verts[f, 1].min() > self.eye[1] - .03 and b.verts[f, 2].max() < -.05:
                base = len(verts)
                verts += list(b.verts[f])
                uvs += list(to_atlas(h.uvs[c], "face"))
                faces.append(tuple(range(base, base + len(f))))
        spot = sample(np.array(verts), faces, fit, np.array(uvs))[0]
        tri = [(f[0], f[k], f[k + 1]) for f in proxy.faces for k in range(1, len(f) - 1)]
        tuv = [(f[0], f[k], f[k + 1]) for f in proxy.face_uvs for k in range(1, len(f) - 1)]
        r = Raster(spot[np.array(tri)], *HEAD_SIZE, bleed=.4)
        coords = r.field(proxy.uvs[np.array(tuv)])
        image = load(os.path.join(self.pack, f"eyebrows/{name}/{name}.png"))
        alpha = bilinear(image[..., 3:], coords[..., 0], 1 - coords[..., 1])[..., 0] * r.mask
        return np.clip(alpha * 1.35, 0, 1)

    def detail(self):
        """RG pore and crease normal, B gloss, A lips."""
        mature = self.assemble("mature")
        lum = mature.mean(-1)
        flat = np.where(self.mask, lum, lum[self.mask].mean())
        height = (gaussian_filter(flat, .8) - gaussian_filter(flat, 5)) + .55 * (gaussian_filter(flat, 2.2) - gaussian_filter(flat, 14))
        gy, gx = np.gradient(height)
        scale = 7.5
        nx, ny = np.clip(-gx * scale, -1, 1), np.clip(gy * scale, -1, 1)
        p = self.points
        x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]
        g = lambda cx, cy, sx, sy: np.exp(-((x - cx) / sx) ** 2 - ((y - cy) / sy) ** 2) * (z < -.06)
        eye, my = self.eye[1], self.mouth[1]
        gloss = .42 + .38 * g(0, eye + .035, .045, .022) + .45 * g(0, eye - .032, .012, .022) + .22 * g(.040, eye - .030, .018, .014) + .30 * g(0, my, .026, .010) + .15 * g(0, my - .036, .016, .010)
        light = self.assemble("light")
        red = light[..., 0] - .5 * (light[..., 1] + light[..., 2])
        near = np.exp(-((x / .034) ** 6 + ((y - my) / .0150) ** 6)) * (z < -.12)
        lips = smoothstep(.20, .34, gaussian_filter(red, 1.0)) * near
        out = np.stack([nx * .5 + .5, ny * .5 + .5, np.clip(gloss, 0, 1), lips], -1)
        blank = np.array([.5, .5, .9, 0])
        out[~self.mask] = blank
        return out


def limbs(body, pack, key, size=768):
    """The source layout is kept for arms and legs at a lower resolution."""
    image = Image.open(os.path.join(pack, SETS[key])).convert("RGB").resize((size, size), Image.LANCZOS)
    return np.asarray(image, float) / 255
