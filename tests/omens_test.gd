extends SceneTree
## Omens (scripts/game/omens.gd) in a real battle: dealt before wave 17, taken, held for two waves, gone after; kept by a saved run; nothing when refused.
##   godot --headless --fixed-fps 60 --path . --script tests/omens_test.gd -- [--out=DIR for pictures, in a window]
var bad := 0
func ok(c: bool, w: String) -> void:
	print(("  ok   " if c else "  FAIL ") + w)
	if not c: bad += 1
func fr(n: int) -> void: for i in n: await process_frame

func _init() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.trim_prefix("--out=")
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var C := root.get_node("Captain"); var U := root.get_node("UI"); var S := root.get_node("Save"); var W := root.get_node("Waves"); var L := root.get_node("Loot"); var A := root.get_node("Armory"); var T := root.get_node("Towers")
	var H := root.get_node("Hud")
	while G.state != "title" or G._loading_up(): await fr(1)
	S.dev_on = true; S.data.story = {"intro": 99, "lessons": 1, "castleLesson": 1}
	for k in ["intros", "tips", "hints", "autoWave"]: S.settings()[k] = false
	U.start_battle(1, null)
	while not (B.active and not B.attract and C.ctl): await fr(1)
	C.player_input = false; if_out(out)
	var O: RefCounted = G.omens; O.ask = true; var Now: GDScript = load("res://scripts/game/omen_now.gd")
	T.build(root.get_node("World").plots[0], load("res://scripts/possess/possess.gd").form_path("kaen"))
	var to_break := func(w: int) -> void:   # the break after wave w
		O._asked = 0; E.clear(); B.spawners.clear(); B.wave = w; B.state = "between"; B.next_wave = W.make(1, w + 1); B.open_intermission(w + 1); root.get_node("Bus").emit("waveClear", w); root.get_node("Bus").emit("prep", w + 1, B.next_wave, 9.0)
	to_break.call(14); await fr(150); ok(not U.choice_open, "no cards before wave 15")
	to_break.call(16); H.banner("Golden Roofs", "The castle ascends", "", "asc"); await fr(100); ok(H.banner_up() and not U.choice_open, "they wait for a title to be read")
	for i in 120: if not U.choice_open: await fr(1)
	ok(not H.banner_up(), "and come once it is gone"); ok(U.choice_open and O.dealt.size() == 2, "two cards before wave 17")
	if out != "": await _shot(out, "cards")
	U.close_choice(); await fr(150); ok(not U.choice_open and O.id == "" and not B.next_wave.has("omen"), "not now: nothing changes, and it isn't asked again")
	var base := C.dmg_base as float
	for k in O.OMENS.size():
		var r: Array = O.OMENS[k]; var o: Dictionary = r[5]
		to_break.call(16); await fr(150)
		if not U.choice_open: ok(false, "cards again"); continue
		var was: Dictionary = B.next_wave.duplicate(true); O.dealt = [k, k]; U._choice_pick.call(0); await fr(2)
		var n0 := 0.0; var n1 := 0.0; var h0 := 0.0; var h1 := 0.0; var g0 := 0.0; var g1 := 0.0
		for g in was.groups: n0 += g.count; h0 += g.count * g.get("hp_k", 1.0) * W.total_hp(g.id); g0 += g.count / float(g.get("lk", 1.0))
		for g in B.next_wave.groups: n1 += g.count; h1 += g.count * g.get("hp_k", 1.0) * W.total_hp(g.id); g1 += g.count / float(g.get("lk", 1.0))
		ok(B.next_wave.get("omen") == r[0] and absf(B.next_wave.spd_mul / was.spd_mul - o.get("spd", 1.0)) < 0.01, "%s is on wave 17" % r[1])
		ok(absf(h1 / h0 - float(o.get("n", 1.0)) * float(o.get("hp", 1.0))) < 0.02 and absf(g1 / g0 - 1.0) < 0.02 and (n1 < n0 * 0.75 if o.has("n") else n1 == n0), "  foes %d -> %d, their life %.2f, their worth %.2f of before" % [n0, n1, h1 / h0, g1 / g0])
		if out != "" and k == 0: await fr(20); await _shot(out, "break")
		var run: Dictionary = B.run_now(); ok(run.omen == [r[0], 18], "  the saved run knows it")
		B.start_wave(); await fr(3)
		ok(Now.tower == o.get("tower", 1.0) and Now.gold == o.get("gold", 1.0) and Now.wall == o.get("wall", 1.0) and absf(C.dmg_base / base - o.get("blade", 1.0)) < 0.02, "  it holds in the fight (towers %.2f, gold %.2f, wall %.2f, blade %.2f)" % [Now.tower, Now.gold, Now.wall, C.dmg_base / base])
		if out != "" and k == 0: await fr(60); await _shot(out, "wave")
		to_break.call(17); await fr(3); ok(Now.tower == 1.0 and Now.gold == 1.0 and absf(C.dmg_base / base - 1.0) < 0.01 and B.next_wave.get("omen") == r[0], "  still between the waves, and on wave 18")
		B.start_wave(); await fr(3); ok(Now.gold == o.gold, "  it holds in wave 18"); to_break.call(18); await fr(150)
		ok(not U.choice_open and O.id == "" and not B.next_wave.has("omen") and Now.gold == 1.0, "  gone before wave 19")
	# a run taken up again between the two
	to_break.call(16); await fr(150); O.dealt = [0, 1]; U._choice_pick.call(0); B.start_wave(); await fr(2); B.snapshot(); var rec: Dictionary = B.run_now().duplicate(true)
	G.to_title(); await fr(5); U.start_battle(1, rec)
	while not (B.active and not B.attract and C.ctl): await fr(1)
	ok(B.wave == 16 and B.next_wave.get("omen") == "haste" and O.id == "haste", "a run taken up again has its omen (wave %d)" % (B.wave + 1))
	# Save & Quit in the break before the cards came: they come when he goes on; refused, they don't come twice
	O.id = ""; O.until = 0; to_break.call(16); O._wait = -1.0; B.start_wave(); await fr(2); rec = B.run_now().duplicate(true); ok(rec.omen == [], "saved before the cards are dealt")
	for i in 2:
		G.to_title(); await fr(5); U.start_battle(1, rec)
		while not (B.active and not B.attract and C.ctl): await fr(1)
		await fr(600); ok(U.choice_open == (i == 0), "the omen is offered when he goes on" if i == 0 else "but not again after he refused it")
		if U.choice_open: U.close_choice(); await fr(5); B.start_wave(); await fr(2); rec = B.run_now().duplicate(true)
	O.id = ""; G.to_title(); await fr(5); U.start_battle(1, null)
	while not (B.active and not B.attract and C.ctl): await fr(1)
	ok(O.id == "" and not B.next_wave.has("omen") and Now.gold == 1.0, "a new battle starts without one")
	print("OMENS ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(bad)

func if_out(out: String) -> void: if out != "": RenderingServer.render_loop_enabled = false   # (only the pictures are drawn)
func _shot(out: String, n: String) -> void:
	DirAccess.make_dir_recursive_absolute(out); root.size = Vector2i(1920, 1080); RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.88); print("SHOT ", n); RenderingServer.render_loop_enabled = false
