extends SceneTree
## The whole loop through the real main scene (brief 11): boot -> title with its attract battle -> start realm 1 -> captain on foot
## outside the gate -> build a tower -> evolve it -> game speed x3 -> call a wave -> victory screen -> results -> title again;
## then Continue from an autosave (SAVE.run). Prints GAME PASS / FAIL.
## Run: godot --headless --path . --script tests/game_test.gd

var fails := []

func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails.append(what)

func frames(n: int) -> void:
	for i in n: await process_frame

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	await frames(5)
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var C: Node = root.get_node("Captain")
	var UI: Node = root.get_node("UI"); var TW: Node = root.get_node("Towers"); var W: Node = root.get_node("World")
	var S: Node = root.get_node("Save")
	S.data.run = null
	check(G.state == "title", "boots to the title (state %s)" % G.state)
	check(B.active and B.attract, "an attract battle plays behind the title")
	check(TW.list.size() > 0 and TW.list.all(func(t): return t.level >= 2), "attract towers raised and evolved (%d)" % TW.list.size())
	check(UI.mode == "title", "title menu up (UI mode %s)" % UI.mode)
	var cam_a: Vector3 = G.camera.position
	await frames(30)
	check(G.camera.position.distance_to(cam_a) > 0.01, "the title camera orbits")
	# ---- campaign -> battle
	S.data.story = {"intro": 0}
	UI.start_battle(0, null)
	await frames(3)
	check(G.state == "battle" and B.active and not B.attract, "realm 1 starts (Battle %s)" % B.state)
	# ---- the opening story, once
	check(G.story.on, "the opening story plays on the first battle")
	var hold0: float = G.sim_t
	var env: Environment = W.env.environment; var sky: ShaderMaterial = env.sky.sky_material
	var lamps0 := [-1, -1]; var seen := {}; var ST = G.story
	ST.auto_input = true
	while ST.shot < 0 and ST.on: await frames(1)
	var look0 := [ST.S._env0.fog_depth_end, ST.S._sun0.light_energy, ST.S._sky0.c_top]
	var burn := func() -> int: return ST.S.lamps.filter(func(L): return L.get("home") and L.want > 0.5).size()
	for i in 6000:   # the whole of it, nobody at the mouse, stepped by hand
		if not ST.on: break
		var id: String = ST.SHOTS[ST.shot][0]; seen[id] = true
		if id == "valley": lamps0[0] = burn.call()
		if id == "fall": lamps0[1] = burn.call()
		ST.update(1.0 / 30.0)
		if i % 60 == 0: await frames(1)
	check(seen.size() == ST.SHOTS.size() and not ST.on, "the story plays to its end by itself (%d of %d scenes)" % [seen.size(), ST.SHOTS.size()])
	check(lamps0 == [ST.LAMPS, ST.LEFT], "forty-one lanterns are lit, nine are left (%s)" % str(lamps0))
	check(G.sim_t == hold0, "time is held during the story")
	await frames(3)
	check(S.data.story.intro == ST.VER and root.get_node("Enemies").count == 0 and G.find_children("*", "KsStorySet", true, false).is_empty(), "it is remembered, and its people are gone")
	var top1: Vector3 = sky.get_shader_parameter("c_top"); var e1: float = W.sun.light_energy; W.day.show(1.0)
	check(env.fog_depth_end == look0[0] and not W.day.held and is_equal_approx(W.sun.light_energy, e1) and top1.distance_to(sky.get_shader_parameter("c_top")) < 1e-4, "the first morning's light is there (scripts/world/daylight.gd)")
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Score")), "the battle's music may play again")
	check(C.rig != null and C.ctl, "the captain is on foot and in control")
	check(Vector2(C.x, C.z).length() > 5, "he stands outside the gate (r %.1f)" % Vector2(C.x, C.z).length())
	check(root.get_node("Hud").built, "the HUD is built")
	check(TW.list.is_empty(), "no towers carried over from the title")
	# ---- build: a right earned, the build cards, pick the Spirit Shrine
	check(W.plots.all(func(p): return not p.open), "a real battle starts with every plot shut (V6.2)")
	B.grant_rights(1)
	check(W.plots.all(func(p): return p.open), "a build right opens every empty plot")
	var pl: Dictionary = W.plots.filter(func(p): return p.open)[0]
	G.offer_build(pl)
	check(UI.mode == "choice", "the build cards open on an empty plot")
	UI._choice_pick.call(1)
	check(pl.tower != null and pl.tower.form == "onmyo", "the picked tower stands on the plot")
	check(B.rights == 0, "the build right is spent")
	# ---- evolve via the upgrade cards
	var t: Tower = pl.tower
	t.add_kills(1e6)
	G.offer_upgrade(t)
	check(UI.mode == "choice", "the upgrade cards open")
	UI._choice_pick.call(0)
	check(t.level == 2, "the tower evolved (level %d, %s)" % [t.level, t.form])
	t.kp = 0.0   # else UI's evolve watcher raises the next cards at once (and time stops)
	# ---- speed and the fixed step
	G.speed = 3
	check(Engine.time_scale == 3.0 and Engine.physics_ticks_per_second >= 60, "x3 speed (time_scale %.0f, %d ticks/s)" % [Engine.time_scale, Engine.physics_ticks_per_second])
	G.speed = 1
	check(G.up_hold and not G._running(), "time stands still while the tower rebuilds itself")
	for i in 600:   # (real time: 1.1 s of holding, 3 s at most)
		if not G.up_hold: break
		await frames(1)
	check(not G.up_hold, "and goes on again")
	var st0: float = G.sim_t
	B.call_wave()
	await frames(60)
	check(G.sim_t > st0 and B.wave >= 1, "the sim steps on its own (wave %d, sim %.2fs)" % [B.wave, G.sim_t - st0])
	# ---- threat: a foe behind the camera lights the screen's edge
	await frames(90)
	check(G.threat.cv.visible and G.threat.left() >= 1, "threat markers run in battle (%d foes left)" % G.threat.left())
	var EL: Array = root.get_node("Enemies").list
	if not EL.is_empty():
		var fe: Foe = EL[0]
		var keep := Vector3(fe.x, fe.y, fe.z)
		var bk: Vector3 = G.camera.global_position + G.camera.global_transform.basis.z * 30.0
		fe.x = bk.x; fe.z = bk.z
		fe.alive = true; fe.smoke = false
		G.threat._scan(0.5)
		var gsum := 0.0
		for sc in G.threat.sec: gsum += sc.g + sc.gb
		check(gsum > 0.05, "a foe behind the camera glows at the edge (%.2f)" % gsum)
		fe.x = keep.x; fe.z = keep.z
	# ---- autosave + continue
	B.snapshot()
	check(S.data.run is Dictionary and int(S.data.run.map) == 0, "the run is saved for Continue")
	# ---- victory -> results -> title
	B.victory()
	await create_timer(2.0).timeout
	check(G.triumph.on and not G.triumph.shown and UI.mode != "result", "the people run out to him first (scripts/game/triumph.gd)"); G.triumph.finish()
	check(UI.mode == "result", "the victory screen shows (UI mode %s)" % UI.mode)
	check(not C.ctl, "control released for the results")
	G.to_title(true)
	await frames(3)
	check(G.state == "title" and B.attract, "back to the title with a new attract battle")
	check(UI.mode == "campaign", "the campaign map is up (UI mode %s)" % UI.mode)
	# ---- continue from a save mid-realm
	var run: Dictionary = {"v": 4, "map": 0, "wave": 3, "gate": 100.0, "free": false, "hearts": 2, "gold": 77, "towers": [], "castle": {}, "stats": {}}
	G.start_battle(0, run)
	await frames(3)
	check(B.wave == 3 and B.hearts == 2 and B.state == "between", "Continue resumes at wave 4 (wave %d, hearts %d, %s)" % [B.wave, B.hearts, B.state])
	# ---- the castle falls: the breach cinematic, then the defeat screen
	var cam0: Vector3 = G.camera.global_position
	B.gate = 0.0
	B.defeat()
	check(B.state == "breach" and G.cine.on, "the castle's fall plays (Battle %s)" % B.state)
	await create_timer(1.0).timeout
	check(G.camera.global_position.distance_to(cam0) > 0.5, "the camera flies to the breach")
	await create_timer(6.0).timeout
	check(B.state == "defeat" and not G.cine.on, "then the defeat (Battle %s)" % B.state)
	check(UI.mode == "result", "the defeat screen shows (UI mode %s)" % UI.mode)
	G.to_title()
	await frames(2)
	print("GAME ", "PASS" if fails.is_empty() else "FAIL: " + ", ".join(fails))
	quit(0 if fails.is_empty() else 1)
