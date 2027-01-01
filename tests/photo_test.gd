extends SceneTree
## The photo mode (scripts/game/photo.gd): opened by the real button from a paused battle, flown with real keys; nothing of the battle changes, and all is as before afterwards.
##   godot --headless --fixed-fps 60 --path . --script tests/photo_test.gd
var bad := 0
func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "BAD   ") + what); if not c: bad += 1
func fr(n: int) -> void:
	for i in n: await process_frame
func key(k: int, n := 1) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); await fr(n if d else 1)
func wheel(b: int) -> void:
	for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = d; Input.parse_input_event(e); await process_frame

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; await fr(5)
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain"); var UI: Node = root.get_node("UI"); var K: Node = root.get_node("Cam"); var W: Node = root.get_node("World"); var E: Node = root.get_node("Enemies"); var H: Node = root.get_node("Hud")
	var S: Node = root.get_node("Save"); S.data.story = {"intro": 99}; S.data.unlocked = 12; S.data.capXp = 9000; var P: Node = G.photo
	ok(not P.allowed(), "not at the title")
	for mi in [0, 10]:
		UI.start_battle(mi, null); await fr(20); for i in 400: if G._loading_up(): await process_frame
		B.wave = 8; B.state = "wave"; for i in 20: E.spawn("kohitsuji", B.paths[0], 10.0 + i, 0.0, {})
		await fr(60); await key(KEY_ESCAPE); ok(UI.mode == "pause", "the pause menu")
		var x0: Transform3D = K.camera.global_transform; var f0: float = K.camera.fov; var h0: float = W.day.hour; var foes: Array = E.list.map(func(e): return [e.s, e.hp]); var t0: float = B.total_time; var me := Vector3(C.x, C.y, C.z)
		var bt: Array = UI.find_children("*", "Button", true, false).filter(func(b): return "Photo" in b.text); ok(bt.size() == 1, "its button"); bt[0].pressed.emit(); await fr(3)
		ok(P.on and paused and UI.mode == "photo" and not H.root.visible, "open, time stands still")
		await key(KEY_W, 60); ok(K.camera.global_position.distance_to(x0.origin) > 4.0, "W flies (%.1f m)" % K.camera.global_position.distance_to(x0.origin))
		await key(KEY_Q, 400); var p: Vector3 = K.camera.global_position; ok(p.y > W.height(p.x, p.z) + 0.3, "Q stops over the ground (%.2f m)" % (p.y - W.height(p.x, p.z)))
		await key(KEY_E, 900); await key(KEY_D, 900); p = K.camera.global_position; ok(p.y <= P.HIGH + 0.01 and Vector2(p.x, p.z).length() <= P.FAR + 0.1, "never out of the realm (%.0f m out, %.0f high)" % [Vector2(p.x, p.z).length(), p.y])
		for i in 60: await wheel(MOUSE_BUTTON_WHEEL_UP)
		ok(K.camera.fov >= P.LENS[0] - 0.01 and K.camera.fov < 20.0, "zoom in (%.0f)" % K.camera.fov)
		await key(KEY_RIGHT, 200); ok(W.day.hour > h0 + 10.0, "the sun goes down (hour %.0f)" % W.day.hour)
		for i in 5: await key(KEY_F); await key(KEY_B)
		await key(KEY_Z, 20); await key(KEY_H); await key(KEY_H); await key(KEY_SPACE); await key(KEY_TAB); await key(KEY_U); await key(KEY_P); await key(KEY_N); ok(P.on and UI.mode == "photo" and paused, "no other key does anything")
		await wheel(MOUSE_BUTTON_LEFT); await fr(5); await key(KEY_ENTER); await fr(5); ok(FileAccess.file_exists(P.last_path), "a picture: " + P.last_path); if P.last_path != "": DirAccess.remove_absolute(P.last_path)
		await key(KEY_ESCAPE); await fr(3)
		ok(not P.on and UI.mode == "pause" and paused and K.camera.global_transform.is_equal_approx(x0) and is_equal_approx(K.camera.fov, f0) and K.camera.attributes == null and absf(W.day.hour - h0) < 0.01, "back in the pause menu, the view and the hour as they were (%.1f)" % W.day.hour)
		ok(E.list.map(func(e): return [e.s, e.hp]) == foes and B.total_time == t0 and me == Vector3(C.x, C.y, C.z), "nothing of the battle moved")
		await key(KEY_ESCAPE); await fr(5); ok(not paused and H.root.visible and UI.mode == "none" and C.ctl, "and on it goes")
		# left from the middle of it
		await key(KEY_ESCAPE); P.open(); await fr(5); G.to_title(); await fr(10); ok(not P.on and not P.visible and not K.photo, "to the title out of it")
	print("PHOTO ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(1 if bad else 0)
