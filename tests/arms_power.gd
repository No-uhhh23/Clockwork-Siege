extends SceneTree
## How hard each of the captain's weapons really hits: his own rig, moves, shots and Combat against pinned foes in a real battle
## (realm 1, no wave), driven like a player who keeps clicking. For every line and level it prints the damage a second to ONE middling
## foe and to a CROWD of 20, divided by his base damage (dmg_base: level, castle, gear), so lines compare at the same investment.
## Run: godot --headless --fixed-fps 60 --path . --script tests/arms_power.gd -- [--lines=blade,hammer,axe,bow,sling,spear] [--lv=0,10,20,30,40,48] [--secs=10] [--hold] [--gear=N]
## --lv: Weapon Upgrade levels (a form every 10). --hold: the held move (iai dash, leaping slam, whirl, thrown spear).
## --gear: sword upgrade level (its look and blade: 0 = the stick). --throws: the throwables instead (damage per throw).
## Always PASSes; it is a measuring tool. Baselines: HANDOFF "Levelling and weapon power".

const DT := 1.0 / 60.0
var C: Node; var E: Node; var G: Node; var B: Node; var S: Node; var A: Node
var cam: Camera3D
var foes := []
var pins := []
var got := 0.0
var secs := 10.0
var hold := false

func _init() -> void:
	await process_frame
	var o := {"lines": "blade,hammer,axe,bow,sling,spear", "lv": "0,10,20,30,40,48"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	secs = float(o.get("secs", 10)); hold = o.has("hold")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 3: await process_frame
	for n in [["C", "Captain"], ["E", "Enemies"], ["G", "Game"], ["B", "Battle"], ["S", "Save"], ["A", "Arms"]]: set(n[0], root.get_node(n[1]))
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false
	S.data.gear.slots.weapon.u = int(o.get("gear", 15)); S.data.gear.slots.weapon.r = 0
	root.get_node("Armory")._pw = null
	seed(7)
	G.start_battle(0)
	C.player_input = false; C.set_process(false); G.set_physics_process(false); G.set_process(false)
	cam = Camera3D.new(); main.add_child(cam)
	print("ARMS sword in hand at sword upgrade %s: %s" % [o.get("gear", 15), C.rig.weapon_id])
	A.S()
	for k in A.ORDER: S.data.arms.got[k] = 1
	if o.has("throws"):
		for id in A.THROW_ORDER:
			S.data.arms.own[id] = 1
			var line := "THROW %-9s" % id
			for lv in [0, 5, 10, 15]:
				S.data.arms.tlv[id] = lv; A.equip_throw(id); A.sync()
				line += "  lv%2d one %6.1f crowd %6.1f |" % [lv, run(id, false, true), run(id, true, true)]
			print(line)
	else:
		for k in str(o.lines).split(","):
			for lv in str(o.lv).split(","):
				S.data.arms.lv[k] = int(lv); S.data.arms.main = k; A.sync()
				var one := run(k, false, false); var many := run(k, true, false)
				print("ARMS %-6s lv %3d %-22s one %7.1f  crowd %7.1f  (edge %.2f)" % [k, int(lv), A.stage(k).name, one, many, C.arms.edge_mul() if A.melee(k) else 1.0])
	print("ARMS PASS")
	quit()

## n foes standing about p, held there; far = ranged
func lay(crowd: bool, d: float) -> void:
	E.clear(); foes.clear(); pins.clear()
	root.get_node("Combat").clear()
	var P = B.path_for(0)
	var s0: float = P.L * 0.45
	var n := 20 if crowd else 1
	for i in n:
		var e = E.spawn("hitsuji", P, s0 + floorf(i / 5.0) * 2.2, ((i % 5) - 2) * 2.0 if crowd else 0.0, {"hp_mul": 1e7})
		foes.append(e); pins.append([e.s, e.lane0])
	G.step_sim(DT)
	var f = foes[2 if crowd else 0]
	# stand on the castle side of them: they face him
	var dir := Vector2(f.tx, f.tz).normalized() if not is_nan(f.tx) else Vector2(-f.x, -f.z).normalized()
	C.x = f.x + dir.x * (d); C.z = f.z + dir.y * d
	if crowd:   # in front of the first rank (the rank furthest along)
		var q = foes[17]; C.x = q.x + dir.x * d; C.z = q.z + dir.y * d
	C.y = C.ground_y(C.x, C.z); C.vy = 0.0; C.air = false; C.mvx = 0.0; C.mvz = 0.0; C.act = null; C.combo_n = 0; C.mode = "idle"; C.ctl = true

func run(k: String, crowd: bool, thr: bool) -> float:
	var rng: bool = not thr and not A.melee(k)
	seed(11)
	lay(crowd, 14.0 if rng else ((10.0 if k != "fuuma" else 2.6) if thr else 2.2))   # the Fuma Shuriken circles him: foes close in
	var home := Vector2(C.x, C.z)
	for w in C.art.waves: w.t = 99.0
	C.art.waves.clear(); C.art.fury = 0.0; C.art.rage_t = 0.0
	C.refresh_stats()
	var base: float = C.dmg_base
	var t := 0.0; var warm := 1.5 if not thr else 0.0; var tap := 0.0; var h0 := 0.0; var n := 0
	var tot := 0.0
	var dur := warm + (secs if not thr else 9.0)
	var thrown := 0
	while t < dur:
		for e in foes:
			if t < warm: e.hp = e.max_hp
		var tg = foes[17 if crowd else 0]
		var c: Vector3 = Vector3(tg.x, tg.y + float(tg.def.get("center", 0.6)) * tg.scale, tg.z)
		C.cam_yaw = atan2(tg.x - C.x, tg.z - C.z)
		cam.position = Vector3(C.x, C.y + 2.2, C.z); cam.look_at(c); C.camera = cam; C.aim_dir = -cam.global_basis.z   # (Captain._process, off here, sets it in play)
		C.iframe_t = 1.0; C.hp = C.hp_max
		var I: Dictionary = C.inp
		I.move = Vector2.ZERO; I.aim = rng
		if thr:
			if thrown < 1 and t > 0.1: I.throw_hit = true; C.throws.pouch = 9; thrown += 1
		elif rng:
			I.atk = true; I.atk_held += DT
			if t == 0.0: I.atk_down = true
		elif hold:   # hold 1.6 s, let go, 0.5 s to land
			h0 += DT
			if h0 < DT * 1.5: I.atk_down = true; I.atk = true; I.atk_held = 0.0
			elif h0 < 1.6: I.atk = true; I.atk_held += DT
			else: I.atk = false
			if h0 > (4.2 if k == "axe" else 2.3): h0 = 0.0
			if k == "axe": I.atk = true
		else:
			tap -= DT
			I.atk = false
			if tap <= 0.0: tap = 0.16; I.atk_down = true; I.atk = true; I.atk_held = 0.0
		C.step(DT, DT)
		G.step_sim(DT)
		var fx = root.get_node("FX")
		if fx.has_method("update"): fx.update(DT)
		if not rng:   # the lunge doesn't carry him through them: a player keeps his distance
			C.x = lerpf(C.x, home.x, 0.12 if C.act == null or C.act.kind != "iaiDash" else 0.0); C.z = lerpf(C.z, home.y, 0.12 if C.act == null or C.act.kind != "iaiDash" else 0.0)
		for i in foes.size():
			var e = foes[i]
			e.s = pins[i][0]; e.lane0 = pins[i][1]; e.hp += 0.0
			if not e.alive: print("  a dummy died"); 
		t += DT; n += 1
	for e in foes: tot += e.max_hp - e.hp
	C.inp.atk = false; C.inp.aim = false
	return tot / base / (secs if not thr else 1.0)
