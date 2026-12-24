extends MultiMeshInstance3D
## The golden ram's light: a shaft over it that is seen across the field, and glitter hanging over the road it took (shaders/fx/ram_shine.gdshader).
## One MultiMesh: instance 0 is the shaft, the rest a ring of glitter, each written once when born and flown by the shader.

const CAP := 160
const LIFE := 2.8        # s the glitter hangs

var mat := ShaderMaterial.new()
var now := 0.0
var lit := 0.0
var foe: Foe = null
var _q := 0
var _end := 0.0          # when the last glitter is out
var _warm := 0           # frames still drawn unseen behind the loading picture, so nothing is compiled in the fight

func _init() -> void:
	var m := QuadMesh.new(); m.size = Vector2.ONE
	mat.shader = preload("res://shaders/fx/ram_shine.gdshader"); mat.render_priority = 4
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.mesh = m; multimesh.instance_count = CAP + 1
	custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000)); multimesh.custom_aabb = custom_aabb
	material_override = mat; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; visible = false; process_priority = 90

func _put(i: int, p: Vector3, born: float, v: Vector3, life: float, kind: float, size: float, fall: float) -> void:
	multimesh.set_instance_transform(i, Transform3D(Vector3(p.x, v.x, kind), Vector3(p.y, v.y, size), Vector3(p.z, v.z, randf() * 9.0), Vector3(born, life, fall)))

func warm() -> void:
	now = 0.0; lit = 0.0; foe = null; _end = 0.0; _warm = 20
	for i in CAP + 1: _put(i, Vector3.ZERO, 0.0, Vector3.ZERO, 0.0, 1.0, 0.0, 0.0)

func glitter(p: Vector3, v := Vector3.ZERO, life := LIFE, size := 0.32, fall := 0.12) -> void:
	_put(1 + _q, p, now, v, life, 1.0, size, fall); _q = (_q + 1) % CAP; _end = maxf(_end, now + life)

func burst(p: Vector3) -> void:
	for i in 70:
		var a := randf() * TAU; var up := randf_range(4.0, 15.0); var out := randf_range(2.0, 11.0)
		glitter(p, Vector3(cos(a) * out, up, sin(a) * out), randf_range(1.0, 2.0), randf_range(0.2, 0.42), 9.0)

func _process(dt: float) -> void:
	now += dt
	if foe != null and not foe.alive: foe = null
	lit = move_toward(lit, 1.0 if foe != null else 0.0, dt * (2.0 if foe != null else 4.0))
	_warm = maxi(0, _warm - 1); visible = lit > 0.0 or now < _end or _warm > 0
	if not visible: return
	if foe != null: _put(0, Vector3(foe.x, foe.y + 0.3, foe.z), 0.0, Vector3.ZERO, 0.0, 0.0, 1.35, 0.0)
	mat.set_shader_parameter("now", now); mat.set_shader_parameter("power", lit)
