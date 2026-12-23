# The water's texture (512 px, tiles): assets/world/flora/water.png, read by shaders/world/ks_water.gdshader (water, ice and lava).
# RG = the slope of small ripples   B = a net of cells: 0 on their borders .. 1 in their hearts (foam, lava crust, ice)   A = one random grey a cell, softened
# usage: python3 tools/world/water_tex.py assets/world/flora/water.png
import sys
import numpy as np
from PIL import Image
N = 512; rng = np.random.default_rng(3)
f = np.fft.fftfreq(N) * N; FX, FY = np.meshgrid(f, f); FR = np.hypot(FX, FY)
def noise(lo, hi, p):
    s = np.fft.fft2(rng.standard_normal((N, N))) * np.where((FR >= lo) & (FR <= hi), 1.0 / np.maximum(FR, 1) ** p, 0); a = np.real(np.fft.ifft2(s)); return (a - a.mean()) / a.std()
h = noise(3, 90, 1.55); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)); s = np.hypot(gx, gy).std() * 5
pts = (np.stack(np.meshgrid(np.arange(9), np.arange(9)), -1).reshape(-1, 2) + rng.random((81, 2)) * 0.95) * N / 9; val = rng.random(81)
yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); wx = xx + 6 * noise(4, 20, 1); wy = yy + 6 * noise(4, 20, 1); d1 = np.full((N, N), 1e9); d2 = d1.copy(); v = np.zeros((N, N))
for (px, py), q in zip(pts, val):
    dx = np.abs((wx - px) % N); dx = np.minimum(dx, N - dx); dy = np.abs((wy - py) % N); dy = np.minimum(dy, N - dy); r = np.hypot(dx, dy); m = r < d1; d2 = np.where(m, d1, np.minimum(d2, r)); d1 = np.where(m, r, d1); v = np.where(m, q, v)
out = np.stack([0.5 + gx / s, 0.5 + gy / s, (d2 - d1) / 34, 0.55 * v + 0.45 * np.clip(0.5 + 0.22 * noise(2, 16, 1.2), 0, 1)], -1)
Image.fromarray((np.clip(out, 0, 1) * 255).round().astype(np.uint8), 'RGBA').save(sys.argv[1])
