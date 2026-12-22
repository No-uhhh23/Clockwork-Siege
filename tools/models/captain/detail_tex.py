"""The captain's fine surfaces, two tiling 1024 textures used by shaders/ks_captain.gdshader (laid on from three sides in his rest pose):
cap_grain.png: RG = bump of skin / leather cells, B = soft patches, A = fine scratches; cap_weave.png: RG = bump of a twill weave,
B = an asanoha (hemp leaf) brocade line pattern, A = thread height.   usage: python3 -I detail_tex.py <out dir>"""
import sys, numpy as np
from PIL import Image
N = 1024; rng = np.random.default_rng(4)
y, x = np.mgrid[0:N, 0:N] / N
def noise(f, seed, p=1.0):
    r = np.random.default_rng(seed); s = np.fft.fft2(r.standard_normal((N, N))); k = np.fft.fftfreq(N) * N; q = np.hypot(*np.meshgrid(k, k)); a = np.fft.ifft2(s * np.exp(-((q - f) / (f * p)) ** 2)).real; a = (a - a.mean()) / a.std(); return a
def bump(h, k): return np.clip(0.5 - (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k, 0, 1), np.clip(0.5 - (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k, 0, 1)
u8 = lambda a: (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
def cells(n, seed):
    r = np.random.default_rng(seed); G = r.random((n, n, 2)); gx, gy = x * n, y * n; ix, iy = gx.astype(int), gy.astype(int); d1 = np.full((N, N), 9.0); d2 = d1.copy()
    for a in range(-1, 2):
        for b in range(-1, 2):
            c = G[(iy + b) % n, (ix + a) % n]; d = np.hypot(ix + a + c[..., 0] - gx, iy + b + c[..., 1] - gy); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
    return np.clip((d2 - d1) * 3.0, 0, 1)
h = cells(56, 1) * 0.6 + cells(110, 2) * 0.4 + noise(60, 3) * 0.05; r, g = bump(h, 1.1)
scr = np.zeros((N, N))
for _ in range(420):
    a = rng.normal(0.5, 0.5); L = int(rng.uniform(60, 420)); px, py = rng.random(2) * N; t = np.arange(L); v = rng.uniform(0.25, 1) * np.sin(np.pi * t / L); xi = (px + t * np.cos(a)).astype(int) % N; yi = (py + t * np.sin(a)).astype(int) % N; scr[yi, xi] = np.maximum(scr[yi, xi], v)
Image.fromarray(np.dstack([u8(r), u8(g), u8(0.5 + 0.17 * (noise(5, 5) + 0.6 * noise(14, 6) + 0.3 * noise(40, 8))), u8(scr)]), 'RGBA').save(sys.argv[1] + '/cap_grain.png')
T = 64; u, v = x * T, y * T; iu, iv = u.astype(int), v.astype(int); over = (iu + iv) % 4 < 2; fu, fv = u % 1 - 0.5, v % 1 - 0.5
th = np.where(over, np.sqrt(np.clip(1 - (fu * 2) ** 2, 0, 1)), np.sqrt(np.clip(1 - (fv * 2) ** 2, 0, 1)) * 0.8); th = th + 0.06 * noise(200, 9); r, g = bump(th, 0.32)
# asanoha: triangles of a hex lattice with lines from each centre; 4 cells across keeps it tiling (height squeezed from 0.866 to fit)
P = np.zeros((N, N)); C = 4; W = N / C; R = 8
def seg(ax, ay, bx, by, w=0.022):
    global P
    for ox in range(-1, C + 1):
        for oy in range(-1, R // 2 + 1):
            X, Y = (x * C - ox), (y * 2 * 1.0 * (R / 4) / 1.0 - oy) ; X0, Y0 = X, Y
            dx, dy = bx - ax, by - ay; t = np.clip(((X0 - ax) * dx + (Y0 - ay) * dy) / (dx * dx + dy * dy), 0, 1); P = np.maximum(P, np.clip((w - np.hypot(X0 - ax - t * dx, (Y0 - ay - t * dy))) / 0.008 + 0.5, 0, 1))
p = [(0, 0), (1, 0), (0.5, 0.5), (0, 1), (1, 1)]
for (a, b, c) in [((0, 0), (1, 0), (0.5, 0.5)), ((0, 1), (1, 1), (0.5, 0.5)), ((0.5, 0.5), (0, 0), (0, 1)), ((0.5, 0.5), (1, 0), (1, 1))]:
    m = ((a[0] + b[0] + c[0]) / 3, (a[1] + b[1] + c[1]) / 3)
    for q in (a, b, c): seg(*q, *m)
    seg(*a, *b); seg(*b, *c); seg(*a, *c)
Image.fromarray(np.dstack([u8(r), u8(g), u8(P), u8(th)]), 'RGBA').save(sys.argv[1] + '/cap_weave.png')
