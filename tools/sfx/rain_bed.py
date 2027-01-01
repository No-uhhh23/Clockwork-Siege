"""The first drops of a shower (scripts/world/weather.gd): eight seconds of single drops on leaves, wood and water that loop without a seam. No noise under them: Noah
hears any steady hiss as wind or escaping air. Prints how quiet it is between the drops.  python3 rain_bed.py"""
import numpy as np, subprocess, os
SR = 44100; N = SR * 8; rng = np.random.default_rng(11)
y = np.zeros((N, 2))
for _ in range(8 * 20):   # twenty a second, near ones few and far ones many
    near = rng.uniform(0.15, 1.0) ** 2.5; n = int(SR * 0.05); t = np.arange(n) / SR; f = rng.uniform(380, 1500); k = rng.uniform(130, 320)
    p = np.sin(2 * np.pi * f * (t + rng.uniform(0.0, 0.25) * t * t * 20)) * np.exp(-t * k) * np.minimum(1.0, t / 0.0012) * near   # a round plop that bends up a little
    p += 0.35 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * k * 2.2) * np.minimum(1.0, t / 0.0008) * near
    pan = rng.uniform(0.15, 0.85); i = (rng.integers(N) + np.arange(n)) % N
    y[i, 0] += p * np.cos(pan * np.pi / 2); y[i, 1] += p * np.sin(pan * np.pi / 2)
y *= 0.11 / np.abs(y).max()
dst = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sfx/world/rain_bed.ogg")
subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", dst], input=y.astype(np.float32).tobytes(), check=True)
z = np.frombuffer(subprocess.run(["ffmpeg", "-loglevel", "error", "-i", dst, "-f", "f32le", "-ac", "1", "-"], capture_output=True, check=True).stdout, np.float32)
w = SR // 100; e = 20 * np.log10(np.sqrt(np.mean(z[:len(z) // w * w].reshape(-1, w) ** 2, 1)) + 1e-9)
print("peak %.1f dB; each 10 ms: loudest tenth over %.0f dB, middle %.0f dB, quietest third under %.0f dB" % (20 * np.log10(np.abs(z).max()), *np.percentile(e, [90, 50, 33])))
