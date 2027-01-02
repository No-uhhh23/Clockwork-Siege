"""The weapons' engravings: assets/fx/arms_engrave.png, twenty-four bands that tile along u (shaders/ks_arms.tres, rows = 24).
Bands 0-7 are the Dragon Launchers' (dragon_tex.py); then 8 wood grain, 9 folded steel, 10 wicker, 11 hammered iron, 12 hemp leaf, 13 waves,
14 wound cord, 15 storm (clouds and lightning), 16 circuit, 17 feather, 18 hide with a seam, 19 gears,
20 a blade's temper line (ink = how hard: v is the blade's height, spine 0 to edge 1), 21 a dragon, tail to head along u, 22 ray skin, 23 bark.
usage: python3 tools/models/weapon_tex.py assets/fx"""
import sys, os
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'dragon_tex.py')).read().split('out = np.zeros')[0])
rng = np.random.default_rng(23)

def noise(su, sv):
    """smooth noise, about -1..1, tiling both ways; su, sv = size of its blots in texels"""
    fy = np.fft.fftfreq(H)[:, None]; fx = np.fft.rfftfreq(W)[None]
    a = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((H, W))) * np.exp(-2 * math.pi ** 2 * ((su * fx) ** 2 + (sv * fy) ** 2)), (H, W))
    return np.clip(a / a.std() / 2, -1.3, 1.3)
v = y / H

# 8 wood: long growth rings that wander, fine pores along them
f = v * 9 + noise(260, 30) * 1.5 + noise(90, 14) * 0.25; r = f % 1; ring = np.where(r < 0.8, r / 0.8, (1 - r) / 0.2) ** 2.2
pore = np.clip(noise(26, 0.9) * 1.6 - 0.75, 0, 1); fine = noise(70, 1.3)
bands.append((-pore * 0.9 - ring * 0.35 + fine * 0.14, np.clip(ring * 0.62 + pore * 0.55 + fine * 0.12 + 0.1, 0, 1)))

# 9 folded steel: watered lines
f = v * 7 + noise(120, 26) * 1.9 + noise(36, 12) * 0.5; k = (0.5 + 0.5 * np.sin(f * math.tau)) ** 2.2; k = np.clip(k * (0.75 + 0.35 * noise(50, 20)), 0, 1)
bands.append((-k * 0.16 + noise(1.5, 1.5) * 0.03, k * 0.75))

# 10 wicker: flat splints over and under round ribs
c, d = W / 32, H / 4; i = np.floor(x / c); j = np.floor(y / d); a = (x / c) % 1 - 0.5; b = (y / d) % 1 - 0.5; over = (i + j) % 2 == 0
lay = np.sqrt(np.clip(1 - (2 * b / 0.94) ** 2, 0, 1)) ** 0.6 * (0.55 + 0.45 * np.cos(a * math.pi)); rib = np.sqrt(np.clip(1 - (2 * a / 0.8) ** 2, 0, 1)) ** 0.6 * (0.55 + 0.45 * np.cos(b * math.pi))
h = np.where(over, lay * 2.3, rib * 2.1); st = np.where(over, noise(30, 1.1), noise(1.1, 30)) * 0.14
bands.append((blur(h + st * (h > 0.3), 1.0), np.clip(blur(np.clip(1 - h / 1.0, 0, 1), 1.2) + np.abs(st) * 0.8, 0, 1)))

# 11 hammered iron: dents side by side, pits of rust
pts = np.stack([rng.uniform(0, W, 430), rng.uniform(0, H, 430)], 1); best = np.full((H, W), 1e9); sec = best.copy()
for px_, py_ in pts:
    dx = np.abs(x - px_); dx = np.minimum(dx, W - dx); dd = np.hypot(dx, y - py_); sec = np.where(dd < best, best, np.minimum(sec, dd)); best = np.minimum(best, dd)
edge = np.exp(-((sec - best) / 5) ** 2); pit = np.clip(noise(2.2, 2.2) * 2 - 1.5, 0, 1)
bands.append((blur((best / 24) ** 2 * 0.9, 2) - pit * 0.5, np.clip(edge * 0.25 + pit * 0.7 + noise(30, 30) * 0.15, 0, 1)))

# 12 hemp leaf
p = Pen(); border(p, 10, 5, 22, 2.5); n = 16; a = W / n; hh = (H - 60) / 2
for r in range(2):
    for i in range(-1, n + 1):
        o = (r % 2) * a / 2; y0 = 30 + r * hh; A, B, C_ = (i * a + o, y0 + hh), ((i + 1) * a + o, y0 + hh), ((i + 0.5) * a + o, y0); D = ((i + 1.5) * a + o, y0)
        for tri in ((A, B, C_), (B, C_, D)):
            m_ = tuple(sum(q[z] for q in tri) / 3 for z in (0, 1))
            for z in range(3): p.line([tri[z], tri[(z + 1) % 3]], 4.5); p.line([tri[z], m_], 4.5)
g = p.get(); bands.append((-blur(g, 1.5), blur(g, 0.9)))

# 13 waves, ring in ring
n, rows = 20, 5; d = W / n; rh = H / rows; h = np.zeros((H, W)); ink = h.copy(); done = np.zeros((H, W), bool)
for r in range(rows + 2, -3, -1):
    off = (r % 2) * d / 2; cx = np.floor((x - off) / d) * d + off + d / 2; rr = np.hypot(x - cx, y - (r + 1) * rh) / (d / 2); ins = (rr < 1) & (y <= (r + 1) * rh + 1) & ~done
    q = sum(np.exp(-((rr - t) / 0.05) ** 2) for t in (0.95, 0.72, 0.49, 0.26)); h[ins] = (1 - rr[ins]) * 0.4; ink[ins] = np.clip(q[ins], 0, 1); done |= ins
bands.append((blur(h - ink * 0.9, 1.0), blur(ink, 0.8)))

# 14 wound cord: each turn a thread of its own twist
a = (x / W * 48) % 1; i = np.floor(x / W * 48); h = np.sqrt(np.clip(1 - (2 * a - 1) ** 2, 0, 1)); tw = np.sin((y / 9 + a * 2.5) * math.tau) * 0.16 * h
bands.append((blur(h * 2.8 + tw, 1.1), np.clip(blur((h < 0.45).astype(float), 1.5) + np.abs(tw) * 1.1, 0, 1)))

# 15 storm: clouds that curl, lightning between them
p = Pen(); border(p, 10, 5); c = W / 5
for i in range(5):
    X = i * c; f = 1 if i % 2 == 0 else -1; yy = lambda q: H / 2 + f * q
    for (cx, cy, r, tr, a0, sg) in ((70, 50, 44, 1.5, 2.9, 1), (136, 70, 30, 1.3, 3.2, 1), (20, 76, 26, 1.2, 2.6, 1), (196, 84, 20, 1.1, 3.0, 1)):
        s = [(u_, yy(w_ + cy)) for u_, w_ in spiral(X + cx, 0, r, tr, a0, sg)]; p.line(s, 8 * r / 44 + 2.5, 2.5); p.dot(*s[-1], 2 + r / 12)
    z = [(X + 214, yy(-100)), (X + 250, yy(-46)), (X + 226, yy(-38)), (X + 282, yy(22)), (X + 254, yy(30)), (X + 320, yy(104))]; p.line(z, 13, 3)
    for q0, q1, q2 in ((1, 46, 30), (3, 54, 34), (2, -44, 26)): p.line([z[q0], (z[q0][0] + q1 * 0.5, z[q0][1] + f * q2 * 0.3), (z[q0][0] + q1 * 0.6, z[q0][1] + f * q2), (z[q0][0] + q1, z[q0][1] + f * q2 * 1.5)], 5, 1)
    p.line([(X + q, yy(w_)) for q, w_ in bez((90, -60), (150, -96), (190, -30), (300, -84))], 7, 1.5); p.line([(X + q, yy(w_)) for q, w_ in bez((300, -20), (350, -60), (380, 0), (440, -40))], 6, 1.5)
g = p.get(); bands.append((-blur(g, 1.6), blur(g, 0.9)))

# 16 circuit: traces that step at forty-five degrees, pads at their ends
p = Pen()
for i in range(46):
    X = rng.uniform(0, W); Y = 26 + (i * 5 % 12) * 18.5; s = [(X, Y)]
    for k in range(rng.integers(2, 5)):
        L = rng.uniform(40, 170); s.append((s[-1][0] + L, s[-1][1])); dy = rng.choice([-37, -18.5, 18.5, 37]); dy = dy if 20 < s[-1][1] + dy < H - 20 else -dy; s.append((s[-1][0] + abs(dy), s[-1][1] + dy))
    w_ = rng.choice([4, 4, 6]); p.line(s, w_); p.dot(*s[0], 8); p.dot(*s[-1], 8)
for Y in (8, H - 8): p.line([(0, Y), (W, Y)], 6)
g = p.get(); bands.append((-blur(g, 1.2) * 0.8, blur(g, 0.8)))

# 17 feather: barbs that run out and back from the quill, a split here and there, hawk's bars in the ink
e = np.abs(v - 0.5) * 2; q = x / W * 150 - e * 14; barb = np.abs((q % 1) - 0.5) * 2; clump = np.sin(q / 7 * math.tau / 3) * 0.5; quill = np.exp(-(e / 0.05) ** 2)
bars = np.clip(np.sin((x / W * 9 - e * 0.5) * math.tau) * 4 - 1.5 + noise(16, 16), 0, 1)
bands.append((-barb * 0.7 + clump * 0.4 + quill * 2.5, np.clip(bars * 0.85 + barb * 0.12, 0, 1) * (1 - quill)))

# 18 hide: a fine grain, a stitched seam near each edge
g = np.clip(noise(4, 4) * 0.8, -1, 1) + noise(1.6, 1.6) * 0.35 + noise(40, 40) * 0.3; p = Pen()
for i in range(64):
    for Y in (26, H - 26): p.line([(i * 32 + 5, Y), (i * 32 + 25, Y)], 8)
s = p.get(); gro = np.exp(-((y - 26) / 9) ** 2) + np.exp(-((y - H + 26) / 9) ** 2); bands.append((blur(g * 0.5, 0.8) - gro * 0.9 + blur(s, 1.6) * 2.2, np.clip(gro * 0.55 + np.clip(-g, 0, 1) * 0.3 - s, 0, 1)))

# 19 gears: wheels in mesh, chased in the plate
p = Pen(); border(p, 8, 5); n = 8
for i in range(n):
    X = (i + 0.5) * W / n; R = 92 if i % 2 == 0 else 62; T = 24 if i % 2 == 0 else 16; Y = H / 2 + (0 if i % 2 == 0 else 22); s = []
    for k in range(T * 4 + 1): a = k * math.tau / (T * 4) + 0.03; r_ = R if k % 4 in (0, 1) else R - 13; s.append((X + math.cos(a) * r_, Y + math.sin(a) * r_))
    p.line(s, 5); p.line([(X + math.cos(t) * R * 0.62, Y + math.sin(t) * R * 0.62) for t in np.linspace(0, math.tau, 60)], 4); p.line([(X + math.cos(t) * R * 0.2, Y + math.sin(t) * R * 0.2) for t in np.linspace(0, math.tau, 30)], 5)
    for k in range(5): a = k * math.tau / 5; p.line([(X + math.cos(a) * R * 0.2, Y + math.sin(a) * R * 0.2), (X + math.cos(a) * R * 0.62, Y + math.sin(a) * R * 0.62)], 7)
g = p.get(); bands.append((-blur(g, 1.6), blur(g, 0.9)))

# 20 temper line: crests like clove buds over a slow swell, mist above it, grains of light along it
U = x / W * math.tau; sw = 0.035 * np.sin(U * 2 + 1) + 0.022 * np.sin(U * 5 + 2.1); bud = np.zeros_like(x); xs = 0.0; r2 = np.random.default_rng(5); cs = []
while xs < W - 20: d = r2.uniform(44, 96); cs.append((xs + d / 2, d * 0.62, r2.uniform(0.07, 0.15))); xs += d
for cx, wd, hh in cs: dd = np.abs(x - cx); dd = np.minimum(dd, W - dd); bud = np.maximum(bud, hh * np.sqrt(np.clip(1 - (dd / wd) ** 2, 0, 1)))
line = 0.735 + sw - bud; d = v - line; grain = np.clip(noise(1.2, 1.2), 0, 1); st = np.clip(noise(40, 1.4), -1, 1)
hard = 1 / (1 + np.exp(-d / 0.008)); mist = np.exp(-np.clip(-d, 0, 1) / 0.05) * (0.42 + 0.2 * st) * (1 - hard); core = np.exp(-(np.clip(d, 0, 1) / 0.05) ** 2) * hard
bands.append((noise(60, 1.1) * 0.05, np.clip(hard * (0.72 + 0.10 * st) + mist + core * 0.26 + grain * np.exp(-(d / 0.05) ** 2) * 0.35, 0, 1)))

# 21 dragon: gold body with its scales cut out of it, mane, claws, a pearl before its jaws, curls of cloud
p = Pen(); cut = Pen(); m = H / 2; path = lambda q: (70 + q * 1560, m + math.sin(q * 5.2 * math.pi + 0.5) * 62 * (0.55 + 0.45 * math.sin(math.pi * min(q * 1.25, 1))))
pts = [path(q) for q in np.linspace(0, 1, 420)]; wid = lambda q: 3 + 27 * math.sin(math.pi * min(1, 0.06 + q * 0.62)) ** 0.9 * (1 - 0.25 * max(0, q - 0.8) / 0.2)
def nrm(i): a, b = pts[max(0, i - 1)], pts[min(419, i + 1)]; l = math.hypot(b[0] - a[0], b[1] - a[1]); return (b[0] - a[0]) / l, (b[1] - a[1]) / l
for i in range(0, 420, 8):   # fins along the back
    q = i / 419; tx, ty = nrm(i); w_ = wid(q); X, Y = pts[i]; L = 12 + 12 * math.sin(math.pi * q); p.poly([(X + ty * w_ * 0.8 + tx * 7, Y - tx * w_ * 0.8 + ty * 7), (X + ty * w_ * 0.8 - tx * 7, Y - tx * w_ * 0.8 - ty * 7), (X + ty * (w_ + L) - tx * 15, Y - tx * (w_ + L) - ty * 15)])
for i, (X, Y) in enumerate(pts): p.dot(X, Y, wid(i / 419))
for i in range(12, 414, 5):   # scales in rows, belly plates below
    q = i / 419; tx, ty = nrm(i); w_ = wid(q); X, Y = pts[i]
    if w_ < 7: continue
    for k, o in enumerate((-0.72, -0.24, 0.24)):
        o += 0.12 if (i // 5) % 2 else -0.12; cx, cy = X + ty * w_ * -o * -1, Y - tx * w_ * -o * -1; r = w_ * 0.25; a0 = math.atan2(ty, tx)
        cut.line([(cx + math.cos(a0 + t) * r, cy + math.sin(a0 + t) * r) for t in np.linspace(-1.35, 1.35, 7)], 2.2, 2.2)
    cut.line([(X - ty * w_ * 0.60, Y + tx * w_ * 0.60), (X - ty * w_ * 1.0 + tx * 3, Y + tx * w_ * 1.0 + ty * 3)], 2.4)
for i0, s in ((120, 1), (160, -1), (285, 1), (325, -1)):   # legs: thigh, shin, four claws
    X, Y = pts[i0]; tx, ty = nrm(i0); w_ = wid(i0 / 419); s2 = 1 if Y < m else -1; kx, ky = X + 34, Y + s2 * (w_ + 16); fx, fy = X + 74 * 1.0, Y + s2 * (w_ + 30); fy = min(max(fy, 22), H - 22)
    p.line([(X, Y), (kx, ky)], 26, 15); p.line([(kx, ky), (fx, fy)], 14, 10)
    for a in (-0.9, -0.3, 0.3, 0.9): p.line([(fx, fy), (fx + math.cos(a) * 15, fy + math.sin(a) * 15), (fx + math.cos(a + 0.35 * s2) * 27, fy + math.sin(a + 0.35 * s2) * 27)], 7, 1)
    p.line([(kx - 6, ky), (kx - 26, ky - s2 * 2), (kx - 44, ky + s2 * 8)], 9, 1)
X, Y = pts[-1]; hx = X + 26   # the head: brow, snout, open jaws
p.poly([(X - 20, Y - 27), (hx, Y - 33), (hx + 30, Y - 21), (hx + 74, Y - 23), (hx + 92, Y - 12), (hx + 88, Y - 3), (hx + 58, Y + 2), (hx + 34, Y + 6), (hx + 70, Y + 16), (hx + 66, Y + 26), (hx + 30, Y + 27), (X - 16, Y + 28)])
for t in (44, 56, 68, 78): p.poly([(hx + t, Y), (hx + t + 8, Y), (hx + t + 4, Y + 11)])
for t in (42, 54): p.poly([(hx + t, Y + 14), (hx + t + 8, Y + 15), (hx + t + 4, Y + 5)])
cut.dot(hx + 24, Y - 16, 6); cut.line([(hx + 10, Y - 24), (hx + 36, Y - 14)], 4, 2); cut.dot(hx + 82, Y - 14, 3); cut.line([(hx - 2, Y + 8), (hx + 30, Y + 7)], 3.5); p.dot(hx + 25, Y - 16, 2.5)
for dy, a in ((-30, -0.5), (-26, -0.25)): p.line(bez((hx - 2, Y + dy), (hx - 30, Y + dy - 22), (hx - 62, Y + dy - 26), (hx - 92, Y + dy - 8 + a * 30)), 11, 1.5)   # horns
for k in range(9): a = 2.2 + k * 0.24; p.line(bez((X - 8, Y + math.sin(a) * 18), (X - 40, Y + math.sin(a) * 52), (X - 66 - k % 3 * 10, Y + math.sin(a) * 50 + 10), (X - 104 + k % 2 * 18, Y + math.sin(a) * 78)), 9, 1)   # mane
for s in (-1, 1): p.line(bez((hx + 84, Y - 8), (hx + 124, Y + s * 40 - 10), (hx + 70, Y + s * 76), (hx + 128, Y + s * 92)), 5, 1.2)   # whiskers
bx = 1930; p.dot(bx, m, 25); cut.line([(bx + math.cos(t) * 17, m + math.sin(t) * 17) for t in np.linspace(0.3, 5.4, 30)], 3); cut.line(spiral(bx, m, 11, 1.2, 0), 3, 1.5)
for a in np.linspace(0, math.tau, 7)[:-1]: p.line([(bx + math.cos(a) * 31, m + math.sin(a) * 31), (bx + math.cos(a + 0.3) * 44, m + math.sin(a + 0.3) * 44), (bx + math.cos(a + 0.8) * 52, m + math.sin(a + 0.8) * 52)], 8, 1)
for q, s in ((0.1, 1), (0.235, -1), (0.43, 1), (0.60, -1), (0.79, 1)):   # cloud curls in the hollows
    X, Y = path(q); Y = m + (72 if Y < m else -72); p.line(spiral(X + 30, Y, 24, 1.3, 3, s), 6, 2); p.line(spiral(X + 70, Y + s * 6, 16, 1.2, 3, s), 5, 2); p.line([(X - 40, Y + 10 * s), (X + 8, Y + 14 * s), (X + 90, Y + 20 * s)], 5, 1)
border(p, 7, 4, 7, 4); g = p.get(); k = cut.get(); g = np.clip(g - k, 0, 1)
bands.append((blur(g, 1.3) * 1.1, blur(g, 0.7)))

# 22 ray skin: round beads packed close, a row of great ones here and there
gx = 74; rows_ = 11; best = np.full((H, W), 9.0)
for j in range(-1, rows_ + 1):
    for i in range(gx):
        cx = (i + (j % 2) * 0.5 + rng.uniform(-0.12, 0.12)) * W / gx; cy = (j + 0.5 + rng.uniform(-0.12, 0.12)) * H / rows_; r = rng.uniform(10.5, 14.5) * (1.28 if j == 5 and i % 3 == 0 else 1)
        dd = np.abs(x - cx); dd = np.minimum(dd, W - dd); best = np.minimum(best, np.hypot(dd, y - cy) / r)
h = np.sqrt(np.clip(1 - best ** 2, 0, 1)); bands.append((blur(h * 2.6, 0.9), np.clip(blur((best > 0.9).astype(float), 1.1), 0, 1)))

# 23 bark: long plates with deep cracks between them, pores across
f = noise(170, 11) * 1.3 + noise(60, 5) * 0.7; cr = np.exp(-(np.abs(f) / 0.10) ** 1.2); f2 = noise(90, 6) + noise(24, 3) * 0.4; cr2 = np.exp(-(np.abs(f2) / 0.05)) * 0.6; c = np.clip(np.maximum(cr, cr2), 0, 1); po = np.clip(noise(3, 11) * 1.7 - 1.2, 0, 1)
bands.append((-blur(c, 1.6) * 2.4 + noise(30, 3) * 0.5 + noise(5, 2) * 0.25 - po * 0.5, np.clip(c * 0.95 + po * 0.4 + np.clip(-noise(40, 4), 0, 1) * 0.2, 0, 1)))

n = len(bands); out = np.zeros((H * n, W, 4))
for i, (h, k) in enumerate(bands):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); hp = np.pad(h, ((1, 1), (0, 0)), 'edge'); gy = hp[2:] - hp[:-2]; K = 0.55
    out[i * H:(i + 1) * H] = np.dstack([0.5 - gx * K, 0.5 - gy * K, k, 0.5 + h * 0.2])
out[..., 3] = np.clip(out[..., 3], 0.02, 1)
Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA').save(sys.argv[1] + '/arms_engrave.png', optimize=True)
