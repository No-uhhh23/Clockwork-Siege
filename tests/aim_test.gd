extends SceneTree
## Shooting, measured with a real mouse (xdotool, in a window of its own under Xvfb): every ranged weapon of the captain, in third and first person, and
## every tower form he can fire by hand. For each: does one click under the crosshair hit the foe standing there, how soon after the click does the shot
## leave, and how many shots a second come out while the button is held (against the weapon's own number).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 --path . --script tests/aim_test.gd -- --speed=1 [--part=captain|towers|bodies] [--only=bow0,rensha]
## Needs xdotool. About a minute a part and speed; run the three speeds side by side. Prints a line a weapon and AIM PASS / FAIL.

var C: Node; var G: Node; var P: Node; var B: Node; var Cb: Node; var W: Node; var E: Node
var speed := 1
var part := "captain"
var only: Array = []
var bad: Array = []
var foe: Variant = null
var at := Vector3.ZERO
var hp0 := 0.0
var trace := false   # --trace: where each shot of his is, step by step

func xd(a: Array) -> void: OS.execute("xdotool", PackedStringArray(a))
func fr(n := 1) -> void:
	for i in n: await process_frame
## the foe stands still on a short road of its own (moving it by hand would leave the C++ side's copy of it behind)
func _pin_step() -> void:
	if foe != null and foe.alive: foe.s = 10.0; foe.stun_t = 9.0; foe.kb_v = 0.0; at = Vector3(foe.x, foe.y, foe.z)
	C.hp = C.hp_max; Cb.after(0.0, _pin_step)
	if trace:
		for p in Cb.projs: if p.manual: print("    %.3f %s ttl %.3f (%.2f %.2f %.2f) v (%.1f %.1f %.1f) foe (%.2f %.2f %.2f) hp %s" % [Cb.sim_t, p.kind, p.ttl, p.x, p.y, p.z, p.vx, p.vy, p.vz, foe.x, foe.y, foe.z, struck()])
func secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0: await fr()

func put(id: String, p: Vector3, yaw := 0.0) -> void:
	E.list.clear()
	var u := Vector2(sin(yaw), cos(yaw)) * 10.0; var q := Vector2(p.x, p.z)
	var road = load("res://scripts/enemies/game_path.gd").new(PackedVector2Array([q - u, q, q + u])); road.ground = true
	foe = E.spawn(id, road, 10.0, 0.0); foe.stun_t = 9.0; foe.w_hz = 0.0; foe.w_ph = 0.0; foe.gait = foe.gait.duplicate(); foe.gait.weave = 0.0; at = p
	foe.max_hp = 1e12; foe.hp = 1e12; foe.plates = 0.0; foe.plate_max = 0.0; foe.smoke = false
	await fr(4)
	hp0 = foe.hp
func struck() -> bool: return foe.hp < hp0 - 0.001
func mid() -> Vector3: return Vector3(at.x, at.y + (maxf(float(foe.def.center), 0.15)) * foe.scale, at.z)

## turn the view until the crosshair is on q, as a player does
func look(q: Vector3) -> void:
	for i in 14:
		var cam := root.get_camera_3d(); var d := (q - cam.global_position).normalized()
		if P.active:
			var f := -cam.global_basis.z
			P.yaw += angle_difference(atan2(f.x, f.z), atan2(d.x, d.z)); P.pitch += asin(d.y) - asin(f.y)
		else:
			var f: Vector3 = C.aim_dir if C.aim_dir != Vector3.ZERO else -cam.global_basis.z
			C.cam_yaw += angle_difference(atan2(f.x, f.z), atan2(d.x, d.z)); C.cam_pitch = clampf(C.cam_pitch + (asin(d.y) - asin(f.y)) * 0.8, -1.0, C.CAM_UP)
		await fr()
func off_deg(q: Vector3) -> float:
	var cam := root.get_camera_3d()
	return rad_to_deg((-cam.global_basis.z).angle_to(q - cam.global_position))
func n_shots() -> int: return P.shots if P.active else C.arms.shots

## one click; [ms from the click to the shot, did it strike the foe]
func click() -> Array:
	hp0 = foe.hp; var n0: int = n_shots(); var t0 := Time.get_ticks_usec(); var ms := -1.0
	if trace: print("  crosshair %.2f deg off, sight %s, foe drawn at (%.2f %.2f %.2f), yaw %.2f, eye %s dir %s" % [off_deg(mid()), Cb.sight(root.get_camera_3d().global_position, -root.get_camera_3d().global_basis.z, 0.5, 60.0), foe.x, foe.y, foe.z, foe.yaw, root.get_camera_3d().global_position, C.aim_dir])
	xd(["mousedown", "1"])
	while Time.get_ticks_usec() - t0 < 700000:
		await fr()
		if ms < 0 and (n_shots() > n0 or struck()): ms = (Time.get_ticks_usec() - t0) / 1000.0; break
	xd(["mouseup", "1"])
	var t1 := Time.get_ticks_msec()
	while not struck() and Time.get_ticks_msec() - t1 < 3600 / speed: await fr()
	return [ms, struck()]

## shots a second of game time while held, from the first shot counted to the last
func hold(s: float) -> float:
	xd(["mousedown", "1"]); await secs(1.2 / speed)
	var n0: int = n_shots()
	var give := Time.get_ticks_msec() + 9000
	while n_shots() == n0 and Time.get_ticks_msec() < give: await fr()
	n0 = n_shots(); var t0: float = Cb.sim_t; var t1 := t0; var n1 := n0
	while Cb.sim_t - t0 < s and Time.get_ticks_msec() < give:
		await fr()
		if n_shots() > n1: n1 = n_shots(); t1 = Cb.sim_t
	xd(["mouseup", "1"]); await fr(2)
	return (n1 - n0) / (t1 - t0) if t1 > t0 else 0.0

func want(id: String) -> bool: return only.is_empty() or id in only
func fail(what: String) -> void: bad.append(what)

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--speed="): speed = int(a.substr(8))
		if a == "--trace": trace = true
		if a.begins_with("--part="): part = a.substr(7)
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	C = root.get_node("Captain"); G = root.get_node("Game"); P = root.get_node("Possess"); B = root.get_node("Battle")
	Cb = root.get_node("Combat"); W = root.get_node("World"); E = root.get_node("Enemies")
	await process_frame
	for i in 20: await process_frame
	var Sv: Node = root.get_node("Save")
	Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}
	Sv.settings().hints = false; Sv.settings().tips = false
	G.dev_enter(0)
	await fr(20)
	if G.story.on: G.story.finish()
	await fr(10)
	xd(["search", "--name", "Clockwork", "windowfocus"]); xd(["mousemove", "640", "360"]); await fr(5)
	Engine.max_fps = 60; RenderingServer.render_loop_enabled = false
	B.between_t = 99999.0
	root.get_node("Castle").process_mode = Node.PROCESS_MODE_DISABLED
	G.speed = speed
	_pin_step()
	print("speed %d, fps %d" % [speed, Engine.get_frames_per_second()])
	var T0 := Time.get_ticks_msec(); var F0 := Engine.get_process_frames()
	print("ready after %.0f s" % (T0 / 1000.0))
	await call("t_" + part)
	print("%.0f s, %.0f fps" % [(Time.get_ticks_msec() - T0) / 1000.0, (Engine.get_process_frames() - F0) * 1000.0 / (Time.get_ticks_msec() - T0)])
	print("AIM PASS" if bad.is_empty() else "AIM FAIL (%d): %s" % [bad.size(), ", ".join(bad)])
	quit(1 if bad.size() else 0)

func stand(x: float, z: float, lx: float, lz: float) -> void:
	C.x = x; C.z = z; C.y = C.ground_y(x, z); C.mvx = 0; C.mvz = 0; C.kbx = 0; C.kbz = 0
	C.cam_yaw = atan2(lx - x, lz - z); C.yaw = C.cam_yaw; C.cam_pitch = -0.1
	await fr(8)
## an open stretch: [from, to] d apart with nothing in the way
func lane(d: float) -> Array:
	for r0 in [34.0, 30.0, 40.0, 46.0, 26.0]:
		for i in 48:
			var a := TAU * i / 48; var p := Vector3(sin(a) * r0, 0, cos(a) * r0)
			for s in [1.0, -1.0]:
				var u: Vector3 = Vector3(cos(a), 0, -sin(a)) * s; var ok := true; var y0: float = C.ground_y(p.x, p.z)
				for k in int(d) + 6:
					var q: Vector3 = p + u * float(k); var g: float = C.ground_y(q.x, q.z)
					if absf(g - y0) > 0.7 or Cb._rock_hit(q.x, g + 1.0, q.z): ok = false; break
				if ok:
					for pl in W.plots: if Geometry3D.get_closest_point_to_segment(Vector3(pl.x, 0, pl.z), p, p + u * d).distance_to(Vector3(pl.x, 0, pl.z)) < 5.0: ok = false
				if ok: var q2: Vector3 = p + u * d; return [Vector3(p.x, y0, p.z), Vector3(q2.x, C.ground_y(q2.x, q2.z), q2.z)]
	return []

func t_captain() -> void:
	for ln in ["bow", "sling", "spear"]:
		for i in C.arms.paths()[ln].stages.size():
			var id: String = ln + str(i)
			if not want(id): continue
			var ST: Dictionary = C.arms.paths()[ln].stages[i]
			for fp in [false, true]:
				C.look_from_gear = false; C.arms.si[ln] = i; C.arms.set_main(C, ln, i)
				var L: Array = lane(22.0)
				if L.is_empty(): print("no lane"); return
				await stand(L[0].x, L[0].z, L[1].x, L[1].z)
				await put("uma", L[1], atan2(L[0].x - L[1].x, L[0].z - L[1].z))
				if fp: xd(["mousedown", "3"]); await secs(0.6)
				await look(mid())
				var hits := 0; var lat := 0.0; var n := 4; var ns := 0
				for k in n:
					await look(mid())
					var r: Array = await click()
					if r[1]: hits += 1
					if r[0] >= 0: lat += r[0]; ns += 1
					var w := 0.0
					while C.arms.fireT > 0.02 and w < 4.0: await fr(); w += 0.016
					await secs(0.15)
				# strafing: the crosshair kept on the foe while he runs sideways
				var sh := 0
				for k in 3:
					xd(["keydown", "a" if k % 2 else "d"])
					for q in 14: await _track()
					hp0 = foe.hp; var n0: int = n_shots(); xd(["mousedown", "1"])
					var t0 := Time.get_ticks_msec()
					while n_shots() == n0 and Time.get_ticks_msec() - t0 < 900: await _track()
					xd(["mouseup", "1"]); for q in 14: await _track()
					xd(["keyup", "a" if k % 2 else "d"])
					t0 = Time.get_ticks_msec()
					while not struck() and Time.get_ticks_msec() - t0 < 1200: await fr()
					if struck(): sh += 1
					while C.arms.fireT > 0.02: await fr()
				await stand(L[0].x, L[0].z, L[1].x, L[1].z); await look(mid())
				var held := -1.0; var nom := -1.0
				if not (ST.get("kind") == "yari" and not fp):   # (out of first person the spear is thrown by a hold and a release)
					nom = C.arms.ranged_stats().rate * (1.3 if C.arms.twin() and ST.get("spin", false) else 1.0)
					held = await hold(4.0 if nom < 3 else 2.5)
				if fp: xd(["mouseup", "3"]); await secs(0.3)
				var line := "%-7s %s  hits %d/%d  strafing %d/3  click->shot %4.0f ms  rate %5.2f of %5.2f (%3.0f%%)" % [id, "aimed" if fp else "3rd  ", hits, n, sh, lat / maxi(1, ns), held, nom, 100 * held / nom if nom > 0 else 0]
				var spear: bool = ST.get("kind") == "yari" and not fp
				var ok: bool = (hits == n and sh >= 2 or spear) and (nom < 0 or held > nom * 0.9)
				print(line, "" if ok else "   <---")
				if not ok: fail(id + (" aimed" if fp else " 3rd"))

func _track() -> void:
	var cam := root.get_camera_3d(); var d := (mid() - cam.global_position).normalized(); var f: Vector3 = C.aim_dir
	C.cam_yaw += angle_difference(atan2(f.x, f.z), atan2(d.x, d.z)); C.cam_pitch += (asin(d.y) - asin(f.y)) * 0.8
	await fr()

func t_towers() -> void:
	var T: Dictionary = root.get_node("KsData").table("towers"); var TW: Node = root.get_node("Towers")
	var pl = W.plots[0]
	for id in T:
		if T[id].br == "A" or not want(id): continue
		if pl.tower: P.exit("map"); pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true
		var t = G.raise_tower(pl, P.form_path(id)[0], true); t.no_anim = true
		for f in P.form_path(id).slice(1): t.choose(f, false)
		t.no_anim = false
		C.x = pl.x + 3; C.z = pl.z
		C.start_leap(t, true); await secs(0.7)
		if P.active != t: P.enter(t); await secs(0.2)
		var st: Dictionary = t.st; var kind: String = st.get("kind", "")
		var line := "%-13s %-7s" % [id, kind]; var good := true
		for d in [0.55, 0.95]:   # near and at the edge of its reach
			var r: float = t.range_() * d; var a := atan2(t.x, t.z)
			var q := Vector3(t.x + sin(a) * r, 0, t.z + cos(a) * r); q.y = C.ground_y(q.x, q.z)
			await put("uma", q, a + PI)
			var hits := 0; var lat := 0.0; var ns := 0; var n := 3
			for k in n:
				await look(mid()); var w := 0
				while (t.cd > 0 or t.spin_up > 0.01) and w < 400: await fr(); w += 1
				await look(mid())
				var c: Array = await click()
				if c[1]: hits += 1
				if c[0] >= 0: lat += c[0]; ns += 1
			line += "  %.0f m: hits %d/%d %4.0f ms" % [r, hits, n, lat / maxi(1, ns)]
			if hits < n: good = false
		if not kind in ["beam", "orbit", "aura", "hook", "units", "traps", "salvo"] and not st.get("streams"):
			await look(mid())
			var nom: float = float(st.rate) * t.rate_mul(); var held: float = await hold(4.0 if nom < 3 else 2.5)
			line += "  rate %5.2f of %5.2f (%3.0f%%)" % [held, nom, 100 * held / nom]
			if held < nom * 0.9: good = false
		print(line, "" if good else "   <---")
		if not good: fail(id)

## what he sees is what he hits: heads, the low half of flyers, the top of giants, the tail of long ones; and clicks that come too early
func t_bodies() -> void:
	var heads := [0]
	root.get_node("Bus").on("headshot", func(_a = null, _b = null, _c = null): heads[0] += 1)
	C.look_from_gear = false; C.arms.si.bow = 1; C.arms.set_main(C, "bow", 1)
	var L: Array = lane(22.0); var back := atan2(L[0].x - L[1].x, L[0].z - L[1].z)
	await stand(L[0].x, L[0].z, L[1].x, L[1].z)
	var BB: Dictionary = root.get_node("KsData").table("foe_bodies")
	for q in [["uma", "head"], ["inu", "head"], ["stalker", "head"], ["kohitsuji", "head"], ["golem", "head"], ["lantern", "low"], ["menlantern", "low"], ["tengudako", "head"], ["bellglider", "low"],
			["uwabami", "tail"], ["gyuki", "top"], ["kuroushi", "top"], ["tessotrain", "tail"], ["daidara", "top"], ["kagebo", "top"], ["inu", "legs"]]:
		if not want(q[0]): continue
		var side: float = back + (PI / 2 if q[1] == "tail" else 0.0)
		await put(q[0], L[1], side)
		var b: Array = BB[q[0]]
		var v := Vector3(0, lerpf(b[2], b[3], 0.5), 0)
		match q[1]:
			"head": v = Vector3(b[6], b[7], b[8])
			"low": v.y = lerpf(b[2], b[3], 0.1)
			"top": v.y = lerpf(b[2], b[3], 0.93)
			"legs": v.y = lerpf(b[2], b[3], 0.08)
			"tail": v = Vector3(0, minf(1.2, lerpf(b[2], b[3], 0.3)), b[4] * 0.8)
		var line := "%-11s %-5s" % q
		for fp in [false, true]:
			if fp: xd(["mousedown", "3"]); await secs(0.6)
			var n := 0; heads[0] = 0
			for k in 2:
				while C.arms.fireT > 0.02: await fr()
				var pt: Vector3 = Vector3(foe.x, foe.y, foe.z) + Basis(Vector3.UP, foe.yaw) * v * foe.scale
				await look(pt)
				if (await click())[1]: n += 1
			if fp: xd(["mouseup", "3"]); await secs(0.3)
			line += "  %s hits %d/2 heads %d" % ["aimed" if fp else "3rd", n, heads[0]]
			var need := 1 if foe.kite else 2   # (a flyer sways while the test turns to it)
			if n < need or (q[1] == "head" and not foe.kite and heads[0] < 2): fail("%s %s" % q); line += "  <---"
		print(line)
	# a foe at his back, between him and the camera, is not what he aims at
	await stand(L[0].x, L[0].z, L[1].x, L[1].z)
	var u: Vector3 = (L[1] - L[0]).normalized()
	await put("golem", L[0] - u * 4.0, back)
	var a: Dictionary = C.arms.aim_point(C, 85.0)
	print("foe behind him: aims %.0f m ahead" % (a.p - L[0]).dot(u)); if a.hit != null or (a.p - L[0]).dot(u) < 1.0: fail("aims at a foe behind him")
	# a click just before the gun is ready
	await put("uma", L[1], back); await look(mid())
	while C.arms.fireT > 0.0: await fr()
	await click()
	while C.arms.fireT > 0.2 * speed: await fr()
	var n0: int = n_shots(); xd(["click", "1"]); await secs(0.5)
	print("early click, musket: ", "fired" if n_shots() == n0 + 1 else "LOST"); if n_shots() != n0 + 1: fail("early click lost")
	# how far the kick throws the view off his aim while a minigun fires
	C.arms.si.bow = 3; C.arms.set_main(C, "bow", 3)
	for fp in [false, true]:
		if fp: xd(["mousedown", "3"]); await secs(0.6)
		await look(mid()); xd(["mousedown", "1"]); await secs(0.8); var worst := 0.0; var sum := 0.0
		for i in 90: await fr(); var d := rad_to_deg((-root.get_camera_3d().global_basis.z).angle_to(C.aim_dir)); worst = maxf(worst, d); sum += d
		xd(["mouseup", "1"]); if fp: xd(["mouseup", "3"])
		var H: Control = root.get_node("Hud").foot; var cam := root.get_camera_3d()
		var px: float = (H.aim_at() / H.size - cam.unproject_position(cam.global_position + C.aim_dir * 60.0) / root.get_visible_rect().size).length() * 720
		print("twin miniguns %s: the kick turns the view %.2f deg, worst %.2f; crosshair off his aim by %.1f px" % ["aimed" if fp else "3rd", sum / 90, worst, px])
		if worst > 1.6 or px > 1.0: fail("crosshair off his aim")
