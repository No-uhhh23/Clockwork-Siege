class_name FxDebris
extends RefCounted
## V6.2 Debris (loose shards, gears, wind-up keys, armour plates) drawn by shaders/fx/fx_debris.gdshader: written once when thrown,
## flown on the GPU (gravity 22, bounces while the hit is >= 2.2 m/s, spin, shrink over the last 0.45 s), as V6.2's CPU loop did.
## The floor is the ground under where it was thrown (V6.2 tested the ground under it every frame).

const STRIDE := 20
const SH := preload("res://shaders/fx/fx_debris.gdshader")

var fx: Node
var cap := 0
var n := 0
var q := 0
var mm: MultiMesh
var mmi: MultiMeshInstance3D
var mat: ShaderMaterial
var buf := PackedFloat32Array()
var ends := PackedFloat32Array()
var last_end := 0.0
var dirty := false

func _init(owner: Node, parent: Node, cap_: int, mesh: Mesh) -> void:
	fx = owner; cap = cap_
	mat = ShaderMaterial.new(); mat.shader = SH
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = mesh; mm.instance_count = cap; mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	mmi = MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.custom_aabb = mm.custom_aabb; mmi.visible = false
	parent.add_child(mmi)
	buf.resize(cap * STRIDE); ends.resize(cap)

## V6.2 Debris.add(x, y, z, vx, vy, vz, s, col, life, spin, bounce); false when the pool is full or thinned
func add(x: float, y: float, z: float, vx: float, vy: float, vz: float, s: float, col: Array, life := 2.2, spin := 10.0, bounce := 0.35) -> bool:
	var now: float = fx.now
	if ends[q] > now or (fx.k < 1.0 and randf() > fx.k): return false
	var i := q
	q = (q + 1) % cap
	if i + 1 > n: n = i + 1
	var gy: float = fx.ground_y(x, z) + s * 0.3
	if y < gy: y = gy
	var o := i * STRIDE
	var ax := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
	buf[o] = x; buf[o + 1] = y; buf[o + 2] = z; buf[o + 3] = now
	buf[o + 4] = vx; buf[o + 5] = vy; buf[o + 6] = vz; buf[o + 7] = life
	buf[o + 8] = s; buf[o + 9] = y - gy; buf[o + 10] = (randf() * 0.6 + 0.7) * spin; buf[o + 11] = randf() * 100.0
	buf[o + 12] = float(col[0]); buf[o + 13] = float(col[1]); buf[o + 14] = float(col[2]); buf[o + 15] = bounce
	buf[o + 16] = ax.x; buf[o + 17] = ax.y; buf[o + 18] = ax.z; buf[o + 19] = 0.0
	ends[i] = now + life
	if now + life > last_end: last_end = now + life
	dirty = true
	return true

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
