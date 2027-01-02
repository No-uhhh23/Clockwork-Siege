extends SceneTree
## No shader of the Great Warhammer's engines (HamJets) may be compiled at the first burn: Warm draws them behind the load. Each line must say 0:
##   xvfb-run -a godot --rendering-driver vulkan --script tests/ham_pipe_test.gd
func c() -> int: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
func run(n := 1) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame; var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main; root.size = Vector2i(240, 136); root.disable_3d = true; await run(30)
	var S := root.get_node("Save"); S.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}; for k in ["intros", "tips", "hints"]: S.settings()[k] = false
	var G := root.get_node("Game"); S.settings().quality = "high"; root.get_node("Perf").apply_settings(); G.dev_enter(0); root.disable_3d = false; await run(8); G.dev.close()
	if G.story.on: G.story.finish()
	var C := root.get_node("Captain"); C.player_input = false; C.look_from_gear = false; await run(8)
	C.arms.si.hammer = 4; C.arms.lv.hammer = 41.0; C.arms.set_main(C, "hammer", 4); await run(6); G.warm.captain(); await run(8)
	var n := c(); await run(3); print("PIPE idle ", c() - n, " msaa ", root.msaa_3d, " shown ", G.warm._shown.size())
	var J = load("res://scripts/captain/ham_jets.gd").new(); C._root.add_child(J)
	for part in [1, 2, 3]:
		for i in 3: J.get_child(i).layers = 1 if i < part else 0
		n = c()
		for i in 2: J.power = 1.0; J.update(C.rig.weapon.global_transform.translated(Vector3(0, 1.0 + i * 0.1, 0)), 1.0, 1.0 + part + i / 60.0, 1 / 60.0, Vector3.ZERO); await run()
		print("PIPE part ", part, " (1 glow 2 jets 3 trails): ", c() - n, " det ", C.rig.weapon.global_transform.basis.determinant())
	quit()
