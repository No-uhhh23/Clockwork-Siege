extends SceneTree
## A run saved while an omen held (Dec 24 to 31, removed since) goes on as an ordinary battle, and no cards come in the breaks.
##   godot --headless --fixed-fps 60 --path . --script tests/old_omen_save_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void:
	for i in n: await process_frame
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(20)
	var B := root.get_node("Battle"); var S := root.get_node("Save"); var U := root.get_node("UI"); var Wv := root.get_node("Waves"); var A := root.get_node("Armory")
	S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().autoWave = false; S.data.unlocked = 3; S.data.run = null
	U.start_battle(1, null); await fr(20)
	B.wave = 16; var run: Dictionary = B.run_now(16)
	ok(not run.has("omen"), "nothing about omens is saved")
	for om in [["blade", 18], ["walls", 17], ["", 17], [], "x"]:
		var old := run.duplicate(true); old.omen = om; S.data.run = old
		U.start_battle(1, old); await fr(5)
		var calm: bool = B.wave == 16 and B.state == "between"
		B.sword_start = true; root.get_node("Captain").player_input = true; B.between_t = 60.0
		for i in 240:   # (the cards came 1.4 s into the break)
			await process_frame
			if U.choice_open: calm = false
		var said: Dictionary = B.next_wave
		if said.is_empty(): said = Wv.make(1, 17)
		ok(calm and not said.has("omen"), "omen %s: loaded, no cards in the break before wave 17" % [om])
		B.start_wave(); await fr(5)
		ok(B.state == "wave" and B.wave == 17 and not B.wave_data.has("omen") and not A.boons.has("dmg") and not S.data.run.has("omen"), "  wave 17 is an ordinary one")
	print("OLD OMEN SAVE ", "PASS" if fails == 0 else "FAIL %d" % fails); quit(fails)
