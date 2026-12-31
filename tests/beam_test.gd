extends SceneTree
## Do the rings stay round the beam? Every beam tower fired by hand while he swings round fast, with the battle stepping at 60, 30 and 20 a second under 60 frames:
## each ring's middle must lie on a beam as its gun points in THAT frame, move on toward the foe, and be few and of several sizes. Then a flash (rays), and a clean end.
##   godot --headless --path . --script tests/beam_test.gd          (BEAM PASS / FAIL)
## Pictures: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/beam_test.gd -- --shots=/tmp/shots [--only=hoo] [--size=1280x720]
class After extends Node:
	var f: Callable
	func _process(_dt: float) -> void: f.call()

var bad: Array = []
var shots := ""

func shot(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame; await process_frame
	root.get_texture().get_image().save_jpg(shots.path_join(name), 0.92)
	RenderingServer.render_loop_enabled = false

func off(p: Vector3, a: Vector3, b: Vector3) -> float: return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b))

func _init() -> void:
	var only: Array = ["hoo", "tensei", "amaterasu", "kaijin"]; var size := Vector2i(1280, 720)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.substr(7).get_slice("x", 1)))
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var P := root.get_node("Possess"); var W := root.get_node("World"); var C := root.get_node("Combat"); var TW := root.get_node("Towers"); var E := root.get_node("Enemies"); var F := root.get_node("FX")
	for i in 10: await process_frame
	var Sv: Node = root.get_node("Save"); Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}; Sv.settings().hints = false; Sv.settings().tips = false
	G.dev_enter(0)
	for i in 10: await process_frame
	if G.story.on: G.story.finish()
	F.k = 1.0; F.manual = true; G.set_physics_process(false); G.set_process(false)
	for nm in ["Captain", "Cam", "Castle"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED
	var side := Camera3D.new(); root.add_child(side); side.fov = 50
	if shots != "":
		for l in root.find_children("*", "CanvasLayer", true, false): if l.layer >= 0: l.visible = false
		root.size = size; RenderingServer.render_loop_enabled = false; DirAccess.make_dir_recursive_absolute(shots)
	var V: Dictionary = root.get_node("KsData").table("vows"); var pl = W.plots[0]
	for id in only:
		var form: String = V[id].form if V.has(id) else id
		if pl.tower: P.exit(true); pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true
		var t = G.raise_tower(pl, P.form_path(form)[0], true); t.no_anim = true
		for f in P.form_path(form).slice(1) + ([id] if V.has(id) else []): t.choose(f, false)
		P.enter(t); P.auto_tick = false; P.res = 0.0
		for every in [1, 2, 3]:   # frames to a step
			E.list.clear(); C.clear(); F.clear()
			var worst := 0.0; var most := 0; var sizes := {}; var seen := 0; var back := 0; var was := {}
			for i in 260:
				var turning := i > 120
				P.yaw += (0.07 if turning else 0.0) * (1.0 if i < 200 else -1.0); P.pitch = -0.10
				if not turning: P.yaw = 1.2
				P.fake_input = {"lmb": i > 5 and i < 240, "rmb": false, "dx": 0.0, "dy": 0.0}
				P.update(1.0 / 60, 1.0 / 60)
				if i % every == 0: E.update(every / 60.0); t.update(every / 60.0); C.update(every / 60.0)
				F.update(1.0 / 60)
				var B = F.beams; var lines: Array = []
				for key in B.held:
					var b: Dictionary = B.held[key]; var own: bool = b.gun != null; var L: float = b.a.distance_to(b.b)
					var m := Vector3(t.muzzle_x, t.muzzle_y, t.muzzle_z)
					lines.append([m, t.barrel_pt(L)] if own else [b.a, b.b])
					if b.r.size() > 5: bad.append("%s: %d rings on a beam" % [id, b.r.size()])
					for q in b.r:
						var kk := "%s:%s" % [key, q[2]]; sizes[snappedf(q[1], 0.01)] = 1
						if was.has(kk) and q[0] <= was[kk]: back += 1
						was[kk] = q[0]
				most = maxi(most, B.n)
				for j in B.n:
					var c: Vector3 = B.at[j]; var o := 1e9
					for ln in lines: o = minf(o, off(c, ln[0], ln[1]))
					if i > 6: seen += 1; worst = maxf(worst, o)
				if i > 252 and B.n > 0: bad.append("%s: rings after the beam went out" % id)
				if shots != "" and every == 1 and i in [115, 160]:
					var nm := "%s_%s" % [id, "still" if i == 115 else "swing"]; var pc := root.get_camera_3d()
					await shot(nm + "_in.jpg")
					var m := Vector3(t.muzzle_x, t.muzzle_y, t.muzzle_z); var d: Vector3 = t.aim_dir(); var r := d.cross(Vector3.UP).normalized()
					side.look_at_from_position(m + d * 9.0 + r * 15.0 + Vector3.UP * 3.0, m + d * 9.0); side.current = true
					await shot(nm + "_side.jpg"); pc.current = true
			var ok: bool = seen > 200 and worst < 0.02 and back == 0 and sizes.size() >= 3
			print("  %-10s step every %d: %s  %5d ring frames, farthest from its beam %.4f m, at most %d at once, %d sizes, moved back %d" % [id, every, "ok  " if ok else "FAIL", seen, worst, most, sizes.size(), back])
			if not ok: bad.append("%s/%d" % [id, every])
		# the game running by itself: its own order of things, seen after every node has had its frame
		if shots == "":
			F.clear(); F.manual = false; G.set_physics_process(true); G.set_process(true); P.auto_tick = true
			var w := {"n": 0, "far": 0.0, "last": 0.0, "turn": 0.0}; var eye := After.new(); eye.process_priority = 1 << 20; root.add_child(eye)
			eye.f = func():
				P.fake_input = {"lmb": true, "rmb": false, "dx": 0.0, "dy": 0.0}
				var B = F.beams; var m := Vector3(t.muzzle_x, t.muzzle_y, t.muzzle_z)
				if B.held.has(t._beam_key(0)) and B.held.size() == 1:
					w.turn += absf(angle_difference(w.last, t.yaw))
					for j in B.n: w.n += 1; w.far = maxf(w.far, off(B.at[j], m, t.barrel_pt(80.0)))
				w.last = t.yaw; P.yaw += 0.05
			for i in 240: await process_frame
			eye.free(); F.manual = true; G.set_physics_process(false); G.set_process(false); P.auto_tick = false
			var fine: bool = w.n > 60 and w.far < 0.02 and w.turn > 2.0
			print("  %-10s the game itself: %s  %5d ring frames over %.1f rad of turning, farthest %.4f m" % [id, "ok  " if fine else "FAIL", w.n, w.turn, w.far])
			if not fine: bad.append(id + "/game")
		# the tower torn down while its beam burns
		P.fake_input = {"lmb": true, "rmb": false, "dx": 0.0, "dy": 0.0}
		for i in 5: P.update(1.0 / 60, 1.0 / 60); t.update(1.0 / 60); F.update(1.0 / 60)
		if F.beams.held.is_empty(): bad.append(id + ": no beam before the tower fell")
		P.exit(true); pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		F.update(0.01); await process_frame; F.update(0.01); F.update(0.2)
		if F.beams.held.size(): bad.append(id + ": a beam without its tower")
	P.fake_input = null; P.exit(true)
	F.clear(); F.ring_train(0, 9, 0, 25, 9, 5, 0.8, [2, 1, 3], 0.3); F.update(0.1)
	var on: int = F.beams.n; F.update(0.25)
	if on < 2 or F.beams.n > 0: bad.append("flash %d then %d" % [on, F.beams.n])
	print("BEAM %s: %s" % ["PASS" if bad.is_empty() else "FAIL", bad])
	quit(1 if bad.size() else 0)
