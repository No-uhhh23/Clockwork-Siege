"""The Dragon Launchers' engravings: assets/fx/dragon_engrave.png, eight bands that tile along u, used by shaders/ks_dragon.gdshader.
RG = slope of the relief, B = ink (what lies in the groove: patina on gold, gold leaf on red lacquer), A = height (0.5 = the plain surface).
Band 0 key fret, 1 vine scroll, 2 flame clouds (the gold in the red), 3 small scales, 4 rope, 5 studs and hatching, 6 silk wrap, 7 eight dragon scales.
usage: python3 tools/models/dragon_tex.py assets/fx"""
import sys, math, numpy as np
from PIL import Image, ImageDraw
W, H, S = 2048, 256, 2
rng = np.random.default_rng(11)

def blur(a, s):
    """gaussian; wraps along u, holds the edge along v"""
    p = 24; b = np.pad(a, ((p, p), (0, 0)), 'edge')
    fy = np.fft.fftfreq(b.shape[0])[:, None]; fx = np.fft.rfftfreq(b.shape[1])[None]
    return np.fft.irfft2(np.fft.rfft2(b) * np.exp(-2 * (math.pi * s) ** 2 * (fx * fx + fy * fy)), b.shape)[p:-p]

class Pen:
    def __init__(s): s.im = Image.new('L', (W * S, H * S), 0); s.d = ImageDraw.Draw(s.im)
    def line(s, pts, w0, w1=None):
        """a stroke whose width runs from w0 to w1 (a graver's cut)"""
        w1 = w0 if w1 is None else w1; n = len(pts)
        for o in (-W, 0, W):
            for i in range(n - 1):
                (ax, ay), (bx, by) = pts[i], pts[i + 1]; k = max(1, int(math.hypot(bx - ax, by - ay) / 1.2))
                for j in range(k + 1):
                    t = j / k; r = (w0 + (w1 - w0) * (i + t) / (n - 1)) / 2 * S; x = (ax + (bx - ax) * t + o) * S; y = (ay + (by - ay) * t) * S
                    if -9 < x < W * S + 9: s.d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    def poly(s, pts, f=255):
        for o in (-W, 0, W): s.d.polygon([((x + o) * S, y * S) for x, y in pts], fill=f)
    def dot(s, x, y, r, f=255):
        for o in (-W, 0, W): s.d.ellipse(((x + o - r) * S, (y - r) * S, (x + o + r) * S, (y + r) * S), fill=f)
    def get(s): return np.asarray(s.im.resize((W, H), Image.LANCZOS)).astype(float) / 255

def spiral(cx, cy, r, turns, a0, sg=1, n=70, r1=0.1):
    return [(cx + math.cos(a0 + sg * t * turns * math.tau) * r * (1 - (1 - r1) * t ** 0.85), cy + math.sin(a0 + sg * t * turns * math.tau) * r * (1 - (1 - r1) * t ** 0.85)) for t in np.linspace(0, 1, n)]
def bez(a, b, c, d, n=30):
    return [tuple((1 - t) ** 3 * a[i] + 3 * (1 - t) ** 2 * t * b[i] + 3 * (1 - t) * t * t * c[i] + t ** 3 * d[i] for i in (0, 1)) for t in np.linspace(0, 1, n)]
def leaf(p, x, y, a, L, w):
    pts = [(x + math.cos(a) * L * t - math.sin(a) * w * s * math.sin(math.pi * t ** 0.8), y + math.sin(a) * L * t + math.cos(a) * w * s * math.sin(math.pi * t ** 0.8)) for s, T in ((1, np.linspace(0, 1, 12)), (-1, np.linspace(1, 0, 12))) for t in T]
    p.poly(pts)
def border(p, m=14, w=5, m2=28, w2=2.5):
    for y in (m, H - m): p.line([(0, y), (W, y)], w)
    for y in (m2, H - m2): p.line([(0, y), (W, y)], w2)

y, x = np.mgrid[0:H, 0:W].astype(float)
bands = []   # (height, ink)

# 0 key fret: interlocking square spirals between two rules
p = Pen(); border(p, 12, 6, 30, 3); c = W / 16; t0, t1 = 52, H - 52; u = (t1 - t0) / 6
for i in range(16):
    X = i * c; q = c / 8
    a = [(X, t1), (X, t0), (X + 6.6 * q, t0), (X + 6.6 * q, t1 - u), (X + 2 * q, t1 - u), (X + 2 * q, t0 + 2 * u), (X + 4.5 * q, t0 + 2 * u), (X + 4.5 * q, t1 - 2.4 * u)]
    p.line(a, 8); p.line([(X, t1), (X + c, t1)], 8)
g = p.get(); bands.append((-blur(g, 1.6), blur(g, 1.0)))

# 1 vine scroll: a running wave, each hollow filled with a curled tendril and leaves
p = Pen(); border(p); c = W / 6; m = H / 2
wave = [(X, m + math.sin(X / c * math.pi) * 60) for X in np.linspace(0, W, 500)]
p.line(wave, 9)
for i in range(6):
    sg = 1 if i % 2 == 0 else -1; cx = (i + 0.5) * c; cy = m - sg * 10
    s = spiral(cx, cy, 76, 1.75, math.pi * (0.5 if sg > 0 else -0.5) + 1.1 * sg, -sg); p.line(s, 8, 3.5); p.dot(*s[-1], 8)
    for k, aa in ((10, 0.9), (20, -0.9), (31, 0.8), (42, -0.7)):
        dx, dy = s[k + 1][0] - s[k][0], s[k + 1][1] - s[k][1]; leaf(p, *s[k], math.atan2(dy, dx) + aa, 25 - k * 0.25, 6)
    for dx in (-0.36, 0.36):
        X = cx + dx * c; Y = m + math.sin(X / c * math.pi) * 60; s2 = spiral(X + 10 * np.sign(dx), Y - sg * -40, 22, 1.1, math.pi * (0.5 if sg < 0 else -0.5), sg * (1 if dx > 0 else -1), 40); p.line(s2, 5, 2.5)
        leaf(p, X, Y, sg * 0.9 if dx < 0 else math.pi - sg * 0.9, 24, 6)
    for a in np.linspace(-0.5, 0.5, 5): leaf(p, cx + c / 2, m + sg * 4, (math.pi / 2) * sg + a * 1.9, 34 - abs(a) * 20, 4.5)
g = p.get(); stip = np.zeros((H, W)); sx = rng.integers(0, W, 9000); sy = rng.integers(32, H - 32, 9000); stip[sy, sx] = 1
far = np.clip(1 - blur(g, 5) * 6, 0, 1); stip = np.clip(blur(stip, 1.2) * 5, 0, 1) * far   # a matted ground round the vines
bands.append((-blur(g, 1.8) - stip * 0.35, np.clip(blur(g, 1.0) + stip * 0.4, 0, 1)))

# 2 flame clouds: gold leaf laid in the lacquer
p = Pen(); c = W / 4
for i in range(4):
    X = i * c; f = 1 if i % 2 == 0 else -1; yy = lambda v: H / 2 + f * v
    for (cx, cy, r, tr, a0, sg) in ((100, 26, 54, 1.5, 2.9, 1), (190, -22, 42, 1.4, 3.3, 1), (268, 30, 34, 1.3, 2.9, 1), (334, -14, 25, 1.2, 3.3, 1), (30, -50, 24, 1.2, 2.6, 1), (386, 34, 17, 1.1, 3.0, 1)):
        s = spiral(X + cx, 0, r, tr, a0, sg); s = [(a, yy(b + cy)) for a, b in s]; p.line(s, 9 * r / 54 + 3, 3); p.dot(*s[-1], 2.5 + r / 14)
    for (a, b, cc, d, w) in (((46, 30), (70, -60), (150, -96), (250, -92), 11), ((148, -26), (200, -84), (280, -80), (372, -76), 9), ((234, 26), (270, -30), (340, -52), (440, -44), 9), ((58, 62), (130, 110), (230, 92), (320, 96), 10), ((240, 50), (300, 84), (370, 70), (470, 74), 8), ((309, -14), (350, -44), (400, -8), (490, -6), 7)):
        p.line([(X + q, yy(v)) for q, v in bez(a, b, cc, d)], w, 1.2)
g = p.get(); bands.append((blur(g, 2.2) * 0.9, np.clip(blur(g, 0.8) * 1.15, 0, 1)))

# 3 small scales in rows, each with three rings
def scales(n, rows):
    d = W / n; rh = H / rows; h = np.zeros((H, W)); ink = np.zeros((H, W)); done = np.zeros((H, W), bool)
    for r in range(-2, rows + 2):   # later rows lie below the earlier ones
        off = (r % 2) * d / 2; cx = np.floor((x - off) / d) * d + off + d / 2; rr = np.hypot((x - cx) / (d / 2), (y - r * rh) / (rh * 1.95)); inside = (rr < 1) & (y >= r * rh - 1) & ~done
        h[inside] = (0.25 + 0.75 * rr[inside] ** 2.2); ring = np.exp(-((rr - 0.9) / 0.05) ** 2) + 0.7 * np.exp(-((rr - 0.7) / 0.045) ** 2) + 0.6 * np.exp(-((rr - 0.5) / 0.045) ** 2); ink[inside] = np.clip(ring[inside], 0, 1); done |= inside
    return h, ink
h, k = scales(48, 6); bands.append((blur(h * 1.3 - k * 0.5, 1.0), blur(k * 0.8, 0.8)))

# 4 rope
a = (x / W * 40 + y / H * 1.0) % 1; h = np.sqrt(np.clip(1 - (2 * a - 1) ** 2, 0, 1)); fine = 0.12 * np.sin((x / W * 40 + y / H) * math.tau * 5); bands.append((blur(h * 2.6 + fine, 1.4), blur((h < 0.42).astype(float), 1.4)))

# 5 studs between rules, hatching outside them
p = Pen(); n = 32
for y0 in (70, H - 70): p.line([(0, y0), (W, y0)], 5)
for i in range(128):
    X = i * W / 128
    for a, b in ((16, 60), (H - 60, H - 16)): p.line([(X, a), (X + 10, b)], 3, 1.5)
g = p.get(); stud = np.zeros((H, W)); cxx = (np.floor(x / (W / n)) + 0.5) * W / n; r = np.hypot(x - cxx, y - H / 2) / 27; stud = np.sqrt(np.clip(1 - r * r, 0, 1)); ring = np.exp(-((r - 1.2) / 0.13) ** 2)
bands.append((-blur(g, 1.5) + blur(stud * 2.4, 1.2) - ring * 0.7, np.clip(blur(g, 1) + ring, 0, 1)))

# 6 silk wrap: crossing flat braids, diamonds of ray skin between them
u = x / W * 12; v = y / H * 2; d1 = np.abs(((u + v) % 1) - 0.5) * 2; d2 = np.abs(((u - v) % 1) - 0.5) * 2; b1 = d1 < 0.66; b2 = d2 < 0.66; top = (np.floor(u + v) + np.floor(u - v)) % 2 == 0
br = lambda d: np.sqrt(np.clip(1 - (d / 0.66) ** 2, 0, 1)) ** 0.5; h = np.where(b1 & (top | ~b2), 1.4 * br(d1) + 0.6, np.where(b2, 1.2 * br(d2) + 0.5, 0)); th = np.where(b1 & (top | ~b2), np.sin((u - v) * math.tau * 11 + d1 * 5), np.sin((u + v) * math.tau * 11 + d2 * 5)) * 0.16
gran = np.clip(blur(rng.standard_normal((H, W)), 3) * 6, -1, 1) * 0.4; hole = ~(b1 | b2); bands.append((blur(np.where(hole, gran, h + th), 1.0), blur(hole.astype(float), 1.0)))

# 7 eight dragon scales, 256 x 256 each: u across, v from root (0) to tip (1); rings of growth, a keel, pits, scratches, a chased flourish on some
h = np.zeros((H, W)); ink = np.zeros((H, W)); pits = blur((rng.random((H, W)) > 0.994).astype(float), 1.7) * 9; grain = blur(rng.standard_normal((H, W)), 1.0) * 1.5
for i in range(8):
    X0 = i * 256; X = (x - X0 - 128) / 128; Y = y / H; on = (x >= X0) & (x < X0 + 256); rr = np.hypot(X, Y * 1.02)   # rings about the root
    wob = 0.012 * np.sin(np.arctan2(X, Y + 0.01) * (7 + i) + i); f = 13 + i % 3; rings = np.abs(((rr + wob) * f) % 1 - 0.5) * 2; ring = np.exp(-((1 - rings) / 0.24) ** 2) * np.clip((rr - 0.25) * 3, 0, 1)
    rays = np.exp(-(((np.arctan2(X, Y + 0.05) * (9 + i % 2)) % 1 - 0.5) / 0.1) ** 2) * np.clip((rr - 0.62) * 5, 0, 1) * (rr < 0.93)
    p = Pen()
    if i % 2 == 0:
        for a in np.linspace(-1.15, 1.15, 7): leaf(p, X0 + 128 + math.sin(a) * 14, 96 + math.cos(a) * 14, math.pi / 2 - a, 84 - abs(a) * 26, 8)   # a palmette (two curls under two leaves read as a smiling face)
        p.dot(X0 + 128, 92, 7)
    else:
        for k in range(4): p.line(bez((X0 + 128 - 70 + k * 9, 100 + k * 26), (X0 + 104, 132 + k * 26), (X0 + 152, 132 + k * 26), (X0 + 198 - k * 9, 100 + k * 26)), 4.5)
    e = p.get(); keep = np.clip(1 - blur(e, 6) * 5, 0.0, 1)
    rim = np.exp(-((rr - 0.9) / 0.03) ** 2)
    hh = -ring * 0.55 * keep - rays * 0.35 * keep - blur(e, 1.5) * 1.0 - rim * 0.9 - np.clip(pits, 0, 1) * 0.35 * keep + grain * 0.05
    h[on] = hh[on]; ink[on] = np.clip(ring * 0.45 * keep + blur(e, 1) + rim * 0.8 + rays * 0.3 * keep, 0, 1)[on]
bands.append((blur(h, 0.7), ink))

out = np.zeros((H * 8, W, 4))
for i, (h, k) in enumerate(bands):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); hp = np.pad(h, ((1, 1), (0, 0)), 'edge'); gy = hp[2:] - hp[:-2]; K = 0.55
    out[i * H:(i + 1) * H] = np.dstack([0.5 - gx * K, 0.5 - gy * K, k, 0.5 + h * 0.2])
out[..., 3] = np.clip(out[..., 3], 0.02, 1)   # (never quite clear: lossless files drop the colour under alpha 0)
Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA').save(sys.argv[1] + '/dragon_engrave.png', optimize=True)
