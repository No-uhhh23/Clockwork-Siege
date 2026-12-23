extends RefCounted
## The one look of every menu where something is upgraded (tower panel, cards, castle menu, Castle Upgrades, Gear, Weapons, Forge).
## A player deciding on an upgrade asks four things, always answered in the same places:
##   what is it      a tinted symbol and a name, on the left
##   what changes    `diff`: the number now, a small arrow, the number after (gold; red when it goes down)
##   what it costs   the button on the right (`buy`): gold when it can be bought, dark with "40 more" and a filling line when not
##   what comes next a dim line underneath (`next_bar`)
## Text is 16 px at 1080p or more: the game is played on a TV across the room.

@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

const GOOD := Color("#ffd27a")
const WORSE := Color("#ff8a7a")
const COIN := Color("#ffd27a")
const SHORT := Color("#c9a58a")

## a framed block of a menu; hot = the thing worth doing now (lit edge), col = its colour
static func box(kids: Array, col: Color = Kit.GOLD, hot := false, pad := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit._box(Color(col.darkened(0.82), 0.75) if hot else Color(1, 1, 1, 0.035), Color(col, 0.85 if hot else 0.22), 2 if hot else 1, 10, Vector4(pad, pad - 3, pad, pad - 3)))
	var v := Kit.vbox(8, kids)
	p.add_child(v)
	return p

## a symbol on a tinted tile
static func emblem(ico: String, col: Color, px := 60) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit._box(Color(col.darkened(0.78), 0.9), Color(col, 0.45), 1, 10, Vector4(6, 6, 6, 6)))
	var ic := Kit.icon(ico, col.lightened(0.3) if col.get_luminance() < 0.25 else col, px - 12)
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.add_child(ic)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func text(t: String, size := 17, col: Variant = Kit.PAPER, bold := false) -> Label:
	return Kit.label(t, size, col, Kit.serif_b if bold else null)

## a label that takes the room there is and wraps
static func para(t: String, size := 17, col: Variant = Kit.DIM, min_w := 60) -> Label:
	var l := Kit.label(t, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = min_w
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## a small arrow head between "now" and "after"
static func arrow(col: Color = Kit.DIM) -> TextureRect:
	return Kit.icon("m_play", col, 12)

## one number that an upgrade changes: [icon] Damage  35 > 38. nxt "" or the same = it stays, shown plain. up: is the change good
static func diff(ico: String, name: String, now: String, nxt := "", up := true, size := 18, name_w := 0) -> HBoxContainer:
	var h := Kit.hbox(8)
	if ico != "": h.add_child(Kit.icon(ico, Kit.DIM, size + 3))
	var l := text(name, size - 1, Kit.DIM); l.custom_minimum_size.x = name_w
	h.add_child(l)
	if now != "": h.add_child(text(now, size, Kit.PAPER))
	if nxt != "" and nxt != now:
		if now != "": h.add_child(arrow())
		h.add_child(text(nxt, size, GOOD if up else WORSE, true))
	return h

## the buy button. have / cost decide its look; short_txt replaces the "40 more" line (for upgrades paid with something else)
static func buy(verb: String, cost: float, have: float, cb: Callable, key := "", w := 0, coin := "c_purse", coin_col: Color = COIN, size := 19) -> Button:
	var can := have >= cost
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL if key == "" else Control.FOCUS_NONE
	if can: b.theme_type_variation = "BtnGold"
	var fg := Color("#2a1a06") if can else SHORT
	var h := Kit.hbox(8); h.alignment = BoxContainer.ALIGNMENT_CENTER
	if verb != "": h.add_child(text(verb, size, fg, true))
	if cost > 0:
		h.add_child(Kit.icon(coin, fg if can else Color(coin_col, 0.7), 20))
		h.add_child(text(Kit.fmt(cost), size + 1, fg, true))
	if key != "": h.add_child(Kit.key_cap(key, 30))
	for c in h.get_children(): if c is Label: c.remove_theme_color_override("font_shadow_color"); if can: c.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	var v := Kit.vbox(3, [h]); v.alignment = BoxContainer.ALIGNMENT_CENTER
	if not can:
		var m := text("%s more" % Kit.fmt(ceilf(cost - have)), 16, SHORT); m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(m)
		v.add_child(Kit.pbar(have / maxf(1.0, cost), COIN, 3))
	fill(b, v, w)
	b.pressed.connect(func(): Kit.click(cb))
	return b

## puts a layout inside a button; the button is as big as it needs
static func fill(b: Button, c: Control, w := 0, pad := Vector2(16, 9)) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = pad.x; c.offset_right = -pad.x; c.offset_top = pad.y; c.offset_bottom = -pad.y
	_no_mouse(c)
	b.add_child(c)
	var fit := func(): b.custom_minimum_size = Vector2(maxf(w, c.get_combined_minimum_size().x + pad.x * 2), maxf(54, c.get_combined_minimum_size().y + pad.y * 2))
	c.minimum_size_changed.connect(fit)
	fit.call()

static func _no_mouse(n: Node) -> void:
	if n is Control: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in n.get_children(): _no_mouse(k)

## a plain wide button with an icon, a word and its key
static func act(ico: String, name: String, cb: Callable, key := "", col: Color = Kit.GOLD2, on := false) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", Kit.Frame.button(col.darkened(0.62) if on else Color("#33241b"), col.darkened(0.82) if on else Color("#18100c"), Color(col, 0.9 if on else 0.5)))
	b.add_theme_stylebox_override("hover", Kit.Frame.button(col.darkened(0.5), col.darkened(0.76), col, Color(col, 0.35)))
	b.add_theme_stylebox_override("pressed", Kit.Frame.button(col.darkened(0.85), col.darkened(0.7), col, Color(0, 0, 0, 0), true))
	var h := Kit.hbox(8); h.alignment = BoxContainer.ALIGNMENT_CENTER
	if ico != "": h.add_child(Kit.icon(ico, col, 24))
	if name != "": h.add_child(text(name, 17, Kit.PAPER))
	if key != "": h.add_child(Kit.key_cap(key, 28))
	fill(b, h, 0, Vector2(10, 6))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 46
	b.pressed.connect(func(): Kit.click(cb))
	return b

## progress towards something that comes by itself: a line of text, what it will be, a bar
static func next_bar(ico: String, what: String, right: String, pct: float, col: Color = Kit.GOLD2, extra: Control = null, size := 17) -> VBoxContainer:
	var h := Kit.hbox(8, [Kit.icon(ico, col, size + 4), para(what, size, Kit.PAPER)])
	if extra: h.add_child(extra)
	if right != "": h.add_child(text(right, size - 1, Kit.DIM))
	return Kit.vbox(5, [h, Kit.pbar(pct, col, 7)])

## what is in the purse, at the top right of a menu
static func purse(amount: float, ico := "c_purse", col: Color = COIN, what := "gold") -> HBoxContainer:
	var h := Kit.hbox(8, [Kit.icon(ico, col, 28), text(Kit.fmt(amount), 26, col, true), text(what, 17, Kit.DIM)])
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return h

## a menu's title line: symbol, name, one line on what this menu is for, the purse
static func title(ico: String, name: String, sub: String, right: Control = null) -> HBoxContainer:
	var v := Kit.vbox(0, [text(name, 30, Kit.PAPER, true)])
	if sub != "": v.add_child(text(sub, 17, Kit.DIM))
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := Kit.hbox(14, [Kit.icon(ico, Kit.GOLD2, 46), v])
	if right: h.add_child(right)
	return h

## "+15% castle health" and "+20% castle health" as one line of BBCode: +15% > +20% castle health
static func merge(a: String, b: String) -> String:
	var A := a.split(" "); var B := b.split(" ")
	if a == "" or A.size() != B.size(): return "[color=#ffd27a]%s[/color]" % b
	var out := PackedStringArray()
	for i in A.size():
		out.append(A[i] if A[i] == B[i] else "[color=#efe4cc]%s[/color] [ico=m_play col=#8d8374] [color=#ffd27a][b]%s[/b][/color]" % [A[i], B[i]])
	return " ".join(out)
