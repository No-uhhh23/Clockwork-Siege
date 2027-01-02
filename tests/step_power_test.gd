extends SceneTree
## (Without zenjubo and tenbatsu: they deal in shares of a foe's life, and would kill the crowd that is measured.)
## Does a late castle hit as hard when the steps are longer? The life it takes from a standing crowd in ten game seconds at 60 to 15 steps a second, by tower.
##   godot --headless --path . --script tests/step_power_test.gd -- [--enh=28] [--secs=6] [--seed=5] [--only=choden: twelve of that vow, for a surer number]
## One tower alone swings by chance (49-142% from seed to seed: whom its rounds pierce): judge a vow by --only= and several seeds.
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora"]
const ORDER := [30.0, 20.0, 15.0, 30.0, 60.0]   # (the first only brings the towers up to speed: some quicken as they kill)
var SET := ["tamakui", "ippatsu", "tenrai", "ippatsu", "ougon", "raihou", "takemikazuchi", "takemikazuchi", "choden", "raihou", "namari", "raihou"]
func _init() -> void:
	await process_frame
	var enh := 28; var secs := 6.0; var sd := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): SET.fill(a.get_slice("=", 1))
		if a.begins_with("--seed="): sd = int(a.get_slice("=", 1))
		if a.begins_with("--enh="): enh = int(a.get_slice("=", 1))
		if a.begins_with("--secs="): secs = float(a.get_slice("=", 1))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var P := root.get_node("Possess"); var V: Dictionary = root.get_node("KsData").table("vows")
	var S := root.get_node("Save"); S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false
	G.start_battle(4, null)
	for i in 5: await process_frame
	paused = true
	var W := root.get_node("World"); var ts := []
	for i in SET.size():
		var pl: Variant = W.plots[i]; pl.open = true
		var t: Variant = G.raise_tower(pl, P.form_path(str(V[SET[i]].form))[0], true)
		for f in P.form_path(str(V[SET[i]].form)).slice(1) + [SET[i]]: t.choose(f, false)
		t.enh = enh; t.stars = 29; t.xp = -1e15; t.compute_stats(); ts.append(t)
	var KS: Script = load("res://scripts/combat/ks.gd"); KS.spread = true
	var res := {}
	for hz in ORDER:
		seed(sd); E.clear(); root.get_node("Combat").clear()
		for i in 260:
			var p: GamePath = B.paths[i % B.paths.size()]
			var e: Foe = E.spawn(KINDS[i % 8], p, p.ext_s + 20.0 + (i % 65), (i % 5) - 2.0, {"grown": true})
			if e: e.hp = 1e15; e.max_hp = 1e15; e.plates = 0.0; e.stun_t = 1e6
		for i in int(3.0 * hz): G.step_sim(1.0 / hz)
		for t in ts: t.dmg_total = 0.0
		var t0 := Time.get_ticks_usec()
		for i in int(secs * hz):
			G.step_sim(1.0 / hz)
			if i % 5 == 0: for e: Foe in E.list: e.hp = 1e15
		B.gate = B.gate_max
		res[hz] = ts.map(func(t): return t.dmg_total / secs)
		print("CROWD %d foes left, life %.4f" % [E.list.size(), E.list.reduce(func(a, e): return a + e.hp / 1e15, 0.0)])
		print("RATES ", ts.map(func(t): return "%s %.1f" % [t.vow, t._shot_hz * t.rate_mul()]))
		print("POWER at %d steps a second: %.1f ms a step" % [hz, (Time.get_ticks_usec() - t0) / 1000.0 / int(secs * hz)])
	var sum := [0.0, 0.0, 0.0]
	for i in ts.size():
		var a: float = res[60.0][i]; var b: float = res[30.0][i]; var c: float = res[20.0][i]; sum[0] += a; sum[1] += b; sum[2] += c
		print("POWER %-14s %10.0f a second at 60; 30: %3.0f%%  20: %3.0f%%  (20 against 30: %3.0f%%)" % [SET[i], a, 100 * b / maxf(1, a), 100 * c / maxf(1, a), 100 * c / maxf(1, b)])
	var l15: float = res[15.0].reduce(func(a, x): return a + x, 0.0); var k15 := 0.0
	for i in ts.size(): k15 += minf(res[15.0][i] / maxf(1.0, res[30.0][i]), 1.5) / ts.size()
	print("POWER all: 20 against 30: %.0f%%, 15 against 30: %.0f%%" % [100 * sum[2] / sum[1], 100 * l15 / sum[1]])
	var low := 1e9; var part := 0.0; var n := 0
	for i in ts.size():
		if res[30.0][i] <= 0.0: continue
		var k: float = res[20.0][i] / res[30.0][i]; low = minf(low, k); part += minf(k, 1.5); n += 1
	var ok := part / n > 0.85 and part / n < 1.25 and k15 > 0.85 and k15 < 1.25
	print("POWER mean of the towers at 15 steps: %.0f%%  %s" % [100 * k15, res[15.0].map(func(x): return roundi(x / 1e4))])
	print("POWER mean of the towers: %.0f%%, the least %.0f%%  %s" % [100 * part / n, 100 * low, "PASS" if ok else "FAIL"]); quit(0 if ok else 1)
