class_name FxPool
extends RefCounted
## V6.2 Billboards (game.js section 11), drawn by shaders/fx/fx_billboard_*.gdshader. A ring of `cap` particles: add() writes one
## row when a particle is born and the GPU flies it (closed form), so a live particle costs the CPU nothing. Only the rows that
## changed go to the GPU (per-instance writes; sending every pool whole cost ~2.5 ms a frame in a surge). A full pool refuses new particles unless FX.pri is set (then the
## oldest slot is taken), as V6.2. `thin` pools (decorative) drop a share 1 - FX.k on low tiers.

const SH_ADD := preload("res://shaders/fx/fx_billboard_add.gdshader")
const SH_MIX := preload("res://shaders/fx/fx_billboard_mix.gdshader")
const SH_SMOKE := preload("res://shaders/fx/fx_smoke.gdshader")
const SH_FIRE := preload("res://shaders/fx/fx_fire.gdshader")
const FLAT := 1
const ATLAS := 2              # fire: a sheet of frames
const SMOKE := 4

var fx: Node                 # the FX autoload (now, k, pri)
var cap := 0
var n := 0                   # high-water mark of used slots (drawn instances)
var q := 0                   # next slot
var thin := false:
	set(v):
		thin = v
		if nat: nat.set_thin(id, v)
var mm: MultiMesh
var mmi: MultiMeshInstance3D
var mat: ShaderMaterial
var rid: RID                 # the MultiMesh on the RenderingServer: a birth writes its own row there
var shown := 0               # instances drawn now
var ends := PackedFloat32Array()
var last_end := 0.0
var dirty := false
var order := 5
var nat: Object = null       # KsFx (native/src/ks_fx.cpp) keeps q, n, ends, last_end and dirty instead, as its pool `id`
var id := -1

static func quad() -> QuadMesh:
	var m := QuadMesh.new(); m.size = Vector2(1, 1); return m

func _init(owner: Node, parent: Node, cap_: int, tex: Texture2D, additive: bool, mode := 0, mesh: Mesh = null) -> void:
	fx = owner; cap = cap_
	mat = ShaderMaterial.new(); mat.shader = SH_FIRE if mode == ATLAS else SH_SMOKE if mode == SMOKE else SH_ADD if additive else SH_MIX
	mat.set_shader_parameter("tex", tex); mat.set_shader_parameter("mode", mode)
	order = 6 if additive else 5
	mat.render_priority = order
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = mesh if mesh else quad(); mm.instance_count = cap; mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	mmi = MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.custom_aabb = mm.custom_aabb; mmi.visible = false
	parent.add_child(mmi)
	ends.resize(cap); rid = mm.get_rid()
	RenderingServer.multimesh_instance_set_transform(rid, 0, Transform3D())   # the server sets up its row cache now, not at the first birth
	nat = owner._nf
	if nat: id = nat.pool(rid, cap, false)

static func pack_c(c: Array) -> Vector3:
	return Vector3(float(c[0]), float(c[1]), float(c[2]))

## spawn one; col: [r,g,b] linear (HDR ok), a; col2 end colour (V6.2 argument order)
func add(x: float, y: float, z: float, vx: float, vy: float, vz: float, life: float, s0: float, s1: float, col: Array, a: float,
		col2 = null, grav := 0.0, drag := 0.0, stretch := 0.0, rot := 0.0, rot_v := 0.0, fade_in := 0.0, vr := 0.0) -> void:
	if nat: nat.add(id, x, y, z, vx, vy, vz, life, s0, s1, col, a, col2, grav, drag, stretch, rot, rot_v, fade_in, vr); return
	var now: float = fx.now
	var i := q
	if ends[i] > now:
		if not fx.pri: return
	elif thin and fx.k < 1.0 and not fx.pri and randf() > fx.k: return
	q = (q + 1) % cap
	if i + 1 > n: n = i + 1
	var c2: Array = col2 if col2 is Array else col
	# the transform's rows are (x, y, z, born), (vx, vy, vz, life), (size 0, size 1, gravity + drag, packed bits)
	var gd := float(roundi(grav * 100.0) + 5000) + clampf(drag, 0.0, 9.99) * 0.1
	var bits := float(clampi(int(vr), 0, 3) + 4 * clampi(roundi(fade_in * 100.0), 0, 63) + 256 * clampi(roundi(stretch * 1000.0), 0, 127) \
		+ 32768 * clampi(roundi(rot_v / 0.02) + 255, 0, 511))
	RenderingServer.multimesh_instance_set_transform(rid, i, Transform3D(Vector3(x, vx, s0), Vector3(y, vy, s1), Vector3(z, vz, gd), Vector3(now, maxf(0.001, life), bits)))
	RenderingServer.multimesh_instance_set_color(rid, i, Color(col[0], col[1], col[2], a))
	RenderingServer.multimesh_instance_set_custom_data(rid, i, Color(c2[0], c2[1], c2[2], fposmod(rot, TAU)))
	ends[i] = now + life
	if now + life > last_end: last_end = now + life
	dirty = true

## immediate mode (V6.2 FX.imm): rebuilt from slot 0 every frame
func imm_put(i: int, x: float, y: float, z: float, size: float, col: Array, a: float, rot: float) -> void:
	RenderingServer.multimesh_instance_set_transform(rid, i, Transform3D(Vector3(x, 0, size), Vector3(y, 0, size), Vector3(z, 0, 5000.0), Vector3(fx.now - 0.0001, 1e6, 32768.0 * 255)))
	RenderingServer.multimesh_instance_set_color(rid, i, Color(col[0], col[1], col[2], a))
	RenderingServer.multimesh_instance_set_custom_data(rid, i, Color(col[0], col[1], col[2], fposmod(rot, TAU)))

func live() -> int:
	if nat: return nat.live(id)
	return 0 if fx.now >= last_end else n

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
