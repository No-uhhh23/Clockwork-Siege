class_name TowerFire extends RefCounted
## Live fire on towers. The models only say where something burns (their JSON's "fires": tools/models/tower_kit.js TW.flame); here each mesh that burns
## gets one MultiMesh of flames that hangs beside it, so they turn with the head and the gun. One draw call per burning part, no shadows.
## A fire is [root x y z, blown to x y z, half width, lift, colour]: colour 0 = real fire, 1 = the tower's own glow, "#rrggbb" = that colour.

const SHADER := preload("res://shaders/towers/tower_fire.gdshader")
const FAR := 170.0   # farther than this a flame is a speck
static var _mat: ShaderMaterial
static var _quad: ArrayMesh

static func mat() -> ShaderMaterial:
	if _mat == null: _mat = ShaderMaterial.new(); _mat.shader = SHADER; _mat.render_priority = 1
	return _mat

## x -1..1 across, y 0..1 along the flame
static func quad() -> ArrayMesh:
	if _quad == null:
		var a := []; a.resize(Mesh.ARRAY_MAX)
		var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
		for j in 5: for x in [-1.0, 1.0]: v.append(Vector3(x, j / 4.0, 0)); u.append(Vector2(x, j / 4.0))
		for j in 4: var k := j * 2; ix.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
		a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = ix
		_quad = ArrayMesh.new(); _quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _quad

static func colour(c: Variant, glow: Color) -> Color:
	if c is String: glow = Color(c)
	elif float(c) < 0.5: return Color(0, 0, 0, 0)
	if glow.r > glow.g * 1.15 and glow.r > glow.b * 1.5: return Color(0, 0, 0, 0)   # a warm glow is simply fire
	var m := maxf(glow.r, maxf(glow.g, glow.b)); var l := glow.srgb_to_linear() if m > 0 else Color.WHITE
	m = maxf(0.01, maxf(l.r, maxf(l.g, l.b)))
	return Color(l.r / m, l.g / m, l.b / m, 1)

## fires: the list of one mesh; at: where that mesh hangs (one fire list many times for the dressing); returns the node, or null
static func light(parent: Node3D, fires: Array, glow: Color, at: Array = [Transform3D()], stretch := 1.0) -> MultiMeshInstance3D:
	if fires.is_empty() or at.is_empty(): return null
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = quad(); mm.instance_count = fires.size() * at.size()
	var box := AABB(); var n := 0
	for A: Transform3D in at:
		for f: Array in fires:
			var p := A * Vector3(f[0], float(f[1]) * stretch, f[2]); var d := A.basis * Vector3(f[3], f[4], f[5]); var r := float(f[6]) * A.basis.x.length()
			var y := d.normalized(); var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
			mm.set_instance_transform(n, Transform3D(Basis(x * r, d, x.cross(y) * r), p))
			mm.set_instance_color(n, colour(f[8], glow))
			mm.set_instance_custom_data(n, Color(fposmod(p.x * 3.71 + p.y * 1.93 + p.z * 5.37 + n * 0.618, 1.0), float(f[7]), 0, 0))
			var b := AABB(p - Vector3.ONE * r, Vector3.ONE * r * 2).expand(p + d).grow(d.length() * 0.35)
			box = b if n == 0 else box.merge(b); n += 1
	var mi := MultiMeshInstance3D.new(); mi.name = "fire"; mi.multimesh = mm; mi.material_override = mat(); mi.custom_aabb = box
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = FAR
	parent.add_child(mi)
	return mi
