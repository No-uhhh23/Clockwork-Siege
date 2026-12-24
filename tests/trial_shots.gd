extends SceneTree
## Pictures of a trial: the card on the campaign map (new, then won), the start, a fight, the end.
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . --script tests/trial_shots.gd -- --out=/tmp/x [--trial=2]
const Fighter := preload("res://tests/net_fighter.gd")
var o := {"out": "shots/trials", "trial": "2"}

func _init() -> void:
	for a in OS.get_cmdline_user_args(): o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(o.out)
	await process_frame
	root.size = Vector2i(320, 180)
	var S: Node = root.get_node("Save"); S.dev_on = true
	S.data.story = {"intro": 9, "lessons": 1, "castleLesson": 1}; S.data.capXp = 6000.0; S.settings().quality = "lite"
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var U := root.get_node("UI"); var E := root.get_node("Enemies"); var B := root.get_node("Battle"); var W := root.get_node("Waves")
	while G.state != "title" or G._loading_up(): await process_frame
	var mi := int(o.trial) - 1
	for i in 12: S.data.maps[W.MAPS[i].id] = {"won": true, "best": 50, "free": 0, "crests": 5}
	S.data.unlocked = 12; S.data.trials = {W.MAPS[2].id: {"won": true, "time": 251.0}}
	U.campaign(); await _frames(20); U.root.get_child(-1); _pick(U, mi); await _frames(20); await _shot("card_new")
	_pick(U, 2); await _frames(20); await _shot("card_won")
	var Net: GDScript = load("res://scripts/net/ks_net.gd"); Net.play_trial(G, mi)
	var M: Node = Net.rival
	while not M.on: await process_frame
	C.player_input = false; RenderingServer.render_loop_enabled = false
	await _frames(50); await _shot("start")
	var kb: RefCounted = load("res://scripts/game/bot.gd").new(); kb.enable("mix", 1)
	var t := 0.0
	for i in 60 * 70:
		t -= 1.0 / 60.0; kb.update(1.0 / 60.0, G)
		Fighter.drive(C, E, t, Vector2(9999, 9999), 1.0)
		if t <= 0.0: t = 0.17
		await process_frame
		if not M.on: break
		if B.wave >= 2 and E.list.size() > 14: break
	await _frames(60); await _shot("fight")
	M._end(true); await _frames(200); await _shot("won")
	quit()

func _pick(U: Node, i: int) -> void:
	for n in U.find_children("*", "", true, false):
		if n.has_method("pick") and n.has_method("won"): n.pick(i); return
	print("no map found")
func _frames(n: int) -> void: for i in n: await process_frame
func _shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true; root.size = Vector2i(1920, 1080)
	for i in 5: await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [o.out, n], 0.88); print("SHOT ", n)
	RenderingServer.render_loop_enabled = false
