extends SceneTree
## In the castle, G / "Upgrade all" with too little gold for every tower: it upgrades as many as the gold reaches, the weakest first, and says so on the button.
##   godot --headless --fixed-fps 60 --path . --script tests/reach_test.gd   (with a window and -- --out=DIR also a picture)
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func key(k: Key) -> void:
	for d in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = d; Input.parse_input_event(e); await fr(4)
func _init() -> void:
	await process_frame
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var T := root.get_node("Towers"); var P := root.get_node("Possess"); var H := root.get_node("Hud"); var L := root.get_node("Loot")
	if out != "": RenderingServer.render_loop_enabled = false
	await fr(10); G.dev_enter(1); await fr(60); G.dev.act("fill"); G.dev.close(); await fr(30); G.dev.opts.gold = false
	if P.active: P.exit("foot"); await fr(5)
	C.x = 0.0; C.z = float(root.get_node("Castle").wall_r()) + 1.2; C.y = C.ground_y(C.x, C.z); await fr(20); C.leap_castle()
	for i in 200: if not C.in_castle(): await fr(1)
	ok(C.in_castle(), "inside the castle")
	var word := func() -> String:
		var b: Control = H.ui_el("upall")
		return " ".join(b.find_children("*", "Label", true, false).map(func(l): return l.text)) if b else "(no button)"
	for i in T.list.size(): T.list[i].enh = 3 if i < 4 else 5; T.list[i].compute_stats()
	var all: Dictionary = T.bulk("all"); var low: Dictionary = T.bulk("low"); var n: int = T.list.size()
	L.gold = float(low.cost) + (float(all.cost) - float(low.cost)) * 0.5; H._c.erase("panel"); await fr(20)
	var re: Dictionary = T.bulk("reach"); var k: int = re.list.size()
	print("  towers %d, all %d, low %d, gold %d, reach %d for %d; the button: %s" % [n, all.cost, low.cost, L.gold, k, re.cost, word.call()])
	ok(k > 4 and k < n and re.list.slice(0, 4).all(func(t): return t.enh == 3) and float(re.cost) <= float(L.gold), "the weakest first, within the purse")
	ok(word.call().contains("Upgrade %d of %d" % [k, n]), "the button says how many")
	if out != "": RenderingServer.render_loop_enabled = true; await fr(3); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(out + "/reach.png"); RenderingServer.render_loop_enabled = false
	var g0: float = L.gold; var sum := func() -> int: return T.list.reduce(func(a, t): return a + int(t.enh), 0)
	var s0: int = sum.call(); await key(KEY_G); await fr(10)
	ok(sum.call() == s0 + k and is_equal_approx(L.gold, g0 - float(re.cost)), "G: %d towers go up, %d gold paid" % [sum.call() - s0, g0 - L.gold])
	L.gold = 1.0; H._c.erase("panel"); await fr(20); s0 = sum.call(); await key(KEY_G)
	ok(sum.call() == s0 and L.gold == 1.0 and word.call().contains("Upgrade all"), "not even one: nothing happens, and the button names the price of all: %s" % word.call())
	L.gold = 1e7; H._c.erase("panel"); await fr(20); s0 = sum.call(); ok(word.call().contains("Upgrade all"), "rich: Upgrade all"); await key(KEY_G); ok(sum.call() == s0 + n, "all of them")
	# the button follows the purse as it fills
	L.gold = 1.0; await fr(30); L.gold = float(T.bulk("low").cost) + 5.0 if T.bulk("low").list.size() else float(T.list[0].enhance_cost()) + 5.0; await fr(40)
	var t1 := Time.get_ticks_msec()   # (the panel redraws four times a second of the real clock, which --fixed-fps outruns)
	while Time.get_ticks_msec() - t1 < 400: await process_frame
	ok(word.call().contains(" of %d" % n), "gold comes in: the button follows (%s)" % word.call())
	print("REACH PASS" if fails == 0 else "REACH FAIL"); quit(fails)
