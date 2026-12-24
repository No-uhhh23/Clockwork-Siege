extends SceneTree
## R at the castle wall, by the real key: it mans the keep in peace and with an empty pouch, and throws while foes are upon him; the prompt says which.
## godot --headless --fixed-fps 60 --path . --script tests/r_wall_test.gd
var bad := 0
func fr(n: int) -> void: for i in n: await process_frame
func ok(c: bool, t: String) -> void:
	print("ok    " if c else "FAIL  ", t); bad += int(not c)
func key(k: Key) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); await fr(3)
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var Cs := root.get_node("Castle"); var E := root.get_node("Enemies"); var H := root.get_node("Hud"); var K := root.get_node("Keep")
	await fr(10); G.dev_enter(0); await fr(60); G.dev.close()
	Cs.P.relics = range(12); Cs.P.keep = {"tree": "gun", "picks": {}}   # (relics by number only: the stage counts them)
	var P: Object = root.get_node("World").paths[0]
	await fr(5); print("  keep tier ", Cs.keep_tier(), " ready ", Cs.keep_ready())
	# where the road comes within 4 m of the wall, and the spot by the wall beside it
	var s0 := 0.0; var probe: Object = E.spawn("kohitsuji", P, 10.0, 0.0, {"hp_mul": 1e6})
	for k in 400:
		probe.s = 10.0 + k; await fr(1)
		if Vector2(probe.x, probe.z).length() < Cs.outer_r() + 4.0: s0 = probe.s; break
	var at: Vector2 = Vector2(probe.x, probe.z).normalized() * (Cs.outer_r() + 1.2); print("  road ", s0, " at ", at); probe.alive = false
	for c in [["in peace", 0, 5, true], ["foes upon him", 4, 5, false], ["foes upon him, nothing left to throw", 4, 0, true]]:
		for e in E.list.duplicate(): e.alive = false
		if K.active: await key(KEY_Q); await fr(120)
		C.mode = "idle"; C.x = at.x; C.z = at.y; C.y = C.ground_y(C.x, C.z); C.cam_yaw = atan2(-C.x, -C.z); await fr(30)
		for i in c[1]:
			var f: Object = E.spawn("kohitsuji", P, s0, float(i) - 2.0, {"hp_mul": 1e6}); f.stun_t = 9.0
		C.throws.pouch = c[2]; await fr(6)
		var said: bool = "Man the keep" in H.foot.prompt.get_parsed_text()
		var had: int = C.throws.pouch
		await key(KEY_R); await fr(90)
		ok(said == c[3], "%s: the prompt %s the keep (%s)" % [c[0], "offers" if c[3] else "leaves out", H.foot.prompt.get_parsed_text()])
		ok(K.active == c[3], "%s: R %s" % [c[0], "mans it" if K.active else "keeps him in the fight"])
		if not c[3]: ok(C.throws.pouch < had, "%s: and he has thrown (%d of %d left)" % [c[0], C.throws.pouch, had])
	print("R WALL PASS" if bad == 0 else "R WALL FAIL"); quit(bad)
