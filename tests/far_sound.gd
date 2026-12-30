extends Node
## Can the battle be heard from afar? The real game with 120 foes held at set distances from the ears, each bus written to its own file.
##   xvfb-run -a godot --rendering-driver opengl3 --path . --write-movie /tmp/f.avi --fixed-fps 60 res://tests/far_sound.tscn -- --where=tower --what=foes --out=/tmp/f
## where: tower (sitting in one), foot (at the gate). what: foes (only they sound), towers (only the towers sound), both.
## Every STAGE seconds the host stands nearer: DIST. Prints "STAGE <sec> <m>"; tools/sfx/far_levels.py reads the files.
## For speed put a temporary override.cfg with a 192x108 viewport in the root.
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
const DIST := [130.0, 90.0, 60.0, 35.0, 15.0]
const STAGE := 6.0
var arg := {"where": "tower", "what": "foes", "out": "/tmp/f", "n": "120", "realm": "3", "kind": ""}
var t := -1.0
var st := -1
var G: Node; var B: Node; var E: Node; var TW: Node
var rec := {}
var ear := Vector2.ZERO

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 99; Sfx.process_priority = 100
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: arg[kv[0]] = kv[1]
	seed(7)
	get_tree().root.disable_3d = true
	add_child(load("res://scenes/main.tscn").instantiate())
	RenderingServer.render_loop_enabled = false   # (nobody looks: only the sound is wanted)
	for i in 5: await get_tree().process_frame
	G = get_node("/root/Game"); B = get_node("/root/Battle"); E = get_node("/root/Enemies"); TW = get_node("/root/Towers")
	Save.data.story = {"intro": 1}
	Save.settings().intros = false; Save.settings().tips = false; Save.settings().quality = "lite"
	get_node("/root/Perf").apply_settings()
	G.start_battle(int(arg.realm) - 1, null)
	print("IN BATTLE frame %d" % Engine.get_process_frames())
	for i in 20: await get_tree().process_frame
	if arg.what == "foes": _towers(1)
	else: _towers(99)
	E.quiet = arg.what == "towers"
	Sfx.field.foes_on = arg.what != "towers"
	var w: Tower = TW.list[0]
	Captain.player_input = false
	if not Captain.ctl: G._captain_to_gate(int(arg.realm) - 1, null)
	if arg.where == "tower": Captain.start_leap(w, true)
	for i in 90: await get_tree().process_frame
	print("WAVE frame %d" % Engine.get_process_frames())
	B.call_wave()
	for b in [["sfx", "SfxMix"], ["far", "FarMix"], ["master", "Master"], ["music", "MusicMix"]]:
		var bi := AudioServer.get_bus_index(b[1])
		if bi < 0: continue
		var r := AudioEffectRecord.new(); r.format = AudioStreamWAV.FORMAT_16_BITS
		AudioServer.add_bus_effect(bi, r); r.set_recording_active(true); rec[b[0]] = r
	t = 0.0

func _towers(n: int) -> void:
	for p in get_node("/root/World").get("plots"):
		if TW.list.size() >= n: return
		if p is Dictionary and p.get("tower") != null: continue
		var w: Tower = TW.create(p)
		w.choose(["yagura", "onmyo"][TW.list.size() % 2], true)
		for i in 3:
			var o: Array = w.options().filter(func(id): return KsData.table("towers").get(id, {}).get("st", {}).get("kind", "units") != "units")
			if o.is_empty(): break
			w.kp = 1e5; w.choose(o[TW.list.size() % o.size()], true)
		w.enh = 6; w.compute_stats()

## the host, d metres from the ears on every road that passes there
func _place(d: float) -> void:
	E.clear()
	var L: Dictionary = Sfx.listener(); ear = Vector2(L.x, L.z)
	var spots := []
	for p: GamePath in B.paths:
		var best := 0; var bd := 1e9
		for i in p.n:
			var e := absf(Vector2(p.x[i], p.z[i]).distance_to(ear) - d)
			if e < bd: bd = e; best = i
		if bd < 6.0: spots.append([p, best * p.STEP])
	var N := int(arg.n)
	print("STAGE %.2f %.0f roads %d" % [t, d, spots.size()])
	if spots.is_empty(): return
	for i in N:
		var q: Array = spots[i % spots.size()]
		var e = E.spawn(arg.kind if arg.kind != "" else KINDS[i % KINDS.size()], q[0], clampf(q[1] + randf_range(-6, 6), 1.0, q[0].L - 3.0), randf_range(-2.6, 2.6), {"grown": true, "hp_mul": 1e5})
		if e: e.spd_mul = 0.15

func _process(dt: float) -> void:
	if t < 0.0: return
	t += dt
	B.gate = B.gate_max; get_tree().paused = false; G.paused = false
	Captain.hp = Captain.hp_max
	var s := int(t / STAGE)
	if s != st and s < DIST.size(): st = s; _place(DIST[s])
	if t >= STAGE * DIST.size():
		set_process(false)
		for k in rec: rec[k].get_recording().save_to_wav("%s_%s.wav" % [arg.out, k])
		print("IN ", Possess.active, " ctl ", Captain.ctl, " cam ", Cam.mode, " form ", TW.list[0].form, " at ", Vector2(TW.list[0].x, TW.list[0].z))
		print("PLAYED ", Sfx.stats, " towers ", TW.list.size(), " ear ", ear)
		get_tree().quit()
