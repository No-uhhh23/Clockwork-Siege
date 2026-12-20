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
	print("UI ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
