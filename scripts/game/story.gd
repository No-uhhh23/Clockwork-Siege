class_name KsStory
extends CanvasLayer
## The opening story, once, at the start of realm 1's first battle (SAVE.story.intro = VER; an older 1 is V6.2's slideshow, so everyone
## sees this one). Nine shots on the battlefield itself, in its own hours of light (scripts/game/story_set.gd):
##   wind    dawn: you wind Mochi, the clockwork lamb (hold), and he wakes          run     Suzu and Mochi through the meadow
##   valley  a day passes over the valley, forty-one lanterns are lit               turn    night: his key stops, and turns backwards
##   fall    the same valley: every eye goes red, the lanterns go out, 41 .. 9      climb   nine lanterns come up to your hut
##   bell    Suzu still has his bell                                                home    the morning mist: he comes home
##   stand   you raise your lantern (hold), the sun comes up, the title; then the camera is yours and the first wave is Mochi's
## One verb ties it together: HOLD. It wakes the lamb, it does nothing when the key turns backwards, it lights the last lantern.
## Nothing waits on the player: every hold goes on by itself after a moment. Hold Esc (or click Skip) skips. Time is held all the while
## (Game skips its sim while `on`). Nothing is loaded before it starts: the first shot plays while the rest is read by the loader's threads.

const VER := 2
const SHOTS := [["wind", 10.0], ["run", 6.0], ["valley", 12.5], ["turn", 13.0], ["fall", 9.0], ["climb", 7.0], ["bell", 8.0], ["home", 9.0], ["stand", 11.5]]
const FILES := ["res://assets/models/story/%s.scn", ["lamb", "suzu", "mother", "granny", "farmer", "boy"]]
const LAMPS := 41
const LEFT := 9
const BG_CASTLE := "res://assets/castle/stage_30.scn"
const HOLD_T := 2.4           # seconds of holding that wind him up
const WAIT := 3.0             # .. and how long a prompt waits before it goes on by itself

var on := false
var t := 0.0                  # since it began
var shot := -1
var tt := 0.0                 # in this shot
var auto_input := false       # tests: nobody at the mouse
var stage_script: GDScript = KsStorySet
var S: Node3D                 # the stage (KsStorySet)
var rig: CapRig               # you: the shepherd (his own copy; the real captain waits out of sight)
var staff := false
var P := CapPose.new()
var F := Vector2(0, 1)        # toward the camp the first wave comes from
var hold := 0.0               # the prompt's progress 0..1
var _asked := 0.0             # how long the prompt has been up
var _once := {}
var _fade := 1.0
var _fade_to := 0.0
var _fade_v := 0.6
var _skip := 0.0
var _hidden: Array = []
var _cap_mode := 0
var _attr: CameraAttributesPractical
var _attr0: CameraAttributes
var _rams: Array = []
var _spots: Array = []        # the houses
var _burning: Array = []
var _lantern: Dictionary      # yours
var _mochi: KsStorySet.Puppet
var _flock: Array = []
var _bell: Node3D
var _count := LAMPS
var _black: ColorRect
var _words: VBoxContainer
var _num: Label
var _num_s: Label
var _ring: Control
var _skip_l: Label
var _ui: Control
var _title: VBoxContainer
var _score: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS

func done() -> bool:
	var s: Variant = Save.data.get("story")
	return s is Dictionary and int(s.get("intro", 0)) >= VER

func want() -> bool:
	var B := Nb.node("Battle")
	return B != null and B.active and not B.attract and B.sword_start and B.map_idx == 0 and B.state == "prep" and B.wave == 0 \
		and not done() and get_parent().camera != null and not get_parent().bot.on and not get_parent().dev.on

func dur() -> float:
	var d := 0.0
	for s in SHOTS: d += s[1]
	return d

# ================================================================================================= in and out
func start() -> void:
	on = true; t = 0.0; tt = 0.0; shot = -1; _once = {}; hold = 0.0; _asked = 0.0; _skip = 0.0; _count = LAMPS
	_rng.seed = 41
	for id in FILES[1]: ResourceLoader.load_threaded_request(FILES[0] % id)
	if ResourceLoader.exists(BG_CASTLE): ResourceLoader.load_threaded_request(BG_CASTLE)
	var G := get_parent()
	var gates: Array = Nb.do("Waves", "active_gates", [0, 1], [0])
	F = (G.sector_point(int(gates[0]) if gates.size() else 0) as Vector2).normalized()
	var C := Nb.node("Captain")
	if C:
		if C.ctl: C.release_control()
		_cap_mode = C.process_mode; C.process_mode = Node.PROCESS_MODE_DISABLED
		if C.rig and C.rig.root: C.rig.root.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var K := Nb.node("Cam")
	if K: K.mode = "cine"
	G.cine.bars(true)
	_attr = CameraAttributesPractical.new(); _attr0 = G.camera.attributes; G.camera.attributes = _attr
	S = stage_script.new(); G.scene.add_child(S); S.setup(World)
	_hide_field()
	rig = CapRig.new(); rig.load_look(1, "w0", "looks", "t0"); S.add_child(rig.root); rig.root.visible = false
	_make_ui()
	Nb.do("Music", "hold", [true])
	var sc := "res://assets/music/story.ogg"
	if ResourceLoader.exists(sc):
		_score = AudioStreamPlayer.new(); _score.stream = load(sc); _score.bus = &"Music" if AudioServer.get_bus_index("Music") >= 0 else &"Master"; add_child(_score); _score.play()

## the battle's own markings are not there yet: tower pads, banners' ring
func _hide_field() -> void:
	_hidden = []
	for pl in World.plots:
		for k in ["pad"]:
			var n: Variant = pl.get(k)
			if n is Node3D and n.visible: n.visible = false; _hidden.append(n)
		for k in ["ring", "sigil"]:   # World shows and hides these itself every frame: take them off every layer instead
			var n: Variant = pl.get(k)
			if n is VisualInstance3D: n.layers = 0

func _make_ui() -> void:
	_ui = Control.new(); _ui.set_anchors_preset(Control.PRESET_FULL_RECT); _ui.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.theme = Kit.make_theme(); add_child(_ui)
	_black = ColorRect.new(); _black.color = Color.BLACK; _black.set_anchors_preset(Control.PRESET_FULL_RECT); _black.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.add_child(_black)
	_fade = 1.0; _fade_to = 1.0
	_words = Kit.vbox(4); _words.set_anchors_preset(Control.PRESET_FULL_RECT); _words.alignment = BoxContainer.ALIGNMENT_END; _words.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.add_child(_words)
	_ring = StoryRing.new(); _ring.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); _ring.position = Vector2(0, 0); _ring.modulate.a = 0.0; _ui.add_child(_ring)
	_skip_l = Kit.label("Skip   hold Esc", 18, Kit.PAPER, Kit.serif); _skip_l.mouse_filter = Control.MOUSE_FILTER_IGNORE; _skip_l.modulate.a = 0.0; _ui.add_child(_skip_l)

func finish() -> void:
	if not on: return
	on = false
	var G := get_parent()
	Save.data.get_or_add("story", {}).intro = VER
	Save.persist()
	if is_instance_valid(S): S.restore(); S.queue_free()
	S = null; rig = null; _flock = []; _rams = []; _mochi = null; _bell = null; _burning = []; _lantern = {}
	for n in _hidden: if is_instance_valid(n): n.visible = true
	_hidden = []
	for pl in World.plots:
		for k in ["ring", "sigil"]:
			if pl.get(k) is VisualInstance3D: pl[k].layers = 1
	Nb.do("FX", "clear")
	if G.camera: G.camera.attributes = _attr0
	if _score:
		var tw0 := create_tween(); tw0.tween_property(_score, "volume_db", -50.0, 1.6 if shot >= SHOTS.size() - 1 else 0.6); tw0.tween_callback(_score.queue_free); _score = null
	Nb.do("Music", "hold", [false])
	# the First Steps lessons start on their own now (Hud.guide l_want: realm 1, wave 0, prep)
	if is_instance_valid(_ui):
		var u := _ui; var tw := create_tween(); tw.tween_property(u, "modulate:a", 0.0, 0.9); tw.tween_callback(u.queue_free)
	_ui = null
	G.cine.bars(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var K := Nb.node("Cam")
	if K and K.mode == "cine": K.mode = "strategic"
	var C := Nb.node("Captain")
	if C:
		C.process_mode = _cap_mode
		if C.rig and C.rig.root: C.rig.root.visible = true
		if C.rig and C.alive() and Nb.v("Battle", "active", false): C.take_control(G.camera)

# ================================================================================================= per frame
func _input(ev: InputEvent) -> void:
	if not on: return
	if ev is InputEventKey or ev is InputEventMouseButton or ev is InputEventJoypadButton: get_viewport().set_input_as_handled()   # no pause menu, no captain, meanwhile

func _held() -> bool:
	if auto_input: return false
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)

func _skipping() -> bool:
	if auto_input: return false
	if Input.is_physical_key_pressed(KEY_ESCAPE) or Input.is_joy_button_pressed(0, JOY_BUTTON_B): return true
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _skip_l.get_global_rect().grow(18).has_point(_ui.get_global_mouse_position())

## per frame (real seconds) from Game while on
func update(real_dt: float) -> void:
	if not on: return
	var dt := minf(real_dt, 0.1)
	t += dt
	# the skip
	_skip = move_toward(_skip, 1.0 if _skipping() else 0.0, dt * (1.6 if _skipping() else 3.0))
	if _skip >= 1.0: finish(); return
	# the first picture waits (in black, under the first words) for the cast; it is there long before the words are read
	if shot < 0:
		if t < 1.4 or not _cast_ready(): _layout(dt); return
		_cast()
		_next()
	tt += dt
	while shot < SHOTS.size() and tt >= _len(): 
		if shot == SHOTS.size() - 1: finish(); return
		_next()
	var id: String = SHOTS[shot][0]
	var rem := _len() - tt
	if rem < 0.3 and id not in ["stand", "climb"]: _fade_to = 1.0; _fade_v = 4.0
	_attr.dof_blur_far_enabled = false; _attr.dof_blur_near_enabled = false
	call("_s_" + id, tt, dt)
	rig.drift(dt)
	S.update(dt)
	Nb.do("FX", "update", [dt])
	_layout(dt)

func _len() -> float: return _once.get("len", SHOTS[shot][1])

func _next() -> void:
	if S.castle: S.castle.visible = false
	shot += 1; tt = maxf(0.0, tt - (_len() if shot > 0 else 0.0)) if shot > 0 else 0.0
	if shot > 0: tt = 0.0
	_once = {}; hold = 0.0; _asked = 0.0
	_fade = 1.0 if shot > 0 else _fade; _fade_to = 0.0; _fade_v = 2.6 if shot > 0 else 0.55
	_say()
	_ring.modulate.a = 0.0
	rig.root.visible = false; staff = false
	for k in S.people: S.people[k].n.visible = false
	for l in S.lambs: l.n.visible = false
	for r in _rams: r.visible = false
	if _bell: _bell.visible = false
	for L in S.lamps: if L.get("ground"): L.n.visible = false
	Nb.do("FX", "clear")
	call("_in_" + SHOTS[shot][0])

func at(sec: float, key: String) -> bool:
	if tt < sec or _once.has(key): return false
	_once[key] = true
	return true

func _layout(dt: float) -> void:
	if not is_instance_valid(_ui): return
	_fade = move_toward(_fade, _fade_to, dt * _fade_v); _black.color.a = smoothstep(0.0, 1.0, _fade)
	var vs := _ui.size
	_skip_l.position = Vector2(vs.x - _skip_l.size.x - 40, 0.055 * vs.y - _skip_l.size.y / 2)
	_skip_l.modulate = Color(1, 1, 1, 0.75).lerp(Color(2.2, 1.9, 1.3, 1), _skip) if t > 2.0 else Color(1, 1, 1, 0)
	_skip_l.text = "Skip   hold Esc" if _skip <= 0.0 else "Skip   " + "●".repeat(int(_skip * 8.0) + 1)
	_ring.position = Vector2(vs.x / 2, vs.y * 0.765)

# ---------------------------------------------------------------- words
## one or two lines at the foot of the picture; no arguments clears them
func _say(big := "", small := "", hold_s := 99.0) -> void:
	for c in _words.get_children():
		var w := c as Control
		if w.has_meta("out"): continue
		w.set_meta("out", true)
		w.queue_free()
	if big == "": return
	var box := Kit.vbox(0); box.alignment = BoxContainer.ALIGNMENT_END; box.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for q in [[big, 34, Kit.PAPER], [small, 23, Color("#d9c9a4")]]:
		if q[0] == "": continue
		var l := Kit.label(q[0], q[1], q[2], Kit.serif); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); l.add_theme_constant_override("shadow_offset_y", 2); l.add_theme_constant_override("shadow_outline_size", 9)
		box.add_child(l)
	var pad := Control.new(); pad.custom_minimum_size = Vector2(0, _ui.size.y * (0.012 if small != "" else 0.032)); box.add_child(pad)
	_words.add_child(box); box.modulate.a = 0.0
	var tw := box.create_tween(); tw.tween_property(box, "modulate:a", 1.0, 0.9)
	if hold_s < 90.0: tw.tween_interval(hold_s); tw.tween_property(box, "modulate:a", 0.0, 0.6)

## the hold: a ring that fills. auto = goes on by itself after WAIT seconds. Returns true once, when it is full.
func _ask(dt: float, label: String, auto := true, speed := 1.0 / HOLD_T) -> bool:
	if hold >= 1.0: return false
	_asked += dt
	_ring.label = label; _ring.dead = false
	_ring.modulate.a = move_toward(_ring.modulate.a, 1.0, dt * 2.5)
	var h := _held()
	if h or (auto and _asked > WAIT): hold = minf(1.0, hold + dt * speed)
	_ring.down = h; _ring.k = hold; _ring.queue_redraw()
	return hold >= 1.0

func _ask_out(dt: float) -> void: _ring.modulate.a = move_toward(_ring.modulate.a, 0.0, dt * 2.5)

func sfx(n: String, o := {}) -> void:
	var q := {"possessed": true}; q.merge(o, true)
	Nb.do("Sfx", "play", [n, q])

# ---------------------------------------------------------------- camera
static func ez(k: float) -> float: k = clampf(k, 0.0, 1.0); return k * k * (3.0 - 2.0 * k)
static func sm(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)
func gy(x: float, z: float) -> float: return KsU.ground_y(x, z)
func g3(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x, gy(x, z) + up, z)

func shoot(pos: Vector3, look: Vector3, fov: float, focus := 0.0, blur := 0.06) -> void:
	var cam: Camera3D = get_parent().camera
	var h := Vector3(sin(t * 0.9) * 0.012 + sin(t * 2.1) * 0.004, sin(t * 1.3 + 1.0) * 0.012, cos(t * 0.7) * 0.012) * clampf(pos.distance_to(look) * 0.25, 0.3, 3.0)   # a held camera breathes
	pos.y = maxf(pos.y, gy(pos.x, pos.z) + 0.25)
	cam.fov = fov; cam.global_position = pos + h
	if pos.distance_to(look) > 0.01: cam.look_at(look + h * 0.4)
	if focus > 0.0:
		_attr.dof_blur_far_enabled = true; _attr.dof_blur_far_distance = focus; _attr.dof_blur_far_transition = focus * 1.4; _attr.dof_blur_amount = blur

# ---------------------------------------------------------------- you
func cap(pos: Vector3, yaw: float, pose: CapPose, extras := {}) -> void:
	rig.root.visible = true
	rig.weapon.visible = staff
	rig.apply(pose, pos, yaw, 0.0, {}, false, 0.0, 0.0, extras)

## a world point in his own space (where his hands are told to go)
func cap_in(pos: Vector3, yaw: float, p: Vector3) -> Vector3:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * rig.scl), pos).affine_inverse() * p

func _pose(o: Dictionary) -> CapPose: return CapPose.make(o)

## walking (ph in steps); hands: right on the staff or hanging, left holding a lantern out
func _walk_pose(ph: float, lamp_h := 1.05) -> CapPose:
	var s := sin(ph * PI); var c := cos(ph * PI)
	var p := CapPose.make({"h": [-0.36, 0.98, 0.16 + 0.1 * s], "b": [0.05, 1.0, 0.12], "e": [0, 0, 1], "free": [0.3, lamp_h, 0.42], "L": 0.0})
	p.lt = 0.42 * s; p.rt = -0.42 * s; p.lk = maxf(0.0, c) * 0.7; p.rk = maxf(0.0, -c) * 0.7; p.hipY = -0.03 + 0.025 * absf(s); p.spPitch = 0.1; p.spYaw = 0.08 * s
	return p

## the lantern from his left hand
func _in_hand(L: Dictionary) -> void:
	L.n.global_position = rig.hand_pos("L") + Vector3(0, -0.42, 0)
	L.n.rotation = Vector3(sin(t * 2.1) * 0.07, 0, cos(t * 1.7) * 0.07)

# ================================================================================================= the cast
func _cast_ready() -> bool:
	for id in FILES[1]:
		if ResourceLoader.load_threaded_get_status(FILES[0] % id) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return false
	return true

func _cast() -> void:
	for id in FILES[1]: KsData.put_model("res://assets/models/story/%s.scn" % id, ResourceLoader.load_threaded_get(FILES[0] % id))
	_mochi = S.lamb()
	S.person("suzu").b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001)
	S.mood("dawn")
	var me: MeshInstance3D = null   # the houses, and forty-one lanterns: three to a house, the last two at your own door
	_spots = []
	var R := Vector2(F.y, -F.x)     # to the right as you look out from the gate
	for q in [[-20, 27], [-7, 33], [9, 28], [23, 34], [-31, 41], [-14, 48], [4, 45], [19, 50], [36, 44], [-26, 61], [-3, 62], [14, 67], [33, 63]]:
		var p: Vector2 = R * float(q[0]) + F * float(q[1])
		_spots.append([p.x, p.y, atan2(-p.x, -p.y) + _rng.randf_range(-0.7, 0.7), _rng.randf_range(0.95, 1.2)])
	S.village(_spots)
	S.houses.visible = false
	for s in _spots:
		for k in 3:
			var a: float = s[2] + [-0.5, 0.6, 2.4][k]; var r: float = [4.3, 4.6, 5.0][k] * s[3]
			var x: float = s[0] + sin(a) * r; var z: float = s[1] + cos(a) * r
			var L: Dictionary = S.lamp(Vector3(x, World.height(x, z) + 1.9, z), 0.62, true, 9.0 if k == 0 else 0.0); L.home = true; L.house = s
	var O: Vector2 = F * 11.6
	for s in [-1.0, 1.0]:
		var q: Vector2 = O + R * s * 3.4
		var L: Dictionary = S.lamp(Vector3(q.x, World.height(q.x, q.y) + 2.0, q.y), 0.5, true, 9.0); L.home = true; L.mine = true
	_lantern = S.lamp(Vector3.ZERO, 0.42, false, 11.0); _lantern.n.visible = false

func _homes(v: bool) -> void:
	S.houses.visible = v
	for L in S.lamps: if L.get("home") and not L.get("mine"): L.n.visible = v

func _all(on_: bool) -> void:
	for L in S.lamps: if L.get("home"): S.lit(L, on_, true)

# ================================================================================================= 1. wind
const WIND_AT := Vector2(25.0, 21.0)
func _in_wind() -> void:
	S.mood("dawn"); _homes(false); _all(false)
	_once.len = 99.0

func _s_wind(tt_: float, dt: float) -> void:
	var L := g3(WIND_AT.x, WIND_AT.y); var yaw := 0.95
	if at(0.3, "w1"): _say("Every morning, you wound the lamb.")
	if tt_ > 1.6 and hold < 1.0:
		if _ask(dt, "Hold to wind"): _once.woke = tt_; _once.len = tt_ + 4.4; sfx("clockWind")
	else: _ask_out(dt)
	var woke: float = tt_ - _once.woke if _once.has("woke") else -1.0
	# the key goes round in clicks
	var n := 14.0; var q := hold * n; var ks := (floorf(q) + ez(minf(1.0, fposmod(q, 1.0) * 1.7))) / n
	if int(q) > int(_once.get("clicks", 0)): _once.clicks = int(q); sfx("clockTick", {"k": 0.35 + 0.4 * hold, "tock": int(q) % 2 == 1})
	_key(_mochi, ks * TAU * 1.75 + (0.0 if woke < 0 else -woke * 0.9))
	# he sleeps on his feet, head down; then the eyes catch, the head comes up, he shakes himself
	_mochi.n.visible = true; _mochi.at(L, yaw)
	var up := 0.0 if woke < 0 else 1.0 - exp(-woke * 5.0) * cos(woke * 9.0)
	var sh := 0.0 if woke < 1.0 else sin((woke - 1.0) * 34.0) * exp(-(woke - 1.0) * 4.0)
	var hop := absf(sin(clampf((woke - 1.9) / 0.42, 0, 2) * PI)) if woke > 1.9 else 0.0
	S.trot(_mochi, 0.0, 0.0)
	_mochi.b("body", Vector3(-0.1 * hop, 0, sh * 0.14), Vector3(0, hop * 0.09 + 0.004 * sin(tt_ * 2.0), 0))
	_mochi.b("head", Vector3(lerpf(0.5, -0.12, up), (0.42 * sm(2.7, 3.2, woke) if woke > 0 else 0.0) + sh * 0.35, sh * 0.5 + 0.16 * sm(2.9, 3.3, woke)))
	_mochi.b("earL", Vector3(0, 0, lerpf(-0.45, 0.25, up) + sh * 0.9 + hop * 0.4)); _mochi.b("earR", Vector3(0, 0, -lerpf(-0.45, 0.25, up) + sh * 0.9 - hop * 0.4))
	_mochi.b("tail", Vector3(0, sin(tt_ * 22.0) * 0.55 * sm(2.2, 2.6, woke), 0)); _mochi.b("bell", Vector3(sh * 0.9 + hop * 0.6, 0, sh * 0.6))
	var ey := 0.0 if woke < 0 else (1.0 if fposmod(woke * 7.0, 1.0) > 0.45 or woke > 0.55 else 0.15)
	S.eyes(_mochi, S.GOLD, ey * 1.15, 1.0 if woke > 0 else 0.08)
	if woke > 1.0 and at(0, "bell1"): sfx("storyBell")
	if woke > 1.9 and at(0, "bell2"): sfx("storyBell", {"rate": 1.12}); sfx("storyBleat")
	# you, on one knee beside him, your hand on the key
	var side := Vector3(cos(yaw), 0, -sin(yaw)); var fw := Vector3(sin(yaw), 0, cos(yaw))
	var me := L - side * 0.98 - fw * 0.34; me.y = gy(me.x, me.z); var my := atan2(side.x + fw.x * 0.12, side.z + fw.z * 0.12)
	var kp: Vector3 = _mochi.world("key", Vector3(0, 0.15, -0.03)); var ka := ks * TAU * 1.75
	var hp := cap_in(me, my, kp + Vector3(cos(ka) * 0.05, 0.02 + 0.02 * sin(ka * 2.0), sin(ka) * 0.05))
	var pet := sm(2.6, 3.2, woke); var hd := cap_in(me, my, _mochi.world("head", Vector3(0, 0.17, -0.02)))
	P = _pose({"L": 0.0, "h": [hp.x, hp.y, hp.z], "b": [0.1, 0.5, 0.8], "e": [0, -1, 0.3], "free": [0.27, 0.62, 0.3], "hipY": -0.46, "lt": 1.5, "lk": 1.55, "rt": -0.05, "rk": 1.6, "rf": 0.5, "spPitch": 0.24, "headPitch": 0.3})
	P.h = hp.lerp(hd, pet)
	cap(me, my, P)
	# from the key's own size out to the two of you and your hut
	var k := ez((tt_ - 0.2) / maxf(5.0, _once.get("woke", 6.0) + 1.2))
	var c: Vector3 = _mochi.world("key", Vector3(0, 0.08, 0)).lerp(L + Vector3(0, 0.98, 0) - side * 0.22, k)
	var d := lerpf(1.15, 4.1, k); var az := lerpf(0.55, 0.2, k) + yaw
	shoot(c + Vector3(sin(az) * d, lerpf(0.2, 0.12, k), cos(az) * d), c, lerpf(26, 34, k), lerpf(1.9, 7.0, k), lerpf(0.08, 0.05, k))
	if woke > 0.6 and at(0, "w2"): _say("Your little sister named him Mochi.")

func _key(M: KsStorySet.Puppet, ang: float) -> void:
	M.sk.set_bone_pose_rotation(M.bi.key, Quaternion(Vector3(0, cos(0.22), -sin(0.22)), ang))

# ================================================================================================= 2. run
func _in_run() -> void:
	S.mood("dawn", "day", 0.35); _homes(false)

func _s_run(tt_: float, dt: float) -> void:
	var a := Vector2(17.0, 29.0); var b := Vector2(42.0, 25.0); var dir := (b - a).normalized(); var sp := 3.3
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; _mochi.n.visible = true
	var s := tt_ * sp + 1.0
	var p := a + dir * s; var yaw := atan2(dir.x, dir.y)
	var ph := s * 1.35
	var look := -0.8 * sm(1.2, 1.7, tt_) * (1.0 - sm(3.0, 3.5, tt_))
	S.stride(sz, ph, 1.55); sz.at(g3(p.x, p.y, absf(sin(ph * PI)) * 0.05), yaw, Vector3(0.1, 0, 0))
	sz.b("spine", Vector3(0.12, 0, 0.04 * sin(ph * PI))); sz.b("head", Vector3(-0.14, look, 0.08 * sin(ph * PI)))
	sz.b("uarmL", Vector3(-0.5 + 0.5 * sin(ph * PI), 0, 1.35 + 0.15 * sin(ph * 2.0))); sz.b("uarmR", Vector3(-0.4 - 0.5 * sin(ph * PI), 0, -1.3)); sz.b("farmL", Vector3(-0.2, 0, 0.25)); sz.b("farmR", Vector3(-0.2, 0, -0.25))
	S.face(sz, "happy")
	var m := a + dir * (s - 1.5 + 1.1 * ez(tt_ / 5.0)) + Vector2(-dir.y, dir.x) * -1.15; var mp := s * 1.5   # he catches her up
	S.trot(_mochi, mp, 1.0); _mochi.at(g3(m.x, m.y, absf(sin(mp * PI)) * 0.13), yaw + 0.12 * sin(tt_ * 2.0)); _mochi.b("head", Vector3(-0.15 + 0.1 * cos(mp * PI), 0, 0))
	_key(_mochi, -tt_ * 5.0); S.eyes(_mochi, S.GOLD, 1.15)
	if int(mp) != int(_once.get("st", 0)): _once.st = int(mp); sfx("storyBell", {"rate": 0.95 + 0.12 * (int(mp) % 3), "gainK": 0.5})
	if at(0.5, "g"): sfx("storyGiggle")
	var mid := a + dir * (s - 0.8); var n := Vector2(-dir.y, dir.x)
	var c := mid + dir * lerpf(6.4, 4.7, ez(tt_ / 6.0)) + n * lerpf(1.5, -2.2, tt_ / 6.0)   # ahead of them, looking back
	shoot(g3(c.x, c.y, lerpf(0.7, 1.0, tt_ / 6.0)), g3(mid.x, mid.y, 1.0) - Vector3(n.x, 0, n.y) * 0.5, 36.0, 9.0, 0.05)
	if at(0.4, "w"): _say("He was only ever meant to carry the milk.", "He followed her everywhere instead.")

# ================================================================================================= 3. the valley, a day to an evening; 5. its fall
func _vcam(k: float) -> void:
	var R := Vector2(F.y, -F.x)
	var p := F * lerpf(-19.0, -12.0, k) + R * lerpf(-15.0, -11.0, k); var l := F * 34.0 + R * lerpf(1.0, 5.0, k)
	shoot(g3(p.x, p.y, lerpf(7.5, 12.5, k)), g3(l.x, l.y, lerpf(5.6, 4.4, k)), 46.0)

func _castle_in() -> void:
	if S.castle: S.castle.visible = true
	if S.castle == null and ResourceLoader.load_threaded_get_status(BG_CASTLE) == ResourceLoader.THREAD_LOAD_LOADED:
		var R := Vector2(F.y, -F.x); var p := F * 185.0 + R * 66.0
		S.lords_castle(ResourceLoader.load_threaded_get(BG_CASTLE), g3(p.x, p.y, -1.0), atan2(-F.x, -F.y), 1.9)

## the flock and the pond turtles about their work (day), then standing (night)
func _herd(tt_: float, walk: float, col: Color, turned := 0.0) -> void:
	if _flock.is_empty():
		for k in 10: _flock.append(S.lamb())
	for i in _flock.size():
		var L: KsStorySet.Puppet = _flock[i]; var s: Array = _spots[(i * 5 + 2) % _spots.size()] if i > 5 else _spots[i % 4]
		var a: float = i * 2.4; var r := 6.0 + (i % 3) * 1.6
		var x: float = s[0] + sin(a) * r; var z: float = s[1] + cos(a) * r; var dr := a + PI / 2.0
		x += sin(dr) * tt_ * walk; z += cos(dr) * tt_ * walk
		if turned > 0.0 and i < 5: var nq := F * (19.0 + 2.6 * (i % 2)) + Vector2(F.y, -F.x) * (-9.0 + 4.6 * i); x = nq.x; z = nq.y; dr = lerp_angle(a, atan2(-F.x * 1.0, -F.y) + 0.12 * i - 0.1, ez(clampf(turned * 1.8 - 0.2 * i, 0, 1)))
		L.n.visible = true; S.trot(L, tt_ * 2.0 + i, clampf(walk, 0, 1)); L.at(g3(x, z), dr); L.scl = 1.42 * (1.35 + 0.25 * (i % 3))
		var rk := clampf(turned * 1.6 - Vector2(x, z).length() * 0.012 + 0.1, 0.0, 1.0)
		S.eyes(L, col if rk < 0.5 else S.RED, 1.2 if absf(rk - 0.5) > 0.12 else 0.0)
		if turned > 0.0: L.b("head", Vector3(lerpf(0.4, -0.2, rk), 0, 0))
		for e in L.eyes: e[1].scale = Vector3.ONE * (0.26 if rk > 0.5 else 0.14)

func _folk(tt_: float) -> void:
	var R := Vector2(F.y, -F.x); var i := 0
	for q in [["mother", 5.0, 15.0, 1.0], ["boy", 6.6, 15.8, 1.25], ["granny", -4.0, 19.0, 0.6], ["farmer", 12.0, 22.0, -0.9]]:
		var P2: KsStorySet.Puppet = S.person(q[0]); P2.n.visible = true
		var p: Vector2 = R * (float(q[1]) + tt_ * float(q[3])) + F * float(q[2])
		S.stride(P2, tt_ * 1.7 * absf(q[3]) + i, 0.8); P2.at(g3(p.x, p.y), atan2(R.x, R.y) + (PI if q[3] < 0 else 0.0)); i += 1

func _in_valley() -> void:
	_castle_in(); _homes(true); _all(false); S.mood("day")
	_once.order = range(LAMPS); var hs: Array = S.lamps.filter(func(L): return L.get("home"))
	hs.sort_custom(func(x, y): return x.n.position.length() < y.n.position.length()); _once.hs = hs

func _s_valley(tt_: float, _dt: float) -> void:
	var k := tt_ / 12.5
	if tt_ < 6.2: S.mood("day", "sunset", sm(1.5, 6.2, tt_))
	else: S.mood("sunset", "night", sm(6.2, 10.4, tt_))
	_vcam(ez(k)); _herd(tt_, 0.55 * (1.0 - sm(6.0, 9.0, tt_)), S.GOLD); _folk(tt_)
	if at(0.5, "w1"): _say("For a thousand years, the clockwork beasts carried our water", "and walked our children home.", 3.7)
	if at(6.6, "w2"): _say("Every evening, each house lit its lanterns.", "Forty-one of them.")
	var hs: Array = _once.hs
	var n := clampi(int(sm(5.6, 9.6, tt_) * 1.02 * LAMPS), 0, LAMPS)
	for i in n:
		if hs[i].want < 0.5: S.lit(hs[i], true); if i % 2 == 0: sfx("storyLamp", {"rate": 0.9 + 0.5 * i / LAMPS, "gainK": 0.6})

func _in_fall() -> void:
	_castle_in(); _homes(true); _all(true); S.mood("night"); _count = LAMPS; _burning = []
	var hs: Array = S.lamps.filter(func(L): return L.get("home"))
	hs.sort_custom(func(x, y): return x.n.position.length() > y.n.position.length()); _once.hs = hs
	_num = Kit.label(str(LAMPS), 64, Kit.PAPER, Kit.serif); _num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7)); _num.add_theme_constant_override("shadow_outline_size", 14)
	var box := Kit.vbox(-8); box.alignment = BoxContainer.ALIGNMENT_END; box.size_flags_vertical = Control.SIZE_EXPAND_FILL; box.add_child(_num)
	_num_s = Kit.label("lanterns", 21, Color("#d9c9a4"), Kit.serif); _num_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(_num_s); _num_s.visible = false; _num.text = "%d lanterns" % LAMPS
	var pad := Control.new(); pad.custom_minimum_size = Vector2(0, _ui.size.y * 0.015); box.add_child(pad); _words.add_child(box)

func _s_fall(tt_: float, _dt: float) -> void:
	S.mood("night", "fire", sm(0.6, 3.4, tt_)); _vcam(1.0 - 0.25 * ez(tt_ / 9.0)); _herd(tt_, 0.0 if tt_ < 2.6 else 0.0, S.GOLD, sm(0.3, 2.2, tt_))
	if at(0.5, "roll"): sfx("horn"); sfx("drum")
	if at(1.5, "boom"): sfx("boomBig"); Nb.do("Cam", "shake", [0.4])
	var hs: Array = _once.hs; var out := clampi(int(sm(1.4, 7.4, tt_) * 1.01 * (LAMPS - LEFT)), 0, LAMPS - LEFT)
	for i in out:
		if hs[i].want > 0.5:
			S.lit(hs[i], false); _count = LAMPS - i - 1; _num.text = "%d lanterns" % _count; sfx("storySnuff", {"rate": 0.8 + 0.3 * _rng.randf(), "gainK": 0.8})
			var hp: Array = hs[i].get("house", [])
			if hp.size() and not _burning.has(hp): _burning.append(hp)
	for h in _burning:
		if _rng.randf() < 0.5: KsU.fx(&"fire", [h[0] + _rng.randf_range(-2, 2), gy(h[0], h[1]) + 3.0, h[1] + _rng.randf_range(-2, 2), 2, 2.6, 1.1])
		if _rng.randf() < 0.12: KsU.fx(&"smoke", [h[0], gy(h[0], h[1]) + 5.0, h[1], 1, 4.0, [0.05, 0.045, 0.05], 0.55, 3.0, 2.6])
	if S.castle and tt_ > 1.5:
		var c: Vector3 = S.castle.position
		for i in 2: KsU.fx(&"fire", [c.x + _rng.randf_range(-14, 14), c.y + _rng.randf_range(4, 34), c.z - F.y * 12.0, 2, 8.0, 1.3])
	if tt_ > 7.6 and at(0, "nine"): sfx("storyToll", {"f": 98}); _num.add_theme_color_override("font_color", Kit.GOLD2)

# ================================================================================================= 4. the key turns backwards
func _nap_at() -> Vector2: return F * 13.6 + Vector2(F.y, -F.x) * 1.2
func _in_turn() -> void:
	S.mood("night"); _homes(false); _all(true)
	if _bell == null:
		_bell = _loose_bell(); S.add_child(_bell)
	_bell.visible = false

func _s_turn(tt_: float, dt: float) -> void:
	var c2 := _nap_at(); var R := Vector2(F.y, -F.x); var L := g3(c2.x, c2.y); var yaw := atan2(R.x, R.y) + 0.35   # he lies across the picture, his head to the right
	var fw := Vector3(sin(yaw), 0, cos(yaw)); var sd := Vector3(cos(yaw), 0, -sin(yaw))
	var stop := 4.2; var back := 5.9; var rise := 8.1
	if at(0.4, "w1"): _say("Then, one night, the Iron Shogun stole the Heart that drove them.", "", 3.6)
	# the key: slower, slower, still; then the wrong way
	var ang := -(tt_ * 1.5 - (maxf(0.0, tt_ - 1.6) ** 2) * 0.29) if tt_ < stop else -(stop * 1.5 - ((stop - 1.6) ** 2) * 0.29)
	var q := maxf(0.0, tt_ - back); var j := minf(1.0, q * 1.2)
	ang += (floorf(q * 3.0) + ez(fposmod(q * 3.0, 1.0) * 1.5)) * 0.55 * j + maxf(0.0, q - 1.4) * 5.0
	_key(_mochi, ang)
	if tt_ < stop and int(tt_ * (1.9 - tt_ * 0.3)) != int(_once.get("tk", -1)): _once.tk = int(tt_ * (1.9 - tt_ * 0.3)); sfx("clockTick", {"k": 0.3, "tock": _once.tk % 2 == 1})
	if tt_ > back and int(q * 3.0) != int(_once.get("gr", -1)) and tt_ < rise: _once.gr = int(q * 3.0); sfx("storyGrind")
	if at(back + 0.3, "w2"): _say("And every key in the valley turned backwards.")
	if tt_ > back + 0.5 and tt_ < rise + 0.4:
		_ring.label = "Hold to wind"; _ring.k = 0.05 * absf(sin(tt_ * 31.0)) if _held() else 0.0; _ring.dead = true; _ring.down = _held(); _ring.modulate.a = move_toward(_ring.modulate.a, 1.0, dt * 3.0); _ring.queue_redraw()
	else: _ask_out(dt)
	# Mochi: asleep; dark; then up, stiff, his eyes red
	_mochi.n.visible = true
	var u := sm(rise, rise + 0.35, tt_); var tr := sin(tt_ * 47.0) * 0.05 * sm(back, back + 0.6, tt_) * (1.0 - u)
	S.trot(_mochi, 0.0, 0.0); S.lie(_mochi)
	if u > 0.0:
		_mochi.b("body", Vector3(-0.05 * u, 0, 0), Vector3(0, lerpf(-0.2, 0.0, u), 0))
		for l in ["legFL", "legFR", "legBL", "legBR"]: _mochi.b(l, Vector3(-1.45 * (1.0 - u), 0, 0), Vector3(0, 0.03, -0.02) * (1.0 - u))
	var turn := sm(rise + 1.7, rise + 2.4, tt_)
	_mochi.at(L, yaw + tr, Vector3(0, 0, tr)); _mochi.b("head", Vector3(lerpf(0.42, -0.12, u), -0.75 * turn + tr * 3.0, tr * 2.0))
	_mochi.b("earL", Vector3(0, 0, lerpf(-0.4, 0.5, u))); _mochi.b("earR", Vector3(0, 0, -lerpf(-0.4, 0.5, u)))
	if tt_ < stop: S.eyes(_mochi, S.GOLD, 0.7 * (1.0 - sm(stop - 0.9, stop, tt_)), 0.3)
	else: S.eyes(_mochi, S.RED, 1.7 * sm(rise - 0.9, rise - 0.6, tt_), lerpf(0.3, 1.0, u))
	# the bell breaks from its ribbon
	var bt := tt_ - rise - 0.25
	if bt > 0.0:
		_mochi.b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001); _bell.visible = true
		if not _once.has("bp"): _once.bp = L + fw * 0.4 + Vector3(0, 0.55, 0); sfx("storyBell", {"rate": 0.8})
		var g0: float = gy(L.x, L.z) + 0.06; var h0: float = _once.bp.y - g0; var tf := sqrt(2.0 * h0 / 9.0); var y := 0.0; var bk := bt
		if bk < tf: y = h0 - 4.5 * bk * bk
		else:
			bk -= tf
			for v in [1.5, 0.8, 0.4]:
				var T: float = 2.0 * v / 9.0
				if bk < T: y = v * bk - 4.5 * bk * bk; break
				bk -= T
			if at(0, "b1"): sfx("storyBell", {"rate": 1.05})
			if bt > tf + 0.33 and at(0, "b2"): sfx("storyBell", {"rate": 1.15, "gainK": 0.5})
		var roll := minf(bt * 0.55, 0.62)
		_bell.position = Vector3(_once.bp.x, g0 + y, _once.bp.z) + (sd * 0.8 + fw * 0.25) * roll; _bell.rotation = Vector3(1.3 + bt * 0.3 * (1.0 - minf(1, bt)), roll * 6.0, 0.4)
	# Suzu against his side, asleep under the lanterns
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; sz.clear()
	var wake := sm(rise + 0.3, rise + 0.8, tt_)
	var sp := L - sd * 0.4 - fw * 0.5; sp.y = gy(sp.x, sp.z)   # her back against his flank
	var sy := yaw - PI * 0.72 + 1.5 * wake
	sz.at(sp - Vector3(0, 0.31 * 1.5, 0) + Vector3(0, 0.16, 0) - fw * 0.35 * wake, sy, Vector3.ZERO)
	for s in ["L", "R"]: var g := 1.0 if s == "L" else -1.0; sz.b("leg" + s, Vector3(-1.42, 0.14 * g, 0)); sz.b("shin" + s, Vector3(0.25 + 0.2 * (g + 1.0), 0, 0))
	sz.b("spine", Vector3(lerpf(-0.34, 0.12, wake), lerpf(0.12, 0.45, wake), lerpf(0.1, 0.0, wake)), Vector3.ZERO); sz.b("head", Vector3(lerpf(-0.12, -0.1, wake), lerpf(0.5, 0.75, wake), lerpf(0.3, 0.05, wake)))
	sz.b("uarmL", Vector3(lerpf(-0.42, -0.3, wake), 0, -0.1)); sz.b("uarmR", Vector3(lerpf(-0.42, -1.2, wake), 0, 0.1)); sz.b("farmL", Vector3(-0.7, 0, -0.35)); sz.b("farmR", Vector3(lerpf(-0.7, -0.15, wake), 0, 0.35 * (1.0 - wake)))
	sz.b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001)
	S.face(sz, "asleep" if wake < 0.3 else "afraid")
	if at(rise + 1.0, "w3"): _say("“Mochi?”")
	# from the two of them in to the key, hold on it, and out again when he stands
	var kz := ez((tt_ - 2.4) / 2.6) * (1.0 - sm(rise - 0.15, rise + 0.5, tt_)); var kb: Vector3 = _mochi.world("key", Vector3(0, 0.12, 0))
	var c: Vector3 = (L - sd * 0.2 + Vector3(0, 0.78, 0)).lerp(kb, kz); var az := yaw - lerpf(1.5, 1.05, kz) + 0.5 * sm(rise, rise + 4.0, tt_)
	var d := lerpf(4.6, 1.75, kz) - 0.9 * sm(rise + 0.6, rise + 4.6, tt_)
	shoot(c + Vector3(sin(az) * d, lerpf(0.55, 0.35, kz), cos(az) * d), c, 34.0, lerpf(6.0, 2.4, kz), 0.06)

func _loose_bell() -> Node3D:
	var n := Node3D.new(); var g := StandardMaterial3D.new(); g.albedo_color = Color("#e8ad42"); g.metallic = 0.85; g.roughness = 0.28
	var s := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.052; sm.height = 0.1; s.mesh = sm; s.material_override = g; n.add_child(s)
	var r := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.047; tm.outer_radius = 0.058; r.mesh = tm; r.material_override = g; n.add_child(r)
	var l := MeshInstance3D.new(); var t2 := TorusMesh.new(); t2.inner_radius = 0.007; t2.outer_radius = 0.015; l.mesh = t2; l.material_override = g; l.position.y = 0.058; l.rotation.x = PI / 2; n.add_child(l)
	return n

# ================================================================================================= 6. nine lanterns
const CROWD := [["mother", "mother"], ["boy", "boy"], ["granny", "granny"], ["farmer", "farmer"], ["mother", "m2"], ["farmer", "f2"], ["granny", "g2"], ["boy", "b2"]]
func _in_climb() -> void:
	S.mood("fire"); _homes(false); _all(false)
	var i := 0
	for q in CROWD:
		var P2: KsStorySet.Puppet = S.person(q[0], q[1])
		if not _once.has("l" + q[1]) and not P2.has_meta("lamp"): P2.set_meta("lamp", S.lamp(Vector3.ZERO, 0.34, false, 5.0 if i % 2 == 0 else 0.0))
		i += 1
	S.lit(_lantern, true, true)

func _carry(P2: KsStorySet.Puppet, lift := 0.0) -> void:
	P2.b("uarmR", Vector3(lerpf(-0.55, -1.5, lift), 0, 0.08)); P2.b("farmR", Vector3(lerpf(-1.15, -0.7, lift), 0, 0))
	var L: Dictionary = P2.get_meta("lamp"); L.n.visible = P2.n.visible; S.lit(L, true, true)
	L.n.global_position = P2.world("handR", Vector3(0, -0.2, 0.03)); L.n.global_position.y = P2.world("handR").y - 0.38

func _s_climb(tt_: float, _dt: float) -> void:
	var R := Vector2(F.y, -F.x); var sp := 1.05; staff = true
	if at(0.6, "w"): _say("Nine reached your door.")
	var c2 := F * (31.0 - tt_ * sp) + R * -0.6; var yaw := atan2(-F.x, -F.y); var ph := tt_ * 1.5
	cap(g3(c2.x, c2.y), yaw, _walk_pose(ph, 1.12)); _lantern.n.visible = true; _in_hand(_lantern)
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; sz.clear(); var s2 := c2 + R * 1.25 + F * 0.25
	S.stride(sz, ph * 1.6, 0.8); sz.at(g3(s2.x, s2.y), yaw); sz.b("head", Vector3(0.18, 0.95 * sm(2.0, 2.6, tt_) * (1.0 - sm(4.4, 5.0, tt_)), 0)); S.face(sz, "sad")
	sz.b("uarmL", Vector3(-1.1, 0, -0.35)); sz.b("farmL", Vector3(-1.0, 0, 0)); sz.b("uarmR", Vector3(-1.0, 0, 0.35)); sz.b("farmR", Vector3(-1.1, 0, 0)); sz.b("bell")
	var i := 0
	for q in CROWD:
		var P2: KsStorySet.Puppet = S.person(q[0], q[1]); P2.n.visible = true
		var o: Vector2 = F * (3.2 + i * 1.75) + R * ([-1.6, 1.3, -0.4, 2.4, -2.6, 0.9, -1.2, 2.0][i]); var p: Vector2 = c2 + o
		S.stride(P2, tt_ * 1.55 + i * 0.7, 0.75); P2.at(g3(p.x, p.y), yaw + 0.05 * sin(i)); P2.b("head", Vector3(0.22, 0, 0)); S.face(P2, "sad"); _carry(P2); i += 1
	if int(ph) != int(_once.get("st", -1)): _once.st = int(ph); sfx("storyStep", {"gainK": 0.5})
	if at(0, "bl"):   # what is burning: a few places, near and far
		_once.fires = []
		for k in 9: _once.fires.append([F * _rng.randf_range(62, 98) + R * (k - 4.0 + _rng.randf_range(-0.4, 0.4)) * 13.0, _rng.randf_range(2.0, 6.5)])
	var fb: Array = _once.fires[_rng.randi() % 9]
	for k in 2: KsU.fx(&"fire", [fb[0].x + _rng.randf_range(-3, 3), gy(fb[0].x, fb[0].y) + fb[1] * 0.3, fb[0].y, 1, fb[1], 1.4])
	if _rng.randf() < 0.3: KsU.fx(&"smoke", [fb[0].x, gy(fb[0].x, fb[0].y) + fb[1], fb[0].y, 1, fb[1] * 1.6, [0.05, 0.045, 0.05], 0.5, 4.0, 3.0])
	var k := ez(tt_ / 7.0); var e := F * lerpf(20.0, 15.5, k) + R * lerpf(-4.6, -2.8, k); var l := F * lerpf(33.0, 30.0, k) + R * 0.6
	shoot(g3(e.x, e.y, lerpf(0.95, 1.2, k)), g3(l.x, l.y, 1.75), 36.0)
	if _len() - tt_ < 0.8: _fade_to = 1.0; _fade_v = 1.4

# ================================================================================================= 7. his bell
func _in_bell() -> void:
	S.mood("night", "ashdawn", 0.4); _homes(false)
	for L in S.lamps: if L.get("mine"): S.lit(L, true, true)

func _s_bell(tt_: float, _dt: float) -> void:
	var R := Vector2(F.y, -F.x); var c2 := F * 12.4 + R * 1.5; var yaw := atan2(F.x, F.y) - 0.35
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; sz.clear()
	if at(0.6, "w1"): _say("Suzu still has his bell.", "", 2.5)
	if at(4.2, "w2"): _say("She asks when he is coming home.")
	sz.at(g3(c2.x, c2.y, -0.31 * 1.5 + 0.10), yaw)
	for s in ["L", "R"]: var g := 1.0 if s == "L" else -1.0; sz.b("leg" + s, Vector3(-2.05, 0.1 * g, 0)); sz.b("shin" + s, Vector3(1.75, 0, 0))
	var up := sm(4.3, 5.2, tt_); var ring := sin(maxf(0.0, tt_ - 2.0) * 13.0) * exp(-maxf(0.0, tt_ - 2.0) * 1.6) * (1.0 if tt_ > 2.0 else 0.0)
	sz.b("spine", Vector3(0.3, 0, 0.008 * sin(tt_ * 1.7))); sz.b("head", Vector3(lerpf(0.42, -0.2, up), lerpf(0.06, 0.32, up), 0.05))
	sz.b("uarmL", Vector3(-1.0, 0, -0.42)); sz.b("farmL", Vector3(-0.8, 0, ring * 0.12)); sz.b("uarmR", Vector3(-0.95, 0, 0.45)); sz.b("farmR", Vector3(-0.85, 0, 0)); sz.b("bell", Vector3(1.9, 0, ring * 0.6))
	S.face(sz, "sad", 1.0 if fposmod(tt_, 3.1) > 2.98 else 0.0)
	if at(2.0, "ring"): sfx("storyBell", {"rate": 0.94})
	if not _once.has("gl"):   # the lanterns stand on the ground behind her, the two boys asleep between them
		_once.gl = true
		if S.lamps.filter(func(L): return L.get("ground")).is_empty():
			for q in [[-2.7, 10.1], [-1.7, 9.7], [1.5, 9.9], [2.5, 10.4], [-3.9, 10.6], [3.7, 9.8], [0.1, 9.3]]:
				var lp: Vector2 = F * q[1] + R * q[0]; var L: Dictionary = S.lamp(g3(lp.x, lp.y, 0.28), 0.36, false, 4.0 if absf(q[0]) < 2.6 else 0.0); L.ground = true; L.power = 0.8
		for L in S.lamps: if L.get("ground"): L.n.visible = true; S.lit(L, true, true)
	var i := 0
	for q in [["boy", "boy", -2.15], ["boy", "b2", 2.0]]:
		var P2: KsStorySet.Puppet = S.person(q[0], q[1]); P2.n.visible = true; P2.clear()
		var p: Vector2 = F * 10.4 + R * float(q[2]); P2.at(g3(p.x, p.y, -0.31 * 1.5 + 0.12), yaw + (0.4 if i == 0 else -0.3))
		for l in ["L", "R"]: P2.b("leg" + l, Vector3(-2.05, 0, 0)); P2.b("shin" + l, Vector3(1.75, 0, 0)); P2.b("uarm" + l, Vector3(-1.0, 0, 0.3 if l == "R" else -0.3)); P2.b("farm" + l, Vector3(-0.6, 0, 0))
		P2.b("spine", Vector3(0.42, 0, 0)); P2.b("head", Vector3(0.45, 0, 0.12)); S.face(P2, "asleep"); i += 1
	var hd: Vector3 = sz.world("head", Vector3(0, 0.06, 0)); var k := ez(tt_ / 8.0); var az := yaw + lerpf(0.55, 0.2, k); var d := lerpf(2.7, 1.75, k)
	var c: Vector3 = hd + Vector3(0, lerpf(-0.24, -0.1, k), 0)
	shoot(c + Vector3(sin(az) * d, lerpf(0.02, 0.0, k), cos(az) * d), c, 32.0, d * 1.45, 0.08)

# ================================================================================================= 8. he comes home
func _in_home() -> void:
	S.mood("ashdawn"); _homes(false); _all(false)
	for q in CROWD: if S.person(q[0], q[1]).has_meta("lamp"): S.person(q[0], q[1]).get_meta("lamp").n.visible = false
	_lantern.n.visible = false
	if _rams.is_empty():
		var ps: PackedScene = KsData.model("enemies", "kohitsuji")
		if ps:
			for k in 22:
				var n: Node3D = ps.instantiate(); S.add_child(n); _rams.append(n)
				for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): mi.material_override = World.KS_MAT
				n.set_meta("h", [S._halo(n, 0.55), S._halo(n, 0.55)])

func _s_home(tt_: float, _dt: float) -> void:
	var R := Vector2(F.y, -F.x); var yaw := atan2(-F.x, -F.y)
	if at(3.6, "w"): _say("This morning, he did.")
	if at(0.3, "hr"): sfx("storyTread")
	World.env.environment.fog_depth_end = lerpf(34.0, 84.0, sm(0.6, 6.0, tt_))   # eyes first; the mist gives up the rest
	var i := 0
	for n: Node3D in _rams:
		var row := i / 8; var u := (i % 8) - 3.5
		var d := 46.0 + row * 7.0 - tt_ * 1.5 + 2.0 * sin(i * 7.7); var p := F * d + R * (u * 3.9 + 1.4 * sin(i * 3.1))
		n.visible = true; n.transform = Transform3D(Basis(Vector3.UP, yaw + 0.1 * sin(i * 5.0)) * Basis.from_scale(Vector3.ONE * 1.5), g3(p.x, p.y))
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != S._quad: mi.set_instance_shader_parameter("ks_inst", Vector4(tt_ * 1.0, 0, 0, 0))
		var q := 0
		for h: MeshInstance3D in n.get_meta("h"):
			h.position = Vector3(0.13 * (1 - 2 * q), 0.56, 0.72); q += 1; h.set_instance_shader_parameter("glow", Color(1.0, 0.06, 0.02, 1.6 * sm(0.4 + 0.09 * i, 0.9 + 0.09 * i, tt_)))
		i += 1
	var go := minf(tt_, 6.4); var m := F * (33.0 - go * 1.75) + R * 0.3; var ph := go * 2.0; var stopd := sm(6.2, 6.6, tt_)
	_mochi.n.visible = true; S.trot(_mochi, ph, 0.75 * (1.0 - stopd)); _mochi.at(g3(m.x, m.y), yaw)
	_mochi.b("head", Vector3(lerpf(0.22, -0.05, stopd), 0, 0.42 * sm(7.0, 7.5, tt_))); _mochi.b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001); _key(_mochi, tt_ * 6.0)
	S.eyes(_mochi, S.RED, 1.7)
	if int(ph) != int(_once.get("st", -1)) and tt_ < 6.3: _once.st = int(ph); sfx("storyHoof", {"gainK": 0.3 + 0.06 * tt_})
	if at(7.1, "ask"): sfx("storyBleat", {"rate": 0.72})
	var k := ez(tt_ / 9.0); var e := F * lerpf(15.0, 17.2, k) + R * lerpf(-0.9, -0.2, k); var l := m.lerp(F * 36.0, 0.25 * (1.0 - k))
	shoot(g3(e.x, e.y, lerpf(1.25, 0.85, k)), g3(l.x, l.y, lerpf(1.5, 0.95, k)), lerpf(34, 25, k))

# ================================================================================================= 9. stand
func _in_stand() -> void:
	S.mood("ashdawn"); _homes(false); _all(false); staff = true
	_lantern.n.visible = true; _lantern.power = 1.2; S.lit(_lantern, false, true)
	S.MOODS_RT["realm"] = _realm_mood()
	_once.len = 99.0

func _realm_mood() -> Dictionary:
	var r: Dictionary = World.region
	return {"top": r.sky.zenith, "hor": r.fog.color, "sun": r.sky.sun, "dir": r.sky.sunDir, "night": 0.0, "ember": 0.0, "sunc": r.light.sun, "suni": r.light.sunI, "hs": r.light.hemiSky, "hg": r.light.hemiGround, "hi": r.light.hemiI, "env": 1.0, "sat": 1.0, "fog": r.fog.color, "near": r.fog.near, "far": r.fog.far, "ridge": "#ffffff"}

func _s_stand(tt_: float, dt: float) -> void:
	var R := Vector2(F.y, -F.x); var yaw := atan2(F.x, F.y); var C := Nb.node("Captain")
	var me := Vector3(C.x, C.y, C.z) if C and C.rig else g3(F.x * 15.0, F.y * 15.0)
	if tt_ > 0.7 and hold < 1.0:
		if _ask(dt, "Hold to raise your lantern", true, 1.0 / 1.5): _once.lit = tt_; _once.len = tt_ + 9.6; sfx("storyLamp", {"gainK": 1.5}); sfx("storySlam")
	else: _ask_out(dt)
	var li: float = tt_ - _once.lit if _once.has("lit") else -1.0
	var up := ez(hold)
	P = _pose({"h": [-0.4, 1.02, 0.2], "b": [0.02, 1.0, 0.05], "e": [0, 0, 1], "free": [lerpf(0.34, 0.36, up), lerpf(0.8, 1.72, up), lerpf(0.2, 0.42, up)], "L": 0.0, "lt": 0.16, "rt": -0.14, "lk": 0.05, "rk": 0.1, "la": 0.08, "ra": 0.08, "spYaw": 0.1 * up, "headPitch": lerpf(0.34, -0.06, up), "spPitch": lerpf(0.08, -0.03, up)})
	cap(me, yaw, P); _in_hand(_lantern)
	_lantern.want = up * (1.0 if li < 0 else 1.0); _lantern.on = _lantern.want
	# the others stand up behind him, and light theirs from his
	var i := 0
	for q in CROWD:
		var P2: KsStorySet.Puppet = S.person(q[0], q[1]); P2.n.visible = true; var o: Vector2 = -F * [1.7, 2.3, 2.0, 1.6, 3.4, 3.1, 3.3, 2.9][i] + R * [-1.9, -3.0, 1.9, 3.3, -4.5, 4.9, -1.0, 1.1][i]
		var p: Vector2 = Vector2(me.x, me.z) + o; S.stride(P2, 0.0, 0.0); P2.at(g3(p.x, p.y), yaw - 0.05 * R.dot(o)); S.face(P2, "calm" if li > 0.6 else "sad"); P2.b("mouthA", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001); P2.b("head", Vector3(lerpf(0.28, -0.08, sm(0.2, 0.8, li)), 0, 0)); _carry(P2, 0.75 * sm(0.3 + i * 0.12, 0.9 + i * 0.12, li))
		var L: Dictionary = P2.get_meta("lamp"); S.lit(L, li > 0.35 + i * 0.12, true)
		if li > 0.35 + i * 0.12 and at(0, "p%d" % i): sfx("storyLamp", {"rate": 1.0 + i * 0.06, "gainK": 0.8})
		i += 1
	if li > 1.6 and at(0, "gate"): for L in S.lamps: if L.get("mine"): S.lit(L, true)
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; sz.clear(); S.stride(sz, 0.0, 0.0); var s2 := Vector2(me.x, me.z) + R * 1.0 - F * 0.55
	sz.at(g3(s2.x, s2.y), yaw); sz.b("uarmL", Vector3(-1.2, 0, -0.42)); sz.b("farmL", Vector3(-1.0, 0, 0)); sz.b("uarmR", Vector3(-1.2, 0, 0.45)); sz.b("farmR", Vector3(-1.0, 0, 0)); sz.b("bell", Vector3(1.9, 0, 0)); S.face(sz, "sad" if li < 1.0 else "calm"); sz.b("head", Vector3(-0.1, 0.35 * sm(1.0, 1.6, li), 0))
	S.mood("ashdawn", "realm", sm(1.0, 6.4, li))
	if li > 4.0 and at(0, "title"): _show_title()
	# in front of him while he lifts it; then round behind them all, to look out where they look, and end where the player's own view begins
	var k := ez(tt_ / (_once.get("lit", 3.6) + 0.6)); var k2 := ez((li - 0.9) / 4.6)
	var az := yaw + lerpf(0.42, 0.2, k) + (PI + 0.02 - 0.2) * k2; var d := lerpf(lerpf(4.6, 5.6, k), 9.5, k2) + 1.6 * sin(k2 * PI)
	var c := me + Vector3(0, lerpf(lerpf(1.6, 2.0, k), 3.2, k2), 0)
	shoot(c + Vector3(sin(az) * d, lerpf(-0.45, 1.9, k2), cos(az) * d), c + Vector3(F.x, 0, F.y) * 8.0 * k2 * k2, lerpf(33, 52, k2))
	if _len() - tt_ < 0.45: _fade_to = 1.0; _fade_v = 2.6

func _show_title() -> void:
	_title = Kit.vbox(2); _title.set_anchors_preset(Control.PRESET_FULL_RECT); _title.alignment = BoxContainer.ALIGNMENT_BEGIN; _title.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.add_child(_title)
	var pad := Control.new(); pad.custom_minimum_size = Vector2(0, _ui.size.y * 0.15); _title.add_child(pad)
	for q in [["CLOCKWORK SIEGE", 84, Kit.PAPER], ["Nine lanterns left. Keep them lit.", 26, Color("#f0d9a0")]]:
		var l := Kit.label(q[0], q[1], q[2], Kit.serif_b if q[1] > 50 and Kit.serif_b else Kit.serif); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75)); l.add_theme_constant_override("shadow_offset_y", 3); l.add_theme_constant_override("shadow_outline_size", 16 if q[1] > 50 else 9)
		_title.add_child(l); l.modulate.a = 0.0
		var tw := l.create_tween(); tw.tween_interval(0.0 if q[1] > 50 else 1.5); tw.tween_property(l, "modulate:a", 1.0, 0.5 if q[1] > 50 else 1.0)

## the prompt: a ring that fills while you hold, a key's bow in the middle
class StoryRing extends Control:
	var k := 0.0; var label := ""; var down := false; var dead := false
	func _draw() -> void:
		var f: Font = Kit.serif if Kit.serif else ThemeDB.fallback_font; var col := Color("#c04030") if dead else Kit.GOLD2; var r := 27.0 if not down else 25.0
		draw_circle(Vector2.ZERO, r + 7, Color(0, 0, 0, 0.42)); draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(col, 0.35), 4.0, true)
		if k > 0.0: draw_arc(Vector2.ZERO, r, -PI / 2, -PI / 2 + TAU * k * (-1.0 if dead else 1.0), 48, col, 5.0, true)
		draw_set_transform(Vector2.ZERO, k * TAU * 1.75 * (-1.0 if dead else 1.0))
		for s in [-1.0, 1.0]: draw_arc(Vector2(s * 8.0, 0), 6.5, 0, TAU, 20, col, 2.6, true)
		draw_circle(Vector2.ZERO, 3.0, col); draw_set_transform(Vector2.ZERO, 0.0)
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		for o in [[Vector2(1, 2), Color(0, 0, 0, 0.8)], [Vector2.ZERO, Color("#d98a78") if dead else Kit.PAPER]]: draw_string(f, Vector2(-w / 2, 58) + o[0], label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, o[1])
