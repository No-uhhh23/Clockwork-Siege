#!/usr/bin/env python3
"""The battle effects' sprites (assets/fx/), drawn from scratch: python3 tools/fx/fx_tex.py [flame flow puff ring burst atlas ink petal drop coin]
 flame.png  4 x 4 frames of a real little fire: a small fluid simulation (hot gas rises, swirls and burns out); a flame plays them through its life
 flow.png   what fire and lightning made in a shader are stirred with (shaders/fx/ks_flame.gdshaderinc); it repeats. R = billows, G = veins, B = slow swells
 puff.png   2 x 2 billows. RG = which way the surface faces (the shader lights it from the sun), B = noise that eats it away, A = body
 burst.png  the flash of a gun or a hit
 ring.png   a blast front: a ragged lip with streaks trailing in behind it
 ground_atlas.png  4 x 4 marks. R = burnt, G = where it glows while hot, B = thrown-up earth or ice (scripts/fx/ground.gd)
 ink.png, petal.png, drop.png   a brush blot, a cherry petal with its notch and vein, a bead of water with a highlight"""
import sys, numpy as np
from PIL import Image
OUT = 'assets/fx/'
FONT = '/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc'
rng = np.random.default_rng(7)

def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def noise(n, cells, seed, wrap=True):
    r = np.random.default_rng(seed); g = r.random((cells, cells)); u = np.arange(n) / n * cells
    i = np.floor(u).astype(int); f = u - i; f = f * f * (3 - 2 * f); j = (i + 1) % cells
    a = g[np.ix_(i, i)] * (1 - f)[None, :] + g[np.ix_(i, j)] * f[None, :]; b = g[np.ix_(j, i)] * (1 - f)[None, :] + g[np.ix_(j, j)] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]

def fbm(n, cells, seed, octs=5):
    s = 0; a = 0.5; t = 0
    for o in range(octs):
        c = cells * 2 ** o
        if c > n // 2: break
        s = s + a * noise(n, c, seed + o * 17); t += a; a *= 0.5
    return s / t

def grid(n): v = (np.arange(n) + 0.5) / n * 2 - 1; return np.meshgrid(v, v)
def save(name, chans):
    a = np.stack([np.broadcast_to(c, chans[-1].shape) for c in chans], -1); Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA').save(OUT + name); print(name, a.shape)
def samp(f, y, x):
    h, w = f.shape; x = np.clip(x, 0, w - 1.001); y = np.clip(y, 0, h - 1.001); i = y.astype(int); j = x.astype(int); a = y - i; b = x - j
    return (f[i, j] * (1 - b) + f[i, j + 1] * b) * (1 - a) + (f[i + 1, j] * (1 - b) + f[i + 1, j + 1] * b) * a

def flow():
    n = 256; X, Y = np.meshgrid(np.arange(n), np.arange(n))
    def even(f): r = np.argsort(np.argsort(f.ravel())).reshape(f.shape) / f.size; return 0.55 * r + 0.45 * (f - f.min()) / np.ptp(f)   # as much dark as light
    def bent(f, a, k): return f[(Y + ((a - 0.5) * k).astype(int)) % n, (X + ((np.roll(a, 77, 1) - 0.5) * k).astype(int)) % n]   # folded over itself, still seamless
    a = fbm(n, 4, 301); b = fbm(n, 4, 419)
    save('flow.png', [even(bent(a, fbm(n, 3, 77, 3), 70)), even(1 - np.abs(2 * even(bent(b, fbm(n, 3, 91, 3), 90)) - 1)) ** 1.5, even(fbm(n, 3, 555, 3)), np.ones((n, n))])

def flame():
    W = 128; T = np.zeros((W, W)); u = np.zeros((W, W)); v = np.zeros((W, W)); Y, X = np.mgrid[0:W, 0:W].astype(float); shots = []; N = 190; dt = 1.0
    for s in range(N):
        k = 1.0 if s < N * 0.55 else max(0.0, 1 - (s - N * 0.55) / (N * 0.2))
        cx = 64 + 3 * np.sin(s * 0.13); src = np.exp(-(((X - cx) / 17) ** 2 + ((Y - 98) / 14) ** 2) ** 1.5) * (0.65 + 0.7 * noise(W, 10, s // 4))
        T = np.maximum(T, src * k * 1.15); v -= T * 0.055 * dt   # hot gas rises
        c = np.gradient(v, axis=1) - np.gradient(u, axis=0); gy, gx = np.gradient(np.abs(c)); L = np.hypot(gx, gy) + 1e-5; e = 0.42   # keep its curls
        u += e * gy / L * c; v -= e * gx / L * c; u += (noise(W, 7, 900 + s // 8) - 0.5) * 0.09 * (T > 0.05)
        d = (np.roll(u, -1, 1) - np.roll(u, 1, 1) + np.roll(v, -1, 0) - np.roll(v, 1, 0)) * 0.5; p = np.zeros_like(d)
        for _ in range(26): p = (np.roll(p, 1, 0) + np.roll(p, -1, 0) + np.roll(p, 1, 1) + np.roll(p, -1, 1) - d) * 0.25
        u -= (np.roll(p, -1, 1) - np.roll(p, 1, 1)) * 0.5; v -= (np.roll(p, -1, 0) - np.roll(p, 1, 0)) * 0.5
        bx = X - u * dt; by = Y - v * dt; u, v, T = samp(u, by, bx) * 0.988, samp(v, by, bx) * 0.988, samp(T, by, bx)
        T = np.clip(T - 0.0085 - 0.007 * (1 - np.clip(T, 0, 1)), 0, 1.3)
        if s >= 40 and (s - 40) % 9 == 8: shots.append(T.copy())
    sheet = np.zeros((512, 512, 4))
    for i, t in enumerate(shots[:16]):
        t = t * ss(0, 6, X) * ss(0, 6, 127 - X) * ss(0, 6, Y) * ss(127, 118, Y); t = t * (1.0 + 0.25 * i / 15)
        b = lambda a, w=0.03: ss(a - w, a + w, t)   # drawn in bands, like the rest of the game: a deep red skin, orange body, golden heart, pale core
        col = np.zeros((W, W, 3)) + np.array([0.72, 0.10, 0.02])
        for a, c in [(0.24, (1.0, 0.33, 0.03)), (0.42, (1.0, 0.62, 0.10)), (0.70, (1.0, 0.80, 0.24)), (1.02, (1.0, 0.94, 0.60))]: col = col + (np.array(c) - col) * b(a, 0.05)[..., None]
        y, x = (i // 4) * 128, (i % 4) * 128; sheet[y:y + 128, x:x + 128, :3] = col; sheet[y:y + 128, x:x + 128, 3] = ss(0.07, 0.17, t)
    save('flame.png', [sheet[..., i] for i in range(4)])

def puff():
    n = 256; out = np.zeros((512, 512, 4)); x, y = grid(n)
    for q in range(4):
        r = np.random.default_rng(40 + q); h = np.zeros((n, n)) - 1.0; wx = (fbm(n, 3, 70 + q) - 0.5) * 0.24; wy = (fbm(n, 3, 90 + q) - 0.5) * 0.24
        balls = [(0, 0, 0.5)] + [(np.cos(a) * d, np.sin(a) * d, s) for a, d, s in zip(np.arange(9) / 9 * 6.283 + r.random(9) * 0.6, 0.3 + r.random(9) * 0.17, 0.22 + r.random(9) * 0.16)]
        balls += [(cx + np.cos(a) * s, cy + np.sin(a) * s, s * (0.3 + 0.25 * r.random())) for cx, cy, s in balls[:] for a in r.random(4) * 6.283]
        for cx, cy, s in balls:
            d2 = ((x + wx - cx) ** 2 + (y + wy - cy) ** 2) / (s * s); z = np.where(d2 < 1, np.sqrt(np.maximum(0, 1 - d2)) * s + 0.25 * (0.55 - np.hypot(cx, cy)), -1); kk = 0.05
            m = np.clip(0.5 + 0.5 * (h - z) / kk, 0, 1); h = z * (1 - m) + h * m + kk * m * (1 - m)
        det = fbm(n, 5, 120 + q); hh = np.maximum(h, 0) + det * 0.09; gy, gx = np.gradient(hh, 2 / n); L = np.sqrt(gx * gx + gy * gy + 1.0)
        body = ss(-0.02, 0.10, h) * ss(0.99, 0.86, np.hypot(x, y)); ny, nx = -gy / L, -gx / L
        nz = np.clip(0.62 * fbm(n, 4, 150 + q) + 0.38 * (1 - np.clip(h / 0.62, 0, 1)), 0, 1)
        Y, X = (q // 2) * n, (q % 2) * n
        for i, c in enumerate([nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz, body]): out[Y:Y + n, X:X + n, i] = c
    save('puff.png', [out[..., i] for i in range(4)])

def polar(n): x, y = grid(n); return np.hypot(x, y), np.arctan2(y, x), x, y
def around(a, k, seed, n=256):   # noise that closes on itself round a circle
    r = np.random.default_rng(seed); g = r.random(k); u = (a / (2 * np.pi) % 1) * k; i = np.floor(u).astype(int) % k; f = u - np.floor(u); f = f * f * (3 - 2 * f); return g[i] * (1 - f) + g[(i + 1) % k] * f

def ring():
    n = 512; r, a, x, y = polar(n); w = 0.045 * (around(a, 11, 1) - 0.5) + 0.03 * (around(a, 37, 2) - 0.5) + 0.02 * (fbm(n, 8, 3) - 0.5)
    rr = r + w; lip = ss(0.80, 0.90, rr) * ss(0.955, 0.93, rr); streak = 0.45 * around(a, 90, 4) + 0.35 * around(a, 210, 5) + 0.2 * around(a, 33, 6)
    ln = 0.14 + 0.42 * around(a, 61, 7) ** 1.5; tail = np.clip((rr - (0.88 - ln)) / ln, 0, 1) ** 2.2 * ss(0.95, 0.9, rr) * ss(0.30, 0.72, streak); wash = 0.07 * ss(0.35, 0.9, rr) * ss(0.95, 0.88, rr)
    v = np.clip(lip * (0.10 + 0.95 * around(a, 23, 8)) + 0.95 * tail + wash, 0, 1); save('ring.png', [np.ones_like(v)] * 3 + [v])

def burst():   # the flash of a hit or a gun: a ragged ball of light with a few soft uneven tongues (it was a flat ten-pointed star)
    n = 128; r, a, x, y = polar(n); q = np.random.default_rng(31); w = a + (fbm(n, 4, 32) - 0.5) * 0.9 * ss(0.1, 0.9, r); v = np.zeros((n, n))
    t = 0.3
    while t < 6.5:
        L = 0.42 + 0.5 * q.random() ** 1.4; wd = 0.16 + 0.16 * q.random(); d = np.abs((w - t + np.pi) % (2 * np.pi) - np.pi) / wd
        v = np.maximum(v, np.exp(-d * d * (0.7 + 2.4 * r)) * np.clip(1 - r / L, 0, 1) ** 1.15 * (0.6 + 0.4 * q.random())); t += 0.45 + 0.5 * q.random()
    core = np.exp(-(r / 0.2) ** 2) + 0.42 * np.exp(-(r / 0.42) ** 2) * (0.6 + 0.8 * fbm(n, 6, 33)); v = np.clip(core + 0.95 * v, 0, 1) * ss(1.0, 0.8, r)
    save('burst.png', [np.ones_like(v)] * 3 + [v])

def seg_d(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay; t = np.clip(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy + 1e-9), 0, 1); return np.hypot(px - ax - t * dx, py - ay - t * dy), t
def cracks(n, seed, arms, wid, reach, fork=0.5, kink=0.5):
    r = np.random.default_rng(seed); x, y = grid(n); best = np.zeros((n, n)); lines = []
    def go(px, py, a, L, w, dep):
        m = max(2, int(L / 0.09))
        for i in range(m):
            a2 = a + (r.random() - 0.5) * kink * 2; qx, qy = px + np.cos(a2) * L / m, py + np.sin(a2) * L / m; w2 = w * (1 - (i + 1) / m * 0.85); lines.append((px, py, qx, qy, w * (1 - i / m * 0.85), w2)); px, py = qx, qy
            if dep < 2 and r.random() < fork * (0.8 if dep == 0 else 0.4): go(px, py, a + (1 if r.random() < 0.5 else -1) * (0.45 + r.random() * 0.7), L * (0.3 + 0.35 * r.random()) * (1 - i / m), w2 * 0.8, dep + 1)
    for i in range(arms): go(0, 0, i / arms * 6.283 + (r.random() - 0.5) * 0.7, reach * (0.65 + 0.35 * r.random()), wid, 0)
    core = np.zeros((n, n)); halo = np.zeros((n, n)); px = 2 / n
    for ax, ay, bx, by, w0, w1 in lines:
        d, t = seg_d(x, y, ax, ay, bx, by); w = w0 * (1 - t) + w1 * t; core = np.maximum(core, ss(w + px, w - px, d)); halo = np.maximum(halo, np.exp(-(d / (w * 3 + 0.02)) ** 2) * np.minimum(1, w / wid + 0.35))
    return core, halo

def atlas():
    n = 256; r, a, x, y = polar(n); edge = ss(0.98, 0.9, np.maximum(np.abs(x), np.abs(y))); A = np.zeros((1024, 1024, 3)); f = lambda c, s: fbm(n, c, s)
    def put(i, R, G, B): Y, X = (i // 4) * n, (i % 4) * n; A[Y:Y + n, X:X + n] = np.clip(np.stack([R, G, B], -1), 0, 1) * edge[..., None]
    # soot: a dense heart that feathers out in blown streaks, cracked earth showing through, embers in the cracks
    def soot(s, R0=0.62):
        ray = 0.5 * around(a, 41, s) + 0.3 * around(a, 97, s + 1) + 0.2 * around(a, 17, s + 2); rr = r + (f(5, s + 3) - 0.5) * 0.35; body = ss(R0, R0 * 0.35, rr)
        blown = ss(R0 * (0.75 + 0.75 * ray), R0 * 0.3, rr) * (0.35 + 0.65 * ss(0.35, 0.7, ray)); n1 = f(9, s + 5); c, h = cracks(n, s + 6, 7, 0.013, R0 * 1.05, 0.55, 0.6); em = ss(0.60, 0.74, f(22, s + 8)) * ss(R0, 0.1, rr)
        soot_ = np.clip(0.95 * body * (0.62 + 0.55 * n1) + 0.6 * blown * (0.5 + 0.7 * n1), 0, 1); return soot_, np.clip(c * 0.9 + h * 0.35 * body + em * 0.6 + 0.5 * ss(0.3, 0.0, rr) * n1, 0, 1), rr
    c, h = cracks(n, 5, 9, 0.022, 0.72, 0.3, 0.4); lip = ss(0.20, 0.33, r + (f(8, 6) - 0.5) * 0.22) * ss(0.62, 0.34, r + (f(8, 6) - 0.5) * 0.4)
    put(0, ss(0.34, 0.20, r + (f(9, 7) - 0.5) * 0.16) + 0.8 * c, ss(0.22, 0.05, r), lip * (0.5 + 0.8 * f(14, 8)))
    s, g, rr = soot(20); put(1, s, g, 0 * r)
    s, g, rr = soot(50, 0.5); th = around(a, 47, 60) * 0.6 + around(a, 19, 61) * 0.4; clod = ss(0.52, 0.66, f(16, 62)) * ss(0.95, 0.5, r) * ss(0.35, 0.5, r)
    rim = ss(0.36, 0.5, rr) * ss(0.56 + 0.36 * th, 0.5, rr); put(2, s, g * ss(0.6, 0.3, r), np.clip(rim * (0.55 + 0.6 * f(12, 63)) + clod * 0.8, 0, 1))
    c, h = cracks(n, 9, 8, 0.016, 0.92, 0.75, 0.75); put(3, np.clip(c + 0.55 * h * f(8, 64) + 0.5 * ss(0.3, 0.05, r), 0, 1), np.clip(c + h * 0.5, 0, 1), 0 * r)
    sw = a + 3.2 * np.log(r + 0.12); arm = 0.5 + 0.5 * np.cos(sw * 3 + (f(4, 65) - 0.5) * 3); arm2 = 0.5 + 0.5 * np.cos(sw * 9 + (f(6, 66) - 0.5) * 5); fal = ss(0.95, 0.35, r)
    put(4, np.clip((ss(0.35, 0.8, arm) * (0.6 + 0.4 * arm2) + ss(0.35, 0.1, r)) * fal, 0, 1), np.clip(ss(0.62, 0.95, arm) * (0.4 + 0.6 * arm2) * fal * ss(0.05, 0.25, r), 0, 1), 0 * r)
    def spill(k, thrown):   # a spill with fingers and flung drops, thrown more to one side than the other
        q = np.random.default_rng(12 + k); lean = 6.283 * q.random(); far = lambda t: 1 - thrown + thrown * (0.5 + 0.5 * np.cos(t - lean)) * 1.5
        bl = ss(0.03, -0.03, r - (0.27 + 0.1 * far(a)) - 0.24 * (around(a, 9 + 2 * k, 67 + 40 * k) - 0.5) - 0.12 * (around(a, 29 + k, 68 + 40 * k) - 0.5))
        for i in range(24):
            t = q.random() * 6.283; g = far(t); d0 = 0.2; d1 = min(0.86, (0.36 + 0.42 * q.random() ** 1.5) * (0.45 + 0.6 * g)); w = 0.012 + 0.03 * q.random(); d, u = seg_d(x, y, np.cos(t) * d0, np.sin(t) * d0, np.cos(t) * d1, np.sin(t) * d1); thin = d - w * (1 - 0.8 * u); bl = np.maximum(bl, ss(0.012, -0.012, np.minimum(thin, np.hypot(x - np.cos(t) * d1, y - np.sin(t) * d1) - w * 0.8)))
            t += 0.3 * (q.random() - 0.5); d2 = min(0.93, d1 + 0.05 + 0.16 * q.random() * g); bl = np.maximum(bl, ss(0.01, -0.01, np.hypot(x - np.cos(t) * d2, y - np.sin(t) * d2) - 0.026 * q.random() - 0.004))
        return bl * (0.86 + 0.14 * f(6, 69 + k)), bl * ss(0.6, 0.75, f(7, 70 + k)) * 0.6, 0 * r
    put(5, *spill(0, 0.55)); put(12, *spill(1, 0.95)); put(13, *spill(2, 0.8))
    def rime(k):   # frost creeping out through the grass: feathers that fork as they please over a patchy white bloom, no edge anywhere
        c, h = cracks(n, 171 + k, 11 + 2 * k, 0.011, 0.8, 0.95, 0.42); c2, _ = cracks(n, 191 + k, 17, 0.006, 0.6, 0.9, 0.6); fade = ss(0.92, 0.2, r + (f(4, 72 + k) - 0.5) * 0.9)
        bloom = fade * ss(0.36, 0.66, 0.6 * f(9, 73 + k) + 0.4 * f(30, 75 + k)); fr = np.clip(0.75 * c + 0.5 * c2 + 0.3 * h * f(24, 76 + k), 0, 1) * (0.25 + 0.75 * fade)
        return bloom * 0.35, fr * 0.6, np.clip(fr * 0.8 + bloom * 0.62 + 0.3 * ss(0.4, 0, r) * f(12, 77 + k), 0, 1)
    put(6, *rime(0)); put(14, *rime(1))
    c, h = cracks(n, 14, 7, 0.026, 0.92, 0.55, 0.45); put(7, c, 0.25 * h * c, np.clip(h * 0.75 * f(14, 74) * (1 - c), 0, 1))
    ex = ss(1, 0.86, np.abs(x)); wob = (f(6, 75) - 0.5) * 0.3; fur = ss(0.40, 0.12, np.abs(y + wob) / (0.55 + 0.45 * ex)) * ex; ln = f(26, 76); cr = np.abs(f(9, 77) - 0.5) * 2
    put(8, fur * (0.6 + 0.6 * ln), np.clip(ss(0.12, 0.0, np.abs(y + wob * 0.8)) * ex * (0.5 + 0.7 * ln) + fur * ss(0.14, 0.02, cr) * 0.8, 0, 1), np.clip(ss(0.35, 0.5, np.abs(y + wob)) * ss(0.85, 0.5, np.abs(y + wob)) * ex * ss(0.42, 0.62, f(15, 78)), 0, 1))
    c, h = cracks(n, 23, 6, 0.045, 0.95, 0.75, 0.55); put(9, np.clip(c + h * 0.9 * (0.6 + 0.6 * f(8, 79)) + ss(0.4, 0.15, r + (f(6, 80) - 0.5) * 0.3), 0, 1), np.clip(c * 0.95 + ss(0.24, 0.1, r + (f(6, 80) - 0.5) * 0.3) + 0.15 * h, 0, 1), 0 * r)
    R = 0 * r; G = 0 * r
    for i, (o, l) in enumerate([(-0.34, 0.80), (0.0, 0.95), (0.33, 0.78)]):
        yy = y - o - 0.10 * (x * x - 0.3) + 0.012 * (f(20, 81 + i) - 0.5); w = 0.055 * np.clip(1 - (np.abs(x + 0.05) / l) ** 2, 0, 1) ** 0.8; R = np.maximum(R, ss(w + 0.02, w * 0.6, np.abs(yy)) * (w > 0.004)); G = np.maximum(G, ss(w * 0.5 + 0.008, 0, np.abs(yy)) * (w > 0.004))
    put(10, R, G, np.clip(ss(0.5, 0.7, f(18, 85)) * 0.6 * ss(0.9, 0.5, r) * (1 - R), 0, 1) * ss(0.12, 0.05, np.minimum(np.abs(y), np.minimum(np.abs(y - .33), np.abs(y + .34)))))
    ra = r + (around(a, 21, 86) - 0.5) * 0.14 + (f(8, 87) - 0.5) * 0.14; st = around(a, 71, 88); rg = ss(0.38, 0.62, ra) * ss(0.96, 0.72 + 0.12 * st, ra)
    put(11, np.clip(rg * (0.55 + 0.6 * f(12, 89)) + 0.25 * ss(0.6, 0.2, r), 0, 1), np.clip(ss(0.05, 0.0, np.abs(ra - 0.7)) * (0.4 + 0.6 * st) + rg * ss(0.62, 0.75, f(20, 90)), 0, 1), 0 * r)
    Y, X = 0, 0; im = np.concatenate([A, np.ones((1024, 1024, 1))], -1); save('ground_atlas.png', [im[..., i] for i in range(4)])

def ink():
    n = 128; r, a, x, y = polar(n); q = np.random.default_rng(31); b = ss(0.03, -0.03, r - 0.34 - 0.17 * (around(a, 15, 1) - 0.5) - 0.12 * (around(a, 29, 2) - 0.5))
    for i in range(22):
        t = q.random() * 6.283; d1 = 0.4 + 0.45 * q.random() ** 1.4; w = 0.02 + 0.045 * q.random(); d, u = seg_d(x, y, np.cos(t) * 0.2, np.sin(t) * 0.2, np.cos(t) * d1, np.sin(t) * d1); b = np.maximum(b, ss(0.02, -0.02, np.minimum(d - w * (1 - 0.75 * u), np.hypot(x - np.cos(t) * d1, y - np.sin(t) * d1) - w * 0.7)))
        d2 = d1 + 0.12 * q.random() + 0.04; b = np.maximum(b, ss(0.02, -0.02, np.hypot(x - np.cos(t) * d2, y - np.sin(t) * d2) - 0.035 * q.random()))
    dry = 1 - 0.25 * ss(0.5, 0.8, fbm(n, 9, 3)); save('ink.png', [dry, dry, dry, b * ss(0.99, 0.93, r)])

def petal():
    n = 128; x, y = grid(n); t = np.clip((0.92 - y) / 1.84, 0, 1); w = 0.62 * np.sin(np.clip(t, 0, 1) ** 0.72 * 2.75) ** 0.85 * (t < 1); notch = np.hypot(x * 1.3, (y + 0.98) * 0.9) - 0.22
    b = ss(0.02, -0.02, np.abs(x) - np.nan_to_num(w)) * ss(-0.02, 0.02, notch) * ss(0.95, 0.9, np.abs(y)); vein = np.exp(-(x / 0.035) ** 2) * ss(0.9, -0.3, -y); fan = ss(0.80, 1.0, np.cos(np.arctan2(x, 1.1 - y) * 26)) * 0.10
    s = np.clip(0.70 + 0.32 * t ** 0.8 - 0.14 * vein - fan + 0.12 * (x > 0) * (1 - np.abs(x)), 0, 1); save('petal.png', [s, s * (0.86 + 0.14 * t), s * (0.9 + 0.1 * t), b])

def drop():
    n = 64; r, a, x, y = polar(n); b = ss(0.86, 0.74, r); rim = ss(0.35, 0.8, r); hi = ss(0.26, 0.14, np.hypot(x + 0.28, y + 0.32)); lo = ss(0.7, 0.2, np.hypot(x - 0.2, y - 0.38)) * 0.35
    v = np.clip(0.5 + 0.3 * rim + lo + hi, 0, 1); save('drop.png', [v, v, v, b * (0.55 + 0.45 * np.maximum(rim, hi))])

def coin():   # the relief on a coin's face: a cog round the hole and four characters, "karakuri tsuho" (clockwork, current treasure)
    from PIL import ImageDraw, ImageFont, ImageFilter
    n = 1024; r, a, x, y = polar(n); im = Image.new('L', (n, n), 0); d = ImageDraw.Draw(im); ft = ImageFont.truetype(FONT, 190)
    for ch, cx, cy in [('絡', 0, -0.56), ('繰', 0, 0.56), ('通', 0.56, 0), ('宝', -0.56, 0)]: d.text(((cx + 1) * n / 2, (cy + 1) * n / 2), ch, font=ft, fill=255, anchor='mm', stroke_width=5, stroke_fill=255)
    h = np.asarray(im.filter(ImageFilter.GaussianBlur(5)), float) / 255; sq = np.maximum(np.abs(x), np.abs(y)); t = np.abs(((a + np.pi / 4) / (np.pi / 2) + 0.5) % 1 - 0.5)   # a tooth on each diagonal
    h = np.maximum(h, ss(0.16, 0.13, np.abs(((a - np.pi / 4) / (np.pi / 2) + 0.5) % 1 - 0.5) * r * 1.6) * ss(0.40, 0.43, r) * ss(0.76, 0.73, r) * 0.75)
    h = h + 0.05 * fbm(n, 12, 5); g = np.asarray(Image.fromarray((np.clip(h, 0, 1.2) * 200).astype(np.uint8)).resize((256, 256), Image.LANCZOS), float) / 200; gy, gx = np.gradient(g, 1 / 26)
    save('coin.png', [np.clip(gx * 0.25 + 0.5, 0, 1), np.clip(gy * 0.25 + 0.5, 0, 1), np.clip(g * 0.75 + 0.3, 0, 1), np.ones((256, 256))])

if __name__ == '__main__':
    for k in (sys.argv[1:] or ['flame', 'puff', 'ring', 'burst', 'atlas', 'ink', 'petal', 'drop']): globals()[k]()
