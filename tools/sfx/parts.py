"""Building blocks shared by the recipes in sounds.py."""
from dsp import *
import dsp
def ru(a, b): return dsp.ru(a, b)

def taiko(f=62, d=0.32, slap=0.5, dur=1.4):
    """a big Japanese drum: the skin drops onto its note, the body answers, the stick slaps"""
    b = env(sweep(f * 2.4, f, dur, 0.018), 0, 0.01, d)
    body = env(modal([f * 1.5, f * 2.02, f * 2.9, f * 3.6], [d * 0.6, d * 0.5, d * 0.3, d * 0.2], [1, 0.8, 0.5, 0.35], dur), 0, 0, d * 0.7)
    s = env(noise(0.12, 260, 2600), 0, 0, 0.018)
    return sat(mix((b, 1.0), (body, 0.55), (s, slap)), 1.8)

def crack(bright=1.0, d=0.02):
    """the snap of a shot: a 1 ms click, a hiss of gas"""
    a = env(noise(0.05, 1200, 16000), 0, 0.0006, 0.0025)
    b = sat(env(noise(max(0.25, d * 8), 380, 4800), 0, 0.002, d), 6)
    return punch(mix((shelf(a, 5000, 5 * bright), 0.8), (b, 0.8)), 1.5)

def crunch(lo=220, hi=2400, d=0.1, drive=7):
    """the torn middle of a blast: noise driven hard, its top closing as it dies"""
    x = sat(env(noise(d * 9, lo, hi), 0.001, 0.01, d), drive)
    return band(lpsweep(x, hi * 2.2, lo * 1.6, d * 1.6), lo * 0.8, 9000, 1)

def thump(f0=150, f1=52, d=0.12, tau=0.03, dur=0.6):
    return env(sweep(f0, f1, dur, tau), 0, 0.004, d)

def gas(lo=200, hi=6000, up=0.004, d=0.25, dur=1.2, f0=6000, f1=500):
    """powder smoke rolling out: noise whose top closes"""
    return lpsweep(env(noise(dur, lo, hi), up, 0.01, d), f0, f1, d * 0.6)

def clack(p=1.0):
    """clockwork: a latch, a pawl or a breech snapping"""
    f = pick("rpg80/lock_01", "rpg80/lock_02", "rpg80/lock_03", "metalwood/tools_01", "metalwood/tools_03", "metalwood/tools_05",
        "metalwood/tools_09", "sfx100/switch_02", "metalwood/lock_open_01")
    return hp(rec(f, p * ru(0.92, 1.08), dur=0.25), 220)

def ratchet(count=6, span=0.35, p=1.0, slow=0.0):
    """a pawl running over a gear wheel"""
    out = []
    for k in range(count):
        t = span * (k / count) ** (1 + slow)
        c = mix((modal([ru(1500, 1700) * p, 2650 * p, 4120 * p], [0.012, 0.008, 0.005]), 0.7), (env(noise(0.02, 900, 7000), 0, 0, 0.003), 0.6))
        out.append((c, ru(0.6, 1.0), t))
    return mix(*out)

def clang(f=420, d=0.35, kind="plate", dur=None):
    """struck iron"""
    R = {"plate": [1.0, 1.58, 2.24, 2.92, 3.46, 4.13, 5.07, 6.21, 7.6], "bell": BELL}[kind]
    fs = [f * r * ru(0.985, 1.015) for r in R]
    return mix((modal(fs, [d / (1 + 0.35 * i) for i in range(len(fs))], dur=dur), 1.0), (env(noise(0.04, 1500, 12000), 0, 0, 0.004), 0.5))

def rubble(count=14, span=0.9, p=0.8):
    L = ["rpg80/item_stone_01", "rpg80/item_stone_02", "rpg80/item_stone_03", "breakfall/bfh1_rock_falling_01", "breakfall/bfh1_rock_falling_02",
        "breakfall/bfh1_rock_falling_04", "breakfall/bfh1_rock_falling_06", "breakfall/bfh1_rock_hit_01", "sfx100v2/sfx100v2_stones_01", "sfx100v2/sfx100v2_stones_02"]
    return scatter(lambda i: rec(pick(*L), p * ru(0.7, 1.35)), count, span)

def iron(count=7, span=0.7, p=1.0):
    """bits of clockwork raining down: cogs, rivets, springs"""
    L = ["breakfall/bfh1_metal_falling_01", "breakfall/bfh1_metal_falling_02", "breakfall/bfh1_metal_falling_03", "breakfall/bfh1_metal_falling_04",
        "metalwood/misc_10", "metalwood/tools_10", "metalwood/tools_08", "sfx100/metal_03", "sfx100/metal_08", "sfx100v2/sfx100v2_metal_01"]
    return hp(scatter(lambda i: rec(pick(*L), p * ru(0.8, 1.6)), count, span), 200)

def splinters(count=7, span=0.4, p=1.0):
    d = "x_independent_nu_ljudbank-wood_crack_hit_destruction/wood_impact/"
    return scatter(lambda i: rec(d + "crack%02d.mp3" % dsp.rng.integers(1, 11), p * ru(0.8, 1.4), dur=0.5), count, span)

def spark(dur=0.4, dens=60, d=0.12, lo=1500):
    """electric crackle: sparse random snaps"""
    m = n(dur); t = np.arange(m) / SR; x = np.zeros((m, 2))
    k = dsp.rng.random((m, 1)) < (dens * np.exp(-t / d) / SR * 6)[:, None]
    x += k * dsp.rng.uniform(-1, 1, (m, 2))
    y = band(x, lo, 14000, 1) + 0.6 * band(x, 500, 3500, 1)
    return y / (np.abs(y).max() + 1e-9)

def arc(dur=0.5, f=110, d=0.12):
    """a lightning arc: a torn buzz with crackle on it"""
    t = np.arange(n(dur)) / SR
    w = np.cumsum(dsp.rng.standard_normal(len(t))) / 60; w = w - np.linspace(0, w[-1], len(w))
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.5 * np.sin(2 * np.pi * 37 * t + w))) / SR
    z = np.sign(np.sin(ph)) * (0.5 + 0.5 * np.abs(np.sin(ph * 3.01)))
    z = st(z) * (0.4 + dsp.rng.random((len(t) // 90 + 1, 1)).repeat(90, 0)[:len(t)])
    z = band(z, 700, 9500, 1)
    return mix((env(z / np.abs(z).max(), 0, 0.02, d), 0.8), (spark(dur, 90, d), 0.8), (env(noise(0.05, 1500, 15000), 0, 0, 0.005), 0.9))

def flame(dur=0.9, up=0.05, d=0.22, p=1.0):
    """fire catching the air"""
    m = n(dur); a = lpsweep(noise(dur, 90, 9000), 3800 * p, 500 * p, d)
    k = np.interp(np.arange(m), np.linspace(0, m, 90), dsp.rng.uniform(0.45, 1, 90))
    r = env(a * k[:, None], up, 0.03, d)
    c = env(spark(dur, 26, d * 2, 900), up, 0, d * 1.6)
    return mix((r / np.abs(r).max(), 1.0), (c, 0.25))

def air(f0, f1, up, down, dur=None, q=1.2):
    """something big moving through the air: band noise that rises, passes and falls"""
    dur = dur or up + down * 4; x = noise(dur, 60, 14000); m = len(x); t = np.arange(m) / SR
    f = np.where(t < up, f0 + (f1 - f0) * (t / up) ** 2, f0 * 0.8 + (f1 - f0 * 0.8) * np.exp(-np.maximum(0, t - up) / down))
    out = np.zeros_like(x); s1 = np.zeros(2); s2 = np.zeros(2)
    B = 64
    from scipy.signal import iirpeak
    z = np.zeros((2, 2))
    for i in range(0, m, B):
        w = min(0.95, f[i] / (SR / 2)); b, a = iirpeak(max(w, 0.002), q)
        out[i:i + B], z = lfilter(b, a, x[i:i + B], axis=0, zi=z)
    return swell(out / (np.abs(out).max() + 1e-9), up, down)

def shimmer(root=880, count=7, span=0.35, d=0.35, up=True, scale=(0, 2, 5, 7, 9, 12, 14, 17, 19, 24)):
    """small glass bells climbing (or falling) a pentatonic ladder"""
    L = []
    for k in range(count):
        s = scale[(k if up else count - 1 - k) % len(scale)] + 12 * ((k if up else count - 1 - k) // len(scale))
        f = root * 2 ** (s / 12)
        L.append((modal([f, f * 2.0, f * 3.01, f * 4.2], [d, d * 0.5, d * 0.25, d * 0.12], [1, 0.35, 0.22, 0.12], d * 6, 0.6), 0.75 + 0.05 * k, span * k / count))
    return mix(*L)

def koto(f, dur=1.6, bright=0.55):
    """a plucked koto string with its nail"""
    return mix((env(pluck(f, dur, bright), 0, 0.02, dur * 0.3), 1.0), (env(pluck(f * 2.003, dur * 0.6, 0.4), 0, 0, dur * 0.12), 0.25), (env(noise(0.02, 1800, 9000), 0, 0, 0.002), 0.25))

def tube(x, f, fb=0.6, wetk=0.5):
    """a voice inside an iron body: a tuned comb with a dull return"""
    D = int(SR / f); a = np.zeros(D + 2); a[0] = 1; a[D] = -fb * 0.7; a[D + 1] = -fb * 0.3
    y = lfilter([1], a, np.concatenate([x, np.zeros((n(0.35), 2))]), axis=0)
    y /= np.abs(y).max() + 1e-9
    return mix((x, 1 - wetk), (y, wetk))

def growl_am(x, f=28, k=0.5):
    """a throat (or a gear train) fluttering"""
    t = np.arange(len(x)) / SR
    return x * (1 - k + k * np.abs(np.sin(np.pi * f * t + 0.4 * np.sin(17 * t))))[:, None]

def choir(f, dur=2.5, vowel=(520, 900, 2500), voices=6, up=0.25, d=0.9):
    """a low men's choir: detuned saws through vowel formants"""
    t = np.arange(n(dur)) / SR; y = np.zeros((len(t), 2))
    for v in range(voices):
        vib = 1 + 0.004 * np.sin(2 * np.pi * ru(4.2, 5.6) * t + ru(0, 6)) + ru(-0.006, 0.006)
        ph = 2 * np.pi * np.cumsum(f * vib) / SR + ru(0, 6)
        s = sum(np.sin(ph * k) / k for k in range(1, 26)); p = ru(-0.7, 0.7)
        y[:, 0] += s * (1 - p); y[:, 1] += s * (1 + p)
    o = sum(band(y, F * 0.85, F * 1.18, 1) * g for F, g in zip(vowel, (1.0, 0.7, 0.3))) + lp(y, f * 1.6, 1) * 0.35
    o = o + noise(dur, 900, 5000) * 0.02 * np.abs(o).max()
    return swell(o / np.abs(o).max(), up, d)

def horn(notes, dur, bright=1.0, dist=0.35, voices=3):
    """war horns: notes = [(freq, at, length)]; brass whose top opens as it is blown harder"""
    L = []
    for f, at, ln in notes:
        for v in range(voices):
            m = n(ln + 0.5); t = np.arange(m) / SR; g = 1 + ru(-0.004, 0.004)
            fr = f * g * (1 - 0.06 * np.exp(-t / 0.05)) * (1 + 0.003 * np.sin(2 * np.pi * 5 * t) * np.clip(t - 0.5, 0, 1))
            ph = 2 * np.pi * np.cumsum(fr) / SR
            e = np.clip(t / ru(0.06, 0.12), 0, 1) * np.where(t < ln, 1, np.exp(-(t - ln) / 0.14)) * (0.8 + 0.2 * np.clip(t / ln, 0, 1))
            s = np.zeros(m)
            for k in range(1, 22): s += np.sin(ph * k) / k * np.clip(e * 1.25 * bright - k * 0.028, 0, 1)
            L.append((st(sat(s * e, 1.4)) * np.array([1 - ru(-.5, .5), 1 + ru(-.5, .5)]), 1.0 / voices, at + ru(0, 0.03)))
    x = mix(*L); x = x + band(x, 300, 1100, 1) * 0.6 * bright
    return verb(x / np.abs(x).max(), "vast", dist)
