extends SceneTree
## A player who presses anything: random keys, clicks on random buttons (real mouse events, so focus and routing count), wheel and mouse moves, over
## the title, every menu, every mode and the battle, with the whole engine watched for errors and the screen for places nobody can leave.
##   HOME=$(mktemp -d) godot --headless --fixed-fps 60 --path . --script tests/key_monkey.gd -- [--from=title|N realm|dev] [--wave=8] [--lv=20] [--seed=1] [--secs=50 real]
## Prints each kind of error once with the last things pressed, then MONKEY CLEAN / FOUND.
class Ears extends Logger:
	var errs := {}; var fresh := []; var m := Mutex.new()
	func _log_error(_fn: String, file: String, line: int, code: String, why: String, _ed: bool, type: int, bt: Array[ScriptBacktrace]) -> void:
		var at := "%s:%d" % [file, line]
		for b in bt:
			if b.get_frame_count() > 0:
				at = ""
				for i in mini(3, b.get_frame_count()): at += "%s:%d < " % [b.get_frame_file(i).get_file(), b.get_frame_line(i)]
				break
		var k := "%s %s  %s" % [["ERROR", "WARNING", "SCRIPT", "SHADER"][type], at, why if why != "" else code]
		m.lock()
		if not errs.has(k): fresh.append(k)
		errs[k] = int(errs.get(k, 0)) + 1; m.unlock()

var U: Node; var B: Node; var C: Node; var G: Node; var H: Node; var S: Node; var W: Node; var P: Node; var L: Node
var R := RandomNumberGenerator.new()
var log_: Array = []; var found := {}; var n_do := 0
const KEYS := [KEY_ESCAPE, KEY_ESCAPE, KEY_E, KEY_E, KEY_F, KEY_U, KEY_I, KEY_O, KEY_Q, KEY_R, KEY_P, KEY_G, KEY_V, KEY_X, KEY_Z, KEY_C, KEY_H, KEY_K, KEY_L, KEY_M, KEY_N, KEY_T, KEY_J, KEY_B, KEY_Y, KEY_TAB,
	KEY_SPACE, KEY_ENTER, KEY_1, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_SHIFT, KEY_CTRL, KEY_BACKSPACE, KEY_QUOTELEFT, KEY_W, KEY_A, KEY_S, KEY_D, KEY_LEFT, KEY_UP, KEY_F1, KEY_DELETE]
const NEVER := ["quit to desktop", "exit game", "leave the game", "quit game"]

func note(s: String) -> void: log_.append("%d:%s" % [n_do, s]); log_ = log_.slice(-16)
func flag(k: String, more := "") -> void:
	if found.has(k): found[k] += 1; return
	found[k] = 1; print("FOUND ", k, "\n      ", more, "\n      state ", where(), "\n      after ", " | ".join(log_))
func where() -> String:
	return "ui %s choice %s pause %s paused %s battle %s/%s w%d attract %s cap %s ctl %s castle %s in %s story %s" % [U.mode, U.choice_open, U.pause_open, paused, B.active, B.state, B.wave, B.attract, C.mode, C.ctl, C.in_castle(), P.active != null, G.story.on]
func fr(n := 2) -> void: for i in n: await process_frame
func key(k: int, hold := 3) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = k as Key; e.physical_keycode = k as Key; e.pressed = down
		if down and k >= 32 and k < 127: e.unicode = k
		Input.parse_input_event(e); await fr(hold if down else 1)
func mouse(b: int, at: Vector2, hold := 3) -> void:
	var m := InputEventMouseMotion.new(); m.position = at; m.global_position = at; m.relative = Vector2(R.randf_range(-60, 60), R.randf_range(-20, 20)); Input.parse_input_event(m); await fr(1)
	for down in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = b as MouseButton; e.pressed = down; e.position = at; e.global_position = at; Input.parse_input_event(e); await fr(hold if down else 1)
func txt(b: Node) -> String:
	var s: String = b.text if b is Button else ""
	for q in b.find_children("*", "", true, false):
		if q is Label: s += " " + q.text
		elif q is RichTextLabel: s += " " + q.get_parsed_text()
	return s.strip_edges().replace("\n", " ").left(40)
func buttons() -> Array:
	return root.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and b.get_global_rect().size.x > 4)
func mid(c: Control) -> Vector2: return root.get_screen_transform() * (c.get_global_transform_with_canvas() * (c.size / 2))

func _init() -> void:
	var ears := Ears.new(); OS.add_logger(ears)
	await process_frame
	var o := {"from": "title", "wave": "8", "lv": "20", "seed": "1", "secs": "50"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	R.seed = int(o.seed); seed(int(o.seed)); root.size = Vector2i(1920, 1080)
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	U = root.get_node("UI"); B = root.get_node("Battle"); C = root.get_node("Captain"); G = root.get_node("Game"); H = root.get_node("Hud"); S = root.get_node("Save"); W = root.get_node("World"); P = root.get_node("Possess"); L = root.get_node("Loot")
	await fr(20)
	S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}; S.data.unlocked = 12
	for k in ["intros", "tips"]: S.settings()[k] = R.randf() < 0.3
	var A: Node = root.get_node("Arms"); A.S()
	for l in ["blade", "hammer", "axe", "bow", "sling", "spear"]: S.data.arms.got[l] = 1; S.data.arms.lv[l] = maxi(1, int(o.lv) / 2)
	if R.randf() < 0.7:   # realms won: Boss Run and the trials are open
		for m in U.MAPS: S.data.maps[m.id] = {"won": true, "best": 50}
	S.data.capXp = 0.0
	for l in range(1, int(o.lv)): S.data.capXp += C.cap_lv_need(l)
	if o.from == "dev": G.dev_enter(R.randi() % 12)
	elif o.from.is_valid_int():
		S.data.castle = root.get_node("Castle").expected_castle(int(o.from) - 1, false)
		G.start_battle(int(o.from) - 1); await fr(4)
		if int(o.wave) > 1: B.wave = int(o.wave) - 1
		L.gold += 5000.0; B.rights = 6
	else: U.title()
	await fr(20)
	var t0 := Time.get_ticks_msec(); var stuck := 0; var kinds := {}
	while Time.get_ticks_msec() - t0 < int(o.secs) * 1000:
		n_do += 1
		var bs := buttons(); var r := R.randf()
		kinds[U.mode + ("+choice" if U.choice_open else "")] = int(kinds.get(U.mode + ("+choice" if U.choice_open else ""), 0)) + 1
		if U.mode == "none" and not U.choice_open and B.active and not B.attract: r = R.randf_range(0.0, 1.0) if R.randf() < 0.15 else R.randf_range(0.5, 1.0)   # (in a battle mostly play, not buttons)
		if bs.size() and r < 0.5:
			var b: Control = bs[R.randi() % bs.size()]; var s := txt(b)
			if NEVER.any(func(w): return s.to_lower().contains(w)): continue
			note("click '%s'" % s)
			await mouse(1, mid(b), R.randi_range(2, 5))
		elif r < 0.85:
			var k: int = KEYS[R.randi() % KEYS.size()]; note(OS.get_keycode_string(k)); await key(k, R.randi_range(1, 20))
		elif r < 0.95: note("mouse"); await mouse([1, 1, 2, 4, 5, 3][R.randi() % 6], Vector2(R.randf() * root.size.x, R.randf() * root.size.y), R.randi_range(1, 30))
		else: note("wait"); await fr(R.randi_range(10, 90))
		if B.active and R.randf() < 0.3: B.gate = maxf(B.gate, B.gate_max * 0.5) if R.randf() < 0.97 else B.gate
		ears.m.lock(); var fresh: Array = ears.fresh.duplicate(); ears.fresh.clear(); ears.m.unlock()
		for k in fresh:
			if not ("size from the Multimesh" in k or "ENet" in k or "KsNetLink" in k): flag(k)   # (headless has no MultiMesh buffers; several copies share one port)
		if is_nan(C.x) or is_nan(C.y) or is_nan(C.z): flag("captain lost")
		# nothing to press and nothing that moves: a place nobody can leave
		if n_do % 25 == 0:
			for i in 8:
				if U.mode == "none" and not U.choice_open: break
				note("esc!"); await key(KEY_ESCAPE)
				await fr(6)
			var dead: bool = buttons().is_empty() and (paused or not B.active or B.attract or (U.mode != "none")) and not G.story.on and not G._loading_up()
			stuck = stuck + 1 if dead else 0
			if stuck >= 3: flag("nobody can leave", ""); stuck = 0; U.title()
		if n_do % 40 == 0:
			var view := root.get_visible_rect().grow(2.0)
			for b in buttons():
				var p: Node = b; var scr := false
				while p: scr = scr or p is ScrollContainer; p = p.get_parent()
				if not scr and not view.encloses(b.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, b.size)): flag("button off the screen: " + txt(b), str(b.get_global_rect()))
	print("MONKEY %s: from %s seed %s, %d presses, screens %s" % ["CLEAN" if found.is_empty() else "FOUND %d" % found.size(), o.from, o.seed, n_do, kinds])
	quit(0 if found.is_empty() else 1)
