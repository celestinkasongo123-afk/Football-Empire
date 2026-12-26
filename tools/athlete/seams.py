"""Carries the pictures of the head a few pixels over the edges of its islands, so that
no line shows at the back of the head where they meet. Only empty pixels are filled, and
nothing right of the skin, where eyes, tongue and teeth are.

    python tools/athlete/seams.py"""
import numpy as np
from PIL import Image
from scipy.ndimage import binary_erosion, distance_transform_edt, zoom

FAR = 14
fields = np.asarray(Image.open("art/athlete/head_fields.png")).copy()
h, w = fields.shape[0], fields.shape[1] // 3
skin = np.any(fields[:, 2 * w:, 1:] > 0, -1)	# places on the skull exist only on the skin


def carry(a, ok):
    ok = binary_erosion(ok, iterations=max(2, a.shape[1] // 256))
    away, near = distance_transform_edt(~ok, return_indices=True)
    out = a[near[0], near[1]]
    keep = ok | (away > FAR) | (np.arange(a.shape[1])[None] > a.shape[1] * .7155)
    out[keep] = a[keep]
    return out


for k in range(3): fields[:, k * w:(k + 1) * w] = carry(fields[:, k * w:(k + 1) * w].copy(), skin)
Image.fromarray(fields).save("art/athlete/head_fields.png", optimize=True)
for name in ["head_masks.png", "head_detail.png"] + ["head_%s.webp" % n for n in ("light", "olive", "mature", "dark", "deep")]:
    im = Image.open("art/athlete/" + name)
    a = np.asarray(im).copy()
    ok = zoom(skin.astype(float), (a.shape[0] / h, a.shape[1] / w), order=1) > .98
    out = Image.fromarray(carry(a, ok))
    if name.endswith(".webp"): out.save("art/athlete/" + name, quality=92, method=6)
    else: out.save("art/athlete/" + name, optimize=True)
    print(name, out.size, out.mode)
