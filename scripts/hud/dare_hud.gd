extends PanelContainer
## The wave's dare (Game.dares) under the top strip: its picture, what to do, how far he is, what it pays. It turns gold when done and leaves after a moment.

@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const STAY := 3.0   # s

var _key := ""
var _t := 0.0
var _won := false
var _i: TextureRect; var _l: Label; var _n: Label; var _p: Label

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_i = Kit.icon("b_towers", Kit.GOLD2, 24); _l = Kit.label("", 18, Kit.PAPER); _n = Kit.label("", 18, Kit.GOLD2); _p = Kit.label("", 16, Color("#ffd27a"))
	var row := Kit.hbox(10, [_i, _l, _n, _p]); row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row); _look(false)

func _look(done: bool) -> void:
	_won = done
	var e := StyleBoxEmpty.new(); e.content_margin_left = 14; e.content_margin_right = 14; e.content_margin_top = 5; e.content_margin_bottom = 5
	add_theme_stylebox_override("panel", e); queue_redraw()

## the same soft ribbon as every other line on the picture; gold runs through it once it is done
func _draw() -> void:
	Kit.Paint.plate(self, Rect2(14, 5, size.x - 28, size.y - 10), true)
	if _won: Kit.Paint.strip(self, Rect2(-50, 0, size.x + 100, size.y), Color(1.0, 0.72, 0.25, 0.28), 90, 90)

## room: nothing else is speaking there
func update(dt: float, room: bool) -> void:
	var D: RefCounted = Game.dares
	if D == null or D.id == "": visible = false; _key = ""; return
	_t = _t + dt if D.done else 0.0
	visible = room and _t < STAY
	var k := "%s%d/%d%s%d" % [D.id, D.have, D.need, D.done, D.pay]
	if k == _key or not visible: return
	_key = k
	_i.texture = Kit.tex("m_check" if D.done else D.icon()); _l.text = D.text()
	_n.visible = not D.done and D.need > 1; _n.text = "%d/%d" % [D.have, D.need]
	_p.text = "+%d gold" % D.pay
	_look(D.done)
