extends SceneTree
## Whole-campaign QA (brief 16): the Bot plays REAL battles (not the attract sims) realm after realm through the real main scene,
## with save + resume mid-battle: at the chosen waves the autosave (SAVE.run) is taken, the battle is thrown away and started again
## from it (Game.start_battle(i, run), = Continue), and wave, castle HP, gold, towers and stats must come back as they were.
## A won realm must unlock the next; after the last realm it plays endless (Keep going) and NG+ realm 1.
## Fixed 1/30 s steps, no frames (like Game.simulate). Prints one line per realm and CAMPAIGN PASS / FAIL.
## Run: godot --headless --path . --script tests/campaign_test.gd -- [--realms=1-12] [--max_time=3600] [--resume=5,15,30] [--endless=4] [--ngp] [--hold=0]
## --hold (default on) keeps the castle above half (the bot plays no captain, so real battles are harder than V6.2's attract sims).
## PASS = no system error stalled a battle, every resume matched, every won realm unlocked the next one, endless + NG+ ran.
## (Losing a realm is not a FAIL: the bot plays no captain; the line says how far it got.)

var fails := []
var hold := true   # keep the castle standing (V6.2 DevMode's unbreakable wall) so the flow reaches victory; --hold=0 plays it straight
var G: Node; var B: Node; var S: Node; var TW: Node; var L: Node

func check(ok: bool, what: String) -> void:
	if not ok: print("  FAIL " + what); fails.append(what)

func step_until(pred: Callable, max_t: float) -> void:
	var t := 0.0
	while t < max_t and B.active and not pred.call():
		G.step_sim(1.0 / 30.0); t += 1.0 / 30.0
		if hold and B.gate_max > 0: B.gate = maxf(B.gate, B.gate_max * 0.5)

func tower_sig() -> Array:
	var a := []
	for t in TW.list: if t.form: a.append("%d %s/%s*%d" % [int(t.plot.i), t.form, t.vow, t.stars])
	a.sort()
	return a

func rec_sig(recs: Array) -> Array:
	var a := []
	for r in recs: a.append("%d %s/%s*%d" % [int(r.plot), r.path[-1] if r.path.size() else "", r.vow, int(r.stars)])
	a.sort()
	return a

## Game.start_battle turns the bot off (a player's battle); the bot plays it like V6.2's (Battle.sword_start off: ring 1 open)
func start(i: int, run: Variant, seed_: int) -> void:
	G.start_battle(i, run)
	G.bot.enable("random", seed_)
	B.sword_start = false
	for pl in root.get_node("World").plots:
		if pl.tower == null: pl.open = int(pl.get("lvl", 1)) <= B.plot_tier

func play(i: int, max_t: float, resume_at: Array, label: String) -> String:
	S.data.run = null
	start(i, null, 7 + i)
	G.bot.continue_free = false
	S.settings().autoWave = true
	var t0 := Time.get_ticks_msec()
	var resumed := 0
	for w in resume_at:
		# the autosave is written when a wave is cleared (state between, SAVE.run.wave = the wave to replay from)
		step_until(func(): return B.state in ["victory", "defeat"] or (B.wave >= int(w) and B.state == "between"), max_t)
		if B.wave < int(w): break
		if not B.active or B.state in ["victory", "defeat"] or not (S.data.get("run") is Dictionary): break
		var run: Dictionary = S.data.run.duplicate(true)
		var want := {"wave": int(run.wave), "gate": float(run.gate), "gold": int(run.gold), "towers": run.towers.size()}
		var sig := rec_sig(run.towers)
		start(i, run, 7 + i + int(w))
		if float(run.get("gateMax", 0.0)) > 0.0: want.gate *= B.gate_max / float(run.gateMax)   # (he rose a level since: as whole as it was left)
		var got := {"wave": B.wave, "gate": B.gate, "gold": int(L.gold), "towers": TW.list.size()}
		check(got.wave == want.wave, "%s resume wave %d: wave %d" % [label, want.wave, got.wave])
		check(absf(got.gate - want.gate) < 1.0 or got.gate >= B.gate_max - 0.5, "%s resume wave %d: castle %.0f vs saved %.0f" % [label, want.wave, got.gate, want.gate])
		check(got.gold == want.gold, "%s resume wave %d: gold %d vs saved %d" % [label, want.wave, got.gold, want.gold])
		check(got.towers == want.towers and tower_sig() == sig, "%s resume wave %d: towers %s vs %s" % [label, want.wave, tower_sig(), sig])
		resumed += 1
		print("  resumed at wave %d: castle %.0f/%.0f, gold %d, %d towers" % [B.wave, B.gate, B.gate_max, L.gold, TW.list.size()])
	step_until(func(): return B.state in ["victory", "defeat"], max_t)
	var res := "%s realm %2d: %-8s wave %2d/%d castle %4.0f/%4.0f kills %5d leaks %3d towers %2d resumed %d  (%.0fs wall)" % [label, i + 1, B.state, B.wave, B.waves_total(), B.gate, B.gate_max,
		B.stats.kills, B.stats.leaks, TW.list.size(), resumed, (Time.get_ticks_msec() - t0) / 1000.0]
	print(res)
	return B.state

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 3: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); S = root.get_node("Save"); TW = root.get_node("Towers"); L = root.get_node("Loot")
	var r0 := 1; var r1 := 12; var max_t := 3600.0; var resume_at := [5, 15, 30]; var endless := 4; var ngp := false
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv[0] == "realms": var rr := kv[1].split("-"); r0 = int(rr[0]); r1 = int(rr[rr.size() - 1])
		elif kv[0] == "max_time": max_t = float(kv[1])
		elif kv[0] == "resume": resume_at = Array(kv[1].split(",")).map(func(x): return int(x))
		elif kv[0] == "endless": endless = int(kv[1])
		elif kv[0] == "ngp": ngp = true
		elif kv[0] == "hold": hold = kv.size() < 2 or kv[1] != "0"
	S.data.story = {"intro": 2}
	S.settings().intros = false; S.settings().tips = false
	S.data.unlocked = r0
	var won := 0
	for i in range(r0 - 1, r1):
		check(int(S.data.get("unlocked", 1)) >= i + 1, "realm %d is unlocked when reached" % (i + 1))
		var st := play(i, max_t, resume_at, "CAMPAIGN")
		if st == "victory":
			won += 1
			check(int(S.data.unlocked) >= mini(12, i + 2), "winning realm %d unlocks the next (unlocked %d)" % [i + 1, S.data.unlocked])
			check(S.data.get("run") == null, "a won realm clears SAVE.run")
			if i == r1 - 1 and endless > 0:
				var w0: int = B.wave
				B.continue_free()
				step_until(func(): return B.state == "defeat" or B.wave >= w0 + endless, max_t)
				print("ENDLESS realm %d: %s at wave %d (from %d)" % [i + 1, B.state, B.wave, w0])
				check(B.free and B.wave > w0, "endless (Keep going) runs past wave %d" % w0)
		else:
			S.data.unlocked = maxi(int(S.data.get("unlocked", 1)), i + 2)   # the bot lost: open the next realm anyway and carry on
	if ngp:
		S.new_game_plus()
		check(S.ngp() >= 1, "NG+ starts (ngp %d)" % S.ngp())
		play(0, minf(max_t, 900.0), [5], "NG+")
	print("CAMPAIGN won %d of %d realms" % [won, r1 - r0 + 1])
	print("CAMPAIGN ", "PASS" if fails.is_empty() else "FAIL (%d)" % fails.size())
	quit(0 if fails.is_empty() else 1)
