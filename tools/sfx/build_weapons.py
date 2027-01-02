#!/usr/bin/env python3
"""The captain's weapon sounds: assets/sfx/weapons/<key>.<take>.ogg + assets/sfx/sfx_weapons.json (loaded by Sfx over sfx.json).
  python3 tools/sfx/build_weapons.py [key prefix ...]      (all when none; the recordings must be in ~/src, see SOURCES_WEAPONS.md)
Each recipe layers real recordings (CC0) with synthesis: a hard edge (2-8 kHz), a body (150-2500 Hz: what a TV can play), a weight
underneath, and a short open-field tail. `R(key, takes, loudness, ...)`: loudness = K-weighted dB of the loudest 100 ms as heard
(file x its level g), so every weapon sits where it should next to the others whatever its takes look like."""
import json, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from wlib import *

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
OUT = os.path.join(ROOT, 'assets/sfx/weapons')
MAN = os.path.join(ROOT, 'assets/sfx/sfx_weapons.json')
MW = 'oga/100-cc0-metal-and-wood-sfx/100-CC0-wood-metal-SFX/'
BF = 'oga/75-cc0-breaking-falling-hit-sfx/sfx_breaking_and_falling/bfh1_'
S1 = 'oga/100-cc0-sfx/100-CC0-SFX_0/'
S2 = 'oga/100-cc0-sfx-2/sfx_100_v2/sfx100v2_'
RP = 'oga/80-cc0-rpg-sfx/80-CC0-RPG-SFX_0/'
BG = 'oga/25-cc0-bang-firework-sfx/25-CC0-bang-sfx/'
FW = 'oga/fantasy-weapons-and-apparel-sfx-library/weapons-apparel/sfx/'
GN = 'fire/Prepared SFX Library/'
SW = 'swishes/swishes/swish-'
UN = 'rpg/RPG Sound Pack/battle/sword-unsheathe'
EQ3 = 'oga/equipment-clicks-iii/equipment_clicks3.wav'

RECIPES = {}
def R(key, takes, lk, voices=4, win=0.06, pitch=0.04, pk=1.0, press=4.0, size=0.7, wet=-17, duck=None, o=0.06, bal=(0.28, 0.34)):
    def deco(fn):
        RECIPES[key] = dict(fn=fn, takes=takes, lk=lk, lv=[0.1, 0.04, voices, win, pitch], press=press, size=size, wet=wet, duck=duck, o=o, bal=bal)
        return fn
    return deco
def pick(r, L): return L[int(r.integers(len(L)))]
def jit(r, k=0.06): return 1 + r.uniform(-k, k)

# ============================================================================================ swings
# (played 40 ms before the edge reaches the foe: the air peaks at 50-80 ms, then tears off)
def _swing(r, t, lo, hi, top, bw, air, body, body_db):
    pk = r.uniform(0.36, 0.44)
    x = whoosh(r, t, [(0, lo), (pk, hi), (1, lo * 0.8)], [(0, 0), (pk * .55, .35), (pk, 1), (pk + .16, .45), (1, 0)], bw, air)
    e = whoosh(r, t * .8, [(0, top * .6), (pk, top), (1, top * .5)], [(0, 0), (pk * .8, .25), (pk * 1.05, 1), (pk * 1.05 + .13, .22), (1, 0)], 0.32)
    b = clip(SW + '%d.wav' % pick(r, body), r.uniform(.8, 1.1), trim=False)
    return x, e, b

@R('capSwStick', 5, -28.5, press=3)
def _(r, i):   # a light rod: thin, quick, a little hum
    x, e, b = _swing(r, .24, 420, 1500 * jit(r), 2600, .42, .15, [10, 11, 12, 13], 0)
    return mix((x, 0, 0), (e, -9, 0), (b, -7, .03))

@R('capSwBok', 5, -27.5, press=3)
def _(r, i):   # a wooden sword: fuller, no steel in it
    x, e, b = _swing(r, .27, 260, 950 * jit(r), 1900, .5, .15, [1, 2, 6, 9], 0)
    return mix((x, 0, 0), (e, -10, 0), (b, -4, .025))

@R('capSwKat', 6, -26, press=4)
def _(r, i):   # the katana: a keen tearing edge over the air, and the steel singing after it
    x, e, b = _swing(r, .29, 420, 1900 * jit(r, .1), 5200 * jit(r, .1), .5, .45, [1, 2, 4, 8], 0)
    s = hp(clip(FW + 'sword-knife-clash-%02d.wav' % pick(r, [4, 5, 9, 11]), r.uniform(.8, 1.0)), 2500)
    s = fade(dec(s[n_(.05):n_(.6)], .13), .05, .1)
    return mix((x, 0, 0), (e, -3, .004), (b, -6, .035), (hp(clip(RP + 'blade_0%d.ogg' % (1 + i % 3), jit(r)), 1800), -12, .0), (s, -23, .08))

@R('capSwKatH', 4, -23, press=5)
def _(r, i):   # Kabuto-wari and the other heavy cuts: longer, lower, then the edge
    x, e, b = _swing(r, .42, 240, 1250 * jit(r), 4300 * jit(r), .62, .4, [3, 4, 7], 0)
    s = hp(clip(FW + 'sword-knife-clash-%02d.wav' % pick(r, [6, 7, 8]), r.uniform(.62, .72)), 1500)
    return mix((x, 0, 0), (e, -3, .03), (clip(SW + '%d.wav' % pick(r, [3, 7, 9]), .62, trim=False), -3, .06), (fade(dec(s[n_(.05):n_(.9)], .2), .06, .1), -21, .13))

@R('capSwEvo', 5, -25, press=4)
def _(r, i):   # the evolved blades: the wind comes with them
    x, e, b = _swing(r, .4, 380, 1700 * jit(r, .1), 6000 * jit(r), .55, .5, [1, 2, 4], 0)
    w = whoosh(r, .55, [(0, 500), (.35, 900 * jit(r)), (.6, 1250), (1, 420)], [(0, 0), (.3, 1), (.55, .5), (1, 0)], .16)
    s = ring(r, 2350 * jit(r, .04), .22, .6, 6)
    return mix((x, 0, 0), (e, -2, .01), (b, -5, .05), (w, -8, .03), (fade(s, .03), -25, .09))

@R('capSwAxe', 5, -24.5, press=4)
def _(r, i):   # an axe head: blunt air, a low push
    x, e, b = _swing(r, .32, 190, 820 * jit(r, .1), 2700 * jit(r), .6, .3, [3, 4, 5, 8], 0)
    return mix((x, 0, 0), (e, -8, .01), (clip(SW + '%d.wav' % pick(r, [3, 7, 5]), r.uniform(.68, .8), trim=False), 0, .03), (cut(clip(RP + 'chain_0%d.ogg' % (1 + i % 3), .8), .1), -27, .06))

@R('capSwAxeH', 3, -22, press=5)
def _(r, i):
    x, e, b = _swing(r, .44, 140, 640 * jit(r), 2300, .7, .3, [3], 0)
    return mix((x, 0, 0), (e, -8, .03), (clip(SW + '%d.wav' % pick(r, [3, 7, 9]), .52, trim=False), 1, .06))

@R('capSwHam', 5, -22, press=5)
def _(r, i):   # a hammer: a deep, wide shove of air you feel coming
    x, e, b = _swing(r, .42, 110, 430 * jit(r, .1), 1500, .7, .35, [3], 0)
    return mix((x, 0, 0), (e, -9, .02), (clip(SW + '%d.wav' % pick(r, [3, 7, 9]), r.uniform(.42, .5), trim=False), 2, .05))

@R('capSwSpear', 4, -25, press=4)
def _(r, i):   # a thrust: short, straight, a hiss at the end
    x = whoosh(r, .2, [(0, 500), (.5, 2300 * jit(r)), (1, 3200)], [(0, 0), (.35, .6), (.52, 1), (.75, .2), (1, 0)], .45, .4)
    return mix((x, 0, 0), (clip(SW + '%d.wav' % pick(r, [10, 11, 12]), .8, trim=False), -4, .03), (cut(clip(FW + 'quiver-leather-squeeze-0%d.wav' % pick(r, [5, 7, 8]), 1.2), .09), -17, 0))

@R('capSwAuto', 4, -20, press=5)
def _(r, i):   # the automaton's arm: a servo whine, a great weight moving
    t = np.arange(n_(.36)) / SR; f = np.interp(t, [0, .14, .36], [150, 420 * jit(r), 210]); ph = 2 * np.pi * np.cumsum(f) / SR
    g = st(np.tanh(2.2 * np.sin(ph) + .8 * np.sin(2.01 * ph)) * np.interp(t, [0, .05, .16, .36], [0, .7, 1, 0])); g = bp(g, 300, 2600)
    x, e, b = _swing(r, .46, 100, 420 * jit(r), 1500, .75, .3, [3], 0)
    return mix((x, 0, 0), (g / np.abs(g).max(), -13, 0), (e, -9, .03), (clip(SW + '3.wav', .4, trim=False), 1, .06), (cut(clip(MW + 'tools_0%d.ogg' % (1 + i), .7), .2), -20, 0))

# ============================================================================================ hits (the foes are machines: iron skins, wood, springs)
SCRAP = [BF + 'metal_falling_03.ogg', BF + 'metal_falling_04.ogg', BF + 'metal_falling_05.ogg', RP + 'metal_02.ogg', RP + 'metal_03.ogg', MW + 'metal_falling_02.ogg', RP + 'chain_01.ogg']
PLATE = [BF + 'metal_hit_02.ogg', BF + 'metal_hit_03.ogg', BF + 'metal_hit_04.ogg', BF + 'metal_hit_05.ogg', BF + 'metal_hit_06.ogg', S2 + 'metal_hit_01.ogg', S1 + 'metal_06.ogg']
CRUNCH = [BF + 'hit_01.ogg', BF + 'hit_03.ogg', BF + 'hit_12.ogg', MW + 'metal_sheet_01.ogg', MW + 'metal_sheet_03.ogg', MW + 'metal_sheet_05.ogg', S1 + 'slam_05.ogg']
def scrap(r, rate=1.0, t=.45): return fade(dec(clip(pick(r, SCRAP), rate * jit(r, .12)), .16, .08)[:n_(t)], .004, .1)
def plate(r, rate=1.0): return clip(pick(r, PLATE), rate * jit(r, .07))
def crunch(r, rate=1.0): return clip(pick(r, CRUNCH), rate * jit(r, .07))
def shing(r, rate, tau): return dec(hp(clip(FW + 'sword-knife-clash-%02d.wav' % pick(r, [1, 2, 3, 13, 16, 19, 30, 34, 37]), rate * jit(r)), 1400), tau)

@R('capHitStick', 6, -21, press=5)
def _(r, i):   # wood on a tin hide: a dry, hollow thwack
    return mix((punch(clip(MW + 'wood_hit_0%d.ogg' % pick(r, [1, 3, 4, 7]), .85 * jit(r)), 1.6), 0, 0), (clip(BF + 'wood_hit_0%d.ogg' % (1 + i % 3), jit(r)), -2, 0),
        (thump(230 * jit(r), 110, .05), -3, 0), (plate(r, 1.15), -9, .002), (scrap(r, 1.1, .25), -20, .05))

@R('capHitBok', 6, -19.5, press=6)
def _(r, i):   # the wooden sword: heavier, the crack of oak
    return mix((punch(clip(MW + 'wood_h%s.ogg' % pick(r, ['ammer_01', 'ammer_02', 'it_08', 'it_04']), .8 * jit(r)), 1.8), 0, 0), (cut(clip(BF + 'wood_breaking_0%d.ogg' % pick(r, [2, 3, 4]), .8), .12), -9, .002),
        (thump(200 * jit(r), 85, .07), -2, 0), (plate(r, 1.0), -7, .002), (scrap(r, 1.0, .3), -19, .06))

@R('capHitKat', 7, -18.5, press=6)
def _(r, i):   # steel through an iron skin: bite, tear, the hide giving, the blade ringing out of it
    return mix((crack(r, .003, (2500, 9000)), -5, 0), (shing(r, .62, .07), -5, 0), (hp(clip(UN + '%d.wav' % (2 + i % 4), .85 * jit(r)), 1200)[:n_(.16)], -10, .008),
        (punch(plate(r, .92), 1.7), -1, .003), (cut(crunch(r, .95), .2), -5, .012), (thump(210 * jit(r), 90, .06), -2, .002), (scrap(r, 1.0), -17, .07))

@R('capHitKatH', 4, -15, press=7, size=.9, wet=-15, duck=[.25, .8])
def _(r, i):   # the finisher splits it
    return mix((crack(r, .005, (1800, 8500)), -4, 0), (shing(r, .5, .14), -5, 0), (hp(clip(FW + 'knife-unsheathe-0%d.wav' % (2 + i % 3), .75), 900)[:n_(.25)], -9, .01),
        (punch(plate(r, .72), 1.8), 0, .003), (crunch(r, .7), -3, .014), (thump(180, 58, .12, .5), 0, .002), (clip(BF + 'breaking_0%d.ogg' % (1 + i % 3), .9), -9, .03), (scrap(r, .85, .7), -14, .09))

@R('capHitEvo', 6, -17, press=6, size=.9)
def _(r, i):   # an evolved blade: cleaner, brighter, a gust through the wound
    w = whoosh(r, .4, [(0, 2800), (.3, 1500), (1, 500)], [(0, .6), (.08, 1), (.5, .3), (1, 0)], .5, .4)
    return mix((crack(r, .003, (2500, 10000)), -4, 0), (shing(r, .75, .12), -4, 0), (ring(r, 1650 * jit(r, .08), .16, .6, 7), -14, 0), (w, -9, .004),
        (punch(plate(r, .85), 1.7), -1, .003), (cut(crunch(r, .85), .2), -6, .012), (thump(200 * jit(r), 75, .08), -1, .002), (scrap(r, 1.0), -17, .07))

@R('capHitAxe', 6, -17, press=6)
def _(r, i):   # an axe bites in: chop, wood and iron splitting
    return mix((crack(r, .004, (900, 5000)), -4, 0), (punch(clip(MW + 'wood_slam_0%d.ogg' % (1 + i % 4), .9 * jit(r)), 1.8), -2, 0), (cut(clip(MW + 'hammer_0%d.ogg' % (1 + i % 4), .55), .12), -9, 0),
        (punch(plate(r, .75), 1.8), 0, .002), (crunch(r, .78), -3, .008), (thump(190 * jit(r), 72, .08), -1, 0), (cut(clip(BF + 'wood_breaking_0%d.ogg' % (1 + i % 4), .7), .25), -12, .03), (scrap(r, .85), -16, .08))

@R('capHitAxeH', 4, -14.5, press=7, size=.9, wet=-15, duck=[.25, .8])
def _(r, i):
    return mix((crack(r, .006, (700, 5000)), -4, 0), (punch(clip(S1 + 'slam_0%d.ogg' % pick(r, [1, 5, 6, 7]), .8), 1.8), -1, 0), (punch(plate(r, .6), 1.8), 0, .003), (crunch(r, .6), -3, .01),
        (thump(170, 52, .14, .5), 0, 0), (clip(BF + 'breaking_0%d.ogg' % (1 + i % 3), .75), -7, .025), (scrap(r, .75, .7), -13, .1))

@R('capHitHam', 6, -14.5, press=7, size=.9, wet=-15, duck=[.2, .85])
def _(r, i):   # a hammer: the whole machine rings like a dropped safe
    return mix((crack(r, .005, (600, 3800)), -5, 0), (punch(clip(S1 + 'metal_%s.ogg' % pick(r, ['01', '04', '05', '08', '09']), .8 * jit(r)), 1.8), -2, 0), (punch(plate(r, .6), 1.8), -1, .002),
        (clip(S1 + 'slam_0%d.ogg' % pick(r, [2, 3, 4, 6]), .85), 0, 0), (crunch(r, .6), -5, .01), (thump(165 * jit(r), 50, .13, .5), 1, 0), (scrap(r, .75, .6), -14, .1))

@R('capHitSpear', 5, -18, press=6)
def _(r, i):   # the point goes in, and grates on the way out
    return mix((crack(r, .002, (3000, 9000)), -4, 0), (cut(clip(BF + 'hit_%s.ogg' % pick(r, ['05', '11', '09']), .7), .1), -3, 0), (punch(plate(r, .95), 1.6), -2, .002), (thump(240 * jit(r), 105, .05), -2, 0),
        (cut(clip(FW + 'knife-sheathe-0%d.wav' % (1 + i % 5), 1.1), .25), -12, .05), (scrap(r, 1.1, .3), -18, .07))

@R('capHitAuto', 5, -13.5, press=7, size=1.0, wet=-14, duck=[.25, .8])
def _(r, i):   # the automaton's fist or blade: tons of brass
    return mix((crack(r, .006, (500, 3500)), -5, 0), (punch(clip(S1 + 'metal_%s.ogg' % pick(r, ['07', '08', '09', '10']), .62), 1.8), 0, 0), (clip(S1 + 'slam_0%d.ogg' % pick(r, [2, 3, 7]), .62), 0, 0),
        (punch(plate(r, .5), 1.7), -1, .003), (thump(140, 44, .16, .6), 1, 0), (scrap(r, .6, .8), -12, .1))

@R('capCrit', 3, -17.5, voices=2, press=5)
def _(r, i):   # the weak spot (or a head shot): a bright bell-crack over the blow
    return mix((crack(r, .002, (3500, 11000)), -4, 0), (ring(r, 1318 * jit(r, .01), .2, .8, 5, .004, (1, 2, 3.01, 4.2, 5.4)), -3, 0), (shing(r, .9, .08), -6, 0), (thump(260, 120, .05), -4, 0),
        (clip(BF + 'glass_breaking_0%d.ogg' % (1 + i), 1.1)[:n_(.3)], -13, .01))

# a machine falls to his hand: it bursts, springs and cogs fly
@R('capKillS', 5, -20, voices=5, press=5)
def _(r, i):
    return mix((cut(clip(BF + 'breaking_0%d.ogg' % (1 + i % 3), 1.25 * jit(r)), .4), 0, 0), (clip(S1 + 'spring_0%d.ogg' % pick(r, [3, 4, 6, 9]), 1.2 * jit(r)), -9, .03), (thump(230, 110, .05), -3, 0), (scrap(r, 1.25, .5), -8, .07), (scrap(r, 1.4, .5), -14, .2))
@R('capKillM', 5, -17.5, voices=4, press=6, size=.9)
def _(r, i):
    return mix((clip(BF + 'breaking_0%d.ogg' % (1 + i % 3), .95 * jit(r)), 0, 0), (plate(r, .75), -3, 0), (clip(S1 + 'spring_0%d.ogg' % pick(r, [1, 2, 4, 6, 9]), 1.0 * jit(r)), -11, .04), (thump(190, 70, .1), -1, 0),
        (fade(clip(MW + 'metal_falling_0%d.ogg' % (1 + i % 2), 1.0), .02, .2), -9, .12), (scrap(r, 1.0, .6), -11, .28))
@R('capKillL', 4, -14.5, voices=3, press=6, size=1.1, wet=-14, duck=[.3, .8])
def _(r, i):
    return mix((clip(BF + 'breaking_0%d.ogg' % (1 + i % 3), .72 * jit(r)), 0, .01), (clip(BG + 'bang_0%d.ogg' % (1 + 3 * (i % 2)), .85), -3, 0), (plate(r, .5), -2, 0), (thump(150, 46, .18, .6), 0, 0), (clip(S1 + 'spring_0%d.ogg' % pick(r, [1, 2, 5]), .7), -11, .06),
        (fade(clip(BF + 'metal_falling_0%d.ogg' % (1 + i % 2), .8), .02, .3), -8, .16), (scrap(r, .75, .8), -10, .42))

# ============================================================================================ arts
@R('capIaiHold', 1, -28, voices=1, win=.5, press=2)
def _(r, i):   # hand to the hilt, the breath held: a low swell rising with the charge (0.7 s)
    w = whoosh(r, 1.1, [(0, 220), (.65, 900), (1, 700)], [(0, 0), (.2, .2), (.64, 1), (1, 0)], .3)
    t = np.arange(n_(1.1)) / SR; d = st(np.sin(2 * np.pi * 110 * t) + .6 * np.sin(2 * np.pi * 220.7 * t) + .35 * np.sin(2 * np.pi * 331 * t)); d = d * np.interp(t, [0, .7, 1.1], [0, 1, 0])[:, None] ** 2 / 2
    return mix((cut(clip(FW + 'sheath-squeeze-0%d.wav' % 4), .3), -6, 0), (cut(clip(FW + 'belt-buckle-05.wav'), .2), -14, .05), (w, -3, 0), (d, -6, 0))

@R('capIaiReady', 2, -23, voices=1, win=.2, press=3)
def _(r, i):   # the guard clicks free of the scabbard; a clear note says "now"
    return mix((clip(RP + 'lock_0%d.ogg' % (1 + i), 1.2)[:n_(.12)], -2, 0), (cut(clip(FW + 'knife-unsheathe-02.wav', 1.1), .18), -8, .01), (ring(r, 1760, .45, 1.4, 4, .002, (1, 2.0, 3.0, 4.98)), -6, .02), (hp(clip(FW + 'sword-knife-clash-04.wav', .9), 3000)[:n_(.6)], -20, .02))

@R('capIaiGo', 3, -18.5, voices=2, win=.1, press=5, size=.9)
def _(r, i):   # the draw: scabbard steel, then he is gone
    d = clip(FW + 'knife-unsheathe-0%d.wav' % pick(r, [2, 3, 4]), 1.35)
    x = whoosh(r, .42, [(0, 700), (.22, 2600), (1, 320)], [(0, 0), (.1, .5), (.2, 1), (.45, .35), (1, 0)], .6, .5)
    return mix((cut(d, .16), -4, 0), (x, 0, .02), (clip(SW + '3.wav', .55, trim=False), -1, .04), (thump(170, 60, .08), -5, .05), (shing(r, .7, .16), -12, .07))

@R('capIaiCut', 3, -13.5, voices=1, win=.2, press=7, size=1.4, wet=-13, duck=[.45, .7], o=.3)
def _(r, i):   # a heartbeat later everything he passed comes apart: one long cut, the boom of it, steel singing; then the blade goes home
    L = [(crack(r, .006, (1500, 9000)), -3, 0), (shing(r, .5, .3), -4, 0), (shing(r, .75, .2), -7, .03), (punch(plate(r, .65), 1.8), -2, .004), (crunch(r, .6), -4, .015), (thump(170, 45, .22, .8), 1, 0),
         (clip(BF + 'breaking_0%d.ogg' % (1 + i), .8), -7, .03), (ring(r, 880, .9, 2.2, 7), -17, 0), (scrap(r, .85, .8), -13, .15)]
    L += [(cut(clip(FW + 'knife-sheathe-02.wav', 1.0), .3), -21, .78), (clip(RP + 'lock_01.ogg', .9)[:n_(.12)], -16, 1.05)]
    return mix(*L)

@R('capWave', 4, -23.5, voices=3, win=.08, press=4, size=.9)
def _(r, i):   # a slash that leaves the blade
    x = whoosh(r, .5, [(0, 3400), (.25, 2100 * jit(r)), (1, 700)], [(0, 0), (.12, 1), (.4, .4), (1, 0)], .3, .5)
    return mix((x, 0, 0), (ring(r, 1480 * jit(r, .05), .25, .7, 6), -16, .0), (clip(SW + '2.wav', .8, trim=False), -6, 0))

@R('capParry', 4, -14.5, voices=2, win=.08, press=6, size=1.0, wet=-14, duck=[.25, .8])
def _(r, i):   # steel stops steel
    c = [2, 27, 28, 33][i]
    return mix((crack(r, .002, (2500, 10000)), -3, 0), (clip(FW + 'sword-knife-clash-%02d.wav' % c, .72), -2, 0), (dec(clip(FW + 'sword-thermos-hit-01.wav', .8 + .1 * i), .25), -5, 0), (ring(r, 990 * jit(r, .03), .5, 1.5, 8), -9, 0),
        (punch(plate(r, .9), 1.6), -4, 0), (thump(230, 95, .07), -2, 0))

@R('capRiposte', 2, -20, voices=1, win=.2, press=3)
def _(r, i): return mix((ring(r, 1175, .4, 1.2, 4, .002, (1, 1.5, 2.0, 3.0)), -3, 0), (whoosh(r, .3, [(0, 1200), (1, 5200)], [(0, 0), (.7, 1), (1, 0)], .3), -6, 0))

@R('capDodge', 4, -29, voices=2, win=.1, press=3)
def _(r, i):   # cloth and a foot off the ground
    x = whoosh(r, .3, [(0, 320), (.35, 1000 * jit(r)), (1, 300)], [(0, 0), (.3, 1), (.55, .3), (1, 0)], .65, .3)
    return mix((x, 0, 0), (cut(clip(FW + 'boots-leather-jump-0%d.wav' % (1 + i % 3)), .3), -5, 0), (cut(clip('rpg/RPG Sound Pack/inventory/cloth.wav', 1.2 * jit(r)), .25), -6, .02))

@R('capJump', 3, -31, voices=2, win=.1, press=3)
def _(r, i): return mix((cut(clip(FW + 'boots-leather-jump-0%d.wav' % (1 + i)), .3), 0, 0), (whoosh(r, .25, [(0, 350), (.5, 800), (1, 500)], [(0, 0), (.4, 1), (1, 0)], .6), -4, 0), (thump(160, 90, .04), -8, 0))

@R('capPlunge', 2, -23, voices=1, win=.2, press=4)
def _(r, i):   # he comes down
    x = whoosh(r, .7, [(0, 900), (1, 330)], [(0, 0), (.25, .5), (.7, 1), (1, 0)], .5, .4)
    return mix((x, 0, 0), (cut(clip('rpg/RPG Sound Pack/inventory/cloth-heavy.wav', .8), .5), -7, .05))

GROUND = [BF + 'rock_breaking_01.ogg', BF + 'rock_falling_02.ogg', BF + 'rock_falling_05.ogg', BF + 'rock_falling_08.ogg', BF + 'rock_falling_09.ogg']
def _slam(r, i, lv):
    k = [1.0, .85, .7, .58][lv]
    L = [(crack(r, .006, (500, 4200)), -5, 0), (clip('oga/impact/qubodupImpact/qubodupImpactStone.flac', .8 * k), 0, 0), (clip(S1 + 'slam_0%d.ogg' % pick(r, [2, 3, 6]), k), -1, 0), (thump(165 * k, 44, .14 + .06 * lv, .6 + .2 * lv), 1, 0),
         (clip(pick(r, GROUND), k * jit(r)), -4, .015), (clip(S1 + 'metal_0%d.ogg' % pick(r, [1, 4, 5]), .8 * k), -8, 0)]
    if lv >= 1: L += [(clip(BF + 'rock_falling_0%d.ogg' % (1 + 2 * (i % 2)), k * 1.1), -8, .18)]
    if lv >= 2: L += [(clip(BG + 'bang_0%d.ogg' % (3 + 6 * (i % 2)), .8), -1, 0), (clip(BF + 'rock_falling_01.ogg', .7), -7, .35)]
    if lv >= 3: L += [(clip(BG + 'cannon_02.ogg', .6), 0, .01), (dec(clip('oga/chunky-explosion/Chunky_Explosion.mp3', 1.0), .8), -2, 0), (clip(BF + 'rock_breaking_01.ogg', .55), -4, .12)]
    return mix(*L)
for lv, lk, tk in ((0, -16.5, 4), (1, -14.5, 3), (2, -12.5, 2), (3, -11, 2)):
    R('capSlam%d' % lv, tk, lk, voices=2, win=.1, press=7, size=.8 + .35 * lv, wet=-14, duck=[.25 + .1 * lv, .85 - .05 * lv], o=.3)(lambda r, i, lv=lv: _slam(r, i, lv))

@R('capSpike', 4, -19, voices=3, win=.08, press=6)
def _(r, i): return mix((clip(BF + 'rock_breaking_0%d.ogg' % (1 + i % 3), .75 * jit(r)), 0, 0), (clip('oga/impact/qubodupImpact/qubodupImpactStone.flac', .8 * jit(r, .1)), -2, 0), (thump(150, 60, .08), -2, 0), (clip(pick(r, GROUND), .9), -7, .05))

@R('capHamHold', 1, -27, voices=1, win=.5, press=3)
def _(r, i):   # the hammer heaves up on his shoulder; iron begins to hum
    w = whoosh(r, 1.0, [(0, 130), (1, 380)], [(0, 0), (.3, .5), (.8, 1), (1, 0)], .4)
    return mix((cut(clip('rpg/RPG Sound Pack/inventory/chainmail1.wav'), .4), -9, 0), (w, 0, 0), (fade(ring(r, 220, .8, 1.0, 5), .3, .3), -9, 0))
for lv in (1, 2, 3):   # each level of the charge is struck into the iron, higher and harder
    def f(r, i, lv=lv):
        a = clip('oga/hammer-on-anvil/forger.ogg', [0, .8, .95, 1.12][lv], .7, 1.6)
        L = [(crack(r, .003, (1500, 8000)), -5, 0), (dec(a, .3), -4, 0), (ring(r, [0, 440, 554, 659][lv], .5, 1.4, 6, .004), -6, 0), (thump(200, 80 - 10 * lv, .08 + .03 * lv), -2, 0)]
        if lv == 3: L += [(clip(RP + 'spell_fire_02.ogg', .8), -5, .0), (clip(MW + 'metal_spring_01.ogg', .8), -10, .05)]
        return mix(*L)
    R('capHamLv%d' % lv, 1, -21 + lv, voices=1, win=.2, press=5, size=.9)(f)

@R('capHeave', 2, -20.5, voices=2, win=.15, press=5)
def _(r, i):   # he leaps with it
    x = whoosh(r, .6, [(0, 150), (.3, 520), (1, 200)], [(0, 0), (.22, 1), (.6, .4), (1, 0)], .7, .3)
    return mix((x, 0, 0), (clip(S1 + 'slam_03.ogg', .9), -7, 0), (clip(SW + '3.wav', .4, trim=False), 0, .05))

# ---- the four rocket engines of the Great Warhammer: a hard ignition, then a rocket's roar: torn, crackling, low and mid, never a hiss
ROCKET = 'oga/rocket-engine/rocket_engine.001.wav'; LAUNCH = 'oga/rocket-launch/launch/launch.wav'; THRUST = 'oga/thruster/space_ship_0.ogg'; BLAST = 'oga/explosions-4/'
def _shape(x, pts):
    a = np.linspace(0, 1, len(x)); return x * np.interp(a, [p[0] for p in pts], [p[1] for p in pts])[:, None]
def _roar(r, t, env, rate=1.0, bend=0.0):
    """`t` seconds of rocket: the recorded engines driven hard, the tearing crackle of the exhaust on top, and four growls a little out of step"""
    n = n_(t); a = np.arange(n) / SR; k = rate * jit(r, .05); o = r.uniform(1.0, 2.6)
    lo = clip(ROCKET, 2.4 * k, o, o + t * 2.9, trim=False)[:n]; lo = sat(hp(lo, 70), 5)
    th = bp(clip(THRUST, .62 * k, 1.0 + .3 * o, 3.2, trim=False)[:n], 140, 2600); th = sat(th / np.abs(th).max(), 2.5)
    la = bp(clip(LAUNCH, .7 * k, 3.0, 5.2, trim=False)[:n], 180, 1900); la = sat(la / np.abs(la).max(), 3)
    # crackle: sudden steep fronts that relax slowly, thick and uneven, as a rocket's sound tears in the air
    c = np.zeros((n, 2)); m = int(t * 150); at = r.integers(0, n, m)
    for ch in range(2): np.add.at(c[:, ch], np.minimum(at + r.integers(0, 40, m), n - 1), r.exponential(1.0, m) ** 1.5)
    q = np.exp(-np.arange(n_(.012)) / (SR * .0022)); c = np.stack([np.convolve(c[:, ch], q)[:n] for ch in range(2)], 1); c = bp(sat(c / np.abs(c).max(), 3), 220, 3800)
    g = np.zeros((n, 2))
    for j in range(4):
        f = (82 + 10 * j) * k * (1 + .35 * np.minimum(a / .12, 1) + bend * a / t); ph = np.cumsum(f * (1 + .06 * np.interp(a, np.linspace(0, t, 90), r.standard_normal(90)))) / SR
        y = np.exp(-(ph % 1.0) * 6.0) - .16; p = [.3, .7, .42, .58][j]; g += np.stack([y * (1 - p), y * p], 1)
    g = bp(sat(g / np.abs(g).max(), 3), 110, 2200)
    def u(x): x = np.pad(x, ((0, max(0, n - len(x))), (0, 0))); return x / (np.sqrt((x ** 2).mean()) + 1e-9) * .2
    x = u(lo) * .9 + u(th) * .7 + u(la) * .45 + u(c) * .95 + u(g) * .7
    return fade(_shape(lp(sat(x, 1.6), 5200, 2), env), .002, .05)
def _light(r, k=1.0):   # one engine catching: a slap of pressure
    return mix((crack(r, .003, (900, 5000)), -7, 0), (dec(clip(BLAST + 'explosion2.ogg', 1.25 * k * jit(r)), .07), 0, 0), (thump(230 * k, 70 * k, .06, .3), 0, 0))

@R('capJet', 5, -18.5, voices=3, win=.16, press=7, size=.9, wet=-15, bal=(.24, .36))
def _(r, i):   # a swing: all four catch at once, roar through it and let go
    x = _roar(r, .52, [(0, .25), (.06, 1), (.42, .85), (.7, .35), (1, 0)], [1.0, 1.08, .94, 1.13, 1.03][i], -.25)
    return mix((_light(r, 1.0 + .05 * (i % 3)), 0, 0), (dec(clip(BLAST + 'explosions4.ogg', 1.1 * jit(r)), .11), -5, .004), (x, 0, .012))

@R('capJetHold', 1, -24, voices=1, win=.5, press=5, size=.8)
def _(r, i):   # he winds up: the engines catch one after the other, then wait, grumbling
    L = [(_light(r, [1.0, 1.1, 1.2, 1.35][j]), [-3, -3, -2, 0][j], .10 + .105 * j, [-.5, .5, -.25, .25][j]) for j in range(4)]
    return mix(*L, (_roar(r, 1.25, [(0, 0), (.1, .25), (.35, .5), (.8, .55), (1, 0)], .72, .35), -5, .1))

@R('capJetGo', 3, -15.5, voices=1, win=.3, press=7, size=1.3, wet=-13, duck=[.35, .8], bal=(.27, .33))
def _(r, i):   # the charged leap: he takes off on them
    x = _roar(r, 1.15, [(0, .3), (.04, 1), (.3, .9), (.6, .45), (1, 0)], [.86, .92, .8][i], -.3)
    return mix((_light(r, .8), 0, 0), (clip(BG + 'cannon_02.ogg', .9 * jit(r)), -3, 0), (dec(clip(BLAST + 'explosion3.ogg', .9), .3), -3, .005), (x, 1, .015), (thump(170, 48, .18, .6), 0, 0))

@R('capJetSlam', 4, -14.5, voices=2, win=.12, press=7, size=1.4, wet=-12, duck=[.35, .8], o=.35, bal=(.27, .33))
def _(r, i):   # the head meets the ground with all four still burning: the blast goes out along it
    b = clip('oga/chunky-explosion/Chunky_Explosion.mp3', 1.15 * jit(r)); x = _roar(r, .6, [(0, 1), (.15, .9), (.45, .4), (1, 0)], [.9, .82, .97, .86][i], -.5)
    return mix((crack(r, .005, (700, 5000)), -4, 0), (dec(b, .4), 0, 0), (dec(clip(BLAST + 'explosion1_0.ogg', .9 * jit(r)), .35), -3, .004), (clip(BG + 'bang_0%d.ogg' % [3, 9, 3, 9][i], .8 * jit(r)), -2, 0), (x, -3, .02),
        (thump(190, 46, .17, .6), 1, 0), (clip(pick(r, GROUND), .8 * jit(r)), -8, .1))

@R('capHomer', 3, -13.5, voices=2, win=.1, press=7, size=1.3, wet=-13, duck=[.3, .8], o=.25)
def _(r, i):   # out of the park: the crack of it, then the machine whistling away
    w = whoosh(r, .9, [(0, 1900), (1, 620)], [(0, 0), (.1, .8), (.4, .5), (1, 0)], .12)
    return mix((crack(r, .005, (900, 7000)), -2, 0), (punch(clip(MW + 'wood_hammer_01.ogg', .7), 2), -2, 0), (dec(clip('oga/metal-impact-sounds/bong1.wav', .8 + .08 * i), .5), -4, 0), (punch(plate(r, .6), 1.8), -1, 0), (thump(180, 52, .15, .5), 1, 0), (w, -15, .06))

@R('capKick', 3, -16.5, voices=2, win=.1, press=6)
def _(r, i): return mix((clip('oga/impact/qubodupImpact/qubodupImpactMeat0%d.flac' % (1 + i % 2), .85 * jit(r)), 0, 0), (punch(plate(r, .85), 1.6), -2, 0), (thump(200, 70, .09), 0, 0), (scrap(r, .9, .4), -13, .07))

@R('capRage', 1, -14, voices=1, win=1, press=6, size=1.4, wet=-13, duck=[.6, .75], o=.4)
def _(r, i):   # Blood Rage: two war drums and a roar through the teeth
    ro = clip(RP + 'creature_roar_02.ogg', .8); rb = clip(RP + 'creature_roar_01.ogg', .6)
    return mix((thump(120, 58, .3, .9), 0, 0), (clip(S1 + 'slam_02.ogg', .7), -2, 0), (thump(130, 62, .3, .9), 1, .2), (clip(S1 + 'slam_03.ogg', .7), -1, .2), (peq(ro, 900, 4), -3, .22), (rb, -5, .24), (clip(RP + 'spell_fire_03.ogg', .8), -10, .2))

@R('capWhirl', 4, -22.5, voices=3, win=.1, press=5)
def _(r, i):   # one turn of the whirlwind
    x = whoosh(r, .36, [(0, 260), (.45, 900 * jit(r)), (1, 260)], [(0, .05), (.45, 1), (1, .05)], .55, .4)
    return mix((x, 0, 0), (clip(SW + '%d.wav' % (3 + 4 * (i % 2)), .6, trim=False), -1, .08), (hp(clip(RP + 'blade_0%d.ogg' % (1 + i % 3), .75), 1500), -14, .08))

@R('capAxeThrow', 3, -20.5, voices=2, win=.1, press=5)
def _(r, i):   # end over end, each turn further off
    L = [(clip(SW + '3.wav', .55, trim=False), 1, 0)]
    for k in range(6):
        L.append((whoosh(r, .17, [(0, 420), (.5, 1150 * .94 ** k), (1, 420)], [(0, 0), (.5, 1), (1, 0)], .4, .4), -2.5 * k, .06 + .125 * k))
    return mix(*L)
@R('capAxeCatch', 3, -20, voices=2, win=.1, press=5)
def _(r, i): return mix((clip(MW + 'wood_hit_0%d.ogg' % (7 + i % 3), .9), 0, 0), (clip(FW + 'sheath-squeeze-0%d.wav' % (1 + i))[:n_(.15)], -9, 0), (dec(clip(FW + 'sword-thermos-hit-01.wav', .75 + .08 * i), .12), -9, .005), (thump(210, 100, .05), -3, 0))

# ============================================================================================ Raijin's Twin Axes: lightning and thunder (no hiss, no rain, nothing that rings)
EL = 'electric/'; TH = S2 + 'thunder_01.ogg'
def _snap(r, k=1.0):   # one electric snap: a real spark, its bite rounded off
    return lp(peq(clip(EL + ('spark.wav' if r.random() < .6 else 'continuousspark.wav'), k * r.uniform(.5, .95)), 1400, 6, .7), 7500)
def _tear(r, n, t, k=1.0):   # the air torn open: snaps that crowd at the start and thin out
    return mix(*[(cut(_snap(r, k), r.uniform(.03, .09), .02), -2 - 13 * u + r.uniform(-3, 0), t * u ** 1.6, r.uniform(-.35, .35)) for u in np.sort(r.random(n))])
def _body(r, p, t, tau):   # the roll: real thunder, brought up where a TV can play it
    return dec(peq(hp(clip(TH, p), 90), 700, 9, .6)[:n_(t)], tau, .05)

@R('capStormZap', 4, -25, voices=3, win=.07, press=5, size=.5)
def _(r, i): return mix((_tear(r, 5, .09, .9), 0, 0), (_body(r, 2.2, .2, .06), -5, 0), (thump(260, 120, .03), -9, 0))

@R('capStormBolt', 5, -17.5, voices=4, win=.06, press=7, size=1.3, wet=-13, o=.25)
def _(r, i):   # a stroke close by: the crack, the tear, a short roll
    return mix((clip(BG + 'bang_0%d.ogg' % (1 + i), .8 * jit(r)), -2, .004), (_tear(r, 12, .2, .8), 0, 0), (_body(r, 1.25 * jit(r, .1), .7, .2), -1, .01), (thump(190, 70, .1), -3, .003))

@R('capStormHit', 2, -13.5, voices=1, win=.4, press=8, size=1.9, wet=-11, duck=[.5, .7], o=.6)
def _(r, i):   # the great bolt on the crossed axes
    return mix((clip(BG + 'cannon_0%d.ogg' % (2 + i), .75), -1, 0), (clip(BG + 'bang_0%d.ogg' % (6 + i), .7), -2, .006), (_tear(r, 26, .5, .7), 0, 0), (_body(r, .95, 1.7, .55), 1, .02), (thump(150, 52, .25, .6), 0, .004))

@R('capStormSlam', 2, -12.5, voices=1, win=.5, press=9, size=2.4, wet=-10, duck=[.9, .6], o=1.0)
def _(r, i):   # the thunderclap: steel into stone, the crack, and it rolls away over the hills
    return mix((clip(S1 + 'slam_0%d.ogg' % (2 + i), .7), -1, 0), (clip(BG + 'cannon_0%d.ogg' % (4 + i), .65), 0, .01), (_tear(r, 34, .8, .65), 0, .005), (_body(r, .8, 2.6, .9), 2, .03), (_body(r, 1.1, 1.6, .6), -5, .42), (thump(130, 46, .35, .8), 0, .004))

@R('capStormCall', 1, -19.5, voices=1, win=1, press=6, size=1.0, wet=-15, o=.05)
def _(r, i):   # half a second until it strikes: snaps that run together faster and faster over a growl that rises
    L = [(cut(_snap(r, .6 + .5 * u), .05, .02), -13 + 12 * u, .47 * u ** .55, r.uniform(-.4, .4)) for u in np.linspace(.02, 1, 22)]
    g = peq(hp(clip(TH, 1.3), 90), 500, 6, .7)[:n_(.5)][::-1]
    return mix(*L, (g, -4, 0), (clip(RP + 'creature_roar_02.ogg', .85), -11, .05))

@R('capStormReady', 1, -20, voices=1, win=1, press=5, size=1.6, wet=-12, o=.5)
def _(r, i):   # the storm is his: three quick snaps and far thunder answering
    return mix((_tear(r, 6, .07, 1.0), -2, 0), (_tear(r, 6, .07, .85), 0, .13), (_tear(r, 12, .2, .7), 1, .27), (_body(r, .85, 1.8, .6), 0, .3))

# ============================================================================================ guns (real ones: The Free Firearm Sound Library, near and mid microphones)
def gun(folder, f, at, rate, t, tau=None, hold=.08):
    x = clip(GN + folder + '/' + f, rate, at - .02, at + t * rate)
    return dec(x, tau, hold) if tau else x
NOVA = [('Nova', 'O_21P.wav', .43), ('Nova', 'O_21P.wav', 3.46), ('Mossberg', 'N_30P.wav', 1.70), ('Mossberg', 'N_30P.wav', 4.96)]
MOS = [('Mosin Nagant', 'M_21P.wav', 1.03), ('Mosin Nagant', 'M_21P.wav', 5.01), ('Mosin Nagant', 'M_21P.wav', 9.15), ('Mosin Nagant', 'M_21P.wav', 14.13)]
MOF = [('Mosin Nagant', 'M_26P.wav', 1.14), ('Mosin Nagant', 'M_26P.wav', 6.1), ('Mosin Nagant', 'M_26P.wav', 10.74)]
ARI = [('Arisaka', 'E_25P.wav', .52), ('Arisaka', 'E_25P.wav', 4.03), ('1917', 'B_24P.wav', 1.3)]
SKS = [('SKS', 'U_14P.wav', 3.58), ('SKS', 'U_14P.wav', 6.75), ('SKS', 'U_14P.wav', 10.21), ('SKS', 'U_14P.wav', 13.29)]
AR = [('AR-15', 'D_32P.wav', .70), ('AR-15', 'D_32P.wav', 5.65), ('AK-47', 'C_28P.wav', .61), ('AK-47', 'C_28P.wav', 3.25), ('AK-47', 'C_28P.wav', 6.02), ('AK-47', 'C_28P.wav', 9.15)]
P32 = [('PPSh', 'P_30P.wav', t) for t in (.96, 4.38, 8.24, 11.42, 15.09)]

@R('capMusket', 4, -13, voices=3, win=.2, press=11, size=1.3, wet=-14, duck=[.3, .8], o=.35)
def _(r, i):   # black powder: the pan's hiss, then a fat, smoky boom that rolls away over the field
    pan = hp(whoosh(r, .1, [(0, 3500), (1, 5500)], [(0, .2), (.6, 1), (1, .4)], .6), 1500)
    return mix((pan, -19, 0), (gun(*NOVA[i], .78, 1.6), 0, .035), (gun(*MOF[i % 3], .72, 1.4), -4, .037), (clip(BG + 'cannon_0%d.ogg' % (3 + i % 3), .9), -7, .036), (peq(thump(170, 55, .12, .5), 300, 4), -4, .036),
        (bp(noise(r, .9) * np.exp(-np.arange(n_(.9)) / SR / .28)[:, None], 300, 2200) / 3.2, -21, .06))

@R('capRifle', 4, -12, voices=3, win=.2, press=14, size=1.6, wet=-15, duck=[.3, .8], o=.35)
def _(r, i):   # the rifled long gun: a flat hard crack, a long echo
    return mix((gun(*MOS[i], .92, 1.4), 0, 0), (gun(*SKS[i], .88, 1.0), -3, 0), (gun(*MOF[i % 3], .95, 1.6), -6, .002), (thump(200, 70, .07), -5, 0), (crack(r, .003, (1800, 9000)), -7, 0))

@R('capSniper', 3, -8.4, voices=2, win=.25, press=14, size=2.0, wet=-13, duck=[.4, .75], o=.5)
def _(r, i):   # the clockwork sniper: heavier still, the valley answers, a mainspring lets go inside
    return mix((gun(*ARI[i], .86, 1.6), 0, 0), (gun(*MOS[i], .78, 1.6), -1, 0), (gun(*NOVA[i], .7, 1.4), -5, 0), (thump(170, 50, .13, .5), -2, 0), (crack(r, .004, (1500, 9000)), -6, 0),
        (gun(*MOF[i], .8, 2.2), -9, .16), (clip(MW + 'metal_spring_0%d.ogg' % (1 + i % 2), 1.0), -20, .07))

@R('cap50', 3, -9.5, voices=2, win=.25, press=12, size=2.6, wet=-12, duck=[.55, .7], o=.6)
def _(r, i):   # the Siegebreaker .50: capacitors snap, the air tears, the ground feels it
    t = np.arange(n_(.32)) / SR; f = 90 + 3200 * np.exp(-t / .035)
    z = st(np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.exp(-t / .07)); z = bp(z, 250, 6500); z /= np.abs(z).max()
    return mix((z, -9, 0), (gun(*ARI[i], .66, 1.6), 0, .004), (gun(*NOVA[i + 1], .6, 1.6), 0, .004), (gun(*MOS[i], .7, 1.4), -2, .004), (crack(r, .008, (900, 8000)), -4, .003), (thump(150, 38, .26, .9), 1, .004),
        (dec(clip('oga/chunky-explosion/Chunky_Explosion.mp3', 1.1), 1.0), -6, .02), (gun(*MOF[i], .66, 2.4), -8, .2), (clip(RP + 'spell_fire_0%d.ogg' % (2 + i), 1.3), -18, .32))

# ============================================================================================ strings, slings, throws
def twang(r, f, tau, br): return pluck(r, f * jit(r, .03), tau, br)
@R('capBow', 5, -20, voices=3, win=.1, press=5)
def _(r, i):   # the string slaps home, the limbs knock, the arrow is already past the ear
    a = whoosh(r, .34, [(0, 3800), (.2, 2600 * jit(r)), (1, 900)], [(0, 0), (.08, 1), (.35, .35), (1, 0)], .4, .3)
    return mix((twang(r, 118, .09, .7), -1, 0), (twang(r, 237, .05, .9), -6, 0), (clip(MW + 'wood_hit_0%d.ogg' % (5 + 2 * (i % 2)), 1.05 * jit(r)), -2, .002), (thump(260, 150, .035), -3, 0), (a, -4, .008), (cut(clip(FW + 'arrow-feathers-0%d.wav' % (1 + i % 3), 1.4), .12), -14, .01), (crack(r, .002, (2000, 7000)), -11, 0))

@R('capSling', 4, -21, voices=3, win=.1, press=5)
def _(r, i):   # the last turn of the cord, then its tip cracks
    x = whoosh(r, .3, [(0, 320), (.5, 1250 * jit(r)), (1, 2400)], [(0, .1), (.5, 1), (.75, .2), (1, 0)], .45, .3)
    return mix((x, 0, 0), (crack(r, .004, (1400, 7000)), -3, .13), (cut(clip(FW + 'quiver-leather-squeeze-0%d.wav' % (5 + i % 4), 1.3), .1), -8, .1), (thump(260, 130, .04), -5, .13), (clip(SW + '%d.wav' % (1 + i), .9, trim=False), -2, .09))

@R('capSlingshot', 5, -20.5, voices=3, win=.1, press=5)
def _(r, i):   # rubber snaps: a slap, a wobble, the ball hums off
    a = whoosh(r, .22, [(0, 2600), (1, 900)], [(0, 0), (.1, 1), (.5, .3), (1, 0)], .35)
    return mix((twang(r, 165, .05, .5), 0, 0), (cut(clip(S1 + 'spring_07.ogg', 1.5 * jit(r)), .16), -7, .004), (crack(r, .004, (900, 5000)), -4, 0), (clip(MW + 'wood_hit_06.ogg', 1.0 * jit(r)), -5, .002), (thump(280, 150, .04), -3, 0), (a, -6, .01))

@R('capChistera', 4, -19.5, voices=3, win=.1, press=5)
def _(r, i):   # the basket creaks through its arc and whips the ball out
    x = whoosh(r, .36, [(0, 260), (.5, 1500 * jit(r)), (1, 3000)], [(0, .1), (.45, 1), (.65, .35), (1, 0)], .5, .35)
    return mix((x, 0, 0), (cut(clip(MW + 'wood_cracking_0%d.ogg' % (1 + i), 1.4), .16), -13, 0), (clip(SW + '3.wav', .7, trim=False), 0, .07), (clip(MW + 'wood_hit_03.ogg', 1.1 * jit(r)), -5, .16), (thump(240, 120, .05), -4, .16), (crack(r, .003, (1500, 7000)), -7, .16))

@R('capSpear', 4, -20.5, voices=3, win=.1, press=5)
def _(r, i):   # a javelin leaves the hand; the shaft hums as it flies
    x = whoosh(r, .42, [(0, 260), (.3, 1300 * jit(r)), (1, 420)], [(0, 0), (.28, 1), (.5, .4), (1, 0)], .5, .3)
    t = np.arange(n_(.5)) / SR; w = st(np.sin(2 * np.pi * 185 * t) * (.55 + .45 * np.sin(2 * np.pi * 23 * t)) * np.exp(-t / .14)); w = np.tanh(2 * w)
    return mix((x, 0, 0), (w, -11, .1), (clip(SW + '%d.wav' % (3 + 4 * (i % 2)), .66, trim=False), 1, .06), (cut(clip(FW + 'quiver-leather-squeeze-0%d.wav' % (5 + i), 1.2), .1), -14, 0))

@R('capMortar', 3, -14, voices=2, win=.2, press=7, size=1.1, wet=-14, duck=[.25, .85], o=.3)
def _(r, i):   # thoomp: a pot of fire kicked out of a tube
    t = np.arange(n_(.4)) / SR; tube = st(np.sin(2 * np.pi * np.cumsum(230 + 60 * np.exp(-t / .03)) / SR) * np.exp(-t / .09)); tube = np.tanh(2.5 * tube)
    return mix((tube, -3, 0), (clip(BG + 'cannon_02.ogg', .85 * jit(r)), 0, 0), (lp(gun(*NOVA[i], .6, .9), 1800), -1, 0), (thump(150, 55, .12, .5), 0, 0), (crack(r, .005, (700, 4500)), -8, 0), (clip(RP + 'spell_fire_0%d.ogg' % (3 + i), 1.1), -11, .05))

@R('capRocket', 4, -13, voices=3, win=.1, press=7, size=1.4, wet=-15, duck=[.25, .85], o=.35)
def _(r, i):   # the charge lights: a bang, a ripping roar going away
    ro = whoosh(r, 1.15, [(0, 1500), (.15, 1000), (1, 330)], [(0, .2), (.05, 1), (.3, .6), (1, 0)], .95, .35)
    ro = ro * (1 + .35 * lp(noise(r, len(ro) / SR)[:len(ro)], 60) * 6).clip(.3, 1.8)
    return mix((clip(BG + 'fw_0%d.ogg' % (1 + 2 * (i % 2)), .85), -1, 0), (ro / np.abs(ro).max(), 0, .01), (clip(BG + 'bang_0%d.ogg' % (5 + i % 3), .8), -2, 0), (thump(160, 55, .14, .5), -1, 0), (clip(RP + 'spell_fire_0%d.ogg' % (2 + i), .85), -7, .03), (crack(r, .006, (900, 6000)), -7, 0))

@R('capStar', 6, -23.5, voices=4, win=.08, press=4)
def _(r, i):   # a throwing star off the fingers: a thin spinning zip
    t = np.arange(n_(.26)) / SR; sp = .55 + .45 * np.sin(2 * np.pi * 46 * jit(r) * t)
    x = whoosh(r, .26, [(0, 2600), (.25, 4600 * jit(r)), (1, 2500)], [(0, 0), (.18, 1), (.5, .35), (1, 0)], .28, .3); x = x * sp[:len(x), None]
    return mix((x, 0, 0), (clip(SW + '%d.wav' % pick(r, [10, 11, 12, 13]), 1.1 * jit(r), trim=False), -1, .01), (dec(hp(clip(FW + 'belt-buckle-0%d.wav' % pick(r, [1, 4]), .8 * jit(r)), 2000), .04), -13, 0))
@R('capKnife', 4, -22, voices=3, win=.08, press=4)
def _(r, i):
    x = whoosh(r, .28, [(0, 900), (.25, 3000 * jit(r)), (1, 1100)], [(0, 0), (.2, 1), (.5, .3), (1, 0)], .4, .4)
    return mix((x, 0, 0), (clip(SW + '%d.wav' % (1 + i), .95, trim=False), 0, .015), (cut(hp(clip(FW + 'knife-unsheathe-02.wav', 1.6 * jit(r)), 1500), .08), -12, 0))
@R('capLob', 3, -24, voices=2, win=.1, press=4)
def _(r, i):   # a pot goes over, its fuse spitting
    f = hp(noise(r, .7), 2600) * (np.interp(np.arange(n_(.7)) / SR, [0, .08, .4, .7], [0, 1, .5, 0]) * (r.random(n_(.7)) ** 3))[:, None]
    return mix((whoosh(r, .36, [(0, 240), (.35, 760), (1, 300)], [(0, 0), (.32, 1), (1, 0)], .6, .2), 0, 0), (clip(SW + '3.wav', .75, trim=False), 0, .04), (f / np.abs(f).max(), -11, .05), (cut(clip('rpg/RPG Sound Pack/inventory/cloth.wav', 1.1), .2), -8, 0))
@R('capChak', 3, -21, voices=3, win=.1, press=4, o=.2)
def _(r, i):   # the war chakram: a ring singing as it spins
    t = np.arange(n_(.95)) / SR; tr = .5 + .5 * np.sin(2 * np.pi * 17 * t)
    g = fade(ring(r, 1240 * jit(r, .02), .38, .95, 5, .006, (1, 1.52, 2.03, 3.1, 4.4)), .01, .2) * tr[:, None]
    w = whoosh(r, .9, [(0, 1100), (.2, 2400), (1, 900)], [(0, 0), (.12, 1), (.4, .4), (1, 0)], .4, .3) 
    return mix((w * tr[:len(w), None], 0, 0), (g / np.abs(g).max(), -8, .01), (clip(SW + '7.wav', .8, trim=False), 1, .02), (hp(clip(UN + '3.wav', 1.2), 1500)[:n_(.12)], -11, 0))
@R('capFuma', 3, -21, voices=2, win=.2, press=4)
def _(r, i):   # the great four-bladed star opens and turns round him
    L = [(clip(MW + 'tools_0%d.ogg' % (5 + 3 * (i % 2)), .9), -8, 0), (clip(FW + 'sword-knife-clash-14.wav', .7), -12, .03)]
    for k in range(5): L.append((whoosh(r, .2, [(0, 380), (.5, 1300 * jit(r)), (1, 380)], [(0, 0), (.5, 1), (1, 0)], .42, .4), -1.5 * k, .05 + .13 * k))
    return mix(*L)

# ============================================================================================ what his shots do when they land (projHit)
@R('hitArrow', 6, -23, voices=6, win=.05, press=5, pitch=.06)
def _(r, i): return mix((clip(BF + 'wood_hit_0%d.ogg' % (1 + 2 * (i % 2)), 1.15 * jit(r)), 0, 0), (cut(clip(BF + 'hit_%s.ogg' % pick(r, ['05', '09', '11']), .9), .07), -5, 0), (plate(r, 1.2), -7, 0), (thump(260, 150, .035), -3, 0), (twang(r, 190, .06, .4), -12, .01))
@R('hitStone', 5, -21, voices=6, win=.05, press=5, pitch=.06)
def _(r, i): return mix((clip('oga/impact/qubodupImpact/qubodupImpactStone.flac', 1.15 * jit(r, .1)), 0, 0), (punch(plate(r, 1.0), 1.5), -2, 0), (cut(clip(RP + 'item_stone_0%d.ogg' % (1 + i % 4), .9), .2), -9, .02), (thump(240, 110, .05), -2, 0), (scrap(r, 1.2, .25), -18, .05))
@R('hitPelota', 4, -20, voices=6, win=.05, press=5, pitch=.05)
def _(r, i): return mix((clip(MW + 'wood_h%s.ogg' % pick(r, ['it_03', 'ammer_02', 'it_07']), jit(r)), 0, 0), (dec(clip(S1 + 'metal_0%d.ogg' % pick(r, [1, 4, 5, 7]), 1.15 * jit(r)), .12), -3, 0), (thump(250, 110, .05), -1, 0), (crack(r, .002, (1500, 7000)), -7, 0))
@R('hitKnife', 5, -22.5, voices=6, win=.05, press=5, pitch=.06)
def _(r, i): return mix((crack(r, .002, (3000, 9500)), -4, 0), (shing(r, .85, .04), -5, 0), (punch(plate(r, 1.15), 1.5), -2, 0), (thump(280, 150, .03), -3, 0))
@R('hitBullet', 6, -21.5, voices=6, win=.05, press=5, pitch=.07)
def _(r, i):   # lead on iron: a smack, a ping going off
    f0 = r.uniform(1700, 2900); t = np.arange(n_(.28)) / SR; p = st(np.sin(2 * np.pi * np.cumsum(f0 * np.exp(-t * r.uniform(.8, 2.2))) / SR) * np.exp(-t / .07))
    return mix((crack(r, .002, (1800, 9000)), -2, 0), (punch(plate(r, 1.1), 1.6), 0, 0), (cut(clip(MW + 'hammer_0%d.ogg' % (1 + i % 4), .8 * jit(r)), .1), -4, 0), (thump(260, 120, .04), -2, 0), (p, -16, .004))
@R('hitSlash', 5, -22, voices=6, win=.05, press=5, pitch=.05)
def _(r, i): return mix((shing(r, .8, .08), -3, 0), (punch(plate(r, 1.05), 1.5), -2, 0), (whoosh(r, .2, [(0, 3000), (1, 900)], [(0, 1), (.3, .5), (1, 0)], .4), -7, 0), (thump(240, 120, .04), -4, 0))

# ============================================================================================ reloads: hands, wood, iron (quiet, close, dry)
def RL(key, takes=2, lk=-27, **k): return R(key, takes, lk, voices=2, win=.1, press=3, size=.4, wet=-24, **k)
@RL('rlQuiver', 3)
def _(r, i): return cut(clip(FW + 'arrow-grab-from-quiver-0%d.wav' % [1, 6, 3][i], 1.35), .4)
@RL('rlNock', 3)
def _(r, i): return mix((clip(MW + 'wood_hit_06.ogg', 1.5 + .1 * i), -3, 0), (cut(clip(FW + 'arrow-feathers-0%d.wav' % (1 + i), 1.2), .15), -6, 0), (twang(r, 310, .04, .5), -9, .01))
@RL('rlDraw', 3, -28)
def _(r, i):   # the limbs bend: a creak that climbs
    c = clip(FW + 'quiver-leather-squeeze-%s.wav' % ['05', '08', '06'][i], 1.0); g = clip(MW + 'wood_squeak_0%d.ogg' % (1 + i % 2), .8)
    return mix((cut(c, .42), 0, 0), (cut(g, .35), -8, .04), (cut(clip(MW + 'wood_cracking_0%d.ogg' % (1 + i), 1.2), .3), -12, .08))
@RL('rlRam', 3, -26)
def _(r, i): return mix((cut(clip(FW + 'knife-sheathe-0%d.wav' % [1, 3, 4][i], .95), .24), -2, 0), (clip(MW + 'wood_hit_0%d.ogg' % (5 + 2 * (i % 2)), .9), -2, .17), (clip(MW + 'hammer_02.ogg', .7), -12, .17))
@RL('rlPowder', 2, -29)
def _(r, i):
    g = hp(noise(r, .34), 2200) * (np.interp(np.arange(n_(.34)) / SR, [0, .05, .22, .34], [0, 1, .7, 0]) * (r.random(n_(.34)) ** 6))[:, None]
    return mix((g / np.abs(g).max(), 0, .03), (cut(clip(RP + 'item_wood_0%d.ogg' % (1 + i), 1.4), .1), -4, 0))
@RL('rlCock', 3, -25)
def _(r, i): return mix((cut(clip(EQ3, 1.0, [1.46, 2.67, 18.03][i], [1.7, 2.98, 18.2][i]), .2), 0, 0), (clip(RP + 'lock_02.ogg', 1.1)[:n_(.15)], -4, .015), (thump(300, 190, .02, .1), -10, .02))
@RL('rlTurn', 2, -26)
def _(r, i): return mix((cut(clip(MW + 'tools_%s.ogg' % ['08', '10'][i], 1.0), .35), 0, 0), (clip(S2 + 'switch_02.ogg', .9), -4, .1))
@RL('rlPouch', 3)
def _(r, i): return mix((cut(clip(FW + 'quiver-leather-squeeze-0%d.wav' % [9, 1, 2][i], 1.3), .2), 0, 0), (cut(clip(RP + 'item_stone_0%d.ogg' % (1 + i), 1.2), .12), -7, .04))
@RL('rlBand', 2, -28)
def _(r, i): return mix((cut(clip(FW + 'quiver-leather-squeeze-0%d.wav' % (7 + i), 1.5), .25), 0, 0), (cut(clip(S1 + 'spring_09.ogg', 1.6), .15), -14, .06))
@RL('rlBall', 2, -27)
def _(r, i): return mix((clip(MW + 'wood_hit_07.ogg', 1.3 + .1 * i), 0, 0), (cut(clip(MW + 'wood_cracking_02.ogg', 1.3), .12), -9, .03))
@RL('rlPot', 2, -26)
def _(r, i): return mix((cut(clip(S1 + 'pot_0%d.ogg' % (1 + i), 1.0), .3), 0, 0), (thump(190, 110, .04, .2), -6, .01), (cut(clip(RP + 'item_stone_03.ogg'), .15), -10, .02))
@RL('rlRocket', 2, -24)
def _(r, i): return mix((cut(clip(FW + 'knife-sheathe-01.wav', .8), .26), -4, 0), (clip(MW + 'metal_close_01.ogg', 1.1)[:n_(.3)], -1, .17), (thump(180, 90, .05, .2), -4, .19), (clip(RP + 'lock_03.ogg', 1.1)[:n_(.25)], -5, .24))
@RL('rlBolt', 2, -23.5)
def _(r, i): return mix((clip('oga/gun-reload-sounds/shotguncock_0.wav', 1.1 + .06 * i, .05, .24), 0, 0), (clip(EQ3, 1.0, 4.28, 4.45), -5, 0), (cut(clip(FW + 'belt-buckle-01.wav', .8), .12), -13, .1))
@RL('rlBoltIn', 2, -22.5)
def _(r, i): return mix((clip('oga/gun-reload-sounds/shotguncock_0.wav', .95 + .06 * i, .22, .42), 0, 0), (clip(S2 + 'switch_01.ogg', .8), -3, .02), (thump(260, 140, .03, .12), -5, .02))
@RL('rlSpear', 2, -28)
def _(r, i): return mix((cut(clip(FW + 'arrow-grab-from-quiver-0%d.wav' % (1 + 5 * i), .9), .3), 0, 0), (clip(MW + 'wood_hit_05.ogg', 1.0), -5, .16))
@RL('rlVent', 2, -24)
def _(r, i): return mix((whoosh(r, .55, [(0, 5200), (1, 2400)], [(0, 1), (.15, .7), (1, 0)], .7), 0, 0), (clip(S2 + 'switch_02.ogg', .8), 0, 0), (thump(220, 110, .04, .2), -5, 0))
@RL('rlCell', 2, -23.5)
def _(r, i): return mix((clip(MW + 'metal_close_01.ogg', .95)[:n_(.3)], 0, 0), (clip(RP + 'lock_03.ogg', .9)[:n_(.25)], -2, .06), (fade(ring(r, 660, .22, .5, 3, .002, (1, 2, 3)), .05), -12, .12), (thump(190, 95, .05, .2), -4, 0))

# ============================================================================================ the rotary guns: two seamless 1 s loops (Sfx.mini_drive: the pitch follows the barrels)
def _wrap(x, n):
    o = np.zeros((n, 2))
    for k in range(0, len(x), n): s = x[k:k + n]; o[:len(s)] += s
    return o
def loop_fire():
    """50 real shots a second folded into a ring: a ripping roar with every round still in it"""
    r = np.random.default_rng(77); n = SR; o = np.zeros((n, 2))
    S = [gun(*a, 1.0, .5, .05, .012) for a in AR] + [gun(*a, .85, .4, .045, .01) for a in P32]
    T = [lp(gun(*a, .8, .8, .16, .03), 2600) for a in AR[:4]]
    for k in range(50):
        at = n_(k / 50 + r.uniform(-.0011, .0011)) % n
        x = S[int(r.integers(len(S)))] * r.uniform(.8, 1.05)
        o += np.roll(_wrap(x, n), at, 0)
        if k % 5 == 0: o += np.roll(_wrap(T[int(r.integers(len(T)))], n), at, 0) * .45
        c = crack(r, .0015, (2500, 9000)) * .3; o += np.roll(_wrap(c, n), at, 0)
        o += np.roll(_wrap(thump(190, 95, .012, .06), n), at, 0) * .3
    x = np.concatenate([o, o, o]); x = peq(hp(x, 70), 420, 3, .8); x = peq(x, 1700, 2.5, .8); x = limit(x, 9)
    return x[n:2 * n]
def loop_motor():
    """gears and a six-barrel spindle: whole numbers of turns in the loop"""
    r = np.random.default_rng(78); n = SR; t = np.arange(n) / SR; o = np.zeros((n, 2))
    for f, g in ((60, .5), (120, .5), (180, .35), (360, .6), (720, .5), (1080, .28), (1440, .22), (2160, .12), (2880, .08)):
        for c in range(2): o[:, c] += g * np.sin(2 * np.pi * f * t + r.uniform(0, 6.28) + .6 * np.sin(2 * np.pi * 20 * t)) * (1 + .3 * np.sin(2 * np.pi * 20 * t + f))
    tk = clip(EQ3, 1.6, 7.97, 8.04)
    for k in range(60): o += np.roll(_wrap(tk * r.uniform(.5, 1), n), n_(k / 60), 0) * .55
    F = np.fft.rfft(r.standard_normal((n, 2)), axis=0); f = np.fft.rfftfreq(n, 1 / SR); F *= np.exp(-.5 * (np.log2(np.maximum(f, 1) / 2400) / .8) ** 2)[:, None]
    ns = np.fft.irfft(F, n, axis=0); o += ns / np.abs(ns).max() * .35
    x = np.concatenate([o, o, o]); return limit(hp(x, 60), 3)[n:2 * n]
LOOPS = {'mini_fire': (loop_fire, -12.5), 'mini_mot': (loop_motor, -18.0)}   # loudness at full gain; mini_drive multiplies by up to 0.95 and 0.38

# ============================================================================================
def enc(x, path, args):
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-'] + args + [path], input=x.astype(np.float32).tobytes(), check=True)

def build(key):
    S = RECIPES[key]; L = []
    for i in range(S['takes']):
        r = np.random.default_rng([sum(map(ord, key)) * 131 + len(key), i])
        x = finish(field(S['fn'](r, i), S['size'], S['wet']), S['press'], o=S['o'], bal=S['bal'])
        L.append((x, loud(x)))
    return key, L

def main():
    os.makedirs(OUT, exist_ok=True)
    open_ = json.load(open(MAN)) if os.path.exists(MAN) else {}
    want = sys.argv[1:]
    keys = [k for k in RECIPES if not want or any(k.startswith(w) for w in want)]
    from multiprocessing import Pool
    with Pool() as P:
        for key, L in P.imap(build, keys):
            S = RECIPES[key]; g = []
            for i, (x, l) in enumerate(L):
                enc(x, os.path.join(OUT, '%s.%d.ogg' % (key, i)), ['-c:a', 'libvorbis', '-q:a', '5'])
                g.append(round(db(S['lk'] - l), 4))
            e = {'dir': 'weapons', 'n': len(L), 'g': g, 'dur': round(max(len(x) for x, _ in L) / SR, 3), 'lv': S['lv']}
            if S['duck']: e['duck'] = S['duck']
            open_[key] = e
            print('%-13s n%d dur%.2f g%s bands%s peak at %d ms' % (key, len(L), e['dur'], ' '.join('%.2f' % v for v in g), bands(L[0][0]), 1000 * np.argmax(np.abs(L[0][0]).max(1)) / SR), flush=True)
    for nm, (fn, lk) in LOOPS.items():
        if want and not any(nm.startswith(w) for w in want): continue
        x = fn(); x = x / np.abs(x).max(); l = loud(np.concatenate([x, x])); k = min(.98, db(lk - l))
        enc(x * k, os.path.join(ROOT, 'assets/sfx/loops', nm + '.wav'), ['-c:a', 'pcm_s16le', '-map_metadata', '-1', '-fflags', '+bitexact'])
        print(nm, 'loud %.1f' % (l + 20 * np.log10(k)), bands(x))
    for k in list(open_):
        if k not in RECIPES: del open_[k]
    with open(MAN, 'w') as f: f.write('{\n' + ',\n'.join(' %s: %s' % (json.dumps(k), json.dumps(open_[k])) for k in RECIPES if k in open_) + '\n}\n')

if __name__ == '__main__': main()
