extends SceneTree
## Bad weather in a real battle (scripts/world/weather.gd), from behind him: foes, splashes, lightning.
##   HOME=/tmp/h xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/rain_film.gd -- --map=0 --wave=14 --every=20 --secs=2 --out=DIR [--storm=1] [--flash=1]
func _init() -> void:
	var o := {"map": "0", "wave": "14", "every": "20", "secs": "2", "out": "shots/rain", "size": "1280x720", "storm": "1", "flash": "0", "quality": "high"}
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1])); DirAccess.make_dir_recursive_absolute(o.out)
	root.get_node("Save").settings().quality = o.quality; root.get_node("Perf").apply_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.disable_3d = true
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain"); var W: Node = root.get_node("World"); var E: Node = root.get_node("Enemies")
	for i in 5: await process_frame
	var S: Dictionary = root.get_node("Save").data; S.get_or_add("story", {}).intro = 99; S.unlocked = 12; S.capXp = 200000; root.get_node("Save").settings().intros = false
	root.get_node("UI").start_battle(int(o.map), null); for i in 400: if i < 20 or G._loading_up(): await process_frame
	B.wave = int(o.wave); B.state = "wave"; for i in 50: E.spawn("kohitsuji", B.paths[0], B.paths[0].L * 0.55 + i * 0.45, ((i % 5) - 2) * 1.1, {"hp_mul": 6.0})
	for i in 20: await process_frame
	var f: Object = E.list[40]; var d := Vector2(-f.x, -f.z).normalized(); C.x = f.x + d.x * 12.0; C.z = f.z + d.y * 12.0; C.y = C.floor_at(C.x, C.z); C.cam_yaw = atan2(-d.x, -d.y); C.yaw = C.cam_yaw; G.resume_control()
	W.wx.force = float(o.storm); W.wx.k = W.wx.force; W.wx._bolt = 99.0; for i in 40: await process_frame
	var n := int(float(o.secs) * 60.0); W.wx._bolt = float(o.every) * 2.0 / 60.0 - 0.05 if o.flash == "1" else 99.0
	for i in n:
		if i % 30 == 5: C.start_cut(true, C.yaw)
		if i % int(o.every) == 0: root.disable_3d = false; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [o.out, i], 0.92); root.disable_3d = true
		else: await process_frame
	print("FILMED, k ", W.wx.k, " drops ", W.wx._mi.multimesh.visible_instance_count); quit()
