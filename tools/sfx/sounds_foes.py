"""Foes, bosses, war calls. A foe is a clockwork beast: an animal's voice inside an iron body, gears under it."""
from sounds import *
import dsp, os
MS = "monster-snarls/"; T = "big-scary-troll-sounds/"; RG = "rpgpack/"; DOG = "x_dog_0/dog/"; BB = "x_beast_or_animal/Beast or Animal/"; M1 = "monster-sound-pack-volume-1/"
WD = "x_independent_nu_ljudbank-wood_crack_hit_destruction/wood_impact/"

def spring(p=1.0, dur=0.5):
    """a mainspring let go: a wobbling twang"""
    t = np.arange(n(dur)) / SR; f = 210 * p * (1 + 0.5 * np.exp(-t / 0.05)) * (1 + 0.09 * np.sin(2 * np.pi * (34 - 30 * t) * t) * np.exp(-t / 0.2))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return env(st(np.sin(ph) + 0.5 * np.sin(ph * 2.76) + 0.35 * np.sin(ph * 5.4) + 0.2 * np.sin(ph * 8.9)), 0, 0, 0.1) * 0.5

def beast(names, p, body, metal=0.4, low=0.5, dur=2.0, at=0.0, flut=0.0, hiss=0.0):
    """names = recordings layered; p = pitch; body = the iron tube's note; low = how much an octave-down double weighs"""
    L = []
    for k, nm in enumerate(names):
        r = rec(nm, p * ru(0.94, 1.06), at=at, dur=dur, fo=0.15)
        L.append((r, 1.0 / (k + 1), 0.012 * k))
        if low: L.append((rec(nm, p * 0.52 * ru(0.96, 1.04), at=at, dur=dur * 0.6, fo=0.2), low / (k + 1), 0))
    x = mix(*L)
    if flut: x = growl_am(x, flut, 0.45)
    x = tube(sat(x, 1.8), body, 0.7, metal)
    g = ratchet(int(6 + len(x) / SR * 7), min(1.0, len(x) / SR * 0.7), 0.7)
    y = [(x, 1.0), (g, 0.05, 0.05)]
    if hiss: y.append((env(noise(0.6, 2500, 11000), 0.05, 0.05, 0.14), hiss))
    return mix(*y)

V = dict(dur=2.0, tail=0.3, bass=0.4)
def voice(key, takes, ld, fn, wet=0.18, **o): S(key, takes, ld, **{**V, **o})(lambda i: verb(fn(i), "field", wet))
voice("v_ram", 3, -27, lambda i: beast([M1 + pick("Monster-6", "Monster-2")] + [CR + "misc_08"], 0.8, 165, 0.45, 0.6, 1.0, flut=17))
voice("v_hound", 4, -22.5, lambda i: beast([DOG + pick("dog-snarl", "dog-growl", "dog-grumble"), CR + pick("barking_01", "barking_02")], ru(0.72, 0.85), 140, 0.4, 0.5, 1.2))
voice("v_horse", 3, -26, lambda i: beast([CR + "hurt_0%d" % (i % 3 + 1), "small-dino-raspy-calls/small_dino_raspy_calls"], ru(0.72, 0.8), 230, 0.45, 0.4, 1.0, flut=13, hiss=0.12))
voice("v_roar", 4, -20.5, lambda i: beast([CR + "roar_0%d" % (i % 3 + 1), C2 + "roar_0%d" % (4 + i % 3)], ru(0.72, 0.85), 92, 0.35, 0.8, 1.8))
voice("v_caw", 3, -27, lambda i: beast(["crow-caw/crow_caw", "peacock-scream/peacockscream"][:1 + i % 2], ru(0.68, 0.82), 330, 0.45, 0.4, 0.8), 0.3)
voice("v_hiss", 4, -26, lambda i: beast([CR + "monster_01", C2 + pick("monster_14", "alien_09", "monster_19")], ru(0.75, 0.95), 420, 0.3, 0.3, 1.2, hiss=0.4))
voice("v_chatter", 3, -28, lambda i: beast([os.path.abspath("%sv_chatter.%d.ogg" % (OLD, i % 2)), C2 + pick("alien_07", "misc_14", "bug_11"), CR + pick("cute_04", "cute_05", "alien_03")], ru(0.7, 0.85), 300, 0.45, 0.3, 0.8, flut=21))
voice("v_squeak", 4, -30, lambda i: beast([pick("mouse-imitation/mouse-2", CR + "cute_01", CR + "cute_09")], ru(0.85, 1.1), 620, 0.4, 0.0, 0.6))
voice("v_grunt", 4, -26, lambda i: beast([CR + "grunt_0%d" % (i % 5 + 1), CR + "troll_0%d" % (i % 3 + 1)], ru(0.68, 0.82), 118, 0.45, 0.6, 1.0))
voice("v_bellow", 3, -18.5, lambda i: beast([T + "troll-roars_0", CR + "monster_07"], ru(0.6, 0.72), 74, 0.35, 0.8, 2.0, at=[0.0, 3.4, 6.8][i]), 0.3, dur=2.8)
voice("v_moan", 3, -24, lambda i: beast([RG + "shade%d" % pick(8, 9, 12), C2 + "monster_20"], ru(0.6, 0.75), 196, 0.5, 0.5, 1.6), 0.45, dur=2.6)
voice("v_creak", 3, -28, lambda i: mix((old("v_creak", i % 2, 0.9), 0.8), (tube(rec(K5 + "creak%d" % (i + 1), 0.62), 210, 0.7, 0.5), 1.0), (ratchet(9, 0.6, 0.6), 0.2), (rec(CR + "bug_0%d" % (i + 1), 0.6), 0.3)))
voice("v_deep", 3, -20, lambda i: beast([T + "troll-idle-noises_0", CR + "monster_0%d" % (3 + i)], ru(0.5, 0.6), 62, 0.35, 0.9, 2.2, at=2 + 5.0 * i), 0.3, dur=3.0)

# ------------------------------------------------------------------------------------------------ footsteps (they repeat for minutes: dull, short)
@S("stepS", 4, -34, 0.35)
def _(i): return mix((hp(rec(K5 + "footstep0%d" % i, 0.9), 120), 0.8), (thump(190, 95, 0.03), 0.7), (rec(MW + "tools_0%d" % (1 + i), 0.9, dur=0.12), 0.12, 0.02))
@S("stepM", 4, -33, 0.45)
def _(i): return mix((rec(K5 + "footstep0%d" % (4 + i), 0.75), 0.7), (thump(160, 72, 0.05), 1.0), (rec(MW + "misc_0%d" % (1 + i), 0.7, dur=0.2), 0.14, 0.03))
@S("stepL", 5, -28, 0.8, bass=0.3, lv=[0.15, 0.06, 3, 0.2, 0.07])
def _(i): return verb(small_speaker(mix((thump(135, 52, 0.09), 1.2), (rec(BF + "hit_%02d" % (6 + i), 0.75, dur=0.4), 0.7), (hp(rec(MW + pick("metal_hit_02", "metal_slam_01", "metal_close_01"), 0.75, dur=0.3), 200), 0.16, 0.03), (rubble(3, 0.2, 1.1), 0.12, 0.05)), 130, 0.6), "field", 0.1)
@S("stepX", 5, -22, 1.4, bass=0.4, lv=[0.3, 0.08, 3, 0.25, 0.06])
def _(i): return verb(small_speaker(mix((thump(110, 36, 0.18), 1.3), (rec(C2 + "stomp_01", ru(0.7, 0.9)), 0.8), (crunch(160, 900, 0.05), 0.35), (rec("moving-boulder/boulder_drop_0", ru(0.8, 1.0)), 0.6), (clang(ru(150, 190), 0.16), 0.08, 0.03), (rubble(7, 0.5, 0.9), 0.16, 0.08)), 130, 0.7), "field", 0.18)
@S("skitter", 4, -28, 0.7, bass=0.2)
def _(i):   # eight iron needles
    return verb(scatter(lambda k: mix((modal([ru(1700, 2600), ru(3300, 4200)], [0.008, 0.005]), 0.6), (env(noise(0.02, 1200, 8000), 0, 0, 0.003), 0.7), (thump(400, 200, 0.01, 0.01, 0.05), 0.5)), 11, 0.42, 1.0), "field", 0.08)

# --------------------------------------------------------------------------------------------- deaths: iron tears, the spring lets go, cogs rain down
CRY = [C2 + "die_04", C2 + "monster_17", CR + "hurt_04", CR + "scream_01", CR + "hurt_05", C2 + "misc_14", CR + "misc_05", RP + "creature_hurt_01"]
def death(i, k):
    """k 0..3 = S M L X"""
    p = [1.35, 1.08, 0.82, 0.62][k]
    L = [(crunch([500, 330, 220, 160][k], [4200, 3200, 2400, 1900][k], [0.022, 0.04, 0.075, 0.12][k]), 0.6),
        (thump([260, 200, 160, 130][k], [110, 75, 50, 38][k], [0.04, 0.07, 0.13, 0.24][k]), [0.8, 1.0, 1.2, 1.4][k]),
        (hp(rec(BF + pick("metal_hit_03", "breaking_02", "breaking_03", "rock_breaking_01", "metal_falling_02"), p), 180), 0.55),
        (iron([3, 5, 9, 15][k], [0.3, 0.45, 0.9, 1.5][k], p), [0.35, 0.35, 0.3, 0.28][k], 0.05), (spring(p, 0.5), [0.18, 0.2, 0.18, 0.12][k], ru(0.02, 0.07)),
        (tube(rec(CRY[(i * 3 + k) % 8], p * ru(0.85, 1.0), dur=[0.35, 0.5, 0.9, 1.3][k], fo=0.12), 220 * p, 0.6, 0.35), [0.35, 0.4, 0.45, 0.5][k])]
    if k == 0: L.append((old('killS', i % 3, ru(0.95, 1.2)), 0.6))
    if k >= 1: L.append((rec("mechanical-explosion/mechanical_explosion", [1, 1.5, 1.1, 0.85][k], dur=1.3), [0, 0.35, 0.6, 0.7][k]))
    if k >= 2: L += [(rec(SC + "explosionCrunch_00%d" % (i % 4), [0, 0, 1.2, 0.8][k]), 0.6), (gas(120, 4000, 0.01, 0.2 * k, 1.4), 0.4), (rec("sfx100v2/sfx100v2_air_01", 0.9, dur=0.9), 0.12, 0.15)]
    if k == 3: L += [(mix((thump(120, 36, 0.2), 1.2), (rec("moving-boulder/boulder_drop_0", 0.75), 0.8)), 0.6, 0.55), (rubble(9, 0.9), 0.2, 0.6)]
    return verb(small_speaker(mix(*L), 130, 0.6), "field" if k < 3 else "vast", [0.08, 0.12, 0.2, 0.26][k])
S("killS", 7, -28.5, 0.7, bass=0.3, lv=[0.075, 0.05, 5, 0.1, 0.09])(lambda i: death(i, 0))
S("killM", 6, -25.5, 1.1, bass=0.4, lv=[0.14, 0.07, 4, 0.1, 0.08])(lambda i: death(i, 1))
S("killL", 5, -20, 2.0, bass=0.5, lv=[0.31, 0.09, 3, 0.14, 0.06])(lambda i: death(i, 2))
S("killX", 4, -16, 3.2, bass=0.55, lv=[0.33, 0.12, 2, 0.25, 0.05])(lambda i: death(i, 3))

@S("shellClank", 5, -22, 1.2, bass=0.3)
def _(i):   # a shot that only rings a shell
    x = mix((clang(ru(300, 420), 0.09), 0.6), (hp(rec(MW + "metal_hit_0%d" % (i + 1), 0.8), 150), 0.7), (thump(210, 95, 0.05), 0.7), (air(2500, 6000, 0.02, 0.1, 0.4, 3.0), 0.2, 0.02))
    return verb(x, "field", 0.14)
@S("plateBreak", 5, -20.5, 1.5, lv=[0.1, 0.06, 3, 0.15, 0.08])
def _(i):   # armour torn off
    x = mix((crunch(300, 3200, 0.06), 0.8), (clang(ru(230, 290), 0.25), 0.5), (rec(BF + "metal_hit_03", 0.75), 0.8), (rec(BS + "cannon_hit_cannon_1", 1.15, dur=1.0), 0.5), (thump(170, 60, 0.1), 0.9), (iron(8, 0.8, 0.9), 0.35, 0.1))
    return verb(small_speaker(x, 130, 0.5), "field", 0.18)
@S("hatch", 3, -24, 1.4)
def _(i):   # the shell opens and small things pour out
    x = mix((rec("stone-door/stone_door", 1.4, dur=0.4), 0.5), (rec("x_metal_interactions/metal_interactions/metal_interaction%d" % (i % 2 + 1), 0.8), 0.7, 0.2), (rec("water/slime_%02d" % (9 + i), 0.8), 0.6, 0.3), (scatter(lambda k: rec(C2 + "bug_%02d" % pick(5, 8, 11, 12), ru(0.9, 1.4)), 7, 0.7), 0.35, 0.35))
    return verb(x, "field", 0.2)
@S("unitDie", 4, -28, 1.0)
def _(i):   # one of yours falls: armour on earth, no cry
    x = mix((thump(170, 80, 0.06), 0.8), (rec(K5 + "dropLeather", 0.9), 0.8), (rec(RG + "chainmail%d" % (i % 2 + 1), 0.95, dur=0.5), 0.45, 0.03), (hp(rec("fantasy-weapons-and-apparel-sfx-library/sword-knife-clash-%d" % (13 + i), 0.8, dur=0.5), 600), 0.2, 0.18))
    return verb(x, "field", 0.16)

# ------------------------------------------------------------------------------------------------------------------- bosses
def roar(i, p=0.5, L=2.6):
    x = mix((rec(T + "troll-roars_0", p * 1.15, at=[0.0, 3.4, 6.8, 1.5][i % 4], dur=L * 0.55, fo=0.3), 1.0), (rec(BB + "Growl%s" % pick("", " 1", " 2"), p * 1.2, dur=L * 0.6, fo=0.3), 0.7), (rec(CR + "roar_0%d" % (i % 3 + 1), p, fo=0.2), 0.7, 0.05), (rec("t-rex-calls/t-rex_calls", p * 1.4, at=1.0 + 6 * i, dur=L * 0.7, fo=0.4), 0.6))
    x = growl_am(sat(x, 2.6), 23, 0.3)
    m = len(x); t = np.arange(m) / SR
    return mix((tube(x * np.clip(t / 0.06, 0, 1)[:, None], 55, 0.75, 0.3), 1.0), (env(noise(L, 90, 1400), 0.15, 0.4, 0.5), 0.25), (env(sweep(95, 48, L, 0.6, "saw"), 0.08, 0.5, 0.5), 0.35))
@S("bossRoar", 4, -13.5, 3.6, tail=0.6, bass=0.45, top=2)
def _(i): return verb(small_speaker(roar(i), 130, 0.8), "vast", 0.34)
@S("bossDie", 3, -11.5, 6.0, tail=1.2, bass=0.5, top=2)
def _(i):   # it cries out, the works seize, everything it was comes down
    x = mix((roar(i, 0.44, 3.0), 0.9), (scatter(lambda k: mix((crunch(180, 1800, 0.09), 0.8), (thump(140, 42, 0.16), 1.2)), 6, 1.6, 1.0), 0.6, 0.5), (rec(BS + "ship_destroyed_short", 0.95, dur=5.0, fo=1.5), 0.7, 0.9),
        (thump(110, 28, 0.6, 0.06, 2.4), 1.5, 2.0), (rec("chunky-explosion/Chunky_Explosion", 0.7, dur=3), 0.9, 2.0), (iron(26, 2.6, 0.75), 0.25, 1.9), (rubble(24, 2.6, 0.7), 0.25, 2.0), (clang(110, 1.4, "bell"), 0.2, 2.0))
    return verb(small_speaker(x, 120, 0.9), "vast", 0.34)
@S("bossHorn", 3, -14.5, 4.8, tail=0.8)
def _(i): return verb(mix((horn([(73.4, 0, 2.2), (110, 0.05, 2.1), (146.8, 0.9, 1.4)], 3, 1.0, 0.3), 1.0), (taiko(46, 0.5, 0.5), 0.7), (rec("their-coming-generic-horn-sound/theircoming3_0", 0.9, dur=3.5, fo=0.8), 0.45), (roar(i, 0.42, 2), 0.25, 0.6)), "vast", 0.15)
@S("bossBell", 2, -15, 3.4, tail=0.6)
def _(i): return verb(mix((clang(116, 0.42, "bell"), 0.8), (taiko(52, 0.4, 0.6), 0.9), (crunch(250, 2200, 0.06), 0.4), (rec(BF + "metal_hit_03", 0.6), 0.5)), "vast", 0.25)
@S("bossAim", 2, -21, 2.6)
def _(i):   # a big gun finding you: the wheel turns, the note climbs, it locks
    t = np.arange(n(1.9)) / SR; ph = 2 * np.pi * np.cumsum(110 * 2 ** (t / 1.9 * 1.5)) / SR
    y = st(sum(np.sin(ph * k) / k for k in range(1, 7))) * (0.3 + 0.7 * (t / 1.9) ** 1.5)[:, None] * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * np.cumsum(6 + 16 * (t / 1.9) ** 2) / SR)))[:, None]
    return verb(mix((lp(y / np.abs(y).max(), 2600, 1), 0.5), (ratchet(26, 1.8, 0.7, -0.35), 0.35), (rec(MW + "metal_slam_01", 0.8), 0.7, 1.88), (thump(200, 80, 0.07), 0.7, 1.88)), "field", 0.2)
@S("rewind", 2, -20.5, 2.5)
def _(i):   # time runs backwards: a clock unwinding, bells sucked in
    a = rev(verb(mix((shimmer(523, 10, 0.8, 0.4, False), 0.5), (clang(220, 0.9, "bell"), 0.6)), "hall", 0.4))[-n(2.0):]
    return mix((a / np.abs(a).max(), 0.9), (rev(ratchet(30, 1.8, 1.2, 0.6)), 0.4), (rec("x_qubodup-PowerDrain/qubodup-PowerDrain/flac/qubodup-PowerDrain", 1.6), 0.3), (thump(170, 60, 0.12), 0.9, 2.0), (crack(1, 0.02), 0.4, 2.0))
for s_, p_ in ((1, 1.0), (2, 0.8), (3, 0.64)):
    def _w(i, p=p_):   # the shadow giant lifts its fist: the wind of it, joints groaning
        return verb(mix((air(140 * p, 900 * p, 0.55, 0.3, 1.7, 0.8), 1.0), (rec(T + "troll-idle-noises_0", 0.6 * p + 0.1, at=4 + 6 * i, dur=1.0, fo=0.4), 0.55), (rec(K5 + "creak%d" % (i + 1), 0.4 * p), 0.4, 0.1), (rec("dragon-flap-0/dragonflap", p, dur=1.0), 0.4)), "vast", 0.24)
    S("kageWind|s%d" % s_, 3, -20 + s_, 2.0, tail=0.4, bass=0.45)(_w)
    def _s(i, p=p_):   # and brings it down
        return verb(small_speaker(mix((thump(115 * p + 10, 28 + 4 * p, 0.42, 0.05, 1.7), 1.5), (crunch(150 * p, 1500, 0.15), 0.9), (rec("chunky-explosion/Chunky_Explosion", 0.75 + 0.2 * p, dur=1.6), 0.7), (rec(BF + "rock_breaking_0%d" % (i + 1), 0.6 * p + 0.1), 0.8), (rec(BS + "cannon_hit_wall_1", 0.8, dur=1.8), 0.5), (rubble(18, 1.4, 0.7), 0.3, 0.1)), 120, 0.9), "vast", 0.28)
    S("kageSlam|s%d" % s_, 3, -13.5 + s_ * 0.8, 3.0, tail=0.5, bass=0.55, top=3)(_s)

# ---------------------------------------------------------------------------------------------------------- the horde's calls
def tramp(L=2.5, rate=9, k=0.5):
    """an army running: hundreds of feet on earth, felt more than heard"""
    x = scatter(lambda i: mix((thump(ru(95, 150), 55, 0.05), 1.0), (lp(rec(K5 + "footstep0%d" % pick(0, 3, 4, 8, 9), ru(0.6, 0.8)), 900), 0.6)), int(L * rate), L, 1.0)
    return x / np.abs(x).max() * k
CALL = dict(tail=1.0, bass=0.4)
def call(key, ld, dur, notes, L, extra=None, run=0.0, drums=((0, 0.8),), br=1.0, takes=2):
    def fn(i):
        x = [(horn(notes, L, br, 0.25), 0.55), (old(key, i), 1.0)] + [(taiko(56, 0.36, 0.7), g * 0.9, at) for at, g in drums] + ([(tramp(L), run, 0.3)] if run else [])
        if extra: x.append(extra(i))
        return verb(mix(*x), "vast", 0.12)
    S(key, takes, ld, dur, **CALL)(fn)
D2, A2, D3, F3, G3, A3, C4, D4 = 73.42, 110.0, 146.83, 174.61, 196.0, 220.0, 261.63, 293.66
call("hornWave", -17.5, 4.2, [(D3, 0, 0.7), (A3, 0.75, 1.9), (D3, 0.75, 1.9)], 3)
call("hornWave2", -17, 5.2, [(D3, 0, 0.6), (A3, 0.65, 0.9), (D3, 1.8, 0.4), (A3, 2.2, 0.4), (D4, 2.6, 1.4), (A3, 2.6, 1.4)], 4, drums=((0, 0.8), (1.8, 0.6), (2.6, 0.9)))
call("hornGreat", -15.5, 6.4, [(D2, 0, 4.2), (A2, 0.1, 4.1), (D3, 0.9, 3.3), (A3, 1.8, 2.4), (D4, 2.7, 1.6)], 5, run=0.35, drums=((0, 0.9), (0.9, 0.7), (1.8, 0.8), (2.7, 1.0)))
@S("hornConch", 3, -18, 4.6, **CALL)
def _(i):   # a mountain monk's conch: hollow, rising a fifth, breath in it
    t = np.arange(n(3.4)) / SR; f = 233 * (1 + 0.5 * (1 / (1 + np.exp(-(t - 1.1 - 0.1 * i) * 16)))) * (1 - 0.1 * np.exp(-t / 0.08)) * (1 + 0.006 * np.sin(2 * np.pi * 5.2 * t))
    ph = 2 * np.pi * np.cumsum(f) / SR; e = np.clip(t / 0.18, 0, 1) * np.clip((3.3 - t) / 0.5, 0, 1)
    y = st((np.sin(ph) + 0.55 * np.sin(2 * ph) + 0.4 * np.sin(3 * ph) + 0.16 * np.sin(4 * ph) + 0.12 * np.sin(5 * ph)) * e)
    return verb(mix((y / np.abs(y).max(), 1.0), (old("hornConch", i % 2), 0.8)), "vast", 0.4)
call("hornHorde", -14.5, 6.0, [(D3, 0, 0.35), (D3, 0.45, 0.35), (A3, 0.9, 3.0), (D3, 0.9, 3.0), (F3, 1.9, 2.0)], 4.6, run=0.9, drums=tuple((0.22 * k, 0.45 + 0.04 * k) for k in range(14)), br=1.1)
call("hornBoss", -14, 6.2, [(D2, 0, 3.8), (77.8, 0.02, 3.8), (D3, 1.4, 2.4), (155.6, 1.9, 1.9)], 5, extra=lambda i: (roar(i, 0.4, 2.4), 0.4, 2.2), drums=((0, 1.0), (1.4, 1.0), (2.8, 1.0)))
call("hornWar", -15, 5.2, [(D3, 0, 0.5), (G3, 0.55, 0.5), (A3, 1.1, 2.4), (D3, 1.1, 2.4), (D4, 1.9, 1.6)], 4, run=0.35, drums=((0, 0.8), (0.55, 0.7), (1.1, 1.0), (1.65, 0.5), (1.9, 1.0)), br=1.1)
call("heartCall", -16, 4.6, [(D3, 0.5, 2.6), (207.7, 0.9, 2.2)], 3.6, extra=lambda i: (choir(73.4, 3.2, (420, 800, 2300), 6, 0.6, 1.0), 0.7, 0.2), drums=((0, 1.0), (0.28, 0.7), (1.2, 1.0), (1.48, 0.7)))
call("dreadCall", -15, 5.6, [(D3, 0, 3.4), (155.6, 1.0, 2.4)], 4.4, br=0.55, extra=lambda i: (mix((choir(146.8, 4.2, (500, 950, 2500), 7, 0.8, 1.6), 1.0), (choir(207.7, 3.4, (500, 950, 2500), 5, 0.8, 1.2), 0.7, 0.9)), 1.6, 0.1), drums=((0, 0.8), (1.4, 0.8)))
call("standCall", -18, 3.8, [(A3, 0, 0.5), (D4, 0.5, 1.8), (A3, 0.5, 1.8)], 2.8, drums=((0, 0.8), (0.5, 1.0)), br=1.15)
@S("scout", 3, -27, 1.8)
def _(i):   # a lookout's whistle and wooden clappers
    t = np.arange(n(0.5)) / SR; w = env(st(np.sin(2 * np.pi * np.cumsum(1500 + 500 * np.clip(t / 0.12, 0, 1) + 60 * np.sin(2 * np.pi * 27 * t)) / SR)), 0.03, 0.18, 0.06)
    c = lambda: mix((modal([ru(880, 940), 1850, 2900], [0.03, 0.02, 0.01]), 1), (env(noise(0.02, 800, 6000), 0, 0, 0.003), 0.6))
    return verb(mix((w, 0.4), (c(), 0.9, 0.42), (c(), 0.9, 0.56), (c(), 1.0, 0.7)), "vast", 0.3)
# the horde itself: a loop that follows how many foes are near (Sfx.horde): feet, iron, breath, far growls

# ------------------------------------------------------------------------------- each titan's own roar (TitanFilm: heard before it is seen, then to your face)
# No wind, no hiss, no ringing bells: throats, dry iron, drums. Every one has its own body (the note of its iron tube), its own rhythm and its own way to end.
ROAR = dict(tail=0.6, bass=0.45, top=2, pk=1, duck=[2.2, 0.4], center=True, nofall=False)
def throat(names, p, body, L, am=0, k=0.4, drive=2.6, metal=0.35, atk=0.06, low=0.5):
    """names = [(recording, pitch factor, start in it, level)]; an octave-down double weighs `low`"""
    Y = []
    for nm, q, at, g in names:
        Y.append((rec(nm, p * q, at=at, dur=L, fo=0.3), g))
        if low: Y.append((rec(nm, p * q * 0.5, at=at, dur=L * 0.8, fo=0.4), g * low, 0.02))
    x = sat(mix(*Y), drive)
    if am: x = growl_am(x, am, k)
    t = np.arange(len(x)) / SR
    return tube(x * np.clip(t / atk, 0, 1)[:, None], body, 0.75, metal)
def bend(x, a, b):
    """the whole voice slides from pitch a to pitch b"""
    m = len(x); r = np.linspace(a, b, m); pos = np.cumsum(r); pos = pos[pos < m - 1]; i = pos.astype(int); f = (pos - i)[:, None]
    return x[i] * (1 - f) + x[i + 1] * f
def floor_(L, f0=95, f1=48, g=0.35): return (env(sweep(f0, f1, L, 0.6, "saw"), 0.08, L * 0.25, 0.5), g)
def titan(key, L):
    def deco(fn): S("roar_" + key, 2, -13.5, L, **ROAR)(lambda i: verb(small_speaker(fn(i), 130, 0.8), "vast", 0.32)); return fn
    return deco
@titan("kagebo", 4.4)
def _(i):   # the starved giant: an empty chest drawing itself up into one long falling moan, old joints under it
    x = throat([(T + "troll-roars_0", 0.8, [0.0, 3.4][i], 1.0), (RG + "shade8", 0.7, 0, 0.8), (CR + "monster_03", 0.6, 0, 0.6)], 0.62, 49, 3.6, 9, 0.35, atk=0.5)
    return mix((bend(x, 1.25, 0.72), 1.0), floor_(3.0, 80, 40), (rec(K5 + "creak1", 0.34), 0.5, 0.1), (rec(K5 + "creak3", 0.3), 0.45, 1.5), (ratchet(7, 2.2, 0.5, -0.3), 0.14, 0.4))
@titan("gasha", 3.8)
def _(i):   # the bones: teeth chatter faster and faster, then the jaw drops open on a dry shriek
    teeth = mix(*[(clack(ru(0.62, 0.8)), 0.5 + 0.03 * k, 1.05 * (1 - (1 - k / 17) ** 1.7)) for k in range(17)])
    x = lp(throat([(CR + "scream_01", 0.62, 0, 1.0), (C2 + "monster_17", 0.6, 0, 0.8), (CR + "roar_02", 0.55, 0, 0.8)], 0.9, 155, 2.5, 31, 0.5), 1300, 3)
    return mix((lp(teeth, 2600), 0.95), (bend(x, 1.1, 0.8), 1.0, 1.0), (floor_(2.0)[0], 0.3, 1.0), (lp(rec(BF + "rock_breaking_01", 0.7), 1500), 0.35, 1.0))
@titan("daidara", 4.0)
def _(i):   # the mask on its long neck: a woman's wail that climbs too far and breaks in the throat
    a = bend(throat([("peacock-scream/peacockscream", 0.55, 0, 1.0), (C2 + "human_0%d" % (4 + i), 0.6, 0, 0.5), (CR + "hurt_05", 0.5, 0, 0.5)], 0.9, 262, 2.4, 0, 0, 2.2, 0.45, 0.25, 0.7), 0.6, 1.35)
    b = throat([(CR + "roar_03", 0.7, 0, 1.0), (C2 + "roar_05", 0.6, 0, 0.8)], 0.8, 98, 1.9, 27, 0.55)
    return mix((a, 0.9), (b, 1.0, 1.35), (floor_(1.8)[0], 0.3, 1.35), (ratchet(20, 1.3, 1.0, 0.4), 0.22, 0.1))
@titan("kikkosha", 3.2)
def _(i):   # the shell beast: two short bellows like a battering ram, its plates slamming shut between them
    def h(p, L): return throat([("t-rex-calls/t-rex_calls", 0.9, 1.0 + 6 * i, 1.0), (T + "troll-roars_0", 0.7, 3.4, 0.9)], p, 66, L, 19, 0.35)
    return mix((h(0.8, 0.8), 0.9), (h(0.66, 1.8), 1.1, 0.95), (rec(MW + "metal_slam_01", 0.5), 0.9, 0.82), (rec(BF + "metal_hit_03", 0.45), 0.5, 0.84), (thump(120, 44, 0.16), 1.1, 0.82), (floor_(1.8)[0], 0.35, 0.95))
@titan("nio", 3.8)
def _(i):   # the serpent: a rattle winding up in its throat, then the strike
    r = mix(*[(clack(ru(1.0, 1.25)), 0.22 + 0.022 * k, 1.2 * (k / 30) ** 0.72) for k in range(30)])
    x = throat([(C2 + "monster_14", 0.5, 0, 1.0), (CR + "monster_01", 0.55, 0, 0.9), (CR + "roar_01", 0.5, 0, 0.8)], 0.85, 116, 2.4, 44, 0.6)
    x = lp(x, 1500, 3); r = lp(r, 3500)
    return mix((r, 0.9), (bend(x, 0.75, 1.1), 1.1, 1.15), (floor_(2.0, 120, 50)[0], 0.35, 1.15))
@titan("raijin", 4.2)
def _(i):   # the drummer: he laughs, each laugh a blow on the great drum, and the last one splits the sky
    def ha(p, L): return throat([(T + "troll-roars_0", 0.9, [0.0, 6.8][i], 1.0), (CR + "troll_02", 0.8, 0, 0.8)], p, 82, L, 0, 0, 3.0)
    Y = [(ha(1.02 - 0.05 * k, 0.3), 0.75, 0.36 * k) for k in range(4)] + [(taiko(58, 0.3, 0.7), 1.0, 0.36 * k) for k in range(4)]
    return mix(*Y, (ha(0.74, 2.2), 1.15, 1.55), (taiko(44, 0.6, 0.6), 1.3, 1.55), (crack(0.9, 0.05), 0.8, 1.55), (arc(0.9, 100, 0.4), 0.3, 1.6), (rec("chunky-explosion/Chunky_Explosion", 0.5, dur=2.2, fo=0.8), 0.5, 1.6))
@titan("kagutsu", 4.0)
def _(i):   # the furnace: the door is thrown back, the fire takes a breath, and it roars with the whole kiln
    x = throat([(T + "troll-roars_0", 0.75, [1.5, 3.4][i], 1.0), (BB + "Growl", 0.8, 0, 0.9), (CR + "monster_07", 0.6, 0, 0.7)], 0.66, 58, 2.9, 15, 0.3, 3.2)
    return mix((rec(MW + "metal_slam_01", 0.42), 1.0), (thump(110, 40, 0.2), 1.2), (x, 1.1, 0.5), (lp(flame(2.8, 0.3, 1.2, 0.5), 2200), 0.75, 0.45), (floor_(2.6, 70, 42)[0], 0.45, 0.5), (rec(CR + "roar_03", 0.45), 0.4, 0.9))
@titan("mannendokei", 3.8)
def _(i):   # the belfry golem: three low grunts, each with the log driven home, no bell: its own tongue held fast
    def g(p, L): return throat([(CR + "troll_0%d" % (i + 1), 0.7, 0, 1.0), (T + "troll-idle-noises_0", 0.7, 2 + 5 * i, 0.8)], p, 70, L, 12, 0.3)
    hit = mix((thump(140, 50, 0.14), 1.2), (clang(118, 0.1), 0.4), (rec(WD + "crack0%d" % (i + 1), 0.45), 0.7))
    return mix((g(0.8, 0.6), 0.9), (hit, 0.9, 0.55), (g(0.72, 0.6), 1.0, 0.8), (hit, 1.0, 1.35), (g(0.6, 1.9), 1.2, 1.6), (floor_(1.8)[0], 0.35, 1.6))
@titan("karasu", 3.4)
def _(i):   # the crow king: three caws big as gates, the last torn long, wings beating under them
    def c(p, L): return throat([("crow-caw/crow_caw", 0.62, 0, 1.0), (CR + "roar_0%d" % (i + 1), 0.8, 0, 0.7), ("peacock-scream/peacockscream", 0.5, 0, 0.3)], p, 175, L, 38, 0.5, 3.0)
    return mix((c(0.85, 0.5), 0.9), (c(0.8, 0.5), 0.95, 0.62), (bend(c(0.66, 1.9), 1.15, 0.8), 1.15, 1.25), *[(rec("dragon-flap-0/dragonflap", 0.55, dur=0.8), 0.6, 0.35 + 0.7 * k) for k in range(4)], (floor_(1.6)[0], 0.3, 1.25))
@titan("ushioni", 3.8)
def _(i):   # the bull-demon: an ox's bellow from a wet throat, pushed up at the end like a charge
    x = bend(throat([("some-animal-noise/some_animal_noise", 0.6, 0, 0.5), (T + "troll-roars_0", 0.85, 6.8, 1.0), (CR + "monster_07", 0.7, 0, 1.0)], 0.74, 61, 3.2, 24, 0.4, 3.0), 0.72, 1.2)
    return mix((x, 1.1), (rec("water/slime_09", 0.5), 0.5, 0.05), (rec(C2 + "slime_04", 0.5), 0.45, 1.3), (floor_(2.6, 60, 88)[0], 0.4), (rec(C2 + "stomp_01", 0.6), 0.7, 2.0))
@titan("mukuro", 4.2)
def _(i):   # the hollow shogun: a war cry in the old style shouted out of an empty helmet, the whole suit of plates answering
    a = throat([(C2 + "human_0%d" % (1 + i), 0.7, 0, 1.0), (BB + "Voice", 0.75, 0, 0.9), (CR + "grunt_03", 0.7, 0, 0.5)], 0.85, 124, 0.6, 0, 0, 2.4, 0.6, 0.03, 0.8)
    b = bend(throat([(BB + "Voice 2", 0.7, 0, 1.0), (C2 + "roar_04", 0.6, 0, 1.0), (T + "troll-roars_0", 0.9, 0, 0.6)], 0.8, 104, 2.6, 17, 0.25, 2.8, 0.6, 0.05, 0.8), 1.05, 0.75)
    return mix((a, 1.0), (taiko(62, 0.3, 0.8), 0.9), (b, 1.1, 0.75), (taiko(50, 0.5, 0.6), 1.1, 0.75), (iron(12, 1.6, 0.6), 0.25, 0.9), (rec("fantasy-weapons-and-apparel-sfx-library/sword-knife-clash-13", 0.5, dur=0.8), 0.25, 2.5), (floor_(2.0)[0], 0.3, 0.75))
@titan("kunikuzushi", 3.6)
def _(i):   # the rat engine: a giant rat's squeal over a boiler running up too fast
    sq = bend(throat([(CR + "cute_01", 0.4, 0, 0.8), (C2 + "monster_17", 0.6, 0, 1.0), (CR + "scream_01", 0.55, 0, 0.7)], 0.95, 205, 2.0, 36, 0.5), 0.8, 1.3)
    eng = mix(*[(thump(150 - k, 58, 0.05), 0.55 + 0.015 * k, 2.6 * (1 - (1 - k / 34) ** 1.5)) for k in range(34)])
    return mix((eng, 0.9), (ratchet(44, 2.6, 0.6, 0.45), 0.3), (sq, 1.0, 0.75), (throat([(BB + "Growl 2", 0.7, 0, 1.0)], 0.7, 72, 2.4, 22, 0.4), 0.9, 0.9), (rec(MW + "metal_slam_01", 0.55), 0.7, 2.75))
@titan("ozaru", 3.6)
def _(i):   # the scorpion: plates clicking like a thousand knives, then one grating screech as the tail locks back
    cl = mix(*[(clack(ru(1.1, 1.7)), ru(0.25, 0.6), ru(0, 1.5)) for k in range(36)])
    x = throat([(C2 + "alien_09", 0.5, 0, 1.0), (CR + "roar_02", 0.6, 0, 0.9), ("small-dino-raspy-calls/small_dino_raspy_calls", 0.55, 1.0 + 2 * i, 0.8)], 0.8, 138, 2.3, 52, 0.6, 3.0)
    x = lp(x, 1700, 3); cl = lp(cl, 3800)
    return mix((cl, 0.55), (x, 1.1, 1.0), (rec(K5 + "creak2", 0.36), 0.6, 0.5), (rec(MW + "metal_close_01", 0.5), 0.8, 1.0), (floor_(1.9)[0], 0.3, 1.0))
@titan("wanyudo", 3.8)
def _(i):   # the burning wheel: a man's scream turning round and round, coming nearer with every turn
    x = throat([(CR + "scream_01", 0.55, 0, 0.8), (BB + "Voice 1", 0.7, 0, 1.0), (T + "troll-roars_0", 0.95, 0, 0.9)], 0.8, 92, 3.2, 0, 0, 2.8)
    t = np.arange(len(x)) / SR; ph = 2 * np.pi * np.cumsum(1.6 + 2.4 * np.clip(t / 2.4, 0, 1)) / SR
    x = x * np.stack([0.55 + 0.45 * np.sin(ph), 0.55 + 0.45 * np.sin(ph + 1.2)], 1)
    return mix((x, 1.15), (lp(flame(3.2, 0.3, 1.0, 0.6), 2400), 0.6), *[(thump(120, 50, 0.08), 0.6, a) for a in (0.1, 0.7, 1.2, 1.62, 2.0, 2.32, 2.62)], (floor_(2.8, 60, 80)[0], 0.35))
@titan("tekkosen", 4.6)
def _(i):   # the keep: the whole castle groans as it stands, its horn of steam, then every gun on its walls
    x = throat([(T + "troll-roars_0", 0.6, [3.4, 0.0][i], 1.0), ("moving-boulder/boulder_drop_0", 0.5, 0, 0.5)], 0.62, 44, 2.8, 8, 0.3, 3.0)
    guns = mix(*[(rec(BS + "cannon_hit_cannon_1", ru(0.6, 0.75), dur=1.2), 0.8, 2.0 + a) for a in (0.0, 0.17, 0.3, 0.52)], *[(thump(120, 38, 0.2), 1.0, 2.0 + a) for a in (0.0, 0.3, 0.52)])
    return mix((x, 1.1), (rec(K5 + "creak1", 0.3), 0.6, 0.1), (horn([(55, 0, 2.0), (58.3, 0.05, 1.9)], 2.6, 0.8, 0.1), 0.45, 0.3), (guns, 0.8), (floor_(2.6, 60, 38)[0], 0.45))
@S("titanDread", 2, -19, 3.4, tail=0.8, bass=0.45, center=True)
def _(i):   # the land goes dark: a low drum, and something very big breathing behind the hill
    return verb(mix((taiko(42, 0.7, 0.35), 1.0), (taiko(42, 0.6, 0.3), 0.7, 1.2), (env(sweep(52, 44, 3.0, 1.0, "saw"), 0.6, 1.2, 0.9), 0.3), (rec(T + "troll-idle-noises_0", 0.42, at=4 + 6 * i, dur=2.4, fo=0.8), 0.6, 0.3)), "vast", 0.3)
@S("titanStep", 4, -15.5, 2.2, tail=0.4, bass=0.55, top=3, center=True)
def _(i):   # one foot of it
    return verb(small_speaker(mix((thump(105, 30, 0.34, 0.05, 1.4), 1.5), (rec(C2 + "stomp_01", ru(0.45, 0.55)), 0.9), (crunch(150, 1300, 0.12), 0.6), (rec("moving-boulder/boulder_drop_0", ru(0.55, 0.7)), 0.7), (rubble(14, 1.1, 0.6), 0.25, 0.12)), 120, 0.9), "vast", 0.28)
