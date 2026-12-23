extends SceneTree
## Would two copies of the game stay in step if only the players' keys were shared? Plays one battle for --secs game seconds through the
## game's own loop, from a fixed seed, and prints a checksum of every foe each 5 s. Run it twice (with other --fps, or --draw) and compare.
func _init() -> void:
	var o := {"secs": "60", "seed": "7", "realm": "2", "wave": "8", "mode": "loop", "jolt": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 3: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var C := root.get_node("Captain"); var S := root.get_node("Save")
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = true
	seed(int(o.seed))
	G.start_battle(int(o.realm) - 1)
	C.player_input = false
	for pl in root.get_node("World").plots:
		pl.open = true; G.raise_tower(pl, "yagura", true)
	B.wave = int(o.wave); B.next_wave = {}; B.start_wave()
	seed(int(o.seed)); E._rng.seed = int(o.seed)
	var next := 5.0; var t0: float = G.sim_t; var dt := 1.0 / 60.0; var out := ""; var peak := 0
	if o.mode == "step": G.paused = true; C.set_process(false)
	while G.sim_t - t0 < float(o.secs):
		if o.mode == "step":
			C.step(dt, dt); G.step_sim(dt)
			if int(o.jolt) and Engine.get_process_frames() % 2 == 0 and G.frame_n % 97 == 0: randf()   # one stray dice throw, like a spark drawn on one screen only
			if int(G.sim_t * 60) % 30 == 0: await process_frame
		else: await process_frame
		peak = maxi(peak, E.list.size())
		if G.sim_t - t0 >= next:
			var h := 0
			for e in E.list: h = hash([h, e.uid, e.x, e.z, e.hp])
			out += "%d:%08x(%d) " % [int(next), h, E.list.size()]; next += 5.0
	print("STEP ", o.mode, " peak ", peak, " ", out)
	quit()
