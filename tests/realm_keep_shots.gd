extends SceneTree
## Pictures of a battle kept for every realm, reached with real clicks: campaign card, the restart question, the victory screen, the title.
## xvfb-run -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1920x1080 --script tests/realm_keep_shots.gd -- --out=DIR [--scale=1.6]
var out := "shots"
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func fr(n: int) -> void: for i in n: await process_frame
func pic(n: String) -> void:
	await create_timer(1.2, true, false, true).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(n + ".jpg"), 0.9)
func at(p: Vector2, down: Variant) -> void:
	p = root.get_final_transform() * p
	var e: InputEventMouse
	if down == null: e = InputEventMouseMotion.new()
	else: e = InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
	e.position = p; e.global_position = p; Input.parse_input_event(e)
func click(c: Control) -> void:
	var p := c.get_global_transform_with_canvas() * (c.size * 0.5)
	at(p, null); await fr(3); at(p, true); await fr(2); at(p, false); await fr(4)
func btn(t: String) -> Control:
	for x in root.get_node("UI").root.find_children("*", "Button", true, false):
		if x.is_visible_in_tree() and (x.text.contains(t) or x.find_children("*", "Label", true, false).any(func(l): return l.text.contains(t))): return x
	ok(false, "no button " + t); return Control.new()
func _init() -> void:
	var z := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--scale="): z = float(a.substr(8))
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.disable_3d = true
	var B := root.get_node("Battle"); var S := root.get_node("Save"); var U := root.get_node("UI"); var G := root.get_node("Game"); var L := root.get_node("Loot"); var W := root.get_node("Waves"); var M: Array = W.MAPS
	for i in 900:
		await process_frame
		if B.active and B.attract: break
	S.dev_on = true; S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().autoWave = false
	if z != 1.0: S.settings().ui = z; U.apply_scale()
	S.data.unlocked = 5
	for i in 4: S.data.maps[M[i].id] = {"won": true, "best": 50, "free": 0, "crests": [7, 3, 1, 5][i]}
	S.data.runs = {}
	for q in [[0, 61, true], [1, 50, true], [2, 22, false]]: S.data.runs[M[q[0]].id] = {"v": 4, "map": q[0], "wave": q[1], "free": q[2], "gold": 1200, "hearts": 3, "castle": {}, "towers": [], "stats": {"wavesCleared": q[1]}, "t": 5}
	S.data.run = {"v": 4, "map": 4, "wave": 17, "free": false, "gold": 300, "hearts": 2, "castle": {}, "towers": [], "stats": {}, "t": 9}
	U.title(); await fr(5); await pic("1_title")
	await click(btn("Campaign")); await pic("2_campaign")
	var K: Node = U.root.find_children("*", "", true, false).filter(func(n): return n.has_method("check_of"))[0]
	var h: Control = K.nodes[0]; at(h.get_global_transform_with_canvas() * (h.size * 0.5), null); await fr(5); ok(K.sel == 0, "the mouse on realm 1's wheel opens its card"); await pic("3_card_won")
	await click(btn("Restart")); await pic("4_question")
	await click(btn("No")); ok(U.mode == "campaign", "No: back on the map")
	await click(btn("Continue at wave 62")); await create_timer(3.0, true, false, true).timeout
	ok(B.active and not B.attract and B.map_idx == 0 and B.wave == 61, "realm 1 goes on at wave %d" % (B.wave + 1))
	B.wave = 49; B.set("free", false); B.next_wave = W.make(0, 50); B.start_wave(); await fr(5); B.stats.wavesCleared = 50; B.victory()
	await create_timer(5.0, true, false, true).timeout; ok(U.mode == "result", "won"); await pic("5_victory")
	await click(btn("Continue at wave 51")); await create_timer(3.0, true, false, true).timeout; ok(B.map_idx == 1 and B.wave == 50, "on to realm 2, where he left it"); ok(B.run_of(0) != null, "realm 1 kept")
	print("SHOTS PASS" if fails == 0 else "SHOTS FAIL (%d)" % fails); quit(1 if fails else 0)
