extends SceneTree
## Pictures of Boss Run: the title with its button, a fight, the cards, the end.
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . --script tests/boss_run_shots.gd -- --out=/tmp/x [--at=3]
const Fighter := preload("res://tests/net_fighter.gd")
var o := {"out": "shots/boss_run", "at": "3"}

func _init() -> void:
	for a in OS.get_cmdline_user_args(): o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(o.out)
	await process_frame
	root.size = Vector2i(320, 180)
	var S: Node = root.get_node("Save"); S.dev_on = true
	S.data.story = {"intro": 9, "lessons": 1, "castleLesson": 1}; S.data.capXp = 6000.0; S.settings().quality = "lite"
	S.data.bossrun = {"n": 4, "reach": 6, "time": 0.0, "clean": 0b10110}
	if o.has("fresh"): S.data.erase("bossrun"); S.data.maps = {}   # a new player: the mode is shut, and he knows none of them
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var U := root.get_node("UI"); var A := root.get_node("Arms"); var E := root.get_node("Enemies")
	while G.state != "title" or G._loading_up(): await process_frame
	A.S().lv["blade"] = 16; A.sync()
	U.title(); await _frames(30); await _shot("title")
	var Net: GDScript = load("res://scripts/net/ks_net.gd"); Net.play_boss_run(G)
	var M: Node = Net.rival
	while not M.on: await process_frame
	C.player_input = false; RenderingServer.render_loop_enabled = false
	M.i = int(o.at); M.clean = 0b101; M.took = {}
	for k in M.i: M.splits.append(41.0 + k * 7.0)
	M.T = 171.0
	while M.foe == null: await process_frame
	await _frames(75); await _shot("comes")
	var t := 0.0
	for i in 620:
		t -= 1.0 / 60.0
		Fighter.drive(C, E, t, Vector2(9999, 9999), 0.12)
		if t <= 0.0: t = 0.17
		C.hp = maxf(C.hp, C.hp_max * 0.45)
		await process_frame
		if i == 560: await _shot("fight")
	var f: Variant = M.foe; var d := Vector2(C.x - f.x, C.z - f.z).normalized() * 24.0; C.x = f.x + d.x; C.z = f.z + d.y; C.cam_yaw = atan2(-d.x, -d.y); C.inp.move = Vector2.ZERO
	M._far_t = 0.05
	while M._shells.is_empty(): await process_frame
	await _frames(26); await _shot("shell")
	E.kill(M.foe)
	while not U.choice_open: await process_frame
	await _frames(30); await _shot("cards")
	U._choice_pick.call(1); await _frames(40); await _shot("breath")
	while M.foe == null: await process_frame
	await _frames(20)
	for i in 3: C.knock_out(); await _frames(5)
	while M.on: await process_frame
	await _frames(150); await _shot("end")
	var t0 := Time.get_ticks_msec(); M.again(); await _frames(2)
	print("again after ms ", Time.get_ticks_msec() - t0, " on ", M.on)
	quit()

func _frames(n: int) -> void: for i in n: await process_frame
func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true; root.size = Vector2i(1920, 1080)
	for i in 5: await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [o.out, n], 0.88); print("SHOT ", n)
	RenderingServer.render_loop_enabled = false
