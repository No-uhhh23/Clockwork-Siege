extends SceneTree
## How long the golden ram lasts: him alone on foot with each line and level, aiming like a person (behind by a quarter second, a little off), sprinting after it;
## then a castle full of towers nobody sits in. Always PASSes: a measuring tool.
## godot --headless --fixed-fps 60 --path . --script tests/ram_chase.gd -- [--lines=blade,bow] [--lv=0,20,40] [--n=2 chases each] [--realm=1] [--off=0.02 rad] [--towers]
const DT := 1.0 / 60.0
var C: Node; var E: Node; var G: Node; var B: Node; var S: Node; var A: Node; var W: Node; var T: Node; var P: Node; var R: RefCounted
var cam: Camera3D
var off := 0.02
var side := 1.0
func _init() -> void:
	await process_frame
	var o := {"lines": "blade,hammer,axe,bow,sling,spear", "lv": "0,20,40", "n": "2", "realm": "1"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	off = float(o.get("off", 0.02))
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	for i in 3: await process_frame
	for n in [["C", "Captain"], ["E", "Enemies"], ["G", "Game"], ["B", "Battle"], ["S", "Save"], ["A", "Arms"], ["W", "World"], ["T", "Towers"], ["P", "Possess"]]: set(n[0], root.get_node(n[1]))
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false; S.data.gear.slots.weapon.u = 15; S.data.gear.slots.weapon.r = 0; root.get_node("Armory")._pw = null
	seed(7); G.start_battle(int(o.realm) - 1)
	C.player_input = false; C.set_process(false); G.set_physics_process(false); G.set_process(false); R = G.gold_ram; R.ask = true
	cam = Camera3D.new(); main.add_child(cam); A.S(); B.gate_max = 1e9; B.gate = 1e9
	for k in A.ORDER: S.data.arms.got[k] = 1
	for p in B.paths: print("  road: %.0f m inside the banners, %.0f before them" % [p.L - p.ext_s, p.ext_s])
	if o.has("towers"): await castle(); print("RAM CHASE PASS"); quit(); return
	for k in str(o.lines).split(","):
		for lv in str(o.lv).split(","):
			for q in A.ORDER: S.data.arms.lv[q] = 0
			S.data.arms.lv[k] = int(lv); S.data.arms.main = k; A.sync(); C.refresh_stats(); var line := ""
			for i in int(o.n): line += "  " + chase(A.melee(k), i)
			print("CHASE %-6s lv %2d %-20s%s" % [k, int(lv), A.stage(k).name, line])
	print("RAM CHASE PASS"); quit()

func out(i: int) -> Foe:
	E.clear(); R.e = null; root.get_node("Combat").clear(); seed(i * 31 + 5); R._earned = 500.0; R.let_out(); return R.e

func chase(melee: bool, i: int) -> String:
	var e := out(i); C.x = 0.0; C.z = 16.0; C.y = C.ground_y(C.x, C.z); C.act = null; C.mode = "idle"; C.ctl = true; var b0: int = R.broken
	var t := 0.0; var first := -1.0; var tap := 0.0; var seen := []; var low := 1.0; var on := 0.0; var top := 0.0
	while R.e == e and t < 120.0:
		var d := Vector2(e.x - C.x, e.z - C.z); var far := d.length(); seen.append(Vector3(e.x, e.y + 0.9, e.z))
		if seen.size() > 15: seen.pop_front()
		var vel: Vector3 = (seen[-1] - seen[0]) / maxf(DT, (seen.size() - 1) * DT); var I: Dictionary = C.inp; C.iframe_t = 1.0; C.hp = C.hp_max
		top = maxf(top, absf(R.v)); var at: Vector3
		if melee: at = seen[0] + vel * 0.3
		else: at = seen[0] + vel * (0.25 + far / 60.0)
		if fmod(t, 0.7) < DT: side = randf_range(-1.0, 1.0)
		cam.position = Vector3(C.x, C.y + 2.2, C.z); cam.look_at(at); cam.rotate_y(off * side); C.camera = cam; C.aim_dir = -cam.global_basis.z; C.cam_yaw = atan2(C.aim_dir.x, C.aim_dir.z)
		I.move = Vector2.ZERO; I.sprint = false; I.aim = false; I.atk = false
		if melee:
			if far > 2.6: I.move = Vector2(0, 1); I.sprint = true
			tap -= DT
			if far < 4.0 and tap <= 0.0: tap = 0.16; I.atk_down = true; I.atk = true; I.atk_held = 0.0
		elif far > 45.0: I.move = Vector2(0, 1); I.sprint = true
		else:
			I.aim = true; I.atk = true; I.atk_held = float(I.atk_held) + DT
			if on == 0.0 or fmod(t, 0.3) < DT: I.atk_down = true
			on += DT
		C.step(DT, DT); G.step_sim(DT)
		if C.mode == "down": C.mode = "idle"
		if first < 0.0 and e.hp < e.max_hp: first = t
		low = e.hp / e.max_hp; t += DT
	return "%s %3.0fs (first hit %2.0fs, top %.0f m/s)%s" % ["BROKEN" if R.broken > b0 else "away  ", t, first, top, "" if R.broken > b0 else " left %2.0f%%" % (100.0 * low)]

func castle() -> void:
	var V: Dictionary = root.get_node("KsData").table("vows"); var ids := V.keys(); var n := 0; C.x = 300.0
	for p in W.plots: p.open = true; T.build(p, P.form_path(V[ids[(n * 7 + 3) % ids.size()]].form)); n += 1
	for i in 4:
		var e := out(i); var t := 0.0
		for j in 60: E.spawn("ne", e.path, e.path.ext_s * 0.9 + j * 1.2, randf_range(-2, 2), {"hp_mul": 1e5})
		while R.e == e and t < 120.0: G.step_sim(DT); t += DT
		print("TOWERS %d of them, foes all round: gone after %.0f s with %.0f%% of its life" % [n, t, 100.0 * maxf(0.0, e.hp) / e.max_hp])
