extends PanelContainer
## The wave's dare (Game.dares) under the top strip: its picture, what to do, how far he is, what it pays. It turns gold when done and leaves after a moment.

@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const STAY := 3.0   # s

var _key := ""
var _t := 0.0
var _i: TextureRect; var _l: Label; var _n: Label; var _p: Label

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_i = Kit.icon("b_towers", Kit.GOLD2, 24); _l = Kit.label("", 18, Kit.PAPER); _n = Kit.label("", 18, Kit.GOLD2); _p = Kit.label("", 16, Color("#ffd27a"))
	var row := Kit.hbox(10, [_i, _l, _n, _p]); row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row); _look(false)

func _look(done: bool) -> void:
	add_theme_stylebox_override("panel", Kit._box(Color(0.28, 0.19, 0.06, 0.88) if done else Color(0.06, 0.04, 0.03, 0.7), Kit.GOLD2 if done else Color(Kit.GOLD, 0.35), 1, 18, Vector4(14, 5, 14, 5)))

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
