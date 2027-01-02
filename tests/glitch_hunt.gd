extends SceneTree
## A messy player (cuts, dodges, jumps, throws, axes, bows, hops into towers and out, leads a barracks) in a real battle built by the bot,
## while everything on the field is watched each step for what must never happen: numbers gone wrong, bodies under the ground, inside
## towers, rocks or the castle, jumping, standing stuck, a captain who does not answer the keys, coins out of reach, waves that never end.
##   godot --headless --fixed-fps 60 --path . --script tests/glitch_hunt.gd -- [--realm=1] [--wave=1 start there] [--secs=180 game time] [--seed=1] [--lv=1 captain level] [--endless: on after the victory] [--ngp=1]
## Prints each kind of glitch once with where and how often, then GLITCH HUNT CLEAN / FOUND.
const DT := 1.0 / 30.0
var C: Node; var G: Node; var B: Node; var W: Node; var E: Node; var Cs: Node; var U: Node; var T: Node; var L: Node; var P: Node; var S: Node; var A: Node
var found := {}
var t := 0.0
var mute := 0.0    # game time until which jumps of his are meant (hops, respawn)

func flag(kind: String, what: String) -> void:
	if not found.has(kind): found[kind] = [0, "t%.1f w%d %s" % [t, B.wave, what]]
	found[kind][0] += 1

func _init() -> void:
	await process_frame
	var o := {"realm": "1", "wave": "1", "secs": "180", "seed": "1", "lv": "1", "endless": "", "ngp": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 4: await process_frame
	for q in [["C", "Captain"], ["G", "Game"], ["B", "Battle"], ["W", "World"], ["E", "Enemies"], ["Cs", "Castle"], ["U", "Units"], ["T", "Towers"], ["L", "Loot"], ["P", "Possess"], ["S", "Save"], ["A", "Arms"]]: set(q[0], root.get_node(q[1]))
	S.data.story = {"intro": 99, "seen": 1, "lessons": 1, "done": 1, "n": 9}
	for k in ["intros", "tips", "hints"]: S.settings()[k] = false
	S.settings().autoWave = true
	var mi := int(o.realm) - 1; S.data.unlocked = 12
	S.data.castle = Cs.expected_castle(mi, false); A.S()
	for l in ["blade", "hammer", "axe", "bow", "sling", "spear"]: S.data.arms.got[l] = 1; S.data.arms.lv[l] = int(o.lv) / 2
	S.data.capXp = 0.0
	for l in range(1, int(o.lv)): S.data.capXp += C.cap_lv_need(l)
	if o.ngp != "": S.data.ngp = int(o.ngp)
	seed(int(o.seed) * 101 + mi)
	G.start_battle(mi)
	for i in 4: await process_frame
	if G.story.on: G.story.finish()
	G.set_physics_process(false); G.bot.enable("random", int(o.seed) * 7 + mi); B.sword_start = false
	for pl in W.plots:
		if pl.tower == null: pl.open = int(pl.get("lvl", 1)) <= B.plot_tier
	if int(o.wave) > 1: B.wave = int(o.wave) - 1; L.gold += 400.0 * int(o.wave)
	if not C.alive(): C.spawn()
	C.player_input = false; C.set_process(false); A.sync(); C.refresh_stats(); C.hp = C.hp_max
	var R := RandomNumberGenerator.new(); R.seed = int(o.seed)
	var nodes0 := 0; var n := 0; var t0 := Time.get_ticks_msec()
	while t < float(o.secs) and B.active and Time.get_ticks_msec() - t0 < 240000:
		_play(R)
		var c0 := Vector3(C.x, C.y, C.z); var m0: String = C.mode
		C.step(DT, DT); G.step_sim(DT); t += DT; n += 1
		B.gate = maxf(B.gate, B.gate_max * 0.4)
		if B.state == "victory" and o.endless != "": B.continue_free(); G.resume_control(); print("  (endless from wave %d)" % B.wave)
		_watch_cap(c0, m0); _watch_foes()
		if n % 10 == 0: _watch_troops(); _watch_loot()
		if n % 30 == 0: await process_frame   # timers, tweens, freed nodes
		if n == 1800: nodes0 = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	print("GLITCH realm %s: %.0f s of battle, wave %d %s, kills %d, towers %d, nodes %d -> %d, hits taken %.0f" % [o.realm, t, B.wave, B.state, B.stats.kills, T.list.size(), nodes0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), C.hp_max - C.hp])
	for k in found: print("  GLITCH %-28s x%d  first: %s" % [k, found[k][0], found[k][1]])
	print("GLITCH HUNT ", "CLEAN" if found.is_empty() else "FOUND %d kinds" % found.size())
	quit(0 if found.is_empty() else 1)

# ------------------------------------------------------------------------- the player
var tap := 0.0; var idea := 0.0; var plan := "fight"; var wan := Vector2.ZERO; var plan_t := 0.0
func _play(R: RandomNumberGenerator) -> void:
	var I: Dictionary = C.inp
	C._clear_hits(); I.atk = false; I.move = Vector2.ZERO; I.sprint = false; I.aim = false
	if C.mode == "down" or C.mode == "leap": return
	if C.mode == "tower" or P.active != null and C.cmd == null:
		plan_t -= DT
		if plan_t <= 0.0:
			mute = t + 3.0
			if P.active != null: P.exit("foot")
			else: C.leave_tower(true)
		return
	if not C.ctl: C.take_control(); mute = t + 0.5
	if try_n >= 0:
		try_t += DT
		if try_t > 0.5: try_t = 0.0; try_n += 1
		C.cam_yaw = try_yaw + [1, -1, 2, -2, 3, -3, 4, 0][mini(try_n, 7)] * PI / 4.0; I.move = Vector2(0, 1); return
	idea -= DT; tap -= DT
	if idea <= 0.0:
		idea = R.randf_range(1.5, 5.0); var r := R.randf()
		plan = "fight" if r < 0.6 else "wander" if r < 0.75 else "swap" if r < 0.88 else "tower" if r < 0.95 else "squad"
		wan = Vector2(R.randf_range(-1, 1), R.randf_range(-1, 1)).normalized() * R.randf_range(20, 150)
		if plan == "swap": C.arms.set_main(C, ["blade", "hammer", "axe", "bow", "sling", "spear"][R.randi() % 6], R.randi() % 5); plan = "fight"
		if plan == "tower" or plan == "squad":
			var c: Array = T.list.filter(func(q): return q.form and (q.branch == "A") == (plan == "squad"))
			if c.size() and C.cmd == null:
				var tw = c[R.randi() % c.size()]; mute = t + 6.0; plan_t = R.randf_range(1.0, 4.0); C.start_leap(tw, true); return
			elif C.cmd != null: mute = t + 1.0; P.exit("foot")
			plan = "wander"
	var goal := wan
	if plan == "fight":
		var tg = null; var bd := 1e9
		for e in E.list:
			if e.alive and not e.untargetable:
				var k: float = Vector2(e.x - C.x, e.z - C.z).length() + Vector2(e.x, e.z).length() * 0.3
				if k < bd: bd = k; tg = e
		if tg != null: goal = Vector2(tg.x, tg.z)
	var d := goal - Vector2(C.x, C.z)
	C.cam_yaw = atan2(d.x, d.y) + R.randf_range(-0.1, 0.1)
	if d.length() > 2.2: I.move = Vector2(0, 1); I.sprint = d.length() > 9.0
	if plan == "fight" and d.length() < (4.0 if C.arms.is_melee() else 40.0) and tap <= 0.0:
		tap = R.randf_range(0.1, 0.5); I.atk_down = true; I.atk = true; I.atk_held = 0.0
	elif R.randf() < 0.3 and tap > 0.0 and C.act != null: I.atk = true; I.atk_held = 0.4
	if R.randf() < 0.02: I.jump_hit = true
	if R.randf() < 0.02: I.dodge_hit = true
	if R.randf() < 0.01: I.aim_down = true
	I.aim = R.randf() < 0.1
	if R.randf() < 0.01: I.throw_hit = true

# ------------------------------------------------------------------------- the watch
var act_t := 0.0; var act_was = null; var still_t := 0.0
var try_n := -1; var try_t := 0.0; var try_at := Vector2.ZERO; var try_yaw := 0.0; var try_why := ""
func _bad(v: float) -> bool: return is_nan(v) or is_inf(v) or absf(v) > 2000.0
func _watch_cap(c0: Vector3, m0: String) -> void:
	var at := Vector3(C.x, C.y, C.z); var where := "%s act %s at (%.1f, %.1f, %.1f)" % [C.mode, C.act.kind if C.act else "-", C.x, C.y, C.z]
	if _bad(C.x) or _bad(C.y) or _bad(C.z): flag("captain lost", where); C.x = 0.0; C.z = 16.0; C.y = 0.0; return
	if C.mode != "idle" or m0 != "idle" or t < mute: act_t = 0.0; still_t = 0.0; try_n = -1; return
	var step := Vector2(at.x - c0.x, at.z - c0.z).length()
	var fast: float = 0.9 if C.act == null else 3.9 if C.act.kind == "iaiDash" else 3.0   # (a full iai covers 7.8 m in 0.11 s)
	if step > fast: flag("captain jumps", "%.2f m in a step, %s from %s plan %s cmd %s" % [step, where, c0, plan, C.cmd != null])
	if absf(at.y - c0.y) > 1.3: flag("captain jumps up/down", "%.2f m, %s" % [at.y - c0.y, where])
	if at.y < W.height_at(at.x, at.z) - 0.4: flag("captain under the ground", "%.2f m, %s floor %.2f was %s air %s br %s water %.1f" % [W.height_at(at.x, at.z) - at.y, where, C.floor_at(at.x, at.z), c0, C.air, W.bridge_at(at.x, at.z, 0.4) != null, W.water_at(at.x, at.z)])
	if C.act != null and is_same(C.act, act_was): act_t += DT
	else: act_t = 0.0
	act_was = C.act
	if act_t > 6.0: flag("captain's move never ends", where); act_t = 0.0
	still_t = still_t + DT if C.inp.move != Vector2.ZERO and step < 0.01 and C.act == null else 0.0
	# pushing into the nook between two boulders is no glitch as long as another way leads out: he tries the others first, half a second each
	if still_t > 3.0 and try_n < 0: try_n = 0; try_t = 0.0; try_at = Vector2(at.x, at.z); try_yaw = C.cam_yaw; try_why = where + " wants yaw %.2f plan %s ctl %s cmd %s mv (%.2f, %.2f) inp %s near %s solids %s pilot %s tower %s plot %s" % [C.cam_yaw, plan, C.ctl, C.cmd != null, C.mvx, C.mvz, C.inp.move, E.list.filter(func(e): return e.alive and Vector2(e.x - C.x, e.z - C.z).length() < 3.0).map(func(e): return "%s %.1f,%.1f" % [e.id, e.x - C.x, e.z - C.z]), W.solids.near(C.x, C.z).filter(func(o): return Vector2(o[0] - C.x, o[1] - C.z).length() < o[9] + 2.0).map(func(o): return "%.2f,%.2f r %.2f h %.1f" % [o[0] - C.x, o[1] - C.z, o[2], o[7]]), C.pilot != null, T.list.map(func(q): return snappedf(Vector2(q.x - C.x, q.z - C.z).length(), 0.1)).min(), W.plots.map(func(q): return snappedf(Vector2(q.x - C.x, q.z - C.z).length(), 0.1)).min()]
	elif try_n >= 0:
		if Vector2(at.x, at.z).distance_to(try_at) > 1.2: print("  (t%.0f: he leaned on something; %d other ways tried until he was off: %s)" % [t, try_n, try_why]); try_n = -1
		elif try_n > 7: flag("captain held fast", try_why); try_n = -1
	for tw in T.list:
		if C.cmd != tw and at.y < tw.y + 2.0 and Vector2(tw.x - at.x, tw.z - at.z).length() < 1.4: flag("captain inside a tower", where)
	if not C.cap_in and Vector2(at.x, at.z).length() < Cs.wall_r() - 0.8 and at.y < 3.0: flag("captain inside the castle", where + " r %.2f wall %.2f was %s mode %s inside %s in_t %.2f holes %s ctl %s cmd %s pilot %s air %s plan %s" % [Vector2(at.x, at.z).length(), Cs.wall_r(), c0, m0, C._inside, C.sim_t - C._in_t, root.get_node("Walls").holes().map(func(g): return snappedf(g.a, 0.01)), C.ctl, C.cmd != null, C.pilot != null, C.air, plan])

var foe := {}   # foe -> [pos, still time, wall time]
func _watch_foes() -> void:
	var now := {}
	for e in E.list:
		if not e.alive: continue
		var id: String = "%s%s" % [e.id, " boss" if e.boss else ""]
		var w := "%s at (%.1f, %.1f, %.1f) s %.1f" % [id, e.x, e.y, e.z, e.s]
		if _bad(e.x) or _bad(e.y) or _bad(e.z) or is_nan(e.hp): flag("foe lost", w); continue
		var q: Array = foe.get(e, [Vector2(e.x, e.z), 0.0, e.y, e.s, e.sep])
		var p := Vector2(e.x, e.z); var step := p.distance_to(q[0])
		if step > 1.6 and e.age > 0.5 and not e.kite: flag("foe jumps", "%.1f m, %s fl %.2f was s %.1f sep %.1f->%.1f hop %s v %.1f em %.2f/%.2f stag %.2f lunge %.2f his %s %s at %.1f m r %.1f->%.1f road %s hole %s out %s from (%.1f, %.1f) by (%.1f, %.1f) age %.2f in air %.1f was %s" % [step, w, e.fl_t, q[3], q[4], e.sep, e.get("hop_t"), e.v, e.em_t, e.em_d, e.stagger_t, e.lunge_t, C.arms.main, C.act.kind + " " + str(C.act.get("M", {}).get("id", "")) if C.act else "-", p.distance_to(Vector2(C.x, C.z)), q[0].length(), p.length(), _end(e), e.in_hole, e.past_outer, q[0].x, q[0].y, e.em_x, e.em_z, e.age, e.y - W.height_at(e.x, e.z), q[5] if q.size() > 5 else []])
		var g: float = W.height_at(e.x, e.z); var deck: float = maxf(g, W.ground_y(e.x, e.z))
		if not e.kite and e.y < g - 0.8 and e.spawn_t >= 1.0: flag("foe under the ground", "%.1f m, %s" % [g - e.y, w])
		if not e.kite and e.y > deck + 6.0 and e.fl_t <= 0.0 and e.em_t >= e.em_d and not e.boss: flag("foe in the air", "%.1f m, %s em %.2f/%.2f fl %.2f hop %.2f lift was %.1f" % [e.y - deck, w, e.em_t, e.em_d, e.fl_t, e.hop_t, q[2]])
		if p.length() < Cs.wall_r() - 3.0 and not e.kite and not e.in_hole and e.s < e.path.L: flag("foe inside the castle", w + " r %.1f wall %.1f off %.1f L %.1f lane %.1f sep %.1f at_wall %s last r %.1f fl %.2f em %.2f/%.2f age %.2f hole_k %.2f thrust %.2f end %s" % [p.length(), Cs.wall_r(), e.wall_off, e.path.L, e.lane, e.sep, e.at_wall, q[0].length(), e.fl_t, e.em_t, e.em_d, e.age, e.hole_k, e.thrust_t, _end(e)])
		q[1] = q[1] + DT if step < 0.004 and not e.at_wall and e.blocker == null and e.stun_t <= 0.0 and not e.kite else 0.0
		if q[1] > 12.0: flag("foe stands still", w + " v %.2f want %.2f press %.2f" % [e.v, e.v_want, e.press_t]); q[1] = -60.0
		q[0] = p; q[2] = e.y; q[3] = e.s; q[4] = e.sep; q.resize(6); q[5] = [snappedf(e.em_t, 0.01), snappedf(e.em_d, 0.01), snappedf(e.fl_t, 0.01), snappedf(e.lane, 0.1), e.blocker != null]; now[e] = q
		if e.age > 400.0: flag("foe never dies", w)
	foe = now

## where its road ends, and where the road puts it now
func _end(e) -> String:
	var o := GamePath.Out.new(); var c := GamePath.Out.new(); e.path.at(e.path.L, 0.0, o); e.path.at(e.s, e.lane + e.sep, c)
	return "r %.1f, road %.1f" % [Vector2(o.x, o.z).length(), Vector2(c.x, c.z).length()]

var man := {}
func _watch_troops() -> void:
	var now := {}
	for u in U.list:
		if u.dead or (C.cmd != null and is_same(u.tower.get("cap_unit"), u)): continue   # (his own automaton is where he is)
		var w := "%s at (%.1f, %.1f)" % [u.type if "type" in u else "?", u.x, u.z]
		if _bad(u.x) or _bad(u.z): flag("troop lost", w); continue
		var p := Vector2(u.x, u.z)
		if man.has(u) and u.leap_t <= 0.0 and u.dash_t <= 0.0 and man[u].distance_to(p) > 7.0: flag("troop jumps", "%.1f m, %s" % [man[u].distance_to(p), w + " dash %.2f prowl %s led %s respawn" % [u.dash_t, u.prowl, C.cmd != null and u.tower == C.cmd]])
		now[u] = p
		for tw in T.list:
			if Vector2(tw.x - u.x, tw.z - u.z).length() < 0.9 and u.leap_t <= 0.0: flag("troop inside a tower", w + " its own %s form %s d %.2f r %.2f held %d led %s" % [is_same(tw, u.tower), tw.form, Vector2(tw.x - u.x, tw.z - u.z).length(), u.r, u.held.size(), C.cmd != null and is_same(u.tower, C.cmd)])
		if p.length() < Cs.wall_r() - 1.5: flag("troop inside the castle", w)
	man = now

func _watch_loot() -> void:
	for l in [["coin", L.coins], ["relic", L.relics], ["gear", L.gears]]:
		for c in l[1]:
			var w := "%s at (%.1f, %.1f, %.1f)" % [l[0], c.x, c.y, c.z]
			if _bad(c.x) or _bad(c.y) or _bad(c.z): flag(l[0] + " lost", w); continue
			var r := Vector2(c.x, c.z).length()
			if r > 190.0: flag(l[0] + " off the map", w)
			if l[0] != "coin" and r < Cs.wall_r() - 1.0: flag(l[0] + " inside the castle", w)
			if W.solids and (l[0] != "coin" or c.st == 1):   # (a coin in the air may pass one)
				if W.solids.deep(c.x, c.z, 0.01, c.y) > 0.4: flag(l[0] + " inside a rock or house", w)
