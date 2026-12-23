# The sky's texture (1024 px, tiles): assets/world/flora/clouds.png, read by shaders/world/ks_sky.gdshader.
# R = heaped clouds (round billows on broad masses)   G = the fine billows that eat into their edges   B = streaks, drawn out by high wind   A = where the weather is
# usage: python3 tools/world/cloud_tex.py assets/world/flora/clouds.png
import sys
import numpy as np
from PIL import Image
N = 1024; rng = np.random.default_rng(12); f = np.fft.fftfreq(N) * N; FX, FY = np.meshgrid(f, f)
def noise(lo, hi, p, sx=1.0, sy=1.0):
    r = np.hypot(FX * sx, FY * sy); s = np.fft.fft2(rng.standard_normal((N, N))) * np.where((r >= lo) & (r <= hi), 1.0 / np.maximum(r, 1) ** p, 0); a = np.real(np.fft.ifft2(s)); return (a - a.mean()) / a.std()
def cells(n):   # 1 at the heart of each cell .. 0 at its border: a field of balls
    P = (np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1).reshape(-1, 2) + rng.random((n * n, 2))) * N / n; T = np.concatenate([P + [a * N, b * N] for a in (-1, 0, 1) for b in (-1, 0, 1)]); T = T[(T > -N * 0.3).all(1) & (T < N * 1.3).all(1)]
    from scipy.spatial import cKDTree
    w = noise(2, 12, 1.2) * N / n * 0.10; w2 = noise(2, 12, 1.2) * N / n * 0.10; y, x = np.mgrid[0:N, 0:N]; d = cKDTree(T).query(np.stack([(x + w).ravel(), (y + w2).ravel()], -1), workers=-1)[0].reshape(N, N); return np.clip(1 - d / (N / n * 0.95), 0, 1)
n01 = lambda a, k: np.clip(0.5 + a * k, 0, 1)
mass = n01(noise(1.5, 9, 1.4), 0.24); R = np.clip(mass * 0.62 + cells(9) * 0.22 + cells(21) * 0.13 + cells(47) * 0.07, 0, 1); R = (R - R.min()) / (R.max() - R.min())
G = cells(38) * 0.55 + cells(90) * 0.45
B = n01(noise(3, 200, 1.35, 0.22, 1.0) + 0.5 * noise(2, 12, 1.2), 0.2)
A = n01(noise(1, 4, 1.0), 0.25)
Image.fromarray((np.stack([R, G, B, A], -1) * 255).round().astype(np.uint8), 'RGBA').save(sys.argv[1])
