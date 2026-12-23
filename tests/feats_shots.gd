extends SceneTree
## Pictures of the break (what comes next, the radar's arrows, the early pay), a streak and "wave held", in a real battle:
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . --script tests/feats_shots.gd -- --out=/tmp/x [--map=1] [--wave=4] [--size=1920x1080]
func _init() -> void:
	await process_frame
	var o := {"out": "shots/feats", "map": "1", "wave": "4", "size": "1920x1080"}
	for a in OS.get_cmdline_user_args(): o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(o.out)
	root.size = Vector2i(320, 180); root.get_node("Save").settings().quality = "lite"   # small while it loads
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game"); var C: Node = root.get_node("Captain"); var H: Node = root.get_node("Hud"); var B: Node = root.get_node("Battle"); var S: Node = root.get_node("Save")
	for i in 3000:
		await process_frame
		if B.active and B.attract: break
	S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = false; S.data.tutorial.earlyCall = 1
	S.data.codex.enemies = ["kohitsuji", "ne", "inu"]
	var mi := int(o.map) - 1; S.data.unlocked = mi + 1
	root.get_node("UI").start_battle(mi, null)
	for i in 3000:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	print("battle at ", Time.get_ticks_msec())
	RenderingServer.render_loop_enabled = false
	root.size = Vector2i(int(o.size.get_slice("x", 0)), int(o.size.get_slice("x", 1)))
	B.wave = int(o.wave) - 1; B.state = "between"; B.next_wave = root.get_node("Waves").make(mi, B.wave + 1); B.open_intermission(B.wave + 1)
	for i in 40: await process_frame
	await _shot(o, "ahead")
	B.call_wave()
	for i in 20: await process_frame
	var F: RefCounted = G.feats
	F.n = 24; F.next_mark = 1; F.last_t = B.total_time; root.get_node("Bus").emit("captainKill")
	await _shot(o, "streak")
	for i in 60: await process_frame
	F.mine = 31; B.stats.kills += 58; B.stats.gold += 400
	root.get_node("Bus").emit("waveClear", B.wave)
	for i in 12: await process_frame
	await _shot(o, "held")
	quit()
func _shot(o: Dictionary, n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 5: await process_frame
	var img := root.get_texture().get_image(); img.save_jpg("%s/%s_r%s_w%s.jpg" % [o.out, n, o.map, o.wave], 0.88); print("SHOT ", n)
	RenderingServer.render_loop_enabled = false
