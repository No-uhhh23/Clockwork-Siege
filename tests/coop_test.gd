extends SceneTree
## Two copies of the game in one battle (scripts/net/coop.gd), each captain driven by a simple fighter. Start it twice, or use tools/net/coop.sh:
##   --coop=host|join  [--lag=60 ms one way] [--loss=2 %] [--secs=60] [--realm=1] [--wave=5] [--extra=0 foes added at once] [--dir=/tmp/coop]
##   --sync: the copies wait for each other every frame (for filming, or slow machines)   --shots=N: a picture every N seconds (needs a display)
##   --film: every frame a jpg     --gap: leave out the fighters
## Each writes what it sees of every foe twice a second; tools/net/coop_compare.py says how far the two views are apart.
var o := {"secs": "60", "realm": "1", "wave": "5", "extra": "0", "dir": "/tmp/coop", "shots": "0", "from": "0"}
var me := "host"; var other := "guest"; var fr := 0
var Net: GDScript
var C: Node; var E: Node; var B: Node; var G: Node

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if str(o.coop).begins_with("join"): me = "guest"; other = "host"
	await process_frame
	var S := root.get_node("Save"); S.data.story = {"intro": 99}
	S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = true
	if o.has("tier"): S.settings().quality = o.tier; root.get_node("Perf").apply_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 3: await process_frame
	G = root.get_node("Game"); B = root.get_node("Battle"); E = root.get_node("Enemies"); C = root.get_node("Captain")
	S.data.story = {"intro": 99}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = true
	var A := root.get_node("Arms")
	A.S()
	if me == "guest": S.data.arms.got["axe"] = 1; S.data.arms.main = "axe"
	else: S.data.capXp = 900.0
	root.get_node("Armory")._pw = null
	C.player_input = false
	Net = load("res://scripts/net/ks_net.gd")
	var N: Node = Net.co
	if me == "host":
		G.start_battle(int(o.realm) - 1)
		var brs := ["yagura", "heisha", "onmyo"]
		var i := 0
		for pl in root.get_node("World").plots:
			pl.open = true; if i < 6: G.raise_tower(pl, brs[i % 3], true); i += 1
		B.gate_max *= 20.0; B.gate = B.gate_max; B.wave = int(o.wave) - 1; B.next_wave = {}; B.rights = 2
	var w := 0
	while not N.live and w < 60000: w += 1; await process_frame; if o.has("sync"): OS.delay_msec(4)
	print(me, " live after ", w, " frames")
	if o.has("sync"): _mark("live"); await _wait_mark("live")
	if me == "host":
		B.start_wave()
		for k in int(o.extra): E.spawn(["ne", "inu", "kohitsuji"][k % 3], B.paths[k % B.paths.size()], B.paths[k % B.paths.size()].ext_s + (k % 60) * 0.5, randf_range(-2.4, 2.4), {"hp_mul": 12.0})
	var log_ := FileAccess.open(str(o.dir).path_join(me + ".log"), FileAccess.WRITE)
	var t := 0.0; var next := 1.0; var shot := float(o.from); var tap := 0.0; var worst := 0.0; var sum := 0.0; var n := 0; var peak := 0; var b0: int = N.link.sent; var ms := []
	var built := false; var fight := not o.has("gap")
	while t < float(o.secs) and B.active and N.live:
		var t0 := Time.get_ticks_usec()
		await process_frame
		if o.has("sync"): _barrier()
		var dt: float = root.get_process_delta_time() if not o.has("sync") else 1.0 / float(o.get("fps", "60"))
		ms.append((Time.get_ticks_usec() - t0) / 1000.0)
		t += dt; tap -= dt; n += 1; peak = maxi(peak, E.list.size())
		if fight: _drive(tap); if tap <= 0.0: tap = 0.17
		if me == "guest" and not built and t > 6.0:   # the guest builds a tower: the host must raise it
			built = true
			for pl in root.get_node("World").plots: if pl.tower == null: root.get_node("UI").tw.raise_tower(pl, "onmyo"); break
		if t >= next:
			next += 0.5
			var L := {}
			for e in E.list: if e.alive: L[str(e.uid)] = [snappedf(e.x, 0.01), snappedf(e.z, 0.01), snappedf((e.hp + e.plates) / (e.max_hp + e.plate_max), 0.001)]
			log_.store_line(JSON.stringify({"t": t, "wall": Time.get_unix_time_from_system(), "foes": L, "me": [C.x, C.z], "mate": [N.mate.x, N.mate.z], "gate": B.gate, "kills": C.kills, "towers": root.get_node("Towers").list.size(), "wave": B.wave, "state": B.state, "gold": int(root.get_node("Loot").gold)}))
		if float(o.shots) > 0.0 and t >= shot:
			shot += float(o.shots)
			_pic(str(o.dir).path_join("%s_%05d.%s" % [me, roundi(t * 100), "jpg" if o.has("film") else "png"]))
	if peak == 0: print("COOP still? running ", G._running(), " story ", G.story.on, " hold ", G.up_hold, " intro ", root.get_node("Hud").intro.get("hold"), " load ", G._loading_up(), " paused ", paused, " spawners ", B.spawners.size(), " sim_t ", G.sim_t, " ui ", root.get_node("UI").mode, " cap ", C.mode, C.ctl)
	ms.sort()
	print("COOP %s t %.0f s, sent %.1f kB/s in %d messages/s, peak %d foes, captain's kills %d, towers %d, wave %d, stats %s" % [me, t, (N.link.sent - b0) / 1024.0 / t, N.link.sent_n / t, peak, C.kills, root.get_node("Towers").list.size(), B.wave, N.stat])
	if N.stat.fix_n: print("COOP %s mean correction %.3f m" % [me, N.stat.fix_s / N.stat.fix_n])
	print("COOP PASS ", me)
	log_.close(); _mark("done"); quit()

func _pic(f: String) -> void:
	var im := root.get_texture().get_image()
	if f.ends_with("jpg"): im.save_jpg(f, 0.9)
	else: im.save_png(f)

func _mark(k: String) -> void: FileAccess.open(str(o.dir).path_join(me + "." + k), FileAccess.WRITE).store_string("1")
func _wait_mark(k: String) -> void:
	while not FileAccess.file_exists(str(o.dir).path_join(other + "." + k)): await process_frame; OS.delay_msec(3)
func _barrier() -> void:
	fr += 1
	var p := str(o.dir).path_join(me + ".fr"); var f := FileAccess.open(p + "~", FileAccess.WRITE); f.store_string(str(fr)); f.close(); DirAccess.rename_absolute(p + "~", p)
	while true:
		var q := FileAccess.get_file_as_string(str(o.dir).path_join(other + ".fr"))
		if int(q) >= fr or FileAccess.file_exists(str(o.dir).path_join(other + ".done")): break
		OS.delay_usec(300)

## the foe nearest the castle on his own side of the field, cut until it falls
func _drive(tap: float) -> void:
	var I: Dictionary = C.inp
	I.atk = false; I.atk_down = false; I.move = Vector2.ZERO; I.sprint = false
	if not C.ctl and C.alive() and C.mode in ["idle", "move"]: C.take_control()
	var m: Vector2 = Vector2(Net.co.mate.x, Net.co.mate.z) if Net.co else Vector2(999, 999)
	var tg = null; var bd := 1e9
	for e in E.list:
		if not e.alive or e.untargetable or e.kite: continue
		var p := Vector2(e.x, e.z); var dd := p.distance_to(Vector2(C.x, C.z))
		var k := p.length() * 0.5 + dd + (14.0 if p.distance_to(m) < dd else 0.0)
		if dd < 4.5: k = dd - 1000.0
		if p.length() < 70.0 and k < bd: bd = k; tg = e
	if tg == null or C.mode == "down": return
	var d := Vector2(tg.x - C.x, tg.z - C.z)
	C.cam_yaw = lerp_angle(C.cam_yaw, atan2(d.x, d.y), 0.15)
	var near: float = d.length() - float(tg.def.get("rad", 1.0)) * tg.scale
	if near > 1.8: I.move = Vector2(0, 1); I.sprint = near > 8.0
	if near < 3.0 and tap <= 0.0: I.atk_down = true; I.atk = true; I.atk_held = 0.0
