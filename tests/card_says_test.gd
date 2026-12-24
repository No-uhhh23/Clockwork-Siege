extends SceneTree
## What a castle card changed, in numbers: the same percents as the card itself and the castle panel ("Gold +34% → +37%" for a card of 3%).
##   godot --headless --fixed-fps 60 --path . --script tests/card_says_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	for i in 10: await process_frame
	var G := root.get_node("Game"); var C := root.get_node("Castle")
	G.dev_enter(1)
	for i in 40: await process_frame
	C.P.buffs.gold = 10.0; C.P.boon = {}; C.P.asc.gold = 0; C.recalc()
	var was: float = (C.mul("gold") - 1.0) * 100.0; var s0: Dictionary = C.stat_snap(); C.take_boon("tithe", true)
	var L: Array = C.stat_rows(s0, C.stat_snap())
	ok(L.size() == 1 and str(L[0][2]).ends_with("[b]+%d%%[/b] → [b]+%d%%[/b]" % [roundi(was), roundi(was + 3.0)]), "Village Tithe: %s" % [L])
	s0 = C.stat_snap(); ok(C.stat_rows(s0, C.stat_snap()).is_empty(), "nothing changed, nothing said")
	ok(C.pct_step(1.0, 1.03) == "[b]+3%[/b]", "the first of its kind: " + C.pct_step(1.0, 1.03))
	ok(C.pct_step(1.1, 1.103) == "[b]+10.0%[/b] → [b]+10.3%[/b]", "a small step still shows: " + C.pct_step(1.1, 1.103))
	for id in C.CBUFF:
		s0 = C.stat_snap(); C.P.buffs[id] = float(C.P.buffs.get(id, 0)) + 5.0; C.recalc(); print("       ", C.stat_rows(s0, C.stat_snap()).map(func(r): return r[2]))
	print("CARD SAYS PASS" if fails == 0 else "CARD SAYS FAIL"); quit(fails)
