extends SceneTree
## Close pictures of tower models in a realm's real light, with the towers' own material: for modelling and before / after sheets.
## Run: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/tower_shot.gd -- --ids=yagura,tane,gouka [--from=/dir/of/glb] [--out=shots/towers]
##   [--map=0] [--yaw=35] [--views=2] [--el=18 (camera height, degrees)] [--part=all|head|base] [--zoom=1] [--cols=1 (models a row)] [--size=700x700] [--name=x]
##   [--dress=0..24: with that many reinforcements worn] [--god: the TITAN halo] [--cost: triangles and draws from there] [--dist=0: metres away as in play, instead of fitted to the cell]
## Towers and vows alike; --from: GLB files not imported yet (tools/models/towers.js output), else the game's own models. One cell per id and view.

func _init() -> void:
	var o := {"ids": "heisha,onmyo,yagura", "from": "", "out": "shots/towers", "map": "0", "yaw": "35", "views": "2", "el": "18", "part": "all", "zoom": "1", "cols": "1", "size": "700x700", "name": "towers", "dress": "0", "dist": "0", "god": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		o[kv[0]] = kv[1] if kv.size() == 2 else "1"
	await process_frame
	var W = root.get_node("World")
	for n in ["Battle", "Waves", "Captain", "Towers", "Combat", "Possess", "Enemies"]: if root.has_node(n): root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
	var holder := Node3D.new(); root.add_child(holder)
	W.build(int(o.map), 0, holder)
	root.get_node("FX").manual = true
	var ids: PackedStringArray = o.ids.split(","); var views := int(o.views); var cols := int(o.cols)
	var sz: PackedStringArray = o.size.split("x"); var W0 := int(sz[0]); var H0 := int(sz[1])
	root.size = Vector2i(W0, H0)
	var sheet := Image.create(W0 * views * cols, H0 * ceili(ids.size() / float(cols)), false, Image.FORMAT_RGB8)
	var cam := Camera3D.new(); holder.add_child(cam); cam.fov = 26; cam.current = true
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.36, 0.42, 0.26); gm.roughness = 1.0
	var pm := PlaneMesh.new(); pm.size = Vector2(90, 90); var fl := MeshInstance3D.new(); fl.mesh = pm; fl.material_override = gm; fl.position = Vector3(0, 60, 0); holder.add_child(fl)
	var TW: GDScript = load("res://scripts/towers/tower.gd")
	KsDress.from = o.from
	for r in ids.size():
		var id := ids[r]; var vow: bool = FileAccess.file_exists("res://assets/models/vows/%s.json" % id)
		var form: String = root.get_node("KsData").table("vows")[id].form if vow else id
		var md: Dictionary = TW.load_model(form, id if vow else null, o.from)
		if md.is_empty(): print("no model ", id); continue
		holder.add_child(md.root); (md.group as Node3D).position = Vector3(0, 60, 0)
		if int(o.dress) > 0 or o.god != "":
			var ent: Dictionary = root.get_node("KsData").table("towers")[form]; var tw_t = TW.new({"x": 0.0, "y": 0.0, "z": 0.0})
			tw_t.model = md; tw_t.form = form; tw_t.vow = id if vow else null; tw_t.level = 4 if vow else int(ent.get("tier", 1)); tw_t.st = ent.get("st", {}); KsDress.build(tw_t, int(o.dress))
			if o.god != "": tw_t.god_on = true; tw_t.build_god()
		var tris := 0; var bb := AABB(); var any := false
		for mi: MeshInstance3D in md.root.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or mi.name == "shadow": continue
			for s in mi.mesh.get_surface_count(): var n: int = mi.mesh.surface_get_array_index_len(s); tris += (n if n > 0 else mi.mesh.surface_get_array_len(s)) / 3
			var on_head: bool = md.headG.is_ancestor_of(mi)
			if o.part == "head" and not on_head or o.part == "base" and on_head: continue
			var b := mi.global_transform * mi.get_aabb(); bb = b if not any else bb.merge(b); any = true
		var c := bb.get_center(); var R := bb.size.length() * 0.5 / float(o.zoom); var el := deg_to_rad(float(o.el))
		for v in views:
			var a := deg_to_rad(float(o.yaw) + v * 360.0 / views); var d := R / sin(deg_to_rad(13.0)) * 0.86
			if float(o.dist) > 0: d = float(o.dist)
			cam.look_at_from_position(c + Vector3(sin(a) * cos(el), sin(el), cos(a) * cos(el)) * d, c)
			for k in 3: await process_frame
			var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
			if o.has("cost"):   # triangles and draw calls the tower adds to the picture from here, shadows included
				var q := func() -> Array: return [0, 1].map(func(t): return [1, 2].map(func(k): return RenderingServer.viewport_get_render_info(root.get_viewport_rid(), t, k)))
				var a1: Array = q.call(); md.root.visible = false; for k in 3: await process_frame
				var b1: Array = q.call(); print("  drawn: picture %d tris %d calls, shadows %d tris %d calls" % [a1[0][0] - b1[0][0], a1[0][1] - b1[0][1], a1[1][0] - b1[1][0], a1[1][1] - b1[1][1]]); md.root.visible = true
			sheet.blit_rect(im, Rect2i(0, 0, W0, H0), Vector2i((r % cols * views + v) * W0, r / cols * H0))
		print("%s %d tris, %.1f m tall" % [id, tris, bb.end.y - 60.0]); md.root.queue_free()
	DirAccess.make_dir_recursive_absolute(o.out)
	var p: String = o.out + "/" + o.name + ".png"
	sheet.save_png(p); print("TOWER SHOT saved ", p); quit()
