"""Sound design toolkit for tools/sfx/sounds.py: recorded layers + synthesis -> one stereo take. 44.1 kHz float arrays (n, 2)."""
import glob, math, os
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfilt, lfilter, resample_poly, fftconvolve

SR = 44100
SRC = os.environ.get("KS_SFX_SRC", "/tmp/src")          # filled by fetch.py
OLD = os.path.join(os.path.dirname(__file__), "v62/")   # V6.2 takes kept as a layer in some new sounds
rng = np.random.default_rng(1)
_cache = {}

def seed(s): 
    global rng
    rng = np.random.default_rng(s)
def ru(a, b): return float(rng.uniform(a, b))
def pick(*L): return L[int(rng.integers(len(L)))]
def n(sec): return max(1, int(sec * SR))

# ---- layers ----------------------------------------------------------------------------------------------------------
def st(x):
    return np.stack([x, x], 1) if x.ndim == 1 else x

def load(path):
    if path not in _cache:
        x, sr = sf.read(path, always_2d=True, dtype="float64")
        if x.shape[1] > 2: x = x[:, :2]
        if x.shape[1] == 1: x = np.repeat(x, 2, 1)
        if sr != SR:
            g = math.gcd(sr, SR); x = resample_poly(x, SR // g, sr // g, axis=0)
        _cache[path] = x
    return _cache[path]

def rec(name, pitch=1.0, at=0.0, dur=None, trim=True, fo=0.03):
    """a recording from the CC0 packs: 'pack/file' (no extension needed), cut from its first sound, peak 1"""
    p = name if os.path.isabs(name) else os.path.join(SRC, name)
    if not os.path.exists(p):
        c = sorted(glob.glob(glob.escape(p) + ".*"))
        if not c: raise FileNotFoundError(name)
        p = c[0]
    x = load(p)
    if trim:
        a = np.abs(x).max(1); i = np.argmax(a > a.max() * 0.03); x = x[max(0, i - 40):]
    if at and len(x) > n(at + 0.3): x = x[n(at):]
    if dur: x = x[:n(dur * pitch)]
    x = x.copy()
    k = min(len(x), n(fo))
    x[-k:] *= np.linspace(1, 0, k)[:, None]
    if pitch != 1.0: x = speed(x, pitch)
    return x / (np.abs(x).max() + 1e-9)

def old(key, i=0, pitch=1.0):
    """a V6.2 baked take, peak 1"""
    return rec(os.path.abspath("%s%s.%d.ogg" % (OLD, key.replace("|", "__"), i)), pitch, trim=False)

def speed(x, r):
    m = int(len(x) / r)
    i = np.arange(m) * r
    return np.stack([np.interp(i, np.arange(len(x)), x[:, c]) for c in (0, 1)], 1)

def rev(x): return x[::-1].copy()

def noise(dur, lo=20, hi=18000, wide=True, order=2):
    x = rng.standard_normal((n(dur), 2))
    if not wide: x[:, 1] = x[:, 0]
    x = band(x, lo, hi, order)
    return x / (np.abs(x).max() + 1e-9)

def sweep(f0, f1, dur, tau=None, shape="sin"):
    """a tone gliding from f0 to f1 (time constant tau)"""
    t = np.arange(n(dur)) / SR
    f = f1 + (f0 - f1) * np.exp(-t / (tau or dur / 4))
    ph = 2 * np.pi * np.cumsum(f) / SR
    y = np.sin(ph)
    if shape == "saw": y = sum(np.sin(ph * k) / k for k in range(1, 9)) * 0.6
    if shape == "sq": y = sum(np.sin(ph * k) / k for k in (1, 3, 5, 7)) * 0.8
    return st(y)

def modal(freqs, decays, amps=None, dur=None, wide=0.25):
    """ringing body: a sum of decaying partials, each a little off-centre"""
    dur = dur or max(decays) * 6
    t = np.arange(n(dur)) / SR
    out = np.zeros((len(t), 2))
    amps = amps if amps is not None else [1 / (1 + i * 0.6) for i in range(len(freqs))]
    for i, f in enumerate(freqs):
        if f > 17000: continue
        d = decays[i % len(decays)]
        y = np.sin(2 * np.pi * f * t + ru(0, 6.28)) * np.exp(-t / d) * amps[i]
        p = ru(-wide, wide)
        out[:, 0] += y * (1 - p); out[:, 1] += y * (1 + p)
    k = n(0.0008); out[:k] *= np.linspace(0, 1, k)[:, None]
    return out / (np.abs(out).max() + 1e-9)

BELL = [0.5, 1.0, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011, 4.166, 5.433]
PLATE = [1.0, 1.58, 2.24, 2.92, 3.46, 4.13, 5.07, 6.21, 7.6]

def pluck(f, dur, bright=0.5, decay=0.996):
    """a plucked string (koto / wire)"""
    N = int(SR / f); b = rng.uniform(-1, 1, N)
    b = lfilter([bright, 1 - bright], [1], b)
    m = n(dur); x = np.zeros(m); x[:N] = b[:m]
    a = np.zeros(N + 2); a[0] = 1; a[N] = -decay * 0.5; a[N + 1] = -decay * 0.5
    y = lfilter([1], a, x)
    return st(y / (np.abs(y).max() + 1e-9))

# ---- shaping ---------------------------------------------------------------------------------------------------------
def env(x, a=0.0, hold=0.0, d=0.2, curve=1.0):
    t = np.arange(len(x)) / SR
    e = np.exp(-np.maximum(0, t - a - hold) / d) ** curve
    if a > 0: e *= np.clip(t / a, 0, 1) ** 1.5
    return x * e[:, None]

def swell(x, up, down):
    t = np.arange(len(x)) / SR
    return x * (np.where(t < up, (t / up) ** 2, np.exp(-(t - up) / down)))[:, None]

def hp(x, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), x, axis=0)
def lp(x, f, o=2): return sosfilt(butter(o, min(f, 20000), "low", fs=SR, output="sos"), x, axis=0)
def band(x, lo, hi, o=2): return lp(hp(x, lo, o), hi, o) if hi < 20000 else hp(x, lo, o)

def lpsweep(x, f0, f1, tau):
    """low-pass closing (or opening) from f0 to f1"""
    out = np.zeros_like(x); z = np.zeros((2, 2)); B = 256
    for i in range(0, len(x), B):
        f = f1 + (f0 - f1) * math.exp(-i / SR / tau)
        g = 1 - math.exp(-2 * math.pi * min(f, 19000) / SR)
        for s in (0, 1):
            y, zz = lfilter([g], [1, g - 1], x[i:i + B] if s == 0 else y, axis=0, zi=z[s][None])
            z[s] = zz[0]
        out[i:i + B] = y
    return out

def bell_eq(x, f, db, q=1.0):
    A = 10 ** (db / 40); w = 2 * math.pi * f / SR; al = math.sin(w) / (2 * q); c = math.cos(w)
    b = [1 + al * A, -2 * c, 1 - al * A]; a = [1 + al / A, -2 * c, 1 - al / A]
    return lfilter(np.array(b) / a[0], np.array(a) / a[0], x, axis=0)

def shelf(x, f, db):
    """high shelf"""
    lo = lp(x, f, 1); return lo + (x - lo) * 10 ** (db / 20)

def sat(x, drive=2.0):
    return np.tanh(x * drive) / math.tanh(drive)

def small_speaker(x, f=130, amt=0.5):
    """bass a TV can play: harmonics of the sub, added at 120-700 Hz (the ear hears the missing fundamental)"""
    s = lp(x, f, 2); pk = np.abs(s).max() + 1e-9; s = s / pk
    h = np.tanh(s * 3.0 + 0.5) - math.tanh(0.5)
    return x + band(h, 120, 700, 2) * pk * amt

def punch(x, amt=1.5, t=0.012):
    """push the attack out: gain by fast envelope / slow envelope"""
    a = np.abs(x).max(1); e1 = lfilter([1 - math.exp(-1 / (0.002 * SR))], [1, -math.exp(-1 / (0.002 * SR))], a)
    e2 = lfilter([1 - math.exp(-1 / (t * 4 * SR))], [1, -math.exp(-1 / (t * 4 * SR))], a)
    g = np.clip((e1 + 1e-5) / (e2 + 1e-5), 0.4, 4) ** (math.log2(amt))
    return x * g[:, None]

# ---- space -----------------------------------------------------------------------------------------------------------
_ir = {}
def ir(kind):
    """field = open valley (sparse early slaps, dark tail) | hall = the castle | close = short room | vast = boss-sized"""
    if kind in _ir: return _ir[kind]
    r = np.random.default_rng(hash(kind) % 1000 if False else {"field": 1, "hall": 2, "close": 3, "vast": 4}[kind])
    L, tau, dark, pre, slaps = {"field": (1.6, 0.32, 2600, 0.028, 7), "hall": (2.2, 0.5, 4200, 0.016, 9),
        "close": (0.45, 0.09, 5200, 0.004, 5), "vast": (3.4, 0.85, 1900, 0.045, 9)}[kind]
    m = n(L); t = np.arange(m) / SR
    x = r.standard_normal((m, 2)) * np.exp(-t / tau)[:, None] * np.clip(t / 0.04, 0, 1)[:, None]
    a = lp(x, dark, 1); b = hp(x * np.exp(-t / (tau * 0.4))[:, None], dark, 1) * 0.5
    x = hp(a + b, 140, 1); x /= math.sqrt((x ** 2).sum() / 2)
    y = np.zeros((m + n(0.3), 2)); p = n(pre); y[p:p + m] = x
    for _ in range(slaps):
        i = n(r.uniform(pre, pre + 0.13)); g = r.uniform(0.1, 0.35); c = int(r.integers(2))
        y[i, c] += g; y[i + 9, 1 - c] += g * 0.5
    _ir[kind] = y
    return y

def verb(x, kind="field", wet=0.2):
    I = ir(kind); m = len(x) + len(I)
    w = np.stack([fftconvolve(x[:, c], I[:, c])[:m - 1] for c in (0, 1)], 1)
    d = np.zeros_like(w); d[:len(x)] = x
    return d + w * wet

def width(x, k):
    m = x.mean(1, keepdims=True); return m + (x - m) * k

# ---- building --------------------------------------------------------------------------------------------------------
def mix(*L, dur=None):
    """mix((layer, gain, at_seconds), ...)"""
    L = [(l + (0.0,) * (3 - len(l))) for l in L]
    m = max(len(st(x)) + int(at * SR) for x, g, at in L)
    y = np.zeros((m, 2))
    for x, g, at in L:
        x = st(x); i = int(at * SR); y[i:i + len(x)] += x * g
    return y[:n(dur)] if dur else y

def scatter(fn, count, span, bias=1.6):
    """count little sounds strewn over span seconds, thinning out (rubble, embers, coins)"""
    return mix(*[(fn(i), ru(0.3, 1.0) * (1 - 0.6 * i / max(1, count)), span * (ru(0, 1) ** bias if i else 0)) for i in range(count)])

def tame(x, share=0.5):
    """turn down what is under 120 Hz until it holds at most `share` of the energy (else the bass eats the level and a TV plays nothing)"""
    f = np.fft.rfftfreq(len(x), 1 / SR) < 120
    for _ in range(12):
        P = np.abs(np.fft.rfft(x.mean(1))) ** 2
        if P[f].sum() / (P.sum() + 1e-12) <= share: break
        b = lp(x, 160, 1); x = b * 0.75 + (x - b)
    return x

def finish(x, dur=None, drive=1.2, lo=32, fade=0.12, bass=0.5, top=0.0):
    """high-pass, balance the bass, brighten (top dB over 2.5 kHz), soft limit, trim the silent end, fade out, peak at -1 dB"""
    x = hp(x, lo, 2)
    if top: x = shelf(x, 2500, top)
    x = x / (np.abs(x).max() + 1e-9)
    if drive: x = sat(x, drive)
    x = tame(x, bass)
    if dur: x = x[:n(dur)]
    a = np.abs(x).max(1); k = np.nonzero(a > 0.0016)[0]
    x = x[:min(len(x), (k[-1] if len(k) else 0) + n(0.02))].copy()
    m = min(len(x), n(fade)); x[-m:] *= (np.linspace(1, 0, m) ** 1.5)[:, None]
    return x / (np.abs(x).max() + 1e-9) * 0.89

# ---- measuring -------------------------------------------------------------------------------------------------------
def kweight(x):
    f0, G, Q = 1681.974450955533, 3.999843853973347, 0.7071752369554196
    K = math.tan(math.pi * f0 / SR); Vh = 10 ** (G / 20); Vb = Vh ** 0.4996667741545416; a0 = 1 + K / Q + K * K
    x = lfilter([(Vh + Vb * K / Q + K * K) / a0, 2 * (K * K - Vh) / a0, (Vh - Vb * K / Q + K * K) / a0], [1, 2 * (K * K - 1) / a0, (1 - K / Q + K * K) / a0], x, axis=0)
    f0, Q = 38.13547087602444, 0.5003270373238773; K = math.tan(math.pi * f0 / SR); d = 1 + K / Q + K * K
    return lfilter([1, -2, 1], [1, 2 * (K * K - 1) / d, (1 - K / Q + K * K) / d], x, axis=0)

def loud(x, win=0.1, tv=True):
    """loudest 100 ms, K-weighted dB; tv = as heard on a TV's small speakers (nothing under 120 Hz)"""
    if tv: x = hp(x, 120, 2)
    y = (kweight(x) ** 2).sum(1); m = n(win); y = np.pad(y, (0, m)); c = np.cumsum(y)
    return -0.691 + 10 * math.log10((c[m:] - c[:-m]).max() / m + 1e-12)
