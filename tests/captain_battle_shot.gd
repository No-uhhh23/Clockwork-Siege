extends SceneTree
## The captain on a real map (World + Enemies + Battle autoloads) fighting a horde, seen through his own third-person camera.
## Run (cloud): xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/captain_battle_shot.gd -- [--out=shots]

func _init() -> void:
	await process_frame
	var out := "shots"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	var w := Node3D.new(); root.add_child(w)
	var B: Node = root.get_node("Battle"); var E: Node = root.get_node("Enemies"); var C: Node = root.get_node("Captain")
	var Wd: Node = root.get_node("World")
	B.manual = true
	B.start(0)
	E.attach(w)
	var p: GamePath = B.paths[0]
	var kinds := ["kohitsuji", "ne", "inu", "usagi", "hitsuji"]
	for i in 60:
		E.spawn(kinds[i % kinds.size()], p, p.ext_s + randf_range(10.0, 30.0), randf_range(-2.6, 2.6), {"grown": true})
	for k in 60: B.step(1.0 / 30.0)
	var f: Variant = E.nearest_n(0, 0, 400, 1)
	var tgt: Vector3 = Vector3(f[0].x, 0, f[0].z) if f.size() else Vector3(0, 0, 30)
	var dir := tgt.normalized()
	var at := tgt - dir * 9.0
	var cam := Camera3D.new(); w.add_child(cam); cam.current = true
	C.player_input = false
	C.set_process(false)
	C.spawn(w, at, 4)
	C.take_control(cam)
	C.yaw = atan2(dir.x, dir.z); C.cam_yaw = C.yaw
	C.inp.move = Vector2(0, 1)
	for k in 40:
		C.step(1.0 / 60.0, 1.0 / 60.0); B.step(1.0 / 60.0)
	C.inp.move = Vector2.ZERO
	C.inp.atk_down = true; C.inp.atk = true; C.step(1.0 / 60.0, 1.0 / 60.0); C.inp.atk = false
	for k in 9:
		C.step(1.0 / 60.0, 1.0 / 60.0); B.step(1.0 / 60.0)
	print("captain y %.2f ground %.2f" % [C.y, Wd.height(C.x, C.z)])
	root.size = Vector2i(1600, 900)
	for k in 6:
		E.render(); await process_frame
	DirAccess.make_dir_recursive_absolute(out)
	root.get_texture().get_image().save_png(out.path_join("captain_battle.png"))
	print("SHOT saved ", out.path_join("captain_battle.png"))
	quit()
