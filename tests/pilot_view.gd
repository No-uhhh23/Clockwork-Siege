extends SceneTree
## Is the view clear when he aims as an automaton (right button)? Every ranged automaton at every grade, posed by the real rig code, seen through the captain's
## own camera, looking down, level and up, before and after a shot: how much of the middle of the picture its own body and weapon cover.
## Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/pilot_view.gd [-- --ids=minigun@3,bow@0] [--out=/tmp/shots] [--size=320x180] [--limit=3] [--fx: count smoke and flashes too] [--noaim: standing, the chase view]
## Prints the worst % covered within 9% of the screen's height of the crosshair ("mid", a gun's own sights may just touch it), within 20% ("near") and of all. FAIL over the limit.

const DT := 1.0 / 60.0

func _init() -> void:
	await process_frame
	var o := {"ids": "", "out": "", "size": "320x180", "limit": "3"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); o[kv[0]] = kv[1] if kv.size() == 2 else "1"
	var sz: PackedStringArray = o.size.split("x"); var w := int(sz[0]); var h := int(sz[1]); root.size = Vector2i(w, h)
	var S: Node = (load("res://scenes/captain/captain_test.tscn") as PackedScene).instantiate(); S.playable = false; root.add_child(S)
	await process_frame
	var C = root.get_node("Captain"); C.set_process(false); C.ctl = true
	for n in S.find_children("*", "", true, false):   # only he and the sky are drawn
		if n is WorldEnvironment: n.environment = Environment.new(); n.environment.background_mode = Environment.BG_COLOR; n.environment.background_color = Color(0, 1, 0)
	var cam := Camera3D.new(); root.add_child(cam); cam.current = true; C.camera = cam
	var ids: Array = Array(o.ids.split(",")) if o.ids != "" else []
	if ids.is_empty():
		var A: Dictionary = root.get_node("KsData").table("auto_arms")
		for k in A: if not A[k].get("melee"): for g in 4: ids.append("%s@%d" % [k, g])
	if o.out != "": DirAccess.make_dir_recursive_absolute(o.out)
	var bad := []
	for id: String in ids:
		C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.inp.move = Vector2.ZERO; C.inp.aim = not o.has("noaim")
		C.set_pilot(id.get_slice("@", 0), int(id.get_slice("@", 1)))
		var worst := [0.0, 0.0, 0.0]; var keep: Image = null; var log := ""
		for pi in [-0.35, 0.0, 0.3]:
			C.cam_pitch = pi; C.inp.atk = false; _run(C, 60)
			for k in 3:
				if k == 1: C.inp.atk = true; _run(C, 8)
				if k == 2: C.inp.atk = false; _run(C, 28)
				for n in root.find_children("*", "GeometryInstance3D", true, false):
					if not C.rig.root.is_ancestor_of(n) and not o.has("fx"): n.layers = 0
				await process_frame
				await RenderingServer.frame_post_draw
				await process_frame
				var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var b := im.get_data(); var q := [0, 0, 0]; var tot := [0, 0, 0]
				for y in range(0, h, 2): for x in range(0, w, 2):
					var r := Vector2(x - w * 0.5, y - h * 0.5).length() / h; var j := (y * w + x) * 3
					var on := 0 if b[j] < 40 and b[j + 1] > 215 and b[j + 2] < 40 else 1
					if r < 0.09: q[0] += on; tot[0] += 1
					if r < 0.2: q[1] += on; tot[1] += 1
					q[2] += on; tot[2] += 1
				for i in 3: worst[i] = maxf(worst[i], 100.0 * q[i] / tot[i])
				log += " %d" % roundi(100.0 * q[0] / tot[0])
				if pi == 0.0 and k == 0 or o.has("all"): keep = im; if o.out != "": im.save_png("%s/%s_%s_%d.png" % [o.out, id, pi, k])
		print("PILOT %-11s mid %5.1f  near %5.1f  all %5.1f  |%s  fov %.0f aim %.2f" % [id, worst[0], worst[1], worst[2], log, cam.fov, C.pa.aimK])
		if worst[0] > float(o.limit): bad.append(id)
	print("PILOT VIEW %s: %d checked, blocked: %s" % ["PASS" if bad.is_empty() else "FAIL", ids.size(), bad]); quit()

func _run(C, n: int) -> void:
	for i in n: C.step(DT, DT); C.update_camera(DT)
