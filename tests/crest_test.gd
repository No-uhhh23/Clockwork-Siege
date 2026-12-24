extends SceneTree
## The three crests of a realm (Battle.crests, SAVE.maps[id].crests): old saves, a run saved half-way, more than one win.
## godot --headless --path . --script tests/crest_test.gd   ->  CREST PASS / FAIL
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func _init() -> void:
	await process_frame
	var B := root.get_node("Battle"); var S := root.get_node("Save"); var U := root.get_node("UI")
	B.manual = true; S.dev_on = true
	var id: String = root.get_node("Waves").MAPS[0].id
	S.data.maps = {id: {"won": true, "best": 50, "free": 0}}   # as a save from before
	S.data = S.sanitize(S.data.duplicate(true))
	ok(B.crests_of(S.data.maps[id]) == 1, "a realm won before has the first crest")
	U.campaign(); await process_frame; U.victory({"first": false, "cxp": 1}); await process_frame; ok(true, "campaign and victory draw with it"); U.clear()
	B.start(0); B.wave = 50; B.lose_heart(); B.gate = B.gate_max * 0.4; B.state = "wave"; B.wave_time = 0.0
	B.spawners = [{"left": 1, "t": 99.0, "gap": 1.0, "wave": 50}]; B.update(0.03)
	ok(absf(B.stats.low - 0.4) < 0.01 and B.stats.falls == 1, "a fall and a low castle are noted")
	B.hearts = 3; B.gate = B.gate_max; B.snapshot(); var run: Dictionary = JSON.parse_string(JSON.stringify(S.data.run))
	B.start(0, run); ok(B.stats.falls == 1 and absf(B.stats.low - 0.4) < 0.01, "and kept when the run is continued")
	B.victory(); ok(S.data.maps[id].crests == 1 and B.crests_new == 0, "that win earns no other crest")
	run.stats.erase("low"); run.stats.erase("falls"); B.start(0, run); ok(B.crests() == 1, "a run saved by the older game earns none either")
	B.start(0); ok(B.crests() == 7, "a clean run can earn all three"); B.stats.falls = 1; B.victory(); ok(S.data.maps[id].crests == 5 and B.crests_new == 4, "one more")
	B.start(0); B.stats.low = 0.3; B.victory(); ok(S.data.maps[id].crests == 7 and B.crests_new == 2, "and the last on another day: they add up")
	var code: String = S.export_code(); S.import_code(code); ok(B.crests_of(S.data.maps[id]) == 7, "they survive a save code (as %s)" % type_string(typeof(S.data.maps[id].crests)))
	# each pays one Weapon Upgrade, once
	var A := root.get_node("Arms"); S.data.arms = null; S.data.maps = {id: {"won": true, "best": 50, "free": 0}, "x": 3}; var t0: int = A.tok()
	ok(A.pay_crests() == 1 and A.tok() == t0 + 1 and A.pay_crests() == 0, "a crest from before pays one upgrade, once")
	B.start(0); B.stats.falls = 1; B.victory(); ok(A.tok() == t0 + 2 and A.crest_paid == {id: 4}, "a new one pays as it is won")
	B.start(0); B.victory(); B.start(0); B.victory(); A.pay_crests(); ok(A.tok() == t0 + 3, "three crests, three upgrades")
	ok(A.crest_done(id, 1) and not A.crest_done("other", 0), "the map knows which are paid")
	S.import_code(S.export_code()); S.data = S.sanitize(S.data.duplicate(true)); A.pay_crests(); ok(A.tok() == t0 + 3, "a save code doesn't pay again")
	S.new_game_plus(); B.start(0); B.victory(); ok(A.tok() == t0 + 3, "nor does New Game+")
	U.campaign(); await process_frame; U.victory({"first": false, "cxp": 1}); await process_frame; U.clear()
	print("CREST PASS" if fails == 0 else "CREST FAIL (%d)" % fails); quit(1 if fails else 0)
