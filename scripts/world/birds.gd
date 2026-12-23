class_name KsBirds
## Birds over the realm: a skein of big birds far out over the hills and a few small ones round the castle's roofs. One mesh and one
## draw call a flock; ks_bird.gdshader flies them, so they cost no script time. They keep high above the fight and small beside
## it, so nobody takes them for flying foes. Low graphics leaves them out.

## by region base: the far birds' coat, wing tips, beak; the roof birds' coat, tips, beak
const LOOK := {
	"spring": ["#f4f4ee", "#1a1a20", "#c8442a", "#eef0f2", "#9aa6b4", "#d08a50"],     # red-crowned cranes, white doves
	"autumn": ["#8a7460", "#3a2c22", "#d08a3a", "#7c6a5a", "#3c322c", "#c89a50"],     # wild geese, thrushes
	"jungle": ["#f6f6f0", "#e6e6dc", "#d8a030", "#3f9a6a", "#1f4a7a", "#d8c040"],     # egrets, green pigeons
	"winter": ["#f6f8fc", "#20222a", "#c8442a", "#8c98a8", "#4a5462", "#c89a50"],
	"ruins": ["#6a5844", "#2a2420", "#c8a040", "#5a5450", "#2c2a2a", "#a89060"],      # kites
	"ash": ["#1c181a", "#0c0a0c", "#3a2c28", "#1a1719", "#0c0a0c", "#3a2c28"]}        # crows

static var _mesh: ArrayMesh
static var on := true   # World.set_tier: not on Low or Lite

## shows or hides everything of this kind (birds, the forge's smoke)
static func show_all(tree: SceneTree, yes: bool) -> void:
	on = yes
	for n in tree.get_nodes_in_group(&"ks_birds"): (n as Node3D).visible = yes

static func join(n: Node3D) -> void:
	n.visible = on; n.add_to_group(&"ks_birds")

## both flocks under one node. top = the castle's height over y0 (its yard)
static func roof_flock(land: String, y0: float, top: float, r: float) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new(); rng.seed = 77
	var L: Array = []
	for i in 9:
		var way := 1.0 if i % 3 else -1.0
		var R := r * rng.randf_range(0.55, 1.25)
		L.append([Vector3(rng.randf_range(-3, 3), y0 + top * rng.randf_range(0.75, 1.1) + rng.randf_range(1.5, 5.0), rng.randf_range(-3, 3)),
			rng.randf_range(0.42, 0.52), R, way * rng.randf_range(5.0, 7.0) / R, rng.randf() * TAU, rng.randf_range(13.0, 16.0)])
	return _flock(L, land, 3)

static func far_flock(land: String, seed_: int) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new(); rng.seed = seed_ * 31 + 5
	var L: Array = []
	for k in 2:   # two skeins, each a loose V
		var R := 135.0 + 55.0 * k
		var c := Vector3(rng.randf_range(-25, 25), 46.0 + 16.0 * k, rng.randf_range(-25, 25))
		var a := rng.randf() * TAU
		var way := 1.0 if k == 0 else -1.0
		var n := 7 if k == 0 else 5
		for i in n:
			var side := float((i + 1) / 2) * (1.0 if i % 2 else -1.0)
			L.append([c + Vector3(0, rng.randf_range(-0.8, 0.8), 0), rng.randf_range(1.5, 1.75), R + side * 3.0 + rng.randf_range(-0.6, 0.6), way * 8.5 / R,
				a - way * (absf(side) * 4.2 + rng.randf_range(-0.7, 0.7)) / R, rng.randf_range(4.6, 5.4)])
	return _flock(L, land, 0)

static func _flock(L: Array, land: String, col: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	mm.use_colors = true   # (white: without it the Compatibility renderer feeds the custom data in as COLOR)
	mm.mesh = _bird(); mm.instance_count = L.size()
	var reach := 0.0
	for i in L.size():
		var b: Array = L[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * b[1]), b[0]))
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(b[2], b[3], b[4], b[5]))
		reach = maxf(reach, b[2] + 30.0)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/world/ks_bird.gdshader")
	var C: Array = LOOK.get(land, LOOK.spring)
	m.set_shader_parameter(&"coat", KsU.lin(C[col])); m.set_shader_parameter(&"tip", KsU.lin(C[col + 1])); m.set_shader_parameter(&"bill", KsU.lin(C[col + 2]))
	var mi := MultiMeshInstance3D.new()
	mi.name = "birds"; mi.multimesh = mm; mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-reach, -5, -reach), Vector3(reach * 2, 110, reach * 2))
	join(mi)
	return mi

## a bird 2 across and 1.5 long with a round body, a long neck and curved wings (about 300 triangles)
static func _bird() -> ArrayMesh:
	if _mesh: return _mesh
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# body: rings along z (z, y, half-width, half-height, how much of the tip colour, beak)
	var R := [[-0.62, 0.02, 0.10, 0.008, 1.0, 0], [-0.40, 0.01, 0.075, 0.035, 0.7, 0], [-0.16, 0.0, 0.115, 0.10, 0.0, 0], [0.08, 0.0, 0.125, 0.115, 0.0, 0],
		[0.28, 0.02, 0.075, 0.075, 0.0, 0], [0.42, 0.05, 0.038, 0.042, 0.0, 0], [0.60, 0.075, 0.032, 0.036, 0.0, 0], [0.68, 0.085, 0.046, 0.048, 0.0, 0],
		[0.75, 0.08, 0.030, 0.030, 0.0, 1], [0.92, 0.065, 0.004, 0.004, 0.0, 1]]
	var seg := 8
	for i in R.size():
		for j in seg + 1:
			var a := TAU * j / seg
			st.set_uv(Vector2(0, R[i][4])); st.set_color(Color(R[i][5], 0, 0)); st.set_normal(Vector3(cos(a), sin(a), 0))
			st.add_vertex(Vector3(cos(a) * R[i][2], R[i][1] + sin(a) * R[i][3], R[i][0]))
	for i in R.size() - 1:
		for j in seg:
			var q := i * (seg + 1) + j
			for v in [q, q + 1, q + seg + 1, q + 1, q + seg + 2, q + seg + 1]: st.add_index(v)
	# wings: front and back edge sweep in curves to a rounded tip, a little arched
	var base := R.size() * (seg + 1)
	for sd in [-1.0, 1.0]:
		var nx := 9
		for i in nx + 1:
			var u := float(i) / nx
			var fr := 0.17 + 0.10 * sin(u * PI * 0.9) - 0.36 * u * u * u
			var bk := -0.17 - 0.05 * sin(u * PI) + 0.02 * u - 0.10 * pow(u, 6.0)
			if i == nx: fr = -0.19; bk = -0.25
			for k in 4:
				var w := k / 3.0
				st.set_uv(Vector2(maxf(u, 0.001), clampf(w * 1.15 - 0.4 + u * u * 0.75, 0, 1))); st.set_color(Color(0, 0, 0)); st.set_normal(Vector3(0, 1, 0.25 - w * 0.5))
				st.add_vertex(Vector3(sd * (0.07 + 0.95 * u), 0.05 + 0.035 * sin(w * PI) * (1.0 - u), lerpf(fr, bk, w)))
		for i in nx:
			for k in 3:
				var q := base + i * 4 + k
				for v in [q, q + 1, q + 4, q + 1, q + 5, q + 4]: st.add_index(v)
		base += (nx + 1) * 4
	_mesh = st.commit()
	return _mesh
