extends SceneTree
## What a friend sees: messages recorded from a real pair (T=coop_show_test tools/net/coop.sh DIR --rec=/tmp/rec.bin) played into one drawn game.
##   xvfb-run -a godot --rendering-driver vulkan --fixed-fps 60 --path . --script tests/coop_show_film.gd -- --rec=/tmp/rec.bin --out=DIR [--part=blows|storm|hammer|shot] [--every=12] [--from=0] [--to=7] [--dist=13]
func _init() -> void:
	var o := {"rec": "", "out": "", "part": "storm", "every": "12", "from": "0", "to": "7", "dist": "13", "size": "1280x720", "side": "1.1", "foes": "24", "turn": "0.3"}
	for a in OS.get_cmdline_user_args(): var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if o.out != "": DirAccess.make_dir_recursive_absolute(o.out)
	await process_frame
	var wh: PackedStringArray = o.size.split("x"); root.size = Vector2i(int(wh[0]), int(wh[1])); root.disable_3d = true
	var S := root.get_node("Save"); S.data.story = {"intro": 99}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = false
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var E := root.get_node("Enemies"); var B := root.get_node("Battle"); S.data.story = {"intro": 99}
	G.start_battle(0)
	for i in 20: await process_frame
	C.player_input = false; root.get_node("Perf").tier = "high"
	var R: Array = FileAccess.open(str(o.rec), FileAccess.READ).get_var(); var K = load("res://scripts/net/show.gd"); var M = load("res://scripts/net/mate.gd").new()
	var want := {"storm": K.CALL, "blows": K.ZAP, "hammer": K.SLAM, "shot": K.SHOT}; var t0 := 0.0
	for r in R:
		if t0 == 0.0 and r[1] == "fx": for m in r[2]: if t0 == 0.0 and m[0] == want[o.part]: t0 = r[0] - {"storm": 0.6, "blows": 0.5, "hammer": 2.4, "shot": 0.5}[o.part]
	var ms := []; var i0 := 0; var look := ""
	while R[i0][0] < t0 - 0.4:
		if R[i0][1] == "look": look = R[i0][2]
		i0 += 1
	M.set_look(look, G.scene); var t := t0 - 0.4; var fr := 0; var pic := 0; var placed := false
	while t < t0 + float(o.to):
		while i0 < R.size() and R[i0][0] <= t:
			var r: Array = R[i0]; i0 += 1
			match r[1]:
				"pose": M.take(r[2])
				"look": M.set_look(r[2], G.scene)
				"fx": M.show.take(r[2], M.now())
		if not placed and M.x != 0.0 and t >= t0 + (0.42 if o.part == "blows" else 0.0):
			placed = true; var a := float(o.side); C.x = M.x + sin(a) * float(o.dist); C.z = M.z + cos(a) * float(o.dist); C.y = C.ground_y(C.x, C.z); C.cam_yaw = a + PI + float(o.turn); C.yaw = a + PI; C.cam_pitch = -0.02
			var P = B.paths[0]; var s: float = P.nearest(M.x, M.z).s
			for i in int(o.foes): var e = E.spawn(["hitsuji", "inu", "kohitsuji"][i % 3], P, s + randf_range(-7, 7), randf_range(-2, 2), {"grown": true}); if e: e.stun_t = 99.0
		C.iframe_t = 1.0; C.hp = C.hp_max; B.between_t = 999.0
		var u := Time.get_ticks_usec(); M.draw(1.0 / 60.0); ms.append((Time.get_ticks_usec() - u) / 1000.0); if ms[-1] > 4.0: print("  slow %.1f ms at %.2f s, drawn so far %s" % [ms[-1], t - t0, M.show.seen])
		var shoot: bool = o.out != "" and fr % int(o.every) == 0 and t - t0 >= float(o.from); root.disable_3d = not shoot
		await process_frame
		if shoot: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_jpg(str(o.out).path_join("%04d.jpg" % pic), 0.92); pic += 1
		t += 1.0 / 60.0; fr += 1
	ms.sort(); print("his drawing here, ms a frame: median %.2f p99 %.2f worst %.2f" % [ms[ms.size() / 2], ms[int(ms.size() * 0.99)], ms[-1]])
	print("FILM ", pic, " pictures, drawn ", M.show.seen); quit()
