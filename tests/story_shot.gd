extends SceneTree
## Pictures or a film of the opening story (scripts/game/story.gd), without the title in front of it.
##   xvfb-run -a godot --rendering-driver vulkan --path . --script tests/story_shot.gd -- --shots=wind:4,turn:8 --out=/tmp/st [--size=1280x720]
##   ... -- --fps=2 [--from=fall --to=bell] --out=/tmp/st       numbered frames, log.txt says which shot and second each one is
##   ... --write-movie /tmp/st.avi --resolution 640x360 --fixed-fps 30 --script tests/story_shot.gd -- --film [--from=.. --to=..]    with its sound
var A := {}

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args(): A[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	var wh := str(A.get("size", "960x540")).split("x"); root.size = Vector2i(int(wh[0]), int(wh[1]))
	var out := str(A.get("out", "shots/story")); DirAccess.make_dir_recursive_absolute(out)
	var S = root.get_node("Save"); S.settings().quality = "high"; S.data.story = {"intro": 0}
	var main := Node3D.new(); root.add_child(main); current_scene = main
	var cam := Camera3D.new(); main.add_child(cam)
	var G = root.get_node("Game")
	G.scene = main; G.camera = root.get_node("Cam").attach(cam); G._take_sim(); root.get_node("Enemies").attach(main)
	G.start_battle(0, null)
	var st = G.story; st.auto_input = true
	var ids: Array = st.SHOTS.map(func(q): return q[0])
	var from := ids.find(str(A.get("from", "wind"))); var to := ids.find(str(A.get("to", "stand")))
	if A.has("film"):
		while st.on and st.shot <= to:
			if st.shot >= 0 and st.shot < from: st._once.len = 0.0
			await process_frame
		if A.get("to", "stand") == "stand": for i in 60: await process_frame
		quit(); return
	G.process_mode = Node.PROCESS_MODE_DISABLED   # stepped by hand from here
	root.get_node("Cam").process_mode = Node.PROCESS_MODE_DISABLED
	var fps := float(A.get("fps", 0)); var acc := 0.0; var n := 0; var lg := PackedStringArray()
	var want: Array = Array(str(A.get("shots", "")).split(",", false))
	while st.on:
		st.update(1.0 / 30.0)
		for tw in get_processed_tweens(): tw.custom_step(1.0 / 30.0)
		if st.shot < 0: OS.delay_msec(5); continue
		if not st.on: break
		var id: String = ids[st.shot]; var take := false; var nm := "%04d" % n
		if fps > 0.0:
			if st.shot < from: st._once.len = 0.0; continue
			if st.shot > to: break
			acc += 1.0 / 30.0
			if acc + 1e-4 >= 1.0 / fps: acc -= 1.0 / fps; take = true
		else:
			if want.is_empty(): break
			var w: String = want[0]
			if ids.find(w.get_slice(":", 0)) > st.shot: st._once.len = 0.0; continue
			if st.tt >= float(w.get_slice(":", 1)): take = true; nm = w.replace(":", "_"); want.pop_front()
		if not take: continue
		G.cine._bars_k = 1.0; G.cine._bars_apply()
		await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw   # (drawing runs on its own thread, a frame behind)
		root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, nm], 0.9); lg.append("%s %s %.2f %.2f" % [nm, id, st.tt, st.t]); n += 1
	FileAccess.open(out + "/log.txt", FileAccess.WRITE).store_string("\n".join(lg))
	print("STORY %d pictures in %s" % [n, out]); quit()
