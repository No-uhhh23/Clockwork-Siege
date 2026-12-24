extends SceneTree
## The Iron Colossus's own shader has been drawn before the battle begins, in every way he is ever drawn (picture and shadow, his vertex layout).
## Needs a picture: xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . --script tests/warm_colossus_test.gd
func _init() -> void:
	await process_frame
	if DisplayServer.get_name() == "headless": print("WARM COLOSSUS SKIPPED (it needs a window)"); quit(); return
	root.size = Vector2i(320, 180)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var U := root.get_node("Units"); var bad := 0
	for i in 10: await process_frame
	G.dev_enter(0)
	for i in 30: await process_frame
	var early: bool = U._kinds.has("colossus")
	var drawn: Dictionary = G.warm._drawn.duplicate()
	var H: Object = U._kind("colossus")   # only now is his own model here
	for m: MultiMeshInstance3D in H.pics + H.shads:
		var ms: Mesh = m.multimesh.mesh
		var key := [m.material_override.shader.get_rid(), ms.surface_get_format(0), m.cast_shadow, m.multimesh.use_colors, m.multimesh.use_custom_data]
		var has := drawn.has(key); bad += int(not has)
		print("ok    " if has else "FAIL  ", m.name, " ", key.slice(1))
	print("his model was not there yet: ", not early); if early: bad += 1
	print("WARM COLOSSUS PASS" if bad == 0 else "WARM COLOSSUS FAIL"); quit(bad)
