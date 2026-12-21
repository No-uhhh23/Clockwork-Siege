extends SceneTree
## Headless full-realm sim (brief 11): the Bot plays a realm end to end through Game.simulate (V6.2 simulate()) and reports
## win/loss, waves, kills and the sim's CPU budget per fixed step.
## Run: godot --headless --path . --script tests/sim_test.gd -- [--map=0] [--plan=random] [--seed=1] [--waves=N] [--max_time=3600] [--possess] [--prof]
## PASS = the sim ran without stalling, the bot built and evolved towers, foes died, and the average step fits the 60 Hz budget.

func _init() -> void:
	await process_frame
	var o := {"map": 0, "plan": "random", "seed": 1, "max_time": 3600.0, "wall": 900000}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv[0] == "possess": o.possess = true
		elif kv[0] == "prof": root.get_node("Game").prof_on = true
		elif kv.size() == 2:
			o[kv[0]] = kv[1] if kv[0] == "plan" else (float(kv[1]) if kv[0] == "max_time" else int(kv[1]))
	var G: Node = root.get_node("Game")
	var res: Dictionary = G.simulate(o)
	for l in res.log:
		if int(l.w) % 3 == 1: print("  wave %3d  t %5ds  castle %6.1f  foes %d" % [l.w, l.t, l.gate, l.en])
	print("SIM map %d plan %s: %s at wave %d/%d, castle %.0f/%.0f (low %.0f%%), %d kills, %d leaks, peak %d foes" % [res.map, res.plan, res.state, res.wave, res.waves_total, res.gate, res.gate_max, res.min_gate * 100, res.kills, res.leaks, res.max_enemies])
	print("SIM time %ds game in %.1fs wall, %d steps, %.2f ms/step avg, %.1f ms worst (budget 16.7 ms at 60 Hz)" % [res.sim_time, res.wall_ms / 1000.0, res.steps, res.step_ms, res.worst_step_ms])
	print("SIM towers: ", ", ".join(res.towers))
	if G.prof_on:   # --prof: where the sim's time went, per system (ms a step on average, worst single step)
		var ks: Array = G.prof.keys()
		ks.sort_custom(func(a, b): return G.prof[a] > G.prof[b])
		for k in ks: print("SIM prof %-10s %6.2f ms/step avg  %7.1f ms worst" % [k, G.prof[k] / 1000.0 / maxf(1, res.steps), G.prof_worst[k] / 1000.0])
	var ok: bool = res.kills > 0 and res.towers.size() > 0 and res.step_ms < 16.7 and res.wave >= 1
	print("SIM ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
