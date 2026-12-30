extends SceneTree
## A new foe's and a found weapon's close-up beside the castle, a tower, a hill or a house: nothing may stand between the eye and what is shown, all
## the way round its circle, and the way there never leads through the castle.
##   godot --headless --fixed-fps 60 --path . --script tests/closeup_view_test.gd   (CLOSEUP PASS / FAIL)
var fails := 0
func ok(c: bool, what: String) -> void: print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4: await process_frame
	var S := root.get_node("Save"); var G := root.get_node("Game"); var K := root.get_node("Cam"); var W := root.get_node("World"); var Cs := root.get_node("Castle"); var T := root.get_node("Towers"); var C := root.get_node("Captain")
	S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}; S.data.unlocked = 12
	for mi in [0, 5, 7, 11]:
		S.data.castle = Cs.expected_castle(mi, false); G.start_battle(mi); await process_frame; await process_frame
		if G.story.on: G.story.finish()
		G.set_physics_process(false); G.set_process(false)
		for pl in W.plots.slice(0, 6): pl.open = true; G.raise_tower(pl, "yagura", true)
		var R := RandomNumberGenerator.new(); R.seed = 5 + mi; var hid := 0; var castle := 0; var steps := 0; var glide := 0; var among := 0; Cs.P.asc["gun"] = 24
		for n in 60:
			var ang := R.randf() * TAU; var r: float = Cs.wall_r() + (R.randf_range(0.8, 3.0) if n % 3 == 0 else R.randf_range(3.5, 8.0) if n % 3 == 1 else R.randf_range(8.0, 60.0))
			var x := cos(ang) * r; var z := sin(ang) * r; var y: float = W.height(x, z); var find: bool = n % 2 == 0
			if T.list.any(func(t): return Vector2(t.x - x, t.z - z).length() < 5.0) or W.solids.push(x, z, 0.6, y) != Vector2.ZERO: continue
			var ca := ang + R.randf_range(-1.2, 1.2); var home := Vector3(cos(ca) * (r + 5.0), y + 4.0, sin(ca) * (r + 5.0))
			if n % 5 == 0: home = Vector3(-cos(ang) * (r + 4.0), y + 4.0, -sin(ang) * (r + 4.0))   # (from the castle's other side)
			K.show = null; K.camera.position = home
			var fy := R.randf() * TAU
			var o := {"x": x, "y": y, "z": z, "r": 6.5, "cy": y + 2.6, "ly": y + 0.9, "spin": 0.55, "center": true, "in_s": 0.55, "secs": 3.6, "a": fy + PI + 1.2, "off": fy + PI} if find else {"x": x, "y": y, "z": z, "r": 8.0, "cy": y + 2.6, "ly": y + 1.0, "spin": 1.15, "center": true, "in_s": 0.6, "secs": 3.1}
			K.show_spot(o)
			for i in 90 if find else 80:
				K.camera.position = home; K.update_show(1.0 / 30.0); steps += 1
				var e: Vector3 = K.camera.position; var er := Vector2(e.x, e.z).length()
				if K.show.k < 1.0:
					if er < Cs.wall_r() and e.y < Cs.y + Cs.top * 0.8: glide += 1
					continue
				if er < Cs.outer_r() + 0.3 and r > Cs.outer_r() + 0.6: castle += 1; continue
				var p := Vector2(x, z); var d := Vector2(e.x, e.z) - p
				if r > Cs.outer_r() + 4.5 and er < Cs.outer_r() + 3.5: among += 1
				for q in 12:
					var u := p + d * (q + 1) / 12.0
					if u.length() < Cs.wall_r() - 0.2: hid += 1; break
					if W.height(u.x, u.y) > lerpf(o.ly, e.y, (q + 1) / 12.0): hid += 1; break
		print("  realm ", mi + 1, " castle r ", Cs.wall_r(), " guns ", Cs.asc("gun"), " moments with the eye among them ", among)
		ok(steps > 1000 and castle == 0 and hid <= steps / 100, "realm %d: %d of %d moments with the eye in the castle, %d with something before it" % [mi + 1, castle, steps, hid])
		ok(among <= steps / 50, "the eye is not among the wall's guns (%d)" % among)
		ok(glide == 0, "and it never glides through the castle (%d)" % glide)
		# a find in the courtyard: the eye stays close, never behind him, and what stands between dissolves
		var FI = root.get_node("Hud").intro; var SP := C.get_node("SeePast"); var near := 0; var past := 0; var open := 0; var m := 0
		for n in 16:
			var ang := n * TAU / 16.0; var r: float = Cs.wall_r() - R.randf_range(1.5, 3.0); var x := cos(ang) * r; var z := sin(ang) * r; var y: float = W.height(x, z); var fy := R.randf() * TAU
			K.show = null; K.camera.position = Vector3(x - sin(fy) * 7.0, y + 4.0, z - cos(fy) * 7.0); C.mode = "idle"; C.x = x - sin(fy) * 2.2; C.z = z - cos(fy) * 2.2; C.y = y
			FI.cur = {"id": "find", "x": x, "y": y, "z": z, "t": 0.0}; SP.k = 0.0; SP.inside = 0.0
			K.show_spot({"x": x, "y": y, "z": z, "r": 6.5, "cy": y + 2.6, "ly": y + 0.9, "spin": 0.55, "center": true, "in_s": 0.55, "secs": 3.6, "a": fy + PI + 1.2, "off": fy + PI})
			for i in 100:
				K.update_show(1.0 / 30.0); SP._process(1.0 / 30.0)
				if K.show.k < 1.0: continue
				var e: Vector3 = K.camera.position; m += 1
				near += int(Vector2(e.x - x, e.z - z).length() < 4.5); past += int(absf(angle_difference(atan2(e.x - x, e.z - z), fy + PI)) > 0.7); open += int(SP.k >= 1.0 and SP.inside >= 1.0)
		ok(m > 1000 and near == m and past == m and open == m, "a find in the courtyard: %d moments, %d close, %d past his shoulder, %d with the castle making room" % [m, near, past, open])
		FI.cur = null
		K.show = null; G.set_process(true); G.to_title(); await process_frame
	print("CLOSEUP PASS" if fails == 0 else "CLOSEUP FAIL (%d)" % fails); quit(fails)
