extends SceneTree
## The bow line's fifth form through the save, the upgrade button, the Weapons screen and a friend's copy of him.
##   godot --headless --fixed-fps 60 --path . --script tests/quad_save_test.gd     (pictures: xvfb-run -a, vulkan, -- --out=DIR)
var fails := []
func ok(c: bool, t: String) -> void:
	print("  ok   " if c else "  FAIL ", t)
	if not c: fails.append(t)
func fr(n: int) -> void: for i in n: await process_frame

func _init() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main; root.size = Vector2i(1920, 1080); root.disable_3d = true
	await fr(30)
	var G: Node = root.get_node("Game"); var A: Node = root.get_node("Arms"); var S: Node = root.get_node("Save"); var C: Node = root.get_node("Captain"); var U: Node = root.get_node("UI")
	S.settings().quality = "high"; root.get_node("Perf").apply_settings()
	G.dev_enter(0); await fr(30)
	C.player_input = false
	var a: Dictionary = A.S(); a.got.bow = 1; a.lv.bow = 39; a.tok = 99; a.main = "bow"; a.pick = {}; A.sync(); await fr(5)
	ok(A.last("bow") == 4 and A.stage("bow").name == "Twin Miniguns" and C.rig.quad == null, "level 39: %s" % A.stage("bow").name)
	var told := []
	var off = root.get_node("Bus").on("armsEvolve", func(k, i, _c): told.append([k, i]))
	ok(A.upgrade("bow") and A.stage("bow").name == "Four Storms" and C.rig.quad != null and told == [["bow", 4]], "level 40 wins %s, told %s" % [A.stage("bow").name, told])
	A.pick_form("bow", 3); await fr(3)
	ok(A.stage("bow").name == "Twin Miniguns" and C.arms.twin() and not C.arms.quad() and C.rig.quad == null, "the pair can still be carried")
	var t3: float = C.arms.ranged_stats().dmg * C.arms.ranged_stats().rate
	A.pick_form("bow", 4); await fr(3)
	var t4: float = C.arms.ranged_stats().dmg * C.arms.ranged_stats().rate
	ok(C.arms.quad() and C.arms.twin() and t4 > t3 * 1.8, "and the four again: %.2f times the pair to one foe" % (t4 / t3))
	a.lv.bow = 60; a.pick = {"bow": 9}; A.sync(); await fr(2)
	ok(A.stage_idx("bow") == 4, "a pick out of range comes back as the last form")
	a.lv.bow = 48; a.pick = {}; A.sync()
	# in and out of every line, fast
	for i in 40:
		C.arms.set_main(C, ["bow", "blade", "sling", "bow"][i % 4], [4, 0, 4, 3][i % 4]); await fr(1)
	C.arms.set_main(C, "bow", 4); await fr(2)
	ok(C.rig.g.find_children("shoulder*", "Node3D", false, false).size() == 2, "40 quick swaps leave two shoulder guns")
	# a friend's copy of him
	var M = load("res://scripts/net/mate.gd").new()
	M.set_look(load("res://scripts/net/mate.gd").look_of(C), current_scene)
	C.inp.atk = true
	for i in 60:
		C.hp = C.hp_max; await process_frame
		M.take(load("res://scripts/net/mate.gd").pack(C)); M.draw(1.0 / 60.0)
	var d: float = M.rig.quad.guns[0].transform.basis.y.normalized().dot(C.rig.quad.guns[0].transform.basis.y.normalized())
	ok(M.rig.quad != null and d > 0.95, "a friend sees them, on his aim (%.3f)" % d)
	C.inp.atk = false
	for i in 90:   # (they stay up while he has the reins in hand, Captain.gun_up; a sprint takes them down)
		C.hp = C.hp_max; C.inp.move = Vector2(0, 1); C.inp.sprint = true; await process_frame
		M.take(load("res://scripts/net/mate.gd").pack(C)); M.draw(1.0 / 60.0)
	d = M.rig.quad.guns[0].transform.basis.y.normalized().dot(C.rig.quad.guns[0].transform.basis.y.normalized())
	ok(d > 0.95 and C.rig.quad.guns[0].transform.basis.y.y > 0.4, "and standing up as he sprints (%.3f)" % d)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		M.rig.g.position += Vector3(2.4, 0, 0)
		var cam := Camera3D.new(); current_scene.add_child(cam); cam.fov = 45
		cam.position = Vector3(C.x + 1.2 + 4.0, C.y + 2.6, C.z + 6.0); cam.look_at(Vector3(C.x + 1.2, C.y + 1.8, C.z)); cam.current = true
		root.disable_3d = false; await process_frame; cam.current = true; await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("friend.png")); root.disable_3d = true
	M.drop()
	U.openWeapons(); await fr(30)
	if out != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("weapons.png"))
	U.close_pause(); await fr(5)
	print("QUAD SAVE PASS" if fails.is_empty() else "QUAD SAVE FAIL: %s" % [fails])
	quit(0 if fails.is_empty() else 1)
