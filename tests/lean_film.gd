extends SceneTree
## An automaton runs a tree down, as he sees it himself.  HOME=/tmp/h xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/lean_film.gd -- --map=0 --kind=pine --out=DIR --every=12
func _init() -> void:
	var o := {"map": "0", "kind": "pine", "out": "shots/lean", "every": "12", "auto": "minigun"}
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame; root.size = Vector2i(960, 540); DirAccess.make_dir_recursive_absolute(o.out)
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.disable_3d = true
	for i in 5: await process_frame
	var G: Node = root.get_node("Game"); var C: Node = root.get_node("Captain"); var S: Node = root.get_node("Save"); var W: Node = root.get_node("World"); S.data.story = {"intro": 99}; S.settings().intros = false; S.data.unlocked = 12
	root.get_node("UI").start_battle(int(o.map), null); for i in 400: if i < 20 or G._loading_up(): await process_frame
	C.set_pilot(o.auto, 3); for i in 20: await process_frame
	var T: Dictionary = W.fell.trees.filter(func(t): return t.kind == o.kind and W.fell.trees.all(func(q): return q == t or q.at.distance_to(t.at) > 2.6))[0]
	var w := Vector2(T.at.x, T.at.z).normalized(); C.x = T.at.x - w.x * 6.0; C.z = T.at.z - w.y * 6.0; C.y = C.floor_at(C.x, C.z); C.yaw = atan2(w.x, w.y); C.cam_yaw = C.yaw; for i in 30: await process_frame
	Input.action_press("cap_forward")
	for i in 132:
		if i == 60: Input.action_release("cap_forward")
		if i % int(o.every) == 0 and i >= 24: root.disable_3d = false; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [o.out, i], 0.92); root.disable_3d = true
		else: await process_frame
	print("LEAN FILM, down ", not T.up); quit()
