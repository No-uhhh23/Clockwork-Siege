extends SceneTree
## The first burning towers built in the middle of a wave: shaders compiled while drawing (must be 0) and each build's own time; then the castle ward's
## four looks (/tmp/ward.png).  xvfb-run -a godot --rendering-driver vulkan --audio-driver Dummy --path . --script tests/first_fire_test.gd [-- --noward]   (about 3 min in the cloud)
var last := 0
func p() -> int: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
func ps() -> int: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION)
func _init() -> void:
	await process_frame
	root.size = Vector2i(240, 150)
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var S: Node = root.get_node("Save"); var W: Node = root.get_node("World")
	S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false
	G.start_battle(8, null); print("FF started ", Time.get_ticks_msec())
	var n := 0
	while n < 60 or (not G.warm.drawn() and n < 200):
		await process_frame; n += 1
		if n % 50 == 0: print("FF ..", n, " ", Time.get_ticks_msec())
	print("FF warm drawn ", G.warm.drawn(), " after ", n)
	B.next_wave = root.get_node("Waves").make(B.map_idx, 3); B.start_wave()
	for i in 8: await process_frame
	G.paused = true
	var cam := Camera3D.new(); root.add_child(cam); cam.far = 900; cam.fov = 60
	var dev: Object = load("res://scripts/game/dev_mode.gd").new()
	if dev.get_script() != null and dev is Node: root.add_child(dev)
	var k := 0
	for form in ["yagura", "kaen", "bohiya", "tane", "kagutsuchi", "tetsuhau"]:
		var pl: Variant = W.plots[k]; k += 1
		cam.look_at_from_position(Vector3(pl.x + 9, pl.y + 9, pl.z + 9), Vector3(pl.x, pl.y + 3, pl.z)); cam.current = true
		for i in 3: await process_frame
		var a := p(); var b := ps(); var t := Time.get_ticks_usec()
		var tw: Variant = dev.build(form, null, pl, true)
		var m := (Time.get_ticks_usec() - t) / 1000.0
		cam.current = true
		for i in 4: await process_frame
		print("FF build %s: %.1f ms, compiled while drawing %d (other %d) %s" % [form, m, p() - a, ps() - b, "" if tw != null else "NOT BUILT"])
	if OS.get_cmdline_user_args().has("--noward"): quit(); return
	var C: Node = root.get_node("Castle")
	root.size = Vector2i(800, 520)
	var r: float = C.outer_r()
	var sh := Image.create(1600, 1040, false, Image.FORMAT_RGB8); var i4 := 0
	for wl in [1, 4, 7, 10]:
		C.P.asc["ward"] = wl
		var a := p(); var t := Time.get_ticks_usec(); C.recalc(); C.rebuild(true)
		var m := (Time.get_ticks_usec() - t) / 1000.0
		cam.look_at_from_position(Vector3(r * 1.0 + 9, C.y + 6, r * 1.0 + 9), Vector3(0, C.y + 2, 0)); cam.current = true
		for i in 4: await process_frame
		print("FF ward %d: rebuild %.1f ms, compiled while drawing %d" % [wl, m, p() - a])
		var im := root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sh.blit_rect(im, Rect2i(0, 0, 800, 520), Vector2i(i4 % 2 * 800, i4 / 2 * 520)); i4 += 1
	sh.save_png("/tmp/ward.png"); print("FF saved"); quit()
