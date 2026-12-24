extends SceneTree
## Rival Castles from the title screen, and the campaign's save beside it. Uses the real save file: ALWAYS run it with a HOME of its own.
##   HOME=$(mktemp -d) godot --headless --path . --script tests/rival_title_test.gd -- --real-save --sandbox-home
var bad := []
var S: Node; var G: Node; var UI: Node; var B: Node; var Net: GDScript
const F := "user://karakuri.save.v1.json"

func _init() -> void:
	if not OS.get_cmdline_user_args().has("--sandbox-home"): print("RIVAL TITLE FAIL: needs its own HOME"); quit(1); return
	await process_frame
	S = root.get_node("Save"); S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	G = root.get_node("Game"); UI = root.get_node("UI"); B = root.get_node("Battle"); Net = load("res://scripts/net/ks_net.gd")
	await until(func(): return G.state == "title" and not G._loading_up())
	# a campaign with a battle under way
	S.data.unlocked = 5; S.data.capXp = 4321.0; S.settings().tips = true; S.settings().autoWave = true
	G.start_battle(2, null); await frames(30)
	B.wave = 8; B.snapshot(); G.to_title(); await frames(5)
	S.persist(); await settle()
	var file0 := FileAccess.get_file_as_string(F); var data0: String = JSON.stringify(S.data)
	ok(S.data.run is Dictionary, "the test save has no battle to continue"); ok(file0.length() > 100, "no save file")
	# asked, and not now
	press("Rival Castles"); await until(func(): return UI.choice_open)
	esc(); await frames(3)
	ok(Net.rival == null, "still there after Not now"); ok(UI.mode == "title", "Not now leads to %s" % UI.mode); same(data0, file0, "Not now")
	# a match, left from the pause menu
	await play(0); var M: Node = Net.rival
	ok(is_equal_approx(M.skill, 0.75), "the first card is not the easy rival"); ok(B.wave <= 0, "starts at wave %s" % B.wave)
	step(25.0); M.send(0); ok(M.purse.sent == 1 or root.get_node("Loot").gold < 27, "no pack sent")
	B.snapshot(); S.persist(); await settle(); ok(FileAccess.get_file_as_string(F) == file0, "the match wrote to the save file")
	UI.open_pause(); ok(find_button("Save & Quit") == null, "Save & Quit offered in a match"); ok(find_button("Leave the match") != null, "no way out in the pause menu")
	UI.settings(UI.open_pause)
	for k in ["Export save", "Import save", "Reset progress"]: ok(find_button(k) == null, k + " offered in a match")
	UI.close_pause(); await frames(2)
	var C := root.get_node("Captain"); C.knock_out(); await frames(3); var V: Node = root.get_node("Hud").vitals
	ok(not V.hearts.visible and B.hearts == 3, "hearts shown or lost in a match"); ok(not root.get_node("Hud").ahead.visible, "coming-foe cards without their drum")
	G.to_title(); await frames(5); UI.settings(UI.title); ok(find_button("Export save") != null, "no Export save on the title"); UI.title()
	ok(Net.rival == null and UI.mode == "title", "left to %s" % UI.mode); same(data0, file0, "leaving")
	ok(root.get_node("Hud").root.find_children("*", "KsRivalHud", true, false).is_empty() and find_type("rival_hud.gd") == 0, "his panel stayed behind")
	ok(not S.dev_on, "saving is still off")
	# the campaign goes on as before
	press("Continue"); await frames(30)
	ok(B.active and B.wave == 7 or B.wave == 6, "the campaign's battle goes on at wave %s" % B.wave); step(3.0); G.to_title(); await frames(5)
	S.data = JSON.parse_string(data0); S.persist(); await settle(); data0 = JSON.stringify(S.data); file0 = FileAccess.get_file_as_string(F)
	# won, again, lost, title; with a setting changed on the way
	await play(2); M = Net.rival; step(22.0); M.bot.share = 0.0; step(0.2); ok(M.won == true, "not won"); ok(root.get_node("Music").mode == "victory", "the win has no fanfare")
	press("Again"); await frames(5); ok(root.get_node("Music").mode == "battle", "Again plays %s music" % root.get_node("Music").mode); ok(M.on and M.n == 0 and M.won == null and is_equal_approx(M.skill, 1.2), "Again did not start afresh")
	S.settings().music = 0.123; step(22.0); B.gate = 0.0; B.defeat(); await frames(2); ok(M.won == false, "not lost"); ok(root.get_node("Music").mode == "defeat", "the loss has no music")
	press("Title"); await settle()
	ok(is_equal_approx(float(S.settings().music), 0.123), "a setting changed in the match was lost"); ok(S.settings().tips == true and S.settings().autoWave == true, "the match's own settings leaked")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(F)); var e: Dictionary = JSON.parse_string(file0); d.settings.erase("music"); e.settings.erase("music")
	ok(d.get("rival") is Dictionary and int(d.rival.n) == 2 and d.rival.best.has("2") and not e.has("rival"), "the record of the two matches: %s" % d.get("rival")); d.erase("rival")

	ok(JSON.stringify(d, "", true) == JSON.stringify(e, "", true), "the save file differs by more than the setting")
	# from the end of a match to the choice of rivals, which now knows the time
	await play(0); M = Net.rival; ok(not M.first, "hints again in the third match"); step(21.0); M.bot.share = 0.0; step(0.2); press("Another rival"); await until(func(): return UI.choice_open)
	ok(Net.rival != null and Net.rival != M and not S.dev_on, "no new choice"); ok(root.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text.begins_with("Beaten in")), "no best time on the cards")
	esc(); await frames(3); ok(Net.rival == null and UI.mode == "title", "not back at the title")
	print("RIVAL TITLE ", "PASS" if bad.is_empty() else "FAIL %s" % [bad]); quit(0 if bad.is_empty() else 1)

func play(card: int) -> void:
	press("Rival Castles"); await until(func(): return UI.choice_open); UI._choice_pick.call(card)
	await until(func(): return Net.rival != null and Net.rival.on)
func step(t: float) -> void:
	for i in ceili(t * 30.0): G.step_sim(1.0 / 30.0)
func same(d: String, f: String, at: String) -> void:
	ok(JSON.stringify(S.data) == d, at + ": his save in memory changed"); ok(FileAccess.get_file_as_string(F) == f, at + ": the save file changed")
func ok(c: bool, m: String) -> void:
	print("at ", Time.get_ticks_msec(), " ", "ok  " if c else "BAD ", "(%s)" % m)
	if not c: bad.append(m)
func frames(n: int) -> void: for i in n: await process_frame
func settle() -> void: await create_timer(0.6, true, false, true).timeout
func until(f: Callable) -> void:
	var t := Time.get_ticks_msec()
	while not f.call():
		await process_frame
		if Time.get_ticks_msec() - t > 60000: print("RIVAL TITLE FAIL: waited too long ", bad); quit(1); await create_timer(5.0).timeout
func esc() -> void:
	var a := InputEventAction.new(); a.action = "ui_cancel"; a.pressed = true; root.push_input(a)
func find_button(t: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree() or b.is_queued_for_deletion(): continue
		if b.text == t: return b
		for l in b.find_children("*", "Label", true, false): if l.text == t: return b
	return null
func press(t: String) -> void:
	var b := find_button(t)
	if b: b.pressed.emit()
	else: bad.append("no button " + t)
func find_type(f: String) -> int:
	return root.find_children("*", "Control", true, false).filter(func(c): return c.get_script() and c.get_script().resource_path.ends_with(f) and not c.is_queued_for_deletion()).size()
