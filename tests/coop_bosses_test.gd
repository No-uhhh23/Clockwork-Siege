extends "res://tests/coop_menu_test.gd"
## Co-op: the four engine bosses make the same moves at the same towers on both copies, a seal stands and breaks on both, one who
## joins late finds a boss as it is, and a friend whose game dies in mid-wave keeps what he earned.
##   T=coop_bosses_test tools/net/coop_menu.sh DIR
const FOUR := ["kikkosha", "mannendokei", "kunikuzushi", "tekkosen"]
var seen := []
func listen() -> void:
	process_frame.connect(func(): if UI.mode == "choice" and UI.choice_open: UI._choice_pick.call(0))   # (a fallen boss leaves cards: they would stop the time)
	var bus: Object = root.get_node("Bus")
	bus.on("bossAct", func(e = null, w = null, c = null): seen.append("%s %s %s" % [e.id, w, plots().find(c.plot) if c is Object else c]))
	bus.on("bossPhase", func(e = null, w = null, _c = null): seen.append("%s phase %s" % [e.id, w]))
	bus.on("bossSeal", func(e = null, w = null, _c = null): seen.append("%s seal %s %d" % [e.id, w, e.boss_state.seal_hits]))
func save_text(who: String, l: Array) -> void: var f := FileAccess.open(o.dir + "/" + who, FileAccess.WRITE); f.store_string("\n".join(l)); f.close()

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line(); mark("hosting"); await sync("waits")
	S.data.castle = root.get_node("Castle").expected_castle(4, false); G.start_battle(1); await frames(10); B.gate_max = 1e7; B.gate = 1e7
	var F := ["bow2", "cannon2"]; var T: Dictionary = root.get_node("KsData").table("towers"); F = T.keys().filter(func(k): return T[k] is Dictionary and int(T[k].get("tier", 0)) == 1)
	for i in mini(6, plots().size()):
		var p: Variant = plots()[i]; p.open = true
		if p.tower == null: TW.build(p, P.form_path(F[i % F.size()]))
	listen()
	# the first is in the field, wounded and sealed, before the friend comes
	B.sword_start = true
	var late: Object = E.spawn("tekkosen", B.paths[0], 30.0, 0.0, {"hp_mul": 50.0}); late.hp = late.max_hp * 0.5
	await until(func(): return M.live, "the friend", 60); mark("in"); await wait(1.0)
	write("phase", late.boss_state.phase); write("spd", int(late.spd_mul * 1000)); mark("late"); await sync("late_ok")
	E.kill(late, null); await wait(1.0); seen.clear(); mark("clean"); await sync("clean_ok")
	for id in FOUR:
		var e: Object = E.spawn(id, B.paths[0], B.paths[0].n * 0.25 * 0.55, 0.0, {"hp_mul": 50.0})
		for k in 9:
			e.hp = e.max_hp * (0.95 - k * 0.1); await wait(2.0)
			if e.boss_state.seal_t > 0.0 and k > 6:
				for h in 8: root.get_node("Bosses").cap_dmg(e, 1.0, "melee", root.get_node("Captain").src, {}); await wait(0.3)
		E.kill(e, null); await wait(0.6)
	await wait(1.0); save_text("host.seen", seen); paused = true; write("foes", E.list.filter(func(e): return e.alive).size()); await wait(1.0); mark("all"); await sync("counted", 40); paused = false; await sync("dying", 40)   # (held until the friend has counted: a fallen giant pours out its young a moment later)
	await wait(1.0); ok(true, "")

func join() -> void:
	S.data.maps = {"x": {"won": true}}
	await sync("hosting", 90); press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join")
	await until(func(): return says("choosing a battle"), "waiting panel", 20); M = Net.co; bad_line(); mark("waits"); await until(func(): return M.live, "the battle", 60); listen()
	await sync("late", 60); var L: Array = E.list.filter(func(e): return e.id == "tekkosen" and e.alive); ok(L.size() == 1, "the late boss is not here")
	if L.size(): ok(L[0].boss_state.phase == read("phase"), "phase %s, host %s" % [L[0].boss_state.phase, read("phase")]); ok(absi(int(L[0].spd_mul * 1000) - read("spd")) < 3, "speed %s, host %s" % [L[0].spd_mul, read("spd")])
	mark("late_ok"); await sync("clean"); await wait(1.0); seen.clear(); mark("clean_ok"); await until(func(): return marked("all"), "the bosses", 150); await wait(0.5)
	var n: int = E.list.filter(func(e): return e.alive).size(); print("   foes: host ", read("foes"), ", friend ", n); ok(absi(n - read("foes")) < 3, "young ones twice or missing"); mark("counted"); mark("all")
	var h := FileAccess.get_file_as_string(o.dir + "/host.seen").split("\n"); var kinds := {}
	for q in h: kinds[q.get_slice(" ", 0) + " " + q.get_slice(" ", 1)] = 1
	print("   moves: host ", h.size(), ", friend ", seen.size(), "; ", kinds.keys())
	ok(h.size() > 10 and "\n".join(h) == "\n".join(seen), "the moves differ\n host %s\n here %s" % [h, seen])
	# what he earns in mid-wave is on the disk a few seconds later, and at once when the game saves
	var C0: float = S.data.cxp; S.data.cxp = C0 + 777.0; await wait(6.5)
	ok(absf(disk().cxp - C0 - 777.0) < 0.5 , "earned not on the disk: %s" % disk().cxp); ok(disk().maps.has("x"), "campaign gone from the disk")
	S.data.cxp += 100.0; S.persist(); await wait(1.6); ok(absf(disk().cxp - C0 - 877.0) < 0.5, "a save in the battle is not on the disk: %s" % disk().cxp)
	var t0 := Time.get_ticks_usec(); M._bank(); print("   banking takes %.2f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	mark("dying")
func disk() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string(S.SAVE_PATH))
