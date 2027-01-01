extends SceneTree
## The celebration after a realm's last boss (scripts/game/triumph.gd), filmed in the real game.
##   HOME=/tmp/h xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/triumph_film.gd -- --map=0 --stage=12 --every=30 --secs=16 --out=DIR [--weapon=bow] [--skip=5 (a key pressed then)]

func _init() -> void:
	var o := {"map": "0", "stage": "12", "every": "30", "secs": "16", "out": "shots/triumph", "weapon": "", "skip": "0", "from": "0", "size": "960x540", "lv": "30", "quality": "high"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame
	var sz: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(sz[0]), int(sz[1])); DirAccess.make_dir_recursive_absolute(o.out)
	root.get_node("Save").settings().quality = o.quality; root.get_node("Perf").apply_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain"); root.disable_3d = true
	for i in 5: await process_frame
	var S: Dictionary = root.get_node("Save").data; S.get_or_add("story", {}).intro = 99; S.unlocked = 12; S.capXp = 200000
	G.dev_enter(int(o.map)); for i in 30: await process_frame
	while G.has_method("_loading_up") and G._loading_up(): await process_frame
	root.get_node("Castle").castle_stage(int(o.stage), {"cannon": 2, "walls": 4, "stakes": 2, "gate": 1}, "gun")
	if o.has("only"):   # one kind of tower on every plot (barracks: their troops stand where he does)
		for pl in root.get_node("World").plots: G.dev.build(o.only, null, pl, true)
	G.dev.act("fill"); for i in 20: await process_frame
	if o.weapon != "": var A: Node = root.get_node("Arms"); A.S(); S.arms.got[o.weapon] = 1; S.arms.lv[o.weapon] = 30; A.set_main(o.weapon); A.sync()
	B.attract = false; B.wave = 49; B.state = "between"; B.between_t = 99.0; for i in 200: await process_frame
	if G.dev.panel: G.dev.close()
	B.spawners.clear(); root.get_node("Enemies").clear()
	B.wave = 50; B.victory()
	var t0 := Time.get_ticks_usec(); G.triumph.stand(); var t1 := Time.get_ticks_usec(); print("finding the place %.1f ms, %d towers" % [(t1 - t0) / 1000.0, root.get_node("Towers").list.size()])
	var n := int(float(o.secs) * 60.0); var k := int(o.every); var t := Time.get_ticks_msec(); var shots := 0
	for i in n:
		if float(o.skip) > 0.0 and i == int(float(o.skip) * 60.0):
			var e := InputEventKey.new(); e.keycode = KEY_E; e.physical_keycode = KEY_E; e.pressed = true; Input.parse_input_event(e)
		if i % k == 0 and i >= float(o.from) * 60.0:
			root.disable_3d = false; await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg("%s/%04d.jpg" % [o.out, i], 0.92); root.disable_3d = true; shots += 1
		else: await process_frame
	print("FILMED %d in %d ms, triumph %s t %.1f shown %s ui %s paused %s hour %.1f" % [shots, Time.get_ticks_msec() - t, G.triumph.on, G.triumph.t, G.triumph.shown, root.get_node("UI").mode, paused, root.get_node("World").day.hour]); quit()
