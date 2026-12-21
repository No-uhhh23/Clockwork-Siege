# Makes assets/fx/mob_detail.png (512x512, tiles): R,G = normal of hammered, scratched iron; B = rust / grime patches; A = fine grain.
# Read by shaders/ks_mob.gdshader (triplanar, in the model's own space). usage: python3 tools/models/detail_tex.py
import numpy as np
from PIL import Image
N = 512; rng = np.random.default_rng(5); f = np.fft.fftfreq(N) * N; fx, fy = np.meshgrid(f, f); fr = np.hypot(fx, fy); fr[0, 0] = 1
def noise(lo, hi, p): s = np.fft.fft2(rng.standard_normal((N, N))); s *= (fr >= lo) * (fr <= hi) / fr ** p; s[0, 0] = 0; a = np.fft.ifft2(s).real; return a / a.std()
def rank(a): r = np.empty(a.size); r[np.argsort(a, axis=None)] = np.linspace(0, 1, a.size); return r.reshape(a.shape)
yy, xx = np.mgrid[0:N, 0:N].astype(float)
# hammer marks: shallow bowls round scattered points (nearest-point distance, wrapped)
g = 13; c = N / g; px = (np.arange(g)[None, :] + rng.uniform(0.1, 0.9, (g, g))) * c; py = (np.arange(g)[:, None] + rng.uniform(0.1, 0.9, (g, g))) * c
d = np.full((N, N), 1e9)
for x, y in zip(px.ravel(), py.ravel()): dx = np.abs(xx - x); dy = np.abs(yy - y); d = np.minimum(d, np.hypot(np.minimum(dx, N - dx), np.minimum(dy, N - dy)))
h = np.minimum(d / c, 0.75) ** 2 * 3.2
for _ in range(90):   # scratches
    x, y, a, L = *rng.uniform(0, N, 2), rng.normal(0.5, 0.5), rng.uniform(20, 90)
    dx = (xx - x + N / 2) % N - N / 2; dy = (yy - y + N / 2) % N - N / 2; u = dx * np.cos(a) + dy * np.sin(a); v = -dx * np.sin(a) + dy * np.cos(a)
    h -= 0.45 * np.exp(-(v / 0.9) ** 2) * np.clip(1 - np.abs(u) / L, 0, 1)
h += noise(20, 200, 1.0) * 0.12
nx = (np.roll(h, 1, 1) - np.roll(h, -1, 1)) * 2.2; ny = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * 2.2; l = np.sqrt(nx ** 2 + ny ** 2 + 1)
rust = rank(noise(2, 120, 1.55)); grain = rank(noise(12, 250, 0.7))
out = np.stack([nx / l * 0.5 + 0.5, ny / l * 0.5 + 0.5, rust, grain], -1)
Image.fromarray((out * 255).round().clip(0, 255).astype(np.uint8), 'RGBA').save('assets/fx/mob_detail.png'); print('mob_detail.png', out.mean((0, 1)))
