extends SceneTree
## The defeat screen says who did it and what still waits to be spent (UI._res_why, Battle.hurt_by / worst).
## godot --headless --path . --script tests/lost_test.gd   ->  LOST PASS / FAIL;  with a window and -- --out=DIR also pictures
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var B := root.get_node("Battle"); var S := root.get_node("Save"); var U := root.get_node("UI"); var L := root.get_node("Loot"); var C := root.get_node("Castle")
	var E := root.get_node("Enemies"); var K := root.get_node("Captain"); var A := root.get_node("Arms"); var F := root.get_node("Armory"); var W := root.get_node("World")
	for i in 900:
		await process_frame
		if B.active and B.attract: break
	if out != "": RenderingServer.render_loop_enabled = false
	S.dev_on = true; S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().autoWave = false
	S.data.unlocked = 3; S.data.checks = {}
	var words := func() -> Array: return U.root.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)
	var faces := func() -> Array: return U.root.find_children("*", "TextureRect", true, false).filter(func(t): return t.is_visible_in_tree() and t.texture is AtlasTexture).map(func(t): return t.tooltip_text)
	var end := func() -> void:   # the screen comes a moment after the end
		for i in 900:
			await process_frame
			if U.mode == "result": break
		await fr(5)
	var shot := func(n: String) -> void:
		await fr(200)   # all its parts are in
		if out == "": return
		RenderingServer.render_loop_enabled = true; await fr(3); await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); RenderingServer.render_loop_enabled = false

	# the castle falls to real blows: two kinds that count, one that hardly does
	U.start_battle(1, null); await fr(20)
	B.next_wave = root.get_node("Waves").make(1, 12); B.wave = 11; B.state = "between"; B.start_wave(); B.gate_max = 1e6; B.gate = 1e6
	var P: Array = B.paths if "paths" in B else W.paths
	var big = E.spawn("gyuki", P[0], 100.0, 0.0, {}); var mid = E.spawn("tora", P[0], 100.0, 0.0, {}); var bit = E.spawn("kohitsuji", P[0], 100.0, 0.0, {})
	for i in 4: C.batter(bit)
	for i in 6: C.batter(big)
	for i in 40: C.batter(mid)
	print("  harm: ", B.harm.castle)
	ok(B.harm.castle.size() == 3, "every blow on the castle has its foe")
	var w: Array = B.worst("castle"); ok(w.size() in [1, 2] and w[0] == "gyuki" and not w.has("kohitsuji"), "the worst first, the small one left out: %s" % [w])
	var h0: float = B.harm.castle.gyuki; B.state = "between"; B.start_wave(); ok(is_equal_approx(B.harm.castle.gyuki, h0 * 0.4), "an older wave counts for less")
	L.gold = 3093; A.S().tok = 9; var sl: String = F.SLOTS[0][0]; F.st(sl).tok = 2; F.st(sl).u = 0
	B.defeat({"final": true}); var HU := root.get_node("Hud"); HU.tell("Rank 11"); await fr(2); var told: int = HU.toasts.get_child_count(); await end.call()
	var t: Array = words.call(); print("  ", t)
	ok(told == 1 and HU.toasts.get_child_count() == 0, "a message still standing does not lie over the screen")
	ok(t.has("Broke the castle") and faces.call().has(root.get_node("KsData").entry("enemy_defs", "gyuki").name), "the foe that broke it stands there: %s" % [faces.call()])
	ok(t.has("Gold never spent") and t.has("3,093"), "and the gold he kept"); ok(t.has("Gear upgrades to forge") and t.has("2"), "gear upgrades"); ok(t.has("Weapon Upgrades to use") and t.has("9"), "weapon upgrades")
	await shot.call("castle")

	# the captain falls; nothing to spend: only the foe
	U.start_battle(1, null); await fr(20)
	ok(B.worst("castle").is_empty(), "a new battle starts clean")
	B.wave = 5; L.gold = 3; A.S().tok = 0
	for s in F.SLOTS: F.st(s[0]).tok = 0
	var foe = E.spawn("tora", P[0], 100.0, 0.0, {})
	K.mode = "foot"; K.iframe_t = 0.0; K.hurt(5.0, foe); K.iframe_t = 0.0; K.hurt(1.0)
	ok(B.worst("captain") == ["tora"], "a blow on him has its foe, a fall has none: %s" % [B.harm.captain])
	B.defeat({"final": true, "why": {"hearts": true}}); await end.call(); t = words.call()
	ok(t.has("Felled the captain") and not t.has("Gold never spent") and not t.has("Gear upgrades to forge") and not t.has("Weapon Upgrades to use"), "only who felled him")
	await shot.call("captain")

	# a boss brings the castle down (his name stands in another table than the common foes')
	U.start_battle(1, null); await fr(20)
	B.next_wave = root.get_node("Waves").make(1, 12); B.wave = 11; B.state = "between"; B.start_wave()
	var boss = E.spawn("kagebo", P[0], 100.0, 0.0, {"boss": true}); ok(boss != null, "a boss stands on the field")
	if boss: C.batter(boss)
	ok(B.worst("castle") == ["kagebo"], "his blow is counted: %s" % B.harm.castle)
	B.defeat({"final": true}); await end.call(); t = words.call(); print("  ", t)
	ok(U.mode == "result" and t.has("Broke the castle") and t.has(str(boss.def.get("title") if boss.def.get("title") else boss.def.name)), "a boss: his name and picture stand there")
	await shot.call("boss")
	# every picture there is, foes with no picture, and a foe without a name
	var all: Array = root.get_node("KsData").table("foe_atlas").at.keys() + ["golden", "nobody"]; var through := 0
	for id in all:
		for what in ["castle", "captain"]:
			var f = load("res://scripts/enemies/foe.gd").new(); f.id = id; f.def = {}; B.harm = {"castle": {}, "captain": {}}; B.hurt_by(what, f, 100.0)
			var box: Control = load("res://scripts/ui/results.gd").open(U.root, false, Color.WHITE); U._res_why(box, what); await fr(1); through += int(box.body.get_child_count() == 1 or root.get_node("KsData").table("foe_atlas").at.get(id) == null); box.queue_free()
	ok(through == all.size() * 2, "all %d of them" % all.size())
	U.clear()

	# nothing known at all: no row
	U.start_battle(1, null); await fr(20); B.wave = 2; L.gold = 0; B.defeat({"final": true}); await end.call(); t = words.call()
	ok(t.has("The castle has fallen") and not t.has("Broke the castle"), "nothing to say, no row")
	print("LOST PASS" if fails == 0 else "LOST FAIL (%d)" % fails); quit(1 if fails else 0)
