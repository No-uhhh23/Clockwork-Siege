# Makes assets/fx/tower_detail.png (512x512, tiles): heights for the towers' surfaces, read by shaders/ks_tower.gdshader from three sides.
# R = wood grain (runs along v, with knots), G = dressed stone (pits, chisel marks), B = plaster / tile / cloth fibre, A = broad weathering patches.
# usage: python3 tools/models/tower_tex.py
import numpy as np
from PIL import Image
N = 512; rng = np.random.default_rng(8); f = np.fft.fftfreq(N) * N; fx, fy = np.meshgrid(f, f)
def noise(lo, hi, p, sx=1.0, sy=1.0):
    fr = np.hypot(fx * sx, fy * sy); fr[0, 0] = 1; s = np.fft.fft2(rng.standard_normal((N, N))); s *= (fr >= lo) * (fr <= hi) / fr ** p; s[0, 0] = 0; a = np.fft.ifft2(s).real; return a / a.std()
def rank(a): r = np.empty(a.size); r[np.argsort(a, axis=None)] = np.linspace(0, 1, a.size); return r.reshape(a.shape)
def norm(a): lo, hi = np.percentile(a, [0.5, 99.5]); return np.clip((a - lo) / (hi - lo), 0, 1)
yy, xx = np.mgrid[0:N, 0:N].astype(float)
# wood: growth rings = contour lines of a field stretched along v, bent round knots; fine pores on top
fld = noise(1, 40, 1.5, 1, 9) * 0.9
for _ in range(9):
    x, y = rng.uniform(0, N, 2); dx = (xx - x + N / 2) % N - N / 2; dy = (yy - y + N / 2) % N - N / 2; fld += 1.5 * np.exp(-(dx / 13) ** 2 - (dy / 34) ** 2)
ring = np.abs((fld * 5.0) % 1.0 - 0.35); wood = norm(ring * 0.9 + noise(20, 256, 0.6, 1, 22) * 0.17 + noise(3, 30, 1, 1, 10) * 0.1)
# stone: a rough field, pits, short chisel strokes
st = noise(3, 200, 1.15); pits = np.minimum(noise(16, 60, 0.4) + 1.7, 0); stone = st * 0.8 + pits * 1.6
for _ in range(260):
    x, y, a, L = *rng.uniform(0, N, 2), rng.normal(0.9, 0.35), rng.uniform(8, 26); dx = (xx - x + N / 2) % N - N / 2; dy = (yy - y + N / 2) % N - N / 2; u = dx * np.cos(a) + dy * np.sin(a); v = -dx * np.sin(a) + dy * np.cos(a)
    stone -= 0.9 * np.exp(-(v / 1.6) ** 2) * np.clip(1 - np.abs(u) / L, 0, 1)
fib = norm(noise(30, 250, 0.35, 1, 7) + 0.6 * noise(6, 120, 1.0))
out = np.stack([wood, norm(stone), fib, rank(noise(1, 60, 1.7))], -1)
Image.fromarray((out * 255).round().astype(np.uint8), 'RGBA').save('assets/fx/tower_detail.png'); print('tower_detail.png', out.mean((0, 1)))
