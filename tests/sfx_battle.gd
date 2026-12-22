extends Node
## What a real battle sounds like: the real game (towers, foes, sounds, music) on Realm 3, rendered offline by Movie Maker. No 3D is drawn.
##   xvfb-run -a godot --rendering-driver opengl3 --path . --resolution 160x90 --write-movie /tmp/b.avi --fixed-fps 30 res://tests/sfx_battle.tscn -- [--music=0] [--sfx=0] [--part=surge]
##   ffmpeg -i /tmp/b.avi -vn b.wav
## Timeline (s): 0 three towers go up and rise in level | 8 the wave horn, 25 foes | 20 a tower on every plot, 300 foes on the field |
## 34 a boss calls | 40 cleared | 44 end. Prints the sounds asked for that have no recording ("SILENT").
const KINDS := ["kohitsuji", "ne", "kamekozo", "inu", "usagi", "hitsuji", "uma", "tora", "komainu", "ohitsuji", "ushi", "inoshishi"]
var t := -1.0
var G: Node; var B: Node; var E: Node; var TW: Node; var T: Dictionary
var _done := {}
var _i := 0
var arg := {"music": "1", "sfx": "1", "from": "0", "to": "44"}
var seen := {}

func at(sec: float) -> bool:
	if t < sec or _done.has(sec): return false
	_done[sec] = true
	return true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = 99; Sfx.process_priority = 100   # (after everything that asks for sounds, before Sfx starts them)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2: arg[kv[0]] = kv[1]
	seed(7)
	get_tree().root.disable_3d = true
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 5: await get_tree().process_frame
	G = get_node("/root/Game"); B = get_node("/root/Battle"); E = get_node("/root/Enemies"); TW = get_node("/root/Towers")
	T = get_node("/root/KsData").table("towers")
	var S := get_node("/root/Save")
	S.data.story = {"intro": 1}
	S.settings().intros = false; S.settings().tips = false; S.settings().quality = "lite"
	get_node("/root/Perf").apply_settings()
	G.start_battle(2, null)
	for i in 20: await get_tree().process_frame
	if arg.music == "0": AudioServer.set_bus_mute(AudioServer.get_bus_index("MusicMix"), true)
	if arg.sfx == "0": AudioServer.set_bus_mute(AudioServer.get_bus_index("SfxMix"), true)
	t = float(arg.from)
	print("BATTLE START frame %d" % Engine.get_process_frames())

func horde(n: int) -> void:
	var guard := 0
	while E.list.size() < n and guard < 40:
		var p: GamePath = B.paths[_i % B.paths.size()]
		E.spawn(KINDS[_i % KINDS.size()], p, p.ext_s + randf_range(5.0, 70.0), randf_range(-2.6, 2.6), {"grown": true})
		_i += 1; guard += 1

func towers(n: int, lv: int) -> void:
	for p in get_node("/root/World").get("plots"):
		if TW.list.size() >= n: return
		if p is Dictionary and p.get("tower") != null: continue
		var w: Tower = TW.create(p)
		w.choose(["yagura", "onmyo"][TW.list.size() % 2], true)
		for i in lv: rise(w)

func rise(w: Tower) -> void:
	var o: Array = w.options().filter(func(id): return T.has(id) and T[id].st.kind != "units")
	if o.is_empty(): return
	w.kp = 1e5; w.choose(o[TW.list.size() % o.size()], true); w.enh = 6; w.compute_stats()

func _process(dt: float) -> void:
	if t < 0.0: return
	t += dt
	for q in Sfx._q:
		if not seen.has(q.name): seen[q.name] = 0
		seen[q.name] += 1
	B.gate = B.gate_max
	get_tree().paused = false; G.paused = false   # a vow card would hold the battle
	if t < 8 and at(1.0): towers(1, 0); Sfx.play("build")
	if t < 8 and at(3.0): towers(3, 0); Sfx.play("build")
	if t < 8 and at(5.0): rise(TW.list[0]); Sfx.play("upgrade", {"level": 2})
	if at(8.0): towers(3, 1); B.call_wave()
	if t > 9.0 and t < 20.0: horde(25)
	if at(20.0): towers(99, 3)
	if t > 20.0 and t < 40.0: horde(300)
	if at(34.0): Bus.emit("bossIncoming"); Sfx.play("bossRoar")
	if at(40.0): E.clear(); Bus.emit("waveClear", 1)
	if at(42.0): Sfx.play("coin"); Sfx.play("ui")
	if t >= float(arg.to):
		var silent := []
		for k in seen: if not Sfx.has_sound(k, {"size": "M", "fam": "tora", "k": "arrow"}): silent.append(k)
		print("ASKED ", seen); print("SILENT ", silent); print("STATS ", Sfx.stats, " towers ", TW.list.size())
		get_tree().quit()
