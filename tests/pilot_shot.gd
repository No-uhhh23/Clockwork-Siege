extends SceneTree
## The automatons the captain pilots, posed by the real rig code (Captain.set_pilot): standing, running, striking or firing.
## Run (cloud): xvfb-run -a godot --rendering-driver vulkan --path . --script tests/pilot_shot.gd -- --ids=odachi@3,spear@1 --out=/tmp/shots [--name=pilots] [--size=440x560]

const DT := 1.0 / 60.0
var C

func _init() -> void:
	await process_frame
	var o := {"ids": "odachi@3", "out": "shots", "name": "pilots", "size": "440x560"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: o[kv[0]] = kv[1]
	var sz := Vector2i(int(o.size.split("x")[0]), int(o.size.split("x")[1]))
	root.size = sz
	var S: Node = (load("res://scenes/captain/captain_test.tscn") as PackedScene).instantiate()
	S.playable = false; root.add_child(S)
	await process_frame
	C = root.get_node("Captain"); C.set_process(false); C.shadow.always = true
	var cam := Camera3D.new(); S.add_child(cam); cam.fov = 40
	var ids: PackedStringArray = o.ids.split(",")
	var sheet := Image.create(sz.x * 4, sz.y * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var p := ids[r].split("@")
		C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.inp.move = Vector2.ZERO
		C.set_pilot(p[0], int(p[1])); _run(50)
		for k in 4:
			match k:
				1: C.inp.move = Vector2(0, 1); _run(47)
				2: C.inp.move = Vector2.ZERO; _run(50); C.inp.atk_down = true; C.inp.atk = true; _run(1); C.inp.atk = false; _run(11)
				3: _run(9)
			var H: float = 1.0 * C.S(); var c := Vector3(C.x, C.y + H * 0.98, C.z); var a: float = C.yaw + (0.65 if k != 1 else 1.1)
			cam.look_at_from_position(c + Vector3(sin(a), 0.12, cos(a)) * H * 3.6, c); cam.current = true
			for i in 3: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, sz), Vector2i(k * sz.x, r * sz.y))
	DirAccess.make_dir_recursive_absolute(o.out)
	sheet.save_png(o.out.path_join(o.name + ".png")); print("PILOT SHOT saved"); quit()

func _run(n: int) -> void:
	for i in n: C.step(DT, DT)
