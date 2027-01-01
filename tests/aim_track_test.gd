extends SceneTree
## Out of first person, what he holds points at the point the crosshair is on, up and down as well as sideways (Noah, Dec 31). Every ranged
## weapon of his and every automaton that shoots, at six heights of the view, standing and strafing. Degrees between the barrel and the line from
## the muzzle to that point.   godot --headless --path . --script tests/aim_track_test.gd [-- --only=spear4,sniper@1]
## Pictures too (from the game's own eye and from his side): xvfb-run -a godot --rendering-driver opengl3 ... -- --out=/tmp/track --only=...
const DT := 1.0 / 60.0
const PITCH := [-0.9, -0.6, -0.3, -0.1, 0.2, 0.8]
const LIMIT := 7.0   # (at 3 m a barrel that lies a hand beside his grip is a few degrees off; from 6 m on they are all under 3)
var C; var S; var out := ""; var only := []; var bad := 0; var side: Camera3D
var heights: Array = PITCH

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--pitch="): heights = Array(a.substr(8).split(",")).map(func(s): return float(s))
	S = load("res://scenes/captain/captain_test.tscn").instantiate(); S.playable = false; root.add_child(S)
	await process_frame
	C = root.get_node("Captain"); C.set_process(false); C.player_input = false
	for e in S.enemies.list: e.alive = false; e.node.visible = false
	for c in S.get_children(): if c is MeshInstance3D and c.mesh is CylinderMesh: c.visible = false
	S.tower_stub.list.clear()
	side = Camera3D.new(); side.fov = 40; S.add_child(side)
	if out: DirAccess.make_dir_recursive_absolute(out)
	C.set_look(6)
	var n := 0
	for ln in ["bow", "sling", "spear"]:
		for i in C.arms.paths()[ln].stages.size():
			if only.is_empty() or ln + str(i) in only:
				C.arms.si[ln] = i; C.arms.set_main(C, ln, i); await one(ln + str(i)); n += 1
	C.arms.set_main(C, "blade", 0)
	var got := {}
	for f in DirAccess.get_files_at("res://assets/models/units"):   # acap_<arms>@<grade>.json
		if not f.begins_with("acap_") or not f.ends_with(".json") or not "@" in f: continue
		var id := f.trim_prefix("acap_").trim_suffix(".json"); var k := id.get_slice("@", 0); var g := int(id.get_slice("@", 1))
		if not k in ["bow", "minigun", "musket", "rail", "rocket", "sniper"] and only.is_empty(): continue   # the casters and throwers have no barrel
		if got.has(id) or (only.size() and not (k + "@" + str(g)) in only): continue
		got[id] = 1
		C.cmd = { form = true, level = 3, x = 0.0, z = 0.0, cap_unit = null }
		C.set_pilot(k, g)
		if C.pilot != null and C.pa.on(): await one(k + "@" + str(g)); n += 1
		C.clear_pilot() if C.has_method("clear_pilot") else C.set_pilot("", 0)
	print("%d weapons. TRACK %s" % [n, "PASS" if bad == 0 and n > 0 else "FAIL (%d)" % bad])
	quit(1 if bad or n == 0 else 0)

func run(k: int) -> void:
	for i in k: C.step(DT, DT)

## [from, along] of each barrel in the world; empty = nothing to point now
func barrels() -> Array:
	var R = C.rig; var G: Transform3D = R.g.global_transform
	if C.pilot != null:
		var fam: String = C.pa.A.get("fam", "gun")
		if fam == "bow": return [[C.pa.muzzle(), -(G.basis * C.pa.PX().arrow.transform.basis.z)]] if C.pa.bowSt.hand else []
		return [[C.pa.muzzle(), G.basis * R.weapon.basis.y]] if fam in ["gun", "mini", "rocket"] else []
	var k: String = C.tpa.wkey(); var M: Dictionary = C.tpa.M
	if k == "bow": return [[C.tpa.mz_w, -(G.basis * M.arrow.transform.basis.z)]] if M.arrow.visible else []
	if k == "slingshot": return [[C.tpa.mz_w, G.basis * C.tpa.F]]
	if k in ["sling", "chistera"]: return []
	if k == "rocket": return [[C.tpa.mz_w, G.basis * R.weapon.basis.z], [C.tpa.mz_wl, G.basis * R.gun_l.basis.z]]
	var o := [[C.tpa.mz_w, G.basis * R.weapon.basis.y]]
	if k in ["mini", "quad"]: o.append([C.tpa.mz_wl, G.basis * R.gun_l.basis.y])
	if k == "quad": for i in 2: o.append([C.tpa.mz_s[i], G.basis * R.quad.guns[i].basis.y])
	return o

func one(id: String) -> void:
	var line := "%-12s" % id; var worst := 0.0; var pics := []
	for mv in [0.0, 1.0]:
		for p in heights:
			if mv > 0.0 and not p in [-0.6, 0.2]: continue
			C.x = 0; C.z = 0; C.yaw = 0; C.cam_yaw = 0; C.inp.move = Vector2(mv, 0); C.cam_pitch = p; C.inp.atk = mv > 0.0; C.inp.atk_down = mv > 0.0; C.inp.atk_held = 1.0; C.arms.fireT = 0.0; C.pa.fireT = 0.0
			run(100)
			if mv > 0.0 and id != "spear0":   # (the javelin is held cocked) firing on the move: the moment a shot leaves (between shots the old guns are rammed, muzzle up)
				for q in 120:
					var was: float = C.pa.relT if C.pilot != null else C.tpa.rel_t; var due: bool = C.pilot == null and C.sim_t < was
					run(1)
					if (C.pa.relT if C.pilot != null else C.tpa.rel_t) != was and not (C.pilot == null and C.sim_t < C.tpa.rel_t) or due and C.sim_t >= was: break
				if C.pilot != null: run(18)   # (past the kick)
			var m := -1.0; var rng: float = C.pa.A.get("range", 60) if C.pilot != null else C.arms.ranged_stats().range
			if id != "sling3":
				for b in barrels():
					var P: Vector3 = C.arms.aim_point(C, float(rng)).p
					m = maxf(m, rad_to_deg((b[1] as Vector3).angle_to(P - b[0])))
			else:   # the mortar lobs: its barrel against the way the shell really leaves (Combat.fire)
				var P: Vector3 = C.arms.aim_point(C, float(rng)).p; var b: Array = barrels()[0]; P.y = C.ground_y(P.x, P.z)
				var d := Vector2(P.x - b[0].x, P.z - b[0].z); var T: float = maxf(0.35, d.length() / C.arms.ranged_stats().speed) * 1.1
				m = rad_to_deg((b[1] as Vector3).angle_to(Vector3(d.x / T, (P.y - b[0].y + 9.0 * T * T) / T, d.y / T)))
			worst = maxf(worst, m); line += " %s%5.1f" % ["|" if mv > 0.0 and p == -0.6 else "", m]
			if out and mv == 0.0: pics.append(await shot(S.cam)); pics.append(await shot(side))
	if worst > LIMIT: bad += 1; line += "  <- FAIL"
	print(line)
	if pics.size():
		var w: int = pics[0].get_width(); var h: int = pics[0].get_height(); var sh := Image.create(w * pics.size() / 2, h * 2, false, Image.FORMAT_RGB8)
		for i in pics.size(): sh.blit_rect(pics[i], Rect2i(0, 0, w, h), Vector2i(i / 2 * w, i % 2 * h))
		sh.save_jpg(out.path_join(id.replace("@", "_") + ".jpg"), 0.88)

func shot(cam: Camera3D) -> Image:
	if cam == side:
		var k: float = C.S(); var c := Vector3(C.x, C.y + 1.15 * k, C.z)
		side.look_at_from_position(c + Vector3(-3.6, 0.3, 0.7) * k, c)
	cam.current = true
	for i in 2: await process_frame
	var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8)
	if cam == S.cam: var q := im.get_size() / 2; im.fill_rect(Rect2i(q - Vector2i(2, 2), Vector2i(4, 4)), Color.RED)
	return im
