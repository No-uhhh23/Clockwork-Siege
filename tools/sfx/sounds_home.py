"""Castle, walls, loot, menus, possession, the wave clock, nature."""
from sounds_foes import *
import dsp
KU = "kenui/"; AN = "birdcricketfrog-and-mosquito-sounds/"; TK = "ticking-clock/ticking clock - tick"
UI = dict(bass=0.25, tail=0.06)

def tick(p=1.0, tock=False):
    """an escapement: real clock ticks with a wooden case round them"""
    return mix((hp(rec(TK + str(pick(1, 2, 3, 4)), p * (0.8 if tock else 1.0)), 250), 0.8), (modal([(620 if tock else 820) * p, 1500 * p, 2900 * p], [0.016, 0.01, 0.005]), 0.5))
def wood(p=1.0): return mix((modal([ru(500, 540) * p, 1130 * p, 1890 * p], [0.03, 0.018, 0.009]), 0.8), (hp(rec(RP + "item_wood_0%d" % pick(1, 2, 3), 1.2 * p, dur=0.15), 250), 0.5))

# ---------------------------------------------------------------------------------------------------------- menus: lacquer, paper, brass
@S("ui", 4, -26, 0.14, **UI)
def _(i): return mix((wood(ru(1.25, 1.4)), 0.7), (hp(rec(KU + "click_00%d" % (i + 1), 1.0), 600), 0.4), (thump(330, 180, 0.012, 0.01, 0.06), 0.5))
@S("select", 4, -24.5, 0.35, **UI)
def _(i): return mix((wood(1.0), 0.7), (clack(1.2), 0.45, 0.02), (thump(260, 130, 0.025), 0.7))
@S("deny", 2, -23.5, 0.4, **UI)
def _(i): return mix((wood(0.62), 0.9), (thump(190, 110, 0.04), 1.0), (wood(0.55), 0.8, 0.11), (thump(150, 85, 0.05), 1.0, 0.11), (hp(rec(MW + "lock_open_01", 0.7, dur=0.15), 200), 0.25, 0.11))
@S("coin", 6, -33, 0.4, bass=0.1, lim=["coin", 3, 3, 0.07])
def _(i):   # mon coins on a string: short, soft-edged, never the same twice
    x = mix((hp(rec(pick(RG + "coin", RG + "coin2", RG + "coin3", RP + "item_coins_03", K5 + "handleCoins2"), ru(0.85, 1.05), dur=0.3), 900), 0.7), (modal([ru(2300, 2500), ru(3700, 3950), 5600], [0.05, 0.035, 0.02], [0.8, 0.6, 0.3]), 0.4), (thump(500, 300, 0.012, 0.01, 0.08), 0.2))
    return lp(x, 9500, 1)
def _gem(f, i): return verb(mix((modal([f, f * 2, f * 3, f * 4.2], [0.14, 0.09, 0.05, 0.03], [1, 0.45, 0.25, 0.1], 0.9, 0.5), 0.7), (modal([f * 1.5, f * 3], [0.18, 0.08], [1, 0.3], 0.9, 0.6), 0.6, 0.07), (hp(rec(RP + "item_gem_0%d" % (i % 4 + 1), 1.1, dur=0.35), 700), 0.4)), "hall", 0.12)
for g_, f_ in (("diamond", 1174.7), ("emerald", 880.0), ("sapphire", 987.8), ("other", 784.0)):
    S("gemPick|" + g_, 3, -28, 0.9, bass=0.1)(lambda i, f=f_: _gem(f, i))

# ------------------------------------------------------------------------------------------ building: hammers, pawls, timber set down
def hammer(p=1.0): return mix((rec(MW + "hammer_0%d" % pick(1, 2, 3, 4), p * ru(0.92, 1.08), dur=0.35), 0.8), (thump(220, 110, 0.03), 0.5))
@S("build", 4, -19, 1.9, bass=0.4, top=2)
def _(i):   # timber drops into place, two hammer blows, the works catch
    x = mix((thump(140, 48, 0.16), 1.3), (rec(MW + "wood_slam_0%d" % (i % 4 + 1), 0.8), 0.9), (rec(WD + "impactwood%02d.mp3" % (8 + i), 0.9, dur=0.9), 0.6), (hammer(1.0), 0.6, 0.26), (hammer(1.12), 0.7, 0.46), (ratchet(8, 0.34, 0.9), 0.3, 0.66), (rec(MW + "metal_close_01", 0.9), 0.5, 1.02), (rubble(5, 0.4, 1.1), 0.12, 0.05))
    return verb(small_speaker(x, 130, 0.6), "field", 0.14)
@S("repair", 4, -27, 0.7, bass=0.25)
def _(i): return verb(mix((hammer(1.15), 0.8), (hammer(1.25), 0.6, 0.19 + ru(-0.02, 0.02)), (ratchet(3, 0.12, 1.2), 0.15, 0.36)), "field", 0.1)
# the work under a music sting: Sfx plays "<name>+" with the sting, so an upgrade is hammered, not only played
@S("upgrade+", 4, -22, 1.5, bass=0.35)
def _(i): return verb(mix((hammer(0.95), 0.7), (hammer(1.05), 0.8, 0.17), (ratchet(9, 0.36, 1.0, -0.25), 0.4, 0.33), (rec(MW + "metal_slam_01", 1.0, dur=0.6), 0.7, 0.72), (thump(170, 60, 0.12), 1.0, 0.72), (rec(V2 + "metal_0%d" % (i + 1), 0.9, dur=0.4), 0.25, 0.74)), "field", 0.14)
@S("vow+", 3, -17, 2.4, bass=0.45)
def _(i): return verb(small_speaker(mix((taiko(52, 0.45, 0.6), 1.1), (rec(K5 + "drawKnife%d" % (i + 1), 0.8), 0.5, 0.06), (flame(1.6, 0.12, 0.4, 0.9), 0.55, 0.05), (taiko(60, 0.3, 0.6), 0.7, 0.5), (rec(MW + "metal_slam_01", 0.8), 0.4, 0.5)), 130, 0.7), "vast", 0.2)
@S("enhance+", 3, -23, 1.0, bass=0.35)
def _(i): return verb(mix((ratchet(6, 0.24, 1.1, -0.2), 0.4), (rec(MW + "metal_close_01", 1.1), 0.7, 0.26), (thump(200, 80, 0.07), 0.9, 0.26)), "field", 0.12)
@S("castleUp+", 3, -14.5, 3.4, tail=0.5, bass=0.45, top=2)
def _(i): return verb(small_speaker(mix((rec("stone-door/stone_door", 0.8), 0.7), (taiko(48, 0.5, 0.5), 1.0, 0.1), (hammer(0.8), 0.5, 0.5), (hammer(0.85), 0.55, 0.72), (hammer(0.9), 0.6, 0.94), (thump(120, 34, 0.35, 0.05, 1.5), 1.4, 1.25), (rec("moving-boulder/boulder_drop_0", 0.8), 0.9, 1.25), (crunch(180, 1400, 0.1), 0.5, 1.25), (rubble(14, 1.1, 0.8), 0.22, 1.35)), 130, 0.8), "hall", 0.18)
S("ascend+", 2, -13, 3.6, tail=0.6, bass=0.45, top=2)(lambda i: SOUNDS["castleUp+"]["fn"](i))
@S("godMode+", 2, -12.5, 3.0, tail=0.5, bass=0.45, top=2)
def _(i): return verb(small_speaker(mix((taiko(46, 0.55, 0.6), 1.1), (roar(i, 0.55, 1.8), 0.5, 0.15), (crunch(180, 2000, 0.16), 0.7), (ratchet(20, 0.9, 0.7, -0.3), 0.2), (thump(120, 32, 0.4, 0.05, 1.6), 1.3, 0.95), (rec(MW + "metal_slam_01", 0.6), 0.6, 0.95)), 130, 0.8), "vast", 0.24)
@S("gearGet+", 3, -24, 1.0, bass=0.25)
def _(i): return verb(mix((rec(K5 + "metalLatch", 0.9), 0.6), (rec(RG + "chainmail%d" % (i % 2 + 1), 1.0, dur=0.5), 0.5, 0.05), (thump(190, 85, 0.06), 0.8, 0.1), (rec(K5 + "drawKnife%d" % (i + 1), 1.0), 0.35, 0.14)), "close", 0.15)
@S("gearDrop+", 3, -25, 0.9, bass=0.3)
def _(i): return verb(mix((thump(210, 90, 0.06), 0.9), (rec(BF + "metal_falling_0%d" % (i + 1), 0.9), 0.7), (rec(K5 + "dropLeather", 1.0), 0.5)), "field", 0.14)
@S("possessIn+", 3, -17, 1.8, bass=0.4, top=2)
def _(i): return verb(small_speaker(mix((air(250, 2200, 0.3, 0.12, 0.9, 0.9), 0.9), (rec(MW + "metal_slam_01", 0.75), 0.8, 0.32), (thump(150, 44, 0.24), 1.3, 0.32), (ratchet(9, 0.4, 0.8), 0.35, 0.42), (rec(MW + "metal_close_01", 0.8), 0.5, 0.86)), 130, 0.7), "hall", 0.16)
@S("possessOut", 3, -23, 1.2, bass=0.3)
def _(i): return verb(mix((rec(MW + "metal_open_01", 0.9), 0.7), (air(600, 1900, 0.12, 0.18, 0.8, 0.9), 0.8, 0.05), (ratchet(4, 0.2, 1.0), 0.2, 0.05), (thump(190, 90, 0.05), 0.7)), "field", 0.14)
@S("overdrive+", 3, -15, 2.2, bass=0.4, top=2)
def _(i): return verb(small_speaker(mix((ratchet(18, 0.5, 0.9, -0.45), 0.4), (flame(1.6, 0.08, 0.45, 1.1), 0.7, 0.45), (crunch(200, 2200, 0.1), 0.8, 0.5), (thump(140, 40, 0.3, 0.05, 1.2), 1.4, 0.5), (taiko(54, 0.35, 0.7), 0.8, 0.5)), 130, 0.7), "field", 0.2)
@S("towerHurt", 4, -19, 1.1, bass=0.4, top=2)
def _(i): return verb(small_speaker(mix((crunch(220, 1800, 0.06), 0.8), (thump(150, 55, 0.12), 1.2), (rec(BF + "hit_%02d" % (1 + i), 0.8), 0.6), (splinters(4, 0.25), 0.5, 0.02), (rec(BF + "metal_hit_0%d" % (i + 1), 0.8), 0.4)), 130, 0.6), "close", 0.2)
@S("towerBreak", 4, -16.5, 2.8, tail=0.4, bass=0.45, top=2)
def _(i): return verb(small_speaker(mix((crunch(180, 1900, 0.12), 0.8), (thump(130, 38, 0.3, 0.05, 1.3), 1.4), (rec(WD + "impactwood0%d.mp3" % (5 + i % 2), 0.85, dur=2.5), 0.8), (splinters(9, 1.0, 0.8), 0.6, 0.05), (rec(BF + "wood_breaking_0%d" % (i + 1), 0.7), 0.7, 0.03), (iron(12, 1.4, 0.85), 0.25, 0.25), (rubble(12, 1.4, 0.8), 0.25, 0.2)), 130, 0.7), "field", 0.2)
@S("gateHit", 5, -24, 1.6, lim=["gateHit", 2, 3, 0.6], bass=0.45, top=2)
def _(i):   # a ram on oak and iron
    return verb(small_speaker(mix((thump(125, 40, 0.2, 0.035, 0.9), 1.3), (rec(WD + "impactwood%02d.mp3" % (1 + i), 0.85, dur=1.2), 0.9), (crunch(180, 1300, 0.05), 0.5), (rec(MW + "wood_slam_0%d" % (i % 4 + 1), 0.6), 0.8), (hp(rec(RP + "chain_0%d" % (i % 3 + 1), 0.8, dur=0.5), 300), 0.16, 0.05)), 130, 0.7), "hall", 0.16)
@S("gateBreak", 3, -12.5, 4.0, tail=0.7, bass=0.45, top=2)
def _(i): return verb(small_speaker(mix((crunch(160, 1700, 0.18), 0.9), (thump(120, 32, 0.45, 0.05, 1.7), 1.5), (rec(BS + "ship_ram_ship_1", 0.95, at=0.0, dur=3.2, fo=0.8), 0.8), (splinters(14, 1.5, 0.7), 0.6, 0.05), (rec(WD + "impactwood06.mp3", 0.75, dur=3.0), 0.7), (rubble(18, 1.8, 0.75), 0.3, 0.2), (iron(8, 1.6, 0.7), 0.2, 0.3)), 130, 0.8), "hall", 0.2)
@S("villager", 3, -27, 0.9, bass=0.25)
def _(i): return verb(mix((rec("horse-trotting/Trot", 1.0, dur=0.1), 0.0), (rec(K5 + "beltHandle%d" % (i % 2 + 1), 0.9), 0.4), (rec(C2 + "human_0%d" % (i % 2 + 1), ru(0.8, 0.9)), 0.7), (rec(K5 + "footstep0%d" % i, 0.9), 0.5, 0.2)), "field", 0.16)
@S("breechLoad", 3, -25, 0.6, bass=0.3)
def _(i): return verb(mix((rec(MW + "metal_close_01", 0.7), 0.9), (thump(180, 80, 0.06), 0.8, 0.03), (clack(0.7), 0.6, 0.14)), "close", 0.2)
@S("chargeStart", 2, -25, 1.4, bass=0.25)
def _(i): return mix((ratchet(16, 1.0, 0.9, -0.3), 0.6), (swell(sweep(110, 330, 1.2, 0.9, "saw"), 1.0, 0.08), 0.2), (clack(0.8), 0.6, 1.05))
for n_ in range(7):
    S("lock|n%d" % n_, 1, -28, 0.25, bass=0.1)(lambda i, k=n_: mix((modal([587.3 * 2 ** ([0, 3, 5, 7, 10, 12, 15][k] / 12) * m for m in (1, 2, 3)], [0.03, 0.02, 0.01]), 0.7), (tick(1.2), 0.6)))
@S("splash|k05", 4, -34, 0.6, bass=0.1)
def _(i): return hp(rec("water/splash_%02d" % (11 + i), 1.2), 200)
@S("splash|k1", 4, -29, 1.0, bass=0.2)
def _(i): return mix((hp(rec("water/splash_%02d" % (2 + i), 0.95), 120), 1), (thump(170, 80, 0.06), 0.6))
@S("splash|k2", 3, -23, 1.6, bass=0.3)
def _(i): return verb(mix((rec("water/splash_0%d" % (1 + i), 0.72), 0.9), (rec("water/splash_%02d" % (5 + i), 0.6), 0.6, 0.04), (rec(BS + "cannon_miss_1", 0.9), 0.6), (thump(150, 50, 0.14), 1.0)), "field", 0.12)
@S("rally+", 2, -25, 0.9, bass=0.35)
def _(i): return verb(mix((taiko(76, 0.18, 0.7), 0.8), (taiko(80, 0.16, 0.7), 0.9, 0.17)), "field", 0.14)

# ---------------------------------------------------------------------------------- the last seconds before a wave (his wave clock: no steam, no bell)
for k_ in range(5):
    for t_ in ("", "t"):
        def _c(i, k=k_, t=t_):
            L = [(tick(1.0 - 0.05 * k, t == "t"), 1.0)]
            if k >= 2: L.append((clack(0.85), 0.12 * k))
            if k >= 3: L.append((taiko(58 if t else 64, 0.2, 0.35), 0.25 * (k - 2)))
            return verb(mix(*L), "close", 0.12)
        S("clockTick|k%d%s" % (k_, t_), 3, [-38, -35.5, -32, -28, -24][k_], 0.6 if k_ > 2 else 0.25, bass=0.35)(_c)
@S("clockWind|plain", 2, -30, 3.6, bass=0.25, tail=0.1)
def _(i): return mix((ratchet(42, 3.2, 0.75, -0.35), 0.5), (hp(scatter(lambda k: rec("clock-wind-sounds/multiwind%d" % pick(1, 2), ru(0.95, 1.1)), 4, 2.6, 1.0), 200), 0.7), (swell(sweep(70, 150, 3.3, 3.0, "saw"), 3.1, 0.05), 0.12))
@S("waveGo", 3, -13.5, 2.2, bass=0.5, top=2)
def _(i): return verb(small_speaker(mix((spring(0.8), 0.25), (rec(MW + "metal_slam_01", 0.7), 0.6), (crunch(180, 1600, 0.08), 0.5), (taiko(48, 0.45, 0.7), 1.3, 0.02), (thump(125, 36, 0.3, 0.05, 1.2), 1.0, 0.02)), 130, 0.9), "vast", 0.2)

# -------------------------------------------------------------------------------------- nature: single calls with silence between them (never a noise bed)
NAT = dict(bass=0.05, tail=0.15, q=3)
def far(x, hi=6500, wet=0.35): return verb(lp(hp(x, 350), hi, 1), "vast", wet)
def birds(k): return rec("ambient-bird-sounds/birds-isaiah658_0", ru(0.92, 1.08), at=1.0 + 2.9 * k, dur=ru(1.2, 2.0), fo=0.3)
def frogs(i): return scatter(lambda k: rec(pick("frog-croaks/croak_02", "frog-croaks/croak_04", AN + "frog"), ru(0.8, 1.1)), 3, 0.9, 1.0)
def crick(at, L=1.8): x = hp(rec("crickets-ambient-noise-loopable/crickets_1", 1.0, at=at, dur=L, fo=0.4), 2200); m = len(x); return x * np.clip(np.arange(m) / n(0.4), 0, 1)[:, None]
def uguisu(i):
    """the bush warbler: one long whistle, then hokekyo"""
    f0 = ru(1450, 1600); seg = [(f0, f0, 0.85), (f0 * 1.75, f0 * 2.1, 0.09), (f0 * 2.3, f0 * 1.35, 0.13), (f0 * 1.6, f0 * 1.2, 0.2)]
    L = []; at = 0
    for a, b, d in seg:
        t = np.arange(n(d)) / SR; y = np.sin(2 * np.pi * np.cumsum(np.linspace(a, b, len(t)) + 12 * np.sin(2 * np.pi * 6 * t)) / SR) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 0.6
        L.append((st(y), 0.8, at)); at += d + 0.03
    return mix(*L)
def ember(i): return scatter(lambda k: env(spark(0.12, 200, 0.03, 900), 0, 0, 0.03), 9, 1.3, 1.0)
S("amb_spring_ev", 8, -40, 2.4, **NAT)(lambda i: far(birds(i)) if i < 6 else far(uguisu(i)))
S("amb_spring_rare", 3, -37, 3.0, **NAT)(lambda i: far(uguisu(i), 6500, 0.5))
S("amb_autumn_ev", 6, -42, 2.2, **NAT)(lambda i: far(crick(0.5 + 1.6 * i)) if i < 4 else far(rec(AN + "cricket2", ru(0.9, 1.1), dur=1.6, fo=0.3)))
S("amb_autumn_rare", 3, -37, 2.0, **NAT)(lambda i: far(mix((rec("crow-caw/crow_caw", ru(0.85, 0.95)), 1), (rec("crow-caw/crow_caw", ru(0.82, 0.9)), 0.7, 0.62)), 3500, 0.6))
S("amb_winter_ev", 4, -43, 2.0, **NAT)(lambda i: far(birds(6 + i), 4500, 0.6) if i < 2 else far(rec(K5 + "creak%d" % (i - 1), 0.55), 2500, 0.5))
S("amb_winter_rare", 3, -36, 3.0, **NAT)(lambda i: far(rec("wolf-monster-sound/wolf_monster_6" if i == 0 else CR + "howl", ru(0.8, 1.0)), 2600, 0.8))
S("amb_ash_ev", 6, -42, 1.6, **NAT)(lambda i: far(ember(i), 7000, 0.15))
S("amb_ash_rare", 3, -33, 3.0, **{**NAT, "bass": 0.4})(lambda i: verb(mix((thump(90, 34, 0.5, 0.1, 1.8), 1), (lp(rubble(9, 1.4, 0.7), 1800), 0.4, 0.3)), "vast", 0.6))
S("amb_jungle_ev", 8, -41, 2.2, **NAT)(lambda i: far([lambda: frogs(i), lambda: birds(i), lambda: crick(1.0 + i), lambda: rec(AN + "birdNight", ru(0.9, 1.1))][i % 4](), 6000, 0.4))
S("amb_jungle_rare", 3, -36, 2.4, **NAT)(lambda i: far([lambda: rec("peacock-scream/peacockscream", 0.8), lambda: rec("some-animal-noise/some_animal_noise", 0.8), lambda: scatter(lambda k: rec(CR + "cute_0%d" % pick(4, 5, 8), 0.9), 5, 0.9, 1.0)][i](), 4500, 0.7))
S("amb_ruins_ev", 5, -42, 2.2, **NAT)(lambda i: far(crick(2.0 + 1.5 * i), 5500, 0.6) if i < 2 else far(rubble(4, 0.7, 1.2), 5000, 0.7) if i < 4 else far(rec(AN + "birdNight", 0.8), 4000, 0.8))
S("amb_ruins_rare", 3, -36, 2.6, **NAT)(lambda i: far([lambda: rec("crow-caw/crow_caw", 0.8), lambda: rec(K5 + "creak1", 0.45), lambda: mix((rec(AN + "birdNight", 0.7), 1), (rec(AN + "birdNight", 0.68), 0.8, 0.7))][i](), 3500, 0.9))

# ------------------------------------------------------------- V6.2's own take kept on top where it already read well
def keep(key, k, n_, p=1.0):
    f = SOUNDS[key]["fn"]; pk = lambda x: x / (np.abs(x).max() + 1e-9)
    SOUNDS[key]["fn"] = lambda i: mix((pk(f(i)), 1.0), (old(key, i % n_, p), k))
for k_, a_ in {"deny": (0.7, 1), "select": (0.5, 3), "ui": (0.4, 3), "dreadCall": (0.8, 2), "v_chatter": (0.5, 2), "v_horse": (0.7, 2), "trebLaunch": (0.6, 3), "killS": (0.5, 3)}.items(): keep(k_, *a_)
