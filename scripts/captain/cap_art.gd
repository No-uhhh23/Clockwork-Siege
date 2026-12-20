class_name CapArt
extends RefCounted
## The captain's weapon arts (V6.2 batch 36-47, game.js 39407-39414, 40948-40996, 41371-41745): the katana's flying white waves (KWAVE),
## THE HAMMER (weight: sweeps that bat foes away, the 3-level charge and leap slam, the earth-splitting fissure, the vaulting kick, the falling
## slam and its bounce) and THE AXES (fury: every bite fills the gauge and speeds him up, full = Blood Rage; the whirlwind; the thrown axes
## that wheel back to his hands). Owned by Captain (Captain.art). Foes are flung through the contract Enemies.fling(e, dx, dz, dist, h, opts)
## when the Enemies system offers it (else they only stagger). Visual-only extras (rocks, cracks, dust, rings) are announced on the Bus as
## "fx" events for the FX thread: Bus.emit("fx", kind, {x, y, z, r, lv ...}).

const KWAVE := { v = 24.0, life = 0.36, gap = 0.035, sub = 6, dmg = 0.5, k0 = 0.3 }
const HAM := { t = [0.3, 0.85, 1.5], r = [3.2, 4.8, 6.6, 8.6], dmg = [0.9, 2.6, 4.6, 7.6], leap = [0, 4, 8, 12], vy = [0, 7.5, 9.5, 11.5],
	fd = [1.6, 2.4, 3.6, 5], fh = [1.2, 1.8, 2.6, 3.6], walk = 0.55, fis = { n = 11, gap = 1.9, r = 2.3, dmg = 2.2 }, bounce = 10.5 }
const AXE := { gain = 2.0, kill = 4.0, hold = 2.6, decay = 16.0, rate = 0.35, rageT = 7.0, rageRate = 1.55, rageDmg = 1.25, heal = 0.012, exec = 0.2,
	whirl = { t = 2.2, perKill = 0.22, max = 5.5, spin = 15.5, tick = 0.19, dmg = 0.62, r = 2.9, walk = 0.95, cd = 1.4 },
	fly = { r = 15.0, t = 0.44, dmg = 1.45, w = 1.2, side = 3.4 } }
const FLING_K := { XS = 1.2, S = 1.0, M = 0.7, L = 0.26 }

var C   # the Captain
var waves := []
var fury := 0.0
var fury_t := -9.0
var rage_t := 0.0
var whirl_cd := 0.0
var fly_ax := []
var fis := []
var riposte_t := 0.0
var wave_mesh: CapWaves

func _init(captain) -> void:
	C = captain

## which art is in his hands: "hammer", "axe" or ""
func art() -> String:
	if C.rig == null or not C.arms.is_melee(): return ""
	var k: String = C.rig.w.get("kind", "")
	return k if k == "hammer" or k == "axe" else ""

## Arms.meleeK: the carried form's own swing (dmg, rate, aoe, aoeK, bleed, twin)
func melee_k() -> Dictionary:
	var k: String = C.arms.main
	if k == "blade": return { dmg = 1.0, rate = 1.0 }
	var st: Dictionary = C.arms.stage(k)
	return st.get("m", { dmg = 1.0, rate = 1.0 })

func fury_rate() -> float:
	if art() != "axe": return 1.0
	return AXE.rageRate if rage_t > 0.0 else 1.0 + AXE.rate * fury / 100.0
func fury_dmg() -> float: return AXE.rageDmg if rage_t > 0.0 and art() == "axe" else 1.0
func art_dmg(k: float) -> float: return C.dmg_base * k * float(melee_k().get("dmg", 1.0)) * fury_dmg()

func _fx(kind: String, o: Dictionary) -> void: Bus.emit("fx", kind, o)
func _shake(k: float) -> void:
	var K: Node = C._n("Cam")
	if K and K.has_method("shake"): K.shake(k)

func _ev(o, k: String, d = null): return C.ev(o, k, d)
func _rad(e) -> float: return float(_ev(_ev(e, "def"), "rad", 1.0)) * float(_ev(e, "scale", 1.0))
func _hp(e) -> float: return float(_ev(e, "hp", 1e9)) + float(_ev(e, "plates", 0.0))

# ================================================================= flinging foes
## sends a small or middling foe flying dist m along (dx, dz), h high (the Enemies system owns the path maths)
func fling(e, dx: float, dz: float, dist: float, h: float, o := {}) -> bool:
	var sz := str(_ev(_ev(e, "def"), "size", "M"))
	if not FLING_K.has(sz) or _ev(e, "boss", false) or _ev(e, "kite", false): return false
	var E: Node = C._n("Enemies")
	if E and E.has_method("fling"): return E.fling(e, dx, dz, dist * FLING_K[sz], maxf(0.35, h * sqrt(FLING_K[sz])), o)
	return false

## the blow that would break it: out of the park, bursting where it lands
func home_run(e, dx: float, dz: float, dmg: float) -> bool:
	if not fling(e, dx, dz, 9.0 + randf() * 5.0, 2.6 + randf() * 1.4, { kill = true, dmg = dmg * 0.55, src = C.src }): return false
	Bus.emit("sfx", "slam", { x = e.x, z = e.z, possessed = true })
	return true

# ================================================================= the katana's waves (batch 36/39/47)
## how fine a katana he holds: -1 = no katana; 0 (the first katana, look 3) .. 1 (look 12)
func katana_k() -> float:
	if C.rig == null or C.rig.w.get("kind", "") != "katana" or not C.arms.is_melee(): return -1.0
	return clampf((C.arms.blade_tier - 3) / 9.0 if C.arms.stage_idx("blade") == 0 else 1.0, 0.0, 1.0)

func echo(A: Dictionary) -> void:
	var k0 := katana_k()
	if k0 < 0.0: return
	for key in ["tipP", "tipPL"]:
		var P0: Array = A.get(key, [])
		if P0.size() >= 4: _echo_wave(A, P0, maxf(KWAVE.k0, k0), 1 if A.has("tipPL") else 0)

func _echo_wave(A: Dictionary, P0: Array, k: float, twin: int) -> void:
	var P := P0
	var st := maxi(1, ceili(P0.size() / 18.0))
	if st > 1:
		P = []
		for i in range(0, P0.size(), st): P.append(P0[i])
		if (P0.size() - 1) % st: P.append(P0[P0.size() - 1])
	var pts := _smooth(P, KWAVE.sub)
	var M: Dictionary = A.get("M", {})
	var n := maxi(1, (1 if k < 0.5 else (2 if k < 0.85 else 3)) + (1 if M.get("heavy", 0) else 0) - twin)
	var br := 0.95 + 0.75 * k
	var dmg: float = C.dmg_base * float(M.get("dmg", 1.0)) * KWAVE.dmg * (0.7 + 0.3 * k)
	var hits: Dictionary = A.get("hits", {}).duplicate()
	for i in n:
		waves.append({ cx = C.x, cz = C.z, pts = pts, t = -KWAVE.gap * i, life = KWAVE.life + 0.1 * k + 0.04 * i, v = KWAVE.v * (1 + 0.3 * k) * (1 - 0.1 * i),
			w = (0.034 + 0.05 * k) * (1 + 0.18 * i), col = Color(1.45 * br, 1.52 * br, 1.8 * br), dy = 0.07 * i, cut = i == 0, hits = hits, dmg = dmg, player = A.get("player", true) })

## Catmull-Rom through the points, sub per span, the ends kept (smoothPts)
static func _smooth(P: Array, sub: int) -> Array:
	var n := P.size()
	if n < 3: return P.duplicate()
	var o := []
	for i in n - 1:
		var p0: Vector3 = P[maxi(i - 1, 0)]; var p1: Vector3 = P[i]; var p2: Vector3 = P[i + 1]; var p3: Vector3 = P[mini(i + 2, n - 1)]
		for s in sub:
			var t := float(s) / sub
			var t2 := t * t; var t3 := t2 * t
			o.append(0.5 * (2.0 * p1 + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	o.append(P[n - 1])
	return o

func update_waves(dt: float) -> void:
	var draw := []
	for j in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[j]
		w.t += dt
		if w.t >= w.life:
			waves.remove_at(j); continue
		if w.t < 0.0: continue
		var f: float = w.t / w.life
		var out := []
		var r_max := 0.0
		for p in w.pts:
			var d := Vector2(p.x - w.cx, p.z - w.cz)
			var r := d.length()
			if r < 0.25: d = Vector2(sin(C.yaw), cos(C.yaw)) * 0.25
			var s: float = (maxf(0.25, r) + w.v * w.t) / maxf(0.25, r)
			out.append(Vector3(w.cx + d.x * s, p.y + w.dy - f * 0.25, w.cz + d.y * s))
			r_max = maxf(r_max, maxf(0.25, r) * s)
		draw.append([out, w.w * (1.0 + 0.6 * f), w.col * pow(1.0 - f, 0.7)])
		if not w.cut: continue
		C.for_foes(w.cx, w.cz, r_max + 3.0, func(e):
			if not _ev(e, "alive", true) or w.hits.has(e): return
			var rr := _rad(e) * 0.85 + 0.6
			var top: float = e.y + float(_ev(_ev(e, "def"), "center", 0.6)) * float(_ev(e, "scale", 1.0)) * 2.0 + 1.0
			for q in out:
				if (q.x - e.x) * (q.x - e.x) + (q.z - e.z) * (q.z - e.z) > rr * rr: continue
				if q.y < e.y - 1.2 or q.y > top: continue
				w.hits[e] = true
				C._damage(e, w.dmg, { shred = 1.2 })
				if not _ev(e, "alive", true): C.on_cut(e)
				return)
	if wave_mesh: wave_mesh.draw(draw)

# ================================================================= the hammer
func start_charge() -> void:
	C._start.copy_from(C.P)
	C.act = { kind = "hamCharge", t = 0.0, lv = 0, player = true }
	C.combo_n = 0; C.buf = false
	Bus.emit("sfx", "chargeStart", { possessed = true })

func charge_step(A: Dictionary, _dt: float) -> void:
	var lv := 0
	for i in 3:
		if A.t >= HAM.t[i]: lv = i + 1
	if lv > A.lv:
		A.lv = lv
		Bus.emit("sfx", "iaiReady", { possessed = true })
		_shake(0.06 + 0.06 * lv)
		_fx("ring", { x = C.x, y = C.y + 0.15, z = C.z, r = 1.2 + 0.7 * lv, lv = lv })
	if not C.ctl or not C.inp.atk: release_charge(A)

func release_charge(A: Dictionary) -> void:
	var lv: int = A.lv
	if lv == 0 or C.air:   # let go at once: a plain swing
		C.act = null
		C.start_cut(true, C.cam_yaw)
		C.act.fresh = false
		return
	var want: float = HAM.leap[lv]
	var yaw: float = C.cam_yaw if C.ctl else C.yaw
	var t = C.pick_target(yaw, 0.6, want + 5.0)
	var dist := want * 0.8
	if t != null:
		dist = clampf(Vector2(t.x - C.x, t.z - C.z).length() - 1.1, 0.5, want)
		C.yaw = atan2(t.x - C.x, t.z - C.z)
	else:
		C.yaw = yaw
	C._start.copy_from(C.P)
	C.vy = HAM.vy[lv]; C.air = true; C.iframe_t = maxf(C.iframe_t, 0.35 + 0.1 * lv)
	C.act = { kind = "hamLeap", t = 0.0, lv = lv, dur = 2.0 * HAM.vy[lv] / 24.0, dist = dist, last = 0.0, player = true }
	Bus.emit("sfx", "jump", { soft = false })

func leap_step(A: Dictionary, t_prev: float) -> void:
	var k := clampf(A.t / A.dur, 0.0, 1.0)
	var d: float = (k - A.last) * A.dist
	A.last = k
	C.x += sin(C.yaw) * d; C.z += cos(C.yaw) * d
	if A.t > A.dur * 0.55: C.trail_samples(A, t_prev, A.t)
	if not C.air and A.t > 0.12: leap_land()

func leap_land() -> void:
	var A: Dictionary = C.act
	C._start.copy_from(C.P)
	C.act = { kind = "seq", M = CapMoves.SPECIAL.hamLand, t = 0.0, player = true }
	ham_slam(A.lv, 1.5)

## the hammer comes down: lv 0 (the combo's third blow) .. 3 (a full charge). Returns how many it struck.
func ham_slam(lv: int, off: float, o := {}) -> int:
	var fx := sin(C.yaw); var fz := cos(C.yaw)
	var cx: float = C.x + fx * off; var cz: float = C.z + fz * off
	var MK := melee_k()
	var R0: float = HAM.r[lv] * (0.8 + 0.09 * float(MK.get("aoe", 2.0))) * float(o.get("rk", 1.0))
	var dmg := art_dmg(HAM.dmg[lv] * float(o.get("dk", 1.0)))
	var n := [0]
	C.for_foes(cx, cz, R0 + 3.0, func(e):
		if not _ev(e, "alive", true) or _ev(e, "kite", false): return
		var ex: float = e.x - cx; var ez: float = e.z - cz
		var d := Vector2(ex, ez).length()
		if d - _rad(e) * 0.6 > R0: return
		n[0] += 1
		var l := d if d > 0.0 else 1.0
		var dm := dmg * (1.0 - 0.45 * clampf(d / R0, 0.0, 1.0))
		var ux := ex / l if d > 0.2 else fx
		var uz := ez / l if d > 0.2 else fz
		if _hp(e) <= dm and n[0] < 24 and home_run(e, ux, uz, dm): return
		C._damage(e, dm, { shred = 1.7, fxDir = Vector2(ux, uz), dtype = "blast" })
		if not _ev(e, "alive", true): C.on_cut(e); return
		fling(e, ux, uz, HAM.fd[lv], HAM.fh[lv] * (0.8 + 0.4 * randf()), { dmg = dm * 0.2, src = C.src }))
	_fx("slam", { x = cx, y = C.ground_y(cx, cz), z = cz, r = R0, lv = lv })
	Bus.emit("sfx", "quake", { x = cx, z = cz, possessed = true })
	Bus.emit("sfx", "slam", { x = cx, z = cz, possessed = true })
	_shake(0.3 + 0.18 * lv)
	if lv >= 3:
		fis.append({ x = cx, z = cz, fx = fx, fz = fz, i = 0, t = 0.0, hits = {}, dmg = art_dmg(HAM.fis.dmg) })
		Bus.emit("sfx", "thunder", { x = cx, z = cz, possessed = true })
	return n[0]

## the third level's fissure: a line of rock spikes tears out from the crater
func fis_step(dt: float) -> void:
	var F: Dictionary = HAM.fis
	for j in range(fis.size() - 1, -1, -1):
		var f: Dictionary = fis[j]
		f.t += dt
		while f.i < F.n and f.t >= f.i * 0.045:
			var L: float = 2.0 + f.i * F.gap
			var w := randf_range(-0.45, 0.45)
			var x: float = f.x + f.fx * L - f.fz * w
			var z: float = f.z + f.fz * L + f.fx * w
			f.i += 1
			_fx("spike", { x = x, y = C.ground_y(x, z), z = z, r = 0.85 + 0.35 * randf() + 0.03 * f.i, i = f.i })
			C.for_foes(x, z, F.r + 1.0, func(e):
				if not _ev(e, "alive", true) or _ev(e, "kite", false) or f.hits.has(e) or Vector2(e.x - x, e.z - z).length() > F.r + _rad(e) * 0.5: return
				f.hits[e] = true
				if _hp(e) <= f.dmg and home_run(e, f.fx, f.fz, f.dmg): return
				C._damage(e, f.dmg, { shred = 1.6, fxDir = Vector2(f.fx, f.fz), dtype = "blast" })
				if not _ev(e, "alive", true): C.on_cut(e); return
				fling(e, f.fx * 0.4 + randf_range(-0.5, 0.5), f.fz * 0.4 + randf_range(-0.5, 0.5), 2.0, 3.0, { dmg = 0.0, src = C.src }))
		if f.i >= F.n: fis.remove_at(j)

## the falling strike with either art (a click in the air)
func art_land(A: Dictionary, a: String) -> void:
	C._start.copy_from(C.P)
	if a == "hammer":
		var hgt := clampf(float(A.get("y0", 1.0)) / 4.5, 0.0, 1.0)
		var n := ham_slam(2 if hgt > 0.55 else 1, 0.7, { dk = 0.8 + 0.5 * hgt })
		if n > 0 and C.ctl and C.inp.get("jump_held", false):   # the bounce: he rides the blow back up
			C.vy = HAM.bounce; C.air = true; C.hop2 = false; C.act = null; C.jump_buf = null; C.iframe_t = maxf(C.iframe_t, 0.3)
			return
		C.act = { kind = "seq", M = CapMoves.SPECIAL.hamLand, t = 0.0, player = true }
		return
	if C.ctl: C.yaw = C.cam_yaw
	var dmg := art_dmg(2.2)
	C.for_foes(C.x, C.z, 5.5, func(e):
		var d := Vector2(e.x - C.x, e.z - C.z).length()
		if not _ev(e, "alive", true) or d > 3.6 + _rad(e) * 0.6: return
		C._damage(e, dmg * (1.0 - 0.3 * clampf(d / 4.0, 0.0, 1.0)), { shred = 1.6 })
		if not _ev(e, "alive", true): C.on_cut(e))
	_fx("ring", { x = C.x, y = C.y + 0.15, z = C.z, r = 3.6, lv = 1 })
	Bus.emit("sfx", "slashBig", { possessed = true }); Bus.emit("sfx", "slam", { possessed = true })
	_shake(0.45)
	var SP := CapMoves.SPECIAL
	C.act = { kind = "seq", M = SP.kkLand if C.rig.w.get("twinKat", false) and C.rig.weaponL else (SP.axLand if C.rig.weaponL else SP.plungeLand), t = 0.0, player = true }

## batch 47: the vaulting kick over the planted hammer (after the overhead blow)
func start_kick(A0: Dictionary) -> void:
	C._start.copy_from(C.P)
	var p: Vector3 = C.rig.to_world(C.rig.weapon.transform * Vector3(0, float(C.rig.w.get("tip", 1.0)) - 0.2, 0))
	var yaw: float = C.cam_yaw if C.ctl else C.yaw
	var t = C.pick_target(yaw, 0.9, 7.0)
	if t != null: C.yaw = C.ang_approach(C.yaw, atan2(t.x - C.x, t.z - C.z), 0.8)
	var dist := clampf(Vector2(t.x - C.x, t.z - C.z).length() - _rad(t) * 0.5 - 0.9, 1.4, 3.6) if t != null else 2.4
	C.act = { kind = "hamKick", t = 0.0, dur = 0.42, dist = dist, last = 0.0, hx = p.x, hy = maxf(C.ground_y(p.x, p.z) + 0.1, p.y), hz = p.z, hits = {}, kicked = false, player = A0.get("player", true) }
	C.iframe_t = maxf(C.iframe_t, 0.3); C.combat_t = C.sim_t

func kick_step(A: Dictionary, t_prev: float, _dt: float) -> void:
	var k := clampf(A.t / A.dur, 0.0, 1.0)
	var e_ := CapMoves.e_io(k)
	var d: float = (e_ - A.last) * A.dist
	A.last = e_
	var fx := sin(C.yaw); var fz := cos(C.yaw)
	C.x += fx * d; C.z += fz * d
	if k > 0.4 and k < 0.72:
		var dmg := art_dmg(1.9)
		C.for_foes(C.x + fx * 1.5, C.z + fz * 1.5, 4.0, func(e):
			if not _ev(e, "alive", true) or A.hits.has(e): return
			var ex: float = e.x - C.x; var ez: float = e.z - C.z
			var al := ex * fx + ez * fz
			var off := absf(ex * fz - ez * fx)
			var r := _rad(e) * 0.7
			if al < -0.6 or al > 2.7 + r or off > 1.25 + r: return
			A.hits[e] = true
			var side := 1.0 if ex * fz - ez * fx > 0.0 else -1.0
			var ux := fx * 0.94 + fz * side * 0.3; var uz := fz * 0.94 - fx * side * 0.3
			if not A.kicked:
				A.kicked = true
				Bus.emit("sfx", "slam", { possessed = true }); _shake(0.3)
			if _hp(e) <= dmg and home_run(e, ux, uz, dmg): return
			C._damage(e, dmg, { shred = 1.5, fxDir = Vector2(fx, fz) })
			if not _ev(e, "alive", true): C.on_cut(e); return
			fling(e, ux, uz, 6.5, 1.9, { dmg = dmg * 0.4, src = C.src }))
	if t_prev / A.dur < 0.7 and k >= 0.7: C.land_k = maxf(C.land_k, 0.5)
	if k >= 1.0:   # the hammer rips free and the next sweep is already coming
		var go: bool = C.buf or (C.ctl and C.inp.atk) or C.nearest_foe(6.0) != null
		C.act = null; C.combo_t = 0.4
		if go:
			C.combo_n = 3
			C.start_cut(A.player, C.cam_yaw if C.ctl else null)
			if C.act: C.act.fresh = false
		else:
			C.combo_n = 1

## batch 42/46: a hammer (or an aoe form's first blow) lands like a quake round where it struck
func hammer_ring(x: float, z: float, dmg: float, r: float, hit_e) -> void:
	var hn := [0]
	C.for_foes(x, z, r, func(o):
		if o == hit_e or not _ev(o, "alive", true) or _ev(o, "kite", false): return
		var d := Vector2(o.x - x, o.z - z).length()
		var k := 1.0 - 0.5 * clampf(d / r, 0.0, 1.0)
		var u := (Vector2(o.x - x, o.z - z) / maxf(d, 0.01) + Vector2(sin(C.yaw), cos(C.yaw)) * 0.7).normalized()
		if _hp(o) <= dmg * k * 0.9 and hn[0] < 8 and home_run(o, u.x, u.y, dmg * k):
			hn[0] += 1; return
		C._damage(o, dmg * k, { dtype = "blast" })
		if _ev(o, "alive", true): fling(o, u.x, u.y, 2.2 * k, 0.9, { src = C.src })
		else: C.on_cut(o))
	_fx("ring", { x = x, y = C.ground_y(x, z) + 0.12, z = z, r = r, lv = 0 })
	_shake(0.18 + 0.04 * r)
	Bus.emit("sfx", "slam", { x = x, z = z, possessed = true })

# ================================================================= the axes
func add_fury(v: float) -> void:
	if rage_t > 0.0: return
	fury_t = C.sim_t
	fury = minf(100.0, fury + v)
	if fury >= 100.0:
		rage_t = AXE.rageT; fury = 100.0
		if C.trail: C.trail.col = Color(2.2, 0.35, 0.2)
		Bus.emit("sfx", "bossRoar", {}); _shake(0.4)
		Bus.emit("captainRage", true)

## an axe bites: the fury grows, a worn foe is finished on the spot
func axe_bite(e, _dmg: float) -> void:
	add_fury(AXE.gain if _ev(e, "alive", true) else AXE.kill)
	if rage_t > 0.0: C.hp = minf(C.hp_max, C.hp + C.hp_max * AXE.heal * (0.4 if _ev(e, "alive", true) else 1.0))
	if _ev(e, "alive", true) and not _ev(e, "boss", false) and not _ev(e, "warlord", false) and not _ev(e, "brute", false) and not _ev(e, "titan", false):
		var mx: float = float(_ev(e, "max_hp", _ev(e, "maxHp", 1e12)))
		if _hp(e) < mx * AXE.exec:
			C._damage(e, 1e12, { dtype = "true" })
			if not _ev(e, "alive", true):
				C.on_cut(e); add_fury(AXE.kill)

func start_whirl() -> void:
	C._start.copy_from(C.P)
	C.act = { kind = "whirl", t = 0.0, left = AXE.whirl.t, total = 0.0, tick = 0.0, wt = 0.0, player = true }
	C.combo_n = 0; C.buf = false; C.combat_t = C.sim_t
	Bus.emit("sfx", "whoosh", { possessed = true, heavy = true })

func whirl_step(A: Dictionary, dt: float) -> void:
	var W: Dictionary = AXE.whirl
	var sp: float = W.spin * (0.85 + 0.15 * fury_rate()) * minf(1.0, 0.35 + A.t * 3.0)
	var y0: float = C.yaw
	A.left -= dt; A.total += dt
	C.combat_t = C.sim_t
	for i in range(1, 5):   # the trail through the spin, four steps a frame
		C.yaw = y0 + sp * dt * i / 4.0
		var bt: Array = C.blade_at(A, A.t)
		if C.trail: C.trail.push(bt[0].lerp(bt[1], 0.4), bt[1], C.sim_t - dt * (4 - i) / 4.0)
	C.vyaw = C.yaw
	A.wt -= dt * sp
	if A.wt <= 0.0:
		A.wt = PI * 1.1
		Bus.emit("sfx", "whoosh", { possessed = true })
	A.tick -= dt * fury_rate()
	if A.tick <= 0.0:
		A.tick = W.tick
		var MK := melee_k()
		var r: float = W.r + C.reach_extra()
		var dmg := art_dmg(W.dmg) * (1.0 + float(MK.get("twin", 0.0)) * 0.7)
		var nk := [0, 0]
		C.for_foes(C.x, C.z, r + 3.0, func(e):
			if not _ev(e, "alive", true): return
			var d := maxf(Vector2(e.x - C.x, e.z - C.z).length(), 0.01)
			if d - _rad(e) * 0.6 > r: return
			nk[0] += 1
			C._damage(e, dmg, { shred = 1.4 })
			axe_bite(e, dmg)
			if not _ev(e, "alive", true): nk[1] += 1)
		if nk[0] > 0: _shake(0.1)
		if nk[1] > 0: A.left = minf(A.left + nk[1] * W.perKill, W.max - A.total)
	if not C.ctl or A.left <= 0.0 or (not C.inp.atk and A.t > 0.25):   # out of it: both axes rip outward
		whirl_cd = C.sim_t + W.cd
		C.yaw = C.cam_yaw if C.ctl else C.yaw
		C.act = null; C.combo_n = 1; C.combo_t = 0.3
		if C.ctl:
			C.start_cut(true, C.cam_yaw)
			if C.act: C.act.fresh = false

## RMB with the axes: they spin out through everything, wheel round and come back to his hands
func throw_axes() -> void:
	if fly_ax.size() or (C.mode != "idle" and C.mode != "move"): return
	var B = C.act
	if B != null and B.kind != "pose" and not (B.kind == "cut" and B.t >= B.M.strikeEnd): return
	var W: Dictionary = AXE.fly
	var yaw: float = C.cam_yaw if C.ctl else C.yaw
	var t = C.pick_target(yaw, 0.45, W.r + 4.0)
	var aim: float = atan2(t.x - C.x, t.z - C.z) if t != null else yaw
	var rr: float = clampf(Vector2(t.x - C.x, t.z - C.z).length() + 3.0, 6.0, W.r) if t != null else W.r
	C.yaw = aim; C.combat_t = C.sim_t
	C._start.copy_from(C.P)
	C.act = { kind = "pose", pose = CapMoves.CP.tx1 if C.rig.weaponL else CapMoves.CP.kesa1, t = 0.0, dur = 0.3, inT = 0.05 }
	for s in ([-1, 1] if C.rig.weaponL else [1]):
		var g: Node3D = Node3D.new()
		var m: Node3D = C.rig.weapon.duplicate()
		m.transform = Transform3D(Basis.from_euler(Vector3(PI / 2, 0, 0)), Vector3(0, 0, -0.35))
		g.add_child(m)
		g.scale = Vector3.ONE * C.rig.scl
		C._root.add_child(g)
		fly_ax.append({ g = g, s = s, t = 0.0, yaw = aim, rr = rr, x0 = C.x, z0 = C.z, y0 = C.y + 1.5, hitO = {}, hitI = {}, px = C.x, pz = C.z, ax = C.x, az = C.z })
	C.rig.weapon.visible = false
	if C.rig.weaponL: C.rig.weaponL.visible = false
	Bus.emit("sfx", "whoosh", { possessed = true, heavy = true }); _shake(0.14)

func fly_step(dt: float) -> void:
	var W: Dictionary = AXE.fly
	var MK := melee_k()
	var back := 0
	for f in fly_ax:
		f.t += dt
		var T: float = W.t * (0.7 + 0.3 * f.rr / W.r)
		var q: float = f.t / T
		var fx := sin(f.yaw); var fz := cos(f.yaw); var rx := -fz; var rz := fx
		var x: float; var z: float
		if q < 1.0:
			var k := CapMoves.ease_k(CapMoves.Ez.OUT, q) * 0.75 + q * 0.25
			var sd: float = -f.s * sin(q * PI * 0.85) * W.side
			x = f.x0 + fx * f.rr * k + rx * sd; z = f.z0 + fz * f.rr * k + rz * sd
			f.ax = x; f.az = z
		else:
			var u := clampf(q - 1.0, 0.0, 1.0)
			var k2 := CapMoves.ease_k(CapMoves.Ez.IN, u) * 0.55 + u * 0.45
			var sd2: float = f.s * sin(u * PI) * W.side * 0.8
			x = lerpf(f.ax, C.x, k2) + rx * sd2; z = lerpf(f.az, C.z, k2) + rz * sd2
			if u >= 1.0: f.done = true; back += 1
		var y := maxf(C.ground_y(x, z) + 1.25, lerpf(f.y0, C.y + 1.5, clampf(q - 1.0, 0.0, 1.0)))
		var hd: float = atan2(x - f.px, z - f.pz) if Vector2(x - f.px, z - f.pz).length_squared() > 1e-6 else f.yaw
		f.hd = hd if not f.has("hd") else C.ang_approach(f.hd, hd, dt * 16.0)
		f.g.position = Vector3(x, y, z)
		f.g.basis = Basis.from_euler(Vector3(f.t * 21.0, f.hd, f.s * 0.28), EULER_ORDER_YZX).scaled(Vector3.ONE * C.rig.scl)
		var H: Dictionary = f.hitO if q < 1.0 else f.hitI
		var dmg := art_dmg(W.dmg) * (1.0 if f.s < 0 else float(MK.get("twin", 1.0)))
		var a := Vector3(f.px, 0, f.pz); var b := Vector3(x, 0, z)
		C.for_foes((x + f.px) / 2.0, (z + f.pz) / 2.0, Vector2(x - f.px, z - f.pz).length() / 2.0 + 3.0, func(e):
			if not _ev(e, "alive", true) or H.has(e): return
			var h: Dictionary = C.seg_seg(a, b, Vector3(e.x, 0, e.z), Vector3(e.x, 0, e.z))
			if h.d > W.w + _rad(e) * 0.7: return
			H[e] = true
			C._damage(e, dmg, { shred = 1.5, fxDir = Vector2(fx, fz) })
			axe_bite(e, dmg))
		f.px = x; f.pz = z
	if back:
		for f in fly_ax.duplicate():
			if f.get("done", false):
				f.g.queue_free(); fly_ax.erase(f)
		if fly_ax.is_empty(): catch_axes(false)

func catch_axes(quiet: bool) -> void:
	for f in fly_ax: f.g.queue_free()
	fly_ax.clear()
	if C.rig:
		C.rig.weapon.visible = true
		if C.rig.weaponL: C.rig.weaponL.visible = true
	if quiet: return
	riposte_t = maxf(riposte_t, 1.1)   # the next cut after the catch is a sure one
	add_fury(6.0)
	Bus.emit("sfx", "parry", { possessed = true }); _shake(0.12)

## every frame: the fury cools, the rage runs out, the axes fly, the ground breaks, the waves cut
func update(_real_dt: float, dt: float) -> void:
	if riposte_t > 0.0: riposte_t -= dt
	if rage_t > 0.0:
		rage_t -= dt
		fury = 100.0 * clampf(rage_t / AXE.rageT, 0.0, 1.0)
		if rage_t <= 0.0:
			rage_t = 0.0; fury = 0.0
			if C.trail: C.trail.col = Color(1.0, 0.97, 0.9)
			Bus.emit("captainRage", false)
	elif fury > 0.0 and C.sim_t - fury_t > AXE.hold:
		fury = maxf(0.0, fury - AXE.decay * dt)
	if art() != "axe":
		if fly_ax.size(): catch_axes(true)
		if rage_t > 0.0: rage_t = 0.0; fury = 0.0
	elif fly_ax.size() and dt > 0.0:
		fly_step(dt)
	if fis.size(): fis_step(dt)
	update_waves(dt)
