extends Node
## Ground: V6.2 batch 47 GROUND MARKS + the burn map + Ripple (game.js 13730-14030), V6.2's names in snake_case, numbers kept.
## (1) MARKS: one instanced draw of small grids lying on the heightfield, each wearing a cell of V6.2's drawn atlas
##     (assets/fx/ground_atlas.png, exported); they age in the shader (shaders/fx/ground_mark.gdshader), free after they are made.
## (2) the BURN MAP: a coarse 448 x 448 map of the field (char, heat) that beams and fire paint; the ground and the meadow read it
##     through the global shader uniform `ks_scorch` (char with a ragged edge, embers, shrivelled grass) and it slowly heals.
## (3) RIPPLES: rings running out over water.
## Stepped by FX.update (its clock is FX.now). Callers: Combat (shot, blast), Towers (beam, ray, miss, zap, pow), Captain (splash).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const ATLAS := preload("res://assets/fx/ground_atlas.png")
const MARK_SH := preload("res://shaders/fx/ground_mark.gdshader")
const RIPPLE_SH := preload("res://shaders/fx/ripple.gdshader")
const STRIDE := 20

var C := {}                    # data/fx_consts.json: GMARK, GCELL, GTINT, GHOT
var GTINT := {}
var GHOT := {}
var cap := 0
var n := 0
var qi := 0
var mm: MultiMesh
var mmi: MultiMeshInstance3D
var mat: ShaderMaterial
var buf := PackedFloat32Array()
var dirty := false
var scorch_a := PackedByteArray()   # V6.2 MAT.scorchA: 448 x 448 x (char, heat)
var scorch_img: Image
var _base := "?"; var _base_m: ShaderMaterial
var scorch_tex: ImageTexture
var live := 0
var _up := 0.0
var _row := 0
var _area := 0
var _cnt := 0
var _alive := 0
var _sdirty := false
var _dr = null
var _dc: Array = [0.06, 0.04, 0.025]
var _sp_t := -9.0
var _gb := {}                  # per-source beam state (V6.2 src._gb)
var ripples: Array = []
var _rmm: MultiMesh
var _rmmi: MultiMeshInstance3D
var _h_tex: ImageTexture
var _has_h := false

func _ready() -> void:
	var f := FileAccess.open("res://data/fx_consts.json", FileAccess.READ)
	if f: C = JSON.parse_string(f.get_as_text())
	GTINT = C.get("GTINT", {}); GHOT = C.get("GHOT", {})
	var N := int(C.get("GMARK", {}).get("n", 448))
	scorch_a.resize(N * N * 2)
	scorch_img = Image.create_from_data(N, N, false, Image.FORMAT_RG8, scorch_a)
	scorch_tex = ImageTexture.create_from_image(scorch_img)
	RenderingServer.global_shader_parameter_set("ks_scorch", scorch_tex)
	var w := KsU.node("World")
	if w and w.has_signal("built"): w.built.connect(func(_i): _height_from_world())
	if w and w.get("built_ok"): _height_from_world()

## World.H (225 x 225 from -112) as a float texture for the marks (and anyone else: global `ks_height`)
func _height_from_world() -> void:
	var w := KsU.node("World")
	var H: PackedFloat32Array = w.get("_H") if w else PackedFloat32Array()
	if H.size() != 225 * 225: _has_h = false; return
	var img := Image.create_from_data(225, 225, false, Image.FORMAT_RF, H.to_byte_array())
	if _h_tex and _h_tex.get_size() == Vector2(225, 225): _h_tex.update(img)
	else: _h_tex = ImageTexture.create_from_image(img)
	RenderingServer.global_shader_parameter_set("ks_height", _h_tex)
	_has_h = true
	if mm == null or cap != int(C.GMARK.cap.get(_tier(), 240)): build()   # now, not at the first mark of a fight (~3 ms)
	if mat: mat.set_shader_parameter("has_h", 1.0)
	if mmi and not mmi.is_inside_tree(): _attach()

func _tier() -> String:
	var p := KsU.node("Perf")
	return str(p.key()) if p and p.has_method("key") else "high"

func _fx() -> Node: return KsU.node("FX")
func _world() -> Node: return KsU.node("World")
func _now() -> float:
	var f := _fx(); return float(f.now) if f else 0.0
func _gy(x: float, z: float) -> float: return KsU.ground_y(x, z)
func _built() -> bool:
	var w := _world(); return w != null and bool(w.get("built_ok"))
func _wet(x: float, z: float, m := 0.0) -> bool:
	var w := _world(); return w != null and w.wet_at(x, z, m) and not w.on_bridge(x, z)

func _attach() -> void:
	var f := _fx()
	var parent: Node = f.root if f and f.get("root") else self
	if mmi.get_parent() == null: parent.add_child(mmi)

func build() -> void:
	var key := _tier()
	cap = int(C.GMARK.cap.get(key, 240)); var sg := int(C.GMARK.seg.get(key, 6))
	if mmi: mmi.queue_free()
	var pm := PlaneMesh.new(); pm.size = Vector2(1, 1); pm.subdivide_width = sg - 1; pm.subdivide_depth = sg - 1
	mat = ShaderMaterial.new(); mat.shader = MARK_SH; mat.render_priority = -4
	mat.set_shader_parameter("atlas", ATLAS); mat.set_shader_parameter("has_h", 1.0 if _has_h else 0.0)
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = pm
	mm.instance_count = cap; mm.visible_instance_count = 0; mm.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	mmi = MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat; mmi.custom_aabb = mm.custom_aabb
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	buf = PackedFloat32Array(); buf.resize(cap * 16)
	n = 0; qi = 0
	_attach()

func clear() -> void:
	n = 0; qi = 0
	if mm: mm.visible_instance_count = 0
	if buf.size(): buf.fill(0.0)
	scorch_a.fill(0); _sdirty = true; live = 0
	ripples.clear(); _gb.clear()
	for kk in _shafts: var S: Dictionary = _shafts[kk]; S.at.clear(); S.q = 0; S.up = 0; S.mm.visible_instance_count = 0

## a mark on the ground. o: rot, life (s), tint, glow ([r,g,b] while hot), hot (s it glows), asp (stretch along its own x), y
## marks drawn more than once, so that ten side by side don't look stamped: their cells in the atlas
const ALT := {"blood": [5.0, 12.0, 13.0], "frost": [6.0, 14.0]}
func mark(kind: String, x: float, z: float, size: float, o := {}) -> void:
	if not _built(): return
	var B := KsU.node("Battle")
	if B and B.get("attract") and randf() < 0.5: return
	if _wet(x, z, 0.1): return   # nothing burns on water
	var key := _tier()
	if key == "lite" and not o.get("sure", false) and randf() < 0.35: return
	if mm == null or cap != int(C.GMARK.cap.get(key, 240)): build()
	var now := _now()
	var i := qi
	if size > 1.6:   # a barrage on one spot renews the marks that lie there (it would pile them into one black hole)
		var nf: Object = _fx()._nf if _fx() else null
		if nf:
			var o2: int = nf.mark_slot(buf, n, x, z, size, now)
			if o2 >= 0: i = o2
		var R2 := size * size * 0.1; var m := 0; var o1 := -1; var t1 := 1e9
		for j in (0 if nf else n):
			var b := j * 16; var s2 := buf[b + 3]
			if s2 < size * 0.55 or s2 > size * 1.9: continue
			var dx := buf[b] - x; var dz := buf[b + 2] - z
			if dx * dx + dz * dz > R2 or now - buf[b + 6] > buf[b + 7] * 0.8: continue
			m += 1
			if buf[b + 6] < t1: t1 = buf[b + 6]; o1 = j
		if m >= 2: i = o1
	var T: Array = o.get("tint", GTINT.get("char", [0.034, 0.028, 0.023])); var G = o.get("glow")
	var y: float = float(o.y) if o.has("y") else _gy(x, z)
	if i == qi: qi = (qi + 1) % cap
	n = maxi(n, i + 1)
	var k := i * 16
	buf[k] = x; buf[k + 1] = y; buf[k + 2] = z; buf[k + 3] = size
	buf[k + 4] = float(o.rot) if o.has("rot") else randf() * TAU; buf[k + 5] = ALT[kind][randi() % ALT[kind].size()] if ALT.has(kind) else float(C.GCELL.get(kind, 0)); buf[k + 6] = now; buf[k + 7] = float(o.get("life", 12)) * (0.9 + randf() * 0.2)
	buf[k + 8] = T[0]; buf[k + 9] = T[1]; buf[k + 10] = T[2]; buf[k + 11] = float(o.asp) if o.has("asp") else 0.82 + randf() * 0.4 if ALT.has(kind) else 1.0
	buf[k + 12] = float(G[0]) if G is Array else 0.0; buf[k + 13] = float(G[1]) if G is Array else 0.0; buf[k + 14] = float(G[2]) if G is Array else 0.0
	buf[k + 15] = float(o.get("hot", 1.6)) if G is Array else 0.0
	dirty = true

## char and heat into the burn map: a disc of radius r round (x, z)
func burn(x: float, z: float, r: float, ch: float, heat: float) -> void:
	if not _built() or _tier() == "lite": return
	var w := _world()
	if w.wet_at(x, z, 0.3): return
	var N := int(C.GMARK.n); var half := float(C.GMARK.half); var s := N / (half * 2)
	var cx := (x + half) * s; var cz := (z + half) * s; var rr := maxf(0.8, r * s)
	var i0 := maxi(0, floori(cx - rr)); var i1 := mini(N - 1, ceili(cx + rr)); var j0 := maxi(0, floori(cz - rr)); var j1 := mini(N - 1, ceili(cz + rr))
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var dx := i + 0.5 - cx; var dz := j + 0.5 - cz; var d := sqrt(dx * dx + dz * dz) / rr
			if d >= 1: continue
			var kq := 1.0 - d * d; var o := (j * N + i) * 2; var c0 := scorch_a[o]
			scorch_a[o] = mini(215, int(c0 + ch * kq * 255 * maxf(0.15, 1.0 - c0 / 230.0)))
			if heat > 0: scorch_a[o + 1] = maxi(scorch_a[o + 1], mini(255, int(heat * kq * 255)))
	_sdirty = true; live = 1

func step(dt: float) -> void:
	var now := _now()
	if mat:
		mat.set_shader_parameter("now", now)
		var w := _world(); var rk: String = str(w.region.get("base", "")) if w else ""
		if rk != _base or mat != _base_m: _base = rk; _base_m = mat; mat.set_shader_parameter("grows", 0.0 if rk == "ash" else 1.0)
		if dirty:
			dirty = false
			RenderingServer.multimesh_set_buffer(mm.get_rid(), buf)   # 12 transform floats (rows) + 4 colour (glow)
			mm.visible_instance_count = n
		mmi.visible = n > 0
	_ripples(dt)
	_shaft_step(now)
	# the burn map heals: one sixteenth of its rows each tick; uploaded at most 7 times a second
	if not live: return
	_up -= dt
	if _up > 0: return
	_up = 0.14
	var N := int(C.GMARK.n); var rows := N / 16; var hl := mini(26, 6 + _area / 900)   # the more of the field is burnt, the faster it heals
	if _row == 0: _area = _cnt; _cnt = 0
	var any := false
	var o := _row * rows * N * 2; var e := (_row * rows + rows) * N * 2
	while o < e:
		var c := scorch_a[o]
		if c: any = true; _cnt += 1; scorch_a[o] = c - hl if c > hl else 0
		var h := scorch_a[o + 1]
		if h: any = true; scorch_a[o + 1] = h - 70 if h > 70 else 0
		o += 2
	_row = (_row + 1) % 16
	_alive = 18 if any else _alive - 1
	if _alive <= 0: live = 0
	if any or _sdirty:
		_sdirty = false
		scorch_img = Image.create_from_data(N, N, false, Image.FORMAT_RG8, scorch_a); scorch_tex.update(scorch_img)   # a new Image each time: the render thread may still be reading the last (KsGlyphs)

# ---- what each kind of blow leaves -------------------------------------------------------------------------------------------
## how far along a tower is (0 a fresh first-tier tower .. 4 a vowed, much-reinforced one)
func pow_of(t: Variant) -> float:
	if not (t is Object) or t.get("form") == null or not t.has_method("vpw"): return 1.0
	return clampf((float(t.level) - 1) * 0.6 + t.vpw() * 0.085 + (0.8 if t.get("god_on") else 0.0), 0, 4)

func _src_t(p: Variant) -> float:
	var src = KsU.g(p, &"src")
	if src is Object and src.get("form") != null: return pow_of(src)
	return 1.6 if KsU.g(p, &"manual", false) else 1.0

## a straight shot that met the ground (Combat.step)
func shot(p: Variant, x: float, z: float) -> void:
	var kk := str(KsU.g(p, &"kind", "")); var T := _src_t(p); var y := _gy(x, z); var F := _fx()
	var own := bool(KsU.g(p, &"manual", false))   # he fired it himself
	if _wet(x, z):
		if own: splash(x, z, 0.4)
		elif F and F.spend(1): plop(x, y, z, 0.6 + float(KsU.g(p, &"radius", 0.2)))
		return
	KsHitFx.earth(kk, x, y, z, T, own, Vector3(float(KsU.g(p, &"vx", 0.0)), float(KsU.g(p, &"vy", 0.0)), float(KsU.g(p, &"vz", 0.0))))
	var fast := kk == "bullet" or kk == "pellet"
	if fast and not own and F and not F.spend(0.7): return
	leave(kk, x, z, T)
	if kk in SHAFT: stick(kk, Vector3(x, y, z), Vector3(float(KsU.g(p, &"vx", 0.0)), float(KsU.g(p, &"vy", -1.0)), float(KsU.g(p, &"vz", 0.0))), float(KsU.g(p, &"scl", 1.0)))
	if F == null: return
	if fast:
		if T > 2.2: F.sparks(x, y + 0.1, z, 2, 4, [4, 2.2, 0.8], 0.3, 0.05)
	elif kk == "shard" or kk == "shardFrost": F.sparks(x, y + 0.15, z, 3, 4, [1.4, 2.4, 3.2], 0.3, 0.06)
	elif kk.begins_with("shard"): F.sparks(x, y + 0.15, z, 3, 4, [3, 1.4, 0.6], 0.3, 0.06)
	elif kk == "blood": F.sparks(x, y + 0.1, z, 4, 4, [2.6, 0.1, 0.16], 0.35, 0.07)

## the .50's round goes into the earth (v = its flight): a furrow ripped open along its line, a deep crater, cracks far round it that glow for some
## seconds, and a tall spout of earth. Two or three at once is all there ever is: one shot in two seconds
func rail(x: float, z: float, v: Vector3) -> void:
	var y := _gy(x, z); var F := _fx(); var d := v.normalized(); var hl := maxf(1e-3, Vector2(d.x, d.z).length()); var ux := d.x / hl; var uz := d.z / hl
	if _wet(x, z):
		splash(x, z, 1.6); var wk: int = _world().wet_k(x, z); y = _world().water_at(x, z)   # 2 = lava, 3 = ice (chips, no water to throw up)
		if wk == 3: return
		if wk != 2: spray(x, y, z, 1.6, 10)
		elif F: F.sparks(x, y + 0.2, z, 22, 10, [4, 1.4, 0.3], 0.8, 0.11, 1.0)
		for i in 3: ripple(x, y + 0.05, z, 0.4, 5.0 + i * 1.5, 1.0 + i * 0.25, [4, 1.1, 0.25] if wk == 2 else [0.6, 0.8, 0.95], 0.5, i * 0.12)
		return
	var hot := [0.5, 1.9, 2.9]; var skid := clampf(hl * hl, 0.0, 1.0)   # a steep shot digs, a flat one ploughs
	var len_ := 3.0 + 5.0 * skid
	if hl > 0.35: mark("line", x - ux * len_ * 0.36, z - uz * len_ * 0.36, 2.2, {"rot": atan2(uz, ux), "asp": len_ / 2.2, "sure": true, "life": 22, "tint": GTINT.earth, "glow": hot, "hot": 2.6})
	# (their sizes lie so far apart that mark() does not take one for an older one of the same spot: it renews those)
	mark("crater", x, z, 8.6, {"sure": true, "life": 26, "tint": GTINT.char, "glow": hot, "hot": 3.2})
	mark("crack", x + ux * 0.4, z + uz * 0.4, 11.0, {"sure": true, "life": 24, "tint": GTINT.char})
	mark("lava", x + ux * 0.2, z + uz * 0.2, 4.5, {"sure": true, "life": 24, "tint": GTINT.char, "glow": hot, "hot": 4.5})
	burn(x, z, 3.0, 0.9, 0.0)   # the grass is blown off the crater and singed along the furrow
	if hl > 0.35: for i in 5: burn(x - ux * len_ * 0.17 * i, z - uz * len_ * 0.17 * i, 1.0, 0.6, 0.0)
	KsHitFx.sound("hitEarthBig", x, z, true, 1.0)
	if F == null: return
	F.pri += 1
	var G := dirt(); var g: float = (G[0] + G[1] + G[2]) * 0.9; var D := [G[0] * 0.9 + g * 0.75, G[1] * 0.9 + g * 0.66, G[2] * 0.9 + g * 0.55]   # dry dust, paler than the earth it comes from
	for i in 18:   # the spout: up, and on along the flight
		var h := i / 17.0; var a := randf() * TAU; var w := (0.5 + randf() * 1.3) * (1.0 - h * 0.45)
		F.alpha.add(x + cos(a) * w * 0.4, y + 0.2, z + sin(a) * w * 0.4, ux * (1.0 + h) + cos(a) * w, 2.0 + h * 8.0, uz * (1.0 + h) + sin(a) * w, 0.8 + h * 0.5 + randf() * 0.3, 0.35, 1.3 + randf() * 1.1, D, 0.4, null, 5.0, 1.0, 0, randf() * 6)
	for i in 8:   # and dust running out over the ground
		var a := TAU * i / 8.0 + randf() * 0.5
		F.alpha.add(x + cos(a) * 0.7, y + 0.25, z + sin(a) * 0.7, cos(a) * 4.5, 0.5, sin(a) * 4.5, 1.1, 0.5, 1.8, D, 0.42, null, 0, 2.2, 0, randf() * 6)
	for i in 22:   # clods
		var a := randf() * TAU; var o := 1.0 + randf() * 3.4
		F.ink.add(x, y + 0.15, z, ux * 1.6 + cos(a) * o, 4.0 + randf() * 6.5, uz * 1.6 + sin(a) * o, 1.0, 0.14 + randf() * 0.2, 0.1, G, 0.95, G, 13, 0.3, 0, randf() * 6)
	F.sparks(x, y + 0.2, z, 14, 9, [0.8, 2.6, 3.4], 0.5, 0.09, 0.9)
	F.ring(x, y + 0.12, z, 3.6, [0.5, 1.6, 2.1], 0.35); F.light(x, y + 1.0, z, 9, hot, 0.25, 1.0)
	F.pri -= 1
	F._shake_at(0.22, x, z)

## the mark a straight shot leaves in the earth, by its kind
func leave(kk: String, x: float, z: float, T := 1.0) -> void:
	var fast := kk == "bullet" or kk == "pellet"
	if fast or kk in ["knife", "shuriken", "stone"]: mark("hole", x, z, (0.42 if fast else 0.34) + T * 0.06, {"life": 7})
	elif kk in SHAFT:
		mark("hole", x, z, 1.1 if kk == "spear" else 0.55, {"life": 8, "tint": GTINT.earth})
		if kk == "spear": mark("crack", x, z, 1.6 + T * 0.4, {"life": 9, "tint": GTINT.earth})
	elif kk.begins_with("shard"):
		var fr := kk == "shardFrost" or kk == "shard"
		mark("frost" if fr else "slash", x, z, 0.9 + T * 0.15, {"life": 7, "tint": GTINT.frost if fr else GTINT.char, "glow": GHOT.frost if fr else (GHOT.gold if kk == "shardStar" else GHOT.blood), "hot": 1.4})
	elif kk == "void": mark("void", x, z, 1.5 + T * 0.35, {"life": 9, "tint": GTINT.void, "glow": GHOT.void, "hot": 1.8})
	elif kk == "blood": mark("blood", x, z, 1.2 + T * 0.2, {"life": 9, "tint": GTINT.blood, "glow": GHOT.blood, "hot": 1.2})
	elif kk == "orb": mark("zap", x, z, 1.0 + T * 0.2, {"life": 6, "glow": [0.4, 1.8, 1.5], "hot": 1.1})
	elif kk == "zap": mark("zap", x, z, 1.1 + T * 0.2, {"life": 6, "glow": GHOT.zap, "hot": 0.8})
	elif kk == "talisman": mark("scorch", x, z, 0.8 + T * 0.12, {"life": 6, "glow": GHOT.fire, "hot": 0.9})
	else: mark("hole", x, z, 0.6 + T * 0.08, {"life": 7})

## a shot that struck a foe goes on into the ground behind it, or spills there. (dx, dz) = along the flight, 0 when unknown.
## The towers' own shots share STRUCK marks a second between them, so a surge can't push the craters and scorches out of the ring
const STRUCK := 7.0
const MARKS := ["bullet", "pellet", "snipe", "arrow", "bolt", "spear", "yari", "orb", "talisman", "void", "blood", "shard", "shardFrost", "shardObs", "shardStar", "zap"]
var _st_k := 3.0; var _st_t := 0.0
func struck(kk: String, x: float, y: float, z: float, dx: float, dz: float, T: float, own: bool) -> void:
	if kk not in MARKS: return
	if not own:
		var now := _now(); _st_k = minf(3.0, _st_k + maxf(0.0, now - _st_t) * STRUCK); _st_t = now
		if _st_k < 1.0: return
		_st_k -= 1.0
	var h := y - _gy(x, z)
	if h > 3.5: return   # a flier, or a giant's chest: it never came down
	if dx == 0.0 and dz == 0.0: var a := randf() * TAU; dx = cos(a) * 0.6; dz = sin(a) * 0.6
	var k := 0.7 + h * 0.6 + randf() * 0.7; x += dx * k + (randf() - 0.5) * 0.5; z += dz * k + (randf() - 0.5) * 0.5
	if not _wet(x, z, 0.1): leave(kk, x, z, T * 0.7)

# ---- shafts that stay in the ground ---------------------------------------------------------------------------------------------
## an arrow, bolt or spear that missed stands in the field for a while, then sinks away. One draw per kind, a ring of STUCK places: a storm of arrows
## replaces the oldest, it never adds to the picture
const SHAFT := ["arrow", "bolt", "spear", "yari"]
const STUCK := 40
const STAND := 9.0      # seconds it stands
const SINK := 1.2       # and it takes this long to go
var _shafts := {}       # kind -> {mm, mmi, at: [[Transform3D, its time, its length]], q: the next place, up: how many still stand}
func _shaft_draw(kk: String) -> Dictionary:
	var S: Dictionary = _shafts.get(kk, {})
	if not S.is_empty(): return S
	var ps := KsData.model("projectiles", kk); var src: Node = ps.instantiate() if ps else null
	var mi: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0] if src else null
	if mi == null: return {}
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.mesh = mi.mesh; m.instance_count = STUCK; m.visible_instance_count = 0
	var d := MultiMeshInstance3D.new(); d.multimesh = m; d.name = "stuck_" + kk; d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	S = {"mm": m, "mmi": d, "at": [], "q": 0, "up": 0, "len": mi.mesh.get_aabb().size.z}
	var f := _fx(); (f.root if f and f.get("root") else self).add_child(d); src.free()
	_shafts[kk] = S; return S

func stick(kk: String, p: Vector3, v: Vector3, scl := 1.0) -> void:
	if not _built() or _tier() == "lite" or v.length_squared() < 1e-6: return
	var S := _shaft_draw(kk)
	if S.is_empty(): return
	var d := v.normalized()
	if d.y > -0.3: d = Vector3(d.x, -0.3, d.z).normalized()   # (a flat shot still digs in: it must not lie on the grass)
	var b := Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT) * Basis(Vector3.BACK, randf() * TAU)
	var L: float = float(S.len) * scl; var X := Transform3D(b.scaled_local(Vector3.ONE * scl), p - d * L * 0.27)
	var i: int = S.q; S.q = (i + 1) % STUCK
	if i < S.at.size(): S.at[i] = [X, _now(), L]
	else: S.at.append([X, _now(), L])
	S.mm.set_instance_transform(i, X); S.mm.visible_instance_count = S.at.size(); S.mmi.visible = true; S.up = 1

func _shaft_step(now: float) -> void:
	for kk in _shafts:
		var S: Dictionary = _shafts[kk]
		if S.up == 0: continue
		var up := 0; var i := 0
		for a: Array in S.at:
			var t: float = now - float(a[1])
			if t < STAND + SINK + 0.3:
				up += 1
				if t > STAND:
					var X: Transform3D = a[0]; X.origin += X.basis.z.normalized() * float(a[2]) * 0.85 * smoothstep(0.0, 1.0, (t - STAND) / SINK)
					S.mm.set_instance_transform(i, X)
			i += 1
		S.up = up
		if up == 0: S.at.clear(); S.q = 0; S.mm.visible_instance_count = 0; S.mmi.visible = false

## a spurt of earth where something struck: dirt clods and a little dust, thrown back along its flight
func kick(x: float, y: float, z: float, s: float, p: Variant = null) -> void:
	var F := _fx(); if not F: return
	var vx := float(KsU.g(p, &"vx", 0.0)) if p != null else 0.0; var vy := float(KsU.g(p, &"vy", 0.0)) if p != null else 0.0; var vz := float(KsU.g(p, &"vz", 0.0)) if p != null else 0.0
	var l := Vector3(vx, vy, vz).length(); if l < 1e-6: l = 1.0
	var bx := -vx / l * 1.2; var bz := -vz / l * 1.2; var G := dirt()
	F.alpha.add(x, y + 0.12 * s, z, bx * 0.5, 1.2 * s, bz * 0.5, 0.55, 0.22 * s, 0.75 * s, [G[0] * 1.9, G[1] * 1.8, G[2] * 1.6], 0.5, null, 1.2, 1.6, 0, randf() * 6, 1)
	for i in roundi(2 + s * 2): F.ink.add(x, y + 0.08, z, bx + (randf() - 0.5) * 2.4 * s, 1.6 + randf() * 2.6 * s, bz + (randf() - 0.5) * 2.4 * s, 0.5, 0.11 * s, 0.05 * s, G, 0.95, G, 13, 0.4, 0, randf() * 6)

func dirt() -> Array:
	var w := _world(); var reg = w.get("region") if w else null
	if reg != _dr:
		_dr = reg
		var g = reg.get("ground") if reg is Dictionary else null
		var hx := str(g.get("dirt", "#4a3a28")) if g is Dictionary else "#4a3a28"
		var v := KsU.lin(hx); _dc = [v.x * 0.55, v.y * 0.55, v.z * 0.55]
	return _dc

## white water: a few bright billows thrown up, gone in half a second
func spray(x: float, y: float, z: float, s: float, n: int) -> void:
	var F := _fx(); if not F: return
	for i in n: F.alpha.add(x + (randf() - 0.5) * s, y + 0.1, z + (randf() - 0.5) * s, (randf() - 0.5) * 2.4 * s, (2.2 + randf() * 2.6) * s + 0.6, (randf() - 0.5) * 2.4 * s, 0.45 + randf() * 0.25, 0.7 * s, 1.9 * s, [0.86, 0.96, 1.0], 0.42, null, 6, 0.8, 0, randf() * 6, randf() - 0.5, 0.05)

## a splash in the water
func plop(x: float, y: float, z: float, s: float) -> void:
	var w := _world(); var lava: bool = w != null and w.get("region") is Dictionary and bool(w.region.get("lava", false))
	ripple(x, y + 0.03, z, 0.15, 0.6 + 0.8 * s, 0.9, [4, 1.1, 0.25] if lava else [0.78, 0.9, 1], 0.45)
	var F := _fx(); if not F: return
	if lava: F.sparks(x, y + 0.1, z, int(4 + s * 4), 2 + 2 * s, [4, 1.4, 0.3], 0.5, 0.08); return
	for i in int(4 + s * 4): F.drop.add(x, y + 0.05, z, (randf() - 0.5) * 2 * s, 2 + randf() * 3 * s, (randf() - 0.5) * 2 * s, 0.55, 0.11 * s, 0.05, [0.80, 0.93, 1.0], 0.95, null, 12, 0.3, 0.05)
	spray(x, y, z, 0.35 * s, 2)

## a body or a blow into the water: a crown of drops, a sheet of spray, rings running out. Lava spits sparks, ice throws chips.
## Returns false on solid ground
func splash(x: float, z: float, k := 1.0, quiet := false) -> bool:
	var w := _world(); if not w: return false
	var wk: int = w.wet_k(x, z)
	if not wk: return false
	var y: float = w.water_at(x, z); var L := wk == 2; var c := [4, 1.1, 0.25] if L else [0.78, 0.9, 1]
	var now := _now()
	if not quiet and not (now - _sp_t < 0.09):
		_sp_t = now; KsU.sfx("splash", {"x": x, "z": z, "k": k})
	var F := _fx()
	if not F or not F.spend(2): return true
	if wk == 3:
		for i in int(6 + 7 * k): F.chunks.add(x + (randf() - 0.5) * k, y + 0.1, z + (randf() - 0.5) * k, (randf() - 0.5) * 5, 2.5 + randf() * 4, (randf() - 0.5) * 5, 0.06 + randf() * 0.1, [0.75, 0.88, 0.96], 1, 12)
		return true
	for i in (3 if k > 0.6 else 2): ripple(x, y + 0.03, z, 0.15 + 0.2 * k, 0.9 + 1.5 * k * (1 + 0.15 * i), 0.8 + 0.35 * k, c, 0.5 if L else 0.55, i * 0.16)
	if L:
		F.sparks(x, y + 0.2, z, roundi(8 + 8 * k), 4 + 3 * k, [4, 1.4, 0.3], 0.6, 0.1); F.smoke(x, y + 0.2, z, 3, k, [0.3, 0.26, 0.24], 0.4, 1.2, 1.4)
		return true
	var kq := sqrt(k)
	for i in roundi(8 + 18 * k):
		var a := randf() * TAU; var v := 0.5 + randf() * 1.9 * kq; var r := 0.35 * k * randf()
		F.drop.add(x + cos(a) * r, y + 0.05, z + sin(a) * r, cos(a) * v, (1.6 + randf() * 4.4) * kq, sin(a) * v, 0.85, 0.08 + 0.1 * randf() * kq, 0.04, [0.80, 0.93, 1.0], 0.95, null, 13, 0.2, 0.05)
	spray(x, y, z, 0.5 * kq, roundi(2 + 3 * kq))
	if k > 0.45:   # the crown: thin sheets of water thrown up and out
		var nn := roundi(9 + 4 * k)
		for i in nn:
			var a := (i + randf() * 0.7) / nn * TAU; var qc := cos(a); var s := sin(a); var h := (0.5 + randf() * 0.6) * kq; var r0 := 0.24 * kq; var r1 := (0.4 + 0.35 * randf()) * kq; var P: Array = []
			for j in 7:
				var u := j / 6.0; var r := r0 + r1 * u
				P.append_array([x + qc * r, y + h * 4 * u * 0.62 * (1 - u * 0.62), z + s * r])
			F.rib.add(P, 0.035 * kq, [0.5, 0.6, 0.68], 0.2 + 0.12 * randf())
	return true

## an explosion (Combat.splash): r = its blast, kind fire | blast | magic | frost | void
## lv = how whole FX.explosion drew it (blast_lv): one of dozens a second leaves one small mark, and not every one does
func blast(x: float, y: float, z: float, r: float, kind: String, src: Variant = null, lv := 2) -> void:
	var w := _world()
	if w and w.fell and y - _gy(x, z) < 1.6 + r: w.fell.blow(x, z, r * 1.05, minf(4.0, 0.3 + r * 0.32), src != null and KsU.g(src, &"own", false) == true)
	if lv == 0 and randf() > 0.3: return
	if absf(y - _gy(x, z)) > 1.6 + r * 0.35: return   # in the air
	if _wet(x, z): plop(x, _gy(x, z), z, 1 + r * 0.6); return
	var T := pow_of(src) if src is Object and src.get("form") != null else 1.2
	if kind == "void": mark("void", x, z, r * 1.5, {"life": 8, "tint": GTINT.void, "glow": GHOT.void, "hot": 1.5}); return
	if kind == "magic": mark("zap", x, z, r * 1.6, {"life": 8, "glow": [0.5, 1.6, 2.4], "hot": 1.2}); return
	if kind == "frost": mark("frost", x, z, r * 1.6, {"life": 8, "tint": GTINT.frost, "glow": GHOT.frost, "hot": 1.5}); return
	if r < 1.5 or lv < 2: mark("scorch", x, z, r * 1.9, {"life": 9, "glow": GHOT.fire, "hot": 1.2}); return
	mark("crater" if kind == "blast" else "scorch", x, z, r * (1.75 if kind == "blast" else 2.1), {"life": 14 + T * 2, "tint": GTINT.earth if kind == "blast" else GTINT.char, "glow": GHOT.fire, "hot": 2 + T * 0.6})
	if kind == "blast" and r > 2: mark("scorch", x, z, r * 2.3, {"life": 12})
	if T > 2.4 or r > 4: mark("lava", x, z, r * 1.3, {"life": 10 + T, "glow": GHOT.lava, "hot": 4 + T})
	burn(x, z, r * 0.8, 0.5, 0.9 if T > 1.5 else 0.4)
	var F := _fx()
	if kind == "blast" and F and F.spend(2): kick(x, _gy(x, z), z, minf(4, 1 + r * 0.6), null)

## lightning came down here
func zap(x: float, z: float, s: float, T := 1.0) -> void:
	if _wet(x, z): plop(x, _gy(x, z), z, 1); return
	mark("zap", x, z, s * (1.5 + T * 0.25), {"life": 8 + T, "glow": GHOT.zap, "hot": 0.9 + T * 0.35})
	var y := _gy(x, z); var F := _fx(); if not F: return
	if F.spend(0.6): F.sparks(x, y + 0.1, z, 3 + roundi(T * 2), 5, [1.6, 2.6, 4.4], 0.35, 0.06)
	if T > 1.4: F.alpha.add(x, y + 0.2, z, 0, 1, 0, 1.1, 0.3, 1, [0.12, 0.12, 0.14], 0.4, null, -0.3, 1, 0, randf() * 6, 0.6)

## a shot that should have hit someone and didn't: the marksman's miss
func miss(x: float, z: float, T := 1.0, p: Variant = null) -> void:
	var y := _gy(x, z)
	if _wet(x, z): plop(x, y, z, 1.3); return
	mark("hole", x, z, 0.85 + T * 0.14, {"life": 14, "glow": GHOT.fire, "hot": 0.8}); mark("crack", x, z, 1.3 + T * 0.35, {"life": 10, "tint": GTINT.earth})
	KsHitFx.earth("snipe", x, y, z, T, bool(KsU.g(p, &"own", false)), Vector3(float(KsU.g(p, &"vx", 0.0)), float(KsU.g(p, &"vy", 0.0)), float(KsU.g(p, &"vz", 0.0))) if p != null else Vector3.ZERO)
	var F := _fx(); if not F: return
	F.light(x, y + 0.3, z, 3, [4, 2.6, 1.2], 0.12, 0.8)
	F.alpha.add(x, y + 0.15, z, 0, 0.8, 0, 1.6, 0.16, 0.8, [0.16, 0.15, 0.14], 0.45, null, -0.3, 0.8, 0, randf() * 6, 0.5, 0.1)
	if T > 1.6: F.sparks(x, y + 0.1, z, 8, 6, [4, 2.4, 0.9], 0.4, 0.07)

## a BEAM playing on the ground at (x, z) for dt seconds. T = the tower's growth: a wisp of smoke and a singe at first; then it
## scorches a trail and throws sparks; then the ground burns and whoever crosses it catches fire; at the top it runs molten and bursts
func beam(src: Variant, x: float, z: float, dt: float, col: Array, T: float, o := {}) -> void:
	if not _built(): return
	var y := _gy(x, z); var F := _fx(); if not F: return
	if _wet(x, z):
		if randf() < dt * 14: F.steam(x, y + 0.1, z, 0.7)
		return
	var key: int = src.get_instance_id() if src is Object else 0
	var S: Dictionary = _gb.get(key, {})
	if S.is_empty(): S = {"t": 0.0, "z": 0.0, "m": 0.0}; _gb[key] = S
	S.t += dt; S.z -= dt; S.m -= dt
	burn(x, z, 0.75 + T * 0.28, dt * (1.6 + T * 1.5), minf(1.0, 0.35 + T * 0.25) if T > 0.8 else 0.0)
	if randf() < dt * (7 + T * 4): F.alpha.add(x + (randf() - 0.5) * 0.5, y + 0.15, z + (randf() - 0.5) * 0.5, (randf() - 0.5) * 0.5, 1.1 + T * 0.25, (randf() - 0.5) * 0.5, 1.1 + T * 0.15, 0.2 + T * 0.06, 0.8 + T * 0.3, [0.2, 0.18, 0.17], 0.42, null, -0.4, 0.8, 0, randf() * 6, 0.6, 0.08)
	F.light(x, y + 0.4, z, 3 + T, col, 0.1, 0.8)
	if T >= 0.5 and randf() < dt * (14 + T * 12): F.spk.add(x, y + 0.1, z, (randf() - 0.5) * 6, 3 + randf() * (3 + T * 1.5), (randf() - 0.5) * 6, 0.45 + randf() * 0.3, 0.1, 0.03, col, 1, col, 13, 0.8, 0.05)
	if T >= 0.9 and S.m <= 0:
		S.m = 0.3; mark("scorch", x + (randf() - 0.5) * 0.4, z + (randf() - 0.5) * 0.4, 1.5 + T * 0.45, {"life": 9 + T * 2, "glow": o.get("glow", GHOT.fire), "hot": 1.4 + T * 0.4})
	if T >= 1.5:
		if randf() < dt * (10 + T * 5): F.fire(x + (randf() - 0.5) * 1.2, y + 0.05, z + (randf() - 0.5) * 1.2, 1, 0.45 + T * 0.1, 0.5)
		var Cb := get_node_or_null("/root/Combat")
		if S.z <= 0 and src is Object and src.has_method("dmg_mul") and Cb:
			S.z = 0.5; Cb.zone({"kind": "fire", "x": x, "z": z, "r": 1.1 + T * 0.25, "dur": 2 + T * 0.4, "dps": float(o.get("dps", 10)) * (0.5 + 0.2 * T), "dtype": "fire", "src": src, "small": 1})
		var E := get_node_or_null("/root/Enemies")
		if E and Cb: E.for_radius(x, z, 1.3 + T * 0.25, func(e): if not e.kite: Cb.burn(e, 8 + T * 4, 2.2, src))
	if T >= 2.6 and S.t > 0.8:
		S.t = 0; mark("lava", x, z, 2.2 + T * 0.4, {"life": 8, "glow": o.get("glow", GHOT.lava), "hot": 5})
		F.sparks(x, y + 0.2, z, 12, 9, col, 0.7, 0.09, 0.9); F.ring(x, y + 0.1, z, 1.6 + T * 0.4, col, 0.3); F._shake_at(0.12, x, z)

## an instant RAY that ended in the ground: a burnt furrow along its line; a grown tower's ray rips it open and it bursts a moment later
func ray(src: Variant, x: float, z: float, dx: float, dz: float, col: Array, T: float, o := {}) -> void:
	if _wet(x, z): plop(x, _gy(x, z), z, 1.2); return
	var y := _gy(x, z); var vio: bool = col[2] > col[0] * 1.2
	var glow = o.get("glow", (GHOT.void if col[0] > col[1] else GHOT.zap) if vio else GHOT.fire); var L := 2.6 + T * 0.9
	mark("line", x - dx * L * 0.35, z - dz * L * 0.35, 1.1 + T * 0.25, {"rot": atan2(dz, dx), "asp": L / (1.1 + T * 0.25), "life": 8 + T * 2, "tint": GTINT.void if vio and col[0] > col[1] else GTINT.char, "glow": glow, "hot": 1 + T * 0.5})
	burn(x, z, 0.7 + T * 0.25, 0.45, 0.0 if vio else 0.6)
	if not o.get("quiet", false): KsHitFx.earth("zap" if vio else "ray", x, y, z, T, src is Object and bool(src.get("possessed")), Vector3(dx, 0, dz))
	var F := _fx(); if not F: return
	F.alpha.add(x, y + 0.2, z, 0, 1.1, 0, 1.2, 0.3, 1.1, [0.18, 0.17, 0.18], 0.45, null, -0.3, 1, 0, randf() * 6, 0.6, 0.1)
	if T >= 0.8:
		mark("scorch", x, z, 1.5 + T * 0.5, {"life": 10, "glow": glow, "hot": 1.6}); F.sparks(x, y + 0.15, z, 5 + roundi(T * 4), 6 + T, col, 0.45, 0.08, 0.7)
	if T >= 1.9 and src is Object and src.has_method("dmg_mul") and not o.get("soft", false):
		F.after(0.28, func() -> void:
			mark("lava", x, z, 2 + T * 0.45, {"life": 8, "tint": GTINT.void if vio else GTINT.char, "glow": glow, "hot": 3})
			F.sparks(x, y + 0.2, z, 10 + roundi(T * 4), 8 + T, col, 0.6, 0.09, 1); F.light(x, y + 1, z, 7, col, 0.2, 1); F.ring(x, y + 0.12, z, 1.4 + T * 0.5, col, 0.3); kick(x, y, z, 2, null)
			var E := get_node_or_null("/root/Enemies"); var Cb := get_node_or_null("/root/Combat")
			if E and src.get("form") != null:
				var dmg: float = float(KsU.g(src.get("st"), &"dmg", 0.0)) * src.dmg_mul() * 0.35
				E.for_radius(x, z, 1.6 + T * 0.3, func(e):
					E.damage(e, dmg, "magic", src, {"dot": true})
					if not vio and Cb: Cb.burn(e, 10, 2, src)))

# ---- ripples ------------------------------------------------------------------------------------------------------------------
func ripple(x: float, y: float, z: float, r0: float, r1: float, life: float, col: Array, k := 0.5, delay := 0.0) -> void:
	if _rmm == null: _ripple_init()
	if ripples.size() >= 64: ripples.pop_front()
	ripples.append({"x": x, "y": y, "z": z, "r0": r0, "r1": r1, "life": life, "col": col, "k": k, "t": -delay})

func _ripple_init() -> void:
	var ring := _ring_mesh(0.93, 1.0, 40)
	var m := ShaderMaterial.new(); m.shader = RIPPLE_SH; m.render_priority = 4
	_rmm = MultiMesh.new(); _rmm.transform_format = MultiMesh.TRANSFORM_3D; _rmm.use_colors = true; _rmm.mesh = ring; _rmm.instance_count = 64; _rmm.visible_instance_count = 0
	_rmmi = MultiMeshInstance3D.new(); _rmmi.multimesh = _rmm; _rmmi.material_override = m; _rmmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rmmi.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	var f := _fx(); (f.root if f and f.get("root") else self).add_child(_rmmi)

static func _ring_mesh(a: float, b: float, seg: int) -> ArrayMesh:
	var v := PackedVector3Array(); var idx := PackedInt32Array()
	for i in seg + 1:
		var t := TAU * i / seg; v.append(Vector3(cos(t) * a, 0, sin(t) * a)); v.append(Vector3(cos(t) * b, 0, sin(t) * b))
	for i in seg: idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m

func _ripples(dt: float) -> void:
	if _rmm == null or (ripples.is_empty() and _rmm.visible_instance_count == 0): return
	var keep: Array = []
	for o in ripples:
		o.t += dt
		if o.t <= o.life: keep.append(o)
	ripples = keep
	var nn := 0
	for o in ripples:
		if o.t < 0: continue
		var u: float = o.t / o.life; var r := lerpf(o.r0, o.r1, 1 - (1 - u) * (1 - u)); var b: float = o.k * (1 - u) * (1 - u) * minf(1.0, u * 8)
		_rmm.set_instance_transform(nn, Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(o.x, o.y, o.z)))
		_rmm.set_instance_color(nn, Color(o.col[0] * b, o.col[1] * b, o.col[2] * b)); nn += 1
	_rmm.visible_instance_count = nn; _rmmi.visible = nn > 0
