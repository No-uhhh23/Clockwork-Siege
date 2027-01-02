extends SceneTree
## The storm called where it is awkward: at the castle wall looking in, flying over the castle, on the country's edge, by the river, among trees and houses.
## Several at once: give each its own XDG_DATA_HOME, or they share one save.
## He must come down outside the wall, on the ground, free to walk.   godot --headless --fixed-fps 60 --path . --script tests/storm_places_test.gd [-- --realm=3]
var bad := 0
func _init() -> void:
	var realm := 1
	for a in OS.get_cmdline_user_args(): if a.begins_with("--realm="): realm = int(a.get_slice("=", 1))
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 10: await process_frame
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var S := root.get_node("Save"); var W := root.get_node("World"); var Ca := root.get_node("Castle"); var B := root.get_node("Battle")
	S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false
	G.start_battle(realm - 1, null)
	for i in 20: await process_frame
	process_frame.connect(func(): paused = false; C.hp = C.hp_max; B.between_t = 999.0 if B.state != "wave" else 0.0)   # (a new foe's card would hold the game)
	C.player_input = false; C.look_from_gear = false; C.arms.lv.axe = 24.0; C.arms.si.axe = 4; C.arms.set_main(C, "axe", 4)
	seed(3); var n := 0
	for spot in 14:
		var a := spot * 0.9; var r: float = [Ca.wall_r() + 1.5, Ca.wall_r() + 6.0, 30.0, 55.0, float(W.PLAY.roam) - 1.0][spot % 5]
		C.act = null; C.mode = "idle"; C.x = cos(a) * r; C.z = sin(a) * r; C.y = C.ground_y(C.x, C.z); C.air = false
		for i in 20: await process_frame
		C.cam_yaw = atan2(-C.x, -C.z) if spot % 2 == 0 else atan2(C.x, C.z); C.cam_pitch = -0.2
		C.art.storm.charge = 100.0; C.inp.storm_hit = true; var started := false; var top := 0.0; var nan := false
		for i in 480:
			C.inp.move = Vector2(0, 1); await process_frame
			if C.act and C.act.kind == "storm": started = true
			top = maxf(top, C.y - C.ground_y(C.x, C.z)); nan = nan or is_nan(C.x + C.y + C.z)
			if started and (C.act == null or C.act.kind != "storm"): break
		C.inp.move = Vector2.ZERO
		for i in 30: await process_frame
		var R := Vector2(C.x, C.z).length(); var h: float = C.y - C.floor_at(C.x, C.z)
		var p0 := Vector2(C.x, C.z); var free := 0.0
		for k in 4:
			C.cam_yaw += PI / 2; C.inp.move = Vector2(0, 1)
			for i in 25: await process_frame
			free = maxf(free, p0.distance_to(Vector2(C.x, C.z)))
		C.inp.move = Vector2.ZERO
		var ok: bool = started and not nan and R > Ca.wall_r() - 0.3 and absf(h) < 1.0 and free > 1.0 and C.art.fly_ax.is_empty()
		n += 1; bad += int(not ok)
		print("  %s spot %d from r %.0f: top %.1f, lands at r %.1f (wall %.1f), %.2f over the floor, walks %.1f m%s" % ["ok  " if ok else "FAIL", spot, r, top, R, Ca.wall_r(), h, free, "" if started and ok else ", called %s: act %s mode %s state %s charge %.0f weapon %s/%s up %s hp %.0f ui %s" % [started, C.act.kind if C.act else "-", C.mode, B.state, C.art.storm.charge, C.arms.main, C.arms.si.axe, C.art.storm._up() if C.art.storm.has_method("_up") else "?", C.hp, root.get_node("UI").pause_open if root.has_node("UI") else "?"]])
	print("STORM PLACES %s (%d)" % ["OK" if bad == 0 else "%d FAILED" % bad, n]); quit(bad)
