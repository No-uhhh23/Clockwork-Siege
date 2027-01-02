class_name StormBolts
extends MultiMeshInstance3D
## The lightning of Raijin's Twin Axes: every bolt in one draw call (shaders/fx/storm_bolt.gdshader bends them on the graphics card).
## strike() is a stroke that comes, flickers and cools by itself; hold() an arc that lives for the frame it is asked for (its slot keeps its shape).

const SH := preload("res://shaders/fx/storm_bolt.gdshader")
const STRIKES := 40
const ARCS := 20

var _mm := MultiMesh.new()
var _mat := ShaderMaterial.new()
var _s: Array[Dictionary] = []   # the strikes: {t, life, seed, k}
var _n := 0
var _on := PackedByteArray()     # the arcs asked for since the last update
var _was := PackedByteArray()
var _t := 0.0
static var _mesh: ArrayMesh

func _init() -> void:
	if _mesh == null: _mesh = _make()
	_mm.transform_format = MultiMesh.TRANSFORM_3D; _mm.use_colors = true; _mm.use_custom_data = true; _mm.mesh = _mesh; _mm.instance_count = STRIKES + ARCS
	multimesh = _mm; _mat.shader = SH; _mat.render_priority = 7; material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; top_level = true
	custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	for i in STRIKES + ARCS: _off(i)
	for i in STRIKES: _s.append({"t": 9.0, "life": 0.0, "seed": 0.0, "k": 0.0})
	_on.resize(ARCS); _was.resize(ARCS); visible = false

static func _make() -> ArrayMesh:
	var V := PackedVector3Array(); var U := PackedVector2Array(); var W := PackedVector2Array(); var I := PackedInt32Array()
	for b in 5:
		var n := 62 if b == 0 else 14
		for i in n + 1:
			for x in [-1.0, 1.0]: V.append(Vector3(x * 0.01, float(i) / n, 0)); U.append(Vector2(x, float(i) / n)); W.append(Vector2(b, 0))
			if i < n: var o := V.size() - 2; I.append_array([o, o + 1, o + 2, o + 2, o + 1, o + 3])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = W; A[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m

func _off(i: int) -> void: _mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 1e-5), Vector3(0, -400, 0))); _mm.set_instance_color(i, Color(0, 0, 0, 1)); _mm.set_instance_custom_data(i, Color(0, 9, 0.1, 0))

func _put(i: int, a: Vector3, b: Vector3, w: float, kind: float, branches: int) -> void:
	_mm.set_instance_transform(i, Transform3D(Basis(b - a, Vector3.UP, Vector3.BACK), a)); _mm.set_instance_color(i, Color(w, kind, branches, 1))

## a stroke from a to b, w = half its glow (m)
func strike(a: Vector3, b: Vector3, w := 0.5, life := 0.5, k := 1.0, branches := 4) -> void:
	var s := _s[_n]; s.t = 0.0; s.life = life; s.seed = randf() * 40.0; s.k = k
	_put(_n, a, b, w, 0.0, branches); _n = (_n + 1) % STRIKES; visible = true

## an arc held between two points this frame
func hold(slot: int, a: Vector3, b: Vector3, w := 0.12, k := 1.0, branches := 0) -> void:
	if slot >= ARCS or k < 0.02 or a.distance_squared_to(b) < 0.0004: return
	_on[slot] = 1; _put(STRIKES + slot, a, b, w, 1.0, branches)
	_mm.set_instance_custom_data(STRIKES + slot, Color(slot * 1.37, fposmod(_t, 40.0), 1.0, k)); visible = true

## once a frame, after every hold()
func update(dt: float, calm := false) -> void:
	if not visible: return
	_t += dt; var any := false
	_mat.set_shader_parameter("calm", 1.0 if calm else 0.0)
	for i in STRIKES:
		var s := _s[i]
		if s.life <= 0.0: continue
		s.t += dt
		if s.t >= s.life: s.life = 0.0; _off(i); continue
		any = true; _mm.set_instance_custom_data(i, Color(s.seed, s.t, s.life, s.k))
	for i in ARCS:
		if _on[i]: any = true
		elif _was[i]: _off(STRIKES + i)
		_was[i] = _on[i]; _on[i] = 0
	visible = any

func busy() -> bool: return visible
