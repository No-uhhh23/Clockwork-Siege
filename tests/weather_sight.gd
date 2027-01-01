extends SceneTree
## How well foes are seen in bad weather and late light: the same moment with and without the front, with and without the foes; how far their pixels stand out from the land.
##   HOME=/tmp/h xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/weather_sight.gd -- --maps=0,3 --out=DIR
func _init() -> void:
	var o := {"maps": "0", "out": "shots/sight", "quality": "high"}
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); if kv.size() == 2: o[kv[0]] = kv[1]
	await process_frame; root.size = Vector2i(960, 540); DirAccess.make_dir_recursive_absolute(o.out)
	root.get_node("Save").settings().quality = o.quality; root.get_node("Perf").apply_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.disable_3d = true
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain"); var W: Node = root.get_node("World"); var E: Node = root.get_node("Enemies"); var UI: Node = root.get_node("UI"); var Hud: Node = root.get_node("Hud")
	for i in 5: await process_frame
	var S: Dictionary = root.get_node("Save").data; S.get_or_add("story", {}).intro = 99; S.unlocked = 12; root.get_node("Save").settings().intros = false
	for m in o.maps.split(","):
		var mi := int(m); UI.start_battle(mi, null); for i in 400: if i < 20 or G._loading_up(): await process_frame
		var wv: int = range(1, 51).filter(func(w): return KsWeather.of_wave(mi, w, 50) == 1.0).back()   # the front's latest hour
		B.wave = wv; B.state = "wave"; for i in 50: E.spawn("kohitsuji", B.paths[0], B.paths[0].L * 0.5 + i * 0.6, ((i % 5) - 2) * 1.1, {"hp_mul": 6.0})
		for i in 20: await process_frame
		var f: Object = E.list[40]; var d := Vector2(-f.x, -f.z).normalized(); C.x = f.x + d.x * 14.0; C.z = f.z + d.y * 14.0; C.y = C.floor_at(C.x, C.z); C.cam_yaw = atan2(-d.x, -d.y); C.yaw = C.cam_yaw; G.resume_control()
		W.wx._bolt = 999.0; W.wx.force = 1.0; W.wx.k = 1.0; W.day.hour = W.day.of_wave(wv, 50); for i in 30: await process_frame; W.wx._bolt = 999.0
		Hud.show_hud(false); paused = true; var got := {}
		for st in ["clear", "storm"]:
			W.wx.force = 1.0 if st == "storm" else 0.0; W.wx.k = W.wx.force; W.wx._bolt = 999.0; for i in 3: W.wx.step(1.0, B); W.day.step(0.016, B) if W.day.has_method("step") else null
			for who in [true, false]:
				E.root3d.visible = who
				root.disable_3d = false; for i in 3: await process_frame
				await RenderingServer.frame_post_draw; var im: Image = root.get_texture().get_image(); root.disable_3d = true; got[st + str(who)] = im
				if who: im.save_jpg("%s/%02d_%s.jpg" % [o.out, mi + 1, st], 0.9)
		var res := {"clear": [0.0, 0.0], "storm": [0.0, 0.0]}; var n := 0
		for y in range(0, 540, 2): for x in range(0, 960, 2):
			var a: Color = got.cleartrue.get_pixel(x, y); var b: Color = got.clearfalse.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.12: continue
			n += 1
			for st in res:
				var p: Color = got[st + "true"].get_pixel(x, y); var q: Color = got[st + "false"].get_pixel(x, y)
				res[st][0] += Vector3(p.r - q.r, p.g - q.g, p.b - q.b).length(); res[st][1] += q.get_luminance()
		print("SIGHT realm %d wave %d hour %.0f  pixels %d  contrast clear %.3f storm %.3f (%.0f%%)  land light %.2f -> %.2f" % [mi + 1, wv, W.day.hour, n, res.clear[0] / n, res.storm[0] / n, 100.0 * res.storm[0] / res.clear[0], res.clear[1] / n, res.storm[1] / n])
		paused = false; E.root3d.visible = true; E.clear(); await process_frame
	quit()
