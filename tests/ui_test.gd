extends SceneTree
## Headless: builds every UI screen and the HUD with fake data. godot --headless --path . --script tests/ui_test.gd (UI PASS / FAIL)
var fails := []
func ok(c: bool, what: String) -> void:
	if not c: fails.append(what)

func _initialize() -> void:
	await process_frame
	var S: Node = root.get_node("Save"); S.dev_on = true
	var U: Node = root.get_node("UI")
	for f in [func(): U.title(), func(): U.campaign(), func(): U.settings(), func(): U.controls(), func(): U.codex("enemies"), func(): U.codex("bosses"),
			func(): U.codex("towers"), func(): U.codex("vows"), func(): U.relics("gear"), func(): U.relics("charms"), func(): U.relics("relics"),
			func(): U.victory({"first": true, "cxp": 420}), func(): U.defeat({"cxp": 80}), func(): U.vows({"form": "nagae"}), func(): U.text_box("x", "y", Callable(), true)]:
		f.call()
		await process_frame
		ok(U.root.get_child_count() > 0, "screen built: %s" % U.mode)
	U.close_choice()
	if root.has_node("Hud"):
		var H: Node = root.get_node("Hud")
		H.build(); H.toast("hello"); H.banner("城", "The castle ascends"); H.note("[b]note[/b]")
		for i in 5:
			H.update(0.05); await process_frame
		ok(H.built, "hud built")
	# the tower UI on a real battle: raise from the build cards, the panel, evolve cards, reset cards, TowerMenu
	if root.has_node("Towers") and root.has_node("Battle"):
		var B: Node = root.get_node("Battle")
		var H: Node = root.get_node("Hud")
		U.start_battle(0, null)
		for i in 3: await process_frame
		if root.has_node("Game") and root.get_node("Captain").ctl: root.get_node("Captain").release_control()   # Game puts him on foot: the map view shows the panel
		B.grant_rights(1)
		var pl: Variant = null
		for p in root.get_node("World").plots:
			if p.open and p.tower == null: pl = p; break
		ok(pl != null, "an open plot")
		U.tw.build(pl)
		ok(U.choice_open, "build cards open")
		U._choice_pick.call(1)   # Magic
		var t: Variant = pl.tower if pl else null
		ok(t != null and t.form == "onmyo", "raised onmyo")
		ok(B.rights == 0, "build right spent")
		if t:
			H.select(t); H._update_panel()
			ok(H.panel.visible and H.ui_el("enh") != null, "tower panel with Upgrade tile")
			t.kp = 1e6
			U.tw._process(0.1)
			ok(U.choice_open, "evolve cards raised by the watcher")
			U._choice_pick.call(0)
			ok(t.level == 2, "evolved to level 2")
			U.tw.reset_choice(t)
			ok(U.choice_open, "reset cards open")
			U._choice_pick.call(0)
			var n: Variant = pl.tower
			ok(n != null and n != t and n.level == 1, "reset to a new tier-I tower")
			U.tw.open_menu(n)
			ok(U.mode == "towermenu", "tower menu open")
			U.tw.close_menu()
			ok(U.mode == "none", "tower menu closed")
		root.get_tree().paused = false
	print("UI ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
