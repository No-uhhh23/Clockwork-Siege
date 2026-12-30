extends SceneTree
## Close pictures of single castle pieces (keep weapons, ascension parts, the works cannon, the Castle Dragon) in map 0's light.
##   xvfb-run -a godot --rendering-driver vulkan --path . --script tests/castle_pieces_shot.gd -- --out=shots/castle
##     --pieces=keep_gun_46_a,gun_epic,asc:fire_great,dragon   (asc:<node> = one part of asc.scn)   [--yaw=35] [--size=900x700]

func _init() -> void:
	await process_frame
	var out := "shots/castle"
	var pieces: Array = ["gun_epic"]
	var yaw := 35.0
	var size := Vector2i(900, 700)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() != 2: continue
		match kv[0]:
			"out": out = kv[1]
			"pieces": pieces = Array(kv[1].split(","))
			"yaw": yaw = float(kv[1])
			"size": size = Vector2i(int(kv[1].split("x")[0]), int(kv[1].split("x")[1]))
	DirAccess.make_dir_recursive_absolute(out)
	root.get_node("Save").settings().quality = "high"
	root.get_node("Perf").apply_settings()
	root.get_node("World").build(0)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 35
	cam.current = true
	root.size = size
	for p: String in pieces:
		var n: Node3D = _piece(p)
		if n == null:
			print("MISSING ", p)
			continue
		root.add_child(n)
		n.position = Vector3(0, 40, 0)
		var box := AABB()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree(): continue
			var b := m.global_transform * m.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		var c := box.get_center()
		var d := box.size.length() * 0.86
		var q := deg_to_rad(yaw)
		cam.look_at_from_position(c + Vector3(sin(q) * d, d * 0.42, cos(q) * d) * 1.05, c)
		for k in 6: await process_frame
		root.get_texture().get_image().save_png(out.path_join("piece_%s.png" % p.replace(":", "_")))
		print("SHOT ", p)
		n.free()
	quit()

func _piece(p: String) -> Node3D:
	if not p.begins_with("asc:"):
		var ps := load("res://assets/castle/%s.scn" % p) as PackedScene
		var r: Node3D = ps.instantiate() if ps else null
		if r and p == "dragon":   # its parts all sit at the origin: string them out as in flight
			var z := 0.0
			for i in 18:
				var part := r.find_child("part_%d" % i, true, false) as Node3D
				if part == null: break
				part.position = Vector3(sin(i * 0.5) * 0.9, cos(i * 0.4) * 0.5, z)
				z -= 1.75 if i == 0 else 1.02 * maxf(0.4, 1.0 - i * 0.03)
		return r
	var lib := (load("res://assets/castle/%s.scn" % ("ward" if p.begins_with("asc:ward_") else "asc")) as PackedScene).instantiate()
	var v := lib.find_child(p.trim_prefix("asc:"), true, false) as Node3D
	if v == null: return null
	var dup := Node3D.new(); dup.add_child(v.duplicate())
	lib.free()
	return dup
