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
	aimK = 0.0; spin = 0.0; fireT = 0.2; relT = -9.0; spCD = 0.0; spT = -9.0; stormT = 0.0; _later.clear()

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
	fireT = maxf(-0.2 if sp > 0.0 and want else 0.0, fireT - dt)
	spCD = maxf(0.0, spCD - dt)
	if stormT > 0.0: stormT -= dt
	aimK = C.damp(aimK, 1.0 if C.inp.aim and C.ctl else 0.0, 10.0, rdt)
	if sp > 0.0: spin = clampf(spin + dt * (1.0 / sp if want or stormT > 0.0 else -0.9), 0.0, 1.0)
	spinA += (spin if sp > 0.0 else 0.0) * dt * 42.0
	if want or aimK > 0.5:
		C.yaw = Captain.ang_approach(C.yaw, C.cam_yaw, dt * (22.0 if aimK > 0.5 else 12.0)); C.combat_t = C.sim_t
	var n := 0
	while n < (4 if sp > 0.0 else 1) and (want or stormT > 0.0) and fireT <= 0.0 and (sp <= 0.0 or spin > 0.55):
		fire(); n += 1

# ---------------------------------------------------------------- where a shot leaves (world)
func muzzle(hand := "") -> Vector3:
	var R = C.rig
	var fam: String = A.get("fam", "gun")
	if fam == "cast" or fam == "chain":
		return R.to_world(R.skel.get_bone_global_pose(R.arms["L" if hand == "L" else "R"].hand) * Vector3(0, -0.08, 0.03))
	if fam == "throw": return R.to_world(R.skel.get_bone_global_pose(R.arms.R.hand) * Vector3(0, -0.1, 0.06))
	var mz: Array = A.get("mz", [0, 1, 0])
	return R.to_world(R.weapon.transform * Vector3(mz[0], mz[1], mz[2]))

## the guns, rails, bows and spells go to the crosshair exactly; only the rockets and thrown stars pick a foe
func aim_at() -> Dictionary:
	var a: Dictionary = C.arms.aim_point(C, float(A.get("range", 60)))
	return { p = a.p, e = a.hit }

func _cb() -> Node: return C._n("Combat")

# ---------------------------------------------------------------- one shot
func fire(k := 1.0, extra := {}) -> void:
	var sp: float = float(A.get("spin", 0.0))
	var rate: float = float(A.rate) * rk() * (2.0 if stormT > 0.0 else 1.0) * ((0.3 + 0.7 * spin) if sp > 0.0 else 1.0)
	fireT += 1.0 / rate
	relT = C.sim_t; shotN += 1
	var fam: String = A.get("fam", "gun")
	if fam == "cast": castN += 1
	var dmg: float = C.dmg_base * C.dmg_mul() * float(A.dmg) * k * (CapArms.AIM_BONUS if aimK > 0.5 else 1.0)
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
	var Cb := _cb()
	var kind: String = A.get("kind", "bullet")
	var fam: String = A.get("fam", "gun")
	if kind == "rail":
		if Cb and Cb.has_method("ray"): Cb.ray(src, m.x, m.y, m.z, tp_.x - m.x, tp_.z - m.z, float(A.range) + 2.0, float(A.get("w", 0.6)) * float(E.get("w", 1.0)), dmg, "pierce", E.get("st", {}), null, A.get("col", [1, 2, 3]), { y = tp_.y, d = dl })
		else: _fire_shot({ kind = "bullet", x = m.x, y = m.y, z = m.z, tx = tp_.x, ty = tp_.y, tz = tp_.z, speed = 300.0, pierce = 99, dmg = dmg, dtype = "pierce", src = src, range = float(A.range) + 4.0, manual = true })
		Bus.emit("sfx", "railShot", { x = C.x, z = C.z, possessed = true })
	elif kind == "chain":
		var e0 = t.e
		if e0 != null and Cb and Cb.has_method("chain"): Cb.chain(src, e0, int(A.get("chain", 3)) + int(E.get("n", 0)), dmg, float(A.get("chainR", 6.0)), 0.85, "magic", E.get("st", {}), null, true)
		elif e0 != null: C._damage_kind(e0, dmg, "magic")
		else: C.for_foes(tp_.x, tp_.z, 2.5, func(e): if C.ev(e, "alive", true): C._damage_kind(e, dmg * 0.6, "magic"))
		Bus.emit("fx", "bolt", { x = m.x, y = m.y, z = m.z, tx = tp_.x, ty = tp_.y, tz = tp_.z, col = A.get("glow", [2, 2, 4]) })
		Bus.emit("sfx", "zap", { x = C.x, z = C.z, possessed = true })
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
				dmg = dmg, dtype = "pierce", src = src, range = float(A.range) + 4.0, radius = E.get("radius", 0.5), manual = true, st = { bleed = [dmg * 0.25, 3, 4] } }))
		Bus.emit("sfx", "whoosh", { x = C.x, z = C.z, possessed = true, heavy = true })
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
		if kind == "bullet": Bus.emit("fx", "muzzle", { x = m.x + fx * 0.25, y = m.y, z = m.z + fz * 0.25, dx = fx, dy = 0.0, dz = fz, k = 1.6 if A.get("spin") else 3.0 })
		if not A.get("spin", false): Bus.emit("sfx", A.get("sfx", "shot"), { x = C.x, z = C.z, possessed = true })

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
		Bus.emit("sfx", "deny", {}); Bus.emit("toast", "%s ready in %d s" % [sp.name, ceili(spCD)])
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
	Bus.emit("note", sp.name)
	var Cb := _cb()
	match id:
		"musket":
			fireT = 0.0; fire(1.0, { n = 5, fan = 1.6 })
			Bus.emit("squadVolley", C.cmd)   # (the barracks' gunners fire with him: Units)
			Bus.emit("sfx", "volley", { possessed = true })
		"sniper":
			fireT = 0.0; fire(4.0, { pierce = 99, st = { stun = [1, 1.2] }, tracer = [5, 4, 2] })
			Bus.emit("sfx", "boomBig", { possessed = true, x = C.x, z = C.z })
		"rail":
			fireT = 0.0
			_after(0.35, func(): fire(3.5, { w = 3.0, st = { stunAll = 1.2 } }))
			Bus.emit("sfx", "chargeStart", { possessed = true })
		"minigun":
			stormT = 3.0; spin = 1.0
			Bus.emit("sfx", "chargeStart", { possessed = true })
		"rocket":
			for i in 7:
				_after(i * 0.1, func():
					var m := muzzle()
					var e = _strong_near(px, pz, 11.0)
					var a := randf() * TAU
					var r := randf() * 6.0
					_fire_shot({ kind = "krocket", scl = 0.6, x = m.x, y = m.y, z = m.z, tx = e.x if e != null else px + cos(a) * r, ty = (float(C.ev(e, "y", 0.0)) + 1.0) if e != null else gy,
						tz = e.z if e != null else pz + sin(a) * r, speed = 46.0, dmg = dmg * 0.85, dtype = "blast", src = src, range = float(A.range) + 10.0, splash = 3.8, splashFrac = 1.0,
						homing = 3 if e != null else 0, target = e, trail = "krocket", fx = { rocketBoom = true }, manual = true, wob = 0.6 })
					Bus.emit("sfx", "rocketLaunch", { x = C.x, z = C.z, possessed = true }))
			relT = C.sim_t
		"bow":
			var m := muzzle()
			for i in 18:
				_after(i * 0.035, func():
					var a := randf() * TAU
					var r := sqrt(randf()) * 5.5
					var x := px + cos(a) * r
					var z := pz + sin(a) * r
					_fire_shot({ kind = "arrow", scl = 1.8, x = m.x, y = m.y + 0.4, z = m.z, tx = x, ty = C.ground_y(x, z), tz = z, speed = 34.0, arc = 2.2, shell = true, ground = true,
						dmg = dmg * 0.75, dtype = "pierce", src = src, splash = 1.6, splashFrac = 0.6, manual = true }))
			relT = C.sim_t
			Bus.emit("sfx", "volley", { possessed = true })
		"shuriken":
			fireT = 0.0; fire(4.0, { n = 1, scl = 7, pierce = 99, radius = 2.4, speed = 34, spinV = 16 })
		"spirit":
			C.for_foes(C.x, C.z, 10.0, func(e):
				if not C.ev(e, "alive", true): return
				C._damage_kind(e, dmg * 3.0, "magic")
				if Cb and Cb.has_method("stun"): Cb.stun(e, 0.6))
			Bus.emit("fx", "ring", { x = C.x, y = C.y + 0.4, z = C.z, r = 10.0, col = A.get("glow") })
			Bus.emit("sfx", "cast", { possessed = true })
		"fire":
			_fire_shot({ kind = "fireball", x = px + 7.0, y = gy + 38.0, z = pz - 5.0, tx = px, ty = gy, tz = pz, shell = true, ground = true, speed = 40.0, arc = 2.5, dmg = dmg * 8.0,
				dtype = "fire", src = src, splash = 5.5, st = { burn = [dmg * 0.6, 4] }, fx = { fireField = { r = 3.6, dur = 4, dps = dmg * 0.5 }, rocketBoom = true }, trail = "fire", scl = 4.5 })
			Bus.emit("sfx", "fireball", { possessed = true })
		"storm":
			for i in 7:
				_after(0.12 + i * 0.16, func():
					var e = _strong_near(px, pz, 10.0)
					var a := randf() * TAU
					var r := randf() * 6.0
					var x: float = e.x if e != null else px + cos(a) * r
					var z: float = e.z if e != null else pz + sin(a) * r
					Bus.emit("fx", "bolt", { x = x + 1.0, y = C.ground_y(x, z) + 26.0, z = z, tx = x, ty = C.ground_y(x, z), tz = z, col = A.get("glow") })
					C.for_foes(x, z, 2.8, func(f):
						if not C.ev(f, "alive", true): return
						C._damage_kind(f, dmg * 3.0, "magic")
						if Cb and Cb.has_method("stun"): Cb.stun(f, 0.6))
					Bus.emit("sfx", "thunder", { possessed = true, x = x, z = z }))
		"void":
			Bus.emit("fx", "glow", { x = px, y = gy + 1.5, z = pz, r = 5.0, col = A.get("glow") })
			_after(0.42, func():
				C.for_foes(px, pz, 5.5, func(e):
					if not C.ev(e, "alive", true): return
					C._damage_kind(e, dmg * 6.0, "magic")
					if Cb and Cb.has_method("stun"): Cb.stun(e, 0.4))
				Bus.emit("sfx", "boomBig", { possessed = true, x = px, z = pz }))
			Bus.emit("sfx", "voidcast", { possessed = true })
	var K: Node = C._n("Cam")
	if K and K.has_method("shake"): K.shake(0.3)

func _strong_near(x: float, z: float, r: float):
	var best := [-1.0, null]
	C.for_foes(x, z, r, func(e):
		if not C.ev(e, "alive", true): return
		var hp: float = float(C.ev(e, "hp", 0.0))
		if hp > best[0]: best[0] = hp; best[1] = e)
	return best[1]

# ---------------------------------------------------------------- the pose (tp = working the weapon, cy = carried at ease)
func pose() -> void:
	var fam: String = A.get("fam", "gun")
	var PP: Dictionary = KsData.table("pa_pose")
	tp.copy_from(CapPose.from_json(PP.get(fam, PP.gun)))
	cy.copy_from(CapPose.from_json(PP.get(fam + "C", PP.gunC)))
	var ap := clampf(C.cam_pitch, -0.55, 0.65) * 0.75
	if fam != "cast" and fam != "chain" and fam != "throw":   # the weapon follows the view up and down
		tp.q = Quaternion(Vector3(1, 0, 0), -ap) * tp.q; tp.h.y += sin(ap) * 0.08
	else:
		tp.h.y += ap * 0.15; tp.free.y += ap * 0.15
	tp.spPitch -= ap * 0.25
	var tr: float = C.sim_t - relT
	if tr >= 0.0 and tr < 0.5:   # the shot kicks
		var kick := exp(-tr * (22.0 if A.get("spin", false) else 7.0)) * smoothstep(0.0, 0.03, tr) * (0.3 if A.get("spin", false) else 1.0)
		var ax: Vector3 = tp.q * Vector3.UP
		tp.h -= ax * 0.08 * kick
		var side := ax.cross(Vector3.UP)
		if side.length_squared() > 1e-6: tp.q = Quaternion(side.normalized(), 0.2 * kick) * tp.q
		tp.spPitch -= 0.05 * kick
		if fam == "cast" or fam == "chain":
			var p := (tp.free if castN % 2 == 0 else tp.h)
			p.z += 0.12 * kick
			if castN % 2 == 0: tp.free = p
			else: tp.h = p
	if A.get("spin", false) and spin > 0.55 and C.inp.atk:
		tp.h += Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.02; tp.spPitch += 0.05; tp.lk += 0.12; tp.rk += 0.12
