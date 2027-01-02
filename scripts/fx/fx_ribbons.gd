class_name FxRibbons
extends RefCounted
## V6.2 Ribbons (camera-facing strips for beams, bolts, tracers, lightning), drawn by shaders/fx/fx_ribbon.gdshader: one instance per
## segment, written once when the ribbon is made; the shader faces it to the camera, narrows and dims it over its life and makes
## lightning crackle. Same arguments as V6.2's rib.add (taper true = narrows toward the end, 2 = a crescent; bm = a beam's {S, fade, fin}).

const SH := preload("res://shaders/fx/fx_ribbon.gdshader")

var fx: Node
var cap := 0
var n := 0
var q := 0
var mm: MultiMesh
var mmi: MultiMeshInstance3D
var mat: ShaderMaterial
var rid: RID                 # the MultiMesh on the RenderingServer: a birth writes its own row there
var shown := 0               # instances drawn now
var ends := PackedFloat32Array()
var last_end := 0.0
var dirty := false
var nat: Object = null       # KsFx keeps q, n, ends, last_end and dirty instead (see FxPool)
var id := -1

static func seg_mesh() -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(1, -1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 1, 3, 2])
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	return m

func _init(owner: Node, parent: Node, cap_: int) -> void:
	fx = owner; cap = cap_
	mat = ShaderMaterial.new(); mat.shader = SH; mat.render_priority = 7
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = seg_mesh(); mm.instance_count = cap; mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	mmi = MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.custom_aabb = mm.custom_aabb; mmi.visible = false
	parent.add_child(mmi)
	ends.resize(cap); rid = mm.get_rid()
	RenderingServer.multimesh_instance_set_transform(rid, 0, Transform3D())   # the server sets up its row cache now, not at the first birth
	nat = owner._nf
	if nat: id = nat.pool(rid, cap, false)

static func beam_w(s: float, B: Dictionary) -> float:
	var fin: float = B.get("fin", 0.0); var fade: float = B.get("fade", 0.0)
	return (0.3 + 0.7 * s / fin if fin > 0 and s < fin else 1.0) * (pow(maxf(0.0, (1.0 - s) / fade), 0.6) if fade > 0 and s > 1.0 - fade else 1.0)

static func beam_b(s: float, B: Dictionary) -> float:
	var fin: float = B.get("fin", 0.0); var fade: float = B.get("fade", 0.0)
	return (0.12 + 0.88 * s / fin if fin > 0 and s < fin else 1.0) * (pow(maxf(0.0, (1.0 - s) / fade), 1.4) if fade > 0 and s > 1.0 - fade else 1.0)

## how open a flash is s metres from the mouth, u = its age 0 .. 1 (the shader's v_tip.x): 0 at the point it closes to
static func open_at(s: float, L: float, u: float) -> float: return clampf((s - L * 0.1 * u * sqrt(u)) / (minf(1.1, L * 0.3) + L * 0.14 * u), 0.0, 1.0)

## tip > 0: a shot's line: its first end closes to a point that runs after the shot (tip = how far that has gone already, 1 = at the mouth, 2 = all the way:
## for a beam drawn anew every frame). mouth > 0: metres over which lightning swells out of its first point.
## pts: flat array [x,y,z,...]; width; col linear [r,g,b]; life (V6.2 rib.add). ex: only its delay is kept.
func add(pts: Array, width: float, col: Array, life: float, taper: Variant = true, jitter := 0.0, ex = null, bm = null, tip := 0.0, mouth := 0.0) -> void:
	var m := pts.size() / 3
	if m < 2: return
	var delay: float = float(ex.get("delay", 0.0)) if ex is Dictionary else 0.0
	if nat and bm == null: nat.line(id, pts, width, col, life, int(taper), jitter, tip, mouth, delay); return
	var seed := float(randi() % 1000)
	var cr: bool = typeof(taper) == TYPE_INT and taper == 2
	var tp: bool = bool(taper)
	var run := 0.0; var whole := 0.0; var gone := 0.0
	if tip > 0.0 and jitter <= 0.0:
		for j in m - 1: whole += _len(pts, j)
		gone = maxf(0.0, tip - 1.0) * whole
	for j in m - 1:
		var f0 := 1.0; var f1 := 1.0; var k0 := 1.0; var k1 := 1.0
		if bm is Dictionary:
			var S: Array = bm.S
			f0 = beam_w(S[j], bm); f1 = beam_w(S[j + 1], bm); k0 = beam_b(S[j], bm); k1 = beam_b(S[j + 1], bm)
		elif cr:
			f0 = 0.08 + 0.92 * pow(sin(PI * j / (m - 1)), 0.75); f1 = 0.08 + 0.92 * pow(sin(PI * (j + 1) / (m - 1)), 0.75)
		elif tp:
			f0 = 1.0 - float(j) / m * 0.6; f1 = 1.0 - float(j + 1) / m * 0.6
		var fl := 0.0
		if jitter > 0:
			if j > 0: fl += 1.0
			if j + 1 < m - 1: fl += 2.0
			if mouth > 0.0 and run < mouth:
				var g0 := run / mouth; run += _len(pts, j); var g1 := minf(1.0, run / mouth)
				f0 *= g0; f1 *= g1; k0 *= sqrt(g0); k1 *= sqrt(g1)
		elif whole > 0.0:
			seg(pts[j * 3], pts[j * 3 + 1], pts[j * 3 + 2], pts[j * 3 + 3], pts[j * 3 + 4], pts[j * 3 + 5], width * f0, width * f1, col, life, k0, k1, 0.0, run - gone, j, whole, delay)
			run += _len(pts, j); continue
		seg(pts[j * 3], pts[j * 3 + 1], pts[j * 3 + 2], pts[j * 3 + 3], pts[j * 3 + 4], pts[j * 3 + 5], width * f0, width * f1, col, life, k0, k1, jitter, seed, j, fl, delay)

static func _len(p: Array, j: int) -> float: return Vector3(p[j * 3 + 3] - p[j * 3], p[j * 3 + 4] - p[j * 3 + 1], p[j * 3 + 5] - p[j * 3 + 2]).length()

## one step of a flying round's trail. The steps lie end to end and make ONE tail that narrows to a point: `old` = seconds the first end is older than
## the second, `out` = metres from the mouth to the first end, delay = when this step was, against FX.now
func trail(a: Vector3, b: Vector3, width: float, col: Array, life: float, old: float, out: float, delay := 0.0) -> void:
	seg(a.x, a.y, a.z, b.x, b.y, b.z, width, width, col, life, 1.0, 1.0, 0.0, out, 0, -maxf(old, 1e-4), delay)

func seg(ax: float, ay: float, az: float, bx: float, by: float, bz: float, w0: float, w1: float, col: Array, life: float,
		k0 := 1.0, k1 := 1.0, jitter := 0.0, seed := 0.0, j := 0, flags := 0.0, delay := 0.0) -> void:
	if nat: nat.seg(id, ax, ay, az, bx, by, bz, w0, w1, col, life, k0, k1, jitter, seed, j, flags, delay); return
	var now: float = fx.now
	var i := q
	if ends[i] > now and not fx.pri: return
	q = (q + 1) % cap
	if i + 1 > n: n = i + 1
	var t0 := now + delay   # rows: (a, born), (b, life), (width 0, width 1, brightness 0, brightness 1)
	RenderingServer.multimesh_instance_set_transform(rid, i, Transform3D(Vector3(ax, bx, w0), Vector3(ay, by, w1), Vector3(az, bz, k0), Vector3(t0, maxf(0.001, life), k1)))
	RenderingServer.multimesh_instance_set_color(rid, i, Color(col[0], col[1], col[2], jitter))
	RenderingServer.multimesh_instance_set_custom_data(rid, i, Color(seed, j, flags, 0.0))
	ends[i] = t0 + life
	if t0 + life > last_end: last_end = t0 + life
	dirty = true

func flush(now: float) -> void:
	if nat:
		var m: int = nat.flush(id, now)
		if m < 0: return
		mat.set_shader_parameter("now", now)
		if shown != m: shown = m; mm.visible_instance_count = m; mmi.visible = m > 0
		return
	if n == 0: return   # nothing alive, nothing drawn
	mat.set_shader_parameter("now", now)
	if now >= last_end and not dirty:
		n = 0; q = 0; shown = 0; mm.visible_instance_count = 0; mmi.visible = false
		return
	dirty = false
	if shown != n: shown = n; mm.visible_instance_count = n; mmi.visible = true

func clear() -> void:
	if nat: nat.clear(id)
	n = 0; q = 0; shown = 0; last_end = 0.0; dirty = false; ends.fill(0.0)
	mm.visible_instance_count = 0; mmi.visible = false
