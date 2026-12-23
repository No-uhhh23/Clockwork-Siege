extends SceneTree
## Two captains at one castle between two real copies of the game, through the menus: hosting, waiting, the shared pause, the friend in a tower
## and the keep, a boss's blows, leaving and coming back, the host going to the title, the guest's own save.
##   tools/net/coop_menu.sh starts both. --me=host|join --dir=DIR --port=N
var o := {"me": "host", "dir": "/tmp/cm"}
var bad := []
var G: Node; var UI: Node; var B: Node; var E: Node; var S: Node; var L: Node; var P: Node; var TW: Node; var Net: GDScript; var M: Node
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await process_frame
	S = root.get_node("Save"); S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}; S.data.capXp = 777.0 if o.me == "join" else 5000.0
	S.settings().intros = false; S.settings().tips = false; S.data.guide = {"done": {}}
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	G = root.get_node("Game"); UI = root.get_node("UI"); B = root.get_node("Battle"); E = root.get_node("Enemies"); L = root.get_node("Loot"); P = root.get_node("Possess"); TW = root.get_node("Towers"); Net = load("res://scripts/net/ks_net.gd")
	root.get_node("Captain").player_input = false
	await until(func(): return G.state == "title" and not G._loading_up(), "title", 90)
	if o.me == "host": await host()
	else: await join()
	print("COOP MENU ", o.me, " ", "PASS" if bad.is_empty() else "FAIL %s" % [bad]); quit(0 if bad.is_empty() else 1)

func bad_line() -> void: if o.has("lag"): M.link.lag = float(o.lag) / 1000.0; M.link.loss = float(o.get("loss", "0")) / 100.0
func plots() -> Array: return root.get_node("World").plots
func set_up_field() -> void:
	S.data.castle = root.get_node("Castle").expected_castle(4, false); S.data.castle.keep = {"tree": "gun", "picks": {"gun": {"2": "a", "3": "a", "4": "a", "5": "a"}}}
	G.start_battle(1); root.get_node("Castle").recalc(); await frames(10)
	for i in 3: plots()[i].open = true; G.raise_tower(plots()[i], "yagura", true)
	B.gate_max = 1e7; B.gate = 1e7; B.hearts = 3

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3)
	ok(says("Your friend presses Join") or says("no home network"), "no address shown"); M = Net.co; bad_line()
	ok(not Net.shared(), "alone, yet time is shared")
	press("Choose a battle"); await frames(3); ok(UI.mode == "campaign", "no map: " + UI.mode); mark("hosting")
	await until(func(): return marked("waits"), "guest waits")
	await set_up_field()
	await until(func(): return M.live, "the friend", 60); await frames(20); mark("in"); await sync("in")
	# rubbish on the wire
	var tn: int = TW.list.size()
	for m in [["hits", null], ["hits", [[1, NAN, "x"]]], ["hits", [[1, NAN, "true", 0.0, 0.0, null, false, 99]]], ["shove", [1]], ["ask", ["raise", [999, "yagura"]]], ["ask", ["raise", [0, "nonsense"]]], ["ask", ["spend", [NAN]]], ["ask", 5], ["who", ["a"]], ["look", 7], ["post", 9999], ["post", -1], ["nonsense", 1], ["wait", false], ["hop", null], ["other", null], ["welcome", {}]]: M._on_said(m[0], m[1])
	M._on_blob(1, PackedByteArray([1, 2, 3])); await frames(5); ok(M.live and TW.list.size() == tn, "rubbish did something")
	# the clock stops for both
	UI.open_pause(); mark("p1"); await sync("p1"); UI.close_pause(); mark("p2"); await sync("p2")
	await until(func(): return M.paused_him and paused, "his pause here", 10); mark("p3"); await until(func(): return not paused, "his pause over", 10)
	UI.open_pause(); mark("tm"); await sync("tmo"); UI.close_pause()
	# he takes a tower
	var t: Object = plots()[0].tower
	await until(func(): return t.guest_in, "friend in a tower", 15); ok(t.dmg_mul() < 0.01, "his tower counts twice")
	P.enter(t); ok(P.active == null, "two in one tower")
	var at := [0, 0.0, 1e9]   # where a road passes nearest to it
	for i in B.paths.size():
		for q in range(0, B.paths[i].n, 8): var d: float = Vector2(B.paths[i].x[q], B.paths[i].z[q]).distance_to(Vector2(t.x, t.z)); if d < at[2]: at = [i, q * 0.25, d]
	print("   nearest road ", at)
	var e: Object = E.spawn("ne", B.paths[at[0]], maxf(0.0, at[1] - 4.0), 0.0, {"hp_mul": 1000.0}); var h0: float = M.stat.his; write("uid", e.uid & 0xffff); mark("foe"); await sync("hit", 25)
	await wait(0.6); print("   his tower dealt ", snappedf(M.stat.his - h0, 1)); ok(M.stat.his - h0 > 100.0, "his tower's hits don't count: %s" % (M.stat.his - h0)); mark("ht")
	await until(func(): return M.mate.post == root.get_node("Keep"), "friend in the keep", 15); ok(not root.get_node("Keep").enter(), "two in the keep")
	var h1: float = M.stat.his; mark("kfoe"); await sync("khit", 25); await wait(0.6); ok(M.stat.his - h1 > 90.0, "the keep's hits don't count: %s" % (M.stat.his - h1)); mark("kt")
	await until(func(): return M.mate.post == null and not t.guest_in, "friend out again", 15)
	# gold is one purse
	L.gold = 500.0; mark("gold"); await sync("spent"); await wait(0.5); ok(L.gold >= 400.0 and L.gold < 440.0, "his spending: %s" % L.gold)
	# what is bought or broken in mid-battle: a tower post, a breach he pays to close, a TITAN he pays for, the castle's own things not his
	L.gold = 1e6; var C := root.get_node("Castle"); var np: int = plots().size(); ok(UI.buy_post(C) and plots().size() == np + 1, "no post"); G.raise_tower(plots()[np], "yagura", true)
	var Wl := root.get_node("Walls"); Wl.open(Wl.segs[2]); for i in 30: t.enh += 1
	t.compute_stats(); mark("bought"); await until(func(): return Wl.holes().is_empty(), "he closes the breach", 15); await until(func(): return t.god_on, "his TITAN", 15); ok(L.gold < 1e6, "nothing paid")
	await wait(1.0); mark("sums"); await sync("sums")
	# a boss
	E.damage(e, 1e9, "true", null)
	var bs: Object = E.spawn("raijin", B.paths[0], maxf(0.0, B.paths[0].L - 45.0), 0.0, {"hp_mul": 50.0}); write("boss", bs.uid & 0xffff); mark("boss")
	var n := await blows(bs, 14.0); write("blows", n); mark("bn"); await sync("bn"); print("   blows here ", n, ", there ", read("blows")); ok(n >= 1 and absi(n - read("blows")) <= 1, "blows apart: %d and %s" % [n, read("blows")])
	E.damage(bs, 1e9, "true", null)
	# he leaves and comes back
	mark("leave"); await until(func(): return not M.live, "he left", 15); ok(not paused and B.active and Net.co == M, "the host's battle ended too"); mark("left")
	await until(func(): return M.live, "he is back", 60); await frames(20); mark("back"); await sync("back")
	# the host goes to the title and into another battle
	G.to_title(); await frames(5); ok(not M.live and Net.co == M, "hosting ended"); await sync("rest", 20)
	G.start_battle(0); await until(func(): return M.live, "he follows", 60); mark("two"); await sync("two")
	G.to_title(); await frames(5); G.dev_enter(0); await wait(2.5); ok(not M.live, "a friend in Developer's World"); mark("dev"); G.to_title(); await frames(5); press("Fight Together"); await frames(3); press("Stop hosting"); await frames(3); ok(Net.co == null, "still hosting"); mark("stop"); await sync("end", 30)

func join() -> void:
	var own: Dictionary = {"map": 0, "wave": 6, "v": 4}; S.data.run = own; S.data.maps = {"x": {"won": true}}
	await until(func(): return marked("hosting"), "host", 90)
	press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join")
	await until(func(): return says("choosing a battle"), "waiting panel", 20); mark("waits"); M = Net.co; bad_line()
	await until(func(): return M.live, "the battle", 60); await frames(20)
	ok(B.map_idx == 1 and TW.list.size() == 3, "another field: %d, %d towers" % [B.map_idx, TW.list.size()]); ok(S.data.run == null and S.dev_on, "his own save is in use"); ok(UI.mode == "none", "menu open: " + UI.mode)
	mark("in"); await sync("in")
	await until(func(): return M.paused_him, "host's pause", 10); await frames(3); var t0: float = B.total_time; await frames(30); ok(paused and B.total_time == t0, "time runs on"); ok(says("Your ally has a menu open"), "not told why"); mark("p1")
	await until(func(): return not paused, "pause over", 10); mark("p2"); await sync("p2")
	UI.open_pause(); await sync("p3"); ok(find_button("Leave your ally") != null and find_button("Restart") == null, "pause menu"); UI.close_pause(); await frames(3); ok(not paused, "stuck in pause")
	await sync("tm"); await until(func(): return paused, "his pause again", 10); UI.tw.open_menu(plots()[0].tower); await frames(3); mark("tmo"); await wait(1.0); UI.tw.close_menu(); await until(func(): return not paused, "a tower's menu closed after his pause: frozen", 5)
	UI.openCastle(); await frames(2); ok(UI.mode == "none", "castle menu")
	var t: Object = plots()[0].tower
	P.enter(t); ok(P.active == t, "can't enter a tower"); await sync("foe")
	var u := read("uid"); await until(func(): return M.by_id.has(u), "the foe"); var e: Object = M.by_id[u]
	P.fake_input = {"lmb": true}   # his own arrows, aimed at the foe
	for i in 240:
		if not e.alive: break
		var c := Vector3(e.x, e.y + 0.8, e.z) - root.get_camera_3d().global_position; P.yaw = atan2(c.x, c.z); P.pitch = asin(c.normalized().y); await process_frame
	print("   shots ", P.shots); await wait(0.5); mark("hit"); await sync("ht"); P.fake_input = null
	P.exit("foot"); await wait(0.3)
	var K := root.get_node("Keep"); ok(K.enter(), "can't enter the keep"); await sync("kfoe"); E.damage(e, 500.0, "magic", K.src); mark("khit"); await sync("kt"); K.exit("foot"); await wait(2.0)
	await sync("gold"); await until(func(): return L.gold >= 500.0 and L.gold < 540.0, "his gold", 5); L.spend(100.0); mark("spent")
	await sync("bought"); var Wl := root.get_node("Walls"); await until(func(): return Wl.holes().size() == 1 and Wl.segs[2].hole, "the breach", 5); await until(func(): return plots()[-1].post and plots()[-1].tower != null, "the new post and its tower", 5); ok(plots().size() == plots().filter(func(p): return not p.post).size() + root.get_node("Castle").posts_n(), "posts")
	var lost: float = L.gold; ok(not root.get_node("Castle").buy_shop("masonry") and L.gold == lost, "he bought for the castle"); ok(not UI.buy_post(root.get_node("Castle")), "he bought a post")
	ok(Wl.rebuild_all(), "can't rebuild"); await until(func(): return Wl.holes().is_empty(), "breach closed here", 5); await until(func(): return t.enh >= 30, "the reinforcements", 5); ok(TW.ascend_god(t), "can't ask for a TITAN"); await until(func(): return t.god_on, "TITAN here", 5); mark("sums"); await sync("sums")
	await sync("boss"); u = read("boss"); await until(func(): return M.by_id.has(u), "the boss"); var n := await blows(M.by_id[u], 14.0); write("blows", n); mark("bn"); await sync("bn")
	S.data.capXp = 900.0; await sync("leave")
	UI.open_pause(); await frames(3); G.to_title(); await frames(10)
	ok(Net.co == null and G.state == "title" and not paused, "still in it"); ok(S.data.run == own and S.data.maps.has("x") and not S.data.maps.has("y"), "his campaign changed"); ok(S.data.capXp == 900.0, "what he earned is lost: %s" % S.data.capXp);
	S.flush(); var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://karakuri.save.v1.json")); ok(f.run != null and int(f.run.wave) == 6 and f.capXp == 900.0 and f.maps.has("x") and f.settings.intros == false, "the file on the disk")
	await sync("left"); press("Fight Together"); await frames(3); press("Join"); await until(func(): return Net.co != null and Net.co.live, "back in", 40); M = Net.co; bad_line(); mark("back"); await sync("back")
	await until(func(): return says("choosing a battle"), "waiting again", 20); ok(S.data.run == own and G.state == "title", "own save while waiting"); mark("rest")
	await until(func(): return M.live and B.map_idx == 0, "the next battle", 60); mark("two"); await sync("two")
	await sync("stop", 40); await until(func(): return Net.co == null, "the end", 40); await frames(5); ok(G.state == "title" and S.data.run == own and (says("connection") or says("Fight Together")), "after the end"); mark("end")

## how many blows it begins in `secs`
func blows(e: Object, secs: float) -> int:
	var n := 0; var was: Variant = null; var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000 and e.alive:
		var w: Variant = e.boss_state.get("sw") if e.boss_state else null
		if w != null and was == null: n += 1
		was = w; await process_frame
	return n

func frames(n: int) -> void: for i in n: await process_frame
func wait(t: float) -> void: await create_timer(t, true, false, true).timeout
func ok(c: bool, t: String) -> void: if not c: bad.append(t); print("BAD ", o.me, ": ", t)
func until(f: Callable, what: String, secs := 30.0) -> void:
	var t := Time.get_ticks_msec()
	while not f.call():
		await process_frame
		if Time.get_ticks_msec() - t > secs * 1000: ok(false, "waited for " + what); return
func path(who: String, k: String) -> String: return "%s/%s.%s" % [o.dir, who, k]
func other() -> String: return "join" if o.me == "host" else "host"
func mark(k: String) -> void: FileAccess.open(path(o.me, k), FileAccess.WRITE).store_string("1")
func marked(k: String) -> bool: return FileAccess.file_exists(path(other(), k))
func sync(k: String, secs := 40.0) -> void: await until(func(): return marked(k), "mark " + k, secs)
func write(k: String, v: int) -> void: var f := FileAccess.open(path(o.me, k + ".n"), FileAccess.WRITE); f.store_string(str(v)); f.close()
func read(k: String) -> int: return int(FileAccess.get_file_as_string(path(other(), k + ".n")))
func says(t: String) -> bool:
	for l in root.find_children("*", "Label", true, false): if l.is_visible_in_tree() and not l.is_queued_for_deletion() and l.text.contains(t): return true
	return false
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
