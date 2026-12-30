extends SceneTree
## When the captain gets up after a fall, the eye stands behind him, not over his hat with the castle wall at his back; and several towers that
## can ascend to TITAN form within 15 s share one line.
##   godot --headless --fixed-fps 60 --path . --script tests/up_again_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void:
	for i in n: await process_frame
func said(H: Node) -> Array:
	return H.toasts.find_children("*", "RichTextLabel", true, false).map(func(l): return l.get_parsed_text()).filter(func(s): return s.contains("TITAN"))
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await fr(10)
	var G := root.get_node("Game"); var Ca := root.get_node("Castle"); var C := root.get_node("Captain"); var H := root.get_node("Hud")
	G.dev_enter(1); await fr(40); G.dev.close()
	for st in [1, 18, 50]:
		Ca.castle_stage(st, {"walls": 3} if st > 1 else {}); await fr(5)
		root.get_node("Battle").hearts = 3; C.knock_out(); ok(C.mode == "down", "stage %d: he falls" % st)
		var n := 0
		while C.mode == "down" and n < 1200: await fr(1); n += 1
		await fr(60)
		var eye: Vector3 = C.cam_eye(); var d := Vector2(eye.x - C.x, eye.z - C.z).length()
		ok(C.alive() and d > 5.0, "stage %d: up again after %.1f s, %.1f m from the wall, the eye %.1f m behind him" % [st, n / 60.0, Vector2(C.x, C.z).length() - Ca.wall_r(), d])
	var Tw := root.get_node("Towers"); var W := root.get_node("World")
	for pl in W.plots.slice(0, 4): Tw.build(pl, root.get_node("Possess").form_path("yagura"))
	await fr(5); var T: Array = C.towers()
	ok(T.size() >= 4, "%d towers" % T.size())
	if T.size() >= 4:
		for i in 4: root.get_node("Bus").emit("godReady", T[i]); await fr(3)
		ok(said(H).size() == 1, "one line at once: %s" % [said(H)])
		await fr(60 * 16)
		ok(said(H).any(func(s): return s.begins_with("3 more towers")), "the rest in one line: %s" % [said(H)])
		await fr(60 * 16); root.get_node("Bus").emit("godReady", T[0]); await fr(3)
		ok(said(H).size() == 1 and not said(H)[0].contains("more"), "later, by name again: %s" % [said(H)])
	print("UP AGAIN PASS" if fails == 0 else "UP AGAIN FAIL"); quit(fails)
