extends SceneTree
## Captain screenshots: the rig in several moments (guard, run, a flurry cut, Kabuto-wari, the iai dash, a flip, a leap, the bow aimed,
## first-person aim, the over-the-shoulder game view). Run:
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/captain_shots.gd -- --out=shots/captain [--stage=5]

var C
var S
var out := "shots/captain"
var stage := 5
const DT := 1.0 / 60.0

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--stage="): stage = int(a.substr(8))
	DirAccess.make_dir_recursive_absolute(out)
	S = (load("res://scenes/captain/captain_test.tscn") as PackedScene).instantiate()
	S.playable = false
	root.add_child(S)
	await process_frame
	C = root.get_node("Captain")
	C.set_process(false)
	C.shadow.always = true   # CapShadow shows only in a battle otherwise
	C.set_look(stage)
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0
	var side := Camera3D.new()
	S.add_child(side)
	_run(40)
	await _shot(side, "1_guard")
	C.inp.move = Vector2(0, 1); C.x = 40; C.z = -30
	_run(40)
	await _shot(side, "2_run")
	C.inp.move = Vector2(0, 0.0); _run(8)
	C.inp.sprint = true; C.inp.move = Vector2(0, 1); _run(30)
	await _shot(side, "3_sprint")
	C.inp.sprint = false; C.inp.move = Vector2.ZERO; C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; _run(60)
	C.inp.atk_down = true; C.inp.atk = true; _run(1); C.inp.atk = false; _run(10)
	await _shot(side, "4_flurry_cut")
	_run(40)
	await _shot(side, "5_kabuto")
	_run(60)
	C.inp.jump_hit = true; _run(12); C.inp.jump_hit = true; _run(14)
	await _shot(side, "6_flip")
	_run(80)
	C.inp.atk_down = true; C.inp.atk = true
	for i in 30:
		C.inp.atk_held += DT; C.inp.atk = true; _run(1)
	await _shot(side, "7_iai_hold")
	C.inp.atk = false; _run(4)
	await _shot(side, "8_iai_dash")
	_run(60)
	var t: Dictionary = S.tower_stub.list[1]
	C.x = t.x - 14; C.z = t.z - 10; C.cam_yaw = atan2(t.x - C.x, t.z - C.z); _run(2)
	C.inp.interact_hit = true; _run(14)
	await _shot(side, "9_leap", true)
	_run(60); C.inp.interact_hit = true; _run(80)
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0
	C.arms.set_main(C, "bow", 1); C.inp.atk = true; _run(30); C.inp.atk = false
	await _shot(side, "10_musket_ready")
	C.inp.aim = true; _run(30)
	S.cam.current = true
	await _frames()
	root.get_texture().get_image().save_png(out.path_join("11_first_person.png"))
	C.inp.aim = false; _run(30)
	C.arms.set_main(C, "blade", 0)
	C.yaw = 0.6; C.cam_yaw = 0.6; C.inp.move = Vector2(0, 1); _run(50)
	C.inp.atk_down = true; C.inp.atk = true; _run(1); C.inp.atk = false; _run(9)
	S.cam.current = true
	await _frames()
	root.get_texture().get_image().save_png(out.path_join("12_game_view.png"))
	# chunk 2: the katana's waves, the hammer and the axes
	C.inp.move = Vector2.ZERO; _run(40)
	C.x = 0; C.z = -2; C.yaw = 0; C.cam_yaw = 0; _run(30)
	C.inp.atk_down = true; C.inp.atk = true; _run(1); C.inp.atk = false; _run(14)
	await _shot(side, "13_katana_waves", true)
	_run(80)
	C.arms.set_main(C, "hammer", 2)
	C.x = 0; C.z = -3; C.yaw = 0; C.cam_yaw = 0; _run(30)
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
	for i in 60:
		C.inp.atk_held += DT; C.inp.atk = true; _run(1)
	await _shot(side, "14_hammer_charge")
	C.inp.atk = false; _run(14)
	await _shot(side, "15_hammer_leap", true)
	_run(80)
	for k in 3:
		C.inp.atk_down = true; C.inp.atk = true; _run(1); C.inp.atk = false; _run(26)
	_run(6)
	await _shot(side, "16_hammer_kick")
	_run(90)
	C.arms.set_main(C, "axe", 3)
	C.x = 0; C.z = 1.5; C.yaw = 0; C.cam_yaw = 0; _run(30)
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
	for i in 50:
		C.inp.atk_held += DT; C.inp.atk = true; _run(1)
	await _shot(side, "17_axe_whirl")
	C.inp.atk = false; _run(60)
	C.act = null; C.inp.aim_down = true; _run(12)
	await _shot(side, "18_axes_thrown", true)
	_run(90)
	C.arms.set_main(C, "axe", 4)
	C.x = 0; C.z = 1.5; C.yaw = 0; C.cam_yaw = 0; C.act = null; C.combo_n = 0; _run(30)
	C.inp.atk_held = 0.0
	C.inp.atk_down = true; C.inp.atk = true; _run(1); C.inp.atk = false; _run(14)
	C.inp.atk_down = true; C.inp.atk = true; _run(1); C.inp.atk = false; _run(9)
	await _shot(side, "19_twin_axes")
	_run(60)
	C.arms.set_main(C, "blade", 0); C.rig.set_weapon("evo4t")
	C.x = 0; C.z = 1.5; C.yaw = 0; C.cam_yaw = 0; C.act = null; C.combo_n = 0; _run(30)
	C.inp.atk_down = true; C.inp.atk = true; _run(1); C.inp.atk = false; _run(13)
	await _shot(side, "20_twin_katanas")
	_run(60)
	C.arms.set_main(C, "blade", 0)
	# the third-person ranged weapons, worked (TPA)
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.act = null; C.inp.aim = false
	for kv in [["bow", 0, 58, "21_bow_drawn"], ["bow", 0, 72, "22_bow_loosed"], ["sling", 0, 80, "23_sling_whirl"], ["sling", 1, 70, "24_slingshot"],
			["sling", 2, 70, "25_chistera"], ["spear", 0, 64, "26_javelin_whip"], ["spear", 1, 70, "27_musket_ram"], ["sling", 3, 60, "28_mortar_pot"], ["spear", 4, 30, "29_rail50_harness"], ["bow", 2, 0, "30_minigun"], ["bow", 3, 0, "31_twin_miniguns"], ["sling", 4, 8, "32_twin_launchers"]]:
		C.arms.set_main(C, kv[0], kv[1]); _run(40)
		if kv[2] == 0: C.inp.atk = true; _run(90)   # the miniguns: spun up and firing
		else: C.inp.atk = true; _run(1); C.inp.atk = false; _run(kv[2])
		await _shot(side, kv[3], false, 1.35)
		C.inp.atk = false
		_run(60)
	# the sniper's scope (first person) and the hornets' nest
	C.arms.set_main(C, "spear", 3); C.yaw = PI; C.cam_yaw = PI; C.inp.aim = true; _run(60)
	S.cam.current = true
	await _frames()
	root.get_texture().get_image().save_png(out.path_join("33_scope.png"))
	C.inp.aim = false; _run(30)
	C.arms.set_main(C, "sling", 4); C.yaw = PI; C.cam_yaw = PI; _run(30)
	C.inp.atk = true; _run(30); C.inp.atk = false
	await _shot(side, "34_hornets", true, 1.35)
	_run(200)
	# the cape streaming back on a run (look 8)
	C.arms.set_main(C, "blade", 0); C.set_look(8); C.yaw = 0; C.cam_yaw = 0; C.inp.move = Vector2(0, 1); _run(50)
	await _shot(side, "35_cape_run", false, 1.6)
	C.inp.move = Vector2.ZERO; _run(30); C.set_look(stage)
	# driving a barracks' automaton (the pilot)
	C.set_pilot("odachi", 3); C.yaw = 0; C.cam_yaw = 0; _run(30)
	C.inp.atk_down = true; C.inp.atk = true; _run(1); C.inp.atk = false; _run(10)
	await _shot(side, "36_pilot_odachi", true, 0.9)
	C.set_pilot("musket", 1); C.inp.atk = true; _run(30); C.inp.atk = false; _run(5)
	await _shot(side, "37_pilot_musket", true, 0.9)
	# PA reloads: the bow re-nocked mid-draw, the rocket tube fed by hand
	C.set_pilot("bow", 2); C.inp.atk = true; _run(4); C.inp.atk = false
	while C.sim_t - C.pa.relT < C.pa.per() * 0.55: _run(1)
	await _shot(side, "38_pilot_bow_nock", false, 1.3)
	C.set_pilot("rocket", 2); C.inp.atk = true; _run(15); C.inp.atk = false
	while C.sim_t - C.pa.relT < 0.35 + (C.pa.per() - 0.4) * 0.55: _run(1)
	await _shot(side, "39_pilot_rocket_feed", false, 1.3)
	C.set_pilot(""); _run(10)
	C.arms.set_main(C, "blade", 0)
	# batch 16: the looks his armour gives him (every slot at tier N)
	for lt in [0, 3, 6, 9, 12]:
		C.rig.load_look(C.stage, C.arms.weapon_id(), "looks", "t%d" % lt)
		C._root.add_child(C.rig.root); C._ps_on = false
		C.yaw = 0; C.cam_yaw = 0; _run(30)
		await _shot(side, "40_look_t%d" % lt, false, 0.5)
	print("SHOTS saved in ", out)
	quit()

func _run(n: int) -> void:
	for i in n:
		C.step(DT, DT)

func _frames() -> void:
	for i in 3:
		await process_frame

## a 3/4 front view of him (follow = frame the whole leap)
func _shot(cam: Camera3D, name: String, follow := false, side_a := 0.75) -> void:
	var c := Vector3(C.x, C.y + 1.4, C.z)
	var a: float = C.yaw + side_a
	var d := 9.0 if follow else 4.6
	cam.position = c + Vector3(sin(a) * d, 0.5 if not follow else 2.0, cos(a) * d)
	cam.look_at(c)
	cam.fov = 50
	cam.current = true
	await _frames()
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
