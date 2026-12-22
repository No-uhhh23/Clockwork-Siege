extends SceneTree
## A long battle in the real game loop (timers, tweens, HUD, FX, loot all live): the bot builds and calls waves at --speed until
## --waves or defeat. For errors that only show after several waves (grep the output for "ERROR" / "Lambda capture").
##   godot --headless --path . --script tests/long_play.gd -- [--realm=1] [--waves=14] [--speed=3] [--max_s=900] [--bosses=1]
func _init() -> void:
	await process_frame
	var realm := 1; var waves := 14; var speed := 3; var max_s := 900.0
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() < 2: continue
		match kv[0]:
			"realm": realm = int(kv[1])
			"waves": waves = int(kv[1])
			"speed": speed = int(kv[1])
			"max_s": max_s = float(kv[1])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 10: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle")
	var S := root.get_node("Save")
	S.data.story = {"intro": 99}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = true
	G.start_battle(realm - 1, null)
	for i in 20: await process_frame
	G.bot.enable("random", 1)
	B.sword_start = false   # (the bot plays without the sword start: every first-level plot open, as in V6.2's sims)
	for pl in root.get_node("World").plots: pl.open = int(pl.get("lvl", 1)) <= 1
	G.speed = speed; G._apply_speed()
	var t0 := Time.get_ticks_msec(); var last_w := -1
	while Time.get_ticks_msec() - t0 < max_s * 1000.0:
		paused = false
		await process_frame
		if Engine.get_process_frames() % 3000 == 0: print("LONG t=%.0f state %s gate %.0f/%.0f foes %d towers %d paused %s gpaused %s active %s story %s intro %s run %s" % [G.sim_t, B.state, B.gate, B.gate_max, root.get_node("Enemies").count, root.get_node("Towers").list.size(), paused, G.paused, B.active, G.story.on, root.get_node("Hud").get("intro"), G._running()])
		if B.wave != last_w:
			last_w = B.wave
			print("LONG wave %d at %.0f s game time, %d foes, %d towers, state %s" % [B.wave, G.sim_t, root.get_node("Enemies").count, root.get_node("Towers").list.size(), B.state])
		if B.state == "defeat" or B.state == "victory" or (B.wave >= waves and B.state == "between"): break
	print("LONG end: wave %d state %s, %.0f s real" % [B.wave, B.state, (Time.get_ticks_msec() - t0) / 1000.0])
	G.to_title()
	for i in 30: await process_frame
	print("LONG done")
	quit()
