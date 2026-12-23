extends SceneTree
## The captain's moves filmed on the test ground, a picture every few frames (compare a change to cap_body.gd with the old one):
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 480x480 --script tests/captain_motion.gd -- --out=/tmp/run --part=run
## --part: run, strafe, cuts, or a weapon line (hammer, axe, bow, sling, spear), or an automaton he pilots (odachi@2); --every=2 frames, --ang=1.35 (camera, 0 = in front), --dist=5.2
var C
var S
var side: Camera3D
var out := "/tmp/m"
var part := "run"
var every := 2
var n := 0
var shot := 0
var ang := 1.35
var dist := 5.2
var look := 6
var high := 1.0
const DT := 1.0 / 60.0
func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--part="): part = a.substr(7)
		if a.begins_with("--every="): every = int(a.substr(8))
		if a.begins_with("--ang="): ang = float(a.substr(6))
		if a.begins_with("--dist="): dist = float(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out)
	seed(5)
	S = load("res://scenes/captain/captain_test.tscn").instantiate(); S.playable = false
	root.add_child(S)
	await process_frame
	C = root.get_node("Captain"); C.set_process(false)
	for e in S.enemies.list: e.alive = false; e.node.visible = false
	S.tower_stub.list.clear()
	for c in S.get_children():
		if c is MeshInstance3D and c.mesh is CylinderMesh: c.visible = false
		if c is MeshInstance3D and c.mesh is PlaneMesh:
			var im := Image.create(64, 64, true, Image.FORMAT_RGB8)
			for yy in 64:
				for xx in 64: im.set_pixel(xx, yy, Color(0.2, 0.23, 0.14) if (xx / 32 + yy / 32) % 2 else Color(0.15, 0.18, 0.1))
			im.generate_mipmaps()
			c.material_override.albedo_color = Color.WHITE
			c.material_override.albedo_texture = ImageTexture.create_from_image(im); c.material_override.uv1_scale = Vector3(80, 80, 1)
	C.set_look(look)
	side = Camera3D.new(); side.fov = 38; S.add_child(side); side.current = true
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0
	var I: Dictionary = C.inp
	if part == "run":
		await go(20, false); I.move = Vector2(0, 1); await go(70); I.sprint = true; await go(60); I.sprint = false; I.move = Vector2.ZERO; await go(50)
	elif part == "strafe":
		_dummy(6.0); await go(20, false); I.move = Vector2(1, 0); await go(50); I.move = Vector2(-1, 0); await go(40); I.move = Vector2(0, -1); await go(40); I.move = Vector2(0, 0); await go(30)
	elif "@" in part:   # an automaton he pilots
		C.cmd = { form = true, level = 3, x = 0.0, z = 0.0, cap_unit = null }
		C.set_pilot(part.get_slice("@", 0), int(part.get_slice("@", 1))); dist *= C.S() / 1.5; high = C.S() / 1.5
		var gun: bool = C.pa.on()
		await go(30, false); I.move = Vector2(0, 1); await go(80); I.sprint = true; await go(50); I.sprint = false; I.move = Vector2.ZERO; await go(35)
		if gun:
			_dummy(C.z + 14.0); I.atk = true; await go(70); I.move = Vector2(1, 0); await go(50); I.atk = false; I.move = Vector2.ZERO
		else:
			for k in 4: await click(); await go(24)
			await go(40)
			C.stomp_cd = 0.0; I.throw_hit = true; await go(65)
			C.start_pilot_move(C.pilot.st.whirl); await go(60)
		I.dodge_hit = true; await go(60)
	else:
		if part != "cuts": C.arms.set_main(C, part.split("_")[0], 1)
		if part == "bow": _dummy(11.0)
		await go(40, false)
		if part == "bow":
			I.atk = true; await go(60); I.atk = false; I.move = Vector2(0, 1); I.sprint = true; await go(60)
		else:
			for k in 6: await click(); await go(16)
			await go(50)
			I.sprint = true; I.move = Vector2(0, 1); await go(45); await click(); await go(12); await click(); I.sprint = false; I.move = Vector2.ZERO; await go(40)
			I.dodge_hit = true; I.move = Vector2(1, 0); await go(3); I.move = Vector2.ZERO; await go(35)
			I.jump_hit = true; await go(60)
			await click()
			for i in 50: I.atk = true; I.atk_held += DT; await go(1)
			I.atk = false; await go(50)
	quit()
func _dummy(d: float) -> void:
	var e: Dictionary = S.add_dummy(Vector3(0, 0, d)); e.node.visible = false; e.hp = 1e9
func click() -> void:
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0; await go(1); C.inp.atk = false
func go(k: int, film := true) -> void:
	for i in k:
		C.step(DT, DT); n += 1
		if film and n % every == 0:
			side.position = Vector3(C.x + sin(ang) * dist, 1.7 * high, C.z + cos(ang) * dist)
			side.look_at(Vector3(C.x, 1.25 * high, C.z))
			await process_frame
			root.get_texture().get_image().save_jpg(out.path_join("%04d.jpg" % shot), 0.88); shot += 1
