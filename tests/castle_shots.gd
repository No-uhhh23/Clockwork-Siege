extends SceneTree
## The castle's stage gallery: map 0's world with the castle at stages 1, 10, 25 and 50 (works, outer wall, spike ring, keep
## tree), one shot each and a 2x2 sheet. Run (cloud):
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/castle_shots.gd -- [--out=shots/castle] [--stages=1,10,25,50]
## [--tier=high] [--views=far,gate,roof,crown,foot,low]: closer pictures too, stage_<s>_<view>.png (shot at that graphics tier: on
## Auto the cloud's software renderer drops to Low, which hides the stones, tiles and other fine relief)

func _init() -> void:
	await process_frame
	var out := "shots/castle"
	var stages := [1, 10, 25, 50]
	var breach := false  # --breach: two wall sectors broken open (the cut-away gap + rubble), banners from 200 upgrade points
	var map := 0         # --map=N: the world to stand it in (10 = an ash map: the castle's dark ash colours)
	var tier := "high"
	var views := ["far"]
	var size := Vector2i(1280, 800)
	var ascf := 0.0      # --asc=0..1: every ascension grown to that share of its max (the ascension parts' models)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and kv[0] == "out": out = kv[1]
		if kv.size() == 2 and kv[0] == "asc": ascf = float(kv[1])
		if kv.size() == 2 and kv[0] == "tier": tier = kv[1]
		if kv.size() == 2 and kv[0] == "views": views = Array(kv[1].split(","))
		if kv.size() == 2 and kv[0] == "size": size = Vector2i(int(kv[1].split("x")[0]), int(kv[1].split("x")[1]))
		if a == "--breach": breach = true
		if kv.size() == 2 and kv[0] == "map": map = int(kv[1])
		if kv.size() == 2 and kv[0] == "stages": stages = Array(kv[1].split(",")).map(func(s): return int(s))
	DirAccess.make_dir_recursive_absolute(out)
	var P: Node = root.get_node("Perf")
	root.get_node("Save").settings().quality = tier
	P.apply_settings()
	root.get_node("FX").manual = true
	var Wd: Node = root.get_node("World")
	Wd.build(map)
	var C: Node = root.get_node("Castle")
	var cam := Camera3D.new(); root.add_child(cam); cam.fov = 45; cam.far = 2000
	cam.current = true
	root.size = size
	var imgs: Array = []
	for s in stages:
		var wk := {"cannon": clampi(s / 6, 1, 6), "walls": clampi(s / 3, 2, 12), "stakes": clampi(s / 5, 1, 12), "shrine": clampi(s / 12, 0, 4), "gate": clampi(s / 10, 0, 5), "treasury": clampi(s / 15, 0, 4), "hall": clampi(s / 15, 0, 4), "bell": 1 if s > 20 else 0, "forge": 1 if s > 8 else 0}
		C.castle_stage(s, wk, "gun")
		if ascf > 0:
			for k in C.ASC: C.P.asc[k] = int(ceil(float(C.ASC[k].max) * ascf * s / 50.0))
			C.recalc(); C.rebuild(true); C.reset_perim()
		if breach:
			C.P.rlv = 200; C.rebuild(true)
			var Wl: Node = root.get_node("Walls")
			Wl.reset()
			for j in [0, 1]: Wl.open(Wl.segs[j])
			for q in 30: Wl.update(1.0 / 30.0)
		var r: float = C.outer_r()
		var h: float = C.top
		var yc: float = C.y
		for v: String in views:
			match v:
				"far": cam.look_at_from_position(Vector3(r * 1.55 + 10, yc + h * 0.9 + 9, r * 1.9 + 14), Vector3(0, yc + h * 0.35, 0))
				"gate": cam.look_at_from_position(Vector3(r * 0.35, yc + C.wall_h + 3.0, r + 7.0), Vector3(0, yc + C.wall_h * 0.6, r * 0.6))
				"roof": cam.look_at_from_position(Vector3(r * 0.55, yc + h * 0.75, r * 0.85), Vector3(0, yc + h * 0.55, 0))
				"crown": cam.look_at_from_position(Vector3(6.0, yc + h + 5.5, 11.0), Vector3(0, yc + h + 1.0, 0))
				"foot": cam.look_at_from_position(Vector3(-r * 0.7, yc + 1.8, r + 5.0), Vector3(0, yc + h * 0.4, 0))
				"low": cam.look_at_from_position(Vector3(r * 0.5 + 6, yc + 3.0, r * 0.75 + 8), Vector3(0, yc + 2.5, 0))
				"yard": cam.look_at_from_position(Vector3(-r * 0.75, yc + C.wall_h + 4.0, r * 0.6), Vector3(-r * 0.25, yc + 1.5, 0))
			for k in 6: await process_frame
			print("DRAWN stage %d %s: %dk triangles, shadows %dk" % [s, v, root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000, root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
			var img := root.get_texture().get_image()
			img.save_png(out.path_join("stage_%d%s.png" % [s, "" if v == "far" else "_" + v]))
			if v == views[0]: imgs.append(img)
		print("SHOT stage ", s)
	# 2x2 sheet at half size
	var w := 640
	var hh := 400
	var sheet := Image.create(w * 2, hh * 2, false, Image.FORMAT_RGBA8)
	for i in mini(4, imgs.size()):
		var im: Image = imgs[i]
		im.convert(Image.FORMAT_RGBA8)
		im.resize(w, hh, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(0, 0, w, hh), Vector2i((i % 2) * w, int(i / 2) * hh))
	sheet.save_png(out.path_join("castle_stages.png"))
	print("SHOT sheet ", out.path_join("castle_stages.png"))
	quit()
