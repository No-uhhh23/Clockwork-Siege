class_name KsMateShow
extends RefCounted
## Co-op: the lightning, the storm, the hammer's engines and the Siegebreaker's round of the OTHER player's captain, drawn in this copy.
## The same code draws them as for his own captain (CapStorm, CapArt, HamJets): it is given a stand-in body (Body) whose rig is the mate's. His copy
## sends only what happened and where (KsShow); nothing here hurts a foe, shakes his own act or stops the time.

const NEAR := Vector2(45.0, 95.0)   # m from the storm: its darkness is whole .. gone
const SKY_LONG := 9.0               # s: a storm whose end never came is over

class Hands extends RefCounted:
	var b: Body
	func is_melee() -> bool: return b.rig != null and str(b.rig.w.get("kind", "")) in ["axe", "hammer"]

## what CapStorm and CapArt ask of a captain, and no more
class Body extends RefCounted:
	var rig: CapRig
	var arms := Hands.new()
	var pilot: Variant = null
	var mode := "idle"
	var act: Variant = null
	var staged := Callable()
	var sim_t := 0.0
	var ctl := false        # the storm's darkness lies on this screen
	var x := 0.0
	var y := 0.0
	var z := 0.0
	var yaw := 0.0
	var rocks: Variant = null
	var trail: CapTrail
	var trail_l: CapTrail
	var _root: Node3D
	func _n(n: String) -> Node: return Captain._n(n)
	func ev(o: Variant, k: String, d: Variant = null) -> Variant: return Captain.ev(o, k, d)
	func fx(m: StringName, a: Array) -> void: Captain.fx(m, a)
	func fxa(m: StringName, a: Array) -> void: Captain.fxa(m, a)
	func fx_spend(n: float) -> bool: return Captain.fx_spend(n)
	func fx_after(t: float, fn: Callable) -> void: Captain.fx_after(t, fn)
	func snd(n: String, o := {}) -> void:   # heard from where it is
		var q: Dictionary = o.duplicate(); q.erase("possessed"); q.x = o.get("x", x); q.z = o.get("z", z); Captain.snd(n, q)
	func ground_y(px: float, pz: float) -> float: return Captain.ground_y(px, pz)
	func ground_splash(px: float, pz: float, r: float) -> bool: return Captain.ground_splash(px, pz, r)
	func world_built() -> bool: return Captain.world_built()
	func cam_shake(k: float) -> void: Captain.cam_shake_at(k * 0.6, x, z)
	func cam_shake_at(k: float, px: float, pz: float) -> void: Captain.cam_shake_at(k, px, pz)
	func view_kick(_u: float, _l: float, _r: float, _f: float) -> void: pass
	func cam_push(_x: float, _y: float, _z: float, _k: float) -> void: pass
	func _game(_m: StringName, _a: Array) -> void: pass
	func tell(_k: int, _a: Array) -> void: pass
	func damp(a: float, b: float, l: float, dt: float) -> float: return Captain.damp(a, b, l, dt)
	func sat(v: float) -> float: return clampf(v, 0.0, 1.0)
	func _reduce_flash() -> bool: return Captain._reduce_flash()

var C := Body.new()
var art: CapArt
var seen := {}          # kind -> how many were drawn (tests)
var _q: Array = []      # [when, kind, numbers]: each waits as long as his pose does, so the stroke and the arm that calls it come together

func _init() -> void:
	C.arms.b = C; art = CapArt.new(C); art.storm.own = false; art.burn = 0.0

func take(d: Array, at: float) -> void:
	for m in d: _q.append([at, m[0], m[1]])
	while _q.size() > 200: _q.pop_front()

## another body or weapon, or he is gone: whatever still burned goes out
func reset() -> void:
	_q.clear(); C.act = null; art.storm.clear()
	if art.jets and is_instance_valid(art.jets): art.jets.queue_free()
	art.jets = null
	if C.trail_l and is_instance_valid(C.trail_l): C.trail_l.queue_free()
	C.trail_l = null; C.rig = null

## after the mate's pose (KsMate.draw). now = his clock here, fl = the flags of the pose drawn
func draw(rig: CapRig, trail: CapTrail, fl: int, now: float, dt: float) -> void:
	C.rig = rig; C.trail = trail; C._root = rig.root.get_parent(); C.rocks = Captain.rocks; C.sim_t = now
	if C._root == null: return
	var p: Vector3 = rig.g.transform.origin; C.x = p.x; C.y = p.y; C.z = p.z; var f: Vector3 = rig.g.transform.basis.z; C.yaw = atan2(f.x, f.z)
	C.mode = "idle" if rig.g.visible else "tower"
	var St: CapStorm = art.storm; var on := St.fits() and rig.g.visible
	var mine: CapStorm = Captain.art.storm
	var away := Vector2(Captain.x - C.x, Captain.z - C.z).length()
	C.ctl = Captain.ctl; St.veil_k = (1.0 - smoothstep(NEAR.x, NEAR.y, away)) * (1.0 - mine._dark)   # (two storms at once: one darkness)
	if not St.on(): C.act = { kind = "cut" } if fl & 128 and on else null
	while _q.size() and _q[0][0] <= now: var m: Array = _q.pop_front(); _do(m[1], m[2])
	if St.on():
		var S: Dictionary = C.act; S.p += dt; S.t += dt
		var h := St.heads()
		if h.size(): S.wheel = atan2(h[0].x - C.x, h[0].z - C.z)
		if not on or S.t > SKY_LONG or S.ph == "land" and S.p > CapStorm.T.land: C.act = null
	St.show(dt)
	if on or trail != null and art.art() == "hammer": _smear(fl)
	art.burn = KsShow.BURN[(fl >> 4) & 7]
	art.ham_burn(dt, Vector3.ZERO)

## the smear behind his weapon has the weapon's own colour; the left axe draws one too
func _smear(fl: int) -> void:
	if art.art() == "hammer":
		if fl & 4: art.ham_trail()
		return
	if C.trail_l == null or not is_instance_valid(C.trail_l): C.trail_l = CapTrail.new(); C._root.add_child(C.trail_l)
	if fl & 4 and not art.storm._out():
		art.axe_trail()
		var W: Transform3D = C.rig.weaponL.global_transform
		C.trail_l.push(W * Vector3(0, float(C.rig.w.get("base", 0.1)), 0), W * Vector3(0, float(C.rig.w.get("tip", 0.9)), 0), C.sim_t)
	C.trail_l.update(C.sim_t)

func _ph(ph: String) -> void:
	if art.storm.on(): C.act.ph = ph; C.act.p = 0.0

func _do(k: int, a: PackedFloat32Array) -> void:
	var St: CapStorm = art.storm
	if k == KsShow.SHOT: _shot(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5])); _count(k); return
	if k == KsShow.HOP: KsU.fx(&"bolt", Array(a) + [[1.6, 2.6, 4.2], 0.11, 0.18, 1]); _count(k); return
	if k == KsShow.SLAM:
		if art.art() == "hammer": art.slam_look(a[0], a[1], clampi(int(a[2]), 0, 3), clampf(a[3], 1.0, 16.0)); _count(k)
		return
	if not St.fits(): return
	_count(k)
	match k:
		KsShow.CALL:
			St._need(); C.act = { kind = "storm", ph = "call", t = 0.0, p = 0.0, struck = false, wheel = 0.0 }; St.charge = 0.0
			C.snd("capStormCall")
		KsShow.BOLT: if St.on(): C.act.struck = true; St.bolt_look(Vector3(a[0], a[1], a[2]))
		KsShow.FLY: _ph("fly"); C.snd("capAxeThrow")
		KsShow.STROKE: St._need(); St.stroke_look(Vector3(a[0], a[1], a[2]), a[3] > 0.5, int(a[4]))
		KsShow.GATHER: _ph("gather"); C.snd("capAxeCatch")
		KsShow.DIVE: _ph("dive"); C.snd("capPlunge")
		KsShow.LAND: _ph("land"); St._need(); St.land_look(a[0], a[1])
		KsShow.END: if St.on(): C.act = null
		KsShow.FULL: St.charge = CapStorm.NEED; C.fx(&"ring", [C.x, C.y + 0.2, C.z, 3.4, [1.2, 2.2, 4.0], 0.5, 1.2]); C.snd("capStormReady")
		KsShow.ZAP: St.zap_look(a[0], a[1], a[2])
		KsShow.LEAP: St.leap_look(a[0], a[1], a[2])
func _count(k: int) -> void: seen[k] = int(seen.get(k, 0)) + 1

var _gun := {}
## the Siegebreaker: its flash and side blasts, and a round that flies, tears the air and bursts like the real one but takes nothing from anybody
func _shot(m: Vector3, t: Vector3) -> void:
	if _gun.is_empty():
		for l in Captain.arms.paths().values(): for st in l.stages: if st.get("wave"): _gun = st
	var s := _gun
	if s.is_empty() or m.distance_to(t) < 0.5: return
	var d := (t - m).normalized(); var l := maxf(0.05, Vector2(d.x, d.z).length()); var fx := d.x / l; var fz := d.z / l; var o := m + Vector3(fx, d.y / l, fz) * 0.12
	C.fx(&"muzzle", [o.x, o.y, o.z, fx, d.y / l, fz, 1.5, [1.2, 3.2, 4.4]])
	for k in [-1.0, 1.0]: C.fx(&"muzzle", [o.x, o.y, o.z, fz * k * 0.92 + fx * 0.38, 0.04, -fx * k * 0.92 + fz * 0.38, 0.9, [1.0, 2.6, 3.4]])
	C.fx(&"beam_ring", [o.x, o.y, o.z, o.x + fx * 3.0, o.y + d.y / l * 3.0, o.z + fz * 3.0, 0.2, [0.35, 1.7, 2.3], { speed = 16.0, grow = 3.5, w = 0.032 }])
	C.snd(str(s.get("sfx", "shot")), { x = m.x, z = m.z })
	var W: Dictionary = s.wave.duplicate(); W.max = 0; W.br = 0.0
	Combat.fire({ kind = "bullet", scl = s.get("scl", 1.0), grav = 0.0, x = m.x, y = m.y, z = m.z, tx = t.x, ty = t.y, tz = t.z, speed = float(s.speed), dmg = 0.0, pierce = int(s.pierce),
		range = float(s.range) + 6.0, splash = 0.0, manual = true, wave = W, src = null, dtype = "pierce", tracer = [0.5, 2.4, 3.2], fx = {}, st = {} })
