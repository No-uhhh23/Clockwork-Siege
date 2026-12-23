extends SceneTree
## Every tower form and vow that shoots, on a foe standing in reach: must be heard AND seen where its shots land: firing by itself, by hand from inside, and
## by hand at the bare field. Counts sounds placed more than 4 m from the tower and KsHitFx / explosion effects born there.
##   godot --headless --path . --script tests/hit_fx_test.gd [-- --only=tane,oyumi] [--part=0/3]      (about a minute for all; HIT FX PASS / FAIL)
## Pictures: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/hit_fx_test.gd -- --shots=/tmp/shots --only=tane   (by hand, the moments round a hit)
var E: Node; var C: Node; var W: Node; var P: Node; var S: Node; var F: Node; var G: Node; var TW: Node
var foe: Variant = null
var now := {}

func road(x: float, z: float) -> void:
	E.list.clear(); foe = null
	var q := Vector2(x, z); var u := Vector2(0, 10)
	var r = load("res://scripts/enemies/game_path.gd").new(PackedVector2Array([q - u, q, q + u])); r.ground = true
	foe = E.spawn("inu", r, 10.0, 0.0); foe.gait = foe.gait.duplicate(); foe.gait.weave = 0.0
func pin() -> void:
	if foe == null: return
	foe.s = 10.0; foe.stun_t = 9.0; foe.kb_v = 0.0; foe.plates = 0.0; foe.max_hp = 1e9; foe.hp = 1e9; foe.smoke = false

func _init() -> void:
	var only: Array = []; var part := [0, 1]; var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--part="): part = [int(a.substr(7).get_slice("/", 0)), int(a.substr(7).get_slice("/", 1))]
		if a.begins_with("--shots="): shots = a.substr(8)
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	G = root.get_node("Game"); P = root.get_node("Possess"); W = root.get_node("World"); C = root.get_node("Combat")
	TW = root.get_node("Towers"); E = root.get_node("Enemies"); S = root.get_node("Sfx"); F = root.get_node("FX")
	var D := root.get_node("KsData"); root.get_node("Bus").on("blast", func(_a = null, _b = null, _c = null): KsHitFx.count += 1)
	for i in 10: await process_frame
	var Sv: Node = root.get_node("Save"); Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}; Sv.settings().hints = false; Sv.settings().tips = false
	G.dev_enter(0)
	for i in 10: await process_frame
	if G.story.on: G.story.finish()
	F.manual = true; G.set_physics_process(false); G.set_process(false); S.set_process(false)   # (the sounds stay queued: read here)
	root.get_node("Castle").process_mode = Node.PROCESS_MODE_DISABLED
	var close := Camera3D.new(); root.add_child(close); close.fov = 50
	for nm in ["Captain", "Cam"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED   # the view is the tower's
	if shots != "":
		for l in root.find_children("*", "CanvasLayer", true, false): if l.layer >= 0 and not l.is_ancestor_of(F) and str(l.get_path()).find("FX") < 0: l.visible = false
		root.size = Vector2i(960, 540); RenderingServer.render_loop_enabled = false; DirAccess.make_dir_recursive_absolute(shots)
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows"); var pl = W.plots[0]; var bad: Array = []; var n := 0; var ix := -1
	for id in T.keys() + V.keys():
		var form: String = id if T.has(id) else str(V[id].form)
		if not T.has(form) or T[form].br == "A": continue
		if only.size() and not id in only: continue
		ix += 1
		if ix % part[1] != part[0]: continue
		if pl.tower: P.exit(true); pl.tower.destroy(); TW.list.erase(pl.tower); pl.tower = null
		pl.open = true
		var t = G.raise_tower(pl, P.form_path(form)[0], true); t.no_anim = true
		for f in P.form_path(form).slice(1) + ([id] if V.has(id) else []): t.choose(f, false)
		t.no_anim = false
		var kind: String = t.st.get("kind", "")
		if kind == "traps" or kind == "aura": continue   # no shots: they sound where they stand
		n += 1
		for mode in (["auto"] if shots == "" else []) + ["hand"] + ([] if kind in ["chain", "beam", "hook", "orbit"] else ["field"]):   # (those four need a foe)
			var R: float = minf(t.range_() * 0.6, 14.0); var gx: float = t.x + R; var gz: float = t.z
			C.clear(); F.clear(); KsHitFx._at.clear(); KsHitFx.count = 0
			if mode == "auto": P.exit(true)
			else: P.enter(t); P.auto_tick = false; P.res = 0.0
			if mode == "field": E.list.clear(); foe = null
			else: road(gx, gz)
			E.update(0.0166); pin()
			S._q.clear(); var heard := {}; var saw := 0; var struck := 0; var taken := 0
			for i in 300:
				pin(); E.update(0.0166); pin()
				if mode != "auto":
					# the crosshair on the foe (or on the field in front of him)
					var cam := root.get_camera_3d(); var q := Vector3(gx, W.ground_y(gx, gz) + (KsU.center(foe) if foe else 0.0), gz)
					if cam:
						var d := (q - cam.global_position).normalized(); var f := -cam.global_basis.z
						P.yaw += angle_difference(atan2(f.x, f.z), atan2(d.x, d.z)); P.pitch += asin(d.y) - asin(f.y)
					P.fake_input = {"lmb": i > 20, "rmb": false, "dx": 0.0, "dy": 0.0}; P.update(0.0166, 0.0166)
				t.update(0.0166)
				C.update(0.0166)
				if foe and foe.hp < 1e9: struck += 1
				for it in S._q:
					var o: Dictionary = it.o
					if o.has("x") and Vector2(o.x - t.x, o.z - t.z).length() > 4.0: heard[it.name] = heard.get(it.name, 0) + 1
				S._q.clear()
				if i % 12 == 0: OS.delay_msec(1)
				F.update(0.0166)
				if shots != "":
					if KsHitFx.count > 0 and taken < 3:
						saw += 1
						if saw in [2, 7, 22]:
							taken += 1; RenderingServer.render_loop_enabled = true
							for v in 2:   # from inside, and close to where it lands
								var was := root.get_camera_3d()
								if v == 1: close.look_at_from_position(Vector3(gx + 1.5, W.ground_y(gx, gz) + 2.6, gz + 6.5), Vector3(gx, W.ground_y(gx, gz) + 0.8, gz)); close.current = true
								await process_frame; await process_frame
								root.get_texture().get_image().save_jpg(shots.path_join("%s_%s_%s%d.jpg" % [id, mode, "ab"[v], taken]), 0.9)
								if was: was.current = true
							RenderingServer.render_loop_enabled = false
					if taken >= 3: break
			var ok: bool = heard.size() > 0 and (KsHitFx.count > 0 or kind in ["zone", "sky"]) and (mode == "field" or struck > 0 or (id == "shouten" and mode == "hand"))   # (its rockets arc over a foe who stands still)
			print("  %-14s %-5s %s struck %3d, effects %3d, heard %s" % [id, mode, "ok  " if ok else "FAIL", struck, KsHitFx.count, heard])
			if not ok: bad.append(id + ":" + mode)
		P.fake_input = null
	P.exit(true)
	print("HIT FX %s: %d towers, silent or unseen: %s" % ["PASS" if bad.is_empty() and n > 0 else "FAIL", n, bad])
	quit(1 if bad.size() else 0)
