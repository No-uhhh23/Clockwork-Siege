extends SceneTree
## What a realm pays: the Bot plays one REAL realm (castle held above half, as campaign_test) and this prints, every 5 waves, what
## it has brought: Weapon Upgrades, gear upgrades, kills, and the captain XP on offer (all kills: he takes his share of it).
## Run: godot --headless --path . --script tests/progress_sim.gd -- --realm=1 [--waves=50] [--max_time=4000]
## The numbers behind HANDOFF "Levelling and weapon power".
func _init() -> void:
	await process_frame
	var o := {"realm": "1", "waves": "50", "max_time": "4000"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: o[kv[0]] = kv[1]
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 3: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var S := root.get_node("Save"); var L := root.get_node("Loot")
	var W := root.get_node("Waves"); var Ar := root.get_node("Arms"); var C := root.get_node("Captain")
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = true
	var mi := int(o.realm) - 1
	S.data.unlocked = mi + 1
	S.data.castle = root.get_node("Castle").expected_castle(mi, false)   # the castle a player brings here
	G.start_battle(mi); G.bot.enable("random", 7 + mi); B.sword_start = false
	for pl in root.get_node("World").plots:
		if pl.tower == null: pl.open = int(pl.get("lvl", 1)) <= B.plot_tier
	var xp := [0.0, 0]
	root.get_node("Bus").on("bossDown", func(_e = null, _b = null, _c = null): xp[1] += 1)
	var H: Dictionary = root.get_node("KsData").table("horde")
	var seen := {}
	var t := 0.0; var last := 0
	while t < float(o.max_time) and B.active and B.wave <= int(o.waves):
		G.step_sim(1.0 / 30.0); t += 1.0 / 30.0
		if B.gate_max > 0: B.gate = maxf(B.gate, B.gate_max * 0.5)
		for g in L.gears.duplicate(): L.take_gear(g, "villager")
		for e in root.get_node("Enemies").list:   # XP each foe is worth to him, counted once when it first shows
			if seen.has(e.get_instance_id()): continue
			seen[e.get_instance_id()] = true
			xp[0] += 60.0 if e.boss else 25.0 if e.warlord else 12.0 if e.brute else float(C.CAP_XP.get(e.size, 2)) * float(H.xp) / maxf(0.01, e.lk) * float(W.siege.reward("xp"))
		if B.wave != last and (B.wave % 5 == 1 or B.state == "victory"):
			last = B.wave
			var gu := []
			for s in S.data.gear.slots: gu.append(int(S.data.gear.slots[s].u) + int(S.data.gear.slots[s].tok))
			print("PROG realm %d wave %d t %d: upgrades %d, gear %s, bosses+warlords %d, kills %d, XP on offer %d, cxp %d, castle level %d" % [mi + 1, B.wave, t, Ar.tok(), gu, xp[1], B.stats.kills, xp[0], B.stats.cxp, root.get_node("Castle").level])
			if seen.size() > 20000: seen.clear()
		if B.state in ["victory", "defeat"]: break
	print("PROG realm %d END %s wave %d t %d upgrades %d kills %d XP on offer %d cxp %d" % [mi + 1, B.state, B.wave, t, Ar.tok(), B.stats.kills, xp[0], B.stats.cxp])
	quit()
