extends SceneTree
## Brief 14's castle effects, seen: a wall breach (flying chunks + smoke), the manned keep's rocket battery firing (muzzle,
## back-blast, rockets), a castle card's show (flares bursting over the keep) and Boiling Oil tipped on a crowd.
## Also a runtime check that every new FX/sound path runs (statShow, ascShow, boons, sky artillery, walls mend).
## Run (cloud): xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/castle_fx_shot.gd -- [--out=shots/castle_fx]
## Prints CASTLE FX DONE.

func _init() -> void:
	await process_frame
	var out := "shots/castle_fx"
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and kv[0] == "out": out = kv[1]
	DirAccess.make_dir_recursive_absolute(out)
	var C: Node = root.get_node("Castle")
	var B: Node = root.get_node("Battle")
	var K: Node = root.get_node("Keep")
	var Wl: Node = root.get_node("Walls")
	var E: Node = root.get_node("Enemies")
	var fx: Node = root.get_node("FX")
	var bn: Node = root.get_node("Boons")
	var G: Node = root.get_node_or_null("Game")
	var fr: Node = root.get_node_or_null("Frac")
	if fr: fr.owed = 0
	fx.manual = true   # FX steps with the sim here (llvmpipe frames take seconds: real time would age every spark away between frames)
	var tick := func() -> void:
		fx.update(1.0 / 30.0); await process_frame
	C.sim_p = C.fresh_castle()
	C.sim_p.relics = []
	B.manual = true
	seed(7)
	B.start(0)
	C.castle_stage(30, {"cannon": 4, "walls": 9, "stakes": 5, "shrine": 2, "gate": 2, "forge": 1, "archers": 2}, "gun")
	for k in ["gun", "turret", "fire", "ward", "rod"]: C.P.asc[k] = 3
	C.P.keep.picks = {"2": "a", "3": "a", "4": "a", "5": "a"}
	C.recalc(); C.rebuild(true); C.reset_perim(); Wl.reset()
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 50; cam.far = 2000; cam.current = true
	root.size = Vector2i(1280, 800)
	var r: float = C.outer_r()
	var yc: float = C.y
	var h: float = C.top
	var dt := 1.0 / 30.0
	var step := func(n: int) -> void:
		for q in n:
			if G: G.step_sim(dt)
			else: B.step(dt); C.update(dt)
			C._later_tick(0.0)
			await tick.call()
	var shot := func(nm: String) -> void:
		await process_frame; await process_frame
		root.get_texture().get_image().save_png(out.path_join(nm + ".png")); print("SHOT ", nm)
	# 1. the breach: two sectors burst open, chunks fly
	B.call_wave()
	for q in 240: await step.call(1)   # let the first wave walk in
	var a0: float = Wl.segs[0].a
	cam.look_at_from_position(Vector3(cos(a0 + 0.12) * (r + 16), yc + 7, sin(a0 + 0.12) * (r + 16)), Vector3(cos(a0) * C.wall_r(), yc + 2, sin(a0) * C.wall_r()))
	Wl.open(Wl.segs[0])
	for q in 8: await tick.call()
	await shot.call("breach")
	# 2. the keep's rocket battery
	K.yaw = 0.8
	cam.look_at_from_position(Vector3(sin(K.yaw + 1.9) * 14, yc + h + 7, cos(K.yaw + 1.9) * 14), Vector3(sin(K.yaw) * 4, yc + h + 1, cos(K.yaw) * 4))
	var w: Dictionary = K.weapon_world()
	var pt := Vector3(w.x + sin(K.yaw) * 40.0, 0.0, w.z + cos(K.yaw) * 40.0)
	pt.y = C.ground_y(pt.x, pt.z)
	K.fire(1.0, pt)
	for q in 5: await tick.call()
	await shot.call("keep_fire")
	# 3. a card's show + statShow (rarity legendary), then Boiling Oil and the phoenix
	cam.look_at_from_position(Vector3(r * 1.1 + 8, yc + h + 6, r * 1.2 + 10), Vector3(0, yc + h * 0.7, 0))
	var s0: Dictionary = C.stat_snap()
	C._rar = "legendary"; C.asc_raise({"gun": 1}, false); C._rar = null
	C.stat_show(s0, {"name": "Wall Cannons", "rar": "legendary", "tag": "More guns"})
	for q in 27:
		C._later_tick(dt); await tick.call()
	await shot.call("asc_show")
	cam.look_at_from_position(Vector3(r * 1.6 + 16, yc + h + 14, r * 1.8 + 18), Vector3(0, yc + h * 0.6, 0))
	C.take_boon("oil", false); C.take_boon("bell", false); C.take_boon("phoenix", false)
	for k in ["oil", "bell", "storm", "kami", "dragon", "comet", "volley"]: C.P.boon[k] = 3
	for k in ["oil", "bell", "storm", "kami", "comet"]: bn.call(bn.BOON_ACT[k], 3)
	bn.dragon(3)
	for q in 18:
		bn.update(dt); await tick.call()
	await shot.call("boons")
	bn.rise()
	for q in 20:
		bn.update(dt); await tick.call()
	await shot.call("phoenix")
	Wl.close(Wl.segs[0], true)
	for q in 60: await step.call(1)
	print("CASTLE FX DONE")
	quit()
