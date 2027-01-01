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

@S("thunderFar", 4, -27, 5.5, bass=0.5, top=1, lv=[0.3, 0.1, 5, 0.12, 0.08])
def _(i):   # weather (scripts/world/weather.gd): thunder behind the hills, long, soft-edged, never a crack
    x = env(noise(4.6, 32, ru(150, 230)), 0.25, 0.5, 1.5)
    for k in range(int(ru(3, 6))):
        x = mix((x, 1.0), (env(noise(1.4, 36, ru(180, 380)), 0.05, 0.08, ru(0.25, 0.5)), ru(0.4, 1.0), ru(0.0, 2.4)))
    return verb(x, "vast", 0.5)

@S("shutter", 1, -26, 0.4, top=2)
def _(i):   # the photo mode: a wooden camera's two soft clicks
    return mix((env(noise(0.02, 900, 6000), 0, 0, 0.005), 0.8), (thump(420, 240, 0.02, 0.006, 0.2), 0.7), (env(noise(0.02, 600, 4200), 0, 0, 0.007), 0.7, 0.085), (thump(330, 200, 0.02, 0.008, 0.2), 0.6, 0.085))

# ------------------------------------------------------------------------------------------------- trees that come down (scripts/world/felling.gd)
@S("treeCrack", 4, -24, 1.7, top=2, lv=[0.3, 0.1, 5, 0.12, 0.08])
def _(i):   # the wood gives: one sharp crack, splinters, a groan as it leans
    x = mix((thump(ru(260, 340), 90, 0.05, 0.012, 0.3), 1.1), (env(noise(0.05, 500, 6500), 0, 0, 0.012), 1.0), (crunch(300, 3800, 0.25), 0.8, 0.02))
    for k in range(int(ru(7, 12))):
        x = mix((x, 1.0), (env(noise(0.03, ru(500, 1400), ru(3000, 7000)), 0, 0, ru(0.004, 0.012)), ru(0.15, 0.5), ru(0.04, 0.75)))
    return verb(mix((x, 1.0), (env(noise(1.1, 90, 520), 0.25, 0.25, 0.3), 0.28, 0.1)), "field", 0.22)

@S("treeFall", 4, -19, 2.2, bass=0.5, top=2, lv=[0.35, 0.1, 5, 0.12, 0.08])
def _(i):   # a heavy trunk lands: the ground answers, the crown rushes in after it
    x = mix((thump(ru(100, 125), 42, 0.20, 0.03, 0.9), 1.5), (thump(ru(140, 170), 60, 0.10, 0.02, 0.5), 0.6, 0.11), (crunch(160, 2400, 0.3), 0.7))
    x = mix((x, 1.0), (env(noise(1.3, 900, 7000), 0.03, 0.10, 0.28), 0.34), (env(noise(0.9, 300, 1600), 0.02, 0.05, 0.2), 0.3))
    return verb(x, "field", 0.28)
