class_name BossMarks
extends MultiMeshInstance3D
## Flat glowing rings on the ground for the bosses' telegraphs (the red ring where a blow will land) and pools, used only until an
## FX autoload with V6.2's FX.ring exists. One MultiMesh of quads; a ring grows from 0.15 r to r and fades over its life
## (like V6.2's FX.ring sprite), a pool ("disc") holds its size and fades at the end. Additive, unshaded, cheap.

const MAX := 256
var items: Array = []   # {x, y, z, r, col: Color, life, t, disc}
var _buf := PackedFloat32Array()

func _init() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2); q.orientation = PlaneMesh.FACE_Y
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 v_c; varying float v_disc;
void vertex() { v_c = COLOR; v_disc = INSTANCE_CUSTOM.x; }
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float a = v_disc > 0.5 ? smoothstep(1.0, 0.8, d) * (0.55 + 0.45 * smoothstep(0.5, 0.95, d)) : smoothstep(0.62, 0.86, d) * smoothstep(1.0, 0.9, d);
	ALBEDO = v_c.rgb; ALPHA = a * v_c.a;
}"""
	var m := ShaderMaterial.new(); m.shader = sh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = q; mm.instance_count = MAX; mm.visible_instance_count = 0
	multimesh = mm; material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
	_buf.resize(MAX * 20)

## col = V6.2 linear HDR colour [r, g, b]. Returns the item (a pool keeps it to move / end it).
func add(x: float, y: float, z: float, r: float, col: Array, life := 0.5, disc := false) -> Dictionary:
	var m := maxf(1.0, maxf(col[0], maxf(col[1], col[2])))
	var it := {"x": x, "y": y, "z": z, "r": r, "col": Color(col[0] / m, col[1] / m, col[2] / m, minf(1.0, m * 0.35)), "life": maxf(0.05, life), "t": 0.0, "disc": disc}
	if items.size() >= MAX: items.pop_front()
	items.append(it)
	return it

func clear() -> void:
	items.clear(); multimesh.visible_instance_count = 0

func step(dt: float) -> void:
	if items.is_empty():
		if multimesh.visible_instance_count: multimesh.visible_instance_count = 0
		return
	var n := 0
	for it in items:
		it.t += dt
		if it.t < it.life:
			items[n] = it; n += 1
	items.resize(n)
	for i in n:
		var it: Dictionary = items[i]
		var f: float = it.t / it.life
		var r: float = it.r if it.disc else it.r * (0.15 + 0.85 * sqrt(f))
		var a: float = (1.0 - maxf(0.0, (f - 0.8) / 0.2)) if it.disc else (1.0 - f)
		var o := i * 20
		_buf[o] = r; _buf[o + 1] = 0; _buf[o + 2] = 0; _buf[o + 3] = it.x
		_buf[o + 4] = 0; _buf[o + 5] = 1; _buf[o + 6] = 0; _buf[o + 7] = it.y
		_buf[o + 8] = 0; _buf[o + 9] = 0; _buf[o + 10] = r; _buf[o + 11] = it.z
		var c: Color = it.col
		_buf[o + 12] = c.r; _buf[o + 13] = c.g; _buf[o + 14] = c.b; _buf[o + 15] = c.a * a
		_buf[o + 16] = 1.0 if it.disc else 0.0; _buf[o + 17] = 0; _buf[o + 18] = 0; _buf[o + 19] = 0
	multimesh.visible_instance_count = n
	if n: RenderingServer.multimesh_set_buffer(multimesh.get_rid(), _buf)
