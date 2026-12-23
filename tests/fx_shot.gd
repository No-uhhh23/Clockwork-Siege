extends SceneTree
## FX screenshots on map 0: a row of V6.2's effects (explosions of every kind, a bolt, a fading beam with ring train, muzzle flash,
## fire, smoke, sparks, ink, debris + wind-up keys from foes dying, float text), caught at two moments.
## Run: xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/fx_shot.gd [-- --out=shots/fx]

func _init() -> void:
	var out := "shots/fx"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	await process_frame
	var W = root.get_node("World"); var FX = root.get_node("FX"); var KD = root.get_node("KsData")
	for n in ["Enemies", "Battle", "Waves", "Captain", "Towers", "Combat", "Possess"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder)
	W.build(0, 0, holder)
	FX.manual = true
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 50; cam.current = true
	var cz := -40.0
	cam.look_at_from_position(Vector3(0, W.height(0, cz - 24) + 10, cz - 24), Vector3(0, W.height(0, cz) + 1.5, cz))
	root.size = Vector2i(1600, 900)
	for i in 3: await process_frame
	DirAccess.make_dir_recursive_absolute(out)
	var defs: Array = KD.table("enemy_defs")
	var fire := func() -> void:
		var xs := [-18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0]
		var gy := func(x: float, z: float) -> float: return W.height(x, z)
		FX.explosion(xs[0], gy.call(xs[0], cz) + 0.3, cz, 2.2, "fire")
		FX.explosion(xs[1], gy.call(xs[1], cz) + 0.3, cz, 3.4, "blast")
		FX.explosion(xs[2], gy.call(xs[2], cz) + 0.3, cz, 2.0, "magic")
		FX.explosion(xs[3], gy.call(xs[3], cz) + 0.3, cz, 2.0, "void")
		FX.explosion(xs[4], gy.call(xs[4], cz) + 0.3, cz, 2.0, "frost")
		FX.bolt(xs[5] + 2, gy.call(xs[5], cz) + 30, cz, xs[5], gy.call(xs[5], cz) + 0.5, cz, [2.4, 3.2, 5.5], 0.45, 0.6, 4)
		var GR = root.get_node("Ground")
		for i in 5: GR.blast(xs[i], gy.call(xs[i], cz) + 0.3, cz, [2.2, 3.4, 2.0, 2.0, 2.0][i], ["fire", "blast", "magic", "void", "frost"][i], null)
		GR.zap(xs[5], cz, 1.2, 2.0)
		GR.miss(-6, cz - 10, 2.0, null); GR.ray(null, 6, cz - 10, 1, 0, [4, 1.8, 0.4], 2.0)
		GR.burn(16, cz - 10, 3.0, 0.9, 0.9)
		FX.fire(xs[6], gy.call(xs[6], cz), cz, 12, 1.4, 1.2)
		var by: float = gy.call(-20, cz - 8) + 6
		FX.beam(-20, by, cz - 8, 20, gy.call(20, cz - 8) + 1, cz - 8, 0.35, [4, 1.8, 0.4], 0.8, 0.3, 0.1)
		FX.ring_train(-20, by, cz - 8, 20, gy.call(20, cz - 8) + 1, cz - 8, 1.2, [4, 1.8, 0.4], 0.8)
		FX.muzzle(-10, gy.call(-10, cz - 4) + 1.5, cz - 4, 1, 0.1, 0, 1.4)
		FX.smoke(10, gy.call(10, cz - 4) + 0.5, cz - 4, 8, 2.0)
		FX.sparks(4, gy.call(4, cz - 4) + 1, cz - 4, 30, 7, [4, 2.2, 0.8], 0.8, 0.1)
		FX.text(0, gy.call(0, cz - 4) + 4, cz - 4, "EXECUTE", "crit", 2.0)
		for i in 6:   # foes dying: debris, keys, oil, ink
			var e := Foe.new(); e.def = defs[(i * 7) % defs.size()]; e.id = str(e.def.id); e.scale = 1.4; e.max_hp = 100
			e.x = -15 + i * 6; e.z = cz - 6; e.y = W.height(e.x, e.z); e.yaw = 0.3 * i
			FX.impact(e, "melee", 90, null, null, {"crit": true})
			FX.ram_death(e, null, {})
	for i in 30: FX.update(1.0 / 60.0)
	fire.call()
	var dt := 1.0 / 60.0
	var GRn = root.get_node("Ground")
	for i in 8:
		GRn.beam(null, -14 + i * 0.4, cz - 14, dt * 4, [4, 1.8, 0.4], 2.0)
		FX.update(dt); await process_frame
	root.get_texture().get_image().save_png(out.path_join("fx_a.png"))
	for i in 24:
		FX.update(dt); await process_frame
	root.get_texture().get_image().save_png(out.path_join("fx_b.png"))
	# a closer look at five moments of one of each: --close
	if "--close" in OS.get_cmdline_user_args():
		FX.clear()
		for q in 5:
			var zc := -52.0
			FX.clear(); for i in 3: FX.update(dt)
			for p in [[-9.0, 2.2, "fire"], [-3.5, 3.4, "blast"], [2.5, 2.0, "magic"], [6.5, 2.0, "void"], [10.5, 2.0, "frost"]]:
				FX.explosion(p[0], W.height(p[0], zc) + 0.3, zc, p[1], p[2]); GRn.blast(p[0], W.height(p[0], zc) + 0.3, zc, p[1], p[2], null)
			FX.fire(-13.5, W.height(-13.5, zc), zc, 10, 1.3, 1.1); FX.smoke(14.5, W.height(14.5, zc) + 0.4, zc, 7, 1.6)
			for i in [3, 9, 18, 32, 52][q]: FX.update(dt)
			FX.bolt(-6.2, W.height(-6.2, zc) + 12, zc, -6.2, W.height(-6.2, zc) + 0.3, zc, [1.6, 2.4, 4.0], 0.13, 0.3, 3)
			FX.beam(-14, 5.2 + W.height(0, zc), zc + 3, 14, 5.6 + W.height(0, zc), zc + 3, 0.16, [4, 1.8, 0.4], 0.5); FX.ring_train(-14, 5.2 + W.height(0, zc), zc + 3, 14, 5.6 + W.height(0, zc), zc + 3, 1.0, [4, 1.8, 0.4], 0.4)
			for i in 6: FX.update(dt); await process_frame
			root.get_texture().get_image().save_png(out.path_join("fx_c%d.png" % q))
	print("ground marks ", root.get_node("Ground").n, " has_h ", root.get_node("Ground")._has_h, " vis ", root.get_node("Ground").mm.visible_instance_count if root.get_node("Ground").mm else -1)
	print("FX SHOT saved ", out, " live: add ", FX.add.live(), " spk ", FX.spk.live(), " alpha ", FX.alpha.live(), " flame ", FX.flame.live(), " rib ", FX.rib.n, " keys ", FX.keys.n)
	quit()
