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
var loss_l: Label                # what his castle has just lost
var _was := 1.0; var _loss := 0.0; var _loss_t := 0.0

func setup(m: KsRival) -> void: M = m

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_priority = 200
	var p := Kit.panel(380, "Strip")
	p.anchor_left = 1.0; p.anchor_right = 1.0; p.offset_right = -16; p.offset_left = -396; p.offset_top = 272; p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	strip = p
	add_child(p)
	bar = Kit.pbar(1.0, Kit.SHU2, 16); bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	loss_l = Kit.label("", 21, Color("#ff8f7a")); loss_l.custom_minimum_size.x = 56
	foes_l = Kit.label("", 22); line = Kit.label("", 22, Color("#ffd27a")); mine = Kit.label("", 22, Color("#ffd27a"))
	var gap := Control.new(); gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var gap2 := Control.new(); gap2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Kit.vbox(7, [Kit.hbox(8, [Kit.icon("m_castle", Color("#ff8f7a"), 28), Kit.label("RIVAL", 20, Color("#ffb6a6")), bar, loss_l]),
		Kit.hbox(7, [Kit.icon("m_ram", Color("#ff8f7a"), 26), foes_l, gap, Kit.icon("c_purse", Color("#ffd27a"), 26), line]), HSeparator.new(),
		Kit.hbox(7, [Kit.icon("m_castle", Color("#9be37a"), 28), Kit.label("YOU", 20, Color("#bfe8ac")), gap2, Kit.icon("c_purse", Color("#ffd27a"), 26), mine])])
	for k in 3:
		var P: Dictionary = R.PACKS[k]
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 52); b.focus_mode = Control.FOCUS_NONE
		var name_ := Kit.label(P.name, 22); name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cost := Kit.label("", 22, Color("#ffd27a")); var inc := Kit.label("", 20, Color("#9be37a"))
		cost.custom_minimum_size.x = 48; cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var row := Kit.hbox(8, [Kit.key_cap(P.key, 34), Kit.icon(P.icon, Kit.GOLD2, 30), name_, Kit.icon("m_up", Color("#9be37a"), 20), inc, Kit.icon("c_purse", Color("#ffd27a"), 22), cost])
		row.set_anchors_preset(Control.PRESET_FULL_RECT); row.offset_left = 8; row.offset_right = -10; row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		b.pressed.connect(func(): Sfx.play("ui" if M.send(k) else "deny"); pressed(k))
		v.add_child(b); cards.append({"b": b, "cost": cost, "inc": inc, "row": row, "f": 0.0})
	p.add_child(v)
	alarm = Kit.panel(0, "Strip"); alarm.anchor_left = 0.5; alarm.anchor_right = 0.5; alarm.grow_horizontal = Control.GROW_DIRECTION_BOTH; alarm.offset_top = 372
	alarm_i = Kit.icon("m_ram", Color("#ff8f7a"), 40); alarm_l = Kit.label("", 28, Color("#ffd9cf"))
	alarm.add_child(Kit.hbox(12, [alarm_i, alarm_l])); alarm.visible = false
	add_child(alarm)

func pressed(k: int) -> void: cards[k].f = 1.0

func warn(k: int) -> void:
	_alarm_t = R.WARN
	alarm_i.texture = Kit.tex(R.PACKS[k].icon)
	alarm.visible = true

func _process(dt: float) -> void:
	if M == null or not M.on: return
	if Hud.ready_btn: Hud.ready_btn.visible = false; Hud.auto_btn.visible = false
	if Hud.ahead: Hud.ahead.visible = false   # (it belongs to the drum)
	if Hud.wave_l: Hud.wave_l.text = "%d   next in %s" % [M.n, Kit.fmt_time(maxf(0.0, M.clock))]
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
		foes_l.text = str(M.him.foes); line.text = "%d a wave" % M.him.income
		mine.text = "%d a wave" % M.purse.income(w)
		for k in 3:
			var c: Dictionary = cards[k]
			c.cost.text = str(M.purse.price(k, w)); c.inc.text = "%d" % roundi(M.purse.gain(k, w))
			c.row.modulate.a = 1.0 if M.can_send(k) else 0.45
	for c in cards:
		c.f = maxf(0.0, c.f - dt * 3.0); c.b.self_modulate = Color.WHITE.lerp(Color(1.8, 1.5, 0.9), c.f)
	if _alarm_t > 0.0:
		_alarm_t -= dt
		var next: float = M.coming.reduce(func(a, c): return minf(a, c.t), 99.0) if M.coming.size() else 0.0
		alarm_l.text = ("Your rival sends a %s" % R.PACKS[M.coming[-1].k].name.to_lower() if M.coming[-1].k != 1 else "Your rival sends rams") + "  %d" % ceili(next) if M.coming.size() else alarm_l.text
		alarm.modulate.a = minf(1.0, _alarm_t * 2.0)
		if _alarm_t <= 0.0: alarm.visible = false

func result(win: bool) -> void:
	alarm.visible = false; strip.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var p := Kit.panel(560); p.set_anchors_preset(Control.PRESET_CENTER); p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH
	var t := Kit.label("Your rival's castle has fallen" if win else "Your castle has fallen", 34, Kit.GOLD2 if win else Color("#ff8f7a")); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := Kit.label("%s, wave %d. You broke %d foes. Packs sent: %d, packs received: %d." % [Kit.fmt_time(M.T), M.n, Battle.stats.kills, M.purse.sent, M.him.sent], 18, Kit.DIM); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	again_b = Kit.btn("Again", "", M.again, "BtnGold")
	var row := Kit.hbox(14, [again_b, Kit.btn("Title", "", M.leave)]); row.alignment = BoxContainer.ALIGNMENT_CENTER
	if M.gone: t.text = "Your rival has left the field"; again_b.visible = false
	p.add_child(Kit.vbox(18, [t, s, row]))
	add_child(p)

## after a match with a friend: both must want another one
func waiting() -> void:
	if again_b: again_b.text = "Waiting for your friend"; again_b.disabled = true
func lost_friend() -> void:
	if again_b: again_b.text = "Your friend has left"; again_b.disabled = true
