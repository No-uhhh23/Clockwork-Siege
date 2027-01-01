class_name KsHanabi
extends Node3D
## Fireworks (KsTriumph: a realm is won). fire() sends a shell up from the ground; it climbs on a thin gold tail, bursts where it was sent, lights the land
## in its colour for a moment, and its thunder comes after it over the distance. Drawn by shaders/fx/hanabi.gdshader, one mesh for all.

const STARS := 190
const SEG := 9
const RISE := 1.15                 # s on the way up
const SHELLS := 12                 # at once, at most
## [kind, bursts in, burns out in]
const LOOKS := [[0, "#ffd277", "#ff5a1e"], [1, "#ff4b3a", "#ffc86a"], [2, "#ffcf7a", "#c9781e"], [0, "#ff8fb4", "#d81e4a"], [3, "#8fd8ff", "#2f6bff"], [1, "#9df0a8", "#ffe28a"], [0, "#f4ecff", "#8a5cff"], [3, "#ffd277", "#ff3a24"]]

var on_burst: Callable             # (where, colour, big)
var _pool: Array = []              # [{mi, t, top, big, look, state}]
var _lights: Array = []
static var _mesh: ArrayMesh

func _ready() -> void:
	for i in SHELLS:
		var mi := shell_node(); add_child(mi); _pool.append({"mi": mi, "on": false})
	for i in 2:
		var l := OmniLight3D.new(); l.omni_range = 95.0; l.omni_attenuation = 0.7; l.light_energy = 0.0; l.shadow_enabled = false; l.visible = false; add_child(l); _lights.append(l)

static var _mat: ShaderMaterial
static func shell_node() -> MeshInstance3D:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = preload("res://shaders/fx/hanabi.gdshader")
	var mi := MeshInstance3D.new(); mi.mesh = star_mesh(); mi.material_override = _mat; mi.visible = false
	mi.custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 140, 120)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func star_mesh() -> ArrayMesh:
	if _mesh: return _mesh
	var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var I := PackedInt32Array()
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for s in STARS:   # evenly over a ball, a little out of step
		var y := 1.0 - 2.0 * (s + 0.5) / STARS; var a := s * 2.39996 + rng.randf() * 0.25; var r := sqrt(1.0 - y * y); var d := Vector3(cos(a) * r, y + rng.randf_range(-0.05, 0.05), sin(a) * r).normalized()
		var at := V.size(); var chance := rng.randf()
		for k in SEG + 1:
			for side in [-1.0, 1.0]: V.append(Vector3.ZERO); N.append(d); U.append(Vector2(k / float(SEG), side)); U2.append(Vector2(chance, s))
		for k in SEG: var q := at + k * 2; I.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	var f := V.size()
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]: V.append(Vector3.ZERO); N.append(Vector3.UP); U.append(c); U2.append(Vector2(0, -1))
	I.append_array([f, f + 1, f + 2, f + 1, f + 3, f + 2])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_INDEX] = I
	_mesh = ArrayMesh.new(); _mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	return _mesh

## a shell from `from` up to `top` (m over the ground it starts on), its stars flying `r` m wide
func fire(from: Vector3, top: float, r: float, look: int) -> void:
	for q in _pool:
		if q.on: continue
		var L: Array = LOOKS[look % LOOKS.size()]
		q.on = true; q.t = 0.0; q.top = top; q.r = r; q.kind = L[0]; q.col = Color.html(L[1]); q.up = true; q.seed = randf()
		q.mi.visible = true; q.mi.position = from; q.mi.set_instance_shader_parameter("c_in", Color.html(L[1])); q.mi.set_instance_shader_parameter("c_out", Color.html(L[2]))
		q.mi.set_instance_shader_parameter("shell", Vector4(0.001, top, 4.0, q.seed)); return

func step(dt: float) -> void:
	for l in _lights: l.light_energy = maxf(0.0, l.light_energy - dt * (l.light_energy * 3.2 + 0.1)); l.visible = l.light_energy > 0.02
	for q in _pool:
		if not q.on: continue
		q.t += dt
		if q.up:
			if q.t < RISE: q.mi.set_instance_shader_parameter("shell", Vector4(maxf(0.001, q.t / RISE), q.top, 4.0, q.seed)); continue
			q.up = false; q.t = maxf(0.001, q.t - RISE); q.mi.position += Vector3.UP * q.top
			var l: OmniLight3D = _lights[0] if _lights[0].light_energy <= _lights[1].light_energy else _lights[1]
			l.position = q.mi.position; l.light_color = q.col.lerp(Color.WHITE, 0.25); l.light_energy = 2.6 * clampf(q.r / 20.0, 0.5, 1.4); l.visible = true
			if on_burst.is_valid(): on_burst.call(q.mi.position, q.col, q.r)
		q.mi.set_instance_shader_parameter("shell", Vector4(q.t, q.r, float(q.kind), q.seed))
		if q.t > 4.8: q.on = false; q.mi.visible = false

func busy() -> int: return _pool.filter(func(q): return q.on).size()

func clear() -> void:
	for q in _pool: q.on = false; q.mi.visible = false
	for l in _lights: l.light_energy = 0.0; l.visible = false
