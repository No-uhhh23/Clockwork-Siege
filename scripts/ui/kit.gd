class_name Kit
## Small builders for the Clockwork Siege UI (Godot Controls) and the one Theme. V6.2's look: dark lacquer panels, gold
## edges, paper text, the "Clockwork Serif" (Palatino metrics) for names, icons over words. Every icon is V6.2's own SVG
## (assets/ui/icons/<id>.svg, white: tint with col).

const INK := Color("#0c0a09"); const LAC := Color("#16110f"); const LAC2 := Color("#221915")
const PANEL := Color(17 / 255.0, 12 / 255.0, 10 / 255.0, 0.92)
const GOLD := Color("#d7b05a"); const GOLD2 := Color("#f3d68e"); const GOLD3 := Color("#8a6a2c")
const SHU := Color("#b8291f"); const SHU2 := Color("#e2493a"); const PAPER := Color("#efe4cc"); const DIM := Color("#bdb19b")
const Paint := preload("res://scripts/ui/paint.gd")
const Frame := preload("res://scripts/ui/frame.gd")
const JADE := Color("#53dcb8"); const SPIRIT := Color("#74d9ff"); const BAD := Color("#ff5a4a")

static var theme: Theme
static var serif: Font
static var serif_b: Font
static var jp: Font
static var _ico := {}

## a vow's name without "Vow of": "A Hundred Barrels", "Iron Rain"
static func vow_name(s: String) -> String:
	s = s.replace("Vow of the ", "").replace("Vow of ", "")
	return "A" + s.substr(1) if s.begins_with("a ") else s

static func _font(path: String) -> Font:
	var f: FontFile = load(path)
	var sys := SystemFont.new()   # Japanese flourishes come from the system's Mincho / Noto CJK
	sys.font_names = PackedStringArray(["Yu Mincho", "Hiragino Mincho ProN", "Noto Serif CJK JP", "Noto Sans CJK JP", "MS Mincho", "Droid Sans Fallback"])
	f.fallbacks = [sys]
	return f

static func _box(bg: Color, border: Color, bw := 1, r := 6, pad := Vector4(14, 8, 14, 8)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border
	s.set_border_width_all(bw); s.set_corner_radius_all(r)
	s.content_margin_left = pad.x; s.content_margin_top = pad.y; s.content_margin_right = pad.z; s.content_margin_bottom = pad.w
	s.anti_aliasing = true
	return s

static func make_theme() -> Theme:
	if theme: return theme
	serif = _font("res://assets/ui/fonts/clockwork_serif_normal_400.woff")
	serif_b = _font("res://assets/ui/fonts/clockwork_serif_normal_700.woff")
	jp = SystemFont.new()
	jp.font_names = PackedStringArray(["Yu Mincho", "Hiragino Mincho ProN", "Noto Serif CJK JP", "Noto Sans CJK JP", "MS Mincho", "Droid Sans Fallback"])
	var t := Theme.new()
	t.default_font = serif
	t.default_font_size = 17
	t.set_color("font_color", "Label", PAPER)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.6))
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_color("default_color", "RichTextLabel", PAPER)
	t.set_font("bold_font", "RichTextLabel", serif_b)
	# buttons: lacquer, gold edge; hover warms; .red / .gold variations
	# (each state is seen at a glance from the couch: lit from above, a bright rim and a glow under the pointer, sunk when pressed)
	var n := Frame.button(Color("#38271d"), Color("#1a110d"), Color(GOLD, 0.6))
	var h := Frame.button(Color("#5c4030"), Color("#2e1e15"), GOLD2, Color(GOLD, 0.35))
	var p := Frame.button(Color("#1a110d"), Color("#2a1c14"), GOLD2, Color(0, 0, 0, 0), true)
	var d := Frame.button(Color("#1d1512"), Color("#15100d"), Color(GOLD, 0.18))
	for st in [["normal", n], ["hover", h], ["pressed", p], ["disabled", d], ["focus", _focus()]]:
		t.set_stylebox(st[0], "Button", st[1])
	t.set_color("font_color", "Button", Color("#e8dcc2")); t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(DIM, 0.6)); t.set_color("icon_normal_color", "Button", GOLD2)
	t.set_constant("h_separation", "Button", 10)
	_variant(t, "BtnRed", Color("#7a1a13"), Color("#e0705f"), Color("#b82a1f"), Color("#fff1e6"))
	_variant(t, "BtnGold", Color("#d8a43a"), Color("#fff1c0"), Color("#ffe7a0"), Color("#2a1a06"))
	_variant(t, "BtnSpirit", Color("#0f2a39"), SPIRIT, Color("#123447"), Color("#dff6ff"))
	t.set_stylebox("panel", "PanelContainer", _box(PANEL, Color(GOLD, 0.35), 1, 10, Vector4(24, 20, 24, 20)))
	t.set_type_variation("Chip", "PanelContainer")
	t.set_stylebox("panel", "Chip", _box(Color(1, 1, 1, 0.035), Color(GOLD, 0.25), 1, 8, Vector4(10, 7, 12, 7)))
	t.set_type_variation("Strip", "PanelContainer")
	t.set_stylebox("panel", "Strip", _box(Color(10 / 255.0, 7 / 255.0, 6 / 255.0, 0.78), Color(GOLD, 0.3), 1, 18, Vector4(14, 6, 14, 6)))
	# progress bar: dark track, gold fill
	t.set_stylebox("background", "ProgressBar", _box(Color(0, 0, 0, 0.5), Color(GOLD, 0.3), 1, 3, Vector4.ZERO))
	t.set_stylebox("fill", "ProgressBar", _box(GOLD, Color(0, 0, 0, 0), 0, 3, Vector4.ZERO))
	t.set_constant("separation", "VBoxContainer", 10); t.set_constant("separation", "HBoxContainer", 10)
	# sliders / checks / option buttons
	t.set_stylebox("slider", "HSlider", _box(Color(0, 0, 0, 0.5), Color(GOLD, 0.35), 1, 3, Vector4(0, 3, 0, 3)))
	t.set_stylebox("grabber_area", "HSlider", _box(Color(GOLD, 0.8), Color(0, 0, 0, 0), 0, 3, Vector4(0, 3, 0, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(GOLD2, Color(0, 0, 0, 0), 0, 3, Vector4(0, 3, 0, 3)))
	t.set_stylebox("normal", "OptionButton", n.duplicate()); t.set_stylebox("hover", "OptionButton", h.duplicate())
	t.set_stylebox("pressed", "OptionButton", p.duplicate()); t.set_stylebox("focus", "OptionButton", _focus())
	t.set_font_size("font_size", "OptionButton", 16)
	t.set_stylebox("panel", "PopupMenu", _box(Color("#16110f"), Color(GOLD, 0.5), 1, 6, Vector4(6, 6, 6, 6)))
	t.set_color("font_color", "PopupMenu", PAPER); t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_stylebox("hover", "PopupMenu", _box(Color("#3d2a20"), Color(0, 0, 0, 0), 0, 4))
	t.set_color("font_color", "CheckButton", PAPER)
	for q in [["checked", "switch_on"], ["unchecked", "switch_off"], ["checked_disabled", "switch_on_dim"], ["unchecked_disabled", "switch_off_dim"]]:
		t.set_icon(q[0], "CheckButton", load("res://assets/ui/hud/%s.svg" % q[1]))
	t.set_stylebox("normal", "TextEdit", _box(Color("#120c0a"), Color(GOLD, 0.4), 1, 6))
	t.set_color("font_color", "TextEdit", PAPER); t.set_font("font", "TextEdit", serif)
	t.set_stylebox("panel", "TooltipPanel", _box(Color("#16110f"), Color(GOLD, 0.6), 1, 6, Vector4(10, 6, 10, 6)))
	t.set_color("font_color", "TooltipLabel", PAPER)
	var sb := _box(Color(GOLD, 0.35), Color(0, 0, 0, 0), 0, 4, Vector4.ZERO)
	t.set_stylebox("grabber", "VScrollBar", sb); t.set_stylebox("grabber_highlight", "VScrollBar", sb)
	t.set_stylebox("scroll", "VScrollBar", _box(Color(0, 0, 0, 0.25), Color(0, 0, 0, 0), 0, 4, Vector4(4, 0, 4, 0)))
	theme = t
	return t

static func _variant(t: Theme, name: String, bg: Color, edge: Color, hov: Color, fc: Color) -> void:
	t.set_type_variation(name, "Button")
	t.set_stylebox("normal", name, Frame.button(bg.lightened(0.10), bg.darkened(0.30), edge, Color(0, 0, 0, 0), false, true))
	t.set_stylebox("hover", name, Frame.button(hov.lightened(0.12), hov.darkened(0.22), edge.lightened(0.35), Color(edge, 0.45), false, true))
	t.set_stylebox("pressed", name, Frame.button(bg.darkened(0.42), bg.darkened(0.12), edge, Color(0, 0, 0, 0), true, true))
	t.set_color("font_color", name, fc); t.set_color("font_hover_color", name, fc); t.set_color("icon_normal_color", name, fc)

## where the keyboard or gamepad is: a bright line round the button
static func _focus() -> StyleBox:
	var f := _box(Color(0, 0, 0, 0), Color(GOLD2, 0.85), 2, 7); f.corner_detail = 1; f.expand_margin_left = 3; f.expand_margin_right = 3; f.expand_margin_top = 3; f.expand_margin_bottom = 3
	return f

# ---------------- builders ----------------
## Small text is a size or two bigger than V6.2's: it was drawn for a monitor at arm's length, and the game is also played on a TV
## across the room (11 -> 14, 13 -> 15, 15 -> 16; 17 and up unchanged). Every builder below goes through it.
## Its letters are drawn ahead of time (KsGlyphs).
static func fs(size: int) -> int:
	if size < 17: size = maxi(14, size + (2 if size < 14 else 1))
	KsGlyphs.need(size)
	return size

## Text that stands straight on the 3D view (no panel behind it) gets a soft dark plate, so it reads on bright grass and snow.
## (An outline did that before: it ate into the thin strokes and left the letters looking hollow.) plate = false: it already lies on one.
static func on_world(c: Control, plate := true) -> Control:
	c.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	c.add_theme_constant_override("shadow_offset_x", 0); c.add_theme_constant_override("shadow_offset_y", 2)
	if plate: c.clip_contents = false; Paint.Plate.under(c)
	return c

## unit and tower ids the data uses as an icon, that V6.2 had no picture for (it drew a plain orb)
const ICO_AS := {"kaen": "a_fire", "raiden": "a_shock", "raijin": "a_thunder", "nagae": "a_javelin", "yari": "a_javelin", "ozutsu": "w_cannon",
	"teppo": "a_matchlock", "bushi": "a_katana", "shinobi": "a_shuriken"}

static func tex(id: String) -> Texture2D:
	var t := svg(ICO_AS.get(id, id))
	return t if t else svg("orb")   # V6.2 ICO: an unknown id draws its orb

## the picture of that name or null, kept: text that names one ([ico=id]) then doesn't read it from disk each time it is built
static func svg(id: String) -> Texture2D:
	if not _ico.has(id):
		var p := "res://assets/ui/icons/%s.svg" % id
		_ico[id] = load(p) if ResourceLoader.exists(p) else null
	return _ico[id]

## KsWarm hands over the pictures it has read
static func keep(dir: String, id: String, t: Texture2D) -> void:
	if dir.ends_with("keys/"): _keys[id] = t
	else: _ico[id] = t

static func icon(id: String, col: Variant = GOLD2, px := 26) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.modulate = Color(col) if col is String else col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## text a player typed, safe inside rich text
static func plain(t: String) -> String: return t.replace("[", "[lb]")

static func label(text: String, size := 17, col: Variant = PAPER, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", Color(col) if col is String else col)
	if font: l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## BBCode text with V6.2's markup helpers: [key]Q[/key] draws a key cap (or a mouse with its button lit), [ico=id] an inline icon
static func rich(bb: String, size := 15, col: Variant = PAPER, fit := true) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = fit
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.add_theme_font_size_override("normal_font_size", fs(size))
	r.add_theme_font_size_override("bold_font_size", fs(size))
	r.add_theme_color_override("default_color", Color(col) if col is String else col)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # the key caps shrink cleanly
	r.text = markup(bb, size)
	return r

## Key caps: assets/ui/keys/<id>.svg, made by tools/icons/key_caps.py. A cap is KEY_K times as tall as the text it stands in: read
## from across the room, the key is the part that has to be found first.
const KEY_K := 1.75
static var _keys := {}
static func key_id(k: String) -> String:
	return {"↑": "up", "↓": "down", "←": "left", "→": "right", "`": "backquote", "1–0": "1-0"}.get(k, k.to_lower())
static func key_tex(k: String) -> Texture2D:
	var id := key_id(k)
	if not _keys.has(id):
		var p := "res://assets/ui/keys/%s.svg" % id
		_keys[id] = load(p) if ResourceLoader.exists(p) else null
	return _keys[id]

## the caps for "F", "WASD" or "Space F" as BBCode, for text of the given (final) size
static func _caps(k: String, size: int) -> String:
	var out := PackedStringArray()
	for one in ("W A S D" if k == "WASD" else k).split(" ", false):
		var t := key_tex(one)
		if t == null: out.append("[bgcolor=#3a2a1e][color=#ffe7a8] %s [/color][/bgcolor]" % one); continue
		var h := roundi(size * KEY_K * (1.15 if key_id(one) in ["lmb", "rmb", "wheel", "mouse"] else 1.0))   # a mouse is narrower than a key
		out.append("[img width=%d height=%d]%s[/img]" % [roundi(h * t.get_width() / float(t.get_height())), h, t.resource_path])
	return ("" if k == "WASD" else " ").join(out)

## a key cap as a control of its own
static func key_cap(k: String, h := 30) -> TextureRect:
	var r := TextureRect.new()
	var t := key_tex(k)
	r.texture = t; r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = Vector2(h * (t.get_width() / float(t.get_height()) if t else 1.0), h)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## a key cap after a button's text; the button grows to hold it
static func key_on(b: Button, k: String) -> void:
	var fsz := b.get_theme_font_size("font_size")
	var c := key_cap(k, roundi(fsz * KEY_K))
	var sb: StyleBox = theme.get_stylebox("normal", b.theme_type_variation if b.theme_type_variation != &"" else &"Button") if theme else null
	var x := (sb.get_margin(SIDE_LEFT) if sb else 4.0) + serif.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
	if b.icon: x += b.get_theme_constant("icon_max_width") + 10
	var w := c.custom_minimum_size.x
	c.anchor_top = 0.5; c.anchor_bottom = 0.5
	c.offset_left = x + 10; c.offset_right = x + 10 + w; c.offset_top = -c.custom_minimum_size.y / 2; c.offset_bottom = -c.offset_top
	b.add_child(c)
	b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, x + 10 + w + (80 if b is CheckButton else 14))
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, c.custom_minimum_size.y + 8)

static var _re_key := RegEx.create_from_string("\\[key\\](.*?)\\[/key\\]")
static var _re_ico := RegEx.create_from_string("\\[ico=([a-z_0-9]+)(?: col=(#[0-9a-fA-F]+))?\\]")   # [ico=id] or [ico=id col=#ffb35a]
static func markup(bb: String, size := 15) -> String:
	if not bb.contains("["): return bb
	size = fs(size)
	for m in _re_key.search_all(bb): bb = bb.replace(m.get_string(), _caps(m.get_string(1), size))
	for m in _re_ico.search_all(bb):
		var col := m.get_string(2)
		var id := m.get_string(1)
		if svg(id) == null: id = "orb"   # V6.2 ICO(id): an id with no picture (most tower forms) draws the orb
		bb = bb.replace(m.get_string(), ("[img width=%d height=%d color=%s]res://assets/ui/icons/%s.svg[/img]" % [size + 4, size + 4, col, id]) if col != "" else "[img=%dx%d]res://assets/ui/icons/%s.svg[/img]" % [size + 4, size + 4, id])
	return bb

## (a text that ends in a key, "Weapons  [I]", gets that key's cap)
static func btn(text: String, ico := "", cb: Callable = Callable(), variant := "", size := 17) -> Button:
	var b := Button.new()
	var key := ""
	if text.ends_with("]") and text.contains(" ["):
		key = text.get_slice(" [", text.get_slice_count(" [") - 1).trim_suffix("]"); text = text.left(text.rfind(" [")).strip_edges()
	b.text = text
	if ico != "": b.icon = tex(ico); b.expand_icon = false; b.add_theme_constant_override("icon_max_width", size + 7)
	if variant != "": b.theme_type_variation = variant
	b.add_theme_font_size_override("font_size", fs(size))
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER if ico == "" and key == "" else HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	if cb.is_valid(): b.pressed.connect(func(): click(cb))
	if key != "": key_on(b, key)
	return b

## V6.2's buttons each chose their own sound: "ui" for a plain click, "deny" when refused, "confirm" / "vowOpen"... for the big
## ones. A Kit button runs its action first and only clicks "ui" when the action made no sound of its own (no double sounds).
static func click(cb: Callable) -> void:
	var S := Nb.node("Sfx")
	var n0: int = int(S.get("n_played")) if S and S.get("n_played") != null else -1
	cb.call()
	if n0 < 0 or int(S.get("n_played")) == n0: Nb.sfx("ui")

## V6.2 jpNum: 1..99 in kanji numerals (十二, 三十五), for small Japanese flourishes; 100+ stays Arabic
static func jp_num(n: int) -> String:
	var d := "〇一二三四五六七八九"
	if n <= 10: return "十" if n == 10 else d[maxi(0, n)]
	if n < 20: return "十" + d[n - 10]
	if n < 100: return d[n / 10] + "十" + (d[n % 10] if n % 10 else "")
	return str(n)

static func vbox(sep := 10, kids: Array = []) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	for k in kids: if k: v.add_child(k)
	return v

static func hbox(sep := 10, kids: Array = []) -> HBoxContainer:
	var v := HBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	for k in kids: if k: v.add_child(k)
	return v

static func pbar(pct: float, col: Color = GOLD, h := 6, w := 0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = 1.0; b.step = 0.0; b.value = clampf(pct, 0, 1)
	b.custom_minimum_size = Vector2(w, h)
	var f := _box(col.darkened(0.12), col.lightened(0.3), 0, 3, Vector4.ZERO)   # lit from above, on a dark bed
	f.border_width_top = maxi(1, h / 2); f.border_blend = true
	b.add_theme_stylebox_override("fill", f)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

## a copy of a panel's own box, to recolour. (get_theme_stylebox before the panel is on screen gives Godot's plain grey box instead)
static func sbox(p: PanelContainer) -> StyleBoxFlat:
	return theme.get_stylebox("panel", p.theme_type_variation if p.theme_type_variation != &"" else &"PanelContainer").duplicate()

static func panel(min_w := 0, variant := "") -> PanelContainer:
	var p := PanelContainer.new()
	if variant != "": p.theme_type_variation = variant
	p.custom_minimum_size.x = min_w
	return p

## V6.2's chip: an icon, a big value and a small caption (result screens, campaign head)
static func chip(ico: String, big: String, small: String, col: Variant = GOLD2, extra: Control = null) -> PanelContainer:
	var p := panel(0, "Chip")
	var c: Color = Color(col) if col is String else col
	var bl := rich("[b]%s[/b]" % big, 18, PAPER)
	bl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var t := vbox(0, [bl, label(small, 12, DIM)])
	if extra: t.add_child(extra)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(hbox(10, [icon(ico, c, 30), t]))
	return p

static func h2(text: String) -> Label:
	var l := label(text.to_upper(), 26, PAPER)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func fmt(v: float) -> String:
	var n := int(floor(v))
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out

static func fmt_time(s: float) -> String:
	s = maxf(0, ceil(s))
	return "%d:%02d" % [int(s) / 60, int(s) % 60]

static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

## the hit marker round a crosshair at c: gold on a hit, red on a head or a weak point, and for a kill a larger red cross that opens out
## (hit runs 0.22 s down to 0, kill 0.4 s)
static func hit_mark(on: Control, c: Vector2, hit: float, head: bool, kill: float) -> void:
	for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		if hit > 0:
			var a := hit / 0.22
			on.draw_line(c + d * 6, c + d * 13, Color(0, 0, 0, 0.45 * a), 5.0, true)
			on.draw_line(c + d * 6, c + d * 12, Color(Color("#ff4a24") if head else Color("#ffd27a"), a), 2.8, true)
		if kill > 0:
			var q := kill / 0.4; var r := 14.0 + 7.0 * (1.0 - q)
			on.draw_line(c + d * r, c + d * (r + 9), Color(0, 0, 0, 0.45 * q), 6.0, true)
			on.draw_line(c + d * r, c + d * (r + 8), Color(Color("#ff3a1a"), q), 3.6, true)
