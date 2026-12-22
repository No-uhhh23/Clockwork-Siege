extends SceneTree
## Where a huge enemy surge spends its time: the real battle (main scene) with an N-foe horde marching on the castle, every
## sim system and every node's _process timed one by one. Game's own step is held (Game.paused) and this script runs the
## same step in the same order (Game.step_sim), timing each piece; every autoload's _process is turned off and called here.
##   godot --headless --path . --script tests/surge_profile.gd -- [--n=400] [--steps=240] [--realm=1] [--hz=60]
## Prints ms per sim step and per frame for each piece, largest first, and us per foe for Enemies.update.

var G: Node; var B: Node; var E: Node

func horde(n: int) -> void:
	var kinds := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
	var i := 0
	while E.list.size() < n and i < n * 2:
		var p: GamePath = B.paths[i % B.paths.size()]
		E.spawn(kinds[i % kinds.size()], p, p.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true})
		i += 1

func _init() -> void:
	await process_frame
	var n := 400; var steps := 240; var realm := 1; var hz := 60.0
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"n": n = int(kv[1])
			"steps": steps = int(kv[1])
			"realm": realm = int(kv[1])
			"hz": hz = float(kv[1])
	Engine.max_fps = 0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies")
	var S := root.get_node("Save")
	S.data.story = {"intro": 2}
	S.settings().intros = false; S.settings().tips = false
	G.start_battle(realm - 1, null)
	for i in 10: await process_frame
	E.clear(); horde(n)
	for i in 30: await process_frame   # settle: first spawns, shader compiles
	E.prof_us = PackedInt64Array([0, 0, 0])
	G.paused = true   # hold Game's own step; this script steps the same thing
	# every node with a _process: turned off, called by hand below
	var procs: Array = []
	var stack: Array = [root]
	while stack.size():
		var nd: Node = stack.pop_back()
		for c in nd.get_children(): stack.append(c)
		if nd != root and nd.is_processing() and nd.has_method("_process") and nd.get_script() != null:
			procs.append(nd); nd.set_process(false)
	var t_sim := {}; var t_proc := {}
	var dt := 1.0 / hz
	var foes_sum := 0
	var interp: KsInterp = G.interp
	for step in steps:
		horde(n)
		foes_sum += E.count
		var t0 := Time.get_ticks_usec()
		interp.capture(E.list, root.get_node("Units").list, root.get_node("Combat").projs)
		_add(t_sim, "interp.capture", t0)
		t0 = Time.get_ticks_usec(); B.update(dt); _add(t_sim, "Battle.update", t0)
		t0 = Time.get_ticks_usec(); root.get_node("Waves").siege.update(dt); _add(t_sim, "Waves.siege", t0)
		t0 = Time.get_ticks_usec(); E.update(dt); _add(t_sim, "Enemies.update", t0)
		for nm in G.SIM_SYS:
			var s := root.get_node_or_null(nm)
			if s and s.has_method("update"):
				t0 = Time.get_ticks_usec(); s.update(dt); _add(t_sim, nm + ".update", t0)
		# one drawn frame per step (a 60 Hz screen at a 60 Hz sim)
		t0 = Time.get_ticks_usec(); interp.apply(0.5); _add(t_proc, "interp.apply", t0)
		for nd in procs:
			if not is_instance_valid(nd): continue
			t0 = Time.get_ticks_usec(); nd._process(dt)
			_add(t_proc, "%s(%s)" % [nd.name, nd.get_script().resource_path.get_file()], t0)
		t0 = Time.get_ticks_usec(); interp.restore(); _add(t_proc, "interp.restore", t0)
		await process_frame
	var foes := float(foes_sum) / steps
	print("SURGE %d foes on average, %d steps at %.0f Hz (realm %d)" % [int(foes), steps, hz, realm])
	for pair in [["SIM (per step)", t_sim], ["FRAME (per frame)", t_proc]]:
		var tab: Dictionary = pair[1]
		var keys := tab.keys()
		keys.sort_custom(func(a, b): return tab[a] > tab[b])
		var tot := 0.0
		for k in keys: tot += tab[k]
		print("SURGE %s total %.2f ms" % [pair[0], tot / 1000.0 / steps])
		for k in keys:
			if tab[k] / 1000.0 / steps < 0.05: continue
			print("SURGE   %-40s %7.2f ms" % [k, tab[k] / 1000.0 / steps])
	print("SURGE Enemies.update %.1f us a foe" % (t_sim["Enemies.update"] / steps / maxf(1.0, foes)))
	print("SURGE Enemies passes (ms a step): 1 serial %.2f, 2 %.2f, 3 serial %.2f" % [E.prof_us[0] / 1000.0 / steps, E.prof_us[1] / 1000.0 / steps, E.prof_us[2] / 1000.0 / steps])
	quit(0)

func _add(tab: Dictionary, k: String, t0: int) -> void:
	tab[k] = tab.get(k, 0.0) + float(Time.get_ticks_usec() - t0)
