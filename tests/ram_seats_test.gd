extends SceneTree
## Every kind of tower can break the golden ram from its seat (his own trigger; the tower must not do it alone).
## godot --headless --path . --fixed-fps 60 --script tests/ram_seats_test.gd [-- --part=0/3]        ->  RAM SEATS PASS / FAIL
var fails := 0
var B: Node; var G: Node; var C: Node; var H: Node; var E: Node; var L: Node; var S: Node; var P: Node; var BusN: Node; var T: Node; var W: Node
var out := ""
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func fr(n: int) -> void: for i in n: await process_frame
func forms() -> Array:   # one of each kind of fire
	var T: Dictionary = root.get_node("KsData").table("towers"); var seen := {}; var out := []
	var way := T.keys().filter(func(k): return T[k] is Dictionary and int(T[k].get("tier", 0)) == 1); var n0 := 0
	while n0 < way.size():   # (only what a player can build: the table keeps old forms too)
		for q in (T[way[n0]].get("next") if T[way[n0]].get("next") is Array else []): if T.has(q) and not way.has(q): way.append(q)
		n0 += 1
	for k in way:
		var st: Variant = T[k].get("st") if T[k] is Dictionary else null
		if not (st is Dictionary) or int(T[k].get("tier", 0)) < 2: continue
		var s := "%s %s %s" % [st.get("kind"), st.has("spin"), st.has("streams")]
		if not seen.has(s): seen[s] = 1; out.append(k)
	return out
func foes(n: int) -> Array:
	var l := []
	for i in n:
		var p = B.paths[i % B.paths.size()]
		var e = E.spawn("kohitsuji", p, p.L * 0.5, 0.0, {"hp_mul": 1e6, "spd_mul": 0.01})
		if e: l.append(e)
	return l
func slay(e: Object) -> void: E.damage(e, 1e12, "blade", C.strike_src(), {})
func wave(w: int) -> void:   # a wave that waits
	B.wave = w - 1; B.state = "between"; B.next_wave = W.make(1, w); B.start_wave(); B.spawners.clear(); E.clear(); W.siege.wd = {}; foes(1); await fr(2)
func shot(n: String) -> void:
	if out == "": return
	RenderingServer.render_loop_enabled = true
	for i in 4: await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.88); print("SHOT ", n)
	RenderingServer.render_loop_enabled = false
func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6); DirAccess.make_dir_recursive_absolute(out)
	if out != "": root.size = Vector2i(1920, 1080)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	B = root.get_node("Battle"); G = root.get_node("Game"); C = root.get_node("Captain"); H = root.get_node("Hud"); E = root.get_node("Enemies"); W = root.get_node("Waves")
	L = root.get_node("Loot"); S = root.get_node("Save"); P = root.get_node("Possess"); BusN = root.get_node("Bus"); T = root.get_node("Towers")
	for i in 3000:
		await process_frame
		if B.active and B.attract: break
	S.data.story = {"intro": 2, "lessons": 1, "castleLesson": 1}; S.settings().intros = false; S.settings().autoWave = false; S.settings().tips = false
	S.data.unlocked = 5
	root.get_node("UI").start_battle(1, null)
	for i in 3000:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	if out != "": RenderingServer.render_loop_enabled = false   # drawn only for the pictures
	var R: RefCounted = G.gold_ram; R.on = true; B.gate_max = 1e9; B.gate = 1e9; var part := [0, 1]
	for a in OS.get_cmdline_user_args(): if a.begins_with("--part="): part = [int(a.substr(7).get_slice("/", 0)), int(a.get_slice("/", 1))]
	var plots: Array = root.get_node("World").plots; var at := [null, 0, 0.0, 1e9]   # the place nearest to a road, and where
	for p in plots:
		for i in B.paths.size():
			for q in range(0, B.paths[i].n, 8):
				var d: float = Vector2(B.paths[i].x[q] - p.x, B.paths[i].z[q] - p.z).length()
				if d > 9.0 and d < at[3] and q * 0.25 < B.paths[i].L - 45.0: at = [p, i, q * 0.25, d]
	print("  place %.0f m from the road" % at[3]); var F := forms()
	for k in F.size():
		if k % part[1] != part[0]: continue
		var p: Variant = at[0]
		if p.tower: p.tower.destroy(); p.tower.form = null; T.list.erase(p.tower); p.tower = null
		p.open = true; var t: Object = T.build(p, P.form_path(F[k])); await wave(5); E.clear(); foes(1)[0].s = 1.0; R.e = null; R.let_out(); var e: Foe = R.e; R._stay = 1e9; e.path = B.paths[at[1]]; e.s = at[2]; e.spd_mul = 0.001
		var troop: bool = t.branch == "A"; var aimed := 0
		for q in 90:
			e.s = at[2]; await process_frame
			if t.target == e: aimed += 1
		var alone: float = e.hp / e.max_hp; e.s = at[2]; P.enter(t); await fr(30); var b0: int = R.broken; var n := 0; C.x = e.x + 3.0 if troop else C.x; C.z = e.z if troop else C.z
		while R.e == e and n < 2400:
			var c: Vector3 = Vector3(e.x, e.y + 0.9, e.z) - root.get_camera_3d().global_position; P.yaw = atan2(c.x, c.z); P.pitch = asin(c.normalized().y); e.s = at[2]
			P.fake_input = {"lmb": n % 40 < 30}; n += 1; await process_frame
		P.fake_input = null
		if troop: print("  --   %s: his automaton, not tried here" % t.form)
		else: ok(R.broken == b0 + 1 and aimed == 0, "%s (%s): %.1f s, life before %.0f%%, aimed at it %d%s" % [t.form, t.st.get("kind"), n / 60.0, alone * 100, aimed, "" if R.broken > b0 else ", life left %.0f%%" % (100.0 * e.hp / e.max_hp)])
		P.exit("foot")
		if R.e: R.e.alive = false; await fr(3)
	print("RAM SEATS ", "PASS" if fails == 0 else "FAIL %d" % fails); quit(0 if fails == 0 else 1)
