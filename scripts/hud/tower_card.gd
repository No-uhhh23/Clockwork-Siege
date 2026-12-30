extends PanelContainer
## Whose guns these are: bottom right while he is in a tower (or leads its squad). Its symbol, name, tier, upgrades, vow stars; its kills, all and
## this wave's; how far its next form (or star) is; damage, speed and range: the tower's own numbers, the same the U menu shows, without what
## his being there adds. Reads Possess.active. Reached as Hud.tcard. The kill count moves at once, everything else 4 times a second.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
@warning_ignore("shadowed_global_identifier") const Up := preload("res://scripts/ui/up.gd")
const W := 330.0

var _t: Variant = null      # the tower shown
var _look := ""             # what the card was built for
var _n := -1
var _wn := -1
var _left := ""
var _tick := 0.0
var _pop := 0.0             # the count swells at a kill
var _kills: Label
var _wave: Label
var _next: Label
var _bar: ProgressBar
var _vals: Array = []       # the numbers' labels, in up_lines' order

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
	custom_minimum_size.x = W
	add_theme_stylebox_override("panel", Kit._box(Color(0.04, 0.03, 0.02, 0.76), Color(Kit.GOLD, 0.38), 1, 12, Vector4(14, 11, 14, 12)))
	anchor_left = 1; anchor_right = 1; anchor_top = 1; anchor_bottom = 1
	offset_left = -20; offset_right = -20; grow_horizontal = Control.GROW_DIRECTION_BEGIN; grow_vertical = Control.GROW_DIRECTION_BEGIN

func update(dt: float) -> void:
	var t: Variant = Nb.v("Possess", "active")
	var on: bool = t != null and is_instance_valid(t) and t.form and bool(Nb.v("Battle", "active", false))
	visible = on
	if not on: _t = null; _look = ""; return
	var up := -20.0 if not Hud.foot.visible else -164.0   # (leading a squad on foot, his own weapon stands in the corner)
	if up == -20.0 and get_parent_area_size().x - 28.0 - size.x < Hud.poss.od_box.get_rect().end.x: up = -72.0   # (a big Interface size: above the overdrive bar, not on its end)
	if offset_bottom != up: offset_top = up; offset_bottom = up
	_tick -= dt
	var fresh := not is_same(t, _t)
	if fresh or _tick <= 0.0:
		_tick = 0.25; _t = t
		var L: Array = UI.tw.up_lines(t)
		var k := "%s:%s:%d:%d:%d:%s:%d" % [t.form, t.vow, t.level, t.enh, t.stars, t.god_on, L.size()]
		if fresh or k != _look: _look = k; _build(t, L)
		for i in L.size(): if _vals[i].text != L[i][2]: _vals[i].text = L[i][2]
		var nx := _next_txt(t)
		if nx != _left: _left = nx; _next.text = nx
		var p: float = 1.0 if t.can_upgrade() else t.prog_pct()
		if absf(_bar.value - p) > 0.002: _bar.value = p
	if _n != t.kills:
		if _n >= 0: _pop = 1.0
		_n = t.kills; _kills.text = Kit.fmt(_n)
	if _wn != t.wave_kills: _wn = t.wave_kills; _wave.text = "%s this wave" % Kit.fmt(_wn) if _wn > 0 else ""
	if _pop > 0.0:
		_pop = maxf(0.0, _pop - dt * 5.0)
		_kills.pivot_offset = Vector2(0, _kills.size.y * 0.5); _kills.scale = Vector2.ONE * (1.0 + 0.14 * _pop)

static func _next_txt(t: Variant) -> String:
	if t.can_upgrade(): return "Ready"
	if t.level >= 4: return "%d%%" % roundi(t.prog_pct() * 100)
	return "%s more" % Kit.fmt(t.kills_left())

func _build(t: Variant, L: Array) -> void:
	Kit.clear(self)
	var T: Dictionary = KsData.entry("towers", t.form)
	var col := Color(UI.tw.br_col(t.form))
	# who it is
	var nm := Up.text(Kit.vow_name(UI.tw.tname(t)), 22, Kit.PAPER, true)
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; nm.custom_minimum_size.x = W - 28 - 56 - 12; nm.add_theme_constant_override("line_spacing", -4)
	var stars := " " + "★".repeat(mini(5, t.stars)) + ("+%d" % (t.stars - 5) if t.stars > 5 else "") if t.stars > 0 else ""
	var sub := Kit.hbox(10, [Up.text("◆".repeat(t.level) + "◇".repeat(4 - t.level) + stars, 17, Kit.GOLD2 if t.level >= 4 else col), Up.text("Level +%d" % t.enh, 18, Kit.GOLD2 if t.enh > 0 else Kit.DIM)])
	if t.god_on: sub.add_child(Up.text("TITAN", 18, Kit.GOLD2, true))
	var hv := Kit.vbox(0, [nm, sub]); hv.alignment = BoxContainer.ALIGNMENT_CENTER
	var em := Up.emblem("s_" + str(t.vow) if t.vow else "s_" + str(t.form) if int(T.tier) > 1 else UI.tw.BRANCH_ICO[T.br], col, 56)
	em.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# what it has done
	_kills = Up.text("", 26, Kit.PAPER, true); _wave = Up.text("", 18, Kit.DIM); _n = -1; _wn = -1
	_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var kr := Kit.hbox(8, [Kit.icon("t_kill", Kit.GOLD2, 26), _kills, Up.text("kills", 18, Kit.DIM), _wave])
	# how far to the next
	var what := Up.text("Next star" if t.level >= 4 else "Its vow" if t.level == 3 else "Next form", 18, Kit.DIM); what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left = _next_txt(t); _next = Up.text(_left, 18, Kit.GOLD2)
	_bar = Kit.pbar(1.0 if t.can_upgrade() else t.prog_pct(), Kit.GOLD2, 6)
	# what it does
	var st := Kit.hbox(10); _vals = []
	for s in L:
		var v := Up.text(s[2], 18, Kit.PAPER, true); _vals.append(v)
		var c := Kit.hbox(5, [Kit.icon(s[0], Kit.DIM, 20), v]); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		st.add_child(c)
	# far from the fighting keys, small and dim: begin it again (UI.tw.restart_ask asks first)
	var again := Kit.hbox(8, [Up.text("Restart", 17, Kit.DIM), Kit.key_cap("Backspace", 24)]); again.alignment = BoxContainer.ALIGNMENT_END; again.modulate.a = 0.75
	add_child(Kit.vbox(7, [Kit.hbox(12, [em, hv]), kr, Kit.vbox(3, [Kit.hbox(8, [what, _next]), _bar]), st, again]))
	Up._no_mouse(self)
	reset_size()
