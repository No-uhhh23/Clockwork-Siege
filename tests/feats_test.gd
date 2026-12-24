extends SceneTree
## Streaks, the wave held, what comes next and the early call (scripts/game/feats.gd, scripts/hud/next_wave.gd), in a real battle without drawing.
## godot --headless --path . --fixed-fps 60 --script tests/feats_test.gd        ->  FEATS PASS / FAIL
var fails := 0
var B: Node; var G: Node; var C: Node; var H: Node; var E: Node; var L: Node; var S: Node; var P: Node; var BusN: Node
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func calm() -> void: root.get_node("Waves").siege.wd = {}   # no charges from the siege director
func fr(n: int) -> void: for i in n: await process_frame
func foes(n: int, r := 30.0) -> Array:
	var W := root.get_node("Waves"); var out := []
	for i in n:
		var p = B.paths[i % B.paths.size()]
		var e = E.spawn("kohitsuji", p, p.L * 0.5, 0.0, {"hp_mul": 1e6, "spd_mul": 0.01})
		if e: out.append(e)
	return out
func slay(l: Array) -> void: for e in l: E.damage(e, 1e12, "blade", C.strike_src(), {})
func banner_text() -> String:
	var s := ""
	for q in H.banner_l.find_children("*", "", true, false):
		if q is Label: s += q.text + "|"
		elif q is RichTextLabel: s += q.get_parsed_text() + "|"
	return s.to_upper()
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	B = root.get_node("Battle"); G = root.get_node("Game"); C = root.get_node("Captain"); H = root.get_node("Hud"); E = root.get_node("Enemies")
	L = root.get_node("Loot"); S = root.get_node("Save"); P = root.get_node("Possess"); BusN = root.get_node("Bus")
	for i in 900:
		await process_frame
		if B.active and B.attract: break
	BusN.emit("captainKill"); BusN.emit("possessKill", 1)
	ok(G.feats.live() == 0, "the title's battle counts nothing")
	ok(S.data.codex.enemies.is_empty(), "and opens no codex page")
	S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().autoWave = false
	S.data.tutorial.erase("earlyCall")
	root.get_node("UI").start_battle(1, null)
	for i in 900:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	B.wave = 6; B.state = "between"; B.next_wave = root.get_node("Waves").make(1, 7); B.open_intermission(7)
	await fr(20)
	ok(H.ahead.visible and H.ahead.get_child_count() > 0 and H.ahead.get_child_count() <= 5, "the coming wave shows (%d kinds)" % H.ahead.get_child_count())
	var AH: Script = load("res://scripts/hud/next_wave.gd"); var AT: Dictionary = root.get_node("KsData").table("foe_atlas"); var lost := {}
	for mi in 12: for w in range(1, 56):
		for k in AH.kinds(root.get_node("Waves").make(mi, w)):
			if not AT.at.has(k[0]): lost[k[0]] = 1
	ok(lost.is_empty(), "every foe of 12 realms x 55 waves has a picture %s" % [lost.keys()])
	# the early call pays once
	var eg: int = B.early_gold(); var g0: float = L.gold
	ok(eg > 0 and not H.ready_l.get_parsed_text().contains("now:"), "early pay %d, untold before he has found it" % eg)
	B.call_wave()
	ok(is_equal_approx(L.gold - g0, eg), "and it is what he gets (%.0f)" % (L.gold - g0))
	ok(B.early_gold() == 0 and not B.call_wave(), "only once")
	ok(S.data.tutorial.get("earlyCall", 0) == 1, "found")
	await fr(5); ok(not H.ahead.visible, "the pictures leave when the wave starts")
	ok(foes(1).size() == 1 and S.data.codex.enemies.has("kohitsuji"), "a foe he meets gets its codex page")
	# a streak
	B.spawners.clear(); E.clear(); calm(); var keep := foes(1)   # (an empty field would end the wave)
	G.feats._wave_new(); L.coins.clear(); C.hp = C.hp_max * 0.5
	var F: RefCounted = G.feats; F.n = 0; F.last_t = -99.0
	slay(foes(9)); ok(F.live() == 9 and F.next_mark == 0, "nine foes, a streak of %d" % F.live())
	var hp0: float = C.hp
	L.drop_coins(C.x + 10, C.y + 1, C.z, 10, 3); for c in L.coins: c.t = 1.0
	slay(foes(1))
	ok(F.next_mark == 1 and L.coins.filter(func(c): return c.st == 2).size() >= 3, "ten: the coins fly in")
	ok(is_equal_approx(C.hp, hp0), "no health at ten")
	for i in 15: BusN.emit("captainKill")
	ok(F.next_mark == 2 and C.hp > hp0 and C.hp < hp0 + C.hp_max * 0.08, "twenty-five: a breath of health (%.0f%% > %.0f%%)" % [50.0, 100 * C.hp / C.hp_max])
	await fr(3); ok(H.foot.streak_l.visible or not H.foot.visible, "shown by the crosshair: %s" % H.foot.streak_l.text)
	for i in 4000:
		await process_frame
		if F.live() == 0: break
	ok(F.live() == 0, "gone after a pause")
	slay(foes(1)); ok(F.live() == 1 and F.next_mark == 0, "and it starts again at one")
	# the last blow and the wave held
	G.slow_mo_t = 0.0; B.stats.gold += 100; g0 = L.gold; var sg: float = B.stats.gold
	C.iframe_t = 0.0; S.settings().reduceFlash = ""
	slay(keep)
	ok(G.slow_mo_t > 0.0, "the last foe falls slowly (%d left, state %s, spawners %d, owed %s)" % [E.list.filter(func(q): return q.alive).size(), B.state, B.spawners.size(), root.get_node("Frac").owed])
	await fr(20)
	var bt := banner_text(); ok(bt.contains("WAVE 7 HELD") and bt.contains("YOU BROKE") and bt.contains("UNTOUCHED"), "the banner: %s" % bt)
	ok(L.gold > g0, "an untouched castle pays")
	await fr(90); ok(G.slow_mo_t <= 0.0, "the clock runs again")
	B.next_wave = root.get_node("Waves").make(1, 8); B.start_wave(); B.spawners.clear(); calm(); keep = foes(2); await fr(2)
	B.stats.batter = float(B.stats.get("batter", 0)) + 5.0; g0 = L.gold
	paused = true; slay([keep[0]]); slay([keep[1]]); ok(G.slow_mo_t <= 0.0, "no slow motion under a menu"); paused = false
	for i in 200:
		await process_frame
		if B.state == "between": break
	await fr(3); bt = banner_text(); ok(bt.contains("WAVE 8 HELD") and not bt.contains("UNTOUCHED"), "a castle that was hit gets no bonus: %s" % bt)
	# auto-skip: the banner only where it can be read to the end
	for sp in [1.0, 3.0]:
		S.settings().autoWave = true; G.speed = sp; B.between_t = B.AUTO_T
		for c in H.banner_l.get_children(): if c.has_meta("banner"): c.free()
		H._pre = null; H.wave_held(8, "x"); ok(banner_text().contains("HELD") == (sp < 3.0), "auto-skip at x%d: %s" % [sp, "shown" if sp < 3.0 else "left out"])
	S.settings().autoWave = false; G.speed = 1.0
	# the drum: both the pay and the clock, and its text set no more than once a second
	B.bonus_t = 15.0; B.between_t = 100.0; H._c.erase("ready"); H._update_ready()
	var t1: String = H.ready_l.get_parsed_text(); ok(t1.contains("now: +") and t1.contains("1:40"), "the drum says both: %s" % t1.replace("\n", " / "))
	B.bonus_t = 14.0; B.between_t = 99.0; H._update_ready(); ok(H.ready_l.get_parsed_text() == t1, "not set again at once")
	OS.delay_msec(920); H._update_ready(); ok(H.ready_l.get_parsed_text() != t1, "but a second later")
	# from a tower's seat it goes on
	B.start_wave(); B.spawners.clear(); calm(); keep = foes(1); await fr(2)
	F.n = 7; F.last_t = B.total_time; BusN.emit("possessKill", 1); ok(F.live() == 8, "the streak goes on inside a tower")
	print("FEATS PASS" if fails == 0 else "FEATS FAIL (%d)" % fails); quit(1 if fails else 0)
