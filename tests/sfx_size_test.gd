extends SceneTree
## A sound may be given its size as a class ("XL") or, as V6.2 did for giants and Meta's lightning strike does, as a number: neither may raise a script error
## (one stops the game when it runs from the editor).   godot --headless --path . --script tests/sfx_size_test.gd
func _init() -> void:
	await process_frame
	var S := root.get_node("Sfx"); var bad := 0
	for c in [[null, "killM"], ["", "killM"], ["XS", "killS"], ["M", "killM"], ["L", "killL"], ["XXL", "killX"], [2, "killX"], [1.0, "killX"]]:
		var got: Variant = S.foley_key("cutKill", {"size": c[0]})
		if got != c[1]: bad += 1; print("FAIL size ", c[0], ": ", got, ", not ", c[1])
	print("SFX SIZE ", "PASS" if bad == 0 else "FAIL"); quit(bad)
