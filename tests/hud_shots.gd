extends SceneTree
## Pictures of the battle screen in a real battle: prompt, wave banner, foes' bars, a giant and its bar, low health, inside a tower,
## the castle panel, a menu over it all.
## xvfb-run -a -s "-screen 0 3840x2160x24" godot --rendering-driver vulkan --path . --script tests/hud_shots.gd -- --out=shots/hud [--size=1280x720] [--only=foot,wave] [--realm=0]
var out := "shots/hud"
var only: PackedStringArray = []

func _frames(n: int) -> void: for i in n: await process_frame
func _secs(s: float) -> void:
	var G: Node = root.get_node("Game"); var t0: float = G.sim_t; var w0 := Time.get_ticks_msec()
	while G.sim_t < t0 + s and Time.get_ticks_msec() < w0 + 25000: await process_frame
func _shot(n: String) -> void:
	if only.size() and not only.has(n): return
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw; await process_frame
	RenderingServer.render_loop_enabled = false
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, n], 0.93); print("shot ", n)
func want(n: String) -> bool: return only.is_empty() or only.has(n)

func _init() -> void:
	await process_frame
	var size := Vector2i(1920, 1080); var realm := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--only="): only = a.substr(7).split(",")
		if a.begins_with("--realm="): realm = int(a.substr(8))
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.get_slice("x", 1)))
	DirAccess.make_dir_recursive_absolute(out)
	root.size = size
	RenderingServer.render_loop_enabled = false   # only the pictures are drawn
	var S: Node = root.get_node("Save"); S.data.story = {"intro": 99}; S.settings().quality = "medium"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game"); var C: Node = root.get_node("Captain"); var H: Node = root.get_node("Hud")
	var U: Node = root.get_node("UI"); var P: Node = root.get_node("Possess"); var B: Node = root.get_node("Battle"); var T: Node = root.get_node("Towers")
	var E: Node = root.get_node("Enemies")
	for i in 1500:
		await process_frame
		if B.active and B.attract: break
	G.dev_enter(realm)
	for i in 1500:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	var D: Node = G.dev
	D.close()
	if H.guide.l_active: H.guide.l_end(true)
	await _shot("start")
	D.act("fill"); D.close()
	await _secs(1.5)
	var tw: Object = T.list[2]
	_stand(C, tw)
	await _secs(0.6)
	await _shot("foot")
	if want("wave"): H.banner.callv(H._wave_words(12, {"surge": true})); await _secs(0.5); await _shot("wave")
	if want("announce"): H.banner("", "THE GIANTS WALK", "Giants break walls · keep clear of the red rings", "boss"); await _secs(0.5); await _shot("announce"); await _secs(2.0)
	D.opts.god = true
	if want("fight"):
		D.spawn_n = 6
		for id in E.defs.keys().slice(0, 4): D.spawn(id)
		await _secs(0.8)
		for f in E.list: f.hurt_t = f.age; f.hp = f.max_hp * randf_range(0.2, 1.0)
		D.opts.god = false; C.hp = C.hp_max * 0.22; B.gate = B.gate_max * 0.3; B.hearts = 2
		H.vitals.rows.you.ghost = 0.6
		await _shot("fight")
		D.opts.god = true; C.hp = C.hp_max; B.gate = B.gate_max * 0.8
	if want("giant"):
		D.spawn("kagebo")
		await _secs(3.0); await _shot("giant_intro")
		H.intro.finish()
		await _secs(3.5)
		for f in E.list: if f.boss: f.hp = f.max_hp * 0.55
		await _frames(4)
		await _shot("giant")
		var d: RefCounted = root.get_node("Game").dares   # with a dare under its bar, open and then won
		d.id = d.DARES.keys()[0]; d.need = 12; d.have = 5; d.pay = 40; d.done = false; B.state = "wave"
		for i in 4: H.dare.update(0.02, true); await process_frame
		await _shot("dare"); d.done = true; H.dare.update(0.02, true); await _shot("dare_won"); d.id = ""
	if want("break"):   # between waves: the drum, the coming foes, the auto-skip switch
		B.wave = 4; B.next_wave = root.get_node("Waves").make(0, 5)
		B.state = "between"; B.between_t = 30.0; B.between_max = 40.0
		await _frames(30); await _shot("break"); B.state = "prep"
	if want("tower"):
		C.request_tower(tw, {"player": true})
		await _secs(4.0); await _shot("tower")
		P.exit("foot"); await _secs(1.0)
	var CS: Node = root.get_node("Castle"); var n := 0
	for k in CS.CBUFF: CS.P.buffs[k] = 2 + n % 5; n += 1; if n > 5: break
	for k in CS.ASC: CS.P.asc[k] = 1; n += 1; if n > 12: break
	if CS.has_method("recalc"): CS.recalc()
	C.leap_castle(null, false)
	await _secs(3.0); await _shot("castle")
	U.openWeapons(); await _frames(20); await _shot("menu"); U.clear()
	U.open_pause(); await _frames(20); await _shot("pause")
	quit()

func _stand(C: Node, t: Object) -> void:
	var d := Vector2(t.x, t.z).normalized() * -5.0
	C.x = t.x + d.x; C.z = t.z + d.y
	if "cam_yaw" in C: C.cam_yaw = atan2(-d.x, -d.y)

