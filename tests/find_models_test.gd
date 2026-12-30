extends SceneTree
## Every weapon and throwable found on the field rises as itself, never as a stand-in. FIND PASS / FAIL.
## godot --headless --fixed-fps 60 --path . --script tests/find_models_test.gd
## Pictures of each, by the game's own camera on the real field: xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --path . --script tests/find_models_test.gd -- --out=DIR [--only=axe,bow]
var fails := []
func ok(c: bool, what: String) -> void:
	if not c: fails.append(what)

func meshes(n: Node) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false).map(func(m): return m.mesh)

func _initialize() -> void:
	var out := ""; var only: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--only="): only = a.trim_prefix("--only=").split(",")
	await process_frame
	if out != "":
		DirAccess.make_dir_recursive_absolute(out); root.size = Vector2i(1280, 720)
		RenderingServer.render_loop_enabled = false   # needs --fixed-fps; drawn only for the frames before each picture
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var S: Node = root.get_node("Save"); S.dev_on = true
	S.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}; S.settings().hints = false; S.settings().tips = false
	var A: Node = root.get_node("Arms"); var D: Node = root.get_node("KsData"); var B: Node = root.get_node("Battle"); var G: Node = root.get_node("Game")
	for i in 10: await process_frame
	var grown := "--grown" in OS.get_cmdline_user_args()   # a captain whose blade is far along: the tip says what the find has already become
	G.dev_enter(0)
	S.settings().intros = true   # (the sandbox turns them off: a find is then given without rising)
	for i in 240: await process_frame
	G.dev.close()
	if G.story.on: G.story.finish()
	var FI: Node = root.get_node("Hud").intro; var C: Node = root.get_node("Captain")
	var star: Mesh = meshes(D.model("projectiles", "shuriken").instantiate())[0]
	var seen := {}
	for f in A.FIND:
		var id: String = f.id
		if only.size() and not only.has(id): continue
		C.yaw = [0.0, 1.6, 3.1, -1.6][seen.size() % 4]   # whichever way he looks
		A.S().got.erase(id); A.S().own.erase(id)
		if A.PATHS.has(id): A.S().lv[id] = 0
		if grown: A.S().lv.blade = 26
		FI.queue.clear(); FI.gap_t = 0.0; A.due = f; B.state = "between"
		var n := 0
		while FI.find_node == null and n < 120: n += 1; await process_frame   # the game itself starts it
		ok(FI.find_node != null, "%s: rises with a model" % id)
		if FI.find_node == null:
			print("  %s: state %s active %s ui %s" % [id, B.state, B.active, root.get_node("UI").mode]); continue
		var ms := meshes(FI.find_node); var faces := []
		for m: Mesh in ms: faces.append(m.get_faces().size())
		var src: Array = FI.find_src(id)
		ok(ms.size() > 0 and not seen.has(faces), "%s: its own model, not that of %s" % [id, seen.get(faces)])
		seen[faces] = id
		ok(faces[0] != star.get_faces().size(), "%s: not the ninja star" % id)
		if f.main and src[0] == "weapons":   # the very model the captain holds in this line's first form
			var held: String = "%s0" % id if A.melee(id) else "r_%s_0" % id
			ok(src[1] == held, "%s: rises as %s, he holds %s" % [id, src[1], held])
		if f.main: ok(FI.big.get_children().any(func(l): return l is Label and l.text.contains("new weapon line · " + {"spear": "spear", "hammer": "club"}.get(id, id))), "%s: the line below its name is about it" % id)
		var cam: Camera3D = root.get_node("Cam").camera; var near := 9.0
		while FI.cur != null and FI.cur.t < 2.1:
			await process_frame
			if FI.cur != null and FI.cur.t > 0.8:   # the camera is there: how far he stands from the line between it and the find
				var e := Vector2(cam.global_position.x, cam.global_position.z); var w := Vector2(FI.cur.x, FI.cur.z)
				var q := Vector2(C.x, C.z); near = minf(near, q.distance_to(Geometry2D.get_closest_point_to_segment(q, e, w)))
		ok(near > 1.0, "%s: he stands clear of the view (%.2f m)" % [id, near])
		var box := AABB(); var first := true
		for mi: MeshInstance3D in FI.find_node.find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb(); box = b if first else box.merge(b); first = false
		var up: float = box.position.y - FI.cur.y
		ok(box.size.length() > 0.9 and box.size.length() < 3.6, "%s: big enough to see (%.2f m)" % [id, box.size.length()])
		ok(up > 0.0, "%s: clear of the ground as it hangs (%.2f m)" % [id, up])
		print("  %s <- %s/%s, %.2f m across, %.2f m above the ground" % [id, src[0], src[1], box.size.length(), up])
		if out != "":
			RenderingServer.render_loop_enabled = true
			for i in 4: await process_frame
			root.get_texture().get_image().save_jpg(out.path_join(id + ".jpg"), 0.92)
			RenderingServer.render_loop_enabled = false
		n = 0
		while FI.cur != null and n < 300: n += 1; await process_frame
		ok(A.has(id), "%s: his" % id)
		if f.main: ok(A.main() == id and C.arms.main == id, "%s: in hand" % id)
		for i in 10: await process_frame
		if f.main and grown: ok(A.top_idx(id) > 0, "%s: already grown" % id)
		if out != "":
			RenderingServer.render_loop_enabled = true
			for i in 4: await process_frame
			root.get_texture().get_image().save_jpg(out.path_join(id + "_tip.jpg"), 0.92)
			RenderingServer.render_loop_enabled = false
	print("FIND PASS" if fails.is_empty() else "FIND FAIL\n  " + "\n  ".join(fails))
	quit(0 if fails.is_empty() else 1)
