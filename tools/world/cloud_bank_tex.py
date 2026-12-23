# The heaped clouds that stand round the horizon (4096 x 1024, wraps sideways; half a turn of the sky): assets/world/flora/cloud_bank.png, read by
# shaders/world/ks_sky.gdshader. Every cloud is a pile of a few hundred balls growing on balls; what is kept is the lie of its surface, so each
# realm's sun can light it.   RG = which way the surface faces (right, up)   B = open to the light 1 .. deep in a fold 0   A = cloud
# usage: python3 tools/world/cloud_bank_tex.py assets/world/flora/cloud_bank.png
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
W, H = 4096, 1024; rng = np.random.default_rng(31)

def noise(h, w, cell, octaves=3):
    out = np.zeros((h, w), np.float32); amp = 1.0
    for _ in range(octaves):
        g = rng.random((h // cell + 3, w // cell + 3)).astype(np.float32); y = np.arange(h) / cell; x = np.arange(w) / cell; yi = y.astype(int); xi = x.astype(int); fy = (y - yi)[:, None]; fx = (x - xi)[None]; fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
        out += amp * ((g[yi][:, xi] * (1 - fx) + g[yi][:, xi + 1] * fx) * (1 - fy) + (g[yi + 1][:, xi] * (1 - fx) + g[yi + 1][:, xi + 1] * fx) * fy - 0.5); amp *= 0.5; cell = max(2, cell // 2)
    return out

def cloud(w, h, tower):   # a picture of one cloud: w wide, h high (pixels)
    pad = 30; IW = int(w + pad * 2); IH = int(h + pad * 2); base = IH - pad; Z = np.full((IH, IW), -1e9, np.float32); balls = []
    n = max(5, int(w / h * 5)); tops = [(rng.uniform(0.2, 0.8), rng.uniform(0.6, 1.0)) for _ in range(tower)]
    for i in range(n):   # the body: big balls along the base, highest under the towers
        u = (i + rng.random()) / n; e = np.sin(np.pi * u) ** 0.7; k = max([0.30] + [t * np.exp(-((u - c) / 0.17) ** 2) for c, t in tops]) * e; r = h * rng.uniform(0.15, 0.24) * (0.45 + 0.55 * e); y = r * 0.6
        while True:
            balls.append((pad + w * u + rng.uniform(-0.3, 0.3) * r, base - y, rng.uniform(-0.3, 0.3) * r, r)); y += r * rng.uniform(0.7, 1.0)
            if y + r * 0.6 > h * k: break
            r *= rng.uniform(0.84, 0.99)
    for gen, count in ((0, 9), (1, 5), (2, 4)):   # smaller ones bud from them, mostly on top
        new = []
        for (x, y, z, r) in balls[-1400:]:
            for _ in range(count):
                a = rng.uniform(0, np.pi) if rng.random() < 0.85 else rng.uniform(0, 2 * np.pi); el = rng.uniform(-0.1, 1.2); q = r * rng.uniform(0.30, 0.52)
                if q > 3.0: new.append((x + np.cos(a) * np.cos(el) * r * 0.9, y - np.sin(a) * np.cos(el) * r * 0.9, z + np.sin(el) * r * 0.9, q))
        balls += new if len(new) < 5000 else [new[i] for i in rng.choice(len(new), 5000, False)]
    for (x, y, z, r) in balls:
        x0, x1, y0, y1 = int(max(0, x - r)), int(min(IW, x + r + 1)), int(max(0, y - r)), int(min(IH, y + r + 1))
        if x1 <= x0 or y1 <= y0: continue
        yy, xx = np.ogrid[y0:y1, x0:x1]; d = r * r - (xx - x) ** 2 - (yy - y) ** 2; s = Z[y0:y1, x0:x1]; np.maximum(s, np.where(d > 0, z + np.sqrt(np.maximum(d, 0)), -1e9), out=s)
    m = (Z > -1e8).astype(np.float32); far = Z[Z > -1e8].min(); Z = np.where(m > 0, Z, far); fz = noise(IH, IW, 22, 4); Zs = gaussian_filter(Z, 2.6) + fz * 5.0
    gy, gx = np.gradient(Zs); nx, ny, nz = -gx, gy, np.full_like(gx, 1.1); ln = np.sqrt(nx * nx + ny * ny + nz * nz); nx, ny = nx / ln, ny / ln
    big = gaussian_filter(Z, h * 0.09); gy, gx = np.gradient(big); l2 = np.sqrt(gx * gx + gy * gy + 0.6); nx = nx * 0.62 + -gx / l2 * 0.38; ny = ny * 0.62 + gy / l2 * 0.38
    ao = np.clip(0.62 + (Zs - gaussian_filter(Zs, 9)) / 16 + (Zs - gaussian_filter(Zs, 30)) / 60, 0, 1)
    up = np.clip((base - np.arange(IH)[:, None]) / h, 0, 1); ao = ao * (0.35 + 0.65 * np.clip(up * 2.2, 0, 1))
    A = np.clip(gaussian_filter(m, 2.2) * 1.7 - 0.45 + fz * 0.25 * (1 - gaussian_filter(m, 5)), 0, 1); A *= np.clip((up - 0.015 + fz * 0.10) * 9, 0, 1)   # the base dissolves
    return np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, ao, A], -1), base

C = np.zeros((H, W, 4), np.float32); C[..., :3] = 0.5
for size, count, lift in ((120, 17, 34), (230, 7, 80), (420, 3, 130), (640, 2, 150)):   # small far ones first
    order = rng.permutation(count)
    for k in order:
        h = size * rng.uniform(0.7, 1.15); w = h * rng.uniform(1.7, 3.6 if size < 400 else 2.3); P, base = cloud(w, h, int(rng.integers(1, 4))); ph, pw = P.shape[:2]; x = int((k + rng.uniform(0.1, 0.9)) / count * W); y = H - int(lift * rng.uniform(0.5, 1.3)) - base
        ys = max(0, -y); P = P[ys:min(ph, H - y)]; y = max(0, y); xs = (x + np.arange(pw)) % W; a = P[..., 3:]; D = C[y:y + len(P)][:, xs]
        D[..., :3] = D[..., :3] * (1 - a) + P[..., :3] * a; D[..., 3:] = D[..., 3:] + a * (1 - D[..., 3:]); C[y:y + len(P), xs] = D
Image.fromarray((np.clip(C, 0, 1) * 255).round().astype(np.uint8), 'RGBA').save(sys.argv[1])
