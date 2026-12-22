extends SceneTree
## Where a start goes, on a real card: one MARK line per stage from the engine's first moment to a steady title.
##   godot --path . --script tests/boot_marks.gd -- --loading     (without --loading: no loading screen; add --verbose to see every file as it loads)
## Add --battle for realm 1's first battle after it (--story: with the opening story): its frames over 100 ms, behind the loading screen and after.
## ms = the stage, at = since the engine began. Every autoload over 10 ms has its own line; "pipelines" are the ones the graphics
## driver built during that stage (mesh + surface + draw + specialization), "reads" the mesh and picture memory by then.

var _last := 0.0
var _pipes := 0
var _node := ""
var _ready_t := 0.0
var _draws := 0
var _done := false

func _ms() -> float: return Time.get_ticks_usec() / 1000.0

func _pipe_n() -> int:
	var n := 0
	for i in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(i)
	return n

func _mark(what: String, info := false) -> void:
	var t := _ms(); var s := "MARK %-34s %7.0f ms   at %7.0f" % [what, t - _last, t]
	if info:
		var n := _pipe_n()
		s += "   pipelines +%d   video memory %.0f MB" % [n - _pipes, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0]
		_pipes = n
	print(s)
	_last = _ms()

func _autoload(n: Node) -> void:
	if n.get_parent() != root: return
	var t := _ms()
	if _node == "": _mark("scripts compiled")
	elif t - _ready_t > 10.0: print("MARK   ready %-26s %7.0f ms" % [_node, t - _ready_t])
	_ready_t = _ms(); _node = n.name

func _init() -> void:
	_mark("engine, window, renderer")
	node_added.connect(_autoload)
	await process_frame
	node_added.disconnect(_autoload)
	if _ms() - _ready_t > 10.0: print("MARK   ready %-26s %7.0f ms" % [_node, _ms() - _ready_t])
	_mark("autoloads ready", true)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var G := root.get_node("Game")
	while str(G.get("state")) != "title": await process_frame
	_mark("title built", true)
	if G.get("loading") != null and is_instance_valid(G.loading):   # as in the real game: -- --loading
		var L: Node = G.loading; var gaps: Array = []
		var got := [0, 0.0]
		while is_instance_valid(L) and L.is_inside_tree():
			got = [L.frames, L.worst]
			var t := _ms(); await process_frame
			if _ms() - t > 100.0: gaps.append(roundi(_ms() - t))
		_mark("loading screen gone", true)
		print("MARK   3D view let in over %d frames, longest %.0f ms; every frame over 100 ms: %s" % [got[0], got[1], gaps])
	for i in 4:
		await process_frame
		RenderingServer.force_sync()
		_mark("frame %d drawn" % (i + 1), true)
	for i in 20: await process_frame
	RenderingServer.force_sync()
	_mark("20 more frames", true)
	if OS.get_cmdline_user_args().has("--battle"): await _battle(G)
	# what one small file costs here: Godot opens a script's file again for every place that names its class (thousands a start)
	for what: String in ["exists", "read"]:
		var t := _ms()
		for i in 500:
			if what == "exists": FileAccess.file_exists("res://scripts/combat/ks.gd")
			else: FileAccess.get_file_as_bytes("res://scripts/combat/ks.gd")
		print("MARK 500 x %s a script: %.0f ms" % [what, _ms() - t])
	print("MARK end")
	quit()

func _battle(G: Node) -> void:
	if not OS.get_cmdline_user_args().has("--story"): root.get_node("Save").data.story = {"intro": 99}
	_last = _ms()
	G.start_battle(0, null)
	_mark("battle built", true)
	var under: Array = []; var after: Array = []; var n := 0; var since := 0; var t0 := _ms()
	while since < 40:
		var up: bool = G._loading_up()
		var t := _ms(); await process_frame
		RenderingServer.force_sync()
		var d := roundi(_ms() - t)
		if up: n += 1
		else: since += 1
		if d > 100: (under if up else after).append(d)
		if up and not G._loading_up(): _mark("battle in view", true)
	print("MARK   battle: %d frames behind the loading screen, over 100 ms: %s; 40 frames after it, over 100 ms: %s" % [n, under, after])
