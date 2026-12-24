extends Control
## A trial on the screen (KsTrial): under the radar its weapon, name and rule, the six waves as beads and the clock; and the end of it.

@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

var M: KsTrial
var box: PanelContainer
var clock: Label
var beads: Control
var _sec := -1
var _n := -1

func setup(m: KsTrial) -> void: M = m

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; process_priority = 200
	var q: Array = M.of(M.realm)
	box = Kit.panel(0, "Strip"); box.anchor_left = 1.0; box.anchor_right = 1.0; box.offset_right = -16; box.offset_top = 272; box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	clock = Kit.label("0:00", 30, Kit.PAPER, Kit.serif_b)
	var b := Kit.label("best %s" % Kit.fmt_time(M.best.time) if M.best.time > 0.0 else "", 18, Color("#ffd27a")); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var line := Kit.label(q[1], 17, Color("#e6d6b8")); line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; line.custom_minimum_size.x = 236
	beads = Control.new(); beads.custom_minimum_size = Vector2(236, 18); beads.mouse_filter = Control.MOUSE_FILTER_IGNORE; beads.draw.connect(_beads)
	box.add_child(Kit.vbox(6, [Kit.hbox(10, [clock, b]), Kit.label(q[0], 21, Kit.GOLD2), line, beads])); add_child(box)
	Hud.banner("", q[0], q[1])

func _beads() -> void:
	for k in M.WAVES:
		var c := Vector2(10 + k * 43.0, 9); var now := k == M.n - 1 and Battle.state == "wave"
		if k: beads.draw_line(c - Vector2(34, 0), c - Vector2(9, 0), Color(Kit.GOLD, 0.35), 2.0)
		beads.draw_circle(c, 8.0, Color("#120b08"), true, -1.0, true)
		beads.draw_circle(c, 6.0, Color("#ffc95a") if k < M.n - int(now) else Color("#ff6a4a") if now else Color("#5d5146"), true, -1.0, true)

func _process(_dt: float) -> void:
	if M == null or not M.on: return
	if Hud.ahead: Hud.ahead.visible = Hud.ahead.visible and Battle.state == "between"
	if Hud.wave_l: Hud.wave_l.text = "%d / %d" % [clampi(M.n + int(Battle.state == "between"), 1, M.WAVES), M.WAVES]
	if int(M.T) != _sec: _sec = int(M.T); clock.text = Kit.fmt_time(M.T)
	var k := M.n * 2 + int(Battle.state == "wave")
	if k != _n: _n = k; beads.queue_redraw()

func result(win: bool) -> void:
	box.visible = false
	var q: Array = M.of(M.realm); var res := UI._results(win, Color("#f3c766") if win else Color("#a08c7c"))
	res.head(M.lent(M.realm).ico, q[0], ("Won in %s" % Kit.fmt_time(M.T) + ("  ·  new best" if M.record and M.best.won else "")) if win else "You fell" if M.falls >= M.lives() else "The castle has fallen")
	var nums := [["m_wave", mini(M.n, M.WAVES), " / %d" % M.WAVES, "waves", Color("#ffd27a")], ["m_castle", int(round(100.0 * Battle.gate / maxf(1.0, Battle.gate_max))), "%", "castle", Color("#7fd08a")]]
	if M.paid: nums.append(["a_weaponup", M.paid, "", "Weapon Upgrade%s" % ("s" if M.paid > 1 else ""), Color("#7fe8ff")])
	res.numbers(nums)
	res.buttons([Kit.btn("Again", "m_restart", M.again, "" if win else "BtnRed", 24), Kit.btn("Map", "m_camp", func(): M.leave(); UI.campaign(), "BtnRed" if win else "", 24)])
