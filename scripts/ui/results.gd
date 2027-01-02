extends Control
## The end of a battle, over the whole screen: a ribbon with the outcome, the realm's crests as medals, what the battle brought in big
## numbers, the castle's and the commander's growth, and where to go next. UI.victory / UI.defeat fill it (they decide the facts).
## Behind it the battlefield stays in sight: slow rays of light for a victory, embers for a defeat.

@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const Paint := preload("res://scripts/ui/paint.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

var win := true
var col := Color("#f3d68e")
var body: VBoxContainer
var _hd: Control
var _t := 0.0
var _embers := PackedVector3Array()   # x, y (0..1), speed
var _at := 0.0                        # when the next part comes in

static func open(host: Control, won: bool, c: Color) -> Control:
	var s := new(); s.win = won; s.col = c; s.set_anchors_preset(PRESET_FULL_RECT); s.mouse_filter = MOUSE_FILTER_STOP
	host.add_child(s)
	var cc := CenterContainer.new(); s.add_child(cc)
	s.body = Kit.vbox(24); s.body.custom_minimum_size.x = 1560; cc.add_child(s.body)
	var fit := func():   # a small window or a big interface size: all of it a little smaller
		var see: Vector2 = s.size; var need: Vector2 = s.body.get_combined_minimum_size(); var k := minf(1.0, minf((see.x - 24) / maxf(1, need.x), (see.y - 24) / maxf(1, need.y)))
		cc.scale = Vector2(k, k); cc.position = Vector2.ZERO; cc.size = see / k
	s.body.minimum_size_changed.connect(fit); s.resized.connect(fit); fit.call()
	if not won:
		for i in 46: s._embers.append(Vector3(randf(), randf(), randf_range(0.02, 0.07)))
	return s

func _process(dt: float) -> void:
	_t += minf(dt, 0.05); queue_redraw()

func _draw() -> void:
	var a := minf(_t / 0.35, 1.0); var d := Color(0.035, 0.022, 0.016); var W := size.x; var H := size.y
	Paint.quad(self, Rect2(0, 0, W, H * 0.5), Color(d, 0.86 * a), Color(d, 0.86 * a), Color(d, 0.72 * a), Color(d, 0.72 * a))
	Paint.quad(self, Rect2(0, H * 0.5, W, H * 0.5), Color(d, 0.72 * a), Color(d, 0.72 * a), Color(d, 0.94 * a), Color(d, 0.94 * a))
	if win:
		var c: Vector2 = get_global_transform().affine_inverse() * (_hd.get_global_transform() * Vector2(780, 62)) if _hd else Vector2(W * 0.5, H * 0.14); var R := W * 0.62; var n := 22
		for i in n:
			var g := TAU * i / n + _t * 0.035; var w := 0.055 + 0.03 * sin(i * 2.4 + _t * 0.5); var u := (0.055 + 0.03 * sin(i * 5.1)) * a
			draw_primitive(PackedVector2Array([c, c + Vector2.from_angle(g - w) * R, c + Vector2.from_angle(g + w) * R]), PackedColorArray([Color(col, u * 2.2), Color(col, 0.0), Color(col, 0.0)]), PackedVector2Array())
	else:
		for e in _embers:
			var y := fposmod(e.y - _t * e.z, 1.0); var x := e.x + 0.012 * sin(_t * 1.3 + e.x * 40.0)
			var u := sin(y * PI) * a; var p := Vector2(x * W, y * H); var r := 1.6 + e.z * 30.0
			draw_circle(p, r * 2.4, Color(1, 0.35, 0.1, 0.10 * u), true, -1.0, true); draw_circle(p, r, Color(1, 0.62, 0.25, 0.75 * u), true, -1.0, true)

## the parts come in one after another
func add(c: Control, wait := 0.16) -> Control:
	body.add_child(c); c.modulate.a = 0.0
	var tw := c.create_tween(); tw.tween_interval(_at); tw.tween_property(c, "modulate:a", 1.0, 0.28); _at += wait
	return c

## the outcome on a ribbon that runs across the screen, its emblem in a bronze wheel above
func head(ico: String, big: String, sub: String) -> void:
	var h := Control.new(); h.custom_minimum_size = Vector2(1560, 262); h.mouse_filter = MOUSE_FILTER_IGNORE
	var rib := Color("#6e1b12") if win else Color("#2b2422"); var gm := Color("#ffcf6a") if win else Color("#a3261a")
	h.draw.connect(func():
		var u := ease(clampf(_t / 0.5, 0.0, 1.0), 0.3); var w := 1560.0 * u
		h.draw_set_transform(Vector2((1560.0 - w) * 0.5, 104)); Paint.ribbon(h, Vector2(w, 140), rib, gm); h.draw_set_transform(Vector2.ZERO)
		wheel(h, Vector2(780, 62), 56.0, col, _t * 0.12, true, 1.0)
		h.draw_texture_rect(Kit.tex(ico), Rect2(780 - 33, 62 - 33, 66, 66), false, Color("#2a160a") if win else Color("#1c1412")))
	var tw := h.create_tween(); tw.tween_method(func(_x): h.queue_redraw(), 0.0, 1.0, 0.6)
	var a := Kit.label(big.to_upper(), 84, Color("#ffe9b8") if win else Color("#e6d3c2")); var b := Kit.label(sub, 26, Color("#f3d9b4") if win else Color("#cdb9a8"))
	for q in [[a, 110, 90], [b, 199, 34]]:
		var l: Label = q[0]; l.position = Vector2(0, q[1]); l.size = Vector2(1560, q[2]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(l)
	_hd = h; add(h, 0.3)

## a toothed bronze wheel with a polished face: the medal of a crest, the emblem of the outcome
static func wheel(on: CanvasItem, c: Vector2, R: float, metal: Color, turn: float, full: bool, k: float) -> void:
	var out := PackedVector2Array(); var n := 16; var r1 := R * k; var r0 := R * 0.89 * k
	for i in n:
		for q in [[-0.30, r0], [-0.19, r1], [0.19, r1], [0.30, r0]]: out.append(c + Vector2.from_angle(TAU * (i + q[0]) / n + turn) * float(q[1]))
	var sh := PackedVector2Array(); for p in out: sh.append(p + Vector2(0, 4))
	on.draw_colored_polygon(sh, Color(0, 0, 0, 0.45))
	var cs := PackedColorArray(); for p in out: cs.append(metal.lightened(0.25).lerp(metal.darkened(0.55), clampf((p.y - c.y) / (2.0 * r1) + 0.5, 0.0, 1.0)))
	on.draw_polygon(out, cs); out.append(out[0]); on.draw_polyline(out, Color("#1c100a"), 1.6, true)
	var f := R * 0.76 * k; on.draw_circle(c, f + 2.0, Color("#1c100a"), true, -1.0, true)
	var face := PackedVector2Array(); var fc := PackedColorArray(); var top := metal.lightened(0.38) if full else Color("#33281f"); var foot := metal.darkened(0.28) if full else Color("#17110d")
	for i in 40: var v := Vector2.from_angle(TAU * i / 40.0); face.append(c + v * f); fc.append(top.lerp(foot, v.y * 0.5 + 0.5))
	on.draw_polygon(face, fc); on.draw_arc(c, f - 1.5, 0, TAU, 48, Color(foot.darkened(0.3), 0.8), 1.5, true)
	if full: on.draw_arc(c, f - 5.0, PI * 1.12, PI * 1.72, 24, Color(1, 1, 0.92, 0.6), 2.4, true)

## the realm's three crests: this battle's new ones are struck one after another, the ones still to win are dark
func crests(defs: Array, have: int, fresh: int, paid := 0) -> void:
	var h := Kit.hbox(70); h.alignment = BoxContainer.ALIGNMENT_CENTER; var nth := 0
	for i in defs.size():
		var on := have >> i & 1 == 1; var new_ := on and fresh >> i & 1 == 1; var S := {"k": 1.0, "f": 0.0, "on": on and not new_}
		var m := Control.new(); m.custom_minimum_size = Vector2(300, 118); m.mouse_filter = MOUSE_FILTER_IGNORE; var ico := Kit.tex(defs[i][0])
		m.draw.connect(func():
			var c := Vector2(150, 58)
			if S.f > 0.0: for q in 4: m.draw_circle(c, 56.0 + q * 16.0 * (1.2 - S.f), Color(1, 0.85, 0.5, 0.16 * S.f), true, -1.0, true)
			wheel(m, c, 54.0, Color("#e8ae42") if S.on else Color("#5a4a3c"), i * 0.2, S.on, S.k)
			var z: float = 27.0 * S.k; m.draw_texture_rect(ico, Rect2(c - Vector2(z, z), Vector2(z, z) * 2.0), false, Color("#3a1d08") if S.on else Color("#8d7c68")))
		var l := Kit.label(defs[i][1], 24, Kit.PAPER if on else Kit.DIM); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var kids: Array = [m, l]
		if paid: var p := Kit.hbox(6, [Kit.icon("a_weaponup", Color("#7fe8ff"), 24), Kit.label("+1 upgrade", 20, Color("#7fe8ff"))]); p.alignment = BoxContainer.ALIGNMENT_CENTER; p.modulate.a = 1.0 if paid >> i & 1 else 0.0; kids.append(p)
		h.add_child(Kit.vbox(4, kids))
		if new_:
			var tw := m.create_tween(); tw.tween_interval(_at + 0.35 + 0.38 * nth); nth += 1
			tw.tween_callback(func(): S.on = true; Nb.sfx("unlock"))
			tw.tween_method(func(x: float): S.k = 1.0 + 0.55 * (1.0 - x) * (1.0 - x); S.f = 1.0 - x; m.queue_redraw(), 0.0, 1.0, 0.45)
	add(h)

## the battle in numbers, counted up: [[icon, value, text after it, caption, colour], ...]
func numbers(rows: Array) -> void:
	var h := Kit.hbox(0); h.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in rows.size():
		var r: Array = rows[i]
		if i: var bar := ColorRect.new(); bar.color = Color(Kit.GOLD, 0.35); bar.custom_minimum_size = Vector2(1, 58); bar.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(bar)
		var n := Kit.label("", 40, Kit.PAPER); var v := float(r[1]); var pre: String = r[5] if r.size() > 5 else ""
		n.text = pre + Kit.fmt(v) + r[2]
		var tw := n.create_tween(); tw.tween_interval(_at)
		tw.tween_method(func(x: float): n.text = pre + Kit.fmt(roundf(v * x)) + r[2], 0.0, 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		var t := Kit.vbox(-4, [n, Kit.label(r[3], 24, Kit.DIM)]); t.custom_minimum_size.x = 150
		var q := Kit.hbox(14, [Kit.icon(r[0], r[4], 46), t]); var pad := MarginContainer.new(); pad.add_theme_constant_override("margin_left", 34); pad.add_theme_constant_override("margin_right", 24); pad.add_child(q)
		h.add_child(pad)
	add(h)

## something that grew: its name, how far, a bar that fills. right = a word at the end ("Rank up")
func growth(ico: String, name: String, sub: String, pct: float, c: Color, right := "") -> Control:
	var n := Kit.label(name, 24, Kit.PAPER); n.size_flags_horizontal = SIZE_EXPAND_FILL
	var top := Kit.hbox(10, [n]); if right != "": top.add_child(Kit.label(right, 24, c.lightened(0.2)))
	var b := Kit.pbar(0.0, c, 12); var tw := b.create_tween(); tw.tween_interval(_at + 0.2); tw.tween_property(b, "value", pct, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var v := Kit.vbox(4, [top, b, Kit.label(sub, 24, Kit.DIM)]); v.size_flags_horizontal = SIZE_EXPAND_FILL
	var i := Kit.icon(ico, c, 58); i.size_flags_vertical = SIZE_SHRINK_CENTER
	var h := Kit.hbox(18, [i, v]); h.size_flags_horizontal = SIZE_EXPAND_FILL; h.custom_minimum_size.x = 660
	return h

## the way on: a wide button with a picture of the realm it leads to
static func go(pic: String, small: String, name: String, cb: Callable) -> Button:
	var b := Kit.btn("", "", cb, "BtnRed"); b.custom_minimum_size = Vector2(500, 104)
	var t := TextureRect.new(); t.texture = load(pic); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.clip_contents = true
	t.position = Vector2(12, 12); t.size = Vector2(150, 80); t.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(t)
	var v := Kit.vbox(0, [Kit.label(small, 24, Color("#f0c8a8")), Kit.label(name, 30, Color("#fff1e6"))]); v.position = Vector2(182, 14); v.size = Vector2(300, 76); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(v)
	var i := Kit.icon("m_play", Color("#ffe3c8"), 28); i.position = Vector2(454, 38); i.size = Vector2(28, 28); b.add_child(i)
	return b

func buttons(bt: Array) -> void:
	for b: Button in bt: if b.custom_minimum_size.y < 60: b.custom_minimum_size = Vector2(maxf(230, b.custom_minimum_size.x), 64); b.size_flags_vertical = SIZE_SHRINK_CENTER; b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := Kit.hbox(16, bt); h.alignment = BoxContainer.ALIGNMENT_CENTER
	var hold := Control.new(); hold.set_anchors_preset(PRESET_FULL_RECT); add_child(hold)   # (the last shots of the fight must not press a button he hasn't seen)
	hold.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale().tween_callback(hold.queue_free).set_delay(_at + 0.65)
	add(h)
