extends SceneTree
## The weapon in his hands never stays invisible: axes thrown just before he steps into an automaton, a bow (which hides the hand's weapon) swapped
## for twin axes, a bow in hand while he starts and stops driving.
##   godot --headless --fixed-fps 60 --path . --script tests/weapon_hands_test.gd   (HANDS PASS / FAIL)
var fails := 0
func ok(c: bool, what: String) -> void: print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await fr(1); root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	var S := root.get_node("Save"); S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}
	var G := root.get_node("Game"); var C := root.get_node("Captain")
	G.dev_enter(3); await fr(50); G.dev.close()
	if G.story.on: G.story.finish()
	for g in ["axe", "blade", "bow"]: S.data.arms.got[g] = 4
	C.look_from_gear = false; C.arms.set_main(C, "axe", 1); await fr(20)
	var both := func() -> bool: return C.rig.weapon.visible and (C.rig.weaponL == null or C.rig.weaponL.visible)
	ok(both.call(), "axe in hand")
	C.mode = "idle"; C.act = null; C.art.throw_axes(); ok(not C.art.fly_ax.is_empty() and not C.rig.weapon.visible, "thrown: his hands are empty")
	C.set_pilot("bow", 1); await fr(2); ok(C.pilot != null and C.rig.weapon.visible, "the automaton he steps into holds its own")
	await fr(150); C.set_pilot(""); await fr(5)
	ok(C.pilot == null and C.art.fly_ax.is_empty() and both.call(), "out again: the axe is in his hands")
	for i in range(1, 5):   # (every look of the axe, the twins among them)
		C.arms.set_main(C, "bow", 1); await fr(40)
		C.arms.set_main(C, "axe", i); await fr(40)
		ok(both.call(), "bow, then axe %d%s" % [i, " (twin)" if C.rig.weaponL else ""])
	C.arms.set_main(C, "bow", 1); await fr(30); C.set_pilot("bow", 1); await fr(10); ok(C.rig.weapon.visible, "bow in hand, driving: the automaton's weapon shows")
	C.arms.set_main(C, "axe", 4); await fr(5); C.set_pilot(""); await fr(10); ok(both.call(), "and an axe picked up meanwhile shows")
	print("HANDS PASS" if fails == 0 else "HANDS FAIL (%d)" % fails); quit(fails)
