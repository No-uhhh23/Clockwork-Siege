"""The captain's fall: a lament for the seconds he is out (scripts/captain/cap_rescue.gd). Three of them, so the third fall doesn't sound like
the first, and one for the last heart, which runs into _defeat. In D like the other stingers; the game shifts them to the realm's key.
  python3 fallen.py <work dir> <project dir>      (only these four files and their lines in stings.json change)
Moments, in seconds: 0 the blow, .5 / 1.1 his heart, 1.45 it breaks, 2.0 the tune (they come for him), 5.35 home, 7.3 on his feet."""
import json, os, sys
import numpy as np
import soundfile as sf
from sampler import Stem, SR
from bake import limit, lufs
from cues import strs, choir
import pack_one

BREAK, HOME, UP = 1.45, 5.35, 7.3


def heart(s, t, v=1.0):
    s.hit("O", t, .75 * v, .8, human=0, rate=.8); s.hit("O", t + .2, .5 * v, .6, human=0, rate=.74)


def ground(s):
    s.hit("g", 0, .8, .45, human=0, rate=.8); s.hit("O", 0, 1, 1, human=0, rate=.72)
    s.sec_note("ltrem", 38, .05, 1.35, n=2, gain=.4, vel=.8, att=.1, rel=.5, swell=(1, .25), wet=.6)
    heart(s, .5, 1); heart(s, 1.1, .7)


def bed(s, k=1.0):
    # D minor, B flat, G minor, then home: F, C, and D with its major third
    for t, d, ms in ((1.9, 1.35, (38, 50, 57, 62, 65)), (3.2, 1.15, (34, 46, 58, 62, 65)), (4.3, 1.1, (43, 50, 58, 62, 67)),
                     (HOME, 1.0, (41, 53, 57, 60, 65)), (HOME + .95, .95, (36, 48, 55, 60, 64)), (UP, 1.7, (38, 50, 57, 62, 66))):
        warm = 1.25 if t >= HOME else 1.0
        strs(s, t, d + .12, ms, .55 * k * warm, (.75, 1.1) if t < UP else (1.1, .3), .22)


def rise(s):
    heart(s, HOME + .1, .55); heart(s, HOME + .85, .7); heart(s, HOME + 1.5, .85); s.hit("O", UP, .95, .9, human=0); s.hit("t", UP, .7, .4, human=0)
    choir(s, HOME, 1.9, (57, 60, 65), .5, (.4, 1.0), .5); choir(s, UP, 1.5, (57, 62, 66), .7, (1.0, .3), .1)


def line(s, nm, notes, up=0, g=1.0, vel=.75, att=.07):
    for t, d, m in notes: s.note(nm, m + up, t, d * 1.08, vel=vel, gain=g, att=att, rel=.45, wet=.75, swell=(.8, 1.05))


TUNE1 = ((2.0, 1.1, 57), (3.1, .45, 58), (3.55, .6, 57), (4.2, .55, 55), (4.75, .6, 53), (HOME, .95, 57), (HOME + .95, .9, 60), (UP, 1.5, 62))
TUNE2 = ((2.0, .8, 62), (2.8, .4, 60), (3.2, .95, 58), (4.2, .4, 57), (4.6, .7, 55), (HOME, .65, 57), (HOME + .65, .4, 60), (HOME + 1.05, .85, 64), (UP, 1.5, 66))


def one(s): ground(s); bed(s); line(s, "vc", TUNE1, 0, 1.1); rise(s)


def two(s): ground(s); bed(s, .85); line(s, "shaku", TUNE2, 12, .8, .6, .09); rise(s)


def three(s):
    ground(s); bed(s, .8); choir(s, 1.95, 1.3, (62, 65), .5, (.5, 1), .3); choir(s, 3.2, 2.0, (58, 65), .5, (1, .6), .2)
    for i, (t, m) in enumerate(((2.0, 69), (2.33, 65), (2.66, 62), (3.2, 70), (3.53, 65), (3.86, 62), (4.3, 67), (4.63, 62), (4.96, 58),
                                (HOME, 65), (HOME + .32, 69), (HOME + .64, 72), (HOME + .95, 67), (HOME + 1.27, 72), (HOME + 1.6, 76), (UP, 74), (UP + .16, 78), (UP + .32, 81))):
        s.note("koto", m, t, 1.8, vel=.65, gain=.95, wet=.65, pan=.25 * (-1) ** i)
    line(s, "vc", ((3.2, 1.05, 46), (4.3, 1.0, 43), (HOME, .95, 41), (HOME + .95, .9, 48), (UP, 1.5, 50)), 0, .8); rise(s)


def last(s):
    ground(s)
    strs(s, 1.7, 2.6, (38, 50, 53, 57), .5, (1, .2), .5); line(s, "vc", ((1.8, .8, 57), (2.6, .5, 55), (3.1, .5, 53), (3.6, 1.0, 52)), 0, 1.1)
    heart(s, 2.3, .4); s.hit("O", 3.5, .3, .6, human=0, rate=.7)


if __name__ == "__main__":
    work, root = sys.argv[1], sys.argv[2]; os.makedirs(work, exist_ok=True)
    f = root + "/assets/music/stings/stings.json"; sm = json.load(open(f))
    for name, sec, fn, lv in (("fallen1", 9.2, one, -17), ("fallen2", 9.2, two, -17), ("fallen3", 9.2, three, -17), ("fallen_last", 4.8, last, -17)):
        s = Stem(sec, .6, seed=77); fn(s)
        y = s.render(loop=False, hp=32, low=-3, high=5, pres=4)
        n = int(.8 * SR); y[:, -n:] *= np.linspace(1, 0, n) ** 2
        y = np.tanh(y / np.abs(y).max() * 1.6); y = limit(y / np.abs(y).max() * .95, .95)
        y *= 10 ** ((lv - lufs(y)) / 20); y = limit(y, .95)
        sf.write(f"{work}/{name}.wav", y.T, SR, subtype="FLOAT")
        pack_one.sting(f"{work}/{name}.wav", root, name)
        sm[name] = dict(g=.55, dur=round(y.shape[1] / SR, 3)); print(name, sm[name], round(float(lufs(y)), 1))
    open(f, "w").write(json.dumps(sm, indent=1))
