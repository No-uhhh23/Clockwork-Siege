class_name CapRocks
extends Node3D
## V6.2 Rocks + Cracks (batch 46, game.js ~39782-39840): the hammer's broken ground. Rocks: a pool of 48 rock spikes (four leaning
## five-sided stones, V6.2's builder rebuilt here, colours kept) that punch up out of the earth and sink back. Cracks: 14 slots of dark
## jagged lines laid on the ground (10 arms x 5 segments), red hot for a moment under a full charge, fading out.
## Owned by Captain (Captain.rocks), stepped from Captain.step.

const N := 48
const CN := 14
const ARMS := 10
const SEG := 5

var C   # the Captain
var list: Array = []
var cracks: Array = []   # {slot, t, life, hot, quads: PackedVector3Array}
var _ci := 0
var _mm: MultiMesh
var _mmi: MultiMeshInstance3D
var _cr: MeshInstance3D
var _im := ImmediateMesh.new()

func _init(cap) -> void:
	C = cap
	name = "CapRocks"
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = _rock_mesh()
	_mm.instance_count = N
	_mm.visible_instance_count = 0
	_mmi = MultiMeshInstance3D.new(); _mmi.multimesh = _mm
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.96
	_mmi.material_override = m
	add_child(_mmi)
	_cr = MeshInstance3D.new(); _cr.mesh = _im
	_cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.vertex_color_use_as_albedo = true
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	cm.no_depth_test = false
	cm.render_priority = 3
	_cr.material_override = cm
	add_child(_cr)

## four leaning slabs of broken ground, worn round at the edges (until Jan 1 five-sided pyramids ending in points, and paler than they were painted:
## they read as steel spikes)
static func _rock_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := ["#86684a", "#967654", "#6e543c", "#a0845f"]
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	const SIDES := 9
	const UP := [0.0, 0.3, 0.62, 0.86, 0.97, 1.0]; const WIDE := [1.0, 0.98, 0.86, 0.62, 0.3, 0.0]
	var at := 0
	for k in 4:
		var a := k * 1.7
		var r := 0.3 if k else 0.0
		var h := 0.8 if k else 1.3
		var b := Basis.from_euler(Vector3(sin(a) * (0.55 if k else 0.14), rng.randf() * TAU, cos(a) * (0.55 if k else 0.1)))
		var o := Vector3(cos(a) * r, h * 0.32, sin(a) * r)
		var r0 := 0.42 - 0.06 * k
		var bump := []
		for i in SIDES: bump.append(0.82 + 0.3 * rng.randf())
		var skew := Vector2(rng.randf() - 0.5, rng.randf() - 0.5) * 0.34
		for j in UP.size():
			for i in SIDES:
				var th := TAU * i / SIDES; var w: float = r0 * WIDE[j] * lerpf(bump[i], 1.0, 0.25 * j / UP.size()) * rng.randf_range(0.86, 1.12)
				st.set_color(Color(cols[k]).darkened(0.32 * (1.0 - UP[j])).lightened(0.1 * UP[j])); st.set_smooth_group(0)
				st.add_vertex(o + b * (Vector3(cos(th) * w + skew.x * UP[j] * r0, (UP[j] - 0.5) * h + 0.05 * sin(th * 2.0 + k) * WIDE[j], sin(th) * w * 0.66 + skew.y * UP[j] * r0)))
		for j in UP.size() - 1:
			for i in SIDES:
				var q := at + j * SIDES + i; var q1 := at + j * SIDES + (i + 1) % SIDES
				for v in [q, q1, q + SIDES, q1, q1 + SIDES, q + SIDES]: st.add_index(v)
		at += UP.size() * SIDES
	st.generate_normals()
	return st.commit()

func add_rock(x: float, z: float, s: float, delay: float) -> void:
	if C.world_wet(x, z) > 0.0: C.ground_splash(x, z, 0.5); return
	if list.size() >= N: list.pop_front()
	var tip := 1.0 if randf() < 0.3 else 0.0   # some are thrown over and lie, and they come in all sizes: broken ground, not a ring of posts
	list.append({ x = x, z = z, y = C.ground_y(x, z) - 0.1 * s * tip, s = s * lerpf(0.5, 1.35, pow(randf(), 1.3)), r = randf() * TAU, tx = (randf() - 0.5) * 0.5 + tip * (1.15 if randf() < 0.5 else -1.15), tz = (randf() - 0.5) * 0.5, t = -delay, hold = 0.7 + randf() * 0.5 })

func add_crack(x: float, z: float, r: float, hot: float) -> void:
	if not C.world_built() or C.world_wet(x, z) > 0.0: return
	var slot := _ci % CN
	_ci += 1
	var q := PackedVector3Array()
	var a0 := randf() * TAU
	var last = null
	for a in ARMS:
		var fork: bool = last != null and a % 3 == 2
		var ln := r * ((0.4 + 0.25 * randf()) if fork else (0.6 + 0.45 * randf()))
		var th: float = (last.th + (-1.0 if randf() < 0.5 else 1.0) * 0.65) if fork else a0 + (a + randf() * 0.5) / ARMS * TAU
		var px: float = last.mx if fork else x
		var pz: float = last.mz if fork else z
		var w := (0.035 + 0.012 * r) * (0.6 if fork else 1.0)
		var mx := x
		var mz := z
		var y0: float = C.ground_y(px, pz) + 0.05
		for s in SEG:
			var t2 := th + (randf() - 0.5) * 1.1
			var d := ln / SEG * (0.8 + randf() * 0.4)
			var nx := px + cos(t2) * d
			var nz := pz + sin(t2) * d
			var ny: float = C.ground_y(nx, nz) + 0.05
			var w1 := w * 0.72 if s < SEG - 1 else 0.0
			var sx := -sin(t2)
			var sz := cos(t2)
			var v := [Vector3(px + sx * w, y0, pz + sz * w), Vector3(px - sx * w, y0, pz - sz * w), Vector3(nx + sx * w1, ny, nz + sz * w1), Vector3(nx - sx * w1, ny, nz - sz * w1)]
			for k in [0, 1, 2, 1, 3, 2]: q.append(v[k])
			px = nx; pz = nz; y0 = ny; w = w1
			if s == 1: mx = nx; mz = nz
		if not fork: last = { th = th, mx = mx, mz = mz }
	cracks = cracks.filter(func(c): return c.slot != slot)
	cracks.append({ slot = slot, t = 0.0, life = 2.4 + r * 0.12, hot = hot, q = q })

func clear() -> void:
	list.clear(); cracks.clear(); _mm.visible_instance_count = 0; _im.clear_surfaces()

func update(dt: float) -> void:
	if list.size() or _mm.visible_instance_count:
		for i in range(list.size() - 1, -1, -1):
			list[i].t += dt
			if list[i].t > list[i].hold + 0.7: list.remove_at(i)
		var n := 0
		for o in list:
			if o.t < 0.0: continue
			var up: float
			if o.t < 0.11: up = (1.0 - pow(1.0 - o.t / 0.11, 3.0)) * 1.12
			elif o.t < 0.2: up = 1.12 - 0.12 * (o.t - 0.11) / 0.09
			elif o.t < o.hold: up = 1.0
			else: up = maxf(0.0, 1.0 - (o.t - o.hold) / 0.7)
			var b := Basis.from_euler(Vector3(o.tx, o.r, o.tz), EULER_ORDER_XYZ).scaled(Vector3.ONE * o.s)
			_mm.set_instance_transform(n, Transform3D(b, Vector3(o.x, o.y - (1.0 - up) * 1.5 * o.s, o.z)))
			n += 1
		_mm.visible_instance_count = n
	if cracks.is_empty():
		if _im.get_surface_count(): _im.clear_surfaces()
		return
	_im.clear_surfaces()
	for i in range(cracks.size() - 1, -1, -1):
		cracks[i].t += dt
		if cracks[i].t >= cracks[i].life: cracks.remove_at(i)
	if cracks.is_empty(): return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cracks:
		var al := 0.82 * clampf((c.life - c.t) / 0.9, 0.0, 1.0) * clampf(c.t / 0.04 + 0.3, 0.0, 1.0)
		var h: float = c.hot * clampf(1.0 - c.t / 0.8, 0.0, 1.0)
		_im.surface_set_color(Color(0.028 + 0.3 * h, 0.02 + 0.03 * h, 0.014, al))
		for v in c.q: _im.surface_add_vertex(v)
		if h <= 0.02: continue
		_im.surface_set_color(Color(0.5 + 3.0 * h, 0.08 + 0.75 * h * h, 0.02 + 0.1 * h * h, al))   # the fire down in it: a thin core between dark lips
		for i in range(0, c.q.size(), 6):
			var q0: Vector3 = (c.q[i] + c.q[i + 1]) * 0.5; var q1: Vector3 = (c.q[i + 2] + c.q[i + 4]) * 0.5; var up := Vector3(0, 0.02, 0); var k := 0.3 + 0.25 * h
			for v in [q0.lerp(c.q[i], k), q0.lerp(c.q[i + 1], k), q1.lerp(c.q[i + 2], k), q0.lerp(c.q[i + 1], k), q1.lerp(c.q[i + 4], k), q1.lerp(c.q[i + 2], k)]: _im.surface_add_vertex(v + up)
	_im.surface_end()
