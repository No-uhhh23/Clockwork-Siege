class_name KsMuzzle
extends RefCounted
## What leaves the MUZZLE with every tower shot, by the kind of shot: burning powder, a slapping bowstring, a breath of spirit, frost, blood or void.
## (KsHitFx is the other end: what the shot does where it lands.) Until Dec 23, 2026 every gun showed one flat ten-pointed star and most shrines nothing.
## Who calls it: Tower.muzzle_fx (and through it every fire kind), update_orbit, void_bolt, update_beam, sky strikes; Units for the men who shoot.
## A shot costs FX.spend's budget; in a surge what doesn't fit gets the flash alone. What he fires himself always shows whole, with thinner smoke: it must not
## hide what he aims at.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

## the shot's kind (projectile or firing kind) -> [look, size]
const LOOK := {
	"bullet": ["powder", 0.95], "pellet": ["powder", 1.35], "snipe": ["powder", 1.7], "shell": ["cannon", 1.5], "bigshell": ["cannon", 2.3], "bomb": ["cannon", 1.7], "rocket": ["rocket", 1.0],
	"arrow": ["string", 1.1], "bolt": ["string", 1.4], "spear": ["string", 2.3],
	"orb": ["spirit", 1.6], "talisman": ["spirit", 1.6], "fireball": ["fire", 1.0], "pillar": ["fire", 1.6], "beam": ["jet", 0.8], "wisp": ["wisp", 0.8],
	"void": ["void", 1.5], "ray": ["void", 1.8], "blood": ["blood", 1.6],
	"shard": ["ice", 1.6], "shardFrost": ["ice", 1.6], "shardObs": ["ice", 1.6], "shardStar": ["ice", 1.6], "zap": ["zap", 1.1], "sky": ["zap", 2.0], "chain": ["steam", 1.4], "trap": ["steam", 1.1], "kraken": ["water", 1.5]}
const NEAR2 := 75.0 * 75.0       # further from the eye than this: the flash alone
const FAR2 := 150.0 * 150.0      # and beyond this nothing
static var count := 0            # muzzles drawn so far (tests/muzzle_test.gd)

## p = the muzzle, d = down the barrel (unit), s = how big, tint = the tower's own glow [r, g, b] or null, own = he fired it himself
static func fire(kind: String, p: Vector3, d: Vector3, s := 1.0, tint: Variant = null, own := false) -> void:
	var F := KsU.node("FX")
	if F == null: return
	var L: Array = LOOK.get(kind, LOOK.bullet)
	var d2: float = (p - (F._cam_pos() as Vector3)).length_squared()
	if d2 > FAR2: return
	count += 1
	s *= float(L[1])
	var full: bool = own or (d2 < NEAR2 and _turn(F.now) and F.spend(3.0 + 2.0 * s))
	if own: F.pri += 1
	match str(L[0]):
		"powder": _powder(F, p, d, s, full, own)
		"cannon": _cannon(F, p, d, s, full, own)
		"rocket": _rocket(F, p, d, s, full, own)
		"string": _string(F, p, d, s, full, tint)
		"spirit": _spirit(F, p, d, s, full, tint)
		"fire": _fire(F, p, d, s, full, own)
		"jet": _jet(F, p, d, s)
		"wisp": _wisp(F, p, s, tint)
		"void": _void(F, p, d, s, full)
		"blood": _blood(F, p, d, s, full)
		"ice": _ice(F, p, d, s, full, kind)
		"zap": _zap(F, p, d, s, full)
		"water": _water(F, p, d, s, full)
		"steam": _steam(F, p, d, s, full)
	if own: F.pri -= 1

## automatic shots share FULL whole effects a second (ten towers in a surge fire sixty): the rest get the flash alone
const FULL := 9.0
static var _tk := 4.0; static var _tt := 0.0
static func _turn(now: float) -> bool:
	_tk = minf(4.0, _tk + maxf(0.0, now - _tt) * FULL); _tt = now
	if _tk < 1.0: return false
	_tk -= 1.0; return true

static func _side(d: Vector3) -> Vector3:
	var u := d.cross(Vector3.UP)
	return u.normalized() if u.length_squared() > 1e-4 else Vector3.RIGHT

## a tongue of flame thrown along v (m/s), centred at p
static func _tongue(F: Node, p: Vector3, v: Vector3, size: float, life: float, c: Array, c2: Array, drag := 6.0) -> void:
	F.flame.add(p.x, p.y, p.z, v.x, v.y, v.z, life, size, size * 0.8, c, 0.95, c2, -0.6, drag, 0.045, randf() * TAU, 0, 0)

static func _smoke(F: Node, p: Vector3, v: Vector3, s0: float, s1: float, life: float, c: Array, a: float, hot: Variant = null, drag := 3.0) -> void:
	F.alpha.add(p.x, p.y, p.z, v.x, v.y, v.z, life, s0, s1, hot if hot != null else c, a, c, -0.5, drag, 0, randf() * 6, (randf() - 0.5) * 1.2, 0.03)

## sparks thrown down the barrel's line in a cone
static func _spray(F: Node, p: Vector3, d: Vector3, n: int, v: float, cone: float, c: Array, life: float, size: float, grav := 9.0) -> void:
	for i in n:
		var q := (d + Vector3(randf() - 0.5, randf() - 0.4, randf() - 0.5) * cone).normalized() * v * (0.4 + randf() * 0.9)
		F.spk.add(p.x, p.y, p.z, q.x, q.y, q.z, life * (0.6 + randf() * 0.7), size, size * 0.3, c, 1, [c[0] * 0.7, c[1] * 0.3, c[2] * 0.12], grav, 2.6, 0.06)

const HOT := [5.2, 3.3, 1.3]
const AMBER := [1.35, 1.0, 0.66]
const EMBER := [0.95, 0.32, 0.08]
const SMOKE := [0.56, 0.54, 0.52]

## black powder behind a ball: a white heart, one long tongue, a curl of pale smoke rolled off to the side
static func _powder(F: Node, p: Vector3, d: Vector3, s: float, full: bool, own: bool) -> void:
	F.light(p.x, p.y, p.z, 2.4 + 1.6 * s, HOT, 0.08, 0.95)
	F.star.add(p.x + d.x * 0.1, p.y + d.y * 0.1, p.z + d.z * 0.1, 0, 0, 0, 0.05, 0.8 * s, 0.45 * s, HOT, 0.9, HOT, 0, 0, 0, randf() * 1.5)
	_tongue(F, p + d * 0.42 * s, d * 7.0 * s, 0.85 * s, 0.1 + 0.02 * s, AMBER, EMBER)
	if not full: return
	var u := _side(d)
	for k: float in [1.0, -1.0]: _tongue(F, p + (d * 0.18 + u * 0.16 * k) * s, (d * 0.7 + u * k) * 3.4 * s, 0.42 * s, 0.08, AMBER, EMBER)
	_spray(F, p, d, roundi(3 + 3 * s), 13.0 + 3.0 * s, 0.3, HOT, 0.2, 0.09 + 0.02 * s)
	var a := 0.2 if own else 0.32
	for i in (1 if s < 1.0 else 3):
		var v := d * (3.6 - i * 1.0) * s + u * (randf() - 0.5) * 1.6 + Vector3(0, 0.7, 0)
		_smoke(F, p + d * (0.35 + 0.2 * i) * s, v, 0.24 * s, (0.7 + 0.2 * i) * s, 0.55 + 0.25 * s, SMOKE, a)

## A gun he looks along while he aims (an automaton's rotary gun, musket, long gun): the mouth is an arm's length from his eye, so the fire must stay AT the mouth and
## below the crosshair. A small hot fireball that jumps round the barrels, short tongues torn out of it, sparks running down the line; the light on all around is
## what makes it big. The smoke is thin, thrown to the sides, and never more than PUFFS a second however fast the gun turns: at 22 shots a second the ordinary
## flash and its smoke (FX.muzzle) stood before his eye as one white ball (Noah's picture of Jan 1, 2027). Test: tests/pilot_fire_view.gd
const PUFFS := 9.0
static var _pt := 0.0; static var _pk := 1.0
static func sighted(p: Vector3, d: Vector3, s := 1.0) -> void:
	var F := KsU.node("FX")
	if F == null: return
	F.pri += 1
	var u := _side(d); var w := u.cross(d)
	F.light(p.x, p.y, p.z, 2.6 + 1.6 * s, HOT, 0.08, 0.95)
	var a := randf() * TAU; var q := p + d * 0.1 + (u * cos(a) + w * (sin(a) - 0.3)) * 0.06 * s
	F.star.add(q.x, q.y, q.z, 0, 0, 0, 0.06, 0.5 * s, 0.26 * s, HOT, 0.85, HOT, 0, 0, 0, randf() * 1.5)
	# a ball of fire round the mouth, and two torn tongues wherever they please but up at the crosshair (an even pair to the sides is a cross, see _cannon)
	_smoke(F, q, d * 3.0 * s + u * (randf() - 0.5) * s, 0.34 * s, (0.56 + 0.16 * randf()) * s, 0.075, [0.9, 0.34, 0.1], 0.85, [4.6, 2.3 + randf() * 0.8, 0.6])
	for k in 2:
		var b := -0.45 + randf() * (PI + 0.9); var o := u * cos(b) - w * sin(b); var z := 0.5 + randf() * 0.6
		_tongue(F, q + o * 0.14 * s, (o * 2.0 + d * 1.5) * s * z, 0.32 * s * z, 0.06, AMBER, EMBER)
	_spray(F, q, d, 3 + roundi(s), 17.0, 0.3, HOT, 0.14, 0.05 + 0.02 * s)
	_pk = minf(1.0, _pk + maxf(0.0, F.now - _pt) * PUFFS); _pt = F.now
	if _pk >= 1.0:
		_pk -= 1.0
		var side := 1.0 if randf() < 0.5 else -1.0
		_smoke(F, q + (u * side * 0.12 - w * 0.08) * s, u * side * (2.0 + randf()) * s - w * 0.5 + d * 2.5, 0.1 * s, 0.5 * s, 0.38 + 0.1 * s, SMOKE, 0.13)
	F.pri -= 1

## a great gun: a rolling ball of fire that cools to smoke, jets to both sides
static func _cannon(F: Node, p: Vector3, d: Vector3, s: float, full: bool, own: bool) -> void:
	F.light(p.x, p.y, p.z, 4.0 + 2.2 * s, HOT, 0.14, 1.2)
	F.star.add(p.x + d.x * 0.2, p.y + d.y * 0.2, p.z + d.z * 0.2, 0, 0, 0, 0.06, 1.1 * s, 0.6 * s, HOT, 0.9, HOT, 0, 0, 0, randf() * 1.5)
	# (stretched along the way they fly: from the seat right behind the barrel a long one stood on the picture as a pillar)
	if own: _tongue(F, p + d * 1.1 * s, d * 9.0, 0.8 * s, 0.12, AMBER, EMBER)
	else: _tongue(F, p + d * 0.6 * s, d * 8.0 * s, 1.15 * s, 0.17, AMBER, EMBER)
	for i in (4 if full else 1):   # the smoke it leaves: warm and dark, one bank that hangs together before the muzzle
		_smoke(F, p + d * (0.3 + 0.24 * i) * s + Vector3(0, 0.06 * i * s, 0), d * (3.4 - 0.5 * i) * s + _side(d) * (randf() - 0.5) * 0.9 * s + Vector3(0, 0.7, 0), 0.42 * s, (1.2 - 0.08 * i) * s, (0.55 if own else 0.95) + 0.22 * s, [0.2, 0.188, 0.172], 0.4 if own else 0.62, null, 8.0)
	for i in (3 if full else 0):   # and the fire in its heart, out within 0.15 s
		_smoke(F, p + d * (0.3 + 0.24 * i) * s, d * (3.4 - 0.5 * i) * s, 0.4 * s, (0.8 - 0.1 * i) * s, 0.24, [0.27, 0.2, 0.16], 0.5 if own else 0.7, [4.4, 1.9, 0.42], 8.0)
	if not full: return
	var u := _side(d)
	# a fireball rolling open round the mouth, a few short tongues tearing out of it. (Two even jets to the sides made a flat cross, arms as wide as the
	# view: Noah's picture of Dec 30, 2026. A flame of this pool is a long teardrop: keep them few, small and uneven here, or they are arms again)
	var w := u.cross(d); var a0 := randf() * TAU
	for i in 7:
		var a := a0 + (i + randf() * 0.8) / 7.0 * TAU; var o := u * cos(a) + w * sin(a); var z := 0.6 + randf() * 0.6
		_smoke(F, p + (d * (0.15 + randf() * 0.5) + o * 0.12) * s, (d * 1.7 + o * 1.15) * 2.2 * s * z, 0.3 * s, (0.62 if own else 0.8) * s * z, 0.18 + randf() * 0.12, [0.3, 0.16, 0.1], 0.72 if own else 0.85, [2.5 + randf() * 1.6, 0.75 + randf() * 0.65, 0.12], 8.0)
		if i % 3 == 0: _tongue(F, p + (d * 0.5 + o * 0.35) * s, (d * 1.4 + o) * 2.0 * s * z, 0.34 * s * z, 0.08 + randf() * 0.05, AMBER, EMBER)
	_spray(F, p, d, roundi(7 + 4 * s), 13.0 + 3.0 * s, 0.55, HOT, 0.4, 0.1 + 0.02 * s, 13.0)

## a rocket leaves its tube: fire out of the front, more smoke than flame, and the back blast
static func _rocket(F: Node, p: Vector3, d: Vector3, s: float, full: bool, own: bool) -> void:
	F.light(p.x, p.y, p.z, 3.4, HOT, 0.12, 0.9)
	_tongue(F, p + d * 0.3 * s, d * 5.0 * s, 0.8 * s, 0.15, AMBER, EMBER)
	if not full: return
	_spray(F, p, d, 6, 9.0, 0.7, HOT, 0.35, 0.09)
	for i in 3: _smoke(F, p + d * 0.25 * i * s, d * (2.6 - i * 0.6) + Vector3(randf() - 0.5, 0.5 + randf() * 0.5, randf() - 0.5), 0.26 * s, 0.85 * s, 0.8 + randf() * 0.3, SMOKE, 0.22 if own else 0.36)
	_smoke(F, p - d * 1.2 * s, -d * 3.5 + Vector3(0, 0.4, 0), 0.24 * s, 0.9 * s, 0.7, SMOKE, 0.26, [3.0, 1.3, 0.35])

## a bowstring slaps home: a pale breath of air thrown after the shaft, fluff off the string, dust off the stock
static func _string(F: Node, p: Vector3, d: Vector3, s: float, full: bool, tint: Variant) -> void:
	var c: Array = [2.6, 2.4, 1.9]
	if tint is Array: c = [1.2 + tint[0] * 0.5, 1.2 + tint[1] * 0.5, 1.0 + tint[2] * 0.5]
	var u := _side(d)
	F.star.add(p.x, p.y, p.z, 0, 0, 0, 0.07, 0.42 * s, 0.2 * s, c, 0.7, c, 0, 0, 0, randf() * 1.5)
	for k: float in [1.0, -1.0]:   # the air it tears open, a V behind the head
		var a := p + d * 0.1 * s + u * 0.07 * k * s; var b := p - d * 0.55 * s + u * 0.42 * k * s
		F.rib.add([a.x, a.y, a.z, b.x, b.y, b.z], 0.022 * s, [c[0] * 0.2, c[1] * 0.2, c[2] * 0.2], 0.09, true, 0)
	if not full: return
	_spray(F, p, d, roundi(3 + 2 * s), 9.0, 0.35, c, 0.18, 0.06 + 0.02 * s, 4.0)
	for i in roundi(1 + s): _smoke(F, p - d * 0.3 * s, d * (2.2 + randf()) * s + u * (randf() - 0.5) * 2.0 + Vector3(0, 0.3, 0), 0.14 * s, 0.5 * s, 0.4 + 0.12 * s, [0.72, 0.66, 0.55], 0.26)
	for i in 2:   # fluff and splinters off the rest
		F.chunks.add(p.x, p.y, p.z, d.x * 2.0 + (randf() - 0.5) * 2.4, 1.4 + randf() * 1.4, d.z * 2.0 + (randf() - 0.5) * 2.4, 0.03 + randf() * 0.03 * s, [0.55, 0.42, 0.26], 0.7, 14)

## a spirit orb is breathed out: light gathers from all round, then a ring of small flames opens behind it
static func _spirit(F: Node, p: Vector3, d: Vector3, s: float, full: bool, tint: Variant) -> void:
	var c: Array = tint if tint is Array else [0.7, 3.0, 2.5]
	F.light(p.x, p.y, p.z, 2.6 + s, c, 0.14, 0.9)
	F.star.add(p.x, p.y, p.z, 0, 0, 0, 0.12, 0.95 * s, 0.25 * s, c, 0.9, c, 0, 0, 0, randf() * 1.5, 2.0)
	if not full: return
	var u := _side(d); var w := u.cross(d)
	for i in 8:
		var a := (i + randf() * 0.5) / 8.0 * TAU; var o := u * cos(a) + w * sin(a); var v := o * (2.6 + randf()) * s + d * 2.4
		F.add.add(p.x + o.x * 0.12, p.y + o.y * 0.12, p.z + o.z * 0.12, v.x, v.y, v.z, 0.36 + randf() * 0.16, 0.2 * s, 0.04, c, 0.95, null, -0.4, 3.4)
	for i in 3: F.lick_c(p.x + (randf() - 0.5) * 0.3 * s, p.y - 0.1, p.z + (randf() - 0.5) * 0.3 * s, 0.42 * s, 0.3, [minf(c[0], 0.9) * 0.6, c[1] * 0.9, c[2] * 0.9])
	_smoke(F, p, d * 1.6 + Vector3(0, 0.4, 0), 0.2 * s, 0.7 * s, 0.5, [minf(0.9, c[0] * 0.25 + 0.2), minf(1.0, c[1] * 0.25 + 0.2), minf(1.0, c[2] * 0.25 + 0.2)], 0.24)

## fire flung out of a brazier: tongues licking after it, embers, one dark curl
static func _fire(F: Node, p: Vector3, d: Vector3, s: float, full: bool, own: bool) -> void:
	F.light(p.x, p.y, p.z, 3.2 + s, [4.4, 1.9, 0.5], 0.16, 1.0)
	_tongue(F, p + d * 0.3 * s, d * 5.0 * s, 0.95 * s, 0.22, AMBER, EMBER, 4.0)
	if not full: return
	for i in 4: F.lick(p.x + (randf() - 0.5) * 0.5 * s, p.y + (randf() - 0.5) * 0.2, p.z + (randf() - 0.5) * 0.5 * s, (0.5 + randf() * 0.3) * s, 0.32 + randf() * 0.14, 1.0, d.x * 2.0, 0.4, d.z * 2.0)
	_spray(F, p, d, roundi(5 + 3 * s), 6.5, 1.0, [4.2, 1.9, 0.5], 0.6, 0.08, 1.5)
	_smoke(F, p + d * 0.3 * s, d * 1.8 + Vector3(0, 1.1, 0), 0.24 * s, 0.8 * s, 0.7, [0.17, 0.15, 0.14], 0.24 if own else 0.34, [3.4, 1.2, 0.25])

## the mouth a steady beam pours from: one short tongue forward and a few sparks, again and again
static func _jet(F: Node, p: Vector3, d: Vector3, s: float) -> void:
	F.light(p.x, p.y, p.z, 2.6 + s, [4.4, 1.9, 0.5], 0.12, 0.9)
	_tongue(F, p + d * 0.3 * s, d * 5.5 * s, 0.7 * s, 0.13, AMBER, EMBER)
	_spray(F, p, d, 2, 8.0, 0.6, [4.2, 1.9, 0.5], 0.3, 0.07, 6.0)

## a fox-fire darts off: a pop of its own flame where it hung
static func _wisp(F: Node, p: Vector3, s: float, tint: Variant) -> void:
	var c: Array = tint if tint is Array else [0.35, 1.5, 7]
	F.light(p.x, p.y, p.z, 2.4, c, 0.14, 0.7)
	F.star.add(p.x, p.y, p.z, 0, 0, 0, 0.12, 0.8 * s, 0.2 * s, c, 0.8, c, 0, 0, 0, randf() * 1.5, 2.0)
	for i in 5:
		var a := (i + randf() * 0.5) / 5.0 * TAU
		F.add.add(p.x, p.y, p.z, cos(a) * 2.6, 0.6 + randf(), sin(a) * 2.6, 0.36, 0.17 * s, 0.04, c, 0.9, null, -0.4, 3.0)

## the void is drawn in, then lets go: motes race to the mouth, a dark billow edged with violet rolls out
static func _void(F: Node, p: Vector3, d: Vector3, s: float, full: bool) -> void:
	var c := [1.9, 0.45, 3.6]
	F.light(p.x, p.y, p.z, 2.8 + s, c, 0.14, 0.9)
	F.star.add(p.x, p.y, p.z, 0, 0, 0, 0.12, 1.0 * s, 0.25 * s, c, 0.95, c, 0, 0, 0, randf() * 1.5, -3.0)
	_smoke(F, p + d * 0.15 * s, d * 3.2 * s, 0.26 * s, 0.75 * s, 0.42, [0.06, 0.015, 0.12], 0.5, [2.2, 0.4, 4.2])
	if not full: return
	var u := _side(d); var w := u.cross(d)
	for i in 9:
		var a := (i + randf() * 0.6) / 9.0 * TAU; var o := (u * cos(a) + w * sin(a)) * (0.75 + randf() * 0.35) * s - d * 0.2
		F.spk.add(p.x + o.x, p.y + o.y, p.z + o.z, -o.x * 6.5, -o.y * 6.5, -o.z * 6.5, 0.15, 0.12, 0.04, c, 1, [0.8, 0.1, 1.6], 0, 0, 0.06)
	for i in 4:
		var v := (d * 1.4 + Vector3(randf() - 0.5, randf() - 0.4, randf() - 0.5)) * 2.6
		_tongue(F, p + d * 0.2 * s, v, 0.36 * s, 0.26, [0.75, 0.22, 1.7], [0.2, 0.04, 0.5], 4.0)

## the altar spits: a sheet of drops along the shot, a red breath behind it
static func _blood(F: Node, p: Vector3, d: Vector3, s: float, full: bool) -> void:
	var c := [3.4, 0.2, 0.24]
	F.light(p.x, p.y, p.z, 2.6, c, 0.12, 0.8)
	F.star.add(p.x, p.y, p.z, 0, 0, 0, 0.1, 0.75 * s, 0.25 * s, c, 0.9, c, 0, 0, 0, randf() * 1.5)
	_smoke(F, p + d * 0.2 * s, d * 3.0 * s, 0.24 * s, 0.7 * s, 0.4, [0.36, 0.015, 0.03], 0.42)
	if not full: return
	for i in roundi(7 + 3 * s):
		var v := (d + Vector3(randf() - 0.5, randf() - 0.3, randf() - 0.5) * 0.75) * (3.0 + randf() * 5.0)
		F.ink.add(p.x, p.y, p.z, v.x, v.y + 1.0, v.z, 0.5 + randf() * 0.2, (0.1 + randf() * 0.1) * s, 0.04, [0.46, 0.012, 0.022], 0.95, [0.22, 0.005, 0.01], 13, 0.6, 0.03, randf() * 6)
	_spray(F, p, d, 4, 7.0, 0.6, c, 0.3, 0.09)

## the wheel looses its blades: cold sparks off the steel and a gust of white air hanging in front of it (black and gold blades keep their own colour)
static func _ice(F: Node, p: Vector3, d: Vector3, s: float, full: bool, kind: String) -> void:
	var c: Array = [3.4, 0.8, 0.4] if kind == "shardObs" else [4.2, 3.4, 1.4] if kind == "shardStar" else [1.6, 3.0, 4.2]
	var m: Array = [0.2, 0.16, 0.17] if kind == "shardObs" else [0.95, 0.88, 0.66] if kind == "shardStar" else [0.78, 0.9, 1.0]
	F.light(p.x, p.y, p.z, 2.8, c, 0.1, 0.8)
	F.star.add(p.x, p.y, p.z, 0, 0, 0, 0.09, 1.0 * s, 0.3 * s, c, 0.9, c, 0, 0, 0, randf() * 1.5)
	_smoke(F, p + d * 0.25 * s, d * 4.0 * s, 0.24 * s, 0.85 * s, 0.5, m, 0.36)
	if not full: return
	var u := _side(d)
	for k: float in [1.0, -1.0]: _smoke(F, p + d * 0.1, (d + u * k * 0.7) * 2.6 * s, 0.18 * s, 0.65 * s, 0.6, m, 0.24)
	_spray(F, p, d, roundi(6 + 3 * s), 11.0, 0.7, c, 0.3, 0.1)
	for i in 4: F.chunks.add(p.x, p.y, p.z, d.x * 4 + (randf() - 0.5) * 3, 1.2 + randf() * 2, d.z * 4 + (randf() - 0.5) * 3, 0.035 + randf() * 0.04, [m[0] * 0.9, m[1] * 0.9, m[2] * 0.95], 0.8, 15)

## the spark gap lets go
static func _zap(F: Node, p: Vector3, d: Vector3, s: float, full: bool) -> void:
	var c := [1.8, 2.9, 4.8]
	F.light(p.x, p.y, p.z, 3.4 + 1.4 * s, c, 0.13, 1.1)
	F.star.add(p.x, p.y, p.z, 0, 0, 0, 0.09, 1.15 * s, 0.4 * s, c, 1, c, 0, 0, 0, randf() * 1.5, 3.0)
	if not full: return
	F.crackle(p.x, p.y, p.z, [1.6, 2.6, 4.2], 3, 0.8 * s, 0.1)
	_spray(F, p, d, roundi(6 + 4 * s), 8.0, 1.5, c, 0.4, 0.09, 11.0)
	_smoke(F, p + Vector3(0, 0.15, 0), Vector3(0, 1.2, 0) + d * 0.6, 0.16 * s, 0.6 * s, 0.6, [0.5, 0.54, 0.62], 0.2)

## an engine throws its load: steam from both valves and a few sparks off the sprocket
static func _steam(F: Node, p: Vector3, d: Vector3, s: float, full: bool) -> void:
	F.star.add(p.x, p.y, p.z, 0, 0, 0, 0.08, 0.6 * s, 0.2 * s, [3.8, 2.8, 1.5], 0.8, null, 0, 0, 0, randf() * 1.5)
	_spray(F, p, d, 5, 7.0, 0.9, [4.2, 2.8, 1.2], 0.3, 0.08, 14.0)
	if not full: return
	var u := _side(d)
	for k: float in [1.0, -1.0]: _smoke(F, p - d * 0.5 * s + u * 0.25 * k * s, u * k * 2.6 * s + Vector3(0, 0.8, 0), 0.15 * s, 0.7 * s, 0.55, [0.88, 0.88, 0.9], 0.28)

## the Iron Kraken lashes out of the sea: a crown of water bursts round the hooks, drops flung after them, spray hanging in the air
static func _water(F: Node, p: Vector3, d: Vector3, s: float, full: bool) -> void:
	var c := [0.8, 0.93, 1.0]
	F.light(p.x, p.y, p.z, 2.8 + s, [0.7, 2.2, 2.6], 0.14, 0.8)
	F.star.add(p.x, p.y, p.z, 0, 0, 0, 0.08, 0.8 * s, 0.3 * s, [1.6, 3.2, 3.4], 0.8, null, 0, 0, 0, randf() * 1.5)
	_smoke(F, p + d * 0.2 * s, d * 3.0 * s + Vector3(0, 0.8, 0), 0.35 * s, 1.0 * s, 0.5, [0.8, 0.94, 1.0], 0.42, null, 5.0)
	if not full: return
	var u := _side(d); var w := u.cross(d)
	for i in 6:   # the crown: thin threads curling open round the shot
		var a := (i + randf() * 0.6) / 6.0 * TAU; var o := u * cos(a) + w * sin(a); var L := (0.4 + randf() * 0.35) * s; var P: Array = []
		for j in 6:
			var t := j / 5.0; var q := p + o * (0.15 + 0.75 * t) * L + d * (1.5 * t - 0.7 * t * t) * L + Vector3(0, -0.35 * t * t * L, 0)
			P.append_array([q.x, q.y, q.z])
		F.rib.add(P, 0.026 * s, [0.4, 0.55, 0.6], 0.12 + 0.06 * randf(), 2, 0)
	for i in roundi(26 + 8 * s):
		var v := (d * 1.1 + (u * (randf() - 0.5) + w * (randf() - 0.5)) * 1.7) * (3.0 + randf() * 5.0) + Vector3(0, 1.6, 0)
		F.drop.add(p.x, p.y, p.z, v.x, v.y, v.z, 0.55 + randf() * 0.25, (0.05 + randf() * randf() * 0.13) * s, 0.03, c, 0.95, null, 13, 0.4, 0.09)
	for i in 4: _smoke(F, p + d * 0.2 * i * s, d * (4.5 - i) * s + u * (randf() - 0.5) * 2.0 + Vector3(0, 0.6, 0), 0.35 * s, 1.05 * s, 0.55, [0.84, 0.95, 1.0], 0.4, null, 5.0)
