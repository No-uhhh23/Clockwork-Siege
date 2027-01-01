class_name CapGunFx
extends RefCounted
## The guns' extras (V6.2 batch 35/47/53): the sniper's scope over the view (Arms.scope, .kscope), the empty cases thrown out of
## the miniguns (Brass) and the hornets' nest on the launchers' back (Hornets: little missiles that hunt the foes around him).

const HORNET := { every = 1.7, n = 4, perLv = 12, nMax = 9, r = 52.0, dmg = 0.17, splash = 2.6, pop = 13.0, v = 46.0, acc = 80.0, turn = 5.0, life = 4.6 }
const BRASS_N := 96
const CASE_L := 0.072      # an empty case in his hands' first-person scale (the belt's own rounds), m
const CASE_R := 0.0095
const CASE_FAR := 1.6      # out of first person they are seen from metres away
const CASE_LIFE := 5.0     # s, most of them spent lying on the ground

var C
# ---- scope
var scope_layer: CanvasLayer
var scope_ui: Control
var scope_on := false
var scope_cyber := false
var scope_kick := 0.0
# ---- brass
var brass: MultiMeshInstance3D
var cases: Array[Case] = []
## one empty case (typed: the pair of guns keeps 60 in the air)
class Case:
	var t := -1.0             # its age; < 0: free
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var q := Basis.IDENTITY   # how it lies in the air, turning about ax at w rad/s
	var ax := Vector3.UP
	var w := 0.0
	var k := 1.0              # size
	var low := 0.0            # above this height there is no ground to meet
	var n := 0                # bounces
	var lie := -1.0           # s since it came down for good; it rolls over into `to`
	var to := Basis.IDENTITY
var brass_i := 0
var _cb := PackedFloat32Array()   # the MultiMesh's rows: sent once a step, not case by case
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
	brass_live = 0.0; _cb.fill(0.0)
	if brass and is_instance_valid(brass): brass.multimesh.visible_instance_count = 0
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
## A spent bottleneck case, turned on a lathe: a struck primer in its head, rim, extractor groove, a body that narrows a little, shoulder,
## neck stained by the heat, a thin lip and a sooty hollow inside. Along +Y, its mouth up, CASE_L long; the captain's own metal shader.
## strips of [height, radius, colour, roughness, metal, shade, kind]: smooth along a strip, a crisp edge between two
static func case_mesh() -> ArrayMesh:
	var br := Color8(196, 141, 70)
	var pol := Color8(208, 154, 80)
	var hot := Color8(142, 92, 66)
	var soot := Color8(52, 40, 32)
	var hole := Color8(20, 15, 12)
	var nick := Color8(176, 164, 146)
	var strips := [
		[[0.028, 0.0, nick, 0.4, 0.9, 0.7, 13.0], [0.024, 0.12, nick, 0.4, 0.9, 0.75, 13.0], [0.012, 0.18, nick, 0.35, 0.9, 1.0, 13.0], [0.012, 0.36, nick, 0.35, 0.9, 1.0, 13.0]],
		[[0.012, 0.36, soot, 0.7, 0.4, 0.3, 5.0], [0.03, 0.39, soot, 0.7, 0.4, 0.2, 5.0], [0.006, 0.43, soot, 0.7, 0.4, 0.4, 5.0]],
		[[0.006, 0.43, br, 0.32, 1.0, 0.9, 6.0], [0.0, 0.5, pol, 0.3, 1.0, 1.0, 6.0], [0.0, 0.9, pol, 0.3, 1.0, 1.0, 6.0]],
		[[0.0, 0.9, pol, 0.26, 1.0, 1.0, 6.0], [0.006, 0.97, pol, 0.26, 1.0, 1.0, 6.0], [0.018, 1.0, pol, 0.26, 1.0, 1.0, 6.0], [0.05, 1.0, pol, 0.26, 1.0, 1.0, 6.0]],
		[[0.05, 1.0, br, 0.4, 1.0, 0.8, 6.0], [0.056, 0.82, br, 0.45, 1.0, 0.35, 6.0], [0.09, 0.82, br, 0.45, 1.0, 0.4, 6.0], [0.12, 0.985, br, 0.35, 1.0, 0.9, 6.0]],
		[[0.12, 0.985, br, 0.28, 1.0, 1.0, 6.0], [0.4, 0.965, pol, 0.25, 1.0, 1.0, 6.0], [0.66, 0.94, br, 0.28, 1.0, 1.0, 6.0], [0.715, 0.925, br.lerp(hot, 0.4), 0.32, 1.0, 1.0, 6.0],
			[0.74, 0.88, br.lerp(hot, 0.7), 0.34, 1.0, 1.0, 6.0], [0.79, 0.73, hot, 0.36, 1.0, 0.95, 6.0], [0.815, 0.685, hot, 0.36, 1.0, 0.9, 6.0], [0.84, 0.675, hot, 0.36, 1.0, 0.95, 6.0],
			[0.95, 0.672, hot.lerp(soot, 0.35), 0.42, 1.0, 1.0, 6.0], [0.99, 0.67, hot.lerp(soot, 0.6), 0.48, 0.9, 1.0, 6.0]],
		[[0.99, 0.67, pol, 0.35, 1.0, 1.0, 6.0], [1.0, 0.64, pol, 0.35, 1.0, 1.0, 6.0], [0.996, 0.585, soot, 0.6, 0.6, 0.7, 5.0]],
		[[0.996, 0.585, soot, 0.8, 0.3, 0.6, 0.0], [0.9, 0.58, hole, 0.95, 0.0, 0.25, 0.0], [0.7, 0.57, hole, 0.95, 0.0, 0.05, 0.0], [0.66, 0.0, hole, 0.95, 0.0, 0.0, 0.0]]]
	const N := 20
	var V := PackedVector3Array(); var Nm := PackedVector3Array(); var Co := PackedColorArray()
	var U := PackedVector2Array(); var U2 := PackedVector2Array(); var Cu := PackedFloat32Array(); var Ix := PackedInt32Array()
	for st: Array in strips:
		var base := V.size()
		for i in st.size():
			var r: Array = st[i]
			var t := Vector2.ZERO   # along the outline (radius, height)
			if i > 0: t += Vector2((r[1] - st[i - 1][1]) * CASE_R, (r[0] - st[i - 1][0]) * CASE_L).normalized()
			if i < st.size() - 1: t += Vector2((st[i + 1][1] - r[1]) * CASE_R, (st[i + 1][0] - r[0]) * CASE_L).normalized()
			t = t.normalized()
			for k in N + 1:
				var a := TAU * k / N
				var o := Vector3(cos(a), 0, sin(a))
				var p := o * (float(r[1]) * CASE_R) + Vector3(0, (float(r[0]) - 0.5) * CASE_L, 0)
				V.append(p); Nm.append((o * t.y - Vector3(0, t.x, 0)).normalized())
				var c: Color = r[2]
				c.a = r[5]
				Co.append(c); U.append(Vector2(r[3], r[4])); U2.append(Vector2(0, r[6]))
				Cu.append_array([p.x * 5.0, p.y * 5.0, p.z * 5.0, 0.0])   # (the grain drawn finer: he is large, a case is small)
		for i in st.size() - 1:
			for k in N:
				var q := base + i * (N + 1) + k
				Ix.append_array([q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1])
	var A := []
	A.resize(Mesh.ARRAY_MAX)
	A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = Nm; A[Mesh.ARRAY_COLOR] = Co; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2
	A[Mesh.ARRAY_CUSTOM0] = Cu; A[Mesh.ARRAY_INDEX] = Ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.surface_set_material(0, load("res://shaders/ks_captain.tres"))
	return m

## the cases' mesh and slots, made before the first shot needs them (KsWarm.captain draws them once)
func brass_ready() -> void:
	if brass != null and is_instance_valid(brass): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = case_mesh()
	mm.instance_count = BRASS_N
	mm.visible_instance_count = 0
	_cb.resize(BRASS_N * 12)
	brass = MultiMeshInstance3D.new()
	brass.multimesh = mm
	brass.top_level = true
	brass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	C.add_child(brass)
	while cases.size() < BRASS_N: cases.append(Case.new())

## where a gun lets its cases go: the port on its inner flank, as it lies in his hands now
func _port(mz: Vector3, left: bool, aimed: bool, sh := false) -> Vector3:
	var A = C.arms
	if sh and C.tpa: return C.tpa.ej_s[int(left)]
	if aimed and A.vm and A.vm.is_inside_tree() and A.vm.visible:
		var v = A.vm.port_world(left)
		if v != null: return v
	var tp = C.tpa
	if not aimed and tp and C.sim_t - tp.mz_t < 0.3 and tp.ej_w != Vector3.ZERO: return tp.ej_wl if left else tp.ej_w
	var s := 1.0 if left else -1.0
	var bk := 0.75 if aimed else 1.15
	return Vector3(mz.x - sin(C.yaw) * bk - cos(C.yaw) * s * 0.1, mz.y + 0.05, mz.z - cos(C.yaw) * bk + sin(C.yaw) * s * 0.1)

func eject(mz: Vector3, left: bool, sh := false) -> void:
	var P: Node = C._n("Perf")
	if P and str(P.get("tier")) == "lite": return
	brass_ready()
	brass_i = (brass_i + 1) % BRASS_N
	var o := cases[brass_i]
	var aimed: bool = C.arms.aimK > 0.5
	var yaw: float = C.cam_yaw if aimed else C.yaw
	var f := Vector3(sin(yaw), 0, cos(yaw))
	var side := Vector3(cos(yaw), 0, -sin(yaw)) * (-1.0 if left != sh else 1.0)   # away from the gun, over its inner flank (the shoulders' guns: outward, clear of his head)
	var p := _port(mz, left, aimed, sh)
	o.p = p
	# flicked out sideways and a little ahead, low: in first person they arc under the crosshair and never come back at his eye
	var v := side * randf_range(1.3, 2.1) + f * (randf_range(0.5, 1.1) if aimed else randf_range(-0.5, 0.3)) + Vector3(C.mvx, 0, C.mvz)
	v.y = randf_range(0.7, 1.3) if aimed else randf_range(1.5, 2.6)
	if aimed and not sh and C.arms.twin(): v += f * 0.5 + Vector3.DOWN * 0.25   # a pair's cases cross under his eye: well ahead of it
	if sh and aimed:   # a shoulder gun's port is beside his eye: out and back over the shoulder, falling at once
		o.p += side * 0.12; v += side * 0.9 - f * 1.4; v.y = randf_range(-0.2, 0.4)
	o.v = v
	# it leaves lying along the barrel, mouth ahead, and tumbles end over end (the port's edge catches its mouth), wobbling a little
	o.q = Basis(f.cross(Vector3.UP), f, Vector3.UP) * Basis(Vector3.UP, randf() * TAU)
	o.ax = (Vector3.UP * randf_range(0.5, 1.0) * (1.0 if left else -1.0) + side * randf_range(-0.5, 0.5) + f * randf_range(-0.35, 0.35)).normalized()
	o.w = randf_range(14.0, 26.0)
	o.low = C.ground_y(p.x, p.z) + 0.7
	o.k = 1.0 if aimed else CASE_FAR
	o.t = 0.0; o.n = 0; o.lie = -1.0
	brass_live = CASE_LIFE + 0.1

func _case_put(i: int, o: Case, k: float) -> void:
	k = maxf(k * o.k, 1e-4)
	var q := o.q
	var b := i * 12
	_cb[b] = q.x.x * k; _cb[b + 1] = q.y.x * k; _cb[b + 2] = q.z.x * k; _cb[b + 3] = o.p.x
	_cb[b + 4] = q.x.y * k; _cb[b + 5] = q.y.y * k; _cb[b + 6] = q.z.y * k; _cb[b + 7] = o.p.y
	_cb[b + 8] = q.x.z * k; _cb[b + 9] = q.y.z * k; _cb[b + 10] = q.z.z * k; _cb[b + 11] = o.p.z

func _brass_step(dt: float) -> void:
	if brass == null or not is_instance_valid(brass): return
	if brass_live <= 0.0:
		brass.multimesh.visible_instance_count = 0
		return
	if dt <= 0.0: return
	brass_live -= dt
	var eye: Vector3 = C.camera.global_position if C.camera and C.arms.aimK > 0.5 else Vector3(0, 1e6, 0)
	var W: Node = C._n("World")
	for i in BRASS_N:
		var o := cases[i]
		if o.t < 0.0: continue
		o.t += dt
		if o.t > CASE_LIFE:
			o.t = -1.0
			_case_put(i, o, 0.0)
			continue
		if o.lie >= 0.15:   # at rest: nothing to work out until it goes
			if o.t > CASE_LIFE - 0.4: _case_put(i, o, (CASE_LIFE - o.t) / 0.4)
			continue
		if o.lie >= 0.0:   # rolling over onto its side
			o.lie += dt
			o.q = o.q.slerp(o.to, clampf(o.lie / 0.15, 0.0, 1.0)).orthonormalized()
			_case_put(i, o, 1.0)
			continue
		o.v.y -= 11.0 * dt
		var p := o.p + o.v * dt
		if p.y < o.low:   # (higher up there is nothing to meet yet)
			var g: float = C.ground_y(p.x, p.z)
			if p.y < g + CASE_R * o.k:
				p.y = g + CASE_R * o.k
				if W and W.has_method("water_at") and g < W.water_at(p.x, p.z) + 0.02:   # into the river: gone under
					o.t = CASE_LIFE
					continue
				_case_lands(o, p)
		o.p = p
		o.q = (Basis(o.ax, o.w * dt) * o.q).orthonormalized()
		# one that comes up against his eye would fill the view: it shrinks away
		_case_put(i, o, smoothstep(0.14, 0.28, eye.distance_to(p)))
	brass.multimesh.buffer = _cb
	brass.multimesh.visible_instance_count = BRASS_N

func _case_lands(o: Case, p: Vector3) -> void:
	o.n += 1
	if o.n < 3 and o.v.y < -0.8:
		o.v = Vector3(o.v.x * 0.5, o.v.y * -randf_range(0.25, 0.42), o.v.z * 0.5)
		o.w *= randf_range(0.4, 0.8)
		o.ax = (o.ax + Vector3(randf_range(-0.6, 0.6), randf_range(-0.3, 0.3), randf_range(-0.6, 0.6))).normalized()
		return
	const E := 0.2   # it comes to lie along the slope
	var up := Vector3(C.ground_y(p.x - E, p.z) - C.ground_y(p.x + E, p.z), 2.0 * E, C.ground_y(p.x, p.z - E) - C.ground_y(p.x, p.z + E)).normalized()
	var y := o.q.y - up * o.q.y.dot(up)
	y = y.normalized() if y.length_squared() > 1e-3 else up.cross(Vector3(0, 0, 1)).normalized()
	o.to = Basis(y.cross(up), y, up)
	o.lie = 0.0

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

## the mouth of cell n of the nest: seven in each pod, a pod in turn (pod_at and _pod in tools/models/dragon_launchers.gd)
static func _cell(n: int) -> Vector3:
	var sx := 1.0 if n % 2 else -1.0; var ax := Vector3(sx * 0.25, 0.938, -0.2376).normalized(); var X := (Vector3.RIGHT - ax * ax.x).normalized(); var w := TAU * ((n / 2) % 7) / 6.0
	return Vector3(sx * 0.115, 0.1875, -0.1015) + ax * 0.25 + (X * cos(w) + X.cross(ax) * sin(w)) * (0.0 if (n / 2) % 7 == 6 else 0.064)

func _launch(e, dmg: float, sk: float, i: int) -> void:
	var v: Vector3
	var d: Vector3
	var back = C.tpa.M.get("back") if C.tpa else null   # (untyped: the nest may be gone with the body it hung on, and a typed variable stops the game on a freed one)
	if is_instance_valid(back) and back.is_inside_tree():   # out of a cell of the nest
		v = back.global_transform * _cell(hornet_c)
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
