extends Control
## V6.2's strategic minimap (batch 39/41): the whole field turned with the camera. Hordes merge into one red patch with a
## count, lone foes are dots, big ones are larger marks, the last few of a wave ringed in gold; the rim glows red toward the
## foes (EDGE_GLOW: brighter the more there are). Click = look there (Cam.focus), right-click = send the captain.

@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")
@warning_ignore("shadowed_global_identifier") const Kit := preload("res://scripts/ui/kit.gd")

var EG: Dictionary = KsData.table("edge_glow")
var MH: Dictionary = KsData.table("map_horde")
const RIM := 15.0            # the bronze wheel round the dial (_bezel)
var span := 91.0
var radar := false          # V6.2 Radar (on foot): centred on the captain, turned with his view, 42 m across, top-right
var centre := Vector2.ZERO
var follow := "Captain"     # the radar's centre: "Captain" (on foot) or "Possess" (inside a tower)
var _rt := 0.0
var _ev := PackedFloat32Array()
var _raw := PackedFloat32Array()
const SIZE_W := {"XS": 0.0, "S": 0.0, "M": 1.0, "L": 2.0, "XL": 3.0, "XXL": 4.0}

func _ready() -> void:
	_ev.resize(int(EG.n)); _raw.resize(int(EG.n))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var W := Nb.node("World")
	if W and W.has_signal("built"): W.built.connect(func(_i): KsMapLand.pic(W))   # painted while the realm loads
	var bz := Control.new(); bz.set_anchors_preset(Control.PRESET_FULL_RECT); bz.mouse_filter = Control.MOUSE_FILTER_IGNORE; bz.show_behind_parent = true
	bz.draw.connect(_bezel.bind(bz)); add_child(bz)   # its own item: drawn once, not at every redraw of the foes

## a bronze gear wheel with a groove and studs
func _bezel(o: Control) -> void:
	var c := o.size * 0.5; var R := c.x - 1.0; var n := 28; var dark := Color("#1a0f09"); var gear := PackedVector2Array()
	for k in n:
		for q in [[-0.28, R - 5.0], [-0.17, R], [0.17, R], [0.28, R - 5.0]]: gear.append(c + Vector2.from_angle(TAU * (k + q[0]) / n) * float(q[1]))
	o.draw_colored_polygon(gear, dark)
	var g2 := PackedVector2Array()
	for p in gear: g2.append(c + (p - c) * ((R - 2.0) / R))
	o.draw_colored_polygon(g2, Color("#8f5f22"))
	o.draw_arc(c, R - 8.0, 0, TAU, 96, Color("#d9a040"), 4.0, true)
	o.draw_arc(c, R - 8.6, PI * 1.02, PI * 1.72, 48, Color("#ffeeb4"), 1.6, true)
	o.draw_arc(c, R - 8.0, PI * 0.1, PI * 0.7, 48, Color(0.3, 0.16, 0.05, 0.6), 1.6, true)
	o.draw_arc(c, R - 11.5, 0, TAU, 96, dark, 3.0, true)
	for k in 8:
		var p := c + Vector2.from_angle(TAU * (k + 0.5) / 8) * (R - 8.0); o.draw_circle(p, 2.6, dark, true, -1.0, true); o.draw_circle(p, 1.7, Color("#ffe2a0"), true, -1.0, true)

## the land itself, turned with the view and cut to the dial; outside the picture it is dark
var _disc := PackedVector2Array(); var _uv := PackedVector2Array(); var _dr := 0.0
func _land(c: Vector2, R0: float) -> void:
	draw_circle(c, R0 + 1.0, Color("#0c1210"))
	var t := KsMapLand.pic(Nb.node("World"))
	if t == null: return
	if _dr != R0:
		_dr = R0; _disc.clear()
		for i in 64: _disc.append(c + Vector2.from_angle(TAU * i / 64) * R0)
	_uv.resize(64)
	for i in 64:   # the reverse of _at
		var rx := (c.x - _disc[i].x) / _sc; var rz := (c.y - _disc[i].y) / _sc
		_uv[i] = (Vector2(rx * _cs + rz * _sn, rz * _cs - rx * _sn) + centre) / (KsMapLand.HALF * 2.0) + Vector2(0.5, 0.5)
	draw_colored_polygon(_disc, KsMapLand.dim, _uv, t)   # dim enough for the marks to stand out

## N E S W on the wheel, turning with the view
func _compass(c: Vector2, R0: float) -> void:
	var f: Font = Kit.serif_b if Kit.serif_b else get_theme_default_font()
	for i in 4:
		var w: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][i]
		var p := c - Vector2(w.x * _cs - w.y * _sn, w.x * _sn + w.y * _cs) * (R0 + 6.5)
		draw_circle(p, 8.5, Color("#1a0f09"), true, -1.0, true); draw_circle(p, 7.0, Color("#b8291f") if i == 0 else Color("#3a2414"), true, -1.0, true)
		draw_string(f, p + Vector2(-10, 5), "NESW"[i], HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color("#fff1d0"))

func yaw() -> float:
	if radar and follow == "Possess": return float(Nb.v("Possess", "yaw", 0.0)) + PI
	if radar: return float(Nb.v("Captain", "cam_yaw", Nb.v("Captain", "camYaw", 0.0))) + PI
	var y: Variant = Nb.v("Cam", "yaw")
	if y != null: return float(y)
	var cam := get_viewport().get_camera_3d()
	return cam.global_rotation.y if cam else 0.0

func to_map(x: float, z: float) -> Vector2:
	_aim_map()
	return _at(x, z)

# the map's turn and scale, worked out once a draw (hundreds of foes are placed with it)
var _hw := 0.0; var _sc := 1.0; var _cs := 1.0; var _sn := 0.0
var _detect := false        # Battle.global_detect: veiled foes show
func _aim_map() -> void:
	var a := yaw() + PI
	_hw = size.x / 2; _sc = (_hw - RIM) / span
	_cs = cos(a); _sn = sin(a)
	_detect = bool(Nb.v("Battle", "global_detect", false))

func _at(x: float, z: float) -> Vector2:
	x -= centre.x; z -= centre.y
	return Vector2(_hw - (x * _cs - z * _sn) * _sc, _hw - (x * _sn + z * _cs) * _sc)

func to_world(p: Vector2) -> Vector2:
	var W := size.x
	var sc := (W / 2 - RIM) / span
	var rx := -(p.x - W / 2) / sc; var rz := -(p.y - W / 2) / sc
	var a := yaw() + PI
	var cs := cos(a); var sn := sin(a)
	return Vector2(rx * cs + rz * sn, -rx * sn + rz * cs) + centre

func _gui_input(ev: InputEvent) -> void:
	if radar: return
	if ev is InputEventMouseButton and ev.pressed:
		var w := to_world(ev.position)
		if ev.button_index == MOUSE_BUTTON_RIGHT:
			if Nb.do("Captain", "moveTo", [w.x, w.y], false):
				Nb.sfx("ui")
				KsU.fx(&"ring", [w.x, float(KsU.ground_y(w.x, w.y)) + 0.2, w.y, 1.8, [3, 2.4, 1], 0.45])
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			Nb.do("Cam", "focus", [w.x, w.y])
		accept_event()

## the strategic map: Hud asks every frame, it is drawn HZ times a second (V6.2 drew it 12 times a second)
const HZ := 30.0
const HORDE := 160   # with more foes than this on the field: half as often (it is the dearest picture on the screen then)
var _many := 0
var _mt := 0.0
var _glow_dt := 0.0
func tick(dt: float) -> void:
	_mt -= dt; _glow_dt += dt
	if _mt <= 0.0: _mt = maxf(_mt + (1.0 / HZ if _many < HORDE else 2.0 / HZ), 0.0); queue_redraw()

func _process(dt: float) -> void:
	if not radar or not is_visible_in_tree(): return
	_rt -= dt; _glow_dt += dt
	if _rt <= 0.0: _rt = 0.066; queue_redraw()   # V6.2 redraws the radar ~15 times a second

func _draw() -> void:
	if radar:
		span = 42.0
		var a: Variant = Nb.v("Possess", "active") if follow == "Possess" else null
		if a != null: centre = Vector2(float(a.x), float(a.z))
		else: centre = Vector2(float(Nb.v("Captain", "x", 0.0)), float(Nb.v("Captain", "z", 0.0)))
	_aim_map()
	var W := size.x
	var c := Vector2(W / 2, W / 2)
	var R0 := W / 2 - RIM
	var sc := R0 / span
	_land(c, R0)
	if radar:
		if Nb.v("Possess", "active") != null and Nb.v("Captain", "cmd") == null: draw_arc(c, float(Nb.v("Captain", "hop_range", 18.0)) * sc, 0, TAU, 48, Color(0.45, 0.85, 1.0, 0.35), 1.0, true)   # the leap range
		for g in Nb.v("World", "gates", []):
			var gp := _at(float(Nb.gv(g, "x", 0.0)), float(Nb.gv(g, "z", 0.0)))
			if (gp - c).length() < R0: draw_rect(Rect2(gp - Vector2(3, 3), Vector2(6, 6)), Color(0.67, 0.43, 0.35, 0.8))
	# the banner line
	var edge := float(KsData.table("play").get("edge", 66)) if KsData.table("play") is Dictionary else 66.0
	var cc := _at(0, 0)
	if radar: _clip_arc(c, R0, cc, edge * sc, Color(0.84, 0.75, 0.59, 0.45))
	else: draw_arc(cc, edge * sc, 0, TAU, 64, Color(0.84, 0.75, 0.59, 0.3), 1.5, true)
	# towers
	for t in Nb.v("Towers", "list", []):
		if not t.get("form"): continue
		var p := _at(t.x, t.z)
		if radar and (p - c).length() > R0 - 3: continue
		var col := Color("#ffffff") if t.get("possessed") else Color(0.72, 0.27, 0.2) if t.get("broken") else Color(UI.BRANCH.get(str(Nb.gv(t, "branch", "")), {}).get("color", "#f2e6c7")).lightened(0.25)
		_tower(p, col)
	# the castle
	if not radar or (cc - c).length() < R0 - 5: _keep(cc, 6.5 if radar else 8.0, Color("#ff5a3a") if float(Nb.v("Castle", "hitT", 0.0)) > 0 else Color(1, 0.82, 0.48, 0.85))
	_loot(c, R0)
	_foes(c, R0, sc)
	_edge_glow(c, R0)
	_ahead(c, R0)
	if KsNet.co and KsNet.co.live:   # the other captain; beyond the rim he shows which way
		var m: KsMate = KsNet.co.mate; var p := _at(m.x, m.z)
		if m.post is Tower: p = _at(m.post.x, m.post.z)
		if (p - c).length() > R0 - 5.0: p = c + (p - c).normalized() * (R0 - 5.0)
		draw_circle(p, 5.5, Color(0.03, 0.07, 0.06), true, -1.0, true); draw_circle(p, 4.0, Color("#7dffd0"), true, -1.0, true)
	if radar:
		_radar_top(c, R0, sc); _compass(c, R0)
		return
	# the captain
	if Nb.v("Captain", "g", Nb.v("Captain", "rig")):
		var p := _at(float(Nb.v("Captain", "x", 0.0)), float(Nb.v("Captain", "z", 0.0)))
		draw_circle(p, 5, Color("#ffd27a")); draw_arc(p, 5, 0, TAU, 16, Color(0.08, 0.05, 0.02), 1.5)
	# pings (scouts, earned plots)
	var H := Nb.node("Hud")
	if H:
		for pg in H.pings:
			if pg.t < 0.0: continue   # (its turn has not come yet)
			draw_arc(_at(pg.x, pg.z), 4 + pg.t * 10, 0, TAU, 24, Color(pg.col, 1.0 - pg.t / 2.0), 2)
	_compass(c, R0)

## a tower: a slim pagoda in its branch's colour (barracks, arsenal, magic), so the dial tells what stands where
const PAGODA := [Vector2(-3, 6), Vector2(-3, 1.5), Vector2(-6, 2.5), Vector2(-3, -1), Vector2(-4.5, -1), Vector2(0, -7), Vector2(4.5, -1), Vector2(3, -1), Vector2(6, 2.5), Vector2(3, 1.5), Vector2(3, 6)]
static var _pag := {}
func _tower(p: Vector2, col: Color) -> void:
	if _pag.is_empty():
		var a := PackedVector2Array(PAGODA)
		_pag = {"in": a, "out": Geometry2D.offset_polygon(a, 1.6)[0]}
	draw_set_transform(p)
	draw_colored_polygon(_pag.out, Color(0.06, 0.035, 0.02, 0.95)); draw_colored_polygon(_pag["in"], col)
	draw_set_transform(Vector2.ZERO)

## the castle: a small keep with two roofs
func _keep(p: Vector2, r: float, col: Color) -> void:
	for k in [1.25, 1.0]:
		var q: float = r * k; var cc := Color(0.08, 0.05, 0.03) if k > 1.0 else col
		draw_colored_polygon(PackedVector2Array([p + Vector2(-q, q * 0.1), p + Vector2(0, -q * 0.55), p + Vector2(q, q * 0.1)]), cc)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-q * 0.62, -q * 0.45), p + Vector2(0, -q), p + Vector2(q * 0.62, -q * 0.45)]), cc)
		draw_rect(Rect2(p + Vector2(-q * 0.62, 0), Vector2(q * 1.24, q * 0.8)), cc)

## V6.2 Radar.threat: 0 small fry .. 4 XXL, 5 warlord, 6 boss
static func threat(e: Variant) -> int:
	if e is Foe:
		var f: Foe = e
		return 6 if f.boss else 5 if f.warlord else int(SIZE_W.get(f.def.get("size", "S"), 0))
	if e.get("boss"): return 6
	if e.get("warlord"): return 5
	return int(SIZE_W.get(e.def.size if e.get("def") else "S", 0))

func _hidden(e: Variant) -> bool:
	if e is Foe: return (e as Foe).smoke and (e as Foe).reveal_t <= 0.0 and not _detect
	return bool(e.get("smoke")) and float(Nb.gv(e, "reveal_t", 0.0)) <= 0.0 and not _detect

# the foes sorted for one draw, in one pass over the horde (_scan). A cell = one square of the field: how many foes, where on
# average, and the foes themselves up to MH.min (past that it is a red patch, and the foes are not drawn one by one)
var _cell_of := {}                    # square -> index in the arrays below
var _cn := PackedInt32Array(); var _cx := PackedFloat64Array(); var _cz := PackedFloat64Array(); var _cl: Array[Array] = []
var _big: Array = []
var _lone: Array = []                 # small foes of no patch, when KsHud did the scan
var plain := false                    # a test: scan in GDScript
var _hunting := false

func _view(c: Vector2) -> PackedFloat64Array:
	return PackedFloat64Array([_hw, centre.x, centre.y, _cs, _sn, _sc, c.x, c.y])

func _scan(c: Vector2, sc: float) -> void:
	_many = Nb.v("Enemies", "list", []).size()
	_lone = []
	_cell_of.clear(); _cn.clear(); _cx.clear(); _cz.clear(); _cl.clear(); _big.clear()
	_raw.fill(0)
	var Th: Variant = Nb.v("Game", "threat")
	_hunting = Th != null and bool(Th.get("hunting"))
	var cz := maxf(float(MH.cell), 7.0 / maxf(0.05, sc))
	var least := int(MH.min)
	var N := int(EG.n)
	var WT: Dictionary = EG.w
	var wb := float(EG.boss); var ww := float(EG.warlord)
	var ox := _hw - c.x; var oy := _hw - c.y
	if not plain:   # the same in C++ (KsHud.scan): the lone foes come out sorted already
		var got := KsHud.scan(Nb.v("Enemies", "list", []), _view(c), WT, wb, ww, N, cz, least, _detect, _hunting)
		if not got.is_empty():
			_cn = got[0]; _cx = got[1]; _cz = got[2]; _lone = got[3]; _big = got[4]; _raw = got[5]
			return
	for e in Nb.v("Enemies", "list", []):
		if not e.alive: continue
		var ex: float; var ez: float; var th: int; var w := 0.0
		if e is Foe:
			var f: Foe = e
			ex = f.x; ez = f.z
			th = 6 if f.boss else 5 if f.warlord else int(SIZE_W.get(f.size, 0))
			if not f.untargetable and (not f.smoke or f.reveal_t > 0.0 or _detect):   # smoke-veiled foes don't glow
				w = wb if f.boss else ww if (f.warlord or f.brute or f.heart_boss) else float(WT.get(f.size, 1.0)) * (f.scale if f.scale > 1.3 else 1.0)
		else:
			ex = e.x; ez = e.z; th = threat(e)
			if not e.get("untargetable") and not _hidden(e):
				var sk := float(e.get("scale")) if e.get("scale") != null and float(e.get("scale")) > 1.3 else 1.0
				w = wb if e.get("boss") else ww if (e.get("warlord") or e.get("brute") or e.get("heart_boss")) else float(WT.get(e.def.size, 1.0)) * sk
		if w > 0.0:   # batch 41: how much is coming from each side (_edge_glow)
			var dx := ex - centre.x; var dz := ez - centre.y
			_raw[mini(N - 1, int(fposmod(atan2(oy - (dx * _sn + dz * _cs) * _sc, ox - (dx * _cs - dz * _sn) * _sc) / TAU, 1.0) * N))] += w
		if _hunting or th >= 2 or (e is Foe and e.id == "golden"): _big.append(e); continue
		var k := (floori(ex / cz) + 32768) * 65536 + floori(ez / cz) + 32768
		var i: int = _cell_of.get(k, -1)
		if i < 0:
			i = _cn.size(); _cell_of[k] = i
			_cn.append(0); _cx.append(0.0); _cz.append(0.0); _cl.append([])
		_cn[i] += 1; _cx[i] += ex; _cz[i] += ez
		if _cn[i] < least: _cl[i].append(e)

## V6.2 mapFoes (batch 39): hordes merge into a red patch with a count, lone foes are dots, L and bigger keep their shapes,
## the last few foes of a wave (Threat.left() <= HUNT_AT) are ringed in gold, and those off the map sit as pips on its rim
func _foes(c: Vector2, R0: float, sc: float) -> void:
	_scan(c, sc)
	var lone := []
	var hunting := _hunting
	var f := Kit.serif_b if Kit.serif_b else get_theme_default_font()
	for i in _cn.size():
		var n := _cn[i]
		if n < int(MH.min):
			lone.append_array(_cl[i]); continue
		var p := _at(_cx[i] / n, _cz[i] / n)
		if _rim(c, R0, p, Color(1, 0.27, 0.16, 0.95), 4): continue
		var r := 4.5 + sqrt(n) * 1.6
		draw_circle(p, r, Color(0.78, 0.12, 0.04, 0.3))
		draw_circle(p, r * 0.65, Color(0.86, 0.16, 0.08, 0.7))
		draw_circle(p, r * 0.35, Color(1, 0.27, 0.16, 0.95))
		draw_string_outline(f, p + Vector2(-r, 4), str(n), HORIZONTAL_ALIGNMENT_CENTER, r * 2, 11, 3, Color(0.12, 0.02, 0.01, 0.9))
		draw_string(f, p + Vector2(-r, 4), str(n), HORIZONTAL_ALIGNMENT_CENTER, r * 2, 11, Color("#fff4e8"))
	if not _lone.is_empty(): KsHud.dots(self, _lone, _view(c), R0, _detect)
	for e in lone:
		var p := _at(e.x, e.z)
		if (p - c).length() > R0: continue
		glyph(p, e)
	for e in _big:
		var p := _at(e.x, e.z)
		var col := Color("#ff2a1a") if e.get("boss") else Color("#ffc23a") if hunting or (e is Foe and e.id == "golden") else Color("#ff7a4a")
		if _rim(c, R0, p, col, 5 if (e.get("boss") or e.get("warlord")) else 3.5): continue
		if hunting and not (e is Foe and e.id == "golden"): draw_arc(p, 7, 0, TAU, 20, Color("#ffc23a"), 2.2, true)
		glyph(p, e)

## V6.2 Radar.glyph: a foe's mark by its threat (dot, triangle, diamond, ringed diamond, crown)
func glyph(p: Vector2, e: Variant) -> void:
	if e is Foe and e.id == "golden":   # a bright coin
		draw_circle(p, 5.0, Color("#3a2306")); draw_circle(p, 4.0, Color("#ffcf4a")); draw_circle(p, 2.0, Color("#fff3c4")); return
	if _hidden(e): draw_circle(p, 1.5, Color(0.67, 0.67, 0.75, 0.45)); return
	var th := threat(e)
	var sz: String = e.def.size if e.get("def") else "S"
	var dark := Color("#2a0805")
	if th == 0: draw_circle(p, 1.2 if sz == "XS" else 1.6, Color("#e8d3c2") if sz == "XS" else Color("#ffd6b8")); return
	if th == 1: draw_circle(p, 2.4, Color("#ffa070")); return
	if th == 2:
		var s := 3.6
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.9, s * 0.7), p + Vector2(-s * 0.9, s * 0.7)]), Color("#ff7a4a")); return
	if th <= 4:
		var s := 4.4 if th == 3 else 5.6
		var pts := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)])
		draw_colored_polygon(pts, Color("#ff5a3a") if th == 3 else Color("#ff3a2a"))
		draw_polyline(pts + PackedVector2Array([pts[0]]), dark, 1.0)
		if th == 4: draw_arc(p, s + 2.5, 0, TAU, 20, Color(1, 0.31, 0.2, 0.7), 1.0, true)
		return
	var s := 6.0 if th == 5 else 7.5
	var cr := PackedVector2Array([p + Vector2(-s, s * 0.6), p + Vector2(-s, -s * 0.3), p + Vector2(-s * 0.5, s * 0.1), p + Vector2(0, -s * 0.8),
		p + Vector2(s * 0.5, s * 0.1), p + Vector2(s, -s * 0.3), p + Vector2(s, s * 0.6)])
	draw_colored_polygon(cr, Color("#ffb43a") if th == 5 else Color("#ff2a1a"))
	draw_polyline(cr + PackedVector2Array([cr[0]]), dark, 1.0)

func _rim(c: Vector2, R0: float, p: Vector2, col: Color, r: float) -> bool:
	var d := p - c
	if d.length() <= R0 - 2: return false
	draw_circle(c + d.normalized() * (R0 - 5), r, col)
	return true

## the break: a red arrowhead on the rim for every side the next wave comes from
func _ahead(c: Vector2, R0: float) -> void:
	if str(Nb.v("Battle", "state", "")) != "between": return
	var wd: Variant = Nb.v("Battle", "next_wave")
	if not (wd is Dictionary) or wd.is_empty(): return
	var gs := {}
	for g in wd.get("groups", []): gs[int(g.gate)] = true
	if wd.get("boss") != null: gs[int(wd.get("boss_gate", 0))] = true
	var k := 1.45 * (1.0 + 0.14 * sin(Time.get_ticks_msec() / 1000.0 * 4.0))
	for gi in gs:
		var w: Vector2 = Game.sector_point(gi)
		var d := (_at(w.x * 3.0, w.y * 3.0) - _at(0, 0)).normalized()   # the side it lies on, whatever he stands near
		var p := c + d * (R0 - 14); var q := d.orthogonal()
		var pts := PackedVector2Array([p - d * 8 * k, p + (d * 6 + q * 8) * k, p + d * 2 * k, p + (d * 6 - q * 8) * k])
		draw_colored_polygon(pts, Color(1, 0.3, 0.16, 0.95))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.08, 0.03, 0.02, 0.9), 1.5, true)

## batch 41: the rim burns red toward the foes, brighter the more there are (eased: up fast, down slowly); _scan summed _raw
func _edge_glow(c: Vector2, R0: float) -> void:
	var N := int(EG.n)
	var K: Array = EG.blur
	var h := (K.size() - 1) / 2
	var dt := _glow_dt; _glow_dt = 0.0
	for i in N:
		var w := 0.0
		for j in K.size(): w += K[j] * _raw[(i + j - h + N) % N]
		var k := 9.0 if w > _ev[i] else 2.2
		_ev[i] += (w - _ev[i]) * (1.0 - exp(-k * clampf(dt, 0.0, 0.5)))
		var I := 1.0 - exp(-_ev[i] / float(EG.k))
		if I < 0.03: continue
		var a0 := float(i) / N * TAU - 0.003; var a1 := float(i + 1) / N * TAU + 0.003
		var r := R0 - 2 - 1.5 * I
		draw_arc(c, r, a0, a1, 4, Color(1, 0.16, 0.08, 0.18 + 0.3 * I), 6 + 9 * I)
		draw_arc(c, r, a0, a1, 4, Color(1, (36 + 34 * I * I) / 255.0, (22 + 14 * I * I) / 255.0, 0.35 + 0.65 * I), 2 + 3.5 * I)

## the radar's own marks: the view cone, the captain at the centre, and past the banners a big arrow home to the fortress
func _radar_top(c: Vector2, R0: float, _sc: float) -> void:
	var cone := PackedVector2Array([c])
	for i in 9:
		var a := -PI / 2 - 0.6 + 1.2 * i / 8.0
		cone.append(c + Vector2(cos(a), sin(a)) * R0)
	draw_colored_polygon(cone, Color(0.45, 0.85, 1.0, 0.12))
	draw_circle(c, 3, Color("#e8fbff"))
	var edge := float(KsData.table("play").get("edge", 66)) if KsData.table("play") is Dictionary else 66.0
	if centre.length() > edge + 1:
		var h := _at(0, 0)
		var d := h - c
		var inr := d.length() <= R0 - 14
		var e := h if inr else c + d.normalized() * (R0 - 12)
		var pk := 1.5 * (1.0 + 0.18 * sin(Time.get_ticks_msec() / 1000.0 * 6.0))
		var a := d.angle()
		var pts := PackedVector2Array()
		for q in [Vector2(10, 0), Vector2(-6, -8), Vector2(-2, 0), Vector2(-6, 8)]:
			pts.append(e + q.rotated(a) * pk)
		draw_colored_polygon(pts, Color("#ffd27a"))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.08, 0.05, 0.02, 0.9), 2)

## relics (pulsing gold dots) and upgrade pickups (a pulsing plus in their rarity's colour; on the radar, off-disc ones sit on
## the rim, batch 17)
func _loot(c: Vector2, R0: float) -> void:
	var L := Nb.node("Loot")
	if L == null: return
	var T := Time.get_ticks_msec() / 1000.0
	for r in L.relics:
		var p := _at(r.x, r.z)
		if radar and (p - c).length() > R0 - 4: continue
		draw_circle(p, 4 + sin(T * 5), Color("#ffe9a0"))
	var RAR: Dictionary = KsData.table("rarity")
	for g in L.gears:
		if not g.tok: continue
		var col := Color(RAR.get(Nb.do("Armory", "gear", [g.id], {}).get("rarity", "token"), RAR.token).col)
		var p := _at(g.x, g.z)
		var sz := 4 + sin(T * 6)
		if radar and (p - c).length() > R0 - 5:
			p = c + (p - c).normalized() * (R0 - 5); sz = 4
		draw_rect(Rect2(p - Vector2(sz, 1.5), Vector2(sz * 2, 3)), col)
		draw_rect(Rect2(p - Vector2(1.5, sz), Vector2(3, sz * 2)), col)

## an arc clipped to the radar's disc (drawn in short pieces, only those inside)
func _clip_arc(c: Vector2, R0: float, o: Vector2, r: float, col: Color) -> void:
	var n := 96
	for i in n:
		if i % 2: continue   # dashed, like V6.2's banner line
		var a0 := TAU * i / n; var a1 := TAU * (i + 1) / n
		var p0 := o + Vector2(cos(a0), sin(a0)) * r; var p1 := o + Vector2(cos(a1), sin(a1)) * r
		if (p0 - c).length() < R0 and (p1 - c).length() < R0: draw_line(p0, p1, col, 1.5, true)
