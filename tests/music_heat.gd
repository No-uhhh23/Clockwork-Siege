extends SceneTree
## What the music director hears in real fights: the bot plays a realm headless (Game.step_sim) while Music's heat runs on the
## sim's own clock. Prints, per wave, how hot it got and how long each layer would play; writes t,state,wave,heat as CSV.
## Run: godot --headless --path . --script tests/music_heat.gd -- [--map=0] [--waves=12] [--wall=100] [--csv=/tmp/heat.csv]

func _init() -> void:
	await process_frame
	var o := {"map": 0, "waves": 12, "wall": 100, "csv": "", "seed": 1}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: o[kv[0]] = kv[1] if kv[0] == "csv" else int(kv[1])
	var G: Node = root.get_node("Game")
	var B: Node = root.get_node("Battle")
	var M: Node = root.get_node("Music")
	root.get_node("Save").settings().autoWave = true
	G._take_sim()
	B.attract = true
	B.sim_castle = root.get_node("Castle").expected_castle(o.map, false)
	B.start(o.map)
	B.sim_castle = null
	B.attract = true
	G.bot.enable("random", o.seed)
	G._simulating = true
	M.mode = "battle"
	M.intensity = 0.05
	var dt := 1.0 / 30.0
	var t := 0.0
	var t0 := Time.get_ticks_msec()
	var rows: PackedStringArray = ["t,state,wave,heat,threat,wall,firing,boss"]
	var W := {}
	KsAu.sim_now = 0.0
	while Time.get_ticks_msec() - t0 < o.wall * 1000 and B.wave <= o.waves and B.state in ["prep", "wave", "between"]:
		G.step_sim(dt)
		t += dt
		KsAu.sim_now = t
		M._auto_feed()
		M.feed.attract = false
		M.boss_on = M.feed.boss_frac != null
		M._heat(dt)
		var w: Dictionary = W.get_or_add(B.wave, {"n": 0, "max": 0.0, "sum": 0.0, "drive": 0, "war": 0, "epic": 0, "boss": 0})
		if B.state == "wave":
			w.n += 1; w.max = maxf(w.max, M.heat); w.sum += M.heat
			for l in ["drive", "war", "epic"]: w[l] += 1 if M.heat >= M.LAYERS[l].on else 0
			if M.boss_on: w.boss += 1
		if roundi(t * 30.0) % 15 == 0: rows.append("%.1f,%s,%d,%.3f,%.1f,%d,%d,%s" % [t, B.state, B.wave, M.heat, M.feed.threat, M.feed.wall, M.n_firing, M.feed.boss_frac])
	for k in W:
		var w: Dictionary = W[k]
		if w.n > 0: print("HEAT map %d wave %2d  %4ds  mean %.2f max %.2f  drive %3d%% war %3d%% epic %3d%% boss %3d%%" % [o.map, k, w.n / 30, w.sum / w.n, w.max, 100 * w.drive / w.n, 100 * w.war / w.n, 100 * w.epic / w.n, 100 * w.boss / w.n])
	if o.csv != "":
		var f := FileAccess.open(o.csv, FileAccess.WRITE)
		f.store_string("\n".join(rows))
	quit()
