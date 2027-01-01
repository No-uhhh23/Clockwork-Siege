extends SceneTree
## Pictures of the titans' entrances (TitanFilm), played through the real FoeIntro: xvfb-run -a godot --rendering-driver vulkan --audio-driver Dummy --fixed-fps 60 --path .
## --script tests/titan_film_shots.gd -- --list=kagebo:0:0.8,gasha:1:0.6 (id:realm:scale) --at=1.8,3.6,4.6,5.9,7.3,9 --out=DIR --size=960x540
func _init():
	var o := {"list": "kagebo:0:0.8", "at": "1.8,3.6,4.6,5.9,7.4,9.0", "out": "user://titans", "size": "960x540", "gate": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1); if kv.size() > 1: o[kv[0]] = kv[1]
	await process_frame
	RenderingServer.render_loop_enabled = false   # (drawn only for the pictures; needs --fixed-fps)
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var H := root.get_node("Hud"); var G := root.get_node("Game")
	DirAccess.make_dir_recursive_absolute(o.out)
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1]))
	for i in 10: await process_frame
	var was := -1
	for it in str(o.list).split(","):
		var q := it.split(":"); var mi := int(q[1])
		if mi != was:
			G.dev_enter(mi); was = mi
			for i in 60: await process_frame
			G.dev.close()
			for i in 20: await process_frame
			if root.get_node("Possess").active: root.get_node("Possess").exit("foot")
		E.clear(); root.get_node("Bosses").clear()
		var gates: Array = []
		for p in B.paths: if not p.gi in gates: gates.append(p.gi)
		var path: Object = B.path_for(int(o.gate) if o.gate != "" else gates[hash(q[0]) % gates.size()])
		var e = E.spawn(q[0], path, maxf(0.0, path.ext_s - 70.0), 0.0, {"scale": float(q[2])})
		var I: Object = H.intro; I.queue.clear(); if I.cur != null: I.finish()
		var nf := 0
		while not I.film.scouted(e) and nf < 400: I.queue.clear(); await process_frame; nf += 1
		I.start(e)
		for ky in ["side", "low", "near"]: if o.has(ky): I.film.d = I.film.d.duplicate(); I.film.d[ky] = float(o[ky])   # (try another close-up)
		print("%s ridge found after %d frames %s" % [q[0], nf, I.film.spot])
		H.set_process(false)
		for ch in H.root.get_children(): if ch != I and ch is CanvasItem: ch.visible = false
		for b in I.bars:
			if b.anchor_top == 0.0: b.offset_bottom = sz[1].to_float() * 0.09
			else: b.offset_top = -sz[1].to_float() * 0.09
		var n := 0
		for at in str(o.at).split(","):
			while I.cur != null and I.film.t < float(at):
				I.cur.t += 1 / 60.0; I.film.step(1 / 60.0)
				if Engine.get_process_frames() % 2 == 0: await process_frame
			if I.film.t > I.film.HILL + I.film.CLIMB + 1.2 and I.big: I.big.modulate.a = 1.0
			RenderingServer.render_loop_enabled = true
			for i in 3: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_jpg("%s/%s_%d.jpg" % [o.out, q[0], n], 0.9); n += 1
			RenderingServer.render_loop_enabled = false
		I.finish(); H.set_process(true)
		for i in 3: await process_frame
	if o.has("ls"):
		for c in root.find_children("*", "CanvasItem", true, false): if c.is_visible_in_tree() and not (c is Control and c.size == Vector2.ZERO): print("CI ", c.get_path(), " ", c.get_class(), " ", c.get("size"), " ", c.get("position"))
	print("FILM SHOTS DONE"); quit()
