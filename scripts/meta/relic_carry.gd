class_name KsRelicCarry extends Node3D
## The relic he carries home: it floats right above his head, clear of the banner on his back (Noah, Dec 31), and turns slowly; when he aims in first person it floats at the upper left of the view,
## clear of the crosshair. Placed on every drawn frame, after the camera has settled (Cam's late pass, 150). In the battle's step, as before, it stood
## still between two steps while he and the camera moved on, and its glow was missing on every frame without a step: at the horde governor's 30 Hz it
## blinked 30 times a second (Noah, Dec 30: "flashing violently in and out of view"). tests/relic_carry_test.gd
const SH := preload("res://shaders/fx/relic_light.gdshader")
const SPIN := 0.8                 # rad/s of real time: one turn in 8 s
const R := 0.42                   # its size beside him, m from its middle to its edge
const FP := Vector3(-0.68, 0.42, -1.7)   # its place before his eyes, for a view 60 degrees high
const FP_R := 0.17

var pivot := Node3D.new()         # turns; the model hangs in it by its middle
var light: MeshInstance3D
var _r := 1.0
var _k := 0.0                     # 0 put away (inside a tower, a close-up elsewhere) .. 1 out
var _y := NAN
var _lean := Vector2.ZERO
var _look: Node3D                 # the body _high was measured on
var _high := 0.0
var _a := 0.0
var _t := 0.0
var _near := false
var _mis: Array = []

## a halo for a relic, on the field or carried
static func halo(col: Array) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2.ONE
	var m := ShaderMaterial.new(); m.shader = SH; m.render_priority = 3
	var mx := maxf(0.01, maxf(col[0], maxf(col[1], col[2])))
	m.set_shader_parameter("glow", Vector3(col[0], col[1], col[2]) / mx)
	var n := MeshInstance3D.new(); n.mesh = q; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.extra_cull_margin = 4.0
	return n

func _init(model: Node3D, col: Array) -> void:
	name = "RelicCarried"; process_priority = 160; add_child(pivot)
	var b := AABB(); var first := true
	_mis = model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D: _mis.append(model)
	for mi: MeshInstance3D in _mis:
		var x := mi.transform; var p := mi.get_parent()
		while mi != model and p != model and p is Node3D: x = (p as Node3D).transform * x; p = p.get_parent()
		var a := x * mi.get_aabb(); b = a if first else b.merge(a); first = false
	pivot.add_child(model); model.position = -b.get_center()
	_r = maxf(0.2, b.size.length() * 0.5)
	light = halo(col); light.scale = Vector3.ONE * _r * 3.4; add_child(light)
	visible = false

func lit() -> bool: return is_visible_in_tree() and light.is_visible_in_tree() and _k > 0.0

func _process(dt: float) -> void:
	var rdt := minf(0.1, dt / maxf(Engine.time_scale, 1e-3))
	var C := Captain; var cam: Camera3D = C.camera
	if C.rig == null or not is_instance_valid(C.rig.root) or C.rig.skel == null: visible = false; return   # (he has left the field, to the title, and the relic goes a frame later)
	_t += rdt; _a = fposmod(_a + SPIN * rdt, TAU)
	var fp := 0.0
	if C.pilot == null: fp = smoothstep(0.0, 1.0, C.arms.aimK) if not C.arms.is_melee() else 0.0
	elif C.pa.on(): fp = smoothstep(0.05, 1.0, C.pa.aimK)
	fp = maxf(fp, smoothstep(0.35, 0.65, C.cam_pitch))                # looking up, he drops out of the view below: the relic stays
	# another eye than his own (a tower's close-up, the opening of a wave, the keep's gun) must not have it stuck to its glass
	var away: bool = not C.alive() or C.mode == "tower" or C.mode == "keep" or cam == null or (fp > 0.0 and (Cam.show != null or Cam.mode != "external" or Game.cine.on))
	_k = move_toward(_k, 0.0 if away else 1.0, rdt * 5.0)
	visible = _k > 0.0
	if not visible: _y = NAN; return
	if cam == null: return
	var s: float = C.S() / C.CAP_SCALE
	var top: float = C.y + _top(C) + R * minf(s, 1.5) * 1.2 + 0.06   # (its ring just clears what is highest on him)
	_y = top if is_nan(_y) or absf(top - _y) > 3.0 else lerpf(top, _y, exp(-9.0 * rdt))   # (it follows a jump or a step softly)
	var lean := Vector2.ZERO                                          # over his head also when he leans into a run, but not with every nod
	if C.rig.bi.has("neck"):
		var n: Vector3 = C.rig.skel.global_transform * C.rig.skel.get_bone_global_pose(C.rig.bi.neck).origin
		lean = Vector2(n.x - C.x, n.z - C.z).limit_length(0.6 * s)
	_lean = _lean.lerp(lean, 1.0 - exp(-5.0 * rdt))
	var r := R * minf(s, 1.5)
	var at := Vector3(C.x + _lean.x, _y + sin(_t * 1.3) * 0.05, C.z + _lean.y)
	# never on the crosshair: it rises as far as the line of his aim asks for where it hangs
	var e := cam.global_position; var f := -cam.global_basis.z; var flat := Vector2(f.x, f.z).length()
	if flat > 0.3:
		var line := e.y + f.y / flat * Vector2(at.x - e.x, at.z - e.z).length()
		at.y = clampf(line + r * 1.2 + 0.25, at.y, at.y + 2.0 * s)
	if fp > 0.0:
		var h := tan(deg_to_rad(cam.fov) * 0.5) / tan(deg_to_rad(30.0))   # (the same place and size in the picture however far a scope is zoomed)
		at = at.lerp(cam.global_transform * Vector3(FP.x * h, (FP.y + sin(_t * 1.3) * 0.012) * h, FP.z), fp)
		r = lerpf(r, FP_R * h, fp)
	if cam.global_position.distance_to(at) < r * 5.0 and fp <= 0.0: r = cam.global_position.distance_to(at) * 0.2   # (his back to a wall: never a wall of its own)
	_front(fp > 0.6)
	global_position = at; scale = Vector3.ONE * maxf(0.001, r / _r * smoothstep(0.0, 1.0, _k))
	pivot.rotation.y = C.cam_yaw + _a                                 # turns as he sees it: a quick look round doesn't whirl it
	(light.material_override as ShaderMaterial).set_shader_parameter("now", _t)

## how high his hat, or the banner on his back, reaches (m above his feet)
func _top(C: Node) -> float:
	if _look == C.rig.root: return _high
	_look = C.rig.root; _high = 0.0
	for mi: MeshInstance3D in _look.find_children("*", "MeshInstance3D", true, false):
		if mi.name in ["head", "banner"]: _high = maxf(_high, mi.get_aabb().end.y * C.rig.scl)
	if C.pilot != null or _high < 1.0: _high = (C.FP_EYE + 0.45) * C.S()   # (an automaton is one mesh, its raised arms and guns with it)
	return _high

## before his own eyes it is drawn in front of the world, as his hands are, and throws no shadow
func _front(on: bool) -> void:
	if on == _near: return
	_near = on
	for mi: MeshInstance3D in _mis:
		mi.set_instance_shader_parameter(&"ks_fpv", 1.0 if on else 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	(light.material_override as ShaderMaterial).set_shader_parameter("fpv", 1.0 if on else 0.0)
