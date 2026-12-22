extends SceneTree
## Pictures of every place a key prompt shows, in a real battle: First Steps card, plot / tower prompts, the leap tag in a tower,
## the tower and castle panels, a tip, the controls list.
## xvfb-run -a -s "-screen 0 3840x2160x24" godot --rendering-driver opengl3 --path . --script tests/prompt_shots.gd -- --out=shots/prompts [--size=3840x2160] [--only=plot,tower]
var out := "shots/prompts"
var only: PackedStringArray = []

func _init() -> void:
	await process_frame
	var size := Vector2i(1920, 1080)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--only="): only = a.substr(7).split(",")
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.get_slice("x", 1)))
	DirAccess.make_dir_recursive_absolute(out)
	root.size = size
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game"); var C: Node = root.get_node("Captain"); var H: Node = root.get_node("Hud")
	var U: Node = root.get_node("UI"); var P: Node = root.get_node("Possess"); var B: Node = root.get_node("Battle")
	for i in 600:   # the title first, or it comes up over the battle
		await process_frame
		if B.active and B.attract: break
	G.dev_enter(0)
	for i in 600:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	G.dev.close()
	print("battle at ", Time.get_ticks_msec())
	H.guide.l_begin()
	await _shot("lesson_drum")
	H.guide.ok_t = 0.0; H.guide._l_start(H.guide.castle_steps)
	await _shot("lesson_castle")
	H.guide.l_end(true)
	B.rights = 3
	var L: Array = root.get_node("World").plots.duplicate()
	L.sort_custom(func(a, b): return Vector2(a.x, a.z).length() < Vector2(b.x, b.z).length())
	for pl in L.slice(0, 3): pl.open = true
	var near: Dictionary = L[0]
	_stand(C, near.x, near.z)
	await _shot("plot")
	var t: Variant = G.raise_tower(L[0], "yagura", true)
	var t2: Variant = G.raise_tower(L[1], "yagura", true)
	U.tw.snooze[t] = 1e9; U.tw.snooze[t2] = 1e9
	root.get_node("Loot").gold = 640
	_stand(C, near.x, near.z)
	await _shot("tower")
	H.guide.show_tip(H.guide.tips.filter(func(q): return q.id == "climb")[0]); H.guide.set_process(false)
	await _shot("tip")
	C.request_tower(t, {"player": true})
	for i in 200:
		await process_frame
		if P.active == t: break
	P.res = 100
	await _frames(30)
	_aim(P, t, t2)
	await _shot("leap")
	P.exit("foot")
	await _frames(6)
	C.leap_castle(null, false)
	await _frames(30)
	H.guide.ok_t = 0.0; H.guide._l_start(H.guide.castle_steps); H.guide.l_i = 1; H.guide.l_show()
	await _shot("castle_panel")
	H.guide.l_end(true)
	t.dur = t.dur_max * 0.6; H.select(t)
	await _shot("tower_panel")
	H.select(null)
	U.controls()
	await _shot("controls")
	U.clear(); U.openInventory()
	await _shot("upgrades")
	quit()

func _stand(C: Node, x: float, z: float) -> void:
	var d := Vector2(x, z).normalized()
	C.x = x + d.x * 3.6; C.z = z + d.y * 3.6; C.cam_yaw = atan2(-d.x, -d.y); C.yaw = C.cam_yaw

func _aim(P: Node, a: Variant, b: Variant) -> void:
	P.yaw = atan2(b.x - a.x, b.z - a.z); P.pitch = -0.02

func _frames(n: int) -> void: for i in n: await process_frame

func _shot(n: String) -> void:
	if only.size() and not only.has(n): await _frames(3); return
	RenderingServer.render_loop_enabled = false   # the software renderer draws only the frames that are saved
	await _frames(12)
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png")); print("SHOT ", n, " ", Time.get_ticks_msec())
	await process_frame   # frame_post_draw comes on the render thread: the next step belongs on the main one
