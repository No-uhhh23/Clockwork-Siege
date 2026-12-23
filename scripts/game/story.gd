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

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const KsStorySet := preload("res://scripts/game/story_set.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const VER := 2
const SHOTS := [["wind", 10.0], ["run", 6.0], ["valley", 9.5], ["turn", 14.0], ["fall", 9.0], ["climb", 5.6], ["bell", 8.0], ["home", 10.4], ["stand", 12.0]]
const FILES := ["res://assets/models/story/%s.scn", ["lamb", "suzu", "mother", "granny", "farmer", "boy", "house"]]
const LAMPS := 41
const LEFT := 9
const BG_CASTLE := "res://assets/castle/stage_30.scn"
const HOLD_T := 2.4           # seconds of holding that wind him up
const WAIT := 2.4             # .. and how long a prompt waits before it goes on by itself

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
const D := Vector2(0, 1)      # the way your hut's front looks: the fence opens there while the story needs a gate
const GATE := Vector4(0.0, 0.0, 1.0, 0.0)   # .. as one of the eight openings the castle's material can cut in a wall
const DECK := 0.6             # how high the hut's veranda stands (its front edge is 3 m from the middle)
var hold := 0.0               # the prompt's progress 0..1
var _asked := 0.0             # how long the prompt has been up
var _once := {}
var _lag := 0.0               # how far this shot's own clock runs behind tt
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
var _planks: Node3D = null
var _treads: AudioStreamPlayer = null
var _lantern: Dictionary      # yours
var _mochi: KsStorySet.Puppet
var _flock: Array = []
var _bell: Node3D
var _glim: OmniLight3D        # the fires' light on the ram at the door
var _count := LAMPS
var _black: ColorRect
var _words: VBoxContainer
var _num: Label
var _num_s: Label
var _ring: Control
var _skip_l: Label
var _ui: Control
var pad_used := false
var _title: VBoxContainer
var _score: AudioStreamPlayer
var _bed: AudioStreamPlayer
var _voices: Array = []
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
	if on: finish()   # a battle started over the last one's opening: else its black stays up and he stays switched off
	on = true; t = 0.0; tt = 0.0; shot = -1; _warm = -1; _hush = false; _once = {}; hold = 0.0; _asked = 0.0; _skip = 0.0; _count = LAMPS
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
	_quiet(true)

## the battle's music keeps still meanwhile
func _quiet(v: bool) -> void:
	var M := Nb.node("Music")
	if M and M.has_method("hold"): M.hold(v)
	else:
		for b in [&"Score", &"Stingers"]:
			var i := AudioServer.get_bus_index(b)
			if i >= 0: AudioServer.set_bus_mute(i, v)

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
	_ring = StoryRing.new(); _ring.set_anchors_preset(Control.PRESET_TOP_LEFT); _ring.position = Vector2(0, 0); _ring.modulate.a = 0.0; _ui.add_child(_ring)
	_skip_l = Kit.label("Skip   hold Esc", 23, Kit.PAPER, Kit.serif); _skip_l.mouse_filter = Control.MOUSE_FILTER_IGNORE; _skip_l.modulate.a = 0.0; _ui.add_child(_skip_l)

func finish() -> void:
	if not on: return
	var ended := shot >= SHOTS.size() - 1
	on = false
	var G := get_parent()
	Save.data.get_or_add("story", {}).intro = VER
	Save.persist()
	if is_instance_valid(S): S.restore(); S.queue_free()
	S = null; rig = null; _flock = []; _rams = []; _mochi = null; _bell = null; _glim = null; _planks = null; _burning = []; _lantern = {}
	for n in _hidden: if is_instance_valid(n): n.visible = true
	_hidden = []
	for pl in World.plots:
		for k in ["ring", "sigil"]:
			if pl.get(k) is VisualInstance3D: pl[k].layers = 1
	_gate(false)
	Nb.do("FX", "clear")
	if G.camera: G.camera.attributes = _attr0
	for p in _voices:   # the last chord rings on into the battle's own music
		if not is_instance_valid(p): continue
		var tw0 := KsAu.fading(create_tween()); tw0.tween_property(p, "volume_db", -60.0, 5.0 if ended and p == _score else 0.6); tw0.tween_callback(p.queue_free)
	_voices = []; _score = null; _bed = null
	Nb.do("Sfx", "ambience", [str(World.region.get("ambience", ""))])
	_quiet(false)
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
	if ev is InputEventJoypadButton: pad_used = true
	elif ev is InputEventKey or ev is InputEventMouseButton: pad_used = false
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
		if _warm < 0:
			if not _cast_ready() or (t < 3.0 and ResourceLoader.load_threaded_get_status(BG_CASTLE) == ResourceLoader.THREAD_LOAD_IN_PROGRESS): _layout(dt); return
			_cast(); _warm = 0
		if _warm < WARM.size(): _warm_one(); return
		if t < 1.4: _layout(dt); return
		_next()
		_air("dawn")
	tt += dt
	while shot < SHOTS.size() and tt >= _len(): 
		if shot == SHOTS.size() - 1: finish(); return
		_next()
	var id: String = SHOTS[shot][0]
	var rem := _len() - tt
	if rem < 0.35 and id in ["turn", "fall", "bell"]: _fade_to = 1.0; _fade_v = 3.6   # black only where time passes; elsewhere it cuts
	_attr.dof_blur_far_enabled = false; _attr.dof_blur_near_enabled = false
	if _glim: _glim.visible = false
	call("_s_" + id, tt, dt)
	rig.drift(dt)
	S.update(dt)
	var fx := Nb.node("FX")
	if fx: fx._amb_t = -9.0; fx.update(dt)   # (no petals at the lens)
	_layout(dt)

func _len() -> float: return _once.get("len", SHOTS[shot][1])

func _next() -> void:
	if S.castle: S.castle.visible = false
	shot += 1; tt = maxf(0.0, tt - (_len() if shot > 0 else 0.0)) if shot > 0 else 0.0
	if shot > 0: tt = 0.0
	_once = {}; _lag = 0.0; hold = 0.0; _asked = 0.0
	_fade = 1.0 if shot > 0 and SHOTS[shot - 1][0] in ["turn", "fall", "climb", "bell"] else (_fade if shot == 0 else 0.0); _fade_to = 0.0; _fade_v = 2.6 if shot > 0 else 0.55
	_say()
	_ring.modulate.a = 0.0
	rig.root.visible = false; staff = false
	for k in S.people: S.people[k].n.visible = false
	for l in S.lambs: l.n.visible = false
	if S.people.has("suzu"): S.tear(S.people.suzu, -1.0)
	for r in _rams: r.visible = false
	if _bell: _bell.visible = false; _bell.scale = Vector3.ONE
	for L in S.lamps: if L.get("ground"): L.n.visible = false
	Nb.do("FX", "clear")
	call("_in_" + SHOTS[shot][0])

func at(sec: float, key: String) -> bool:
	if _hush or tt - _lag < sec or _once.has(key): return false
	_once[key] = true
	return true

func _layout(dt: float) -> void:
	if not is_instance_valid(_ui): return
	_fade = move_toward(_fade, _fade_to, dt * _fade_v); _black.color.a = smoothstep(0.0, 1.0, _fade)
	var vs := _ui.size
	_skip_l.position = Vector2(vs.x - _skip_l.size.x - 40, 0.055 * vs.y - _skip_l.size.y / 2)
	_skip_l.modulate = Color(1, 1, 1, 0.8).lerp(Color(2.2, 1.9, 1.3, 1), _skip) if t > 2.0 else Color(1, 1, 1, 0)
	_skip_l.text = "Skip   hold Esc" if _skip <= 0.0 else "Skip   " + "●".repeat(int(_skip * 8.0) + 1)
	_ring.position = Vector2(vs.x / 2, vs.y * 0.945)

# ---------------------------------------------------------------- words
## one or two lines at the foot of the picture; no arguments clears them
func _say(big := "", small := "", hold_s := 99.0) -> void:
	for c in _words.get_children():
		var w := c as Control
		if w.has_meta("out"): continue
		w.set_meta("out", true)
		w.queue_free()
	if big == "" or _ui == null: return
	var box := Kit.vbox(0); box.alignment = BoxContainer.ALIGNMENT_END; box.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for q in [[big, 38, Kit.PAPER], [small, 29, Color("#d9c9a4")]]:
		if q[0] == "": continue
		var l := Kit.label(q[0], q[1], q[2], Kit.serif); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8)); l.add_theme_constant_override("shadow_offset_y", 2); l.add_theme_constant_override("shadow_outline_size", 9)
		box.add_child(l)
	var pad := Control.new(); pad.custom_minimum_size = Vector2(0, _ui.size.y * (0.004 if small != "" else 0.032)); box.add_child(pad)
	_words.add_child(box); box.modulate.a = 0.0
	var tw := box.create_tween(); tw.tween_property(box, "modulate:a", 1.0, 0.9)
	if hold_s < 90.0: tw.tween_interval(hold_s); tw.tween_property(box, "modulate:a", 0.0, 0.6)

## the hold: a ring that fills. auto = goes on by itself after WAIT seconds. Returns true once, when it is full.
func _ask(dt: float, label: String, auto := true, speed := 1.0 / HOLD_T) -> bool:
	if hold >= 1.0: return false
	_asked += dt
	_ring.label = _hold_words(label); _ring.dead = false
	_ring.modulate.a = move_toward(_ring.modulate.a, 1.0, dt * 2.5)
	var h := _held()
	if h or (auto and _asked > WAIT): hold = minf(1.0, hold + dt * speed)
	_ring.down = h; _ring.k = hold; _ring.queue_redraw()
	return hold >= 1.0

func _hold_words(what: String) -> String: return ("Hold A to " if pad_used else "Hold left mouse to ") + what

func _ask_out(dt: float) -> void: _ring.modulate.a = move_toward(_ring.modulate.a, 0.0, dt * 2.5)

## a sound: the story's own (assets/sfx/story, tools/audio/story_sound.py), or one of the game's
const OWN := "res://assets/sfx/story/%s.ogg"
func sfx(n: String, o := {}) -> void:
	if _hush: return
	if ResourceLoader.exists(OWN % n): _voice(n, &"Sfx", linear_to_db(float(o.get("gainK", 1.0)) * 0.6), float(o.get("rate", 1.0))); return
	var q := {"possessed": true}; q.merge(o, true)
	Nb.do("Sfx", "play", [n, q])

## the next piece of the score; the one before it steps aside
func _music(n: String, out := 0.5) -> void:
	if _hush: return
	if is_instance_valid(_score):
		var p := _score; var tw := KsAu.fading(create_tween()); tw.tween_property(p, "volume_db", -60.0, out); tw.tween_callback(p.queue_free)
	_score = _voice(n, &"MusicMix", 0.0, 1.0) if n != "" else null

## the air of the place, one at a time under everything: dawn, crickets, hush
func _air(n: String, out := 1.5) -> void:
	if _hush: return
	if is_instance_valid(_bed):
		var p := _bed; var tw := KsAu.fading(create_tween()); tw.tween_property(p, "volume_db", -60.0, out); tw.tween_callback(p.queue_free)
	_bed = _voice(n, &"Sfx", 7.0 if n == "dawn" else 0.0, 1.0) if n != "" else null

func _voice(n: String, bus: StringName, db: float, rate: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = load(OWN % n) if ResourceLoader.exists(OWN % n) else null; p.volume_db = db; p.pitch_scale = rate
	p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else &"Master"; add_child(p); p.play(); _voices.append(p)
	p.finished.connect(func(): _voices.erase(p); p.queue_free())
	return p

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

## one picture of every kind the story will show, drawn once under the opening black, so its shaders and models are ready before they
## are seen (the first start after an update stood still for 0.4 s as the valley appeared). Silent: at(), sounds and words do nothing.
const WARM := [["wind", 1.0], ["run", 2.0], ["valley", 3.0], ["valley", 8.0], ["turn", 1.0], ["turn", 8.2], ["turn", 9.6], ["fall", 4.0], ["fall", 5.7], ["fall", 8.0], ["climb", 1.0], ["climb", 3.0], ["bell", 3.0], ["home", 5.0], ["home", 9.6],
	["stand", 1.0], ["stand", 2.5], ["stand", 4.5], ["stand", 5.5], ["stand", 9.5]]
var _warm := -1              # how many of them are drawn; -1 = the cast is still loading
var _hush := false
func _warm_one() -> void:
	var w: Array = WARM[_warm]; _warm += 1
	_hush = true; _black.color.a = 1.0; _words.visible = false; _ring.visible = false
	var i := SHOTS.map(func(q): return q[0]).find(w[0])
	shot = i - 1; _next()
	tt = w[1]
	if w[0] == "stand": hold = 1.0; _once.lit = 0.0
	_attr.dof_blur_far_enabled = false
	call("_s_" + str(w[0]), tt, 1.0 / 30.0); S.update(1.0 / 30.0)
	var fx := Nb.node("FX")
	if fx: fx.update(1.0 / 30.0)
	if _warm < WARM.size(): shot = -1   # update() comes back here for the next one
	else: _warm_end()

## everything as the first shot expects it
func _warm_end() -> void:
	_hush = false; shot = -1; tt = 0.0; hold = 0.0; _asked = 0.0; _skip = 0.0; _lag = 0.0; _once = {}; _burning = []; _count = LAMPS; _rng.seed = 41
	_words.visible = true; _ring.visible = true; _ring.modulate.a = 0.0; _fade = 1.0; _fade_to = 1.0; staff = false
	for k in S.people: S.people[k].scl = KsStorySet.SCL; S.people[k].n.visible = false; if S.people[k].has_meta("lamp"): S.people[k].get_meta("lamp").n.visible = false
	for L in S.lamps: S.lit(L, false, true); if L.get("home") and not L.get("mine"): L.n.visible = false
	for L in S.lamps: if L.get("mine"): L.n.visible = true
	_lantern.n.visible = false; _gate(false)
	if _planks: _planks.visible = false
	Nb.do("FX", "clear")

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
	for s in [-1.0, 1.0]:   # at your own gate
		var q: Vector2 = D * 10.4 + Vector2(s * 2.5, 0)
		var L: Dictionary = S.lamp(Vector3(q.x, World.height(q.x, q.y) + 2.0, q.y), 0.5, true, 9.0); L.home = true; L.mine = true
	_lantern = S.lamp(Vector3.ZERO, 0.42, false, 11.0); _lantern.n.visible = false

func _homes(v: bool) -> void:
	for c in S.houses.get_children(): c.visible = true
	S.houses.visible = v
	for L in S.lamps: if L.get("home") and not L.get("mine"): L.n.visible = v

## the gate in the fence round your hut, open or shut
func _gate(open: bool) -> void:
	if not open: Nb.do("Walls", "push"); return
	var W := Nb.node("Walls")
	if W == null: return
	var m: ShaderMaterial = W.HOLES_MAT; var wr: float = W.wall_r()
	m.set_shader_parameter("holes_a", GATE); m.set_shader_parameter("hole_r", Vector3(wr - 1.2, wr + 1.0, 4.0))

func _all(on_: bool) -> void:
	for L in S.lamps: if L.get("home"): S.lit(L, on_, true)

# ================================================================================================= 1. wind
const WIND_AT := Vector2(25.0, 21.0)
func _in_wind() -> void:
	S.mood("dawn"); _homes(false); _all(false)
	_once.len = 99.0

func _s_wind(tt_: float, dt: float) -> void:
	var L := g3(WIND_AT.x, WIND_AT.y); var yaw := 0.95
	if at(0.3, "w1"): _say("Every morning, you wound the lamb.", "", 1.7)
	if tt_ > 3.5 and hold < 1.0:
		if _ask(dt, "wind him up"): _once.woke = tt_; _once.len = tt_ + 3.4; _music("morning")
	else: _ask_out(dt)
	var woke: float = tt_ - _once.woke if _once.has("woke") else -1.0
	# the key goes round in clicks
	var n := 14.0; var q := hold * n; var ks := (floorf(q) + ez(minf(1.0, fposmod(q, 1.0) * 1.7))) / n
	if int(q) > int(_once.get("clicks", 0)): _once.clicks = int(q); sfx("clockTick", {"k": 0.35 + 0.4 * hold, "tock": int(q) % 2 == 1}); sfx("box_%02d" % mini(int(q) - 1, 13), {"gainK": 0.5 + 0.5 * hold})   # a tooth of the comb: the first notes of his tune
	_key(_mochi, ks * TAU * 1.75 + (0.0 if woke < 0 else -woke * 0.9))
	# he sleeps on his feet, head down; then the eyes catch, the head comes up, he shakes himself
	_mochi.n.visible = true; _mochi.at(L, yaw)
	var up := 0.0 if woke < 0.45 else 1.0 - exp(-(woke - 0.45) * 4.5) * cos((woke - 0.45) * 7.0)
	var sh := 0.0 if woke < 1.25 else sin((woke - 1.25) * 34.0) * exp(-(woke - 1.25) * 4.0)
	var br := sin(tt_ * 1.9) * (1.0 - sm(0.0, 0.4, woke)); var tw := 0.0   # breathing; an ear twitches in his sleep
	for w in [3.1, 4.5, 6.4]: tw += sin(clampf((tt_ - w) / 0.34, 0.0, 1.0) * TAU * 1.5) * (1.0 if woke < 0.0 else 0.0)
	var hop := absf(sin(clampf((woke - 1.9) / 0.42, 0, 2) * PI)) if woke > 1.9 else 0.0
	S.trot(_mochi, 0.0, 0.0)
	_mochi.b("body", Vector3(-0.1 * hop, 0, sh * 0.14), Vector3(0, hop * 0.09 + 0.013 * br, 0))
	_mochi.b("head", Vector3(lerpf(0.5, -0.12, up) + 0.035 * br, (0.42 * sm(2.7, 3.2, woke) if woke > 0 else 0.0) + sh * 0.35, sh * 0.5 + 0.16 * sm(2.9, 3.3, woke)))
	_mochi.b("earL", Vector3(0, 0, lerpf(-0.45, 0.25, up) + sh * 0.9 + hop * 0.4 + 0.45 * tw)); _mochi.b("earR", Vector3(0, 0, -lerpf(-0.45, 0.25, up) + sh * 0.9 - hop * 0.4))
	_mochi.b("tail", Vector3(0, sin(tt_ * 22.0) * 0.55 * sm(2.2, 2.6, woke), 0)); _mochi.b("bell", Vector3(sh * 0.9 + hop * 0.6, 0, sh * 0.6))
	# one eye, a slow half, then the other; a blink once both are open
	var bl := 1.0 - 0.95 * sin(clampf((woke - 1.0) / 0.2, 0.0, 1.0) * PI)
	S.eyes(_mochi, S.GOLD, 1.15 * sm(0.05, 0.4, woke), maxf(0.0, 0.5 * sm(0.08, 0.35, woke) + 0.5 * sm(0.5, 0.75, woke)) * bl, sm(0.55, 0.9, woke) * bl)
	if woke > 1.25 and at(0, "bell1"): sfx("bell_ring")
	if woke > 1.9 and at(0, "bell2"): sfx("bell_ring", {"rate": 1.12}); sfx("bleat")
	# you, on one knee beside him, your hand on the key
	var side := Vector3(cos(yaw), 0, -sin(yaw)); var fw := Vector3(sin(yaw), 0, cos(yaw))
	var me := L - side * 0.98 - fw * 0.34; me.y = gy(me.x, me.z); var my := atan2(side.x + fw.x * 0.12, side.z + fw.z * 0.12)
	var kp: Vector3 = _mochi.world("key", Vector3(0, 0.15, -0.03)); var ka := ks * TAU * 1.75
	var hp := cap_in(me, my, kp + Vector3(cos(ka) * 0.05, 0.02 + 0.02 * sin(ka * 2.0), sin(ka) * 0.05))
	var pet := sm(2.6, 3.2, woke); var hd := cap_in(me, my, _mochi.world("head", Vector3(0, 0.17, -0.02)))
	P = _pose({"L": 0.0, "h": [hp.x, hp.y, hp.z], "b": [0.1, 0.5, 0.8], "e": [0, -1, 0.3], "free": [0.27, 0.62, 0.3], "hipY": -0.46, "lt": 1.5, "lk": 1.55, "rt": -0.05, "rk": 1.6, "rf": 0.5, "spPitch": 0.24, "headPitch": 0.3})
	P.h = hp.lerp(hd, pet)
	cap(me, my, P)
	# the key and your hand; down to his sleeping face, and stay there; once he wakes, out to the two of you and your hut
	var k := ez((tt_ - 1.1) / 2.2); var k2 := ez((woke - 1.2) / 2.1) if woke > 0.0 else 0.0
	var c0: Vector3 = _mochi.world("key", Vector3(0, 0.08, 0)); var c1 := L + Vector3(0, 0.84, 0) + fw * 0.25 - side * 0.1; var c2 := L + Vector3(0, 0.98, 0) - side * 0.22
	var c := c0.lerp(c1, k).lerp(c2, k2)
	var d := lerpf(lerpf(0.95, 2.5 - 0.42 * sm(2.6, 7.5, tt_) - 0.12 * hold, k), 4.1, k2); var az := lerpf(lerpf(0.55, 0.42, k), 0.2, k2) + yaw
	shoot(c + Vector3(sin(az) * d, lerpf(lerpf(0.2, 0.05, k), 0.12, k2), cos(az) * d), c, lerpf(lerpf(26, 33, k), 34, k2), lerpf(lerpf(1.9, 3.2, k), 7.0, k2), lerpf(0.08, 0.05, k2))
	if woke > 0.5 and at(0, "w2"): _say("Your little sister, Suzu, named him Mochi.")

func _key(M: KsStorySet.Puppet, ang: float) -> void:
	M.sk.set_bone_pose_rotation(M.bi.key, Quaternion(Vector3(0, cos(0.22), -sin(0.22)), ang))

# ================================================================================================= 2. run
func _in_run() -> void:
	S.mood("dawn", "day", 0.35); _homes(false)

func _s_run(tt_: float, dt: float) -> void:
	var a := Vector2(44.0, 22.0); var b := Vector2(18.0, 30.0); var dir := (b - a).normalized(); var sp := 3.3
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; _mochi.n.visible = true
	var s := tt_ * sp + 1.0
	var p := a + dir * s; var yaw := atan2(dir.x, dir.y)
	var ph := s * 1.35
	var look := -0.8 * sm(1.2, 1.7, tt_) * (1.0 - sm(3.0, 3.5, tt_))
	S.stride(sz, ph, 1.55); sz.at(g3(p.x, p.y, absf(sin(ph * PI)) * 0.05), yaw, Vector3(0.1, 0, 0))
	sz.b("spine", Vector3(0.12, 0, 0.04 * sin(ph * PI))); sz.b("head", Vector3(-0.14, look, 0.08 * sin(ph * PI)))
	var fly := sm(0.0, 0.1, tt_) * (1.0 - sm(1.3, 1.8, tt_)) + sm(3.8, 4.3, tt_); var sw := sin(ph * PI)   # arms out like wings, a reach for him, wings again
	sz.b("uarmL", Vector3(lerpf(0.9 * sw, -0.4 + 0.4 * sw, fly), 0, lerpf(0.75, 1.35 + 0.15 * sin(ph * 2.0), fly))); sz.b("uarmR", Vector3(lerpf(-0.9 * sw, -0.4 - 0.4 * sw, fly), 0, lerpf(-0.2, -1.3 - 0.15 * sin(ph * 2.0 + 1.0), fly)))
	sz.b("farmL", Vector3(lerpf(-0.3, -0.2, fly), 0, 0.2)); sz.b("farmR", Vector3(lerpf(-1.0, -0.2, fly), 0, -0.2))
	S.face(sz, "happy")
	var m := a + dir * (s - 1.5 + 1.1 * ez(tt_ / 5.0)) + Vector2(-dir.y, dir.x) * -1.0; var mp := s * 1.5   # he catches her up
	S.gallop(_mochi, mp * 0.62); _mochi.at(g3(m.x, m.y, 0.02 + 0.10 * maxf(0.0, sin(mp * 0.62 * TAU))), yaw + 0.12 * sin(tt_ * 2.0)); _mochi.b("head", Vector3(-0.15 - 0.14 * cos(mp * 0.62 * TAU), 0.5 * sm(2.0, 2.5, tt_) * (1.0 - sm(3.6, 4.1, tt_)), 0))
	_key(_mochi, -tt_ * 5.0); S.eyes(_mochi, S.GOLD, 1.15)
	if int(mp) != int(_once.get("st", 0)): _once.st = int(mp); sfx("bell_ring", {"rate": 0.95 + 0.12 * (int(mp) % 3), "gainK": 0.22})
	var mid := a + dir * (s - 0.8); var n := Vector2(-dir.y, dir.x)
	var c := mid + dir * lerpf(5.6, 3.7, ez(tt_ / 6.0)) + n * lerpf(1.5, -2.2, tt_ / 6.0)   # ahead of them, looking back
	shoot(g3(c.x, c.y, lerpf(0.7, 0.95, tt_ / 6.0)), g3(mid.x, mid.y, 0.9) - Vector3(n.x, 0, n.y) * 0.5, 36.0, 9.0, 0.05)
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
		if turned > 0.0 and tt_ >= 3.3 and tt_ < 6.9: L.n.visible = false; continue   # (not in the shots from the ground)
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
	_castle_in(); _homes(true); _all(false); S.mood("day"); _air("")
	_once.order = range(LAMPS); var hs: Array = S.lamps.filter(func(L): return L.get("home"))
	hs.sort_custom(func(x, y): return x.n.position.length() < y.n.position.length()); _once.hs = hs

func _s_valley(tt_: float, _dt: float) -> void:
	var k := tt_ / 9.5
	if S.castle == null: _castle_in()
	if tt_ < 4.6: S.mood("day", "sunset", sm(0.8, 4.6, tt_))
	else: S.mood("sunset", "night", clampf((tt_ - 4.6) / 4.2, 0.0, 1.0))
	_vcam(ez(k)); _herd(tt_, 0.55 * (1.0 - sm(4.5, 7.0, tt_)), S.GOLD); _folk(tt_)
	if at(0.2, "w1"): _say("For a thousand years, the clockwork beasts carried our water", "and walked our children home.", 3.4)
	if at(4.9, "w2"): _say("Every evening, each house lit its lanterns.", "Forty-one of them.")
	var hs: Array = _once.hs
	var n := clampi(int(sm(4.4, 7.6, tt_) * 1.02 * LAMPS), 0, LAMPS)
	for i in n:
		if hs[i].want < 0.5: S.lit(hs[i], true); if i % 2 == 0: sfx("lamp", {"rate": 0.9 + 0.5 * i / LAMPS, "gainK": 0.6})

## fire along a roof, smoke over it
func _burn(h: Array, k := 1.0) -> void:
	var q: float = h[3] * KsStorySet.HOUSE; var b := Basis(Vector3.UP, h[2]); var u := _rng.randf_range(-1, 1); var ridge := _rng.randf() < 0.55
	var o: Vector3 = b * (Vector3(u * 2.1, 4.7, 0.3 + _rng.randf_range(-0.15, 0.15)) if ridge else Vector3(u * 2.7, 2.95, 0.3 + 2.2 * (1.0 if _rng.randf() < 0.5 else -1.0))) * q
	var y := gy(h[0], h[1])
	KsU.fx(&"fire", [h[0] + o.x, y + o.y - 0.25 * k, h[1] + o.z, 3, (_rng.randf_range(1.1, 2.3) * (1.15 - 0.6 * absf(u)) if ridge else _rng.randf_range(0.7, 1.2)) * k, 0.6])
	if _rng.randf() < 0.16: KsU.fx(&"smoke", [h[0], y + 5.6 * q, h[1], 1, 4.2 * k, [0.035, 0.028, 0.03], 0.3, 4.2, 3.6])

func _burn_castle() -> void:
	var c: Vector3 = S.castle.position; var R := Vector2(F.y, -F.x)
	for n in 3:
		var q: Array = [[7.0, 13.0], [15.0, 9.5], [22.5, 7.0], [29.0, 4.5]][_rng.randi() % 4]; var u := _rng.randf_range(-1, 1); var p: Vector2 = R * u * q[1] - F * q[1]
		KsU.fx(&"fire", [c.x + p.x, c.y + q[0], c.z + p.y, 1, _rng.randf_range(2.2, 4.2), 1.0])
	if _rng.randf() < 0.3: KsU.fx(&"smoke", [c.x, c.y + 34.0, c.z, 1, 11.0, [0.03, 0.026, 0.03], 0.5, 6.0, 7.0])

func _ram_at(i: int, p: Vector3, yaw: float, roll: float, glow := 1.6) -> void:
	var n: Node3D = _rams[i]; n.visible = true; n.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * 1.5), p)
	for mi: MeshInstance3D in n.get_meta("m"): mi.set_instance_shader_parameter("ks_inst", Vector4(roll, 0, 0, 0))
	var q := 0
	for h: MeshInstance3D in n.get_meta("h"):
		h.position = Vector3(0.13 * (1 - 2 * q), 0.56, 0.72); q += 1; h.set_instance_shader_parameter("glow", Color(1.0, 0.06, 0.02, glow * 0.6))

func _make_rams() -> void:
	if not _rams.is_empty(): return
	var ps: PackedScene = KsData.model("enemies", "kohitsuji")
	if ps == null: return
	for k in 22:
		var n: Node3D = ps.instantiate(); S.add_child(n); _rams.append(n); n.visible = false
		var ms: Array = n.find_children("*", "MeshInstance3D", true, false); n.set_meta("m", ms)
		for mi: MeshInstance3D in ms: mi.material_override = World.KS_MAT
		n.set_meta("h", [S._halo(n, 0.42), S._halo(n, 0.42)])

## a warm light on whoever the picture is about (for this frame)
func _fill(p: Vector3, e: float, reach: float) -> void:
	if _glim == null: _glim = OmniLight3D.new(); _glim.light_color = Color(1.0, 0.7, 0.46); _glim.omni_attenuation = 0.8; S.add_child(_glim)
	_glim.visible = true; _glim.position = p; _glim.light_energy = e; _glim.omni_range = reach

## a ram goes in at a door: it bursts, and that house goes dark
func _door(u: float) -> void:
	var h: Array = _spots[2]; var yw: float = h[2]; var q: float = h[3] * KsStorySet.HOUSE; var fw := Vector2(sin(yw), cos(yw)); var sd := Vector2(fw.y, -fw.x)
	var o := Vector2(h[0], h[1]) + sd * 0.56 * q   # the paper door in the middle of its front
	var hit := 0.62; var d: float = lerpf(9.5, 3.35 * q, minf(u / hit, 1.0) ** 1.6) - 0.5 * q * ez((u - hit) / 0.16) if u > hit else lerpf(9.5, 3.35 * q, (u / hit) ** 1.6)
	if _rams.size() > 1:
		var p := o + fw * d; _ram_at(0, g3(p.x, p.y), yw + PI + (0.10 * sin(u * 50.0) * exp(-(u - hit) * 5.0) if u > hit else 0.0), u * 7.0)
		var p2 := o + fw * (15.0 - u * 3.4) + sd * 4.6; _ram_at(1, g3(p2.x, p2.y), yw + PI + 0.2, u * 3.0)
	if _planks == null: _planks = _door_bits(); S.add_child(_planks)
	var y := gy(o.x, o.y) - 0.1; var w := o + fw * 1.56 * q; var v := u - hit; var side := Vector3(sd.x, 0, sd.y); var out := Vector3(fw.x, 0, fw.y)
	_planks.visible = v > 0.0; _planks.transform = Transform3D(Basis(Vector3.UP, yw).scaled(Vector3.ONE * q), Vector3(w.x, y, w.y))
	if v > 0.0:
		var i := 0
		for f in [[-0.36, 1.5, -2.6, 3.4, 4.0, 1.0], [0.34, 1.35, 2.9, 2.9, 3.4, -1.2], [-0.05, 1.85, -0.7, 4.6, 4.6, 0.5], [0.42, 0.6, 3.6, 1.6, 2.4, -0.7], [-0.42, 0.55, -3.4, 1.9, 2.8, 0.9]]:
			var n: Node3D = _planks.get_child(1 + i); var py: float = maxf(0.08, f[1] + f[3] * v - 6.5 * v * v); var air := minf(v, (f[3] + sqrt(f[3] * f[3] + 26.0 * f[1])) / 13.0)
			n.position = Vector3(f[0] + f[2] * air, py, 0.1 + f[4] * air); n.rotation = Vector3(-7.0 * f[5] * air, 2.0 * f[5] * air, 5.0 * f[5] * air) if py > 0.09 else Vector3(PI / 2, 2.0 * f[5] * air, 0); i += 1
	if v > 0.0 and at(0, "crash"):
		sfx("storySlam"); sfx("boomBig"); Nb.do("Cam", "shake", [0.6])
		for i in 14: KsU.fx(&"chunks", [w.x, y + _rng.randf_range(0.5, 2.2), w.y, fw.x * 4.0 + _rng.randf_range(-3, 3), _rng.randf_range(2, 6), fw.y * 4.0 + _rng.randf_range(-3, 3), _rng.randf_range(0.08, 0.2), [0.3, 0.17, 0.1], 1.6, 10.0])
		KsU.fx(&"smoke", [w.x + fw.x, y + 0.8, w.y + fw.y, 5, 1.6, [0.2, 0.15, 0.12], 0.4, 1.1, 0.8]); KsU.fx(&"sparks", [w.x + fw.x * 0.6, y + 1.3, w.y + fw.y * 0.6, 26, 9.0, [4.0, 2.0, 0.7]])
		for L in S.lamps: if L.get("house") == h: S.lit(L, false)
		if not _burning.has(h): _burning.append(h)
	var jolt := 0.13 * exp(-v * 6.0) * sin(u * 70.0) if v > 0.0 else 0.0
	var lp := o + fw * (d + 2.2) - sd * 2.4; _fill(g3(lp.x, lp.y, 2.0), lerpf(2.4, 1.8, sm(0.0, 0.25, v)) + (3.0 * exp(-v * 9.0) if v > 0.0 else 0.0), 7.5)
	var e := o + fw * lerpf(8.0, 7.3, u / 1.7) - sd * 4.1; var l := o + fw * 2.6 * q
	shoot(g3(e.x, e.y, 0.75 + jolt), g3(l.x, l.y, 1.45 + jolt), 42.0)

## what is left of the door: a black hole with torn edges, and five pieces of frame and paper
func _door_bits() -> Node3D:
	var n := Node3D.new(); var hole := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var c := Vector3(0, 1.15, 0.0)
	for i in 18:
		var a := [0, 0]
		for j in 2:
			var k := (i + j) % 18; var t0 := TAU * k / 18.0; var e := 1.0 if k % 2 == 0 else 0.74; a[j] = c + Vector3(clampf(cos(t0) * 1.25, -0.8, 0.8) * e, clampf(sin(t0) * 1.5, -1.05, 1.0) * e, 0)
		st.add_vertex(c); st.add_vertex(a[1]); st.add_vertex(a[0])
	hole.mesh = st.commit(); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("#070306"); hole.material_override = m; hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(hole)
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color("#4a2415"); wood.roughness = 0.9
	var paper := StandardMaterial3D.new(); paper.albedo_color = Color("#e2cfa4"); paper.roughness = 1.0; paper.emission_enabled = true; paper.emission = Color(1.0, 0.6, 0.25); paper.emission_energy_multiplier = 0.25
	for z in [Vector2(0.5, 0.95), Vector2(0.45, 1.05), Vector2(0.7, 0.5), Vector2(0.4, 0.6), Vector2(0.45, 0.5)]:
		var g := Node3D.new(); n.add_child(g)
		var parts := [[Vector3(z.x, z.y, 0.02), Vector3.ZERO, paper]]
		for s in [-1.0, 0.0, 1.0]: parts.append([Vector3(0.06, z.y + 0.12, 0.06), Vector3(s * z.x * 0.5, 0, 0), wood]); parts.append([Vector3(z.x + 0.1, 0.05, 0.055), Vector3(0, s * z.y * 0.42, 0), wood])
		for q in parts: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = q[0]; bm.material = q[2]; b.mesh = bm; b.position = q[1]; g.add_child(b)
	return n

## a mother with her boy by the hand, and an old woman behind them, the fires at their backs; he trips, she hauls him up
func _flee(u: float) -> void:
	if _planks: _planks.visible = false
	var R := Vector2(F.y, -F.x); var a := F * 25.5 + R * 1.5; var yaw := atan2(-F.x, -F.y); var trip := sm(0.75, 0.95, u) * (1.0 - sm(1.15, 1.5, u))
	for r in _rams: r.visible = false
	for q in [["granny", 2.1, 2.3, 1.35], ["boy", -0.86, 0.45, 1.55], ["mother", 0.0, 0.0, 1.15]]:
		var P2: KsStorySet.Puppet = S.person(q[0]); P2.n.visible = true; P2.clear()
		var p: Vector2 = a + R * q[1] + F * (float(q[2]) - u * 3.4); var ph: float = u * 3.1 * q[3] + q[1]; var s := sin(ph * PI)
		S.stride(P2, ph, 1.75 if q[0] != "granny" else 1.2); S.face(P2, "afraid")
		var lean: float = {"mother": 0.3, "boy": 0.3 + 0.5 * trip, "granny": 0.42}[q[0]]
		P2.at(g3(p.x, p.y, 0.07 * absf(s) - (0.16 * trip if q[0] == "boy" else 0.0)), yaw + 0.06 * s, Vector3(lean, 0, 0.05 * s)); P2.b("spine", Vector3(0.12, 0.14 * s, 0))
		var back := sm(0.55, 0.85, u) * (1.0 - sm(1.35, 1.65, u))
		match q[0]:
			"mother": P2.b("uarmL", Vector3(0.55 + 0.12 * s, 0, 0.42 + 0.15 * trip)); P2.b("farmL", Vector3(-0.1, 0, 0)); P2.b("head", Vector3(-0.3 + 0.12 * back, 1.05 * back, 0)); _carry(P2, 0.55); S.cry(P2, 0.35 + 0.65 * back)
			"boy": P2.b("uarmR", Vector3(-1.75 - 0.35 * trip, 0, 0.1)); P2.b("farmR", Vector3(-0.15, 0, 0)); P2.b("uarmL", Vector3(0.5 * s - 1.3 * trip, 0, 0.6)); P2.b("head", Vector3(-0.35 - 0.2 * trip, 0, 0)); S.cry(P2, 1.0)
			"granny": P2.b("uarmL", Vector3(-1.25 + 0.2 * s, 0, 0.15)); P2.b("farmL", Vector3(-0.7, 0, 0)); P2.b("uarmR", Vector3(0.7 * s, 0, -0.25)); P2.b("head", Vector3(-0.4, 0, 0)); S.cry(P2, 0.5)
	for i in 3:
		var p := a + F * (12.0 + i * 1.5 - u * 3.0) + R * (i - 1) * 4.4; if i < _rams.size(): _ram_at(i, g3(p.x, p.y), yaw, u * 4.0)
	var e := F * (17.4 - u * 1.9) + R * -0.7; var l := a - F * u * 3.2 + R * 0.35
	shoot(g3(e.x, e.y, 0.8), g3(l.x, l.y, 1.2), 38.0); _fill(g3(e.x, e.y, 2.4) + Vector3(R.x, 0, R.y) * -1.6, 1.6, 14.0)

func _in_fall() -> void:
	_make_rams(); _give_lamps()
	_castle_in(); _homes(true); _all(true); S.mood("night"); _count = LAMPS; _burning = []
	var hs: Array = S.lamps.filter(func(L): return L.get("home"))
	hs.sort_custom(func(x, y): return x.n.position.length() > y.n.position.length()); _once.hs = hs
	_num = Kit.label(str(LAMPS), 58, Kit.PAPER, Kit.serif); _num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7)); _num.add_theme_constant_override("shadow_outline_size", 14)
	var box := Kit.vbox(-8); box.alignment = BoxContainer.ALIGNMENT_END; box.size_flags_vertical = Control.SIZE_EXPAND_FILL; box.add_child(_num)
	_num_s = Kit.label("lanterns", 21, Color("#d9c9a4"), Kit.serif); _num_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; box.add_child(_num_s); _num_s.visible = false; _num.text = "%d lanterns" % LAMPS
	var pad := Control.new(); pad.custom_minimum_size = Vector2(0, _ui.size.y * 0.015); box.add_child(pad); _words.add_child(box)

func _s_fall(tt_: float, _dt: float) -> void:
	S.mood("night", "fire", sm(0.6, 3.4, tt_)); _vcam(1.0 - 0.25 * ez(tt_ / 9.0)); _herd(tt_, 0.0 if tt_ < 2.6 else 0.0, S.GOLD, sm(0.3, 2.2, tt_))
	if at(0.4, "roll"): sfx("horn")
	if at(1.5, "boom"): sfx("boomBig"); Nb.do("Cam", "shake", [0.4])
	var hs: Array = _once.hs; var out := clampi(int(sm(1.4, 7.4, tt_) * 1.01 * (LAMPS - LEFT)), 0, LAMPS - LEFT)
	var lit_n := hs.filter(func(L): return L.want > 0.5).size()
	for L in hs:
		if lit_n <= LAMPS - out: break
		if L.want > 0.5 and not L.get("mine") and L.get("house") != _spots[0]:
			lit_n -= 1; S.lit(L, false); sfx("snuff", {"rate": 0.8 + 0.3 * _rng.randf(), "gainK": 0.8})
			if not _burning.has(L.house): _burning.append(L.house)
	var n := hs.filter(func(L): return L.want > 0.5).size()
	if n != _count: _count = n; _num.text = "%d lanterns" % n
	for h in _burning: for j in int(_dt * 42.0 + _rng.randf()): _burn(h)
	if S.castle and tt_ > 1.5: _burn_castle()
	# from the ground, twice: a door goes in; a family runs
	if tt_ >= 3.3 and tt_ < 5.0: _door(tt_ - 3.3)
	elif tt_ >= 5.0 and tt_ < 6.9: _flee(tt_ - 5.0)
	else:
		for r in _rams: r.visible = false
		if _planks: _planks.visible = false
		for k in ["mother", "boy", "granny"]: S.people[k].n.visible = false; S.people[k].get_meta("lamp").n.visible = false
	if tt_ > 7.6 and at(0, "nine"): sfx("storyToll", {"f": 98}); _num.add_theme_color_override("font_color", Kit.GOLD2)

# ================================================================================================= 4. the key turns backwards
func _nap_at() -> Vector2: return F * 14.2 + Vector2(F.y, -F.x) * 0.4
func _in_turn() -> void:
	S.mood("night"); _homes(false); _all(true)
	if _bell == null:
		_bell = _loose_bell(); S.add_child(_bell)
	_bell.visible = false

## 0 the two asleep | 2.2 the key slows | 4.3 his face: the gold goes out | 5.9 the key again: backwards | 7.3 his face: red
## 8.4 the bell in the dirt | 9.5 Suzu: "Mochi?" | 11.1 he walks off into the dark
func _s_turn(tt_: float, dt: float) -> void:
	var c2 := _nap_at(); var L := g3(c2.x, c2.y); var yaw := atan2(F.x, F.y) - 0.3
	var fw := Vector3(sin(yaw), 0, cos(yaw)); var sd := Vector3(cos(yaw), 0, -sin(yaw))
	var stop := 4.2; var back := 5.9; var rise := 7.9
	if tt_ > 5.6: tt_ = maxf(5.6, tt_ - 1.0); _lag = tt - tt_   # a second more of nothing happening
	if at(0.2, "w1"): _say("Then, one night, the Iron Shogun stole the Heart that drove them.", "", 3.0)
	# the key: slower, slower, still; then the wrong way
	var ang := -(tt_ * 1.5 - (maxf(0.0, tt_ - 1.6) ** 2) * 0.29) if tt_ < stop else -(stop * 1.5 - ((stop - 1.6) ** 2) * 0.29)
	var q := maxf(0.0, tt_ - back); var j := minf(1.0, q * 1.2)
	ang += (floorf(q * 3.0) + ez(fposmod(q * 3.0, 1.0) * 1.5)) * 0.8 * j + maxf(0.0, q - 1.4) * 5.0
	if tt_ > stop and tt_ < back and _held(): ang += 0.05 * sin(tt * 47.0)   # it shudders under your hand
	_key(_mochi, ang)
	if tt_ < stop and int(tt_ * (1.9 - tt_ * 0.3)) != int(_once.get("tk", -1)): _once.tk = int(tt_ * (1.9 - tt_ * 0.3)); sfx("clockTick", {"k": 0.3, "tock": _once.tk % 2 == 1})
	if tt_ > back and int(q * 3.0) != int(_once.get("gr", -1)) and tt_ < rise: _once.gr = int(q * 3.0); sfx("grind")
	if at(0.0, "air"): _air("crickets", 0.6)
	if at(stop, "st"): _music("", 0.12); _air("hush", 0.25)   # even the crickets stop
	if at(back, "bk"): _music("fall"); _air("")
	if at(back, "w2"): _say("And every key in the valley turned backwards.", "", 2.0)
	if tt_ > stop + 0.2 and tt_ < back - 0.3:   # the same words as in the morning, and nothing happens
		_ring.label = _hold_words("wind him up"); _ring.k = 0.05 * absf(sin(tt_ * 31.0)) if _held() else 0.0; _ring.dead = true; _ring.down = _held(); _ring.modulate.a = move_toward(_ring.modulate.a, 1.0, dt * 4.0); _ring.queue_redraw()
	else: _ring.modulate.a = move_toward(_ring.modulate.a, 0.0, dt * 8.0)
	# Mochi: asleep; dark; then up, stiff, his eyes red; and away
	_mochi.n.visible = true
	var u := sm(rise, rise + 0.45, tt_); var off := maxf(0.0, tt_ - 10.6); var tr := sin(tt_ * 43.0) * 0.012 * sm(back, back + 0.4, tt_) * (1.0 - sm(rise + 0.4, rise + 0.9, tt_))
	S.trot(_mochi, off * 1.9, 0.7 if off > 0.0 else 0.0)
	if u < 1.0:
		S.lie(_mochi)
		if u > 0.0:
			_mochi.b("body", Vector3(0.12 * sin(u * PI), 0, 0), Vector3(0, -0.2 * (1.0 - u), 0))
			for l in ["legFL", "legFR", "legBL", "legBR"]: _mochi.b(l, Vector3(-1.47 * (1.0 - u), 0, 0), Vector3(0, 0.033 * (1.0 - u), -0.025 * (1.0 - u)))
	var mp := L + fw * 1.45 * off * (1.0 if off > 0 else 0.0); mp.y = gy(mp.x, mp.z)
	_mochi.at(mp, yaw + tr, Vector3(0, 0, tr)); _mochi.b("head", Vector3(lerpf(0.3, -0.08, u), lerpf(0.22, 0.0, u) + tr * 3.0, lerpf(0.12, 0.0, u) + tr * 2.0))
	_mochi.b("earL", Vector3(0, 0, lerpf(-0.4, 0.5, u))); _mochi.b("earR", Vector3(0, 0, -lerpf(-0.4, 0.5, u)))
	if tt_ < back: S.eyes(_mochi, S.GOLD, 0.95 * (1.0 - sm(4.55, 5.3, tt_)) * (1.0 if tt_ < 4.5 or fposmod(tt_ * 9.0, 1.0) > 0.3 else 0.35), lerpf(0.42, 0.16, sm(4.6, 5.4, tt_)))
	else: S.eyes(_mochi, S.RED, 1.5 * sm(7.5, 7.62, tt_) * (1.0 if tt_ > 7.9 or fposmod(tt_ * 13.0, 1.0) > 0.4 else 0.2), lerpf(0.16, 1.0, sm(7.5, 7.75, tt_)))
	# the bell breaks from its ribbon
	var bt := tt_ - 8.42; var bp := L + fw * 0.95 + sd * 0.12; var gb: float = gy(bp.x, bp.z) + 0.075
	if tt_ > 8.4:
		_mochi.b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001); _bell.visible = true; _bell.scale = Vector3.ONE * 1.5
		var tf := 0.3; var y := 0.0; var bk := bt
		if bk < tf: y = 0.55 * (1.0 - (bk / tf) ** 2)
		else:
			bk -= tf
			for v in [1.5, 0.8, 0.4]:
				var T: float = 2.0 * v / 9.0
				if bk < T: y = v * bk - 4.5 * bk * bk; break
				bk -= T
			if at(0, "b1"): sfx("bell_ring", {"rate": 0.9}); KsU.fx(&"smoke", [bp.x, gb, bp.z, 2, 0.25, [0.4, 0.34, 0.28], 0.4, 0.6, 0.3])
			if bt > tf + 0.33 and at(0, "b2"): sfx("bell_ring", {"rate": 1.02, "gainK": 0.5})
		var roll := minf(maxf(0.0, bt - tf) * 0.5, 0.36)
		_bell.position = Vector3(bp.x, gb + y, bp.z) + sd * roll; _bell.rotation = Vector3(0.5, yaw, -roll * 9.0)
	else: _mochi.b("bell", Vector3(0.25, 0, 0))
	if tt_ < 6.0: _fill(L + fw * 1.6 + sd * 1.3 + Vector3(0, 1.9, 0), 1.5 * (1.0 - sm(4.55, 5.5, tt_)), 6.0)   # the warmth goes out with his eyes
	# Suzu against his side
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; sz.clear()
	var wake := sm(8.0, 9.2, tt_); var reach := sm(10.5, 11.3, tt_)
	var sp := L + sd * 0.66 - fw * 0.3; sp.y = gy(sp.x, sp.z); var sy := yaw + lerpf(0.55, 0.05, wake)
	sz.at(sp - Vector3(0, 0.31 * 1.5, 0) + Vector3(0, 0.16, 0), sy, Vector3(0, 0, lerpf(0.2, 0.0, wake)))
	for s in ["L", "R"]: var g := 1.0 if s == "L" else -1.0; sz.b("leg" + s, Vector3(-1.42, 0.14 * g, 0)); sz.b("shin" + s, Vector3(0.25 + 0.2 * (g + 1.0), 0, 0))
	sz.b("spine", Vector3(lerpf(-0.16, 0.16, wake), 0, lerpf(0.12, 0.0, wake)), Vector3.ZERO); sz.b("head", Vector3(lerpf(0.12, -0.16, wake), 0, lerpf(0.3, 0.06, wake)))
	sz.b("uarmL", Vector3(-0.42, 0, -0.1)); sz.b("uarmR", Vector3(lerpf(-0.42, -1.5, reach), 0, 0.1)); sz.b("farmL", Vector3(-0.7, 0, -0.35)); sz.b("farmR", Vector3(lerpf(-0.7, -0.1, reach), 0, 0.35 * (1.0 - reach)))
	sz.b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001)
	S.face(sz, "asleep" if tt_ < 9.62 else "afraid", 1.0 if tt_ > 10.05 and tt_ < 10.17 else 0.0)
	if at(9.9, "w3"): _say("“Mochi?”", "", 2.2)
	# the angles
	var up := Vector3.UP; var hd: Vector3 = _mochi.world("head", Vector3(0, 0.03, 0.06)); var ky: Vector3 = _mochi.world("key", Vector3(0, 0.1, 0)); var fc: Vector3 = sz.world("head", Vector3(0, 0.14, 0))
	if tt_ < 2.2:
		var c := L + sd * 0.3 + up * 0.72; var a := yaw + lerpf(0.42, 0.34, tt_ / 2.2); var d := lerpf(4.3, 3.7, tt_ / 2.2); shoot(c + Vector3(sin(a) * d, 0.35, cos(a) * d), c, 34.0, 6.0, 0.05)
	elif tt_ < 4.3 or (tt_ >= back and tt_ < 7.3):
		var n := ez((tt_ - 2.2) / 2.1) if tt_ < back else 1.0 + 0.5 * ez((tt_ - back) / 1.4); var d := lerpf(1.75, 1.3, n); var a := yaw - 0.42
		shoot(ky + Vector3(sin(a) * d, 0.30, cos(a) * d), ky + sd * 0.16 + up * 0.03, 32.0, 2.1, 0.07)
	elif tt_ < 8.4:
		var a := yaw + 0.32; var d := 1.35 - 0.12 * sm(4.3, 5.9, tt_) - 0.12 * sm(7.3, 8.4, tt_); shoot(hd + Vector3(sin(a) * d, lerpf(0.0, -0.12, u), cos(a) * d), hd + sd * 0.1, 34.0, 1.9, 0.07)
	elif tt_ < 9.5:
		var c := Vector3(bp.x, gb + 0.1, bp.z) + sd * 0.16; shoot(c + fw * 1.25 + sd * 0.35 + up * 0.10, c + up * 0.05, 32.0, 2.2, 0.07)
	elif tt_ < 11.1:
		var a := yaw + 0.42; var d := lerpf(1.75, 1.45, ez((tt_ - 9.5) / 1.6)); shoot(fc + Vector3(sin(a) * d, -0.05, cos(a) * d), fc - up * 0.06, 33.0, 2.3, 0.07)
	else:
		var c := sp - fw * 1.9 - sd * 0.95 + up * 1.25; var w := ez((tt_ - 11.1) / 1.9); shoot(c - fw * 0.25 * w, L + fw * 4.0 + sd * 0.35 + up * 0.5, 40.0)

func _loose_bell() -> Node3D:
	var n := Node3D.new(); var g := StandardMaterial3D.new(); g.albedo_color = Color("#e8ad42"); g.metallic = 0.85; g.roughness = 0.28
	var s := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.052; sm.height = 0.1; s.mesh = sm; s.material_override = g; n.add_child(s)
	var r := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.047; tm.outer_radius = 0.058; r.mesh = tm; r.material_override = g; n.add_child(r)
	var l := MeshInstance3D.new(); var t2 := TorusMesh.new(); t2.inner_radius = 0.007; t2.outer_radius = 0.015; l.mesh = t2; l.material_override = g; l.position.y = 0.058; l.rotation.x = PI / 2; n.add_child(l)
	return n

# ================================================================================================= 6. nine lanterns
const CROWD := [["mother", "mother"], ["boy", "boy"], ["granny", "granny"], ["farmer", "farmer"], ["mother", "m2"], ["farmer", "f2"], ["granny", "g2"], ["boy", "b2"]]
func _give_lamps() -> void:
	var i := 0
	for q in CROWD:
		var P2: KsStorySet.Puppet = S.person(q[0], q[1])
		if not P2.has_meta("lamp"): P2.set_meta("lamp", S.lamp(Vector3.ZERO, 0.34, false, 5.0 if i % 2 == 0 else 0.0))
		P2.n.visible = false; P2.get_meta("lamp").n.visible = false; i += 1
	for k in ["f2", "m2"]: if not S.people[k].n.has_meta("hat"): S.people[k].n.set_meta("hat", true); S.hat(S.people[k], 1.0 if k == "f2" else 0.8)

func _in_climb() -> void:
	if _planks: _planks.visible = false
	S.mood("fire"); _homes(false); _all(false); S.houses.visible = true
	for k in 4: S.houses.get_child(k).visible = false   # (they stand in the way)
	for L in S.lamps: if L.get("mine"): L.n.visible = false   # (nine are left, and they are in their hands)
	_gate(true)
	_give_lamps()
	S.lit(_lantern, true, true)

func _carry(P2: KsStorySet.Puppet, lift := 0.0) -> void:
	P2.b("uarmR", Vector3(lerpf(-0.55, -1.5, lift), 0, 0.08)); P2.b("farmR", Vector3(lerpf(-1.15, -0.7, lift), 0, 0))
	var L: Dictionary = P2.get_meta("lamp"); L.n.visible = P2.n.visible; S.lit(L, true, true)
	L.n.global_position = P2.world("handR", Vector3(0, -0.2, 0.03)); L.n.global_position.y = P2.world("handR").y - 0.38

const CLIMB_CUT := 2.6
func _s_climb(tt_: float, _dt: float) -> void:
	staff = true
	if at(0.7, "w"): _say("Nine reached your door.")
	var near := tt_ >= CLIMB_CUT; var sp := 1.05   # out of your own dark house, nine lights on the way to it; then through the gate
	var c2 := D * ((15.5 - tt_ * sp) if not near else (12.6 - (tt_ - CLIMB_CUT) * sp)) + Vector2(-0.75 if near else -0.5, 0); var yaw := PI; var ph := tt_ * 1.5
	cap(g3(c2.x, c2.y), yaw, _walk_pose(ph, 1.12)); _lantern.n.visible = true; _in_hand(_lantern)
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; sz.clear(); var s2 := c2 + Vector2(1.25, 0) - D * 1.5
	S.stride(sz, ph * 1.6, 0.8); sz.at(g3(s2.x, s2.y), yaw); sz.b("head", Vector3(0.2, 0, 0)); S.face(sz, "sad")
	sz.b("uarmL", Vector3(-1.1, 0, -0.35)); sz.b("farmL", Vector3(-1.0, 0, 0)); sz.b("uarmR", Vector3(-1.0, 0, 0.35)); sz.b("farmR", Vector3(-1.1, 0, 0)); sz.b("bell")
	var i := 0
	for q in CROWD:
		var P2: KsStorySet.Puppet = S.person(q[0], q[1]); P2.n.visible = true
		var o: Vector2 = D * (2.0 + i * 1.7) + Vector2([1.5, -0.7, 0.9, -1.2, 1.3, -0.2, 0.8, -0.9][i], 0); var p: Vector2 = c2 + o
		S.stride(P2, tt_ * 1.55 + i * 0.7, 0.75); P2.at(g3(p.x, p.y), yaw + 0.05 * sin(i)); P2.b("head", Vector3(0.22, 0, 0)); S.face(P2, "sad"); _carry(P2); i += 1
	if int(ph) != int(_once.get("st", -1)): _once.st = int(ph); sfx("step", {"gainK": 0.5})
	for k in 3: _burn(_spots[4 + _rng.randi() % 9], 1.35)
	if not near:
		var k := ez(tt_ / 3.0); shoot(Vector3(-0.17, 1.5, lerpf(2.4, 2.9, k)), Vector3(-0.17, lerpf(0.2, 1.2, k), 14.0), 42.0); _fill(Vector3(0.0, 1.9, 0.6), 1.2, 6.0)
	else:
		var k := ez((tt_ - CLIMB_CUT) / 3.5); shoot(Vector3(lerpf(1.9, 1.5, k), lerpf(1.35, 1.25, k), 4.2), Vector3(-0.1, 1.35, 11.5), 38.0); _fill(g3(s2.x + 0.7, s2.y - 1.5, 1.7), 1.5, 5.0)
	if _len() - tt_ < 0.8: _fade_to = 1.0; _fade_v = 1.4

# ================================================================================================= 7. his bell
func _in_bell() -> void:
	_music("bell", 1.5); S.mood("night", "ashdawn", 0.4); _homes(false)

func _s_bell(tt_: float, _dt: float) -> void:
	# on the step of your veranda, the others asleep behind her
	var yaw := 0.12
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; sz.clear()
	if at(0.6, "w1"): _say("Suzu still has his bell.", "", 2.5)
	if at(4.2, "w2"): _say("She asks when he is coming home.")
	sz.at(Vector3(1.75, DECK - 0.31 * 1.5 + 0.05, 2.86), yaw)
	for s in ["L", "R"]: var g := 1.0 if s == "L" else -1.0; sz.b("leg" + s, Vector3(-1.5, 0.1 * g, 0)); sz.b("shin" + s, Vector3(1.35 + 0.06 * sin(tt_ * 1.3 + g), 0, 0))
	var up := sm(4.3, 5.2, tt_); var ring := sin(maxf(0.0, tt_ - 2.0) * 13.0) * exp(-maxf(0.0, tt_ - 2.0) * 1.6) * (1.0 if tt_ > 2.0 else 0.0)
	sz.b("spine", Vector3(0.3, 0, 0.008 * sin(tt_ * 1.7))); sz.b("head", Vector3(lerpf(0.42, -0.2, up), lerpf(0.06, 0.32, up), 0.05))
	sz.b("uarmL", Vector3(-0.95, 0, -0.46)); sz.b("farmL", Vector3(-0.85, 0, -0.14 + ring * 0.12)); sz.b("uarmR", Vector3(-0.95, 0, 0.46)); sz.b("farmR", Vector3(-0.85, 0, 0.14)); sz.b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001)
	if _bell == null: _bell = _loose_bell(); S.add_child(_bell)
	_bell.visible = true; _bell.position = (sz.world("handL") + sz.world("handR")) * 0.5 + Vector3(0, 0.07, 0) + Vector3(sin(yaw), 0, cos(yaw)) * 0.05; _bell.rotation = Vector3(0, yaw, ring * 0.5); _bell.scale = Vector3.ONE * 1.25
	S.face(sz, "sad", 1.0 if fposmod(tt_, 3.1) > 2.98 else 0.0)
	if at(2.0, "ring"): sfx("bell_ring", {"rate": 0.94})
	if not _once.has("gl"):
		_once.gl = true
		if S.lamps.filter(func(L): return L.get("ground")).is_empty():
			for q in [[0.55, DECK, 2.72, 4.0], [-0.35, DECK, 2.6, 0.0], [-1.0, DECK, 2.8, 4.0], [2.55, DECK, 2.6, 4.0], [3.0, 0.0, 3.7, 0.0], [-2.2, DECK, 2.7, 0.0], [-1.7, 0.0, 3.9, 0.0]]:
				var L: Dictionary = S.lamp(Vector3(q[0], q[1] + 0.27, q[2]), 0.36, false, q[3]); L.ground = true; L.power = 0.8
		for L in S.lamps: if L.get("ground"): L.n.visible = true; S.lit(L, true, true)
	var i := 0
	for q in [["boy", "boy", 0.05], ["boy", "b2", -1.75]]:
		var P2: KsStorySet.Puppet = S.person(q[0], q[1]); P2.n.visible = true; P2.clear()
		P2.at(Vector3(q[2], DECK - 0.31 * 1.5 + 0.12, 2.5), 0.5 if i == 0 else 0.1)
		for l in ["L", "R"]: P2.b("leg" + l, Vector3(-2.05, 0, 0)); P2.b("shin" + l, Vector3(1.75, 0, 0)); P2.b("uarm" + l, Vector3(-1.0, 0, 0.3 if l == "R" else -0.3)); P2.b("farm" + l, Vector3(-0.6, 0, 0))
		P2.b("spine", Vector3(0.42, 0, 0)); P2.b("head", Vector3(0.45, 0, 0.12)); S.face(P2, "asleep"); i += 1
	var hd: Vector3 = sz.world("head", Vector3(0, 0.06, 0)); var k := ez(tt_ / 8.0); var az := yaw + lerpf(0.62, 0.42, k); var d := lerpf(3.0, 1.85, k)
	var c: Vector3 = hd + Vector3(0, lerpf(-0.24, -0.1, k), 0)
	shoot(c + Vector3(sin(az) * d, lerpf(0.06, 0.0, k), cos(az) * d), c, 32.0, d * 1.45, 0.06)

# ================================================================================================= 8. he comes home
func _in_home() -> void:
	S.mood("ashdawn", "night", 0.36); S.ridges(false); _homes(false); _all(false)
	for q in CROWD: if S.person(q[0], q[1]).has_meta("lamp"): S.person(q[0], q[1]).get_meta("lamp").n.visible = false
	_lantern.n.visible = false
	if _bell == null: _bell = _loose_bell(); S.add_child(_bell)
	_bell.visible = false
	_make_rams()

func _s_home(tt_: float, _dt: float) -> void:
	tt_ += 1.8; _lag = -1.8   # (they were already on their way when the picture opens)
	var R := Vector2(F.y, -F.x); var yaw := atan2(-F.x, -F.y)
	if at(3.6, "w"): _say("This morning, he did.", "", 4.4)
	if at(0.3, "hr"): _treads = _voice("tread", &"Sfx", -4.4, 1.0); _air("hush")
	S.mist(lerpf(34.0, 84.0, sm(1.8, 7.4, tt_)))   # eyes first; the mist gives up the rest
	var i := 0
	for n: Node3D in _rams:
		var row := i / 8; var u := (i % 8) - 3.5
		var d := 46.0 + row * 7.0 - tt_ * 1.5 + 2.0 * sin(i * 7.7); var p := F * d + R * (u * 3.9 + 1.4 * sin(i * 3.1))
		_ram_at(i, g3(p.x, p.y), yaw + 0.1 * sin(i * 5.0), tt_, 1.6 * sm(1.9 + 0.09 * i, 2.4 + 0.09 * i, tt_)); i += 1
	var go := minf(tt_, 6.4); var m := F * (33.0 - go * 1.75) + R * 0.3; var ph := go * 2.0; var stopd := sm(6.2, 6.6, tt_)
	_mochi.n.visible = true; S.trot(_mochi, ph, 0.75 * (1.0 - stopd)); _mochi.at(g3(m.x, m.y), yaw)
	_mochi.b("head", Vector3(lerpf(0.22, -0.05, stopd), 0, 0.42 * sm(7.0, 7.5, tt_))); _mochi.b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001); _key(_mochi, tt_ * 6.0)
	S.eyes(_mochi, S.RED, 1.7)
	if int(ph) != int(_once.get("st", -1)) and tt_ < 6.3: _once.st = int(ph); sfx("hoof", {"gainK": 0.3 + 0.06 * tt_})
	if at(7.1, "ask"): sfx("bleat", {"rate": 0.74})
	if tt_ > 8.9:   # and she sees that it is him
		var u := tt_ - 8.9; var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; sz.clear(); S.stride(sz, 0.0, 0.0)
		var p := F * 12.4; var y0 := atan2(F.x, F.y); sz.at(g3(p.x, p.y), y0); var fall := sm(1.05, 1.75, u); var sob := sin(u * 15.0) * 0.012 * sm(1.7, 2.1, u)
		for s in ["L", "R"]: var g := 1.0 if s == "L" else -1.0; sz.b("uarm" + s, Vector3(lerpf(-0.72, -0.62, fall), 0, -0.46 * g)); sz.b("farm" + s, Vector3(lerpf(-0.95, -1.1, fall), 0, -0.16 * g))
		sz.b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001); sz.b("spine", Vector3(lerpf(-0.05, 0.10, fall) + sob, 0, 0)); sz.b("head", Vector3(lerpf(-0.06, 0.05, fall) + sob, 0.10, lerpf(0.0, 0.13, sm(0.9, 1.5, u))))
		S.hope(sz, fall, 1.0 if (u > 2.02 and u < 2.16) else 0.0); S.tear(sz, -1.0 if u < 1.95 else (u - 1.95) / 1.15)
		_bell.visible = true; _bell.scale = Vector3.ONE * 1.25; _bell.position = (sz.world("handL") + sz.world("handR")) * 0.5 + Vector3(0, 0.07, 0) + Vector3(F.x, 0, F.y) * 0.05; _bell.rotation = Vector3(0, y0, 0.4 * sin(u * 12.0) * exp(-u * 1.6))
		if at(8.95, "her"): sfx("bell_ring", {"rate": 0.94, "gainK": 0.6})
		var fc: Vector3 = sz.world("head", Vector3(0, 0.05, 0)); var a := y0 + 0.30; var ds := lerpf(1.95, 1.55, ez(u / 3.2))
		shoot(fc + Vector3(sin(a) * ds, -0.04, cos(a) * ds), fc - Vector3(0, lerpf(0.13, 0.08, ez(u / 3.2)), 0), 33.0, 2.6, 0.06); return
	var k := ez(tt_ / 9.0); var e := F * lerpf(15.0, 17.2, k) + R * lerpf(-0.9, -0.2, k); var l := m.lerp(F * 36.0, 0.25 * (1.0 - k))
	shoot(g3(e.x, e.y, lerpf(1.25, 0.85, k)), g3(l.x, l.y, lerpf(1.5, 0.95, k) + 0.08 * ez((tt_ - 6.7) / 1.7)), lerpf(34, 25, k) - 8.0 * ez((tt_ - 6.7) / 1.7))

# ================================================================================================= 9. stand
## where the eight stand round you: to the right, ahead, turned by, size, how high the lantern goes, a tilt, the free arm (upper, lower)
const STAND := [[-1.45, -0.75, 0.35, 1.0, 0.8, 0.05, Vector3(-0.5, 0, 0.35), -0.5], [-1.95, 0.05, 0.2, 0.96, 1.0, 0.0, Vector3(-0.2, 0, -0.1), -0.2], [1.95, -0.6, -0.3, 1.0, 0.55, -0.06, Vector3(-0.8, 0, -0.35), -1.1], [2.45, -1.35, -0.25, 1.1, 1.0, 0.0, Vector3(0.1, 0, 0.12), -0.2],
	[-2.35, -1.5, 0.3, 1.04, 0.6, -0.05, Vector3(-0.9, 0, -0.45), -1.0], [3.3, -0.9, -0.35, 1.0, 0.8, 0.05, Vector3(-0.1, 0, 0.4), -1.2], [-3.0, -0.5, 0.4, 0.94, 0.4, 0.08, Vector3(-0.7, 0, -0.3), -0.9], [2.75, 0.1, -0.3, 0.9, 0.9, 0.0, Vector3(-0.4, 0, 0.2), -0.6]]
const CUT_O := 1.9               # seconds after your lantern is lit: Suzu steps out past you
const CUT_A := 3.1               # .. she rings his bell, and Mochi hears it
const CUT_F := 4.8               # .. her face, while his eyes are gold
const CUT_M := 5.9               # .. his again: the red takes him back
const CUT_D := 7.3               # .. hers: she still holds out the bell
const CUT_B := 8.15              # .. the title, on the theme's highest note (4.14 s into its last piece, which starts with the gold)
const SHE := Vector2(-1.6, 1.7)   # where Suzu goes (to the right, ahead)
const HE := Vector2(-3.75, 3.7)    # .. and where he stops
func _in_stand() -> void:
	_give_lamps()
	_music("", 1.4)
	if is_instance_valid(_treads): var tw := KsAu.fading(create_tween()); tw.tween_property(_treads, "volume_db", -60.0, 1.1)   # nothing but wind, until the first lantern
	S.mood("ashdawn"); _homes(false); _all(false); staff = true
	_lantern.n.visible = true; _lantern.power = 0.9; S.lit(_lantern, false, true)
	S.MOODS_RT["realm"] = _realm_mood(); _bell.visible = false
	_once.len = 99.0

func _realm_mood() -> Dictionary:
	var r: Dictionary = World.region
	return {"top": r.sky.zenith, "hor": r.fog.color, "sun": r.sky.sun, "dir": r.sky.sunDir, "night": 0.0, "ember": 0.0, "sunc": r.light.sun, "suni": r.light.sunI, "hs": r.light.hemiSky, "hg": r.light.hemiGround, "hi": r.light.hemiI, "env": 1.0, "sat": 1.0, "fog": r.fog.color, "near": r.fog.near, "far": r.fog.far, "ridge": "#ffffff"}

func _s_stand(tt_: float, dt: float) -> void:
	var R := Vector2(F.y, -F.x); var yaw := atan2(F.x, F.y); var C := Nb.node("Captain")
	var me := Vector3(C.x, C.y, C.z) if C and C.rig else g3(F.x * 15.0, F.y * 15.0)
	if tt_ > 0.7 and hold < 1.0:
		if _ask(dt, "raise your lantern", true, 1.0 / 1.5): _once.lit = tt_; _once.len = tt_ + CUT_B + 4.4; sfx("lamp", {"gainK": 1.5}); Nb.do("Sfx", "ambience", [str(World.region.get("ambience", ""))])
	else: _ask_out(dt)
	var li: float = tt_ - _once.lit if _once.has("lit") else -1.0
	var up := ez(hold)
	if li > CUT_B - 4.14 and at(0, "score"): _music("stand", 0.4)
	P = _pose({"h": [-0.4, 1.02, 0.2], "b": [0.02, 1.0, 0.05], "e": [0, 0, 1], "free": [lerpf(0.34, 0.36, up), lerpf(0.8, 1.72, up), lerpf(0.2, 0.42, up)], "L": 0.0, "lt": 0.16, "rt": -0.14, "lk": 0.05, "rk": 0.1, "la": 0.08, "ra": 0.08, "spYaw": 0.1 * up, "headPitch": lerpf(0.34, -0.06, up), "spPitch": lerpf(0.08, -0.03, up)})
	cap(me, yaw, P); _in_hand(_lantern)
	_lantern.want = up * (1.0 if li < 0 else 1.0); _lantern.on = _lantern.want
	# the others behind him, in a huddle round their neighbours; they light theirs from his
	var i := 0
	for q in CROWD:
		var W: Array = STAND[i]; var P2: KsStorySet.Puppet = S.person(q[0], q[1]); P2.n.visible = true; P2.clear(); var o: Vector2 = F * W[1] + R * (W[0] - ((1.7 if li >= CUT_B else 0.95) if W[0] < 0.0 and li >= CUT_A else 0.0)); var on := sm(0.3 + i * 0.14, 0.9 + i * 0.14, li)
		var p: Vector2 = Vector2(me.x, me.z) + o; S.stride(P2, 0.0, 0.0); P2.scl = KsStorySet.SCL * W[3]; P2.at(g3(p.x, p.y), yaw + W[2] * (1.0 - 0.6 * on)); S.face(P2, "calm" if on > 0.6 else "sad"); P2.b("mouthA", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001)
		P2.b("spine", Vector3(lerpf(0.16, -0.02, on) + 0.01 * sin(tt_ * 1.6 + i), 0, W[5])); P2.b("head", Vector3(lerpf(0.3, -0.1, on), -0.5 * W[2] * (1.0 - on), W[5])); P2.b("uarmL", W[6]); P2.b("farmL", Vector3(W[7], 0, 0)); _carry(P2, 0.6 * W[4] * on)
		var L: Dictionary = P2.get_meta("lamp"); L.power = 0.55; S.lit(L, li > 0.35 + i * 0.14, true)
		if li > 0.35 + i * 0.14 and at(0, "p%d" % i): sfx("lamp", {"rate": 1.0 + i * 0.06, "gainK": 0.8})
		i += 1
	# Suzu, close against your leg; then (cut) out in front of all of you, ringing his bell; then (cut, on the title) all of it
	var sz: KsStorySet.Puppet = S.person("suzu"); sz.n.visible = true; sz.clear(); var out := 1.0 if li >= CUT_A else 0.0; var go2 := sm(CUT_O - 0.1, CUT_A + 0.1, li); var wk := 1.0 if li > CUT_O and li < CUT_A else 0.0; S.stride(sz, go2 * 5.0, 0.8 * wk); var s2 := Vector2(me.x, me.z) + (R * SHE.x + F * SHE.y if out > 0.0 else R * lerpf(1.0, 0.25, go2) + F * lerpf(0.45, 2.7, go2))
	var rt := li - CUT_A - 0.25; var ring := sin(maxf(0.0, rt) * 16.0) * exp(-maxf(0.0, rt) * 1.8); var give := out
	sz.at(g3(s2.x, s2.y), yaw - 0.65 * give); var toyou := sm(0.1, 0.6, up) * (1.0 - sm(1.0, 1.7, li))   # her eyes: out there; up to your light; out there again
	var fu := li - CUT_F; var fd := li - CUT_D; var hers := (li >= CUT_F and li < CUT_M) or (li >= CUT_D and li < CUT_B)
	S.hope(sz, 0.5 - 0.3 * sm(0.2, 1.0, li) if fu < 0.0 else (lerpf(0.42, 0.0, sm(0.1, 0.55, fu)) if fd < 0.0 else lerpf(0.1, 1.0, sm(-0.1, 0.4, fd))), 1.0 if fu > 0.04 and fu < 0.13 else 0.0); S.tear(sz, (0.12 if fd < 0.0 else 0.2 + 0.5 * fd) if hers else -1.0)
	sz.b("head", Vector3(lerpf(0.04, -0.34, toyou) - 0.06 * give - 0.05 * sm(0.1, 0.5, fu) + 0.07 * sm(0.0, 0.5, fd), 0.7 * toyou, 0.10 * sm(0.1, 0.6, fu))); sz.b("spine", Vector3(-0.05 * sm(0.2, 0.7, fu), 0, 0), Vector3(0, 0.006 * sin(clampf(fu / 0.7, 0.0, 1.0) * PI), 0))
	sz.b("uarmL", Vector3((lerpf(-0.7, -1.52, maxf(give, 0.75 * go2)) if not hers else -1.3 + 0.03 * sin(tt_ * 23.0) * sm(0.1, 0.5, fd)), 0, lerpf(0.35, 0.1, give) + 0.25 * ring)); sz.b("farmL", Vector3(-0.35 * (1.0 - give), 0, 0)); sz.b("uarmR", Vector3(-1.0, 0, 0.4)); sz.b("farmR", Vector3(-1.2, 0, 0)); sz.b("bell", Vector3(1.4, 0, ring), Vector3.ZERO, Vector3.ONE * (1.5 if not hers else 1.1))
	if rt > 0.0 and at(0, "call"): sfx("bell_ring", {"rate": 0.94})
	if li < CUT_B: S.mood("ashdawn", "night", 0.62 - 0.2 * sm(0.3, 1.5, li) - 0.3 * sm(CUT_A, CUT_B, li)); S.ridges(false)   # dark enough for nine lanterns to matter
	else: S.mood("ashdawn", "sunrise", sm(CUT_B - 0.5, CUT_B + 4.2, li))
	var gl := g3(me.x + F.x * 2.6, me.z + F.y * 2.6, 1.5); _fill(gl, 1.0 + 0.3 * sm(0.2, 1.4, li), 9.0)
	if li >= CUT_O: _fill(gl + Vector3(F.x * 1.5, 0.9, F.y * 1.5), 0.6, 8.0)
	if li >= CUT_A: _fill(g3(me.x + R.x * (HE.x + 0.9) + F.x * (HE.y - 1.2), me.z + R.y * (HE.x + 0.9) + F.y * (HE.y - 1.2), 1.7), 1.0, 5.0)
	if li >= 0.0: S.mist(lerpf(78.0, 105.0, sm(CUT_B - 1.0, CUT_B + 3.0, li)))
	if li > CUT_B and at(0, "title"): _show_title()
	# they are still coming: he leads them, out there
	if li > 0.6 and _rams.size():
		var n := 0
		for row in 2:
			for c in 11:
				var p := F * (37.5 + row * 6.0 + 1.6 * sin(n * 7.7) - li * 1.0) + R * ((c - 5.0) * 4.1 + 1.3 * sin(n * 3.1)); _ram_at(n, g3(p.x, p.y), yaw + PI + 0.08 * sin(n * 5.0), li, 1.6); n += 1
		# Mochi, ahead of them all. At her bell he stops; one ear turns, and for a moment his eyes are gold
		var go := minf(li, CUT_A + 0.4); var m := Vector2(me.x, me.z) + F * (HE.y + (CUT_A + 0.4 - go) * 1.1) + R * HE.x; var gb0 := li - CUT_M - 0.3; var hear := sm(CUT_A + 0.45, CUT_A + 0.75, li); var st := 1.0 - hear
		var near := ez((li - CUT_B - 0.9) / 0.9); m += (Vector2(me.x, me.z) + F * SHE.y + R * SHE.x - m) * 0.22 * near
		_mochi.n.visible = true; S.trot(_mochi, go * 1.9 + near * 2.0, 0.7 * maxf(st, sin(near * PI))); _mochi.at(g3(m.x, m.y), yaw + PI - 0.5 * hear); _mochi.b("bell", Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.001); _key(_mochi, go * 6.0)
		_mochi.b("head", Vector3(lerpf(0.2, -0.08, hear), 0, 0.36 * sm(CUT_A + 0.7, CUT_A + 1.05, li) * (1.0 - sm(0.3, 0.42, gb0)))); _mochi.b("earL", Vector3(0, 0, 0.65 * hear * (1.0 - 1.4 * sm(0.3, 0.4, gb0)) + 0.3 * sin(clampf((li - CUT_A - 0.5) / 0.4, 0, 1) * TAU)))
		var gq := li - CUT_A - 0.75; var gb := li - CUT_M - 0.3; var gold := gq > 0.0 and gb < 0.16 and not (gq > 0.08 and gq < 0.15) and not (gb > 0.0 and gb < 0.08)   # one flutter, then gold, and held; until it stutters
		var again := li - CUT_B - 2.5; if again > 0.0 and again < 0.42 and not (again > 0.1 and again < 0.17): gold = true
		S.eyes(_mochi, S.GOLD if gold else S.RED, 1.7 if gold or gq < 0.0 else (1.9 * sm(0.34, 0.42, gb) if gb > 0.0 else 0.0))
		if gb > 0.0 and at(0, "lost"): sfx("grind")
		if gq > 0.0 and at(0, "gold"): sfx("box_05", {"gainK": 0.6})
	# in front of you all while you lift it; at her shoulder, looking at him; behind you, looking out where you look, and slowly in
	var k := ez(tt_ / 5.5); var c := me + Vector3(0, lerpf(1.25, 1.42, k), 0)
	if li < CUT_O:
		var az := yaw + lerpf(0.34, 0.16, k); var d := lerpf(5.35, 5.6, k); shoot(c + Vector3(sin(az) * d, -0.55, cos(az) * d), c, 42.0)
	elif li < CUT_A:   # past your lantern, on her own
		var q := (li - CUT_O) / (CUT_A - CUT_O); var a2 := yaw - 0.32; var hs: Vector3 = sz.world("head"); var m2 := Vector3(me.x, 0, me.z); m2.y = hs.y
		shoot(g3(me.x + sin(a2) * 6.1, me.z + cos(a2) * 6.1, 0.95), hs.lerp(m2, 0.25) + Vector3(0, 0.36, 0), lerpf(36.0, 33.5, q))
	elif hers:
		var fc: Vector3 = sz.world("head", Vector3(0, 0.05, 0)); var a3 := yaw - 0.65 + 0.42; var q := (li - CUT_F) / (CUT_B - CUT_F); var ds := lerpf(1.75, 1.4, q)
		shoot(fc + Vector3(sin(a3) * ds, -0.05, cos(a3) * ds), fc - Vector3(0, 0.07, 0), 33.0, 2.4, 0.06); _fill(fc + Vector3(sin(a3 + 0.7) * 1.3, 0.5, cos(a3 + 0.7) * 1.3), 0.9, 3.5)
	elif li < CUT_B:
		var hm: Vector3 = _mochi.world("head", Vector3(0, 0.0, 0.05)); var hs: Vector3 = sz.world("head", Vector3(0, 0.05, 0)); var to := hm - hs; to.y = 0.0; to = to.normalized(); var sd := Vector3(to.z, 0, -to.x); var q := ez((li - CUT_A) / 1.5) + 0.25 * sm(CUT_M, CUT_D, li)
		shoot(hs - to * lerpf(1.1, 0.75, q) + sd * 0.8 + Vector3(0, 0.26, 0), hm + sd * lerpf(-0.2, -0.02, q) - Vector3(0, lerpf(0.14, 0.02, q), 0), lerpf(29.0, 15.0, q))
	else:
		var k3 := ez((li - CUT_B) / 5.0); var az := yaw + 0.12 - (PI + 0.28); var d := 7.1 - 1.6 * k3; c = me + Vector3(0, 1.75, 0)
		shoot(c + Vector3(sin(az) * d, 0.35, cos(az) * d), c + Vector3(F.x, 0.1, F.y) * 9.0 - Vector3(R.x, 0.0, R.y) * 0.9 * k3, lerpf(41.0, 37.0, k3))
	if _title and _len() - tt_ < 0.6: _title.modulate.a = move_toward(_title.modulate.a, 0.0, dt * 2.2)
	if _len() - tt_ < 0.45: _fade_to = 1.0; _fade_v = 2.6

func _show_title() -> void:
	_title = Kit.vbox(2); _title.set_anchors_preset(Control.PRESET_FULL_RECT); _title.alignment = BoxContainer.ALIGNMENT_BEGIN; _title.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ui.add_child(_title)
	var pad := Control.new(); pad.custom_minimum_size = Vector2(0, _ui.size.y * 0.15); _title.add_child(pad)
	for q in [["CLOCKWORK SIEGE", 92, Color("#2a1410")], ["Nine lanterns left. Keep them lit.", 42, Color("#2a1410")]]:
		if q[1] < 60:
			var key := TitleKey.new(); key.custom_minimum_size = Vector2(0, 34); key.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _title.add_child(key); key.modulate.a = 0.0
			var tk := key.create_tween(); tk.tween_interval(0.7); tk.tween_property(key, "modulate:a", 1.0, 0.8)
		var l := Kit.label(q[0], q[1], q[2], Kit.serif_b if q[1] > 50 and Kit.serif_b else Kit.serif); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_color_override("font_shadow_color", Color(1.0, 0.95, 0.85, 0.35)); l.add_theme_constant_override("shadow_offset_y", 0); l.add_theme_constant_override("shadow_outline_size", 10 if q[1] > 50 else 6)
		_title.add_child(l); l.modulate.a = 0.0
		var tw := l.create_tween(); tw.tween_interval(0.0 if q[1] > 50 else 1.5); tw.tween_property(l, "modulate:a", 1.0, 0.5 if q[1] > 50 else 1.0)

## under the title: his key, lying between two fine lines
class TitleKey extends Control:
	func _draw() -> void:
		var o := size / 2.0; var c := Color("#8a2c14")
		for s in [-1.0, 1.0]:
			draw_line(o + Vector2(s * 44.0, 0), o + Vector2(s * 210.0, 0), Color(c, 0.75), 2.0, true)
			draw_arc(o + Vector2(-13.0, s * 7.0), 6.5, 0, TAU, 24, c, 3.0, true)
		draw_line(o + Vector2(-10, 0), o + Vector2(24, 0), c, 4.0, true); draw_line(o + Vector2(22, -5), o + Vector2(22, 5), c, 3.0, true)

## the prompt, in the lower bar: a key in a ring that fills while you hold, and what to hold
class StoryRing extends Control:
	var k := 0.0; var label := ""; var down := false; var dead := false
	func _draw() -> void:
		var f: Font = Kit.serif if Kit.serif else ThemeDB.fallback_font; var col := Color("#d05040") if dead else Kit.GOLD2; var r := 31.0 if not down else 28.0
		var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x; var o := Vector2(-(w + 88.0) / 2.0 + 31.0, 0)
		draw_arc(o, r, 0, TAU, 64, Color(col, 0.3), 5.0, true)
		if k > 0.0: draw_arc(o, r, -PI / 2, -PI / 2 + TAU * k * (-1.0 if dead else 1.0), 64, col, 6.0, true)
		draw_set_transform(o, sin(k * TAU * 3.5) * 0.5)   # a winding key: two loops on a stem
		for s in [-1.0, 1.0]: draw_arc(Vector2(s * 7.5, -6.0), 6.5, 0, TAU, 24, col, 3.0, true)
		draw_line(Vector2(0, -4), Vector2(0, 16), col, 4.0, true); draw_line(Vector2(-4.5, 14), Vector2(4.5, 14), col, 3.0, true)
		draw_set_transform(Vector2.ZERO, 0.0)
		draw_string(f, Vector2(o.x + 57.0, 11), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#e09a88") if dead else Kit.PAPER)
