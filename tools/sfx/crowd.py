#!/usr/bin/env python3
"""The host's voices from afar (KsField): one seamless 10 s loop per family of beasts, a pack of them calling over each other.
python3 crowd.py [family ...] -> assets/sfx/crowd/<family>.ogg + "crowd:<family>" in sfx_world.json (run after build.py: it is made of those takes).
Single calls with gaps between them, no bed: Noah wants no hiss, wind or crowd shouting, so the breathy families are fewer and duller."""
import json, os, subprocess, sys, tempfile, zlib
import numpy as np, soundfile as sf
import dsp
from build import MAN, OUT, ROOT
L = 10.0
# family: (calls in the loop, seconds kept of each, treble cut)
FAM = {"ram": (26, 1.3, 4200), "hound": (26, 1.1, 4200), "horse": (22, 1.4, 4000), "roar": (17, 1.8, 3600), "caw": (20, 1.2, 4500), "hiss": (20, 0.9, 3400),
    "chatter": (24, 1.0, 4500), "squeak": (26, 0.8, 5000), "grunt": (24, 1.2, 3600), "bellow": (10, 2.6, 3000), "moan": (13, 2.4, 3200), "creak": (20, 1.3, 3800)}

def rattle():
    """a snake's dry scales: a run of short ticks that quickens, then slows; no breath in it"""
    k = int(dsp.ru(9, 16)); t = 0.0; L = []
    for j in range(k):
        L.append((dsp.modal([dsp.ru(620, 760), dsp.ru(1350, 1600), dsp.ru(2300, 2700)], [0.02, 0.012, 0.006]), dsp.ru(0.5, 1.0) * np.sin(np.pi * (j + 1) / (k + 1)), t))
        t += dsp.ru(0.03, 0.045) * (1.5 - np.sin(np.pi * j / k))
    return dsp.mix(*L)

def loop(fam):
    calls, keep, cut = FAM[fam]; dsp.seed(zlib.crc32(("crowd" + fam).encode())); T = []
    for i in range(40):
        p = os.path.join(OUT, "v_%s.%d.ogg" % (fam, i))
        if not os.path.exists(p): break
        x = dsp.load(p); T.append(x / np.sqrt((dsp.kweight(x) ** 2).mean()))
    if fam == "hiss":   # (the breath of the takes only faintly, under the rattle)
        def level_(x): return x / np.sqrt((dsp.kweight(x) ** 2).mean())
        T = [dsp.mix((level_(rattle()), 1.0), (dsp.lp(t, 1200, 2), 0.3)) for t in T for _ in range(3)]
    N = dsp.n(L); y = np.zeros((N, 2)); last = -1
    for c in range(calls):   # spread evenly with a wide wobble, so it swells and thins but never stops; no take twice running
        i = int(dsp.rng.integers(len(T))); i = (i + 1) % len(T) if i == last else i; last = i
        x = dsp.speed(T[i], dsp.ru(0.84, 1.18))[:dsp.n(keep * dsp.ru(0.7, 1.0))].copy()
        m = min(len(x), dsp.n(0.25)); x[-m:] *= np.linspace(1, 0, m)[:, None]
        p = dsp.ru(-0.6, 0.6); at = int((c + dsp.ru(-0.45, 0.45)) * N / calls) % N
        np.add.at(y, (np.arange(len(x)) + at) % N, x * dsp.ru(0.35, 1.0) * np.array([1 - p, 1 + p]))
    z = np.concatenate([y, y, y]); z = dsp.lp(dsp.hp(z, 110), cut, 1); z = dsp.sat(z / np.abs(z).max(), 1.8)[N:2 * N]
    return z / np.abs(z).max() * 0.85

def level(x): return -0.691 + 10 * np.log10((dsp.kweight(dsp.hp(x, 120, 2)) ** 2).sum(1).mean())

if __name__ == "__main__":
    man = json.load(open(MAN)); D = os.path.join(ROOT, "crowd"); os.makedirs(D, exist_ok=True)
    for fam in sys.argv[1:] or FAM:
        x = loop(fam); p = os.path.join(D, fam + ".ogg")
        with tempfile.NamedTemporaryFile(suffix=".wav") as t:
            sf.write(t.name, x, dsp.SR, subtype="FLOAT")
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "3", p], check=True)
        S = np.abs(np.fft.rfft(x.mean(1))) ** 2; f = np.fft.rfftfreq(len(x), 1 / dsp.SR); b = (f > 120) & (f < 8000); S = S[b]
        e = (x ** 2).sum(1); e = e[:len(e) // 2205 * 2205].reshape(-1, 2205).mean(1)
        print("%-8s level %.1f  flatness %.2f  swing p90-p10 %.0f dB  length %d" % (fam, level(x), np.exp(np.log(S.reshape(-1)[:len(S) // 200 * 200].reshape(-1, 200).mean(1)).mean()) / S.mean(), 10 * np.log10(np.percentile(e, 90) / np.percentile(e, 10)), len(dsp.load(p)) - dsp.n(L)))
        man["crowd:" + fam] = {"n": 1, "g": [round(10 ** ((-20 - level(x)) / 20), 5)], "src": "loop"}
    open(MAN, "w").write("{\n" + ",\n".join("%s:%s" % (json.dumps(k), json.dumps(v, separators=(",", ":"))) for k, v in sorted(man.items())) + "\n}\n")
