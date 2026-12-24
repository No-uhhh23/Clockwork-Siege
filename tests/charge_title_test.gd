extends SceneTree
## Two charges of the horde a few seconds apart are one title; a later one, and one in the next battle, is told again
## godot --headless --fixed-fps 60 --path . --script tests/charge_title_test.gd
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var Bus := root.get_node("Bus"); var bad := 0
	for i in 10: await process_frame
	G.dev_enter(0)
	for i in 30: await process_frame
	var said := func() -> bool:
		return root.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and l.text in ["The horde charges", "A second charge"])
	for c in [[100.0, 1, true], [103.0, 2, false], [125.0, 2, true], [4.0, 1, true]]:   # battle time, which charge, told?
		for i in 500:
			if not said.call(): break
			await process_frame
		B.total_time = c[0]; Bus.emit("hordeCharge", 40, c[1])
		var seen := false
		for i in 60:
			await process_frame
			seen = seen or said.call()
		print("ok    " if seen == c[2] else "FAIL  ", "at %d s: %s" % [c[0], "told" if seen else "not told"]); bad += int(seen != c[2])
	print("charge_title_test: ", "PASS" if bad == 0 else "FAIL"); quit(bad)
