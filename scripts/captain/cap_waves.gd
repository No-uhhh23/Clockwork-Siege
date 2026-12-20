class_name CapWaves
extends MeshInstance3D
## The katana's flying white waves (KWAVE): each a crescent strip through the smoothed path of the blade's tip, flying out from him.

var _im := ImmediateMesh.new()

func _init() -> void:
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	material_override = m

## lines: [[points, width, colour], ...] (a vertical ribbon along each polyline, brightest in its middle)
func draw(lines: Array) -> void:
	_im.clear_surfaces()
	for L in lines:
		var pts: Array = L[0]
		if pts.size() < 2: continue
		var w: float = L[1]
		var c: Color = L[2]
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var end := 1.0 - absf(2.0 * i / (pts.size() - 1) - 1.0)
			_im.surface_set_color(Color(c.r, c.g, c.b, clampf(end * 1.6, 0.0, 1.0) * 0.8))
			_im.surface_add_vertex(pts[i] + Vector3(0, w * end, 0))
			_im.surface_add_vertex(pts[i] - Vector3(0, w * end, 0))
		_im.surface_end()
