#!/usr/bin/env python3
"""The campaign's map (assets/ui/map/land.webp, 1920 x 1080): an old scroll with the land drawn on it, a road through the twelve realms.
   python3 tools/ui/campaign_map.py        The places of the realms are SPOTS, the same list as KsCampaign.SPOTS (scripts/ui/campaign.gd)."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'fx'))
from fx_tex import ss
W, H = 1920, 1080
SPOTS = [(300, 860), (520, 735), (745, 850), (985, 760), (1225, 865), (1470, 775), (1690, 640), (1420, 530), (1165, 585), (925, 480), (1180, 330), (1500, 250)]
KIND = ['spring', 'autumn', 'jungle', 'winter', 'ruins', 'spring', 'jungle', 'winter', 'ruins', 'autumn', 'ash', 'ash']
LAND = {'spring': (126, 158, 84), 'autumn': (196, 146, 66), 'jungle': (62, 122, 74), 'winter': (214, 222, 226), 'ruins': (158, 146, 120), 'ash': (74, 56, 56)}
rng = np.random.default_rng(5)
def noise(cx, cy, seed):
    g = np.random.default_rng(seed).random((cy + 2, cx + 2)); X = np.arange(W) / W * cx; Y = np.arange(H) / H * cy; i = X.astype(int); j = Y.astype(int); a = X - i; b = Y - j; a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b)
    t = g[np.ix_(j, i)] * (1 - a) + g[np.ix_(j, i + 1)] * a; u = g[np.ix_(j + 1, i)] * (1 - a) + g[np.ix_(j + 1, i + 1)] * a; return t * (1 - b)[:, None] + u * b[:, None]
def fbm(c, seed, o=6): return sum(noise(int(c * 1.78 * 2 ** k), c * 2 ** k, seed + k) * 0.5 ** k for k in range(o)) / sum(0.5 ** k for k in range(o))
y, x = np.mgrid[0:H, 0:W].astype(float)
w1 = (fbm(4, 1) - 0.5) * 230; w2 = (fbm(4, 9) - 0.5) * 230
D = np.stack([np.hypot((x + w1 - a) * 0.92, (y + w2 - b) * 1.12) for a, b in SPOTS]); near = D.min(0)
P = np.array(SPOTS, float); road = []
for k in range(len(P) - 1):   # Catmull-Rom through the realms
    p0, p1, p2, p3 = P[max(k - 1, 0)], P[k], P[k + 1], P[min(k + 2, len(P) - 1)]
    for t in np.arange(0, 1, 0.02): road.append(0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
road.append(P[-1]); road = np.array(road)
dr = np.min([np.hypot(x + w1 * 0.6 - a, y + w2 * 0.6 - b) for a, b in road[::6]], 0)
land = 205 - np.minimum(near, dr * 1.12) + (fbm(9, 20) - 0.5) * 150; coast = land; inland = ss(-2, 3, land)
wt = np.exp(-(D - near) / 42.0); wt /= wt.sum(0); col = sum(w[..., None] * np.array(LAND[k], float) for w, k in zip(wt, KIND)); kin = lambda k: sum(w for w, q in zip(wt, KIND) if q == k)
# the lie of the land: rolling everywhere, sharp in the snow and round the fire mountain
rid = 1 - np.abs(fbm(11, 30) * 2 - 1); hills = fbm(16, 40)
h = hills * 26 + (rid ** 3) * (70 * kin('winter') + 34 * kin('ruins') + 30 * kin('ash') + 14) * ss(10, 90, land)
vx, vy = SPOTS[11][0] + 120, SPOTS[11][1] - 100; rv = np.hypot((x - vx) * 0.9, y - vy) * (1 + 0.25 * (fbm(14, 50) - 0.5)); keep = np.ones((H, W))
gy, gx = np.gradient(h); shade = np.clip(1 + (gx * 0.75 + gy * 0.9) * -0.30, 0.42, 1.65)
paper = np.array([226, 203, 156.0]); grain = (fbm(60, 60, 3) - 0.5); fib = (noise(700, 60, 70) - 0.5)
L = col * (0.86 + 0.28 * fbm(30, 80, 4))[..., None] * shade[..., None]
L = L + (np.array([246, 250, 255.0]) - L) * (kin('winter') * ss(0.95, 1.25, shade) * 0.55)[..., None]
lava = ss(0.045, 0.0, np.abs(fbm(8, 90) - 0.5)) * kin('ash') * ss(260, 40, rv) * 0.95; L = L + (np.array([255, 128, 30.0]) - L) * np.clip(lava, 0, 1)[..., None]
L = L * 0.82 + paper * 0.18
sea = np.array([74, 116, 128.0]) * (0.9 + 0.2 * fbm(5, 100))[..., None]
sea = sea + (np.array([150, 178, 168.0]) - sea) * (ss(-75, -4, coast) * 0.65)[..., None]
r = 30.0; row = np.floor(y / (r * 0.5)); wv = np.full((H, W), 9.0)   # seigaiha: rows of overlapping waves
for k in (2, 1, 0):
    cy_ = (row + k) * r * 0.5 + r * 0.5; cx_ = (np.floor((x + ((row + k) % 2) * r) / (2 * r)) + 0.5) * 2 * r - ((row + k) % 2) * r; d = np.hypot(x - cx_, y - cy_); m = d < r; wv = np.where(m, np.minimum(np.abs(((d / r) * 4 + 0.5) % 1 - 0.5) * 2, 1), wv)
sea = sea * (1 + 0.11 * ss(0.45, 0.1, wv) * ss(-20, -70, coast))[..., None]
for q in (12, 26, 42): sea = sea * (1 - 0.16 * ss(1.6, 0.5, np.abs(coast + q)))[..., None]   # ripples drawn along the shore
im = sea * (1 - inland)[..., None] + L * inland[..., None]; im = im * (1 - 0.62 * ss(3.2, 1.0, np.abs(coast)))[..., None]
# rivers
for a, b, c in [((610, 610), (640, 730), (610, 980)), ((1310, 660), (1345, 760), (1345, 990)), ((1050, 400), (1060, 500), (1040, 640))]:
    t = np.linspace(0, 1, 160)[:, None]; q = (1 - t) ** 2 * np.array(a) + 2 * t * (1 - t) * np.array(b) + t * t * np.array(c); d = np.min([np.hypot(x + w1 * 0.35 - u, y + w2 * 0.35 - v) for u, v in q], 0)
    m = ss(6.5, 4.5, d) * inland; im = im * (1 - 0.45 * ss(8.5, 6.5, d) * inland)[..., None]; im = im + (np.array([92, 142, 156.0]) - im) * m[..., None]
img = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)); S = 2; big = img.resize((W * S, H * S), Image.LANCZOS); d = ImageDraw.Draw(big, 'RGBA'); INK = (44, 28, 20)
def e(cx, cy, r1, r2, c): d.ellipse([(cx - r1) * S, (cy - r2) * S, (cx + r1) * S, (cy + r2) * S], fill=c)
def tree(px, py, k, s):
    e(px + 3 * s, py + 1, 6 * s, 2.4 * s, (30, 20, 14, 90))
    if k == 'winter':
        for i, q in enumerate((7, 5.4, 3.6)): yy = py - i * 4.6 * s; d.polygon([((px - q * s) * S, yy * S), ((px + q * s) * S, yy * S), (px * S, (yy - 8 * s) * S)], fill=(52, 88, 84, 255), outline=INK + (200,)); d.polygon([((px - q * s * 0.5) * S, (yy - 4 * s) * S), ((px + q * s * 0.2) * S, (yy - 4 * s) * S), (px * S, (yy - 8 * s) * S)], fill=(240, 246, 250, 255))
        return
    if k == 'ash': d.line([px * S, py * S, (px + 1) * S, (py - 11 * s) * S], fill=INK + (255,), width=3); d.line([px * S, (py - 6 * s) * S, (px + 5 * s) * S, (py - 11 * s) * S], fill=INK + (255,), width=2); return
    d.line([px * S, py * S, px * S, (py - 7 * s) * S], fill=INK + (255,), width=int(3 * s) + 1); A = {'spring': [(196, 112, 134), (240, 164, 180), (255, 214, 220)], 'autumn': [(150, 48, 26), (212, 92, 34), (246, 168, 62)], 'jungle': [(24, 66, 40), (44, 108, 58), (112, 166, 82)], 'ruins': [(74, 82, 52), (112, 120, 76), (158, 160, 106)]}[k]
    for ox, oy, q in [(-4, -8, 5), (4, -8, 5), (0, -12, 5.6)]: e(px + ox * s, py + oy * s, (q + 0.9) * s, (q * 0.86 + 0.9) * s, INK + (230,))
    for ox, oy, q in [(-4, -8, 5), (4, -8, 5), (0, -12, 5.6)]: e(px + ox * s, py + oy * s, q * s, q * 0.86 * s, A[0]); e(px + (ox - 0.8) * s, py + (oy - 1) * s, q * 0.75 * s, q * 0.62 * s, A[1]); e(px + (ox - 1.6) * s, py + (oy - 2) * s, q * 0.36 * s, q * 0.3 * s, A[2])
def peak(px, py, s, snow, fire=False):
    n = 26; t = np.linspace(0, 1, n); jag = lambda: rng.normal(0, 2.0 * s, n); Lp = [(px - 34 * s * (1 - u) + j * 0.5, py - 46 * s * u ** 1.25 + j * 0.3) for u, j in zip(t, jag())]; Rp = [(px + 38 * s * (1 - u) + j * 0.5, py - 46 * s * u ** 1.25 + j * 0.3) for u, j in zip(t, jag())]
    f = lambda q: [(a * S, b * S) for a, b in q]; base = (112, 122, 132) if snow else (118, 100, 80); dark = tuple(int(c * 0.62) for c in base); mid = [(px + 5 * s * np.sin(u * 7) * (1 - u), py - 46 * s * u ** 1.25) for u in t]
    d.polygon(f(Lp + Rp[::-1]), fill=base + (255,)); d.polygon(f(mid + Rp[::-1]), fill=dark + (255,))
    if snow: k = int(n * 0.52); z = [(a + (b - a) * u, py - 46 * s * t[k] ** 1.25 + (4 * s if i % 2 else -3 * s)) for i, (a, b, u) in enumerate([(Lp[k][0], Rp[k][0], u) for u in np.linspace(0, 1, 9)])]; d.polygon(f(Lp[k:] + Rp[k:][::-1] + z[::-1]), fill=(244, 248, 252, 255)); d.polygon(f(mid[k:] + Rp[k:][::-1]), fill=(186, 204, 222, 255))
    d.line(f(Lp + Rp[::-1]), fill=INK + (235,), width=3, joint='curve')
free = lambda px, py, m: np.min(np.hypot(road[:, 0] - px, road[:, 1] - py)) > 24 + m * 0.4 and np.min(np.hypot(P[:, 0] - px, (P[:, 1] - py) * 0.9)) > 78 + m and not (np.min(np.hypot(P[:, 0] - px, P[:, 1] + 74 - py)) < 62)
items = []
for _ in range(9000):
    px, py = rng.random() * W, rng.random() * H; i, j = int(py), int(px)
    if land[i, j] < 24: continue
    k = KIND[int(D[:, i, j].argmin())]; q = rng.random()
    if k == 'winter' and q < 0.10 or k in ('ruins', 'ash') and q < 0.02: s = 0.7 + rng.random() * 0.6; it = (py, 'peak', px, s, 30)
    elif hills[i, j] > 0.50 and q < {'jungle': 0.5, 'spring': 0.24, 'autumn': 0.28, 'winter': 0.26, 'ruins': 0.12, 'ash': 0.07}[k]: it = (py, k, px, 0.8 + rng.random() * 0.45, 0)
    else: continue
    if not free(px, py, it[4]) or rv[i, j] < 120: continue
    if any(abs(o[2] - px) < (34 if 'peak' in (o[1], it[1]) else 10) and abs(o[0] - py) < (22 if 'peak' in (o[1], it[1]) else 7) for o in items): continue
    items.append(it)
for py, k, px, s, m in sorted(items):
    if k == 'peak': peak(px, py, s, KIND[int(D[:, int(py), int(px)].argmin())] == 'winter')
    else: tree(px, py, k, s)
def cog(cx, cy, r):
    for q in range(8): a = q * np.pi / 4; d.line([cx * S, cy * S, (cx + np.cos(a) * r * 1.35) * S, (cy + np.sin(a) * r * 1.35) * S], fill=(176, 44, 32, 255), width=int(r * 0.9))
    e(cx, cy, r, r, (176, 44, 32, 255)); e(cx, cy, r * 0.42, r * 0.42, (238, 224, 190, 255))
def volcano(px, py, s):
    n = 40; t = np.linspace(0, 1, n); f = lambda q: [(a * S, b * S) for a, b in q]; hi = 88 * s; prof = lambda sd: [(px + sd * (14 + 92 * (1 - u) ** 1.9) * s + rng.normal(0, 1.1) * s, py - hi * u) for u in t]; Lp, Rp = prof(-1), prof(1); e(px + 8 * s, py + 2, 108 * s, 13 * s, (20, 10, 8, 110))
    d.polygon(f(Lp + Rp[::-1]), fill=(104, 72, 66, 255)); d.polygon(f([(px + 10 * s + 6 * s * np.sin(u * 9), py - hi * u) for u in t] + Rp[::-1]), fill=(58, 38, 40, 255))
    for a, w in [(-0.55, 5), (0.05, 8), (0.62, 5)]:
        q = [(px + (a * (10 + 74 * (1 - u) ** 1.7) + 3 * np.sin(u * 11 + a * 9)) * s, py - hi * u) for u in np.linspace(1, 0.12 + 0.25 * abs(a), 24)]; d.line(f(q), fill=(214, 66, 18, 255), width=int(w * s * 1.7), joint='curve'); d.line(f(q), fill=(255, 176, 60, 255), width=int(w * s * 0.8), joint='curve')
    d.line(f(Lp + Rp[::-1]), fill=INK + (255,), width=4, joint='curve'); e(px, py - hi, 15 * s, 5 * s, INK + (255,)); e(px, py - hi, 12 * s, 3.4 * s, (255, 206, 96, 255))
    for q in range(9): u = q / 8; e(px + (8 + 62 * u ** 1.4) * s, py - hi - (12 + 34 * u) * s, (9 + 13 * u) * s, (7 + 10 * u) * s, (70 - 0 * q, 52, 54, 235 - 12 * q)); e(px + (5 + 62 * u ** 1.4) * s, py - hi - (15 + 34 * u) * s, (6 + 10 * u) * s, (4.5 + 7 * u) * s, (128, 100, 96, 200 - 12 * q))
volcano(vx, vy + 78, 1.12)
# little houses, broken walls, ships
for hx, hy in [(385, 905), (410, 890), (225, 800), (1555, 830), (1395, 850), (1580, 812)]:
    d.polygon([(q * S, w * S) for q, w in [(hx - 9, hy - 6), (hx + 9, hy - 6), (hx + 8, hy + 3), (hx - 8, hy + 3)]], fill=(236, 220, 184, 255), outline=INK); d.polygon([(q * S, w * S) for q, w in [(hx - 12, hy - 5), (hx - 6, hy - 14), (hx + 6, hy - 14), (hx + 12, hy - 5)]], fill=(94, 66, 44, 255), outline=INK)
for hx, hy in [(1290, 905), (1150, 905), (1085, 660), (1245, 655), (1060, 610)]:
    for q in range(4): z = 5 + 7 * rng.random(); d.rectangle([(hx + q * 8) * S, (hy - z) * S, (hx + q * 8 + 6) * S, hy * S], fill=(150, 140, 122, 255), outline=INK)
for sx, sy, s in [(150, 600, 1.0), (1780, 930, 0.9), (640, 400, 0.8)]:
    d.polygon([((sx + a * s) * S, (sy + b * s) * S) for a, b in [(-26, 0), (26, -3), (18, 11), (-17, 11)]], fill=(92, 58, 38, 255), outline=INK); d.line([sx * S, sy * S, sx * S, (sy - 44 * s) * S], fill=INK, width=4)
    d.polygon([((sx + a * s) * S, (sy + b * s) * S) for a, b in [(-17, -42), (17, -42), (21, -8), (-13, -8)]], fill=(238, 224, 190, 255), outline=INK); cog(sx + 2, sy - 25 * s, 8 * s)
# the road: a pale dashed line in a dark bed
pts = [(a * S, b * S) for a, b in road]; d.line(pts, fill=(52, 32, 20, 235), width=17, joint='curve'); d.line(pts, fill=(232, 208, 156, 255), width=11, joint='curve')
im = np.asarray(big.resize((W, H), Image.LANCZOS), float)
# aged paper: grain, folds, and burnt, ragged edges
im = im * (1 + 0.12 * grain + 0.07 * fib)[..., None]; im = im * (0.86 + 0.14 * np.array([1.03, 1.0, 0.90]))
for fx in (480, 960, 1440): im = im * (1 - 0.10 * np.exp(-((x - fx) / 2.4) ** 2) + 0.05 * np.exp(-((x - fx - 5) / 3.0) ** 2))[..., None]
ed = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)) + (fbm(12, 110) - 0.5) * 34; im = im * (0.34 + 0.66 * ss(0, 130, ed))[..., None]; im = im + (np.array([20, 13, 9.0]) - im) * ss(30, 16, ed)[..., None]
os.makedirs('assets/ui/map', exist_ok=True); Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save('assets/ui/map/land.webp', quality=88, method=6); print(os.path.getsize('assets/ui/map/land.webp') // 1024, 'KB', len(items))
