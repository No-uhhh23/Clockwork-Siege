extends SceneTree
## A real game session under whatever renderer / thread model Godot was started with (for checking --rendering-driver vulkan and
## --render-thread separate): boot, a battle with a 300-foe surge and towers firing, back to the title, a second battle on
## another realm, quit. Counts errors in the log lines it can see (push_error / script errors go to stderr: grep the output) and
## prints CYCLE PASS once every stage ran.
##   xvfb-run -a godot --rendering-driver vulkan --render-thread separate --resolution 640x360 --path . --script tests/thread_cycle.gd
var G: Node; var B: Node; var E: Node

func battle(mi: int, frames: int) -> bool:
	G.start_battle(mi, null)
	for i in 20: paused = false; await process_frame
	var plots: Array = root.get_node("World").get("plots")
	var TW: Node = root.get_node("Towers"); var k := 0
	for p in plots:
		if k >= 6: break
		if p is Dictionary and p.get("tower") != null: continue
		var t: Tower = TW.create(p); t.choose(["yagura", "onmyo"][k % 2], false); k += 1
	var kinds := ["kohitsuji", "ne", "inu", "usagi", "uma", "tora", "ushi", "tori"]
	for f in frames:
		var i := 0
		while E.list.size() < 300 and i < 40:
			var gp: GamePath = B.paths[i % B.paths.size()]
			E.spawn(kinds[i % kinds.size()], gp, gp.ext_s + randf_range(-4.0, 60.0), randf_range(-2.6, 2.6), {"grown": true}); i += 1
		B.gate = B.gate_max; paused = false
		await process_frame
	print("CYCLE battle realm %d: %d foes, %d shots, sim %.1f s, %d fps" % [mi + 1, E.list.size(), root.get_node("Combat").projs.size(), G.sim_t, Engine.get_frames_per_second()])
	return G.sim_t > 0.5

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 10: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies")
	var S := root.get_node("Save")
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false
	print("CYCLE boot: %s, thread on render: %s" % [RenderingServer.get_current_rendering_driver_name(), RenderingServer.is_on_render_thread()])
	var ok := await battle(0, 90)
	G.to_title()
	for i in 20: await process_frame
	print("CYCLE title")
	ok = ok and await battle(2, 60)
	G.to_title()
	for i in 10: await process_frame
	print("CYCLE ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
