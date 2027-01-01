"""The soft bed of rain under a shower (scripts/world/weather.gd): eight seconds that loop without a seam. python3 rain_bed.py"""
import numpy as np, subprocess, os
SR = 44100; N = SR * 8; rng = np.random.default_rng(11)
def band(lo, hi, tilt):   # noise made in the spectrum is periodic by itself: no seam
    f = np.fft.rfftfreq(N, 1 / SR); a = np.where(f > 0, 1 / np.maximum(f, 20) ** tilt, 0) * (1 / (1 + (lo / np.maximum(f, 1)) ** 4)) * (1 / (1 + (f / hi) ** 4))
    x = np.fft.irfft(a * np.exp(2j * np.pi * rng.random(f.size)), N); return x / np.std(x)
out = []
for ch in range(2):
    x = band(500, 5200, 0.55) * 0.8 + band(140, 900, 0.5) * 0.35
    d = np.zeros(N)
    for _ in range(1500):   # single drops on leaves, near and far
        n = int(SR * rng.uniform(0.004, 0.016)); t = np.arange(n) / SR; f = rng.uniform(900, 3800)
        p = np.sin(2 * np.pi * f * t) * np.exp(-t * rng.uniform(250, 700)) * rng.uniform(0.3, 1.0) ** 3 * 5
        d[(rng.integers(N) + np.arange(n)) % N] += p
    out.append(x + d * 0.5)
y = np.stack(out, 1); y *= 10 ** (-33 / 20) / np.sqrt(np.mean(y ** 2))
dst = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sfx/world/rain_bed.ogg")
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", dst], input=y.astype(np.float32).tobytes(), check=True)
