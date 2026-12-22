#!/usr/bin/env python3
"""The host on the march (Sfx._horde): two seamless 6 s loops, many feet and iron, no noise bed: single footfalls, dull and near the ground.
python3 horde.py -> assets/sfx/loops/horde_feet.wav, horde_iron.wav + "horde:*" in sfx_world.json (run after build.py)."""
import json, os
import numpy as np, soundfile as sf
import dsp
from dsp import *
from parts import *
from build import MAN, ROOT
L = 6.0
K5 = "50-rpg-sound-effects/"; MW = "metalwood/"; RP = "rpg80/"

def loop(events, hi):
    N = n(L); y = np.zeros((N, 2))
    for x, k, at, p in events:
        x = x[:N]; i = (np.arange(len(x)) + int(at * SR)) % N
        np.add.at(y, i, x * k * np.array([1 - p, 1 + p]))
    z = lp(hp(np.concatenate([y, y, y]), 70), hi, 1); z = sat(z / np.abs(z).max(), 1.8)[N:2 * N]
    return z / np.abs(z).max() * 0.85

def feet():
    seed(11); E = []
    steps = [lp(rec(K5 + "footstep0%d" % i, 0.75), 2600, 1) for i in range(8)]
    for r in range(16):     # sixteen ranks, each with its own even tread, so the sound rolls and never beats like one drum
        k = int(ru(9, 13)); ph = ru(0, L); pan = ru(-0.8, 0.8); v = ru(0.35, 1.0)
        for s in range(k):
            at = (ph + s * L / k + ru(-0.03, 0.03)) % L
            E.append((mix((speed(steps[int(rng_i(8))], ru(0.85, 1.1)), 0.8), (thump(ru(130, 180), 62, 0.05), 0.75)), v * ru(0.7, 1), at, pan))
    return loop(E, 3000)

def iron():
    seed(12); E = []
    for r in range(7):      # the heavy ones: slow, deep, with plate and chain shifting
        k = int(ru(4, 7)); ph = ru(0, L); pan = ru(-0.8, 0.8); v = ru(0.5, 1.0)
        for s in range(k):
            at = (ph + s * L / k + ru(-0.04, 0.04)) % L
            x = mix((thump(ru(100, 130), 44, 0.12, 0.02, 0.5), 1.1), (crunch(200, 1200, 0.03), 0.3), (rec(MW + "metal_hit_0%d" % pick(1, 2, 3), ru(0.5, 0.65), dur=0.25), 0.16, 0.03), (rec(RP + "chain_0%d" % pick(1, 2, 3), ru(0.6, 0.8), dur=0.3), 0.2, 0.08))
            E.append((x, v * ru(0.7, 1), at, pan))
    return loop(E, 3500)

def rng_i(k): return dsp.rng.integers(k)

if __name__ == "__main__":
    man = json.load(open(MAN))
    for k, f in (("feet", feet), ("iron", iron)):
        x = f(); sf.write(os.path.join(ROOT, "loops/horde_%s.wav" % k), x, SR, subtype="PCM_16")
        man["horde:" + k] = {"n": 1, "g": [round(10 ** ((-12 - loud(x)) / 20), 5)], "src": "loop"}
    open(MAN, "w").write("{\n" + ",\n".join("%s:%s" % (json.dumps(k), json.dumps(v, separators=(",", ":"))) for k, v in sorted(man.items())) + "\n}\n")
