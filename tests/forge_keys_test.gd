extends SceneTree
## The Forge by keyboard, as a player holds it: Esc before the blow, Esc and Space after it (Dec 24: closing it with a key was a script error).
## Run it so that errors show: godot --headless --fixed-fps 60 --path . --script tests/forge_keys_test.gd 2>&1 | grep -E "ok|FAIL|SCRIPT ERROR|PASS"
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func key(k: Key) -> void:
	for d in [true, false]:
		var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = d; Input.parse_input_event(e); await fr(3)
func click(b: Control) -> void:   # a real click: it leaves the button holding the keys
	var at: Vector2 = b.get_global_transform_with_canvas() * (b.size / 2) * (Vector2(root.size) / root.get_visible_rect().size)
	for d in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = at; e.global_position = at; Input.parse_input_event(e); await fr(4)
func forges(U: Node) -> Array: return U.root.find_children("*", "", true, false).filter(func(n): return n.get_script() == load("res://scripts/ui/forge.gd"))
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var U := root.get_node("UI"); var A := root.get_node("Armory")
	await fr(10); G.dev_enter(0); await fr(30)
	var sl: String = A.SLOTS[0][0]
	for last in ["Esc at once", "Esc after the work", "Space after the work"]:
		A.st(sl).u = 0; A.st(sl).tok = 1
		U.openInventory(); await fr(10)
		var bs: Array = U.root.find_children("*", "Button", true, false).filter(func(b): return not b.disabled and (b.text + " ".join(b.find_children("*", "Label", true, false).map(func(l): return l.text))).contains("Forge"))
		ok(bs.size() == 1, "%s: his own button for the one piece" % last)
		await click(bs[0]); await fr(10)   # (its screen is drawn again when the Forge closes: that is what took the Forge out of the tree)
		var F: Control = forges(U)[0]
		if last != "Esc at once":
			for i in 1200:
				if F.over: break
				if i % 20 == 0: await key(KEY_SPACE)
				else: await process_frame
			ok(F.over and int(A.st(sl).u) == 1, "%s: one upgrade forged" % last)
			for i in 60: await process_frame
			ok(forges(U).size() == 1, "%s: Space struck, it opened no second Forge (%d)" % [last, forges(U).size()])
		await key(KEY_ESCAPE if last.begins_with("Esc") else KEY_SPACE); await fr(10)
		ok(not is_instance_valid(F), "%s: the Forge is closed and the screen behind drawn again" % last)
		ok(U.mode != "none", "%s: and that screen still stands (%s)" % [last, U.mode])
		U.close() if U.has_method("close") else await key(KEY_ESCAPE)
		await fr(10)
	print("FORGE KEYS PASS" if fails == 0 else "FORGE KEYS FAIL"); quit(fails)
