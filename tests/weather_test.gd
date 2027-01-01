extends SceneTree
## Weather (scripts/world/weather.gd): its fronts, that it comes and goes in a real battle without a jump, leaves the sky as it was, keeps clear of bosses, and costs next to nothing.
##   godot --headless --fixed-fps 60 --path . --script tests/weather_test.gd
var bad := 0
func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "BAD   ") + what); if not c: bad += 1
func fr(n: int) -> void:
	for i in n: await process_frame
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; await fr(5)
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var W: Node = root.get_node("World"); var UI: Node = root.get_node("UI"); var S: Node = root.get_node("Save"); S.data.story = {"intro": 99}; S.data.unlocked = 12
	for mi in 12:
		var on := range(1, 51).filter(func(w): return KsWeather.of_wave(mi, w, 50) > 0.0); ok(on.size() == 8 and not on.any(func(w): return w in [24, 25, 37, 38, 49, 50] or w < 10), "realm %d: %s" % [mi + 1, on])
	ok(KsWeather.of_wave(0, 14, 24) == 0.0, "none in a short battle")
	for mi in [0, 3, 10]:
		UI.start_battle(mi, null); for i in 400: if i < 20 or G._loading_up(): await process_frame
		var X: KsWeather = W.wx; var D: Variant = W.day; var at: int = range(1, 51).filter(func(w): return KsWeather.of_wave(mi, w, 50) == 1.0)[0]
		B.wave = at - 4; B.state = "wave"; await fr(60); D.show(D.of_wave(at, 50)); await fr(2); ok(X.k == 0.0 and D.gloom == 0.0, "clear before")
		var sky: ShaderMaterial = W.env.environment.sky.sky_material; var keys := ["c_top", "c_hor", "cloud_lit", "weather", "veil", "closed"]; B.wave = at; B.wave = at - 4; D.hour = -1.0; D._fresh = 1.0; await fr(3)
		var was := keys.map(func(q): return sky.get_shader_parameter(q)); var sun0: float = W.sun.light_energy; var fog0: float = W.env.environment.fog_depth_end
		D.held = true; D._fresh = 0.0; B.wave = at; var most := 0.0; var g0: float = D.gloom; var l0: float = W.sun.light_energy; X._bolt = 999.0
		for i in 1300:
			await process_frame; most = maxf(most, absf(W.sun.light_energy - l0) / sun0); l0 = W.sun.light_energy; X._bolt = 999.0
		ok(X.k == 1.0 and D.gloom > 0.4 and X._mi.visible and sky.get_shader_parameter("closed") > 0.8, "realm %d: it is here (drops %d, gloom %.2f)" % [mi + 1, X._mi.multimesh.visible_instance_count, D.gloom]); ok(most < 0.01, "no jump of the light: %.4f a frame at most" % most)
		var t1 := Time.get_ticks_usec(); for i in 50: D.show(D.hour)
		ok((Time.get_ticks_usec() - t1) / 50.0 < 700.0, "the sky drawn new: %.0f us" % ((Time.get_ticks_usec() - t1) / 50.0)); X._bolt = 0.01; if X.kind != "snow": X._bolt = -1.0; X.flash = 0.8; await fr(2); ok(W.sun.light_energy > l0 * 1.1 or X.kind == "snow", "lightning lights the land"); await fr(60); ok(absf(W.sun.light_energy - l0) < 0.001, "and it is over")
		X._bolt = 999.0; var t0 := Time.get_ticks_usec(); for i in 200: X.step(1.0 / 60.0, B)
		ok((Time.get_ticks_usec() - t0) / 200.0 < 400.0, "%.0f us a frame" % ((Time.get_ticks_usec() - t0) / 200.0))
		ok(X._bed == null or not X._bed.playing, "no steady noise once it is here"); paused = true; var k0: float = X.k; await fr(20); paused = false; ok(X.k == k0, "it waits in a pause")
		B.wave = at - 4; for i in 1300: await process_frame; X._bolt = 999.0
		ok(X.k == 0.0 and not X._mi.visible and keys.map(func(q): return sky.get_shader_parameter(q)) == was and is_equal_approx(W.sun.light_energy, sun0) and is_equal_approx(W.env.environment.fog_depth_end, fog0), "and the sky is as it was"); D.held = false
		B.wave = at; await fr(300); B.wave = 50; B.stats.wavesCleared = 50
	G.to_title(); await fr(30); ok(W.wx == null or W.wx.k == 0.0, "clear behind the title")
	print("WEATHER ", "PASS" if bad == 0 else "FAIL %d" % bad); quit(1 if bad else 0)
