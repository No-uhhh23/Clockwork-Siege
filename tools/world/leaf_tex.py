# The leaf atlas of the trees and plants: assets/world/flora/leaves.png, 4 x 3 cells of 256 px, each one a cluster drawn from hand-shaped leaves.
#   0 cherry blossom  1 pine needles  2 maple  3 ginkgo  4 broad leaves  5 bamboo  6 one long frond (root at the bottom)  7 grass blades (root at the bottom)  8 a plume of silver grass
# R = light and shade of each leaf, G = a random number per leaf (its own tint), B = the heart of a flower / a leaf's vein, A = shape
# usage: python3 tools/world/leaf_tex.py assets/world/flora/leaves.png
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
S, K = 256, 4; N = S * K
def cell(seed):
    random.seed(seed); return Image.new('RGBA', (N, N), (0, 0, 0, 0))
def poly(im, pts, sh, tint, heart=0):
    ImageDraw.Draw(im).polygon([(x * N, y * N) for x, y in pts], fill=(int(max(0, min(1, sh)) * 255), int(tint * 255), int(heart * 255), 255))
def rot(p, a, s, c): return (c[0] + (p[0] * math.cos(a) - p[1] * math.sin(a)) * s, c[1] + (p[0] * math.sin(a) + p[1] * math.cos(a)) * s)
def leaf(im, c, a, L, W, sh, tint, bend=0.0, tip=1.0):   # a pointed oval with a lit half, a shaded half and a vein
    n = 12; up = []; dn = []; mid = []
    for i in range(n + 1):
        t = i / n; w = W * math.sin(math.pi * t ** (0.75 * tip)) ** 0.9 * (1 - 0.25 * t); y = bend * t * t * L
        mid.append((t * L, y)); up.append((t * L, y - w)); dn.append((t * L, y + w))
    f = lambda q: [rot(p, a, 1, c) for p in q]
    poly(im, f(up + mid[::-1]), sh, tint); poly(im, f(dn + mid[::-1]), sh * 0.84, tint)
    v = [(x, y - W * 0.05) for x, y in mid] + [(x, y + W * 0.05) for x, y in mid[::-1]]; poly(im, f(v), min(1, sh * 1.12), tint, 0.5)
def spread(k, r=0.36):   # points over a disc, the outer ones first so the middle lies on top
    q = [(0.5 + r * math.sqrt((i + 0.5) / k) * math.cos(i * 2.39996), 0.5 + r * math.sqrt((i + 0.5) / k) * math.sin(i * 2.39996)) for i in range(k)]
    return q[::-1]
def blossom():
    im = cell(3)
    for i, (x, y) in enumerate(spread(34, 0.385)):
        s = random.uniform(0.066, 0.088); a0 = random.random() * 6.28; t = random.random(); sh = random.uniform(0.5, 1.0); sq = random.uniform(0.75, 1)
        for p in range(5):
            a = a0 + p * math.tau / 5; pts = []
            for u, w in [(0.12, 0), (0.45, -0.40), (0.82, -0.44), (1.04, -0.20), (0.93, 0), (1.04, 0.20), (0.82, 0.44), (0.45, 0.40)]:
                q = rot((u, w), a, s, (0, 0)); pts.append((x + q[0], y + q[1] * sq))
            poly(im, pts, sh * (0.86 + 0.14 * math.sin(a)), t)
        poly(im, [(x + math.cos(k) * s * 0.24, y + math.sin(k) * s * 0.24 * sq) for k in range(6)], sh * 0.8, t, 1.0)
    return im
def needles():
    im = cell(5); d = ImageDraw.Draw(im)
    for x, y in spread(17, 0.33):
        t = random.random(); sh = random.uniform(0.35, 1.0); a0 = -math.pi / 2 + (x - 0.5) * 2.2
        for k in range(26):
            a = a0 + (k / 25 - 0.5) * 3.7; L = random.uniform(0.10, 0.155); q = sh * random.uniform(0.8, 1.1)
            poly(im, [rot((0, -0.0085), a, 1, (x, y)), rot((L, 0), a, 1, (x, y)), rot((0, 0.0085), a, 1, (x, y))], q, t)
        poly(im, [(x + math.cos(k) * 0.012, y + math.sin(k) * 0.012) for k in range(6)], 0.5, t, 0.6)
    return im
def maple():
    im = cell(8)
    for x, y in spread(25, 0.36):
        a0 = random.random() * 6.28; s = random.uniform(0.12, 0.158); t = random.random(); sh = random.uniform(0.45, 1.0); lobes = [(-2.25, 0.5), (-1.45, 0.8), (-0.7, 0.97), (0, 1.12), (0.7, 0.97), (1.45, 0.8), (2.25, 0.5)]; pts = []
        for i, (b, L) in enumerate(lobes):
            pts += [rot((0.3, 0), a0 + b - 0.36, s, (x, y)), rot((L * 0.62, 0), a0 + b - 0.15, s, (x, y)), rot((L, 0), a0 + b, s, (x, y)), rot((L * 0.62, 0), a0 + b + 0.15, s, (x, y))]
        pts.append(rot((0.12, 0), a0 + math.pi, s, (x, y))); poly(im, pts, sh, t)
        for b, L in lobes[1:-1]: poly(im, [rot((0, -0.03), a0 + b, s, (x, y)), rot((L * 0.8, 0), a0 + b, s, (x, y)), rot((0, 0.03), a0 + b, s, (x, y))], sh * 0.82, t, 0.5)
    return im
def ginkgo():
    im = cell(9)
    for x, y in spread(30, 0.37):
        a0 = random.random() * 6.28; s = random.uniform(0.105, 0.14); t = random.random(); sh = random.uniform(0.5, 1.0); pts = [rot((-0.5, 0.03), a0, s, (x, y)), rot((-0.5, -0.03), a0, s, (x, y)), rot((0, -0.05), a0, s, (x, y))]
        for i in range(15):
            u = (i / 14 - 0.5) * 2; r = 0.95 + 0.05 * math.sin(i * 2.5) - (0.28 if i == 7 else 0); pts.append(rot((r, 0), a0 + u * 0.95, s, (x, y)))
        pts.append(rot((0, 0.05), a0, s, (x, y))); poly(im, pts, sh, t)
        for u in (-0.6, -0.25, 0.25, 0.6): poly(im, [rot((0.1, 0), a0 + u, s, (x, y)), rot((0.85, 0.0), a0 + u - 0.025, s, (x, y)), rot((0.85, 0.0), a0 + u + 0.025, s, (x, y))], sh * 0.86, t, 0.3)
    return im
def broad():
    im = cell(12)
    for x, y in spread(27, 0.34):
        a = math.atan2(y - 0.5, x - 0.5) + random.uniform(-0.7, 0.7); L = random.uniform(0.18, 0.25); leaf(im, (x - math.cos(a) * L * 0.4, y - math.sin(a) * L * 0.4), a, L, L * 0.27, random.uniform(0.4, 1.0), random.random(), random.uniform(-0.2, 0.2))
    return im
def bamboo():   # three fine twigs, each ending in a hand of long narrow leaves that hang
    im = cell(14)
    for bx, by, ba in [(0.40, 0.10, 2.35), (0.60, 0.10, 0.80), (0.50, 0.06, 1.55), (0.50, 0.12, 2.0), (0.52, 0.14, 1.1)]:
        ex, ey = bx + math.cos(ba) * 0.24, by + math.sin(ba) * 0.24; d = 0.004
        poly(im, [(bx - d, by), (bx + d, by), (ex + d, ey), (ex - d, ey)], 0.45, 0.5)
        for u, k in ((0.45, 2), (0.75, 3), (1.0, 5)):
            px, py = bx + (ex - bx) * u, by + (ey - by) * u
            for j in range(k):
                a = math.pi / 2 + (ba - math.pi / 2) * 0.45 + (j - (k - 1) / 2) * 0.36 + random.uniform(-0.1, 0.1); L = random.uniform(0.24, 0.36); leaf(im, (px, py), a, L, L * 0.062, random.uniform(0.55, 1.0), random.random(), (math.pi / 2 - a) * 0.22, 0.7)
    return im
def frond():
    im = cell(16)
    for i in range(24):
        t = i / 24; y = 0.97 - t * 0.9; L = 0.43 * math.sin(math.pi * (0.16 + 0.8 * t)) ** 0.8 + 0.03
        for s in (-1, 1): leaf(im, (0.5, y), (0 if s > 0 else math.pi) - s * (0.35 + 0.5 * t), L, 0.0185 + 0.004 * math.sin(math.pi * t), random.uniform(0.72, 1.0) * (1 if s > 0 else 0.88), random.random(), s * 0.16, 0.8)
    poly(im, [(0.488, 1), (0.496, 0.05), (0.504, 0.05), (0.512, 1)], 0.7, 0.5, 0.7); return im
def plume():   # the head of silver grass: a bowed spine, soft threads falling off it to both sides, longest in the middle
    im = cell(21); sp = [(0.36 + 0.34 * u ** 1.9, 0.99 - 0.90 * u) for u in [i / 40 for i in range(41)]]
    for i in range(210):
        u = random.random() ** 0.85; j = int(u * 39); x, y = sp[4 + int(u * 36)] if u < 1 else sp[-1]; s = random.choice((-1, 1)); L = (0.10 + 0.20 * math.sin(math.pi * min(1, u * 0.8 + 0.18))) * random.uniform(0.6, 1.1)
        a = -math.pi / 2 + s * random.uniform(0.35, 0.95) + 0.25; pts = []; back = []; w = random.uniform(0.0062, 0.0092); q = (x, y); sh = random.uniform(0.55, 1.0); t = random.random()
        for k in range(8):
            pts.append((q[0] - w * (1 - k / 8), q[1])); back.append((q[0] + w * (1 - k / 8), q[1])); q = (q[0] + math.cos(a) * L / 7, q[1] + math.sin(a) * L / 7); a += s * 0.20 + 0.03
        poly(im, pts + back[::-1], sh, t)
    poly(im, [(x - 0.005, y) for x, y in sp] + [(x + 0.005, y) for x, y in sp][::-1], 0.6, 0.5); return im
def blades():
    im = cell(18)
    for i in range(38):
        x = 0.5 + random.uniform(-0.34, 0.34); L = random.uniform(0.45, 0.93); lean = (x - 0.5) * 0.65 + random.uniform(-0.13, 0.13); w = random.uniform(0.009, 0.015); t = random.random(); sh = random.uniform(0.7, 1.0); l = []; r = []
        for k in range(9):
            u = k / 8; cx = x + lean * u * u; cy = 1 - L * u * (1 - 0.12 * abs(lean) * u); q = w * (1 - u ** 1.7); l.append((cx - q, cy)); r.append((cx + q, cy))
        poly(im, l + r[::-1], sh, t); poly(im, l + [((a[0] + b[0]) / 2, a[1]) for a, b in zip(l, r)][::-1], sh * 0.86, t)
    return im
def snow():   # a pillow of snow along a bough: soft lobes, bluish at their edge and white on top, a few crumbs come loose
    im = cell(27); B = []
    for i in range(26):
        u = i / 25; r = 0.27 * math.sqrt(max(0.05, 1 - (u * 0.97) ** 2.4)) * random.uniform(0.72, 1.0); B.append((0.5 + random.uniform(-0.10, 0.10) * (1 - u * 0.5), 0.86 - 0.68 * u, r))
    ring = lambda x, y, r: [(x + math.cos(a / 24 * math.tau) * r, y + math.sin(a / 24 * math.tau) * r * 0.8) for a in range(24)]
    for k, sh in ((1.0, 0.62), (0.86, 0.80), (0.68, 0.93), (0.45, 1.0)):
        for x, y, r in B: poly(im, ring(x - (1 - k) * 0.05, y - (1 - k) * 0.05, r * k), sh, 0.5)
    for i in range(9): a = random.random(); poly(im, ring(0.5 + random.choice((-1, 1)) * (0.40 - 0.12 * a), 0.85 - 0.62 * a, random.uniform(0.012, 0.03)), 0.8, 0.5)
    return im
out = Image.new('RGBA', (S * 4, S * 3), (0, 0, 0, 0))
for i, f in enumerate([blossom, needles, maple, ginkgo, broad, bamboo, frond, blades, plume, snow]):
    im = f(); a = im.getchannel('A').resize((S, S), Image.LANCZOS)
    # the colour runs on past each leaf's edge, or a thinned-out (mipmapped) leaf gets a black rim
    sm = im.resize((S, S), Image.BOX); base = Image.new('RGBA', (S, S), (150, 128, 0, 255))
    for r in (24, 8, 3, 1):
        b = im.resize((S, S), Image.BOX); p = Image.new('RGBA', (S, S)); p.paste(b, (0, 0)); pm = p.convert('RGBa').filter(ImageFilter.GaussianBlur(r)).convert('RGBA'); base.paste(pm.convert('RGB').convert('RGBA'), (0, 0), pm.getchannel('A').point(lambda v: 255 if v > 6 else 0))
    base.paste(sm.convert('RGB').convert('RGBA'), (0, 0), sm.getchannel('A').point(lambda v: 255 if v > 128 else 0)); base.putalpha(a); out.paste(base, ((i % 4) * S, (i // 4) * S))
out.save(sys.argv[1])
