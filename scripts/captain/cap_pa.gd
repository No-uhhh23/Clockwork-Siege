class_name CapPA
extends RefCounted
## V6.2 PA (batch 34-51): piloting an automaton that carries a gun, a bow, stars or spells, the captain WORKS it: LMB fires (at the
## barracks' fire rate), RMB aims, R looses the weapon's special (Volley, the sniper's stunning shot, the rail's charged beam, the
## minigun's storm, the rocket Salvo, the arrow rain, the giant star, the spirit burst, the meteor, the storm bolts, the void).
## The weapon data is data/auto_arms.json; the poses data/pa_pose.json (tp = working it, <fam>C = carried at ease).

var C
var A: Dictionary = {}     # the AUTO_ARMS entry (null-ish when the automaton is a melee one)
var aimK := 0.0
var spin := 0.0
var spinA := 0.0
var fireT := 0.0
var relT := -9.0
var spCD := 0.0
var spT := -9.0
var stormT := 0.0
var shotN := 0
var castN := 0
var loaded := true    # the rocket tube holds its next rocket
var starIn := true    # a star in the thrower's hand
var bowSt := { hand = false, arrow = false }
var _px := {}         # PX: the parts PA animates (props named PX.<k> in the pilot GLB), keyed on the rig's root
var _px_root: Node = null
var tp := CapPose.new()
var cy := CapPose.new()
var _later := []   # [t, Callable]

func _init(captain) -> void:
	C = captain

func on() -> bool: return C.pilot != null and not A.is_empty()

func reset() -> void:
	A = {}
	if C.pilot != null:
		var all: Dictionary = KsData.table("auto_arms")
		var a: Dictionary = all.get(C.pilot.arms, {})
		if not a.is_empty() and not a.get("melee", false): A = a
	aimK = 0.0; spin = 0.0; fireT = 0.2; loaded = true; starIn = true; relT = -9.0; spCD = 0.0; spT = -9.0; stormT = 0.0; _later.clear()

## the piloted weapon's rate x the barracks' own rate (V6.2 batch 36)
func rk() -> float:
	var t = C.pilot.t if C.pilot != null else null
	return maxf(0.2, float(t.call("rate_mul"))) if t is Object and t.has_method("rate_mul") else 1.0
func per() -> float: return 1.0 / maxf(0.2, float(A.rate) * rk() * (2.0 if stormT > 0.0 else 1.0))

func _after(d: float, f: Callable) -> void:
	if d <= 0.0: f.call()
	else: _later.append([C.sim_t + d, f])

# ---------------------------------------------------------------- input, from Captain.update_control
func update(dt: float, rdt: float) -> void:
	if A.is_empty(): return
	var i := 0
	while i < _later.size():
		if C.sim_t >= _later[i][0]:
			var f: Callable = _later[i][1]
			_later.remove_at(i)
			f.call()
		else: i += 1
	var want: bool = C.inp.atk and C.ctl and not (C.act != null and C.act.kind == "dodge")
	var sp: float = float(A.get("spin", 0.0))
	fireT = maxf((-0.2 if sp > 0.0 else -minf(dt, 0.2)) if want else 0.0, fireT - dt)
	spCD = maxf(0.0, spCD - dt)
	if stormT > 0.0: stormT -= dt
	aimK = C.damp(aimK, 1.0 if C.inp.aim and C.ctl else 0.0, 10.0, rdt)
	if sp > 0.0: spin = clampf(spin + dt * (1.0 / sp if want or stormT > 0.0 else -0.9), 0.0, 1.0)
	spinA += (spin if sp > 0.0 else 0.0) * dt * 42.0
	if sp > 0.0:   # batch 35: the rotary gun's voice, a little deeper than his own minigun
		var S: Node = C._n("Sfx")
		if S and S.has_method("mini_drive"): S.mini_drive("auto", spin, (want or stormT > 0.0) and spin > 0.55, dt, true)
	if want or aimK > 0.5:
		C.yaw = Captain.ang_approach(C.yaw, C.cam_yaw, dt * (22.0 if aimK > 0.5 else 12.0)); C.combat_t = C.sim_t
	var n := 0
	while n < (4 if sp > 0.0 else 1) and (want or stormT > 0.0) and fireT <= 0.0 and (sp <= 0.0 or spin > 0.55):
		fire(); n += 1

# ---------------------------------------------------------------- where a shot leaves (world)
func muzzle(hand := "") -> Vector3:
	var R = C.rig
	var fam: String = A.get("fam", "gun")
	if fam == "cast" or fam == "chain": return R.to_world(R.skel.get_bone_global_pose(R.arms["L" if hand == "L" else "R"].hand) * BALL)
	if fam == "throw": return R.to_world(R.skel.get_bone_global_pose(R.arms.R.hand) * Vector3(0, -0.1, 0.06))
	var X := PX()
	if fam == "bow" and X.has("arrow") and X.has("bow"):
		var ar: Node3D = X.arrow
		return R.to_world(ar.transform * Vector3(0, 0, -float(X.bow.arrowL) - 0.05))
	var mz: Array = A.get("mz", [0, 1, 0])
	return R.to_world(R.weapon.transform * Vector3(mz[0], mz[1], mz[2]))

## the guns, rails, bows and spells go to the crosshair exactly; only the rockets and thrown stars pick a foe
func aim_at() -> Dictionary:
	var a: Dictionary = C.arms.aim_point(C, float(A.get("range", 60)))
	return { p = a.p, e = a.hit }

func _cb() -> Node: return C._n("Combat")

## where the eye sits while he aims the automaton's weapon (V6.2 batch 39/48): just over the barrel and ahead of its body; beside a rocket tube;
## behind a bow, the bow at the right; before its face when the hands do the work. It keeps to the body's own steps, not to every kick of the gun.
var _so := Vector3.ZERO     # the weapon from his feet, in the view's own turn (x right, z ahead)
var _so_t := -9.0
const EYE := { gun = Vector3(-0.04, 0.3, 0.3), mini = Vector3(-0.04, 0.42, 0.24), rocket = Vector3(-0.36, 0.22, 0.08), bow = Vector3(-0.28, 0.4, -0.3) }
func sight(rdt: float) -> Vector3:
	var fam: String = A.get("fam", "gun")
	var k: float = C.S()
	var cp := cos(C.cam_pitch)
	var f := Vector3(sin(C.cam_yaw) * cp, sin(C.cam_pitch), cos(C.cam_yaw) * cp)
	var r := Vector3(-cos(C.cam_yaw), 0, sin(C.cam_yaw))
	var at := Vector3(C.x, C.y, C.z)
	var ey: Vector3
	if EYE.has(fam):
		var w: Vector3 = C.rig.weapon.global_position - at
		var fl := Vector3(sin(C.cam_yaw), 0, cos(C.cam_yaw))
		var o := Vector3(w.dot(r), w.y, w.dot(fl))
		_so = o if aimK < 0.05 or C.sim_t - _so_t > 0.3 else _so.lerp(o, 1.0 - exp(-10.0 * rdt))
		_so_t = C.sim_t
		var e: Vector3 = EYE[fam] * k
		ey = at + r * (_so.x + e.x) + Vector3(0, _so.y + e.y, 0) + fl * _so.z + f * e.z
	else: ey = at + Vector3(0, Captain.FP_EYE * k, 0) + Vector3(sin(C.cam_yaw), 0, cos(C.cam_yaw)) * (0.3 if fam == "throw" else 0.1) * k
	ey.y = maxf(ey.y, C.ground_y(ey.x, ey.z) + 0.6)
	return ey

# ---------------------------------------------------------------- how a machine's blade looks as it strikes (until Jan 1 a pale fan and a flat white ring)
## the line its edge leaves: the same fine stroke of light as his own blades', as much heavier as it is bigger. Swords gold, spears ice-blue
func line(TL: CapTipLine, heavy: bool) -> void:
	TL.life = 0.44 if heavy else 0.34; TL.w = (0.05 if heavy else 0.038) * C.S(); TL.form = 1 if C.rig.w.get("pole", false) else 2; TL.peel = 0.4 * C.S()

## steam out of the two valves on its back as it puts its weight into a blow: thin, sideways and gone at once, never before its head or the foes
func vent(n: int) -> void:
	var k: float = C.S(); var c := cos(C.yaw); var s := sin(C.yaw)
	for i in n:
		for sd in [-1.0, 1.0]:
			var v := 5.0 + randf() * 3.0
			C.fxa(&"alpha", [C.x - s * 0.34 * k + c * sd * 0.3 * k, C.y + 1.2 * k, C.z - c * 0.34 * k - s * sd * 0.3 * k, c * sd * v - s * 2.0, 1.2 + randf(), -s * sd * v - c * 2.0,
				0.34 + 0.16 * randf(), 0.16, 0.7 + 0.3 * randf(), [0.92, 0.92, 0.95], 0.3, null, -0.4, 4.5, 0.0, randf() * 6.0, 0.6])

## its weight comes down: the earth splits red-hot, stone stands up out of it in a ring, clods and dust fly
func landed(cx: float, gy: float, cz: float, r: float) -> void:
	C.fx("ring", [cx, gy + 0.15, cz, r, [2.4, 1.1, 0.4], 0.32, 0.8])
	C.fx("dir_sparks", [cx, gy + 0.25, cz, 0.0, 1.0, 0.0, 18, 11, [4.0, 2.2, 0.8], 0.45, 0.1])
	if C.ground_splash(cx, cz, 1.0): return
	C.art._dust_out(cx, gy, cz, 12, r * 0.4, 8.0, 1.0)
	for i in 14: C.fxa(&"chunks", [cx + (randf() - 0.5) * 2.4, gy + 0.2, cz + (randf() - 0.5) * 2.4, (randf() - 0.5) * 10.0, 6.0 + randf() * 6.0, (randf() - 0.5) * 10.0, 0.1 + randf() * 0.18, [0.4, 0.33, 0.25], 1.3, 12])
	if C.rocks == null or not C.world_built(): return
	C.rocks.add_crack(cx, cz, r * 0.85, 0.8)
	var n := 7 + roundi(r)
	for i in n:
		var a := (i + randf() * 0.6) / n * TAU; var q := r * (0.5 + 0.2 * randf())
		C.rocks.add_rock(cx + cos(a) * q, cz + sin(a) * q, 0.6 + 0.35 * randf(), 0.02 + randf() * 0.08)

# ---------------------------------------------------------------- one shot
func fire(k := 1.0, extra := {}) -> void:
	var sp: float = float(A.get("spin", 0.0))
	var rate: float = float(A.rate) * rk() * (2.0 if stormT > 0.0 else 1.0) * ((0.3 + 0.7 * spin) if sp > 0.0 else 1.0)
	fireT += 1.0 / rate
	relT = C.sim_t; shotN += 1
	var fam: String = A.get("fam", "gun")
	if fam == "cast": castN += 1
	if fam == "rocket": loaded = false
	if fam == "throw": starIn = false
	var dmg: float = C.dmg_base * C.dmg_mul() / rk() * float(A.dmg) * k * (CapArms.AIM_BONUS if aimK > 0.5 else 1.0)
	var delay := 0.14 if fam == "throw" else (0.07 if fam == "cast" else (0.06 if fam == "chain" else 0.0))
	var hand := ("R" if castN % 2 else "L") if fam == "cast" else ""
	_after(delay, func(): _go(dmg, hand, extra))

func _go(dmg: float, hand: String, E: Dictionary) -> void:
	if not on(): return
	var src = C.strike_src()
	var m := muzzle(hand)
	var t := aim_at()
	var tp_: Vector3 = t.p
	var d := Vector3(tp_.x - m.x, 0, tp_.z - m.z)
	var dl := maxf(d.length(), 1.0)
	var fx := d.x / dl
	var fz := d.z / dl
	var fy := (tp_.y - m.y) / dl * (1.0 - aimK)   # the flash leaves the way the barrel points
	var Cb := _cb()
	var kind: String = A.get("kind", "bullet")
	var fam: String = A.get("fam", "gun")
	if kind == "rail":
		if Cb and Cb.has_method("ray"): Cb.ray(src, m.x, m.y, m.z, tp_.x - m.x, tp_.z - m.z, float(A.range) + 2.0, float(A.get("w", 0.6)) * float(E.get("w", 1.0)), dmg, "pierce", E.get("st", {}), null, A.get("col", [1, 2, 3]), { y = tp_.y, d = dl, rings = 1.1 if E.get("w") else 0.6 })
		else: _fire_shot({ kind = "bullet", x = m.x, y = m.y, z = m.z, tx = tp_.x, ty = tp_.y, tz = tp_.z, speed = 300.0, pierce = 99, dmg = dmg, dtype = "pierce", src = src, range = float(A.range) + 4.0, manual = true })
		var col: Array = A.get("col", [1, 2, 3])
		C.fx("glow", [m.x + fx * 0.5, m.y, m.z + fz * 0.5, 1.4 if E.get("w") else 0.6, col.map(func(v): return v * 0.32), 0.1])
		C.fx("muzzle", [m.x, m.y, m.z, fx, fy, fz, 1.0 if E.get("w") else 0.5, [0.6, 1.0, 1.8]])
		C.fx("sparks", [m.x, m.y, m.z, 12 if E.get("w") else 4, 7.0, [1.2, 2, 3.2], 0.3, 0.05])
		C.snd("railShot", { x = C.x, z = C.z, possessed = true, gainK = 1.3 if E.get("w") else 1.0 })
		if E.get("w"): C.snd("boomBig", { x = C.x, z = C.z, possessed = true })
		C.cam_shake(0.35 if E.get("w") else 0.12)
	elif kind == "chain":
		var e0 = t.e
		if e0 != null and Cb and Cb.has_method("chain"): Cb.chain(src, e0, int(A.get("chain", 3)) + int(E.get("n", 0)), dmg, float(A.get("chainR", 6.0)), 0.85, "magic", E.get("st", {}), {}, true)
		elif e0 != null: C._damage_kind(e0, dmg, "magic")
		else: C.for_foes(tp_.x, tp_.z, 2.5, func(e): if C.ev(e, "alive", true): C._damage_kind(e, dmg * 0.6, "magic"))
		var gl: Array = A.get("glow", [2, 2, 4])
		if e0 != null:
			var ey: float = float(C.ev(e0, "y", 0.0)) + C.ev(e0.def, "center", 0.6) * C.ev(e0, "scale", 1.0)
			C.fx("bolt", [m.x, m.y, m.z, e0.x, ey, e0.z, gl, 0.16, 0.18, 3]); C.fx("glow", [m.x, m.y, m.z, 1.2, gl, 0.15])
		else: C.fx("bolt", [m.x, m.y, m.z, tp_.x, tp_.y, tp_.z, gl, 0.12, 0.14, 2])
		C.snd("zap", { x = C.x, z = C.z, possessed = true })
	elif fam == "throw":
		var n: int = int(A.get("n", 1)) + int(E.get("n", 0))
		var near: Array = C.throws.near_front(float(A.range), n) if C.throws else []
		var yaw0 := atan2(fx, fz)
		for i in n:
			var e = near[i] if i < near.size() else null
			var a := yaw0 + (i - (n - 1) / 2.0) * 0.14
			var tx: float = e.x if e != null else m.x + sin(a) * minf(dl, 30.0)
			var tz: float = e.z if e != null else m.z + cos(a) * minf(dl, 30.0)
			var ty: float = (float(C.ev(e, "y", 0.0)) + C.ev(e.def, "center", 0.6) * C.ev(e, "scale", 1.0)) if e != null else tp_.y
			var homing: bool = e != null and not E.has("pierce")
			_after(i * 0.04, func(): _fire_shot({ kind = "shuriken", scl = E.get("scl", A.get("scl", 1.0)), x = m.x, y = m.y, z = m.z, tx = tx, ty = ty, tz = tz,
				speed = E.get("speed", A.speed), pierce = E.get("pierce", A.get("pierce", 1)), homing = A.get("homing", 0) if homing else 0, target = e if homing else null,
				dmg = dmg, dtype = "pierce", src = src, range = float(A.range) + 4.0, radius = E.get("radius", 0.5), spin_v = float(E.get("spinV", 28)), manual = true, st = { bleed = [dmg * 0.25, 3, 4] } }))
		C.snd("capStar", { x = C.x, z = C.z, possessed = true, big = true })
	else:
		var n: int = int(E.get("n", 1))
		var rx := cos(atan2(fx, fz))
		var rz := -sin(atan2(fx, fz))
		var st := {}
		if A.has("shred"): st.shred = A.shred
		if A.has("burn"): st.burn = [dmg * float(A.burn), 3]
		if A.has("rot"): st.rot = [dmg * float(A.rot), 3, 5]
		st.merge(E.get("st", {}), true)
		for i in n:
			var off: float = (i - (n - 1) / 2.0) * float(E.get("fan", 0.9)) if n > 1 else 0.0
			_fire_shot({ kind = kind, scl = A.get("scl", 1.8 if kind == "bullet" else 1.0), x = m.x, y = m.y, z = m.z, tx = tp_.x + rx * off, ty = tp_.y, tz = tp_.z + rz * off,
				speed = A.speed, pierce = E.get("pierce", A.get("pierce", 1)), dmg = dmg, dtype = A.get("dtype", "blast" if A.has("splash") else "pierce"), src = src,
				range = float(A.range) + 4.0, spread = float(A.get("spread", 0.0)) * (1.0 - aimK * 0.6), homing = A.get("homing", 0) if fam == "rocket" else 0,
				target = t.e if fam == "rocket" and A.get("homing", 0) else null, splash = A.get("splash", 0.0), manual = true, tracer = E.get("tracer", [3, 2.2, 1]) if kind == "bullet" else null,
				trail = "krocket" if kind == "krocket" else A.get("trail"), fx = { rocketBoom = true } if kind == "krocket" else null, st = st })
		if kind == "bullet" and aimK > 0.5: KsMuzzle.sighted(m, (tp_ - m).normalized(), 1.0 if A.get("spin") else 1.7)   # down the sights: nothing may hide the target
		elif kind == "bullet":
			C.fx("muzzle", [m.x + fx * 0.25, m.y + fy * 0.25, m.z + fz * 0.25, fx, fy, fz, 1.0 if A.get("spin") else 3.0])
			if A.get("smoke"): C.fx("smoke", [m.x + fx * 0.8, m.y, m.z + fz * 0.8, 4, 1.1, [0.62, 0.6, 0.56], 0.45, 1.4, 0.7])
		if kind == "krocket":
			C.fx("smoke", [m.x - fx * 1.4, m.y - 0.3, m.z - fz * 1.4, 5, 1.1, [0.55, 0.52, 0.5], 0.4, 1.2, 1.0])
			C.fx("muzzle", [m.x, m.y, m.z, fx, fy, fz, 1.2]); C.fx("glow", [m.x, m.y, m.z, 1.2, [4, 2, 0.8], 0.12])
		if fam == "cast": C.fx("glow", [m.x, m.y, m.z, 1.1, A.get("glow", [2, 2, 4]), 0.14])
		CapSnd.shot(C, A.get("sfx", "shot"), A.get("spin", false), true)

func _fire_shot(shot: Dictionary) -> void:
	shot.from = "pilot"
	var Cb := _cb()
	if Cb and Cb.has_method("fire"): Cb.fire(shot)
	else: Bus.emit("captainShot", shot)

# ---------------------------------------------------------------- R: the weapon's special
func special() -> void:
	var sp: Dictionary = A.get("sp", {})
	if sp.is_empty(): return
	if spCD > 0.0:
		C.snd("deny", {}); C.toast("%s ready in %d s" % [sp.name, ceili(spCD)])
		return
	spCD = float(sp.cd); spT = C.sim_t; C.combat_t = C.sim_t; C.yaw = C.cam_yaw
	var src = C.strike_src()
	var dmg: float = C.dmg_base * C.dmg_mul() * float(A.dmg)
	var id: String = A.get("id", "")
	var m0 := muzzle()
	var aim := aim_at()
	var px: float = aim.p.x
	var pz: float = aim.p.z
	var gy: float = C.ground_y(px, pz)
	C.note("[ico=%s][b]%s[/b]" % [A.get("ico", "yari"), sp.name])
	var Cb := _cb()
	match id:
		"musket":
			fireT = 0.0; fire(1.0, { n = 5, fan = 1.6 })
			Bus.emit("squadVolley", C.cmd)   # (heard by nobody: no form in play carries the musket)
			C.snd("volley", { possessed = true })
		"sniper":
			fireT = 0.0; fire(4.0, { pierce = 99, st = { stun = [1, 1.2] }, tracer = [5, 4, 2] })
			C.snd("boomBig", { possessed = true, x = C.x, z = C.z })
		"rail":
			fireT = 0.0
			C.fx("glow", [m0.x, m0.y, m0.z, 3.0, A.get("col", [1, 2, 3]), 0.45])
			_after(0.35, func(): fire(3.5, { w = 3.0, st = { stunAll = 1.2 } }))
			C.snd("chargeStart", { possessed = true })
		"minigun":
			stormT = 3.0; spin = 1.0
			C.fx("steam", [C.x, C.y + 3.4, C.z, 4.0])
			C.snd("chargeStart", { possessed = true })
		"rocket":
			for i in 7:
				_after(i * 0.1, func():
					var m := muzzle()
					var e = _strong_near(px, pz, 11.0)
					var a := randf() * TAU
					var r := randf() * 6.0
					_fire_shot({ kind = "krocket", scl = 0.6, x = m.x, y = m.y, z = m.z, tx = e.x if e != null else px + cos(a) * r, ty = (float(C.ev(e, "y", 0.0)) + 1.0) if e != null else gy,
						tz = e.z if e != null else pz + sin(a) * r, speed = 46.0, dmg = dmg * 0.85, dtype = "blast", src = src, range = float(A.range) + 10.0, splash = 3.8, splash_frac = 1.0,
						homing = 3 if e != null else 0, target = e, trail = "krocket", fx = { rocketBoom = true }, manual = true, wob = 0.6 })
					C.fx("glow", [m.x, m.y, m.z, 1.4, [4, 2, 0.8], 0.12])
					C.snd("rocketLaunch", { x = C.x, z = C.z, possessed = true }))
			relT = C.sim_t; loaded = false
		"bow":
			var m := muzzle()
			for i in 18:
				_after(i * 0.035, func():
					var a := randf() * TAU
					var r := sqrt(randf()) * 5.5
					var x := px + cos(a) * r
					var z := pz + sin(a) * r
					_fire_shot({ kind = "arrow", scl = 1.8, x = m.x, y = m.y + 0.4, z = m.z, tx = x, ty = C.ground_y(x, z), tz = z, speed = 34.0, arc = 2.2, shell = true, ground = true,
						dmg = dmg * 0.75, dtype = "pierce", src = src, splash = 1.6, splash_frac = 0.6, manual = true }))
			relT = C.sim_t
			C.snd("volley", { possessed = true })
		"shuriken":
			fireT = 0.0; fire(4.0, { n = 1, scl = 7, pierce = 99, radius = 2.4, speed = 34, spinV = 16 })
		"spirit":
			C.for_foes(C.x, C.z, 10.0, func(e):
				if not C.ev(e, "alive", true): return
				C._damage_kind(e, dmg * 3.0, "magic")
				if Cb and Cb.has_method("stun"): Cb.stun(e, 0.6))
			var gl: Array = A.get("glow", [2, 2, 4])
			C.fx("ring", [C.x, C.y + 0.4, C.z, 10.0, gl.map(func(v): return v * 1.4), 0.7]); C.fx("ring", [C.x, C.y + 2.2, C.z, 7.0, gl, 0.5]); C.fx("glow", [C.x, C.y + 3.0, C.z, 6.0, gl, 0.4])
			for i in 24:
				var a := i / 24.0 * TAU
				C.fxa("add", [C.x, C.y + 2.5, C.z, cos(a) * 16.0, 1.0, sin(a) * 16.0, 0.6, 0.6, 0.1, gl, 1.0])
			C.snd("cast", { possessed = true }); C.snd("boomBig", { possessed = true, x = C.x, z = C.z })
		"fire":
			_fire_shot({ kind = "fireball", x = px + 7.0, y = gy + 38.0, z = pz - 5.0, tx = px, ty = gy, tz = pz, shell = true, ground = true, speed = 40.0, arc = 2.5, dmg = dmg * 8.0,
				dtype = "fire", src = src, splash = 5.5, st = { burn = [dmg * 0.6, 4] }, fx = { fireField = { r = 3.6, dur = 4, dps = dmg * 0.5 }, rocketBoom = true }, trail = "fire", scl = 4.5 })
			C.fx("glow", [px, gy + 0.3, pz, 7.0, [4, 1.6, 0.4], 1.1])
			C.snd("fireball", { possessed = true })
		"storm":
			for i in 7:
				_after(0.12 + i * 0.16, func():
					var e = _strong_near(px, pz, 10.0) if i % 2 else Enemies.find(px, pz, 10.0, "close", {"detect": true})   # (V6.2: strongest and nearest in turn)
					var a := randf() * TAU
					var r := randf() * 6.0
					var x: float = e.x if e != null else px + cos(a) * r
					var z: float = e.z if e != null else pz + sin(a) * r
					var y: float = C.ground_y(x, z)
					C.fx("bolt", [x + 1.0, y + 26.0, z, x, y, z, A.get("glow", [2, 2, 4]), 0.32, 0.3, 4]); C.fx("glow", [x, y + 0.5, z, 3.0, A.get("glow", [2, 2, 4]), 0.25])
					C.for_foes(x, z, 2.8, func(f):
						if not C.ev(f, "alive", true): return
						C._damage_kind(f, dmg * 3.0, "magic")
						if Cb and Cb.has_method("stun"): Cb.stun(f, 0.6))
					C.snd("thunder", { possessed = true, x = x, z = z }))
		"void":
			var gl: Array = A.get("glow", [2, 2, 4])
			for i in 30:
				var a := randf() * TAU
				var r := 5.0 + randf() * 3.0
				C.fxa("add", [px + cos(a) * r, gy + 0.5 + randf() * 3.0, pz + sin(a) * r, -cos(a) * r * 1.6, 0.0, -sin(a) * r * 1.6, 0.5, 0.5, 0.05, gl, 1.0])
			C.fx("glow", [px, gy + 1.5, pz, 5.0, gl, 0.6])
			_after(0.42, func():
				C.for_foes(px, pz, 5.5, func(e):
					if not C.ev(e, "alive", true): return
					C._damage_kind(e, dmg * 6.0, "magic")
					if Cb and Cb.has_method("stun"): Cb.stun(e, 0.4))
				C.fx("ring", [px, gy + 0.3, pz, 6.0, A.get("glow", [2, 2, 4]), 0.6]); C.fx("glow", [px, gy + 1.0, pz, 6.0, [4, 3, 6], 0.3])
				C.cam_shake(0.3)
				C.snd("boomBig", { possessed = true, x = px, z = pz }))
			C.snd("voidcast", { possessed = true })
	var K: Node = C._n("Cam")
	if K and K.has_method("shake"): K.shake(0.3)

func _strong_near(x: float, z: float, r: float):
	var best := [-1.0, null]
	C.for_foes(x, z, r, func(e):
		if not C.ev(e, "alive", true): return
		var hp: float = float(C.ev(e, "hp", 0.0))
		if hp > best[0]: best[0] = hp; best[1] = e)
	return best[1]

# ---------------------------------------------------------------- PX: the parts PA animates
## barrels (minigun), loaded + rocketL (rocket tube), root / strA / strB / arrow / quiver (bow), held (stars), rod (musket),
## glow (the casters' hands; _cup turns those). The bow's tips and arrow length are in the pilot's meta (px.bow).
func PX() -> Dictionary:
	var R = C.rig
	if R == null or R.root == null: return {}
	if _px_root == R.root: return _px
	_px = {}; _px_root = R.root
	var gl := []; var sl := []
	for n in R.g.find_children("PX_*", "", true, false):
		var k := String(n.name).substr(3)
		if k.begins_with("sleeve_"): sl.append(n); continue   # (it stays on its forearm)
		var ba = n.get_parent()
		if ba is BoneAttachment3D:   # a prop on a hand: carried by hand in post() (the attachment lagged the solved pose)
			var lt: Transform3D = n.transform
			n.reparent(R.g, false)
			n.set_meta("bone", R.bi.get(ba.bone_name, -1)); n.set_meta("lt", lt)
		if k.begins_with("glow_"):
			gl.append(n)
			if KsBall.HAND.has(A.get("id", "")):   # what burns in his hand is alive: the still model goes
				for mi in n.find_children("*", "MeshInstance3D", true, false): mi.visible = false
				var b := KsBall.in_hand(KsBall.HAND[A.id], 0.07); b.name = "ball"; b.position = BALL - n.get_meta("lt").origin; n.add_child(b)
		else: _px[k] = n
	gl.sort_custom(func(a, b): return String(a.name) < String(b.name))
	if not gl.is_empty(): _px.glow = gl
	if not sl.is_empty(): _px.sleeves = sl
	var pm: Dictionary = R.meta.get("px", {})
	if pm.has("bow"): _px.bow = pm.bow
	return _px

# ---------------------------------------------------------------- the pose (tp = working the weapon, cy = carried at ease)
static func _rot(P: CapPose, x: float, y: float, z: float) -> Vector3: return P.q * Vector3(x, y, z) + P.h
static func _pitch(P: CapPose, a: float) -> void: P.q = Quaternion(Vector3(1, 0, 0), -a) * P.q
static func _eio(t: float) -> float: return t * t * (3.0 - 2.0 * t)
static func _eout(t: float) -> float: return 1.0 - pow(1.0 - t, 3.0)

var track := preload("res://scripts/captain/cap_track.gd").new()
func pose(rdt: float) -> void:
	var fam: String = A.get("fam", "gun")
	var PP: Dictionary = KsData.table("pa_pose")
	tp.copy_from(CapPose.from_json(PP.get(fam, PP.gun)))
	cy.copy_from(CapPose.from_json(PP.get(fam + "C", PP.gunC)))
	var T: float = C.sim_t
	var tr: float = T - relT
	var pr := per()
	# the weapon follows the view up and down: aimed, the barrel lies along it; from behind, on the point the crosshair is on (CapTrack, as his own)
	track.step(C, float(A.get("range", 60)), rdt)
	var ap := clampf(C.cam_pitch, -0.55, 0.65)
	var hands := fam == "cast" or fam == "chain" or fam == "throw"
	if hands: tp.h.y += ap * 0.15 * aimK; tp.free.y += ap * 0.15 * aimK
	else:
		var h := track.round_(tp.h, 0.6)
		if fam == "bow":   # the arrow runs from the drawing hand over the bow hand: that line is laid on the point
			var back := track.round_(tp.free, 0.8)
			h = back + track.from(back) * tp.h.distance_to(tp.free); tp.free = back.lerp(tp.free, aimK)
		var q_: Quaternion = track.turn() * tp.q if fam == "bow" else track.lay(tp.q, track.from(h))
		_pitch(tp, ap); tp.h.y += sin(ap) * 0.08
		tp.h = h.lerp(tp.h, aimK); tp.q = q_.slerp(tp.q, aimK)
	tp.spPitch -= lerpf(track.pitch, ap, aimK) * 0.25; tp.spYaw += track.yaw * 0.5 * (1.0 - aimK)
	var sk := sin(PI * (T - spT) / 0.7) if T - spT < 0.7 else 0.0   # the special's flourish
	var id: String = A.get("id", "")
	var kick: float = { musket = 1.0, sniper = 1.25, rail = 0.7, minigun = 0.12, rocket = 1.4 }.get(id, 0.0)
	var rk_ := exp(-tr * 9.0) if tr >= 0.0 and tr < 0.7 else 0.0
	if kick > 0.0 and (fam == "gun" or fam == "rocket" or fam == "mini"):
		tp.h.z -= 0.075 * rk_ * kick; tp.h.y += 0.02 * rk_ * kick; _pitch(tp, lerpf(0.2, 0.06, aimK) * rk_ * kick); tp.spPitch -= 0.06 * rk_ * kick
		if fam == "rocket": tp.hipY -= 0.03 * rk_; tp.lk += 0.12 * rk_; tp.rk += 0.12 * rk_
	bowSt.hand = false; bowSt.arrow = false; push[0] = 0.0; push[1] = 0.0
	var X := PX()
	match fam:
		"gun":   # reload between shots: the musket is rammed, the rifle's bolt worked, the rail cannon's cell slapped in
			var q := clampf((tr - 0.32) / maxf(0.2, pr - 0.45), 0.0, 1.0)
			var env := sin(PI * q)
			var rl: String = A.get("reload", "")
			if q > 0.0 and q < 1.0:
				if rl == "ram":
					_pitch(tp, lerpf(0.55, -0.25, aimK) * env); tp.h.y -= 0.06 * env; tp.h.z += 0.05 * env
					var mzC := _rot(tp, 0, 1.26, -0.06)
					var back: Vector3 = tp.q * Vector3(0, -1, 0)
					var s := 0.5 - 0.5 * cos(q * 4.0 * PI)
					if q > 0.08 and q < 0.92: tp.L = 0.0; tp.free = mzC + back * (-0.12 - 0.25 * s)
				elif rl == "bolt":
					_pitch(tp, -0.08 * env)
					var bolt := _rot(tp, 0.07, 0.03, -0.045)
					var back: Vector3 = tp.q * Vector3(0, -1, 0)
					if q > 0.1 and q < 0.9: tp.L = 0.0; tp.free = bolt + back * (0.12 * sin(PI * clampf((q - 0.1) / 0.8, 0.0, 1.0)))
				elif rl == "cell":
					var cell := _rot(tp, 0, 0.24, 0.07)
					var dn: Vector3 = tp.q * Vector3(0, 0, 1)
					var s := absf(sin(q * 2.0 * PI))
					if q > 0.1 and q < 0.9: tp.L = 0.0; tp.free = cell + dn * (0.03 + 0.1 * s)
		"mini":
			if tr < 0.12:
				tp.h.x += (randf() - 0.5) * 0.012; tp.h.y += (randf() - 0.5) * 0.012; tp.spPitch -= 0.02
			tp.h.z -= 0.02 * spin
		"rocket":   # the left hand fetches the next rocket from over the shoulder and feeds it into the tube's mouth
			var q := clampf((tr - 0.35) / maxf(0.3, pr - 0.4), 0.0, 1.0)
			var near := aimK > 0.5   # aimed, the feeding hand would cross the view: it stays on the tube
			if near and q > 0.95: loaded = true
			if q > 0.0 and q < 1.0 and not near:
				tp.L = 0.0
				var fore := _rot(tp, 0, 0.42, -0.1)
				var mzC := _rot(tp, 0, 0.84, -0.17)
				var fwd: Vector3 = tp.q * Vector3.UP
				var backP := Vector3(0.14, 1.52, -0.3)
				var front := mzC + fwd * 0.3
				if q < 0.4: tp.free = fore.lerp(backP, _eio(q / 0.4))
				elif q < 0.75: tp.free = backP.lerp(front, _eio((q - 0.4) / 0.35))
				else: tp.free = front.lerp(mzC, _eout((q - 0.75) / 0.25))
				tp.spYaw -= 0.25 * sin(PI * minf(1.0, q / 0.6))
				if q > 0.95: loaded = true
			elif tr > pr: loaded = true
			if X.has("rocketL"): X.rocketL.visible = q > 0.35 and q < 0.97 and not near
		"bow":   # after a shot the hand flies past the ear, reaches over the shoulder for an arrow, nocks it, draws to the cheek
			var anchor: Vector3 = tp.free
			var fol := Vector3(anchor.x + 0.06, anchor.y + 0.04, anchor.z - 0.16)
			var quiv := Vector3(0.14, 1.68, -0.2)
			var nock := _rot(tp, 0, 0, -0.16)
			var rl := 0.12
			var q := clampf((tr - rl) / maxf(0.2, pr * 0.82 - rl), 0.0, 1.0)
			if tr >= 0.0 and tr < rl: tp.free = anchor.lerp(fol, _eout(tr / rl))
			elif tr >= rl and q < 1.0:
				if q < 0.35: tp.free = fol.lerp(quiv, _eio(q / 0.35))
				elif q < 0.6: tp.free = quiv.lerp(nock, _eio((q - 0.35) / 0.25)); bowSt.arrow = q > 0.4
				else: tp.free = nock.lerp(anchor, _eio((q - 0.6) / 0.4)); bowSt.hand = true; bowSt.arrow = true
			else: bowSt.hand = true; bowSt.arrow = true
			if sk > 0.0: _pitch(tp, 0.7 * sk); tp.h.y += 0.15 * sk; tp.spPitch -= 0.15 * sk
		"throw":
			var KF := [[0.0, Vector3(-0.25, 1.2, 0.26), 0.0], [0.1, Vector3(0.12, 1.44, 0.04), 0.45], [0.2, Vector3(-0.5, 1.32, 0.52), -0.42], [0.42, Vector3(-0.25, 1.2, 0.26), 0.0]]
			if tr >= 0.0 and tr < 0.42:
				var i := 0
				while i < KF.size() - 2 and tr > KF[i + 1][0]: i += 1
				var a: Array = KF[i]
				var b: Array = KF[i + 1]
				var f := _eio(clampf((tr - a[0]) / (b[0] - a[0]), 0.0, 1.0))
				tp.h = (a[1] as Vector3).lerp(b[1], f); tp.spYaw += lerpf(a[2], b[2], f); tp.free.z -= 0.1 * sin(PI * tr / 0.42)
			if tr > pr * 0.7 or tr < 0.0: starIn = true
			if sk > 0.0: tp.h.y += 0.2 * sk; tp.spYaw += 0.3 * sk
		"cast":   # the hands throw by turns (castN odd: the right)
			var tt := tr / 0.32
			var env := ((_eout(tt / 0.35) if tt < 0.35 else 1.0 - _eio((tt - 0.35) / 0.65)) if tr >= 0.0 and tt < 1.0 else 0.0)
			var R1 := castN % 2 == 1
			push[0 if R1 else 1] = env
			var thr: Vector3 = tp.h if R1 else tp.free
			var oth: Vector3 = tp.free if R1 else tp.h
			thr.z += 0.32 * env; thr.y += lerpf(0.07, -0.01, aimK) * env; thr.x += (0.06 if R1 else -0.06) * env; oth.z -= 0.06 * env
			if R1: tp.h = thr; tp.free = oth
			else: tp.free = thr; tp.h = oth
			tp.spYaw += (-0.2 if R1 else 0.2) * env; tp.spPitch += 0.05 * env
			if sk > 0.0: tp.h.y += 0.38 * sk; tp.free.y += 0.38 * sk; tp.h.x -= 0.1 * sk; tp.free.x += 0.1 * sk; tp.spPitch -= 0.12 * sk
		"chain":
			var tt := tr / 0.35
			var env := ((_eout(tt / 0.3) if tt < 0.3 else 1.0 - _eio((tt - 0.3) / 0.7)) if tr >= 0.0 and tt < 1.0 else 0.0)
			push[0] = env; push[1] = env
			tp.h.z += 0.3 * env; tp.free.z += 0.3 * env; tp.h.y += lerpf(0.1, -0.01, aimK) * env; tp.free.y += lerpf(0.1, -0.01, aimK) * env; tp.h.x += 0.07 * env; tp.free.x -= 0.07 * env; tp.spPitch += 0.06 * env
			if sk > 0.0: tp.h.y += 0.45 * sk; tp.free.y += 0.45 * sk; tp.spPitch -= 0.15 * sk
	if sk > 0.0 and (fam == "gun" or fam == "rocket" or fam == "mini"):
		_pitch(tp, (0.45 if id == "rocket" else 0.12) * sk); tp.spPitch -= 0.06 * sk
	if hands:   # throwing hands go out toward the point
		tp.h = track.round_(tp.h, 0.8).lerp(tp.h, aimK); tp.free = track.round_(tp.free, 0.8).lerp(tp.free, aimK)

# ---------------------------------------------------------------- after the rig is solved: string, arrow, barrels, loaded rocket, burning hands
func post() -> void:
	var X := PX()
	if X.is_empty(): return
	var R = C.rig
	var T: float = C.sim_t
	var tr: float = T - relT
	for k in ["rocketL", "rod"]:
		if X.has(k): _follow(R, X[k])
	if X.has("glow"):
		_cup(R)
		for n in X.get("sleeves", []): n.scale = Vector3.ONE.lerp(Vector3(0.94, 0.4, 0.72), aimK)   # aimed, his wide sleeves are drawn up to the elbow: they hid the hands
		for n in X.glow: _follow(R, n)
	if X.has("barrels"): X.barrels.rotation.y = spinA
	if X.has("loaded"): X.loaded.visible = loaded
	if X.has("held"): X.held.visible = starIn
	if X.has("rod"):
		var q := clampf((tr - 0.32) / maxf(0.2, per() - 0.45), 0.0, 1.0)
		X.rod.visible = q > 0.08 and q < 0.92
	if X.has("glow"):
		var f := 1.0 - tr / 0.3 if tr >= 0.0 and tr < 0.3 else 0.0
		var gl: Array = X.glow
		for i in gl.size():
			var hot: bool = A.get("fam", "") == "chain" or ((castN % 2 == 1) == (i == 0))
			gl[i].scale = Vector3.ONE * (1.0 + 0.15 * sin(T * 7.0 + i * 2.0) + (lerpf(0.9, 0.1, aimK) * f if hot else 0.0)) * lerpf(1.0, 0.5, aimK)   # aimed, a hand comes up before the eye: a small ball there, or it hides the foe
	if X.has("bow") and X.has("strA"):   # PX.root sits at g's origin: everything here is in g space
		var B: Dictionary = X.bow
		var wt: Transform3D = R.weapon.transform
		var tu: Vector3 = wt * Vector3(0, float(B.LU), -float(B.bh))
		var tl: Vector3 = wt * Vector3(0, -float(B.LL), -float(B.bh))
		var hand: Vector3 = R.skel.get_bone_global_pose(R.arms.L.hand) * Vector3(0, -0.07, 0.02)
		var mid: Vector3 = hand if bowSt.hand else tu.lerp(tl, float(B.LU) / (float(B.LU) + float(B.LL)))
		var thin := lerpf(1.0, 0.3, aimK)   # the string runs close by his eye while he aims
		_rod(X.strA, tu, mid, thin); _rod(X.strB, tl, mid, thin)
		X.root.visible = true
		X.arrow.visible = bowSt.arrow
		if bowSt.arrow:
			var grip: Vector3 = wt * Vector3(0, 0.02, 0)
			var nk: Vector3 = mid if bowSt.hand else hand
			var dir := grip - nk
			if dir.length_squared() < 1e-6: dir = Vector3(0, 0, 1)
			dir = dir.normalized()
			if bowSt.hand: dir = dir.slerp(track.from(nk), 0.75 * (1.0 - aimK) * C.ready_k)   # (as his own bow: CapTPA)
			X.arrow.transform = Transform3D(Basis(_arc(Vector3(0, 0, -1), dir)), nk)

## The casters' open hands, one the mirror of the other: at rest and ready the palms are turned up under the ball they hold, and the hand that throws
## comes up behind it, palm forward (aimed, before his eye, it stays low and flat: tests/pilot_view.gd). (The right hand used to close round V6.2's unseen weapon while the left hung off its forearm, so they never matched.)
const BALL := Vector3(0, -0.088, 0.088)   # the ball's middle in a hand's own space: T.BALL in tools/models/troops/parts.js
var push := [0.0, 0.0]                    # how far each hand (right, left) is into its throw
func _cup(R) -> void:
	R.arm("R", R.weapon.transform.origin, null, R.POLE_R)   # the wrist where the pose wants it, as the left one's
	for i in 2:
		var A_: Dictionary = R.arms["R" if i == 0 else "L"]; var s := 1.0 if i == 0 else -1.0   # s: toward the middle
		var p: float = push[i]
		var f := Vector3(0.3 * s, 0.42, 0.86).lerp(Vector3(0.12 * s, lerpf(0.93, 0.5, aimK), lerpf(0.34, 0.86, aimK)), p).normalized()    # the way the fingers point
		var n := Vector3(0.42 * s, 0.86, -0.3).lerp(Vector3(0.05 * s, lerpf(-0.3, -0.86, aimK), lerpf(0.95, 0.5, aimK)), p)   # the way the palm looks
		n = (n - f * n.dot(f)).normalized()
		R.skel.set_bone_pose_rotation(A_.hand, R.skel.get_bone_global_pose(A_.fore).basis.get_rotation_quaternion().inverse() * Basis(-f.cross(n), -f, n).get_rotation_quaternion())

static func _arc(a: Vector3, b: Vector3) -> Quaternion:
	if a.dot(b) < -0.9999: return Quaternion(Vector3.UP, PI)
	return Quaternion(a, b)

static func _rod(m: Node3D, a: Vector3, b: Vector3, w := 1.0) -> void:
	var d := b - a
	var l := maxf(d.length(), 1e-4)
	m.transform = Transform3D(Basis(_arc(Vector3.UP, d / l)) * Basis.from_scale(Vector3(w, l, w)), a)

static func _follow(R, n: Node3D) -> void:
	var b: int = n.get_meta("bone", -1)
	if b >= 0: n.transform = R.skel.get_bone_global_pose(b) * (n.get_meta("lt") as Transform3D)
