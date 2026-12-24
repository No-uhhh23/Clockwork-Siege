class_name KsRivalHud
extends Control
## Rival Castles on the screen: the rival's castle and the three packs at the top right (under the radar), a warning when
## one of his is coming, and the result.

@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const R := preload("res://scripts/net/rival_rules.gd")

var M: KsRival
var strip: PanelContainer
var again_b: Button
var bar: ProgressBar
var foes_l: Label                # foes at his gate
var line: Label
var mine: Label
var cards: Array = []
var alarm: PanelContainer
var alarm_l: Label
var alarm_i: TextureRect
var _alarm_t := 0.0
var _key := ""
var tip: PanelContainer          # his first match: what to do now
var tip_l: RichTextLabel
var _tip := ""
var news: PanelContainer         # his own pack on its way
var news_l: Label
var _news: Array = []            # [pack, seconds]
var foe_l: Label
var loss_l: Label                # what his castle has just lost
var _was := 1.0; var _loss := 0.0; var _loss_t := 0.0

func setup(m: KsRival) -> void: M = m

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_priority = 200
	var p := Kit.panel(400, "Strip")
	p.anchor_left = 1.0; p.anchor_right = 1.0; p.offset_right = -16; p.offset_left = -416; p.offset_top = 272; p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	strip = p
	add_child(p)
	bar = Kit.pbar(1.0, Kit.SHU2, 16); bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	loss_l = Kit.label("", 21, Color("#ff8f7a")); loss_l.custom_minimum_size.x = 56
	foes_l = Kit.label("", 22); line = Kit.label("", 22, Color("#ffd27a")); mine = Kit.label("", 22, Color("#ffd27a"))
	foe_l = Kit.label("", 20, Color("#ffb6a6"))
	var gap := Control.new(); gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var gap2 := Control.new(); gap2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Kit.vbox(7, [Kit.hbox(8, [Kit.icon("m_castle", Color("#ff8f7a"), 28), foe_l, bar, loss_l]),
		Kit.hbox(7, [Kit.icon("m_ram", Color("#ff8f7a"), 26), foes_l, gap, Kit.icon("c_purse", Color("#ffd27a"), 26), line]), HSeparator.new(),
		Kit.hbox(7, [Kit.icon("m_castle", Color("#9be37a"), 28), Kit.label("YOU", 20, Color("#bfe8ac")), gap2, Kit.icon("c_purse", Color("#ffd27a"), 26), mine])])
	for k in 3:
		var P: Dictionary = R.PACKS[k]
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 52); b.focus_mode = Control.FOCUS_NONE
		var name_ := Kit.label(P.name, 22); name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cost := Kit.label("", 22, Color("#ffd27a")); var inc := Kit.label("", 20, Color("#9be37a"))
		cost.custom_minimum_size.x = 48; cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var row := Kit.hbox(8, [Kit.key_cap(P.key, 34), Kit.icon(P.icon, Kit.GOLD2, 30), name_, inc, Kit.icon("c_purse", Color("#ffd27a"), 22), cost])
		row.set_anchors_preset(Control.PRESET_FULL_RECT); row.offset_left = 8; row.offset_right = -10; row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		b.pressed.connect(func(): Sfx.play("ui" if M.send(k) else "deny"); pressed(k))
		v.add_child(b); cards.append({"b": b, "cost": cost, "inc": inc, "row": row, "f": 0.0})
	p.add_child(v)
	alarm = Kit.panel(0, "Strip"); alarm.anchor_left = 0.5; alarm.anchor_right = 0.5; alarm.grow_horizontal = Control.GROW_DIRECTION_BOTH; alarm.offset_top = 372
	alarm_i = Kit.icon("m_ram", Color("#ff8f7a"), 40); alarm_l = Kit.label("", 28, Color("#ffd9cf"))
	alarm.add_child(Kit.hbox(12, [alarm_i, alarm_l])); alarm.visible = false
	add_child(alarm)
	news = Kit.panel(0, "Strip"); news.anchor_left = 0.5; news.anchor_right = 0.5; news.grow_horizontal = Control.GROW_DIRECTION_BOTH; news.offset_top = 436
	news_l = Kit.label("", 24, Color("#bfe8ac")); news.add_child(Kit.hbox(10, [Kit.icon("m_up", Color("#9be37a"), 28), news_l])); news.visible = false; add_child(news)
	tip = Kit.panel(0, "Strip"); tip.anchor_left = 0.5; tip.anchor_right = 0.5; tip.grow_horizontal = Control.GROW_DIRECTION_BOTH; tip.offset_top = 436
	tip_l = Kit.rich("", 24); tip_l.autowrap_mode = TextServer.AUTOWRAP_OFF; tip.add_child(tip_l); tip.visible = false; add_child(tip)

func pressed(k: int) -> void: cards[k].f = 1.0

func sent(k: int) -> void: _news.append([k, R.WARN])

## his first match only: the one thing to do now, gone as soon as he has done it
func _hint() -> String:
	if not M.first or UI.mode != "none" or _alarm_t > 0.0 or _news.size(): return ""
	if Towers.list.is_empty() and M.n <= 1: return "Build a tower: stand at a glowing plot and press [key]E[/key]"
	if M.n >= 1 and M.purse.sent == 0 and M.can_send(0): return "Press [key]X[/key] to send a swarm at your rival. You then earn more every wave"
	return ""

func warn(k: int) -> void:
	_alarm_t = R.WARN
	alarm_i.texture = Kit.tex(R.PACKS[k].icon)
	alarm.visible = true

func _process(dt: float) -> void:
	if M == null or not M.on: return
	if Hud.ready_btn: Hud.ready_btn.visible = false; Hud.auto_btn.visible = false
	if Hud.ahead: Hud.ahead.visible = false   # (it belongs to the drum)
	if Hud.wave_l: Hud.wave_l.text = ("%d   next in %s" % [M.n, Kit.fmt_time(maxf(0.0, M.clock))]) if M.n else "1   comes in %s" % Kit.fmt_time(maxf(0.0, M.clock))
	var w := maxi(1, M.n)
	bar.value = lerpf(bar.value, M.him.share * bar.max_value, minf(1.0, dt * 6.0))
	if M.him.share < _was - 0.001: _loss += _was - M.him.share; _loss_t = 2.5
	_was = M.him.share; _loss_t -= dt
	loss_l.text = "-%d%%" % maxi(1, roundi(_loss * 100.0)) if _loss_t > 0.0 and _loss > 0.004 else ""
	loss_l.modulate.a = clampf(_loss_t, 0.0, 1.0)
	if _loss_t <= 0.0: _loss = 0.0
	var key := "%d|%d|%d|%d|%d|%d" % [M.n, M.him.foes, M.him.income, M.purse.income(w), int(Loot.gold), M.purse.sent]
	if key != _key:
		_key = key
		foe_l.text = M.rival_name().to_upper(); foes_l.text = "%d at the gate" % M.him.foes; line.text = "%d a wave" % M.him.income
		mine.text = "%d a wave" % M.purse.income(w)
		for k in 3:
			var c: Dictionary = cards[k]
			c.cost.text = str(M.purse.price(k, w)); c.inc.text = "+%d a wave" % roundi(M.purse.gain(k, w))
			c.row.modulate.a = 1.0 if M.can_send(k) else 0.45
	for c in cards:
		c.f = maxf(0.0, c.f - dt * 3.0); c.b.self_modulate = Color.WHITE.lerp(Color(1.8, 1.5, 0.9), c.f)
	for q in _news: q[1] -= dt * Engine.time_scale if not get_tree().paused else 0.0
	_news = _news.filter(func(q): return q[1] > 0.0)
	news.visible = _news.size() > 0
	if _news.size(): var P: Dictionary = R.PACKS[_news[-1][0]]; news_l.text = "Your %s %s the rival's gate in %d" % [P.name.to_lower(), "reach" if P.id == "rams" else "reaches", ceili(_news[-1][1])]
	var h := _hint()
	tip.visible = h != ""
	if h != "" and h != _tip: _tip = h; tip_l.text = Kit.markup(h); tip.reset_size()
	if _alarm_t > 0.0:
		_alarm_t -= dt
		var next: float = M.coming.reduce(func(a, c): return minf(a, c.t), 99.0) if M.coming.size() else 0.0
		alarm_l.text = "%s sends %s" % ["Your rival" if M.rival_i() < 0 else "The " + M.rival_name(), ["a swarm", "rams", "a warlord"][M.coming[-1].k]] + "  %d" % ceili(next) if M.coming.size() else alarm_l.text
		alarm.modulate.a = minf(1.0, _alarm_t * 2.0)
		if _alarm_t <= 0.0: alarm.visible = false

## the end, on the same screen a campaign battle ends on
func result(win: bool) -> void:
	alarm.visible = false; strip.visible = false; tip.visible = false; news.visible = false
	var res := UI._results(win, Color("#f3c766") if win else Color("#a08c7c"))
	var who := "Your rival's" if M.rival_i() < 0 else "The %s's" % M.rival_name()
	res.head("m_castle", "Victory" if win else "Defeat", "Your rival has left the field" if M.gone else ("%s castle has fallen" % who if win else "Your castle has fallen") + "  ·  " + Kit.fmt_time(M.T) + ("  ·  your best time" if M.best_new else ""))
	res.add(_course())
	res.numbers([["m_wave", M.n, "", "waves", Color("#f3d68e")], ["m_ram", Battle.stats.kills, "", "foes broken", Color("#ff8a6a")],
		["m_up", M.purse.sent, "", "packs sent", Color("#9be37a")], ["m_boss", M.him.sent, "", "packs received", Color("#ff8f7a")]])
	again_b = Kit.btn("Again", "m_restart", M.again, "BtnRed", 24); again_b.visible = not M.gone
	var bt := [again_b]
	if M.where == "alone": bt.append(Kit.btn("Another rival", "x_banners", M.other, "", 24))
	bt.append(Kit.btn("Title", "m_quit", M.leave, "", 24))
	res.buttons(bt)

## how the two castles stood, wave by wave
func _course() -> Control:
	const W := 1000.0; const H := 170.0; const L := 150.0
	var c := Control.new(); c.custom_minimum_size = Vector2(L * 2.0 + W, H + 40.0); c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pts := [PackedVector2Array([Vector2(L, 0)]), PackedVector2Array([Vector2(L, 0)])]; var n: int = maxi(1, M.log_.size())
	for i in M.log_.size():
		pts[0].append(Vector2(L + W * (i + 1) / n, H * (1.0 - float(M.log_[i].him)))); pts[1].append(Vector2(L + W * (i + 1) / n, H * (1.0 - float(M.log_[i].me))))
	var cols := [Color("#ff7a62"), Color("#9be37a")]
	c.draw.connect(func():
		for q in 3: c.draw_line(Vector2(L, H * q * 0.5), Vector2(L + W, H * q * 0.5), Color(1, 0.9, 0.7, 0.14), 1.0)
		for q in 2: c.draw_polyline(pts[q], Color(0, 0, 0, 0.5), 7.0, true); c.draw_polyline(pts[q], cols[q], 4.0, true); c.draw_circle(pts[q][-1], 7.0, cols[q], true, -1.0, true))
	var y := [pts[0][-1].y, pts[1][-1].y]   # the two names never stand on each other
	if absf(y[0] - y[1]) < 32.0: var up := 0 if y[0] < y[1] else 1; var m: float = clampf((y[0] + y[1]) * 0.5, 16.0, H - 16.0); y[up] = m - 16.0; y[1 - up] = m + 16.0
	for q in [[M.rival_name(), Vector2(L + W + 16, y[0] - 17), cols[0]], ["You", Vector2(L + W + 16, y[1] - 17), cols[1]], ["Castle life", Vector2(0, -17), Kit.DIM], ["Wave 1", Vector2(L, H + 6), Kit.DIM], ["Wave %d" % M.n, Vector2(L + W - 90, H + 6), Kit.DIM]]:
		var l := Kit.label(q[0], 24, q[2]); l.position = q[1]; c.add_child(l)
	return c

## after a match with a friend: both must want another one
func waiting() -> void:
	if again_b: again_b.text = "Waiting for your friend"; again_b.disabled = true
func lost_friend() -> void:
	if again_b: again_b.text = "Your friend has left"; again_b.disabled = true
