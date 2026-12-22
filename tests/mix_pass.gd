extends Node
## The whole mix, taken apart: the real game (score, effects, the captain's weapons) in one scene at a time, rendered offline, with each
## bus written to its own file, so the balance between them can be measured. No 3D is drawn.
##   xvfb-run -a godot --rendering-driver opengl3 --path . --write-movie /tmp/m.avi --fixed-fps 60 res://tests/mix_pass.tscn -- --scene=surge --out=/tmp/m --sec=24
## scenes: calm (map view, building), light (on foot, 12 foes), surge (a tower on every plot, 400 foes, on foot), map (the same from the map
## view), boss (a real one, with escorts, on foot), menu (title, clicks). For speed put a temporary override.cfg with a 192x108 viewport in the root.
## Writes <out>_music.wav, _sfx.wav, _own.wav, _call.wav (levels as they reach Master, before the master volume) and prints "EV <seconds> <sound>".
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
const WEAPONS := [["blade", -6, "taps"], ["bow", 1, "aim"], ["hammer", 2, "taps"], ["spear", 3, "aim"]]
const WARN := ["warlordIncoming", "bossIncoming", "dreadIncoming", "heartCall", "standCall", "towerHurt", "towerBreak", "gateBreak", "capHurt"]
## the warnings are also copied to a bus nobody hears ("probe"), to see how they stand in the effects ("sfxin" = before the bus compressor)
const PROBE := ["hornWar", "hornBoss", "dreadCall", "heartCall", "standCall", "towerHurt", "towerBreak", "gateBreak", "hornWave", "hornConch", "hornGreat", "bossRoar"]
var arg := {"scene": "surge", "out": "/tmp/mix", "sec": "24", "realm": "3"}
var t := -1.0
var G: Node; var B: Node; var E: Node; var TW: Node; var C: Node; var T: Dictionary
var rec := {}
var _i := 0
var _done := {}
var _next := 0.5
var _w := -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 99; Sfx.process_priority = 100
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: arg[kv[0]] = kv[1]
	seed(7)
	get_tree().root.disable_3d = true
	add_child(load("res://scenes/main.tscn").instantiate())
	for i in 5: await get_tree().process_frame
	G = get_node("/root/Game"); B = get_node("/root/Battle"); E = get_node("/root/Enemies"); TW = get_node("/root/Towers"); C = get_node("/root/Captain")
	T = get_node("/root/KsData").table("towers")
	print("MIX fresh profile: battleMusic %s" % Save.settings().battleMusic)
	if arg.scene != "menu":
		Save.data.story = {"intro": 1}
		Save.settings().intros = false; Save.settings().tips = false; Save.settings().quality = "lite"
		get_node("/root/Perf").apply_settings()
		G.start_battle(int(arg.realm) - 1, null)
		for i in 20: await get_tree().process_frame
		if arg.scene in ["light", "surge", "boss"]:
			C.player_input = false
			if not C.ctl: G._captain_to_gate(int(arg.realm) - 1, null)
	AudioServer.add_bus(); var pb := AudioServer.bus_count - 1
	AudioServer.set_bus_name(pb, "Probe"); AudioServer.set_bus_send(pb, "Master"); AudioServer.set_bus_mute(pb, true)
	for b in [["music", "MusicMix"], ["sfx", "SfxMix"], ["own", "SfxOwn"], ["sfxin", "Sfx"], ["probe", "Probe"], ["call", "SfxCall"]]:
		var bi := AudioServer.get_bus_index(b[1])
		var r := AudioEffectRecord.new(); r.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(bi, r); r.set_recording_active(true); rec[b[0]] = [r, bi]
	t = 0.0

func at(sec: float) -> bool:
	if t < sec or _done.has(sec): return false
	_done[sec] = true
	return true

func horde(n: int) -> void:
	for k in 40:
		if E.list.size() >= n: return
		var p: GamePath = B.paths[_i % B.paths.size()]
		E.spawn(KINDS[_i % KINDS.size()], p, p.ext_s + randf_range(5.0, 70.0), randf_range(-2.6, 2.6), {"grown": true}); _i += 1

func towers(n: int, lv: int) -> void:
	for p in get_node("/root/World").get("plots"):
		if TW.list.size() >= n: return
		if p is Dictionary and p.get("tower") != null: continue
		var w: Tower = TW.create(p)
		w.choose(["yagura", "onmyo"][TW.list.size() % 2], true)
		for i in lv:
			var o: Array = w.options().filter(func(id): return T.has(id) and T[id].st.kind != "units")
			if o.is_empty(): break
			w.kp = 1e5; w.choose(o[TW.list.size() % o.size()], true)
		w.enh = 6; w.compute_stats()

## he fights the nearest foes, 6 s with each weapon
func captain(dt: float) -> void:
	C.hp = C.hp_max
	var f: Array = E.nearest_n(C.x, C.z, 400, 1)
	if f.is_empty(): return
	var k := int(t / 6.0) % WEAPONS.size()
	var W: Array = WEAPONS[k]
	if k != _w:
		_w = k; print("EV %.2f weapon:%s" % [t, W[0]])
		if W[1] < 0: C.arms.blade_tier = -W[1] - 1
		C.arms.si[W[0]] = maxi(W[1], 0); C.arms.set_main(C, W[0], maxi(W[1], 0)); C.act = null; C.combo_n = 0
	var e = f[0]
	var d := Vector2(e.x - C.x, e.z - C.z)
	if W[2] == "taps" and d.length() > 3.0 or d.length() > 25.0:
		var q := Vector2(e.x, e.z) - d.normalized() * (2.4 if W[2] == "taps" else 12.0)
		C.x = q.x; C.z = q.y; C.y = C.ground_y(C.x, C.z)
	C.cam_yaw = atan2(e.x - C.x, e.z - C.z)
	var I: Dictionary = C.inp
	I.aim = W[2] == "aim"
	var h: float = e.y + float(C.ev(e.def, "center", 0.6)) * float(C.ev(e, "scale", 1.0)) - (C.y + 1.62 * C.S())
	C.cam_pitch = atan2(h, maxf(1.0, Vector2(e.x - C.x, e.z - C.z).length())) if I.aim else -0.2
	if I.aim:
		I.atk = fmod(t, 0.5) < 0.25
		if fmod(t, 0.5) < dt: I.atk_down = true; I.atk_held = 0.0
	else:
		I.atk = false
		if t >= _next: _next = t + 0.4; I.atk_down = true; I.atk = true; I.atk_held = 0.0

func _warn(n: String) -> void:
	var w: Tower = TW.list[0]
	print("WARN %.2f %s" % [t, n])
	if n.ends_with("Incoming"): Bus.emit(n, {"gate": 0}, 0, 0)
	elif n.begins_with("tower"): Sfx.play(n, {"x": w.x, "z": w.z})
	elif n == "gateBreak": Sfx.play(n, {"x": 0.0, "z": 12.0})
	elif n == "capHurt": Sfx.play(n, {"possessed": true, "sev": 2})
	else: Sfx.play(n)

var _pr := {}
func _probe() -> void:
	for p: AudioStreamPlayer in Sfx._pool:
		if not p.playing or p.get_playback_position() > 0.05 or _pr.get(p, -9.0) > t - 0.2: continue
		var path: Variant = KsAu._takes.find_key(p.stream)
		if path == null or not PROBE.has(String(path).get_file().get_slice(".", 0)): continue
		_pr[p] = t
		print("PROBE %.2f %s" % [t, String(path).get_file()])
		var q := AudioStreamPlayer.new(); q.stream = load(path); q.volume_db = p.volume_db; q.pitch_scale = p.pitch_scale; q.bus = &"Probe"
		add_child(q); q.play()

func _process(dt: float) -> void:
	if t < 0.0: return
	t += dt
	var sc: String = arg.scene
	_probe()
	for q in Sfx._q:
		if q.name in ["gateHit", "ramStep", "ramVoice", "__kill", "pwLayer"]: continue
		print("EV %.2f %s" % [t, q.name])
	if sc == "menu":
		if fmod(t, 1.5) < dt and t > 2.0: Sfx.play(["ui", "select", "confirm", "deny", "coin", "gearGet"][int(t / 1.5) % 6])
	else:
		B.gate = B.gate_max; get_tree().paused = false; G.paused = false
	match sc:
		"calm":
			if at(3.0): towers(1, 0); Sfx.play("build")
			if at(6.0): towers(2, 0); Sfx.play("build")
			if at(9.0): Sfx.play("upgrade", {"level": 2})
			if at(12.0): Sfx.play("repair", {"x": Cam.tx, "z": Cam.tz})
		"light":
			if at(0.1): towers(2, 1); B.call_wave()
			if t > 1.0: horde(12); captain(dt)
		"surge", "map":
			if at(0.1): towers(99, 3); B.call_wave()
			if t > 0.2: horde(400)
			if sc == "surge" and t > 1.0: captain(dt)
			for i in WARN.size():
				if at(8.0 + 2.4 * i): _warn(WARN[i])
		"boss":
			if at(0.1): towers(6, 2); B.call_wave(); Bus.emit("bossIncoming", "gasha", 0)
			if at(1.0):
				var p: GamePath = B.path_for(0)
				E.spawn("gasha", p, maxf(0.0, p.L - 40.0), 0.0, {"hp_mul": 40.0})
			if t > 1.0: horde(30); captain(dt)
	if int(t) != int(t - dt):
		var S: Dictionary = Music.state()
		print("MU %d heat %.2f %s foes %d" % [int(t), Music.heat, S, E.list.size()])
	if t >= float(arg.sec):
		set_process(false)
		for k in rec:
			var w: AudioStreamWAV = rec[k][0].get_recording()
			if w: w.save_to_wav("%s_%s.wav" % [arg.out, k])
			print("BUS %s %.2f" % [k, AudioServer.get_bus_volume_db(rec[k][1])])
		print("BUS master %.2f" % AudioServer.get_bus_volume_db(0))
		get_tree().quit()
