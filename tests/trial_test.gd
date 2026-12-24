extends SceneTree
## A trial (scripts/net/trial.gd) played whole by a simple test captain and KsBot's towers, headless; with --check also the record, the pay and the campaign's save.
##   godot --headless --fixed-fps 60 --path . --script tests/trial_test.gd -- --trial=1..12 [--seed=1] [--dodge=0.6] [--check]
const DT := 1.0 / 30.0
const Fighter := preload("res://tests/net_fighter.gd")
var o := {"trial": "1", "seed": "1", "dodge": "0.6"}
var bad := 0
var cam: Camera3D
func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: bad += 1

## at the foe nearest to him that he can hit, from a distance, stepping back from what comes close
func shoot(C: Node, E: Node, steps: int) -> void:
	var tg: Variant = null; var bd := 46.0
	for e in E.list:
		if not e.alive or e.untargetable: continue
		var q := Vector2(e.x - C.x, e.z - C.z).length() + Vector2(e.x, e.z).length() * 0.3
		if q < bd: bd = q; tg = e
	if tg == null: return
	var d := Vector2(tg.x - C.x, tg.z - C.z); var I: Dictionary = C.inp
	C.cam_yaw = atan2(d.x, d.y); cam.position = Vector3(C.x, C.y + 2.2, C.z)
	cam.look_at(Vector3(tg.x, tg.y + float(tg.def.get("center", 0.6)) * tg.scale, tg.z)); C.camera = cam; C.aim_dir = -cam.global_basis.z
	I.atk_down = steps % 12 == 0; I.atk = steps % 12 < 10; I.aim = true; I.atk_held = (steps % 12) * DT; I.sprint = false
	I.move = Vector2(0.4, -1) if d.length() < 9.0 else Vector2(0, 1) if d.length() > 26.0 else Vector2(0.6, 0)

func _who(E: Node, B: Node) -> void:
	var m := {}
	for e in E.list:
		if e.alive: var k: String = "%s r%d" % [e.def.id if "id" in e.def else e.id, int(Vector2(e.x, e.z).length() / 20) * 20]; m[k] = int(m.get(k, 0)) + 1
	print("WAVE ", B.wave, " alive ", m)

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 4: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var C := root.get_node("Captain"); var A := root.get_node("Arms"); var S := root.get_node("Save"); var L := root.get_node("Loot"); var TW := root.get_node("Towers"); var U := root.get_node("UI")
	var Net: GDScript = load("res://scripts/net/ks_net.gd")
	while G.state != "title" or G._loading_up(): await process_frame
	S.dev_on = true; seed(int(o.seed)); C.player_input = false
	var mi := int(o.trial) - 1; S.data.maps[root.get_node("Waves").MAPS[mi].id] = {"won": true, "best": 50, "free": 0}; A.S(); var tok0: int = A.tok(); var before := var_to_str(S.data)
	Net.play_trial(G, mi)
	var M: Node = Net.rival
	while not M.on: await process_frame
	E.quiet = true; root.get_node("FX").process_mode = Node.PROCESS_MODE_DISABLED; C.set_process(false)
	cam = Camera3D.new(); main.add_child(cam)
	var kb: RefCounted = load("res://scripts/game/bot.gd").new(); kb.enable("mix", int(o.seed))
	var gun: bool = not A.melee(A.main()) and not (A.main() == "blade")
	var tap := 0.0; var steps := 0; var was := -1; var low := 1.0; var t0 := 0.0; var kills := 0; var out := ""; var peak := 0; var hp0: float = C.hp_max
	while M.on and M.T < 900.0:
		tap -= DT; steps += 1; paused = false
		Fighter.drive(C, E, tap, Vector2(9999, 9999), 1.0)
		if tap <= 0.0: tap = 0.17
		if gun: shoot(C, E, steps)
		if C.hp < C.hp_max * 0.4 and steps % 20 == 0 and randf() < float(o.dodge): C.inp.dodge_hit = true; C.inp.move = Vector2(0, -1)
		C.step(DT, DT); G.step_sim(DT); M._process(DT); kb.update(DT, G)
		if U.choice_open:   # (a tower that can evolve asks as in any battle)
			var said: Array = U.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)
			check(str(said).contains("evolve"), "a card came up in a trial: %s" % [said]); U.close_choice()
		low = minf(low, B.gate / maxf(1.0, B.gate_max)); peak = maxi(peak, E.list.size())
		if B.wave != was: out += "%d%%@%d " % [low * 100, M.T]; was = B.wave; if o.has("who"): _who(E, B)
		if steps % 300 == 0: await process_frame
	var pow_: float = KsBossRunPower(C, A)
	print("TRIAL %2d %-20s seed %s: %s  %3d s  waves %d  falls %d  castle low %3d%%  towers %d  peak %d foes  his %d of %d kills  hp %d  arm %.0f  gold %d | %s" % [mi + 1, M.TRIALS[mi][0], o.seed, "WON " if M.won else "lost", M.T, M.n, M.falls, low * 100, TW.list.size(), peak, C.kills, B.stats.kills, hp0, pow_, L.gold, out])
	if o.has("check"):
		if not M.won: M.on = true; M._end(true)
		var r: Dictionary = M._snap.get("trials", {}); check(r.size() == 1, "the record is kept: %s" % r)
		M.again(); await process_frame; check(M.on and M.n == 0 and M.falls == 0 and M.best.won, "again starts afresh"); M._end(true); check(M.paid == 0, "paid once only")
		M.leave(); for i in 5: await process_frame
		check(Net.rival == null and G.state == "title", "back at the title")
		check(A.tok() == tok0 + M.PAY[mi] if is_instance_valid(M) else A.tok() > tok0, "a Weapon Upgrade came home (%d to %d)" % [tok0, A.tok()])
		S.data.erase("trials"); S.data.arms.tok = tok0; check(var_to_str(S.data) == before, "the campaign's save is as it was")
		var N: Script = load("res://scripts/game/omen_now.gd"); check(N.tower == 1.0 and N.wall == 1.0 and N.gold == 1.0 and root.get_node("Armory").boons.is_empty(), "the rule is gone")
		U.campaign(); await process_frame; check(U.mode == "campaign", "the map opens")
	print("TRIAL ", "PASS" if bad == 0 else "FAIL"); quit(bad)
func KsBossRunPower(C: Node, A: Node) -> float: return load("res://scripts/net/boss_run.gd").power(C, A)
