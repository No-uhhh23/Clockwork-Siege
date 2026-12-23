# The land's own texture (1024 px, tiles): assets/world/flora/ground.png, read by shaders/world/ks_land.gdshaderinc.
# R = short turf: tufts of brush strokes, light on dark   G = earth: clods, cracks, trodden crumbs   B = stones (0 none .. 1 top)   A = soft cloudy noise
# usage: python3 tools/world/ground_tex.py assets/world/flora/ground.png
import math, random, sys
import numpy as np
from PIL import Image, ImageDraw
N = 1024; rng = np.random.default_rng(7); random.seed(7)
f = np.fft.fftfreq(N) * N; FR = np.hypot(*np.meshgrid(f, f))
def noise(lo, hi, p=1.0):   # tiling noise holding only features between N/hi and N/lo pixels
    s = np.fft.fft2(rng.standard_normal((N, N))) * np.where((FR >= lo) & (FR <= hi), 1.0 / np.maximum(FR, 1) ** p, 0); a = np.real(np.fft.ifft2(s)); a = (a - a.mean()) / a.std(); return a
n01 = lambda a, k=0.22: np.clip(0.5 + a * k, 0, 1)
def tiled(draw, x, y, r):   # draw it again across the edges it hangs over
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            if -r < x + ox < N + r and -r < y + oy < N + r: draw(x + ox, y + oy)
# turf: 9,000 tufts, back to front, each a fan of tapered strokes
im = Image.new('L', (N, N), 70); d = ImageDraw.Draw(im)
for i in range(9000):
    x, y = random.random() * N, random.random() * N; L = random.uniform(16, 34); sh = random.gauss(128, 34); lean = random.gauss(0, 0.5); bl = [(random.uniform(-0.75, 0.75) + lean, random.uniform(0.6, 1)) for _ in range(5)]
    def go(cx, cy):
        for a, k in bl:
            tx, ty = cx + math.sin(a) * L * k, cy - math.cos(a) * L * k; mx, my = cx + math.sin(a * 0.4) * L * k * 0.55, cy - L * k * 0.5; w = 1.7; q = int(max(10, min(250, sh + 26 * k)))
            d.polygon([(cx - w, cy), (mx - w, my), (tx, ty), (mx + w, my), (cx + w, cy)], fill=q)
    tiled(go, x, y, 40)
R = np.asarray(im, float) / 255; R = np.clip(R * 0.86 + 0.09 * noise(3, 18), 0, 1)
# earth: cracked plates (worley edges) + clods + grit
pts = rng.random((420, 2)) * N; yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); d1 = np.full((N, N), 1e9, np.float32); d2 = d1.copy()
wx = xx + 9 * noise(6, 40, 0.8).astype(np.float32); wy = yy + 9 * noise(6, 40, 0.8).astype(np.float32)
for px, py in pts:
    dx = np.abs((wx - px) % N); dx = np.minimum(dx, N - dx); dy = np.abs((wy - py) % N); dy = np.minimum(dy, N - dy); q = np.hypot(dx, dy); m = q < d1; d2 = np.where(m, d1, np.minimum(d2, q)); d1 = np.where(m, q, d1)
crack = np.clip((d2 - d1) / 7, 0, 1); keep = n01(noise(2, 8), 0.6)
G = np.clip(0.5 + 0.13 * noise(8, 60, 0.7) + 0.09 * noise(60, 400, 0.4), 0, 1) * (1 - (1 - crack) * keep * 0.7)
# stones: mostly small, in loose drifts, lit from above
S = Image.new('L', (N, N), 0); d = ImageDraw.Draw(S); drift = noise(2, 7)
for i in range(1500):
    x, y = random.random() * N, random.random() * N
    if drift[int(y), int(x)] < random.uniform(-0.6, 1.3): continue
    r = random.uniform(2, 5) if random.random() < 0.86 else random.uniform(6, 13); a0 = random.random() * 6; sq = random.uniform(0.6, 0.95); k = [random.uniform(0.82, 1.1) for _ in range(9)]; b = random.randint(120, 210)
    def go(cx, cy):
        for s, q in ((1.0, b * 0.55), (0.86, b * 0.85), (0.62, b)):
            d.polygon([(cx + math.cos(j * math.tau / 9 + a0) * r * s * k[j] - (1 - s) * r * 0.25, cy + math.sin(j * math.tau / 9 + a0) * r * s * k[j] * sq - (1 - s) * r * 0.45) for j in range(9)], fill=int(q))
    tiled(go, x, y, 20)
A = n01(noise(1, 24, 1.3), 0.2)
out = np.stack([R, G, np.asarray(S, float) / 255, A], -1); Image.fromarray((out * 255).round().astype(np.uint8), 'RGBA').save(sys.argv[1]); print(out.mean((0, 1)), out.std((0, 1)))
