extends SceneTree
## Can he see what he shoots at while he HOLDS the trigger as an automaton, aimed (right button)? His real rig, camera and effects: a board stands 14 m off behind
## the fire, pictured black and then white in the same instant; how much of the difference is left is how much of the target comes through the flash, smoke and barrels.
## (tests/pilot_view.gd looks at the body and the gun alone, after a single shot: it passed while the rotary gun's own fire hid the whole middle.)
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver vulkan --audio-driver Dummy --fixed-fps 60 --path . --script tests/pilot_fire_view.gd -- [--ids=minigun@3] [--pitch=-0.1] [--storm: its special] [--hip: not aimed] [--out=/tmp/fire] [--size=480x270]
## Prints what is seen within 5% of the screen's height of the crosshair ("mid") and within 20% ("near"): the mean and the worst instant. FAIL under 60% mid / 55% near on average.

const DT := 1.0 / 60.0
var board: MeshInstance3D

func _init() -> void:
	await process_frame
	var o := {"ids": "minigun@0,minigun@3,musket@3,sniper@3,rail@3,rocket@3,bow@3,shuriken@3,spirit@3,fire@3,storm@3,void@3", "out": "", "size": "480x270", "pitch": "-0.1"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); o[kv[0]] = kv[1] if kv.size() == 2 else "1"
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1]))
	var S: Node = (load("res://scenes/captain/captain_test.tscn") as PackedScene).instantiate(); S.playable = false; root.add_child(S)
	await process_frame
	root.disable_3d = true   # software Vulkan draws nothing but the pictures
	var C := root.get_node("Captain"); C.set_process(false); C.ctl = true
	var cam := Camera3D.new(); root.add_child(cam); cam.current = true; C.camera = cam
	if o.out != "": DirAccess.make_dir_recursive_absolute(o.out)
	for n in S.find_children("*", "GeometryInstance3D", true, false): if not C.rig.root.is_ancestor_of(n): n.add_to_group("fire_view_hide")
	board = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(40, 40); board.mesh = q
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.disable_fog = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; board.material_override = m
	board.visible = false; cam.add_child(board); board.position = Vector3(0, 0, -14)
	var bad := []; var x := 0.0; var z := 0.0
	for id: String in o.ids.split(","):
		C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.inp.move = Vector2.ZERO
		C.set_pilot(id.get_slice("@", 0), int(id.get_slice("@", 1)))
		C.inp.aim = not o.has("hip"); C.inp.atk = false
		await _run(C, 150 if o.ids.contains(",") else 40, x, z, float(o.pitch))
		var base := await _seen(C)
		C.inp.atk = true; var mid := []; var near := []
		if o.has("storm"): C.pa.spCD = 0.0; C.pa.special()
		await _run(C, 70, x, z, float(o.pitch))
		for k in 6:
			await _run(C, 11, x, z, float(o.pitch))
			var s := await _seen(C)
			mid.append(100.0 * s[0] / maxf(base[0], 0.01)); near.append(100.0 * s[1] / maxf(base[1], 0.01))
			if o.out != "" and k in [2, 4]:
				board.visible = false; (await _shot()).save_png("%s/%s_%d.png" % [o.out, id, k])
		C.inp.atk = false
		var a := _mean(mid); var b := _mean(near)
		print("FIRE VIEW %-11s mid %5.1f (worst %5.1f)  near %5.1f (worst %5.1f)  aim %.2f shots %d  rate %.1f" % [id, a, mid.min(), b, near.min(), C.pa.aimK, C.pa.shotN, float(C.pa.A.rate) * C.pa.rk()])
		if a < 60.0 or b < 55.0: bad.append(id)
	print("PILOT FIRE VIEW %s %s" % ["PASS" if bad.is_empty() else "FAIL", bad]); quit()

func _mean(a: Array) -> float: return a.reduce(func(s, v): return s + v, 0.0) / a.size()

func _run(C: Node, n: int, x: float, z: float, pitch: float) -> void:
	for i in n:
		paused = false; C.x = x; C.z = z; C.cam_pitch = pitch
		root.get_node("Perf").tier = "high"; root.get_node("FX").k = 1.0
		C.step(DT, DT); C.update_camera(DT)
		await process_frame

func _shot() -> Image:
	paused = true; root.disable_3d = false
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
	root.disable_3d = true
	return im

## [middle, near]: how far the board's white stands off its black, 0..1
func _seen(_C: Node) -> Array:
	var I := []; var hid := []
	for n in get_nodes_in_group("fire_view_hide"): if n.visible: n.visible = false; hid.append(n)   # (the test ground's own dummies)
	board.visible = true
	for c in [Color.BLACK, Color.WHITE]:
		board.material_override.albedo_color = c; I.append((await _shot()).get_data())
	board.visible = false
	for n in hid: n.visible = true
	var w := root.size.x; var h := root.size.y; var s := [0.0, 0.0]; var n := [0, 0]
	for y in range(h * 3 / 10, h * 7 / 10): for xx in range(w / 2 - h / 5, w / 2 + h / 5):
		var r := Vector2(xx - w * 0.5, y - h * 0.5).length() / h
		if r > 0.2: continue
		var j := (y * w + xx) * 3; var d := 0.0
		for c in 3: d += (I[1][j + c] - I[0][j + c]) / 765.0
		s[1] += d; n[1] += 1
		if r < 0.05: s[0] += d; n[0] += 1
	return [s[0] / n[0], s[1] / n[1]]
