extends SceneTree
## Bodies against the world and each other, in the real game with real numbers: the captain driven through inp (as the keyboard does)
## against rocks, groves, towers, walls, foes, bosses and the edge of the world; knocked about; jumping; foes and troops overlapping.
##   godot --headless --fixed-fps 60 --path . --script tests/physics_test.gd [-- --realm=1] [--only=rocks,edge,...] [--report: measure only]
## Prints ok / FAIL a line and PHYSICS PASS / FAIL.
const DT := 1.0 / 60.0
var C: Node; var G: Node; var B: Node; var W: Node; var E: Node; var Cs: Node; var U: Node; var T: Node
var fails := 0
var only: Array = []
var mi := 0

func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what)
	if not c: fails += 1
func idle() -> void:
	C.inp.move = Vector2.ZERO; C.inp.sprint = false; C.inp.atk = false; C.inp.aim = false; C._clear_hits()
func put(x: float, z: float, yaw: float) -> void:
	C.x = x; C.z = z; C.y = C.ground_y(x, z); C.vy = 0.0; C.air = false; C.mvx = 0.0; C.mvz = 0.0; C.kbx = 0.0; C.kbz = 0.0
	C.act = null; C.cam_yaw = yaw; C.yaw = yaw; C._inside = false; C.mode = "idle"; C.ctl = true; C.hp = C.hp_max; C.dash_cd = 0.0; C.move._p_t = -1.0; idle()
func step(n := 1) -> void:
	for i in n: C.step(DT, DT)
func at() -> Vector2: return Vector2(C.x, C.z)

func _init() -> void:
	await process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = Array(a.substr(7).split(","))
		if a.begins_with("--realm="): mi = int(a.substr(8)) - 1
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 4: await process_frame
	for q in [["C", "Captain"], ["G", "Game"], ["B", "Battle"], ["W", "World"], ["E", "Enemies"], ["Cs", "Castle"], ["U", "Units"], ["T", "Towers"]]: set(q[0], root.get_node(q[1]))
	var S := root.get_node("Save"); S.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}; S.settings().hints = false; S.settings().tips = false; S.settings().intros = false
	S.data.unlocked = 12
	G.start_battle(mi)
	for i in 4: await process_frame
	if G.story.on: G.story.finish()
	C.player_input = false; C.set_process(false); G.set_physics_process(false); B.between_t = 9999.0
	if not C.alive(): C.spawn()
	seed(7)
	for n in ["rocks", "groves", "dash", "bridge", "pads", "towers", "wall", "edge", "ground", "jump", "knock", "foes", "crowd", "boss", "fling", "ring", "clicks", "thrown", "breach", "ledge", "mended", "cheek", "pocket", "aside", "rivers", "land", "coins"]:
		if only.is_empty() or n in only:
			print(n); call("t_" + n)
	print("PHYSICS PASS" if fails == 0 else "PHYSICS FAIL (%d)" % fails)
	quit(1 if fails else 0)

## run him at a round solid from 8 sides; the deepest he gets into it, the biggest one-frame jump, and whether he ends up past it
func _ram(cx: float, cz: float, r: float) -> Dictionary:
	var deep := 0.0; var jump := 0.0; var stuck := 0
	for k in 8:
		var a := k * TAU / 8.0 + 0.13
		put(cx + sin(a) * (r + 5.0), cz + cos(a) * (r + 5.0), a + PI)
		C.inp.move = Vector2(0, 1); C.inp.sprint = true
		for i in 150:
			var p := at(); step(); C.inp.move = Vector2(0, 1); C.inp.sprint = true
			jump = maxf(jump, at().distance_to(p)); deep = maxf(deep, r - at().distance_to(Vector2(cx, cz)))
		if at().distance_to(Vector2(cx, cz) + Vector2(sin(a), cos(a)) * (r + 5.0)) < 6.0: stuck += 1
	return {"deep": deep, "jump": jump, "stuck": stuck}

func t_rocks() -> void:
	var worst := {"deep": 0.0, "jump": 0.0, "stuck": 0}
	for s in W.rock_solids:
		var q := _ram(s[0], s[1], s[2] * 0.9)
		for k in q: worst[k] = maxf(worst[k], q[k])
	ok(worst.deep < 0.25, "he does not run through rocks (%.2f m in at worst)" % worst.deep)
	ok(worst.jump < 0.45, "and is not thrown off them (%.2f m in a frame at most)" % worst.jump)

func t_groves() -> void:   # trees, houses, ruins, basalt
	var n := 0; var worst := 0.0; var jump := 0.0; var seen := {}; var cells: Dictionary = W.solids._g if W.get("solids") else {}
	for c in cells:
		for o in cells[c]:
			if o[8] or seen.has(o) or n >= 60: continue
			seen[o] = 1; n += 1
			for k in 6:
				var a := k * TAU / 6.0 + 0.2; put(o[0] + sin(a) * (o[9] + 4.0), o[1] + cos(a) * (o[9] + 4.0), a + PI); step(30)   # (out of whatever stands there)
				for i in 70:
					var p := at(); C.inp.move = Vector2(0, 1); C.inp.sprint = true; step(); jump = maxf(jump, at().distance_to(p))
					if not C.move._vault.is_empty(): break   # (shut in by basalt: he vaults over it)
					var d := at() - Vector2(o[0], o[1])
					if o.size() > 10: worst = maxf(worst, -W.solids._off(o[10], at())[0])
					elif o[3] == 0.0: worst = maxf(worst, o[2] - d.length())
					else: worst = maxf(worst, minf(o[2] - absf(d.x * o[4] - d.y * o[5]), o[3] - absf(d.x * o[5] + d.y * o[4])))
	ok(n > 0, "trees, ruins and houses are solid things (%d tried of %d)" % [n, W.solids.trunks])
	ok(worst < 0.05 and jump < 0.45, "he does not run through them (%.2f m in, %.2f m a frame at worst)" % [worst, jump])

func t_dash() -> void:   # the fastest moves stop at a tower, a boulder and the wall instead of coming out behind them
	var s: Array = W.rock_solids[0]; var bad := 0
	for k in 8:
		var a := k * TAU / 8.0; put(s[0] + sin(a) * (s[2] + 1.5), s[1] + cos(a) * (s[2] + 1.5), a + PI)
		C.release_iai({"charge": 1.0, "player": true, "t": 1.0}) if C.act == null else null
		for i in 40: step(); if at().distance_to(Vector2(s[0], s[1])) < s[2] * 0.9 - 0.02: bad += 1; break
		if at().distance_to(Vector2(s[0], s[1])) < s[2] * 0.9: bad += 1
	ok(bad == 0, "the iai draw does not pass through a boulder (%d of 8)" % bad)
	bad = 0
	var wr: float = Cs.wall_r()
	for k in 8:
		var a := k * TAU / 8.0 + 0.2; put(sin(a) * (wr + 2.0), cos(a) * (wr + 2.0), a + PI)
		C.release_iai({"charge": 1.0, "player": true, "t": 1.0}); step(40)
		if at().length() < wr + 0.6 or at().normalized().dot(Vector2(sin(a), cos(a))) < 0.3: bad += 1
	ok(bad == 0, "nor through the castle (%d of 8)" % bad)

func t_bridge() -> void:
	if W.bridges.is_empty(): print("  (no bridge here)"); return
	var under := 0.0; var pop := 0.0
	for b in W.bridges:
		for dir in [1.0, -1.0]:
			put(b.x - b.ax * dir * (b.half + 6.0), b.z - b.az * dir * (b.half + 6.0), atan2(b.ax * dir, b.az * dir))
			for i in 60 * 6:
				var y0: float = C.y; C.inp.move = Vector2(0, 1); step(); pop = maxf(pop, absf(C.y - y0))
				if W.bridge_at(C.x, C.z, -0.3): under = maxf(under, W.deck_y(b, C.x, C.z) - C.y)
				if (at() - Vector2(b.x, b.z)).dot(Vector2(b.ax, b.az)) * dir > b.half + 5.0: break
	ok(under < 0.1, "he crosses bridges on their decks (%.2f m under at worst)" % under)
	ok(pop < 0.5, "and steps on and off them (%.2f m in a frame)" % pop)

func t_pads() -> void:
	var on := 0; var n := 0
	for pl in W.plots:
		if pl.tower != null: continue
		n += 1; var a := atan2(pl.x, pl.z); put(pl.x + sin(a) * 6.0, pl.z + cos(a) * 6.0, a + PI)
		for i in 90: C.cam_yaw = atan2(pl.x - C.x, pl.z - C.z); C.inp.move = Vector2(0, 1); C.inp.jump_hit = i == 40 and C.y < pl.y - 0.6; step(); if at().distance_to(Vector2(pl.x, pl.z)) < 0.6: break
		idle(); step(30)
		if absf(C.y - pl.y) < 0.08: on += 1
		else: print("    pad ", pl.i, " (", pl.x, ", ", pl.z, ") y ", pl.y, ": he is at ", at(), " y ", C.y)
	ok(on == n, "he stands on empty plots' pads, not in them (%d of %d)" % [on, n])

## a castle with its outer ring up
func _grown() -> void:
	var S := root.get_node("Save"); S.data.castle.lv = S.data.castle.get("lv", {})
	G.dev_enter(mi)
	G.dev.act("stg", ["=25"])
	if C.player_input: C.player_input = false
	C.set_process(false); G.set_physics_process(false); root.get_node("UI").clear()
	Cs.P.works.walls = 8; Cs.rebuild_perim(true)

func t_ring() -> void:   # a grown castle's outer ring: over it in a leap, never through it
	_grown()
	ok(Cs.sec.size() == 8 and Cs.sec[0].on, "stage 25 has an outer ring")
	if Cs.sec.is_empty(): return
	var over := 0; var low := 9.0; var R: float = Cs.outer_r()
	for k in 8:
		var a := k * TAU / 8.0 + 0.1; put(sin(a) * (R + 5.0), cos(a) * (R + 5.0), a + PI)
		var r0 := at().length()
		for i in 120:
			C.inp.move = Vector2(0, 1); step(); var r := at().length()
			if (r0 - R) * (r - R) <= 0.0 and r0 != r: low = minf(low, C.y - Cs.y)
			r0 = r
		if at().length() < R: over += 1
	ok(over == 8 and low > 1.6, "he vaults it from every side (%d of 8, %.2f m up at its middle)" % [over, low])

func t_towers() -> void:
	var pl = W.plots[0]
	pl.open = true; B.rights = 9; root.get_node("Loot").gold = 1e6
	if pl.tower == null: G.raise_tower(pl, "yagura")
	ok(pl.tower != null, "a tower stands")
	if pl.tower == null: return
	var q := _ram(pl.x, pl.z, 3.0)
	ok(q.deep < 0.2 and q.jump < 0.45, "a tower is solid (%.2f m in, %.2f m a frame)" % [q.deep, q.jump])
	put(pl.x + 3.3, pl.z, 0.0); C.kbx = -14.0
	var d := 0.0
	for i in 40: step(); d = maxf(d, 3.0 - at().distance_to(Vector2(pl.x, pl.z)))
	ok(d < 0.1, "knocked into a tower he stops at it (%.2f m in)" % d)

func t_wall() -> void:
	var wr: float = Cs.wall_r(); var d := 0.0
	for k in 12:
		var a := k * TAU / 12.0; put(sin(a) * (wr + 1.2), cos(a) * (wr + 1.2), a)
		C.kbx = -sin(a) * 16.0; C.kbz = -cos(a) * 16.0
		for i in 40: step(); d = maxf(d, wr + 0.7 - at().length())
	ok(d < 0.1, "knocked against the castle wall he stays outside (%.2f m in)" % d)

func t_edge() -> void:
	var far := 0.0
	for k in 12:
		put(sin(k * TAU / 12.0) * 60.0, cos(k * TAU / 12.0) * 60.0, k * TAU / 12.0)
		for i in 60 * 25: C.inp.move = Vector2(0, 1); C.inp.sprint = true; step()
		far = maxf(far, at().length())
	ok(far < 160.5, "he can not run off the map (%.0f m out after 25 s)" % far)

func t_ground() -> void:   # over hill and bank, all round: the feet follow the ground without a pop, up or down
	var up := 0.0; var where := ""; var hops := 0; var fr := 0
	for k in 24:
		var a := k * TAU / 24.0
		put(sin(a) * 14.0, cos(a) * 14.0, a + 0.35)
		for i in 60 * 7:
			var y0: float = C.y; var p := at(); C.inp.move = Vector2(0, 1); C.inp.sprint = true; step(); fr += 1
			if C.mode != "idle": break
			var mv := maxf(at().distance_to(p), 0.02)
			if absf(C.y - y0) > up: up = absf(C.y - y0); where = "(%.1f, %.1f) %.2f m on, wade %.2f" % [C.x, C.z, mv, C.wade()]
			if C.y > C.floor_at(C.x, C.z) + 0.12: hops += 1
	ok(up < 0.35, "no pop in height (%.2f m in one frame at most, %s)" % [up, where])
	ok(hops < fr * 0.02, "downhill his feet stay on the ground (off it %.1f%% of frames)" % (100.0 * hops / fr))

func t_jump() -> void:
	put(0, 30, 0); C.inp.jump_hit = true; step(); var top := 0.0; var n := 0
	while C.air and n < 200: step(); n += 1; top = maxf(top, C.y - C.ground_y(C.x, C.z))
	ok(top > 1.1 and top < 1.6 and n < 60, "a jump: %.2f m high, %.2f s" % [top, n * DT])

func t_knock() -> void:
	var far := 0.0
	for k in 8:
		var o := Vector2(sin(k * 0.785), cos(k * 0.785)) * 28.0
		put(o.x, o.y, 0); C.kbx = 12.0; step(60); far = maxf(far, at().distance_to(o))
	ok(far > 0.8 and far < 3.0, "a shove moves him %.2f m" % far)

func _foe(id: String, s: float, lane := 0.0) -> Object: return E.spawn(id, W.paths[0], s, lane)
func _sim(n: int) -> void:
	for i in n: G.step_sim(DT)

func t_foes() -> void:
	E.clear(); B.state = "wave"
	var worst := {}
	for id in ids_of("enemy_defs"):
		var e = _foe(id, W.paths[0].L * 0.5)
		if e == null or e.boss or e.kite: E.clear(); continue
		_sim(40)
		if E.list.is_empty() or not e.alive: E.clear(); continue
		var f := Vector2(sin(e.yaw + 1.2), cos(e.yaw + 1.2))
		put(e.x + f.x * 7.0, e.z + f.y * 7.0, e.yaw + 1.2 + PI)
		var deep := 0.0; var jump := 0.0
		for i in 90:
			var p := at(); C.cam_yaw = atan2(e.x - C.x, e.z - C.z); C.inp.move = Vector2(0, 1); C.hp = C.hp_max; step(); _sim(1)
			var r: float = float(e.def.get("rad", 1.0)) * e.scale * 0.62
			deep = maxf(deep, 1.0 - at().distance_to(Vector2(e.x, e.z)) / r); jump = maxf(jump, at().distance_to(p))
		if deep > 0.35 or jump > 0.5: worst[id] = [snappedf(deep, 0.01), snappedf(jump, 0.01)]
		E.clear()
	ok(worst.is_empty(), "walking into each foe he neither sinks in nor is thrown (share of its radius, m a frame): %s" % str(worst))

func t_crowd() -> void:   # a dense crowd at the wall and on the road: how far bodies overlap
	E.clear(); B.state = "wave"
	var ids: Array = ids_of("enemy_defs", ["S", "M", "L"]).slice(0, 8)
	for i in 160: _foe(ids[i % ids.size()], 10.0 + (i / 6) * 1.8, (i % 6 - 2.5) * 1.1)
	var most := 0.0; var bad := 0; var n := 0; var all := 0; var jumps := 0; var prev := {}
	for f in 900:
		B.gate = B.gate_max; _sim(1)
		for e in E.list:
			if prev.has(e) and e.alive and Vector2(e.x, e.z).distance_to(prev[e]) > 0.6:
				jumps += 1; print("    leap %.2f m, %s em %.2f/%.2f sep %.2f thrust %.2f" % [Vector2(e.x, e.z).distance_to(prev[e]), e.id, e.em_t, e.em_d, e.sep, e.thrust_t])
			prev[e] = Vector2(e.x, e.z)
		if f % 60 == 59 and f > 120:   # the first 2 s: they were put down on top of each other
			var q: Array = U.crowd._nat.state()   # the bodies the game itself keeps apart: capsules [E, ax, az, bx, bz, r, m, top, ...]
			for i in q[0].size():
				for j in range(i + 1, q[0].size()):
					var a = q[0][i]; var b = q[0][j]
					if a.boss or b.boss or a.y > q[7][j] or b.y > q[7][i]: continue
					all += 1
					var pp := Geometry2D.get_closest_points_between_segments(Vector2(q[1][i], q[2][i]), Vector2(q[3][i], q[4][i]), Vector2(q[1][j], q[2][j]), Vector2(q[3][j], q[4][j]))
					var r: float = q[5][i] + q[5][j]; var d := pp[0].distance_to(pp[1])
					if d < r: n += 1; most = maxf(most, 1.0 - d / r)
					if d < r * 0.5:
						bad += 1
						if OS.get_cmdline_user_args().has("--who"): print("    %d s %s %s %.0f%% r %.1f wall %s/%s lane %.1f/%.1f sep %.1f/%.1f s %.1f/%.1f v %.1f/%.1f" % [f / 60, a.id, b.id, (1.0 - d / r) * 100, Vector2(a.x, a.z).length(), a.at_wall, b.at_wall, a.lane, b.lane, a.sep, b.sep, a.s, b.s, a.v, b.v])
	ok(bad < n * 0.05 or bad < 40, "foes in a crowd do not stand in each other (%d touching, %d more than half inside, worst %.0f%%)" % [n, bad, most * 100])
	ok(jumps == 0, "and none jumps (%d leaps over 0.6 m a step)" % jumps)
	E.clear()

func t_clicks() -> void:   # no click is lost: during a dodge, and while the axes are out
	E.clear(); C.arms.set_main(C, "blade", 0); put(24.0, 0.0, PI / 2); step(5)
	C.inp.dodge_hit = true; step(); var dod: bool = C.act != null and C.act.kind == "dodge"; step(4)
	C.inp.atk_down = true; step(); var cut := false
	for i in 40: step(); cut = cut or (C.act != null and C.act.kind == "cut")
	ok(dod and cut, "a cut clicked during a dodge comes out after it")
	step(90); var late := false
	for i in 60: step(); late = late or (C.act != null and C.act.kind == "cut")
	ok(not late, "and only once")
	C.arms.set_main(C, "axe", 0); step(5); put(24.0, 0.0, PI / 2)
	C.inp.aim_down = true; step(); var out: bool = not C.art.fly_ax.is_empty(); var ghost := false; var after := false; var n := 0
	while not C.art.fly_ax.is_empty() and n < 300:
		C.inp.atk_down = n % 10 == 0; step(); n += 1
		ghost = ghost or (not C.art.fly_ax.is_empty() and C.act != null and C.act.kind == "cut")
	after = C.act != null and C.act.kind == "cut"
	ok(out and not ghost and after, "no cut with empty hands while the axes fly (%s); the one clicked falls as they come back (%s)" % [ghost, after])
	C.arms.set_main(C, "blade", 0); step(5)

func t_boss() -> void:
	B.state = "wave"
	var worst := {}
	for id in ids_of("boss_defs"):
		E.clear()
		var e = _foe(id, W.paths[0].L * 0.55)
		if e == null: continue
		_sim(20)
		var f := Vector2(sin(e.yaw + 1.3), cos(e.yaw + 1.3)); var r: float = float(e.def.get("rad", 3.0)) * e.scale
		put(e.x + f.x * (r + 6.0), e.z + f.y * (r + 6.0), e.yaw + 1.3 + PI)
		var near := 1e9; var jump := 0.0
		for i in 120:
			var p := at(); C.cam_yaw = atan2(e.x - C.x, e.z - C.z); C.inp.move = Vector2(0, 1); C.hp = C.hp_max; step()
			near = minf(near, at().distance_to(Vector2(e.x, e.z)) / r); jump = maxf(jump, at().distance_to(p))
		if near < 0.35 or jump > 0.6: worst[id] = [snappedf(near, 0.01), snappedf(jump, 0.01), snappedf(r, 0.1)]
	E.clear(); root.get_node("Bosses").clear()
	ok(worst.is_empty(), "bosses are solid (nearest / radius, m a frame, radius): %s" % str(worst))

func t_fling() -> void:   # a hammered foe flies in one arc, and lands on the ground where it then stands
	E.clear(); B.state = "wave"
	var worst := 0.0; var land := 0.0; var n := 0; var who := ""
	var ids: Array = ids_of("enemy_defs", ["S", "M"]).slice(0, 10)
	for id in ids:
		for a in [0.0, 1.6, 3.1, 4.7]:
			var e = _foe(id, W.paths[0].L * 0.5); _sim(30)
			if not e.alive or not C.art.fling(e, sin(a), cos(a), 5.0, 1.5): E.clear(); continue
			n += 1; var p := Vector3(e.x, e.y, e.z); var x0 := p
			var down := 0
			for i in 90:
				_sim(1)
				if not e.alive: break
				var q := Vector3(e.x, e.y, e.z)
				worst = maxf(worst, Vector2(q.x - p.x, q.z - p.z).length()); p = q
				if e.fl_t > 0.0: continue
				down += 1
				if down > 15: break   # (a rabbit hops on by itself later)
				var off: float = absf(e.y - W.ground_y(e.x, e.z))
				if off > land: land = off; who = "%s, hop %.2f" % [id, e.hop_t]
			E.clear()
	ok(n > 0 and worst < 0.5, "%d flung foes: %.2f m in one step at most" % [n, worst])
	ok(land < 0.9, "and they come down on the ground (%.2f m off, %s)" % [land, who])

func ids_of(tb: String, sizes: Array = []) -> Array:
	var out := []
	var T: Variant = root.get_node("KsData").table(tb)
	for d in (T.values() if T is Dictionary else T): if sizes.is_empty() or str(d.get("size", "M")) in sizes: out.append(d.id)
	return out

func t_thrown() -> void:   # nothing throws him: down onto the castle's outer ring as a wide automaton, and touched by a foe inside a grove
	E.clear(); C.arms.set_main(C, "blade", 0)
	if Cs.sec.is_empty() or not Cs.sec[0].on: _grown(); C.arms.set_main(C, "blade", 0)
	var R: float = Cs.outer_r(); var worst := 0.0; var out := 0
	for k in 12:
		for r: float in [R - 1.0, R - 0.3, R + 0.3, R + 1.0]:
			var a := k * TAU / 12.0; put(sin(a) * r, cos(a) * r, a + (PI if k % 2 else 0.0)); C.pilot = _wide(k % 3 == 0)
			C.move._p = at(); C.move._p_t = C.sim_t
			for i in 20:
				var p := at(); C.move.step(1.0 / 30.0); worst = maxf(worst, at().distance_to(p)); C.sim_t += 1.0 / 30.0
			if absf(at().length() - r) > 0.2: out += 1
	C.pilot = null
	ok(worst < 0.5 and out > 24, "the castle's ring eases him out of the stone (%.2f m in a step at most, %d of 48 moved out)" % [worst, out])
	var gr: Array = W.map.groves; worst = 0.0; var n := 0
	for g in gr.slice(0, 8):
		put(g[0], g[1], 0.0); step(20)
		var p := at(); var e = _foe(ids_of("enemy_defs", ["S"])[0], 20.0)
		if e == null: continue
		e.x = p.x + 0.3; e.z = p.y; e.y = C.y; e.spawn_t = 1.0; e.age = 2.0; n += 1; U.crowd.update(1.0 / 30.0); worst = maxf(worst, at().distance_to(p)); E.clear()
	ok(worst > 0.0 and worst < 0.3 or n == 0, "a foe that touches him in a grove does not throw him out of it (%.2f m, %d groves)" % [worst, n])

func _wide(on: bool) -> Variant: return {} if on else null

func t_breach() -> void:   # what splits open inside a breach goes on from there
	E.clear(); B.state = "wave"
	var id := ""
	for k in E.defs: if E.defs[k].get("split") and id == "": id = k
	var e = _foe(id, W.paths[0].L - 2.0); e.in_hole = true; e.past_outer = true; e.hole_k = 1.0
	var had: Array = E.list.duplicate(); E.spill_kids(e, e.def); var kids: Array = E.list.filter(func(q): return not had.has(q))
	ok(kids.size() > 0 and kids.all(func(q): return q.in_hole and q.past_outer), "the little ones of a %s that split inside a breach stay inside (%d)" % [id, kids.size()])
	E.clear(); var n := 0; var bad := 0; var lost := 0   # a great one falls over first, and what comes out of it stands where it stood: before the wall or in the breach
	for k in E.defs:
		var d: Dictionary = E.defs[k]
		if not d.get("split") or not (str(d.get("size")) in ["L", "XL"]) or (d.get("traits") is Dictionary and d.traits.get("kite")): continue
		for hole in [false, true]:
			for a in 2:
				E.clear(); B.state = "wave"; B.gate = B.gate_max
				var g = _foe(k, W.paths[a % W.paths.size()].L - 6.0)
				for i in 120:
					_sim(1); if g.at_wall: break
				if hole: g.in_hole = true; g.past_outer = true
				var was: Array = E.list.duplicate(); E.damage(g, 1e12, "true", null)
				for i in 150:
					var c: Array = E.list.filter(func(q): return not was.has(q))
					if c.size():
						for q in c:
							n += 1
							if hole and not q.in_hole: lost += 1
							if not hole and Vector2(q.x, q.z).length() < Cs.wall_r(): bad += 1
						break
					_sim(1)
	ok(n > 10 and bad == 0 and lost == 0, "great foes that fall at the wall: %d little ones, %d behind the wall, %d forgot they were in a breach" % [n, bad, lost])
	E.clear()

func t_ledge() -> void:   # a dodge off a boulder, up or down the steepest hills: he falls, he is not set down at once (a ram's longest step is 1.75 m, CapMove follows a slope to 0.6 of it: 1.05)
	E.clear(); C.arms.set_main(C, "blade", 0); var worst := 0.0; var n := 0   # (on foot and as an automaton, whose ram covers 1.5 m a step)
	var tops := []
	for s in W.solids._g.values():
		for o in s: if o[8] and o[7] > 1.2 and o[2] > 0.8 and not tops.has(o): tops.append(o)
	for o in tops.slice(0, 12):
		for k in 4: worst = maxf(worst, _dive(o[0], o[1], k * TAU / 4.0, o[6] + o[7])); n += 1
	for r: float in [100.0, 115.0, 130.0, 145.0]:
		for k in 48: worst = maxf(worst, _dive(sin(k * TAU / 48.0) * r, cos(k * TAU / 48.0) * r, k * 2.4)); n += 1
	ok(worst < 1.1, "%d dodges off boulders and down hills: %.2f m up or down in one step at most" % [n, worst])

func _dive(x: float, z: float, a: float, y := NAN) -> float:
	put(x, z, a)
	if not is_nan(y): C.y = y
	step(3); C.inp.move = Vector2(0, 1); var w := 0.0
	C.act = { kind = "dodge", t = 0.0, dur = 0.42, dx = sin(a), dz = cos(a), dist = 8.0, last = 0.0, ram = true, victims = {} }   # (an automaton's ram, 1.5 m a step)
	for i in 14:
		var p: float = C.y; C.step(1.0 / 30.0, 1.0 / 30.0); C.inp.move = Vector2(0, 1); w = maxf(w, absf(p - C.y))
	return w

func t_pocket() -> void:   # a ring of trees or boulders with no way out: he vaults out of it, on foot and as wide as an automaton; a nook he can walk out of holds him as before
	E.clear(); C.arms.set_main(C, "blade", 0)
	var N := 1000; var n := 0; var shut := 0; var free := {}; var seen := {}; var most := 0.0; var most_at := Vector2.ZERO; var bad := []
	for i in N: for j in N:
		var x := -150.0 + i * 0.3; var z := -150.0 + j * 0.3
		if W.solids.near(x, z).size() < 2 or W.solids.push(x, z, 0.45, W.height_at(x, z)).length() < 0.02: free[Vector2i(i, j)] = 1
	for c: Vector2i in free:
		if seen.has(c): continue
		var q: Array[Vector2i] = [c]; seen[c] = 1; var cells: Array[Vector2i] = []
		while not q.is_empty():
			var u: Vector2i = q.pop_back(); cells.append(u)
			for k in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
				if free.has(u + k) and not seen.has(u + k): seen[u + k] = 1; q.append(u + k)
		if cells.size() > 100: continue
		var m: Vector2i = cells[cells.size() / 2]; var p0 := Vector2(-150 + m.x * 0.3, -150 + m.y * 0.3)
		if p0.length() < 16.0 or p0.length() > 140.0: continue
		n += 1
		put(p0.x, p0.y, 0.0); step(6); var from := at()
		for a in 4:   # (he tries every way in turn)
			C.cam_yaw = a * TAU / 4.0
			for i in 90:
				var b := at(); C.inp.move = Vector2(0, 1); step(); if at().distance_to(b) > most: most = at().distance_to(b); most_at = b
			if at().distance_to(from) > 2.0: break
		C.inp.move = Vector2.ZERO; step(30)
		if at().distance_to(from) < 1.5: shut += 1; bad.append("(%.1f, %.1f)" % [from.x, from.y])
	print("  ", n, " pockets ", bad.slice(0, 6), " widest step at ", most_at)
	ok(shut == 0 and most < 0.6, "he gets out of every place that is shut all round (%d of %d held him, %.2f m in a step at most)" % [shut, n, most])

func t_cheek() -> void:   # in a breach's passage he runs along the wall's own thickness: its cheek stops him, it does not shove him out through the stone
	E.clear(); C.arms.set_main(C, "blade", 0)
	var Wl := root.get_node("Walls"); var n := 0; var stone := 0; var worst := 0.0
	if Wl.segs.is_empty(): ok(false, "the castle has wall segments"); return
	for k in 12:
		var sg: Dictionary = Wl.segs[k % Wl.segs.size()]; var r: float = lerpf(Wl.wall_r() - 0.3, Cs.wall_r() - 0.2, (k % 6) / 5.0); var side := 1.0 if k < 6 else -1.0
		sg.hole = true; put(cos(sg.a) * r, sin(sg.a) * r, 0.0); step(4); n += int(C.cap_in)
		for i in 40:
			C.cam_yaw = atan2(-sin(sg.a) * side, cos(sg.a) * side); C.inp.move = Vector2(0, 1)   # (along the wall)
			var p := at(); C.step(1.0 / 30.0, 1.0 / 30.0); worst = maxf(worst, at().distance_to(p))
			if not C.cap_in and at().length() < Cs.wall_r() - 0.2: stone += 1
		C.inp.move = Vector2.ZERO; sg.hole = false; put(0.0, Cs.wall_r() + 8.0, 0.0); step(4)
	ok(n == 12 and stone == 0 and worst < 0.5, "he does not run into the stone beside a breach (%d steps in it, %.2f m in a step at most; %d of 12 stood in one)" % [stone, worst, n])

func t_mended() -> void:   # a breach mends around him: he is eased out of the stone, not thrown
	E.clear(); C.arms.set_main(C, "blade", 0)
	var Wl := root.get_node("Walls"); var worst := 0.0; var out := 0; var n := 0
	if Wl.segs.is_empty(): ok(false, "the castle has wall segments"); return
	for k in 7:
		var sg: Dictionary = Wl.segs[k % Wl.segs.size()]; var r: float = lerpf(Wl.wall_r() - 0.45, Cs.wall_r() + 0.4, k / 6.0)
		sg.hole = true; put(cos(sg.a) * r, sin(sg.a) * r, 0.0); step(4); if C.cap_in: n += 1
		sg.hole = false
		for i in 40:
			var p := at(); C.step(1.0 / 30.0, 1.0 / 30.0); worst = maxf(worst, at().distance_to(p))
		if at().length() > Cs.wall_r() + 0.6: out += 1
	ok(n == 7 and out == 7 and worst < 0.5, "a breach that mends around him eases him out (%.2f m in a step at most; %d stood in it, %d of 7 got out)" % [worst, n, out])

func t_aside() -> void:   # a foe held in a narrow pass by a wide push is flung across the road: it flies there, it does not skip
	E.clear(); B.state = "wave"; var worst := 0.0; var n := 0
	for id in ids_of("enemy_defs", ["S", "M"]).slice(0, 8):
		for sg: float in [-1.0, 1.0]:
			for a in 4:
				var e = _foe(id, W.paths[0].L * 0.5); _sim(10)
				if not e.alive: E.clear(); continue
				e.lane0 = -sg * 8.0; e.lane = e.lane0; e.sep = sg * 8.0   # (as a narrow pass holds one whose lane is far out)
				var t := Vector2(e.tx, e.tz).rotated(-sg * PI / 2.0 + (a - 1.5) * 0.4)
				var o = _foe(id, e.s, 0.3 * sg); o.spawn_t = 1.0; o.age = 2.0   # (a neighbour that pushes it)
				if not C.art.fling(e, t.x, t.y, 5.0, 1.5): E.clear(); continue
				n += 1; var p := Vector2(e.x, e.z)
				for i in 40:
					_sim(1)
					if not e.alive or e.fl_t <= 0.0: break
					worst = maxf(worst, Vector2(e.x, e.z).distance_to(p)); p = Vector2(e.x, e.z)
				E.clear()
	ok(n > 20 and worst < 0.9, "%d foes flung out of a crowd: %.2f m in one step at most" % [n, worst])

func t_rivers() -> void:   # far out the land falls away under a river's level: the water goes down with it, drawn and walked in, and its edges end in the ground
	if W.rivers.is_empty(): print("  (no river)"); return
	var deep := 0.0
	for rv in W.rivers:
		for i in 601:
			var c: Vector2 = W.river_pt(rv, i * 2.0 - 600.0); deep = maxf(deep, W.water_at(c.x, c.y) - W.height(c.x, c.y))
	ok(deep > 0.5 and deep < 1.7, "no river stands over a hollow (%.2f m deep at most)" % deep)
	var A: Array = root.find_child("water", true, false).mesh.surface_get_arrays(0); var P: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var UV: PackedVector2Array = A[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var n := {}
	for i in range(0, ix.size(), 3):
		for e in 3: var a := ix[i + e]; var b := ix[i + (e + 1) % 3]; var k := Vector2i(mini(a, b), maxi(a, b)); n[k] = n.get(k, 0) + 1
	var over := 0.0; var edges := 0
	for k in n:
		if n[k] != 1 or absf(UV[k.x].x) > 600.0 or [P[k.x].x, P[k.x].z, P[k.y].x, P[k.y].z].any(func(c): return absf(c) > 605.0): continue   # (past that is the far country's own land)
		edges += 1
		for s in 5: var p := P[k.x].lerp(P[k.y], s / 4.0); over = maxf(over, p.y - W.height(p.x, p.z))
	ok(edges > 100 and over < 0.3, "and no edge of its water hangs in the air (%.2f m over the land at most, %d edges)" % [over, edges])

func t_land() -> void:   # the far rings of land join without a gap or a step: every edge between them belongs to two triangles with one look
	var n := {}; var look := {}; var worst := 0.0
	for nm in ["far_0", "far_1", "far_2"]:
		var A: Array = root.find_child(nm, true, false).mesh.surface_get_arrays(0); var P: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = A[Mesh.ARRAY_INDEX]
		for i in range(0, ix.size(), 3):
			for e in 3:
				var a := (P[ix[i + e]] * 100.0).round(); var b := (P[ix[i + (e + 1) % 3]] * 100.0).round(); var k := [a, b] if a < b else [b, a]; n[k] = n.get(k, 0) + 1
		for v in P.size():
			var p := (P[v] * 100.0).round(); var r := maxf(absf(P[v].x), absf(P[v].z))
			if r < 130.0 or r > 1500.0: continue
			var c: Color = A[Mesh.ARRAY_COLOR][v]; var q := [A[Mesh.ARRAY_NORMAL][v], Vector3(c.r, c.g, c.b), A[Mesh.ARRAY_TEX_UV][v].x, A[Mesh.ARRAY_TEX_UV2][v].x]
			if look.has(p): var o: Array = look[p]; worst = maxf(worst, maxf(maxf((o[0] - q[0]).length(), (o[1] - q[1]).length()), maxf(absf(o[2] - q[2]), absf(o[3] - q[3]))))
			else: look[p] = q
	var open := 0
	for k in n:
		var r := maxf(absf(k[0].x), absf(k[0].z)) / 100.0
		if n[k] == 1 and r > 125.0 and r < 1500.0: open += 1   # (inside: the field's own seam; outside: the rim of the world)
	ok(n.size() > 20000 and open == 0, "the far land has no open edge (%d of %d)" % [open, n.size()])
	ok(worst < 0.02, "and light, colour and roughness are the same on both sides of a seam (%.3f apart at most)" % worst)
	var off := 0.0
	for i in 400: var a := i * TAU / 400.0; var p := Vector2(sin(a), cos(a)) * 219.9 / maxf(absf(sin(a)), absf(cos(a))); off = maxf(off, absf(W.height(p.x, p.y) - W._height_far(p.x * 1.001, p.y * 1.001)))
	ok(off < 1.0, "and he walks over it without a step (%.2f m)" % off)

func t_coins() -> void:   # foes fall beside every rock, house and tree of the field: no coin comes to rest inside one
	var L := root.get_node("Loot"); var seen := {}; var inside := 0; var n := 0; var deep := 0.0; var far := 0.0; put(0, 0, 0)
	for c in W.solids._g:
		for o in W.solids._g[c]:
			if seen.has(o) or Vector2(o[0], o[1]).length() > 100.0 or Vector2(o[0], o[1]).length() < 25.0: continue
			seen[o] = 1; L.clear()
			for k in 8:
				var a := k * TAU / 8.0; var x: float = o[0] + sin(a) * (o[9] + 0.8); var z: float = o[1] + cos(a) * (o[9] + 0.8)
				if W.solids.push(x, z, 0.35, W.height(x, z)) != Vector2.ZERO: continue   # (nobody stands and falls inside the next one)
				for i in 3: L._coin(x, W.ground_y(x, z) + 0.8, z, 1.0, 4.0, 3.0)
			var from: Array = L.coins.map(func(q): return Vector2(q.x, q.z)); var all: Array = L.coins.duplicate()
			for i in 150: L._tick(DT)
			for i in all.size():
				var q: Object = all[i]
				if q.st != 1: continue   # (somebody took it)
				n += 1; far = maxf(far, from[i].distance_to(Vector2(q.x, q.z)))
				var p: float = W.solids.push(q.x, q.z, 0.05, W.height(q.x, q.z)).length(); deep = maxf(deep, p); inside += int(p > 0.15)
	L.clear()
	ok(n > 200 and inside <= n / 500, "coins come to rest beside solid things, not in them (%d of %d inside, %.2f m at most)" % [inside, n, deep])
	ok(far < 9.0, "and none is thrown far for it (%.1f m at most)" % far)
