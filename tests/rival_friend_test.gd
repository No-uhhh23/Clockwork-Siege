extends SceneTree
## Rival Castles between two real copies of the game, through the menus: found, version, clocks, packs, no pausing, rematch, a friend who leaves.
##   tools/net/rival_friend.sh starts both (each with a HOME of its own). --me=host|join --port=N
var o := {"me": "host", "dir": "/tmp/rf"}
var bad := []
var G: Node; var UI: Node; var B: Node; var Net: GDScript; var M: Node
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await process_frame
	var S := root.get_node("Save"); S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}; S.data.capXp = 777.0
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	G = root.get_node("Game"); UI = root.get_node("UI"); B = root.get_node("Battle"); Net = load("res://scripts/net/ks_net.gd"); var L := root.get_node("Loot")
	root.get_node("Captain").player_input = false
	await until(func(): return G.state == "title" and not G._loading_up(), "title")
	await lobby()
	if o.me == "join":   # nobody there yet: told so, and back at the menu
		address("127.0.0.1"); press("Join"); await until(func(): return says("No answer"), "no answer"); ok(Net.rival == null, "the failed try is still there"); mark("tried")
		await until(func(): return marked("hosting"), "host"); address("127.0.0.1"); press("Join")
	else:
		await until(func(): return marked("tried"), "tried"); press("Host a match"); await frames(3); ok(find_button("Cancel  [Esc]") != null or find_button("Cancel") != null, "no Cancel while waiting")
		esc(); await frames(3); ok(Net.rival == null and find_button("Host a match") != null, "Cancel leads elsewhere")
		press("Host a match"); await frames(3); Net.rival._on_said("hi", 99); await frames(3); ok(Net.rival == null and says("another version"), "another version was let in")
		press("Host a match"); await frames(5); mark("hosting")
	await until(func(): return Net.rival != null and Net.rival.on and Net.rival._ready_him, "the match")
	M = Net.rival; ok(UI.mode == "none", "a menu stays open: " + UI.mode)
	await until(func(): return M.n >= 1, "wave 1", 40)
	ok(absf(M.T - float(M.him.get("T", -99))) < 1.5, "clocks apart: %.2f and %s" % [M.T, M.him.get("T")])
	L.gold = 500; var got: int = M.him.sent; mark("w1"); await until(func(): return marked("w1"), "w1")
	ok(M.send(0 if o.me == "host" else 1), "can't send"); await until(func(): return M.him.sent == got + 1, "his pack", 10)
	# a menu does not stop the time
	UI.open_pause(); var t0: float = M.T; await wait(1.5); ok(M.T - t0 > 1.0, "the pause menu stopped the match"); UI.close_pause()
	ok(M.T > 0 and Net.shared(), "not shared")
	# rubbish on the wire
	M._on_blob(0, var_to_bytes([NAN, 1, 1, 1, INF])); M._on_blob(0, PackedByteArray([1, 2, 3])); M._on_blob(0, var_to_bytes(["a", null, 1, 2, 3])); M._on_said("pack", null); M._on_said("pack", 99); M._on_said("go", "x"); M._on_said("nonsense", 1)
	ok(M.on, "rubbish ended the match"); mark("fought"); await until(func(): return marked("fought"), "fought")
	if o.me == "host": B.gate = 0.0; B.defeat()
	await until(func(): return M.won != null, "the end", 15); ok(M.won == (o.me == "join"), "wrong winner")
	await wait(0.5); if o.me == "join": await wait(1.0)
	press("Again"); await until(func(): return M.on and M.won == null and M._ready_him, "the rematch"); ok(M.n == 0 and M.purse.sent == 0, "the rematch is not fresh")
	await wait(1.0)
	if o.me == "join": G.to_title(); await frames(5); ok(Net.rival == null, "still in"); mark("gone")
	else:
		await until(func(): return M.won != null, "his leaving", 40); ok(M.won == true and M.gone, "a friend who leaves does not lose"); ok(says("Your rival has left the field"), "not told")
		press("Title"); await frames(5)
	ok(S.data.capXp == 777.0 and not Net.shared() and UI.mode == "title", "not back at the title with his own save")
	print("RIVAL FRIEND %s %s" % [o.me, "PASS" if bad.is_empty() else "FAIL %s" % [bad]]); quit(0 if bad.is_empty() else 1)

func lobby() -> void:
	press("Rival Castles"); await until(func(): return UI.choice_open, "choice"); await frames(2); press("Play a friend"); await frames(3)
func address(a: String) -> void: root.find_children("Address", "LineEdit", true, false)[-1].text = a
func mark(k: String) -> void: FileAccess.open("%s/%s.%s" % [o.dir, o.me, k], FileAccess.WRITE).store_string("1")
func marked(k: String) -> bool: return FileAccess.file_exists("%s/%s.%s" % [o.dir, "join" if o.me == "host" else "host", k])
func ok(c: bool, m: String) -> void:
	if not c: bad.append(m); print("BAD ", m)
func frames(n: int) -> void: for i in n: await process_frame
func wait(t: float) -> void: await create_timer(t, true, false, true).timeout
func until(f: Callable, what: String, secs := 60) -> void:
	var t := Time.get_ticks_msec()
	while not f.call():
		await process_frame
		if Time.get_ticks_msec() - t > secs * 1000: print("RIVAL FRIEND %s FAIL: waited for %s %s" % [o.me, what, bad]); OS.kill(OS.get_process_id())
func says(t: String) -> bool:
	for l in root.find_children("*", "Label", true, false): if l.is_visible_in_tree() and not l.is_queued_for_deletion() and l.text.contains(t): return true
	return false
func esc() -> void:
	var a := InputEventAction.new(); a.action = "ui_cancel"; a.pressed = true; root.push_input(a)
func find_button(t: String) -> Button:
	for b in root.find_children("*", "Button", true, false):
		if not b.is_visible_in_tree() or b.is_queued_for_deletion(): continue
		if b.text == t: return b
		for l in b.find_children("*", "Label", true, false): if l.text == t: return b
	return null
func press(t: String) -> void:
	var b := find_button(t)
	if b: b.pressed.emit()
	else: ok(false, "no button " + t)
