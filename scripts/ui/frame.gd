extends StyleBox
## The frames of the menus, drawn sharp at any size (4K TV or 720p): lacquer lit from above, a gilt edge with cut corners, brass fittings.
##   KsFrame.button(...)  a button's face in one state      KsFrame.menu(...)  the big frame of a menu
## No textures: a few StyleBoxFlat (they smooth their own edges) and coloured quads. It is only drawn again when the control changes.

const DARK := Color(0.045, 0.03, 0.022)
const GILT := Color("#c99a48")
const GILT2 := Color("#ffe2a0")

var top := Color("#3a281e")      # the face, from top ...
var foot := Color("#1b120e")     # ... to bottom
var edge := GILT
var cut := 7.0                   # how much of each corner is cut away
var glow := Color(0, 0, 0, 0)    # light round it (the pointer is on it)
var big := false                 # a menu's frame: double line, corner fittings, a gem on top
var sunk := false                # pressed in
var fittings := false            # small brass corners on an important button
var gemcol := Color("#b8291f")
static var _flat := {}

static func button(t: Color, f: Color, e: Color, g := Color(0, 0, 0, 0), in_ := false, fit := false, pad := Vector4(16, 9, 16, 9)) -> StyleBox:
	var s := new()
	s.top = t; s.foot = f; s.edge = e; s.glow = g; s.sunk = in_; s.fittings = fit
	var d := 1.0 if in_ else 0.0   # the words go down with it
	s.content_margin_left = pad.x; s.content_margin_top = pad.y + d; s.content_margin_right = pad.z; s.content_margin_bottom = pad.w - d
	return s

static func menu(e: Color = GILT, gc := Color("#b8291f"), pad := Vector4(34, 30, 34, 28)) -> StyleBox:
	var s := new()
	s.big = true; s.edge = e; s.cut = 20.0; s.gemcol = gc; s.top = Color("#241711"); s.foot = Color("#0e0907")
	s.content_margin_left = pad.x; s.content_margin_top = pad.y; s.content_margin_right = pad.z; s.content_margin_bottom = pad.w
	return s

## a cut-corner outline or shadow; one box per look is kept and used again
static func _line(ci: RID, r: Rect2, col: Color, w: int, c: float, fill := false, shadow := 0) -> void:
	var k := [col, w, c, fill, shadow]
	var b: StyleBoxFlat = _flat.get(k)
	if b == null:
		b = StyleBoxFlat.new(); b.corner_detail = 1; b.set_corner_radius_all(int(c)); b.anti_aliasing = true
		if shadow: b.bg_color = Color(0, 0, 0, 0); b.draw_center = false; b.shadow_color = col; b.shadow_size = shadow
		elif fill: b.bg_color = col
		else: b.draw_center = false; b.border_color = col; b.set_border_width_all(w)
		if _flat.size() > 200: _flat.clear()
		_flat[k] = b
	b.draw(ci, r)

static func outline(r: Rect2, c: float) -> PackedVector2Array:
	var p := r.position; var e := r.end
	return PackedVector2Array([Vector2(p.x + c, p.y), Vector2(e.x - c, p.y), Vector2(e.x, p.y + c), Vector2(e.x, e.y - c), Vector2(e.x - c, e.y), Vector2(p.x + c, e.y), Vector2(p.x, e.y - c), Vector2(p.x, p.y + c)])

static func _quad(ci: RID, r: Rect2, a: Color, b: Color, c: Color, d: Color) -> void:
	RenderingServer.canvas_item_add_primitive(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, b, c, d]), PackedVector2Array(), RID())

static func _fade(ci: RID, r: Rect2, c: Color, f: float) -> void:
	var n := Color(c, 0.0); f = minf(f, r.size.x * 0.5)
	_quad(ci, Rect2(r.position.x, r.position.y, f, r.size.y), n, c, c, n)
	RenderingServer.canvas_item_add_rect(ci, Rect2(r.position.x + f, r.position.y, r.size.x - 2.0 * f, r.size.y), c)
	_quad(ci, Rect2(r.end.x - f, r.position.y, f, r.size.y), c, n, n, c)

static func gem(ci: RID, c: Vector2, r: float, col: Color, rim := GILT2) -> void:
	for k in [[r + 2.0, DARK], [r + 0.6, rim], [r - 1.0, col]]:
		var q := PackedVector2Array([c + Vector2(0, -k[0]), c + Vector2(k[0], 0), c + Vector2(0, k[0]), c + Vector2(-k[0], 0)])
		RenderingServer.canvas_item_add_polygon(ci, q, PackedColorArray([k[1]]))
	RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([c + Vector2(0, -r + 2.0), c + Vector2(r * 0.4, -r * 0.3), c + Vector2(-r * 0.4, -r * 0.3)]), PackedColorArray([Color(1, 0.9, 0.8, 0.55)]))

func _draw(ci: RID, r: Rect2) -> void:
	if r.size.x < 2.0 * cut or r.size.y < 2.0 * cut: return
	if big: _line(ci, r, Color(0, 0, 0, 0.6), 0, cut, false, 30)
	elif glow.a > 0.0: _line(ci, r, glow, 0, cut, false, 12)
	elif not sunk: _line(ci, Rect2(r.position + Vector2(0, 2), r.size), Color(0, 0, 0, 0.3), 0, cut, false, 4)
	_line(ci, r.grow(1.0), Color(DARK, 0.9), 0, cut + 1.0, true)
	# the face
	var f := r.grow(-1.0); var q := outline(f, cut - 0.6); var cs := PackedColorArray()
	for p in q: cs.append(top.lerp(foot, (p.y - f.position.y) / f.size.y))
	RenderingServer.canvas_item_add_polygon(ci, q, cs)
	var w := Color(1, 0.86, 0.66)
	if big:
		# warm light from above, so a large frame isn't one flat black
		var m := f.get_center().x; var y := f.position.y + 2.0; var h := minf(260.0, f.size.y * 0.5); var a := Color(1, 0.55, 0.28, 0.13); var n := Color(a, 0.0)
		_quad(ci, Rect2(f.position.x + 30, y, m - f.position.x - 30, h), n, a, n, n); _quad(ci, Rect2(m, y, f.end.x - m - 30, h), a, n, n, n)
		_line(ci, r, edge.darkened(0.12), 2, cut)
		_line(ci, r.grow(-7.0), Color(edge, 0.32), 1, cut - 3.0)
		_fade(ci, Rect2(r.position.x + cut, r.position.y, r.size.x - 2.0 * cut, 1.0), Color(GILT2, 0.8), r.size.x * 0.4)
		for sx in [0, 1]:
			for sy in [0, 1]: _corner(ci, Vector2(r.position.x if sx == 0 else r.end.x, r.position.y if sy == 0 else r.end.y), Vector2(1 - 2 * sx, 1 - 2 * sy))
		var t := Vector2(m, r.position.y + 1.0)
		gem(ci, t, 9.0, gemcol)
		for d in [-1.0, 1.0]: gem(ci, t + Vector2(d * 24.0, 0), 4.0, edge)
		return
	if sunk: _quad(ci, Rect2(f.position.x + 2, f.position.y + 1, f.size.x - 4, minf(12.0, f.size.y * 0.4)), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	else:   # the polish: a soft light on the upper half and a bright line under the edge
		var hh := f.size.y * 0.45; var c0 := Color(w, 0.09); var c1 := Color(w, 0.015); var e0 := f.position + Vector2(1, cut); var e1 := Vector2(f.end.x - 1, f.position.y + cut)
		RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([Vector2(e0.x + cut, f.position.y + 1), Vector2(e1.x - cut, f.position.y + 1), e1, Vector2(e1.x, f.position.y + hh), Vector2(e0.x, f.position.y + hh), e0]), PackedColorArray([c0, c0, c0, c1, c1, c0]))
		_fade(ci, Rect2(f.position.x + cut, f.position.y + 1.5, f.size.x - 2 * cut, 1.0), Color(w, 0.30), 24.0)
	_line(ci, r, edge, 2 if fittings or glow.a > 0.0 else 1, cut)
	if fittings:
		for sx in [0, 1]:
			for sy in [0, 1]:
				var c := Vector2(r.position.x if sx == 0 else r.end.x, r.position.y if sy == 0 else r.end.y); var s := Vector2(1 - 2 * sx, 1 - 2 * sy)
				RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([c + Vector2(cut, 1) * s, c + Vector2(cut + 9, 1) * s, c + Vector2(1, cut + 9) * s, c + Vector2(1, cut) * s]), PackedColorArray([edge]))

## a brass fitting over a cut corner: two arms, a plate and a rivet. c = where the uncut corner would be, s = towards the middle
func _corner(ci: RID, c: Vector2, s: Vector2) -> void:
	var k := cut
	var hi := GILT2.lerp(edge, 0.35); var lo := edge.darkened(0.45)
	var pts := [Vector2(k, -1), Vector2(k + 40, -1), Vector2(k + 46, 3), Vector2(k + 40, 7), Vector2(k + 14, 7), Vector2(k + 9, 13), Vector2(13, k + 9), Vector2(7, k + 14), Vector2(7, k + 40), Vector2(3, k + 46), Vector2(-1, k + 40), Vector2(-1, k)]
	var q := PackedVector2Array(); var cs := PackedColorArray(); var sh := PackedVector2Array()
	for p in pts:
		var v: Vector2 = c + (p as Vector2) * s
		q.append(v); sh.append(v + Vector2(0, 2)); cs.append(hi.lerp(lo, clampf((v.y - c.y) * 0.5 / (k + 46.0) + 0.35, 0.0, 1.0)))
	RenderingServer.canvas_item_add_polygon(ci, sh, PackedColorArray([Color(0, 0, 0, 0.45)]))
	RenderingServer.canvas_item_add_polygon(ci, q, cs)
	q.append(q[0]); RenderingServer.canvas_item_add_polyline(ci, q, PackedColorArray([DARK]), 1.2, true)
	var o := c + Vector2(k * 0.5 + 8.0, k * 0.5 + 8.0) * s
	RenderingServer.canvas_item_add_circle(ci, o, 3.4, DARK, true); RenderingServer.canvas_item_add_circle(ci, o, 2.4, GILT2, true)

func _get_draw_rect(r: Rect2) -> Rect2: return r.grow(32.0 if big else 14.0)
