class_name CapGunFx
extends RefCounted
## The guns' extras (V6.2 batch 35/47/53): the sniper's scope over the view (Arms.scope, .kscope), the empty cases thrown out of
## the miniguns (Brass) and the hornets' nest on the launchers' back (Hornets: little missiles that hunt the foes around him).

const HORNET := { every = 1.7, n = 4, perLv = 12, nMax = 9, r = 52.0, dmg = 0.17, splash = 2.6, pop = 13.0, v = 46.0, acc = 80.0, turn = 5.0, life = 4.6 }
const BRASS_N := 48

var C
# ---- scope
var scope_layer: CanvasLayer
var scope_ui: Control
var scope_on := false
var scope_cyber := false
var scope_kick := 0.0
# ---- brass
var brass: MultiMeshInstance3D
var cases := []
var brass_i := 0
var brass_live := 0.0
# ---- hornets
var hornets := []
var hornet_t := 0.0
var hornet_c := 0
var hornet_mm: MultiMeshInstance3D
var _later := []   # [t, Callable]

func _init(captain) -> void:
	C = captain

func clear() -> void:
	hornets.clear(); hornet_t = 0.0; _later.clear()
	for o in cases: o.t = -1.0
	if scope_layer: scope_layer.visible = false

# ================================================================= the scope
class ScopeDraw extends Control:
	var fx
	func _draw() -> void:
		var sz := size
		var R := minf(sz.x, sz.y) * 0.41
		var c := Vector2(sz.x * 0.5, sz.y * 0.5 - fx.scope_kick * 3.0 * sz.y / 100.0)
		var cy: bool = fx.scope_cyber
		var dark := Color8(3, 8, 11) if cy else Color8(5, 4, 4)
		# the black outside the lens: a thick ring, wide enough to cover the corners
		var outer := sz.length()
		draw_arc(c, (R + outer) * 0.5, 0.0, TAU, 96, dark, outer - R + 2.0, true)
		draw_arc(c, R - 2.0, 0.0, TAU, 96, Color(0.23, 0.9, 1.0, 0.5) if cy else Color(0.04, 0.03, 0.02, 0.85), 4.0, true)
		var line := Color(0.23, 0.9, 1.0, 0.72) if cy else Color(0.04, 0.03, 0.02, 0.9)
		var w := 1.0 if cy else 2.0
		draw_line(c - Vector2(R, 0), c + Vector2(R, 0), line, w)
		draw_line(c - Vector2(0, R), c + Vector2(0, R), line, w)
		draw_circle(c, 6.0, Color(1, 0.35, 0.23, 0.35))
		draw_circle(c, 3.0, Color8(255, 90, 58))

func scope(ST: Dictionary, rdt: float) -> void:
	var A = C.arms
	scope_kick = A.kick
	var on: bool = ST.get("scope", false) and not A.is_melee() and A.aimK > 0.62 and C.ctl
	if scope_layer == null:
		if not on: return
		scope_layer = CanvasLayer.new()
		scope_layer.layer = 5
		scope_ui = ScopeDraw.new()
		scope_ui.fx = self
		scope_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
		scope_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scope_layer.add_child(scope_ui)
		C.add_child(scope_layer)
	scope_on = on
	scope_cyber = ST.get("cyber", false)
	scope_ui.modulate.a = move_toward(scope_ui.modulate.a, 1.0 if on else 0.0, rdt / 0.12)
	scope_layer.visible = scope_ui.modulate.a > 0.01
	if scope_layer.visible: scope_ui.queue_redraw()

# ================================================================= the empty cases
func eject(mz: Vector3, left: bool) -> void:
	var P: Node = C._n("Perf")
	if P and str(P.get("tier")) == "lite": return
	if brass == null or not is_instance_valid(brass):
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.026; cyl.bottom_radius = 0.028; cyl.height = 0.15; cyl.radial_segments = 7; cyl.rings = 0
		var m := StandardMaterial3D.new()
		m.albedo_color = Color8(196, 146, 62); m.metallic = 1.0; m.roughness = 0.28
		cyl.material = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cyl
		mm.instance_count = BRASS_N
		mm.visible_instance_count = 0
		brass = MultiMeshInstance3D.new()
		brass.multimesh = mm
		brass.top_level = true
		C.add_child(brass)
		while cases.size() < BRASS_N: cases.append({ t = -1.0 })
	brass_i = (brass_i + 1) % BRASS_N
	var o: Dictionary = cases[brass_i]
	var s := 1.0 if left else -1.0
	var fx: float = sin(C.yaw)
	var fz: float = cos(C.yaw)
	var rx: float = cos(C.yaw)
	var rz: float = -sin(C.yaw)   # (rx, rz): his left; the port is on each gun's inner flank
	var bk := 0.75 if C.arms.aimK > 0.5 else 1.15
	o.x = mz.x - fx * bk - rx * s * 0.1; o.y = mz.y + 0.05; o.z = mz.z - fz * bk - rz * s * 0.1
	var v := 2.2 + randf() * 1.4
	o.vx = -rx * s * v * 0.6 - fx * 0.8 + C.mvx * 0.6; o.vy = 2.4 + randf() * 1.6; o.vz = -rz * s * v * 0.6 - fz * 0.8 + C.mvz * 0.6
	o.a = randf() * 6.0; o.b = randf() * 6.0; o.w = 12.0 + randf() * 16.0; o.t = 0.0; o.n = 0
	brass_live = 1.8

func _brass_step(dt: float) -> void:
	if brass == null or not is_instance_valid(brass): return
	if brass_live <= 0.0:
		brass.multimesh.visible_instance_count = 0
		return
	brass_live -= dt
	var k := 0
	for o in cases:
		if o.t < 0.0: continue
		o.t += dt
		if o.t > 1.7: o.t = -1.0; continue
		o.vy -= 15.0 * dt; o.x += o.vx * dt; o.y += o.vy * dt; o.z += o.vz * dt
		var gy: float = C.ground_y(o.x, o.z) + 0.04
		if o.y < gy:
			o.y = gy
			if o.n < 2 and o.vy < -1.0:
				o.n += 1; o.vy *= -0.4; o.vx *= 0.5; o.vz *= 0.5; o.w *= 0.5
			else:
				o.n += 1; o.vx = 0.0; o.vy = 0.0; o.vz = 0.0; o.w = 0.0
		o.a += o.w * dt; o.b += o.w * 0.7 * dt
		var sc: float = maxf(0.01, (1.7 - o.t) / 0.3) if o.t > 1.4 else 1.0
		var b := Basis.from_euler(Vector3(o.a + PI / 2, o.b, 0)).scaled(Vector3.ONE * sc)
		brass.multimesh.set_instance_transform(k, Transform3D(b, Vector3(o.x, o.y, o.z)))
		k += 1
	brass.multimesh.visible_instance_count = k

# ================================================================= the hornets
func _targets() -> Array:
	var out := []
	var fx: float = sin(C.cam_yaw)
	var fz: float = cos(C.cam_yaw)
	C.for_foes(C.x, C.z, HORNET.r, func(e):
		if not C.ev(e, "alive", true) or C.ev(e, "untargetable", false): return
		var dx: float = e.x - C.x
		var dz: float = e.z - C.z
		var d := maxf(Vector2(dx, dz).length(), 1.0)
		out.append([d * (1.25 - 0.45 * (dx * fx + dz * fz) / d) - (12.0 if C.ev(e, "boss", false) else 0.0), e]))
	out.sort_custom(func(a, b): return a[0] < b[0])
	return out.map(func(o): return o[1])

func trigger() -> void:
	if hornet_t > 0.0: return
	var T := _targets()
	if T.is_empty():
		hornet_t = 0.4
		return
	var A = C.arms
	var ST: Dictionary = A.stage()
	var RS: Dictionary = A.ranged_stats()
	var n := mini(HORNET.nMax, HORNET.n + int(floor(float(A.lv.get(A.main, 0)) / HORNET.perLv)))
	var dmg: float = C.dmg_base * RS.dmg * HORNET.dmg
	hornet_t = HORNET.every * float(ST.rate) / RS.rate
	var sk: float = RS.splash / maxf(0.01, float(ST.get("splash", 1.0)))
	for i in n:
		_later.append([C.sim_t + i * 0.07, func():
			if C.mode == "down": return
			var e = T[i % T.size()]
			if not C.ev(e, "alive", true):
				var al := T.filter(func(q): return C.ev(q, "alive", true))
				e = al[0] if al.size() else null
			if e != null: _launch(e, dmg, sk, i)])
	C.snd("salvo", { x = C.x, z = C.z, possessed = true })

func _launch(e, dmg: float, sk: float, i: int) -> void:
	var v: Vector3
	var d: Vector3
	var back: Node3D = C.tpa.M.get("back") if C.tpa else null
	if back and is_instance_valid(back) and back.is_inside_tree():   # out of a cell of the nest (the cells' own spots weren't exported: spread over its top)
		var cells := [Vector3(-0.08, 0.16, 0.0), Vector3(0.08, 0.16, 0.0), Vector3(-0.08, 0.06, -0.04), Vector3(0.08, 0.06, -0.04)]
		v = back.global_transform * cells[hornet_c % cells.size()]
		hornet_c += 1
		d = (back.global_basis * Vector3(0, 1, -0.35)).normalized()
	else:
		v = Vector3(C.x, C.y + 2.6, C.z)
		d = Vector3(randf() - 0.5, 1.0, randf() - 0.5).normalized()
	d.x += (randf() - 0.5) * 0.35; d.z += (randf() - 0.5) * 0.35
	d = d.normalized()
	var h := { p = v, vel = d * HORNET.pop + Vector3(C.mvx, 0, C.mvz), t = 0.0, e = e, tp = Vector3(e.x, C.ev(e, "y", 0.0), e.z), dmg = dmg, sk = sk,
		w = randf() * TAU, pp = v, sm = 0.0, sn = 0, ws = (1.0 if i % 2 else -1.0) * (7.0 + randf() * 5.0), lit = false }
	hornets.append(h)
	if C.arms.aimK <= 0.5:
		C.fx("muzzle", [v.x, v.y, v.z, d.x, d.y, d.z, 0.9])
		if C.fx_spend(1): C.fx("smoke", [v.x, v.y, v.z, 2, 0.5, [0.6, 0.58, 0.55], 0.35, 0.8, 0.7])

func _fly(h: Dictionary, dt: float) -> bool:
	h.t += dt
	var e = h.e
	if e == null or not C.ev(e, "alive", true):
		var best := [18.0 * 18.0, null]
		C.for_foes(h.p.x, h.p.z, 18.0, func(q):
			if not C.ev(q, "alive", true): return
			var d2 := Vector2(q.x - h.p.x, q.z - h.p.z).length_squared()
			if d2 < best[0]: best[0] = d2; best[1] = q)
		h.e = best[1]
		e = h.e
	if e != null:
		h.tp = Vector3(e.x, float(C.ev(e, "y", 0.0)) + C.ev(e.def, "center", 0.6) * C.ev(e, "scale", 1.0), e.z)
	if h.t < 0.26:   # out of its cell, hanging
		h.vel.y -= 22.0 * dt; h.vel.x *= 1.0 - 2.0 * dt; h.vel.z *= 1.0 - 2.0 * dt
	else:
		if not h.lit:
			h.lit = true
			h.pp = h.p; h.pt = h.t; h.out = 0.0
			if C.fx_spend(0.5): C.fx("sparks", [h.p.x, h.p.y, h.p.z, 4, 5.0, [4, 2.2, 0.8], 0.25, 0.05])
		var dv: Vector3 = h.tp - h.p
		var dl := maxf(dv.length(), 1e-3)
		# a corkscrew that tightens as it closes
		var wob := minf(0.42, dl * 0.02) * maxf(0.0, 1.0 - h.t * 0.35)
		h.w += h.ws * dt
		var want := dv / dl + Vector3(cos(h.w) * wob, sin(h.w) * wob + minf(0.5, dl * 0.012) * maxf(0.0, 0.9 - h.t), sin(h.w + 1.3) * wob)
		want = want.normalized()
		var sp := maxf(h.vel.length(), 1.0)
		var u: Vector3 = h.vel / sp
		var k := minf(1.0, HORNET.turn * (0.35 + h.t * 1.7) * dt)
		var nd := (u + (want - u) * k).normalized()
		sp = minf(HORNET.v, sp + HORNET.acc * dt)
		h.vel = nd * sp
		var rr: float = (C.ev(e.def, "rad", 1.0) * C.ev(e, "scale", 1.0) * 0.8 + 0.5) if e != null else 0.6
		if dl < rr + sp * dt:
			_boom(h)
			return false
	h.p += h.vel * dt
	var gy: float = C.ground_y(h.p.x, h.p.z)
	if h.p.y < gy + 0.05 and h.t > 0.3:
		h.p.y = gy + 0.1
		_boom(h)
		return false
	if h.t > HORNET.life:
		_boom(h)
		return false
	h.sm -= dt
	if h.sm <= 0.0 and h.lit:   # its trail: a hot thread and puffs of smoke
		h.sm = 0.016
		var b: Vector3 = h.p - h.vel.normalized() * 0.3
		var F: Node = C._n("FX")
		if F: F.rib.trail(h.pp, b, 0.06, [1.9, 0.8, 0.22], 0.24, h.t - h.pt, h.out)
		h.out += h.pp.distance_to(b); h.pt = h.t
		h.pp = b
		h.sn += 1
		if h.sn % 3 == 0 and C.fx_spend(0.4):
			C.fxa("alpha", [b.x, b.y, b.z, (randf() - 0.5) * 0.4, 0.3, (randf() - 0.5) * 0.4, 0.75, 0.14, 0.62, [0.7, 0.68, 0.65], 0.3, null, 0.0, 1.0, 0.0, randf() * 6.0, 1.0])
	elif not h.lit: h.pp = h.p
	return true

var _boom_t := -9.0
func _boom(h: Dictionary) -> void:
	var r: float = HORNET.splash * h.sk
	var p: Vector3 = h.p
	C.for_foes(p.x, p.z, r, func(e):
		if C.ev(e, "alive", true): C._damage_kind(e, h.dmg * (1.0 - 0.5 * Vector2(e.x - p.x, e.z - p.z).length() / (r + 0.01)), "blast"))
	C.fx("light", [p.x, p.y + 0.3, p.z, 6.0, [3, 1.6, 0.6], 0.14])
	if C.fx_spend(3):
		C.fx("fire", [p.x, p.y + 0.1, p.z, 5, 0.8, 0.38])
		C.fx("smoke", [p.x, p.y + 0.3, p.z, 2, 0.9, [0.24, 0.22, 0.21], 0.45, 1.1, 1.0])
		C.fx("ring", [p.x, p.y + 0.1, p.z, 1.5, [3, 1.6, 0.6], 0.22])
	C.fx("sparks", [p.x, p.y + 0.2, p.z, 9, 8.0, [4, 2.2, 0.8], 0.4, 0.08])
	var G: Node = C._n("Ground")
	if G and G.has_method("blast"): G.blast(p.x, p.y, p.z, 1.5, "blast", C.src)
	if not (_boom_t > C.real_t - 0.09):
		_boom_t = C.real_t
		C.snd("boom", { x = p.x, z = p.z, size = "S" })

func _draw_hornets() -> void:
	if hornets.is_empty():
		if hornet_mm and is_instance_valid(hornet_mm): hornet_mm.multimesh.visible_instance_count = 0
		return
	if hornet_mm == null or not is_instance_valid(hornet_mm):
		var ps: PackedScene = KsData.model("projectiles", "hornet")
		var mesh: Mesh = null
		if ps:
			var inst := ps.instantiate()
			var mis := inst.find_children("*", "MeshInstance3D", true, false)
			if mis.size(): mesh = (mis[0] as MeshInstance3D).mesh
			inst.free()
		if mesh == null:
			var cm := CapsuleMesh.new(); cm.radius = 0.06; cm.height = 0.4; mesh = cm
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = 64
		hornet_mm = MultiMeshInstance3D.new()
		hornet_mm.multimesh = mm
		hornet_mm.top_level = true
		C.add_child(hornet_mm)
	var n := mini(hornets.size(), 64)
	for i in n:
		var h: Dictionary = hornets[i]
		var d: Vector3 = h.vel.normalized() if h.vel.length() > 1e-5 else Vector3.UP
		hornet_mm.multimesh.set_instance_transform(i, Transform3D(Basis(CapTPA._arc(Vector3(0, 0, 1), d)).scaled(Vector3.ONE * 0.62), h.p))
	hornet_mm.multimesh.visible_instance_count = n

# ================================================================= per frame
func update(dt: float, rdt: float) -> void:
	var A = C.arms
	scope(A.stage() if not A.is_melee() else {}, rdt)
	hornet_t = maxf(0.0, hornet_t - dt)
	var i := 0
	while i < _later.size():
		if C.sim_t >= _later[i][0]:
			var f: Callable = _later[i][1]
			_later.remove_at(i)
			f.call()
		else:
			i += 1
	_brass_step(dt)
	var keep := []
	for h in hornets:
		if _fly(h, dt): keep.append(h)
	hornets = keep
	_draw_hornets()
