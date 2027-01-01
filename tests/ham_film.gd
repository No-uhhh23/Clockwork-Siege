extends SceneTree
## The axes' blows filmed on the test ground (a picture every --every frames), from the side and as the player sees them:
##   xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --resolution 480x480 --script tests/axe_film.gd -- --out=/tmp/axe
## --form=0..4 (3, 4 = twins), --part=chain|rush|throw|whirl, --chain=0|1 (which of the two), --cam=side|front|game, --foes=1, --rate=1, --look=0..12
@warning_ignore("shadowed_global_identifier") const DT := 1.0 / 60.0
var C; var S; var cam: Camera3D
var o := { out = "/tmp/axe", form = "1", part = "chain", chain = "0", cam = "side", every = "2", foes = "0", look = "6", ang = "1.35", dist = "5.4", rounds = "1", rage = "0" }
var n := 0; var shot := 0
func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(o.out)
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
	C.set_look(int(o.look)); C.arms.set_main(C, str(o.get("line","axe")), int(o.form))
	C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0
	if o.cam != "game": cam = Camera3D.new(); cam.fov = 38; S.add_child(cam); cam.current = true
	if o.foes == "1":
		for i in 5: var e = S.add_dummy(Vector3((i - 2) * 1.3, 0, 2.4 + absf(i - 2) * 0.3)); e.hp = 1e9; e.max_hp = 1e9
	var I: Dictionary = C.inp
	await go(50, false)
	if o.rage == "1": C.art.add_fury(100.0)
	match o.part:
		"chain":
			var I2: Dictionary = C.inp
			for i in int(float(o.get("secs","2.2")) * 60.0):
				I2.atk_down = i % 10 == 0 and i < int(float(o.get("tap","1.8")) * 60.0); I2.atk = I2.atk_down; I2.atk_held = 0.0
				await go(1)
		"rush":
			I.sprint = true; I.move = Vector2(0, 1); await go(30); await click(0); I.sprint = false; I.move = Vector2.ZERO; await go(55)
		"throw":
			I.aim_down = true; await go(1); I.aim_down = false; await go(95)
		"whirl":
			I.atk_down = true; I.atk = true
			for i in 60: I.atk_held += DT; await go(1); I.atk_down = false
			I.atk = false; await go(50)
	quit()
func click(ch: int) -> void:
	var first: bool = C.combo_n == 0
	if first: seed([0, 1][ch])
	C.inp.atk_down = true; C.inp.atk = true; C.inp.atk_held = 0.0
	if first:
		for s in 50:   # a seed that picks the chain asked for
			seed(s)
			if randi() % 2 == ch: seed(s); break
	await go(1); C.inp.atk = false; C.inp.atk_down = false
func go(k: int, film := true) -> void:
	for i in k:
		var G: Node = root.get_node("Game")   # the hit pause, as Game does it
		var dt := DT
		if G.hit_stop_t > 0.0: G.hit_stop_t -= DT; dt = 0.0
		var was = C.act
		C.step(dt, DT); n += 1
		if C.act != was: print("%.2f %s %s" % [n * DT, C.act.kind if C.act else "-", C.act.M.get("kind","") if C.act and C.act.has("M") else ""])
		if not film or n % int(o.every): continue
		if cam:
			var a := float(o.ang) if o.cam == "side" else 0.35   # --ang=2.4: over his shoulder
			cam.position = Vector3(C.x + sin(a) * float(o.dist), 1.9, C.z + cos(a) * float(o.dist)); cam.look_at(Vector3(C.x, 1.45, C.z))
		RenderingServer.render_loop_enabled = true   # needs --fixed-fps
		await process_frame
		RenderingServer.render_loop_enabled = false
		root.get_texture().get_image().save_jpg(str(o.out).path_join("%04d.jpg" % shot), 0.9); shot += 1
		if shot == 1: print("first")
