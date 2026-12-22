extends SceneTree
## Card pictures (UI.preview) under the renderer / thread model Godot was started with: each foe's picture must not be blank and
## must differ from the one before (a read-back before the picture is drawn gives blank or the last foe's picture).
##   xvfb-run -a godot --rendering-driver vulkan --render-thread separate --path . --script tests/preview_check.gd
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 10: await process_frame
	var UI := root.get_node("UI")
	var ids := ["kohitsuji", "ne", "inu", "usagi", "uma", "tora", "ushi", "tori"]
	var got := {}
	for id in ids: UI.preview.get_tex("enemies", id, func(t): got[id] = t)
	UI.preview.get_tex("looks", "t0", func(t): got["cap"] = t)
	for i in 3000:
		await process_frame
		if got.size() == ids.size() + 1: break
	var bad := 0; var prev: PackedByteArray
	for k in ids + ["cap"]:
		var t: Texture2D = got.get(k)
		if t == null: print("PREVIEW %s: none" % k); bad += 1; continue
		var img := t.get_image(); img.convert(Image.FORMAT_RGBA8)
		var d := img.get_data(); var lit := 0
		for j in range(3, d.size(), 4 * 7): if d[j] > 8: lit += 1
		var same := prev.size() == d.size() and prev == d
		print("PREVIEW %-10s %dx%d lit %d%s" % [k, img.get_width(), img.get_height(), lit, " SAME AS PREVIOUS" if same else ""])
		if lit < 50 or same: bad += 1
		prev = d
	print("PREVIEW ", "PASS" if bad == 0 else "FAIL (%d bad)" % bad)
	quit(0 if bad == 0 else 1)
