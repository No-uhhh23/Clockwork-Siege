extends SceneTree
## The Forge keeps one speed: at x1, x2, x3 and with the clock held back by the pace, the spark and the hammer take the same real time,
## and the battle's speed is untouched by it. Run: godot --headless --fixed-fps 60 --path . --script tests/forge_speed_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var U := root.get_node("UI"); var A := root.get_node("Armory")
	await fr(10); G.dev_enter(0); await fr(30)
	var sl: String = A.SLOTS[0][0]
	var F0: Script = load("res://scripts/ui/forge.gd")
	var want: Array = []
	for sp in [1.0, 2.0, 3.0, 2.4]:
		G.speed = ceili(sp); G._apply_speed(); await fr(3)
		if sp != roundf(sp): Engine.time_scale = sp   # (as the pace does in a big surge)
		A.st(sl).u = 0; A.st(sl).tok = 1
		var F: Control = F0.open(U.root, sl, "Test"); await fr(3)
		var got: Array = []
		for blow in 3:   # each strike has its own, quicker spark
			var a: float = F.ph; await fr(60); got.append(F.ph - a)
			F.strike(); await fr(5); got.append(F._ham.rotation)
			var t := 0
			while F.lock and not F.over and t < 200: await process_frame; t += 1
		var scale := Engine.time_scale
		if want.is_empty(): want = got
		var same := true
		for i in got.size(): same = same and absf(got[i] - want[i]) < 0.1   # (a frame: Godot evens out a few frames when the tick rate changes)
		ok(same, "x%.1f: spark and hammer as at x1 %s" % [sp, str(got.map(func(v): return snappedf(v, 0.01)))])
		ok(absf(scale - sp) < 0.01, "x%.1f: the battle's own speed is left alone (%.2f)" % [sp, scale])
		F.close(); await fr(5)
	print("FORGE SPEED PASS" if fails == 0 else "FORGE SPEED FAIL"); quit(fails)
