extends SceneTree
## The captain against every boulder, stand of basalt and ember stone of every realm as it is DRAWN (World.props: each mesh with the places it is drawn at): he walks at it from 32 sides and is stopped; no
## stone may then be inside his body, and he may not be held off by air. On top, his feet are on the stone. Also at an automaton's width.
##   godot --headless --path . --script tests/rock_shape_test.gd [-- --realms=1,8]
const BODY := 0.45
var bad := 0
var dbg := "--places" in OS.get_cmdline_user_args()   # names every bad place
func ok(c: bool, s: String) -> void: print(("  ok  " if c else "FAIL  ") + s); bad += int(not c)

func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate()); for i in 10: await process_frame
	var W := root.get_node("World"); var realms := range(1, 13)
	for a in OS.get_cmdline_user_args(): if a.begins_with("--realms="): realms = Array(a.substr(9).split(",")).map(func(s): return int(s))
	var n := 0; var in_all := []; var gap := []; var wide := []; var feet := []; var ms := 0.0; var tight := 0; var over := 0
	for m: int in realms:
		W.build(m - 1); await process_frame
		var t0 := Time.get_ticks_usec(); W.solids.get_script().new().build(W); ms = maxf(ms, (Time.get_ticks_usec() - t0) / 1000.0)
		var S: Object = W.solids; var worst := 0.0; var stone := []   # every rock's triangles, for the tops (they lean on each other)
		for q in W.props:
			if q.type in ["rock", "ember"]: for t in q.pts: stone.append([Vector2(t[0], t[2]), Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3.ONE * t[4]), Vector3(t[0], t[1], t[2])) * (q.mm.multimesh.mesh as Mesh).get_faces()])
		for q in W.props:
			if not q.type in ["rock", "basalt", "ember"]: continue
			var F: PackedVector3Array = q.mm.multimesh.mesh.get_faces()
			for t in q.pts:
				var T := Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3.ONE * t[4]), Vector3(t[0], t[1], t[2])); var at := Vector2(T.origin.x, T.origin.z)
				if at.length() > 158.0 or q.type == "rock" and not W.rock_solids.any(func(o): return Vector2(o[0], o[1]).distance_to(at) < 0.5): continue
				n += 1; var P: Array[Vector2] = []; var far := 0.0
				for f in range(0, F.size(), 3):
					var a := T * F[f]; var b := T * F[f + 1]; var c := T * F[f + 2]
					for k in [[1, 0, 0], [.5, .5, 0], [.5, 0, .5], [0, .5, .5], [.34, .33, .33], [.75, .25, 0], [.25, .75, 0]]:
						var p: Vector3 = a * k[0] + b * k[1] + c * k[2]; var h: float = p.y - W.height(p.x, p.z)
						if h > 0.15 and h < 1.6: P.append(Vector2(p.x, p.z)); far = maxf(far, at.distance_to(P[-1]))
				for s in 32:
					var u := Vector2.from_angle(s * TAU / 32.0)
					for rad: float in [BODY, 1.25]:
						var d := far + rad + 0.1
						while d < far + 5.0 and S.push(at.x + u.x * d, at.y + u.y * d, rad, W.height(at.x + u.x * d, at.y + u.y * d)) != Vector2.ZERO: d += 0.2
						if d >= far + 5.0: tight += 1; continue   # (no room to start from)
						var p: Vector2 = at + u * d; var near := INF
						for w in 120: p -= u * 0.1; p += S.push(p.x, p.y, rad, W.height(p.x, p.y))   # as CapMove walks him: a piece forward, then out again
						if S.near(p.x, p.y).any(func(o): return o[8] and Vector2(o[0], o[1]).distance_to(at) < 0.1 and W.height(p.x, p.y) > o[6] + o[7] * 0.5): over += 1; continue   # (a low stone on a slope: he is up on it)
						for w in P: near = minf(near, w.distance_squared_to(p))
						near = sqrt(near)
						if near > rad + 0.6 or S.push(p.x - u.x * 0.1, p.y - u.y * 0.1, rad, W.height(p.x, p.y)).length() < 0.03: tight += 1; continue   # (something else is in front of it, or he slid past it)
						if not S.near(p.x, p.y).any(func(o): return Vector2(o[0], o[1]).distance_to(at) > 0.5 and Vector2(o[0], o[1]).distance_to(p) < o[9] + rad + 0.1) and rad == BODY: gap.append(near - rad)
						if rad - near > 0.1 and dbg: print("   DBG r%d rock %s var %s scale %.2f side %d rad %.2f in %.2f at %s" % [m, at, q.mm.name, t[4], s, rad, rad - near, p])
						if rad == BODY: in_all.append(rad - near); worst = maxf(worst, rad - near)
						else: wide.append(rad - near)
				for k in (0 if q.type == "basalt" else 12):   # up on it: his feet are on the stone
					var p: Vector2 = at + Vector2.from_angle(k * 2.4) * sqrt((k + 0.5) / 12.0) * t[4] * 0.8; var hi := -INF; var from := Vector3(p.x, T.origin.y + 9.0, p.y)
					for o in stone:
						if o[0].distance_to(p) > 5.0: continue
						var O: PackedVector3Array = o[1]
						for f in range(0, O.size(), 3):
							var h: Variant = Geometry3D.ray_intersects_triangle(from, Vector3.DOWN, O[f], O[f + 1], O[f + 2])
							if h != null: hi = maxf(hi, h.y)
					var g: float = S.top_at(p.x, p.y, T.origin.y + 8.0)
					if hi - W.height(at.x, at.y) > 0.55 * t[4]:
						feet.append(g - hi)
						if absf(g - hi) > 0.25 and dbg: print("   DBG r%d top %s %s scale %.2f d %s g-hi %.2f others %s" % [m, at, q.mm.name, t[4], p - at, g - hi, S.near(p.x, p.y).filter(func(o): return o[8]).size()])
		print("realm %d: %.2f m of stone in him at worst" % [m, worst])
	for l in [in_all, gap, wide, feet]: l.sort()
	var at_ := func(l: Array, k: float) -> float: return l[int((l.size() - 1) * k)]
	print("%d stones; stone in him: median %.2f, 95%% %.2f, most %.2f; air: median %.2f, 95%% %.2f, most %.2f; feet over the stone: %.2f .. %.2f (5%% .. 95%%), most %.2f / %.2f; %.0f ms a realm; %d sides not reached, %d times he stepped up on it" % [n, at_.call(in_all, .5), at_.call(in_all, .95), at_.call(in_all, 1.), at_.call(gap, .5), at_.call(gap, .95), at_.call(gap, 1.), at_.call(feet, .05), at_.call(feet, .95), at_.call(feet, 0.), at_.call(feet, 1.), ms, tight, over])
	ok(n > 0 and at_.call(in_all, 1.0) < 0.12, "no stone stands in his body (%.2f m at worst)" % at_.call(in_all, 1.0))
	ok(at_.call(wide, 1.0) < 0.12, "nor in an automaton's (%.2f m)" % at_.call(wide, 1.0))
	ok(at_.call(gap, 0.95) < 0.35, "nor does air hold him off (%.2f m at 95 of 100 places)" % at_.call(gap, 0.95))
	ok(at_.call(feet, 0.05) > -0.15 and at_.call(feet, 0.95) < 0.2, "up on one his feet are on the stone")
	print("ROCK_SHAPE ", "PASS" if bad == 0 else "FAIL"); quit(bad)
