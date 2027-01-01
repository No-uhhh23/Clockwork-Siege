extends CanvasLayer
## Autoload `Hud` (V6.2 section 24 HUD, Mark 3): the battle overlay. Icons first, words only where a choice is made.
## In the village the full command view; out on the field (setField(true)) only the top strip, the drum, the captain and
## the minimap. Everything is read each frame from the battle systems through Nb, so missing systems just show nothing:
##   Battle: active attract state wave map mapIdx free gate gateMax ascDue betweenT betweenMax bonusT bonusMax prepStarted
##           nextWave swordStart callWave() setAuto(on)
##   Castle: stage() level      Loot: gold popAmt      Game: speed      Captain: g hp hpMax mode downT x z stageName() carrying
##   Enemies: list (x z alive hp maxHp plates boss warlord def.size def.name)   Towers: list (x z form tier possessed broken)
##   Cam / viewport Camera3D: yaw for the minimap; Cam.focus(x, z) on a minimap click
## API kept from V6.2: build() show(on) setField(on) select(obj) toast(t) tell(t) banner(jp, en, extra, cls) note(t, col, ms)
## gearCard(id) keys(id, t, dur) doneHint(k) flashCastle() update(dt). Text takes Kit.markup ([b], [key]Q[/key], [ico=id]).

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const Up := preload("res://scripts/ui/up.gd")

const BOSS_BARS := 3
const BossBar := preload("res://scripts/hud/boss_bar.gd")
const HudEvents := preload("res://scripts/hud/hud_events.gd")
var root: Control
var built := false
var field := false
var sel: Variant = null
var t := 0.0
var top: PanelContainer
var castle_bar: Control
var _gate_f := 1.0; var _gate_g := 1.0; var _gate_hold := 0.0
var castle_lv: Label
var castle_n: Label
var _asc := [0, 10]
var wave_l: RichTextLabel
var gold_l: Label
var gold_pop: Label
var _purse: Control
var _gold_shown := 0.0   # the number runs up to the purse instead of jumping
var _gold_kick := 0.0
var _gold_t := 0.0
var ready_btn: Button
var ready_ring: Control
var ready_l: RichTextLabel
var auto_btn: CheckButton
var goal_l: RichTextLabel
var dare: PanelContainer   # scripts/hud/dare_hud.gd
var exit_l: RichTextLabel
var cap_card: PanelContainer
var cap_bar: ProgressBar
var cap_n: Label
var cap_k: Label
var speed_btn: Button
var minimap: Control
var vitals: Control
var foot: Control
var intro: Control
var guide: Control
var poss: Control
var tcard: PanelContainer   # the tower he is in: name, level, kills, numbers
var _cine := false
var _field_auto := false
var tbar: HBoxContainer
var boss_col: VBoxContainer
var toasts: VBoxContainer
var cards: VBoxContainer
var key_l: RichTextLabel
var fps_l: Label
var banner_l: Control
var panel: PanelContainer
var hp_ov: Control
var pings: Array = []
var arcs: Array = []
var _ring_p := 0.0
var _ring_gold := false
var ahead: HBoxContainer     # the coming wave in pictures (next_wave.gd)
var ring: Node3D             # V6.2 RangeRing (scripts/hud/range_ring.gd)
var rally_mode := false      # V6.2 Hud.rallyMode: the next click on the ground moves the selected barracks' squad
var _c := {}   # last values written (V6.2 keyed its DOM writes the same way)

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	Bus.on("waveStart", _on_wave_start)
	Bus.on("captainHit", func(head = false, _b = null, _c2 = null): foot_hit(bool(head)))
	Bus.on("gearFound", func(id = null, _b = null, _c2 = null): gear_card(id))
	Bus.on("castleUp", func(stage = null, rel = null, new_tier = null):
		if not built: return
		_c.erase("panel")
		var sub := "It rises into a %s" % UI.CASTLE_LV[UI.stage_tier(int(stage))].name if new_tier else HudEvents.relic_desc(rel)
		banner(rel.name if rel is Dictionary else "", "Castle stage %s" % stage, sub))
	Bus.on("rankUp", func(r = null, _b = null, _c2 = null): if built: tell("[ico=m_rank][b]Rank %s[/b] · %s" % [r, Meta.rank_info().title]))
	Bus.on("relic", func(c = null, _b = null, _c2 = null): if built: note("[ico=%s][b]New charm[/b] · %s" % [UI.charm_ico(c.id)[0], c.name], "#74d9ff", 3600))
	Bus.on("castleHit", func(_e = null, _d = null, a = null): if built and a != null: arcs.append({"a": float(a), "t": 0.0}); if arcs.size() > 8: arcs.pop_front())
	Bus.on("plotEarned", func(_pl = null, n = null, _c2 = null):
		if not built: return
		if not (guide and guide.l_active) and not (KsNet.rival and KsNet.rival.first and Towers.list.is_empty()): note("[ico=m_up][b]Tower earned[/b] · build it on any glowing plot", "#ffd27a", 3200)   # (First Steps says it itself)
		# batch 6: every empty plot flares up, and pings on the minimap
		for p in Nb.v("World", "plots", []):
			if p.get("tower") != null: continue
			var y := float(KsU.ground_y(p.x, p.z))
			KsU.fx(&"ring", [p.x, y + 0.3, p.z, 6, [3.2, 2.6, 1.2], 1.0])
			KsU.fx(&"sparks", [p.x, y + 0.6, p.z, 14, 6, [3.6, 2.8, 1.2], 0.8, 0.1, 1.0])
			pings.append({"x": float(p.x), "z": float(p.z), "t": 0.0, "col": Color("#ffd27a")}))
	HudEvents.wire(self)
	Bus.on("earlyCall", func(_xp = null, g = 0, _c2 = null):
		if not built or Save.data.tutorial.get("earlyCall") or Save.settings().get("autoWave"): return
		Save.data.tutorial.earlyCall = 1
		note("[ico=m_wave][b]Called early[/b] · +%d gold, and your towers learn faster" % int(g), "#ffd27a", 3600))
	Bus.on("captainLevel", func(L = null, _b = null, L0 = null):
		if not built: return
		if L0 != null and int(L) / Captain.CAP_MARK > int(L0) / Captain.CAP_MARK:   # a landmark level
			var M: Dictionary = Captain.mark_at(int(L) / Captain.CAP_MARK * Captain.CAP_MARK)
			banner("Captain level %d" % int(L), M.name, "%s · all damage +5%%" % M.desc, "asc")
		else: tell("[ico=b_blade][b]Captain level %s[/b] · +3%% damage, +5 health" % L))
	Bus.on("relicDrop", func(r = null, _b = null, _c2 = null): if built: toast("◆ Relic dropped: %s · carry it to the castle" % str(r.rel.get("name", "") if r is Dictionary and r.get("rel") is Dictionary else "")))

func _on_wave_start(w = null, _b = null, _c2 = null) -> void:
	if not built: return
	var wd: Variant = Nb.v("Battle", "waveData")
	if (wd is Dictionary and wd.get("surge")) or not Nb.v("Possess", "active"): banner.callv(_wave_words(int(w), wd))
	done_hint("drum", true)

## a wave is over (Game.feats): what he did in it. A weapon found waits until this has been read
func wave_held(w: int, what: String) -> void:
	if not built: return
	if Save.settings().get("autoWave") and float(Nb.v("Battle", "betweenT", 0.0)) < 2.4 * float(Nb.v("Game", "speed", 1.0)): return   # auto-skip at x3: the next wave's banner would cut it off
	if intro: intro.gap_t = maxf(intro.gap_t, 2.4)
	banner("", "Wave %d held" % w, what)

## the banner a wave starts with: [jp, en, extra, cls]
func _wave_words(w: int, wd: Variant) -> Array:
	var Sg: Variant = Nb.v("Waves", "siege")
	var P := float(Sg.P) if Sg != null else 1.0
	var jp := "第%s波" % Kit.jp_num(w) if w < 100 else ""   # V6.2 jpNum: the wave in kanji, a small flourish
	if wd is Dictionary and wd.get("surge"):
		return [jp, "Wave %s · Surge" % w, "The horde floods in · ×%.1f" % (P * float(Sg.surge_k() if Sg != null else 1.0)), "charge"]
	if Game.swarm and Game.swarm.comes(int(Nb.v("Battle", "map_idx", 0)), w): return [jp, "Wave %s · A swarm gathers" % w, "Stay near your best tower", "charge"]
	return [jp, ("Endless wave %s" if Nb.v("Battle", "free", false) else "Wave %s") % w, "Horde ×%.1f" % P if Sg != null and Sg.on() and P > 1.15 else "", ""]

## Lays out the coming wave's banner a second into the break: shaping its text (the kanji come from a system font) takes 3-9 ms,
## which would otherwise land on the frame the wave starts. It stands in the tree unseen until banner() is asked for those words.
var _pre: Control = null
var _pre_words: Array = []
var _pre_w := -1
var _pre_t := 0.0
func _pre_banner(dt: float) -> void:
	if not (Nb.v("Battle", "state", "") in ["prep", "between"]): return
	var w := int(Nb.v("Battle", "wave", 0)) + 1
	if w != _pre_w: _pre_w = w; _pre_t = 1.0; return
	if _pre_t <= 0.0:
		if _pre and is_instance_valid(_pre) and _pre.visible: _pre.visible = false   # one all but unseen frame drew its glyphs
		return
	_pre_t -= dt
	if _pre_t > 0.0: return
	if _pre and is_instance_valid(_pre): _pre.queue_free()
	_pre_words = _wave_words(w, Nb.v("Battle", "next_wave"))
	_pre = _banner_node.callv(_pre_words)
	_pre.modulate.a = 0.012
	banner_l.add_child(_pre)

# ---------------- build ----------------
func build() -> void:
	if root: root.queue_free()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Kit.make_theme()
	add_child(root)
	_pre = null; _pre_w = -1
	field = false; sel = null; _c = {}; _bosses = []; _boss_ui = []; _boss_scan = 0; _slots = []; pings = []; arcs = []; rally_mode = false
	if ring == null:
		ring = preload("res://scripts/hud/range_ring.gd").new(); add_child(ring)
	hp_ov = Control.new(); hp_ov.set_anchors_preset(Control.PRESET_FULL_RECT); hp_ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_ov.draw.connect(_draw_overlay)
	root.add_child(hp_ov)
	# --- the top strip: castle, wave, gold
	top = Kit.panel(0, "Strip")
	_anchor(top, 0.5, 0, 0, 12, true)
	var row := Kit.hbox(22)
	# the castle's health stands here and nowhere else: jade, and red only when it is nearly gone; under it, the waves to the next castle card
	var c1 := Kit.hbox(8, [Kit.icon("m_castle", Kit.GOLD2, 28)])
	castle_lv = Kit.label("1", 20, Kit.GOLD2, Kit.serif_b); c1.add_child(castle_lv)
	castle_bar = Control.new(); castle_bar.custom_minimum_size = Vector2(210, 30); castle_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; castle_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cb0 := castle_bar
	cb0.draw.connect(func():
		var low := _gate_f < 0.35
		Kit.Paint.bar(cb0, Rect2(5, 5, cb0.size.x - 10, 13), _gate_f, _gate_g, Kit.BAD.lerp(Color("#ff9a7a"), 0.5 + 0.5 * sin(t * 8.0)) if low else Color("#4fc48a"))
		var n: int = _asc[1]; var w := (cb0.size.x - 14.0) / n
		for i in n: cb0.draw_rect(Rect2(7 + w * i + 1.5, 24, w - 3.0, 3.5), Color("#ffd24a") if i < _asc[0] else Color(1, 0.9, 0.7, 0.16)))
	c1.add_child(castle_bar)
	castle_n = Kit.label("", 17, Kit.PAPER, Kit.serif_b); c1.add_child(castle_n)
	c1.tooltip_text = "The castle"
	row.add_child(c1)
	wave_l = Kit.rich("", 20); wave_l.autowrap_mode = TextServer.AUTOWRAP_OFF; wave_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(Kit.hbox(7, [Kit.icon("m_wave", Kit.GOLD2, 26), Kit.label("Wave", 17, Kit.GOLD2), wave_l]))
	gold_l = Kit.label("0", 20, Color("#ffd27a"), Kit.serif_b); gold_pop = Kit.label("", 18, Color("#9be37a"), Kit.serif_b)
	_purse = Kit.icon("c_purse", Color("#ffd27a"), 26)
	row.add_child(Kit.hbox(7, [_purse, gold_l, gold_pop]))
	top.add_child(row)
	root.add_child(top)
	# --- controls, top right
	var ctrl := Kit.hbox(6)
	_anchor(ctrl, 1, 0, -16, 14)
	var bp := _ib("❚❚", "Pause (Esc)", func(): UI.toggle_pause())
	speed_btn = _ib("1×", "Game speed (P)", cycle_speed)
	ctrl.add_child(bp); ctrl.add_child(speed_btn); ctrl.add_child(_ib("☰", "Menu (Esc)", func(): UI.open_pause()))
	root.add_child(ctrl)
	fps_l = Kit.label("", 12, Kit.DIM); _anchor(fps_l, 0, 0, 12, 8); root.add_child(fps_l)
	# --- under the strip: boss bars, the goal line, toasts, banners
	var stack := Kit.vbox(10); stack.custom_minimum_size.x = 640   # boss bars, then the goal line, then toasts: never on top of each other
	_anchor(stack, 0.5, 0, 0, 72, true); root.add_child(stack)
	boss_col = Kit.vbox(6); boss_col.custom_minimum_size.x = 620; boss_col.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(boss_col)
	tgt_box = Kit.vbox(3); tgt_box.custom_minimum_size.x = 320; tgt_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; tgt_box.visible = false
	tgt_l = Kit.label("", 18, Color("#ffe9d6"), Kit.serif_b); tgt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; Kit.on_world(tgt_l); tgt_box.add_child(tgt_l)
	tgt_bar = Control.new(); tgt_bar.custom_minimum_size = Vector2(320, 16); tgt_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; tgt_box.add_child(tgt_bar)
	var tb := tgt_bar; tb.draw.connect(func(): Kit.Paint.bar(tb, Rect2(6, 4, tb.size.x - 12, 9), _tgt_f, _tgt_g, Kit.SHU2))
	stack.add_child(tgt_box); tgt = null; _tgt_id = 0
	goal_l = Kit.on_world(Kit.rich("", 22, Kit.PAPER)); goal_l.visible = false
	stack.add_child(goal_l)
	dare = preload("res://scripts/hud/dare_hud.gd").new(); stack.add_child(dare)
	toasts = Kit.vbox(6)
	stack.add_child(toasts)
	banner_l = Control.new(); banner_l.set_anchors_preset(Control.PRESET_FULL_RECT); banner_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_l)
	cards = Kit.vbox(6); _anchor(cards, 0, 0, 16, 64); cards.custom_minimum_size.x = 300; root.add_child(cards)
	key_l = Kit.on_world(Kit.rich("", 22)); key_l.visible = false; key_l.custom_minimum_size.x = 760
	_anchor(key_l, 0.5, 1, 0, -210, true); root.add_child(key_l)
	# --- the war drum: calls the next wave (it starts by itself when the ring runs out)
	ready_btn = Button.new()
	ready_btn.custom_minimum_size = Vector2(330, 64)
	ready_btn.add_theme_stylebox_override("normal", Kit._box(Color(0.06, 0.04, 0.03, 0.86), Color(Kit.GOLD, 0.5), 1, 32, Vector4(70, 8, 18, 8)))
	ready_btn.add_theme_stylebox_override("hover", Kit._box(Color(0.16, 0.1, 0.06, 0.92), Kit.GOLD2, 1, 32, Vector4(70, 8, 18, 8)))
	ready_btn.pressed.connect(func(): if Nb.do("Battle", "callWave", [], false): Nb.sfx("ui"))
	ready_ring = Control.new(); ready_ring.custom_minimum_size = Vector2(56, 56); ready_ring.position = Vector2(5, 4)
	ready_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rr := ready_ring   # (bound to this ring: a rebuilt HUD's old ring must not draw on the new one)
	rr.draw.connect(func(): _draw_ring(rr))
	ready_btn.add_child(ready_ring)
	ready_l = Kit.rich("", 19); ready_l.position = Vector2(70, 0); ready_l.custom_minimum_size = Vector2(250, 64); ready_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ready_btn.add_child(ready_l)
	_anchor(ready_btn, 0.5, 1, 0, -165, true); root.add_child(ready_btn)
	auto_btn = CheckButton.new(); auto_btn.text = "Auto-skip break"
	auto_btn.add_theme_font_size_override("font_size", 16); Kit.key_on(auto_btn, "J")
	auto_btn.toggled.connect(func(on): Battle.set_auto(on))
	for st in ["normal", "hover", "pressed", "hover_pressed"]:   # a low one: it stands between the drum and the tower's upgrade line
		auto_btn.add_theme_stylebox_override(st, Kit._box(Color(0.06, 0.04, 0.03, 0.86), Color(Kit.GOLD, 0.3 if st in ["normal", "pressed"] else 0.8), 1, 19, Vector4(16, 2, 10, 2)))
	_anchor(auto_btn, 0.5, 1, 0, -115, true); root.add_child(auto_btn)
	ahead = preload("res://scripts/hud/next_wave.gd").new(); ahead.visible = false
	_anchor(ahead, 0.5, 1, 0, -241, true); root.add_child(ahead)
	# --- left: the way out, the captain
	exit_l = Kit.on_world(Kit.rich("", 20)); exit_l.custom_minimum_size.x = 420; exit_l.visible = false
	_anchor(exit_l, 0, 1, 18, -170); root.add_child(exit_l)
	cap_card = Kit.panel(0, "Strip"); cap_card.custom_minimum_size.x = 290
	cap_k = Kit.label("⚔", 22, Kit.GOLD2); cap_n = Kit.label("You", 18)
	cap_bar = Kit.pbar(1.0, Color("#6fd08a"), 8)
	var cb := Kit.vbox(3, [cap_n, cap_bar]); cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap_card.add_child(Kit.hbox(10, [cap_k, cb]))
	cap_card.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: Nb.do("Cam", "focus", [Nb.v("Captain", "x", 0.0), Nb.v("Captain", "z", 0.0)]))
	_anchor(cap_card, 0, 1, 18, -76); root.add_child(cap_card)
	# --- bottom: the tower bar; right: the minimap and the selection panel
	tbar = Kit.hbox(6); _anchor(tbar, 0.5, 1, 0, -20, true); tbar.grow_vertical = Control.GROW_DIRECTION_BEGIN; root.add_child(tbar)
	minimap = preload("res://scripts/hud/minimap.gd").new()
	minimap.custom_minimum_size = Vector2(260, 260)
	_anchor(minimap, 1, 1, -18, -18); minimap.grow_horizontal = Control.GROW_DIRECTION_BEGIN; minimap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(minimap)
	vitals = preload("res://scripts/hud/vitals.gd").new()
	_anchor(vitals, 0, 1, 20, -20); vitals.visible = false
	root.add_child(vitals); vitals.make_flash(root)
	foot = preload("res://scripts/hud/foot_hud.gd").new(); foot.visible = false
	root.add_child(foot)
	intro = preload("res://scripts/hud/foe_intro.gd").new()
	root.add_child(intro)
	poss = preload("res://scripts/hud/poss_hud.gd").new(); poss.visible = false
	root.add_child(poss)
	tcard = preload("res://scripts/hud/tower_card.gd").new()
	root.add_child(tcard)
	guide = preload("res://scripts/hud/guide.gd").new()
	root.add_child(guide)
	panel = Kit.panel(480); panel.visible = false   # it stands on the minimap and grows up
	_anchor(panel, 1, 1, -18, -262); panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN; panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var pb: StyleBoxFlat = Kit.sbox(panel); pb.content_margin_left = 18; pb.content_margin_right = 18; pb.content_margin_top = 14; pb.content_margin_bottom = 12; panel.add_theme_stylebox_override("panel", pb)
	panel.resized.connect(func():   # taller than the room above the minimap (a big Interface size): drawn smaller, still standing on it
		var k := minf(1.0, (root.size.y - 262 - 66) / maxf(1.0, panel.size.y))
		panel.pivot_offset = panel.size; panel.scale = Vector2(k, k))
	root.add_child(panel)
	built = true
	title_card()

## pin a control to an anchor point (ax, ay in 0..1) at an offset; centred = grow both ways horizontally
func _anchor(c: Control, ax: float, ay: float, ox: float, oy: float, centred := false) -> void:
	c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay
	c.offset_left = ox; c.offset_right = ox; c.offset_top = oy; c.offset_bottom = oy; c.set_meta("pin_x", ox)
	if centred: c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	elif ax >= 1: c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if ay >= 1: c.grow_vertical = Control.GROW_DIRECTION_BEGIN

func _ib(txt: String, tip: String, cb: Callable) -> Button:
	var b := Button.new(); b.text = txt; b.tooltip_text = tip
	b.custom_minimum_size = Vector2(44, 36)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", Kit._box(Color(0.06, 0.04, 0.03, 0.8), Color(Kit.GOLD, 0.4), 1, 18, Vector4(8, 4, 8, 4)))
	b.add_theme_stylebox_override("hover", Kit._box(Color(0.16, 0.1, 0.06, 0.9), Kit.GOLD2, 1, 18, Vector4(8, 4, 8, 4)))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b

func show_hud(on: bool) -> void: if root: root.visible = on
## out on the field (on foot or in a tower) only the top strip, the drum, the captain and the minimap stay
func setField(on: bool) -> void:
	field = on
	if on: select(null)
	if tbar: tbar.visible = not on
	# V6.2: on the field the minimap and the captain card step aside; the vitals take the bottom-left
	if minimap: minimap.visible = not on
	if cap_card: cap_card.visible = not on
	if panel and on: panel.visible = false

## a menu is open: the selection panel and the minimap step aside, or they show through it while it fades in (inside the castle
## they stand right behind Castle Upgrades). Only their colour changes: what is shown or hidden stays _update_panel's and setField's.
func menu_over(on: bool) -> void:
	for c in [panel, minimap, boss_col, tgt_box, goal_l, key_l, exit_l, ready_btn, auto_btn, cap_card, vitals, foot, poss, tcard, tbar, cards, ahead, banner_l]: if c: c.modulate.a = 0.0 if on else 1.0
	var th: Variant = Nb.v("Game", "threat")   # (the red arrows and boss marks at the edges point from where he stood)
	if th is Object and th.cv: th.cv.visible = not on

## a visible button of the selection panel by its V6.2 data-a name (enh, rep, castup, upall...), or null
func ui_el(a: String) -> Control:
	if panel == null or not panel.is_visible_in_tree(): return null
	var st: Array = [panel]
	while st.size():
		var n: Node = st.pop_back()
		if n is Control and n.has_meta("a") and n.get_meta("a") == a and n.is_visible_in_tree(): return n
		st.append_array(n.get_children())
	return null

## a cut or shot of the captain's landed (V6.2 FootHud.hit)
func foot_hit(head := false) -> void: if foot: foot.hit(head)

func cycle_speed() -> void:
	var s := [1, 2, 3]
	var g := Nb.node("Game")
	var cur := int(g.get("speed")) if g and g.get("speed") != null else roundi(Engine.time_scale)
	var nx: int = s[(s.find(cur) + 1) % 3]
	if g and g.get("speed") != null: g.set("speed", nx)
	else: Engine.time_scale = nx
	Nb.sfx("ui")

func title_card() -> void:
	var m: Variant = Nb.v("Battle", "map")
	if not (m is Dictionary and m.has("region")): return
	for c in banner_l.get_children():
		if c.has_meta("banner") and c != _pre: c.queue_free()
	var reg: Dictionary = KsData.table("regions").get(m.region, {})
	# on the left, clear of the captain and what he looks at: name, a gilded rule, the kind of land
	var v := Kit.vbox(6)   # a banner (WAVE 1, called early) takes its place
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var MU: Dictionary = KsData.table("region_ui").get(m.region, {}) if KsData.table("region_ui") is Dictionary else {}
	v.add_child(Kit.on_world(Kit.label(m.name, 54, Kit.PAPER), false))
	var rule := TextureRect.new(); var g := Gradient.new(); g.colors = PackedColorArray([Kit.GOLD2, Color(Kit.GOLD, 0.0)]); g.offsets = PackedFloat32Array([0.35, 1.0])
	var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 128; gt.height = 1; rule.texture = gt; rule.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; rule.stretch_mode = TextureRect.STRETCH_SCALE; rule.custom_minimum_size = Vector2(420, 3); v.add_child(rule)
	v.add_child(Kit.hbox(10, [Kit.icon(MU.get("ico", "kobo"), Color("#ffe7a8"), 28), Kit.on_world(Kit.label(reg.get("name", ""), 24, Color("#ffe7a8")), false)]))
	# over a soft shadow, so it reads on snow and bright grass alike
	var box := Control.new(); box.set_meta("banner", true); box.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.position = Vector2(0, root.size.y * 0.27 if root else 280.0); box.size = Vector2(900, 220)
	var sh := TextureRect.new(); var g2 := Gradient.new(); g2.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); g2.colors = PackedColorArray([Color(0.03, 0.015, 0.01, 0.72), Color(0.03, 0.015, 0.01, 0.45), Color(0.03, 0.015, 0.01, 0.0)])
	var gt2 := GradientTexture2D.new(); gt2.gradient = g2; gt2.fill = GradientTexture2D.FILL_RADIAL; gt2.fill_from = Vector2(0.0, 0.5); gt2.fill_to = Vector2(0.5, 0.5); gt2.width = 256; gt2.height = 256
	sh.texture = gt2; sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; sh.stretch_mode = TextureRect.STRETCH_SCALE; sh.position.y = -40; sh.size = Vector2(1700, 300); sh.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(sh)
	box.add_child(v); v.position = Vector2(72, 46); banner_l.add_child(box)
	v.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(v, "position:x", 72.0, 0.7).from(20.0)
	_fade_out(box, 3.4, 0.8)

func _fade_out(c: CanvasItem, hold: float, fade: float) -> void:
	c.modulate.a = 0
	var tw := c.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(c, "modulate:a", 1.0, 0.25)
	tw.tween_interval(hold)
	tw.tween_property(c, "modulate:a", 0.0, fade)
	tw.tween_callback(c.queue_free)

func select(obj: Variant) -> void:
	if obj != null and field: obj = null
	if obj == null and Nb.do("Captain", "in_castle", [], false): obj = "castle"   # in the castle menu something is always open
	if typeof(obj) != typeof(sel) or obj != sel: UI.tw.reset_ask = null; UI.tw.god_ask = null
	sel = obj
	rally_mode = false
	var B := Nb.node("Battle")
	if B and "selected" in B: B.set("selected", obj)
	_c.erase("panel")
	if obj != null: Nb.sfx("select")

# ---------------- messages ----------------
var _toasts: Array = []
var _said := -1   # the frame that built a card already
## a remark: read inside the castle, left out in the field, where the screen stays clear. What he must know there is told: tell()
func toast(txt: String, cls := "") -> void:
	if not field: tell(txt, cls)

## why a key did nothing, a danger, a loss: shown everywhere; in the field one at a time, the newest
func tell(txt: String, cls := "") -> void:
	if not toasts: return
	if _said != Engine.get_process_frames():
		_said = Engine.get_process_frames(); _toast_card(txt, cls); return
	_toasts.append([txt, cls])
	if _toasts.size() > 3: _toasts.pop_front()

## what else was said in one frame: a card a frame after it
func _say() -> void:
	if _toasts.is_empty() and _notes.is_empty(): return
	_said = Engine.get_process_frames()
	if _toasts.size(): var t0: Array = _toasts.pop_front(); _toast_card(t0[0], t0[1])
	elif _notes.size(): var n: Array = _notes.pop_front(); _note_card(n[0], n[1], n[2])

func _toast_card(txt: String, cls: String) -> void:
	var p := Kit.panel(0, "Strip")
	var col: Color = {"good": Color("#9be37a"), "warn": Kit.BAD}.get(cls, Color(Kit.GOLD, 0.5))
	var sb: StyleBoxFlat = Kit.sbox(p); sb.border_color = col; p.add_theme_stylebox_override("panel", sb)
	var r := Kit.rich("[center]%s[/center]" % txt, 18 if field else 15); r.custom_minimum_size.x = 540 if field else 420   # (in the field he looks elsewhere: larger)
	p.add_child(r)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	toasts.add_child(p)
	while toasts.get_child_count() > (1 if field else 3):
		var f := toasts.get_child(0); toasts.remove_child(f); f.queue_free()
	_fade_out(p, maxf(1.9, r.get_parsed_text().length() * 0.05), 0.3)   # (time to read it)


func banner(jp: String, en: String, extra := "", cls := "") -> void:
	if not banner_l or _cine: return   # (a close-up names what it shows itself)
	for c in banner_l.get_children():
		if c.has_meta("banner") and c != _pre: c.queue_free()
	var v: Control
	if _pre and is_instance_valid(_pre) and _pre_words == [jp, en, extra, cls]:
		v = _pre; _pre = null; v.visible = true
	else:
		v = _banner_node(jp, en, extra, cls)
		banner_l.add_child(v)
	_fade_out(v, 1.6, 0.4)

## An announcement: gold-edged ribbon, the words in ordinary capitals and small letters (V6.2 shouted them), a small line above and below
func _banner_node(jp: String, en: String, extra: String, cls: String) -> Control:
	var col: Color = {"boss": Color("#ffd9c4"), "charge": Color("#ffe0a0"), "asc": Color("#ffeeb8"), "god": Color("#ffeeb8")}.get(cls, Color("#fff4dc"))
	var bed: Color = {"boss": Color("#3a0b08"), "charge": Color("#3a1d06")}.get(cls, Color("#150d09"))
	var gem: Color = {"boss": Kit.SHU2, "charge": Color("#ff9a3a"), "asc": Kit.JADE, "god": Kit.JADE}.get(cls, Kit.SHU)
	var v := Kit.vbox(0); v.set_meta("banner", true); v.set_meta("cls", cls); v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var up: Label = null
	if jp != "": up = Kit.label(jp, 20, Kit.GOLD2); up.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(Kit.on_world(up, false))
	var a := Kit.label(calm(en), 46, col); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(Kit.on_world(a, false))
	if extra != "":
		var x := Kit.rich("[center]%s[/center]" % extra, 20, Color("#f3e6cd")); x.custom_minimum_size.x = 860; v.add_child(Kit.on_world(x, false))
	var bk := Control.new(); bk.show_behind_parent = true; bk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.get_child(0).add_child(bk)   # (under the first line: a box would lay it out as a line of its own)
	var fit := func():
		var w := maxf(a.get_minimum_size().x + 420.0, 1000.0 if extra != "" else 720.0)
		bk.size = Vector2(w, v.size.y + 30); bk.position = Vector2((v.size.x - w) / 2.0, -14); bk.pivot_offset = bk.size / 2; bk.queue_redraw()
	v.sort_children.connect(fit)
	bk.draw.connect(func(): Kit.Paint.ribbon(bk, bk.size, bed, gem))
	# it opens from the middle
	bk.tree_entered.connect(func():
		bk.scale.x = 0.55; bk.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(bk, "scale:x", 1.0, 0.45))
	_anchor(v, 0.5, 0.21, 0, 0, true)
	return v

## "THE GIANTS WALK" as "The Giants Walk"
static func calm(s: String) -> String:
	if s != s.to_upper() or s == s.to_lower(): return s
	var out := PackedStringArray()
	for w in s.split(" "):
		var l := w.to_lower()
		out.append(l if out.size() and l in ["the", "of", "a", "an", "and", "in", "on", "to"] else l.left(1).to_upper() + l.substr(1))
	return " ".join(out)

## a small corner card that also shows on foot; a repeat replaces the old one; at most 3
## (a boss's hoard tells of ten things in one step: the first is built at once, of the rest only the last three, a frame each)
var _notes: Array = []
func note(txt: String, col: Variant = "#ffd27a", ms := 2400) -> void:
	if not cards: return
	if _said != Engine.get_process_frames():
		_said = Engine.get_process_frames(); _note_card(txt, col, ms); return
	_notes = _notes.filter(func(n): return n[0] != txt)
	_notes.append([txt, col, ms])
	if _notes.size() > 3: _notes.pop_front()

func _note_card(txt: String, col: Variant, ms: int) -> void:
	for c in cards.get_children():
		if c.get_meta("txt", "") == txt: c.queue_free()
	var p := Kit.panel(0, "Strip"); p.set_meta("txt", txt)
	var sb: StyleBoxFlat = Kit.sbox(p); sb.border_color = Color(col) if col is String else col
	sb.set_corner_radius_all(8); p.add_theme_stylebox_override("panel", sb)
	var r := Kit.rich(txt, 13); r.custom_minimum_size.x = 280
	p.add_child(r)
	cards.add_child(p)
	while cards.get_child_count() > 3:
		var f := cards.get_child(0); cards.remove_child(f); f.queue_free()
	_fade_out(p, ms / 1000.0 - 0.6, 0.45)

var _ups := {"n": 0, "at": -9999, "txt": ""}   # the weapon upgrades told just now
## weapon upgrades picked up: one card that counts on while it is up (a chest or a big engine drops several; each used to stack its own)
func weapon_ups(n: int, held: int) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_ups.at) > 3000: _ups.n = 0
	elif cards:
		for c in cards.get_children():
			if c.get_meta("txt", "") == _ups.txt: cards.remove_child(c); c.queue_free()
		_notes = _notes.filter(func(q): return q[0] != _ups.txt)
	_ups.n += n; _ups.at = now
	_ups.txt = "[b]+%d Weapon Upgrade%s[/b] · %d in hand · [key]I[/key]" % [_ups.n, "s" if _ups.n > 1 else "", held]
	note(_ups.txt, "#7fe8ff", 3000)

## gear found: "Rare Boots unlocked!" (worn at once) or "Helmet Upgrade +1"
func gear_card(id: Variant) -> void:
	var g: Dictionary = Armory.gear(str(id))
	if g.is_empty() or g.get("arms"): return
	var S: Dictionary = Armory.st(g.slot)
	var worn: Dictionary = Armory.equipped(g.slot)
	var unlock: bool = not g.token and worn.get("id") == g.id
	var R: Dictionary = KsData.table("rarity")[g.rarity if unlock else "token"]
	var nm: String = Armory.slot_name(g.slot)
	var head := "%s %s unlocked!" % [R.name, nm] if unlock else "%s Upgrade +1" % nm
	var sub := "%s · worn now%s" % [g.name, ", keeps its +%d" % int(S.u) if int(S.u) > 0 else ""] if unlock else "%d in hand · +%d of %d%s" % [int(S.tok), int(S.u), Armory.GEAR_MAX, guide.key_hint("gear", "U") if guide else ""]
	note("[ico=%s][color=%s][b]%s[/b][/color]\n%s" % [Armory.ICO[g.slot] if unlock else "m_up", R.col, head, sub], R.col, 3600)

## small key caps, shown once per save for a moment
func keys(id: String, txt: String, dur := 7.0) -> void:
	var S := Save.settings()
	if not S.get("hints", true) or Save.data.tutorial.get(id) or not key_l: return
	Save.data.tutorial[id] = 1; Save.persist()
	key_l.text = "[center]%s[/center]" % Kit.markup(txt, 22)
	key_l.visible = true; key_l.modulate.a = 1
	var tw := key_l.create_tween()
	tw.tween_interval(dur); tw.tween_property(key_l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(func(): key_l.visible = false)

func done_hint(k: String, quiet := false) -> void:
	if not Save.data.tutorial.get(k):
		Save.data.tutorial[k] = 1
		if not quiet: Save.persist()
func doneHint(k: String, quiet := false) -> void: done_hint(k, quiet)

func flash_castle() -> void: pings.append({"x": 0.0, "z": 0.0, "t": 0.0, "col": Color("#9fe8c8")})

# ---------------- per frame ----------------
func _process(dt: float) -> void:
	if built: _say()
	if built and Nb.v("Battle", "active", false): update(dt)
	elif ring and ring.visible: ring.visible = false

## a title stands under the boss bars, the goal line and what is told, never on them; the small key hint stands over the drum's button
func _make_room() -> void:
	if banner_l.get_child_count():
		var low := 0.0
		for c: Control in toasts.get_parent().get_children():
			if c.visible and (c != toasts or c.get_child_count()): low = maxf(low, c.global_position.y + c.size.y)
		banner_l.position.y = maxf(banner_l.position.y, low + 26.0 - root.size.y * 0.21)
	else: banner_l.position.y = 0.0
	if key_l.visible:
		var y := -334.0 if ready_btn.visible else -210.0
		if key_l.offset_top != y: key_l.offset_bottom += y - key_l.offset_top; key_l.offset_top = y

func update(dt: float) -> void:
	if not built: return
	t += dt
	_pre_banner(dt)
	_make_room()
	var B := Nb.node("Battle")
	var S := Save.settings()
	fps_l.text = "%d fps · %s · %d foes" % [Engine.get_frames_per_second(), Perf.label(), Nb.v("Enemies", "list", []).size()] if S.get("showFps") else ""
	# castle integrity
	var gate := float(Nb.v("Battle", "gate", 100.0)); var gmax := maxf(1.0, float(Nb.v("Battle", "gateMax", 100.0)))
	var stage: int = int(Nb.do("Castle", "stage", [], UI.castle_stage()))
	var gk := "%d:%d:%d:%d" % [ceili(gate), int(gmax), stage, int(Nb.v("Battle", "ascDue", 0))]
	if _c.get("gate") != gk:
		if _c.has("gate") and ceili(gate) < int(str(_c.gate).split(":")[0]): _shake(top)
		_c.gate = gk
		var f1 := clampf(gate / gmax, 0, 1)
		if f1 < _gate_f: _gate_hold = 0.3
		_gate_f = f1; _gate_g = maxf(_gate_g, f1)
		castle_lv.text = str(stage)
		castle_n.text = "%s / %s" % [Kit.fmt(ceilf(gate)), Kit.fmt(gmax)]
		castle_n.add_theme_color_override("font_color", Color("#ff9a86") if f1 < 0.35 else Kit.PAPER)
		var every: int = int(Nb.do("Castle", "ascEvery", [], 10))
		_asc = [int(Nb.v("Battle", "ascDue", 0)), maxi(1, every)]
		castle_bar.queue_redraw()
		top.tooltip_text = "%s · stage %d of %d · %d / %d" % [UI.CASTLE_LV[UI.stage_tier(stage)].name, stage, UI.STAGE_MAX, ceili(gate), int(gmax)]
	_gate_hold -= dt
	if _gate_g > _gate_f and _gate_hold <= 0.0: _gate_g = maxf(_gate_f, _gate_g - dt * 0.8); castle_bar.queue_redraw()
	elif _gate_f < 0.35: castle_bar.queue_redraw()
	# wave
	var m: Variant = Nb.v("Battle", "map")
	var W: int = int(m.waves) if m is Dictionary and m.has("waves") else 50
	var w := int(Nb.v("Battle", "wave", 0))
	var wn := "%d[color=#bdb19b][font_size=16]∞[/font_size][/color]" % w if Nb.v("Battle", "free", false) else "%d[color=#bdb19b][font_size=16]/%d[/font_size][/color]" % [maxi(w, 0), W]
	if _c.get("wave") != wn: _c.wave = wn; wave_l.text = wn
	# gold
	var gv := floori(float(Nb.v("Loot", "gold", 0.0)))
	var pop := float(Nb.v("Loot", "popAmt", Nb.v("Loot", "pop_amt", 0.0)))
	if gv < _gold_shown or _gold_shown <= 0.0: _gold_shown = gv   # what is spent is gone at once
	elif gv > _gold_shown:
		_gold_kick = 1.0
		_gold_shown = minf(gv, _gold_shown + maxf(40.0, (gv - _gold_shown) * 7.0) * dt)
	var gkey := "%d:%d" % [floori(_gold_shown), roundi(pop)]
	_gold_t -= dt
	if _c.get("gold") != gkey and (_gold_t <= 0.0 or _gold_shown == gv):   # 20 times a second is as fast as anyone reads
		_gold_t = 0.05
		_c.gold = gkey; gold_l.text = Kit.fmt(floori(_gold_shown)); gold_pop.text = "+%s" % Kit.fmt(roundi(pop)) if pop >= 1 else ""
	if _gold_kick > 0.0:   # the purse swells while coins drop in
		_gold_kick = maxf(0.0, _gold_kick - dt * 4.0)
		_purse.pivot_offset = _purse.size / 2; _purse.scale = Vector2.ONE * (1.0 + 0.18 * _gold_kick)
	var g := Nb.node("Game")
	var sp := int(g.get("speed")) if g and g.get("speed") != null else roundi(Engine.time_scale)
	speed_btn.text = "%d×" % sp
	_update_ready()
	_update_goal()
	dare.update(dt, field and not goal_l.visible and not guide.l_active and guide.cur == null and Nb.v("Battle", "state", "") in ["wave", "between"])
	_update_captain()
	_update_exit()
	if not field:
		if not _update_bar(): _update_panel()   # stepping into the castle builds both: one a frame
	_update_boss()
	_update_tgt(dt)
	vitals.update(dt)
	foot.update(dt)
	poss.update(dt)
	tcard.update(dt)
	intro.update(dt / maxf(0.01, Engine.time_scale))
	guide.update(dt)
	# V6.2 #hud.cine: during a close-up everything but the intro and the banners fades out
	var cine: bool = intro.cur != null
	if cine != _cine:
		_cine = cine
		if cine:   # the close-up says its name itself: the banner that announced it goes
			vitals.flash.modulate.a = 0.0
			for c in banner_l.get_children(): c.queue_free()   # a name still standing there would lie over the picture
		for ch in root.get_children():
			if ch in [intro, banner_l, guide, vitals.flash] or not ch is CanvasItem: continue   # (the hit flash fades by itself: brought back here, the screen went red after every close-up)
			ch.create_tween().tween_property(ch, "modulate:a", 0.0 if cine else 1.0, 0.35)
	# V6.2's FootHud.build / destroy and Possess set the field view; here it follows the captain's control and possession
	var f_on: bool = foot.visible or Nb.v("Possess", "active") != null
	if f_on != _field_auto:
		_field_auto = f_on; setField(f_on)
	if minimap.visible: minimap.tick(dt)
	for p in pings: p.t += dt
	pings = pings.filter(func(p): return p.t < 2.0)
	for a in arcs: a.t += dt
	arcs = arcs.filter(func(a): return a.t < 1.2)
	hp_ov.queue_redraw()
	var st := str(Nb.v("Battle", "state", ""))
	if st == "victory" or st == "defeat": ring.visible = false
	else: ring.update(t)

## shakes a control about the place it was pinned to (_anchor). Blows come faster than a shake lasts: the running one plays out, and its offsets, not its
## position, move, so neither a second blow nor a wider number can leave it standing beside its place.
func _shake(c: Control) -> void:
	if c.has_meta("shaking") and (c.get_meta("shaking") as Tween).is_running(): return
	var x: float = c.get_meta("pin_x", 0.0); var tw := c.create_tween(); c.set_meta("shaking", tw)
	var put := func(d: float) -> void: c.offset_left = x + d; c.offset_right = x + d
	var at := 0.0
	for d in [6.0, -6.0, 6.0, -6.0, 0.0]: tw.tween_method(put, at, d, 0.04); at = d
	tw.tween_interval(0.4)   # (and a rest, or a long siege would never let it stand still)

## the drum: a ring that runs down to the wave; gold while calling early still pays
func _update_ready() -> void:
	var st: String = str(Nb.v("Battle", "state", ""))
	var show := false; var label := ""; var tot := 1.0; var bon := 0.0; var boss := false
	var bt := float(Nb.v("Battle", "betweenT", 0.0)); var bm := maxf(1.0, float(Nb.v("Battle", "betweenMax", 1.0)))
	var prep_started: bool = Nb.v("Battle", "prepStarted", false)
	if st == "prep":
		show = Nb.v("Towers", "list", []).any(func(x): return x.get("form")) or Nb.v("Battle", "swordStart", false)
		label = "Start wave 1"
		if prep_started: tot = bt / bm; bon = float(Nb.v("Battle", "bonusT", 0.0)) / maxf(1, float(Nb.v("Battle", "bonusMax", 1.0)))
		else: bon = 1
	elif st == "between":
		show = true
		var nw: Variant = Nb.v("Battle", "nextWave")
		var w := int(Nb.v("Battle", "wave", 0))
		boss = nw is Dictionary and (nw.get("boss") or nw.get("warlord") or nw.get("surge"))
		label = "Start boss wave" if nw is Dictionary and nw.get("boss") else "Start warlord wave" if nw is Dictionary and nw.get("warlord") else ("Start surge wave %d" if nw is Dictionary and nw.get("surge") else "Start wave %d") % (w + 1)
		tot = bt / bm; bon = float(Nb.v("Battle", "bonusT", 0.0)) / maxf(1, float(Nb.v("Battle", "bonusMax", 1.0)))
	if UI.choice_open: show = false
	ahead.visible = show and st == "between" and field
	if show and st == "between": ahead.show_for(int(Nb.v("Battle", "wave", 0)) + 1, Nb.v("Battle", "next_wave"))
	# what calling now still pays, once he has found out that it does
	var early := int(Nb.do("Battle", "early_gold", [], 0)) if Save.data.tutorial.get("earlyCall") else 0
	var secs := "" if st == "prep" and not prep_started else Kit.fmt_time(bt)
	var key := "%s|%s|%s" % [show, label, boss]; var nums := "%s|%d" % [secs, early]
	auto_btn.set_pressed_no_signal(bool(Save.settings().get("autoWave")))
	# (the pay falls with every frame, and a rich text is not free to set: the numbers change once a second at most, at x3 too)
	var ms := Time.get_ticks_msec()
	if _c.get("ready") != key or (_c.get("ready_n") != nums and ms - int(_c.get("ready_ms", 0)) >= 900):
		_c.ready = key; _c.ready_n = nums; _c.ready_ms = ms
		ready_btn.visible = show; auto_btn.visible = show
		var sub := "" if secs == "" else "[color=#bdb19b]%s[/color]" % secs if early > 0 else "[color=#bdb19b]starts by itself in %s[/color]" % secs
		if early > 0 and sub != "": sub = "[color=#ffd27a]now: +%d gold[/color][color=#bdb19b]  ·  [/color]" % early + sub
		ready_l.text = Kit.markup("[b]%s[/b]  [key]Enter[/key]%s" % [label, "\n[font_size=14]%s[/font_size]" % sub if sub != "" else ""], 19)
		_fit_drum.call_deferred()
	if show:
		_ring_p = 0.0 if st == "prep" and not prep_started else 1.0 - clampf(tot, 0, 1)
		_ring_gold = bon > 0.001 or (st == "prep" and not prep_started)
		ready_btn.self_modulate = Color(1, 0.85, 0.8) if boss else Color.WHITE
		ready_ring.queue_redraw()

## the pill is as wide as what it says
func _fit_drum() -> void:
	ready_btn.custom_minimum_size.x = 70.0 + ready_l.get_content_width() + 30.0

func _draw_ring(ring: Control) -> void:
	var c := Vector2(28, 28)
	ring.draw_arc(c, 24, 0, TAU, 48, Color(0, 0, 0, 0.5), 5, true)
	if _ring_p > 0.004:
		ring.draw_arc(c, 24, -PI / 2, -PI / 2 + TAU * _ring_p, 48, Color("#ffd27a") if _ring_gold else Color("#d8c9ad"), 5, true)
	var pulse := 0.85 + 0.15 * sin(t * 4.0) if _ring_gold else 1.0
	ring.draw_texture_rect(Kit.tex("m_play"), Rect2(c - Vector2(12, 12), Vector2(24, 24)), false, Color(Kit.GOLD2, pulse))

## one plain-English line saying what to do next, only while the player hasn't done it yet
func _update_goal() -> void:
	var g := ""
	var fld: bool = field or Nb.v("Captain", "ctl", false)
	if Save.settings().get("hints", true) and not Nb.v("Possess", "active") and not Nb.v("Battle", "attract", false) and Nb.node("Battle"):
		var towers: Array = Nb.v("Towers", "list", [])
		var any := towers.any(func(x): return x.get("form"))
		var st: String = str(Nb.v("Battle", "state", ""))
		if Nb.do("Loot", "carried", [], Nb.v("Captain", "carrying")) != null: g = "Carry the relic back into the castle to grow it"
		elif guide.l_active or guide.l_want() or guide.cur != null: g = ""   # one voice at a time: First Steps, a tip, or this line
		elif not any:
			var open: bool = int(Nb.v("Battle", "rights", 0)) > 0
			if open: g = "Tower earned! Walk to any glowing plot and press [key]E[/key]"
			else: var lk := maxi(1, int(Nb.do("Battle", "nextUnlockKills", [], 0)) - int(Nb.v("Battle", "stats", {}).get("earn", 0))); g = "Break %d more foe%s to earn your first tower" % [lk, "" if lk == 1 else "s"]
	if _c.get("goal") != g:
		_c.goal = g
		goal_l.visible = g != ""
		goal_l.text = "[center]%s[/center]" % Kit.markup(g, 22)

func _update_captain() -> void:
	var C := Nb.node("Captain")
	if C == null or not Nb.gv(C, "g", Nb.gv(C, "rig")):
		cap_card.visible = false; return
	cap_card.visible = not field
	var down: bool = Nb.gv(C, "mode") == "down"
	var key := "%s:%d:%d:%s" % [Nb.gv(C, "stage"), ceili(Nb.gv(C, "hp", 0.0)), int(Nb.gv(C, "hpMax", 1.0)), ceili(Nb.gv(C, "downT", 0.0)) if down else -1]
	if _c.get("cap") == key: return
	_c.cap = key
	cap_k.text = str(ceili(Nb.gv(C, "downT", 0.0))) if down else "⚔"
	cap_n.text = "Knocked down" if down else "You · " + str(Nb.do("Captain", "stageName", [], "Captain"))
	cap_bar.value = clampf(float(Nb.gv(C, "hp", 0.0)) / maxf(1, float(Nb.gv(C, "hpMax", 1.0))), 0, 1)

func _update_exit() -> void:
	var ek := ""
	var lead: bool = Nb.v("Captain", "cmd") != null   # leading a squad he is on foot: his level chip stands where this line would
	if Nb.v("Possess", "active"): ek = "[key]Q[/key] %s" % ("Leave the squad" if lead else "Leave the tower")
	elif Nb.v("Keep", "active", false): ek = "[key]Q[/key] Leap out of the keep"
	elif Nb.do("Captain", "in_castle", [], false): ek = "[key]E[/key] %s" % ("Go to this tower" if sel is Object else "Back out to fight")
	if field and Nb.v("Possess", "active") == null and not Nb.v("Keep", "active", false): ek = ""
	if _c.get("exit") != ek:
		_c.exit = ek
		exit_l.visible = ek != ""
		var oy := -218.0   # (clear of the captain's level strip)
		exit_l.offset_bottom = oy; exit_l.offset_top = oy - 48
		exit_l.text = Kit.markup(ek + ("" if Nb.do("Captain", "in_castle", [], false) else "\n[color=#bdb19b][key]Esc[/key] pause[/color]"), 20)

## tower slots: number key, form icon, tier pips. Only the slots that changed are built again, a few a frame (a full bar at once was 5-13 ms).
## True when one was built
var _slots: Array = []   # {k: its look, t: the tower, b: its button} in the bar's order
func _update_bar() -> bool:
	var i := 0
	var built_n := 0
	for tw in Nb.v("Towers", "list", []):
		if not tw.get("form"): continue
		var key := "%s%s%s%s" % [tw.get("form"), tw.get("tier"), tw.get("broken"), is_same(tw, sel)]
		if i >= _slots.size() or _slots[i].k != key or not is_same(_slots[i].t, tw):
			if built_n >= 5: return true
			built_n += 1
			var b := _slot(tw)
			tbar.add_child(b)
			var o := {"k": key, "t": tw, "b": b}
			if i < _slots.size():
				tbar.move_child(b, i)
				tbar.remove_child(_slots[i].b); _slots[i].b.queue_free()
				_slots[i] = o
			else: _slots.append(o)
		i += 1
	while _slots.size() > i:
		var gone: Dictionary = _slots.pop_back()
		tbar.remove_child(gone.b); gone.b.queue_free()
	return built_n > 0

func _slot(tw: Object) -> Button:
	var T: Variant = KsData.entry("towers", tw.form)
	var br: Dictionary = UI.BRANCH.get(T.br if T else "A", UI.BRANCH.A)
	var col := Color(br.color)
	var b := Button.new()
	b.custom_minimum_size = Vector2(62, 68)
	b.tooltip_text = T.name if T else tw.form
	var on: bool = is_same(tw, sel)
	b.add_theme_stylebox_override("normal", Kit._box(Color(col.darkened(0.8), 0.85), Color(col, 0.9 if on else 0.45), 2 if on else 1, 8, Vector4(4, 4, 4, 4)))
	b.add_theme_stylebox_override("hover", Kit._box(Color(col.darkened(0.65), 0.9), col, 1, 8, Vector4(4, 4, 4, 4)))
	var v := Kit.vbox(1); v.set_anchors_preset(Control.PRESET_FULL_RECT); v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var ic := Kit.icon(tw.form if Kit.svg(tw.form) else {"A": "s_barracks", "B": "s_magic"}.get(T.br if T else "C", "s_arsenal"), Color(0.55, 0.5, 0.45) if tw.get("broken") else col, 28)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var pips := Kit.label("◆".repeat(int(T.tier) if T else 1), 9, Kit.GOLD2); pips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(pips)
	b.add_child(v)
	# its number key: the keys go by plot, not by the order the towers were built in, and there are only ten
	var plots: Array = Nb.v("World", "plots", [])
	for i in mini(10, plots.size()):
		if is_same(plots[i].get("tower"), tw):
			var k := Kit.label(str((i + 1) % 10), 15, Kit.PAPER, Kit.serif_b); k.position = Vector2(6, 0); b.add_child(k); break
	b.pressed.connect(func(): select(tw))
	return b

## the selection panel: a tower (name, tier, stats, upgrade/repair) or the castle
func _update_panel() -> void:
	if sel == null and Nb.do("Captain", "in_castle", [], false): sel = "castle"   # inside, the castle's menu is what is left when a tower is let go
	var key := str(sel)
	if sel is String and sel == "castle": key += _castle_key()
	if sel is Object and sel.get("form") and sel is Tower: key += UI.tw.panel_key(sel) + ":%s:%s:%s:%d" % [rally_mode, sel.engineer != null, sel.no_eng, Nb.do("Villagers", "idle", [], []).size()]
	if sel == null:
		panel.visible = false; _c.erase("panel"); return
	if sel is Tower: UI.tw.live(sel)
	if _c.get("panel") == key: return
	if _c.has("panel") and panel.visible and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and panel.get_global_rect().has_point(panel.get_global_mouse_position()): return   # a button half pressed is not taken away
	if _c.has("panel") and Time.get_ticks_msec() - int(_c.get("panel_t", 0)) < 250: return   # gold pours in during a surge: at most four redraws a second (a click erases "panel" and shows at once)
	_c.panel_t = Time.get_ticks_msec()
	_c.panel = key
	Kit.clear(panel)
	var v := Kit.vbox(8)
	panel.add_child(v)
	panel.visible = true
	if sel is Object and sel.get("form"):
		if sel is Tower: UI.tw.render_panel(sel, v, func(): _c.erase("panel"))
		else:   # a stand-in (tests): name and description only
			var T: Dictionary = KsData.entry("towers", sel.form)
			v.add_child(Kit.label(T.name, 20)); v.add_child(Kit.rich(UI._card_desc(T.get("desc", "")), 13, Kit.DIM))
	elif sel is String and sel == "castle":
		castle_panel(v)
	else:
		panel.visible = false

## V6.2 bChip: a castle buff as a coloured icon and its percent (CBUFF colours), as Kit.markup text
static func b_chip(k: String, v: float) -> String:
	var B: Dictionary = KsData.table("cbuff").get(k, {})
	return "[ico=%s col=%s][color=%s]+%d%%[/color]" % [B.get("ico", "m_up"), B.get("col", "#ffd27a"), B.get("col", "#ffd27a"), roundi(v)]

func _castle_key() -> String:
	var C := Nb.node("Castle")
	if C == null: return ""
	var W := Nb.node("Walls")
	# the purse counts only as "can it be paid" and, while it can't, how much is missing; the prices are asked again when it has moved
	var gk := floori(float(Nb.v("Loot", "gold", 0.0)) / 5.0)
	var A: Dictionary = Nb.do("Towers", "bulk", ["all"], {})
	var ck := "%d:%s:%s:%s" % [gk, A.get("cost"), C.P.get("shop"), W.holes().size() if W else 0]
	if _c.get("castle_ck") != ck:
		_c.castle_ck = ck
		var costs := [float(A.get("cost", 0)), float(Nb.do("Towers", "bulk", ["low"], {}).get("cost", 0)), float(W.cost()) * W.holes().size() if W else 0.0]
		_c.castle_gk = UI.tw._purse_key(costs) + ":%s" % [_shop_now(C)]
		if float(Nb.v("Loot", "gold", 0.0)) < costs[0]: _c.castle_gk += ":%d" % Nb.do("Towers", "bulk", ["reach"], {}).get("list", []).size()
	return "|%d:%d:%d:%d:%s:%s:%s:%d" % [ceili(float(Nb.v("Battle", "gate", 0.0))), C.stage(), W.holes().size() if W else 0,
		C.keep_tier(), C.P.keep.get("tree"), _c.castle_gk + str(A.get("cost")), JSON.stringify(C.P.get("asc", {})) + str(C.P.get("buffs", {})), int(Nb.v("Battle", "ascDue", 0))]

## [how many castle upgrades can be bought now, what the cheapest costs]
func _shop_now(C: Node) -> Array:
	if not C.has_method("shop_open"): return [0, 0.0]
	var g := float(Nb.v("Loot", "gold", 0.0)); var n := 0; var lo := INF
	for k in KsData.table("shop_order"):
		if k in ["posts", "offering"] or not C.SHOP.has(k) or not C.shop_open(k): continue
		var c := float(C.shop_cost(k)); lo = minf(lo, c)
		if g >= c: n += 1
	return [n, lo]

## every tower one level up (the panel's big button, and G in the castle menu); with too little gold for all of them, as many as it reaches
func upgrade_all(which := "all") -> void:
	var c := float(Nb.do("Towers", "bulk", [which], {}).get("cost", 0))
	if which == "all" and float(Nb.v("Loot", "gold", 0.0)) < c and Nb.do("Towers", "bulk", ["reach"], {}).get("list", []).size(): which = "reach"
	if Nb.do("Towers", "bulk_up", [which], 0):
		_c.erase("panel")
		if which != "low": Bus.emit("upgradedAll")
	else: Nb.sfx("deny"); tell("Needs %s gold" % Kit.fmt(c) if c > 0 else "No towers yet")

## The castle's menu. From the top: its name and stage (the health is in the strip at the top); a breach, if there is one; every tower up a level (the reason to come here); the
## castle's own upgrades; the keep's weapon; what it grows into next; what it has gained so far
func castle_panel(v: VBoxContainer) -> void:
	var C := Nb.node("Castle")
	v.add_theme_constant_override("separation", 10)
	var st := UI.castle_stage()
	var L: Dictionary = UI.CASTLE_LV[UI.stage_tier(st)]
	var hv := Kit.vbox(2, [Up.text(L.name, 26, Kit.PAPER, true), Up.text("Stage %d of %d" % [st, UI.STAGE_MAX], 18, Kit.DIM)]); hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hv.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(Kit.hbox(12, [Up.emblem("m_castle", Kit.GOLD2, 66), hv]))
	var live: bool = Nb.v("Battle", "active", false) and not Nb.v("Battle", "attract", false)
	var gold := float(Nb.v("Loot", "gold", 0.0))
	var W := Nb.node("Walls")
	if W and live and W.holes().size():   # batch 37b
		var H: Array = W.holes(); var c := float(W.cost()) * H.size()
		var rb := Up.buy("Rebuild", c, gold, func():
			if W.rebuild_all(): _c.erase("panel")
			else: Nb.sfx("deny"), "", 150)
		rb.tooltip_text = "Walls up every breach at once. Engineers also mend breaches slowly during a wave."
		rb.set_meta("a", "rebuild")
		var tx := Kit.vbox(0, [Up.text("%d breach%s" % [H.size(), "es" if H.size() > 1 else ""], 20, Kit.PAPER, true), Up.para("Foes pour through", 17)]); tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(Up.box([Kit.hbox(12, [Kit.icon("c_masonry", "#ff8a6a", 34), tx, rb])], Kit.BAD, true))
	if live:
		# batch 26: reinforce every tower at once, or just the weakest so they catch up
		var A: Dictionary = Nb.do("Towers", "bulk", ["all"], {})
		if A.get("list", []).size():
			var n: int = A.list.size()
			var Re: Dictionary = Nb.do("Towers", "bulk", ["reach"], {}) if gold < float(A.cost) else {}
			var some: int = Re.get("list", []).size()
			var ua := Up.buy("Upgrade %d of %d" % [some, n] if some else "Upgrade all", Re.cost if some else A.cost, gold, func(): upgrade_all(), "G")
			ua.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ua.tooltip_text = "As many as your gold reaches, the weakest first. All %d cost %s" % [n, Kit.fmt(A.cost)] if some else "Every tower goes up one level"
			ua.set_meta("a", "upall")
			var tx := Up.text("Your tower" if n == 1 else "Your %d towers" % n, 20, Kit.PAPER, true); tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var kids := [Kit.hbox(8, [Kit.icon("b_towers", Kit.GOLD2, 26), tx, Up.text("levels +%d to +%d" % [A.lo, A.hi] if A.hi > A.lo else "level +%d" % A.lo, 17, Kit.DIM)]),
				Kit.hbox(16, [Up.diff("rs_sword", "Damage", "", "+8%"), Up.diff("t_rate", "Speed", "", "+10%"), Up.text("each", 17, Kit.DIM)]), ua]
			var Lo: Dictionary = Nb.do("Towers", "bulk", ["low"], {})
			if Lo.get("list", []).size() and (some == 0 or some > Lo.list.size()):   # (else the big button does just that)
				var ul := Up.buy("", Lo.cost, gold, func(): upgrade_all("low"), "", 130)
				ul.set_meta("a", "uplow"); ul.focus_mode = Control.FOCUS_NONE
				kids.append(Kit.hbox(10, [Up.para("Only the %s at +%d, to catch up" % ["one" if Lo.list.size() == 1 else "%d" % Lo.list.size(), A.lo], 17), ul]))
			v.add_child(Up.box(kids, Kit.GOLD, gold >= A.cost or some > 0))
		else: v.add_child(Up.box([Kit.rich("No towers yet. On the field, stand on a glowing plot and press [key]E[/key]", 17, Kit.DIM)]))
	# batch 37b: the workshop lives in the Castle Upgrades menu (O)
	var now: Array = _shop_now(C) if C else [0, 0.0]
	var cu := Button.new(); cu.focus_mode = Control.FOCUS_NONE
	var ct := Kit.vbox(0, [Up.text("Castle upgrades", 20, Kit.PAPER, true), Up.text("%d you can buy now" % now[0] if now[0] else "The cheapest costs %s" % Kit.fmt(now[1]), 17, Up.GOOD if now[0] else Kit.DIM)]); ct.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Up.fill(cu, Kit.hbox(12, [Kit.icon("cu_walls", Kit.GOLD2, 34), ct, Kit.key_cap("O", 30)]), 0, Vector2(14, 9))
	cu.pressed.connect(func(): Kit.click(func(): Nb.do("UI", "openCastle")))
	cu.tooltip_text = "Walls, guns, towers and treasury: bought once, yours in every realm"
	cu.set_meta("a", "castup"); v.add_child(cu)
	if C == null: return
	# the keep's weapon
	var T: int = C.keep_tier()
	var tree: Variant = C.P.keep.get("tree")
	if T >= 1 and tree != null and C.KEEP_TREES.has(tree):
		var D: Dictionary = C.KEEP_TREES[tree]
		var mb := Kit.btn("Man it  [R]", "", func(): Nb.do("Keep", "enter"), "BtnSpirit", 17)
		mb.tooltip_text = str(D.get("sync", "")); mb.set_meta("a", "man"); mb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var kv := Kit.vbox(0, [Up.text(str(Nb.do("Keep", "tier_name", [], D.get("name", ""))), 19, Kit.PAPER, true), Up.text("◆".repeat(T) + "◇".repeat(5 - T), 16, Color(D.get("col", "#9fdcff")))])
		kv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var kk := [Kit.hbox(10, [Kit.icon(D.get("ico", "b_keep"), Color(D.get("col", "#9fdcff")), 34), kv, mb])]
		if C.has_method("offer_switch"):
			var sc := float(Nb.do("Castle", "switch_cost", [], 0))
			var sw := Kit.btn("Change the keep’s weapon · %s" % (Kit.fmt(sc) + " gold" if sc > 0 else "free before wave 1"), "m_restart", func():
				if not Nb.do("Castle", "offer_switch", [], false): Nb.sfx("deny"); toast("Switching the keep’s build costs %s gold" % Kit.fmt(sc)), "", 16)
			sw.flat = true; sw.modulate.a = 0.75; sw.set_meta("a", "tree"); kk.append(sw)
		v.add_child(Up.box(kk, Kit.SPIRIT))
	elif T >= 1:
		var tb := Kit.btn("Choose the keep’s weapon", "b_keep", func(): Nb.do("Castle", "offer_tree"), "BtnSpirit", 19)
		tb.set_meta("a", "tree"); v.add_child(tb)
	# what it grows into next: a better castle by relics
	var nt := -1; var pt := 1
	for a in C.TIER_AT:
		if a > st: nt = a; break
		pt = a
	var nx := Up.next_bar("m_relic", "Grows into a %s" % UI.CASTLE_LV[UI.stage_tier(nt)].name if nt > 0 else "The castle is complete", "%d relic%s to go" % [nt - st, "" if nt - st == 1 else "s"] if nt > 0 else "", float(st - pt) / maxf(1, nt - pt) if nt > 0 else 1.0)
	nx.tooltip_text = "Bosses and warlords drop relics; carried home, each one is a castle stage (%d of %d)." % [st, UI.STAGE_MAX] + ("\nAt stage %d the keep becomes a weapon you can man." % C.KEEP_AT[1] if T < 1 else "")
	v.add_child(Up.box([nx]))
	# what the castle has gained so far, each with its name: the biggest permanent upgrades, then what the castle cards raised
	var due := int(Nb.v("Battle", "ascDue", 0)); var ev: int = C.asc_every()
	var wl := maxi(1, ev - due)
	var cl := Up.text("Next castle card in %d wave%s" % [wl, "" if wl == 1 else "s"], 17, Color("#ffd24a")); cl.tooltip_text = "Every %d waves the castle rises and you choose what to add" % ev
	cl.mouse_filter = Control.MOUSE_FILTER_PASS
	var got := Kit.vbox(7, [cl])
	var rows := []   # [icon, colour, name, what it has reached, tooltip]
	var chips := []
	for k in C.CBUFF:
		var b: float = (C.mul(k) - 1.0) * 100.0   # all of it: gold has cards of its own on top of the track
		if b >= 0.5: chips.append([k, b])
	chips.sort_custom(func(a, b): return a[1] > b[1])
	for x in chips:
		var B: Dictionary = C.CBUFF[x[0]]
		rows.append([B.get("ico", "m_up"), B.get("col", "#ffd27a"), str(B.name), "+%d%%" % roundi(x[1]), "From %d castle upgrades" % int(C.P.get("rlv", 0))])
	for k in C.ASC:
		var lv: int = C.asc(k)
		if lv: rows.append([C.ASC[k].ico, C.ASC[k].col, str(C.ASC[k].name), "%d of %d" % [lv, C.ASC[k].max], C.ASC[k].get("tip", "")])
	if C.has_method("boon"):
		var BO: Dictionary = KsData.table("boon")
		for k in BO:
			var n: int = int(C.boon(k))
			if n: rows.append([BO[k].get("ico", "m_up"), BO[k].get("col", "#ffd27a"), str(BO[k].get("name", k)), "%d of %s" % [n, BO[k].get("max", "?")], BO[k].get("tip", "")])
	if rows.size():
		var most := 8   # late in the game there are twenty or more: the rest is one line, named in its tooltip
		var gr := GridContainer.new(); gr.columns = 2; gr.add_theme_constant_override("h_separation", 18); gr.add_theme_constant_override("v_separation", 5)
		for r in rows.slice(0, most):
			var nm := Up.text(r[2], 17, Kit.PAPER); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; nm.clip_text = true; nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var h := Kit.hbox(7, [Kit.icon(r[0], r[1], 22), nm, Up.text(r[3], 17, r[1], true)])
			h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.custom_minimum_size.x = 212; h.mouse_filter = Control.MOUSE_FILTER_PASS; h.tooltip_text = "%s · %s\n%s" % [r[2], r[3], r[4]]
			gr.add_child(h)
		got.add_child(gr)
		if rows.size() > most:
			var more := Up.text("and %d more" % (rows.size() - most), 17, Kit.DIM); more.mouse_filter = Control.MOUSE_FILTER_PASS
			more.tooltip_text = "\n".join(rows.slice(most).map(func(r): return "%s · %s" % [r[2], r[3]])); got.add_child(more)
	var wk := []
	for k in C.WORKS:
		var n: int = C.work(k)
		if n <= 0: continue
		var Wd: Dictionary = C.WORKS[k]
		wk.append("[ico=%s col=%s] %s%s" % [Wd.ico, Wd.col, Wd.name, (" %d/8" % mini(8, n)) if k in ["walls", "stakes"] else (" ×%d" % n if n > 1 else "")])
	if wk.size(): got.add_child(Kit.rich("   ".join(wk), 17))
	v.add_child(got)

## boss bars: the great engines and giants first (the biggest on top), then warlords and titans, then the dread; armour plates as a
## steel strip, a boss's iron seal as the blows still needed (V6.2 updateBoss / updateBossBar). The bars are built when who is on the
## field changes; a hit only moves them.
var _boss_ui: Array = []
var _bosses: Array = []
var _boss_scan := 0
func _update_boss() -> void:
	# who has a bar is looked up in every sixth frame (the horde is hundreds strong), or at once when one of them falls; the bars move every frame
	_boss_scan -= 1
	if _boss_scan <= 0 or _bosses.any(func(e): return not is_instance_valid(e) or not e.alive): _boss_scan = 6; _find_bosses()
	for i in _bosses.size():
		var e: Foe = _bosses[i]; var U: Control = _boss_ui[i]
		U.put(clampf(e.hp / maxf(1.0, e.max_hp), 0, 1), clampf(e.plates / e.plate_max, 0, 1) if e.plate_max > 0 else 0.0)
		U.step(get_process_delta_time())
		var S: Variant = e.boss_state
		var sk := ""
		if S is Dictionary:
			if S.get("seal_t", 0.0) > 0.0:
				sk = "[ico=rs_seal col=#ffd27a] Seal · cut it with your blade   [color=#ffd27a]%s[/color][color=#6a5a48]%s[/color]   %d s" % ["◆".repeat(int(S.seal_hits)), "◆".repeat(maxi(0, int(S.seal_need) - int(S.seal_hits))), ceili(S.seal_t)]
			elif S.get("exposed_t", 0.0) > 0.0: sk = "[color=#ff9a70][b]Exposed · ×1.6 damage[/b][/color]   %d s" % ceili(S.exposed_t)
		if U.key != sk:
			U.key = sk; U.seal.visible = sk != ""
			if sk != "": U.seal.text = Kit.markup("[center]%s[/center]" % sk)

func _find_bosses() -> void:
	var bosses := []; var lords := []; var dread := []
	for f: Foe in Enemies.list:
		if not f.alive: continue
		if f.boss: bosses.append(f)
		elif f.warlord or f.titan: lords.append(f)
		elif f.dread: dread.append(f)
	if bosses.size() > 1: bosses.sort_custom(func(x, y): return x.max_hp > y.max_hp)
	bosses.append_array(lords); bosses.append_array(dread)
	if bosses.size() > BOSS_BARS: bosses.resize(BOSS_BARS)
	var ids := bosses.map(func(e): return e.get_instance_id())
	if _c.get("boss") != ids:
		_c.boss = ids
		Kit.clear(boss_col); _boss_ui = []
		for i in bosses.size(): _boss_ui.append(_boss_bar(bosses[i], i == 0))
	_bosses = bosses

func _boss_bar(e: Foe, first: bool) -> Control:
	var d: Dictionary = e.def
	var own: bool = e.boss or e.heart_boss > 0 or e.dread
	var dn := str(d.get("name", "Great Engine"))
	var nm := (e.bar_name if e.bar_name != "" else str(d.title) if d.get("title") else dn) if own else ("Titan %s" if e.titan else "Warlord %s") % dn
	var b: Control = BossBar.new().setup(nm, first, Color("#a3122c") if e.dread else Color("#e0702a") if e.warlord and not e.boss else Kit.SHU2)
	boss_col.add_child(b)
	if banner_l.get_children().any(func(c): return c.get_meta("cls", "") == "boss" and c.modulate.a > 0.1):   # its name is being announced: the bar comes when that has been read
		b.modulate.a = 0.0
		var tw := b.create_tween(); tw.tween_interval(1.8); tw.tween_property(b, "modulate:a", 1.0, 0.35)
	return b

# ---------------- the foe under your blade (V6.2 updateTarget / capStruck) ----------------
## The foe the captain last struck gets a bar of its own if it had more than TGT.secs of his full attack left in it at that moment;
## it stays while he keeps at it and goes TGT.hold s after the last hit.
const TGT := {"secs": 1.6, "dps": 6.5, "ranged": 1.2, "hold": 3.0}
var tgt: Foe = null
var _tgt_t := 0.0
var _tgt_id := 0
var tgt_box: VBoxContainer
var tgt_l: Label
var tgt_bar: Control
var _tgt_f := 1.0; var _tgt_g := 1.0   # what is left of it, and the pale trail

func cap_struck(e: Foe) -> void:
	if not built or e == null or not e.alive or e.boss or e.warlord or e.titan or e.dread or e.heart_boss > 0: return
	if tgt != e:
		if one_hit(e, Captain.arms.plain_hit(Captain)): return
		var ranged: bool = str(Captain.arms.main) in ["bow", "sling", "spear"]
		if e.hp < TGT.dps * maxf(1.0, Captain.dmg_base) * (TGT.ranged if ranged else 1.0) * TGT.secs: return   # breaks in a moment: no bar
		tgt = e
	_tgt_t = TGT.hold

func _update_tgt(dt: float) -> void:
	if tgt == null: return
	_tgt_t = _tgt_t - dt if tgt.alive else minf(_tgt_t, 0.6) - dt
	if _tgt_t <= 0.0 or not field:
		tgt = null; _tgt_id = 0; tgt_box.visible = false; return
	if _tgt_id != tgt.get_instance_id():
		_tgt_id = tgt.get_instance_id()
		tgt_l.text = ("Brute %s" if tgt.brute else "%s") % str(tgt.def.get("name", "")); tgt_box.visible = true
		_tgt_g = clampf(tgt.hp / maxf(1.0, tgt.max_hp), 0, 1)
	var f := clampf(tgt.hp / maxf(1.0, tgt.max_hp), 0, 1) if tgt.alive else 0.0
	var g := maxf(f, _tgt_g - dt * maxf(0.15, (_tgt_g - f) * 3.0))
	if f != _tgt_f or g != _tgt_g: _tgt_f = f; _tgt_g = g; tgt_bar.queue_redraw()

# ---------------- overlay: HP bars over hurt foes, castle-hit arcs ----------------
func _draw_overlay() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	_loot_arrows(cam)
	_hp_bars(cam)

## Bars over the heads of foes (V6.2 drawHpBars): any foe you or your towers are damaging, the hard ones always (more than HPB.secs of
## his full attack), at most HPB.max, the nearest first; small foes get small ones. A pale trail shows what the last hits took.
## Noah, Dec 31, 2026: "mobs that are small enough to kill in 1 hit do not need a health bar": none for foes that a plain hit of his weapon kills
## from full life (one_hit), so more kinds lose theirs as he grows stronger.
const HPB := {"secs": 5.0, "dps": 6.5, "max": 40, "far": 140.0, "hurt": 2.6}
var FOE_BAR: Texture2D = load("res://assets/ui/hud/foe_bar.png")
const HPB_SZ := {"XS": 0.55, "S": 0.68, "M": 0.85}
var _hp_trail := {}
func _hp_bars(cam: Camera3D) -> void:
	var who := bar_foes(cam.global_position, -cam.global_basis.z)
	var L: Array = who[0]; var D: PackedFloat32Array = who[1]
	var trail := {}; var dt := get_process_delta_time(); var vs := hp_ov.size
	for i in L.size():
		var f: Foe = L[i]; var d: Dictionary = f.def; var sc: float = f.scale if f.scale > 0.0 else 1.0
		var kp: Variant = d.get("keyPos")
		var top: float = (float(kp[1]) if kp is Array and kp.size() > 1 else float(d.get("center", 1.0)) * 2.0) * sc + 0.9 * sqrt(sc)
		var p3 := Vector3(f.x, f.y + top, f.z)
		if cam.is_position_behind(p3): continue
		var p := cam.unproject_position(p3)
		if p.x < -60 or p.x > vs.x + 60 or p.y < -20 or p.y > vs.y + 20: continue
		var id := f.get_instance_id()
		var tr: float = _hp_trail.get(id, f.hp)
		tr = maxf(f.hp, tr - maxf(f.max_hp * 0.35, (tr - f.hp) * 3.0) * dt); trail[id] = tr
		var dist := sqrt(D[i]); var big := 1.25 if f.warlord or f.dread else 1.0
		var w := clampf(70.0 * big * float(HPB_SZ.get(f.size, 1.0)) * sqrt(sc) * 26.0 / maxf(14.0, dist), 22.0, 120.0 * big); var h := clampf(w * 0.09, 4.0, 10.0)
		var x := p.x - w / 2.0; var a := clampf(1.25 - dist / HPB.far, 0.35, 1.0); var mh := maxf(1.0, f.max_hp)
		# one picture for all of them (assets/ui/hud/foe_bar.png: frame above, filling below), so the whole horde's bars are one draw
		var k := w / 236.0; var fr := Rect2(x - 10.0 * k, p.y - 16.0 * h / 16.0, 256.0 * k, 32.0 * h / 16.0); var fl := Rect2(x, p.y - h / 2.0, w, h)
		hp_ov.draw_texture_rect_region(FOE_BAR, fr, Rect2(0, 0, 256, 32), Color(1, 1, 1, a))
		var f1 := clampf(f.hp / mh, 0, 1); var f2 := minf(1.0, tr / mh)
		if tr > f.hp: hp_ov.draw_texture_rect_region(FOE_BAR, Rect2(fl.position, Vector2(w * f2, h)), Rect2(10, 40, 236.0 * f2, 16), Color(1, 0.91, 0.8, 0.85 * a))
		var col := Color("#b01432") if f.dread else Color("#ff8a30") if f.warlord else Color("#ee4a2a") if f.brute else Color("#dc4230")
		hp_ov.draw_texture_rect_region(FOE_BAR, Rect2(fl.position, Vector2(w * f1, h)), Rect2(10, 40, 236.0 * f1, 16), Color(col, a))
		if f.plate_max > 0 and f.plates > 0:
			var f3 := clampf(f.plates / f.plate_max, 0, 1)
			hp_ov.draw_texture_rect_region(FOE_BAR, Rect2(x, fl.position.y - h * 0.75, w * f3, h * 0.5), Rect2(10, 40, 236.0 * f3, 16), Color(0.84, 0.88, 0.92, a))
	_hp_trail = trail

## Who gets one, seen from o along fwd: the nearest (a great engine has its bar at the top). Gives [foes, distances squared]
func bar_foes(o: Vector3, fwd: Vector3) -> Array:
	var ref: float = HPB.secs * HPB.dps * maxf(1.0, Captain.dmg_base); var most := int(HPB.max)
	var eye := PackedFloat64Array([o.x, o.z, fwd.x, fwd.z]); var hit: Dictionary = Captain.arms.plain_hit(Captain)
	var got := KsHud.bars(Enemies.list, eye, HPB.far * HPB.far, HPB.hurt, ref, most)
	var keep := _barred(got[0], got[1], hit)
	if got[0].size() < most or keep[0].size() == got[0].size(): return keep
	# small fry took places among the nearest: look at more of them, and give the places to those that need a bar (not at all 500: that costs)
	got = KsHud.bars(Enemies.list, eye, HPB.far * HPB.far, HPB.hurt, ref, most * 4)
	keep = _barred(got[0], got[1], hit)
	if keep[0].size() <= most: return keep
	var S: PackedFloat32Array = keep[1].duplicate(); S.sort(); var cut := S[most - 1]
	var l2 := []; var d2 := PackedFloat32Array()
	for i in keep[0].size():
		if keep[1][i] <= cut: l2.append(keep[0][i]); d2.append(keep[1][i])
	return [l2, d2]

## the ones of L (squared distances D) that need a bar
func _barred(L: Array, D: PackedFloat32Array, hit: Dictionary) -> Array:
	var l2 := []; var d2 := PackedFloat32Array()
	for i in L.size():
		if not one_hit(L[i], hit): l2.append(L[i]); d2.append(D[i])
	return [l2, d2]

## Would one plain hit (CapArms.plain_hit) kill this foe from full life, armour and all? Judged by its full life, so a bar never comes or goes while a
## foe is being hurt. The hard ones always keep theirs, and so does a mantlet (its shield turns most of a hit from the front).
static func one_hit(e: Foe, hit: Dictionary) -> bool:
	if e.max_hp > hit.dmg or e.boss or e.warlord or e.brute or e.titan or e.dread or e.lead or e.heart_boss > 0: return false
	var dmg: float = hit.dmg * minf(1.0, e.dmg_taken_mul)
	var tr: Variant = e.def.get("traits")
	if tr is Dictionary:
		if tr.get("mantlet", false): return false
		if tr.get("warded", false) and (hit.dtype == "fire" or hit.dtype == "magic"): dmg *= 0.35
	return e.max_hp + e.plate_max / float(hit.plate) <= dmg

## relics and gear off-screen get an arrow on the screen's edge (on foot too: they are worth running for), and the castle
## while a relic is carried (V6.2 Hud.drawOverlay / edgeArrow)
func _loot_arrows(cam: Camera3D) -> void:
	var L := Nb.node("Loot")
	if L == null: return
	var RAR: Dictionary = KsData.table("rarity")
	for r in L.relics: _edge_arrow_off(cam, Vector3(r.x, r.y + 2, r.z), Color("#fff2b0"), "◆", true)
	for g in L.gears:
		var col := Color(RAR.get(Armory.gear(g.id).get("rarity", "token"), RAR.token).col)
		_edge_arrow_off(cam, Vector3(g.x, g.y + 1, g.z), col, "◆", false)
	if L.carried() != null and field: _edge_arrow_off(cam, Vector3(0, float(Nb.v("Castle", "y", 0.0)) + 3, 0), Color("#ffe9a0"), "⌂", false)

func _edge_arrow_off(cam: Camera3D, w: Vector3, col: Color, glyph: String, pulse: bool) -> void:
	var vs := hp_ov.size
	var behind := cam.is_position_behind(w)
	var p := cam.unproject_position(w)
	if not behind and p.x >= 0 and p.y >= 0 and p.x <= vs.x and p.y <= vs.y: return
	var d := p - vs / 2
	if behind: d = -d
	var a := d.angle()
	var m := 34.0; var hw := vs.x / 2 - m; var hh := vs.y / 2 - m
	var k := minf(hw / maxf(1e-4, absf(cos(a))), hh / maxf(1e-4, absf(sin(a))))
	var e := vs / 2 + Vector2(cos(a), sin(a)) * k
	var sc := 1.0 + (0.15 * sin(Time.get_ticks_msec() / 1000.0 * 8) if pulse else 0.0)
	var pts := PackedVector2Array()
	for q in [Vector2(16, 0), Vector2(-6, -11), Vector2(-2, 0), Vector2(-6, 11)]: pts.append(e + q.rotated(a) * sc)
	hp_ov.draw_colored_polygon(pts, col)
	hp_ov.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, 0.6), 2)
	var f: Font = Kit.serif if Kit.serif else hp_ov.get_theme_default_font()
	hp_ov.draw_string(f, e - Vector2(cos(a), sin(a)) * 20 + Vector2(-6, 5), glyph, HORIZONTAL_ALIGNMENT_CENTER, -1, 15, col)
