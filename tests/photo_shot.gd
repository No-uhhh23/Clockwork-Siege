extends SceneTree
## The photo mode, seen: a battle at its height, then pictures as the player sees them (with the bar) and as they are saved.
##   HOME=/tmp/h xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/photo_shot.gd -- --map=0 --out=DIR
func _init() -> void:
	var o := {"map": "0", "out": "shots/photo", "size": "1280x720", "only": ""}
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1])); DirAccess.make_dir_recursive_absolute(o.out)
	root.get_node("Save").settings().quality = "high"; root.get_node("Perf").apply_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.disable_3d = true
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain"); var W: Node = root.get_node("World"); var E: Node = root.get_node("Enemies"); var P: Node = G.photo
	for i in 5: await process_frame
	var S: Dictionary = root.get_node("Save").data; S.get_or_add("story", {}).intro = 99; S.unlocked = 12; S.capXp = 200000
	root.get_node("UI").start_battle(int(o.map), null); for i in 400: if i < 20 or G._loading_up(): await process_frame
	B.wave = 14; B.state = "wave"; var at: float = 60.0; for i in 40: E.spawn(["kohitsuji", "hitsuji", "kohitsuji"][i % 3] , B.paths[0], at + i * 0.5, ((i % 5) - 2) * 1.1, {"hp_mul": 6.0})
	for i in 10: await process_frame
	var f: Object = E.list[20]; var d := Vector2(f.x, f.z).normalized(); C.x = f.x - d.x * 4.0; C.z = f.z - d.y * 4.0; C.y = C.floor_at(C.x, C.z); C.yaw = atan2(d.x, d.y); C.cam_yaw = C.yaw
	C.start_cut(true, C.yaw); for i in 8: await process_frame
	P.open(); for i in 3: await process_frame
	if C.rig: print("RIGKIDS ", C.rig.get("g"), " ", C.rig.get("root"))
	print("CAP ", Vector3(C.x, C.y, C.z), " rig ", C.rig.g.global_position if C.rig else null, " cam-was ", P._was.x.origin)
	var shot := func(n: String) -> void: root.disable_3d = false; for i in 2: await process_frame
	var put := func(off: Vector3, aim: Vector3, fov: float) -> void:
		var me := Vector3(C.x, C.y, C.z); P._at = me + off; P._v = Vector3.ZERO; var b := Basis.looking_at(me + aim - P._at); var e := b.get_euler(); P._yaw = e.y; P._pitch = e.x; P._fov = fov; P._gfov = fov
	var side := Vector3(-d.y, 0, d.x); var fw := Vector3(d.x, 0, d.y)
	var jobs := [["bar", side * 5.0 + Vector3(0, 1.6, 0) - fw * 1.0, Vector3(0, 1.0, 0) + fw * 1.5, 50.0, 0, 0, -1.0, true], ["blur", side * 3.0 + fw * 3.0 + Vector3(0, 0.9, 0), Vector3(0, 1.2, 0), 38.0, 0, 2, -1.0, false],
		["golden", -fw * 9.0 + Vector3(0, 2.4, 0) + side * 2.0, Vector3(0, 1.6, 0) + fw * 6.0, 60.0, 1, 0, 44.0, false], ["film", side * 9.0 + Vector3(0, 3.0, 0), Vector3(0, 1.0, 0), 45.0, 2, 1, -1.0, false], ["ink", fw * 7.0 + Vector3(0, 1.2, 0) + side, Vector3(0, 1.4, 0), 45.0, 3, 0, -1.0, false], ["night", -fw * 30.0 + Vector3(0, 9.0, 0) + side * 14.0, Vector3(0, 3.0, 0) - fw * 60.0, 55.0, 0, 0, 62.0, false]]
	if o.only != "": jobs = jobs.filter(func(q): return q[0] in o.only.split(","))
	for j in jobs:
		put.call(j[1], j[2], j[3]); P.look = j[4]; P.blur = j[5]; P._bar.visible = j[7]
		if j[6] > 0.0: P.hour = j[6]; W.day.show(j[6])
		await process_frame; await process_frame; P._apply(); await process_frame
		root.disable_3d = false; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%s.jpg" % [o.out, j[0]], 0.93); root.disable_3d = true
	print("SHOT, mode on ", P.on); quit()
