extends SceneTree
## First-person arms for every ranged weapon: aimed and ready, then mid-reload. Run:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/captain_fpv_shots.gd -- --out=shots/fpv
var C
var S
var out := "shots/fpv"
const DT := 1.0 / 60.0

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	S = (load("res://scenes/captain/captain_test.tscn") as PackedScene).instantiate()
	S.playable = false
	root.add_child(S)
	await process_frame
	C = root.get_node("Captain")
	C.set_process(false)
	C.x = 0; C.z = -6; C.yaw = 0; C.cam_yaw = 0
	S.cam.current = true
	var list := [["bow", 0], ["bow", 1], ["bow", 2], ["bow", 3], ["sling", 0], ["sling", 1], ["sling", 2], ["sling", 3], ["sling", 4], ["spear", 0], ["spear", 1], ["spear", 2]]
	for it in list:
		C.arms.set_main(C, it[0], it[1])
		C.inp.aim = true; C.inp.atk = false
		_run(50)
		await _snap("%s%d_ready" % [it[0], it[1]])
		C.inp.atk = true; _run(2); C.inp.atk = false
		var rate := maxf(0.3, float(C.arms.ranged_stats().get("rate", 1.0)))
		_run(int(0.35 / rate * 60.0))
		await _snap("%s%d_reload" % [it[0], it[1]])
		C.inp.aim = false; _run(20)
	print("FPV SHOTS saved in ", out)
	quit()

func _run(n: int) -> void:
	for i in n: C.step(DT, DT)

func _snap(name: String) -> void:
	for i in 3: await process_frame
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
