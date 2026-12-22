#!/usr/bin/env python3
"""The rapid-fire roar (Sfx.rip_feed): 1 s seamless loops per kind of gun on a ladder of fire rates, built from the new single shots.
python3 rip.py [kind ...]  -> assets/sfx/loops/rip_<kind>_<rate>.wav + "rip:<kind>:<rate>" in sfx_world.json (run after build.py)."""
import json, os, sys, zlib
import numpy as np, soundfile as sf
import dsp
from build import MAN, OUT, ROOT
RATES = [4, 7, 11, 16, 24, 36, 54]
# kind: (single shot it is made of, seconds of each shot kept at a slow rate, loudness, treble cut at the fastest rate)
KIND = {"gun": ("shot", 0.3, -8, 6500), "bow": ("bow", 0.28, -8, 7000), "arcane": ("cast", 0.45, -8, 5000),
        "fire": ("fireball", 0.5, -8, 4500), "drum": ("cannon", 0.7, -8, 5000)}
# (the electric arc keeps V6.2's loops: they read better)

def loop(kind, rate):
    src, tail, ld, cut = KIND[kind]; dsp.seed(zlib.crc32(("%s%d" % (kind, rate)).encode()))
    T = []
    for i in range(40):
        p = os.path.join(OUT, "%s.%d.ogg" % (src, i))
        if not os.path.exists(p): break
        x = dsp.load(p); T.append(x / np.abs(x).max())
    N = dsp.SR; y = np.zeros((N, 2))
    keep = max(0.05, min(tail, 2.2 / rate + 0.03)); last = -1
    for h in range(rate):   # an even beat with a gunner's small unevenness; each shot wraps round the loop's end
        i = int(dsp.rng.integers(len(T))); i = (i + 1) % len(T) if i == last else i; last = i
        x = dsp.speed(T[i], dsp.ru(0.94, 1.06))[:dsp.n(keep)].copy(); f = np.linspace(1, 0, len(x))[:, None]; x *= f ** 1.5
        at = int((h + dsp.ru(-0.07, 0.07)) * N / rate) % N
        np.add.at(y, (np.arange(len(x)) + at) % N, x * dsp.ru(0.8, 1.0))
    z = np.concatenate([y, y, y])   # filter and glue it as a loop
    z = dsp.hp(z, 60); k = (rate - 4) / 50.0; z = dsp.lp(z, 14000 * (1 - k) + cut * k, 1)
    z = dsp.sat(z / np.abs(z).max(), 1.6)[N:2 * N]
    g = 10 ** ((ld - dsp.loud(z)) / 20)
    return z / np.abs(z).max() * 0.9, g * np.abs(z).max() / 0.9

if __name__ == "__main__":
    man = json.load(open(MAN))
    for kind in sys.argv[1:] or KIND:
        for r in RATES:
            x, g = loop(kind, r); sf.write(os.path.join(ROOT, "loops/rip_%s_%d.wav" % (kind, r)), x, dsp.SR, subtype="PCM_16")
            man["rip:%s:%d" % (kind, r)] = {"n": 1, "g": [round(g, 5)], "src": "loop"}
    open(MAN, "w").write("{\n" + ",\n".join("%s:%s" % (json.dumps(k), json.dumps(v, separators=(",", ":"))) for k, v in sorted(man.items())) + "\n}\n")
