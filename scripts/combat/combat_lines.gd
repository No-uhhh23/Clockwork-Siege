class_name CombatLines
## Stand-in for FX beams / lightning / tracers until the FX thread lands: glowing quads that face the camera, drawn with one
## ImmediateMesh, each with a short life. Used only when no FX autoload offers beam/bolt/streak.

static var _mi: MeshInstance3D
static var _items: Array = []   # [a, b, col, w, life, t]

static func add(a: Vector3, b: Vector3, col: Variant, w: float, life: float) -> void:
	var c := Vector3(col[0], col[1], col[2]) if col is Array else Vector3(3, 2.6, 1.6)
	_items.append([a, b, c, maxf(0.02, w), life, life])

static func update(dt: float, parent: Node) -> void:
	if _mi == null or not is_instance_valid(_mi):
		_mi = MeshInstance3D.new(); _mi.mesh = ImmediateMesh.new(); _mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.no_depth_test = false; _mi.material_override = m; _mi.extra_cull_margin = 16384
		parent.add_child(_mi)
	var im := _mi.mesh as ImmediateMesh
	im.clear_surfaces()
	var cam := _mi.get_viewport().get_camera_3d() if _mi.is_inside_tree() else null
	var eye := cam.global_position if cam else Vector3(0, 50, 50)
	var n := 0
	for it in _items:
		it[5] -= dt
		if it[5] > 0: _items[n] = it; n += 1
	_items.resize(n)
	if n == 0: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for it in _items:
		var a: Vector3 = it[0]; var b: Vector3 = it[1]; var k: float = it[5] / it[4]
		var side: Variant = (b - a).cross(eye - a).normalized() * it[3] * 0.5
		var c: Vector3 = it[2] * k * 0.35
		var col := Color(c.x, c.y, c.z, 1.0)
		im.surface_set_color(col)
		for v in [a - side, a + side, b + side, a - side, b + side, b - side]: im.surface_add_vertex(v)
	im.surface_end()

static func clear() -> void: _items.clear()
