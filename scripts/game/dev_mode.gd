class_name KsDevMode
extends CanvasLayer
## V6.2 batch 49 DEVELOPER MODE (game.js DevMode): a sandbox battle on any realm, opened from the title. Nothing in it is kept:
## the save is copied on the way in, nothing is written while it is open (Save.dev_on), and the copy is put back on the way out.
## No waves come on their own (Battle.dev), gold never runs out, the castle and the captain can be made unbreakable.
## The panel (the ` key, or the DEV chip at the top left) docks on the right with five tabs: Towers (build any form or vow on the
## plot nearest you, drive it), Foes (spawn any foe, brute, titan, engine or giant in front of you; freeze; kill), Captain
## (every look, level), Castle (any stage, when the Castle port is in), World (switch realm in place, time, rules, waves).
## Reached as Game.dev. Buttons call act(k, args) like V6.2's data-x, so tests can drive it.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const TABS := [["towers", "Towers", "b_towers"], ["foes", "Foes", "m_ram"], ["captain", "Captain", "m_armor"], ["castle", "Castle", "m_castle"], ["world", "World", "r_spring"]]

var on := false
var leaving := false
var snap: Variant = null
var tab := "towers"
var map := 0
var freeze := false
var opts := {"gold": true, "wall": true, "god": true}
var spawn_n := 1
var spawn_k := "normal"
var panel: PanelContainer
var chip: Button
var _relock := false
var _live: Label

func _ready() -> void:
	layer = 18
	process_mode = Node.PROCESS_MODE_ALWAYS

# ------------------------------------------------------------------------------------------------- in and out
func enter(i := -1) -> void:
	if i < 0: i = map
	if on: go(i); return
	snap = Save.data.duplicate(true)
	on = true
	Save.dev_on = true
	var S: Dictionary = Save.data
	var st: Dictionary = Save.settings()
	st.intros = false; st.tips = false; st.autoWave = false
	S.get_or_add("story", {}).intro = KsStory.VER
	S.unlocked = 12
	go(i)

func go(i: int) -> void:
	map = clampi(i, 0, 11)
	var G := _g()
	G.start_battle(map, null)
	var W := Nb.node("World")
	for pl in (W.plots if W else []): pl.open = true
	_chip_on()
	if panel: draw()
	Nb.do("Hud", "note", ["[b]Developer Mode[/b] · %s · press [key]`[/key] for the panel" % str(Nb.v("Battle", "map", {}).get("name", "")), "#7fe8ff"])

func exit() -> void:
	if not on or leaving: return
	leaving = true
	close()
	if chip: chip.queue_free(); chip = null
	if Hud.cards: Hud.cards.offset_top = 64
	var B := Nb.node("Battle")
	if B: B.dev = false
	freeze = false
	_g().to_title()
	if snap is Dictionary: Save.data = snap
	snap = null; on = false
	Save.dev_on = _was_dev_save()
	Bus.emit("saveSwapped")
	Save.persist()
	_g().to_title()   # the title's numbers from the real save again
	leaving = false

## headless test runs keep their memory-only save (Save._init)
func _was_dev_save() -> bool:
	return OS.get_cmdline_args().has("--script") and not OS.get_cmdline_user_args().has("--real-save")

func _g() -> Node: return get_node("/root/Game")

## per frame: endless gold, the unbreakable castle and captain, build rights, frozen foes
func _process(_dt: float) -> void:
	if not on: return
	var B := Nb.node("Battle")
	if B == null or not B.active or B.attract: return
	B.dev = true
	if opts.gold and float(Nb.v("Loot", "gold", 0.0)) < 1e8: Nb.node("Loot").gold = 1e9
	if opts.wall and B.gate_max > 0: B.gate = B.gate_max
	B.rights = maxi(B.rights, 9)
	var C := Nb.node("Captain")
	if opts.god and C and C.rig: C.hp = C.hp_max
	if freeze:
		for e in Nb.v("Enemies", "list", []):
			if e.alive: e.stun_t = maxf(e.stun_t, 0.5)
	if _live and Engine.get_process_frames() % 20 == 0: _live.text = near_txt()

func _unhandled_input(ev: InputEvent) -> void:
	if not on or not (ev is InputEventKey and ev.pressed and not ev.echo): return
	if ev.physical_keycode == KEY_QUOTELEFT: toggle(); get_viewport().set_input_as_handled()
	elif ev.physical_keycode == KEY_ESCAPE and panel: close(); get_viewport().set_input_as_handled()

# ------------------------------------------------------------------------------------------------- the panel
func toggle() -> void:
	if panel: close()
	else: open()

func open() -> void:
	if not on or panel: return
	_relock = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel = PanelContainer.new()
	panel.theme = Kit.make_theme()
	panel.anchor_left = 1.0; panel.anchor_right = 1.0; panel.anchor_bottom = 1.0
	panel.offset_left = -470; panel.offset_right = -10; panel.offset_top = 70; panel.offset_bottom = -10
	panel.add_theme_stylebox_override("panel", Kit._box(Color(0.07, 0.06, 0.05, 0.94), Color("#7fe8ff"), 1, 10, Vector4(12, 12, 12, 12)))
	add_child(panel)
	draw()

func close() -> void:
	if panel == null: return
	panel.queue_free(); panel = null; _live = null
	if _relock and (Nb.v("Captain", "ctl", false) or Nb.v("Possess", "active")): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _chip_on() -> void:
	if chip: return
	chip = Kit.btn("DEV  `", "x_dev", func(): Nb.sfx("ui"); toggle(), "BtnSpirit", 13)
	chip.position = Vector2(12, 70)
	chip.theme = Kit.make_theme()
	add_child(chip)
	if Hud.cards: Hud.cards.offset_top = 118   # (the notes begin under the chip)

func draw() -> void:
	if panel == null: return
	Kit.clear(panel)
	var v := Kit.vbox(8)
	panel.add_child(v)
	var mname: String = str(KsData.table("maps")[map].get("name", "")) if KsData.table("maps") is Array else ""
	v.add_child(Kit.hbox(8, [Kit.icon("x_dev", Color("#7fe8ff"), 22), Kit.label("Developer Mode", 18), Kit.label("%s · nothing here is saved" % mname, 12, Kit.DIM)]))
	var tabs := HFlowContainer.new()
	for T in TABS:
		var b := Kit.btn(T[1], T[2], func(): Nb.sfx("ui"); tab = T[0]; draw(), "BtnGold" if tab == T[0] else "", 12)
		tabs.add_child(b)
	v.add_child(tabs)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body := Kit.vbox(10); body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(body); v.add_child(sc)
	call("t_" + tab, body)
	v.add_child(Kit.btn("Exit Developer Mode", "m_play", func(): act("exit"), "BtnRed", 14))

func _sec(body: VBoxContainer, title: String) -> HFlowContainer:
	body.add_child(Kit.label(title, 14, Kit.GOLD2))
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 4); f.add_theme_constant_override("v_separation", 4)
	body.add_child(f)
	return f

func _b(f: Control, label: String, k: String, a: Array = [], sel := false, ico := "") -> Button:
	var b := Kit.btn(label, ico, func():
		var r: Variant = act(k, a)
		Nb.sfx("deny" if r == false else "ui")
		if panel: draw(), "BtnGold" if sel else "", 12)
	f.add_child(b)
	return b

# ---- Towers
func t_towers(body: VBoxContainer) -> void:
	_live = Kit.label(near_txt(), 13, Kit.PAPER); body.add_child(_live)
	var r := _sec(body, "On the plot nearest you")
	_b(r, "Drive it", "drive", [], true, "m_play"); _b(r, "+10 reinforce", "enh", [10]); _b(r, "+1 star", "star")
	_b(r, "Remove", "rm"); _b(r, "Clear all", "clear"); _b(r, "Fill every plot", "fill")
	var T: Dictionary = KsData.table("towers")
	var BR: Dictionary = KsData.table("branch")
	for br in ["A", "B", "C"]:
		var f := _sec(body, str(BR.get(br, {}).get("name", br)))
		for id in T:
			if T[id].br != br: continue
			var tier := int(T[id].tier)
			if Nb.node("Units") == null and T[id].get("st", {}).get("kind") == "units": continue
			_b(f, "%s %s" % [T[id].name, ["", "I", "II", "III"][clampi(tier, 0, 3)]], "b", [id], false, id if ResourceLoader.exists("res://assets/ui/icons/%s.svg" % id) else "")
			if tier == 3:
				for vid in T[id].get("vows", []):
					var V: Variant = KsData.entry("vows", vid)
					if V is Dictionary: _b(f, "· " + Kit.vow_name(str(V.name)), "b", [id, vid])

func near_txt() -> String:
	var pl: Variant = plot()
	if pl == null: return "No plot near you"
	var C := Nb.node("Captain")
	var d := Vector2(pl.x - C.x, pl.z - C.z).length() if C else 0.0
	var t: Variant = pl.tower
	if t != null and t.form:
		var nm: String = str(KsData.entry("vows", t.vow).name) if t.vow else str(KsData.entry("towers", t.form).name)
		return "%s · level %d%s · +%d · %d m away" % [nm, t.level, " · ★%d" % t.stars if t.vow else "", t.enh, roundi(d)]
	return "An empty plot · %d m away" % roundi(d)

func plot() -> Variant:
	var o: Variant = Nb.v("Possess", "active")
	var C := Nb.node("Captain")
	var x: float = o.x if o != null else (C.x if C else 0.0)
	var z: float = o.z if o != null else (C.z if C else 0.0)
	var best: Variant = null; var bd := 1e9
	var W := Nb.node("World")
	for pl in (W.plots if W else []):
		var d := Vector2(pl.x - x, pl.z - z).length()
		if d < bd: bd = d; best = pl
	return best

func near() -> Variant:
	var pl: Variant = plot()
	return pl.tower if pl != null and pl.tower != null and pl.tower.form else null

func remove(t: Variant) -> void:
	if t == null: return
	var P := Nb.node("Possess")
	if P and P.active == t: P.exit(true)
	var C := Nb.node("Captain")
	if C and C.get("in_tower") == t: C.leave_tower(false, true)
	var pl: Variant = t.plot
	t.destroy(); t.form = null
	Nb.node("Towers").list.erase(t)
	if pl is Dictionary: pl.tower = null
	Nb.do("Hud", "select", [null])

static func form_path(id: String) -> Array:
	var T: Dictionary = KsData.table("towers")
	var p := []
	var cur: Variant = id
	while cur != null and T.has(cur):
		p.push_front(cur); cur = T[cur].get("parent")
	return p

func build(form: String, vow: Variant = null, pl: Variant = null, quiet := false) -> Variant:
	if pl == null: pl = plot()
	if pl == null or not KsData.table("towers").has(form): return null
	if pl.tower != null: remove(pl.tower)
	pl.open = true
	var path := form_path(form)
	var t: Variant = _g().raise_tower(pl, path[0], true)
	if t == null: return null
	t.no_anim = true
	for i in range(1, path.size()): t.choose(path[i], false)
	if vow: t.choose(vow, false)
	t.no_anim = false
	t.compute_stats()
	if not quiet: Nb.do("Sfx", "play", ["vow" if vow else "upgrade", {"x": t.x, "z": t.z, "level": t.level}])
	return t

# ---- Foes
func t_foes(body: VBoxContainer) -> void:
	var r := _sec(body, "Spawn about 22 m in front of you")
	for n in [1, 5, 20]: _b(r, "×%d" % n, "n", [n], spawn_n == n)
	for k in [["normal", "Normal"], ["brute", "Brute"], ["titan", "Titan"]]: _b(r, k[1], "k", [k[0]], spawn_k == k[0])
	var r2 := _sec(body, "The field")
	_b(r2, "Kill every foe", "kill"); _b(r2, "Unfreeze" if freeze else "Freeze foes", "freeze", [], freeze); _b(r2, "Send a real wave", "wave")
	var f := _sec(body, "Every foe")
	for d in KsData.table("enemy_defs"): _b(f, "%s (%s)" % [d.name, d.size], "s", [d.id])
	var fb := _sec(body, "Great engines and giants")
	var BD: Dictionary = KsData.table("boss_defs")
	for id in BD: _b(fb, str(BD[id].get("name", id)), "s", [id])

func spawn_at() -> Dictionary:
	var C := Nb.node("Captain"); var K := Nb.node("Cam")
	var yaw: float = C.cam_yaw if C and C.ctl else (K.yaw if K else 0.0)
	var o: Variant = Nb.v("Possess", "active")
	var ox: float = o.x if o != null else (C.x if C else 0.0)
	var oz: float = o.z if o != null else (C.z if C else 0.0)
	var px := ox + sin(yaw) * 22.0; var pz := oz + cos(yaw) * 22.0
	var best: Variant = null; var bs := 0.0; var bd := 1e9
	var q := GamePath.Out.new()
	for p in Nb.v("Battle", "paths", []):
		var s := 0.0
		while s < p.L:
			p.at(s, 0.0, q)
			var d := Vector2(q.x - px, q.z - pz).length()
			if d < bd: bd = d; best = p; bs = s
			s += 3.0
	return {"p": best, "s": bs}

func spawn(id: String) -> bool:
	var at := spawn_at()
	if at.p == null: return false
	var E := Nb.node("Enemies")
	var BD: Dictionary = KsData.table("boss_defs")
	var boss := BD.has(id)
	if not boss and not E.defs.has(id): return false
	var n := 1 if boss else spawn_n
	for i in n:
		var o := {}
		if not boss and spawn_k == "brute": o = {"brute": true, "scale": 2.2}
		if not boss and spawn_k == "titan": o = {"brute": true, "titan": true, "scale": 3.2}
		var e: Variant = E.spawn(id, at.p, maxf(0.0, at.s - i * 2.2), 0.0 if boss else randf_range(-2.6, 2.6), o)
		if e != null: e.wave_idx = Nb.v("Battle", "wave", 0)
	return true

# ---- Captain
func t_captain(body: VBoxContainer) -> void:
	var C := Nb.node("Captain")
	var r := _sec(body, "Looks (stage 1 peasant … 10 shogun)")
	for i in range(1, 11): _b(r, str(i), "look", [i], C != null and C.stage == i)
	var r2 := _sec(body, "Rules")
	_b(r2, "You cannot fall", "god", [], opts.god)
	var r3 := _sec(body, "Arms")
	_b(r3, "Next weapon line (Z)", "arms")

# ---- Castle
func t_castle(body: VBoxContainer) -> void:
	var Cs := Nb.node("Castle")
	if Cs == null:
		body.add_child(Kit.rich("The castle port hasn't landed yet: stages, works, ascensions and the keep appear here once it does.", 13, Kit.DIM))
		return
	var st := int(Nb.do("Castle", "stage", [], 1))
	var r := _sec(body, "Stage %d of 50" % st)
	_b(r, "− 1", "stg", ["-1"]); _b(r, "+ 1", "stg", ["+1"], true); _b(r, "+ 5", "stg", ["+5"])
	for v in [1, 6, 11, 16, 21, 26, 31, 36, 41, 46, 50]: _b(r, str(v), "stg", ["=%d" % v], st == v)

# ---- World
func t_world(body: VBoxContainer) -> void:
	var f := _sec(body, "Realm (switch in place)")
	var M: Variant = KsData.table("maps")
	for i in 12: _b(f, "%d. %s" % [i + 1, M[i].name if M is Array else str(i)], "map", [i], i == map)
	var G := _g()
	var r := _sec(body, "Time")
	for s in [[0, "Pause"], [1, "1×"], [2, "2×"], [3, "3×"]]: _b(r, s[1], "spd", [s[0]], (0 if G.paused else G.speed) == s[0])
	var r2 := _sec(body, "Rules")
	_b(r2, "Endless gold", "gold", [], opts.gold); _b(r2, "Castle cannot fall", "wall", [], opts.wall); _b(r2, "You cannot fall", "god", [], opts.god)
	var r3 := _sec(body, "Waves · wave %d" % int(Nb.v("Battle", "wave", 0)))
	_b(r3, "Send the next wave", "wave", [], true); _b(r3, "Wave −5", "wv", [-5]); _b(r3, "Wave +5", "wv", [5]); _b(r3, "Clear the field", "kill")

# ------------------------------------------------------------------------------------------------- every button lands here
func act(k: String, a: Array = []) -> Variant:
	var t: Variant = near()
	var B := Nb.node("Battle")
	match k:
		"close": close()
		"exit": exit()
		"b": return build(a[0], a[1] if a.size() > 1 else null) != null
		"drive":
			if t == null: return false
			close()
			var C := Nb.node("Captain")
			if C and C.rig:
				if not C.ctl and C.mode != "tower": C.take_control(_g().camera)
				C.start_leap(t, true)
		"enh":
			if t == null: return false
			t.enh += int(a[0]); t.compute_stats()
		"star":
			if t == null or not t.vow: return false
			t.stars = mini(5, t.stars + 1); t.compute_stats()
		"rm":
			if t == null: return false
			remove(t)
		"clear":
			for tw in Nb.v("Towers", "list", []).duplicate(): remove(tw)
		"fill":
			var T: Dictionary = KsData.table("towers")
			var L3 := T.keys().filter(func(id): return int(T[id].tier) == 3 and (Nb.node("Units") != null or T[id].get("st", {}).get("kind") != "units"))
			for pl in Nb.node("World").plots:
				if pl.tower != null: continue
				var f: String = L3[randi() % L3.size()]
				var vs: Array = T[f].get("vows", [])
				build(f, vs[randi() % vs.size()] if vs.size() and randf() < 0.6 else null, pl, true)
		"n": spawn_n = int(a[0])
		"k": spawn_k = str(a[0])
		"s": return spawn(a[0])
		"kill":
			var E := Nb.node("Enemies")
			for e in E.list.duplicate():
				if e.alive:
					e.hp = minf(e.hp, 1.0); e.plates = 0.0; e.cap_pool = -1.0
					E.damage(e, 1e12, "true", null, {"no_split": true})
		"freeze": freeze = not freeze
		"wave":
			if B and not B.call_wave(): B.start_wave()
		"wv":
			if B: B.wave = maxi(0, B.wave + int(a[0]))
		"look":
			var C2 := Nb.node("Captain")
			if C2 and C2.rig: C2.set_look(int(a[0]))
		"arms": Nb.do("Captain", "press", ["cycle_hit"])
		"god": opts.god = not opts.god
		"gold": opts.gold = not opts.gold
		"wall": opts.wall = not opts.wall
		"stg":
			var v: String = a[0]
			var cur := int(Nb.do("Castle", "stage", [], 1))
			var s := int(v.substr(1)) if v.begins_with("=") else cur + int(v)
			Nb.do("Castle", "set_stage", [clampi(s, 1, 50)])
		"map": go(int(a[0]))
		"spd":
			var G := _g()
			if int(a[0]) == 0: G.paused = true
			else: G.paused = false; G.speed = int(a[0])
		_: return false
	return true
