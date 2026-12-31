extends SceneTree
## Every weapon the captain can hold, used on real foes on realm 1. Checks that each one makes its own sounds, that every sound asked
## for exists, that his shots mark their hits, and that the view's kick comes back to rest. Prints WEAPONS PASS / FAIL.
##   godot --headless --fixed-fps 60 --path . --script tests/weapon_feel.gd [-- --only=hammer,bow]
## Right with or without --fixed-fps 60 (without it: real time, about 2 minutes for all).
## The game's real mix of the same run (Movie Maker at 60 fps: the audio clock counts on it; --audio draws no 3D, so it is quick):
##   xvfb-run -a godot --rendering-driver opengl3 --path . --write-movie /tmp/w.avi --fixed-fps 60 --resolution 64x36 --script tests/weapon_feel.gd -- --audio

## id, seconds, [line, form] (blade: form < 0 = the look of tier -form - 1), what he does, the sounds it must make
const SEGS := [
	["stick", 2.2, ["blade", -1], "taps", ["capSwStick", "capHitStick"]],
	["sword", 2.2, ["blade", -2], "taps", ["capSwKat", "capHitKat"]],
	["bokken", 2.2, ["blade", -3], "taps", ["capSwBok", "capHitBok"]],
	["katana", 3.0, ["blade", -6], "taps", ["capSwKat", "capHitKat", "capHitKatH"]],
	["iai", 2.6, ["blade", -6], "hold", ["capIaiHold", "capIaiReady", "capIaiGo", "capIaiCut"]],
	["plunge", 2.2, ["blade", -6], "plunge", ["capJump", "capPlunge", "capSlam1"]],
	["dodge", 1.2, ["blade", -6], "dodge", ["capDodge"]],
	["evo", 3.0, ["blade", 3], "taps", ["capSwEvo", "capHitEvo"]],
	["hammer", 3.4, ["hammer", 2], "taps", ["capSwHam", "capHitHam"]],
	["hamcharge", 4.2, ["hammer", 2], "hold3", ["capHamHold", "capHamLv1", "capHamLv2", "capHamLv3", "capHeave", "capSlam3", "capSpike"]],
	["axe", 2.6, ["axe", 1], "taps", ["capSwAxe", "capHitAxe"]],
	["whirl", 3.0, ["axe", 4], "hold", ["capWhirl", "capHitAxe"]],
	["axthrow", 2.6, ["axe", 4], "rmb", ["capAxeThrow", "capAxeCatch"]],
	["bow", 2.6, ["bow", 0], "fire", ["capBow", "rlQuiver", "rlNock", "rlDraw"]],
	["musket", 3.0, ["bow", 1], "aim", ["capMusket", "rlPowder", "rlRam", "rlCock"]],
	["minigun", 3.4, ["bow", 2], "aim", []],
	["twinmini", 3.4, ["bow", 3], "aim", []],
	["fourmini", 3.4, ["bow", 4], "aim", []],
	["sling", 2.8, ["sling", 0], "fire", ["capSling", "rlPouch"]],
	["slingshot", 2.4, ["sling", 1], "fire", ["capSlingshot", "rlBand"]],
	["chistera", 2.4, ["sling", 2], "fire", ["capChistera", "rlBall"]],
	["mortar", 3.0, ["sling", 3], "fire", ["capMortar", "rlPot"]],
	["rockets", 3.0, ["sling", 4], "fire", ["capRocket"]],
	["stab", 2.0, ["spear", 0], "near", ["capSwSpear", "capHitSpear"]],
	["javelin", 2.6, ["spear", 0], "aim", ["capSpear", "rlSpear"]],
	["longgun", 3.0, ["spear", 2], "aim", ["capRifle", "rlCock"]],
	["sniper", 3.6, ["spear", 3], "aim", ["capSniper", "rlBolt", "rlBoltIn"]],
	["siege50", 4.4, ["spear", 4], "aim", ["cap50", "rlVent", "rlCell"]],
	["shuriken", 1.4, ["blade", -6], "throw:shuriken", ["capStar"]], ["kunai", 1.4, ["blade", -6], "throw:kunai", ["capKnife"]],
	["horoku", 1.8, ["blade", -6], "throw:horoku", ["capLob"]], ["chakram", 2.0, ["blade", -6], "throw:chakram", ["capChak"]],
	["fuuma", 2.0, ["blade", -6], "throw:fuuma", ["capFuma"]],
]

## stands in for Sfx on the captain's side: notes what he asks for, then plays it
class Ear extends Node:
	var real: Node
	var heard := {}
	var log_f0 := -1   # --log: print each sound with its time in the film
	func play(n: String, o: Dictionary = {}) -> void:
		heard[n] = int(heard.get(n, 0)) + 1
		if log_f0 >= 0: print("SND %.2f %s" % [Engine.get_process_frames() / 60.0, n])
		if not real._man.has(real.foley_key(n, o)) and not real._man.has(real.synth_key(n, o)) and not real._sting_seq.has(n): heard["?" + n] = 1
		real.play(n, o)
	func mini_drive(k, s, f, dt, h := false, four := false) -> void: real.mini_drive(k, s, f, dt, h, four)
	func set_listener(p: Vector3, r: Vector3, ref := 9.0) -> void: real.set_listener(p, r, ref)
	func warm_keys(k: Array) -> void: real.warm_keys(k)

var C: Node
var E: Node
var ear := Ear.new()
var fails := []
var marks := 0

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game")
	for i in 30: await process_frame
	G.dev_enter(0)
	for i in 20: await process_frame
	C = root.get_node("Captain"); E = root.get_node("Enemies")
	C.player_input = false
	C.look_from_gear = false   # the test picks the blade: a level-up would put his own gear's sword back
	ear.real = root.get_node("Sfx")
	root.add_child(ear); C.overrides["Sfx"] = ear
	G.dev.opts.wall = true
	var only := []
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = Array(a.substr(7).split(","))
	if "--audio" in OS.get_cmdline_user_args(): root.disable_3d = true
	if "--nomusic" in OS.get_cmdline_user_args(): AudioServer.set_bus_mute(AudioServer.get_bus_index("MusicMix"), true)
	if "--log" in OS.get_cmdline_user_args(): ear.log_f0 = Engine.get_process_frames()
	seed(7)
	for sg in SEGS:
		if only.size() and not sg[0] in only: continue
		if E.nearest_n(C.x, C.z, 60, 12).size() < 12:
			for k in ["kohitsuji", "inu", "inu", "usagi", "hitsuji", "ne"]: for j in 2: G.dev.act("s", [k])
			var w := 0.0
			while w < 1.7:   # they walk in
				await process_frame
				w += root.get_process_delta_time()
				C.hp = C.hp_max
		await _seg(sg)
	print("WEAPONS PASS" if fails.is_empty() else "WEAPONS FAIL: %d" % fails.size())
	quit(0 if fails.is_empty() else 1)

func _seg(sg: Array) -> void:
	var line: String = sg[2][0]
	var form: int = sg[2][1]
	var how: String = sg[3]
	var melee: bool = line in ["blade", "hammer", "axe"] or how == "near"
	if form < 0: C.arms.blade_tier = -form - 1
	C.arms.si[line] = maxi(form, 0)
	C.arms.set_main(C, line, maxi(form, 0))
	C.act = null; C.combo_n = 0
	_face(2.4 if melee and not how.begins_with("throw") and how != "rmb" else 12.0)
	for e in E.nearest_n(C.x, C.z, 400, 60): e.hp = minf(e.hp, e.max_hp)
	if melee:   # they outlive the turn (the towers shoot them too), so its last blow still has someone to land on
		for e in E.nearest_n(C.x, C.z, 20, 12): e.hp = maxf(e.hp, 4000.0)
	ear.heard.clear()
	var I: Dictionary = C.inp
	I.atk = false; I.aim = false; I.move = Vector2.ZERO
	var t := 0.0
	var dt := 1.0 / 60.0   # each frame's own length: the run is right with or without --fixed-fps
	var next := 0.15
	var hold: float = { hold = 1.15, hold3 = 2.1 }.get(how, 0.0)
	var top := 0.0
	var done := {}
	var FH = root.get_node("Hud").get("foot")
	var marked := false
	while t < float(sg[1]):
		C.hp = C.hp_max
		_aim()
		match how.get_slice(":", 0):
			"taps", "near":
				if t > 0.8 and melee and fmod(t, 0.8) < dt: _face(2.4)
				I.atk = false
				if t >= next: next = t + 0.36; I.atk_down = true; I.atk = true; I.atk_held = 0.0
			"hold", "hold3":
				if t >= 0.1 and t < 0.1 + hold:
					if not done.has("d"): done.d = 1; I.atk_down = true; I.atk_held = 0.0
					I.atk = true; I.atk_held += dt
				else: I.atk = false
			"plunge":
				if t >= 0.2 and not done.has("j"): done.j = 1; I.jump_hit = true
				I.atk = false
				if t >= 0.5 and not done.has("p"): done.p = 1; I.atk_down = true; I.atk = true; I.atk_held = 0.0
			"dodge": if t >= 0.2 and not done.has("d"): done.d = 1; I.dodge_hit = true; I.move = Vector2(1, 0)
			"rmb": if t >= 0.2 and not done.has("d"): done.d = 1; I.aim_down = true
			"fire", "aim":
				I.aim = how == "aim"
				I.atk = t > 0.5 and (line != "spear" or fmod(t, 0.5) < 0.25)
				if I.atk and fmod(t, 0.5) < dt: I.atk_down = true; I.atk_held = 0.0
			"throw":
				if t >= 0.2 and not done.has("d"): done.d = 1; C.throws.pouch_fill(); C.throws.thr = how.get_slice(":", 1); C.throws.throw_t = 0.0; I.throw_hit = true
		await process_frame
		dt = root.get_process_delta_time()
		t += dt
		top = maxf(top, absf(C._vk.x))
		if FH is Object and float(FH.get("_hit")) > 0.0: marked = true
	I.atk = false; I.aim = false
	var miss := []
	for k in sg[4]: if not ear.heard.has(k): miss.append(k)
	for k: String in ear.heard: if k.begins_with("?"): miss.append("no such sound: " + k.substr(1))
	# (the unaimed bow may honestly miss a walking foe; the aimed guns may not)
	if how in ["fire", "aim"] and not marked and sg[0] in ["musket", "minigun", "twinmini", "fourmini", "longgun", "sniper", "siege50"]: miss.append("no hit marker")
	if top > 9.0: miss.append("view kicks %.1f degrees" % top)
	if not C.ctl or C.mode != "idle": print("   state: ctl %s mode %s paused %s battle %s hp %s" % [C.ctl, C.mode, paused, root.get_node("Battle").get("state"), root.get_node("Battle").get("active")])
	print("%s %s: kick %.1f deg, %s%s" % ["ok  " if miss.is_empty() else "FAIL", sg[0], top, ear.heard, "" if miss.is_empty() else "  MISSING " + str(miss)])
	if miss.size(): fails.append(sg[0])

func _face(d: float) -> void:
	var f: Array = E.nearest_n(C.x, C.z, 400, 1)
	if f.is_empty(): return
	var dir := Vector3(f[0].x - C.x, 0, f[0].z - C.z).normalized()
	C.x = f[0].x - dir.x * d; C.z = f[0].z - dir.z * d
	C.y = C.ground_y(C.x, C.z)
	C.yaw = atan2(dir.x, dir.z); C.cam_yaw = C.yaw

func _aim() -> void:
	var f: Array = E.nearest_n(C.x, C.z, 80, 1)
	if f.is_empty(): return
	var e = f[0]
	C.cam_yaw = atan2(e.x - C.x, e.z - C.z)
	var h: float = e.y + float(C.ev(e.def, "center", 0.6)) * float(C.ev(e, "scale", 1.0)) - (C.y + 1.62 * C.S())
	C.cam_pitch = atan2(h, maxf(1.0, Vector2(e.x - C.x, e.z - C.z).length())) if C.inp.aim or not C.arms.is_melee() else -0.2
