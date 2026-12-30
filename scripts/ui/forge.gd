class_name Forge
extends PanelContainer
## V6.2 batch 51, THE FORGE: spending a gear upgrade means forging it. The piece glows on the anvil; strike three times as the
## spark crosses the gold (Space / Enter / click). The gold narrows and the spark quickens strike by strike. The upgrade always
## lands; each perfect strike tempers the piece +1, all three perfect is a Masterwork (+4). TEMPER: 0.25 % a point, max +15 %.
## "Quick temper" upgrades at once, without tempering. A new armour look (the first upgrade of every GEAR_PER) is unveiled at the end.
## Use: Forge.open(host, slot, name, done) from any Control; done() runs when it closes.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")
const Up := preload("res://scripts/ui/up.gd")

var T: Dictionary = KsData.table("temper")
var sl := ""
var nm := ""
var done := Callable()
var n := 0
var res: Array[int] = []
var ph := 0.0
var p := 0.5           # the spark on the meter, 0..1
var c := 0.5           # centre of the gold
var w := 0.13          # width of the sweet spot
var lock := false
var over := false
var look0 := 0
var heat := 1.0
var _meter: Control
var _scene: Control
var _piece: TextureRect
var _ham: TextureRect
var _glow: GradientTexture2D
var _pic: Texture2D = load("res://assets/ui/forge/smithy.webp")
const PIC := Vector2(1360, 600); const TOP := Vector2(680, 184); const ZOOM := 1.28   # smithy.webp, and the middle of the anvil's face in it
var _word: Label
var _pips: HBoxContainer
var _head: VBoxContainer
var _body: VBoxContainer
var _sparks: Array = []    # {p, v, t, col}
var _shake := 0.0

static func open(host: Control, slot: String, name: String, on_done: Callable = Callable()) -> Forge:
	var S: Dictionary = Armory.st(slot)
	if int(S.get("tok", 0)) <= 0: return null
	var f := Forge.new()
	f.sl = slot; f.nm = name; f.done = on_done
	host.add_child(f)
	return f

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH; grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(680, 0)
	add_theme_stylebox_override("panel", _frame(false))
	var g := Gradient.new(); g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)]); g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_glow = GradientTexture2D.new(); _glow.gradient = g; _glow.fill = GradientTexture2D.FILL_RADIAL; _glow.fill_from = Vector2(0.5, 0.5); _glow.fill_to = Vector2(1.0, 0.5); _glow.width = 128; _glow.height = 128
	mouse_filter = Control.MOUSE_FILTER_STOP
	_body = Kit.vbox(10)
	add_child(_body)
	_start()

static func _frame(master: bool) -> StyleBox:
	return Kit.Frame.menu(Color("#ffcf6a") if master else Color("#d9823e"), Color("#ffcf6a") if master else Color("#ff6a24"), Vector4(30, 26, 30, 24))

func _start() -> void:
	if is_inside_tree(): get_viewport().gui_release_focus()   # (the Forge button he clicked kept the keys: Space opened one Forge on another instead of striking)
	Kit.clear(_body)
	n = 0; res.clear(); ph = randf() * 6.0; lock = false; over = false; heat = 1.0
	look0 = Armory.shown_tier(sl)
	var S: Dictionary = Armory.st(sl)
	_body.add_child(_header("The Forge", "%s, level %d" % [str(Armory.equipped(sl).get("name", nm)), int(S.u) + 1], ""))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 36); g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for d in UI.gear_diffs(sl): g.add_child(d)
	_body.add_child(g)
	# the scene: fire, anvil, the glowing piece, the hammer, sparks
	_scene = Control.new(); _scene.custom_minimum_size = Vector2(0, 300); _scene.clip_contents = true; _scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.draw.connect(_draw_scene)
	_piece = Kit.icon(Armory.ICO[sl], Color.WHITE, 92); _piece.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; _piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ham = TextureRect.new(); _ham.texture = load("res://assets/ui/forge/hammer.webp"); _ham.flip_h = true; _ham.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _ham.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ham.size = Vector2(190, 190); _ham.pivot_offset = Vector2(154, 154); _ham.rotation = -0.28
	_word = Kit.label("", 34, Kit.GOLD2, Kit.serif_b); _word.mouse_filter = Control.MOUSE_FILTER_IGNORE; _word.modulate.a = 0
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for k in [_piece, _ham, _word]: _scene.add_child(k)
	_body.add_child(_scene)
	_meter = Control.new(); _meter.custom_minimum_size = Vector2(0, 38); _meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.draw.connect(_draw_meter)
	_body.add_child(_meter)
	_pips = Kit.hbox(10); _pips.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in int(T.strikes):
		var d := Panel.new(); d.custom_minimum_size = Vector2(24, 24); d.add_theme_stylebox_override("panel", _pip_box(Color(1, 1, 1, 0.08)))
		_pips.add_child(d)
	_body.add_child(_pips)
	var msg := Kit.rich("[center]Press [key]Space[/key] or click when the spark is in the gold[/center]", 20)
	_body.add_child(msg)
	# what the strikes are for: the upgrade is certain, the strikes are a bonus
	var per := float(T.per) * 100.0
	var why := "[center][color=#bdb19b]The upgrade never fails. A perfect strike makes the piece %s%% stronger for good, all %d together %s%%.%s[/color][/center]" % [str(snappedf(per, 0.01)), int(T.strikes), str(snappedf(per * int(T.master), 0.01)).trim_suffix(".0"),
		"\nThis piece so far: +%.1f%% of %d%%" % [(Armory.temper_k(S) - 1.0) * 100.0, roundi(float(T.max) * 100)]]
	if Armory.temper_k(S) >= 1.0 + float(T.max): why = "[center][color=#bdb19b]This piece is tempered as far as steel goes (+%d%%): skip the anvil if you like.[/color][/center]" % roundi(float(T.max) * 100)
	_body.add_child(Kit.rich(why, 17))
	var foot := Kit.hbox(14); foot.alignment = BoxContainer.ALIGNMENT_CENTER
	var q := Kit.btn("Upgrade without the anvil", "", _quick, "", 17); q.tooltip_text = "At once, with no bonus"
	var x := Kit.btn("Not now  [Esc]", "", func(): Nb.sfx("ui"); close(), "", 17)
	q.focus_mode = Control.FOCUS_NONE; x.focus_mode = Control.FOCUS_NONE   # Space is the hammer
	foot.add_child(q); foot.add_child(x)
	_body.add_child(foot)
	_zone()
	Nb.do("Sfx", "play", ["chargeStart", {"possessed": true}])

func _header(small: String, big: String, sub: String) -> VBoxContainer:
	var h := Kit.vbox(2)
	var a := Kit.label(small, 19, Color("#ff8a4a")); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var b := Kit.label(big, 32, Kit.PAPER, Kit.serif_b); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := Kit.label(sub, 18, Kit.DIM); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_child(a); h.add_child(b)
	if sub != "": h.add_child(s)
	else: s.free()
	return h

static func _pip_box(col: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = col; b.set_corner_radius_all(11); b.border_color = Color(1, 0.8, 0.5, 0.35); b.set_border_width_all(1)
	return b

func _zone() -> void:
	c = 0.28 + randf() * 0.44
	w = float(T.z0) - n * float(T.zStep)

func _process(dt: float) -> void:
	dt = minf(dt / maxf(0.01, Engine.time_scale), 0.05)   # the anvil keeps its own time: x2 / x3 speed the battle, never the spark
	if not lock and not over: ph += dt * (float(T.w0) + n * float(T.wStep))
	p = 0.5 + 0.5 * sin(ph)
	for s in _sparks:
		s.t += dt; s.v.y += 260.0 * dt; s.p += s.v * dt
	_sparks = _sparks.filter(func(s): return s.t < 0.75)
	_shake = maxf(0.0, _shake - dt * 4.0)
	if _scene:
		var W := _scene.size.x
		var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 6.0
		var a := Vector2(W / 2, TOP.y * W / PIC.x * ZOOM)
		_piece.size = Vector2(92, 92); _piece.position = a - Vector2(46, 74) + off
		_piece.modulate = Color(1.0, 0.42, 0.16).lerp(Color(1.9, 1.5, 0.85), heat * (0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.011)))
		_ham.position = a + Vector2(134, -22) - _ham.pivot_offset + off
		_word.position = Vector2(0, 2); _word.size.x = W
		_scene.queue_redraw()
	if _meter: _meter.queue_redraw()

func _draw_scene() -> void:
	var W := _scene.size.x; var k := W / PIC.x * ZOOM; var a := Vector2(W / 2, TOP.y * k); var t := Time.get_ticks_msec() * 0.001
	var off := Vector2(0, 3.0 * _shake * sin(t * 90.0))
	_scene.draw_texture_rect(_pic, Rect2(off + Vector2((W - PIC.x * k) * 0.5, 0), PIC * k), false)
	var fl := 0.5 + 0.3 * sin(t * 7.3) * sin(t * 3.1) + 0.2 * sin(t * 17.0)   # the fire breathes, flares at a blow
	_scene.draw_texture_rect(_glow, Rect2(a + Vector2(-W * 0.42, -60), Vector2(W * 0.84, 230)), false, Color(1, 0.36, 0.08, 0.16 + 0.10 * fl + 0.22 * _shake))
	for q in [[130.0, Color(1, 0.38, 0.08, 0.55)], [70.0, Color(1, 0.72, 0.3, 0.7)]]: _scene.draw_texture_rect(_glow, Rect2(a - Vector2(q[0], q[0] * 0.8 + 26), Vector2(q[0] * 2.0, q[0] * 1.6)), false, Color(q[1], q[1].a * (0.25 + 0.75 * heat)))
	var d := Color(0.045, 0.03, 0.022); var h := _scene.size.y   # its edges sink into the frame
	Kit.Paint.quad(_scene, Rect2(0, 0, 60, h), Color(d, 1), Color(d, 0), Color(d, 0), Color(d, 1)); Kit.Paint.quad(_scene, Rect2(W - 60, 0, 60, h), Color(d, 0), Color(d, 1), Color(d, 1), Color(d, 0))
	Kit.Paint.quad(_scene, Rect2(0, h - 60, W, 60), Color(d, 0), Color(d, 0), Color(d, 1), Color(d, 1)); Kit.Paint.quad(_scene, Rect2(0, 0, W, 40), Color(d, 1), Color(d, 1), Color(d, 0), Color(d, 0))
	_scene.draw_rect(Rect2(1, 1, W - 2, h - 2), Color(Kit.Frame.GILT, 0.45), false, 2.0)
	for s in _sparks:
		var u: float = 1.0 - s.t / 0.75
		_scene.draw_line(s.p, s.p - s.v * 0.045, Color(s.col, u * 0.35), 5.0, true); _scene.draw_line(s.p, s.p - s.v * 0.035, Color(s.col, u), 2.0, true)

func _draw_meter() -> void:
	var W := _meter.size.x; var H := _meter.size.y; var r := Rect2(6, 9, W - 12, H - 18)
	Kit.Paint.bar(_meter, r, 0.0, 0.0, Color.BLACK, 0, Color("#c99a48"))
	var X := func(q: float) -> float: return r.position.x + 6.0 + clampf(q, 0.0, 1.0) * (r.size.x - 12.0)
	var gw := w * float(T.good); var y := r.position.y + 1.0; var h := r.size.y - 2.0
	for z in [[gw, Color("#d9742c"), Color("#6a2a10")], [w, Color("#fff0b8"), Color("#e09a2c")]]:
		var x0: float = X.call(c - z[0] / 2.0); var x1: float = X.call(c + z[0] / 2.0); Kit.Paint.quad(_meter, Rect2(x0, y, x1 - x0, h), z[1], z[1], z[2], z[2])
	var x: float = X.call(p); var on := absf(p - c) <= w / 2.0
	_meter.draw_texture_rect(_glow, Rect2(x - 30, H / 2 - 30, 60, 60), false, Color(1, 0.85, 0.5, 0.95 if on else 0.55))
	_meter.draw_rect(Rect2(x - 2, 2, 4, H - 4), Color("#fffbe8")); Kit.Paint.gem(_meter, Vector2(x, H / 2), 9.0, Color("#fffbe8") if on else Color("#ff9a3c"))

func _spark(count: int, col: Color) -> void:
	var o := Vector2(_scene.size.x / 2, TOP.y * _scene.size.x / PIC.x * ZOOM - 14)
	for i in count:
		var a := -PI * (0.1 + randf() * 0.8)
		var v := 120.0 + randf() * 220.0
		_sparks.append({"p": o, "v": Vector2(cos(a), sin(a)) * v, "t": randf() * 0.06, "col": col})

func strike() -> void:
	if lock or over: return
	lock = true
	var d := absf(p - c)
	var q := 2 if d <= w / 2 else 1 if d <= w * float(T.good) / 2 else 0
	res.append(q)
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_property(_ham, "rotation", 0.10, 0.07).set_ease(Tween.EASE_OUT)   # up, down on the piece, a small rebound
	tw.tween_property(_ham, "rotation", -0.86, 0.06).set_ease(Tween.EASE_IN)
	tw.tween_property(_ham, "rotation", -0.2, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(_ham, "rotation", -0.28, 0.1)
	get_tree().create_timer(0.13, true, false, true).timeout.connect(func(): _landed(q))

func _landed(q: int) -> void:
	if not is_inside_tree(): return
	_shake = 1.0
	_spark(22 if q == 2 else 10 if q == 1 else 4, Color("#ffe7a0") if q == 2 else Color("#ffb060") if q == 1 else Color("#c8b8a0"))
	_word.text = "Perfect!" if q == 2 else "Good" if q == 1 else "Glancing"
	_word.add_theme_color_override("font_color", Color("#ffe7a0") if q == 2 else Color("#ffb060") if q == 1 else Kit.DIM)
	_word.modulate.a = 1.0; _word.scale = Vector2(1.25, 1.25); _word.pivot_offset = Vector2(_word.size.x / 2, 16)
	var tw := create_tween().set_ignore_time_scale(); tw.tween_property(_word, "scale", Vector2.ONE, 0.2); tw.tween_interval(0.35); tw.tween_property(_word, "modulate:a", 0.0, 0.3)
	if n < _pips.get_child_count():
		(_pips.get_child(n) as Panel).add_theme_stylebox_override("panel", _pip_box(Color("#ffd27a") if q == 2 else Color("#ff9a50") if q == 1 else Color(0.5, 0.45, 0.4)))
	Nb.do("Sfx", "play", ["enhance", {"level": 10 + n * 8 + q * 6}])
	if q == 2: Nb.do("Sfx", "play", ["plateBreak", {"possessed": true}])
	elif q == 0: Nb.sfx("deny")
	n += 1
	heat = maxf(0.0, 1.0 - float(n) / float(T.strikes))
	if n >= int(T.strikes):
		get_tree().create_timer(0.38, true, false, true).timeout.connect(_complete)
		return
	_zone(); lock = false

func _complete() -> void:
	if not is_inside_tree(): return
	if not Armory.upgrade(sl): close(); return
	var per := res.count(2)
	var master := per == int(T.strikes)
	var tq := int(T.master) if master else per
	if tq: Armory.temper(sl, tq)
	Nb.do("Sfx", "play", ["godMode" if master else "confirm", {}])
	_finish(false, tq, master)

func _quick() -> void:
	if over: return
	if not Armory.upgrade(sl): Nb.sfx("deny"); return
	Nb.do("Sfx", "play", ["enhance", {"level": int(Armory.st(sl).u)}])
	_finish(true)

func _finish(quick: bool, tq := 0, master := false) -> void:
	over = true; lock = true; heat = 0.0
	var S: Dictionary = Armory.st(sl)
	var look := Armory.shown_tier(sl)
	var new_look := look > look0
	Kit.clear(_body)
	_scene = null; _meter = null
	var sub := "" if quick else ("%d perfect: the piece is now %.1f%% stronger for good" % [res.count(2), (Armory.temper_k(S) - 1.0) * 100.0]) if tq else "Forged, with no bonus this time"
	_body.add_child(_header("Masterwork" if master else "Upgraded" if quick else "Forged", "%s, level %d" % [str(Armory.equipped(sl).get("name", nm)), int(S.u)], sub))
	if master:
		add_theme_stylebox_override("panel", _frame(true))
	if new_look:
		var names: Array = KsData.table("armor_set_name")
		var row := Kit.hbox(12); row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(Kit.icon(Armory.ICO[sl], Kit.GOLD2, 72))
		var v := Kit.vbox(2)
		v.add_child(Kit.label("A new armour look", 18, Kit.DIM))
		v.add_child(Kit.label(str(names[look]) if look < names.size() else "", 28, Kit.GOLD2, Kit.serif_b))
		row.add_child(v)
		_body.add_child(row)
		Nb.do("Sfx", "play", ["enshrine", {}])
	else:
		var ic := Kit.icon(Armory.ICO[sl], Color("#ffd27a") if master else Kit.GOLD2, 96); ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_body.add_child(ic)
	# an ability woken by this very upgrade, or the next one to work for
	var na := Armory.abil_n(sl); var AB: Array = Armory.ABIL[sl]
	if na > 0 and int(S.u) % Armory.GEAR_PER == 0:
		_body.add_child(Up.box([Kit.hbox(12, [Kit.icon("x_elite", Up.GOOD, 34), Kit.vbox(0, [Up.text("New ability: %s" % AB[na - 1][1], 21, Up.GOOD, true), Up.text(AB[na - 1][2], 18)])])], Kit.GOLD, true))
	elif na < AB.size():
		var left := (na + 1) * Armory.GEAR_PER - int(S.u)
		var l := Up.text("%s wakes in %d more upgrade%s" % [AB[na][1], left, "" if left == 1 else "s"], 18, Kit.DIM); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _body.add_child(l)
	var foot := Kit.hbox(12); foot.alignment = BoxContainer.ALIGNMENT_CENTER
	if int(S.tok) > 0 and int(S.u) < Armory.cap():
		foot.add_child(Kit.btn("Forge again (%d left)  [Space]" % int(S.tok), "", again, "BtnGold", 19))
	foot.add_child(Kit.btn("Done  [Esc]", "", func(): Nb.sfx("ui"); close(), "", 19))
	_body.add_child(foot)

func again() -> void:
	Nb.sfx("ui")
	add_theme_stylebox_override("panel", _frame(false))
	_start()

func close() -> void:
	if not is_inside_tree(): return
	var d := done; done = Callable()
	queue_free()
	if d.is_valid(): d.call()

func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and not over:
		strike(); accept_event()

func _unhandled_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo): return
	var k: int = ev.keycode
	if not k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]: return
	get_viewport().set_input_as_handled()   # (first: closing takes this out of the tree, and there is no viewport after that)
	if k == KEY_ESCAPE: close()
	else:
		if over:
			var S: Dictionary = Armory.st(sl)
			if int(S.tok) > 0 and int(S.u) < Armory.cap(): again()
			else: close()
		else: strike()
