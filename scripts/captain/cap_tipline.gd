class_name CapTipLine
extends MeshInstance3D
## V6.2 TipLine (batch 36, game.js ~39649): the katana tip's thin white line, a camera-facing additive strip through the tip's
## recent path that tapers into the tip itself and fades over `life` s. A new swing starts its own line (a zero-width join).
## Longer, brighter and wider with a finer blade (Captain.trail_samples sets life / w / col from katana_k). Two per captain
## (the right hand's and, with twin katanas, the left's).

var n := 260
var pts: Array = []   # {p: Vector3, at: float, z0: bool}
var life := 0.34
var w := 0.026
var col := Color(1.25, 1.27, 1.36)
var _im := ImmediateMesh.new()

func _init(n_ := 260) -> void:
	n = n_
	mesh = _im
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.no_depth_test = false
	m.render_priority = 9
	material_override = m

func push(p: Vector3, now: float) -> void:
	var L = pts[pts.size() - 1] if pts.size() else null
	if L != null and absf(L.p.x - p.x) + absf(L.p.y - p.y) + absf(L.p.z - p.z) < 0.015: return
	# a new swing starts its own line: a zero-width join keeps it from being tied to the last one
	if L != null and now - L.at > 0.07:
		pts.append({ p = L.p, at = L.at, z0 = true }); pts.append({ p = p, at = now, z0 = true })
	pts.append({ p = p, at = now, z0 = false })
	while pts.size() > n: pts.pop_front()

func clear() -> void:
	pts.clear(); _im.clear_surfaces()

func update(now: float, cam: Vector3) -> void:
	while pts.size() and now - pts[0].at > life: pts.pop_front()
	_im.clear_surfaces()
	var m := pts.size()
	if m < 2: return
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in m:
		var p: Dictionary = pts[i]
		var a: Vector3 = pts[maxi(0, i - 1)].p
		var b: Vector3 = pts[mini(m - 1, i + 1)].p
		var s := (b - a).cross(cam - p.p)
		var l := s.length()
		if l < 1e-6: l = 1.0
		var f := clampf(1.0 - (now - p.at) / life, 0.0, 1.0)
		var head := minf(1.0, (m - 1 - i) * 0.34 + 0.3)   # the newest end tapers into the tip itself
		var ww := 0.0 if p.z0 else w * pow(f, 0.55) * head / l
		var k := f * f
		var c := Color(col.r * k, col.g * k, col.b * k, 1.0)
		_im.surface_set_color(c); _im.surface_add_vertex(p.p + s * ww)
		_im.surface_set_color(c); _im.surface_add_vertex(p.p - s * ww)
	_im.surface_end()
