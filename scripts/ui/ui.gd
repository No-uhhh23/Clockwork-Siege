extends CanvasLayer
## Autoload `UI` (V6.2 section 25 UI): title, campaign, pause, controls, settings, save codes, vow chooser (Choice), codex,
## armory (gear, charms, relics), results. Godot Controls built in code on Kit's one Theme; icons over words.
## Hooks into systems not ported yet go through Nb (safe when missing): Game.startBattle(i, run), Game.toTitle(),
## Battle.continueFree(); with no Game the UI emits Bus "uiStartBattle"(i, run) / "uiToTitle" instead.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const Up := preload("res://scripts/ui/up.gd")
const Saves := preload("res://scripts/ui/saves.gd")
const NextWave := preload("res://scripts/hud/next_wave.gd")

const ACTS := ["Act I · The Border", "Act II · The Wilds", "Act III · The Fallen Lands", "Act IV · The Fire Mountain"]
var root: Control
var mode := "none"
var pause_open := false
var preview: Node
var tw: Node   # the tower cards, panel and TowerMenu (tower_ui.gd)
var choice_open := false
var esc_to := Callable()            # where Esc leads from a menu with a Back button outside a battle (set after overlay(), gone with the menu)
var _choice_pick: Callable
var _choice_n := 0
var asking := ""                    # which of the castle's own questions is open ("cards", "works", "tree"): a game left with it open asks again

var MAPS: Array = KsData.table("maps")
var REGIONS: Dictionary = KsData.table("regions")
var REGION_UI: Dictionary = KsData.table("region_ui")
var RELIC_DEFS: Array = KsData.table("relic_defs")
var CASTLE_LV: Array = KsData.table("castle_lv")
var STAGE_MAX: int = int(KsData.table("stage_max"))
var TIER_AT: Array = KsData.table("tier_at")
var CHARM_ICO: Dictionary = KsData.table("charm_ico")
var RARITY: Dictionary = KsData.table("rarity")
var BRANCH: Dictionary = KsData.table("branch")
var CAP_LV_STEP: Dictionary = KsData.table("cap_lv_step")

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Kit.make_theme()
	add_child(root)
	tw = preload("res://scripts/ui/tower_ui.gd").new()
	add_child(tw)
	preview = preload("res://scripts/ui/preview.gd").new()
	add_child(preview)
	apply_scale()
	KsGlyphs.begin()
	sync_audio.call_deferred()
	# the saved fullscreen choice holds from the start (not for tools, nor when the game runs inside the editor's Game tab)
	if Save.settings().get("fullscreen", false) and not Save.dev_on and not Engine.is_embedded_in_editor(): set_fullscreen(true)
	Bus.on("perfAud", func(_a = null, _b = null, _c = null): sync_audio())

## Save.settings -> the audio port's own settings (Sfx.settings / Music.settings) and Perf.aud -> Sfx.settings.aud
func sync_audio() -> void:
	var S := Save.settings()
	for n in ["Sfx", "Music"]:
		var st: Variant = Nb.v(n, "settings")
		if st is Dictionary:
			for k in st:
				if S.has(k): st[k] = S[k]
			if n == "Sfx": st.aud = Perf.aud
	Nb.do("Sfx", "apply_volumes"); Nb.do("Music", "apply_volumes"); Nb.do("Music", "apply_mode")

# ---------------- helpers ----------------
func ui_scale() -> float: return clampf(float(Save.settings().get("ui", 1)), 0.8, 1.6)
## batch 46: Interface size scales the HUD and the menus
func apply_scale() -> void:
	get_tree().root.content_scale_factor = ui_scale()
	KsGlyphs.resized()

func stage_tier(s: int) -> int:
	var t := 1
	for i in range(2, 7):
		if s >= TIER_AT[i]: t = i
	return t

func castle_stage() -> int: return clampi(1 + Save.data.castle.relics.size(), 1, STAGE_MAX)
func cap_level(xp: float) -> Dictionary:
	var L := 1; var x := maxf(0, xp)
	while L < 999 and x >= 10 + 6 * (L - 1):
		x -= 10 + 6 * (L - 1); L += 1
	return {"lv": L, "into": x, "need": 10 + 6 * (L - 1), "pct": x / (10 + 6 * (L - 1))}
func relic(id: String) -> Dictionary:
	for r in RELIC_DEFS:
		if r.id == id: return r
	return {}
func charm_ico(id: String) -> Array: return CHARM_ICO.get(id, ["ofuda", "#d7b05a"])
func won_count() -> int:
	return MAPS.filter(func(mp): return Save.data.maps.get(mp.id, {}).get("won", false)).size()

## the battle's map (or realm 1 when no battle has started)
func bmap() -> Dictionary:
	var m: Variant = Nb.v("Battle", "map")
	return m if m is Dictionary and m.has("waves") else MAPS[clampi(int(Nb.v("Battle", "mapIdx", 0)), 0, MAPS.size() - 1)]

func clear() -> void:
	Kit.clear(root)
	mode = "none"; esc_to = Callable()
	Nb.do("Hud", "menu_over", [false])

## a dimmed full-screen layer with a centred panel; returns the panel's VBox
## still: the same menu drawn again after a click (no fade, so it does not blink)
## beside: a menu about a tower: it stands on the right and the tower on the left stays in plain sight (beside_free: how much of the width
## is left); wait: seconds before it fades in
const BESIDE := 0.63     # of the screen's width, at the most
var _beside: Control
func beside_free() -> float:
	if not is_instance_valid(_beside) or root.size.x < 1.0: return 1.0 - BESIDE
	return 1.0 - (_beside.get_combined_minimum_size().x * _beside.get_parent().scale.x + 28.0) / root.size.x

## head: rows that stay put above the part that scrolls (needs max_h)
func overlay(min_w := 560, max_h := 0, still := false, head: Array = [], beside := false, wait := 0.0) -> VBoxContainer:
	var old_y := 0
	if still: for sc in root.find_children("*", "ScrollContainer", true, false): old_y = sc.scroll_vertical
	clear()
	Nb.do("Hud", "menu_over", [true])
	if not beside: Cam.end_menu()   # (another menu after a tower's: the view goes home)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.015, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	if beside:
		dim.color = Color.WHITE; dim.material = _side_dim()
	root.add_child(dim)
	var cc: Container = HBoxContainer.new() if beside else CenterContainer.new()
	if beside: (cc as HBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	root.add_child(cc)
	var p := Kit.panel(min_w)
	p.add_theme_stylebox_override("panel", Kit.Frame.menu())
	cc.add_child(p)
	if beside: p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _beside = p
	var v := Kit.vbox(12)
	# a menu wider (or, without a scroll bar, taller) than the screen is drawn smaller: Interface size goes up to 1.6
	var fit := func():
		var see := root.size; var need := p.get_combined_minimum_size()
		var k := minf(1.0, (see.x * BESIDE if beside else see.x - 24) / maxf(1, need.x))
		if max_h <= 0: k = minf(k, (see.y - 24) / maxf(1, need.y))
		cc.scale = Vector2(k, k); cc.position = Vector2.ZERO; cc.size = (see - Vector2(28, 0) if beside else see) / k
	p.minimum_size_changed.connect(fit)
	root.resized.connect(fit); cc.tree_exiting.connect(func(): root.resized.disconnect(fit))
	if max_h > 0:
		var sc := ScrollContainer.new()
		var cap := mini(max_h, int(get_viewport().get_visible_rect().size.y / minf(1.0, (get_viewport().get_visible_rect().size.x * BESIDE if beside else get_viewport().get_visible_rect().size.x - 24) / (min_w + 50.0))) - 60)
		sc.custom_minimum_size = Vector2(min_w, 0)
		var top := Kit.vbox(12, head) if head else null
		v.minimum_size_changed.connect(func(): sc.custom_minimum_size.y = minf(v.get_combined_minimum_size().y, cap - head.reduce(func(h, c): return h + c.get_combined_minimum_size().y + 12, 0.0)))
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(v)
		if top: top.add_child(sc); p.add_child(top)
		else: p.add_child(sc)
		if old_y: (func(): if is_instance_valid(sc): sc.scroll_vertical = old_y).call_deferred()
	else:
		p.add_child(v)
	fit.call()
	if still: return v
	p.modulate.a = 0.0
	dim.modulate.a = 0.0 if wait > 0.0 else 1.0
	var tw_ := p.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale()
	tw_.tween_property(p, "modulate:a", 1.0, 0.18).set_delay(wait)
	if wait > 0.0: tw_.parallel().tween_property(dim, "modulate:a", 1.0, 0.18).set_delay(wait)
	return v

## dark behind the menu, clear over the tower
static var _side_mat: ShaderMaterial
static func _side_dim() -> ShaderMaterial:
	if _side_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(0.03, 0.02, 0.015, mix(0.0, 0.72, smoothstep(0.2, 0.62, UV.x))); }"
		_side_mat = ShaderMaterial.new(); _side_mat.shader = sh
	return _side_mat

var _still := false   # a menu being redrawn after a click: no fade

## a menu's Back button; outside a battle Esc does the same (in the pause menu Esc goes straight back to the fight)
func _back(to: Callable) -> Button:
	esc_to = to
	return Kit.btn("Back" if pause_open else "Back  [Esc]", "", to, "", 20)

func row(kids: Array, align := BoxContainer.ALIGNMENT_CENTER) -> HBoxContainer:
	var h := Kit.hbox(10, kids)
	h.alignment = align
	return h

func _game(m: String, args: Array = [], bus_ev := "") -> void:
	if Nb.node("Game") and Nb.node("Game").has_method(m):
		Nb.do("Game", m, args)
	elif bus_ev != "":
		Bus.emit(bus_ev, args[0] if args.size() > 0 else null, args[1] if args.size() > 1 else null)

func start_battle(i: int, run: Variant) -> void:
	clear()
	if Nb.node("Game") and Nb.node("Game").has_method("startBattle"):
		var G := Nb.node("Game")
		if G.has_method("loading_card") and KsLoading.wanted(get_tree()): await G.loading_card(i)
		Nb.do("Game", "startBattle", [i, run])
		return
	Bus.emit("uiStartBattle", i, run)
	if Nb.node("Battle") and Nb.node("Battle").has_method("start"):   # until Game lands: start the battle and its HUD here
		Save.data.stats.battles = float(Save.data.stats.get("battles", 0)) + 1
		Nb.do("Loot", "reset")
		Nb.do("Battle", "start", [i, run])
		Perf.on_battle()
		Hud.build()

func to_title() -> void:
	if Nb.node("Game") and Nb.node("Game").has_method("toTitle"):
		Nb.do("Game", "toTitle")
	else:
		Bus.emit("uiToTitle")
		title()

func set_fullscreen(on: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)

func toast_msg(t: String) -> void:
	if Nb.v("Battle", "active", false): Nb.do("Hud", "toast", [t])

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		if choice_open: close_choice(); Bus.emit("choiceCancel")   # V6.2: Esc = decide later
		elif pause_open: close_pause()
		elif esc_to.is_valid(): Nb.sfx("ui"); esc_to.call()
		elif Nb.v("Battle", "active", false) and mode == "none" and Nb.do("Captain", "esc_village", [], false): pass   # V6.2: Esc in the village pops him out
		elif Nb.v("Battle", "active", false) and mode == "none": open_pause()
		else: return
		get_viewport().set_input_as_handled()
	elif mode == "weapons" and ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_I:
		close_pause(); get_viewport().set_input_as_handled()
	elif mode == "weapons" and ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_U:
		mode = "none"; openInventory(); get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_U and (mode == "inventory" or (mode == "none" and not choice_open \
			and Nb.v("Battle", "active", false) and (tw == null or tw.menu_target() == null) and Nb.do("Game", "u_tower", [], null) == null)):
		if mode == "inventory": close_pause()
		else: Nb.sfx("ui"); openInventory()
		get_viewport().set_input_as_handled()
	elif mode == "inventory" and ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_I, KEY_O]:
		mode = "none"
		if ev.physical_keycode == KEY_I: openWeapons()
		else: openCastle()
		get_viewport().set_input_as_handled()
	elif mode == "castle" and ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_O, KEY_U, KEY_I]:
		match ev.physical_keycode:
			KEY_O: close_pause()
			KEY_U: mode = "none"; openInventory()
			KEY_I: mode = "none"; openWeapons()
		get_viewport().set_input_as_handled()
	elif mode == "weapons" and ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_O:
		mode = "none"; openCastle(); get_viewport().set_input_as_handled()
	elif choice_open and ev is InputEventKey and ev.pressed and not ev.echo:
		var n: int = ev.keycode - KEY_1
		if n >= 0 and n < _choice_n and Time.get_ticks_msec() < _choice_from: get_viewport().set_input_as_handled()
		elif n >= 0 and n < _choice_n:
			_choice_pick.call(n)
			get_viewport().set_input_as_handled()

# ---------------- title ----------------
func title() -> void:
	clear(); mode = "title"
	var bg := TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.03, 0.02, 0.015, 0.95), Color(0.08, 0.05, 0.04, 0.55), Color(0.1, 0.06, 0.04, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.4, 0.75])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 256; gt.height = 8
	bg.texture = gt; bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not Nb.v("Battle", "active", false):   # no attract battle behind the title yet: a slow turntable of a vow tower
		root.add_child(_turntable())
	root.add_child(bg)
	var rank: Dictionary = Meta.rank_info()
	var run: Variant = Battle.last_run()
	var won := won_count()
	var next_m: Dictionary = MAPS[clampi(int(Save.data.unlocked), 1, MAPS.size()) - 1]
	var seen: int = Save.data.codex.enemies.filter(func(k): return KsData.entry("enemy_defs", k) != null).size()
	# everything over the picture is laid out on 1080 lines and drawn smaller where there are fewer (a large interface size)
	var all := Control.new(); all.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(all)
	var fit := func():
		var k := minf(1.0, minf(root.size.x / 1500.0, root.size.y / 1080.0)); all.scale = Vector2(k, k); all.size = root.size / k
	fit.call(); root.resized.connect(fit); all.tree_exiting.connect(func(): root.resized.disconnect(fit))
	# logo
	var logo := TextureRect.new(); logo.texture = load("res://assets/ui/logo.webp"); logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.position = Vector2(84, 70); logo.size = Vector2(760, 280); logo.mouse_filter = Control.MOUSE_FILTER_IGNORE   # (tools/ui/logo.py)
	all.add_child(logo)
	# menu
	var m := Kit.vbox(8)
	m.custom_minimum_size.x = 330
	m.anchor_top = 1; m.anchor_bottom = 1
	m.offset_left = 110; m.offset_bottom = -80; m.offset_top = -80
	m.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if run:
		m.add_child(_tbtn("m_play", "Continue", "%s · wave %d" % [MAPS[int(run.map)].name, int(run.wave) + 1], func(): start_battle(int(run.map), run), "BtnRed"))
	m.add_child(_tbtn("m_camp" if run else "m_play", "Campaign", "Every realm won" if won >= MAPS.size() else "Next: " + next_m.name, campaign, "" if run else "BtnRed", "%d/%d" % [won, MAPS.size()]))
	m.add_child(_tbtn("x_banners", "Rival Castles", "Send foes at a rival's castle, hold your own", func():
		if KsNet.co: KsNet.co.leave()   # (hosting ends)
		KsNet.play_rival(Nb.node("Game"))))
	var br := KsBossRun.record_of(Save.data)
	if KsBossRun.open(Save.data):
		m.add_child(_tbtn("m_boss", "Boss Run", "Best time %s" % Kit.fmt_time(br.time) if br.time > 0.0 else "Ten great engines in a row", func():
			if KsNet.co: KsNet.co.leave()
			KsNet.play_boss_run(Nb.node("Game")), "", "%d/%d" % [br.reach, KsBossRun.ORDER.size()] if br.reach else ""))
	else:
		var shut := _tbtn("m_lock", "Boss Run", "Win a realm to open it", Callable()); shut.disabled = true; shut.modulate.a = 0.7
		m.add_child(shut)
	m.add_child(_tbtn("m_rank", "Fight Together", KsNet.co.status() if KsNet.co else "A friend joins you in the campaign", func(): KsLobby.open("", "coop")))
	m.add_child(_tbtn("m_armory", "Armory & Relics", "", relics))
	m.add_child(_tbtn("m_codex", "Codex", "", codex, "", "%d/%d" % [seen, KsData.table("enemy_defs").size()]))
	m.add_child(_tbtn("kobo", "Settings", "", func(): settings(title)))
	if Nb.node("Game") and Nb.node("Game").has_method("dev_enter"):   # V6.2 batch 49: the developer's world (Game.dev)
		m.add_child(_tbtn("x_dev", "Developer's World", "", func(): Nb.do("Game", "dev_enter")))
	all.add_child(m)
	all.add_child(Saves.chip())
	# what you have built: castle, relics, rank, gear, captain. A new player has none of it and sees no card of empty bars.
	var st := castle_stage()
	var P: Dictionary = Save.data.castle
	var col := Kit.vbox(14)
	col.custom_minimum_size.x = 420
	if st > 1: col.add_child(_srow("m_castle", CASTLE_LV[stage_tier(st)].name, "Castle stage [b]%d[/b] of %d" % [st, STAGE_MAX], float(st) / STAGE_MAX))
	var nr: Dictionary = relic(P.relics.back()) if P.relics.size() else {}
	if nr: col.add_child(_srow("m_relic", "%d of %d relics" % [P.relics.size(), RELIC_DEFS.size()], "", -1, _tile("rs_" + nr.shape, nr.col, "Newest", nr.name)))
	var ch := _newest_charm()
	if int(rank.rank) > 1 or float(rank.pct) > 0.0: col.add_child(_srow("m_rank", "Rank %d · %s" % [rank.rank, rank.title], "", rank.pct, _tile(charm_ico(ch.id)[0], charm_ico(ch.id)[1], "Newest charm", ch.name) if ch else null))
	if Armory.SLOTS.any(func(q): return int(Armory.st(q[0]).u) > 0 or int(Armory.st(q[0]).tok) > 0): col.add_child(_srow("m_armor", "Captain's gear", "", -1, gear_strip()))
	var cl := cap_level(float(Save.data.capXp))
	if cl.lv > 1 or float(cl.pct) > 0.0: col.add_child(_srow("rs_helm", "Captain · level %d" % cl.lv, "+%d%% damage · +%d health" % [Captain.lv_dmg_pct(cl.lv), int(CAP_LV_STEP.hp * (cl.lv - 1))] if cl.lv > 1 else "", cl.pct))
	if col.get_child_count() == 0: col.free(); return
	var pnl := Kit.panel(460); pnl.add_theme_stylebox_override("panel", Kit.Frame.menu())
	pnl.add_child(col)
	pnl.anchor_left = 1; pnl.anchor_right = 1; pnl.anchor_top = 1; pnl.anchor_bottom = 1
	pnl.offset_left = -70; pnl.offset_right = -70; pnl.offset_top = -80; pnl.offset_bottom = -80
	pnl.grow_horizontal = Control.GROW_DIRECTION_BEGIN; pnl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	all.add_child(pnl)

func _rule() -> ColorRect:
	var r := ColorRect.new(); r.color = Color(Kit.GOLD, 0.5); r.custom_minimum_size = Vector2(90, 1)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r

func _tbtn(ico: String, t: String, small: String, cb: Callable, variant := "", badge := "") -> Button:
	var b := Kit.btn("", ico, cb, variant, 20)
	b.custom_minimum_size = Vector2(400, 70 if small != "" else 58)
	b.add_theme_constant_override("icon_max_width", 34); b.add_theme_constant_override("h_separation", 14)
	var h := Kit.hbox(8)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 66; h.offset_right = -18
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := Kit.vbox(-2, [Kit.label(t, 24, Kit.PAPER)])
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if small != "": v.add_child(Kit.label(small, 16, Color("#e6d6b8") if variant == "BtnRed" else Kit.DIM))
	h.add_child(v)
	if badge != "":
		var l := Kit.label(badge, 17, Kit.GOLD2); l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(l)
	b.add_child(h)
	return b

func _srow(ico: String, name: String, sub: String, pct: float, extra: Control = null) -> HBoxContainer:
	var v := Kit.vbox(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if name != "": v.add_child(Kit.label(name, 20, Kit.PAPER))
	if sub != "": v.add_child(Kit.rich(sub, 17, Kit.DIM))
	if pct >= 0: v.add_child(Kit.pbar(pct, Kit.GOLD, 8))
	if extra: v.add_child(extra)
	var ic := Kit.icon(ico, Kit.GOLD2, 34); ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return Kit.hbox(12, [ic, v])

func _tile(ico: String, col: Variant, small: String, name: String) -> PanelContainer:
	var p := Kit.panel(0, "Chip")
	var c: Color = Color(col) if col is String else col
	var sb: StyleBoxFlat = Kit.sbox(p)
	sb.border_color = Color(c, 0.55); p.add_theme_stylebox_override("panel", sb)
	p.add_child(Kit.hbox(8, [Kit.icon(ico, c, 32), Kit.vbox(-1, [Kit.label(small, 14, Kit.DIM), Kit.label(name, 18, Kit.PAPER)])]))
	return p

## something not found yet: only its shape
func _shade(ico: String) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit._box(Color(0.55, 0.45, 0.34, 0.16), Color(Kit.DIM, 0.18), 1, 8, Vector4(12, 8, 12, 8)))
	p.add_child(Kit.icon(ico, Color(0, 0, 0, 0.9), 36)); p.tooltip_text = "Not found yet"
	return p

func _newest_charm() -> Dictionary:
	var best := {}
	for c in Meta.RELICS:
		if Meta.has(c.id) and (best.is_empty() or c.rank > best.rank): best = c
	return best

func _turntable() -> Control:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new(); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#1a1420"); sm.sky_horizon_color = Color("#7a4a30"); sm.ground_horizon_color = Color("#3a2418"); sm.ground_bottom_color = Color("#0c0a09")
	sky.sky_material = sm
	env.environment.background_mode = Environment.BG_SKY; env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.environment.ambient_light_energy = 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.fog_enabled = true; env.environment.fog_light_color = Color("#6a4030"); env.environment.fog_density = 0.02
	vp.add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-24, -60, 0); sun.light_color = Color("#ffc890"); sun.light_energy = 1.8; sun.shadow_enabled = true
	vp.add_child(sun)
	var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color("#2a2018"); gm.roughness = 1.0; ground.material_override = gm
	vp.add_child(ground)
	var spin := Node3D.new(); spin.position = Vector3(3.2, 0, 0)
	vp.add_child(spin)
	var md := Tower.load_model(KsData.table("vows").amaterasu.form, "amaterasu")
	if md.size(): spin.add_child(md.root)
	var cam := Camera3D.new(); cam.fov = 34
	vp.add_child(cam)
	svc.ready.connect(func():   # frame the model: it stands right of centre, the logo and menu keep the left
		var bb: AABB = preview.aabb_of(spin)
		var h := maxf(bb.size.y, 1.0)
		var c := bb.get_center()
		var d := h * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) * 1.25
		cam.transform = Transform3D(Basis(), c + Vector3(-h * 0.45, h * 0.12, d)).looking_at(c + Vector3(-h * 0.45, 0, 0)))
	spin.set_meta("spin", true)
	var tw := spin.create_tween().set_loops()
	tw.tween_property(spin, "rotation:y", TAU, 40.0).from(0.0)
	return svc

# ---------------- campaign ----------------
func campaign(at := -1) -> void:   # at: the realm whose card is open
	clear(); mode = "campaign"; esc_to = title
	var next_i := -1
	for i in mini(int(Save.data.unlocked), MAPS.size()):
		if not Save.data.maps.get(MAPS[i].id, {}).get("won", false):
			next_i = i; break
	Nb.do("Music", "want_map", [next_i if next_i >= 0 else mini(int(Save.data.unlocked), MAPS.size()) - 1])
	var m := KsCampaign.new(); root.add_child(m); m.setup(self, next_i)
	if at >= 0: m.pick(at)

## the battle left in realm i is given up for a new one: asked first (here, not on the map: the question takes the map's place)
func restart_ask(i: int) -> void:
	confirm("Restart %s from wave 1? The battle you left at wave %d is lost, with its towers and gold. Your castle keeps every upgrade." % [MAPS[i].name, int(Battle.run_of(i).wave) + 1],
		func(): Nb.sfx("confirm"); start_battle(i, null), campaign.bind(i))

func ngp_ask(done: Callable, back: Callable) -> void:
	confirm("Start New Game+ %d? Realms, the castle and your captain level start over. You keep gear, weapons, rank and charms. Foes get tougher; gold comes twice as fast." % (Save.ngp() + 1),
		func(): Save.new_game_plus(); Nb.sfx("confirm"); done.call(), back)

# ---------------- pause ----------------
func toggle_pause() -> void:
	if pause_open: close_pause()
	else: open_pause()

func open_pause() -> void:
	var st: Variant = Nb.v("Battle", "state", "")
	if not Nb.v("Battle", "active", false) or st in ["victory", "defeat", "breach"]: return
	Nb.do("Possess", "release")
	get_tree().paused = true; pause_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := overlay(620); mode = "pause"; v.add_theme_constant_override("separation", 12)
	# where you are: the realm's picture with its name, the wave and how the castle stands
	var mi := clampi(int(Nb.v("Battle", "mapIdx", 0)), 0, MAPS.size() - 1); var M: Dictionary = bmap(); var MU: Dictionary = REGION_UI.get(M.region, REGION_UI.spring)
	var pic := TextureRect.new(); pic.texture = load("res://assets/ui/map/realm_%d.webp" % mi); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.clip_contents = true; pic.custom_minimum_size = Vector2(620, 210); pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.draw.connect(func():
		var z := pic.size; var d := Color(0.045, 0.03, 0.022)
		Kit.Paint.quad(pic, Rect2(0, z.y * 0.35, z.x, z.y * 0.65), Color(d, 0), Color(d, 0), Color(d, 0.95), Color(d, 0.95))
		pic.draw_rect(Rect2(Vector2.ZERO, z), Color(Kit.GOLD, 0.6), false, 2.0))
	var W := int(M.waves); var wv := int(Nb.v("Battle", "wave", 0))
	var cap := Kit.vbox(2, [Kit.label("Paused", 18, Kit.GOLD2), Kit.hbox(10, [Kit.icon(MU.ico, MU.col, 30), Kit.label(M.name, 34, Kit.PAPER, Kit.serif_b)]),
		Kit.label(KsNet.rival.title() if KsNet.rival else "Wave %d of %d" % [wv, W] if wv <= W else "Endless · wave %d" % wv, 20, Color("#e6d6b8"))])
	cap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); cap.grow_vertical = Control.GROW_DIRECTION_BEGIN; cap.offset_left = 20; cap.offset_bottom = -14; pic.add_child(cap)
	v.add_child(pic)
	var gs := gear_strip(1.45); gs.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(gs)
	var big := func(t: String, ico: String, cb: Callable, variant := "") -> Button:
		var b := Kit.btn(t, ico, cb, variant, 22); b.custom_minimum_size.y = 60; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return b
	var top := Kit.hbox(12, [big.call("Resume", "m_play", close_pause, "BtnRed")]); v.add_child(top)
	if KsPhoto.allowed(): var ph: Button = big.call("Photo", "m_photo", func(): Nb.node("Game").photo.open()); ph.size_flags_horizontal = Control.SIZE_SHRINK_END; ph.custom_minimum_size.x = 170; top.add_child(ph)
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 12); v.add_child(g)
	g.add_child(big.call("Gear   [U]", "m_armory", func(): mode = "none"; openInventory()))
	g.add_child(big.call("Weapons   [I]", "a_katana", func(): mode = "none"; openWeapons()))
	g.add_child(big.call("Controls", "m_keys", func(): controls(open_pause)))
	g.add_child(big.call("Settings", "kobo", func(): settings(open_pause)))
	if KsNet.rival:
		var R = KsNet.rival
		if R.where == "alone": g.add_child(big.call("Restart", "m_restart", func(): confirm("Start this match again?", func(): close_pause(); R.again(), open_pause)))
		g.add_child(big.call("Leave the match", "m_quit", func(): confirm("Leave the match? It is not saved.", func(): close_pause(); to_title(), open_pause)))
		return
	if KsNet.co and KsNet.co.in_it:
		g.add_child(big.call("Leave your ally", "m_quit", func(): confirm("Leave your ally's battle? What your captain earned is kept.", func(): close_pause(); to_title(), open_pause)))
		return
	if KsNet.co: var hl := Kit.label(KsNet.co.status(), 18, Color("#9fe8c8")); hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(hl)
	g.add_child(big.call("Restart", "m_restart", func(): confirm("Restart this battle from wave 1? Its towers and gold are lost. Your castle keeps every upgrade.", func():
		close_pause(); start_battle(int(Nb.v("Battle", "mapIdx", 0)), null), open_pause)))
	g.add_child(big.call("Save & Quit", "m_quit", func(): close_pause(); to_title()))
	if st == "wave":   # the save is the one made as the wave began
		var l := Kit.label("Continue picks up at the start of this wave", 17, Kit.DIM); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)

func close_pause() -> void:
	pause_open = false
	get_tree().paused = false
	clear(); Cam.end_menu()
	if Nb.v("Possess", "active") or Nb.v("Captain", "ctl", false) or Nb.v("Keep", "active", false):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ---------------- UPGRADES & GEAR (V6.2 UI.openInventory / invBody): U in battle ----------------
## The captain as he looks now, his level and four stats (gear's share beside each), then the five gear cards with the Forge.
func openInventory() -> void:
	var st: Variant = Nb.v("Battle", "state", "")
	if mode == "inventory": close_pause(); return
	if not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false) or st in ["victory", "defeat"]: return
	var gd: Variant = Nb.v("Hud", "guide")
	if gd is Object and gd.has_method("flag"): gd.flag("inv")
	Nb.do("Possess", "release")
	get_tree().paused = true; pause_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := overlay(1660, 1000, _still); mode = "inventory"
	inventory_body(v)

func open_inventory() -> void: openInventory()

func _iredraw() -> void:
	if mode == "inventory": mode = "none"; _still = true; openInventory(); _still = false

static func _sign(x: float) -> String: return ("+" if x > 0 else "") + (str(snappedf(x, 0.1)) if absf(x) < 1 and x != 0 else str(roundi(x)))

func inventory_body(v: VBoxContainer) -> void:
	var C := Nb.node("Captain")
	var live: bool = C != null and C.has_method("alive") and C.alive()
	var toks := 0
	for s0 in Armory.SLOTS: toks += int(Armory.st(s0[0]).tok)
	v.add_child(Up.title("m_armory", "Upgrades & Gear", "Foes drop gear and upgrades. Gear is worn at once; an upgrade is forged into its own piece.", Up.purse(toks, "m_up", Up.COIN, "to forge")))
	var cl := cap_level(float(Save.data.capXp))
	var pw := func(k: String) -> float: return Armory.power(k)
	var hp: float = C.hp_max if live else 120.0 + pw.call("hp") + CAP_LV_STEP.hp * (cl.lv - 1)
	var ar: float = C.armor if live else pw.call("armor") + CAP_LV_STEP.armor * (cl.lv - 1)
	var dm: float = C.dmg_base if live else 24.0 * (1 + Captain.lv_dmg_pct(cl.lv) / 100.0) * (1 + pw.call("dmg") / 100.0)
	var lp: float = C.hop_range if live else 12.0 + pw.call("leap")
	# left: the portrait, the level, the stats
	var left := Kit.vbox(10); left.custom_minimum_size.x = 330
	var pic := TextureRect.new(); pic.custom_minimum_size = Vector2(300, 300); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left.add_child(pic)
	preview.get_tex("looks", CapRig.portrait_id(C if live else null), KsPicSet.to(pic), -0.4)
	var lvb := Kit.label(str(cl.lv), 30, Kit.GOLD2, Kit.serif_b); lvb.custom_minimum_size.x = 34; lvb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(Kit.hbox(8, [lvb, Kit.vbox(2, [Kit.label(Armory.armor_set_name(), 21, Kit.PAPER, Kit.serif_b), Kit.label("Captain level %d · %s of %s XP" % [cl.lv, Kit.fmt(cl.into), Kit.fmt(cl.need)], 17, Kit.DIM), Kit.pbar(cl.pct, Kit.GOLD, 6, 260)])]))
	var ml: int = (cl.lv / Captain.CAP_MARK + 1) * Captain.CAP_MARK   # the next landmark level
	var M: Dictionary = Captain.mark_at(ml)
	var mk := Kit.hbox(8, [Kit.icon(M.ico, Kit.GOLD2, 20), Up.para("At level %d: %s, %s" % [ml, M.name, str(M.desc).left(1).to_lower() + str(M.desc).substr(1)], 17, Kit.DIM)])
	mk.tooltip_text = "%s · all damage +5%%" % M.desc; mk.mouse_filter = Control.MOUSE_FILTER_STOP
	left.add_child(mk)
	var stat := func(ic: String, lab: String, val: String, bonus: String) -> HBoxContainer:
		var l := Kit.label(lab, 18, Kit.DIM); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := Kit.hbox(8, [Kit.icon(ic, Kit.GOLD2, 24), l])
		if bonus != "": h.add_child(Kit.label(bonus, 17, Color("#7fe8a0")))
		h.add_child(Kit.label(val, 20, Kit.PAPER, Kit.serif_b))
		return h
	left.add_child(stat.call("m_heart", "Health", str(roundi(hp)), (_sign(pw.call("hp")) + " gear") if pw.call("hp") else ""))
	left.add_child(stat.call("m_armor", "Armour", str(roundi(ar)), (_sign(pw.call("armor")) + " gear") if pw.call("armor") else ""))
	left.add_child(stat.call("b_blade", "Weapon", str(roundi(dm)), (_sign(pw.call("dmg")) + "% gear") if pw.call("dmg") else ""))
	left.add_child(stat.call("m_wave", "Leap", "%d m" % roundi(lp), (_sign(pw.call("leap")) + " m") if pw.call("leap") else ""))
	# right: the five pieces, a row each
	var right := Kit.vbox(8); right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s0 in Armory.SLOTS: right.add_child(gear_card(s0, _iredraw))
	v.add_child(Kit.hbox(22, [left, right]))
	v.add_child(row([Kit.btn("Weapons  [I]", "a_katana", func(): Nb.sfx("ui"); mode = "none"; openWeapons()),
		Kit.btn("Castle  [O]", "m_castle", func(): Nb.sfx("ui"); mode = "none"; openCastle()),
		Kit.btn("Back to battle  [U]", "m_play", func(): Nb.sfx("ui"); close_pause())]))

# ---------------- the Weapons menu (V6.2 UI.openWeapons / armsBody, batch 37-49): I in battle ----------------
## Every line found: its form, level, the five-form track, Take it / Upgrade (Weapon Upgrades), the version switch;
## then the throwables: equip, level, perks. Time stops while it is open (the tree pause), like the gear menu.
func openWeapons() -> void:
	var st: Variant = Nb.v("Battle", "state", "")
	if mode == "weapons": close_pause(); return
	if not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false) or st in ["victory", "defeat"]: return
	Nb.do("Possess", "release")
	get_tree().paused = true; pause_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var v := overlay(1660, 1000, _still); mode = "weapons"
	weapons_body(v)

func open_weapons() -> void: openWeapons()

func _wredraw() -> void:
	if mode == "weapons": mode = "none"; _still = true; openWeapons(); _still = false

func weapons_body(v: VBoxContainer) -> void:
	var A: Node = Nb.node("Arms")
	var S: Dictionary = A.S()
	var t := int(S.tok)
	v.add_child(Up.title("a_katana", "Weapons", "Tougher foes drop Weapon Upgrades: glowing, on the field. Spend them on any weapon you have found.", Up.purse(t, "a_weaponup", Color("#7fe8ff"), "in hand")))
	var g := GridContainer.new(); g.columns = 3
	g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
	for k in A.ORDER:
		var ac := _arms_card(A, S, k); ac.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(ac)
	v.add_child(g)
	v.add_child(Kit.rich("[b]Throwables[/b]  [color=#bdb19b]%d every wave, thrown with[/color] [key]R[/key]" % A.pouch_max(), 18))
	var tg := GridContainer.new(); tg.columns = 6
	tg.add_theme_constant_override("h_separation", 8); tg.add_theme_constant_override("v_separation", 8)
	for id in A.THROW_ORDER:
		var tc := _throw_card(A, S, id); tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tg.add_child(tc)
	v.add_child(tg)
	v.add_child(row([Kit.btn("Gear & armour  [U]", "m_armory", func(): Nb.sfx("ui"); mode = "none"; openInventory()),
		Kit.btn("Castle  [O]", "m_castle", func(): Nb.sfx("ui"); mode = "none"; openCastle()),
		Kit.btn("Back to battle  [I]", "m_play", func(): Nb.sfx("ui"); close_pause())]))

## not found yet: the shape of what is still out there, and how many forms it will take
func _unknown_card(w: int, ico: String, forms: int) -> PanelContainer:
	var ic := Kit.icon(ico, Color(0, 0, 0, 0.92), 96 if forms else 64); ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(w, 0); p.tooltip_text = "Not found yet: it turns up in the field"
	p.add_theme_stylebox_override("panel", Kit._box(Color(0, 0, 0, 0.22), Color(Kit.GOLD, 0.16), 1, 10, Vector4(12, 10, 12, 10)))
	p.draw.connect(func():   # a faint light behind it, so the shape stands out
		var c := p.size * 0.5 - Vector2(0, 8 if forms else 0); var R := minf(p.size.x, p.size.y) * 0.5
		for i in 32: p.draw_primitive(PackedVector2Array([c, c + Vector2.from_angle(TAU * i / 32.0) * R, c + Vector2.from_angle(TAU * (i + 1) / 32.0) * R]), PackedColorArray([Color(0.80, 0.62, 0.42, 0.42), Color(0.80, 0.62, 0.42, 0), Color(0.80, 0.62, 0.42, 0)]), PackedVector2Array()))
	var v := Kit.vbox(10, [ic]); v.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(v)
	if forms:
		var dots := Control.new(); dots.custom_minimum_size = Vector2(0, 14); dots.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(dots)
		dots.draw.connect(func(): for i in forms: Kit.Paint.gem(dots, Vector2(dots.size.x * 0.5 + (i - (forms - 1) * 0.5) * 24.0, 7), 4.0, Color("#241913"), Color("#7d6a4c")))
	return p

## a weapon line: the form in hand, its five forms (click one you have won to carry it), what the next level brings, the price
func _arms_card(A: Node, S: Dictionary, k: String) -> Control:
	if not A.has(k): return _unknown_card(300, A.stage_at(k, 0).ico, A.PATHS[k].stages.size())
	var P: Dictionary = A.PATHS[k]
	var col := Color(P.col)
	var lv: int = int(S.lv[k]); var top: int = A.top_idx(k); var si: int = A.stage_idx(k); var S0: Dictionary = A.stage_at(k, si)
	var c: int = A.line_cost(k); var on: bool = S.main == k; var last: int = A.last(k)
	var can_pick := top >= 1
	var nm := Kit.vbox(0, [Up.text(S0.name, 21, Kit.PAPER, true), Kit.hbox(8, [Up.text("Level", 17, Kit.DIM), Up.text(str(lv), 17), Up.arrow(), Up.text(str(lv + 1), 17, Up.GOOD, true), Up.text("%s damage" % power_up(k, lv), 17, Up.GOOD)])])
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var track := Kit.hbox(8)
	for i in P.stages.size():
		var s: Dictionary = A.stage_at(k, i)
		var got: bool = i <= top
		var b := TextureButton.new(); b.texture_normal = Kit.tex(s.ico); b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED; b.custom_minimum_size = Vector2(44, 44)
		b.modulate = (col if got else Color(Kit.DIM, 0.35)) * (Color(1.25, 1.25, 1.25) if (can_pick and i == si) else Color.WHITE)
		b.tooltip_text = "%s, from level %d%s\n%s" % [s.name, i * A.ARMS_FORM, (" (carried now)" if i == si else ": click to carry it, at the power of your newest form") if can_pick and got else "", s.get("desc", "")]
		if can_pick and got and i != si:
			b.pressed.connect(func(): if A.pick_form(k, i): _wredraw())
		else: b.focus_mode = Control.FOCUS_NONE
		var ul := ColorRect.new(); ul.color = col if i == si else Color(0, 0, 0, 0); ul.custom_minimum_size = Vector2(44, 3)
		track.add_child(Kit.vbox(2, [b, ul]))
	var need: int = (top + 1) * A.ARMS_FORM
	var nb := Up.next_bar("a_plus", "Next form: %s" % P.stages[top + 1].name, "at level %d" % need, float(lv - top * A.ARMS_FORM) / A.ARMS_FORM, col) if top < last \
		else Up.next_bar("a_plus", "Final form: every level still makes it stronger", "", 1.0, col)
	if k == "bow":   # the arrows' own steps come first: fire, then the blast
		for st in CapArms.BOW_STEPS:
			if lv < int(st.at): nb = Up.next_bar("a_blast" if st.has("boom") else "a_fire", "Next: %s" % st.name, "at level %d" % int(st.at), lv / float(st.at), col); break
	var take := Kit.btn("In hand" if on else "Take it", "m_check" if on else "", func(): if A.set_main(k): _wredraw(), "", 17)
	take.disabled = on; take.custom_minimum_size.y = 54
	var up := Up.buy("Upgrade", c, int(S.tok), func():
		if A.upgrade(k): _wredraw()
		else: Nb.sfx("deny"), "", 0, "a_weaponup", Color("#7fe8ff"))
	up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var p := Up.box([Kit.hbox(12, [Up.emblem(S0.ico, col, 62), nm]), track, nb, Kit.hbox(8, [take, up])], col, on)
	p.custom_minimum_size.x = 300
	p.tooltip_text = str(S0.get("desc", ""))
	return p

## what a weapon line's next level adds to its damage, "+4%"
static func power_up(_k: String, lv: int) -> String:
	var f := func(l: int) -> float:
		var e := l / 2.0; var P := CapArms.prestige(e)
		return CapArms.growth(e) * float(P.dmg) * float(P.rate)
	return "+%d%%" % maxi(1, roundi((f.call(lv + 1) / f.call(lv) - 1.0) * 100.0))

func _throw_card(A: Node, S: Dictionary, id: String) -> Control:
	if not A.has(id): return _unknown_card(180, A.THROWS[id].ico, 0)
	var T: Dictionary = A.THROWS[id]
	var col := Color(T.col)
	var lv: int = int(S.tlv[id]); var c: int = A.throw_cost_of(id); var on: bool = S.thr == id
	var nm := Kit.vbox(0, [Up.para(A.throw_name(id), 18, Kit.PAPER, 90), Up.text("Level %d" % lv, 16, Kit.DIM)]); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var kids := [Kit.hbox(10, [Kit.icon(T.ico, col, 46), nm])]
	var nx: Variant = null
	for P in A.THROW_PERKS.get(id, []): if lv < int(P.at): nx = P; break
	var l := Up.para("Level %d: %s" % [int(nx.at), nx.name] if nx else "Stronger every level", 16, Up.GOOD if nx else Kit.DIM)
	if nx: l.tooltip_text = nx.desc; l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	kids.append(l)
	var eq := Kit.btn("In hand" if on else "Take it", "m_check" if on else "", func(): if A.equip_throw(id): Nb.sfx("ui"); _wredraw(), "", 17)
	eq.disabled = on; eq.alignment = HORIZONTAL_ALIGNMENT_CENTER
	kids.append(eq)
	kids.append(Up.buy("Upgrade", c, int(S.tok), func():
		if A.up_throw(id): _wredraw()
		else: Nb.sfx("deny"), "", 0, "a_weaponup", Color("#7fe8ff")))
	var p := Up.box(kids, col, on, 10); p.custom_minimum_size.x = 180
	p.tooltip_text = str(T.desc)
	return p

# ---------------- CASTLE UPGRADES (V6.2 UI.openCastle / castBody, batch 37b/45/49): O in battle ----------------
## Four rows (walls, guns, towers, treasury), one card per line: emblem with its level, name, what it gives now, a 10-notch bar,
## the price. Click = +1 level, Shift-click = up to 10. Each row is a chain: a line shows as "?" until the one before it has
## SHOP_CHAIN levels. Tower Posts and the Shrine Offering stand apart. Time stops while it is open.
const SHOP_GROUPS := [["walls", "Walls", "cu_g_walls", "#ffb59a"], ["guns", "Guns", "cu_g_guns", "#ffc36a"], ["towers", "Towers", "cu_g_towers", "#c8b4ff"], ["treasury", "Treasury", "cu_g_treasury", "#ffd27a"]]
const SHOP_CHAIN := 3

func openCastle() -> void:
	if KsNet.co and KsNet.co.in_it: Nb.sfx("deny"); Nb.do("Hud", "toast", ["Your ally runs the castle"]); return
	var st: Variant = Nb.v("Battle", "state", "")
	if mode == "castle": close_pause(); return
	if not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false) or st in ["victory", "defeat", "breach"]: return
	var C: Node = Nb.node("Castle")
	if C == null or not C.has_method("buy_shop"): return
	Nb.do("Possess", "release")
	var gd: Variant = Nb.v("Hud", "guide")
	if gd is Object and gd.has_method("flag"): gd.flag("guard")
	get_tree().paused = true; pause_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var o: Dictionary = tw.castle_first()   # the castle stands beside its upgrades
	var v := overlay(1140, 1000, _still, [], o.get("beside", false), o.get("wait", 0.0) * 0.6); mode = "castle"
	castle_body(v, C)

func open_castle() -> void: openCastle()

func _credraw(pop := "") -> void:
	if mode != "castle": return
	mode = "none"; _still = true; openCastle(); _still = false
	if pop != "": _pop_card(pop)

func _pop_card(k: String) -> void:
	for n in root.find_children("*", "PanelContainer", true, false):
		if n.get_meta("s", "") == k:
			for b in n.find_children("*", "Button", true, false): b.grab_focus()   # so Space or Enter buys the next level too
			await get_tree().process_frame   # its size is known once it is laid out
			if not is_instance_valid(n): return
			n.pivot_offset = n.size / 2
			var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			n.scale = Vector2(1.06, 1.06); tw.tween_property(n, "scale", Vector2.ONE, 0.25)

static func _shop_pct(v: float) -> String: return (str(roundi(v)) if v >= 1 else str(snappedf(v, 0.1))) + "%"

func shop_line(C: Node, k: String, lv: int) -> String:
	var D: Dictionary = C.SHOP[k]
	if D.get("track"):
		var v: float = C.shop_eff(k, lv) * float(D.pct); var p := _shop_pct(v)
		return {"walls": "+%s castle health", "outer": "+%s outer wall health", "spikes": "+%s spike damage", "cannons": "+%s cannon damage",
			"loops": "+%s arrow damage", "volley": "+%s castle fire rate", "keep": "+%s keep damage", "reload": "keep reloads %s faster",
			"arsenal": "+%s tower damage", "forge": "+%s blade damage", "chest": "+%s gold per kill"}.get(k, "+%s") % p
	match k:
		"masons": return "patch %s of the walls a wave" % _shop_pct(100 * C.shop_fx("masons", lv))
		"lookout": return "+%s tower range" % _shop_pct(100 * C.shop_fx("lookout", lv))
		"gatearm": return "blows on the walls −%s" % _shop_pct(100 * C.shop_fx("gatearm", lv))
		"quarter": return "reinforcing −%s" % _shop_pct(100 * C.shop_fx("quarter", lv))
		"veteran": return "towers learn +%s faster" % _shop_pct(100 * C.shop_fx("veteran", lv))
		"drills": return "troops +%s damage, +%s health" % [_shop_pct(100 * C.shop_fx("drillD", lv)), _shop_pct(100 * C.shop_fx("drillH", lv))]
		"masonry": return "segments +%s · rebuilds −%s" % [_shop_pct(100 * C.shop_fx("masonHp", lv)), _shop_pct(100 * C.shop_fx("masonCut", lv))]
		"purse": return "start every battle with +%s gold" % Kit.fmt(C.shop_fx("purse", lv))
		"racks": return "carry %d throwables into every wave" % (int(KsData.table("pouch").max) + 3 * mini(lv, 15))
		"fangs": return ("%d iron fang%s on the walls" % [lv, "" if lv == 1 else "s"]) if lv else "no fangs yet"
		"posts": return "%d of %d posts on every field" % [lv, int(D.get("cap", C.POSTS_MAX))]
		"missiles": return ("sky engines · level %d" % lv) if lv else "no engines yet"
	return ""

## the Shrine Offering (V6.2 Castle.offerLeft / offerCost / makeOffering): a relic of this realm still out there, or a blessing
func offer_left() -> int:
	if not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false): return 0
	return int(Nb.do("Loot", "relics_left", [int(Nb.v("Battle", "mapIdx", 0))], 0))
func offer_cost(C: Node) -> float:
	var mi := int(Nb.v("Battle", "mapIdx", 0)); var id: String = MAPS[clampi(mi, 0, MAPS.size() - 1)].id
	var O: Dictionary = C.P.get("offer", {}) if C.P.get("offer") is Dictionary else {}
	if offer_left() > 0: return C.nice_num(1500.0 * (1 + 0.5 * mi) * pow(1.6, int(O.get(id, 0))))
	return C.nice_num(1200.0 * (1 + 0.4 * mi) * pow(1.3, int(C.P.get("bless", 0))))
func make_offering(C: Node) -> bool:
	if C.has_method("make_offering"): return C.make_offering()
	if not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false): return false
	if KsNet.not_his(): return false
	var c := offer_cost(C)
	if not Loot.spend(c): Nb.sfx("deny"); Nb.do("Hud", "toast", ["An offering costs %s gold" % Kit.fmt(c)]); return false
	var mi := int(Nb.v("Battle", "mapIdx", 0)); var id: String = MAPS[clampi(mi, 0, MAPS.size() - 1)].id
	if not (C.P.get("shop") is Dictionary): C.P.shop = {}
	C.P.shop.offering = int(C.P.shop.get("offering", 0)) + 1
	var rel: String = Loot.roll_relic() if offer_left() > 0 else ""
	if rel != "":
		if not (C.P.get("offer") is Dictionary): C.P.offer = {}
		C.P.offer[id] = int(C.P.offer.get(id, 0)) + 1
		var stt: Variant = Nb.v("Battle", "stats")
		if stt is Dictionary: stt.relics = int(stt.get("relics", 0)) + 1
	else: C.P.bless = int(C.P.get("bless", 0)) + 1
	Save.persist()
	if mode == "castle": close_pause()   # the castle's own show (and its cards) plays after
	get_tree().create_timer(0.06).timeout.connect(func(): C.enshrine(rel if rel != "" else "blessing"))
	Bus.emit("castleShop", "offering", C.P.shop.offering)
	return true

## Tower Posts (V6.2 Castle.buyPost): the next post is placed on the field at once (World.add_post), with a build right
func buy_post(C: Node) -> bool:
	if C.has_method("buy_post"): return C.buy_post()
	if not Nb.v("Battle", "active", false) or Nb.v("Battle", "attract", false): return false
	if KsNet.not_his(): return false
	var n: int = C.posts_n()
	if n >= C.POSTS_MAX: return false
	var c: float = C.post_cost()
	if Loot.gold < c: Nb.sfx("deny"); Nb.do("Hud", "toast", ["A tower post costs %s gold" % Kit.fmt(c)]); return false
	var W := Nb.node("World")
	var pl: Variant = W.add_post() if W and W.has_method("add_post") else null
	if W and W.has_method("add_post") and pl == null: Nb.sfx("deny"); Nb.do("Hud", "toast", ["No room on this field for another post"]); return false
	Loot.spend(c)
	C.P.posts = n + 1
	if not (C.P.get("shop") is Dictionary): C.P.shop = {}
	C.P.shop.posts = n + 1
	Save.persist()
	var B := Nb.node("Battle")
	if pl != null and B and B.get("sword_start"):
		B.rights = int(B.rights) + 1; Bus.emit("plotOpen", pl, false)
	if pl != null:
		KsU.fx(&"ring", [pl.x, pl.y + 0.3, pl.z, 7.0, [3.2, 2.6, 1.2], 1.0]); KsU.fx(&"glow", [pl.x, pl.y + 2, pl.z, 6.0, [3, 2.4, 1], 0.5]); KsU.fx(&"smoke", [pl.x, pl.y + 0.5, pl.z, 14, 3, [0.55, 0.5, 0.45], 0.6, 1.4, 1.2])
		KsU.sfx("build", {"x": pl.x, "z": pl.z})
	Nb.sfx("castleUp")
	Nb.do("Hud", "banner", ["A new tower post", "Post %d of %d · yours in every realm" % [n + 1, C.POSTS_MAX], "Build on it now" if pl != null else "It stands on the field from the next battle"])
	Bus.emit("postBought", pl)
	return true

func shop_buy(C: Node, k: String) -> bool:
	if k == "offering": return make_offering(C)
	if k == "posts": return buy_post(C)
	return C.buy_shop(k)

func castle_body(v: VBoxContainer, C: Node) -> void:
	var g: float = Loot.gold
	var CL: Array = KsData.table("castle_lv")
	var lvd: Variant = CL[clampi(int(C.level), 0, CL.size() - 1)]
	v.add_child(Up.title("m_castle", "Castle Upgrades", "Bought once, yours in every realm. %s, stage %d of %d, %s bought so far." % [lvd.name if lvd is Dictionary else "Castle", C.stage(), STAGE_MAX, Kit.fmt(C.shop_total())], Up.purse(g)))
	var W: Node = Nb.node("Walls")
	var H: Array = W.holes() if W and W.has_method("holes") else []
	if not H.is_empty():
		var rc: float = W.cost() * H.size()
		var tx := Kit.vbox(0, [Up.text("%d breach%s in the wall" % [H.size(), "es" if H.size() > 1 else ""], 21, Kit.PAPER, true), Up.para("Foes pour into the courtyard until it is closed", 17, Kit.DIM)]); tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Up.box([Kit.hbox(14, [Kit.icon("c_masonry", "#ff8a6a", 40), tx, Up.buy("Rebuild", rc, g, func():
			if W.rebuild_all(): _credraw()
			else: Nb.sfx("deny"), "", 180)])], Kit.BAD, true))
	var rows: Dictionary = KsData.table("shop_rows")
	var grid := GridContainer.new(); grid.columns = 2; grid.add_theme_constant_override("h_separation", 16); grid.add_theme_constant_override("v_separation", 18)
	for G in SHOP_GROUPS:
		var gc := Color(G[3])
		var col := Kit.vbox(7); col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; col.size_flags_stretch_ratio = 1.0; col.custom_minimum_size.x = 250
		col.add_child(Kit.hbox(10, [Kit.icon(G[2], gc, 32), Kit.vbox(0, [Up.text(G[1], 21, gc, true), Up.text(SHOP_WHY[G[0]], 16, Kit.DIM)])]))
		var hid := 0
		for k in rows.get(G[0], []):
			if not C.SHOP.has(k): continue
			if C.shop_open(k): col.add_child(_shop_card(C, k, g)); continue
			hid += 1
			if hid == 1: col.add_child(_shop_unknown(C, k, gc))   # only the next one: a wall of "?" says nothing
		if hid > 1:
			var m := Up.text("and %d more after it" % (hid - 1), 16, Kit.DIM); m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; col.add_child(m)
		grid.add_child(col)
	v.add_child(grid)
	v.add_child(row([Kit.btn("Gear & armour  [U]", "m_armory", func(): Nb.sfx("ui"); mode = "none"; openInventory()),
		Kit.btn("Weapons  [I]", "a_katana", func(): Nb.sfx("ui"); mode = "none"; openWeapons()),
		Kit.btn("Back to battle  [O]", "m_play", func(): Nb.sfx("ui"); close_pause()), Kit.rich("[key]Shift[/key] + click buys 10", 17, Kit.DIM)]))
	var sh: RichTextLabel = v.get_child(-1).get_child(-1); sh.autowrap_mode = TextServer.AUTOWRAP_OFF; sh.size_flags_vertical = Control.SIZE_SHRINK_CENTER

const SHOP_WHY := {"walls": "Keep the foes out", "guns": "The castle shoots back", "towers": "Every tower, on every field", "treasury": "Gold and the captain"}

## the next line of a column: what opens it
func _shop_unknown(C: Node, k: String, gc: Color) -> PanelContainer:
	var pv: Variant = C.SHOP_PREV.get(k)
	var nx: bool = pv != null and C.shop_open(pv)
	var left := maxi(1, SHOP_CHAIN - (C.shop(pv) if pv != null else 0))
	var p := Up.box([Kit.hbox(12, [Kit.icon("m_lock", Color(gc, 0.6), 30), Up.para(("Opens after %d more %s" % [left, C.SHOP[pv].name]) if nx else "Opens later in this column", 17, Kit.DIM)])], gc)
	return p

## a line of the shop: emblem with its level, name, what one more level changes, the price
func _shop_card(C: Node, k: String, g: float) -> PanelContainer:
	var D: Dictionary = C.SHOP[k]
	var col := Color(D.col)
	var lv: int = C.posts_n() if k == "posts" else C.shop(k)
	var done: bool = k == "posts" and lv >= C.POSTS_MAX
	var c: float = 0.0 if done else (offer_cost(C) if k == "offering" else C.shop_cost(k))
	var can: bool = not done and g >= c
	var line := ""
	if k == "offering":
		var left := offer_left()
		line = ("[color=#ffd27a]brings home a relic[/color]: +1 castle stage (%d left here)" % left) if left > 0 else "[color=#ffd27a]walls mended, +6 castle upgrades[/color]"
	elif done: line = shop_line(C, k, lv)
	else: line = Up.merge(shop_line(C, k, lv).replace("fang ", "fangs ") if lv or k == "posts" else "", shop_line(C, k, lv + 1))
	var tip := "%s · level %d\n%s%s" % [D.name, lv, D.get("tip", ""), "\nComplete" if done else "" if k in ["posts", "offering"] else "\nShift-click buys up to 10 levels"]
	var em := Up.emblem(D.get("ico", "cu_" + k), col, 54)
	var badge := Up.text(str(lv), 17, Kit.PAPER, true); badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ev := Kit.vbox(0, [em]); ev.alignment = BoxContainer.ALIGNMENT_CENTER
	if k != "offering": ev.add_child(badge)
	var r := Kit.rich(line, 17, Kit.DIM); r.custom_minimum_size.x = 100
	var mid := Kit.vbox(1, [Up.text(D.name, 20, Kit.PAPER, true), r])
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mid.alignment = BoxContainer.ALIGNMENT_CENTER
	var b: Button
	if done:
		b = Kit.btn("Done", "m_check", Callable(), "", 17); b.disabled = true
	else:
		b = Up.buy("", c, g, func():
			var many := 10 if Input.is_key_pressed(KEY_SHIFT) and not k in ["posts", "offering"] else 1
			var n := 0
			for i in many:
				if not shop_buy(C, k): break
				n += 1
				if mode != "castle": return
			if n: _credraw(k), "", 118)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.tooltip_text = tip
	var p := Up.box([Kit.hbox(12, [ev, mid, b])], col, can, 10); p.set_meta("s", k); p.tooltip_text = tip
	(p.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(1)
	return p

## every key in one place (the battle itself only shows the ones that apply right now)
func controls(back: Callable = Callable()) -> void:
	var v := overlay(760, 860); mode = "controls"
	v.add_child(Kit.h2("Controls"))
	var groups := [
		["On foot", [["W A S D", "Move"], ["LMB", "Attack: keep clicking to combo, hold for a charged strike"], ["RMB", "Block; tap just as a foe strikes to parry"], ["Shift", "Sprint (hold)"], ["V", "Dodge roll"], ["Space", "Jump (cut in the air to plunge)"], ["E", "Build a tower on a plot · climb into a tower you stand next to · lead a barracks · enter the castle"], ["Wheel", "Zoom a rifle in and out while you aim"], ["Z", "Switch weapon"], ["R", "Throw your throwable · at the castle wall: man the keep’s weapon"], ["B", "War call (with a maxed banner)"], ["C", "Call the storm (Raijin’s Twin Axes, once their blue ring is full)"], ["U", "Upgrades: the tower beside you, else your gear, level and stats"], ["G T", "Beside a tower: strengthen it with gold · repair it"], ["1–0", "Climb into the tower beside you"]]],
		["In a tower", [["LMB", "Fire"], ["RMB", "Aim (the tower fades away)"], ["Wheel", "Zoom a sniper’s scope in and out while you aim"], ["Space", "Overdrive: linked towers fire where you aim (1 a wave, +1 every 5 waves)"], ["E", "Leap to the tower or castle you look at; look elsewhere and you hop out"], ["1–0 H", "Leap to that tower · to the castle"], ["U G", "This tower’s menu · strengthen it with gold"], ["Q", "Hop out"], ["Backspace", "Restart this tower on a new path (asks first)"]]],
		["In the castle", [["E", "Back out to fight, or to the tower you picked"], ["1–0", "Pick a tower"], ["G R T", "The picked tower: strengthen · repair · change target"], ["R", "Man the keep’s weapon"]]],
		["Anywhere in battle", [["O I", "Castle upgrades · weapons"], ["Enter", "Start the next wave"], ["J P", "Auto-skip the break · game speed"], ["Esc", "Pause"]]]]
	for g in groups:
		v.add_child(Kit.label(g[0].to_upper(), 14, Kit.GOLD2))
		var grid := GridContainer.new(); grid.columns = 2
		grid.add_theme_constant_override("h_separation", 18); grid.add_theme_constant_override("v_separation", 4)
		for k in g[1]:
			var keys := " ".join(Array(k[0].split(" ")).map(func(x): return "[key]%s[/key]" % x))
			var kl := Kit.rich(keys, 14); kl.custom_minimum_size.x = 150
			grid.add_child(kl)
			grid.add_child(Kit.label(k[1], 15, Kit.PAPER))
		v.add_child(grid)
	v.add_child(row([_back(back if back.is_valid() else clear)]))

func confirm(msg: String, yes: Callable, no: Callable = Callable()) -> void:
	var v := overlay(520)
	var l := Kit.rich("[center]%s[/center]" % msg, 17); l.custom_minimum_size.x = 480
	v.add_child(l)
	v.add_child(row([Kit.btn("Yes", "", yes, "BtnRed"), Kit.btn("No", "", func(): no.call() if no.is_valid() else clear())]))
	esc_to = no if no.is_valid() else clear

# ---------------- settings ----------------
func settings(back: Callable = Callable()) -> void:
	var v := overlay(1640, 980); mode = "settings"
	var S := Save.settings()
	v.add_child(Kit.h2("Settings"))
	var cols := Kit.hbox(18)
	var left := Kit.vbox(14); var mid := Kit.vbox(14); var right := Kit.vbox(14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL; right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left); cols.add_child(mid); cols.add_child(right)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	var sound := _grp(left, "m_sound", "Sound")
	_slider(sound, "master", "Master volume", 0, 1, 0.05)
	_slider(sound, "sfx", "Effects", 0, 1, 0.05)
	_slider(sound, "music", "Music", 0, 1, 0.05)
	_slider(sound, "ambience", "Ambience", 0, 1, 0.05)
	_select(sound, "battleMusic", "Battle music", [["realm", "Realm scores"], ["record", "Gears of the Shogun"]])
	_select(sound, "sound", "Sound detail", [["auto", "Auto · now " + Perf.aud_name()], ["full", "Full"], ["lean", "Balanced"], ["lite", "Light"]], Perf.apply_settings)
	var ctl := _grp(left, "m_mouse", "Controls")
	_slider(ctl, "sens", "Mouse sensitivity", 0.2, 3, 0.05)
	_slider(ctl, "fov", "Tower view FOV", 60, 100, 1)
	_check(ctl, "invertY", "Invert mouse Y")
	_check(ctl, "edgePan", "Edge panning")
	var game := _grp(mid, "m_wave", "Gameplay")
	_check(game, "autoWave", "Auto-skip the break")
	_check(game, "hints", "Show hints")
	_check(game, "tips", "Tutorial tips")
	_check(game, "intros", "New foe close-ups")
	_select(game, "siege", "Horde", [["gentle", "Gentle"], ["siege", "Siege"], ["overwhelm", "Overwhelming"]])
	_select(game, "lean", "Horde size", [["auto", "Auto · now " + ("Lean" if Perf.lean_k() < 1 else "Full")], ["off", "Full"], ["on", "Lean · fewer, tougher foes"]])
	var rb := Kit.btn("Replay tips", "", Callable(), "", 18)
	rb.pressed.connect(func():
		Save.data.guide = {"done": {}}
		if Save.data.get("story") is Dictionary: Save.data.story.lessons = 0; Save.data.story.castleLesson = 0
		S.tips = true; S.hints = true; Save.persist(); Nb.sfx("confirm"); rb.text = "Tips reset ✓"
		var H := Nb.node("Hud")
		if H and H.get("guide"): H.guide.reset())
	_put(game, "First-play tips", rb)
	var ro := Kit.btn("Replay the opening", "", Callable(), "", 18)
	ro.pressed.connect(func():
		Save.data.get_or_add("story", {}).intro = 0; Save.persist(); Nb.sfx("confirm"); ro.text = "Plays when realm 1 begins ✓")
	_put(game, "Opening story", ro)
	var disp := _grp(right, "m_eye", "Display")
	var q := [["auto", "Auto · now " + Perf.tier_name()]]
	for t in Perf.TIERS: q.append([t, Perf.tier_name(t)])
	_select(disp, "quality", "Graphics", q, Perf.apply_settings)
	_select(disp, "favor", "Auto favours", [["smooth", "Smoothness (higher frame rate)"], ["balanced", "Balanced"], ["sharp", "Detail (sharper, fewer frames)"]], func(): Perf.grace(1500))
	_select(disp, "ui", "Interface size", [[0.9, "Small"], [1, "Normal"], [1.15, "Large"], [1.3, "Larger"], [1.5, "Largest (4K)"]], apply_scale)
	_check(disp, "perfMode", "Performance mode", Perf.apply_settings)
	_slider(disp, "shake", "Screen shake", 0, 1.5, 0.05)
	_check(disp, "fullscreen", "Fullscreen", func(): set_fullscreen(bool(S.fullscreen)))
	_check(disp, "outlines", "Ink outlines")
	_check(disp, "threat", "Enemy markers")
	_check(disp, "showFps", "Show FPS")
	_check(disp, "reduceFlash", "Reduce flashes")
	var done := func(): Save.persist(); back.call() if back.is_valid() else clear()
	esc_to = done
	var bt := [Kit.btn("Done" if pause_open else "Done  [Esc]", "", done, "", 18)]
	if KsNet.rival == null and not (KsNet.co and KsNet.co.in_it):   # (a match has a throwaway save: a backup of it, or a reset, would not be the campaign's)
		bt.append_array([Kit.btn("Export save", "", func(): text_box("Copy this code to keep a backup of your progress:", Save.export_code(), back), "", 18),
			Kit.btn("Import save", "", func(): text_box("Paste a save code. It replaces the progress in %s:" % Save.title_of(Save.slot, Save.data), "", back, true), "", 18),
			Kit.btn("Reset progress", "", func(): confirm("Erase ALL progress in %s (rank, gear, charms, unlocked maps)? Your other save files stay." % Kit.plain(Save.title_of(Save.slot, Save.data)), func():
				Save.reset()
				if Nb.v("Battle", "active", false): to_title()
				else: title(), func(): settings(back)), "BtnRed", 18)])
	v.add_child(row(bt))

func _grp(parent: Control, ico: String, name: String) -> GridContainer:
	var p := Kit.panel(0, "Chip")
	var v := Kit.vbox(8)
	v.add_child(Kit.hbox(8, [Kit.icon(ico, Kit.GOLD2, 28), Kit.label(name.to_upper(), 20, Kit.GOLD2)]))
	var g := GridContainer.new(); g.columns = 3
	g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 6)
	v.add_child(g); p.add_child(v); parent.add_child(p)
	return g

func _put(g: GridContainer, label: String, c: Control, val: Control = null) -> void:
	var l := Kit.label(label, 20, Kit.PAPER); l.custom_minimum_size = Vector2(190, 38); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.add_child(l)
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if c is CheckButton else Control.SIZE_EXPAND_FILL
	g.add_child(c)
	g.add_child(val if val else Control.new())

func _apply_setting(k: String) -> void:
	if k in ["master", "sfx", "music", "ambience", "battleMusic"]:   # the audio port owns the buses: hand it the values
		sync_audio()
	Bus.emit("settings", k, Save.settings().get(k))

func _slider(g: GridContainer, k: String, label: String, lo: float, hi: float, step: float) -> void:
	var S := Save.settings()
	var s := HSlider.new()
	s.min_value = lo; s.max_value = hi; s.step = step; s.value = float(S.get(k, lo))
	s.custom_minimum_size = Vector2(170, 30); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fmt := func(x: float) -> String: return "%d°" % roundi(x) if k == "fov" else "%d%%" % roundi(x * 100)
	var val := Kit.label(fmt.call(s.value), 18, Kit.DIM); val.custom_minimum_size.x = 58
	s.value_changed.connect(func(x): S[k] = x; val.text = fmt.call(x); _apply_setting(k); Save.persist())
	_put(g, label, s, val)

func _check(g: GridContainer, k: String, label: String, after: Callable = Callable()) -> void:
	var S := Save.settings()
	var c := CheckButton.new()
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]: c.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	c.button_pressed = bool(S.get(k, true if k == "threat" else false))
	c.toggled.connect(func(on): S[k] = on; _apply_setting(k); Save.persist(); if after.is_valid(): after.call())
	_put(g, label, c)

func _select(g: GridContainer, k: String, label: String, opts: Array, after: Callable = Callable()) -> void:
	var S := Save.settings()
	var o := OptionButton.new()
	o.fit_to_longest_item = false
	o.custom_minimum_size.x = 170; o.add_theme_font_size_override("font_size", Kit.fs(18)); o.clip_text = true
	for i in opts.size():
		o.add_item(opts[i][1], i)
		if str(S.get(k)) == str(opts[i][0]) or (opts[i][0] is float or opts[i][0] is int) and float(S.get(k, 1)) == float(opts[i][0]):
			o.select(i)
	o.item_selected.connect(func(i): S[k] = opts[i][0]; _apply_setting(k); Save.persist(); if after.is_valid(): after.call())
	_put(g, label, o)

func text_box(msg: String, val: String, back: Callable, imp := false) -> void:
	var v := overlay(560)
	v.add_child(Kit.label(msg, 16))
	var ta := TextEdit.new()
	ta.text = val; ta.custom_minimum_size = Vector2(520, 130)
	ta.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	ta.add_theme_font_size_override("font_size", 12)
	v.add_child(ta)
	ta.gui_input.connect(func(e: InputEvent):   # (with text selected a TextEdit keeps Esc for itself)
		if not e.is_action_pressed("ui_cancel"): return
		ta.accept_event()
		if pause_open: close_pause()
		else: Nb.sfx("ui"); esc_to.call())
	ta.grab_focus.call_deferred(); ta.select_all.call_deferred()
	if not imp and DisplayServer.get_name() != "headless": DisplayServer.clipboard_set(val)
	var kids := []
	if imp:
		kids.append(Kit.btn("Import", "", func():
			if Save.import_code(ta.text): Meta.sync(); toast_msg("Save imported."); to_title()
			else: ta.add_theme_stylebox_override("normal", Kit._box(Color("#120c0a"), Kit.BAD, 2, 6)), "BtnRed"))
	kids.append(_back(func(): settings(back)))
	v.add_child(row(kids))

# ---------------- choice: big picture cards (build, upgrade, vows) ----------------
## cards: [{name, jp?, desc, col, ico? | pic: [cat, id], tag?, stats?: [[icon, name, now, after, better]], then?: [[icon, name]], cost?, dis?}]. Time stops while open; keys 1-2-3 pick.
var _choice_from := 0              # ms: a card can be picked from then on
const READ := 0.65                 # s: a choice that comes up by itself can be seen this long before anything on it can be clicked
## nothing on the menu just opened can be clicked or picked for s real seconds, at any game speed. Counted from its first drawn frame, so a
## slow frame as it opens takes nothing off. A press that began before then never picks, even if it is let go later
func _hold_off(s: float) -> void:
	var hold := Control.new(); hold.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(hold)
	_choice_from = Time.get_ticks_msec() + 60000
	for i in 2:
		await get_tree().process_frame
		if not is_instance_valid(hold) or hold.is_queued_for_deletion(): return
	_choice_from = Time.get_ticks_msec() + int(s * 1000.0)
	hold.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale().tween_callback(hold.queue_free).set_delay(s)

var choice_back := Callable()      # set after choice(): where closing it without a pick leads (a choice asked on the title)
func choice(ttl: String, sub: String, cards: Array, on_pick: Callable, extra: Dictionary = {}) -> void:
	var wait: float = extra.get("wait", 0.0)   # a tower's cards: the view goes to the tower first, and nothing is picked before it is there
	var v := overlay(mini(1500, 340 * cards.size() + 60), 0, false, [], extra.get("beside", false), wait); mode = "choice"
	var pop: bool = extra.get("pop", false)   # it came up by itself: he may be in the middle of shooting
	_choice_from = Time.get_ticks_msec()
	if pop or wait > 0.0: _hold_off(wait + (READ if pop else 0.0))
	choice_open = true; asking = ""
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_choice_n = cards.size()
	_choice_pick = func(i: int):
		if cards[i].get("dis"): return
		Nb.sfx("confirm"); choice_back = Callable(); close_choice(); on_pick.call(i)
	choice_back = Callable()
	var hd := Up.text(ttl, 32, Kit.PAPER, true); hd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(hd)
	if sub != "":
		var s := Kit.rich("[center]%s[/center]" % sub, 18, Kit.DIM); v.add_child(s)
	if extra.has("rules"):   # [[icon, colour, sentence], ...]: the icons in one column
		var rl := Kit.vbox(12); rl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		for q in extra.rules: rl.add_child(Kit.hbox(14, [Kit.icon(q[0], Color(q[1]), 30), Kit.label(q[2], 22, Color("#e6d6b8"))]))
		var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_top", 6); pad.add_theme_constant_override("margin_bottom", 14); pad.add_child(rl); v.add_child(pad)
	var h := Kit.hbox(16); h.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in cards.size():
		h.add_child(_card(cards[i], i))
		# batch 47: a dealt card turns over with a sound of its own (V6.2 Choice.show)
		var rar := str(cards[i].get("rar", ""))
		if rar != "":
			var big := rar in ["legendary", "epic", "elite"]
			var snd := "gearDrop" if big else "confirm" if rar == "rare" else "ui"
			var o := {"rarity": "legend" if rar in ["legendary", "elite"] else "epic", "x": 0, "z": 0}
			var my: WeakRef = weakref(v)   # held weakly: a pick before the timer frees v, and a freed capture errors ("Lambda capture at index 0 was freed")
			get_tree().create_timer(0.42 + i * 0.2, true, false, true).timeout.connect(func(): if my.get_ref() and choice_open: Nb.do("Sfx", "play", [snd, o]))
	v.add_child(h)
	if pop:   # darker until they can be picked, then they light up
		h.modulate = Color(0.62, 0.62, 0.62)
		h.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale().tween_property(h, "modulate", Color.WHITE, 0.15).set_delay(wait + READ - 0.1)
	Nb.sfx("vowOpen")
	var bt := [Kit.btn("Not now  [Esc]", "", func(): close_choice(); Bus.emit("choiceCancel"))]
	if extra.has("label"):
		var eb := Kit.btn(extra.label, extra.get("ico", ""), func(): close_choice(); extra.go.call())
		eb.disabled = bool(extra.get("dis", false)); bt.push_front(eb)
	v.add_child(row(bt))

func _card(c: Dictionary, i: int) -> Button:
	var col := Color(c.get("col", "#d7b05a"))
	var b := Button.new()
	b.disabled = bool(c.get("dis", false))
	var sb := Kit._box(Color(col.darkened(0.85), 0.96), Color(col, 0.5), 1, 12, Vector4(14, 14, 14, 14))
	b.add_theme_stylebox_override("normal", sb)
	var sh: StyleBoxFlat = sb.duplicate(); sh.border_color = col; sh.shadow_color = Color(col, 0.35); sh.shadow_size = 14; sh.bg_color = col.darkened(0.75)
	b.add_theme_stylebox_override("hover", sh)
	b.add_theme_stylebox_override("pressed", sh)
	b.add_theme_stylebox_override("disabled", sb)
	var v := Kit.vbox(7)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(0, 150)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if c.has("pic"): preview.get_tex(c.pic[0], c.pic[1], KsPicSet.to(pic))
	else:
		pic.texture = Kit.tex(c.get("ico", "kobo")); pic.self_modulate = col.lightened(0.3) if col.get_luminance() < 0.25 else col
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # the 512 px card symbols (s_*.svg) shrink cleanly
	v.add_child(pic)
	var key := Kit.key_cap(str(i + 1), 40); key.set_anchors_preset(Control.PRESET_TOP_LEFT); pic.add_child(key)
	var nm := Kit.hbox(8, [Up.text(c.get("name", ""), 24, Kit.PAPER, true)])
	if c.get("jp"): nm.add_child(Kit.label(c.jp, 17, col, Kit.jp))
	v.add_child(nm)
	if c.get("tag") and c.tag != c.get("desc"): v.add_child(Up.para(c.tag, 17, col.lightened(0.25)))
	var d := Up.para(c.get("desc", ""), 17, Color("#d2c6ae"))
	v.add_child(d)
	# what it does to the numbers, and what it can become: both stand at the foot of the card, so the cards compare line by line
	var foot := Kit.vbox(4); foot.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	for r in c.get("stats", []): foot.add_child(Up.diff(r[0], r[1], r[2], r[3], r[4], 18, 78))
	if c.get("then", []).size():
		var th := Kit.hbox(10, [Up.text(c.get("then_l", "Then"), 16, Kit.DIM)])
		for r in c.then:
			var ic := Kit.icon(r[0], col.lightened(0.15), 30); ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; th.add_child(ic)
		foot.add_child(_rule()); foot.add_child(th)
	if foot.get_child_count(): v.add_child(foot)
	else: foot.free()
	if c.has("cost"): v.add_child(Kit.rich("[color=#ffd27a][b]%s[/b] gold[/color]" % Kit.fmt(c.cost), 15))
	Up.fill(b, v, 320, Vector2(18, 16))
	b.pressed.connect(func(): if Time.get_ticks_msec() >= _choice_from: _choice_pick.call(i))
	return b

func close_choice() -> void:
	choice_open = false; asking = ""
	get_tree().paused = pause_open
	clear(); Cam.end_menu()
	var b := choice_back; choice_back = Callable()
	if b.is_valid(): b.call()

## the vow chooser: a Tier III tower picks one of its three vows (V6.2 UI.openVows / Choice.vows)
func vows(t: Variant, on_pick: Callable = Callable(), extra: Dictionary = {}) -> void:
	var form: String = t.get("form") if t else ""
	var T: Variant = KsData.entry("towers", form)
	if not (T is Dictionary) or not T.get("vows"): return
	var cards := []
	var pal: Dictionary = KsData.table("palette")
	for vid in T.vows:
		var V: Dictionary = KsData.entry("vows", vid)
		var glow: String = pal.get(V.get("fin", ""), {}).get("glow", "#d7b05a")
		cards.append({"name": Kit.vow_name(V.name), "jp": V.get("jp", ""), "desc": _card_desc(V.get("desc", "")), "col": glow, "ico": "s_" + vid,
			"stats": tw.compare(t, form, vid).filter(func(r): return r[2] != r[3] and r[3] != "") if t is Tower else []})
	choice("Swear a Vow", "%s takes its last form. A vow is for good." % T.name, cards, func(i):
		Save.codex_add("vows", T.vows[i])
		if on_pick.is_valid(): on_pick.call(T.vows[i])
		else: Nb.do("Towers", "swearVow", [t, T.vows[i]]), extra)

static func _card_desc(d: String) -> String:
	return RegEx.create_from_string("\\s*\\([^)]*\\)").sub(d, "", true).strip_edges()

# ---------------- results ----------------
const Results := preload("res://scripts/ui/results.gd")

## the full-screen layer a battle ends on
func _results(win: bool, col: Color) -> Control:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	clear(); mode = "result"
	Nb.do("Hud", "menu_over", [true])
	if Hud.toasts: for c in Hud.toasts.get_children(): c.queue_free()   # (the rank he just rose to lay over the emblem; the screen tells it itself)
	return Results.open(root, win, col)

## what grew: the castle (with the relics carried home) and the commander's rank (with the charms won)
func _res_growth(R: Control, lost: bool) -> void:
	var g: Dictionary = Nb.v("Castle", "gained", {"relics": [], "ups": 0})
	var st := castle_stage(); var n: int = g.relics.size()
	var r: Dictionary = Meta.rank_info(); var up: bool = int(Save.data.rank) > int(Nb.v("Battle", "rank0", Save.data.rank))
	var rank: Control = R.growth("m_rank", "Rank %d · %s" % [r.rank, r.title], "%s / %s XP to the next rank" % [Kit.fmt(r.into), Kit.fmt(r.need)], r.pct, Kit.SPIRIT, "Rank up" if up else "")
	if KsNet.co and KsNet.co.in_it: R.add(row([rank])); g = {"relics": [], "ups": 0}
	else: R.add(row([R.growth("m_castle", CASTLE_LV[stage_tier(st)].name, "Castle stage %d of %d%s" % [st, STAGE_MAX, " · kept for good" if lost and (n or g.ups) else ""], float(st) / STAGE_MAX, Kit.GOLD, "+%d stage%s" % [n, "s" if n > 1 else ""] if n else ""), Control.new(), rank]))
	var rr := HFlowContainer.new(); rr.alignment = FlowContainer.ALIGNMENT_CENTER; rr.add_theme_constant_override("h_separation", 12); rr.add_theme_constant_override("v_separation", 10)
	for id in g.relics:
		var rel := relic(id)
		if rel: rr.add_child(_tile("rs_" + rel.shape, rel.col, "Relic", rel.name))
	for cc in Nb.v("Battle", "newCharms", []):
		var ci := charm_ico(cc.id); rr.add_child(_tile(ci[0], ci[1], "New charm", cc.name))
	if g.ups: rr.add_child(_tile("m_up", Kit.GOLD2, "Castle", "+%d upgrade%s" % [g.ups, "" if g.ups == 1 else "s"]))
	if rr.get_child_count(): R.add(rr)
	else: rr.free()

## info: {first: bool, cxp: int}
func victory(info: Dictionary) -> void:
	var mi: int = int(Nb.v("Battle", "mapIdx", 0))
	var M: Dictionary = bmap()
	var RU: Dictionary = REGION_UI.get(M.region, REGION_UI.spring)
	var st: Dictionary = Nb.v("Battle", "stats", {})
	var B: Variant = KsData.entry("boss_defs", M.boss) if M.get("boss") else null
	var fin: bool = mi == MAPS.size() - 1 and not Nb.v("Battle", "attract", false)
	if fin and not Save.data.get("ngReady") and not (KsNet.co and KsNet.co.in_it):
		Save.data.ngReady = true; Save.persist()
	var R := _results(true, Color("#f3c766"))
	R.head(RU.ico, "Victory", "%d. %s" % [mi + 1, M.name] + ("  ·  %s broken" % B.name if B else ""))
	var guest: bool = KsNet.co != null and KsNet.co.in_it   # (the realm and the castle are his ally's)
	if not guest: R.crests(Battle.CRESTS, Battle.crests_of(Save.data.maps.get(M.id, {})), int(Battle.crests_new), int(Arms.crest_paid.get(M.id, 0)))
	var nums := [["m_wave", int(Nb.v("Battle", "wave", 0)), "", "waves held", Color("#f3d68e")], ["m_ram", st.get("kills", 0), "", "foes broken", Color("#ff8a6a")]]
	if st.get("gear"): nums.append(["m_armor", st.gear, "", "gear found", Color("#c9a0ff")])
	nums.append(["m_xp", info.get("cxp", 0), "", "rank XP", Color("#74d9ff"), "+"])
	nums.append(["b_blade", cap_level(float(Save.data.capXp)).lv, "", "captain level", Color("#ffe7a8")])
	R.numbers(nums)
	_res_growth(R, false)
	if fin:
		var f := Kit.rich("[ico=m_boss] [b]The Last Castle has fallen.[/b]\nNew Game+ %d: back to realm 1 and captain level 1 · keep your gear, weapons and rank · foes tougher, more of them, harder blows · gold twice as fast" % (Save.ngp() + 1), 14); f.custom_minimum_size.x = 1100; f.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; R.add(f)
	var bt := [Kit.btn("Keep going · endless", "m_endless", func(): Nb.sfx("confirm"); clear(); Nb.do("Battle", "continueFree"); Nb.do("Game", "resumeControl"), "BtnRed" if fin else "", 20)]
	if not fin:
		var kept: Variant = Battle.run_of(mi + 1)   # (left there earlier: he goes on with it)
		bt.push_front(Results.go("res://assets/ui/map/realm_%d.webp" % (mi + 1), "Continue at wave %d" % (int(kept.wave) + 1) if kept else "New realm open" if info.get("first") else "Next realm", MAPS[mi + 1].name, func(): Nb.sfx("confirm"); start_battle(mi + 1, kept)))
	if fin: bt.append(Kit.btn("New Game+", "m_restart", func(): ngp_ask(to_title, func(): victory(info)), "BtnGold", 20))
	bt.append(Kit.btn("Campaign", "m_camp", to_title, "", 20))
	_co_note(R)
	R.buttons(_co_wait() if guest else bt)
	if not guest: var kl := Kit.label("This battle is kept as it stands. Come back to it from the campaign map whenever you like.", 24, Kit.DIM); kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; R.add(kl)

## info: {free: bool, hearts: bool, cxp: int}
func defeat(info: Dictionary) -> void:
	var mi: int = int(Nb.v("Battle", "mapIdx", 0))
	var M: Dictionary = bmap()
	var st: Dictionary = Nb.v("Battle", "stats", {})
	var W: int = int(M.waves)
	var wave: int = int(Nb.v("Battle", "wave", 0))
	var rec: Dictionary = Save.data.maps.get(M.id, {})
	var hearts: int = int(Nb.v("Battle", "capHearts", 3))   # V6.2 CAP_HEARTS
	var times: String = (["", "once", "twice", "three times", "four times", "five times"][hearts] if hearts <= 5 else "%d times" % hearts)
	var cw: int = 0 if info.get("free") else Battle.check_wave(M.id)
	var R := _results(false, Color("#a08c7c"))
	R.head("m_castle", "The End" if info.get("free") else "Defeat",
		("The captain fell %s" % times + ("" if cw else " · start the map over")) if info.get("hearts") else "The endless siege ends" if info.get("free") else "The castle has fallen")
	var nums := []
	if info.get("free"):
		nums.append(["m_endless", wave, "", "endless wave", Color("#f3d68e")]); nums.append(["m_rank", rec.get("free", wave), "", "best on this field", Color("#ffd27a")])
	else: nums.append(["m_wave", wave, " / %d" % W, "wave reached", Color("#f3d68e")])
	nums.append(["m_ram", st.get("kills", 0), "", "foes broken", Color("#ff8a6a")])
	nums.append(["m_xp", info.get("cxp", 0), "", "rank XP", Color("#74d9ff"), "+"])
	R.numbers(nums)
	_res_why(R, "captain" if info.get("hearts") else "castle")
	_res_growth(R, true)
	var again := Kit.btn("Start over" if cw else "Try again", "m_restart", func(): Nb.sfx("confirm"); start_battle(mi, null), "" if cw else "BtnRed", 24)
	_co_note(R)
	R.buttons(_co_wait() if KsNet.co and KsNet.co.in_it else ([Kit.btn("Try again from wave %d" % cw, "m_play", func(): Nb.sfx("confirm"); start_check(mi), "BtnRed", 24)] if cw else []) + [again, Kit.btn("Campaign", "m_camp", to_title, "", 24)])

## why it was lost and what he can still do about it: the foes that did the harm, gold never spent, upgrades waiting. Nothing to say, no row.
func _res_why(R: Control, what: String) -> void:
	var kids := []
	var foes := []
	for id in Battle.worst(what):
		var tex := NextWave.face(id)
		if tex == null: continue
		var pic := TextureRect.new(); pic.texture = tex; pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.custom_minimum_size = Vector2(76, 76); pic.tooltip_text = str(Battle.harm_names.get(id, ""))
		var plate := PanelContainer.new(); plate.add_theme_stylebox_override("panel", Kit._box(Color(0.5, 0.4, 0.29, 0.9), Color("#ff6a4a", 0.6), 1, 8, Vector4(2, 2, 2, 2)))   # (dark machines on a dark screen)
		plate.add_child(pic); foes.append(plate)
	if foes.size(): kids.append(_why_chip(Kit.hbox(6, foes), "Broke the castle" if what == "castle" else "Felled the captain", foes[0].get_child(0).tooltip_text, Color("#ff6a4a")))
	var g: float = Loot.gold
	if Hud._shop_now(Battle.castle())[0]: kids.append(_why_chip(Kit.icon("rs_coin", Kit.GOLD2, 46), "Gold never spent", Kit.fmt(g), Kit.GOLD))
	var n := Armory.to_forge()
	if n: kids.append(_why_chip(Kit.icon("cu_forge", Color("#ffb37a"), 46), "Gear upgrades to forge", str(n), Color("#ffb37a")))
	n = Arms.can_buy()
	if n: kids.append(_why_chip(Kit.icon("a_weaponup", Color("#7fe8ff"), 46), "Weapon Upgrades to use", str(n), Color("#7fe8ff")))
	if kids.is_empty(): return
	var h := Kit.hbox(18, kids); h.alignment = BoxContainer.ALIGNMENT_CENTER; R.add(h)
func _why_chip(pic: Control, small: String, big: String, c: Color) -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", Kit._box(Color(0.16, 0.12, 0.1, 0.82), Color(c, 0.55), 1, 10, Vector4(14, 8, 18, 8)))
	var t := Kit.vbox(-4, [Kit.label(big, 34 if big.left(1).is_valid_int() else 28, Kit.PAPER)] if big != "" else []); t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_child(Kit.label(small, 24, Kit.DIM)); p.add_child(Kit.hbox(12, [pic, t])); p.custom_minimum_size.y = 96
	return p

## a friend's battle is over: he follows his ally into the next one, or leaves
func _co_wait() -> Array: return [Kit.btn("Leave your ally", "m_quit", to_title, "", 24)]
func _co_note(R: Control) -> void: if KsNet.co and KsNet.co.in_it: var l := Kit.label("Your ally chooses what comes next, and you come along", 26, Color("#9fe8c8")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; R.add(l)

## a lost realm again from its last 10th wave (Battle.check_wave)
func start_check(mi: int) -> void:
	start_battle(mi, Battle.check_run(MAPS[mi].id))

# ---------------- codex ----------------
func codex(tab := "enemies") -> void:
	var C: Dictionary = Save.data.codex
	var EN: Array = KsData.table("enemy_defs")
	var TW: Dictionary = KsData.table("towers")
	var live: Array = KsData.table("forms_live")
	var l3 := TW.keys().filter(func(f): return int(TW[f].tier) == 3)
	var n_vows := 0
	for f in l3:
		n_vows += TW[f].vows.size() if live.has(f) else TW[f].vows.filter(func(x): return C.vows.has(x)).size()
	var counts := {"enemies": "%d/%d" % [C.enemies.filter(func(k): return KsData.entry("enemy_defs", k) != null).size(), EN.size()], "vows": "%d/%d" % [C.vows.size(), n_vows]}
	var tabs := Kit.hbox(6); tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in [["enemies", "Engines"], ["bosses", "Great Engines"], ["towers", "Towers"], ["vows", "Vows"]]:
		var b := Kit.btn(t[1] + ("  " + counts[t[0]] if counts.has(t[0]) else ""), "", func(): codex(t[0]), "BtnGold" if t[0] == tab else "", 20)
		tabs.add_child(b)
	# the way out and the tabs stay put while the pages scroll
	var hint: String = {"enemies": "Meet an engine in battle to fill in its page.", "bosses": "Face a great engine to fill in its page.", "towers": "Raise a tower of that form to fill in its page.", "vows": "Swear a vow to fill in its page."}[tab]
	var v := overlay(1640, 980, false, [Up.title("m_codex", "Codex", hint, _back(title)), tabs]); mode = "codex"; esc_to = title   # (overlay clears it)
	var grid := GridContainer.new(); grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10); grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	const TRAITS := {"plated": "Plated", "warded": "Warded", "smoke": "Smoke", "kite": "Flying", "regen": "Self-winding", "mantlet": "Mantlet", "burst": "Steam-dash", "hopper": "Hopper", "mechanic": "Mechanic", "charger": "Charger"}
	match tab:
		"enemies":
			for d in EN:
				var seen: bool = C.enemies.has(d.id)
				var tr := ""
				if d.get("traits") is Dictionary: tr = " · ".join(d.traits.keys().map(func(k): return TRAITS.get(k, k)))
				var extra := ""
				if seen and d.get("split") is Array:
					extra = "\n[color=#bdb19b]Breaks into: %s[/color]" % ", ".join(d.split.map(func(s): return "%d× %s" % [int(s[1]), KsData.entry("enemy_defs", s[0]).name]))
				grid.add_child(_centry(seen, "enemies", d.id, d.col[1], d.name, tr, d.get("lore", "") + extra, d.size))
		"bosses":
			grid.columns = 2
			var BD: Dictionary = KsData.table("boss_defs")
			for k in BD:
				var d: Dictionary = BD[k]
				var col: String = d.col[1] if d.get("col") is Array else "#ff6a3a"
				grid.add_child(_centry(C.enemies.has(k), "bosses", k, col, d.name, d.get("title", ""), d.get("lore", ""), "", 2))
		"towers":
			for id in TW:
				var T: Dictionary = TW[id]
				if not live.has(id) and not C.forms.has(id): continue
				var seen: bool = int(T.tier) < 3 or C.forms.has(id)
				var br: Dictionary = BRANCH[T.br]
				var sub := "%s · Tier %s%s" % [br.name, ["", "I", "II", "III"][int(T.tier)], " · " + T.role if T.get("role") else ""]
				var desc: String = T.get("desc", "")
				if int(T.tier) == 3 and seen:
					var s: int = Meta.mastery_stars(id)
					desc += "\n[color=#f3d68e]Mastery %s%s[/color] [color=#bdb19b]%s kills[/color]" % ["★".repeat(s), "☆".repeat(5 - s), Kit.fmt(Save.data.mastery.get(id, 0))]
				grid.add_child(_centry(seen, "towers", id, br.color, T.name, sub, desc))
		"vows":
			var pal: Dictionary = KsData.table("palette")
			for f in l3:
				for vid in TW[f].vows:
					var seen: bool = C.vows.has(vid)
					if not live.has(f) and not seen: continue
					var V: Dictionary = KsData.entry("vows", vid)
					grid.add_child(_centry(seen, "vows", vid, pal.get(V.get("fin", ""), {}).get("glow", "#d7b05a"), V.name, TW[f].name, V.get("desc", "")))

func _centry(seen: bool, cat: String, id: String, col: Variant, name: String, sub: String, lore: String, badge := "", span := 1) -> PanelContainer:
	var p := Kit.panel(0, "Chip")
	p.custom_minimum_size = Vector2(390 * span + 10 * (span - 1), 0)
	var c: Color = Color(col) if col is String else col
	var v := Kit.vbox(4)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Kit._box(Color(c.darkened(0.7), 0.6) if seen else Color(c.lerp(Color("#8a7a66"), 0.6).darkened(0.35), 0.5), Color(c, 0.3), 1, 8, Vector4(4, 4, 4, 4)))
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(0, 200 if span == 1 else 300)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.get_tex(cat, id, KsPicSet.to(pic))
	if not seen: pic.modulate = Color(0, 0, 0, 0.88)   # not met yet: its shape against a faint light
	frame.add_child(pic)
	v.add_child(frame)
	var nm := Kit.hbox(6, [Kit.label(name if seen else "Not met yet" if cat in ["enemies", "bosses"] else "Not raised yet" if cat == "towers" else "Not sworn yet", 22 if seen else 18, Kit.PAPER if seen else Kit.DIM)])
	if badge != "": nm.add_child(Kit.label(badge, 17, c.lightened(0.3)))
	v.add_child(nm)
	if sub != "": v.add_child(Kit.label(sub if seen or cat != "bosses" else "", 17, c.lightened(0.25)))
	if seen and lore != "":
		v.add_child(Kit.rich(lore, 17, Kit.DIM))
	p.add_child(v)
	return p

# ---------------- armory: gear, charms, relics ----------------
## the five gear slots as a compact strip (title card and pause menu)
func gear_strip(k := 1.0) -> HBoxContainer:
	var h := Kit.hbox(6)
	for s in Armory.SLOTS:
		var S: Dictionary = Armory.st(s[0])
		var r := int(S.r)
		var col: Color = Color(RARITY[Armory.RAR_ORDER[r]].col) if r >= 0 else Color(Kit.DIM, 0.4)
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Kit._box(Color(col.darkened(0.8), 0.7), Color(col, 0.6), 1, 6, Vector4(5 * k, 3 * k, 7 * k, 3 * k)))
		p.tooltip_text = "%s · %s +%d" % [s[1], Armory.equipped(s[0]).get("name", "none yet"), int(S.u)]
		var hh := Kit.hbox(roundi(3 * k), [Kit.icon(Armory.ICO[s[0]], col, roundi(22 * k)), Kit.label("+%d" % int(S.u), 12 if k < 1.2 else 18, Kit.PAPER)])
		if int(S.tok) > 0: hh.add_child(Kit.label("▲%d" % int(S.tok), 11 if k < 1.2 else 17, Color("#ffe08a")))
		p.add_child(hh)
		h.add_child(p)
	return h

## one piece as a row: what it is and its level, what the next upgrade changes, the next ability to wake, the Forge
func gear_card(slot: Array, refresh: Callable) -> PanelContainer:
	var s: String = slot[0]
	var S: Dictionary = Armory.st(s)
	var r := int(S.r); var u := int(S.u); var tok := int(S.tok); var cap: int = Armory.cap()
	var col: Color = Color(RARITY[Armory.RAR_ORDER[r]].col) if r >= 0 else Kit.DIM
	var can := tok > 0 and u < cap
	if r < 0 and tok <= 0 and u <= 0:   # nothing of this kind yet: its shape and where it comes from, no numbers for a thing you don't have
		var t := Kit.vbox(2, [Up.text(slot[1], 21, Kit.DIM, true), Up.text("Still out there: tougher foes carry one.", 17, Kit.DIM)]); t.alignment = BoxContainer.ALIGNMENT_CENTER
		var em := Up.emblem(Armory.ICO[s], Kit.DIM, 72); em.add_theme_stylebox_override("panel", Kit._box(Color(0.55, 0.45, 0.34, 0.22), Color(Kit.DIM, 0.25), 1, 10, Vector4(6, 6, 6, 6))); (em.get_child(0) as Control).modulate = Color(0, 0, 0, 0.9)
		return Up.box([Kit.hbox(18, [em, t])], Kit.DIM, false, 12)
	# what it is
	var who := Kit.vbox(1); who.custom_minimum_size.x = 270; who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_child(Up.text("%s · %s" % [slot[1], RARITY[Armory.RAR_ORDER[r]].name] if r >= 0 else slot[1], 16, Kit.DIM))
	who.add_child(Up.text(Armory.equipped(s).get("name", "Not found yet"), 21, col, true))
	who.add_child(Up.text("Level %d of %d%s" % [u, cap, "" if cap >= Armory.GEAR_MAX else " in this realm"], 16, Kit.DIM))
	who.add_child(Kit.pbar(float(u) / maxf(1, cap), col, 6))
	var nh: Dictionary = Armory.next_hint(s)
	who.tooltip_text = "%s%s" % ["Tempered %d: +%.1f%% stronger\n" % [int(S.get("tq", 0)), (Armory.temper_k(S) - 1.0) * 100.0] if int(S.get("tq", 0)) else "", "A better one (%s) can drop from realm %d" % [RARITY[nh.rk].name, nh.realm] if nh else "The best there is"]
	# what one more upgrade changes
	var ch := Kit.vbox(3, gear_diffs(s)); ch.custom_minimum_size.x = 330; ch.alignment = BoxContainer.ALIGNMENT_CENTER
	# the next ability
	var ab := Kit.vbox(1); ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ab.alignment = BoxContainer.ALIGNMENT_CENTER
	var n: int = Armory.abil_n(s); var AB: Array = Armory.ABIL[s]
	if n < AB.size():
		var left := (n + 1) * Armory.GEAR_PER - u
		ab.add_child(Kit.hbox(7, [Kit.icon("x_elite", Up.GOOD, 20), Up.text(AB[n][1], 18, Up.GOOD, true), Up.text("in %d upgrade%s" % [left, "" if left == 1 else "s"], 16, Kit.DIM)]))
		ab.add_child(Up.para(AB[n][2], 17, Color("#d2c6ae"), 180))
	if n > 0: ab.add_child(Up.text("%d of %d abilities awake" % [n, AB.size()], 16, Kit.DIM))
	var names := PackedStringArray()
	for i in n: names.append("%s: %s" % [AB[i][1], AB[i][2]])
	ab.tooltip_text = "Awake now\n" + "\n".join(names) if n else "Every %d upgrades wake an ability" % Armory.GEAR_PER
	# the button
	var b: Button
	if can: b = Up.buy("Forge", 0, 1, func(): Nb.sfx("ui"); forge(s, slot[1], refresh), "", 170)
	else:
		b = Kit.btn("Realm limit" if tok > 0 else "None to forge", "", Callable(), "", 17); b.disabled = true; b.custom_minimum_size = Vector2(170, 54); b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.tooltip_text = "Strike the upgrade on the anvil: perfect strikes make the piece stronger still" if can else "Win this realm to raise the limit" if tok > 0 else "Foes drop %s upgrades" % slot[1].to_lower()
	var bv := Kit.vbox(3, [b]); bv.alignment = BoxContainer.ALIGNMENT_CENTER
	if tok > 0:
		var tl := Up.text("%d in hand" % tok, 16, Up.GOOD); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bv.add_child(tl)
	return Up.box([Kit.hbox(18, [Up.emblem(Armory.ICO[s], col, 72), who, ch, ab, bv])], col, can, 12)

## the numbers of a piece, now and one upgrade on (every: also the ones that stay)
func gear_diffs(s: String) -> Array:
	var S: Dictionary = Armory.st(s)
	var SN: Dictionary = KsData.table("gear_stat_name")
	var r := int(S.r); var k := Armory.temper_k(S)
	var a: Dictionary = Armory.stats(s); var b: Dictionary = Armory.line_stat(s, maxi(0, r), float(S.u) + 1)
	var out := []
	for q in b:
		if not SN.has(q) or not b[q]: continue
		var m: float = k if Armory.TEMPER["keys"].has(q) else 1.0
		var f := func(x: float) -> String: return "+" + ("%.1f" % (x * m)).trim_suffix(".0") + SN[q][1]
		out.append(Up.diff("", SN[q][0], f.call(a[q]) if a.get(q) else "", f.call(b[q]) if int(S.u) < Armory.cap() else "", true, 17, 140))
	return out

## batch 51: the Forge over whatever screen is open (dimmed); refresh runs when it closes
func forge(slot: String, name: String, refresh: Callable = Callable()) -> Forge:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55); dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var f := Forge.open(dim, slot, name, func():
		dim.queue_free()
		if refresh.is_valid(): refresh.call())
	if f == null: dim.queue_free()
	return f

func relics(tab := "gear", back: Callable = Callable()) -> void:
	if not back.is_valid(): back = title
	var tabs := Kit.hbox(6); tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	for t in [["gear", "Captain's Gear", "m_armor"], ["charms", "Commander Charms", "m_rank"], ["relics", "Castle Relics", "m_relic"]]:
		tabs.add_child(Kit.btn(t[1], t[2], func(): relics(t[0], back), "BtnGold" if t[0] == tab else "", 19))
	var v := overlay(1400 if tab == "gear" else 1620, 980, false, [Up.title("m_armory", "Armory", "", _back(back)), tabs]); mode = "relics"; esc_to = back   # (overlay clears it)
	match tab:
		"gear":
			var cl := cap_level(float(Save.data.capXp))
			v.add_child(Kit.chip("rs_helm", "Captain · level %d" % cl.lv, "+%d%% damage · +%d health · +%s armour" % [Captain.lv_dmg_pct(cl.lv), int(CAP_LV_STEP.hp * (cl.lv - 1)), str(CAP_LV_STEP.armor * (cl.lv - 1))], "#ffe7a8", Kit.pbar(cl.pct, Color("#ffe7a8"))))
			for s in Armory.SLOTS: v.add_child(gear_card(s, func(): relics("gear", back)))
		"charms":
			var r: Dictionary = Meta.rank_info()
			v.add_child(Kit.chip("m_rank", "Rank %d · %s  [color=#bdb19b]%s[/color]" % [r.rank, r.title, r.jp], "%s / %s XP to the next rank · every rank +1.5%% tower damage" % [Kit.fmt(r.into), Kit.fmt(r.need)], Kit.SPIRIT, Kit.pbar(r.pct, Kit.SPIRIT)))
			var g := GridContainer.new(); g.columns = 4
			g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10)
			for c in Meta.RELICS:
				var own: bool = Meta.has(c.id)
				var ci := charm_ico(c.id)
				var col: Color = Color(ci[1]) if own else Kit.DIM
				var nm := Kit.hbox(8, [Up.text(c.name, 20, Kit.PAPER if own else Kit.DIM, own)])
				if own: nm.add_child(Kit.label(c.jp, 15, col, Kit.jp))
				var t := Kit.vbox(3, [nm, Up.para(c.desc if own else "At rank %d" % int(c.rank), 17, Color("#d2c6ae") if own else Kit.DIM, 230)])
				t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.alignment = BoxContainer.ALIGNMENT_CENTER
				var em := Up.emblem(ci[0], col, 76)
				if not own: em.add_theme_stylebox_override("panel", Kit._box(Color(0.55, 0.45, 0.34, 0.20), Color(Kit.DIM, 0.2), 1, 10, Vector4(6, 6, 6, 6))); (em.get_child(0) as Control).modulate = Color(0, 0, 0, 0.9)
				var p := Up.box([Kit.hbox(14, [em, t])], col if own else Kit.DIM, false, 12); p.custom_minimum_size = Vector2(395, 112); p.size_flags_vertical = Control.SIZE_FILL
				(p.get_child(0) as VBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
				g.add_child(p)
			v.add_child(g)
		"relics":
			var P: Dictionary = Save.data.castle
			var lore: Dictionary = KsData.table("relic_lore")
			v.add_child(Kit.chip("m_castle", "%d of %d relics enshrined" % [P.relics.size(), RELIC_DEFS.size()], "Bosses and warlords drop them; carry each one home to grow the castle", Kit.GOLD2, Kit.pbar(float(P.relics.size()) / RELIC_DEFS.size())))
			for i in MAPS.size():
				var pool := RELIC_DEFS.filter(func(x): return int(x.realm) == i)
				if pool.is_empty(): continue
				var MU: Dictionary = REGION_UI.get(MAPS[i].region, REGION_UI.spring)
				v.add_child(Kit.hbox(8, [Kit.icon(MU.ico, MU.col, 18), Kit.label("%d. %s" % [i + 1, MAPS[i].name], 14, Color(MU.col))]))
				var fl := HFlowContainer.new()
				fl.add_theme_constant_override("h_separation", 8); fl.add_theme_constant_override("v_separation", 8)
				for rel in pool:
					var own: bool = P.relics.has(rel.id)
					var tl := _tile("rs_" + rel.shape, rel.col, "Relic", rel.name) if own else _shade("rs_" + rel.shape)
					tl.tooltip_text = lore.get(rel.id, "") if own else ""
					fl.add_child(tl)
				v.add_child(fl)
