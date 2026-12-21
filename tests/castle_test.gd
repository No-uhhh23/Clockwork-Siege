extends SceneTree
## Headless check of Castle + Walls (+ Keep when present):
##  1. the exported looks: stages 1, 10, 25, 50 (+ works, outer wall, guns) load and carry their numbers;
##  2. the logic: health from the profile, outer wall sections take the blows first, breaches open and mend, upgrades, works;
##  3. a seeded headless battle on a map with stand-in turrets (as tests/battle_test.gd), first against the stage-1 CastleStub,
##     then against the real castle (a fresh profile, so the save is never touched): the real castle must hold at least as long.
## Run: godot --headless --path . --script tests/castle_test.gd -- [--map=0] [--waves=15] [--profile=fresh|expected]
## Prints CASTLE PASS / CASTLE FAIL.

class Turret:
	var x := 0.0
	var z := 0.0
	var dps := 30.0
	var rng := 18.0
	func credit(_d: float, _e, _dot) -> void: pass
	func on_kill(_e) -> void: pass

var ok := true

func check(c: bool, what: String) -> void:
	if not c:
		ok = false; print("FAIL: ", what)

func _init() -> void:
	await process_frame
	var map := 0
	var waves := 15
	var profile := "fresh"
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() != 2: continue
		if kv[0] == "map": map = int(kv[1])
		if kv[0] == "waves": waves = int(kv[1])
		if kv[0] == "profile": profile = kv[1]
	var C: Node = root.get_node("Castle")
	var B: Node = root.get_node("Battle")
	# 1. looks
	for s in [1, 10, 25, 50]:
		C.castle_stage(s, {"cannon": 3, "walls": 10, "stakes": 9, "shrine": 2, "gate": 1}, "gun")
		var tris := 0
		for mi in C.view.group.find_children("*", "MeshInstance3D", true, false):
			if mi.visible and mi.mesh: for si in mi.mesh.get_surface_count(): tris += mi.mesh.surface_get_array_index_len(si) / 3
		print("stage %2d  tier %d  wall r %.2f  outer r %.2f  top %.1f  hp %d  tris %d  perim %s" % [s, C.level, C.wall_r(), C.outer_r(), C.top, C.max_hp(), tris, C.view.perim_scene_key])
		check(tris > 1000, "stage %d has a model" % s)
		check(C.view.perim != null, "stage %d has its outer wall" % s)
	check(C.castle_stage(50) == 50 and C.level == 6 and C.keep_tier() == 5, "stage 50 is tier 6 with keep tier V")
	# the ascension parts and the banners are drawn
	C.castle_stage(40, {"walls": 8}, "gun")
	for k in C.ASC: C.P.asc[k] = int(C.ASC[k].max)
	C.P.rlv = 200
	C.recalc(); C.rebuild(true); C.reset_perim()
	var parts: int = C.view.asc.get_child_count() if C.view.asc else 0
	print("stage 40, every ascension at max: %d parts, %d banners" % [parts, C.view.ban_shown])
	check(parts > 100, "the ascension parts are drawn")
	check(C.view.ban_shown >= 50, "the banners are raised")
	# 2. logic
	C.castle_stage(12, {"walls": 4, "stakes": 2}, null)
	check(C.sec.filter(func(s): return s.on).size() == 4, "4 outer wall sections stand")
	C.castle_stage(1)
	check(absf(C.castle_hp_of(C.P) - 160.0) < 0.01, "a fresh castle has V6.2's 160 integrity")
	C.castle_stage(12, {"walls": 4, "stakes": 2}, null)
	var before: float = C.max_hp()
	C.gain_upgrades(30, "test")
	check(C.max_hp() >= before, "upgrades never lower the walls")
	check(C.shop_cost("walls") == 25.0, "workshop price = V6.2 shopCost")
	# 2b. the keep: each tree's model loads and a manned shot hurts foes
	_keep_check(map)
	# 2c. castle cards + boons
	_cards_check(map)
	# 2d. the workshop's sky artillery: trebuchets, mortars, sky missiles
	_sky_check()
	# 3. battle: stub castle, then the real one
	var stub := _battle(map, waves, true, profile)
	var real := _battle(map, waves, false, profile)
	print("map %d: stub castle held %d waves (%s, %d kills); real castle held %d waves (%s, %d kills, stage %d, works %s)" % [map, stub.waves, stub.state, stub.kills, real.waves, real.state, real.kills, real.stage, real.works])
	print("castle guns dealt %.0f damage" % real.castle_dmg)
	check(real.waves >= stub.waves, "the real castle holds at least as long as the stub")
	# the castle's guns on their own short run (a short --waves battle can end before the castle has any works to shoot with)
	var gp: Dictionary = C.expected_castle(4, false)
	gp.works = {"cannon": 2, "walls": 4}
	var guns := _battle(map, 2, false, profile, gp)
	print("castle guns dealt %.0f damage in 2 waves (stage %d, works %s)" % [guns.castle_dmg, guns.stage, guns.works])
	check(guns.castle_dmg > 0, "the castle's own guns hit foes")
	print("CASTLE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func _battle(map: int, waves: int, stub: bool, profile: String, over: Dictionary = {}) -> Dictionary:
	var C: Node = root.get_node("Castle")
	var B: Node = root.get_node("Battle")
	var E: Node = root.get_node("Enemies")
	var G: Node = root.get_node_or_null("Game")
	var fr: Node = root.get_node_or_null("Frac")
	if fr: fr.owed = 0
	C.sim_p = C.fresh_castle() if profile == "fresh" else C.expected_castle(map, false)
	if not over.is_empty(): C.sim_p = over
	if stub: C.name = "CastleOff"
	B.manual = true
	seed(20261220)
	B.start(map)
	var turrets: Array = []
	for p in B.map.plots:
		var t := Turret.new(); t.x = p[0]; t.z = p[1]; turrets.append(t)
	var dt := 1.0 / 30.0
	var t_sim := 0.0
	while B.wave <= waves and t_sim < 5400.0:
		if B.state == "between":
			if B.wave >= waves: break
			B.call_wave()
		if B.state in ["victory", "defeat", "breach"]: break
		for t in turrets:
			t.dps = 30.0 * (1.0 + 0.4 * B.wave)
			var e = E.find(t.x, t.z, t.rng, "first")
			if e: E.damage(e, t.dps * dt, "pierce", t)
		if fr: fr.update(dt)   # FX steps Frac on frames, and this loop draws none: a giant's spill would hold the wave for good
		if G: G.step_sim(dt)   # Battle.step + Towers, Combat, Castle... (SIM_SYS), as in the game
		else:
			B.step(dt); C.update(dt)
		t_sim += dt
	var held: int = B.wave - (1 if B.state in ["defeat", "breach"] else 0)
	# only the castle's own guns credit Battle.stats.dmg here (the stand-in turrets keep theirs)
	var out := {"waves": held, "state": B.state, "kills": B.stats.kills, "stage": C.stage(), "works": C.P.works.duplicate(), "castle_dmg": float(B.stats.get("dmg", 0))}
	B.cleanup()
	if stub: C.name = "Castle"
	return out

func _keep_check(map: int) -> void:
	var C: Node = root.get_node("Castle")
	var B: Node = root.get_node("Battle")
	var K: Node = root.get_node_or_null("Keep")
	var E: Node = root.get_node("Enemies")
	var G: Node = root.get_node_or_null("Game")
	if K == null: return
	for tr in ["gun", "tesla", "throne"]:
		for s in [6, 30, 50]:
			C.castle_stage(s, {}, tr)
			check(K.weapon != null and K.head != null, "keep %s at stage %d has its model (%s)" % [tr, s, K.model_key()])
		B.manual = true
		seed(7)
		B.start(map)
		B.call_wave()
		var dt := 1.0 / 30.0
		var t := 0.0
		var e: Variant = null
		while t < 40.0:
			if G: G.step_sim(dt)
			else: B.step(dt)
			t += dt
			e = E.find(0, 0, 60.0, "close", {})
			if e: break
		check(e != null, "foes come near the keep (%s)" % tr)
		if e:
			var hp0: float = e.hp
			var d0 := float(B.stats.get("dmg", 0))
			check(K.enter(), "the captain mans the keep (%s)" % tr)
			K.aim_target = e
			K.fire(1.0, Vector3(e.x, e.y, e.z))
			for i in 90:
				if G: G.step_sim(dt)
				else: B.step(dt)
			var d1 := float(B.stats.get("dmg", 0))
			print("keep %s tier %d: shot dealt %.0f (foe hp %.0f -> %.0f)" % [tr, K.tier(), d1 - d0, hp0, e.hp])
			check(d1 > d0, "the %s's shot hurts foes" % tr)
			if tr == "throne":   # Z: your own rifle from the keep (V6.2 batch 39), once the spear line is found
				var A: Node = root.get_node_or_null("Arms")
				if A: A.grant("spear")
				K.toggle_rifle()
				check(K.rifle, "Z swaps the keep's weapon for your own rifle")
				e = E.find(0, 0, 80.0, "close", {})
				if e:
					var d2 := float(B.stats.get("dmg", 0)); var hp2: float = e.hp
					var shot := false
					for i in 120:   # hold the trigger: the breech loads (0.25 s), then it fires (up to 3 shots: the foe weaves ~55 m off, one can miss by a hair)
						if float(B.stats.get("dmg", 0)) <= d2 and KsU.alive(e):
							K.aim_target = e
							K.rifle_update(dt, Vector3(e.x, e.y, e.z), true)
							shot = shot or K.rifle_cd > 0.5
						if G: G.step_sim(dt)
						else: B.step(dt)
					var d3 := float(B.stats.get("dmg", 0))
					print("keep rifle (%s): shot dealt %.0f (foe hp %.0f -> %.0f)" % [K.rifle_gun().ST.name, d3 - d2, hp2, e.hp])
					check(shot and d3 > d2, "the keep rifle's shot hurts foes")
				K.toggle_rifle()
				check(not K.rifle, "Z again goes back to the keep's weapon")
			K.exit(true)
		B.cleanup()

func _cards_check(map: int) -> void:
	var C: Node = root.get_node("Castle")
	var B: Node = root.get_node("Battle")
	var CC: Node = root.get_node_or_null("CastleCards")
	var Bn: Node = root.get_node_or_null("Boons")
	var E: Node = root.get_node("Enemies")
	var G: Node = root.get_node_or_null("Game")
	if CC == null or Bn == null: return
	C.castle_stage(10, {}, "gun")
	B.manual = true
	seed(11)
	B.start(3)
	var rars := {}
	for i in 40:
		B.wave = 3 + i * 3
		var cards: Array = CC.deal(3)
		check(cards.size() >= 3, "a deal has three cards")
		for c in cards: rars[c.rar] = int(rars.get(c.rar, 0)) + 1
		CC.take(cards[randi() % cards.size()], true)
	print("40 deals on realm 4: ", rars, "  castle asc ", C.P.asc, " boons ", C.P.boon, " works ", C.P.works)
	check(rars.has("common") and rars.has("rare") and rars.has("epic"), "deals mix the rarities")
	B.cleanup()
	# every active boon at full strength, one wave on realm 4: they must hurt foes, and the phoenix must lift the castle once
	C.castle_stage(10, {}, "gun")
	for k in ["dragon", "storm", "comet", "oil", "volley", "bell", "kami", "e_stars", "phoenix"]: C.P.boon[k] = 3
	B.manual = true
	seed(12)
	B.start(3)
	B.wave = 5
	B.call_wave()
	var dt := 1.0 / 30.0
	var d0 := float(B.stats.get("dmg", 0))
	for i in 30 * 60:
		if G: G.step_sim(dt)
		else: B.step(dt)
		if B.state != "wave": break
	var d1 := float(B.stats.get("dmg", 0))
	print("boons: castle + boons dealt %.0f in a wave on realm 4 (dragon flew: %s)" % [d1 - d0, Bn.dr.size() > 0])
	check(d1 - d0 > 500, "the boons hurt foes")
	B.gate = 0.0
	var rose: bool = Bn.rise()
	check(rose and B.gate > 0, "the phoenix lifts the castle")
	B.cleanup()

func _sky_check() -> void:
	var C: Node = root.get_node("Castle")
	var B: Node = root.get_node("Battle")
	var SM: Node = root.get_node_or_null("SkyMissiles")
	var G: Node = root.get_node_or_null("Game")
	if SM == null: return
	for L in [1, 12, 25]:
		C.castle_stage(10, {}, null)
		C.P.shop["missiles"] = L
		B.manual = true
		seed(13)
		B.start(3)
		B.wave = 4
		B.call_wave()
		var f0: int = SM.fired
		var h0: float = SM.hits
		var dt := 1.0 / 30.0
		for i in 30 * 40:
			if G: G.step_sim(dt)
			else: B.step(dt)
			if B.state != "wave": break
		print("sky artillery level %d (%s): %d shots, %.0f damage, %d racks" % [L, SM.SKY_STAGES[SM.stage(L)].kind, SM.fired - f0, SM.hits - h0, SM.racks.size()])
		check(SM.fired > f0 and SM.hits > h0, "the %s hit foes" % SM.SKY_STAGES[SM.stage(L)].kind)
		check(SM.racks.size() == 4, "four pads on the wall")
		B.cleanup()
