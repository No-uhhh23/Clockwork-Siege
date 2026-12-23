extends VBoxContainer
## One boss's bar at the top of the screen: its name in letters that read from the couch, on a soft dark ribbon, over a framed bar
## with quarter marks; the pale trail shows what the last hits took. Steel above the bar = armour plates, and under it the line
## that says what to do about an iron seal (Hud._update_boss fills both in).

const Kit := preload("res://scripts/ui/kit.gd")
var hp := 1.0
var ghost := 1.0
var plates := 0.0
var first := true
var col := Kit.SHU2
var seal: RichTextLabel
var key := ""
var _bar: Control
var _hold := 0.0

func setup(name_: String, is_first: bool, c: Color, sub := "") -> Control:
	first = is_first; col = c
	add_theme_constant_override("separation", 5 if first else 3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := Kit.label(name_, 26 if first else 19, Color("#ffe9d6"), Kit.serif_b)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Kit.on_world(nm); add_child(nm)
	if sub != "" and first: pass
	_bar = Control.new(); _bar.custom_minimum_size = Vector2(620 if first else 400, 28 if first else 17); _bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.draw.connect(_draw_bar); add_child(_bar)
	seal = Kit.on_world(Kit.rich("", 19, Kit.PAPER)); seal.visible = false; seal.custom_minimum_size.x = 620; add_child(seal)
	return self

func put(h: float, p: float) -> void:
	if h == hp and p == plates: return
	if h < hp: _hold = 0.35
	hp = h; plates = p
	if ghost < hp: ghost = hp
	_bar.queue_redraw()

func step(dt: float) -> void:
	if ghost <= hp: return
	_hold -= dt
	if _hold > 0.0: return
	ghost = maxf(hp, ghost - dt * maxf(0.12, (ghost - hp) * 2.5))
	_bar.queue_redraw()

func _draw_bar() -> void:
	var s := _bar.size; var h := 14.0 if first else 9.0; var y := s.y - h - 4.0
	var r := Rect2(12, y, s.x - 24, h)
	if plates > 0.0:   # armour: a steel strip riveted on top
		var q := Rect2(24, y - 9.0, s.x - 48, 5.0)
		_bar.draw_rect(q.grow(1.5), Color(0.04, 0.03, 0.03, 0.9)); _bar.draw_rect(Rect2(q.position, Vector2(q.size.x * plates, q.size.y)), Color("#cfd8e0"))
		_bar.draw_rect(Rect2(q.position, Vector2(q.size.x * plates, 1.5)), Color("#ffffff"))
	Kit.Paint.bar(_bar, r, hp, ghost, col, 4)
	for x in [r.position.x - 4.0, r.end.x + 4.0]: Kit.Paint.gem(_bar, Vector2(x, y + h / 2), 9.0 if first else 6.0, col.darkened(0.15))
