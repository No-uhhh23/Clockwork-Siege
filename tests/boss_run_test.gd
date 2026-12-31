extends SceneTree
## Boss Run (scripts/net/boss_run.gd) played whole by a simple test captain, headless, for captains of several strengths; then the record,
## a run that is lost, and the campaign's save, which must come back as it was.
##   godot --headless --fixed-fps 60 --path . --script tests/boss_run_test.gd -- [--case=new|mid|high] [--main=blade] [--full] [--seed=1] [--dodge=0.6]
const DT := 1.0 / 30.0
const Fighter := preload("res://tests/net_fighter.gd")
const CASES := {"new": [0, 0.0], "mid": [16, 6000.0], "high": [44, 60000.0]}
var o := {"case": "mid", "main": "blade", "seed": "1", "dodge": "0.6"}
var bad := 0
var M_shells: Array = []

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: bad += 1

## a blow is about to land where he stands
func danger(e: Variant, C: Node) -> bool:
	var s: Variant = e.boss_state
	for q in M_shells:
		if q.t < 0.16 and Vector2(q.p.x - C.x, q.p.z - C.z).length() < 3.6: return true
	if not (s is Dictionary): return false
	var Bo := root.get_node("Bosses")
	if s.get("qk") is Dictionary and s.qk.w - s.qk.t < 0.16: return true
	var W: Variant = s.get("sw")
	if not (W is Dictionary) or W.hit: return false
	var left: float = W.wind + W.strike - W.t
	if left > 0.16 or not W.has("style"): return false
	var A: Dictionary = Bo.g_area(e, W, e.scale)
	return A.is_empty() or Bo.g_in(A, C.x, C.z, 0.0) > 0.0

## from 16 m, the string held, giving ground as it comes
func shoot(e: Variant, C: Node, cam: Camera3D) -> void:
	var d := Vector2(e.x - C.x, e.z - C.z); var I: Dictionary = C.inp
	C.cam_yaw = atan2(d.x, d.y); cam.position = Vector3(C.x, C.y + 2.2, C.z)
	cam.look_at(Vector3(e.x, e.y + float(e.def.get("center", 3.0)) * e.scale, e.z)); C.camera = cam; C.aim_dir = -cam.global_basis.z
	I.atk_down = not I.atk or I.atk_held == 0.0; I.atk = true; I.aim = true; I.atk_held += DT; I.sprint = false
	I.move = Vector2(0.5, -1) if d.length() < 13.0 else Vector2(0, 1) if d.length() > 24.0 else Vector2(1, 0)

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var C := root.get_node("Captain"); var A := root.get_node("Arms"); var S := root.get_node("Save"); var U := root.get_node("UI"); var picks: Array = []; var Net: GDScript = load("res://scripts/net/ks_net.gd")
	while G.state != "title" or G._loading_up(): await process_frame
	S.dev_on = true; seed(int(o.seed)); C.player_input = false
	S.data.capXp = CASES[o.case][1]
	for k in A.ORDER: S.data.arms.got[k] = 1; S.data.arms.lv[k] = CASES[o.case][0]
	S.data.arms.main = o.main; A.sync()
	var before := var_to_str(S.data)
	Net.play_boss_run(G)
	var M: Node = Net.rival
	while not M.on: await process_frame
	E.quiet = true; root.get_node("FX").process_mode = Node.PROCESS_MODE_DISABLED
	C.set_process(false)
	print("captain: hp %d  armour %d  dmg_base %.1f  arm %.0f a second" % [C.hp_max, C.armor, C.dmg_base, M.power(C, A)])
	var far: bool = o.main in ["bow", "sling"]; var cam := Camera3D.new()
	if far: main.add_child(cam)
	var tap := 0.0; var was := -1; var t0 := 0.0; var hp_low := 1.0; var steps := 0; var roll := 0.0; var gate0: float = B.gate
	while M.on and M.T < 1500.0:
		tap -= DT; roll -= DT; steps += 1; paused = false
		Fighter.drive(C, E, tap, Vector2(9999, 9999), 1.0)
		if tap <= 0.0: tap = 0.17
		if far and M.foe != null: shoot(M.foe, C, cam)
		M_shells = M._shells
		if M.foe != null and roll <= 0.0 and danger(M.foe, C):
			roll = 0.6
			if randf() < float(o.dodge): C.inp.dodge_hit = true; C.inp.move = Vector2(0, -1) if randf() < 0.5 else Vector2(1, 0)
		if U.choice_open: picks.append(M.CARDS[M.dealt[0]][0]); U._choice_pick.call(0)
		C.step(DT, DT); G.step_sim(DT); M._process(DT)
		hp_low = minf(hp_low, C.hp / C.hp_max)
		if M.i != was:
			if was >= 0: print("  %-9s %5.1f s   life %3d%%, lowest %3d%%   falls %d   castle %3d%%" % [M.ORDER[was], M.splits[was], C.hp / C.hp_max * 100, hp_low * 100, M.falls, B.gate / gate0 * 100])
			was = M.i; hp_low = 1.0
		if steps % 300 == 0: await process_frame
	print("BOSSRUN %s %s seed %s: %s, %d of 10, %.0f s, %d falls, lost to %s" % [o.case, o.main, o.seed, "won" if M.won else "lost", M.i, M.T, M.falls, "-" if M.won else M.ORDER[M.i]])
	check(M.won != null, "the run came to an end")
	var reach: int = M.i; print("  cards ", picks, "  hearts ", M.hearts_in(M.clean)); var clean: int = M.clean
	check(not M.won or M.falls < 3, "no more than three hearts")
	if not o.has("full"):
		M.again(); await process_frame
		check(M.on and M.i == 0 and M.falls == 0 and M.best.reach == reach, "again starts from the first engine and knows the record")
		for i in 260: C.step(DT, DT); G.step_sim(DT)
		check(M.foe != null and M.foe.alive, "the first engine comes")
		for i in 3: C.knock_out(); C.step(DT, DT)
		var third := Time.get_ticks_msec()   # (it ends 1.6 s of the game's own time after the third: frames say nothing when it runs without --fixed-fps)
		while M.on and Time.get_ticks_msec() - third < 10000: await process_frame
		check(not M.on and M.won == false and M.falls == 3, "three falls end a run")
	M.leave()
	for i in 5: await process_frame
	check(Net.rival == null and G.state == "title", "back at the title")
	var rec: Dictionary = S.data.get("bossrun", {}); S.data.erase("bossrun")
	check(int(rec.get("reach", -1)) == reach, "the record is kept: %s" % rec)
	check(int(rec.get("clean", -1)) == clean and root.get_node("Armory").boons.is_empty(), "his hearts are kept, the cards are gone")
	check(var_to_str(S.data) == before, "the campaign's save is as it was")
	print("BOSS RUN ", "PASS" if bad == 0 else "FAIL"); quit(bad)
