"""Every redesigned sound outside the captain's weapons. S(key, takes, loudness, recipe): loudness = loudest 100 ms in K-weighted dB as a TV
plays it (nothing under 120 Hz), standing next to it. build.py renders them."""
from parts import *
import os
import parts

SOUNDS = {}
def S(key, takes, ld, dur=None, drive=1.2, tail=0.12, q=4, bass=0.5, top=0.0, **o):
    """decorator: o = manifest fields (lim, pk, duck, center, nofall, lv)"""
    def deco(fn):
        SOUNDS[key] = dict(fn=fn, takes=takes, ld=ld, dur=dur, drive=drive, tail=tail, q=q, bass=bass, top=top, o=o)
        return fn
    return deco
BS = "battle-at-sea/"; BF = "breakfall/bfh1_"; MW = "metalwood/"; RP = "rpg80/"; CR = "creat/"; C2 = "80-cc0-creture-sfx-2/"; BG = "bangs/"
SC = "sci-fi-sounds/"; EL = "electricity-game-sound-pack/"; V2 = "sfx100v2/sfx100v2_"; K5 = "50-rpg-sound-effects/"

FA = "x_Prepared_SFX_Library/Prepared SFX Library/"     # The Free Firearm Library: real guns recorded in the open, two to seven shots a file
_on = {}
def gun(file, k=0, pitch=1.0, dur=0.6, lo=70):
    """the k-th shot of a firearm recording, from just before its crack"""
    x = dsp.load(os.path.join(dsp.SRC, FA + file + ".wav"))
    if file not in _on:
        e = np.abs(x).max(1); e = e[:len(e) // 441 * 441].reshape(-1, 441).max(1); hot = np.flatnonzero(e > e.max() * 0.35)
        _on[file] = [int(h) * 441 for i, h in enumerate(hot) if i == 0 or h - hot[i - 1] > 25]
    a = _on[file][k % len(_on[file])]; y = x[max(0, a - 220):a + n(dur * pitch)].copy(); m = min(len(y), n(dur * pitch * 0.4))
    y[-m:] *= (np.linspace(1, 0, m) ** 2)[:, None]
    y = hp(speed(y, pitch), lo); return y / np.abs(y).max()
PPSH = ("PPSh/P_30P", "PPSh/P_34P", "PPSh/P_32P", "PPSh/P_18P", "PPSh/P_16P", "PPSh/P_22P")

# ===================================================================================================== towers: guns and bows
@S("shot", 6, -23, 0.55, bass=0.2, top=4)
def _(i):   # the clockwork repeater: a dry crack, the lock slapping back, a short slap off the field
    x = mix((crunch(300, 2600, 0.03), 0.6), (crack(1.1, 0.016), 1.0), (thump(210, 90, 0.045, 0.015, 0.25), 0.9), (hp(rec(BG + pick("shot_01", "shot_02", "shot_03"), ru(1.25, 1.45)), 300), 0.55), (clack(1.3), 0.16, 0.045))
    x = mix((x / np.abs(x).max(), 0.2), (gun(PPSH[i], i, ru(0.96, 1.08), 0.4), 1.0, 0.0))
    return verb(x, "field", 0.1)

@S("scatter", 4, -21.5, 1.1, bass=0.35, top=3)
def _(i):   # the hand cannon full of iron: wide crack, pellets hissing out
    x = mix((crunch(260, 2600, 0.055), 0.8), (crack(0.8, 0.035), 1.0), (thump(170, 62, 0.09), 1.1), (hp(rec(BG + pick("bang_06", "bang_09", "bang_02"), ru(1.0, 1.15)), 120), 0.7),
        (scatter(lambda k: env(noise(0.05, 2500, 12000), 0, 0, 0.006), 9, 0.09, 1.0), 0.35, 0.012), (gas(300, 7000, 0.004, 0.12, 0.7), 0.35), (clack(0.9), 0.14, 0.12))
    x = mix((x / np.abs(x).max(), 0.22), (gun(("Nova/O_17P", "Mossberg/N_26P", "Nova/O_17P", "Mossberg/N_26P")[i], i, (0.95, 1.0, 0.88, 0.93)[i], 0.9), 1.0))
    return verb(x, "field", 0.16)

@S("sniper", 4, -18, 2.2, bass=0.35, top=4)
def _(i):   # one long rifle: whip crack, iron ring, the shot rolling down the valley
    x = mix((crunch(280, 3000, 0.07), 0.8), (crack(1.5, 0.022), 1.15), (thump(190, 58, 0.1, 0.02), 1.0), (rec(BG + pick("bang_02", "bang_04", "bang_08"), 1.12), 0.6), (gas(250, 9000, 0.003, 0.18, 1.0, 9000, 400), 0.4), (clang(610, 0.12), 0.06, 0.02))
    x = mix((x / np.abs(x).max(), 0.2), (gun(("Mosin Nagant/M_26P", "Mosin Nagant/M_21P", "Arisaka/E_18P", "1917/B_16P")[i], i, 0.95, 1.8), 1.0))
    x = verb(x, "vast", 0.26)
    e = lp(x, 1500, 1)
    return mix((x, 1), (e, 0.22, 0.31), (lp(e, 700, 1), 0.16, 0.66))

@S("volley", 3, -21, 1.8, bass=0.3, top=6)
def _(i):   # a rank of ashigaru firing together, never quite together
    x = scatter(lambda k: mix((crunch(300, 2600, 0.03), 0.6), (crack(ru(0.7, 1.3), 0.02), 1), (thump(ru(170, 230), 75, 0.05), 0.8), (hp(rec(BG + pick("shot_01", "shot_02", "shot_03", "bang_09"), ru(1.1, 1.4)), 250), 0.5)), 8, 0.2, 1.0)
    x = mix((x / np.abs(x).max(), 0.5), (scatter(lambda k: gun(pick("Model 1894/L_17P", "Model 1894/L_23P", "Marlin 336/I_17P", "1917/B_16P", "SKS/U_19P", "Mosin Nagant/M_26P"), k, ru(0.85, 1.05), 0.9), 7, 0.2, 0.5), 1.0))
    return verb(mix((x, 1), (gas(250, 5000, 0.02, 0.25, 1.1), 0.3)), "field", 0.24)

@S("bow", 5, -26, 0.6)
def _(i):   # string, limbs, feathers
    s = env(pluck(ru(88, 104), 0.3, 0.7, 0.985), 0, 0, 0.05)
    x = mix((s, 1.0), (env(modal([ru(300, 340), 610, 930], [0.03, 0.02, 0.012]), 0, 0, 0.03), 0.5), (hp(rec(V2 + pick("wood_hit_01", "wood_hit_02", "wood_hit_03"), 1.3, dur=0.2), 250), 0.35),
        (air(900, ru(3000, 3800), 0.03, 0.07, 0.35, 0.8), 0.7, 0.012), (env(noise(0.05, 2000, 9000), 0, 0, 0.006), 0.3))
    return verb(x, "field", 0.07)

@S("ballista", 4, -23, 1.1)
def _(i):   # a great crossbow: rope and timber let go, the winch pawl settles
    s = env(pluck(ru(52, 60), 0.6, 0.6, 0.99), 0, 0.01, 0.11)
    x = mix((s, 1.0), (thump(140, 60, 0.08), 0.8), (rec(MW + pick("wood_slam_01", "wood_slam_02", "wood_slam_03"), 1.05, dur=0.5), 0.8), (air(500, 2300, 0.04, 0.12, 0.6, 0.9), 0.55, 0.02), (ratchet(4, 0.18, 0.8), 0.13, 0.32))
    return verb(x, "field", 0.12)

@S("cannon", 5, -19, 2.0, bass=0.5, top=4, lv=[0.31, 0.08, 3, 0.15, 0.05])
def _(i):   # bronze field gun
    x = mix((crunch(200, 2000, 0.1), 0.8), (crack(0.6, 0.04), 0.8), (thump(150, 46, 0.2, 0.035, 0.9), 1.3), (rec(BG + "cannon_0%d" % (i % 5 + 1), ru(0.82, 0.95)), 0.8), (rec(BS + "cannon_fire_1", 1.2, dur=1.4), 0.55), (gas(120, 5000, 0.01, 0.3, 1.4, 4500, 250), 0.45), (clang(300, 0.16), 0.05, 0.01))
    x = mix((x / np.abs(x).max(), 0.8), (gun(("Mossberg/N_30P", "Nova/O_21P", "Mossberg/N_26P", "Model 12/K_17P", "Model 12/K_22P")[i], i, 0.5, 1.2, 40), 0.55))
    return verb(small_speaker(x, 130, 0.7), "field", 0.24)

@S("cannonBig", 4, -14.5, 2.8, bass=0.55, top=3, lv=[0.45, 0.1, 2, 0.25, 0.03])
def _(i):   # the great guns: you feel the air move, then the valley answers
    x = mix((crunch(160, 1700, 0.17), 0.85), (crack(0.5, 0.05), 0.8), (thump(120, 34, 0.38, 0.05, 1.5), 1.5), (rec("chunky-explosion/Chunky_Explosion", ru(0.9, 1.05), dur=2.0), 0.75), (rec(BS + "cannon_fire_1", 0.88, dur=2.0), 0.7), (rec(BG + pick("bang_03", "bang_09"), 0.75), 0.6), (gas(80, 4200, 0.015, 0.5, 2.2, 3800, 180), 0.5))
    x = verb(small_speaker(x, 120, 0.9), "vast", 0.34)
    return mix((x, 1), (lp(x, 700, 1), 0.2, 0.48))

@S("mortar", 4, -21, 1.3, bass=0.4, top=3)
def _(i):   # a deep tube cough, then the shell going up
    tone = env(sweep(230, 105, 0.5, 0.05), 0, 0.01, 0.07)
    x = mix((tube(mix((noise(0.05, 80, 3000), 0.7), (thump(180, 70, 0.1), 1.2)), ru(108, 122), 0.72, 0.7), 1.0), (tone, 0.6), (rec(BG + "cannon_03", 0.9), 0.35), (gas(200, 3500, 0.01, 0.16, 0.8), 0.35), (air(700, 1500, 0.12, 0.25, 0.9, 2.0), 0.22, 0.08))
    return verb(small_speaker(x, 130, 0.5), "field", 0.16)

@S("salvo", 4, -20.5, 1.7, bass=0.3, top=0)
def _(i):   # fire arrows leaving the rack one after another
    one = lambda k: mix((env(noise(0.05, 600, 9000), 0, 0, 0.012), 0.7), (air(ru(700, 1000), ru(2600, 3600), 0.05, 0.22, 0.9, 0.9), 1.0), (flame(0.6, 0.02, 0.14, 1.3), 0.5), (thump(200, 90, 0.05), 0.5))
    return verb(mix(*[(one(k), ru(0.7, 1.0), 0.085 * k + ru(0, 0.02)) for k in range(5)]), "field", 0.16)

@S("rocketLaunch", 5, -17, 2.4, bass=0.4, top=3, lv=[0.42, 0.05, 2, 0.1, 0.06])
def _(i):   # ignition, a tearing roar, gone over the hill
    r = noise(2.2, 70, 9000); m = len(r)
    r = r * np.interp(np.arange(m), np.linspace(0, m, 260), dsp.rng.uniform(0.35, 1, 260))[:, None]
    r = lpsweep(env(r, 0.05, 0.25, 0.42), 7000, 350, 0.55)
    x = mix((crunch(250, 2200, 0.08), 0.5), (thump(170, 50, 0.16), 1.1), (crack(0.7, 0.04), 0.7), (r / np.abs(r).max(), 1.1), (rec(SC + pick("thrusterFire_002", "thrusterFire_004", "thrusterFire_000"), 1.1, dur=1.4), 0.4), (air(500, 2200, 0.1, 0.5, 1.8, 1.2), 0.5, 0.05))
    return verb(small_speaker(x, 130, 0.5), "field", 0.2)

@S("trebLaunch", 3, -20, 2.0, bass=0.45, top=3)
def _(i):   # timber groans, the counterweight drops, the arm sings round
    x = mix((rec(K5 + pick("creak1", "creak2", "creak3"), 0.7, dur=0.5), 0.5), (rec(MW + pick("wood_slam_02", "wood_slam_04", "wood_falling_03"), 0.7), 1.0, 0.16), (thump(120, 45, 0.2), 1.1, 0.16), (air(180, 1100, 0.22, 0.3, 1.4, 1.0), 1.0, 0.1), (rec(RP + "chain_02", 0.8), 0.3, 0.2))
    return verb(small_speaker(x, 130, 0.6), "field", 0.2)

@S("siegeShot", 3, -23, 1.4, bass=0.45, top=3)
def _(i):
    x = mix((rec(MW + pick("wood_slam_01", "wood_slam_03", "wood_hit_08"), 0.85), 0.9), (thump(150, 55, 0.13), 1.0), (air(300, 1500, 0.06, 0.22, 0.9, 1.0), 0.8, 0.03), (rec(RP + "chain_03", 0.9, dur=0.5), 0.2, 0.05))
    return verb(x, "field", 0.2)

@S("siegeHit", 4, -18.5, 1.8, bass=0.5, top=3)
def _(i):   # a boulder into stone work
    x = mix((crunch(220, 1800, 0.07), 0.6), (thump(130, 42, 0.18, 0.03, 0.9), 1.2), (rec(BS + pick("cannon_hit_wall_1", "cannon_hit_wall_no_splash"), ru(0.9, 1.1), dur=1.4), 0.8), (rec(BF + pick("rock_breaking_01", "rock_breaking_02", "rock_breaking_03"), 0.7), 0.8), (rubble(12, 0.9), 0.4, 0.08))
    return verb(small_speaker(x, 130, 0.6), "field", 0.2)

@S("railShot", 4, -17.5, 1.8, bass=0.45, top=3, lv=[0.44, 0.08, 4, 0.2, 0.05])
def _(i):   # a bolt of light: the air splits, a glass scream falls away
    z = env(sweep(2600, 190, 1.0, 0.09, "saw"), 0, 0.01, 0.16)
    x = mix((crunch(300, 3000, 0.06), 0.5), (crack(1.4, 0.03), 1.0), (z, 0.55), (thump(180, 50, 0.16), 1.1), (arc(0.6, 160, 0.14), 0.5, 0.01), (shimmer(1760, 5, 0.12, 0.2, False), 0.16, 0.04), (gas(500, 9000, 0.004, 0.25, 1.0, 9000, 900), 0.3))
    return verb(x, "vast", 0.24)

# ======================================================================================================= towers: magic
@S("cast", 5, -25.5, 1.0, lim=["cast", 4, 8, 0.12])
def _(i):   # a spirit orb let go: breath in, a glass drop, a soft push
    f = pick(523.25, 587.33, 659.25, 783.99)
    x = mix((air(400, 1900, 0.05, 0.12, 0.6, 1.4), 0.9), (modal([f, f * 2, f * 2.98], [0.2, 0.1, 0.05], [1, 0.4, 0.2], 0.8, 0.5), 0.45, 0.03), (thump(230, 100, 0.06), 0.8, 0.035), (env(sweep(f * 0.5, f, 0.3, 0.04), 0.02, 0, 0.09), 0.35, 0.02), (hp(rec("magic-spell-sfx/magical_5", 1.4, dur=0.5), 500), 0.14, 0.03))
    return verb(x, "hall", 0.14)

@S("fireball", 5, -23.5, 1.2, lim=["fb", 4, 4, 0.12])
def _(i):   # the air catches
    x = mix((crunch(250, 1600, 0.05), 0.3), (flame(1.1, 0.035, 0.2, 1.2), 1.0), (thump(160, 62, 0.11), 0.9), (hp(rec(RP + "spell_fire_0%d" % (i % 7 + 1), ru(0.9, 1.1), dur=0.9), 120), 0.55), (air(250, 1300, 0.05, 0.2, 0.8, 0.9), 0.7))
    return verb(small_speaker(x, 130, 0.4), "field", 0.12)

@S("voidcast", 5, -24, 1.3, lim=["vcast", 4, 8, 0.12])
def _(i):   # sound pulled inward, then dropped
    r = rev(env(noise(0.22, 150, 5000), 0, 0, 0.06))
    x = mix((r, 0.55), (thump(190, 48, 0.2, 0.05, 0.8), 1.2, 0.2), (env(growl_am(sweep(310, 88, 0.7, 0.12, "saw"), 31, 0.6), 0.005, 0.02, 0.16), 0.42, 0.2), (modal([196, 277, 415, 622], [0.25, 0.2, 0.12, 0.08], None, 0.9, 0.7), 0.25, 0.2))
    return verb(small_speaker(x, 130, 0.6), "hall", 0.2)

@S("bloodcast", 5, -25, 1.0, lim=["bcast", 4, 8, 0.12])
def _(i):   # wet, hot, quick
    x = mix((hp(rec("water/slime_%02d" % (i * 3 + 1), ru(0.85, 1.0), dur=0.5), 150), 0.8), (thump(170, 70, 0.08), 0.9), (air(500, 2000, 0.03, 0.12, 0.5, 1.1), 0.7), (flame(0.5, 0.02, 0.09, 1.0), 0.3))
    return verb(x, "field", 0.1)

@S("ray", 3, -24, 1.4, lim=["ray", 3, 3, 0.25])
def _(i):   # a held beam of light, tuned to the open fifth
    f = 440.0; t = np.arange(n(1.0)) / SR
    y = sum(np.sin(2 * np.pi * f * r * t * (1 + 0.002 * k)) / (k + 1) for k, r in enumerate((1, 1.5, 2, 3, 4.02)))
    y = st(y * (0.75 + 0.25 * np.sin(2 * np.pi * 23 * t)))
    x = mix((env(y / np.abs(y).max(), 0.02, 0.16, 0.2), 0.7), (arc(0.7, 220, 0.18), 0.25), (crack(1.2, 0.02), 0.45), (air(1200, 4200, 0.04, 0.25, 0.9, 1.6), 0.45))
    return verb(x, "hall", 0.2)

@S("beam", 4, -29, 0.95, lim=["beam", 2, 2, 0.45])
def _(i):   # half a second of a steady beam; the next one overlaps it
    t = np.arange(n(0.9)) / SR; f = 146.8
    y = sum(np.sin(2 * np.pi * f * r * t + ru(0, 6)) * g for r, g in ((1, 1), (2, 0.8), (3, 0.6), (4.01, 0.4), (6, 0.25), (8.02, 0.15)))
    y = st(y) * (0.7 + 0.3 * np.sin(2 * np.pi * 31 * t))[:, None]
    x = mix((y / np.abs(y).max(), 0.8), (spark(0.9, 70, 2.0), 0.18), (noise(0.9, 1500, 7000), 0.12))
    return x * np.clip(np.minimum(t / 0.12, (0.9 - t) / 0.4), 0, 1)[:, None]

@S("shard", 5, -25.5, 0.7, bass=0.2, top=3, lim=["shard", 4, 8, 0.1])
def _(i):   # a sliver of ice snapped off and thrown
    x = mix((hp(rec(BF + pick("glass_breaking_01", "glass_breaking_05", "glass_hit_01", "glass_hit_02"), ru(1.1, 1.4), dur=0.35), 700), 0.6), (modal([ru(1500, 1900), 3100, 4700], [0.08, 0.05, 0.03]), 0.5), (air(1500, 4500, 0.02, 0.08, 0.4, 1.0), 0.6), (thump(260, 120, 0.04), 0.5))
    return verb(x, "field", 0.1)

@S("zap", 6, -22.5, 1.0, bass=0.3, top=6, lv=[0.17, 0.06, 4, 0.12, 0.09])
def _(i):   # a tesla coil letting go
    x = mix((crunch(400, 3500, 0.03), 0.4), (arc(0.55, ru(95, 135), 0.1), 1.0), (thump(210, 70, 0.07), 0.9), (crack(1.5, 0.012), 0.8), (spark(0.7, 40, 0.22), 0.3, 0.05))
    return verb(x, "field", 0.14)

@S("thunder|plain", 4, -18, 2.4, bass=0.5, top=5)
def _(i):
    return _thunder(1.15, 1.3, 0.22)

@S("thunder", 4, -17.5, 2.6, bass=0.5, top=5, lv=[0.3, 0.1, 3, 0.25, 0.06])
def _(i):
    return _thunder(1.05, 1.5, 0.26)
def _thunder(p, L, d):   # the split, the tear, the roll
    x = mix((crunch(200, 2600, 0.14), 0.7, 0.005), (crack(1.6, 0.03), 1.0), (arc(0.35, 90, 0.07), 0.8, 0.004), (scatter(lambda k: crack(ru(0.5, 1.2), 0.02), 9, 0.22, 1.2), 0.7, 0.01), (thump(130, 38, 0.3, 0.05, 1.4), 1.2, 0.02), (rec(V2 + "thunder_01", p * ru(0.95, 1.15), dur=L, fo=0.8), 0.9, 0.03), (gas(70, 2500, 0.02, d, L, 2600, 160), 0.7, 0.03))
    return verb(small_speaker(x, 130, 0.7), "field", 0.22)

@S("moonLance", 3, -15.5, 2.8)
def _(i):   # moonlight falling like a spear
    f = 293.66
    x = mix((crunch(250, 2500, 0.12), 0.5, 0.34), (rev(env(noise(0.35, 600, 9000), 0, 0, 0.1)), 0.35), (thump(150, 40, 0.34, 0.05, 1.4), 1.3, 0.34), (crack(1.3, 0.04), 0.8, 0.34), (modal([f * r for r in (1, 1.5, 2, 3, 4, 5.98)], [0.7, 0.6, 0.45, 0.3, 0.2, 0.12], None, 2.4, 0.7), 0.6, 0.34), (shimmer(1174.7, 8, 0.3, 0.35, False), 0.28, 0.36), (env(sweep(1800, 220, 0.9, 0.12), 0, 0.02, 0.2), 0.35, 0.33), (gas(150, 6000, 0.01, 0.4, 1.8), 0.4, 0.34))
    return verb(small_speaker(x, 120, 0.7), "vast", 0.34)

@S("wisp", 4, -30, 1.1)
def _(i):   # a fox-fire drifting off with a sigh
    f = pick(659.3, 784.0, 880.0, 987.8)
    x = mix((air(500, 1500, 0.18, 0.2, 0.9, 2.5), 0.9), (swell(modal([f, f * 1.5, f * 2.01], [0.5, 0.4, 0.2], [1, 0.4, 0.3], 0.9, 0.7), 0.12, 0.22), 0.5), (hp(rec("rpgpack/shade%d" % pick(3, 5, 9), 1.5, dur=0.7), 400), 0.2))
    return verb(x, "hall", 0.35)

@S("collapse|plain", 4, -20, 1.7, bass=0.6, top=2)
def _(i): return _collapse(1.0)
@S("collapse|big", 3, -14.5, 2.5, bass=0.6, top=2)
def _(i): return _collapse(1.6)
def _collapse(k):   # a black hole shuts: everything in, then one heavy door
    r = rev(env(mix((noise(0.4 * k, 120, 6000), 1), (rubble(8, 0.3 * k), 0.5)), 0, 0, 0.13 * k)); a = len(r) / SR
    x = mix((r, 0.5), (thump(150, 34, 0.24 * k, 0.05, 1.4), 1.4, a), (rec(BG + "bang_03", 0.7 / k ** 0.5), 0.8, a), (crunch(150, 1100, 0.09 * k), 0.6, a), (env(growl_am(sweep(240, 60, 1.0, 0.15, "saw"), 24, 0.5), 0, 0.02, 0.2 * k), 0.4, a), (gas(100, 3500, 0.01, 0.25 * k, 1.5), 0.4, a))
    return verb(small_speaker(x, 120, 0.9), "vast", 0.28)

@S("doom", 3, -20.5, 1.7)
def _(i):   # a curse landing: a muffled temple drum and a low breath
    x = mix((taiko(56, 0.3, 0.3), 1.0), (choir(98, 1.4, (420, 800, 2300), 4, 0.05, 0.35), 0.45), (thump(140, 40, 0.25), 0.7))
    return verb(small_speaker(x, 120, 0.7), "hall", 0.3)

@S("bloom", 4, -23, 1.5)
def _(i):   # a blood altar opens: a wet burst with petals of light on it
    x = mix((crunch(250, 1500, 0.05), 0.35), (thump(160, 50, 0.14), 1.1), (hp(rec("water/slime_%02d" % (2 + i * 4), 0.75, dur=0.7), 120), 0.7), (hp(rec("water/splash_%02d" % (7 + i), 0.8, dur=0.7), 300), 0.35), (shimmer(784, 5, 0.14, 0.22, True), 0.2, 0.05), (gas(200, 4500, 0.006, 0.16, 0.8), 0.4))
    return verb(small_speaker(x, 130, 0.6), "field", 0.18)

@S("gust", 3, -24, 1.9)
def _(i):   # a wall of wind
    x = mix((air(220, ru(1100, 1500), 0.32, 0.35, 1.8, 0.8), 1.0), (air(500, 3200, 0.38, 0.22, 1.6, 1.5), 0.45, 0.02), (noise(1.8, 60, 400) * np.hanning(n(1.8))[:, None], 0.5), (hp(rec(K5 + "cloth%d" % (i + 1), 0.8), 300), 0.25, 0.25))
    return verb(x, "field", 0.16)

@S("sweep", 3, -24, 1.0)
def _(i):   # a long iron arm swinging round
    x = mix((air(350, 2300, 0.13, 0.12, 0.8, 0.9), 1.0), (air(1500, 5200, 0.14, 0.06, 0.6, 2.0), 0.4), (hp(rec(RP + pick("blade_01", "blade_02", "blade_03"), 0.8), 500), 0.25, 0.08))
    return verb(x, "field", 0.12)

@S("hook", 4, -23.5, 1.1)
def _(i):   # the chain saw's hook: links racing, then the bite
    x = mix((hp(rec(RP + pick("chain_01", "chain_02", "chain_03"), ru(0.95, 1.15), dur=0.5), 250), 0.7), (clang(ru(480, 560), 0.12), 0.45, 0.16), (thump(190, 85, 0.06), 0.8, 0.16), (hp(rec(MW + pick("metal_hit_01", "metal_hit_03", "metal_hit_05"), 1.0), 200), 0.6, 0.16))
    return verb(x, "field", 0.12)

@S("trap", 3, -26, 0.7)
def _(i):   # set: spring wound, jaw latched
    x = mix((ratchet(5, 0.16, 1.1), 0.5), (rec(MW + pick("metal_spring_01", "metal_spring_02"), 1.2, dur=0.4), 0.35, 0.1), (rec(MW + pick("metal_close_01", "lock_open_01", "tools_05"), 1.0), 0.9, 0.2), (thump(240, 110, 0.04), 0.6, 0.2))
    return verb(x, "close", 0.2)

@S("drum", 3, -20.5, 1.6)
def _(i):   # the war drum tower
    return verb(small_speaker(mix((taiko(72, 0.3, 0.7), 1.0), (taiko(70, 0.2, 0.5), 0.45, 0.2 + ru(-0.008, 0.008)), (rec("horde-war-drums-loop/horde_war_drums_by_william_hector", 1.0, dur=0.35), 0.3)), 130, 0.8), "field", 0.24)

@S("pillar", 3, -19.5, 1.7, bass=0.5, top=3)
def _(i):   # a stone pillar driven up out of the ground
    x = mix((crunch(220, 1500, 0.06), 0.5, 0.1), (rec("stone-door/stone_door", 1.5, dur=0.5), 0.6), (thump(130, 42, 0.2), 1.3, 0.1), (rec(BF + "rock_breaking_0%d" % (i + 1), 0.75), 0.9, 0.1), (rubble(10, 0.8), 0.4, 0.15), (rec("moving-boulder/boulder_drop_0", 1.1), 0.8, 0.1))
    return verb(small_speaker(x, 130, 0.7), "field", 0.18)

@S("linkVolley", 3, -15, 2.2, bass=0.55, top=4)
def _(i):   # every linked tower at once
    x = mix((crunch(220, 2300, 0.12), 0.8), (taiko(58, 0.35, 0.6), 1.0), (scatter(lambda k: mix((crack(0.9, 0.03), 1), (thump(160, 60, 0.1), 1)), 6, 0.12, 1.0), 0.7), (rec(BG + "bang_09", 0.8), 0.6), (modal([220, 330, 440, 660], [0.5, 0.4, 0.3, 0.2], None, 1.6, 0.6), 0.25, 0.02), (gas(150, 6000, 0.01, 0.3, 1.5), 0.4))
    return verb(small_speaker(x, 120, 0.8), "vast", 0.26)

# the vow's element laid under a high tier shot
def _under(fn, k=0.6): return verb(mix((thump(130, 48, 0.1, 0.03, 0.5), 1.0), (fn, k)), "field", 0.15)
PW = dict(lim=["pwl", 3, 6, 0.15], dur=0.95, ld=-29)
S("pwLayer|plain", 3, **PW)(lambda i: _under(gas(200, 3000, 0.004, 0.07, 0.4), 0.4))
S("pwLayer|embers", 3, **PW)(lambda i: _under(mix((flame(0.8, 0.02, 0.14), 1), (spark(0.8, 30, 0.3, 1200), 0.4))))
S("pwLayer|lightning", 3, **PW)(lambda i: _under(arc(0.5, 140, 0.09), 0.5))
S("pwLayer|wind", 3, **PW)(lambda i: _under(air(500, 2400, 0.06, 0.16, 0.7, 1.0), 0.8))
S("pwLayer|ghost", 3, **PW)(lambda i: _under(mix((shimmer(659, 4, 0.12, 0.2), 0.5), (hp(rec("rpgpack/shade%d" % (3 + i), 1.4, dur=0.6), 400), 0.5)), 0.5))
S("pwLayer|blood", 3, **PW)(lambda i: _under(hp(rec("water/slime_%02d" % (4 + i), 0.8, dur=0.5), 200), 0.6))
S("pwLayer|gold", 3, **PW)(lambda i: _under(mix((modal([1046.5, 1568, 2093, 3136], [0.3, 0.2, 0.14, 0.08], None, 0.8, 0.6), 0.5), (hp(rec(RP + "item_coins_0%d" % (i + 1), 1.2, dur=0.4), 1500), 0.3)), 0.6))
S("pwLayer|smoke", 3, **PW)(lambda i: _under(gas(300, 5000, 0.02, 0.16, 0.8, 5000, 700), 0.7))

@S("godA", 3, -12.5, 2.6)
def _(i): return verb(small_speaker(mix((taiko(48, 0.5, 0.6), 1.2), (_collapse(1.3), 0.5), (crack(0.8, 0.06), 0.7), (choir(110, 1.6, voices=5, up=0.05, d=0.5), 0.35), (gas(80, 5000, 0.01, 0.4, 2.0), 0.4)), 120, 0.9), "vast", 0.3)
@S("godB", 3, -17, 2.6)
def _(i): return verb(mix((horn([(146.8, 0, 0.7), (220, 0, 0.7)], 1.4, 0.9), 0.7), (taiko(60, 0.35, 0.5), 0.8), (shimmer(587.3, 8, 0.4, 0.4), 0.22, 0.05)), "vast", 0.2)
@S("godC", 3, -20, 2.2)
def _(i): return verb(mix((air(400, 2600, 0.2, 0.3, 1.5, 1.0), 0.8), (modal([440, 660, 880, 1320, 1760], [0.7, 0.5, 0.4, 0.25, 0.15], None, 1.9, 0.7), 0.6, 0.15), (arc(0.6, 180, 0.15), 0.3, 0.15)), "vast", 0.3)

# ============================================================================================================ blasts
@S("boom", 6, -19.5, 1.9, bass=0.5, top=3, lv=[0.22, 0.07, 4, 0.12, 0.07])
def _(i):   # a shell bursting among them: earth and iron
    x = mix((crunch(200, 1900, 0.1), 0.85), (crack(0.6, 0.03), 0.6), (thump(155, 44, 0.2, 0.035, 0.9), 1.3), (rec(SC + "explosionCrunch_00%d" % (i % 4), ru(1.0, 1.25)), 0.75), (rec(BG + pick("bang_03", "bang_09", "bang_05"), ru(0.8, 1.0)), 0.55), (gas(120, 4500, 0.006, 0.22, 1.2, 4200, 260), 0.5), (rubble(8, 0.7, 1.0), 0.16, 0.12))
    return verb(small_speaker(x, 130, 0.7), "field", 0.2)

@S("boomBig", 5, -14, 3.2, bass=0.55, top=3, lv=[0.5, 0.1, 3, 0.18, 0.04])
def _(i):   # the ground jumps; dirt and metal keep falling for two seconds
    x = mix((crunch(150, 1500, 0.2), 0.9), (crack(0.5, 0.05), 0.6), (thump(125, 31, 0.45, 0.05, 1.8), 1.5), (rec("chunky-explosion/Chunky_Explosion", ru(0.8, 0.95), dur=2.4), 0.8), (rec(SC + "explosionCrunch_00%d" % (i % 5), 0.75), 0.7), (rec(BS + "cannon_hit_1", ru(0.9, 1.05), dur=2.4), 0.5), (gas(70, 4200, 0.01, 0.5, 2.4, 3800, 170), 0.6), (rubble(18, 1.7, 0.9), 0.2, 0.25), (iron(7, 1.5), 0.1, 0.3))
    return verb(small_speaker(x, 120, 0.9), "vast", 0.3)

# ===================================================================================================== hits you land
@S("hitTick", 4, -28, 0.15)
def _(i): return mix((env(noise(0.03, 1800, 9000), 0, 0, 0.004), 0.8), (thump(420, 240, 0.018, 0.01, 0.1), 0.9))
@S("weakHit", 4, -24, 0.8)
def _(i): return verb(mix((modal([1318.5, 2637, 3951, 5920], [0.05, 0.035, 0.02, 0.012]), 0.7), (crunch(700, 4000, 0.014), 0.5), (env(noise(0.04, 2500, 12000), 0, 0, 0.004), 0.7), (thump(330, 130, 0.045), 0.9)), "close", 0.15)


