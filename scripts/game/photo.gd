class_name KsPhoto
extends CanvasLayer
## The photo mode (pause menu, "Photo"): the battle stands still and the eye flies free. Move, rise, tilt, change the lens, the hour of the day, the colours,
## blur what is not looked at, and keep the picture: a PNG in the player's Pictures folder, in "Clockwork Siege".
## Game.photo is one of these from the start. open() from a paused battle; close() puts back the view, the hour and the pause menu. Time stays still all along, so
## nothing of the battle can change in it. While it is open UI.mode is "photo" and Cam.photo true (walls that stand aside for the captain are whole again).
## Bodies draw themselves when the view moves in a pause (KsHordeMesh.LateDraw); the camera is the game's own.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const SPEED := 9.0         # m/s; Shift: x4
const FAR := 170.0         # m from the castle, as far as it flies
const HIGH := 70.0
const LENS := [12.0, 100.0]
const LOOKS := ["Natural", "Golden", "Old film", "Ink"]
const BLURS := [0.0, 0.05, 0.11]

var on := false
var cam: Camera3D
var hour := 0.0            # as the slider has it
var look := 0
var blur := 0
var last_path := ""        # the newest picture
var _was := {}
var _at := Vector3.ZERO
var _v := Vector3.ZERO
var _yaw := 0.0; var _pitch := 0.0; var _roll := 0.0; var _fov := 50.0; var _gfov := 50.0
var _focus := 12.0
var _look_by := Vector2.ZERO
var _bar: Control
var _said: Label
var _said_t := 0.0
var _flash: ColorRect
var _tone: ColorRect
var _hourbar: ProgressBar
var _name: Label
var _busy := false
var _frames := 0

func _ready() -> void:
	layer = 30; process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 200; visible = false   # (after Cam's late step, before the bodies are drawn)

static func allowed() -> bool: return bool(Nb.v("Battle", "active", false)) and not bool(Nb.v("Battle", "attract", false)) and not (KsNet.rival and KsNet.rival.where != "alone")

func open() -> void:
	if on or not allowed() or Cam.camera == null: return
	on = true; visible = true; cam = Cam.camera; get_tree().paused = true; UI.pause_open = false
	UI.clear(); UI.mode = "photo"; Cam.end_menu()
	var D: Variant = World.day
	_was = {"x": cam.global_transform, "fov": cam.fov, "near": cam.near, "att": cam.attributes, "hour": D.hour if D else -1.0, "hud": Hud.root.visible, "map": World.map_id if "map_id" in World else ""}
	Hud.show_hud(false); Cam.photo = true
	_at = cam.global_position; var e := cam.global_basis.get_euler(); _yaw = e.y; _pitch = e.x; _roll = 0.0; _fov = cam.fov; _gfov = maxf(cam.fov, 45.0); _v = Vector3.ZERO; _look_by = Vector2.ZERO   # (opened through a scope, the lens widens: nobody can fly at eight times)
	_stand_back(true)
	if Captain.fp_on and Captain.ctl:   # opened behind his own eyes: a few steps back and to the side, so that he is in the picture (nearer where a wall or a rock stands)
		var b := cam.global_basis; var back := 5.0 if Captain.pilot != null else 3.2; var S: KsSolids = World.solids
		if S: back = S.cam_back(_at.x, _at.y, _at.z, b.z.x, b.z.z, back, 0.2)
		_at = _room(_at + Vector3(b.z.x, 0, b.z.z).normalized() * back + Vector3(b.x.x, 0, b.x.z).normalized() * 0.25 * back + Vector3.UP * 0.25)
	hour = clampf(float(_was.hour), 1.0, 75.0); look = 0; blur = 0; _busy = false; _frames = 0
	if _bar == null: _build()
	_apply(); _bar.visible = true; _bar.modulate.a = 1.0; _flash.color.a = 0.0; _said.modulate.a = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Nb.sfx("select")

## back to the pause menu, everything as it was
func close(menu := true) -> void:
	if not on: return
	on = false; visible = false; Cam.photo = false; _stand_back(false)
	if is_instance_valid(cam): cam.global_transform = _was.x; cam.fov = _was.fov; cam.near = _was.near; cam.attributes = _was.att
	if World.day and _was.hour > 0.0 and absf(World.day.hour - _was.hour) > 0.001: World.day.show(_was.hour)
	Hud.show_hud(_was.hud); World.view_moved(); cam = null
	if UI.mode == "photo": UI.mode = "none"
	if menu and allowed(): UI.open_pause()

## what belongs to his own eyes stays behind while the eye flies: the hands and the gun before the view, the scope, a sight's see-through tower and castle roof; his
## body stands there instead, its weapon in hand (an automaton gets its head back). All of it comes back on close, as the battle left it
var _own := {}
func _stand_back(away: bool) -> void:
	Captain.view_away(1.0 if away else 0.0); Keep.view_away(1.0 if away else 0.0)
	var sc: Variant = Captain.gunfx.scope_layer if Captain.gunfx else null
	if away:
		_own = {"scope": sc != null and sc.visible, "fade": Possess.active, "roof": CastleView.HOLES_MAT.get_shader_parameter(&"cut_y"), "ghosts": Captain._ghosts.duplicate()}
		if sc: sc.visible = false
		if Keep.active: CastleView.HOLES_MAT.set_shader_parameter(&"cut_y", 1000.0)
		if Possess.active: Possess._set_fade(Possess.active, 0.0)
		for t: Variant in _own.ghosts: if is_instance_valid(t): t.ghost(0.0)
		return
	if sc and _own.get("scope", false): sc.visible = true
	if Keep.active and _own.get("roof") != null: CastleView.HOLES_MAT.set_shader_parameter(&"cut_y", _own.roof)
	if Possess.active and Possess.active == _own.get("fade"): Possess._set_fade(Possess.active, 0.0 if Possess.fade < 0.02 else minf(1.0, Possess.fade * 1.25))
	for t: Variant in _own.get("ghosts", {}): if is_instance_valid(t) and Captain._ghosts.has(t): t.ghost(_own.ghosts[t])
	_own = {}

# ------------------------------------------------------------------------------------------------- what he does
func _input(e: InputEvent) -> void:
	if not on: return
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _look_by += e.relative
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: _gfov = clampf(_gfov * 0.93, LENS[0], LENS[1])
			MOUSE_BUTTON_WHEEL_DOWN: _gfov = clampf(_gfov / 0.93, LENS[0], LENS[1])
			MOUSE_BUTTON_LEFT:
				if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				else: take()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE: get_viewport().set_input_as_handled(); close(); return
			KEY_ENTER, KEY_KP_ENTER: take()
			KEY_F: look = (look + 1) % LOOKS.size(); _apply(); Nb.sfx("ui")
			KEY_B: blur = (blur + 1) % BLURS.size(); _apply(); Nb.sfx("ui")
			KEY_H: _bar.visible = not _bar.visible
			KEY_X: _roll = 0.0
	get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and on: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # (a click takes it back)

func _key(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) else 0.0

func _process(dt: float) -> void:
	if not on: return
	if not is_instance_valid(cam) or not allowed() or not get_tree().paused or UI.mode != "photo": close(false); return   # (a friend went on, another battle)
	dt = minf(dt / maxf(0.01, Engine.time_scale), 0.05); _frames += 1
	var sens: float = 0.0022 * float(Save.settings().get("sens", 1.0)) * clampf(_fov / 60.0, 0.15, 1.2)
	_yaw -= _look_by.x * sens; _pitch = clampf(_pitch - _look_by.y * sens * (-1.0 if Save.settings().get("invertY") else 1.0), -1.5, 1.5); _look_by = Vector2.ZERO
	_roll = clampf(_roll + (_key(KEY_Z) - _key(KEY_C)) * dt * 0.6, -0.8, 0.8)
	var h := _key(KEY_RIGHT) - _key(KEY_LEFT)
	if h != 0.0 and World.day: hour = clampf(hour + h * dt * 14.0, 1.0, 75.0); World.day.show(hour)
	_fov = lerpf(_fov, _gfov, 1.0 - exp(-dt * 12.0))
	var b := Basis.from_euler(Vector3(_pitch, _yaw, 0)); var go := b * Vector3(_key(KEY_D) - _key(KEY_A), 0, _key(KEY_S) - _key(KEY_W)); go.y += _key(KEY_E) - _key(KEY_Q)
	_v = _v.lerp(go.limit_length(1.0) * SPEED * (4.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0), 1.0 - exp(-dt * 7.0)); _at = _room(_at + _v * dt)
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, _roll)), _at); cam.fov = _fov; cam.near = 0.05; cam.reset_physics_interpolation()
	World.view_moved(); if World.flora_mat: World.flora_mat.set_shader_parameter("flora_eye", Vector3(0, -9999, 0))   # (no leaves step aside for the captain)
	if blur > 0: _focus = lerpf(_focus, _far_of(), 1.0 - exp(-dt * 8.0)); _blur_on()
	_hourbar.value = hour
	_said_t -= dt; _said.modulate.a = move_toward(_said.modulate.a, 1.0 if _said_t > 0.0 else 0.0, dt * 4.0); _flash.color.a = move_toward(_flash.color.a, 0.0, dt * 3.0)

## never under the land nor in the water, never out of the realm
func _room(p: Vector3) -> Vector3:
	var r := Vector2(p.x, p.z).limit_length(FAR); p.x = r.x; p.z = r.y
	p.y = clampf(p.y, World.height(p.x, p.z) + 0.35, HIGH); return p

## how far off is what stands in the middle of the picture: the land, or a body near the line of sight
func _far_of() -> float:
	var d := -cam.global_basis.z; var best := 90.0
	var s := 0.5
	while s < 90.0:
		var p := _at + d * s
		if p.y < World.height(p.x, p.z): best = s; break
		s *= 1.07
	var C := Nb.node("Captain"); var all: Array = [[C.x, C.y + 1.1, C.z, 0.7]] if C and C.alive() else []
	for e in Enemies.list: if e.alive: all.append([e.x, e.y + 0.7 * e.scale, e.z, 0.7 * e.scale])
	for u in Units.list: if u.alive: all.append([u.x, u.y + 0.9, u.z, 0.6])
	for t in Towers.list: all.append([t.x, World.height(t.x, t.z) + 3.0, t.z, 2.6])
	for q in all:
		var v := Vector3(q[0], q[1], q[2]) - _at; var a := v.dot(d)
		if a > 0.4 and a < best and (v - d * a).length() < float(q[3]) + a * 0.02: best = a
	return best

func _blur_on() -> void:
	var A: CameraAttributesPractical = cam.attributes as CameraAttributesPractical
	if A == null or A == _was.att: A = CameraAttributesPractical.new(); cam.attributes = A
	A.dof_blur_far_enabled = true; A.dof_blur_near_enabled = true; A.dof_blur_amount = BLURS[blur]
	A.dof_blur_far_distance = _focus * 1.12 + 0.4; A.dof_blur_far_transition = _focus * 0.9 + 2.0; A.dof_blur_near_distance = maxf(0.06, _focus * 0.72 - 0.2); A.dof_blur_near_transition = maxf(0.05, _focus * 0.4)

func _apply() -> void:
	_tone.visible = look > 0; (_tone.material as ShaderMaterial).set_shader_parameter("look", look); _name.text = LOOKS[look]
	if blur == 0 and on: cam.attributes = _was.att
	elif on: _focus = _far_of(); _blur_on()

# ------------------------------------------------------------------------------------------------- the picture
static func folder() -> String:
	var p := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	return p.path_join("Clockwork Siege") if p != "" and DirAccess.dir_exists_absolute(p) else "user://pictures"

func take() -> void:
	if _busy or not on: return
	_busy = true; var bar := _bar.visible; _bar.visible = false; _said.visible = false; _flash.visible = false
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	var ok := false; var tex := get_viewport().get_texture(); var img: Image = tex.get_image() if tex and DisplayServer.get_name() != "headless" else Image.create(4, 4, false, Image.FORMAT_RGB8)
	_bar.visible = bar; _said.visible = true; _flash.visible = true; _busy = false
	if not on: return
	_flash.color.a = 0.8 if not Save.settings().get("reduceFlash", false) else 0.15; Nb.sfx("shutter")
	var dir := folder(); var d := Time.get_datetime_dict_from_system()
	if img and (DirAccess.dir_exists_absolute(dir) or DirAccess.make_dir_recursive_absolute(dir) == OK):
		var n := "Clockwork Siege %04d-%02d-%02d %02d.%02d.%02d" % [d.year, d.month, d.day, d.hour, d.minute, d.second]; var p := dir.path_join(n + ".png"); var i := 2
		while FileAccess.file_exists(p): p = dir.path_join("%s (%d).png" % [n, i]); i += 1
		ok = img.save_png(p) == OK
		if ok: last_path = p
	_said.text = ("Saved in Pictures, Clockwork Siege" if not dir.begins_with("user") else "Saved with the game's own files") if ok else "The picture could not be saved"; _said_t = 2.6

# ------------------------------------------------------------------------------------------------- what is on the screen
func _build() -> void:
	_tone = ColorRect.new(); _tone.set_anchors_preset(Control.PRESET_FULL_RECT); _tone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/fx/photo.gdshader"); _tone.material = m; add_child(_tone)
	_bar = PanelContainer.new(); _bar.theme = Kit.make_theme(); _bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_stylebox_override("panel", Kit._box(Color(0.045, 0.03, 0.022, 0.72), Color(Kit.GOLD, 0.35), 1, 10, Vector4(22, 10, 22, 10)))
	_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 26); _bar.grow_horizontal = Control.GROW_DIRECTION_BOTH; _bar.grow_vertical = Control.GROW_DIRECTION_BEGIN; add_child(_bar)
	var row := Kit.hbox(26); _bar.add_child(row)
	var part := func(keys: Array, what: Control) -> void:
		var h := Kit.hbox(5); for k: String in keys: h.add_child(Kit.key_cap(k, 26))
		what.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(what); row.add_child(h)
	part.call(["lmb"], Kit.label("Photo", 18, Kit.GOLD2)); part.call(["w", "a", "s", "d"], Kit.label("Fly", 18)); part.call(["q", "e"], Kit.label("Down, up", 18)); part.call(["wheel"], Kit.label("Zoom", 18))
	_hourbar = Kit.pbar(0.0, Kit.GOLD, 8, 120); _hourbar.min_value = 1.0; _hourbar.max_value = 75.0
	var hr := Kit.hbox(8, [Kit.icon("m_sun", Kit.GOLD2, 22), _hourbar, Kit.icon("m_moon", "#a9bfff", 20)]); _hourbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	part.call(["left", "right"], hr)
	_name = Kit.label(LOOKS[0], 18); _name.custom_minimum_size.x = 78; part.call(["f"], _name); part.call(["b"], Kit.label("Blur", 18)); part.call(["z", "c"], Kit.label("Tilt", 18)); part.call(["h"], Kit.label("Hide", 18)); part.call(["esc"], Kit.label("Back", 18))
	_said = Kit.label("", 20, Kit.PAPER); _said.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 34); _said.grow_horizontal = Control.GROW_DIRECTION_BOTH; Kit.on_world(_said); add_child(_said)
	_flash = ColorRect.new(); _flash.color = Color(1, 0.98, 0.94, 0); _flash.set_anchors_preset(Control.PRESET_FULL_RECT); _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_flash)
