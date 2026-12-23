extends SceneTree
## The pieces of tools/world/scenery.gd side by side in a realm's own light: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/scenery_shot.gd --
##   --map=0 --kinds=house_0,house_1,lantern_0 --out=DIR [--cell=9] [--size=1280x720] [--up=3.2]    -> DIR/s<map>.png
func _init() -> void:
	var o := {"map": "0", "out": "shots/scenery", "size": "1280x720", "kinds": "house_0,lantern_0", "cell": "8", "up": "3.0", "cols": "4"}
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var W: Node = root.get_node("World")
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder); root.get_node("Save").settings().quality = "high"; root.get_node("Perf").apply_settings()
	W.build(int(o.map), 0, holder); root.get_node("FX").manual = true
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1])); DirAccess.make_dir_recursive_absolute(o.out)
	var y := 90.0; var fl := MeshInstance3D.new(); fl.mesh = CylinderMesh.new(); fl.mesh.top_radius = 60; fl.mesh.bottom_radius = 60; fl.mesh.height = 1.0; fl.position.y = y - 0.5; holder.add_child(fl)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color("#7d8a5c") if W.region.base != "winter" else Color("#d4dfec"); fl.material_override = fm; W.sun.directional_shadow_max_distance = 120.0
	var ks: PackedStringArray = o.kinds.split(","); var c := float(o.cell); var cols := mini(int(o.cols), ks.size()); var rows := ceili(ks.size() / float(cols)); var s := Vector3(-W.sun.global_basis.z.x, 0, -W.sun.global_basis.z.z).normalized()
	var fwd := s.rotated(Vector3.UP, 0.75); var rt := fwd.cross(Vector3.UP)   # the sun comes from behind the camera's left shoulder
	for i in ks.size():
		var mi := MeshInstance3D.new(); mi.mesh = load("res://assets/world/props/%s/%s.res" % [W.region_key, ks[i]]); mi.material_override = W.TOWER_MAT
		mi.position = rt * (i % cols - (cols - 1) * 0.5) * c + fwd * ((i / cols) * c) + Vector3(0, y, 0); mi.rotation.y = atan2(-fwd.x, -fwd.z) + 0.45; holder.add_child(mi)
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 40; cam.current = true; var mid := Vector3(0, y + 1.2, 0) + fwd * (rows - 1) * 0.5 * c
	cam.look_at_from_position(mid - fwd * c * maxf(cols * 0.78, rows * 1.0) + Vector3(0, float(o.up) * c / 8.0, 0), mid)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw; await process_frame
	root.get_texture().get_image().save_png(o.out.path_join("s%s.png" % o.map)); quit()
