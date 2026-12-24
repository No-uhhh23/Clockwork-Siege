extends SceneTree
## Several save files (Save.play / create / copy / rename / erase, scripts/ui/saves.gd) on real files: ALWAYS run it with a HOME of its own.
##   HOME=$(mktemp -d) godot --headless --fixed-fps 60 --path . --script tests/save_files_test.gd -- --real-save --sandbox-home
## and the wave left half-way: its early call pays once (Battle.begun).
var fails := 0
var S: Node; var U: Node; var G: Node; var B: Node; var L: Node
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void:
	for i in n: await process_frame
func file(n: int) -> Variant: S.flush(); return JSON.parse_string(FileAccess.get_file_as_string(S.path_of(n))) if FileAccess.file_exists(S.path_of(n)) else null
func put(n: int, t: String) -> void: var f := FileAccess.open(S.path_of(n), FileAccess.WRITE); f.store_string(t); f.close()
func card(n: int) -> Node:
	for c in root.find_children("File%d" % n, "PanelContainer", true, false): if not c.is_queued_for_deletion() and c.is_visible_in_tree(): return c
	return null
func press(at: Node, t: String) -> void:
	for b in (at if at else root).find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion() and not b.disabled and (b.text == t or b.name == t): b.pressed.emit(); await fr(3); return
	ok(false, "no button " + t)
func esc() -> void:
	var a := InputEventAction.new(); a.action = "ui_cancel"; a.pressed = true; root.push_input(a); await fr(3)

func _init() -> void:
	if not OS.get_cmdline_user_args().has("--sandbox-home"): print("SAVE FILES FAIL: needs its own HOME"); quit(1); return
	await process_frame
	S = root.get_node("Save"); U = root.get_node("UI"); G = root.get_node("Game"); B = root.get_node("Battle"); L = root.get_node("Loot")
	# the file of the game before there were several
	ok(S.slot == 1 and S.path_of(1) == "user://karakuri.save.v1.json", "file 1 is the old save's own name")
	var old: Dictionary = S.fresh_save(); old.unlocked = 4; old.capXp = 777.0; old.maps = {"kofu": {"won": true, "best": 50}}; old.story = {"intro": 99, "lessons": 1, "castleLesson": 1}
	put(1, JSON.stringify(old)); S.slot = S._last_slot(); S.data = S.load_save()
	ok(S.slot == 1 and S.data.capXp == 777.0 and int(S.data.unlocked) == 4 and not S.dev_on, "an old save is read as file 1")
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	while G.state != "title" or G._loading_up(): await fr(1)
	U.title(); S.settings().music = 0.31; S.settings().intros = false; S.settings().autoWave = false
	# from the title: a new game beside it
	await press(null, "SaveFiles"); ok(card(1) != null and card(6) != null, "six places are shown")
	await press(card(2), "New game")
	ok(U.mode == "title" and S.slot == 2 and S.data.capXp == 0 and S.data.run == null and int(S.data.unlocked) == 1, "a new game in file 2")
	ok(is_equal_approx(S.settings().music, 0.31), "his settings came along")
	var one: Dictionary = file(1); ok(one.capXp == 777.0 and is_equal_approx(one.settings.music, 0.31), "file 1 as he left it")
	# a battle in file 2, then back to file 1 and again to 2
	S.data.story = old.story.duplicate(); U.start_battle(0, null); await fr(20)
	B.wave = 5; B.state = "between"; B.next_wave = root.get_node("Waves").make(0, 6); B.open_intermission(6); L.gold = 100.0
	var pay: int = B.early_gold(); B.call_wave(); await fr(2)
	ok(pay > 0 and int(L.gold) == 100 + pay and int(S.data.run.gold) == 100 + pay, "calling early paid %d" % pay)
	G.to_title(); await fr(5); U.start_battle(0, S.data.run); await fr(10)
	ok(B.wave == 5 and B.state == "between" and B.early_gold() == 0 and B.between_t > 0.0, "left in the wave and back: that call pays no more")
	B.call_wave(); await fr(2); ok(B.wave == 6 and int(L.gold) == 100 + pay, "called again: still %d gold" % L.gold)
	G.to_title(); await fr(5); U.start_battle(0, JSON.parse_string(JSON.stringify(S.data.run))); await fr(10); ok(B.early_gold() == 0, "and a third time, from the disk")
	B.start_wave(); B.spawners.clear(); root.get_node("Enemies").clear(); B.wave_cleared(); await fr(3)
	for i in 40:
		if U.choice_open: U.close_choice()
		await fr(1)
	ok(B.wave == 6 and B.early_gold() > 0, "the next wave's call pays again: %d" % B.early_gold())
	G.to_title(); await fr(5); ok(int(S.data.run.wave) == 6, "left in the break after it"); U.start_battle(0, S.data.run); await fr(10); ok(B.early_gold() > 0, "and still pays after Continue"); G.to_title(); await fr(5)
	U.title(); await press(null, "SaveFiles"); await press(card(1), "Play")
	ok(S.slot == 1 and S.data.capXp == 777.0 and S.data.run == null and S.data.maps.kofu.won == true, "file 1 again")
	ok(int(file(2).run.wave) == 6 and int(file(2).run.map) == 0, "file 2 keeps its battle")
	S.data.capXp = 800.0; S.persist(); ok(file(1).capXp == 800.0 and file(2).capXp < 700.0, "each is written to its own file")
	# copy, name, erase
	await press(null, "SaveFiles"); await press(card(2), "Copy"); ok(file(3) is Dictionary and int(file(3).run.wave) == 6 and file(3).label == "Save 2 copy", "file 2 copied into file 3")
	await press(card(1), "Rename"); var ed: LineEdit = root.find_children("Name", "LineEdit", true, false).back(); ed.text = "[b]My \"long\" way 一 to the last castle"; ed.text_submitted.emit(ed.text); await fr(3)
	ok(file(1).label.length() <= 24 and file(1).label.begins_with("[b]My \"long\" way"), "renamed: %s" % file(1).label); ok(card(1) != null, "back at the files")
	ok(not S.erase(1) and file(1) != null, "the file being played can't be erased")
	await press(card(3), "Erase"); await esc(); ok(file(3) != null and card(3) != null, "Esc at the question erases nothing")
	await press(card(3), "Erase"); await press(null, "Yes"); ok(file(3) == null and FileAccess.file_exists(S.path_of(3) + ".erased") and card(3) != null, "file 3 erased")
	await esc(); ok(U.mode == "title" and not U.choice_open and not paused, "Esc leads back to the title")
	# all full, one damaged, one cut off while it was written
	for i in [3, 4, 5]: S.copy(1)
	put(6, "{\"rank\": 3, \"cx"); ok(S.free_slot() == 0 and S.copy(1) == 0 and not S.create(4), "no room: nothing is overwritten")
	U.title(); await press(null, "SaveFiles"); ok(not S.play(6) and S.slot == 1, "a damaged file can't be played"); await press(card(6), "Erase"); await press(null, "Yes"); ok(not S.used(6), "but erased")
	DirAccess.rename_absolute(S.path_of(5), S.path_of(5) + ".tmp"); ok(S.used(5) and S.look(5).data.capXp == 800.0 and S.play(5) and S.data.capXp == 800.0, "a file cut off before its last step is found")
	# started again
	S.flush(); ok(S._last_slot() == 5, "the next start opens the file played last"); DirAccess.remove_absolute(S.path_of(5)); S.slot = 1; ok(S._last_slot() == 1, "or file 1 when that one is gone")
	put(1, "broken"); S.data = S.load_save(); ok(S.data.capXp == 0 and FileAccess.get_file_as_string(S.path_of(1) + ".damaged") == "broken", "a damaged file is kept aside before a new game writes over it")
	# erased progress, a code read in: only this file, and it keeps its name
	S.play(4); var code: String = S.export_code(); S.rename(4, "Four"); S.reset(); ok(S.data.capXp == 0 and S.data.label == "Four" and file(2).run != null, "a reset touches only this file")
	S.import_code(code); ok(S.data.capXp == 800.0, "a code read into it")
	S.dev_on = true; ok(not S.play(2) and not S.create(6) and S.copy(2) == 0 and not S.erase(2) and not S.rename(2, "x"), "the Developer's World changes no file"); S.dev_on = false
	print("SAVE FILES PASS" if fails == 0 else "SAVE FILES FAIL"); quit(fails)
