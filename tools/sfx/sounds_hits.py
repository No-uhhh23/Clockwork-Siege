"""What a tower's shot does when it lands: on a foe (iron, wood, brass) and in the field. Dry and short, no ringing: dozens a second in a surge.
Arrows and lead use the captain's hitArrow / hitBullet (build_weapons.py). Who plays which: scripts/fx/hit_fx.gd."""
from sounds import *
from sounds import S, BF, MW, RP, EL, C2
from parts import *
import dsp

def _plate(p=1.0, d=0.05):   # a struck clockwork plate, stopped dead by what hangs on it
    return mix((env(hp(rec(BF + pick("metal_hit_01", "metal_hit_03", "metal_hit_05"), p * ru(0.9, 1.1), dur=0.3), 250), 0, 0.01, d), 1.0), (env(noise(0.03, 1500, 9000), 0, 0, 0.004), 0.5))
def _earth(p=1.0, d=0.07):   # turf and soil thrown up
    return mix((env(lpsweep(noise(0.4, 180, 3200), 3000 * p, 350, d), 0.001, 0.012, d), 0.9), (scatter(lambda k: env(noise(0.03, 500, 3600), 0, 0, ru(0.003, 0.009)), 9, 0.2, 0.8), 0.45, 0.03))

@S("hitBolt", 5, -20.5, 0.7, bass=0.3, top=3, lv=[0.2, 0.05, 4, 0.08, 0.07])
def _(i):   # a ballista bolt or a great spear goes in: timber cracks, the plate behind it gives
    x = mix((crack(0.9, 0.012), 0.6), (thump(230, 85, 0.07), 1.1), (hp(rec(MW + pick("wood_slam_01", "wood_slam_03", "wood_hit_03"), ru(0.95, 1.15), dur=0.4), 150), 0.8), (_plate(0.8, 0.09), 0.8), (hp(rec(BF + pick("wood_breaking_01", "wood_breaking_03"), ru(1.2, 1.5), dur=0.3), 400), 0.3, 0.02))
    return verb(x, "field", 0.1)

@S("hitSpirit", 6, -22, 0.7, bass=0.3, top=3, lv=[0.2, 0.05, 4, 0.08, 0.08])
def _(i):   # a spirit orb bursts on it: a soft clap of air, the light runs off over the iron
    f = ru(520, 680)
    x = mix((thump(260, 95, 0.075), 1.1), (air(2600, 700, 0.004, 0.09, 0.4, 1.0), 0.8), (env(modal([f, f * 1.47, f * 2.09, f * 3.3], [0.06, 0.045, 0.03, 0.02], [1, 0.7, 0.5, 0.3], 0.3), 0, 0, 0.06), 0.45), (crack(0.7, 0.008), 0.45), (_plate(1.1, 0.035), 0.35))
    return verb(x, "field", 0.12)

@S("hitVoid", 6, -21.5, 0.9, bass=0.45, top=2, lv=[0.2, 0.05, 4, 0.08, 0.07])
def _(i):   # the air is pulled in, then a dull blow from inside
    s = air(400, 2200, 0.07, 0.012, 0.16, 1.0)
    x = mix((s, 0.55), (thump(200, 62, 0.13, 0.03, 0.7), 1.3, 0.06), (crunch(180, 1300, 0.035, 5), 0.6, 0.06), (tube(env(noise(0.2, 150, 1800), 0, 0.01, 0.05), ru(120, 150), 0.6, 0.6), 0.5, 0.065), (_plate(0.65, 0.05), 0.4, 0.06))
    return verb(x, "field", 0.14)

@S("hitBlood", 5, -22, 0.6, bass=0.3, top=2, lv=[0.2, 0.05, 4, 0.08, 0.08])
def _(i):   # wet and heavy
    x = mix((hp(rec(C2 + "slime_0%d" % (i + 1), ru(1.1, 1.4), dur=0.35), 160), 0.9), (thump(220, 85, 0.06), 1.1), (env(lpsweep(noise(0.25, 250, 4500), 3800, 500, 0.05), 0, 0.005, 0.04), 0.6), (_plate(0.9, 0.03), 0.3))
    return verb(x, "field", 0.08)

@S("hitIce", 6, -22.5, 0.6, bass=0.2, top=3, lv=[0.18, 0.05, 4, 0.07, 0.09])
def _(i):   # a shard breaks on the plate
    x = mix((hp(rec(BF + "glass_breaking_0%d" % (i % 6 + 1), ru(1.15, 1.5), dur=0.3), 600), 0.75), (crack(1.1, 0.008), 0.6), (thump(280, 120, 0.045), 0.9), (_plate(1.25, 0.03), 0.5))
    return verb(x, "field", 0.08)

@S("hitZap", 6, -22, 0.6, bass=0.25, top=4, lv=[0.18, 0.05, 4, 0.08, 0.09])
def _(i):   # the arc bites into iron
    x = mix((arc(0.28, ru(110, 160), 0.045), 0.9), (crack(1.3, 0.008), 0.8), (thump(250, 90, 0.05), 0.9), (spark(0.4, 60, 0.1), 0.35, 0.03), (_plate(1.0, 0.03), 0.35))
    return verb(x, "field", 0.08)

@S("hitBurn", 5, -22, 0.7, bass=0.3, top=2, lv=[0.18, 0.05, 3, 0.1, 0.07])
def _(i):   # a ray of light or a flame sears the plate: it cracks with the heat and spits
    x = mix((crunch(260, 2200, 0.035, 5), 0.7), (thump(230, 80, 0.07), 1.0), (scatter(lambda k: crack(ru(0.6, 1.2), 0.004), 7, 0.28, 1.0), 0.45, 0.02), (hp(rec(RP + "spell_fire_0%d" % (i + 1), ru(1.2, 1.5), dur=0.4), 250), 0.35), (_plate(0.85, 0.05), 0.45))
    return verb(x, "field", 0.1)

@S("hitEarth", 6, -23.5, 0.5, bass=0.35, top=1, lv=[0.18, 0.05, 3, 0.09, 0.1])
def _(i):   # an arrow or a bullet in the turf
    x = mix((thump(ru(200, 240), 80, 0.05), 1.1), (_earth(1.0, 0.05), 0.8), (env(hp(rec(BF + pick("hit_05", "hit_09", "hit_11"), ru(0.95, 1.2), dur=0.25), 120), 0, 0, 0.05), 0.6))
    return verb(x, "field", 0.07)

@S("hitEarthBig", 5, -20.5, 1.0, bass=0.45, top=1, lv=[0.24, 0.06, 3, 0.12, 0.07])
def _(i):   # a spear, a long rifle's round, a ray: the ground jumps and clods come down
    x = mix((thump(170, 55, 0.12, 0.03), 1.3), (crunch(160, 1300, 0.05, 5), 0.6), (_earth(0.9, 0.11), 0.9), (rubble(7, 0.45, 1.1), 0.2, 0.1), (env(rec(BF + pick("rock_hit_01", "hit_09"), ru(0.75, 0.9), dur=0.4), 0, 0, 0.09), 0.5))
    return verb(x, "field", 0.12)

# ---- and two that LEAVE a tower without a word before (Dec 23, 2026): Tower.sky_call, update_orbit
@S("skyCall", 4, -21, 1.1, bass=0.45, top=3, lv=[0.24, 0.07, 3, 0.2, 0.05])
def _(i):   # the hammer calls: a hard spark off its head, the charge tears up into the clouds, the iron under it jumps
    up = env(sweep(90, 260, 0.34, 0.16), 0.02, 0.05, 0.09)
    x = mix((crack(1.3, 0.012), 0.8), (arc(0.5, ru(80, 105), 0.12), 0.8), (up, 0.45, 0.01), (thump(150, 52, 0.16, 0.03), 1.1), (spark(0.5, 70, 0.16), 0.35, 0.05), (_plate(0.7, 0.07), 0.45))
    return verb(x, "field", 0.16)

@S("wispGo", 5, -25.5, 0.6, bass=0.2, top=3, lv=[0.14, 0.05, 4, 0.1, 0.09])
def _(i):   # a fox-fire darts off its ring: a small lick of flame
    x = mix((flame(0.45, 0.01, 0.075), 0.9), (env(hp(rec(RP + "spell_fire_0%d" % (i % 5 + 1), ru(1.4, 1.7), dur=0.3), 350), 0, 0.02, 0.06), 0.45), (thump(260, 130, 0.05), 0.6), (spark(0.2, 25, 0.06, 1200), 0.2, 0.01))
    return verb(x, "field", 0.08)
