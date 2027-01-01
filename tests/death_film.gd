extends SceneTree
## How foes and bosses go down: a row per kind, a column per moment of its death (Frac's fall, then the break).
## Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/death_film.gd -- --ids=ne,inu,golem,nio [--at=0.1,0.25,0.4,0.6,0.8,1.1]
##   [--spot=steep|bridge|water: the steepest ground, a bridge, a river of the realm] [--map=0] [--x=0 --z=-40 (where)] [--way=0|1|2 (forward, back, side)] [--size=260x200] [--yaw=40] [--frac=1: moments are shares of the time to its break] [--out=/tmp/film.png]

func _init() -> void:
	var o := {"ids": "ne,inu,golem", "at": "0.15,0.35,0.6,0.8,0.98,1.3", "map": "0", "x": "0", "z": "-40", "way": "-1", "size": "260x200", "yaw": "40", "out": "/tmp/film.png", "frac": "1", "pitch": "0.3", "spot": "", "blank": "1"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var W := root.get_node("World"); var FX := root.get_node("FX"); var FR := root.get_node("Frac"); var E := root.get_node("Enemies"); var B := root.get_node("Battle"); var Bo := root.get_node("Bosses")
	B.manual = true; Bo.manual = true; FX.manual = true
	B.start(int(o.map))
	for n in ["Enemies", "Captain", "Possess", "Castle"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1]))
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 30; cam.current = true; cam.far = 900
	var ids: PackedStringArray = o.ids.split(","); var at: PackedFloat64Array = o.at.split_floats(",")
	if o.spot != "":
		var best := -1.0
		for i in 9000:
			var x := randf_range(-95, 95); var z := randf_range(-95, 95); var g: float = W.height(x, z); var v := 0.0
			if Vector2(x, z).length() < 45.0: continue
			if o.spot == "steep": v = Vector2(W.height(x + 2, z) - g, W.height(x, z + 2) - g).length() if W.ground_y(x, z) < g + 0.01 else 0.0
			elif o.spot == "bridge": v = 1.0 if W.bridge_at(x, z, -1.0) else 0.0
			else: v = W.ground_y(x, z) - g if not W.bridge_at(x, z, 1.0) else 0.0
			if v > best: best = v; o.x = str(x); o.z = str(z)
		print("spot ", o.spot, " ", o.x, " ", o.z, " ", best)
	var sheet := Image.create(root.size.x * at.size(), root.size.y * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var id := ids[r]; var x := float(o.x); var z := float(o.z); var e: Foe
		FR.clear()
		var boss: bool = E.defs[id].get("boss", false)
		if boss:
			e = E.spawn(id, B.path_for(0), 30.0, 0.0, {"scale": 0.8}); x = e.x; z = e.z; e.boss_state.atk_cd = 99.0
		else:
			FR.ready_now(id, "hi"); e = Foe.new(); e.def = E.defs[id]; e.id = id; e.scale = float(e.def.get("scale", 1.0)); e.max_hp = 100.0
			e.x = x; e.z = z; e.y = W.ground_y(x, z) + (4.0 if e.def.get("kite", false) else 0.0); e.yaw = 0.5; e.uid = 7000 + r
		e.dist = 2.0
		if boss:
			for k in 3: Bo.render(); FX.update(1.0 / 60); await process_frame
		if int(o.way) >= 0 and FR.FALL.get(id, {}).has("ways"):
			var w := [0, 0, 0]; w[int(o.way)] = 1; FR.FALL[id].ways = w; FR.last_way.clear()
		var p: Dictionary = FR.plan(e)
		var Hh: float = (p.k.h if p.has("k") else 2.0) * e.scale; var R := maxf(Hh, 1.6 * maxf(p.k.zf + p.k.zb, p.k.w * 2.0) * e.scale) * 0.75
		var a := e.yaw + deg_to_rad(float(o.yaw)); var ph := float(o.pitch); var c := Vector3(e.x, e.y + Hh * 0.35, e.z) ; var d := R / sin(deg_to_rad(15.0))
		var cp := c + Vector3(sin(a) * cos(ph), sin(ph), cos(a) * cos(ph)) * d
		cp.y = maxf(cp.y, W.ground_y(cp.x, cp.z) + 0.6)
		cam.look_at_from_position(cp, c)
		if boss:
			e.alive = false; Bo.render()
			for k in 200:
				if FR._merges.is_empty(): break
				OS.delay_msec(10); FR._merge_step()
			await process_frame
		else: FR.add(e, {"dx": 0.3, "dz": 1.0, "pw": 1.0})
		var t := 0.0
		for i in at.size():
			var to: float = at[i] * (p.tb if int(o.frac) else 1.0)
			FR.update(to - t); t = to
			await process_frame; await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, root.size), Vector2i(i * root.size.x, r * root.size.y))
		print("%s how %d tf %.2f tl %.2f tb %.2f ang %.0f legs %d" % [id, p.how, p.tf, p.tl, p.tb, rad_to_deg(p.ang), p.legs])
		E.list.erase(e)
	sheet.save_png(o.out); print("DEATH FILM saved ", o.out); quit()
