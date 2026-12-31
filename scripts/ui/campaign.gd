class_name KsCampaign
extends Control
## The campaign as a journey: an old map of the land (assets/ui/map/land.webp, tools/ui/campaign_map.py) with a road through the twelve
## realms. Each realm is a picture of the place itself in a bronze wheel; the road is gilded as far as you have come, the next realm's
## wheel turns under a banner, and the card in the corner tells about the realm under the pointer. UI.campaign() makes it.

const SPOTS: Array[Vector2] = [Vector2(300, 860), Vector2(520, 735), Vector2(745, 850), Vector2(985, 760), Vector2(1225, 865), Vector2(1470, 775),
	Vector2(1690, 640), Vector2(1420, 530), Vector2(1165, 585), Vector2(925, 480), Vector2(1180, 330), Vector2(1500, 250)]   # as in campaign_map.py
const BOARD := Vector2(1920, 1080)
const DISC := preload("res://shaders/ui/disc.gdshader")

var ui: Node
var board: Control
var card: VBoxContainer
var next_i := -1
var sel := -1
var open_n := 1                  # realms open
var _t := 0.0
var _path: Curve2D
var _ink: Control                # the gilded road and the banner, redrawn
var nodes: Array[Button] = []

func setup(u: Node, nxt: int) -> void:
	ui = u; next_i = nxt; open_n = mini(int(Save.data.unlocked), SPOTS.size())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP   # (already in the tree: with the anchors alone its size stayed 0 and the map never fitted a larger interface size)
	var back := ColorRect.new(); back.color = Color("#120b08"); back.set_anchors_preset(Control.PRESET_FULL_RECT); back.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(back)
	board = Control.new(); board.size = BOARD; board.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(board)
	var m := TextureRect.new(); m.texture = load("res://assets/ui/map/land.webp"); m.size = BOARD; m.mouse_filter = Control.MOUSE_FILTER_IGNORE; board.add_child(m)
	_path = Curve2D.new()
	for i in SPOTS.size() - 1:
		for j in 20: _path.add_point(_wind(i, j / 20.0))
	_path.add_point(SPOTS[-1])
	_ink = Control.new(); _ink.size = BOARD; _ink.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ink.draw.connect(_draw_road); board.add_child(_ink)
	for i in SPOTS.size(): _node(i)
	_card_frame()
	var b := Kit.btn("Back", "", ui.title, "", 20); b.custom_minimum_size = Vector2(150, 52); b.position = Vector2(64, 968); board.add_child(b)
	if Save.data.get("ngReady"):
		var ng := Kit.btn("New Game+ %d" % (Save.ngp() + 1), "m_restart", func(): ui.ngp_ask(ui.campaign, ui.campaign), "BtnGold", 20); ng.position = Vector2(232, 968); ng.custom_minimum_size.y = 52; board.add_child(ng)
	resized.connect(_fit); _fit()
	pick(next_i if next_i >= 0 else open_n - 1)

## the road from realm k to the next, t = 0..1: a curve through the realms that winds a little (the same sum as in campaign_map.py)
static func _wind(k: int, t: float) -> Vector2:
	var p0 := SPOTS[maxi(k - 1, 0)]; var p1 := SPOTS[k]; var p2 := SPOTS[k + 1]; var p3 := SPOTS[mini(k + 2, SPOTS.size() - 1)]
	var a := p2 - p0; var b := 2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3; var c := 3.0 * p1 - p0 - 3.0 * p2 + p3
	var v := (a + 2.0 * b * t + 3.0 * c * t * t).normalized()
	return 0.5 * (2.0 * p1 + a * t + b * t * t + c * t * t * t) + Vector2(-v.y, v.x) * sin(PI * t) * (13.0 * sin(6.0 * t + k * 2.1) + 7.0 * sin(17.0 * t + k * 1.3))

func _fit() -> void:
	var k := minf(size.x / BOARD.x, size.y / BOARD.y)
	if k > 0.0: board.scale = Vector2(k, k); board.position = (size - BOARD * k) * 0.5

func _process(dt: float) -> void:
	_t += dt; _ink.queue_redraw()
	if next_i >= 0: nodes[next_i].queue_redraw()

## the road, gilded as far as you have come; beads of light run along the stretch to the next realm
func _draw_road() -> void:
	if open_n > 1:
		var L := _path.get_closest_offset(SPOTS[open_n - 1]); var pts := PackedVector2Array()
		var n := int(L / 8.0)
		for i in n + 1: pts.append(_path.sample_baked(L * i / n, true))
		_ink.draw_polyline(pts, Color("#6a2a12"), 11.0, true); _ink.draw_polyline(pts, Color("#f0b43c"), 6.5, true); _ink.draw_polyline(pts, Color("#fff0b8"), 2.0, true)
		if next_i > 0:
			var a := _path.get_closest_offset(SPOTS[next_i - 1]); var b := _path.get_closest_offset(SPOTS[next_i])
			for i in 5:
				var u := fposmod(_t * 0.22 + i * 0.2, 1.0); var p := _path.sample_baked(lerpf(a, b, u), true)
				_ink.draw_circle(p, 6.0 * sin(u * PI), Color(1.0, 0.95, 0.7, 0.9), true, -1.0, true)

func _region(i: int) -> Dictionary: return ui.REGION_UI.get(ui.MAPS[i].region, ui.REGION_UI.spring)
func locked(i: int) -> bool: return i + 1 > int(Save.data.unlocked)
func _crests(i: int) -> int: return Battle.crests_of(Save.data.maps.get(ui.MAPS[i].id, {}))
func won(i: int) -> bool: return bool(Save.data.maps.get(ui.MAPS[i].id, {}).get("won", false))

func _node(i: int) -> void:
	var boss: bool = ui.MAPS[i].get("boss") != null and str(ui.MAPS[i].get("boss")) != ""
	var R := 60.0 if boss else 52.0
	var b := Button.new(); b.flat = true; b.disabled = locked(i); b.size = Vector2(R, R) * 2.0; b.position = SPOTS[i] - Vector2(R, R); b.pivot_offset = b.size * 0.5
	for s in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var pic := TextureRect.new(); pic.texture = load("res://assets/ui/map/realm_%d.webp" % i); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_SCALE
	var r := R - 11.0; pic.size = Vector2(r, r) * 2.0; pic.position = Vector2(R - r, R - r); pic.mouse_filter = Control.MOUSE_FILTER_IGNORE; pic.show_behind_parent = true
	var sm := ShaderMaterial.new(); sm.shader = DISC; sm.set_shader_parameter("dim", 1.0 if locked(i) else 0.0); pic.material = sm; b.add_child(pic)
	b.draw.connect(func(): _draw_node(b, i, R, boss))
	b.mouse_entered.connect(func(): pick(i)); b.focus_entered.connect(func(): pick(i))
	b.pressed.connect(func(): again(i) if check_of(i) else play(i))   # what the card's red button does
	board.add_child(b); nodes.append(b)
	# its name on a paper slip
	var nm := PanelContainer.new(); nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nm.add_theme_stylebox_override("panel", Kit._box(Color("#2a1a12") if locked(i) else Color("#f0dfb6"), Color("#1c100a"), 2, 4, Vector4(12, 1, 12, 2)))
	var l := Kit.label(ui.MAPS[i].name, 20, Color("#b3a284") if locked(i) else Color("#2c170c"), Kit.serif_b); l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0)); nm.add_child(l)
	board.add_child(nm); nm.reset_size(); nm.position = SPOTS[i] + Vector2(-nm.size.x * 0.5, R - 4)

## the bronze wheel round the picture, its number, and how the realm stands: won (a red seal), next (a banner), locked
func _draw_node(b: Button, i: int, R: float, boss: bool) -> void:
	var c := Vector2(R, R); var lock := locked(i); var on := sel == i
	var metal := Color("#5d5146") if lock else Color("#ffd76a") if on else Color("#cf9438"); var dark := Color("#1c100a"); var spin := _t * 0.35 if i == next_i else i * 0.13
	var n := 16 if boss else 12; var out := PackedVector2Array(); var r1 := R + 3.0; var r0 := R - 5.0
	for k in n:
		for q in [[-0.30, r0], [-0.19, r1], [0.19, r1], [0.30, r0]]: out.append(c + Vector2.from_angle(TAU * (k + q[0]) / n + spin) * float(q[1]))
	out.append(out[0])
	b.draw_polyline(out, dark, 7.0, true); b.draw_polyline(out, metal, 3.0, true)
	b.draw_arc(c, R - 8.0, 0, TAU, 64, dark, 9.0, true); b.draw_arc(c, R - 8.0, 0, TAU, 64, metal, 6.0, true); b.draw_arc(c, R - 9.5, PI * 1.05, PI * 1.75, 32, Color(1, 1, 0.9, 0.15 if lock else 0.75), 1.6, true)
	if boss and not lock: b.draw_arc(c, R - 13.0, 0, TAU, 64, Color("#b8291f"), 2.6, true)
	# number
	var np := c + Vector2(-R * 0.72, -R * 0.72); b.draw_circle(np, 17.0, dark, true, -1.0, true); b.draw_circle(np, 14.5, metal, true, -1.0, true)
	b.draw_string(Kit.serif_b, np + Vector2(-17, 7), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 34, 20, dark)
	if won(i):   # its crests on the wheel's foot
		var cr := _crests(i)
		for k in 3:
			var q := c + Vector2.from_angle(PI * 0.5 + (1 - k) * 0.46) * (R - 15.0); var s := 8.0; var full := cr >> k & 1 == 1
			b.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -s - 3), q + Vector2(s + 3, 0), q + Vector2(0, s + 3), q + Vector2(-s - 3, 0)]), dark)
			b.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -s), q + Vector2(s, 0), q + Vector2(0, s), q + Vector2(-s, 0)]), Color("#ffd24a") if full else Color("#5d5146"))
	if won(i): _badge(b, c + Vector2(R * 0.72, -R * 0.72), "m_check", Color("#b8291f"), Color("#fff1dc"))
	elif lock: _badge(b, c + Vector2(R * 0.72, -R * 0.72), "m_lock", Color("#4a3d32"), Color("#d9ccb0"))
	if run_of(i): _badge(b, c + Vector2(R * 0.98, R * 0.12), "m_play", Color("#2f6b46"), Color("#eafff0"))   # a battle waits here
	if i == next_i:   # a war banner planted at the next realm
		var p := c + Vector2(R * 0.55, -R * 0.62); var w := PackedVector2Array(); var top := p + Vector2(0, -78)
		b.draw_line(p, top, dark, 7.0, true); b.draw_line(p, top, Color("#8a5a2a"), 3.5, true)
		for k in 9: w.append(top + Vector2(k * 6.0, 4.0 + 3.0 * sin(_t * 4.0 - k * 0.7) * k / 8.0))
		for k in 9: w.append(top + Vector2((8 - k) * 6.0, 42.0 + 3.0 * sin(_t * 4.0 - (8 - k) * 0.7) * (8 - k) / 8.0))
		b.draw_colored_polygon(w, Color("#c3281c")); w.append(w[0]); b.draw_polyline(w, dark, 2.5, true)
		b.draw_texture_rect(Kit.tex("kobo"), Rect2(top + Vector2(12, 10), Vector2(26, 26)), false, Color("#ffe9b8"))

func _badge(b: Button, p: Vector2, ico: String, bg: Color, fg: Color) -> void:
	b.draw_circle(p, 17.0, Color("#1c100a"), true, -1.0, true); b.draw_circle(p, 14.5, bg, true, -1.0, true); b.draw_texture_rect(Kit.tex(ico), Rect2(p - Vector2(11, 11), Vector2(22, 22)), false, fg)

## a won realm's trial (KsTrial): the weapon it lends, its name and rule, and what a first win pays or the best time
func _trial(i: int) -> Button:
	var q: Array = KsTrial.of(i); var r := KsTrial.rec_of(Save.data, ui.MAPS[i].id); var pay: int = KsTrial.PAY[i]
	var b := Kit.btn("", KsTrial.lent(i).ico, func():
		if KsNet.co: KsNet.co.leave()   # (hosting ends)
		KsNet.play_trial(Nb.node("Game"), i), "", 20)
	b.custom_minimum_size = Vector2(0, 66); b.add_theme_constant_override("icon_max_width", 36)
	var l := Kit.label(q[1], 15, Kit.DIM); l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var v := Kit.vbox(-2, [Kit.label("Trial · " + q[0], 20, Kit.PAPER), l]); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := Kit.hbox(6, [v]); h.set_anchors_preset(Control.PRESET_FULL_RECT); h.offset_left = 62; h.offset_right = -14; h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var right := [Kit.icon("m_check", Color("#7fd08a"), 20), Kit.label(Kit.fmt_time(r.time), 17, Kit.GOLD2)] if r.won else [Kit.label("+%d" % pay, 18, Color("#7fe8ff")), Kit.icon("a_weaponup", Color("#7fe8ff"), 22)]
	for c: Control in right: c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(c)
	b.add_child(h); return b

## the battle left here, to go on with (null = none)
func run_of(i: int) -> Variant: return null if locked(i) else Battle.run_of(i)

## the wave this realm can be taken up from after a defeat, 0 = none (or a battle here is still going on)
func check_of(i: int) -> int:
	return 0 if locked(i) or run_of(i) else Battle.check_wave(ui.MAPS[i].id)
func again(i: int) -> void: Nb.sfx("confirm"); ui.start_check(i)

func play(i: int) -> void:
	if locked(i): return
	Nb.sfx("confirm")
	ui.start_battle(i, run_of(i))

# ---------------- the card ----------------
func _card_frame() -> void:
	var p := PanelContainer.new(); p.position = Vector2(64, 56); p.custom_minimum_size = Vector2(500, 0)
	var sb: StyleBox = Kit.Frame.menu(Kit.Frame.GILT, Color("#b8291f"), Vector4(24, 24, 24, 20))
	p.add_theme_stylebox_override("panel", sb); card = Kit.vbox(8); p.add_child(card); board.add_child(p)

func pick(i: int) -> void:
	if i == sel or i < 0: return
	var was := sel; sel = i
	for q in [was, i]: if q >= 0: nodes[q].queue_redraw()
	if not locked(i): Nb.do("Music", "want_map", [i])
	for c in card.get_children(): card.remove_child(c); c.queue_free()
	var mp: Dictionary = ui.MAPS[i]; var MU := _region(i); var mc := Color(MU.col); var rec: Dictionary = Save.data.maps.get(mp.id, {})
	var pic := TextureRect.new(); pic.texture = load("res://assets/ui/map/realm_%d.webp" % i); pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(464, 160 if won(i) else 190); pic.modulate = Color(0.4, 0.4, 0.45) if locked(i) else Color.WHITE; pic.clip_contents = true; card.add_child(pic)
	card.add_child(Kit.label("%s  ·  realm %d" % [ui.ACTS[i / 3], i + 1], 17, Kit.GOLD2))
	card.add_child(Kit.label(mp.name, 34, Kit.PAPER, Kit.serif_b))
	card.add_child(Kit.hbox(8, [Kit.icon(MU.ico, mc, 24), Kit.label(ui.REGIONS.get(mp.region, {}).get("name", ""), 18, mc.lightened(0.25))]))
	var pool: Array = ui.RELIC_DEFS.filter(func(r): return int(r.realm) == i); var got := pool.filter(func(r): return Save.data.castle.relics.has(r.id)).size()
	var info := "[ico=m_wave] %d waves     [ico=m_relic] %d of %d relics" % [int(mp.waves), got, pool.size()]
	if rec.get("free"): info += "     [ico=m_endless] %d" % int(rec.free)
	elif rec.get("best") and not rec.get("won"): info += "     best %d" % int(rec.best)
	card.add_child(Kit.rich(info, 18, Kit.PAPER))
	if not locked(i):   # the three crests: what there is still to win here
		for k in 3:
			var on := _crests(i) >> k & 1 == 1; var C: Array = Battle.CRESTS[k]
			card.add_child(Kit.hbox(8, [Kit.icon(C[0], Kit.GOLD2 if on else Color("#7d7466"), 22), Kit.label(C[1], 17, Kit.PAPER if on else Kit.DIM)] + ([] if Arms.crest_done(ui.MAPS[i].id, k) else [Kit.icon("a_weaponup", Color("#7fe8ff"), 18), Kit.label("+1", 16, Color("#7fe8ff"))])))
	if mp.get("boss"): card.add_child(Kit.rich("[color=#ff8a6a][ico=m_boss] Boss[/color]  %s" % KsData.entry("boss_defs", mp.boss).title, 18, Kit.PAPER))
	if locked(i): card.add_child(Kit.label("Win %s to open the road here." % ui.MAPS[i - 1].name, 18, Kit.DIM))
	else:
		var run: Variant = run_of(i); var go := run is Dictionary
		var b := Kit.btn("Continue at wave %d" % (int(run.wave) + 1) if go else "Play again" if won(i) else "March out", "m_play", func(): play(i), "BtnRed", 20); b.custom_minimum_size = Vector2(0, 54)
		var cw := check_of(i)   # lost here: from the last 10th wave, or all over
		if cw:
			var k := Kit.btn("Try again from wave %d" % cw, "m_play", func(): again(i), "BtnRed", 20); k.custom_minimum_size = Vector2(0, 54); card.add_child(k)
			b = Kit.btn("Start over", "m_restart", func(): play(i), "", 18); b.custom_minimum_size = Vector2(0, 44)
		if go:   # side by side: a taller card would lie over realm 2's wheel
			var k := Kit.btn("Restart", "m_restart", func(): ui.restart_ask(i), "", 20); k.custom_minimum_size = Vector2(150, 54); k.tooltip_text = "From wave 1. Your castle keeps every upgrade"
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; card.add_child(Kit.hbox(8, [b, k]))
		else: card.add_child(b)
		if won(i): card.add_child(_trial(i))
	# what you bring
	var P: Dictionary = Save.data.castle; var st: int = ui.castle_stage()
	var foot := "[ico=m_castle] %s, stage %d     [ico=m_relic] %d     [ico=m_up] %d" % [ui.CASTLE_LV[ui.stage_tier(st)].name, st, P.relics.size(), int(P.get("rlv", 0))]
	if Save.ngp(): foot += "     [color=#ff8a6a]New Game+ %d[/color]" % Save.ngp()
	card.add_child(Kit.rich(foot, 17, Kit.DIM))
	(card.get_parent() as Control).reset_size.call_deferred()   # wrapped text is measured first
