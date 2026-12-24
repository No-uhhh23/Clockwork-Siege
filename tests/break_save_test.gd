extends SceneTree
## Save & Quit in the break after a won wave keeps that wave, what was built since and what still lay on the field (Battle.keep_break).
##   godot --headless --fixed-fps 60 --path . --script tests/break_save_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void:
	for i in n: await process_frame
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(20)
	var B := root.get_node("Battle"); var S := root.get_node("Save"); var U := root.get_node("UI"); var G := root.get_node("Game"); var L := root.get_node("Loot")
	var T := root.get_node("Towers"); var W := root.get_node("World"); var P := root.get_node("Possess"); var Ca := root.get_node("Castle"); var V: Dictionary = root.get_node("KsData").table("vows")
	S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().autoWave = false; S.data.unlocked = 3; S.data.run = null
	var built := func() -> int: return T.list.filter(func(t): return t.form).size()
	U.start_battle(1, null); await fr(20)
	B.wave = 6; B.state = "between"; B.next_wave = root.get_node("Waves").make(1, 7); B.start_wave(); await fr(5)
	ok(S.data.run is Dictionary and int(S.data.run.wave) == 6, "saved as wave 7 begins")
	T.build(W.plots[0], P.form_path(V[V.keys()[0]].form)); L.gold = 500.0
	# quit in the wave: the save made as it began
	G.to_title(); await fr(10); ok(int(S.data.run.wave) == 6, "left in wave 7: starts with wave 7 again")
	U.start_battle(1, S.data.run); await fr(20); ok(B.wave == 6 and built.call() == 0, "as it was: %d towers" % built.call())
	B.start_wave(); await fr(5)
	B.spawners.clear(); root.get_node("Enemies").clear(); B.wave_cleared(); await fr(3)
	ok(B.state == "between" and B.wave == 7, "wave 7 held")
	for i in 40:   # whatever is asked here is answered
		if U.choice_open: U.close_choice()
		await fr(1)
	T.build(W.plots[0], P.form_path(V[V.keys()[0]].form)); T.build(W.plots[1], P.form_path(V[V.keys()[9]].form)); L.gold = 432.0
	var rel: String = Ca.RELIC_DEFS[4].id; L.relics.clear(); L.drop_relic(30.0, 0.0, rel); L.drop_gear(20.0, 5.0, "tok_arms"); L.drop_coins(25.0, 0.0, 8.0, 100.0, 5)
	var arms: int = root.get_node("Arms").tok_n() if root.get_node("Arms").has_method("tok_n") else 0
	var own: int = S.data.castle.relics.size(); var rights: int = B.rights; var gate: float = B.gate
	G.to_title(); await fr(10)
	var run: Dictionary = S.data.run
	ok(int(run.wave) == 7 and run.towers.size() == 2, "left in the break: wave %d kept, %d towers" % [run.wave, run.towers.size()])
	ok(run.relics == [rel] and S.data.castle.relics.size() == own, "the relic still out is named, not taken: %s" % [run.relics])
	ok(int(run.gold) > 460 and int(run.gold) <= 540, "coins come in at half: 432 and %d" % (int(run.gold) - 432))
	ok(root.get_node("Arms").tok_n() == arms + 1 if root.get_node("Arms").has_method("tok_n") else true, "the upgrade on the field is taken")
	run = S.sanitize(JSON.parse_string(JSON.stringify(S.data))).run   # as from the disk
	U.start_battle(1, run); await fr(20)
	ok(B.state == "between" and B.wave == 7 and int(B.next_wave.w) == 8 and built.call() == 2 and B.rights == rights, "goes on before wave 8 with %d towers" % built.call())
	ok(L.relics.size() == 1 and L.relics[0].rel.id == rel and Vector2(L.relics[0].x, L.relics[0].z).length() > Ca.wall_r() + 1.0, "the relic lies outside the castle again")
	ok(absf(B.gate - gate) < 1.0, "the castle as it stood")
	G.to_title(); await fr(10); ok(int(S.data.run.wave) == 7 and S.data.run.relics.size() == 1 and int(S.data.run.gold) == int(run.gold), "in and out again: nothing gained, nothing lost")
	# closing the window
	U.start_battle(1, S.data.run); await fr(10); L.gold = 77.0; B.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST); ok(int(S.data.run.gold) == 77, "closing the window keeps it too")
	G.to_title(); await fr(10); var keep: Dictionary = S.data.run.duplicate(true)
	G.dev_enter(1); await fr(30); B.wave = 3; B.state = "between"; G.to_title(); await fr(10); ok(S.data.run.hash() == keep.hash(), "the Developer's World leaves it alone")
	# the castle's cards still open when the window closes: they come again, once
	U.start_battle(1, S.data.run); await fr(30); root.get_node("CastleCards").offer(); await fr(2); ok(U.asking == "cards", "the castle's cards are open")
	B.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST); ok(S.data.run.get("ask") == "cards", "closed with them open"); U.close_choice()
	run = S.data.run.duplicate(true); G.to_title(); await fr(10); ok(not S.data.run.has("ask"), "answered or put off: not asked again")
	U.start_battle(1, run); await fr(20); G.to_title(); await fr(10); ok(S.data.run.get("ask") == "cards", "left again before they were asked: still owed")
	U.start_battle(1, S.data.run); var n := 0
	while not U.choice_open and n < 900: await fr(1); n += 1
	ok(U.asking == "cards", "asked again after %.1f s" % (n / 60.0)); U.close_choice()
	G.to_title(); await fr(10)
	# another save read in, or everything erased, from the pause menu in a break: the battle he stood in is not written into it
	S.data.run.wave = 29; var code: String = S.export_code(); S.data.run.wave = 7; U.start_battle(1, S.data.run); await fr(10)
	S.import_code(code); G.to_title(); await fr(10); ok(int(S.data.run.wave) == 29, "a save read in keeps its own battle: %d" % S.data.run.wave)
	U.start_battle(1, S.data.run); await fr(10); S.reset(); B.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST); G.to_title(); await fr(10); ok(S.data.run == null, "an erased save stays empty")
	print("BREAK SAVE PASS" if fails == 0 else "BREAK SAVE FAIL"); quit(fails)
