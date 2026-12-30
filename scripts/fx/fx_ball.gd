class_name KsBall
extends RefCounted
## The balls that are thrown and held (shaders/fx/fx_ball.gdshader): fire, spirit fire, lightning, void, blood. Combat draws the ones in flight
## (its kinds in OF, one MultiMesh a kind, like any other shot), CapPA the two in the piloted automaton's
## hands, KsHordeMesh those in the hands of the squads.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

## Combat's kind (or look) -> [what the shader draws, the ball's radius at scale 1]
const OF := {"fireball": [0, 0.28], "orb": [1, 0.22], "zapball": [2, 0.27], "void": [3, 0.25], "blood": [4, 0.17]}
const HAND := {"fire": 0, "spirit": 1, "storm": 2, "void": 3}

static var _mats := {}

static func mat(school: int, r: float, held: bool) -> ShaderMaterial:
	var k := "%d %.3f %s" % [school, r, held]
	if not _mats.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/fx/fx_ball.gdshader"); m.render_priority = 6
		m.set_shader_parameter("flow_tex", load("res://assets/fx/flow.png")); m.set_shader_parameter("school", school)
		m.set_shader_parameter("radius", r); m.set_shader_parameter("held", 1.0 if held else 0.0)
		_mats[k] = m
	return _mats[k]

static func mesh(m: ShaderMaterial) -> Mesh:
	var q := QuadMesh.new(); q.size = Vector2.ONE; q.material = m; return q

## the ball an automaton holds: a MultiMesh of one, so it is drawn by the very shader variant the flying ones already warmed up
static func in_hand(school: int, r: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh(mat(school, r, true)); mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D())
	var o := MultiMeshInstance3D.new(); o.multimesh = mm; o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb = AABB(Vector3.ONE * -r * 5.0, Vector3.ONE * r * 10.0); return o

## the hands' balls of one kind of man (data/hand_balls.json, made by tools/models/hand_balls.gd), or null: [school, [[x, y, z, r, swing 0..3, axis 0..3], ...]]
static func squad(kind: String) -> Mesh:
	var e: Variant = KsU.data().entry("hand_balls", kind)
	if not (e is Array): return null
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in 2: st.set_custom_format(c, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for h: Array in e[1]:
		for q in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
			st.set_uv(q); st.set_uv2(Vector2(h[3], 0.0))
			st.set_custom(0, Color(h[4], h[5], h[6], h[7])); st.set_custom(1, Color(h[8], h[9], h[10], h[11]))
			st.add_vertex(Vector3(h[0], h[1], h[2]))
	return st.commit()

static func squad_mat(kind: String) -> ShaderMaterial:
	var school := int(KsU.data().entry("hand_balls", kind)[0]); var k := "squad %d" % school
	if not _mats.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/fx/fx_ball_squad.gdshader"); m.render_priority = 6
		m.set_shader_parameter("flow_tex", load("res://assets/fx/flow.png")); m.set_shader_parameter("school", school); m.set_shader_parameter("held", 1.0)
		_mats[k] = m
	return _mats[k]

static func step(now: float) -> void:
	var t := fposmod(now, 64.0)   # KS_FLAME_WRAP
	for k in _mats: (_mats[k] as ShaderMaterial).set_shader_parameter("now", t)
