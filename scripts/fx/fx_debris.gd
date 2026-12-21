class_name FxDebris
extends RefCounted
## V6.2 Debris (loose shards, gears, wind-up keys, armour plates) drawn by shaders/fx/fx_debris.gdshader: written once when thrown,
## flown on the GPU (gravity 22, bounces while the hit is >= 2.2 m/s, spin, shrink over the last 0.45 s), as V6.2's CPU loop did.
## The floor is the ground under where it was thrown (V6.2 tested the ground under it every frame).

const SH := preload("res://shaders/fx/fx_debris.gdshader")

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

func _init(owner: Node, parent: Node, cap_: int, mesh: Mesh) -> void:
	fx = owner; cap = cap_
	mat = ShaderMaterial.new(); mat.shader = SH
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = mesh; mm.instance_count = cap; mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	mmi = MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.custom_aabb = mm.custom_aabb; mmi.visible = false
	parent.add_child(mmi)
	ends.resize(cap); rid = mm.get_rid()
	RenderingServer.multimesh_instance_set_transform(rid, 0, Transform3D())   # the server sets up its row cache now, not at the first birth

## V6.2 Debris.add(x, y, z, vx, vy, vz, s, col, life, spin, bounce); false when the pool is full or thinned
func add(x: float, y: float, z: float, vx: float, vy: float, vz: float, s: float, col: Array, life := 2.2, spin := 10.0, bounce := 0.35) -> bool:
	var now: float = fx.now
	if ends[q] > now or (fx.k < 1.0 and randf() > fx.k): return false
	var i := q
	q = (q + 1) % cap
	if i + 1 > n: n = i + 1
	var gy: float = fx.ground_y(x, z) + s * 0.3
	if y < gy: y = gy
	var ax := Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
	# rows: (x, y, z, born), (vx, vy, vz, life), (size, height over the floor, spin, phase)
	var w := (randf() * 0.6 + 0.7) * spin
	RenderingServer.multimesh_instance_set_transform(rid, i, Transform3D(Vector3(x, vx, s), Vector3(y, vy, y - gy), Vector3(z, vz, w), Vector3(now, life, randf() * 100.0)))
	RenderingServer.multimesh_instance_set_color(rid, i, Color(col[0], col[1], col[2], bounce))
	RenderingServer.multimesh_instance_set_custom_data(rid, i, Color(ax.x, ax.y, ax.z, 0.0))
	ends[i] = now + life
	if now + life > last_end: last_end = now + life
	dirty = true
	return true

func flush(now: float) -> void:
	if n == 0: return   # nothing alive, nothing drawn
	mat.set_shader_parameter("now", now)
	if now >= last_end and not dirty:
		n = 0; q = 0; shown = 0; mm.visible_instance_count = 0; mmi.visible = false
		return
	dirty = false
	if shown != n: shown = n; mm.visible_instance_count = n; mmi.visible = true

func clear() -> void:
	n = 0; q = 0; shown = 0; last_end = 0.0; dirty = false; ends.fill(0.0)
	mm.visible_instance_count = 0; mmi.visible = false
