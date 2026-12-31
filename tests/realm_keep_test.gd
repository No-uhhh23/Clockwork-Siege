extends SceneTree
## One battle kept for every realm (Battle.run_of, SAVE.runs): leave a won realm, move on, come back and go on, or start it over.
## godot --headless --path . --script tests/realm_keep_test.gd   ->  KEEP PASS / FAIL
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
	var C := root.get_node("Castle"); var P := root.get_node("Possess"); var W := root.get_node("World"); var V: Dictionary = root.get_node("KsData").table("vows"); var M: Array = root.get_node("Waves").MAPS
	for i in 900:
		await process_frame
		if B.active and B.attract: break
	S.dev_on = true; S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().autoWave = false
	var a: String = M[0].id; var b: String = M[1].id
	# old and damaged saves
	S.data.erase("runs"); S.data = S.sanitize(S.data.duplicate(true)); ok(S.data.runs == {}, "a save from before has none")
	S.data.runs = {"x": 5, "y": {"v": 3, "map": 1, "wave": 4}, "z": {"v": 4, "map": 40, "wave": 4}, "w": {"v": 4, "map": null, "wave": 4}, b: {"v": 4, "map": 1, "wave": 4}}
	S.data = S.sanitize(S.data.duplicate(true)); ok(S.data.runs.keys() == [b], "broken ones are dropped")
	S.data.runs = {}; S.data.checks = {}; S.data.maps = {}; S.data.run = null; S.data.unlocked = 1
	var towers := func() -> int: return T.list.filter(func(t): return t.form).size()
	var raise := func(n: int) -> void:
		for i in n: T.build(W.plots[i], P.form_path(V[V.keys()[i * 9]].form))
	var begin := func(mi: int, w: int) -> void:
		B.wave = w - 1; B.state = "between"; B.next_wave = root.get_node("Waves").make(mi, w); B.start_wave()
	var says := func(t: String) -> bool: return U.root.find_children("*", "Button", true, false).any(func(x): return x.is_visible_in_tree() and (x.text.contains(t) or x.find_children("*", "Label", true, false).any(func(l): return l.text.contains(t))))
	var press := func(t: String) -> void:
		for x in U.root.find_children("*", "Button", true, false):
			if x.is_visible_in_tree() and x.text == t: x.pressed.emit(); return
		ok(false, "no button '%s'" % t)

	print("realm 1 won, then left for realm 2")
	U.start_battle(0, null); await fr(20)
	raise.call(3); L.gold = 777; B.hearts = 2; begin.call(0, 50); await fr(3); L.gold = 900; B.gate = B.gate_max * 0.5
	B.stats.wavesCleared = 50; B.victory(); await fr(90)
	ok(S.data.run == null and S.data.runs.has(a) and S.data.runs[a].free and int(S.data.runs[a].wave) == 50, "the won battle is kept")
	if U.mode != "result": U.victory({"first": true, "cxp": 0}); await fr(5)
	ok(says.call(M[1].name) and says.call("Keep going"), "the victory screen leads on")
	L.gold = 950; U.start_battle(1, B.run_of(1)); await fr(20)
	ok(B.map_idx == 1 and B.wave == 0 and towers.call() == 0 and not B.get("free"), "realm 2 starts fresh: %s" % [[B.map_idx, B.wave, towers.call(), B.get("free"), B.attract]])
	ok(int(S.data.runs[a].gold) == 950, "with all the gold there was: %d" % S.data.runs[a].gold)
	raise.call(1); begin.call(1, 7); L.gold = 55; ok(int(S.data.run.map) == 1 and S.data.runs.keys() == [a], "both are saved")

	print("back to realm 1, the castle grown meanwhile")
	G.to_title(true); await fr(10)
	ok(U.mode == "campaign", "on the campaign map")
	var K: Node = U.root.find_children("*", "", true, false).filter(func(n): return n.has_method("check_of"))[0]
	K.pick(0); await fr(2); ok(says.call("Continue at wave 51") and says.call("Restart"), "realm 1: Continue at wave 51, or restart")
	K.pick(1); await fr(2); ok(says.call("Continue at wave 7"), "realm 2: Continue at wave 7")
	var hp: float = S.data.runs[a].gateMax
	S.data.castle.relics = C.RELIC_DEFS.slice(0, 20).map(func(r): return r.id); C.recalc()
	K.play(0); await fr(20)
	ok(B.map_idx == 0 and B.wave == 50 and B.get("free") and towers.call() == 3 and int(L.gold) == 950 and B.hearts == 2, "wave %d, %d towers, %d gold, %d hearts" % [B.wave + 1, towers.call(), L.gold, B.hearts])
	ok(B.gate_max > hp and absf(B.gate / B.gate_max - 0.5) < 0.02, "the bigger castle stands as whole as it was left: %.0f of %.0f (was %.0f)" % [B.gate, B.gate_max, hp])
	ok(int(S.data.run.map) == 0 and S.data.runs.keys() == [b], "realm 2 waits now")
	B.call_wave(); await fr(30); ok(B.state == "wave" and B.wave == 51, "and wave 51 comes")
	S.data = S.sanitize(JSON.parse_string(JSON.stringify(S.data))); B._save = S.data; ok(S.data.run.map == 0 and S.data.runs.has(b), "through the disk and back")

	print("start realm 2 over")
	G.to_title(true); await fr(10); K = U.root.find_children("*", "", true, false).filter(func(n): return n.has_method("check_of"))[0]
	K.pick(1); await fr(2); press.call("Restart"); await fr(3); ok(says.call("Yes") and S.data.runs.has(b), "asked first")
	press.call("No"); await fr(3); ok(U.mode == "campaign" and says.call("Continue at wave 7"), "No: the same card again")
	press.call("Restart"); await fr(3); press.call("Yes"); await fr(20)
	ok(B.map_idx == 1 and B.wave == 0 and towers.call() == 0 and S.data.castle.relics.size() >= 20, "from wave 1, the castle as it is: %s" % [[B.map_idx, B.wave, towers.call(), S.data.castle.relics.size()]])
	raise.call(2); T.snapshot(); ok(S.data.runs[b].towers.size() == 1, "the old battle is untouched until wave 1")
	G.to_title(); await fr(10); ok(int(B.run_of(1).wave) == 6, "gone before wave 1: the old one is still there")
	ok(int(B.last_run().map) == 1, "and the title's Continue finds it: %s %s" % [S.data.run, S.data.runs.values().map(func(r): return [r.map, r.wave, r.free, r.t])])
	U.start_battle(1, null); await fr(10); begin.call(1, 1); ok(int(S.data.run.map) == 1 and int(S.data.run.wave) == 0 and not S.data.runs.has(b), "wave 1 takes its place")

	print("a fallen castle")
	begin.call(1, 5); B.defeat({"final": true}); await fr(5); ok(B.run_of(1) == null and S.data.runs.has(a), "realm 2 has nothing to go on with, realm 1 is not touched")
	U.start_battle(0, B.run_of(0)); await fr(10); begin.call(0, 53); B.defeat({"final": true}); await fr(5); ok(B.run_of(0) == null and int(S.data.maps[a].free) == 53, "lost in the endless waves: gone too")

	print("rank XP")
	U.start_battle(0, null); await fr(10); begin.call(0, 50); B.stats.wavesCleared = 50; B.victory(); var paid: int = B.stats.cxp
	ok(paid > 0 and int(S.data.runs[a].stats.cxpBanked) == paid, "the kept battle says at once what was paid: %d" % paid)
	await fr(5); G.to_title(); await fr(10); U.start_battle(0, B.run_of(0)); await fr(10); begin.call(0, 51); B.defeat({"final": true}); print("  lost in wave 51 after coming back: %d rank XP" % B.stats.cxp); await fr(5)
	U.start_battle(0, null); await fr(10); begin.call(0, 50); B.stats.wavesCleared = 50; B.victory(); await fr(5); B.continue_free(); begin.call(0, 51); B.defeat({"final": true}); print("  lost in wave 51 after Keep going: %d rank XP" % B.stats.cxp); await fr(5)

	print("keep going, then leave")
	U.start_battle(0, null); await fr(10); begin.call(0, 50); B.stats.wavesCleared = 50; B.victory(); await fr(5); B.continue_free(); L.gold = 321; G.to_title(); await fr(10)
	ok(int(B.run_of(0).wave) == 50 and int(B.run_of(0).gold) == 321 and int(B.last_run().map) == 0, "left before the first endless wave: kept")
	S.data.checks = {b: {"v": 4, "map": 1, "wave": 9, "castle": {}, "towers": [], "stats": {}}}
	U.start_check(1); await fr(10); ok(B.map_idx == 1 and B.wave == 9 and S.data.runs.has(a), "a lost realm tried again leaves realm 1's battle alone")

	print("in another battle before the last one's end is told")
	var secs := func(t: float) -> void: await create_timer(t).timeout
	U.start_battle(0, null); await fr(10); begin.call(0, 50); B.stats.wavesCleared = 50; B.victory(); await fr(5); U.start_battle(1, null); await fr(10); begin.call(1, 7)
	# his last heart lost in the break: closing the game or going to the title in that second does not give all three back
	U.start_battle(1, null); await fr(5); await secs.call(0.3); B.hearts = 1; begin.call(1, 12); await fr(3); B.snapshot(); B.state = "between"; B.lose_heart(); B.keep_break()
	var left: Variant = B.run_of(1); ok(left != null and int(left.hearts) == 1, "last heart lost, then closed: kept with %s hearts" % (left.hearts if left else "no battle"))
	B.snapshot(); left = B.run_of(1); ok(left != null and int(left.hearts) == 1, "and the next wave's save the same: %s" % (left.hearts if left else "no battle"))
	# the last heart lost in the second he wins: he has won, with one heart, and can still lose the endless waves
	var Cp: Node = root.get_node("Captain")
	U.start_battle(1, null); await fr(5); await secs.call(0.5); begin.call(1, 50); B.hearts = 1; B.stats.wavesCleared = 50; Cp.iframe_t = 0.0; Cp.knock_out(); var fell: bool = Cp.mode == "down" and Cp.rescue.last
	B.victory(); ok(fell and not Cp.rescue.last, "really fallen for the last time: the win lets him rise"); await fr(3); U.clear(); B.continue_free(); await secs.call(2.0)
	ok(B.hearts == 1 and not B.hearts_out and not B.state in ["breach", "defeat"], "won as he fell: %d hearts, %s" % [B.hearts, B.state]); B.lose_heart(); await secs.call(2.0)
	ok(B.state in ["breach", "defeat"], "the next fall in the endless waves loses: %s" % B.state); G.to_title(true); await fr(5)
	B.hearts = 1; B.lose_heart(); G.to_title(true); await fr(3); U.start_battle(0, B.run_of(0)); await fr(3); await secs.call(2.0)
	ok(B.active and B.map_idx == 0 and not B.state in ["breach", "defeat"] and B.run_of(0) != null, "the last heart fell in realm 2: realm 1's battle goes on (%s)" % B.state)
	begin.call(0, 50); B.victory(); await fr(3); U.start_battle(1, null); await fr(5); await secs.call(2.0)
	ok(B.map_idx == 1 and U.mode != "result", "won in realm 1: no victory screen over realm 2 (%s)" % U.mode)

	print("the dread foes of a wave, left before it and come back to")
	var Wa: Node = root.get_node("Waves"); var dw := range(8, 40).filter(func(w): return Wa.dread.is_wave(1, w)); var wd: int = dw[0]
	U.start_battle(1, null); await fr(10); raise.call(3); B.wave = wd - 1; B.state = "between"; B.next_wave = Wa.make(1, wd); await fr(2); var n := [int(B.next_wave.dread.n)]
	for i in 3: G.to_title(); await fr(5); U.start_battle(1, B.run_of(1)); await fr(5); n.append(int(B.next_wave.dread.n))
	ok(n == [n[0], n[0], n[0], n[0]], "as many after every return: %s" % [n])

	print("New Game+ from the victory screen")
	U.start_battle(0, null); await fr(10); begin.call(0, 50); B.victory(); await fr(5); S.new_game_plus(); G.to_title(); await fr(10); ok(S.data.runs == {} and S.data.run == null, "nothing of the old game comes along")

	print("size and time of a full save")
	U.start_battle(0, null); await fr(10); raise.call(W.plots.size()); var big: Dictionary = B.run_now(60); var n0 := JSON.stringify(S.data).length()
	for i in 12: S.data.runs[M[i].id] = big.duplicate(true)
	var t0 := Time.get_ticks_usec(); var n1 := JSON.stringify(S.data).length(); print("  %d -> %d letters, %.2f ms to write" % [n0, n1, (Time.get_ticks_usec() - t0) / 1000.0])
	print("KEEP PASS" if fails == 0 else "KEEP FAIL (%d)" % fails); quit(1 if fails else 0)
