extends SceneTree
## Arrows, bolts and spears that missed: they stand in the field, no more than Ground.STUCK of a kind, and sink away; a storm of hits can't fill the mark ring.
##   godot --headless --path . --script tests/shafts_test.gd     (SHAFTS PASS / FAIL, 10 s)
## Picture: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/shafts_test.gd -- --shots=/tmp/shots   (field.jpg: one of each, and each kind's mark; spills.jpg: blood and frost side by side)
class Fake extends RefCounted:
	var kind := ""; var vx := 0.0; var vy := 0.0; var vz := 0.0; var scl := 1.0; var src = null; var manual := true; var radius := 0.2

func _init() -> void:
	var shots := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--shots="): shots = a.substr(8)
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var Gr := root.get_node("Ground"); var W := root.get_node("World"); var F := root.get_node("FX"); var G := root.get_node("Game"); var Sv: Node = root.get_node("Save")
	for i in 10: await process_frame
	Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}; Sv.settings().hints = false; Sv.settings().tips = false
	Sv.settings().quality = "high" if shots == "" else "low"; root.get_node("Perf").apply_settings()
	G.dev_enter(0)
	for i in 10: await process_frame
	if G.story.on: G.story.finish()
	if shots != "": F.k = 1.0; RenderingServer.render_loop_enabled = false
	F.manual = true; G.set_physics_process(false); G.set_process(false); Gr.clear()
	var c: Vector3 = Vector3(W.plots[0].x + 9.0, 0, W.plots[0].z); c.y = W.ground_y(c.x, c.z); var bad: Array = []
	var land := func(k: String, x: float, z: float) -> void:
		var p := Fake.new(); p.kind = k; p.vx = 30.0; p.vy = -14.0 - randf() * 12.0; p.vz = (randf() - 0.5) * 8.0; Gr.shot(p, x, z)
	if shots != "":
		root.size = Vector2i(1280, 720); DirAccess.make_dir_recursive_absolute(shots)
		for l in root.find_children("*", "CanvasLayer", true, false): if l.layer >= 0 and not l.is_ancestor_of(F) and str(l.get_path()).find("FX") < 0: l.visible = false
		for nm in ["Captain", "Cam", "Castle"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED
		var i := 0
		for k in ["arrow", "arrow", "arrow", "bolt", "bolt", "spear", "yari", "orb", "void", "blood", "shard", "shardObs", "bullet", "talisman"]:
			land.call(k, c.x - 4.0 + (i % 7) * 1.35, c.z - 0.9 + (i / 7) * 2.0); i += 1
		var cam := Camera3D.new(); root.add_child(cam); cam.fov = 50; cam.look_at_from_position(c + Vector3(0, 3.4, 6.4), c + Vector3(0, 0.2, 0)); cam.current = true
		for j in 36: F.update(0.0166)
		RenderingServer.render_loop_enabled = true
		await process_frame; await process_frame; await process_frame
		root.get_texture().get_image().save_jpg(shots.path_join("field.jpg"), 0.92)
		RenderingServer.render_loop_enabled = false; Gr.clear(); F.clear()
		for j in 12: Gr.leave("blood" if j < 6 else "shard", c.x - 3.6 + (j % 6) * 1.45, c.z - 0.9 + (j / 6) * 1.9, 1.5)
		for j in 90: F.update(0.0166)
		RenderingServer.render_loop_enabled = true
		await process_frame; await process_frame; await process_frame
		root.get_texture().get_image().save_jpg(shots.path_join("spills.jpg"), 0.92); quit(); return
	for j in 300: land.call(["arrow", "bolt", "spear"][j % 3], c.x + randf() * 8, c.z + randf() * 8)
	for k in ["arrow", "bolt", "spear"]:
		if Gr._shafts.get(k, {}).get("at", []).size() != Gr.STUCK: bad.append("%s: %d stand, not %d" % [k, Gr._shafts.get(k, {}).get("at", []).size(), Gr.STUCK])
	for j in 660: F.update(0.0166)
	for k in Gr._shafts: if Gr._shafts[k].up or Gr._shafts[k].mmi.visible: bad.append(k + " never went")
	# foes struck by other towers: at most STRUCK marks a second
	Gr.clear(); var t0: int = Gr.qi
	for j in 120:
		for q in 20: KsHitFx.foe("bullet", c.x + randf() * 8, c.y + 1.0, c.z + randf() * 8, 1, 0)
		F.update(0.0166)
	var laid: int = (Gr.qi - t0 + Gr.cap) % Gr.cap
	if laid > 2.0 * Gr.STRUCK + 4 or laid < 8: bad.append("2400 hits in 2 s laid %d marks" % laid)
	print("SHAFTS %s: %d marks from 2400 hits in 2 s; %s" % ["PASS" if bad.is_empty() else "FAIL", laid, bad]); quit(1 if bad.size() else 0)
