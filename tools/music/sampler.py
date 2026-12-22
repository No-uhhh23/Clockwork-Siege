"""A small offline orchestra: recorded samples (VSCO 2 CE, VCSL, GM soundfonts), modelled taiko, one hall, stem mixing."""
import glob, json, os, re, subprocess, tempfile
import numpy as np
import soundfile as sf
from numba import njit
from scipy import signal

SR = 44100
ROOT = os.environ.get("KS_SAMPLES", os.path.expanduser("~/ks_samples"))
CACHE = os.path.join(ROOT, "cache")
os.makedirs(CACHE, exist_ok=True)
NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


@njit(cache=True, fastmath=True)
def _mix(dst, src, start, ratio, n_hold, n_att, n_rel, gl, gr, ls, le, sw0, sw1, lpk):
    """One note: cubic resampling, looped sustain, swell sw0 -> sw1 over the held part, one-pole low-pass (lpk = 1: open)."""
    M = src.shape[1]
    N = dst.shape[1]
    pos = 0.0
    zl = 0.0
    zr = 0.0
    total = n_hold + n_rel
    for i in range(total):
        if le > 0:
            while pos >= le:
                pos -= le - ls
        k = int(pos)
        if k + 2 >= M:
            break
        f = pos - k
        k0 = k - 1 if k > 0 else 0
        a0 = src[0, k0]; b0 = src[0, k]; c0 = src[0, k + 1]; d0 = src[0, k + 2]
        a1 = src[1, k0]; b1 = src[1, k]; c1 = src[1, k + 1]; d1 = src[1, k + 2]
        l = b0 + 0.5 * f * (c0 - a0 + f * (2 * a0 - 5 * b0 + 4 * c0 - d0 + f * (3 * (b0 - c0) + d0 - a0)))
        r = b1 + 0.5 * f * (c1 - a1 + f * (2 * a1 - 5 * b1 + 4 * c1 - d1 + f * (3 * (b1 - c1) + d1 - a1)))
        zl += lpk * (l - zl)
        zr += lpk * (r - zr)
        e = 1.0
        if i < n_att:
            e = i / n_att
        u = i / n_hold if i < n_hold else 1.0
        e *= sw0 + (sw1 - sw0) * u
        if i >= n_hold:
            q = 1.0 - (i - n_hold) / n_rel
            e *= q * q
        j = start + i
        if 0 <= j < N:
            dst[0, j] += zl * e * gl
            dst[1, j] += zr * e * gr
        pos += ratio


def _stereo(x):
    x = np.asarray(x, np.float32)
    return np.stack([x, x]) if x.ndim == 1 else x.T[:2].copy() if x.shape[1] > 1 else np.stack([x[:, 0], x[:, 0]])


def load(path):
    """Any audio file as float32 (2, n) at SR."""
    if path.endswith(".mp3"):
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
        return np.frombuffer(raw, np.float32).reshape(-1, 2).T.copy()
    x, sr = sf.read(path, dtype="float32", always_2d=True)
    x = _stereo(x)
    return x if sr == SR else signal.resample_poly(x, SR, sr, axis=1).astype(np.float32)


def f0(x, guess_midi):
    """Fine pitch of a sample near guess_midi (or an octave off it): cents of error and the octave shift."""
    m = x.mean(0)
    a = int(0.25 * SR)
    seg = m[a:a + 32768] if len(m) > a + 8192 else m[:32768]
    seg = seg * np.hanning(len(seg))
    S = np.abs(np.fft.rfft(seg, 1 << 18))
    fr = SR / (1 << 18)
    best = (-1, 0, 0)
    for o in (-12, 0, 12, 24):
        for c in range(-90, 91, 5):
            f = 440 * 2 ** ((guess_midi + o + c / 100 - 69) / 12)
            s = 0.0
            for h in range(1, 9):
                b = int(f * h / fr)
                if b < len(S) - 3:
                    s += np.log1p(S[b - 2:b + 3].max() * 30) / h ** 0.35
            # an octave too low also hits every partial: ask that the odd ones exist
            odd = [int(f * h / fr) for h in (1, 3, 5)]
            s *= 0.6 + 0.4 * min(1.0, 6 * np.mean([S[b - 2:b + 3].max() for b in odd]) / (S.max() + 1e-9))
            if s > best[0]:
                best = (s, o, c)
    return best[1], best[2]


class Inst:
    """Zones: midi, vel (0..1 top of layer), audio, loop."""

    def __init__(s, name, sustain=True, gain=1.0):
        s.name, s.sustain, s.gain, s.z = name, sustain, gain, []

    def add(s, midi, vel, x, loop=None, tune=0.0):
        pk = np.abs(x).max()
        if pk < 1e-5:
            return
        on = int(np.argmax(np.abs(x).max(0) > pk * 0.03))   # cut the silence before the attack
        x = x[:, max(0, on - 60):]
        x[:, :40] *= np.linspace(0, 1, 40, dtype=np.float32)
        lo = loop
        if s.sustain and lo is None:
            n = x.shape[1]
            env = np.sqrt(signal.oaconvolve(x.mean(0) ** 2, np.ones(4410) / 4410, "same").clip(0))
            good = np.where(env > env.max() * 0.45)[0]
            b = min(int(good[-1]), n - 2000)
            a = int(max(0.35 * b, min(0.5 * SR, 0.4 * b)))
            xf = min(int(0.35 * SR), (b - a) // 3)
            if xf > 1000:   # crossfaded loop: the end of the region fades into what precedes its start
                w = np.linspace(0, 1, xf, dtype=np.float32)
                x[:, b - xf:b] = x[:, b - xf:b] * np.sqrt(1 - w) + x[:, a - xf:a] * np.sqrt(w) if a >= xf else x[:, b - xf:b]
                lo = (a, b)
        a = int(0.05 * SR); rms = np.sqrt((x[:, a:a + int(0.6 * SR)] ** 2).mean()) if s.sustain else np.sqrt(np.sort((x ** 2).mean(0))[-4000:].mean())
        s.z.append(dict(m=midi, v=vel, x=x / max(rms, 1e-6) * 0.1, loop=lo, tune=tune))

    def pick(s, midi, vel, rr):
        vs = sorted({z["v"] for z in s.z if abs(z["m"] - midi) <= 7} or {z["v"] for z in s.z})
        v = next((q for q in vs if vel <= q + 1e-6), vs[-1])
        c = sorted((z for z in s.z if z["v"] == v), key=lambda z: (abs(z["m"] - midi), z["m"]))
        d0 = abs(c[0]["m"] - midi)
        near = [z for z in c if abs(z["m"] - midi) <= d0 + (0 if s.sustain else 1)]
        return near[rr % len(near)]


def _vsco(name, pattern, layers, sustain=True, gain=1.0):
    I = Inst(name, sustain, gain)
    files = [f for f in glob.glob(os.path.join(ROOT, "minicut_*/package/VSCO-2-CE", pattern))]
    memo_p = os.path.join(CACHE, name + ".tune.json")
    memo = json.load(open(memo_p)) if os.path.exists(memo_p) else {}
    for f in sorted(files):
        b = os.path.basename(f)
        m = re.search(r"_([A-G])(#?)(\d)_v(\d)", b)
        midi = NOTE[m[1]] + (1 if m[2] else 0) + 12 * (int(m[3]) + 1)
        x = load(f)
        if b not in memo:
            memo[b] = f0(x, midi)
        o, c = memo[b]
        I.add(midi + 12, layers.get(int(m[4]), 1.0), x, tune=c / 100)
    json.dump(memo, open(memo_p, "w"))
    return I


def _tiny(name, sustain=True, gain=1.0):
    base = os.path.join(ROOT, "tiny-orchestra/package/samples")
    man = json.load(open(base + "/manifest.json"))["instruments"][name]
    I = Inst(name, sustain, gain)
    for s in man["samples"]:
        x = load(os.path.join(base, s["file"]))
        I.add(s.get("midi", 60), s.get("vel", 1.0), x, tune=0.0)
    return I


def _sf2(name, font, bank, prog, lo, hi, step=2, vels=(60, 115), dur=3.6, sustain=True, gain=1.0):
    """Note recordings of one soundfont preset (fluidsynth, no effects), cached as one wav."""
    import mido
    font = {"ms": "/usr/share/sounds/sf2/MuseScore_General_Full.sf2", "fluid": "/usr/share/sounds/sf2/FluidR3_GM.sf2",
            "flor": os.path.join(ROOT, "florestan_choir.sf2")}[font]
    wav = os.path.join(CACHE, f"{name}_{bank}_{prog}_{lo}_{hi}_{step}_{len(vels)}.wav")
    gap = dur + 1.4
    notes = [(m, v) for v in vels for m in range(lo, hi + 1, step)]
    if not os.path.exists(wav):
        mf = mido.MidiFile(ticks_per_beat=1000)
        tr = mido.MidiTrack(); mf.tracks.append(tr)
        tr.append(mido.MetaMessage("set_tempo", tempo=1000000, time=0))
        tr.append(mido.Message("control_change", control=0, value=bank))
        tr.append(mido.Message("program_change", program=prog))
        for m, v in notes:
            tr.append(mido.Message("note_on", note=m, velocity=v, time=0))
            tr.append(mido.Message("note_off", note=m, velocity=0, time=int(dur * 1000)))
            tr.append(mido.Message("control_change", control=11, value=127, time=int((gap - dur) * 1000)))
        t = tempfile.mktemp(".mid"); mf.save(t)
        subprocess.run(["fluidsynth", "-q", "-ni", "-R", "0", "-C", "0", "-g", "0.8", "-r", str(SR), "-o", "synth.midi-bank-select=gs",
                        "-F", wav, "-O", "float", font, t], check=True, capture_output=True)
    X = load(wav)
    I = Inst(name, sustain, gain)
    for i, (m, v) in enumerate(notes):
        a = int(i * gap * SR)
        b = a + int((dur - 0.05 if sustain else gap - 0.1) * SR)
        I.add(m, 1.0 if v == vels[-1] else v / 127, X[:, a:b].copy())
    return I


def _game_koto():
    """The game's own koto string (assets/sfx/koto): the score and the stingers' live runs share one instrument."""
    I = Inst("kotog", False)
    d = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/sfx/koto")
    for m in range(45, 93): I.add(m, 1.0, load(f"{d}/{m}.ogg"))
    return I


# instruments made of two: the koto has a harp's body, the shakuhachi a real flute's
BLEND = {"koto": (("kotog", .6), ("harp", .75)), "shaku": (("flute", .9), ("shakug", .35))}
_bank = {}
_defs = {
    "vln": lambda: _vsco("vln", "Strings/Violin Section/susVib/*.wav", {1: .55, 2: 1.0}),
    "vc": lambda: _vsco("vc", "Strings/Cello Section/susvib/*.wav", {1: .55, 3: 1.0}),
    "spic": lambda: _vsco("spic", "Strings/Cello Section/spic/*.wav", {1: .6, 2: 1.0}, sustain=False),
    "horn": lambda: _vsco("horn", "Brass/F Horn/sus/*.wav", {1: .3, 2: .55, 3: .8, 4: 1.0}),
    "tbn": lambda: _vsco("tbn", "Brass/Tenor Trombone/sus/*.wav", {1: .45, 2: .75, 3: 1.0}),
    "tuba": lambda: _vsco("tuba", "Brass/Tuba/sus/*.wav", {1: .45, 2: .75, 3: 1.0}),
    "vla": lambda: _tiny("violas"), "cb": lambda: _tiny("basses"), "tpt": lambda: _tiny("trumpet"),
    "flute": lambda: _tiny("flute"), "oboe": lambda: _tiny("oboe"), "clar": lambda: _tiny("clarinet"), "bsn": lambda: _tiny("bassoon"),
    "harp": lambda: _tiny("harp", False), "pizz": lambda: _tiny("celliPizz", False), "vpizz": lambda: _tiny("violinsPizz", False),
    "glock": lambda: _tiny("glockenspiel", False), "marimba": lambda: _tiny("marimba", False), "timp": lambda: _tiny("timpani", False),
    "timproll": lambda: _tiny("timpaniRoll"),
    "choir": lambda: _sf2("choir", "ms", 0, 52, 41, 82), "choirf": lambda: _sf2("choirf", "flor", 0, 52, 41, 82),
    "ooh": lambda: _sf2("ooh", "ms", 0, 53, 45, 82),
    "kotog": lambda: _game_koto(), "shami": lambda: _sf2("shami", "ms", 0, 106, 45, 88, sustain=False, dur=1.6),
    "shakug": lambda: _sf2("shaku", "ms", 0, 77, 55, 90), "bells": lambda: _sf2("bells", "ms", 0, 14, 48, 84, 3, sustain=False, dur=3.6),
    "trem": lambda: _sf2("trem", "ms", 20, 44, 55, 94), "ltrem": lambda: _sf2("ltrem", "ms", 40, 44, 36, 67),
    "fvln": lambda: _sf2("fvln", "ms", 20, 48, 55, 96),
}


def inst(n):
    if n not in _bank:
        _bank[n] = _defs[n]()
    return _bank[n]


# ---------------------------------------------------------------------------------------------------------- drums
def _env(n, d):
    return np.exp(-np.arange(n) / SR / d)


def _bp(x, lo, hi):
    return signal.sosfilt(signal.butter(2, [lo, hi], "bandpass", fs=SR, output="sos"), x)


def taiko(f, dec, bend, stick, seed, hard=1.0):
    """A barrel drum: membrane modes with a pitch that drops from the blow, the body's boom and the bachi's crack."""
    r = np.random.default_rng(seed)
    n = int(SR * dec * 5)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for ratio, a, dk in ((1, 1, 1), (1.5, .55, .55), (1.98, .42, .42), (2.44, .28, .33), (2.94, .2, .26), (3.6, .14, .2), (4.3, .1, .15)):
        ff = f * ratio * r.uniform(.992, 1.008)
        ph = 2 * np.pi * np.cumsum(ff * (1 + bend * np.exp(-t / .035))) / SR
        y += a * np.sin(ph) * np.exp(-t / (dec * dk))
    m = int(.09 * SR)
    ns = r.standard_normal(n)
    y += .5 * hard * _bp(ns, f * 3, min(f * 14, 5000)) * _env(n, .028)
    y[:m] += (stick * hard * _bp(ns, 1800, 7500) * _env(n, .006))[:m]
    y = np.tanh(y * 1.5 * hard) / np.tanh(1.5)
    y[:30] *= np.linspace(0, 1, 30)
    return (y / np.abs(y).max()).astype(np.float32)


def _ens(fn, k, spread, width, seed):
    """k players of one drum, not quite together, across the stage."""
    r = np.random.default_rng(seed)
    out = None
    for i in range(k):
        y = fn(seed * 97 + i, r)
        d = int(abs(r.normal(0, spread)) * SR)
        p = (i / max(1, k - 1) - .5) * 2 * width if k > 1 else 0
        a = (p + 1) * np.pi / 4
        if out is None:
            out = np.zeros((2, len(y) + int(.12 * SR)), np.float32)
        m = min(len(y), out.shape[1] - d)
        out[0, d:d + m] += y[:m] * np.cos(a)
        out[1, d:d + m] += y[:m] * np.sin(a)
    return out / np.abs(out).max()


_drums = {}


def drum(kind, rr):
    key = (kind, rr % 5)
    if key in _drums:
        return _drums[key]
    s = rr % 5 + 11
    base = os.path.join(ROOT, "tiny-orchestra/package/samples/")
    vs = os.path.join(ROOT, "minicut_music-samples-2/package/VSCO-2-CE/VSCO 1 Percussion/drums/bass/")
    if kind == "O":     # odaiko: the great drum, over a concert bass drum
        y = _ens(lambda q, r: taiko(58 * r.uniform(.97, 1.03), .62, .55, .22, q), 3, .007, .35, s)
        b = load(vs + ("bdrum_fff_1.wav", "bdrum_fff_2.wav", "bdrum_ff_1.wav")[rr % 3])
        b = b / np.abs(b).max()
        n = max(y.shape[1], b.shape[1]); o = np.zeros((2, n), np.float32); o[:, :y.shape[1]] += y * .8; o[:, :b.shape[1]] += b * .55
        y = o
    elif kind == "o":   # one soft odaiko, far away
        y = _ens(lambda q, r: taiko(56 * r.uniform(.98, 1.02), .7, .3, .03, q, .5), 1, 0, 0, s)
    elif kind == "t":   # nagado ensemble
        y = _ens(lambda q, r: taiko(98 * r.uniform(.95, 1.06), .3, .5, .5, q), 5, .008, .8, s)
    elif kind == "h":   # higher nagado, tight
        y = _ens(lambda q, r: taiko(150 * r.uniform(.95, 1.06), .2, .4, .6, q), 4, .007, .75, s)
    elif kind == "s":   # shime-daiko
        y = _ens(lambda q, r: taiko(330 * r.uniform(.97, 1.03), .07, .25, .9, q), 3, .005, .6, s)
    elif kind == "k":   # ka: sticks on the rim
        def ka(q, r):
            n = int(.12 * SR); z = np.random.default_rng(q).standard_normal(n); f = r.uniform(950, 1250); t = np.arange(n) / SR
            y = (np.sin(2 * np.pi * f * t) + .6 * np.sin(2 * np.pi * f * 2.31 * t)) * _env(n, .014) + .8 * _bp(z, 2000, 8000) * _env(n, .008)
            return (y / np.abs(y).max()).astype(np.float32)
        y = _ens(ka, 4, .006, .8, s)
    elif kind == "c": y = load(base + ("cymbal/crash1.mp3", "cymbal/crash2.mp3")[rr % 2])
    elif kind == "w": y = load(base + "cymbal/swell1.mp3")
    elif kind == "x": y = load(base + ("cymbal/soft1.mp3", "cymbal/soft2.mp3")[rr % 2])
    elif kind == "n": y = load(base + ("snare/hit1.mp3", "snare/hit2.mp3")[rr % 2])
    elif kind == "R": y = load(base + "snareRoll/roll1.mp3")
    elif kind == "g":   # gong: beating low partials
        n = int(5 * SR); t = np.arange(n) / SR; r = np.random.default_rng(5); y = np.zeros((2, n))
        for f in (78, 104, 131, 187, 233, 291, 348, 422, 517, 640, 811, 990, 1240):
            for c in (0, 1):
                y[c] += np.sin(2 * np.pi * f * r.uniform(.995, 1.005) * t + r.uniform(0, 6)) * np.exp(-t / (2.6 * (100 / f) ** .4)) * (1 - np.exp(-t / (.00005 * f))) / (f / 78) ** .55
    elif kind == "W":   # clockwork: a wooden tick
        f = glob.glob(os.path.join(ROOT, "minicut_music-samples-1/package/VCSL/Idiophones/Struck Idiophones/Woodblock/*.wav"))
        y = load(sorted(f)[rr % len(f)])
    else:
        raise KeyError(kind)
    y = np.asarray(y / np.abs(y).max(), np.float32)
    _drums[key] = y
    return y


# ---------------------------------------------------------------------------------------------------------- hall + stems
_ir = None


def hall():
    """A big stone hall: early reflections, then noise whose highs die first (2.6 s low, 1.1 s high)."""
    global _ir
    if _ir is None:
        n = int(3.2 * SR); r = np.random.default_rng(3); t = np.arange(n) / SR
        out = np.zeros((2, n))
        for c in (0, 1):
            z = r.standard_normal(n)
            for lo, hi, rt, g in ((70, 250, 2.3, .8), (250, 900, 2.5, 1), (900, 2800, 2.0, .8), (2800, 7000, 1.25, .5), (7000, 14000, .7, .25)):
                out[c] += g * _bp(z, lo, hi) * 10 ** (-3 * t / rt)
            out[c] *= 1 - np.exp(-t / .018)
            for _ in range(14):
                d = int(r.uniform(.008, .075) * SR); out[c, d] += r.choice((-1, 1)) * 2.2 * (1 - d / SR / .1)
        out = np.concatenate([np.zeros((2, int(.018 * SR))), out], 1)
        _ir = (out / np.sqrt((out ** 2).sum(1, keepdims=True))).astype(np.float32)
    return _ir


class Stem:
    """A stereo bus: dry + hall send. `loop` seconds folds the ringing tail back onto the start, so the file loops."""

    def __init__(s, sec, tail=5.0, seed=1):
        s.sec = sec
        s.n = int(round(sec * SR))
        s.pre = int(.5 * SR)                        # room for what starts just before the first bar line
        s.dry = np.zeros((2, s.pre + s.n + int(tail * SR)), np.float32)
        s.wet = np.zeros_like(s.dry)
        s.r = np.random.default_rng(seed)
        s.rr = 0

    def note(s, name, midi, t, dur, vel=.7, gain=1.0, pan=0.0, att=.01, rel=.25, swell=(1, 1), wet=.35, bright=1.0, det=0.0, human=.006):
        if name in BLEND:
            for nm, g in BLEND[name]: s.note(nm, midi, t, dur, vel, gain * g, pan, att, rel, swell, wet, bright, det, 0 if nm == "harp" else human)
            return
        I = inst(name)
        s.rr += 1
        z = I.pick(midi, vel, s.rr)
        ratio = 2 ** ((midi + det / 100 - z["m"] - z["tune"]) / 12)
        vk = (.35 + .65 * vel) * gain * I.gain * (1 + s.r.normal(0, .04))
        a = (pan + 1) * np.pi / 4
        st = s.pre + int((t + (s.r.normal(0, human) if human else 0)) * SR)
        lp = 1.0 if bright >= 1 else 1 - np.exp(-2 * np.pi * (18000 * bright ** 2 + 300) / SR)
        ls, le = z["loop"] or (0, 0)
        hold = max(1, int(dur * SR))
        args = (st, ratio, hold, max(1, int(att * SR)), max(1, int(rel * SR)))
        for bus, g in ((s.dry, vk), (s.wet, vk * wet)):
            if g > 0:
                _mix(bus, z["x"], *args, g * 1.41 * np.cos(a), g * 1.41 * np.sin(a), ls, le, swell[0], swell[1], lp)

    def sec_note(s, name, midi, t, dur, n=2, width=.5, cents=6, **k):
        """A section: n desks, a hair apart in time, tuning and place."""
        pan = k.pop("pan", 0); g = k.pop("gain", 1.0) / n ** .5
        for i in range(n):
            u = (i / (n - 1) - .5) * 2 if n > 1 else 0
            s.note(name, midi, t, dur, gain=g, pan=float(np.clip(pan + u * width, -1, 1)), det=u * cents, **k)

    def hit(s, kind, t, vel=.8, gain=1.0, pan=0.0, wet=.3, rate=1.0, human=.003):
        s.rr += 1
        y = drum(kind, s.rr)
        st = s.pre + int((t + s.r.normal(0, human)) * SR)
        a = (pan + 1) * np.pi / 4
        g = gain * (vel ** 1.5) * (1 + s.r.normal(0, .05))
        lp = 1 - np.exp(-2 * np.pi * (900 + 17000 * vel ** 1.6) / SR)
        for bus, q in ((s.dry, g), (s.wet, g * wet)):
            _mix(bus, y, st, rate * (1 + s.r.normal(0, .008)), y.shape[1], 1, 1, q * 1.41 * np.cos(a), q * 1.41 * np.sin(a), 0, 0, 1.0, 1.0, lp)

    def cut(s, a, b):
        """Everyone stops dead from a to b seconds; only the hall rings on."""
        i, j = s.pre + int(a * SR), s.pre + int(b * SR); f = int(.03 * SR)
        g = np.ones(s.dry.shape[1], np.float32); g[i:j] = 0
        g[i - f:i] = np.linspace(1, 0, f); g[j - 200:j] = np.linspace(0, 1, 200)
        s.dry *= g; s.wet *= g

    def render(s, loop=True, hall_gain=1.0, hp=32, drive=0.0, low=0.0, high=0.0, pres=0.0):
        w = signal.sosfilt(signal.butter(2, 140, "highpass", fs=SR, output="sos"), s.wet, axis=1)
        ir = hall()
        y = s.dry.astype(np.float64) + hall_gain * np.stack([signal.oaconvolve(w[c], ir[c])[:s.dry.shape[1]] for c in (0, 1)])
        y = signal.sosfilt(signal.butter(2, hp, "highpass", fs=SR, output="sos"), y, axis=1)
        for f, g, typ in ((130, low, "low"), (5500, high, "high")):
            if g:
                b = signal.sosfilt(signal.butter(1, f, typ, fs=SR, output="sos"), y, axis=1)
                y = y + b * (10 ** (g / 20) - 1)
        if pres:
            y = y + signal.sosfilt(signal.butter(1, [1300, 6500], "bandpass", fs=SR, output="sos"), y, axis=1) * (10 ** (pres / 20) - 1)
        if loop:
            lead, tail = y[:, :s.pre], y[:, s.pre + s.n:]
            y = y[:, s.pre:s.pre + s.n].copy()
            y[:, :tail.shape[1]] += tail
            y[:, -s.pre:] += lead
        else:
            y = y[:, s.pre:]
        if drive:
            y = np.tanh(y * drive) / drive
        return y.astype(np.float32)
