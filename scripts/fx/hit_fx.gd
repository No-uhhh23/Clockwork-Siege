class_name KsHitFx
extends RefCounted
## What a shot does where it LANDS, for every kind of shot: a flash, its debris and its sound, on a foe (`foe`), in the field (`earth`), on a
## rock (`rock`) or run out in the air (`fizzle`). Shells, rockets and fireballs burst instead (Combat.splash: FX.explosion + boom).
## Who calls it: FX.impact (arrows, bolts, lead: from KsShots.strike and Combat.hit_enemy alike), Combat._hit_look (spirit, void, blood, shards),
## Combat.chain / ray / _rock_step, Ground.shot / miss / ray, Tower.snipe_hit / update_beam / shoot, KsChainSaw.bite.
## In a surge the looks live on FX.spend's budget and each sound on GAP; what you fire yourself (own) always shows.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

## kind -> [look, size, sound, its level]
const KIND := {
	"arrow": ["wood", 0.8, "hitArrow", 1.0], "knife": ["iron", 0.7, "hitKnife", 1.0], "shuriken": ["iron", 0.7, "hitKnife", 1.0], "stone": ["iron", 0.9, "hitStone", 1.0], "pelota": ["iron", 0.9, "hitPelota", 1.0],
	"bullet": ["lead", 0.85, "hitBullet", 1.0], "pellet": ["lead", 0.7, "hitBullet", 0.8], "snipe": ["lead", 1.7, "hitBullet", 1.6], "chain": ["iron", 1.0, "hitKnife", 0.9],
	"bolt": ["wood", 1.05, "hitBolt", 0.8], "spear": ["wood", 1.7, "hitBolt", 1.25], "yari": ["wood", 1.4, "hitBolt", 1.1],
	"orb": ["spirit", 1.1, "hitSpirit", 1.0], "talisman": ["paper", 1.0, "hitSpirit", 0.9], "void": ["void", 1.15, "hitVoid", 1.0], "blood": ["blood", 1.1, "hitBlood", 1.0],
	"shard": ["ice", 0.9, "hitIce", 0.9], "shardFrost": ["ice", 1.0, "hitIce", 1.0], "shardObs": ["obs", 1.0, "hitIce", 1.0], "shardStar": ["star", 1.0, "hitIce", 1.0],
	"zap": ["zap", 1.25, "hitZap", 1.0], "ray": ["burn", 1.2, "hitBurn", 1.0], "beam": ["burn", 0.8, "hitBurn", 0.7], "wisp": ["wisp", 1.0, "hitBurn", 0.8]}
## look -> the colour of its flash and sparks (linear, HDR)
const COL := {"wood": [4.2, 2.9, 1.4], "iron": [4.4, 3.4, 2.0], "lead": [5.4, 4.5, 3.0], "spirit": [0.7, 3.0, 2.5], "paper": [3.4, 0.9, 0.5], "void": [2.1, 0.5, 4.0], "blood": [3.6, 0.2, 0.25],
	"ice": [1.6, 3.0, 4.0], "obs": [3.4, 0.7, 0.4], "star": [4.2, 3.5, 1.5], "zap": [1.8, 2.9, 4.8], "burn": [4.6, 2.2, 0.6], "wisp": [0.6, 1.9, 5.0]}
## the puff it leaves
const PUFF := {"wood": [0.5, 0.44, 0.36], "iron": [0.42, 0.4, 0.38], "lead": [0.4, 0.37, 0.34], "spirit": [0.3, 0.95, 0.8], "paper": [0.8, 0.45, 0.35], "void": [0.26, 0.08, 0.5], "blood": [0.4, 0.02, 0.03],
	"ice": [0.72, 0.88, 1.0], "obs": [0.12, 0.09, 0.09], "star": [0.95, 0.85, 0.5], "zap": [0.3, 0.4, 0.62], "burn": [0.24, 0.2, 0.18], "wisp": [0.25, 0.4, 0.9]}
const GAP := 45                 # ms between two landings of one sound (Sfx's own voice limits come after)
const FAR2 := 120.0 * 120.0     # nothing is drawn further from the eye than this
static var _at := {}            # sound -> when it last played (ms)
static var count := 0           # effects drawn so far (tests/hit_fx_test.gd)
static var _eye := Vector3.ZERO
static var _eye_f := -1

static func _fx() -> Node: return KsU.node("FX")

## how much bigger to draw it out there, so a hit still reads at the far end of a tower's reach; 0: too far to see
static func _far(F: Node, x: float, z: float) -> float:
	var f := Engine.get_process_frames()
	if f != _eye_f: _eye_f = f; _eye = F._cam_pos()
	var d2 := (x - _eye.x) * (x - _eye.x) + (z - _eye.z) * (z - _eye.z)
	return 0.0 if d2 > FAR2 else clampf(sqrt(d2) / 18.0, 1.0, 1.9)

## the landing's sound. own: he fired it himself: the falloff with distance is softened, so his hits out in the field are heard from the gun
static func sound(name: String, x: float, z: float, own := false, lvl := 1.0) -> void:
	var t := Time.get_ticks_msec()
	if t - int(_at.get(name, -1000)) < GAP: return
	_at[name] = t
	var o := {"x": x, "z": z, "gainK": lvl}
	if own: o.possessed = true; o.gainK = lvl * reach(x, z)
	else:
		var P := KsU.node("Possess")
		if P and P.active != null and not P.remote: o.gainK = lvl * 0.45   # inside a tower: the others' hits stay behind his own
	KsU.sfx(name, o)

## Sfx.space falls with (ref / d) ^ 1.55; times this it is about (ref / d) ^ 0.5
static func reach(x: float, z: float) -> float:
	var L: Variant = KsU.call_sys("Sfx", &"listener")
	if not (L is Dictionary): return 1.0
	return clampf(KsU.hyp(x - float(L.x), z - float(L.z)) / float(L.ref), 1.0, 5.0)

## a shot meets a foe at (x, y, z); (nx, nz) = back toward the shooter; T 0..4 = the tower's growth
static func foe(kind: String, x: float, y: float, z: float, nx := 0.0, nz := 0.0, T := 1.0, own := false, loud := true) -> void:
	var K: Array = KIND.get(kind, KIND.bullet)
	if loud: sound(K[2], x, z, own, K[3] * (1.0 + 0.08 * T))
	var g := KsU.node("Ground")
	if g and kind != "zap": g.struck(kind, x, y, z, -nx, -nz, T, own)
	var F := _fx()
	if F == null: return
	var fk := _far(F, x, z)
	if fk <= 0.0 or not (own or F.spend(4)): return
	count += 1
	if nx == 0.0 and nz == 0.0:   # (lightning strikes his middle: bring the flash out of the body, to the side he is seen from)
		var ex := _eye.x - x; var ez := _eye.z - z; var el := maxf(0.1, sqrt(ex * ex + ez * ez))
		x += ex / el * 0.6; z += ez / el * 0.6
	if own: F.pri += 1
	_burst(F, K[0], x, y, z, nx, nz, float(K[1]) * fk * (1.0 + 0.1 * T), own)
	if own: F.pri -= 1

static func _burst(F: Node, look: String, x: float, y: float, z: float, nx: float, nz: float, s: float, own: bool) -> void:
	var c: Array = COL[look]; var p: Array = PUFF[look]
	var ps := minf(s, 1.0 + (s - 1.0) * 0.4)   # the puff never grows with the hit so far that it hides the foe
	if look == "lead": _lead(F, x, y, z, nx, nz, s, ps, own); return
	F.burst.add(x, y, z, 0, 0, 0, 0.09, 0.55 * s, 1.25 * s, c, 1, c, 0, 0, 0, randf() * TAU)   # the flash
	if own or s > 1.5: F.light(x, y, z, 2.0 + 1.6 * s, c, 0.12, 0.8)
	F.alpha.add(x + nx * 0.1, y, z + nz * 0.1, nx * 1.2, 0.7, nz * 1.2, 0.36, 0.26 * ps, 0.78 * ps, p, 0.4, null, -0.2, 2.0, 0, randf() * 6, randf() - 0.5, 0.04)
	match look:
		"wood", "iron", "lead":
			F.dir_sparks(x, y, z, nx, 0.35, nz, roundi(4 + 3 * s), 6.0 + 2.5 * s, c, 0.32, 0.1 + 0.05 * s)
			if look == "wood":   # splinters
				for i in roundi(2 + 2 * s): F.chunks.add(x, y, z, nx * 2.5 + (randf() - 0.5) * 4, 1.8 + randf() * 2.5, nz * 2.5 + (randf() - 0.5) * 4, 0.045 + randf() * 0.05 * s, [0.32, 0.2, 0.1], 0.8, 13)
		"void":   # it falls in on itself first
			for i in 7:
				var a := randf() * TAU; var r := (0.8 + randf() * 0.5) * s; var h := (randf() - 0.3) * s
				F.spk.add(x + cos(a) * r, y + h, z + sin(a) * r, -cos(a) * r * 6, -h * 6, -sin(a) * r * 6, 0.16, 0.13, 0.04, c, 1, [0.8, 0.1, 1.6], 0, 0, 0.06)
			F.alpha.add(x, y, z, 0, 0.3, 0, 0.26, 0.62 * ps, 0.12 * ps, p, 0.7, [0.02, 0.0, 0.05], 0, 1.0, 0, randf() * 6, 2.0, 0.05)
		"blood":
			for i in roundi(5 + 3 * s):
				F.ink.add(x, y, z, nx * 2 + (randf() - 0.5) * 4.5, 1.2 + randf() * 3, nz * 2 + (randf() - 0.5) * 4.5, 0.55, (0.1 + randf() * 0.09) * s, 0.05, [0.42, 0.012, 0.02], 0.95, [0.2, 0.005, 0.01], 13, 0.4, 0, randf() * 6)
			F.sparks(x, y, z, 4, 4, c, 0.35, 0.09)
		"zap":
			F.crackle(x, y, z, c, 3, 0.9 * s, 0.12); F.sparks(x, y, z, 5, 6, c, 0.3, 0.09)
		"burn", "wisp":
			for i in 2:
				if look == "burn": F.lick(x + (randf() - 0.5) * 0.4, y - 0.2, z + (randf() - 0.5) * 0.4, 0.6 * s, 0.32)
				else: F.lick_c(x + (randf() - 0.5) * 0.4, y - 0.2, z + (randf() - 0.5) * 0.4, 0.6 * s, 0.32, [0.35, 1.5, 7])
			F.sparks(x, y, z, 6, 6, c, 0.4, 0.1)
		_:   # spirit, paper, the shards: the thing itself flies to pieces
			F.sparks(x, y, z, roundi(6 + 3 * s), 5.5, c, 0.42, 0.13)
			for i in 3:
				var a := randf() * TAU
				F.add.add(x, y, z, cos(a) * 1.6, 0.4 + randf() * 1.6, sin(a) * 1.6, 0.45, 0.3 * s, 0.05, c, 0.9, null, -0.6, 1.6)

## a bullet on iron (Noah, Dec 30: "it should look like i shot them", nothing that burns): a white-hot glint no bigger than the hole, a hard spray of
## needle sparks back along the shot, a chip or two knocked off, a wisp of dust. All of it is over in a third of a second, and nothing here is a flame
static func _lead(F: Node, x: float, y: float, z: float, nx: float, nz: float, s: float, ps: float, own: bool) -> void:
	var c: Array = COL.lead
	F.burst.add(x + nx * 0.06, y, z + nz * 0.06, 0, 0, 0, 0.05, 0.5 * s, 0.75 * s, c, 1, c, 0, 0, 0, randf() * TAU)
	if own: F.light(x + nx * 0.3, y, z + nz * 0.3, 1.4 + 0.8 * s, c, 0.05, 0.5)
	F.dir_sparks(x, y, z, nx * 1.3, 0.25, nz * 1.3, roundi(6 + 5 * s), 9.0 + 4.0 * s, c, 0.24, 0.09 + 0.045 * s)
	for i in (2 if own else 1): F.chunks.add(x, y, z, nx * 3.2 + (randf() - 0.5) * 4, 1.6 + randf() * 2.8, nz * 3.2 + (randf() - 0.5) * 4, 0.03 + randf() * 0.035 * s, [0.2, 0.19, 0.18], 0.55, 15)
	F.alpha.add(x + nx * 0.12, y, z + nz * 0.12, nx * 2.2, 0.35, nz * 2.2, 0.26, 0.12 * ps, 0.5 * ps, PUFF.lead, 0.22, null, -0.1, 3.0, 0, randf() * 6, randf() - 0.5, 0.02)

## a shot meets the field: a flash of its own colour, earth thrown up and dust hanging over the grass (Ground lays the mark itself)
static func earth(kind: String, x: float, y: float, z: float, T := 1.0, own := false, v := Vector3.ZERO) -> void:
	var K: Array = KIND.get(kind, KIND.bullet); var look: String = K[0]; var big: bool = float(K[1]) > 1.35
	sound("hitEarthBig" if big else "hitEarth", x, z, own, 1.0)
	var magic: bool = look not in ["wood", "iron", "lead"]
	if magic: sound(K[2], x, z, own, 0.7 * float(K[3]))
	var F := _fx()
	if F == null: return
	var fk := _far(F, x, z)
	if fk <= 0.0 or not (own or F.spend(4)): return
	var s := float(K[1]) * fk * (1.0 + 0.1 * T); var hl := maxf(1e-3, Vector2(v.x, v.z).length()); var bx := -v.x / hl; var bz := -v.z / hl
	if v == Vector3.ZERO: bx = 0.0; bz = 0.0
	count += 1
	if own: F.pri += 1
	if magic: _burst(F, look, x, y + 0.3, z, bx, bz, s * 0.9, own)
	else: F.burst.add(x, y + 0.2, z, 0, 0, 0, 0.07, 0.4 * s, 0.9 * s, COL[look], 0.9, COL[look], 0, 0, 0, randf() * TAU); F.sparks(x, y + 0.15, z, 3, 5, COL[look], 0.28, 0.08)
	var D: Array = F._dust(); var g := KsU.node("Ground"); var G: Array = g.dirt() if g else [0.1, 0.08, 0.06]
	for i in (4 if big else 2):   # the spurt: tall and narrow, back along the shot
		F.alpha.add(x + (randf() - 0.5) * 0.3 * s, y + 0.15, z + (randf() - 0.5) * 0.3 * s, bx * 0.8 + (randf() - 0.5) * 0.8, (1.7 + i * 0.9) * sqrt(s), bz * 0.8 + (randf() - 0.5) * 0.8, 0.6 + randf() * 0.25, 0.22 * s, 0.75 * s, D, 0.36, null, 1.2, 1.8, 0, randf() * 6, randf() - 0.5, 0.04)
	for i in roundi(4 + 4 * s):   # clods
		F.ink.add(x, y + 0.1, z, bx + (randf() - 0.5) * 3.4, (2.4 + randf() * 3.2) * sqrt(s), bz + (randf() - 0.5) * 3.4, 0.7, (0.09 + randf() * 0.08) * s, 0.05 * s, G, 0.95, G, 13, 0.4, 0, randf() * 6)
	if own: F.pri -= 1

## a shot breaks on a rock
static func rock(kind: String, x: float, y: float, z: float, own := false) -> void:
	var K: Array = KIND.get(kind, KIND.bullet)
	sound("hitStone", x, z, own, 0.9)
	if str(K[2]) not in ["hitArrow", "hitBullet", "hitKnife", "hitStone", "hitPelota", "hitBolt"]: sound(K[2], x, z, own, 0.7)
	var F := _fx()
	if F == null: return
	var fk := _far(F, x, z)
	if fk <= 0.0 or not (own or F.spend(4)): return
	count += 1
	if own: F.pri += 1
	_burst(F, K[0], x, y, z, 0, 0, float(K[1]) * fk, own)
	for i in 5: F.chunks.add(x, y, z, (randf() - 0.5) * 5, 1.5 + randf() * 3, (randf() - 0.5) * 5, 0.05 + randf() * 0.07, [0.4, 0.38, 0.35], 1.0, 13)
	if own: F.pri -= 1

## his shot ran out of reach in the air: it goes out in a small puff of its own colour instead of blinking away
static func fizzle(kind: String, x: float, y: float, z: float) -> void:
	var F := _fx()
	if F == null: return
	var look: String = KIND.get(kind, KIND.bullet)[0]; var fk := _far(F, x, z); var c: Array = COL[look]
	if fk <= 0.0: return
	F.alpha.add(x, y, z, 0, 0.4, 0, 0.55, 0.25 * fk, 0.8 * fk, PUFF[look], 0.4, null, -0.2, 1.0, 0, randf() * 6, randf() - 0.5, 0.05)
	F.sparks(x, y, z, 4, 2.5, c, 0.35, 0.09)
