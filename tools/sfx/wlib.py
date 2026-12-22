"""Building blocks for the captain's weapon sounds (build_weapons.py): recordings in, layered takes out. 48 kHz stereo floats.
Every recording used is CC0 (see SOURCES_WEAPONS.md). numpy + scipy + ffmpeg."""
import os, subprocess, functools
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve, istft, stft, lfilter, resample_poly

SR = 48000
SRC = os.path.expanduser('~/src')

def db(v): return 10.0 ** (v / 20.0)
def n_(t): return int(round(t * SR))

# ------------------------------------------------------------------ recordings
@functools.lru_cache(None)
def _raw(path, a, b):
    cmd = ['ffmpeg', '-v', 'error']
    if a is not None: cmd += ['-ss', str(a)]
    cmd += ['-i', os.path.join(SRC, path)]
    if b is not None: cmd += ['-t', str(b - (a or 0))]
    d = subprocess.run(cmd + ['-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout
    x = np.frombuffer(d, np.float32).reshape(-1, 2).astype(np.float64)
    if not len(x): raise FileNotFoundError(path)
    return x

def clip(path, rate=1.0, a=None, b=None, lead=0.002, rev=False, trim=True):
    """a recording cut to its onset, at a playback rate (pitch), peak 1"""
    x = _raw(path, a, b)
    m = np.abs(x).max(1)
    if trim:
        i = int(np.argmax(m > 0.06 * m.max()))
        x = x[max(0, i - n_(lead)):]
    if rate != 1.0:
        t = np.arange(0, len(x) - 1, rate)
        k = np.minimum(t.astype(int), len(x) - 2); f = (t - k)[:, None]
        if rate > 1.0: x = lp(x, 21000 / rate)
        x = x[k] * (1 - f) + x[k + 1] * f
    if rev: x = x[::-1]
    x = x - x.mean(0)
    return x / (np.abs(x).max() + 1e-9)

# ------------------------------------------------------------------ filters and shapes
def _s(kind, f, o): return butter(o, np.clip(np.array(f) / (SR / 2), 1e-4, 0.99), kind, output='sos')
def hp(x, f, o=2): return sosfilt(_s('high', f, o), x, axis=0)
def lp(x, f, o=2): return sosfilt(_s('low', f, o), x, axis=0)
def bp(x, a, b, o=2): return sosfilt(_s('band', [a, b], o), x, axis=0)
def peq(x, f, g, q=1.0):
    A = 10 ** (g / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
    b = np.array([1 + al * A, -2 * c, 1 - al * A]); a = np.array([1 + al / A, -2 * c, 1 - al / A])
    return lfilter(b / a[0], a / a[0], x, axis=0)
def st(m, w=0.0): return np.stack([m, m], 1) if m.ndim == 1 else m
def fade(x, i=0.001, o=0.03):
    x = x.copy(); a, b = min(n_(i), len(x)), min(n_(o), len(x))
    if a: x[:a] *= np.linspace(0, 1, a)[:, None]
    if b: x[-b:] *= (np.cos(np.linspace(0, np.pi, b)) * .5 + .5)[:, None]
    return x
def dec(x, tau, hold=0.0):
    """let it die: exponential decay after `hold`"""
    t = np.arange(len(x)) / SR
    return x * np.exp(-np.maximum(0, t - hold) / tau)[:, None]
def cut(x, t, o=0.04): return fade(x[:n_(t)], 0, o)
def sat(x, k): return np.tanh(x * k) / np.tanh(k)
def punch(x, g=2.0, t=0.012):
    """lift the first few ms (the bite)"""
    e = 1 + (g - 1) * np.exp(-np.arange(len(x)) / (t * SR))
    return x * e[:, None]

def mix(*L, tail=0.0):
    """L = (sound, gain dB, start s[, pan -1..1])"""
    n = max(n_(l[2]) + len(l[0]) for l in L) + n_(tail)
    o = np.zeros((n, 2))
    for l in L:
        x = st(l[0]) * db(l[1]); i = n_(l[2])
        if len(l) > 3: x = x * np.array([min(1, 1 - l[3]), min(1, 1 + l[3])])
        o[i:i + len(x)] += x
    return o

# ------------------------------------------------------------------ synthesis
def noise(rng, t, ch=2): return rng.standard_normal((n_(t), ch))

def whoosh(rng, t, path, amp, bw=0.55, air=0.0):
    """moving air: noise through a band that slides along `path` [(time 0..1, Hz)], loudness along `amp` [(time, level)];
    bw = octaves wide; air = how much of a second, higher band rides on top"""
    n = n_(t); hop = 256; N = 1024
    f, tt, Z = stft(noise(rng, t + 0.05).T, SR, nperseg=N, noverlap=N - hop)
    u = np.clip(tt / t, 0, 1)
    fc = np.exp(np.interp(u, [p[0] for p in path], np.log([p[1] for p in path])))
    lf = np.log2(np.maximum(f, 20))[:, None]
    M = np.exp(-0.5 * ((lf - np.log2(fc)[None]) / bw) ** 2)
    if air: M = M + air * np.exp(-0.5 * ((lf - np.log2(np.minimum(fc * 3.2, 15000))[None]) / (bw * 0.8)) ** 2)
    M /= np.sqrt((M ** 2).sum(0, keepdims=True) + 1e-9) / 6.0
    _, x = istft(Z * M[None], SR, nperseg=N, noverlap=N - hop)
    x = x.T[:n]
    e = np.interp(np.arange(len(x)) / n, [p[0] for p in amp], [p[1] for p in amp])
    x = x * (e ** 1.5)[:, None]
    return x / np.abs(x).max()

def thump(f0, f1, tau, t=0.4, drop=0.03, k=2.2):
    """a weight landing: a sine falling f0 -> f1, driven so its overtones carry on small speakers"""
    a = np.arange(n_(t)) / SR
    ph = 2 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-a / drop)) / SR
    x = np.sin(ph) * np.exp(-a / tau)
    x = np.tanh(x * k + 0.25 * k * x * x)
    return fade(st(x / np.abs(x).max()), 0.0008, 0.05)

def ring(rng, f, tau, t=1.2, n=9, spread=0.02, inh=(1, 1.71, 2.42, 2.95, 3.88, 4.7, 5.43, 6.6, 7.9)):
    """struck steel: inharmonic partials, the high ones dying first, slightly split left and right"""
    a = np.arange(n_(t)) / SR
    o = np.zeros((len(a), 2))
    for i in range(min(n, len(inh))):
        fi = f * inh[i] * (1 + rng.uniform(-spread, spread))
        if fi > 17000: break
        g = rng.uniform(0.5, 1.0) / (1 + 0.35 * i)
        d = np.exp(-a / (tau / (1 + 0.45 * i)))
        for c in range(2): o[:, c] += g * d * np.sin(2 * np.pi * fi * (1 + (c - .5) * 0.0011) * a + rng.uniform(0, 6.28))
    return fade(o / np.abs(o).max(), 0.0006, 0.1)

def pluck(rng, f, tau, bright=0.5, t=0.5):
    """a string let go (Karplus-Strong)"""
    p = int(SR / f); x = np.zeros(n_(t)); x[:p] = rng.uniform(-1, 1, p)
    a = 1 - bright * 0.5
    g = np.exp(-p / SR / tau)
    y = lfilter([1.0], np.concatenate([[1.0], np.zeros(p - 1), [-g * (1 - a * .5), -g * a * .5]]), x)
    y = y - y.mean()
    return fade(st(y / np.abs(y).max()), 0.0005, 0.05)

def crack(rng, tau=0.004, f=(1200, 9000), t=0.05):
    """a hard edge of broad noise"""
    x = bp(noise(rng, t, 1)[:, 0], *f)
    x *= np.exp(-np.arange(len(x)) / SR / tau)
    return st(x / np.abs(x).max())

# ------------------------------------------------------------------ the open field round him
@functools.lru_cache(None)
def _ir(size, tone):
    r = np.random.default_rng(int(size * 1000) + int(tone)); n = n_(size * 1.4)
    t = np.arange(n) / SR
    x = r.standard_normal((n, 2)) * np.exp(-t / (size / 5.0))[:, None]
    x = lp(hp(x, 180), tone); x[:n_(0.012)] = 0
    for i in range(9):   # slaps off the wall, the towers, the hillside
        k = n_(r.uniform(0.012, 0.03 + size * 0.22)); x[k, r.integers(2)] += r.uniform(1.5, 4.5) * np.exp(-k / SR / (size / 4))
    return x / np.sqrt((x ** 2).sum(0)).max()

def field(x, size=0.7, wet=-16, tone=5200):
    w = np.stack([fftconvolve(x[:, c], _ir(size, tone)[:, c]) for c in range(2)], 1)
    k = np.sqrt((x ** 2).sum() / ((w ** 2).sum() + 1e-12))
    o = w * k * db(wet); o[:len(x)] += x
    return o

# ------------------------------------------------------------------ loudness (K-weighted, loudest 100 ms) and the finish
def kweight(x):
    x = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585], x, axis=0)
    return lfilter([1, -2, 1], [1, -1.99004745483398, 0.99007225036621], x, axis=0)
def loud(x, w=0.1):
    y = (kweight(x) ** 2).mean(1); n = n_(w); c = np.cumsum(np.pad(y, (1, n)))
    return 10 * np.log10((c[n:] - c[:-n]).max() / n + 1e-12)
def limit(x, k):
    """soft ceiling: k dB of the loudest peaks are pressed down, so the body comes up"""
    x = x / np.abs(x).max() * db(k)
    a = np.abs(x); t = 0.7
    y = np.where(a > t, t + (1 - t) * np.tanh((a - t) / (1 - t)), a)
    return np.sign(x) * y
def balance(x, low, mid):
    """tone by measurement: at most `low` of the energy under 150 Hz and at least `mid` in 600-8000 Hz, so a TV plays the blow and not
    just its shadow (a shelf and a wide bell, in small steps)"""
    for _ in range(40):
        b = bands(x)
        if b[0] > low * 100: x = x - lp(x, 130, 1) * 0.16
        elif b[2] + b[3] < mid * 100: x = peq(x, 1500, 0.8, 0.45)
        else: break
    return x
def finish(x, press=4.0, floor=-52, o=0.06, low=38, bal=(0.3, 0.3)):
    x = hp(x, low, 2)
    x = balance(x, *bal)
    x = limit(x, press)
    e = np.abs(x).max(1); k = np.where(e > db(floor) * e.max())[0][-1]
    x = fade(x[:k + n_(0.02)], 0.0005, min(o, k / SR / 3))
    return x / np.abs(x).max() * 0.97
def bands(x):
    m = x.mean(1); S = np.abs(np.fft.rfft(m)) ** 2; f = np.fft.rfftfreq(len(m), 1 / SR); t = S.sum()
    return [int(round(100 * S[(f >= a) & (f < b)].sum() / t)) for a, b in ((0, 150), (150, 600), (600, 2500), (2500, 8000), (8000, 24000))]
