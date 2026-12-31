"""Paints the castle's surface maps: assets/fx/castle_surf.webp, five square tiles below each other (Texture2DArray layers):
   0 lime plaster (4 m wide)   1 split granite (2 m)   2 planed timber (grain runs up; 1.2 m x 4.8 m)   3 kiln-fired tile (1 m)   4 hammered metal (0.6 m)
R, G = slope of the relief across and up (0.5 = flat), B = tone (0.5 = as the model is coloured), A = hollows, cracks and grain gaps (1 = none).
Read by shaders/ks_castle_holes.gdshader.    python3 tools/world/castle_surf.py [size]"""
import sys
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree
from PIL import Image

N = int(sys.argv[1]) if len(sys.argv) > 1 else 1024
Y, X = np.mgrid[0:N, 0:N] / N          # 0..1, wraps


def norm(a):
    a = a - a.mean()
    return a / (a.std() + 1e-9)


def noise(seed, lo, hi, slope=1.0, ax=1.0, ay=1.0):
    """Tiling noise with waves of lo..hi cycles a tile; ax, ay stretch it (ay > 1: long up and down). Mean 0, deviation 1."""
    f = np.fft.fft2(np.random.default_rng(seed).standard_normal((N, N)))
    k = np.fft.fftfreq(N) * N
    r = np.hypot(k[None, :] * ax, k[:, None] * ay)
    with np.errstate(divide="ignore"):
        g = np.where((r >= lo) & (r <= hi), np.maximum(r, 1e-6) ** -slope, 0.0)
    return norm(np.fft.ifft2(f * g).real)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def warp(a, dx, dy):
    return map_coordinates(a, [(Y + dy) * N, (X + dx) * N], order=1, mode="grid-wrap")


def cells(seed, n, wx=0.0, wy=0.0):
    """Distance to the nearest and the second nearest of n scattered points (tiling), and which one it is."""
    p = np.random.default_rng(seed).random((n, 2))
    all_p = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    d, i = cKDTree(all_p).query(np.stack([(X + wx).ravel(), (Y + wy).ravel()], 1), k=2)
    return d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), (i[:, 0] % n).reshape(N, N)


def pack(h, tone, hollow, metres, relief):
    """h in metres of relief once multiplied by `relief`; metres = (width, height) of the tile."""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * relief * N / (2 * metres[0])
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * relief * N / (2 * metres[1])
    e = lambda v: np.clip(v, 0, 1)
    im = np.stack([e(0.5 + 0.5 * np.tanh(gx)), e(0.5 + 0.5 * np.tanh(gy)), e(0.5 + tone), e(hollow)], -1)
    return (im * 255 + 0.5).astype(np.uint8)


def strokes(seed, n, length, width):
    """Sweeps of a trowel: broad shallow arcs, each a flat pass with a soft lip on one side."""
    rng = np.random.default_rng(seed)
    out = np.zeros((N, N))
    for _ in range(n):
        cx, cy, a = rng.random(), rng.random(), rng.normal(0.35, 0.5) * rng.choice([-1, 1])
        L, W, bend = length * rng.uniform(0.6, 1.3), width * rng.uniform(0.7, 1.3), rng.uniform(-1.2, 1.2)
        R = int(N * (L + W))
        ys, xs = np.mgrid[-R:R, -R:R] / N
        u, v = xs * np.cos(a) + ys * np.sin(a), -xs * np.sin(a) + ys * np.cos(a)
        v = v + bend * u * u / L * 0.5
        body = step(1.0, 0.75, np.abs(u) / L) * step(1.0, 0.85, np.abs(v) / W)
        t = v / W
        s = t * 0.55 + 0.32 * np.exp(-((t - 0.80) / 0.16) ** 2)
        iy, ix = (np.arange(-R, R) + int(cy * N)) % N, (np.arange(-R, R) + int(cx * N)) % N
        g = np.ix_(iy, ix)
        out[g] = out[g] * (1 - body) + (s + rng.normal(0, 0.25)) * body
    return out


def plaster():
    swell = noise(1, 2, 9, 1.4)
    tr = gaussian_filter(strokes(2, 260, 0.13, 0.042), N / 1024 * 2.4, mode="wrap")
    sand = noise(3, 90, 420, 0.4)
    # hairline cracks: only here and there, thin
    wx, wy = noise(4, 3, 60, 1.3) * 0.012, noise(5, 3, 60, 1.3) * 0.012
    d1, d2, _ = cells(6, 16, wx, wy)
    crack = step(0.0022, 0.0006, d2 - d1) * step(1.1, 1.9, noise(7, 2, 5, 1.0))
    crack = gaussian_filter(crack, N / 1024 * 0.7, mode="wrap")
    # pin holes where the lime dried
    d1, _, i = cells(8, 900)
    pits = step(0.0028, 0.0010, d1) * (np.random.default_rng(9).random(900)[i] > 0.75) * step(0.3, 1.0, noise(10, 3, 9, 1.0))
    h = swell * 0.0060 + norm(tr) * 0.0011 + sand * 0.00016 - crack * 0.0025 - pits * 0.0022
    tone = 0.075 * noise(11, 2, 14, 1.2) + 0.028 * norm(tr) + 0.018 * sand + 0.02 * noise(12, 14, 60, 0.8)
    return pack(h, tone, 1 - 0.45 * crack - 0.3 * pits, (4, 4), 1.9)


def stone():
    broad = noise(21, 2, 10, 1.3)
    # split faces: facets that meet in soft ridges
    wx, wy = noise(22, 3, 40, 1.2) * 0.02, noise(23, 3, 40, 1.2) * 0.02
    d1, d2, i = cells(24, 90, wx, wy)
    rng = np.random.default_rng(25)
    tilt = rng.normal(0, 1, (90, 2))
    facet = gaussian_filter((d1 * 9) + tilt[i, 0] * 0.22, N / 1024 * 3.0, mode="wrap")
    grit = noise(26, 40, 400, 0.7)
    d1, _, i = cells(27, 2600, noise(29, 30, 200, 0.8) * 0.0022, noise(30, 30, 200, 0.8) * 0.0022)
    pits = step(0.0062, 0.0018, d1 / rng.uniform(0.35, 1.25, 2600)[i]) * (rng.random(2600)[i] > 0.6)
    h = broad * 0.006 + norm(facet) * 0.0034 + grit * 0.0007 - pits * 0.0025
    # granite: dark mica and pale feldspar
    fleck = noise(28, 110, 420, 0.1)
    tone = 0.075 * broad + 0.05 * norm(facet) + 0.05 * grit + 0.12 * step(1.5, 2.3, fleck) - 0.17 * step(1.4, 2.2, -fleck)
    return pack(h, tone, 1 - 0.6 * pits, (2, 2), 1.5)


def wood():
    # grain lines bent round knots
    rng = np.random.default_rng(31)
    dx = noise(32, 1, 5, 1.5, 1.0, 2.6) * 0.030
    knot = np.zeros((N, N))
    for _ in range(5):
        cx, cy = rng.random(2)
        px, py = (X - cx + 0.5) % 1 - 0.5, (Y - cy + 0.5) % 1 - 0.5
        r = np.hypot(px, py * 2.4)
        knot = np.maximum(knot, np.exp(-(r / 0.028) ** 2))
        dx += np.sign(px) * 0.045 * np.exp(-(np.abs(px) / 0.09)) * np.exp(-(py * 2.4 / 0.09) ** 2) * step(0, 0.012, np.abs(px))
    line = lambda s, lo, hi, p: warp(noise(s, lo, hi, p, 1.0, 30.0), dx, 0)
    rings, fib = line(33, 5, 40, 0.5), line(34, 60, 420, 0.3)
    late = step(0.3, 1.5, rings)
    split = step(1.9, 2.7, line(35, 24, 160, 0.4)) * step(0.0, 0.9, noise(36, 2, 6, 1.0, 1.0, 3.0))
    h = rings * 0.0010 + fib * 0.0003 - split * 0.0035 - knot * 0.002
    tone = 0.07 * rings - 0.09 * late + 0.055 * fib + 0.05 * noise(37, 1, 6, 1.0, 1.0, 5.0) - 0.22 * knot
    return pack(h, tone, 1 - 0.75 * split - 0.3 * knot, (1.2, 4.8), 1.5)


def tile():
    smoke = noise(41, 2, 12, 1.3)
    # drawn over the mould: faint lines down the tile, orange-peel skin, a few kiln pocks
    drag, skin = noise(42, 20, 160, 0.5, 1.0, 14.0), noise(43, 30, 260, 0.7)
    d1, _, i = cells(44, 700, noise(47, 30, 200, 0.8) * 0.0022, noise(48, 30, 200, 0.8) * 0.0022)
    rng = np.random.default_rng(45)
    pock = step(0.0075, 0.002, d1 / rng.uniform(0.35, 1.1, 700)[i]) * (rng.random(700)[i] > 0.72)
    h = smoke * 0.0011 + drag * 0.00016 + skin * 0.00022 - pock * 0.0016
    tone = 0.10 * smoke + 0.035 * drag + 0.04 * skin + 0.09 * step(1.0, 2.2, noise(46, 6, 60, 1.0))
    return pack(h, tone, 1 - 0.6 * pock, (1, 1), 1.5)


def metal():
    d1, d2, i = cells(51, 260)
    dent = np.clip(d1 / 0.045, 0, 1) ** 2
    dent = gaussian_filter(dent, N / 1024 * 3, mode="wrap")
    scr = noise(52, 60, 420, 0.4, 1.0, 7.0)
    worn = noise(53, 2, 20, 1.2)
    h = norm(dent) * 0.0010 + worn * 0.0008 + scr * 0.00004
    tone = 0.07 * worn + 0.03 * norm(dent) + 0.022 * scr
    return pack(h, tone, 1 - 0.3 * step(1.0, 2.6, noise(54, 4, 90, 1.0)), (0.6, 0.6), 1.3)


if __name__ == "__main__":
    im = np.concatenate([f() for f in (plaster, stone, wood, tile, metal)], 0)
    Image.fromarray(im, "RGBA").save("assets/fx/castle_surf.webp", lossless=False, quality=93, alpha_quality=80, method=6, use_sharp_yuv=True, exact=True)
    print(im.shape, im.reshape(5, -1, 4).mean(1).round(), im.reshape(5, -1, 4).std(1).round())
