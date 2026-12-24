extends Control
## Boss Run on the screen: the clock and the ten engines at the top right (under the radar), and the end of a run.

@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const PX := 34.0

var M: KsBossRun
var box: PanelContainer
var clock: Label
var best_l: Label
var row: Control
var cards: HBoxContainer   # the powers he took
var _flash := -1; var _f := 0.0
var _sec := -1
var _own := false
var _tell: CenterContainer

func setup(m: KsBossRun) -> void: M = m

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; process_priority = 200
	box = Kit.panel(0, "Strip"); box.anchor_left = 1.0; box.anchor_right = 1.0; box.offset_right = -16; box.offset_top = 272; box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	clock = Kit.label("0:00", 34, Kit.PAPER, Kit.serif_b)
	best_l = Kit.label("", 19, Color("#ffd27a")); best_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; best_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if M.best.time > 0.0: best_l.text = "best %s" % Kit.fmt_time(M.best.time)
	elif M.best.reach > 0: best_l.text = "best %d of %d" % [M.best.reach, M.ORDER.size()]
	row = Control.new(); row.custom_minimum_size = Vector2(5 * (PX + 6) - 6, 2 * (PX + 6) - 6); row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.draw.connect(func(): faces(row, PX, 5, M.i, M.foe != null, M.clean))
	cards = Kit.hbox(6); cards.visible = false
	box.add_child(Kit.vbox(8, [Kit.hbox(10, [clock, best_l]), row, cards])); add_child(box)

## the ten: the fallen in gold, the one he faces lit, the rest dim, and a question mark on the ones he never met
func faces(on: Control, px: float, cols: int, done: int, facing: bool, bits: int) -> void:
	var T: Dictionary = KsData.table("foe_atlas"); var tex: Texture2D = load("res://assets/ui/foes/atlas.png"); var cell := int(T.cell)
	for k in M.ORDER.size():
		var r := Rect2(Vector2(k % cols, k / cols) * (px + 6.0), Vector2(px, px)); var q := int(T.at[M.ORDER[k]])
		var now := facing and k == done; var f := _f if k == _flash else 0.0
		on.draw_rect(r, Color("#6b4a1a") if k < done else Color("#5a2018") if now else Color(0.1, 0.08, 0.06, 0.8))
		on.draw_texture_rect_region(tex, r.grow(-1.0), Rect2(q % int(T.cols) * cell, q / int(T.cols) * cell, cell, cell), Color.WHITE if k < done or now else Color(0.42, 0.4, 0.38) if M.met(k) else Color(0.0, 0.0, 0.0, 0.85))
		if not M.met(k): on.draw_string(Kit.serif_b, Vector2(r.position.x, r.end.y - px * 0.24), "?", HORIZONTAL_ALIGNMENT_CENTER, px, int(px * 0.72), Color(Kit.GOLD2, 0.9))
		on.draw_rect(r, Color("#ffc95a") if k < done else Color("#ff7a5a") if now else Color(Kit.GOLD, 0.3), false, 2.0)
		if bits >> k & 1: on.draw_texture_rect(Kit.tex("m_heart"), Rect2(r.end - Vector2(px, px) * 0.46, Vector2(px, px) * 0.52), false, Color("#ff5a55"))
		if f > 0.0: on.draw_rect(r.grow(6.0 * f), Color(1.0, 0.85, 0.45, 0.6 * f), false, 3.0)

## the bar at the top speaks of engines here, and of no gold
func _bar(mine: bool) -> void:
	_own = mine
	if not is_instance_valid(Hud.wave_l) or not is_instance_valid(Hud.gold_l): return
	(Hud.wave_l.get_parent().get_child(1) as Label).text = "Engine" if mine else "Wave"
	Hud.gold_l.get_parent().visible = not mine
func _exit_tree() -> void: _bar(false)

func struck(k: int) -> void: _flash = k; _f = 1.0; row.queue_redraw()

## how the engine that comes will strike: one line under its name, long enough to read while it walks up
func tell(t: String) -> void:
	if is_instance_valid(_tell): _tell.queue_free()
	var l := Kit.label(t, 26, Color("#ffe6c8")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tell = CenterContainer.new(); _tell.mouse_filter = Control.MOUSE_FILTER_IGNORE; _tell.anchor_right = 1.0; _tell.anchor_top = 0.33; _tell.anchor_bottom = 0.33
	_tell.add_child(Kit.on_world(l)); add_child(_tell)
	_tell.modulate.a = 0.0
	var w := _tell.create_tween(); w.tween_property(_tell, "modulate:a", 1.0, 0.35).set_delay(0.5); w.tween_interval(6.5); w.tween_property(_tell, "modulate:a", 0.0, 0.5); w.tween_callback(_tell.queue_free)

func took(c: Array) -> void:
	if c[0] == "mend": return
	cards.visible = true; cards.add_child(Kit.icon(c[3], Color(c[4]), 28))

func _process(dt: float) -> void:
	if M == null or not M.on: return
	if Hud.ready_btn: Hud.ready_btn.visible = false; Hud.auto_btn.visible = false
	if Hud.ahead: Hud.ahead.visible = false
	if Hud.wave_l and not _own: _bar(true)
	if Hud.wave_l: Hud.wave_l.text = "%d / %d" % [mini(M.i + 1, M.ORDER.size()), M.ORDER.size()]
	if int(M.T) != _sec: _sec = int(M.T); clock.text = Kit.fmt_time(M.T); row.queue_redraw()
	if _f > 0.0: _f = maxf(0.0, _f - dt * 1.4); row.queue_redraw()

func result(win: bool) -> void:
	box.visible = false
	if is_instance_valid(_tell): _tell.queue_free()
	var res := UI._results(win, Color("#f3c766") if win else Color("#a08c7c"))
	res.head("m_boss", "Boss Run won" if win else "The run ends", ("All ten engines in %s" % Kit.fmt_time(M.T) if win else "Your castle has fallen" if M.falls < 3 else "Your last heart is gone") + ("  ·  new best" if M.record else ""))
	var c := Control.new(); c.custom_minimum_size = Vector2(10 * 96 - 6, 126); c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash = -1; c.draw.connect(func(): faces(c, 90.0, 10, M.i, false, M.clean))
	for k in M.splits.size():
		var l := Kit.label(Kit.fmt_time(M.splits[k]), 20, Color("#ffd27a")); l.position = Vector2(k * 96, 94); l.size.x = 90; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; c.add_child(l)
	res.add(c)
	var r := M.record_of(M._snap)
	var nums := [["m_boss", M.i, " / %d" % M.ORDER.size(), "engines broken", Color("#ff8a6a")], ["m_rank", r.reach, " / %d" % M.ORDER.size(), "your best", Color("#ffd27a")], ["m_heart", M.hearts_in(M.clean), " / %d" % M.ORDER.size(), "without a fall", Color("#ff6a5a")]]
	res.numbers(nums)
	res.buttons([Kit.btn("Again", "m_restart", M.again, "BtnRed", 24), Kit.btn("Title", "m_quit", M.leave, "", 24)])
