# The thin ice clouds highest of all (2048 px, one channel, tiles both ways): assets/world/flora/cloud_wisps.png, read by shaders/world/ks_sky.gdshader.
# Specks of ice dragged along a slowly turning wind (each pixel gathers what lies up and down the wind from it), coarse strands over fine ones, thick only in plumes.
# usage: python3 tools/world/cloud_wisps_tex.py assets/world/flora/cloud_wisps.png      (needs numpy, numba, pillow; seconds)
import sys
import numpy as np
from numba import njit, prange
from PIL import Image
N = 2048

def field(seed, lo, hi, p, sx=1.0, sy=1.0):
    r = np.random.default_rng(seed); f = np.fft.fftfreq(N) * N; X, Y = np.meshgrid(f, f); k = np.hypot(X * sx, Y * sy); s = np.fft.fft2(r.standard_normal((N, N))) * np.where((k >= lo) & (k <= hi), 1 / np.maximum(k, 1) ** p, 0)
    a = np.real(np.fft.ifft2(s)); return ((a - a.mean()) / a.std()).astype(np.float32)

@njit(parallel=True, fastmath=True)
def drag(S, U, V, steps, step):    # gather along the wind, more from behind than from before: a strand starts sharp and trails off
    N = S.shape[0]; O = np.zeros_like(S)
    for j in prange(N):
        for i in range(N):
            tot = 0.0; w = 0.0
            for side in (1.0, -1.0):
                x = float(i); y = float(j); n = steps if side > 0 else steps // 4
                for k in range(n):
                    a = int(np.floor(x)) % N; b = int(np.floor(y)) % N; fx = x - np.floor(x); fy = y - np.floor(y); a1 = (a + 1) % N; b1 = (b + 1) % N
                    s = (S[b, a] * (1 - fx) + S[b, a1] * fx) * (1 - fy) + (S[b1, a] * (1 - fx) + S[b1, a1] * fx) * fy
                    g = 1.0 - k / n; tot += s * g; w += g; x += U[b, a] * step * side; y += V[b, a] * step * side
            O[j, i] = tot / w
    return O
norm = lambda a: (a - a.mean()) / a.std()

turn = 0.15 + field(3, 1, 3, 1.6) * 0.34 + field(4, 4, 9, 1.4) * 0.07      # which way the wind blows, radians
U, V = np.cos(turn), np.sin(turn)
plume = norm(drag(field(5, 2, 14, 0.9), U, V, 110, 4.0))                    # where there is ice at all: long plumes, drawn out like the strands
veil = norm(drag(field(10, 8, 120, 0.9), U, V, 46, 2.4))                    # the soft stuff between the strands
fine = norm(drag(field(6, 50, 700, 0.35), U, V, 110, 1.6)); mid = norm(drag(field(8, 20, 160, 0.6), U, V, 130, 2.4))
d = 0.36 + plume * 0.17 + veil * 0.10 + (mid * 0.028 + fine * 0.022) * np.clip(0.8 + plume * 0.5, 0.2, 1.6)
d = np.clip((d - 0.36) / 0.66, 0, 1); d = d ** 1.35
Image.fromarray((d * 255).round().astype(np.uint8), 'L').save(sys.argv[1]); print("cover %.2f mean %.2f" % ((d > 0.1).mean(), d.mean()))
