extends SceneTree
## A card never says the same sentence twice ("The castle grows" did for every work without numbers of its own).
##   godot --headless --fixed-fps 60 --path . --script tests/work_cards_test.gd
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Castle"); var U := root.get_node("UI"); var bad := 0
	for i in 10: await process_frame
	G.dev_enter(1)
	for i in 60: await process_frame
	G.dev.close()
	for id in C.WORKS:
		var W: Dictionary = C.WORKS[id]
		U.choice("The castle grows", "", [{"name": W.name, "ico": W.ico, "col": W.col, "tag": C.work_tag(id), "desc": W.desc}], func(_i): pass)
		for i in 3: await process_frame
		var said: Array = U.root.find_children("*", "", true, false).filter(func(n): return (n is Label or n is RichTextLabel) and n.is_visible_in_tree()).map(func(n): return n.get_parsed_text() if n is RichTextLabel else n.text).filter(func(t): return t == W.desc)
		if said.size() != 1: bad += 1; print("  FAIL ", id, ": said ", said.size(), " times")
		U.close_choice(); await process_frame
	print("WORK CARDS PASS (%d)" % C.WORKS.size() if bad == 0 else "WORK CARDS FAIL"); quit(bad)
