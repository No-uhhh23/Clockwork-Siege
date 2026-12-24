extends SceneTree
## Castle ranks and levels go on past XIII: godot --headless --path . --script tests/roman_test.gd
func _init() -> void:
	await process_frame
	var C := root.get_node("Castle"); var bad := 0
	for q in [[-1, ""], [0, ""], [1, "I"], [4, "IV"], [9, "IX"], [13, "XIII"], [14, "XIV"], [17, "XVII"], [40, "XL"], [99, "XCIX"], [140, "CXL"]]:
		if C.roman(q[0]) != q[1]: print("FAIL  %d gives %s, not %s" % [q[0], C.roman(q[0]), q[1]]); bad += 1
	print("ROMAN PASS" if bad == 0 else "ROMAN FAIL"); quit(bad)
