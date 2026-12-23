extends SceneTree
## Every tower form and vow that shoots, at the moment it FIRES and at the ground it leaves behind: heard at the tower, seen at the muzzle, damage dealt, and a mark
## left in the field where its shots land; by itself and by hand.
##   godot --headless --path . --script tests/muzzle_test.gd [-- --only=tane,oyumi] [--part=0/4]     (four side by side: about 20 s; MUZZLE PASS / FAIL)
## Pictures: xvfb-run -a godot --rendering-driver vulkan --path . --script tests/muzzle_test.gd -- --shots=/tmp/shots [--forms]
##   <id>_side.jpg / _late.jpg = beside the muzzle 2 and 9 frames after a shot, <id>_in.jpg = from inside, <id>_ground.jpg = the field where it hit, the foe taken away
##   (--views=side,late,in,ground picks some; --size=1920x1080 --full = as many particles as a fast PC)
var E: Node; var C: Node; var W: Node; var P: Node; var S: Node; var F: Node; var G: Node; var TW: Node; var Gr: Node
var foe: Variant = null
var fired := 0

func road(x: float, z: float) -> void:
	E.list.clear(); foe = null
	var q := Vector2(x, z); var u := Vector2(0, 10)
	var r = load("res://scripts/enemies/game_path.gd").new(PackedVector2Array([q - u, q, q + u])); r.ground = true
	foe = E.spawn("inu", r, 10.0, 0.0); foe.gait = foe.gait.duplicate(); foe.gait.weave = 0.0; foe.max_hp = 1e9; foe.hp = 1e9
func pin() -> void:
	if foe == null: return
	foe.s = 10.0; foe.stun_t = 9.0; foe.kb_v = 0.0; foe.plates = 0.0; foe.max_hp = 1e9; foe.smoke = false

func marks(x: float, z: float, r: float) -> int:
	var c := 0
	for i in Gr.n: if Gr.buf[i * 16 + 3] > 0.0 and Vector2(Gr.buf[i * 16] - x, Gr.buf[i * 16 + 2] - z).length() < r: c += 1
	return c

func shot(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	await process_frame; await process_frame
	root.get_texture().get_image().save_jpg(path, 0.9)
	RenderingServer.render_loop_enabled = false

func _init() -> void:
	var only: Array = []; var part := [0, 1]; var shots := ""; var forms := false; var views := ["side", "late", "in", "ground"]; var size := Vector2i(640, 360); var full := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--part="): part = [int(a.substr(7).get_slice("/", 0)), int(a.substr(7).get_slice("/", 1))]
		if a.begins_with("--shots="): shots = a.substr(8)
		if a.begins_with("--views="): views = Array(a.substr(8).split(","))
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.substr(7).get_slice("x", 1)))
		if a == "--forms": forms = true
		if a == "--full": full = true
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	G = root.get_node("Game"); P = root.get_node("Possess"); W = root.get_node("World"); C = root.get_node("Combat"); Gr = root.get_node("Ground")
	TW = root.get_node("Towers"); E = root.get_node("Enemies"); S = root.get_node("Sfx"); F = root.get_node("FX")
	var D := root.get_node("KsData")
	root.get_node("Bus").on("towerFire", func(_a = null, _b = null, _c = null): fired += 1)
	for i in 10: await process_frame
	var Sv: Node = root.get_node("Save"); Sv.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}; Sv.settings().hints = false; Sv.settings().tips = false
	if shots == "": Sv.settings().quality = "high"; root.get_node("Perf").apply_settings()   # (Lite skips a third of the marks)
	G.dev_enter(0)
	for i in 10: await process_frame
	if G.story.on: G.story.finish()
	if full: F.k = 1.0
	F.manual = true; G.set_physics_process(false); G.set_process(false); S.set_process(false)
	root.get_node("Castle").process_mode = Node.PROCESS_MODE_DISABLED
	var close := Camera3D.new(); root.add_child(close); close.fov = 50
	for nm in ["Captain", "Cam"]: root.get_node(nm).process_mode = Node.PROCESS_MODE_DISABLED
	if shots != "":
		for l in root.find_children("*", "CanvasLayer", true, false): if l.layer >= 0 and not l.is_ancestor_of(F) and str(l.get_path()).find("FX") < 0: l.visible = false
		root.size = size; RenderingServer.render_loop_enabled = false; DirAccess.make_dir_recursive_absolute(shots)
	var T: Dictionary = D.table("towers"); var V: Dictionary = D.table("vows"); var pl = W.plots[0]; var bad: Array = []; var n := 0; var ix := -1
	for id in T.keys() + ([] if forms else V.keys()):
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
		n += 1
		for mode in ["auto", "hand"]:
			if shots != "" and mode == "auto": continue
			var R: float = minf(t.range_() * 0.6, 14.0); var gx: float = t.x + R; var gz: float = t.z
			C.clear(); F.clear(); Gr.clear(); KsHitFx._at.clear()
			if mode == "auto": P.exit(true)
			else: P.enter(t); P.auto_tick = false; P.res = 0.0
			road(gx, gz); E.update(0.0166); pin()
			S._q.clear(); var heard := {}; var struck := 0; var lit := -1; var flash := 0; var t_shot := 0
			fired = 0
			for i in 300:
				KsMuzzle.count = 0; pin()
				if foe: foe.set_meta("fx_t", -9.0)   # (FX.impact's 0.07 s is real time; the test runs far faster)
				E.update(0.0166); pin()
				if mode == "hand":
					var cam := root.get_camera_3d(); var q := Vector3(gx, W.ground_y(gx, gz) + (KsU.center(foe) if foe else 0.0), gz)
					if cam:
						var d := (q - cam.global_position).normalized(); var f := -cam.global_basis.z
						P.yaw += angle_difference(atan2(f.x, f.z), atan2(d.x, d.z)); P.pitch += asin(d.y) - asin(f.y)
					P.fake_input = {"lmb": i > 20, "rmb": false, "dx": 0.0, "dy": 0.0}; P.update(0.0166, 0.0166)
				S._now += 0.0166
				t.update(0.0166); C.update(0.0166)
				flash += KsMuzzle.count
				if foe and foe.hp < 1e9: struck += 1; foe.hp = 1e9
				for it in S._q:
					var o: Dictionary = it.o
					if (o.get("possessed", false) and not o.has("x")) or (o.has("x") and Vector2(o.x - t.x, o.z - t.z).length() < 4.0): heard[it.name] = heard.get(it.name, 0) + 1
				for v in S._rip: heard["(roar)"] = 1   # a fast gun's shots run together into one
				S._q.clear()
				if KsMuzzle.count > 0 and i > 60 and lit < 0: lit = i
				if i % 12 == 0: OS.delay_msec(1)
				F.update(0.0166)
				if shots != "" and lit > 0 and i - lit in [2, 9]:
					var was := root.get_camera_3d(); var mz := Vector3(t.muzzle_x, t.muzzle_y, t.muzzle_z); var nm := "side" if i - lit == 2 else "late"
					if nm == "side" and "in" in views: await shot(shots.path_join("%s_in.jpg" % id))
					if nm in views:
						close.look_at_from_position(mz + Vector3(3.4, 0.9, 4.6), mz + Vector3(0.7, 0.0, 0)); close.current = true
						await shot(shots.path_join("%s_%s.jpg" % [id, nm])); was.current = true
				if shots != "" and lit > 0 and i - lit > 9 and not "ground" in views: break
			if shots != "" and "ground" in views:
				E.list.clear(); foe = null; E.update(0.0166)
				for i in 30: F.update(0.0166)
				var was := root.get_camera_3d(); var c := Vector3(gx, W.ground_y(gx, gz), gz)
				close.look_at_from_position(c + Vector3(-1.5, 5.5, 6.5), c); close.current = true
				await shot(shots.path_join("%s_ground.jpg" % id)); was.current = true
			var mk := marks(gx, gz, 6.0)
			var why := ""
			if heard.is_empty(): why += " SILENT"
			if flash == 0: why += " NO-FLASH"
			if mk == 0 and kind != "hook": why += " NO-MARK"
			if struck == 0 and not (id == "shouten" and mode == "hand"): why += " NO-DAMAGE"
			print("  %-14s %-7s %-4s %s shots %3d flash %3d struck %3d marks %3d heard %s%s" % [id, kind, mode, "ok  " if why == "" else "FAIL", fired, flash, struck, mk, heard, why])
			if why != "": bad.append(id + ":" + mode + why)
		P.fake_input = null
	P.exit(true)
	print("MUZZLE %s: %d towers, lacking: %s" % ["PASS" if bad.is_empty() and n > 0 else "FAIL", n, bad])
	quit(1 if bad.size() else 0)
