extends SceneTree
## Bosses + Spill + HeartBoss on the real Battle / Enemies / Towers (map 0, a tower on every plot). Each of the 15 bosses (the four
## engines, the Long Shadow, the ten giants) is spawned 40 m out from the castle and run for a while: it must act (bossAct), draw its
## red telegraphs, hurt towers and batter the wall, raise its seal and lose it to the captain's blows, spill its horde, and on death
## be taken off the field and pour out the rest. Then a heart warden pays out. Prints BOSSES PASS.
## Run: godot --headless --path . --script tests/bosses_test.gd -- [--only=kagebo,gasha] [--secs=45]

var fails := []

func check(ok: bool, what: String) -> void:
	if not ok: fails.append(what); print("  FAIL ", what)

func _init() -> void:
	await process_frame
	var only := []; var secs := 60.0
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and kv[0] == "only": only = kv[1].split(",")
		if kv.size() == 2 and kv[0] == "secs": secs = float(kv[1])
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var Bo: Node = root.get_node("Bosses")
	var TW: Node = root.get_node("Towers"); var C: Node = root.get_node("Combat"); var bus: Node = root.get_node("Bus")
	var HB: Node = root.get_node("HeartBoss"); var D: Node = root.get_node("KsData")
	C.E = E; C.auto_tick = false; TW.auto_tick = false; root.get_node("Possess").auto_tick = false
	B.manual = true; Bo.manual = true
	B.start(0)
	B.state = "wave"
	var plots: Array = B.map.plots
	var built := 0
	for p in plots:
		var t: Tower = TW.create({"x": float(p[0]), "z": float(p[1]), "y": KsU.ground_y(p[0], p[1])})
		t.choose(["onmyo", "yagura"][built % 2]); built += 1
	var acts := {}; var seals := {}
	bus.on("bossAct", func(e = null, what = null, _c = null): acts[str(what)] = acts.get(str(what), 0) + 1)
	bus.on("bossSeal", func(_e = null, what = null, _c = null): seals[str(what)] = seals.get(str(what), 0) + 1)
	var ids: Array = D.table("boss_defs").keys()
	if only.size(): ids = ids.filter(func(i): return only.has(i))
	var dt := 1.0 / 30.0
	for id in ids:
		acts.clear(); seals.clear()
		E.clear(); Bo.clear(); C.clear()
		for t in TW.list: t.dur = t.dur_max; t.broken = false; t.jam_t = 0.0
		B.gate = 1e9; B.state = "wave"; B.spawners = []
		var giant: bool = D.table("boss_defs")[id].has("g") or id == "kagebo"
		var path: GamePath = B.path_for(0)
		var e: Foe = E.spawn(id, path, maxf(0.0, path.L - 45.0), 0.0, {"scale": float(D.table("giant").full) if giant else 0.0, "hp_mul": 40.0})
		check(e != null and Bo.inst.has(e.uid), id + ": spawned and drawn by Bosses")
		var n0: int = E.list.size(); var max_n := n0; var marks_seen := 0; var r0: int = Bo.rings_drawn; var t_sim := 0.0; var gate0: float = B.gate
		var dur0 := 0.0
		for t in TW.list: dur0 += t.dur
		var seal_broken := false
		while t_sim < secs and e.alive:
			B.step(dt); Bo.g_tick(dt); t_sim += dt
			if int(t_sim * 30) % 3 == 0: Bo.render(); Bo.marks.step(dt * 3)
			marks_seen = maxi(marks_seen, Bo.marks.items.size() + Bo.rings_drawn - r0)   # FX draws the rings when it is there
			max_n = maxi(max_n, E.list.size())
			var s: Dictionary = e.boss_state
			if s.seal_t > 0.0 and not seal_broken and fmod(t_sim, 0.3) < dt:   # the captain's blade on the seal
				E.damage(e, 50.0, "melee", {"kind": "captain"})
				if s.exposed_t > 0.0: seal_broken = true
		var dur1 := 0.0
		for t in TW.list: dur1 += t.dur
		var a_sum := 0
		for k in acts: a_sum += acts[k]
		var gate_lost: float = 1e9 - B.gate
		print("%-12s wall %-5s acts %-40s seal %-28s marks %3d foes %3d->%3d  towers -%5.0f  gate -%5.1f" % [id, str(e.at_wall), str(acts), str(seals), marks_seen, n0, max_n, dur0 - dur1, gate_lost])
		check(a_sum > 0 or dur0 - dur1 > 0.0, id + ": acted (bossAct or towers hurt)")
		check(seals.get("up", 0) > 0, id + ": raised its seal")
		check(seals.get("broken", 0) > 0, id + ": the captain broke its seal")
		check(max_n > n0 + 3, id + ": spilled a horde")
		if giant: check(marks_seen > 0, id + ": red telegraphs drawn")
		if giant: check(dur0 - dur1 > 0.0 or gate_lost > 0.0, id + ": its blows landed (towers or wall)")
		# death: off the field, the rest pours out
		if e.alive:
			var n1: int = E.list.size()
			E.kill(e, null)
			Bo.render()
			check(not Bo.inst.has(e.uid), id + ": removed on death")
			check(Bo.falls.size() > 0 or (root.has_node("Frac") and root.get_node("Frac").big.size() > 0), id + ": topples (or Frac broke it open)")
			check(E.list.size() > n1 - 1, id + ": the dying spill")
		for i in 160: Bo._fall_step(1.0 / 30.0)
	# a heart warden: full hearts -> gold; two hearts -> one back
	for hearts in [3, 2]:
		E.clear(); B.state = "wave"; B.hearts = hearts
		var w: Foe = E.spawn("kohitsuji", B.path_for(0), 30.0, 0.0, {"heart": 1, "scale": 2.0})
		HB.init(w, 1)
		check(HB.list.size() == 1, "heart warden wears a heart")
		var LT: Node = root.get_node("Loot")
		var g0: float = LT.gold + (LT.coins.size() if LT.get("coins") != null else 0)
		E.kill(w, null)
		for i in 90: HB._process(1.0 / 30.0)
		var g1: float = LT.gold + (LT.coins.size() if LT.get("coins") != null else 0)
		if hearts == 3: check(g1 > g0, "a full-hearted warden's heart shatters into gold (gold + coins %d -> %d)" % [g0, g1])
		else: check(B.hearts == 3, "a warden's heart is regained (%d)" % B.hearts)
	# the close-up: FoeIntro circles the heart; a skip pays out at once
	var Hd: Node = root.get_node("Hud")
	Hd.build()
	E.clear(); B.state = "wave"; B.hearts = 2
	var w2: Foe = E.spawn("kohitsuji", B.path_for(0), 30.0, 0.0, {"heart": 1, "scale": 2.0})
	HB.init(w2, 1); E.kill(w2, null)
	var I: Control = Hd.intro
	check(I.cur is Dictionary and I.cur.get("heart") is Dictionary, "the heart close-up starts")
	for i in 20: HB._process(1.0 / 30.0); Hd.update(1.0 / 30.0)
	if I.cur is Dictionary: I.finish()
	HB._process(1.0 / 30.0)
	check(B.hearts == 3, "a skipped close-up pays out at once (%d)" % B.hearts)
	for i in 120: HB._process(1.0 / 30.0)
	check(HB.drops.is_empty(), "the heart and its tag are cleared")
	print("BOSSES PASS" if fails.is_empty() else "BOSSES FAIL %d: %s" % [fails.size(), ", ".join(fails)])
	quit(0 if fails.is_empty() else 1)
