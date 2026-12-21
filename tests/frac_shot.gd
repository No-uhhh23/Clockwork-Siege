extends SceneTree
## Frac screenshots: a row of foes of different kinds breaking apart on map 0 (bursts, one cut, one giant fall), three moments.
## Run: xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/frac_shot.gd [-- --out=shots/fx]

func _init() -> void:
	var out := "shots/fx"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	await process_frame
	var W = root.get_node("World"); var FX = root.get_node("FX"); var KD = root.get_node("KsData"); var FR = root.get_node("Frac")
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	root.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder)
	W.build(0, 0, holder)
	FX.manual = true
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 50; cam.current = true
	var cz := -40.0
	cam.look_at_from_position(Vector3(0, W.height(0, cz - 16) + 7, cz - 16), Vector3(0, W.height(0, cz) + 1.5, cz))
	root.size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(out)
	var defs: Array = KD.table("enemy_defs")
	var pick := []; var giant = null
	for d in defs:
		if d.get("boss", false): continue
		var sz := str(d.get("size", "M"))
		if (sz == "XL" or sz == "L") and giant == null: giant = d
		elif pick.size() < 5 and not pick.any(func(p): return p.get("size") == sz and pick.size() > 2): pick.append(d)
	if giant: pick.append(giant)
	var t0 := Time.get_ticks_msec()
	for d in pick: FR.ready_now(str(d.id), "hi")
	print("cut ", pick.size(), " kinds in ", Time.get_ticks_msec() - t0, " ms: ", pick.map(func(d): return str(d.id) + "/" + str(d.get("size", "M"))))
	for i in 30: FX.update(1.0 / 60.0)
	var foes := []
	for i in pick.size():
		var e := Foe.new(); e.def = pick[i]; e.id = str(e.def.id); e.scale = float(e.def.get("scale", 1.0)); e.max_hp = 100
		e.x = -12 + i * 5; e.z = cz; e.y = W.height(e.x, e.z); e.yaw = PI + 0.4 * i
		foes.append(e)
	for i in foes.size():
		var e: Foe = foes[i]
		var o := {"dx": 0.0, "dz": 1.0, "pw": 1.0}
		if i == 1: o["cut"] = {"x": 1.0, "y": 0.2, "z": 0.0}
		var fv = FR.fall(e)
		var ok: bool = FR.add(e, o) if fv == null else false
		if fv != null: FX.ram_death(e, null, {})
		print(e.id, " fall ", fv, " add ", ok)
	var dt := 1.0 / 60.0
	var shots := [[6, "frac_a.png"], [24, "frac_b.png"], [90, "frac_c.png"]]
	var f := 0
	for s in shots:
		while f < s[0]:
			FX.update(dt); await process_frame; f += 1
		root.get_texture().get_image().save_png(out.path_join(s[1]))
	print("FRAC SHOT saved ", out, " live ", FR.live, " kinds ", FR.K.keys())
	quit()
