class_name Crowd
extends RefCounted
## V6.2 batch 30-32 Crowd (game.js 21990-22188): foes are solid capsules. Once a sim step (after Units.separate) overlapping
## bodies are pushed apart, the lighter one moving more; a push on a foe becomes progress along its path (e.s) plus a lateral
## shove (e.sep, eased off again by Enemies.update) clamped to its corridor. Car-following: a foe closing on one in its own
## file matches its pace (writes e.follow_v / e.herd_v, which Enemies.update reads the next step). The press: foes held back by
## the rank at the wall get e.press_t. Troops and automatons mostly step aside; the captain is never pinned.
## Lives on the Units autoload as `Units.crowd` (call Units.crowd.update(dt)). Bodies are kept as packed arrays (no allocations).

@warning_ignore("shadowed_global_identifier") const Foe := preload("res://scripts/enemies/foe.gd")

const CROWD := {"smooth": 0.25, "stepMax": 4.5, "stepR": 0.12, "press": 9, "k": 0.6, "relax": 0.35, "width": 0.62, "minR": 0.32,
	"capR": 0.42, "pilotR": 1.15, "capMass": 2.2, "capMax": 3.2, "unitGive": 0.72, "heldMass": 3, "wallMass": 4, "sepMax": 3.2,
	"followR": 1.2, "followK": 0.96, "soft": 0.06, "herd": 1.5}
const SMOOTH := 0.25; const STEP_MAX := 4.5; const STEP_R := 0.12; const K := 0.6; const WIDTH := 0.62; const MIN_R := 0.32
const CAP_R := 0.42; const PILOT_R := 1.15; const CAP_MASS := 2.2; const CAP_MAX := 3.2; const UNIT_GIVE := 0.72
const HELD_MASS := 3.0; const WALL_MASS := 4.0; const SEP_MAX := 3.2; const FOLLOW_R := 1.2; const FOLLOW_K := 0.96
const CAP_OUT := 14.0
const SOFT := 0.06; const HERD := 1.5

var on := true
var native_on := true                     # use KsCrowd (the C++ extension) when it is loaded; tests flip it to compare
var _nat: Object = null
var _nat_tried := false
var n := 0
var E: Array = []                         # the foe of each body
var ax := PackedFloat32Array(); var az := PackedFloat32Array(); var bx := PackedFloat32Array(); var bz := PackedFloat32Array()
var r := PackedFloat32Array(); var m := PackedFloat32Array(); var top := PackedFloat32Array()
var x0 := PackedFloat32Array(); var x1 := PackedFloat32Array(); var z0 := PackedFloat32Array(); var z1 := PackedFloat32Array()
var pdx := PackedFloat32Array(); var pdz := PackedFloat32Array()
var by: Array = []
var order: Array = []                     # Vector2(x0, i) sorted
var pairs := 0                            # pairs in contact range last step (stats)
var _o := PackedFloat32Array([0, 0, 0, 0])

func _grow(c: int) -> void:
	if ax.size() >= c: return
	c = maxi(c, ax.size() * 2)
	ax.resize(c); az.resize(c); bx.resize(c); bz.resize(c); r.resize(c); m.resize(c); top.resize(c)
	x0.resize(c); x1.resize(c); z0.resize(c); z1.resize(c); pdx.resize(c); pdz.resize(c)
	E.resize(c); by.resize(c)

func _native() -> Object:
	if not _nat_tried:
		_nat_tried = true
		if ClassDB.class_exists(&"KsCrowd"): _nat = ClassDB.instantiate(&"KsCrowd")
	return _nat

static func _tan(e: Foe) -> Vector2:
	return Vector2(sin(e.yaw), cos(e.yaw)) if is_nan(e.tx) else Vector2(e.tx, e.tz)

## capsule of a foe: tail point, nose point (xz), radius, mass
func body(i: int, e: Foe) -> void:
	var d := e.def; var sc := e.scale
	if not is_same(e._cdef, d): FoeMath.sys("Enemies")._cache_def(e)   # per-def values cached on the foe (Enemies._cache_def)
	var U: Variant = e._under
	var rr := maxf(MIN_R, e._crad * WIDTH * sc)
	var q0 := float(U.z0) * sc if U is Dictionary else -rr
	var q1 := float(U.z1) * sc if U is Dictionary else rr
	if e.size == "XS": rr *= 0.85
	q0 = minf(0.0, q0 + rr * 0.85); q1 = maxf(0.0, q1 - rr * 0.85)
	var sy := sin(e.yaw); var cy := cos(e.yaw)
	E[i] = e
	ax[i] = e.x + sy * q0; az[i] = e.z + cy * q0; bx[i] = e.x + sy * q1; bz[i] = e.z + cy * q1; r[i] = rr
	m[i] = rr * rr * (1.0 + (q1 - q0) / (2.0 * rr)) * (WALL_MASS if e.at_wall else 1.0) * (HELD_MASS if e.blocker else 1.0) * (1e6 if e.boss else 1.0)
	x0[i] = minf(ax[i], bx[i]) - rr; x1[i] = maxf(ax[i], bx[i]) + rr; z0[i] = minf(az[i], bz[i]) - rr; z1[i] = maxf(az[i], bz[i]) + rr
	top[i] = e.y + maxf(0.6, e._center * 2.0 * sc)
	pdx[i] = 0.0; pdz[i] = 0.0; by[i] = null
	e.follow_v = INF; e.herd_v = 0.0

## closest points between segments a-b and c-d in 2D -> o = [px, pz, qx, qz]
static func seg2(a_x: float, a_z: float, b_x: float, b_z: float, c_x: float, c_z: float, d_x: float, d_z: float, o: PackedFloat32Array) -> PackedFloat32Array:
	var ux := b_x - a_x; var uz := b_z - a_z; var vx := d_x - c_x; var vz := d_z - c_z; var wx := a_x - c_x; var wz := a_z - c_z
	var a := ux * ux + uz * uz; var b := ux * vx + uz * vz; var c := vx * vx + vz * vz; var d := ux * wx + uz * wz; var f := vx * wx + vz * wz
	var s := 0.0; var t := 0.0
	if a < 1e-8 and c < 1e-8: pass
	elif a < 1e-8: t = clampf(f / c, 0, 1)
	elif c < 1e-8: s = clampf(-d / a, 0, 1)
	else:
		var den := a * c - b * b
		s = clampf((b * f - c * d) / den, 0, 1) if den > 1e-8 else 0.0
		t = (b * s + f) / c
		if t < 0: t = 0; s = clampf(-d / a, 0, 1)
		elif t > 1: t = 1; s = clampf((b - d) / a, 0, 1)
	o[0] = a_x + ux * s; o[1] = a_z + uz * s; o[2] = c_x + vx * t; o[3] = c_z + vz * t
	return o

## move a foe by (dx, dz): progress along its path + a lateral shove kept inside the corridor. bi = its body (or -1)
func shove(e: Foe, dx: float, dz: float, held_by: Variant = null, bi := -1) -> void:
	if (dx == 0.0 and dz == 0.0) or e.boss: return
	var T := _tan(e); var tx := T.x; var tz := T.y
	var al := dx * tx + dz * tz; var lat := -dx * tz + dz * tx
	if held_by and held_by.at_wall and al < 0 and not e.kite and e.path: e.press_t = 0.45
	var P: GamePath = e.path; var s0 := e.s; var sep0 := e.sep
	if not e.at_wall or al < 0: e.s = maxf(0.0, e.s + al)
	var sep := sep0 + lat
	var lim := SEP_MAX + float(e.def.get("rad", 1.0))
	sep = clampf(sep, -lim - maxf(0.0, -e.lane), lim + maxf(0.0, e.lane))
	# batch 32 (the vibration bug): the body moves by exactly what its path position changes by
	var c := INF
	if P and P.cap.size() > 1:
		var f := clampf(e.s, 0.0, P.L) / P.STEP; var i := mini(P.n - 2, int(f)); var t := f - i
		c = P.cap[i] + (P.cap[i + 1] - P.cap[i]) * t
		sep = clampf(sep, -c - e.lane, c - e.lane)
	var real := clampf(e.lane + sep, -c, c) - clampf(e.lane + sep0, -c, c); var alR := e.s - s0
	e.sep = sep
	var mx := tx * alR - tz * real; var mz := tz * alR + tx * real
	e.x += mx; e.z += mz
	if bi >= 0: ax[bi] += mx; bx[bi] += mx; az[bi] += mz; bz[bi] += mz

## batch 32 CAR-FOLLOWING: F follows L; (nx, nz) = F to L
func follow(F: int, L: int, nx: float, nz: float, dd: float, mm: float) -> void:
	var e: Foe = E[F]; var l: Foe = E[L]
	if e.boss or l.at_wall or l.press_t > 0 or e.at_wall: return
	var T := _tan(e)
	var ahead := nx * T.x + nz * T.y
	if ahead < 0.35: return
	var LT := _tan(l)
	var stop := l.at_wall or l.blocker != null or l.stun_t > 0 or l.stagger_t > 0
	var vL := 0.0 if stop else maxf(0.0, l.v * (LT.x * T.x + LT.y * T.y))
	var k := clampf((mm * FOLLOW_R - dd) / (mm * (FOLLOW_R - 1.0)), 0, 1) * FoeMath.smooth(0.35, 0.75, ahead)
	if k <= 0: return
	var cap := vL * FOLLOW_K + (1.0 - k) * 6.0
	if cap < e.follow_v: e.follow_v = cap
	var vF := e.v_want
	if vF > vL and k > 0.3 and not stop and not l.boss:
		var hv := vL + (vF - vL) * (m[F] / (m[F] + m[L])) * HERD * k
		if hv > l.herd_v: l.herd_v = hv

func update(dt: float) -> void:
	var EN := FoeMath.sys("Enemies")
	if not on or EN == null: return
	var list: Array = EN.list
	var o := _o
	var nat := native_on and _native() != null
	if nat:
		# the foes, then the troops, in C++ (native/src/ks_crowd.cpp, the same maths); the captain below uses its arrays
		n = _nat.step_foes(list, dt, EN)
		pairs = _nat.get_pairs()
		var UL := FoeMath.sys("Units"); var PS := FoeMath.sys("Possess")
		if UL: _nat.step_troops(UL.list, KsU.g(PS, &"captain_unit") if PS else null)   # (the loop over UN.list below, in C++)
		var S: Array = _nat.state()
		E = S[0]; ax = S[1]; az = S[2]; bx = S[3]; bz = S[4]; r = S[5]; m = S[6]; top = S[7]
		x0 = S[8]; x1 = S[9]; z0 = S[10]; z1 = S[11]; order = S[12]
	else:
		_foes(list, dt)
	# barracks troops and automatons against foes: they mostly step aside
	var UN := FoeMath.sys("Units")
	var P := FoeMath.sys("Possess")
	var cu: Variant = KsU.g(P, &"captain_unit") if P else null
	if UN and not nat:
		for u: Unit in UN.list:
			if u.dead or u.leap_t > 0 or (u.cap and cu == u): continue
			var ur := u.r if u.r > 0 else 0.4
			for B in near(u.x - ur, u.x + ur, u.z - ur, u.z + ur):
				seg2(u.x, u.z, u.x, u.z, ax[B], az[B], bx[B], bz[B], o)
				var nx := o[2] - o[0]; var nz := o[3] - o[1]; var mm := ur + r[B]; var d2 := nx * nx + nz * nz
				if d2 >= mm * mm: continue
				var e: Foe = E[B]
				var dd := sqrt(d2)
				if dd < 1e-4: nx = sin(e.yaw + 1.57); nz = cos(e.yaw + 1.57); dd = 0.0
				else: nx /= dd; nz /= dd
				var pen := (mm - dd) * K
				var gu := 1.0 if e.boss else (0.45 if u.held.size() else UNIT_GIVE)
				u.x -= nx * pen * gu; u.z -= nz * pen * gu
				shove(e, nx * pen * (1.0 - gu), nz * pen * (1.0 - gu), null, B)
	# the captain (on foot or piloting an automaton)
	var C := FoeMath.sys("Captain")
	if C and C.get("rig") != null and C.alive() and (C.mode == "idle" or C.mode == "move"):
		var pilot: bool = KsU.g(C, &"pilot", null) != null   # (Captain.pilot is a Dictionary while he drives an automaton)
		var cr := PILOT_R if pilot else CAP_R
		var act: Variant = C.act
		var ak: String = str(act.get("kind", "")) if act is Dictionary else ""
		var slip := ak == "dodge" or ak.to_lower().contains("dash") or ak.to_lower().contains("charge") or ak.to_lower().contains("leap")
		var px := 0.0; var pz := 0.0
		for B in near(C.x - cr, C.x + cr, C.z - cr, C.z + cr):
			var e: Foe = E[B]
			if e.boss or C.y > top[B] + 0.2: continue
			seg2(C.x, C.z, C.x, C.z, ax[B], az[B], bx[B], bz[B], o)
			var nx := o[2] - o[0]; var nz := o[3] - o[1]; var mm := cr + r[B]; var d2 := nx * nx + nz * nz
			if d2 >= mm * mm: continue
			var dd := sqrt(d2)
			if dd < 1e-4: nx = sin(C.yaw); nz = cos(C.yaw); dd = 0.0
			else: nx /= dd; nz /= dd
			var pen := mm - dd; var cm := CAP_MASS * (6.0 if pilot else 1.0); var gc := 0.0 if slip else m[B] / (m[B] + cm)
			var out := minf(pen * (1.0 - gc), CAP_OUT * dt)   # foes are moved out of him, quickly but in sight (V6.2: at once, up to 2 m in one frame when a dash ended inside one)
			shove(e, nx * out, nz * out, null, B)
			px -= nx * pen * gc * K; pz -= nz * pen * gc * K
		var pl := sqrt(px * px + pz * pz); var mx := CAP_MAX * (1.5 if pilot else 1.0) * dt
		if pl > 1e-5:
			var k := minf(1.0, mx / pl)
			C.x += px * k; C.z += pz * k   # (what stands there stops him in his own next step, CapMove; the troops' wider circles threw him 1 to 2 m)

## The foe-against-foe half in GDScript (the reference for KsCrowd.step_foes, and the fallback without the extension).
func _foes(list: Array, dt: float) -> void:
	_grow(list.size() + 1)
	n = 0
	order.resize(list.size())
	for e: Foe in list:
		if not e.alive or e.kite or e.path == null or (e.spawn_t < 1.0 and e.age < 0.3): continue
		body(n, e)
		order[n] = Vector2(x0[n], n)
		n += 1
	order.resize(n)
	order.sort()
	var o := _o
	pairs = 0
	# foe against foe (sweep along x)
	for ii in n:
		var A: int = int(order[ii].y)
		var eA: Foe = E[A]
		for jj in range(ii + 1, n):
			var B: int = int(order[jj].y)
			if x0[B] > x1[A]: break
			if z0[B] > z1[A] or z1[B] < z0[A]: continue
			var eB: Foe = E[B]
			if eA.boss and eB.boss: continue
			if eB.y > top[A] or eA.y > top[B]: continue
			seg2(ax[A], az[A], bx[A], bz[A], ax[B], az[B], bx[B], bz[B], o)
			var nx := o[2] - o[0]; var nz := o[3] - o[1]
			var mm := r[A] + r[B]; var d2 := nx * nx + nz * nz; var mf := mm * FOLLOW_R
			if d2 >= mf * mf: continue
			pairs += 1
			var dd := sqrt(d2)
			if dd < 1e-4:
				var g := fmod(float(eA.uid if eA.uid else ii) * 7.3 + float(eB.uid if eB.uid else jj) * 3.1, TAU)
				nx = sin(g); nz = cos(g); dd = 0.0
			else: nx /= dd; nz /= dd
			follow(A, B, nx, nz, dd, mm); follow(B, A, -nx, -nz, dd, mm)
			if dd >= mm: continue
			var ov := mm - dd; var pen := ov * ov / (ov + SOFT * mm) * K
			var wa := m[B] / (m[A] + m[B]); var wb := 1.0 - wa
			pdx[A] -= nx * pen * wa; pdz[A] -= nz * pen * wa; pdx[B] += nx * pen * wb; pdz[B] += nz * pen * wb
			if eB.at_wall and not eA.at_wall: by[A] = eB
			if eA.at_wall and not eB.at_wall: by[B] = eA
	# the summed pushes, smoothed (batch 31: all pairs measured from the same positions, then applied together)
	for i in n:
		var e: Foe = E[i]
		var dx := pdx[i] + e.cdx * (1.0 - SMOOTH); var dz := pdz[i] + e.cdz * (1.0 - SMOOTH)
		var l := sqrt(dx * dx + dz * dz); var mx := STEP_MAX * dt + r[i] * STEP_R
		var qx := dx * SMOOTH; var qz := dz * SMOOTH; var al := sqrt(qx * qx + qz * qz)
		if al > mx: qx *= mx / al; qz *= mx / al
		e.cdx = dx - qx if l > 1e-5 else 0.0; e.cdz = dz - qz if l > 1e-5 else 0.0
		if absf(e.cdx) + absf(e.cdz) < 1e-4: e.cdx = 0.0; e.cdz = 0.0
		if al > 1e-6: shove(e, qx, qz, by[i], i)

## bodies whose box overlaps [qx0,qx1]x[qz0,qz1] (binary search on the sorted list)
func near(qx0: float, qx1: float, qz0: float, qz1: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var lo := order.bsearch(Vector2(qx0 - 20.0, -1.0))   # 20 = the longest body's half box (the great trains)
	for i in range(lo, n):
		var B := int(order[i].y)
		if x0[B] > qx1: break
		if x1[B] < qx0 or z0[B] > qz1 or z1[B] < qz0: continue
		out.append(B)
	return out
