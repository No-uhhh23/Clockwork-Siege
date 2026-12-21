class_name FxPool
extends RefCounted
## V6.2 Billboards (game.js section 11), drawn by shaders/fx/fx_billboard_*.gdshader. A ring of `cap` particles: add() writes one
## row when a particle is born and the GPU flies it (closed form), so a live particle costs the CPU nothing. The buffer is sent
## to the GPU once a frame, only if something was born. A full pool refuses new particles unless FX.pri is set (then the
## oldest slot is taken), as V6.2. `thin` pools (decorative) drop a share 1 - FX.k on low tiers.

const STRIDE := 20
const SH_ADD := preload("res://shaders/fx/fx_billboard_add.gdshader")
const SH_MIX := preload("res://shaders/fx/fx_billboard_mix.gdshader")
const FLAT := 1
const ATLAS := 2
const SMOKE := 4

var fx: Node                 # the FX autoload (now, k, pri)
var cap := 0
var n := 0                   # high-water mark of used slots (drawn instances)
var q := 0                   # next slot
var thin := false
var mm: MultiMesh
var mmi: MultiMeshInstance3D
var mat: ShaderMaterial
var buf := PackedFloat32Array()
var ends := PackedFloat32Array()
var last_end := 0.0
var dirty := false
var order := 5

static func quad() -> QuadMesh:
	var m := QuadMesh.new(); m.size = Vector2(1, 1); return m

func _init(owner: Node, parent: Node, cap_: int, tex: Texture2D, additive: bool, mode := 0, mesh: Mesh = null) -> void:
	fx = owner; cap = cap_
	mat = ShaderMaterial.new(); mat.shader = SH_ADD if additive else SH_MIX
	mat.set_shader_parameter("tex", tex); mat.set_shader_parameter("mode", mode)
	order = 6 if additive else 5
	mat.render_priority = order
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = mesh if mesh else quad(); mm.instance_count = cap; mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	mmi = MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.custom_aabb = mm.custom_aabb; mmi.visible = false
	parent.add_child(mmi)
	buf.resize(cap * STRIDE); ends.resize(cap)

static func pack_c(c: Array) -> Vector3:
	return Vector3(float(c[0]), float(c[1]), float(c[2]))

## spawn one; col: [r,g,b] linear (HDR ok), a; col2 end colour (V6.2 argument order)
func add(x: float, y: float, z: float, vx: float, vy: float, vz: float, life: float, s0: float, s1: float, col: Array, a: float,
		col2 = null, grav := 0.0, drag := 0.0, stretch := 0.0, rot := 0.0, rot_v := 0.0, fade_in := 0.0, vr := 0.0) -> void:
	var now: float = fx.now
	var i := q
	if ends[i] > now:
		if not fx.pri: return
	elif thin and fx.k < 1.0 and not fx.pri and randf() > fx.k: return
	q = (q + 1) % cap
	if i + 1 > n: n = i + 1
	var o := i * STRIDE
	var c2: Array = col2 if col2 is Array else col
	buf[o] = x; buf[o + 1] = y; buf[o + 2] = z; buf[o + 3] = now
	buf[o + 4] = vx; buf[o + 5] = vy; buf[o + 6] = vz; buf[o + 7] = maxf(0.001, life)
	buf[o + 8] = s0; buf[o + 9] = s1
	buf[o + 10] = float(roundi(grav * 100.0) + 5000) + clampf(drag, 0.0, 9.99) * 0.1
	buf[o + 11] = float(clampi(int(vr), 0, 3) + 4 * clampi(roundi(fade_in * 100.0), 0, 63) + 256 * clampi(roundi(stretch * 1000.0), 0, 127) \
		+ 32768 * clampi(roundi(rot_v / 0.02) + 255, 0, 511))
	buf[o + 12] = float(col[0]); buf[o + 13] = float(col[1]); buf[o + 14] = float(col[2]); buf[o + 15] = a
	buf[o + 16] = float(c2[0]); buf[o + 17] = float(c2[1]); buf[o + 18] = float(c2[2]); buf[o + 19] = fposmod(rot, TAU)
	ends[i] = now + life
	if now + life > last_end: last_end = now + life
	dirty = true

## immediate mode (V6.2 FX.imm): rebuilt from slot 0 every frame
func imm_put(i: int, x: float, y: float, z: float, size: float, col: Array, a: float, rot: float) -> void:
	var o := i * STRIDE
	buf[o] = x; buf[o + 1] = y; buf[o + 2] = z; buf[o + 3] = fx.now - 0.0001
	buf[o + 4] = 0; buf[o + 5] = 0; buf[o + 6] = 0; buf[o + 7] = 1e6
	buf[o + 8] = size; buf[o + 9] = size; buf[o + 10] = 5000.0; buf[o + 11] = 32768.0 * 255
	buf[o + 12] = float(col[0]); buf[o + 13] = float(col[1]); buf[o + 14] = float(col[2]); buf[o + 15] = a
	buf[o + 16] = float(col[0]); buf[o + 17] = float(col[1]); buf[o + 18] = float(col[2]); buf[o + 19] = fposmod(rot, TAU)

func live() -> int:
	return 0 if fx.now >= last_end else n

func flush(now: float) -> void:
	mat.set_shader_parameter("now", now)
	if n > 0 and now >= last_end and not dirty:
		n = 0; q = 0; mm.visible_instance_count = 0; mmi.visible = false
		return
	if dirty:
		dirty = false
		RenderingServer.multimesh_set_buffer(mm.get_rid(), buf)
		mm.visible_instance_count = n; mmi.visible = n > 0

func clear() -> void:
	n = 0; q = 0; last_end = 0.0; dirty = false; ends.fill(0.0)
	mm.visible_instance_count = 0; mmi.visible = false
