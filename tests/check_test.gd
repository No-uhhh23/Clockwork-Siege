extends SceneTree
## A lost realm taken up again from its last 10th wave (Battle.check_wave, SAVE.checks): what is kept, paid, dropped; old saves; save codes; the real battle.
## godot --headless --path . --script tests/check_test.gd   ->  CHECK PASS / FAIL
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var B := root.get_node("Battle"); var S := root.get_node("Save"); var U := root.get_node("UI"); var G := root.get_node("Game"); var L := root.get_node("Loot"); var T := root.get_node("Towers")
	for i in 900:
		await process_frame
		if B.active and B.attract: break
	S.dev_on = true; S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().autoWave = false
	S.data.erase("checks"); S.data = S.sanitize(S.data.duplicate(true)); ok(S.data.checks == {}, "an old save has none")
	S.data.checks = {"a": 5, "b": {"v": 3}, "c": {"v": 4, "map": 0, "wave": 9, "stats": {}}, "e": {"v": 4, "map": null, "wave": 9, "stats": {}}, "d": {"v": 4, "wave": 9}}; S.data = S.sanitize(S.data.duplicate(true)); ok(S.data.checks.keys() == ["c"], "broken ones are dropped")
	S.data.checks = {}
	var id: String = root.get_node("Waves").MAPS[1].id; S.data.unlocked = 3
	U.start_battle(1, null); await fr(20)
	var P := root.get_node("Possess"); var W := root.get_node("World"); var V: Dictionary = root.get_node("KsData").table("vows")
	var go := func(w: int) -> void:   # wave w begins
		B.wave = w - 1; B.state = "between"; B.next_wave = root.get_node("Waves").make(1, w); B.start_wave()
	go.call(9); ok(B.check_wave(id) == 0, "nothing kept at wave 9")
	for i in 3: T.build(W.plots[i], P.form_path(V[V.keys()[i * 9]].form))
	L.gold = 777; B.hearts = 1; B.gate = 5.0; B.stats.wavesCleared = 9
	ok(B.last_heart_words().contains("starts over"), "before that the last heart costs the map")
	var told := [0]; root.get_node("Bus").on("checkKept", func(w = null, _b = null, _c = null): told[0] = w * 100 + told[0] % 100 + 1)
	go.call(10); ok(B.check_wave(id) == 10, "wave 10 is kept"); B.snapshot(); ok(told[0] == 1001 and B.last_heart_words().contains("wave 10"), "and he is told once: %s" % B.last_heart_words())
	T.build(W.plots[3], P.form_path(V[V.keys()[0]].form)); L.gold = 5
	go.call(14); B.stats.wavesCleared = 13; B.stats.falls = 3; ok(B.check_wave(id) == 10 and S.data.checks[id].towers.size() == 3, "and stays as it was at wave 14")
	var x0: int = B.compute_cxp(false, false)
	B.defeat({"final": true, "why": {"hearts": true}}); ok(S.data.run == null and B.check_wave(id) == 10 and B.stats.cxp == x0 and x0 > 0, "lost at 14: paid %d rank XP, wave 10 is offered" % B.stats.cxp)
	await fr(5)
	var btn := func() -> Array: return U.root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).map(func(b): return b.text)
	print("  defeat's buttons: ", btn.call())
	var code: String = S.export_code(); S.import_code(code); ok(B.check_wave(id) == 10, "a save code carries it")
	U.start_check(1); await fr(20)
	ok(B.active and B.state == "between" and B.wave == 9 and B.next_wave.w == 10, "the break before wave 10")
	ok(T.list.filter(func(t): return t.form).size() == 3 and int(L.gold) == 777, "3 towers and 777 gold: %d, %d" % [T.list.filter(func(t): return t.form).size(), L.gold])
	ok(B.hearts == B.CAP_HEARTS and is_equal_approx(B.gate, B.gate_max), "all hearts, a whole castle (%.0f of %.0f)" % [B.gate, B.gate_max])
	ok(B.crests() == 1, "but no crest for it")
	G.to_title() if G.has_method("to_title") else G.toTitle(); await fr(10); ok(S.data.run is Dictionary and int(S.data.run.wave) == 9, "left before the wave: Continue still works")
	U.start_battle(1, S.data.run); await fr(10)
	go.call(12); B.stats.wavesCleared = 11; B.defeat({"final": true}); ok(B.stats.cxp == 0, "lost sooner: no rank XP twice (%d)" % B.stats.cxp)
	U.start_check(1); await fr(10); go.call(20); B.stats.wavesCleared = 19; ok(B.check_wave(id) == 20, "wave 20 takes its place")
	var x1: int = B.compute_cxp(false, false); ok(x1 > 0, "getting further pays the rest (%d)" % x1)
	B.defeat({"final": true}); U.start_battle(1, null); await fr(10); ok(B.wave == 0 and int(B.stats.get("cxpPaid", 0)) == 0 and B.crests() == 7 and B.check_wave(id) == 20, "Start over is a clean start, and the copy waits")
	var mark := int(S.data.checks[id].stats.cxpPaid)
	go.call(3); B.stats.wavesCleared = 2; B.defeat({"final": true}); ok(mark > 0 and int(S.data.checks[id].stats.cxpPaid) == mark, "lost early after Start over: what was paid stays marked (%d)" % mark)
	U.start_battle(1, null); await fr(10)
	B.wave = 50; B.stats.wavesCleared = 50; B.victory(); ok(B.check_wave(id) == 0, "won: the copy goes")
	U.clear(); S.data.checks = {id: {"v": 4, "map": 1, "wave": 29, "stats": {}}}; S.data.run = null; U.campaign(); await fr(5)
	print("CHECK PASS" if fails == 0 else "CHECK FAIL (%d)" % fails); quit(1 if fails else 0)
