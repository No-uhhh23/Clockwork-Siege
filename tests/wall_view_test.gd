extends SceneTree
## What stands on the castle wall never hides the captain: for every sky engine and wall turret he stands right in front of it,
## the eye behind it. It must step aside (shadow only), and be back, exactly as it was, once he has walked off or gone inside.
## godot --headless --fixed-fps 60 --path . --script tests/wall_view_test.gd
var bad := 0
func fr(n: int) -> void: for i in n: await process_frame
func ok(c: bool, t: String) -> void:
	print("ok    " if c else "FAIL  ", t)
	if not c: bad += 1

func looks(n: Node) -> Array:
	return n.find_children("*", "GeometryInstance3D", true, false).map(func(m): return [m.cast_shadow, m.transparency])

func gone(n: Node) -> bool:
	return looks(n).all(func(q): return q[0] == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or q[1] >= 1.0)

func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var Cs := root.get_node("Castle"); var Sky := root.get_node("SkyMissiles")
	await fr(10); G.dev_enter(0); await fr(60); G.dev.close()
	for lvl in [2, 12]:
		Cs.P.shop.missiles = lvl; Cs.P.asc = {"turret": 3}; Cs.view.sync_asc(); C.x = 45.0; C.z = 0.0; C.y = C.ground_y(45.0, 0.0); await fr(150)
		var tall: Array = Sky.racks + Cs.view.asc.get_children().filter(func(n): return n.has_meta("tall"))
		ok(Sky.racks.size() > 0 and tall.size() > Sky.racks.size(), "level %d: %d engines, %d in all" % [lvl, Sky.racks.size(), tall.size()])
		var was := tall.map(looks)
		var hid := 0; var back := 0; var meet := 0
		for i in tall.size():
			var p: Vector3 = tall[i].global_position; var a := atan2(p.z, p.x); var r := Vector2(p.x, p.z).length() + 2.4
			C.x = cos(a) * r; C.z = sin(a) * r; C.y = C.ground_y(C.x, C.z); C.cam_yaw = atan2(cos(a), sin(a)); C.cam_pitch = -0.1
			await fr(50)
			var cam: Camera3D = root.get_camera_3d()
			var h := Vector2(C.x, C.z); var e := Vector2(cam.global_position.x, cam.global_position.z)
			if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), h, e).distance_to(Vector2(p.x, p.z)) > 1.0: continue
			meet += 1
			if gone(tall[i]): hid += 1
			C.x = cos(a) * 45.0; C.z = sin(a) * 45.0; C.y = C.ground_y(C.x, C.z); await fr(40)
			if looks(tall[i]) == was[i]: back += 1
			else: print("      ", tall[i].name, " was ", was[i], " is ", looks(tall[i]))
		ok(meet > 0 and hid == meet, "%d of %d in the way step aside" % [hid, meet])
		ok(back == meet, "%d of %d are back as they were" % [back, meet])
	print("wall_view_test: ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(bad)
