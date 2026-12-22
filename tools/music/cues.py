"""The one-shots: a stinger for every V6.2 STING_SEQ name (its koto run is played live, in the realm's key), the victory
fanfare and the defeat. All in D; the game shifts the stingers to the realm's key. python3 cues.py <out dir>"""
import json, os, sys
import numpy as np
import soundfile as sf
from sampler import Stem, SR
from bake import limit, lufs
from score import AEO, CH, Piece, drums, D16, tones, voice, sing, THEME

D = 38
P = Piece(dict(bpm=112, S=16, root=D, sc=AEO), None, 8)


def brass(s, t, d, ms, v=1.0, g=1.0, sw=(1.1, .8)):
    for m in ms:
        nm = "tuba" if m < 38 else "tbn" if m < 57 else "horn" if m < 70 else "tpt"
        s.sec_note(nm, m, t, d, n=2, width=.5, vel=v, gain=.5 * g, att=.01, rel=.3, wet=.45, swell=sw, human=.003)


def choir(s, t, d, ms, g=1.0, sw=(1, 1), att=.03):
    for m in ms:
        for nm in ("choir", "choirf"): s.sec_note(nm, m, t, d, n=2, width=.8, vel=1, gain=.34 * g, att=att, rel=.5, wet=.6, swell=sw)


def strs(s, t, d, ms, g=1.0, sw=(1, 1), att=.02):
    for m in ms: s.sec_note("vc" if m < 58 else "vln", m, t, d, n=2, width=.7, vel=1, gain=.42 * g, att=att, rel=.35, wet=.45, swell=sw)


def boom(s, t, v=1.0, cym=0.0, gong=0.0):
    s.hit("O", t, v, 1.0, human=0); s.hit("t", t, v, .6, human=0)
    if cym: s.hit("c", t, 1, cym, human=0)
    if gong: s.hit("g", t, 1, gong, human=0)


def chime(s, t, ms, g=.3):
    for i, m in enumerate(ms): s.note("bells", m, t + i * .012, 2, vel=.8, gain=g, wet=.7, pan=(i % 2) - .5)


def S(sec):
    return Stem(sec, 0.6, seed=77)


OPEN, FULL = [D, D + 12, D + 19, D + 24], [D, D + 12, D + 19, D + 24, D + 27, D + 31, D + 36]


def make():
    o = {}
    def st(name, sec, fn, g):
        s = S(sec); fn(s); o[name] = (s, g)
    st("levelUp", 2.2, lambda s: (boom(s, 0, .7), brass(s, 0, .5, OPEN[1:], .8, .8), strs(s, 0, .9, [62, 69, 74], .8, (1, .5)), chime(s, 0, [74, 81])), .30)
    st("upgrade", 1.2, lambda s: (s.hit("t", 0, .75, .8, human=0), s.note("koto", 50, 0, 1, vel=1, gain=.9, wet=.5, human=0)), .20)
    st("vow", 2.8, lambda s: (boom(s, 0, .9, .25), choir(s, 0, 1.3, [50, 57, 62, 65], 1, (1.1, .5)), brass(s, 0, .9, OPEN, .9, .8), chime(s, 0, [62, 74])), .36)
    st("vowOpen", 1.4, lambda s: (s.hit("t", 0, .8, .8, human=0), choir(s, 0, .5, [57, 62], .5, (1, .4))), .22)
    st("godMode", 4.6, lambda s: (boom(s, 0, 1, .5, .5), choir(s, 0, 2.6, [50, 57, 62, 65, 69, 74], 1.1, (1.15, .7)), brass(s, 0, 1.6, FULL, 1, .9), boom(s, 1.07, .9), boom(s, 1.6, .9), chime(s, 0, [62, 69, 74])), .52)
    st("ascend", 5.2, lambda s: (boom(s, 0, 1, .5, .5), choir(s, 0, 1.6, [50, 58, 62, 65, 70], 1, (.9, 1.1)), brass(s, 0, 1.5, [34, 46, 53, 58, 62, 70], 1, .9, (.9, 1.1)), boom(s, 1.607, 1, .5),
        choir(s, 1.607, 2.4, [50, 57, 62, 69, 74], 1.2, (1.1, .7)), brass(s, 1.607, 2.0, [38, 50, 57, 62, 69, 74], 1, .9), chime(s, 1.607, [74, 81, 86])), .55)
    st("castleUp", 3.0, lambda s: (boom(s, 0, .95, .3), brass(s, 0, .4, [38, 50, 57, 62], .95, .9), boom(s, .4, .8), brass(s, .402, 1.2, [34, 46, 58, 62, 65], .95, .9), s.hit("k", 0, 1, .4)), .38)
    st("enshrine", 4.0, lambda s: (boom(s, 0, .8, 0, .5), choir(s, 0, 2.2, [50, 57, 62, 64, 69], .9, (.7, 1.0), .2), chime(s, 0, [62, 69, 74], .5)), .38)
    st("unlock", 1.4, lambda s: (s.hit("t", 0, .75, .8, human=0), chime(s, 0, [74, 81], .3)), .20)
    st("enhance", .9, lambda s: s.hit("t", 0, .55, .9, human=0), .13)
    st("confirm", .7, lambda s: (s.hit("h", 0, .6, .9, human=0), s.hit("k", 0, .6, .3, human=0)), .15)
    st("relicDrop", 1.5, lambda s: (strs(s, 0, 1.25, [74, 81, 86], .6, (.1, 1.2), .3), s.hit("w", 0, .5, .3)), .16)
    st("gearDrop", 1.1, lambda s: strs(s, 0, .9, [69, 74, 81], .6, (.1, 1.2), .3), .13)
    st("gearGet", 1.4, lambda s: (s.hit("t", 0, .8, .8, human=0), brass(s, 0, .25, [57, 62], .7, .6), chime(s, 0, [74], .3)), .22)
    st("waveStart", 4.0, lambda s: (boom(s, 0, 1, .4, .35), brass(s, 0, 1.7, [38, 45, 50, 57], 1, 1, (.8, 1.25)), brass(s, 0, .25, [62, 69], 1, .8), boom(s, .402, .8), boom(s, .536, .85), choir(s, 0, 1.6, [50, 57], .8, (.8, 1.1))), .52)
    st("waveClear", 4.2, lambda s: (boom(s, 0, .85, .3), brass(s, 0, .4, [46, 53, 58, 62], .85, .8), brass(s, .536, 1.7, [50, 57, 62, 66, 69], .85, .8, (1, .6)), strs(s, .536, 2.0, [62, 66, 69, 74], .7, (1, .4)), chime(s, .536, [74, 81])), .44)
    st("prep", 1.4, lambda s: (s.hit("O", 0, .7, .8, human=0), s.hit("t", .134, .5, .5), s.hit("t", .268, .7, .6)), .24)
    st("overdrive", 3.0, lambda s: (boom(s, 0, 1, .5), brass(s, 0, 1.2, FULL, 1, 1, (.8, 1.2)), [s.hit("t", .134 * i, .6 + .05 * i, .6) for i in range(1, 8)], boom(s, 1.07, 1, .4)), .52)
    st("possessIn", 1.8, lambda s: (strs(s, 0, .58, [50, 57, 62, 69], .6, (.05, 1.2), .3), boom(s, .6, .7)), .24)
    st("timeStop", 4.8, lambda s: (s.hit("g", 0, 1, .9, human=0, rate=.8), s.hit("O", 0, .9, .6, human=0, rate=.7), choir(s, 0, 2.6, [50, 51, 57, 63], .5, (.9, .3))), .46)
    st("bossDie", 9.0, lambda s: (boom(s, 1.5, 1, .6, .6), choir(s, 1.5, 1.6, [50, 58, 62, 65, 70], 1.1, (1.1, .9)), brass(s, 1.5, 1.5, [34, 46, 53, 58, 62, 65], 1, 1), boom(s, 3.1, .95, .4), brass(s, 3.1, .75, [36, 48, 55, 60, 64, 67], 1, 1),
        choir(s, 3.1, .8, [48, 55, 60, 64, 67], 1), boom(s, 3.9, 1, .6, .5), choir(s, 3.9, 3.0, [50, 57, 62, 66, 69, 74], 1.2, (1.1, .6)), brass(s, 3.9, 2.6, [38, 50, 57, 62, 66, 69, 74], 1, 1, (1.1, .6)), strs(s, 3.9, 3, [74, 78, 81, 86], .8, (1.1, .5)), chime(s, 3.9, [74, 78, 81])), .60)
    st("gateBreak", 3.4, lambda s: (boom(s, 0, 1, .6, .7), s.hit("O", 0, 1, 1, rate=.75, human=0), brass(s, 0, 1.4, [38, 39, 45, 50, 51, 57], 1, 1, (1.2, .5)), choir(s, 0, 1.3, [50, 51, 56, 62], .9, (1.1, .4))), .46)
    st("rally", .9, lambda s: (s.hit("t", 0, .8, .8, human=0), s.hit("t", .134, .6, .6), s.hit("k", 0, .8, .3)), .18)

    # the blow that brings in the full orchestra, or a boss
    st("_lift", 3.4, lambda s: (boom(s, 0, 1, .55, .35), brass(s, 0, .55, [38, 45, 50, 57, 62], 1, .9), choir(s, 0, .7, [50, 57, 62, 69], .9, (1.1, .5)), s.hit("t", .02, 1, .5)), .42)

    # defeat: the hall after the last blow; a lone cello remembers the tune
    def lost(s):
        s.hit("g", 0, 1, .7, human=0, rate=.85); s.hit("O", 0, 1, 1, human=0, rate=.8)
        choir(s, .1, 5.0, [38 + 12, 57, 62, 65], .7, (.9, .4), .3); s.sec_note("ltrem", 38, .2, 5, n=2, gain=.4, vel=.8, att=.5, rel=1.5, swell=(1, .3), wet=.6)
        for t, d, m in ((3.6, 1.7, 50), (5.2, .8, 57), (5.9, 1.0, 58), (6.8, .5, 57), (7.2, 1.2, 55), (8.3, 3.2, 53)): s.note("vc", m, t, d * 1.05, vel=.7, gain=.9, att=.08, rel=.5, wet=.8, swell=(.8, 1))
        for m in (38, 50, 53, 57): s.sec_note("vc", m, 8.3, 3.4, n=2, vel=.4, gain=.35, att=.5, rel=1.6, wet=.7, swell=(1, .3))
        for i in range(4): s.hit("o", 4.5 + i * 1.6, .5 - .08 * i, .8, wet=.7)
    st("_defeat", 14.0, lost, .62)

    # victory: the theme's first half turned to D major, the whole army behind it, then the valley at rest
    MAJ = [0, 2, 4, 5, 7, 9, 11]
    def won(s):
        s.r = np.random.default_rng(5)
        mel = "1:3 5:1 | 6:1.5 5:.5 4:2 | 5:2 1':2 | 2':2 5':2 | 1':4 | 5:4 | 1:4"
        chs = [CH[c] for c in ("I", "IV", "VI", "VII", "I", "I", "I")]
        nt = P.line(mel, 0, 62, MAJ)
        war = [q for q in nt if q[0] < P.t(5)]
        sing(s, P, "horn", war, 1, .7, n=3, width=.5, harmony=chs); sing(s, P, "tpt", [(t, n, m + (12 if m < 74 else 0)) for t, n, m in war], .95, .4, n=2, pan=.2, att=.02)
        sing(s, P, "vln", [(t, n, m + (12 if m < 76 else 0)) for t, n, m in war], 1, .6, n=3, width=.8)
        vs = voice(D, chs, 64, 4, 26)
        drums(s, P, 0, 4, D16["march"], .8)
        for b in range(5):
            d = P.bar * (1.0 if b < 4 else 2.0)
            choir(s, P.t(b), d, vs[b], .95, (.95, 1.1) if b < 4 else (1.1, .4))
            brass(s, P.t(b), d * .95, [x for x in (D + chs[b][0] - (12 if chs[b][0] > 5 else 0), D + chs[b][0] + (0 if chs[b][0] > 5 else 12))], .9, .8, (1, 1) if b < 4 else (1.1, .4))
            boom(s, P.t(b), 1, .45)
            chime(s, P.t(b), [vs[b][-1] + 12], .3)
        boom(s, P.t(4), 1, .6, .5)
        for i in range(16): s.hit("t", P.t(3, i), .4 + .035 * i, .5)
        for i, m in enumerate((62, 66, 69, 74, 78, 81, 86, 81, 78, 74, 69, 66, 62)): s.note("koto", m, P.t(6) + i * .21, 1.6, vel=.55, gain=.7, wet=.7, pan=.3 * (-1) ** i)
        sing(s, P, "shaku", [(P.t(6, 2), 2, 74), (P.t(6, 10), 1, 78), (P.t(6, 14), 4, 81)], .5, .7, n=1, att=.08, rel=.6, wet=.8)
        for m in (50, 57, 62, 66): s.sec_note("vc" if m < 58 else "vln", m, P.t(5, 8), P.bar * 2.6, n=2, vel=.35, gain=.35, att=.8, rel=1.8, wet=.7, swell=(1, .5))
    st("victory", P.t(9), won, 1.0)
    return o


if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out + "/stings", exist_ok=True)
    meta = {}
    for name, (s, g) in make().items():
        y = s.render(loop=False, hp=32, low=-2, high=6, pres=5)
        f = int(.5 * SR); y[:, -f:] *= np.linspace(1, 0, f) ** 2
        y = y / np.abs(y).max() * 1.6; y = np.tanh(y); y = limit(y / np.abs(y).max() * .95, .95)
        if name in ("victory",): y *= 10 ** ((-15.0 - lufs(y)) / 20)
        sf.write(f"{out}/stings/{name}.wav", y.T, SR, subtype="FLOAT")
        if name != "victory": g = round(g * (.75 if s.sec < 2.5 else .6), 3)     # long ones are dense: they sit in the score, not on it
        if name in ("levelUp", "upgrade", "vow", "vowOpen", "castleUp", "enshrine", "unlock", "gearGet"): g = round(g * .65, 3)   # building happens in the calm
        meta[name] = dict(g=g, dur=round(y.shape[1] / SR, 3))
        print(name, meta[name], round(float(lufs(y)), 1))
    json.dump(meta, open(out + "/stings/meta.json", "w"), indent=1)
