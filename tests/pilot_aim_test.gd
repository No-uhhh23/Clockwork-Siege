extends SceneTree
## He leads a squad as each ranged automaton in a real battle, aims (right button) at a foe 12 m off and fires: the view must be down the sights, the
## foe under the crosshair, and the shots must hurt it. Leaving the automaton in mid-aim must give him his own body back.
##   godot --headless --fixed-fps 20 --path . --script tests/pilot_aim_test.gd [-- --only=bow,rail]   (keep --fixed-fps: without it the frames are so short that slow shots never land)
##   Pictures: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver vulkan --audio-driver Dummy --fixed-fps 20 --path . --script tests/pilot_aim_test.gd -- --out=/tmp/shots

func btn(b: int, on: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = on; e.position = Vector2(480, 270); Input.parse_input_event(e)

func _init() -> void:
	await process_frame
	var o := {"only": "musket,sniper,rail,minigun,rocket,bow,shuriken,spirit,fire,storm,void", "out": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); if kv.size() == 2: o[kv[0]] = kv[1]
	root.size = Vector2i(960, 540)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var P := root.get_node("Possess"); var W := root.get_node("World"); var C := root.get_node("Captain"); var E := root.get_node("Enemies")
	for i in 10: await process_frame
	G.dev_enter(0)
	for i in 20: await process_frame
	var pl = W.plots[0]; pl.open = true
	P.enter(G.raise_tower(pl, "heisha", true))
	for i in 10: paused = false; await process_frame
	var bad := []
	if o.out != "": DirAccess.make_dir_recursive_absolute(o.out)
	for a: String in o.only.split(","):
		C.set_pilot(a, 2); E.list.clear(); G.dev.spawn("inu")
		var e = E.list[0]; e.hp = 1e7   # before a frame passes: a shot left from the last weapon could kill it
		await process_frame
		btn(MOUSE_BUTTON_RIGHT, true); var on := 0; var ring := 0
		for i in 44:
			paused = false; C.hp = C.hp_max; C.pilot.hp = C.pilot.hp_max; e.stun_t = 9.0; e.kb_v = 0.0
			C.x = e.x + 11.0; C.z = e.z + 4.0; C.y = C.ground_y(C.x, C.z)
			var d: Vector3 = Vector3(e.x, e.y + 0.7, e.z) - C.camera.global_position
			C.cam_yaw = atan2(d.x, d.z); C.cam_pitch = asin(d.normalized().y)
			if i == 18: btn(MOUSE_BUTTON_LEFT, true)
			await process_frame
			if i > 12: on += 1 if C.pa.aim_at().e == e else 0; ring += 1
			if i == 16 and o.out != "":
				await RenderingServer.frame_post_draw
				await process_frame
				root.get_texture().get_image().save_png("%s/%s.png" % [o.out, a])
		var dealt: float = 1e7 - e.hp
		print("PILOT AIM %-9s aimed %.2f, on the foe %d of %d frames, dealt %.1f" % [a, C.pa.aimK, on, ring, dealt])
		if C.pa.aimK < 0.9 or on < ring * 0.6 or dealt <= 0.0: bad.append(a)
		btn(MOUSE_BUTTON_LEFT, false); btn(MOUSE_BUTTON_RIGHT, false)
		for i in 3: await process_frame
	btn(MOUSE_BUTTON_RIGHT, true)
	for i in 6: await process_frame
	P.exit("foot"); btn(MOUSE_BUTTON_RIGHT, false)
	for i in 8: await process_frame
	if C.pilot != null or not C.rig.g.visible: bad.append("leaving")
	print("PILOT AIM %s %s" % ["PASS" if bad.is_empty() else "FAIL", bad]); quit()
