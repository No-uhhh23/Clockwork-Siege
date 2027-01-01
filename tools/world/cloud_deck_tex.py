# The clouds overhead, seen from below (tiles both ways): assets/world/flora/cloud_deck.png, read by shaders/world/ks_sky.gdshader.
# A real block of cloud, N x N x Z cells, is grown from billows on billows, lit from four sides and from above, and looked at from underneath. What is
# kept lets every realm's own sun light it:  RG = how much brighter it is when the sun stands right / down in the picture (0.5 = no difference)
# B = its light whatever the sun's side (white tops shining through 1 .. the thick grey belly 0)   A = how much of it there is (soft, so a realm can thin it)
# usage: python3 tools/world/cloud_deck_tex.py assets/world/flora/cloud_deck.png [N]      (needs numpy, numba, pillow; about a minute at 2048)
import sys
import numpy as np
from numba import njit, prange
from PIL import Image
N = int(sys.argv[2]) if len(sys.argv) > 2 else 2048
Z = 72; DZ = N / 2048 * 2.4        # layers, and how many cells across one of them is high

@njit(inline='always')
def h32(x, y, z, k):
    h = (x * 374761393 + y * 668265263 + z * 1274126177 + k * 974711) & 0xffffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff; h = ((h ^ (h >> 15)) * 2246822519) & 0xffffffff
    return ((h ^ (h >> 16)) & 0xffffff) / 16777216.0

@njit(inline='always')
def worley(x, y, z, n, k):         # 1 in the heart of a ball .. 0 between them; n balls across the tile
    ix = int(np.floor(x)); iy = int(np.floor(y)); iz = int(np.floor(z)); m = 9.0
    for a in range(-1, 2):
        for b in range(-1, 2):
            for c in range(-1, 2):
                X = ix + a; Y = iy + b; W = iz + c; u = X % n; v = Y % n
                dx = X + h32(u, v, W, k) - x; dy = Y + h32(u, v, W, k + 1) - y; dz = W + h32(u, v, W, k + 2) - z
                d = dx * dx + dy * dy + dz * dz
                if d < m: m = d
    return max(0.0, 1.0 - np.sqrt(m))

@njit(inline='always')
def value(x, y, z, n, k):
    ix = int(np.floor(x)); iy = int(np.floor(y)); iz = int(np.floor(z)); fx = x - ix; fy = y - iy; fz = z - iz
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy); fz = fz * fz * (3 - 2 * fz); s = 0.0
    for a in range(2):
        for b in range(2):
            for c in range(2):
                s += h32((ix + a) % n, (iy + b) % n, iz + c, k) * (fx if a else 1 - fx) * (fy if b else 1 - fy) * (fz if c else 1 - fz)
    return s

@njit(parallel=True, fastmath=True)
def grow(N, Z, DZ, cov):
    D = np.zeros((Z, N, N), np.float32)
    for j in prange(N):
        for i in range(N):
            c = cov[j, i]
            if c <= 0.02: continue
            for q in range(Z):
                h = (q + 0.5) / Z; u = i / N; v = j / N; w = q * DZ / N
                # a flat-ish foot, and the more cloud there is the higher it heaps
                top = 0.16 + 0.84 * c; prof = min(1.0, (h + 0.04) / 0.30) * min(1.0, max(0.0, (top - h) / 0.30))
                if prof <= 0.0: continue
                wob = (value(u * 24, v * 24, w * 24, 24, 50) - 0.5) * 0.022; wob2 = (value(u * 24, v * 24, w * 24, 24, 60) - 0.5) * 0.022
                x = u + wob; y = v + wob2
                big = worley(x * 17, y * 17, w * 17, 17, 1) * 0.42 + worley(x * 37, y * 37, w * 37, 37, 5) * 0.58
                s = c * 0.72 + big * 1.55 - 0.98 - (1.0 - prof) * 0.62
                if s <= -0.02: continue
                fine = worley(x * 76, y * 76, w * 76, 76, 9) * 0.55 + worley(x * 155, y * 155, w * 155, 155, 13) * 0.29 + worley(x * 310, y * 310, w * 310, 310, 17) * 0.16
                s = s - (1.0 - fine) * 1.15 * (1.0 - 0.45 * min(1.0, s)) + 0.47
                if s > 0.0: D[q, j, i] = min(1.0, s * 2.3)
    return D

@njit(parallel=True, fastmath=True)
def shade(D, dx, dy, ext):         # how much sun reaches each cell from one side: depth is handed down layer by layer along the ray
    Z, N, _ = D.shape; T = np.zeros_like(D); up = np.zeros((N, N), np.float32)
    for q in range(Z - 1, -1, -1):
        here = np.zeros((N, N), np.float32); fx = int(np.floor(dx)); fy = int(np.floor(dy)); ax = dx - fx; ay = dy - fy
        for j in prange(N):
            for i in range(N):
                a = (i + fx) % N; b = (a + 1) % N; c = (j + fy) % N; d = (c + 1) % N
                t = (up[c, a] * (1 - ax) + up[c, b] * ax) * (1 - ay) + (up[d, a] * (1 - ax) + up[d, b] * ax) * ay
                here[j, i] = t + D[q, j, i] * ext * 0.5; T[q, j, i] = here[j, i]; here[j, i] += D[q, j, i] * ext * 0.5
        up = here
    return T

@njit(parallel=True, fastmath=True)
def look(D, T, ext):               # from underneath, front to back; light scattered twice and more goes further in
    Z, N, _ = D.shape; L = np.zeros((N, N), np.float32); A = np.zeros((N, N), np.float32)
    for j in prange(N):
        for i in range(N):
            tr = 1.0; s = 0.0
            for q in range(Z):
                d = D[q, j, i]
                if d <= 0.0: continue
                e = np.exp(-d * ext); t = T[q, j, i]; l = 0.50 * np.exp(-t) + 0.32 * np.exp(-t * 0.32) + 0.18 * np.exp(-t * 0.08)
                s += tr * (1 - e) * l; tr *= e
                if tr < 0.004: break
            L[j, i] = s / max(1e-4, 1 - tr); A[j, i] = 1 - tr
    return L, A

def field(seed, lo, hi, p):
    r = np.random.default_rng(seed); f = np.fft.fftfreq(N) * N; k = np.hypot(*np.meshgrid(f, f)); s = np.fft.fft2(r.standard_normal((2048, 2048))[:N, :N]) * np.where((k >= lo) & (k <= hi), 1 / np.maximum(k, 1) ** p, 0)
    a = np.real(np.fft.ifft2(s)); return (a - a.mean()) / a.std()

def soft(a, r):                    # blurred over r cells (of 2048), round the tile's edges
    k = np.fft.fftfreq(N); g = np.exp(-2 * (np.pi * r * N / 2048) ** 2 * (k[None] ** 2 + k[:, None] ** 2)); return np.real(np.fft.ifft2(np.fft.fft2(a) * g))

if __name__ == "__main__":
    cov = np.clip(0.54 + field(11, 2.5, 9, 1.0) * 0.34, 0, 1).astype(np.float32)
    D = grow(N, Z, DZ, cov); EXT = 0.16
    Ls = []; lean = DZ * 1.15      # the sun 41 degrees up
    flat = DZ * 2.2     # (and the bright sky low on that side, which models the billows hanging underneath)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        L, A = look(D, shade(D, dx * lean, dy * lean, EXT * 1.1), EXT); low, _ = look(D, shade(D[::-1], dx * flat, dy * flat, EXT * 2.2)[::-1], EXT); Ls.append(L * 0.58 + low * 0.42)
    Lu, _ = look(D, shade(D, 0.0, 0.0, EXT * 0.8), EXT)
    gx = (Ls[0] - Ls[1]) * 0.5; gy = (Ls[2] - Ls[3]) * 0.5; M = sum(Ls) / 4 * 0.75 + Lu * 0.25
    tau = D.sum(0) * EXT; S = tau / (tau + 1.6)                                      # thickness on a soft scale, not plain cover: thinning it frays the edges
    keep = A + 1e-3                                                                  # the billows stand out from the mass they sit on, so its belly is no flat grey
    def relief(a, r, k): s = soft(a * keep, r) / soft(keep, r); return a + (a - s) * k
    M = relief(relief(M, 34, 0.9), 9, 0.7); gx = relief(gx, 40, 1.0); gy = relief(gy, 40, 1.0)
    m = S > 0.02; print("light %.2f..%.2f, side %.2f, cover %.2f" % (*np.percentile(M[m], (2, 98)), np.percentile(np.abs(gx[m]), 98), (A > 0.5).mean()))
    lo, hi = np.percentile(M[m], (2, 94)); M = np.where(A > 1e-4, np.clip((M - lo) / (hi - lo), 0, 1), 1.0); g = 0.5 / np.percentile(np.abs(gx[m]), 99.7)
    Image.fromarray((np.clip(np.stack([0.5 + gx * g, 0.5 + gy * g, M, S], -1), 0, 1) * 255).round().astype(np.uint8), 'RGBA').save(sys.argv[1])
