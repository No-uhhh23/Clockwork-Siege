#!/usr/bin/env python3
"""Loudness of each stage of tests/far_sound.gd, dB K-weighted over 120 Hz (what a TV plays): python3 far_levels.py /tmp/f [more ...]"""
import os, sys
import numpy as np, soundfile as sf
import dsp
DIST = [130, 90, 60, 35, 15]; STAGE = 6.0
for base in sys.argv[1:]:
    for b in ("music", "sfx", "far", "master"):
        p = "%s_%s.wav" % (base, b)
        if not os.path.exists(p): continue
        x, sr = sf.read(p, always_2d=True); x = x.astype(float)
        if x.shape[1] == 1: x = np.repeat(x, 2, 1)
        y = (dsp.kweight(dsp.hp(x, 120, 2)) ** 2).sum(1); o = []
        for i in range(len(DIST)):
            q = y[int((i * STAGE + 1.5) * sr):int((i + 1) * STAGE * sr)]
            o.append("%3dm %6.1f" % (DIST[i], -0.691 + 10 * np.log10(q.mean() + 1e-12)))
        print("%-22s %-7s" % (os.path.basename(base), b), " | ".join(o), " peak %.2f" % np.abs(x).max())
