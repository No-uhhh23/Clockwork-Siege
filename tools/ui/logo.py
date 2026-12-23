#!/usr/bin/env python3
"""The game's name in cast bronze (assets/ui/logo.webp): python3 tools/ui/logo.py
Letters of the game's own serif, their faces bevelled and lit from the upper left, the o of Clockwork a turning wheel, a red seal beside them."""
import io, os, sys, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter as blur
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'fx')); from fx_tex import ss
K = 2; W, H = 1180 * K, 470 * K; F = 'assets/ui/fonts/clockwork_serif_normal_700.woff'; rng = np.random.default_rng(3)
m = Image.new('L', (W, H), 0); d = ImageDraw.Draw(m); f1 = ImageFont.truetype(F, 196 * K); f2 = ImageFont.truetype(F, 176 * K)
x0, y0 = 40 * K, 205 * K; cx = x0; gearc = None; cog = None
for i, ch in enumerate('Clockwork'):
    if i == 2: cog = (cx + 62 * K, y0 - 47 * K); cx += 126 * K; continue
    d.text((cx, y0), ch, font=f1, fill=255, anchor='ls'); cx += d.textlength(ch, font=f1) + 1 * K
end = cx; sx = x0 + 118 * K
for ch in 'Siege': d.text((sx, y0 + 188 * K), ch, font=f2, fill=255, anchor='ls'); sx += d.textlength(ch, font=f2) + 22 * K
y, x = np.mgrid[0:H, 0:W].astype(float); r = np.hypot(x - cog[0], y - cog[1]) / K; a = np.arctan2(y - cog[1], x - cog[0]); tooth = ss(0.0, 0.25, np.cos(a * 10) + 0.12)
wheel = (r < 47 + 11 * tooth) & ((r > 33) | ((r < 34) & (np.abs(np.sin(a * 2.5 + 0.3)) * r < 4.2)) | (r < 11)) & (r > 4.5); mask = np.maximum(np.asarray(m, float) / 255, blur(wheel.astype(float), 0.8))
# a sword stroke underlines Siege on both sides, a small wheel at its heart
yl = y0 + 128 * K
def bar(xa, xb): t = np.clip((x - xa) / (xb - xa), 0, 1); w = 3.6 * K * np.sin(np.pi * np.clip(t, 0.0, 1)) ** 0.5; return ((x > min(xa, xb)) & (x < max(xa, xb)) & (np.abs(y - yl) < w)).astype(float)
mask = np.maximum(mask, blur(np.maximum(bar(x0 + 4 * K, x0 + 96 * K), bar(sx + 6 * K, end - 10 * K)), 0.7))
inside = mask > 0.5; D = edt(inside); Do = edt(~inside); h = np.minimum(D / (7.0 * K), 1.0); h = blur(1 - (1 - h) ** 2, 1.1 * K); gy, gx = np.gradient(h * 7.5 * K); L = np.sqrt(gx * gx + gy * gy + 1); nx, ny, nz = -gx / L, -gy / L, 1 / L
lit = np.clip(nx * -0.50 + ny * -0.66 + nz * 0.56, 0, 1); spec = np.clip(nx * -0.36 + ny * -0.50 + nz * 0.79, 0, 1) ** 26
n = sum(blur(rng.standard_normal((H, W)), s * K) * s * K * 3.0 * q for s, q in [(1.0, 0.35), (5, 0.5), (22, 0.6)]); band = np.clip((y - (y0 - 145 * K)) / (150 * K) % 1.22, 0, 1)
rmp = lambda t, P: np.stack([np.interp(t, [p[0] for p in P], [p[1][c] for p in P]) for c in range(3)], -1)
face = rmp(band, [(0, (255, 240, 196)), (0.42, (236, 190, 104)), (0.52, (176, 116, 48)), (0.75, (214, 156, 74)), (1, (255, 222, 150))]) / 255
c = face * (0.32 + 0.98 * lit + 0.05 * np.clip(n, -2, 2))[..., None] + np.array([1.0, 0.95, 0.8]) * (spec * 0.65)[..., None]; pat = ss(0.7, 1.9, n) * (1 - ss(0.4, 1.0, lit)); c = c + (np.array([0.20, 0.36, 0.31]) - c) * (pat * 0.5)[..., None]
out = ss(8.0 * K, 6.0 * K, Do); ring = np.array([0.075, 0.035, 0.022]); sh = blur((np.roll(inside, (7 * K, 5 * K), (0, 1))).astype(float), 9 * K); al = np.clip(np.maximum(out, sh * 0.85), 0, 1)
im = ring + (c - ring) * mask[..., None]
# the seal: karakuri, cut into red lacquer
s = 92 * K; qx, qy = int(end + 22 * K), int(y0 - 148 * K); t = Image.new('L', (W, H), 0); dd = ImageDraw.Draw(t); jf = ImageFont.truetype('/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc', 64 * K)
dd.rounded_rectangle([qx, qy, qx + s, qy + int(s * 1.72)], 11 * K, fill=255); g = Image.new('L', (W, H), 0); dg = ImageDraw.Draw(g); dg.rounded_rectangle([qx + 6 * K, qy + 6 * K, qx + s - 6 * K, qy + int(s * 1.72) - 6 * K], 7 * K, outline=255, width=int(2.4 * K))
for i, ch in enumerate('絡繰'): dg.text((qx + s / 2, qy + s * (0.47 + 0.78 * i)), ch, font=jf, fill=255, anchor='mm', stroke_width=K, stroke_fill=255)
sm = np.asarray(t, float) / 255 * (1 - 0.8 * ss(1.35, 1.9, n)); gm = np.asarray(g, float) / 255; red = np.array([0.72, 0.13, 0.085]) * (0.92 + 0.10 * np.clip(n, -1.5, 1.5))[..., None]; seal = red + (np.array([0.97, 0.90, 0.78]) - red) * gm[..., None]
im = im * (1 - sm[..., None]) + seal * sm[..., None]; al = np.maximum(al, sm)
o = Image.fromarray((np.clip(np.concatenate([im, al[..., None]], -1), 0, 1) * 255).astype(np.uint8), 'RGBA'); o = o.crop(o.getbbox()); o = o.resize((o.width // K, o.height // K), Image.LANCZOS); o.save('assets/ui/logo.webp', quality=92, method=6); print(o.size, os.path.getsize('assets/ui/logo.webp') // 1024, 'KB')
