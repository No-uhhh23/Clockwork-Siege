extends SceneTree
## Towers + Combat against the real Enemies / Waves / Battle: plays the first N waves of a map with real towers on the plots.
## A simple bot raises a tower on every plot (Spirit Shrine / Arrow Turret lines, troops aren't ported yet), evolves any tower that has
## earned its next form by kills, and takes a vow at level 3. Prints each wave and TOWERS BATTLE PASS when the towers did the killing.
## Run: godot --headless --path . --script tests/towers_battle_test.gd -- [--map=0] [--waves=10]

func _init() -> void:
	await process_frame
	var map := 0; var waves := 10
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and kv[0] == "map": map = int(kv[1])
		if kv.size() == 2 and kv[0] == "waves": waves = int(kv[1])
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies")
	var C: Node = root.get_node("Combat"); var TW: Node = root.get_node("Towers"); var D: Node = root.get_node("KsData")
	C.E = E; C.auto_tick = false; TW.auto_tick = false; root.get_node("Possess").auto_tick = false
	B.manual = true
	B.start(map)
	var plots: Array = B.map.plots
	var T: Dictionary = D.table("towers")
	var dt := 1.0 / 30.0; var t_sim := 0.0; var built := 0; var evolved := 0; var tk := {"n": 0}
	var step_us := 0.0; var steps := 0; var od := {"ph": 0, "k": "", "d0": 0.0, "parade": -1.0, "charge": -1.0}
	var WP: Variant = root.get_node("World").get("plots")
	if WP is Array and WP.size(): plots = WP
	for p in plots:   # a tower on every plot from the start (like battle_test's stand-in turrets)
		var t: Tower = TW.create(p if p is Dictionary else {"x": float(p[0]), "z": float(p[1]), "y": KsU.ground_y(p[0], p[1])})
		t.choose(["onmyo", "yagura"][built % 2]); built += 1
	root.get_node("Bus").on("waveClear", func(w = null, _b = null, _c = null):
		var k := 0; var lv := []
		for t in TW.list: k += t.kills; lv.append("%s%s" % [t.vow if t.vow else t.form, "" if t.level < 2 else str(t.level)])
		tk.n = k
		print("wave %2d  kills %5d (towers %5d)  castle %5.1f  towers %s" % [w, B.stats.kills, k, B.gate, ", ".join(lv)]))
	while B.wave <= waves and t_sim < 3600.0:
		if B.state == "between":
			if B.wave >= waves: break
			B.call_wave()
		if B.state == "victory" or B.state == "defeat": break
		for t in TW.list:
			if t.can_upgrade():
				var opts: Array = t.options().filter(func(id): return T.has(id) and T[id].st.kind != "units")
				if opts.size(): t.choose(opts[0]); evolved += 1
			elif t.level == 3 and t.kp >= 145 and t.options().size(): t.choose(t.options()[0]); evolved += 1
		if not OS.has_environment("NO_OD") and B.wave >= 3 and B.state == "wave" and (od.ph == 1 or od.ph == 2 or (od.ph == 0 and E.count > 30)):
			# overdrives that run along the foes' routes (V6.2 spiritCharge / Night Parade): count the foes they reach
			var P: Node = root.get_node("Possess"); var ot: Tower = TW.list[0]
			if od.ph == 0 or P.od_t <= 0:
				od.k = ["charge", "parade"][od.ph]; P.active = ot; P.od_kind = od.k; P.od_t = 6.0; P.od_data = {"t": 0.0, "n": 0, "s": 0.0}
				if od.k == "charge": P.spirit_charge(ot)
				od.d0 = ot.dmg_total; od.ph += 1; print("od %s at t=%.0f foes=%d charge=%d" % [od.k, t_sim, E.count, P.od_data.get("charge", []).size()])
			P.update_overdrive(dt); P.od_t -= dt
			if P.od_t <= 0:
				od[od.k] = ot.dmg_total - od.d0; P.active = null
				if od.ph == 2: od.ph = 3
		var t0 := Time.get_ticks_usec()
		B.step(dt); C.update(dt); TW.update(dt)
		step_us += Time.get_ticks_usec() - t0; steps += 1
		t_sim += dt
		if OS.has_environment("TDBG") and steps % 150 == 0:
			var t0w: Tower = TW.list[0]
			print("t=%.0f foes=%d projs=%d tgt=%s dmg=%.0f cd=%.2f gate=%.0f aimok=%s err=%.2f mz=%s" % [t_sim, E.count, C.projs.size(), t0w.target != null, t0w.dmg_total, t0w.cd, B.gate, t0w.aim_ok, t0w.aim_err, Vector3(t0w.muzzle_x, t0w.muzzle_y, t0w.muzzle_z)])
	var ms := step_us / maxf(1, steps) / 1000.0
	print("sim %.0f s, %.3f ms a step (Battle+Enemies+Combat+Towers), %d towers, %d evolutions, state %s, castle %.1f / %.1f" % [t_sim, ms, TW.list.size(), evolved, B.state, B.gate, B.gate_max])
	# save round trip (V6.2 towerRecs -> restore): same towers, forms, upgrades back on the same plots
	var recs: Array = TW.tower_recs()
	for t in TW.list: KsU.s(t.plot, &"tower", null)
	TW.clear()
	TW.restore_recs(recs)
	var back: Array = TW.tower_recs()
	var rt := back.size() == recs.size() and back.size() > 0
	for i in mini(back.size(), recs.size()): rt = rt and back[i].path == recs[i].path and back[i].enh == recs[i].enh and back[i].plot == recs[i].plot
	print("save round trip %d towers %s" % [back.size(), "ok" if rt else "FAIL"])
	print("overdrives: parade dealt %.0f, charge dealt %.0f" % [od.parade, od.charge])
	var ok: bool = tk.n > 0 and B.stats.kills > 0 and rt and od.parade > 0 and od.charge > 0
	print("TOWERS BATTLE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
