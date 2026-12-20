extends SceneTree
## Headless smoke test: loads the main scene, runs a few frames, reports errors.
## Run: godot --headless --path . --script tests/smoke_test.gd

func _init() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("SMOKE FAIL: main scene did not load")
		quit(1)
		return
	var main := packed.instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var ok := main.get_child_count() > 0
	print("SMOKE ", "PASS" if ok else "FAIL", ": main scene built ", main.get_child_count(), " nodes")
	quit(0 if ok else 1)
