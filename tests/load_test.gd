extends SceneTree
## Loading. Two parts, both by default:
##   --times    how long the game takes to reach the title, a battle, the same realm again, a later realm and the title again
##   --parity   the C++ map maths (KsLoad) against the GDScript it stands in for, on every realm: every byte must match
##   --names    writes scripts/core/compile_first.gd again (run it after adding, renaming or removing a class_name or an autoload)
##   godot --headless --path . --script tests/load_test.gd -- [--times] [--parity] [--maps=0,4]
## Headless times are the CPU's share. Add shader and GPU work with xvfb-run + --rendering-driver vulkan (a fresh XDG_DATA_HOME =
## a first run). LOAD PASS / LOAD FAIL.

var ok := true
var _last := 0.0

func _ms() -> float: return Time.get_ticks_usec() / 1000.0

func _lap(what: String) -> void:
	var t := _ms()
	print("LOAD %-26s %7.0f ms" % [what, t - _last])
	_last = t

## the frames right after a load: what the player still waits for
func _settle(what: String, n := 6) -> void:
	var worst := 0.0; var t0 := _ms()
	for i in n:
		var t := _ms()
		await process_frame
		worst = maxf(worst, _ms() - t)
	print("LOAD   first %d frames: %.0f ms, worst %.0f ms (%s)" % [n, _ms() - t0, worst, what])
	_last = _ms()

func _times() -> void:
	_last = 0.0
	_lap("engine, scripts, autoloads")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	await process_frame
	_lap("title")
	await _settle("title")
	var S := root.get_node("Save"); var G := root.get_node("Game")
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false
	for mi: int in ([0, 4] if DisplayServer.get_name() != "headless" else [0, 0, 4]):
		_last = _ms()
		G.start_battle(mi, null)
		_lap("battle, realm %d" % (mi + 1))
		await _settle("battle")
	G.to_title()
	_lap("back to the title")
	await _settle("title")

func _same(what: String, a: Variant, b: Variant) -> void:
	if typeof(a) == typeof(b) and a == b: return
	ok = false
	var n := 0; var first := -1
	if typeof(a) == typeof(b) and typeof(a) >= TYPE_PACKED_BYTE_ARRAY and a.size() == b.size():
		for i in a.size():
			if a[i] != b[i]:
				n += 1
				if first < 0: first = i
		print("LOAD differs: %s, %d of %d, first at %d: %s / %s" % [what, n, a.size(), first, a[first], b[first]])
	else: print("LOAD differs: %s (another size or type)" % what)

func _parity(maps: Array) -> void:
	var KM: GDScript = load("res://scripts/world/ks_math.gd"); var MD: GDScript = load("res://scripts/world/meadow.gd")
	var LK: GDScript = load("res://scripts/fx/look.gd")
	var W := root.get_node("World"); var V := root.get_node("Nav")
	var nat: Object = KM.nat()
	if nat == null: print("LOAD: no KsLoad in this build, nothing to compare"); ok = false; return
	_same("clumps", nat.scatter(77, 48, MD.N.ultra, MD.TILE), MD._scatter_gd(MD._mesh()[1], MD.N.ultra))
	for mi: int in maps:
		var was := ok; ok = true
		W.build(mi, 2)   # (two bought posts: levelled ground, more plots)
		await process_frame
		var got := [V.blocked, V.clr, V.fields.duplicate()]
		V._fields_gd(W)
		_same("nav blocked", got[0], V.blocked); _same("nav clearance", got[1], V.clr)
		for f in 3: _same("nav field %d" % f, got[2][f], V.fields[f])
		var tg := {}
		for g: Dictionary in W.map.grids:
			var bytes := FileAccess.get_file_as_bytes(W._dir + g.name + ".bin")
			var n: int = g.nC
			var h := bytes.slice(0, n * n * 4).to_float32_array(); var c := bytes.slice(n * n * 4)
			var ein: float = W.RING_INNER[g.name]
			var a: Array = nat.grid(h, c, n, g.x0, g.S, ein, W.FAR_R if g.name == "far_2" else 0.0, g.rough)
			var b: Array = W._grid_gd(h, c, n, g.x0, g.S, ein, g)
			for k in Mesh.ARRAY_MAX: _same("%s array %d" % [g.name, k], a[k], b[k])
			if g.name == "terrain":
				tg = {"n": n, "h": h, "c": c, "ny": nat.grid_ny(h, n, g.S)}
				_same("terrain slope", tg.ny, W._ny_gd(h, n, g.S))
		var L: Dictionary = MD.LOOK.get(W.region.base, MD.LOOK.spring)
		_same("grass", nat.meadow(W, tg.c, tg.ny, tg.n, L.k, W.map_seed * 7919, W.CASTLE_PLATEAU + 3.5), MD._field_gd(W, tg, L))
		var gr: Dictionary = W.region.get("grade", {}); var ti: Array = gr.get("tint", [1, 1, 1]); var li: Array = gr.get("lift", [0, 0, 0])
		var lin := PackedFloat32Array()
		for i in LK.LUT_N: lin.append(pow((i + 0.5) / LK.LUT_N, 2.2) * 8.0)
		var x := [lin, float(gr.get("sat", 1.05)), float(gr.get("contrast", 1.04)), Vector3(ti[0], ti[1], ti[2]), Vector3(li[0], li[1], li[2])]
		var s0: Array = nat.callv("lut", x); var s1: Array = LK._slices_gd(x[0], x[1], x[2], x[3], x[4])
		for i in s1.size(): _same("grade slice %d" % i, s0[i], s1[i])
		print("LOAD realm %d: %s" % [mi + 1, "C++ and GDScript agree" if ok else "DIFFERENT"])
		ok = ok and was

const FIRST := "res://scripts/core/compile_first.gd"

## the autoload CompileFirst: every class and autoload of the game named in one script
func _names() -> String:
	var o := "extends Node\n## Autoload `CompileFirst`, the first one. Written by tests/load_test.gd -- --names; it does nothing when the game runs.\n" \
		+ "## Godot forgets a script's parsed form once nobody being compiled needs it, and parses it again for the next script that does.\n" \
		+ "## A script that names them all keeps every one until the last is compiled: a quarter off the start-up (2.9 -> 2.3 s, cloud).\n\n"
	var cs: Array = ProjectSettings.get_global_class_list().filter(func(c): return str(c.path).begins_with("res://scripts/")).map(func(c): return str(c["class"]))
	cs.sort()
	for i in cs.size(): o += "var _c%d: %s\n" % [i, cs[i]]
	o += "\nfunc _all() -> void:\n"
	for p in ProjectSettings.get_property_list():
		var n: String = p.name
		if n.begins_with("autoload/") and n != "autoload/CompileFirst": o += "\tvar _%s := %s.name\n" % [n.substr(9).to_lower(), n.substr(9)]
	return o

func _init() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args(); var maps: Array = range(12)
	if args.has("--names"):
		var f := FileAccess.open(FIRST, FileAccess.WRITE); f.store_string(_names()); f.close()
		print("LOAD names written"); quit(); return
	if FileAccess.get_file_as_string(FIRST) != _names():
		print("LOAD compile_first.gd is out of date: run this test with --names"); ok = false
	for a in args:
		if a.begins_with("--maps="): maps = Array(a.substr(7).split(",")).map(func(s): return int(s))
	if not args.has("--parity"): await _times()
	if not args.has("--times"): await _parity(maps)
	print("LOAD ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
