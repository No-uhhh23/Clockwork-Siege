# The heaped clouds that stand round the horizon (4096 x 1024, wraps sideways; half a turn of the sky): assets/world/flora/cloud_bank.png, read by
# shaders/world/ks_sky.gdshader. Piles of balls growing on balls fill a real block of cloud, billows on billows are carved out of it, and the sun is sent
# through it from the right, the left, above and behind the onlooker. What is kept lets every realm's own sun light it:
# RG = how much brighter it is when the sun stands right / high (0.5 = no difference)   B = its light whatever the sun's side   A = cloud
# usage: python3 tools/world/cloud_bank_tex.py assets/world/flora/cloud_bank.png      (needs numpy, numba, pillow; a minute or so, 6 GB)
import sys
import numpy as np
from numba import njit, prange
from PIL import Image
from cloud_deck_tex import worley, value
W, H, Z = 4096, 1024, 104; DZ = 7.0; rng = np.random.default_rng(31)     # Z slices of DZ pixels, the nearest first

def heap(x0, base, w, h, z0, towers):   # one cloud as balls (x, y up, z, r): big ones along its foot, highest under its towers, smaller ones budding from them
    balls = []; n = max(5, int(w / h * 5)); tops = [(rng.uniform(0.2, 0.8), rng.uniform(0.65, 1.0)) for _ in range(towers)]
    for i in range(n):
        u = (i + rng.random()) / n; e = np.sin(np.pi * u) ** 0.7; k = max([0.28] + [t * np.exp(-((u - c) / 0.23) ** 2) for c, t in tops]) * e; r = h * rng.uniform(0.15, 0.23) * (0.45 + 0.55 * e); y = r * 0.5
        while True:
            balls.append((x0 + w * (u - 0.5) + rng.uniform(-0.3, 0.3) * r, base + y, z0 + rng.uniform(-0.35, 0.35) * r, r)); y += r * rng.uniform(0.6, 0.9)
            if y + r * 0.6 > h * k: break
            r = max(r * rng.uniform(0.86, 0.98), h * 0.085)
    for count in (9, 4):
        new = []
        for (x, y, z, r) in balls[-700:]:
            for _ in range(count):
                a = rng.uniform(0, np.pi) if rng.random() < 0.85 else rng.uniform(0, 2 * np.pi); el = rng.uniform(-0.5, 1.2); q = r * rng.uniform(0.34, 0.56)
                if q > 7.0: new.append((x + np.cos(a) * np.cos(el) * r * 0.85, y + np.sin(a) * np.cos(el) * r * 0.85, z - np.sin(el) * r * 0.85, q))
        balls += new
    return [(*b, base) for b in balls]

@njit(parallel=True, fastmath=True)
def fill(B, W, H, Z, DZ):               # how deep inside the nearest ball each cell lies, in pixels; F = the height of its cloud's foot
    S = np.full((Z, H, W), -99.0, np.float32); F = np.zeros((Z, H, W), np.float32)
    for q in prange(Z):
        z = (q + 0.5) * DZ
        for m in range(len(B)):
            bx, by, bz, r, foot = B[m]; rr = r + 14.0; d2 = rr * rr - (z - bz) ** 2
            if d2 <= 0: continue
            e = np.sqrt(d2)
            for j in range(max(0, int(by - e)), min(H, int(by + e) + 1)):
                f2 = d2 - (j - by) ** 2
                if f2 <= 0: continue
                f = np.sqrt(f2)
                for i in range(int(bx - f), int(bx + f) + 1):
                    v = r - np.sqrt((i - bx) ** 2 + (j - by) ** 2 + (z - bz) ** 2); a = i % W
                    if v > S[q, j, a]: S[q, j, a] = v; F[q, j, a] = foot
    return S, F

@njit(parallel=True, fastmath=True)
def carve(S, F, DZ):
    Z, H, W = S.shape
    for j in prange(H):
        for q in range(Z):
            for i in range(W):
                s = S[q, j, i]
                if s < -14.0: S[q, j, i] = 0.0; continue
                x = i / W; y = j / W; z = q * DZ / W
                wx = (value(x * 64, y * 64, z * 64, 64, 50) - 0.5) * 0.006; wy = (value(x * 64, y * 64, z * 64, 64, 60) - 0.5) * 0.006; x += wx; y += wy
                if s < 46.0:            # (deeper in nobody sees the billows)
                    b = worley(x * 72, y * 72, z * 72, 72, 1); c = worley(x * 160, y * 160, z * 160, 160, 5); d = worley(x * 340, y * 340, z * 340, 340, 9); e = worley(x * 700, y * 700, z * 700, 700, 13)
                    s += (b - 0.52) * 30.0 + (c - 0.50) * 17.0 + (d - 0.50) * 9.0 + (e - 0.5) * 4.5
                up = j - F[q, j, i] + (value(x * 90, y * 90, z * 90, 90, 70) - 0.5) * 46.0
                S[q, j, i] = min(1.0, max(0.0, s / 9.0)) * min(1.0, max(0.0, up / 42.0))    # the foot dissolves
    return S

@njit(parallel=True, fastmath=True)
def shade(D, dx, dz, ext):              # row by row from the top: what stands between each cell and the sun
    Z, H, W = D.shape; T = np.zeros_like(D); fx = int(np.floor(dx)); ax = dx - fx; fz = int(np.floor(dz)); az = dz - fz
    for j in range(H - 2, -1, -1):
        for q in prange(Z):
            q0 = q + fz; q1 = q0 + 1
            for i in range(W):
                a = (i + fx) % W; b = (a + 1) % W; t = 0.0
                if 0 <= q0 < Z: t += ((T[q0, j + 1, a] + D[q0, j + 1, a] * ext) * (1 - ax) + (T[q0, j + 1, b] + D[q0, j + 1, b] * ext) * ax) * (1 - az)
                if az > 0 and 0 <= q1 < Z: t += ((T[q1, j + 1, a] + D[q1, j + 1, a] * ext) * (1 - ax) + (T[q1, j + 1, b] + D[q1, j + 1, b] * ext) * ax) * az
                T[q, j, i] = t
    return T

@njit(parallel=True, fastmath=True)
def look(D, T, ext):
    Z, H, W = D.shape; L = np.zeros((H, W), np.float32); A = np.zeros((H, W), np.float32)
    for j in prange(H):
        for i in range(W):
            tr = 1.0; s = 0.0
            for q in range(Z):
                d = D[q, j, i]
                if d <= 0.0: continue
                e = np.exp(-d * ext); t = T[q, j, i]; l = 0.52 * np.exp(-t) + 0.30 * np.exp(-t * 0.28) + 0.18 * np.exp(-t * 0.06); s += tr * (1 - e) * l; tr *= e
                if tr < 0.004: break
            L[j, i] = s / max(1e-4, 1 - tr); A[j, i] = 1 - tr
    return L, A

if __name__ == "__main__":
    B = []
    for size, count, lift, deep in ((120, 19, 20, 0.90), (230, 9, 40, 0.76), (420, 5, 60, 0.58), (640, 2, 80, 0.43)):   # the small ones farthest off
        order = rng.permutation(count)
        for k in order:
            h = size * rng.uniform(0.75, 1.15); w = h * rng.uniform(1.7, 3.4 if size < 400 else 2.3); B += heap((k + rng.uniform(0.1, 0.9)) / count * W, lift * rng.uniform(0.5, 1.3), w, h, deep * Z * DZ, int(rng.integers(1, 4)))
    B = np.array(B, np.float64); print(len(B), "balls"); S, F = fill(B, W, H, Z, DZ); D = carve(S, F, DZ); del F
    V = 0.085 * DZ; E = 0.034; R = {}
    for nm, dx, dz in (("right", 1.0, 0.0), ("left", -1.0, 0.0), ("up", 0.0, 0.0), ("front", 0.0, -1.0 / DZ)): R[nm], A = look(D, shade(D, dx, dz, E * (1.0 if nm == "up" else 1.35)), V)
    M = (R["right"] + R["left"]) * 0.25 + R["up"] * 0.15 + R["front"] * 0.35; gx = (R["right"] - R["left"]) * 0.5; gy = R["up"] - (R["right"] + R["left"] + R["front"]) / 3
    m = A > 0.1; lo, hi = np.percentile(M[m], (1, 98)); print("light %.2f..%.2f side %.2f up %.2f cover %.2f" % (lo, hi, np.percentile(np.abs(gx[m]), 98), np.percentile(np.abs(gy[m]), 98), m.mean()))
    M = np.where(A > 1e-4, np.clip((M - lo) / (hi - lo), 0, 1), 1.0); k = 0.5 / np.percentile(np.abs(gx[m]), 99.7); gx = np.where(A > 1e-4, gx, 0); gy = np.where(A > 1e-4, gy, 0)
    Image.fromarray((np.clip(np.stack([0.5 + gx * k, 0.5 + gy * k, M, A], -1)[::-1], 0, 1) * 255).round().astype(np.uint8), 'RGBA').save(sys.argv[1])
