extends Control
## V6.2's strategic minimap (batch 39/41): the whole field turned with the camera. Hordes merge into one red patch with a
## count, lone foes are dots, big ones are larger marks, the last few of a wave ringed in gold; the rim glows red toward the
## foes (EDGE_GLOW: brighter the more there are). Click = look there (Cam.focus), right-click = send the captain.

var EG: Dictionary = KsData.table("edge_glow")
var MH: Dictionary = KsData.table("map_horde")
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

func yaw() -> float:
	if radar and follow == "Possess": return float(Nb.v("Possess", "yaw", 0.0)) + PI
	if radar: return float(Nb.v("Captain", "cam_yaw", Nb.v("Captain", "camYaw", 0.0))) + PI
	var y: Variant = Nb.v("Cam", "yaw")
	if y != null: return float(y)
	var cam := get_viewport().get_camera_3d()
	return cam.global_rotation.y if cam else 0.0

func to_map(x: float, z: float) -> Vector2:
	var W := size.x
	var sc := (W / 2 - 6) / span
	var a := yaw() + PI
	var cs := cos(a); var sn := sin(a)
	x -= centre.x; z -= centre.y
	var rx := x * cs - z * sn; var rz := x * sn + z * cs
	return Vector2(W / 2 - rx * sc, W / 2 - rz * sc)

func to_world(p: Vector2) -> Vector2:
	var W := size.x
	var sc := (W / 2 - 6) / span
	var rx := -(p.x - W / 2) / sc; var rz := -(p.y - W / 2) / sc
	var a := yaw() + PI
	var cs := cos(a); var sn := sin(a)
	return Vector2(rx * cs + rz * sn, -rx * sn + rz * cs) + centre

func _gui_input(ev: InputEvent) -> void:
	if radar: return
	if ev is InputEventMouseButton and ev.pressed:
		var w := to_world(ev.position)
		if ev.button_index == MOUSE_BUTTON_RIGHT:
			if Nb.do("Captain", "moveTo", [w.x, w.y], false): Nb.sfx("ui")
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			Nb.do("Cam", "focus", [w.x, w.y])
		accept_event()

func _process(dt: float) -> void:
	if not radar or not is_visible_in_tree(): return
	_rt -= dt
	if _rt <= 0.0: _rt = 0.066; queue_redraw()   # V6.2 redraws the radar ~15 times a second

func _draw() -> void:
	if radar:
		span = 42.0
		var a: Variant = Nb.v("Possess", "active") if follow == "Possess" else null
		if a != null: centre = Vector2(float(a.x), float(a.z))
		else: centre = Vector2(float(Nb.v("Captain", "x", 0.0)), float(Nb.v("Captain", "z", 0.0)))
	var W := size.x
	var c := Vector2(W / 2, W / 2)
	var R0 := W / 2 - 6
	var sc := R0 / span
	if radar:
		draw_circle(c, R0 + 2, Color(0.45, 0.85, 1.0, 0.4))
		draw_circle(c, R0, Color(0.03, 0.08, 0.1, 0.62))
		draw_arc(c, 12.0 * sc, 0, TAU, 48, Color(0.45, 0.85, 1.0, 0.35), 1.0, true)   # the leap range
		for g in Nb.v("World", "gates", []):
			var gp := to_map(float(Nb.gv(g, "x", 0.0)), float(Nb.gv(g, "z", 0.0)))
			if (gp - c).length() < R0: draw_rect(Rect2(gp - Vector2(3, 3), Vector2(6, 6)), Color(0.67, 0.43, 0.35, 0.8))
	else:
		draw_circle(c, R0 + 3, Color(Kit.GOLD, 0.45))
		draw_circle(c, R0, Color(0.04, 0.055, 0.05, 0.86))
	# the banner line
	var edge := float(KsData.table("play").get("edge", 66)) if KsData.table("play") is Dictionary else 66.0
	var cc := to_map(0, 0)
	if radar: _clip_arc(c, R0, cc, edge * sc, Color(0.84, 0.75, 0.59, 0.45))
	else: draw_arc(cc, edge * sc, 0, TAU, 64, Color(0.84, 0.75, 0.59, 0.3), 1.5, true)
	# towers
	for t in Nb.v("Towers", "list", []):
		if not t.get("form"): continue
		var p := to_map(t.x, t.z)
		if radar and (p - c).length() > R0 - 3: continue
		var col := Color("#74d9ff") if t.get("possessed") else Color(0.6, 0.27, 0.23, 0.7) if t.get("broken") else Color(0.78, 0.77, 0.73, 0.6)
		draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), col)
	# the castle
	if not radar or (cc - c).length() < R0 - 5: draw_circle(cc, 5 if radar else 7, Color("#ff5a3a") if float(Nb.v("Castle", "hitT", 0.0)) > 0 else Color(1, 0.82, 0.48, 0.85))
	_loot(c, R0)
	_foes(c, R0, sc)
	_edge_glow(c, R0)
	if radar:
		_radar_top(c, R0, sc)
		return
	# the captain
	if Nb.v("Captain", "g", Nb.v("Captain", "rig")):
		var p := to_map(float(Nb.v("Captain", "x", 0.0)), float(Nb.v("Captain", "z", 0.0)))
		draw_circle(p, 5, Color("#ffd27a")); draw_arc(p, 5, 0, TAU, 16, Color(0.08, 0.05, 0.02), 1.5)
	# pings (scouts, earned plots)
	var H := Nb.node("Hud")
	if H:
		for pg in H.pings:
			draw_arc(to_map(pg.x, pg.z), 4 + pg.t * 10, 0, TAU, 24, Color(pg.col, 1.0 - pg.t / 2.0), 2)
	# north
	var n := to_map(0, -span * 0.92)
	draw_string(Kit.serif if Kit.serif else get_theme_default_font(), n - Vector2(4, -4), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(Kit.GOLD2, 0.7))

func _foes(c: Vector2, R0: float, sc: float) -> void:
	var cells := {}
	var big := []
	var lone := []
	var cz := maxf(float(MH.cell), 7.0 / maxf(0.05, sc))
	for e in Nb.v("Enemies", "list", []):
		if not e.alive: continue
		var thr := 6 if e.get("boss") else 5 if e.get("warlord") else int(SIZE_W.get(e.def.size if e.get("def") else "S", 0))
		if thr >= 2: big.append(e); continue
		var k := Vector2i(floori(e.x / cz), floori(e.z / cz))
		if not cells.has(k): cells[k] = {"n": 0, "x": 0.0, "z": 0.0, "l": []}
		var cl: Dictionary = cells[k]
		cl.n += 1; cl.x += e.x; cl.z += e.z; cl.l.append(e)
	var f := Kit.serif_b if Kit.serif_b else get_theme_default_font()
	for cl in cells.values():
		if cl.n < int(MH.min):
			lone.append_array(cl.l); continue
		var p := to_map(cl.x / cl.n, cl.z / cl.n)
		if _rim(c, R0, p, Color(1, 0.27, 0.16, 0.95), 4): continue
		var r := 4.5 + sqrt(cl.n) * 1.6
		draw_circle(p, r, Color(0.86, 0.16, 0.08, 0.35))
		draw_circle(p, r * 0.7, Color(1, 0.27, 0.16, 0.8))
		draw_string_outline(f, p + Vector2(-r, 4), str(cl.n), HORIZONTAL_ALIGNMENT_CENTER, r * 2, 11, 3, Color(0.12, 0.02, 0.01, 0.9))
		draw_string(f, p + Vector2(-r, 4), str(cl.n), HORIZONTAL_ALIGNMENT_CENTER, r * 2, 11, Color("#fff4e8"))
	for e in lone:
		var p := to_map(e.x, e.z)
		if (p - c).length() > R0: continue
		draw_circle(p, 1.6 if e.def.size in ["XS", "S"] else 2.4, Color("#ff7a5a"))
	for e in big:
		var p := to_map(e.x, e.z)
		var col := Color("#ff2a1a") if e.get("boss") else Color("#ff7a4a")
		if _rim(c, R0, p, col, 5 if (e.get("boss") or e.get("warlord")) else 3.5): continue
		var s := 7.0 if e.get("boss") else 5.0 if e.get("warlord") else 3.5
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)]), col)

func _rim(c: Vector2, R0: float, p: Vector2, col: Color, r: float) -> bool:
	var d := p - c
	if d.length() <= R0 - 2: return false
	draw_circle(c + d.normalized() * (R0 - 5), r, col)
	return true

## batch 41: the rim burns red toward the foes, brighter the more there are (eased: up fast, down slowly)
func _edge_glow(c: Vector2, R0: float) -> void:
	var N := int(EG.n)
	_raw.fill(0)
	var WT: Dictionary = EG.w
	for e in Nb.v("Enemies", "list", []):
		if not e.alive or e.get("untargetable"): continue
		var p := to_map(e.x, e.z) - c
		var a := atan2(p.y, p.x)
		var i := mini(N - 1, int(fposmod(a / TAU, 1.0) * N))
		_raw[i] += float(EG.boss) if e.get("boss") else float(EG.warlord) if e.get("warlord") else float(WT.get(e.def.size, 1.0))
	var K: Array = EG.blur
	var h := (K.size() - 1) / 2
	var dt := get_process_delta_time()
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
		var h := to_map(0, 0)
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
		var p := to_map(r.x, r.z)
		if radar and (p - c).length() > R0 - 4: continue
		draw_circle(p, 4 + sin(T * 5), Color("#ffe9a0"))
	var RAR: Dictionary = KsData.table("rarity")
	for g in L.gears:
		if not g.tok: continue
		var col := Color(RAR.get(Nb.do("Armory", "gear", [g.id], {}).get("rarity", "token"), RAR.token).col)
		var p := to_map(g.x, g.z)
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
