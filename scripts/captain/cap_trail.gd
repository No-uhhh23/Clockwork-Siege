class_name CapTrail
extends MeshInstance3D
## The sword trail (V6.2 SwordTrail, batch 20/24/47): a ribbon between the blade's inner edge and its tip over the last ~0.1 s, a faint
## steel smear under the bloom threshold (not a light streak). Captain.trail_samples pushes 3-9 samples a frame along the real swing.

const LIFE := 0.11
var col := Color(1.0, 0.97, 0.9)
var _pts := []   # [base, tip, t]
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

func push(b: Vector3, tp: Vector3, t: float) -> void:
	_pts.append([b, tp, t])
	if _pts.size() > 96:
		_pts.pop_front()

func clear() -> void:
	_pts.clear()
	_im.clear_surfaces()

func update(now: float) -> void:
	while _pts.size() and now - _pts[0][2] > LIFE:
		_pts.pop_front()
	_im.clear_surfaces()
	if _pts.size() < 2:
		return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for p in _pts:
		var a := clampf(1.0 - (now - p[2]) / LIFE, 0.0, 1.0)
		_im.surface_set_color(Color(col.r, col.g, col.b, 0.0))
		_im.surface_add_vertex(p[0])
		_im.surface_set_color(Color(col.r, col.g, col.b, 0.35 * a * a))
		_im.surface_add_vertex(p[1])
	_im.surface_end()
