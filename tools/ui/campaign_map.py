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
    for t in np.arange(0, 1, 0.02):
        q = 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3); v = 0.5 * ((p2 - p0) + 2 * (2 * p0 - 5 * p1 + 4 * p2 - p3) * t + 3 * (3 * p1 - p0 - 3 * p2 + p3) * t * t); v /= np.hypot(*v)
        w = np.sin(np.pi * t) * (13 * np.sin(6.0 * t + k * 2.1) + 7 * np.sin(17.0 * t + k * 1.3)); road.append(q + np.array([-v[1], v[0]]) * w)   # it winds a little (the same sum as KsCampaign._wind)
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
# rivers: thin where they rise, they wind down to the sea and take in a brook on the way
def river(pts, r0, r1, seed, amp=17.0):
    P_ = np.array(pts, float); n = 150; u = np.linspace(0, 1, n); c = np.linspace(0, 1, len(P_)); q = np.stack([np.interp(u, c, P_[:, i]) for i in (0, 1)], 1); k_ = np.hanning(25); k_ /= k_.sum()
    q = np.stack([np.convolve(np.pad(q[:, i], 12, 'edge'), k_, 'valid') for i in (0, 1)], 1); v = np.gradient(q, axis=0); v /= np.hypot(v[:, 0], v[:, 1])[:, None]; s_ = u * np.sum(np.hypot(*np.diff(P_, axis=0).T)); g = np.random.default_rng(seed).random(4) * 6.3
    w = (np.sin(s_ / 21 + g[0]) + 0.6 * np.sin(s_ / 11.5 + g[1]) + 0.8 * np.sin(s_ / 47 + g[2])) * amp * 0.45 * np.clip(np.minimum(u, 1 - u * 0.4) * 6, 0, 1); q = q + np.stack([-v[:, 1], v[:, 0]], 1) * w[:, None]
    return q, r0 + (r1 - r0) * u ** 0.8
RIV = [river([(655, 545), (640, 650), (612, 760), (640, 880), (606, 1010)], 1.6, 6.5, 1), river([(742, 690), (690, 740), (628, 790)], 1.0, 2.6, 2, 9), river([(1275, 610), (1310, 700), (1352, 800), (1330, 900), (1338, 1000)], 1.6, 6.5, 3), river([(1440, 700), (1395, 760), (1348, 806)], 1.0, 2.4, 4, 9),
       river([(1120, 470), (1085, 540), (1010, 560), (905, 600), (800, 610)], 1.4, 5.0, 5), river([(1560, 560), (1640, 590), (1745, 580), (1830, 640), (1900, 650)], 1.4, 5.0, 6)]
dw = np.full((H, W), 99.0)
for q, wd in RIV:
    for (u_, v_), w_ in zip(q, wd):
        i0, i1, j0, j1 = max(0, int(v_) - 26), min(H, int(v_) + 27), max(0, int(u_) - 26), min(W, int(u_) + 27)
        if i0 < i1 and j0 < j1: dw[i0:i1, j0:j1] = np.minimum(dw[i0:i1, j0:j1], np.hypot(x[i0:i1, j0:j1] - u_, y[i0:i1, j0:j1] - v_) - w_)
im = im * (1 - 0.20 * ss(13, 0, dw) * inland)[..., None]; im = im * (1 - 0.55 * ss(2.4, 0.9, np.abs(dw - 0.6)) * inland)[..., None]   # damp banks, an inked edge
im = im + (np.array([96, 146, 158.0]) * (1 + 0.16 * ss(-1.5, -4.5, dw))[..., None] - im) * (ss(0.8, -0.8, dw) * inland)[..., None]
# mountains, painted: ridges run down from each summit, the light comes from the upper left, snow lies on the shoulders, the foot fades into the land
Q = 2; canvas = np.asarray(Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).resize((W * Q, H * Q), Image.LANCZOS), float)
def n1(v, seed): g = np.random.default_rng(seed).random(512); i = np.floor(v).astype(int); a_ = v - i; a_ = a_ * a_ * (3 - 2 * a_); return g[i % 512] * (1 - a_) + g[(i + 1) % 512] * a_
def massif(px, py, w, hh, seed, tone, snow, conc=1.15, crater=0.0, ink=0.8):
    """a mountain whose foot is at (px, py): w = half its width, hh = its height, tone = lit rock, snow = where the snow starts (0 foot .. 1 top, 2 none)"""
    i0, i1, j0, j1 = int(max(0, (py - hh * 1.12) * Q)), int(min(H * Q, (py + hh * 0.14) * Q)), int(max(0, (px - w * 1.15) * Q)), int(min(W * Q, (px + w * 1.15) * Q)); Y, X = np.mgrid[i0:i1, j0:j1] / Q
    dx = (X - px) / w; up = (py - Y) / hh; ad = np.abs(dx); prof = np.clip(1 - np.maximum(ad - crater, 0) / (1 - crater), 0, 1) ** conc   # the outline: a slope with shoulders and teeth
    prof = prof * (0.93 + 0.14 * n1(dx * 5 + 50, seed)) + (n1(dx * 13 + 90, seed + 1) - 0.5) * 0.085 * (prof > 0.04) + (n1(dx * 34 + 90, seed + 2) - 0.5) * 0.035 * (prof > 0.05); inside = ss(-0.006, 0.010, prof - up)
    dn = np.clip(1.0 - up, 0.03, 1.4); lean = 0.10 * np.sin(seed); fan = (dx - lean * dn) / (0.16 + dn * 0.92)   # lines from the summit
    warp = (n1(dn * 3.2 + 20, seed + 3) - 0.5) * 0.30 + (n1(dn * 9 + fan * 2 + 20, seed + 4) - 0.5) * 0.10; ph = (fan + warp) * 2.0 + 40; e_ = 0.05
    rg = lambda v: 1 - np.abs(n1(v, seed + 5) * 2 - 1) + 0.34 * (1 - np.abs(n1(v * 2.7 + dn * 2.0, seed + 6) * 2 - 1)) + 0.10 * n1(v * 7 + dn * 9, seed + 7)
    lit = np.clip(0.52 - (rg(ph + e_) - rg(ph - e_)) / (2 * e_) * 0.16 - 0.34 * np.tanh(fan * 2.2), 0.0, 1.0); lit = ss(0.12, 0.88, lit)
    rock = np.array(tone, float)[None, None] * (0.38 + 0.80 * lit)[..., None] + np.array([-6, 0, 16.0]) * (1 - lit)[..., None]
    if snow < 1.5: sn = ss(0.0, 0.10, up - snow + (n1(fan * 9 + 40, seed + 8) - 0.5) * 0.34 + (lit - 0.5) * 0.22); rock = rock + (np.array([150, 172, 200.0]) * (1 - lit)[..., None] + np.array([252, 253, 255.0]) * lit[..., None] - rock) * sn[..., None]
    if crater: rock = rock * (1 - 0.25 * ss(0.5, 0.9, up))[..., None]
    A_ = inside * ss(-0.10, 0.16, up + (n1(dx * 9 + 60, seed + 9) - 0.5) * 0.10); T_ = canvas[i0:i1, j0:j1]; ed_ = ink * ss(0.045, 0.0, np.abs(prof - up)) * ss(0.02, 0.2, up)
    foot = np.exp(-((dx - 0.12) / 0.8) ** 2 - ((Y - py) / (hh * 0.09)) ** 2) * 0.35; T_ *= (1 - foot * (1 - A_))[..., None]
    T_ += (rock - T_) * A_[..., None]; T_ += (np.array([40, 27, 22.0]) - T_) * (ed_ * inside)[..., None]
    return prof
S = 2; INK = (44, 28, 20)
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
free = lambda px, py, m: np.min(np.hypot(road[:, 0] - px, road[:, 1] - py)) > 24 + m * 0.4 and np.min(np.hypot(P[:, 0] - px, (P[:, 1] - py) * 0.9)) > 78 + m and not (np.min(np.hypot(P[:, 0] - px, P[:, 1] + 74 - py)) < 62)
items = []
# ranges: a high summit with lower ones at its shoulders. (x, y of the foot, size, how many, which land)
RANGE = [(905, 640, 1.15, 5, 'winter'), (1075, 700, 1.25, 6, 'winter'), (1050, 905, 1.25, 6, 'winter'), (862, 760, 0.7, 3, 'winter'), (1325, 432, 1.25, 6, 'winter'), (1508, 440, 0.95, 4, 'winter'), (1290, 640, 0.7, 3, 'winter'),
         (1150, 470, 0.85, 4, 'ruins'), (1395, 915, 0.7, 3, 'ruins'), (1010, 262, 1.0, 5, 'ash'), (1330, 172, 1.0, 5, 'ash'), (1660, 330, 0.7, 3, 'ash'), (1180, 190, 0.7, 3, 'ash')]
TONE = {'winter': ((150, 158, 166), 0.42), 'ruins': ((168, 144, 112), 2.0), 'ash': ((122, 92, 84), 2.0)}
for n_, (cx_, cy_, s_, m_, k_) in enumerate(RANGE):
    for q in range(m_):
        o_ = (q - (m_ - 1) / 2) / max(1, (m_ - 1) / 2); z_ = s_ * (1.0 - 0.45 * abs(o_) + rng.random() * 0.22); px = cx_ + o_ * 62 * s_ + rng.normal(0, 4); py = cy_ + (rng.random() - 0.25) * 22 * s_ + abs(o_) * 8 * s_
        if not free(px, py - 12, 4): continue
        items.append((py, 'peak', px, (38 * z_ * (0.9 + rng.random() * 0.5), 58 * z_ * (0.85 + rng.random() * 0.3), n_ * 20 + q + 3, k_), 30))
for _ in range(9000):
    px, py = rng.random() * W, rng.random() * H; i, j = int(py), int(px)
    if land[i, j] < 24 or dw[i, j] < 9: continue
    k = KIND[int(D[:, i, j].argmin())]; q = rng.random()
    if not (hills[i, j] > 0.50 and q < {'jungle': 0.5, 'spring': 0.24, 'autumn': 0.28, 'winter': 0.26, 'ruins': 0.12, 'ash': 0.07}[k]): continue
    if not free(px, py, 0) or rv[i, j] < 120: continue
    if any((abs(o[2] - px) < o[3][0] * 0.8 and -4 < o[0] - py < o[3][1] * 0.8) if o[1] == 'peak' else (abs(o[2] - px) < 10 and abs(o[0] - py) < 7) for o in items): continue
    items.append((py, k, px, 0.8 + rng.random() * 0.45, 0))
for py, k, px, s, m in sorted(items, key=lambda o: o[0]):
    if k == 'peak': massif(px, py, s[0], s[1], s[2], *TONE[s[3]])
# the fire mountain: a wide cone, a glowing mouth, lava that forks on its way down, smoke lit from below
vy2 = vy + 84; VW, VH = 142.0, 112.0
for q, (ox, sc) in enumerate([(-108, 0.42), (112, 0.36), (-66, 0.30)]): massif(vx + ox, vy2 + 4, 58 * sc * 2, 72 * sc * 1.6, 700 + q, (112, 80, 74), 2.0)
massif(vx, vy2, VW, VH, 777, (126, 86, 78), 2.0, 1.75, 0.10)
def glow(cx, cy, rx, ry, col, a):
    i0, i1, j0, j1 = int(max(0, (cy - ry * 3) * Q)), int(min(H * Q, (cy + ry * 3) * Q)), int(max(0, (cx - rx * 3) * Q)), int(min(W * Q, (cx + rx * 3) * Q)); Y, X = np.mgrid[i0:i1, j0:j1] / Q; canvas[i0:i1, j0:j1] += np.array(col, float) * (a * np.exp(-((X - cx) / rx) ** 2 - ((Y - cy) / ry) ** 2))[..., None]
ytop = vy2 - VH * 0.965; lv = np.zeros((H * Q, W * Q), np.float32); R3 = np.random.default_rng(21)
def flow(a0, u, w, end, spread):
    pt = a0; k = 0
    while u < end:
        sl = 0.10 + 0.90 * (u ** 1.0) ** 1.7; X_ = vx + VW * 0.80 * sl * a0 * 0.62 + 5.5 * np.sin(u * 13 + a0 * 7) * u + 3 * np.sin(u * 31 + a0 * 3) * u; Y_ = ytop + VH * 0.965 * u; r_ = max(0.7, w * (1 - 0.62 * u / end)); i, j = int(Y_ * Q), int(X_ * Q); z = int(r_ * Q * 3) + 2
        yy, xx = np.mgrid[-z:z + 1, -z:z + 1]; g_ = np.exp(-(xx * xx + yy * yy) / (r_ * Q) ** 2 * 1.2); lv[i - z:i + z + 1, j - z:j + z + 1] = np.maximum(lv[i - z:i + z + 1, j - z:j + z + 1], g_); u += 0.004
        k += 1
        if spread and k in (60, 120): flow(a0 + spread * (1 if k == 60 else -1), u, w * 0.62, min(end + 0.08, 0.97), 0)
for a0, w, end, sp in [(-0.62, 3.0, 0.74, 0.16), (0.10, 4.6, 0.93, 0.24), (0.78, 3.0, 0.68, 0.17)]: flow(a0, 0.02, w, end, sp)
hal = np.asarray(Image.fromarray((lv * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9 * Q)), np.float32) / 255
canvas += np.array([255, 88, 24.0], np.float32) * (hal * 0.55)[..., None]; canvas += (np.array([226, 74, 20.0]) - canvas) * ss(0.22, 0.45, lv)[..., None]; canvas += (np.array([255, 190, 84.0]) - canvas) * ss(0.62, 0.92, lv)[..., None]
glow(vx, ytop + 1, 26, 7, (255, 120, 40), 0.55)
big = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(big, 'RGBA')
e(vx, ytop + 2, 16, 4.4, (60, 24, 18, 255)); e(vx, ytop + 2.4, 13, 3.2, (255, 206, 96, 255))
# its smoke: soft billows, each lit from the upper left, the lowest glowing from the fire
canvas = np.asarray(big, float).copy(); blobs = []
for q in range(34): u = q / 33; blobs.append((vx + 8 + 150 * u ** 1.35 + R3.normal(0, 4 + 9 * u), ytop - 10 - 62 * u ** 0.8 + R3.normal(0, 3 + 8 * u), 8 + 17 * u + R3.random() * 5, 0.92 * (1 - u * 0.62), u))
for bx, by, br, ba, u in blobs[::-1]:
    if by - br * 1.3 < 0 or bx + br * 1.3 > W: continue
    i0, i1, j0, j1 = int((by - br * 1.3) * Q), int((by + br * 1.3) * Q), int((bx - br * 1.3) * Q), int((bx + br * 1.3) * Q); Y, X = np.mgrid[i0:i1, j0:j1] / Q; rr = np.hypot(X - bx, (Y - by) * 1.12) / br; l_ = np.clip(0.55 - ((X - bx) * 0.6 + (Y - by) * 0.75) / br * 0.6, 0, 1)
    c_ = np.array([64, 50, 54.0]) + np.array([128, 112, 108.0]) * l_[..., None] + np.array([150, 52, 10.0]) * (np.clip((Y - by) / br, 0, 1) * max(0, 1 - u * 4))[..., None]; T_ = canvas[i0:i1, j0:j1]; T_ += (c_ - T_) * (ss(1.12, 0.72, rr) * ba)[..., None]
big = Image.fromarray(np.clip(canvas, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(big, 'RGBA')
for py, k, px, s, m in sorted(items, key=lambda o: o[0]):
    if k != 'peak': tree(px, py, k, s)
def cog(cx, cy, r):
    for q in range(8): a = q * np.pi / 4; d.line([cx * S, cy * S, (cx + np.cos(a) * r * 1.35) * S, (cy + np.sin(a) * r * 1.35) * S], fill=(176, 44, 32, 255), width=int(r * 0.9))
    e(cx, cy, r, r, (176, 44, 32, 255)); e(cx, cy, r * 0.42, r * 0.42, (238, 224, 190, 255))
# little houses, broken walls, ships
for hx, hy in [(385, 905), (410, 890), (225, 800), (1555, 830), (1395, 850), (1580, 812)]:
    d.polygon([(q * S, w * S) for q, w in [(hx - 9, hy - 6), (hx + 9, hy - 6), (hx + 8, hy + 3), (hx - 8, hy + 3)]], fill=(236, 220, 184, 255), outline=INK); d.polygon([(q * S, w * S) for q, w in [(hx - 12, hy - 5), (hx - 6, hy - 14), (hx + 6, hy - 14), (hx + 12, hy - 5)]], fill=(94, 66, 44, 255), outline=INK)
for hx, hy in [(1290, 925), (1165, 905), (1245, 655), (1225, 505)]:
    for q in range(4): z = 5 + 7 * rng.random(); d.rectangle([(hx + q * 8) * S, (hy - z) * S, (hx + q * 8 + 6) * S, hy * S], fill=(150, 140, 122, 255), outline=INK)
for sx, sy, s in [(150, 600, 1.0), (1780, 930, 0.9), (640, 400, 0.8)]:
    d.polygon([((sx + a * s) * S, (sy + b * s) * S) for a, b in [(-26, 0), (26, -3), (18, 11), (-17, 11)]], fill=(92, 58, 38, 255), outline=INK); d.line([sx * S, sy * S, sx * S, (sy - 44 * s) * S], fill=INK, width=4)
    d.polygon([((sx + a * s) * S, (sy + b * s) * S) for a, b in [(-17, -42), (17, -42), (21, -8), (-13, -8)]], fill=(238, 224, 190, 255), outline=INK); cog(sx + 2, sy - 25 * s, 8 * s)
# the road: a footpath of worn dashes on a trodden strip
rl = Image.new('L', big.size); ImageDraw.Draw(rl).line([(a * S, b * S) for a, b in road], fill=255, width=26, joint='curve'); rl = np.asarray(rl.filter(ImageFilter.GaussianBlur(7)), float) / 255
cv = np.asarray(big, float); big = Image.fromarray(np.clip(cv + (cv * np.array([0.62, 0.54, 0.46]) - cv) * (rl * 0.62)[..., None], 0, 255).astype(np.uint8)); d = ImageDraw.Draw(big, 'RGBA')
sg = np.r_[0, np.cumsum(np.hypot(*np.diff(road, axis=0).T))]; at = lambda q: (np.interp(q, sg, road[:, 0]), np.interp(q, sg, road[:, 1])); q = 0.0
while q < sg[-1] - 8:
    ln = 11 + 3 * rng.random(); z = [at(q + ln * i / 5) for i in range(6)]
    for wd, cl, o in [(13, INK + (235,), 0), (7.5, (244, 224, 176, 255), 0)]:
        d.line([(a * S, b * S) for a, b in z], fill=cl, width=int(wd), joint='curve')
        for a, b in (z[0], z[-1]): e(a, b, wd / 4, wd / 4, cl)
    q += ln + 9
im = np.asarray(big.resize((W, H), Image.LANCZOS), float)
# aged paper: grain, folds, and burnt, ragged edges
im = im * (1 + 0.12 * grain + 0.07 * fib)[..., None]; im = im * (0.86 + 0.14 * np.array([1.03, 1.0, 0.90]))
for fx in (480, 960, 1440): im = im * (1 - 0.10 * np.exp(-((x - fx) / 2.4) ** 2) + 0.05 * np.exp(-((x - fx - 5) / 3.0) ** 2))[..., None]
ed = np.minimum(np.minimum(x, W - x), np.minimum(y, H - y)) + (fbm(12, 110) - 0.5) * 34; im = im * (0.34 + 0.66 * ss(0, 130, ed))[..., None]; im = im + (np.array([20, 13, 9.0]) - im) * ss(30, 16, ed)[..., None]
os.makedirs('assets/ui/map', exist_ok=True); Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).save('assets/ui/map/land.webp', quality=88, method=6); print(os.path.getsize('assets/ui/map/land.webp') // 1024, 'KB', len(items))
