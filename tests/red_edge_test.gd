extends SceneTree
## The red edge of the screen shows how hard a blow was: a scratch a little, a heavy blow (or many small ones at once) all of it.
##   godot --headless --fixed-fps 60 --path . --script tests/red_edge_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(10)
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var P := root.get_node("Possess")
	G.dev_enter(1); await fr(60); G.dev.close(); await fr(20)
	if P.active: P.exit("foot")
	root.get_node("Battle").dev = false; await fr(90)
	var fl: ColorRect = root.get_node("Hud").vitals.flash
	var blow := func(share: float, times: int, from: float) -> float:
		C.hp = C.hp_max * from; await fr(120); C.hp = C.hp_max * from; await fr(2)   # (he mends in a break)
		var most := 0.0
		for i in times:
			C.hp -= C.hp_max * share; await fr(3); most = maxf(most, fl.modulate.a)
		return most
	var a: float = await blow.call(0.008, 1, 1.0); ok(a > 0.1 and a < 0.35, "a scratch of 0.8%%: %.2f" % a)
	a = await blow.call(0.12, 1, 1.0); ok(a > 0.95, "a blow of 12%%: %.2f" % a)
	a = await blow.call(0.01, 14, 1.0); ok(a > 0.75, "14 scratches in 0.7 s: %.2f" % a)
	a = await blow.call(0.008, 1, 0.25); ok(a >= 0.65, "a scratch when he is low: %.2f" % a)
	C.hp = C.hp_max; await fr(120); ok(fl.modulate.a == 0.0, "and it fades")
	root.get_node("Save").settings().reduceFlash = true; a = await blow.call(0.12, 1, 1.0); ok(a == 0.0, "none with Reduce flashes")
	print("RED EDGE PASS" if fails == 0 else "RED EDGE FAIL"); quit(fails)
