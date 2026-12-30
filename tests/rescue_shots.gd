extends SceneTree
## Pictures of the captain's fall and rescue (scripts/captain/cap_rescue.gd), among foes, at given seconds of the scene.
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . --script tests/rescue_shots.gd -- --out=/tmp/x
##   [--map=0] [--r=34 (m from the castle, on a road) or --pos=20,30] [--foes=14] [--hearts=3] [--fall=1] [--at=0.6,1.7,2.2] [--lv=16] [--main=bow] [--w=1280]
var o := {"out": "shots/rescue", "map": "0", "pos": "", "r": "34", "foes": "14", "hearts": "3", "fall": "1", "at": "0.5,0.9,1.6,2.1,2.8,3.6,4.4,5.3,5.9,6.3,6.8,7.3", "lv": "16", "main": "", "w": "1280", "stage": "0"}
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	for a in OS.get_cmdline_user_args(): o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(o.out)
	create_timer(150.0, true, false, true).timeout.connect(quit)   # (a script error would leave it hanging)
	await process_frame
	root.size = Vector2i(320, 180)
	var S: Node = root.get_node("Save"); S.dev_on = true
	S.data.story = {"intro": 9, "lessons": 1, "castleLesson": 1}; S.data.capXp = 6000.0; S.settings().quality = "lite"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	RenderingServer.render_loop_enabled = false   # (needs --fixed-fps 60; no GPU particles here)
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var A := root.get_node("Arms")
	while G.state != "title" or G._loading_up(): await process_frame
	G.dev_enter(int(o.map)); await fr(20); G.dev.close()
	if int(o.stage) > 0: root.get_node("Castle").castle_stage(int(o.stage), {"walls": 3}); await fr(3)
	if o.main != "": A.S().lv[o.main] = int(o.lv); A.sync(); C.arms.set_main(C, o.main, 1)
	else: A.S().lv["blade"] = int(o.lv); A.sync()
	C.player_input = false; B.hearts = int(o.hearts)
	var gp = B.paths[0]; var s0 := 0.0
	var i0 := 0
	while i0 < gp.x.size() - 1 and Vector2(gp.x[i0], gp.z[i0]).length() > float(o.r): i0 += 1
	s0 = i0 * gp.STEP; C.x = gp.x[i0]; C.z = gp.z[i0]
	if o.pos != "": C.x = float(o.pos.get_slice(",", 0)); C.z = float(o.pos.get_slice(",", 1))
	C.y = C.ground_y(C.x, C.z); C.yaw = atan2(C.x, C.z); C.cam_yaw = C.yaw
	if not C.ctl: C._take()
	for i in int(o.foes): E.spawn(["kohitsuji", "hitsuji"][i % 2], gp, s0 - 7.0 + i * 0.9, sin(i * 2.4) * 3.0, {"grown": true, "hp_mul": 1e4})
	await fr(40); C.hp = C.hp_max
	if C.rescue: C.rescue.fall_n = int(o.fall) - 1
	C.knock_out()
	var t0 := 0.0
	for s in o.at.split(","):
		var want := float(s)
		while (C.rescue.u if C.mode == "down" else 7.0 + t0) < want:
			await process_frame
			if C.mode != "down": t0 += 1.0 / 60.0
		await shot("%05.2f" % want)
	quit()
func shot(n: String) -> void:
	paused = true
	RenderingServer.render_loop_enabled = true; root.size = Vector2i(int(o.w), int(o.w) * 9 / 16)
	for i in 3: await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [o.out, n], 0.88); print("SHOT ", n)
	RenderingServer.render_loop_enabled = false; root.size = Vector2i(320, 180); paused = false
