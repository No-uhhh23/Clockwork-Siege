class_name FxWisps
extends RefCounted
## The smoke a sniper's round leaves (FX.streak): one strip of STEPS pieces a shot, written once; shaders/fx/fx_wisp.gdshader lets it grow behind the
## round, drift and wear through. (It used to be a new ribbon every frame, each narrowing to its end: a saw blade of light.)

const SH := preload("res://shaders/fx/fx_wisp.gdshader")
const STEPS := 56
const CAP := 48

var mm := MultiMesh.new()
var mmi := MultiMeshInstance3D.new()
var mat := ShaderMaterial.new()
var q := 0
var n := 0
var last_end := 0.0

func _init(parent: Node) -> void:
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for i in STEPS + 1:
		for s in [1.0, 0.0, -1.0]: v.append(Vector3.ZERO); uv.append(Vector2(float(i) / STEPS, s))
		if i < STEPS:
			var b := i * 3
			for k in 2: ix.append_array(PackedInt32Array([b + k, b + k + 1, b + k + 3, b + k + 1, b + k + 4, b + k + 3]))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	mat.shader = SH; mat.render_priority = 5
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = m; mm.instance_count = CAP; mm.visible_instance_count = 0
	mm.custom_aabb = m.custom_aabb
	mmi.multimesh = mm; mmi.material_override = mat; mmi.custom_aabb = m.custom_aabb; mmi.visible = false
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	RenderingServer.multimesh_instance_set_transform(mm.get_rid(), 0, Transform3D())   # (its row cache is set up now, not at the first shot)

func add(a: Vector3, b: Vector3, w: float, speed: float, life: float, col: Array, alpha: float, now: float) -> void:
	var i := q; q = (q + 1) % CAP; n = maxi(n, i + 1)
	RenderingServer.multimesh_instance_set_transform(mm.get_rid(), i, Transform3D(Vector3(a.x, b.x, w), Vector3(a.y, b.y, speed), Vector3(a.z, b.z, randf() * 50.0), Vector3(now, life, alpha)))
	RenderingServer.multimesh_instance_set_color(mm.get_rid(), i, Color(col[0], col[1], col[2], 1))
	last_end = maxf(last_end, now + life + a.distance_to(b) / speed)

func flush(now: float) -> void:
	if n == 0: return
	if now >= last_end: clear(); return
	mat.set_shader_parameter("now", now)
	if mm.visible_instance_count != n: mm.visible_instance_count = n
	mmi.visible = true

func clear() -> void:
	n = 0; q = 0; last_end = 0.0; mm.visible_instance_count = 0; mmi.visible = false
