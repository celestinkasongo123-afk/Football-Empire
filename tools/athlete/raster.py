"""Small UV-space rasteriser: maps texels back to points on a mesh."""
import numpy as np


class Raster:
    """`uv` is per corner (faces, 3, 2) with a top-left origin, 0..1."""
    def __init__(self, uv, width, height, bleed=1.2):
        self.shape = (height, width)
        self.tri = np.full(self.shape, -1, int)
        self.bary = np.zeros(self.shape + (3,))
        px = uv * [width, height] - .5
        for t in range(len(px)):
            a, b, c = px[t]
            area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
            if abs(area) < 1e-9:
                continue
            lo = np.maximum(np.floor(px[t].min(0) - bleed), 0).astype(int)
            hi = np.minimum(np.ceil(px[t].max(0) + bleed), [width - 1, height - 1]).astype(int)
            if (hi < lo).any():
                continue
            x, y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
            w0 = ((b[0] - x) * (c[1] - y) - (c[0] - x) * (b[1] - y)) / area
            w1 = ((c[0] - x) * (a[1] - y) - (a[0] - x) * (c[1] - y)) / area
            w2 = 1 - w0 - w1
            # Signed distance outside each edge in texels, for a thin bleed.
            edge = lambda p, q: abs(area) / max(np.hypot(*(q - p)), 1e-9)
            out = np.maximum.reduce([-w0 * edge(b, c), -w1 * edge(c, a), -w2 * edge(a, b)])
            old = self.bary[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1]
            tri = self.tri[lo[1]:hi[1] + 1, lo[0]:hi[0] + 1]
            put = (out <= 0) | ((out <= bleed) & (tri < 0))
            tri[put] = t
            old[put] = np.stack([w0, w1, w2], -1)[put]
        self.mask = self.tri >= 0

    def field(self, values):
        """Interpolate per-corner values (faces, 3, k) to texels."""
        out = np.zeros(self.shape + values.shape[2:])
        t = self.tri[self.mask]
        out[self.mask] = np.einsum("nk,nk...->n...", self.bary[self.mask], values[t])
        return out


def dilate(image, mask, rounds=8):
    """Grow colour past island borders so mipmaps do not pick up background."""
    image, mask = image.copy(), mask.copy()
    if image.ndim == 2:
        image = image[..., None]
    for _ in range(rounds):
        total, count = np.zeros_like(image), np.zeros(mask.shape)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            m = np.roll(mask, (dy, dx), (0, 1))
            total += np.roll(image, (dy, dx), (0, 1)) * m[..., None]
            count += m
        grow = ~mask & (count > 0)
        image[grow] = total[grow] / count[grow][:, None]
        mask |= grow
    return image


def bilinear(image, u, v):
    """Sample an (h, w, k) image at top-left origin UVs."""
    h, w = image.shape[:2]
    x, y = np.clip(u * w - .5, 0, w - 1.001), np.clip(v * h - .5, 0, h - 1.001)
    x0, y0 = x.astype(int), y.astype(int)
    fx, fy = (x - x0)[..., None], (y - y0)[..., None]
    p = lambda j, i: image[np.minimum(j, h - 1), np.minimum(i, w - 1)]
    return (p(y0, x0) * (1 - fx) + p(y0, x0 + 1) * fx) * (1 - fy) + (p(y0 + 1, x0) * (1 - fx) + p(y0 + 1, x0 + 1) * fx) * fy


def noise(shape, cell, seed):
    """Smooth value noise in 0..1."""
    from scipy.ndimage import zoom
    rng = np.random.default_rng(seed)
    grid = rng.random((int(np.ceil(shape[0] / cell)) + 3, int(np.ceil(shape[1] / cell)) + 3))
    return zoom(grid, cell, order=3)[:shape[0], :shape[1]].clip(0, 1)
