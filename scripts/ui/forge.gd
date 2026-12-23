class_name Forge
extends PanelContainer
## V6.2 batch 51, THE FORGE: spending a gear upgrade means forging it. The piece glows on the anvil; strike three times as the
## spark crosses the gold (Space / Enter / click). The gold narrows and the spark quickens strike by strike. The upgrade always
## lands; each perfect strike tempers the piece +1, all three perfect is a Masterwork (+4). TEMPER: 0.25 % a point, max +15 %.
## "Quick temper" upgrades at once, without tempering. A new armour look (every GEAR_PER upgrades) is unveiled at the end.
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
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.04, 0.97); sb.border_color = Color("#ff8a4a", 0.7); sb.set_border_width_all(2)
	sb.set_corner_radius_all(10); sb.content_margin_left = 30; sb.content_margin_right = 30; sb.content_margin_top = 22; sb.content_margin_bottom = 22
	sb.shadow_color = Color(1, 0.45, 0.15, 0.25); sb.shadow_size = 24
	add_theme_stylebox_override("panel", sb)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_body = Kit.vbox(10)
	add_child(_body)
	_start()

func _start() -> void:
	Kit.clear(_body)
	n = 0; res.clear(); ph = randf() * 6.0; lock = false; over = false; heat = 1.0
	look0 = Armory.look_tier(sl)
	var S: Dictionary = Armory.st(sl)
	_body.add_child(_header("The Forge", "%s, level %d" % [str(Armory.equipped(sl).get("name", nm)), int(S.u) + 1], ""))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 36); g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for d in UI.gear_diffs(sl): g.add_child(d)
	_body.add_child(g)
	# the scene: fire, anvil, the glowing piece, the hammer, sparks
	_scene = Control.new(); _scene.custom_minimum_size = Vector2(0, 190); _scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.draw.connect(_draw_scene)
	_piece = Kit.icon(Armory.ICO[sl], Color.WHITE, 64); _piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ham = Kit.icon("a_maul", Color("#d9cbb2"), 72); _ham.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ham.pivot_offset = Vector2(56, 60)
	_word = Kit.label("", 34, Kit.GOLD2, Kit.serif_b); _word.mouse_filter = Control.MOUSE_FILTER_IGNORE; _word.modulate.a = 0
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for k in [_piece, _ham, _word]: _scene.add_child(k)
	_body.add_child(_scene)
	_meter = Control.new(); _meter.custom_minimum_size = Vector2(0, 38); _meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.draw.connect(_draw_meter)
	_body.add_child(_meter)
	_pips = Kit.hbox(10); _pips.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in int(T.strikes):
		var d := Panel.new(); d.custom_minimum_size = Vector2(22, 22); d.add_theme_stylebox_override("panel", _pip_box(Color(1, 1, 1, 0.08)))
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
	dt = minf(dt, 0.05)
	if not lock and not over: ph += dt * (float(T.w0) + n * float(T.wStep))
	p = 0.5 + 0.5 * sin(ph)
	for s in _sparks:
		s.t += dt; s.v.y += 260.0 * dt; s.p += s.v * dt
	_sparks = _sparks.filter(func(s): return s.t < 0.75)
	_shake = maxf(0.0, _shake - dt * 4.0)
	if _scene:
		var W := _scene.size.x
		var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 6.0
		_piece.position = Vector2(W / 2 - 32, 56) + off
		_piece.modulate = Color(1.0, 0.75, 0.5).lerp(Color(1.6, 1.4, 1.0), heat)
		_ham.position = Vector2(W / 2 + 24, 6) + off
		_word.position = Vector2(0, 2); _word.size.x = W
		_scene.queue_redraw()
	if _meter: _meter.queue_redraw()

func _draw_scene() -> void:
	var W := _scene.size.x
	var cx := W / 2
	# the forge's glow
	for i in 5:
		_scene.draw_circle(Vector2(cx, 130), 120.0 - i * 20.0, Color(1, 0.35 + i * 0.08, 0.1, 0.04 + 0.05 * heat))
	# the anvil (V6.2's svg path, 220x96 box)
	var k := 1.05
	var o := Vector2(cx - 110 * k, 110)
	var P := PackedVector2Array()
	for q in [[8, 10], [178, 10], [205, 14], [214, 24], [190, 30], [160, 32], [150, 52], [154, 60], [162, 64], [170, 86], [54, 86], [62, 64], [70, 60], [74, 52], [66, 32], [30, 32], [14, 26]]:
		P.append(o + Vector2(q[0], q[1]) * Vector2(k, 0.7))
	_scene.draw_colored_polygon(P, Color("#2a2622"))
	_scene.draw_polyline(P + PackedVector2Array([P[0]]), Color("#4a4238"), 2, true)
	_scene.draw_line(o + Vector2(14, 12) * Vector2(k, 0.7), o + Vector2(176, 12) * Vector2(k, 0.7), Color(1, 0.8, 0.6, 0.3), 2)
	# hot piece glow
	_scene.draw_circle(Vector2(cx, 88), 30, Color(1, 0.55, 0.2, 0.25 * heat))
	for s in _sparks:
		var a: float = 1.0 - s.t / 0.75
		_scene.draw_line(s.p, s.p - s.v * 0.025, Color(s.col, a), 2.5)

func _draw_meter() -> void:
	var W := _meter.size.x; var H := _meter.size.y
	var r := Rect2(0, 8, W, H - 16)
	_meter.draw_rect(r, Color(0.02, 0.015, 0.01, 0.9))
	var gw := w * float(T.good)
	_meter.draw_rect(Rect2((c - gw / 2) * W, 8, gw * W, H - 16), Color(1, 0.69, 0.38, 0.35))
	_meter.draw_rect(Rect2((c - w / 2) * W, 8, w * W, H - 16), Color("#ffd27a"))
	_meter.draw_rect(r, Color(1, 0.8, 0.5, 0.4), false, 1)
	var x := p * W
	_meter.draw_rect(Rect2(x - 3, 0, 6, H), Color("#fff4d8"))
	_meter.draw_circle(Vector2(x, H / 2), 9, Color(1, 0.9, 0.6, 0.5))

func _spark(count: int, col: Color) -> void:
	var o := Vector2(_scene.size.x / 2, 92)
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
	var tw := create_tween()
	tw.tween_property(_ham, "rotation", -0.9, 0.07)
	tw.tween_property(_ham, "rotation", 0.25, 0.06)
	tw.tween_property(_ham, "rotation", 0.0, 0.2)
	get_tree().create_timer(0.13, true, false, true).timeout.connect(func(): _landed(q))

func _landed(q: int) -> void:
	if not is_inside_tree(): return
	_shake = 1.0
	_spark(22 if q == 2 else 10 if q == 1 else 4, Color("#ffe7a0") if q == 2 else Color("#ffb060") if q == 1 else Color("#c8b8a0"))
	_word.text = "Perfect!" if q == 2 else "Good" if q == 1 else "Glancing"
	_word.add_theme_color_override("font_color", Color("#ffe7a0") if q == 2 else Color("#ffb060") if q == 1 else Kit.DIM)
	_word.modulate.a = 1.0; _word.scale = Vector2(1.25, 1.25); _word.pivot_offset = Vector2(_word.size.x / 2, 16)
	var tw := create_tween(); tw.tween_property(_word, "scale", Vector2.ONE, 0.2); tw.tween_interval(0.35); tw.tween_property(_word, "modulate:a", 0.0, 0.3)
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
	var look := Armory.look_tier(sl)
	var new_look := look > look0
	Kit.clear(_body)
	_scene = null; _meter = null
	var sub := "" if quick else ("%d perfect: the piece is now %.1f%% stronger for good" % [res.count(2), (Armory.temper_k(S) - 1.0) * 100.0]) if tq else "Forged, with no bonus this time"
	_body.add_child(_header("Masterwork" if master else "Upgraded" if quick else "Forged", "%s, level %d" % [str(Armory.equipped(sl).get("name", nm)), int(S.u)], sub))
	if master:
		var sb: StyleBoxFlat = get_theme_stylebox("panel").duplicate(); sb.border_color = Color("#ffd27a"); sb.shadow_color = Color(1, 0.8, 0.3, 0.45)
		add_theme_stylebox_override("panel", sb)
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
	var sb: StyleBoxFlat = get_theme_stylebox("panel").duplicate(); sb.border_color = Color("#ff8a4a", 0.7); sb.shadow_color = Color(1, 0.45, 0.15, 0.25)
	add_theme_stylebox_override("panel", sb)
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
	if k == KEY_SPACE or k == KEY_ENTER or k == KEY_KP_ENTER:
		if over:
			var S: Dictionary = Armory.st(sl)
			if int(S.tok) > 0 and int(S.u) < Armory.cap(): again()
			else: close()
		else: strike()
		get_viewport().set_input_as_handled()
	elif k == KEY_ESCAPE:
		close(); get_viewport().set_input_as_handled()
