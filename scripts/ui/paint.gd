extends RefCounted
## What the HUD is drawn with: the soft dark plate behind text that stands on the 3D view, the framed bars (health, bosses, castle),
## the ribbon of the big announcements. Everything is a handful of coloured quads: no textures, no shaders.

const DARK := Color(0.045, 0.03, 0.022)
const EDGE := Color("#c99a48")
const EDGE2 := Color("#ffe2a0")

static func quad(o: CanvasItem, r: Rect2, tl: Color, tr: Color, br: Color, bl: Color) -> void:
	o.draw_primitive(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([tl, tr, br, bl]), PackedVector2Array())

## a strip of one colour that fades out over l pixels at its left end and r at its right
static func strip(o: CanvasItem, b: Rect2, c: Color, l: float, r: float) -> void:
	var n := Color(c, 0.0); var x0 := b.position.x; var x1 := b.end.x
	quad(o, Rect2(x0, b.position.y, l, b.size.y), n, c, c, n)
	o.draw_rect(Rect2(x0 + l, b.position.y, x1 - x0 - l - r, b.size.y), c)
	quad(o, Rect2(x1 - r, b.position.y, r, b.size.y), c, n, n, c)

static func plate(o: CanvasItem, text: Rect2, centred: bool, a := 0.74) -> void:
	var f := 70.0
	var b := Rect2(text.position.x - (f if centred else 26.0), text.position.y - 5, text.size.x + f + (f if centred else 26.0), text.size.y + 10)
	var l := f if centred else 26.0
	strip(o, b, Color(DARK, a), l, f)
	for y in [b.position.y, b.end.y - 1.0]: strip(o, Rect2(b.position.x, y, b.size.x, 1.0), Color(EDGE, 0.5), l, f)

static func gem(o: CanvasItem, c: Vector2, r: float, col: Color, rim := EDGE2) -> void:
	for k in [[r + 2.0, DARK], [r + 0.6, rim], [r - 1.0, col]]:
		o.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -k[0]), c + Vector2(k[0], 0), c + Vector2(0, k[0]), c + Vector2(-k[0], 0)]), k[1])

## the outline of a bar: its corners are cut
static func _cut(r: Rect2, c: float) -> PackedVector2Array:
	var p := r.position; var e := r.end
	return PackedVector2Array([Vector2(p.x + c, p.y), Vector2(e.x - c, p.y), Vector2(e.x, p.y + c), Vector2(e.x, e.y - c), Vector2(e.x - c, e.y), Vector2(p.x + c, e.y), Vector2(p.x, e.y - c), Vector2(p.x, p.y + c)])

## a framed bar: a gilt edge with cut corners, a dark bed, the pale trail of what was just lost, and a rounded, lit filling
static func bar(o: CanvasItem, r: Rect2, f: float, ghost: float, col: Color, ticks := 0, edge := EDGE) -> void:
	var h := r.size.y; var c := h * 0.3
	o.draw_colored_polygon(_cut(r.grow(3.0), c + 2.0), Color(DARK, 0.85))
	o.draw_colored_polygon(_cut(r.grow(1.5), c + 0.8), edge)
	o.draw_colored_polygon(_cut(r, c), Color("#1a100c"))
	quad(o, Rect2(r.position.x + c, r.position.y, r.size.x - 2 * c, h * 0.4), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	var b := r.grow(-1.0)
	if ghost > f + 0.001: o.draw_colored_polygon(_cut(Rect2(b.position, Vector2(maxf(2.0 * c + 1.0, b.size.x * ghost), b.size.y)), c * 0.8), Color("#fff0d8", 0.85))
	if f > 0.0:
		var w := maxf(2.0 * c + 1.0, b.size.x * minf(f, 1.0))
		var q := _cut(Rect2(b.position, Vector2(w, b.size.y)), c * 0.8)
		var hi := col.lightened(0.14); var lo := col.darkened(0.45); var cs := PackedColorArray()
		for p in q: cs.append(hi.lerp(lo, (p.y - b.position.y) / b.size.y))
		o.draw_polygon(q, cs)
		quad(o, Rect2(b.position.x + c, b.position.y + b.size.y * 0.12, w - 2.0 * c, b.size.y * 0.26), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.02))
		if f < 0.995: o.draw_rect(Rect2(b.position.x + w - 2.0, b.position.y + 1.0, 2.0, b.size.y - 2.0), Color(1, 0.97, 0.88, 0.8))   # the bright edge of what is left
	for i in range(1, ticks): o.draw_rect(Rect2(b.position.x + b.size.x * i / ticks - 0.75, b.position.y, 1.5, b.size.y), Color(0, 0, 0, 0.5))
	o.draw_line(Vector2(r.position.x + c, r.position.y - 1.0), Vector2(r.end.x - c, r.position.y - 1.0), Color(EDGE2, 0.8), 1.0)

## the ribbon behind an announcement: lacquer in the middle that thins out to both sides, gilt lines, a gem at the top and points at the ends
static func ribbon(o: CanvasItem, s: Vector2, col: Color, gemcol: Color) -> void:
	var m := s.x / 2; var f := minf(220.0, s.x * 0.32)
	strip(o, Rect2(0, 0, s.x, s.y), Color(col, 0.86), f, f)
	var lit := Color(1, 0.8, 0.5, 0.1); var no := Color(1, 0.8, 0.5, 0.0)
	quad(o, Rect2(f, 0, m - f, s.y * 0.5), no, lit, no, no); quad(o, Rect2(m, 0, m - f, s.y * 0.5), lit, no, no, no)
	for y in [0.0, s.y - 2.0]: strip(o, Rect2(0, y, s.x, 2.0), EDGE, f, f)
	for y in [6.0, s.y - 7.0]: strip(o, Rect2(f * 0.35, y, s.x - f * 0.7, 1.0), Color(EDGE2, 0.45), f, f)
	for y in [1.0, s.y - 1.0]:
		gem(o, Vector2(m, y), 7.0, gemcol)
		for d in [-1.0, 1.0]: gem(o, Vector2(m + d * 22.0, y), 3.0, EDGE)

## The plate of a text on the 3D view: it lies under its Label or RichTextLabel and follows what that says
class Plate extends Control:
	var of: Control
	static func under(c: Control) -> void:
		var p := Plate.new(); p.of = c; p.show_behind_parent = true; p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(p, false, Node.INTERNAL_MODE_BACK)
		c.draw.connect(p.queue_redraw)
	func _draw() -> void:
		var s := of.size; var w: float; var h: float; var mid: bool; var y := 0.0
		if of is RichTextLabel:
			if of.text == "": return
			w = of.get_content_width(); h = of.get_content_height(); mid = of.text.contains("[center]")
			y = [0.0, (s.y - h) / 2.0, s.y - h, 0.0][of.vertical_alignment]
		else:
			if of.text == "": return
			var q: Vector2 = of.get_minimum_size(); w = q.x; h = q.y; mid = of.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
			y = [0.0, (s.y - h) / 2.0, s.y - h, 0.0][of.vertical_alignment]
		preload("res://scripts/ui/paint.gd").plate(self, Rect2((s.x - w) / 2.0 if mid else 0.0, y, w, h), mid)
