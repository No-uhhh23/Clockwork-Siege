extends SceneTree
## Pictures of Rival Castles: the choice of rival, the strip, a pack announced, a pack arriving, the result.
## xvfb-run -a godot --rendering-driver vulkan --path . --script tests/rival_shots.gd -- --rival=alone [--out=/tmp/rs] [--skill=1]
const Fighter := preload("res://tests/net_fighter.gd")
var out := "/tmp/rs"
func _init() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var S := root.get_node("Save"); S.data.story = {"intro": 99}; S.settings().quality = "lite"; root.get_node("Perf").apply_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var M: Node = null
	RenderingServer.render_loop_enabled = false
	while M == null: await process_frame; M = load("res://scripts/net/ks_net.gd").rival
	var UI := root.get_node("UI"); var G := root.get_node("Game"); var C := root.get_node("Captain"); var E := root.get_node("Enemies")
	C.player_input = false
	if not M._skill_set:
		while not UI.choice_open: await process_frame
		await _pic("1_choose"); UI._choice_pick.call(1)
	while not M.on: await process_frame
	await create_timer(1.3).timeout; await _pic("2_faceoff"); await create_timer(3.0).timeout
	await _run(M, G, C, E, 5.0); await _pic("2_start")
	await _run(M, G, C, E, 34.0); M.send(0); await _run(M, G, C, E, 1.0); await _pic("3_sent")
	M.receive(1); await _run(M, G, C, E, 1.0); await _pic("4_warned")
	await _run(M, G, C, E, 9.0); await _pic("5_arrived")
	M.T = 0.0; M.n = 7; M.clock = 0.5; root.get_node("Loot").gold = 900; root.get_node("Battle").wave_hp = 1.0
	await _run(M, G, C, E, 12.0); M.receive(2); await _run(M, G, C, E, 14.0); M.bot.share = 0.42; await _run(M, G, C, E, 0.3); await _pic("6_late")
	M.bot.share = 0.0; await _run(M, G, C, E, 0.2); await create_timer(3.0).timeout
	await _pic("7_won")
	print("SHOTS PASS"); quit()
func _run(_M: Node, G: Node, C: Node, E: Node, t: float) -> void:
	root.disable_3d = true   # (the software renderer draws every frame, whatever render_loop_enabled says)
	C.set_process(false); G.paused = true; var tap := 0.0; var i := 0
	while t > 0.0:
		t -= 1.0 / 30.0; tap -= 1.0 / 30.0; i += 1
		Fighter.drive(C, E, tap); if tap <= 0.0: tap = 0.17
		C.step(1.0 / 30.0, 1.0 / 30.0); G.step_sim(1.0 / 30.0)
		if i % 15 == 0: await process_frame
func _pic(n: String) -> void:
	root.disable_3d = false
	for i in 2: await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw; await process_frame
	RenderingServer.render_loop_enabled = false
	root.get_texture().get_image().save_png(out.path_join(n + ".png")); print("SHOT ", n, " at ", Time.get_ticks_msec() / 1000.0)
