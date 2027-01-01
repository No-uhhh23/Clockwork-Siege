"""The fireworks over a won realm (scripts/game/triumph.gd). All synthesis: no recordings needed, so `python3 build.py hanabi` runs without fetch.py."""
from sounds import *
from dsp import *

@S("hanabiUp", 3, -27, 1.5, top=2, lv=[0.3, 0.08, 4, 0.1, 0.08])
def _(i):   # a thump from the mortar, and a breath of fire climbing away
    return verb(mix((thump(150, 60, 0.12, 0.03, 0.5), 1.0), (env(noise(0.06, 300, 2600), 0, 0, 0.03), 0.5), (air(700, 3600, 0.25, 0.55, 0.45, 1.0), 0.55, 0.04)), "field", 0.3)

@S("hanabiBoom", 5, -17, 3.4, bass=0.7, top=2, lv=[0.4, 0.12, 5, 0.14, 0.07])
def _(i):   # a round, soft-edged thunder that rolls off the hills, then the stars crackling out
    x = mix((thump(ru(88, 108), 34, 0.42, 0.05, 1.5), 1.6), (env(noise(0.5, 60, 900), 0.002, 0.03, 0.16), 0.9), (crunch(120, 900, 0.1), 0.35))
    for k in range(int(ru(26, 40))):
        x = mix((x, 1.0), (env(noise(0.02, 2200, 9000), 0, 0, ru(0.002, 0.006)), ru(0.03, 0.10), ru(0.55, 2.3)))
    return verb(x, "vast", 0.45)
