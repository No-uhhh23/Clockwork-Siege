extends SceneTree
## Coins and gems lying in the grass, seen close. Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/loot_shot.gd -- --out=shots/loot.png
func _init() -> void:
	var out := "shots/loot.png"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	await process_frame
	var W = root.get_node("World"); var FX = root.get_node("FX"); var L = root.get_node("Loot")
	for n in ["Enemies", "Battle", "Waves", "Captain", "Towers", "Combat", "Possess"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder)
	W.build(0, 0, holder); FX.manual = true; root.size = Vector2i(1280, 640)
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 40; cam.current = true
	var gy: float = W.height(0, -40)
	cam.look_at_from_position(Vector3(0, gy + 2.2, -45), Vector3(0, gy + 0.5, -40.6))
	L.warm()
	var i := 0
	for x in 7:
		for z in 2:
			var c = L.Coin.new(); c.st = 1; c.x = -2.4 + x * 0.8; c.z = -41.0 + z * 1.2; c.y = W.height(c.x, c.z) + 0.35; c.ph = i * 0.9
			if z == 1: c.gem = ["", "ruby", "sapphire", "emerald", "diamond", "ruby", "emerald"][x]
			i += 1; L.set("native_on", false); L._nat = null; L._nat_tried = true; L.coins.append(c)
	for q in 4:
		L.render(); FX.update(1.0 / 60.0); await process_frame
	await process_frame
	root.get_texture().get_image().save_png(out); quit()
