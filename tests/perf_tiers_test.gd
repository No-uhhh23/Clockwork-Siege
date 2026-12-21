extends SceneTree
## Perf tiers end to end (brief 16): the real game (main scene, realm battle, HUD, captain) on each fixed quality tier and on
## Auto, with a 400-foe horde marching on the castle, at a low window size. Run it on the Compatibility renderer as the
## Chromebook stand-in:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/perf_tiers_test.gd -- [--n=400] [--w=1280] [--h=720] [--secs=6] [--realm=1]
## Prints, per tier: frames a second, average / worst frame ms, the sim's ms a step, the 3D render scale, and where Auto settles.
## PASS = every tier ran its seconds with the horde alive and lower tiers were never slower than higher ones by more than 15%.
## On a software renderer (llvmpipe) the numbers are a CPU measure, not a GPU one; headless (no drawing) they are the sim's own cost.

var G: Node; var B: Node; var E: Node; var P: Node; var S: Node

func horde(n: int) -> void:
	var kinds := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
	var i := 0
	while E.list.size() < n and i < n * 2:
		var p: GamePath = B.paths[i % B.paths.size()]
		E.spawn(kinds[i % kinds.size()], p, p.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true})
		i += 1

func measure(secs: float, n: int) -> Dictionary:
	var f0 := Engine.get_process_frames(); var t0 := Time.get_ticks_usec()
	var worst := 0.0; var last := t0; var sim_us := 0.0; var steps0: float = G.sim_t
	var proc := 0.0; var k := 0; var phys := 0.0
	while Time.get_ticks_usec() - t0 < int(secs * 1e6):
		horde(n)   # keep the horde topped up (the castle and towers kill some)
		await process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0); last = now
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0; k += 1
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var frames := Engine.get_process_frames() - f0
	var el := (Time.get_ticks_usec() - t0) / 1e6
	return {"fps": frames / el, "avg": el * 1000.0 / maxf(1, frames), "worst": worst, "proc": proc / maxf(1, k), "phys": phys / maxf(1, k), "foes": E.count, "sim_s": G.sim_t - steps0}

func _init() -> void:
	await process_frame
	var n := 400; var w := 1280; var h := 720; var secs := 6.0; var realm := 1
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"n": n = int(kv[1])
			"w": w = int(kv[1])
			"h": h = int(kv[1])
			"secs": secs = float(kv[1])
			"realm": realm = int(kv[1])
	root.size = Vector2i(w, h)
	DisplayServer.window_set_size(Vector2i(w, h))
	Engine.max_fps = 0
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies"); P = root.get_node("Perf"); S = root.get_node("Save")
	S.data.story = {"intro": 1}
	S.settings().intros = false; S.settings().tips = false
	G.start_battle(realm - 1, null)
	for i in 10: await process_frame
	print("PERF renderer %s, adapter '%s', window %dx%d, %d foes, realm %d" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name(), w, h, n, realm])
	var res := {}
	var ok := true
	for tier in ["ultra", "high", "medium", "low", "lite"]:
		S.settings().quality = tier
		P.apply_settings()
		E.clear(); horde(n)   # the same fresh horde for every tier
		for i in 20: await process_frame   # settle (shader compiles, LOD)
		var r: Dictionary = await measure(secs, n)
		res[tier] = r
		print("PERF %-6s %5.1f fps  avg %5.1f ms  worst %6.1f ms  process %5.1f ms  physics %5.1f ms/tick  sim %.1f Hz  scale %.2f  foes %d" % [tier, r.fps, r.avg, r.worst, r.proc, r.phys, P.sim_hz(1.0), get_root().scaling_3d_scale, r.foes])
		ok = ok and r.foes >= n * 0.8
	S.settings().quality = "auto"
	P.apply_settings()
	E.clear(); horde(n)
	var r2: Dictionary = await measure(secs * 3.0, n)
	print("PERF auto   %5.1f fps  avg %5.1f ms  -> settled on %s (scale %.2f, detected class %d, start tier %s)" % [r2.fps, r2.avg, P.key(), P.dyn_scale, P.cls, P.dev_tier])
	var order := ["ultra", "high", "medium", "low", "lite"]
	for i in range(1, order.size()):
		if res[order[i]].fps < res[order[i - 1]].fps * 0.85: ok = false; print("  FAIL %s is slower than %s" % [order[i], order[i - 1]])
	print("PERF ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
