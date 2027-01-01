class_name CastleView
extends Node3D
## Draws the castle from the exported looks (assets/castle/, made by tools/extract/export_castle.js + scripts/castle/castle_pack.gd):
## the stage model (body + castle kit + its fine relief), the works' dressing, the outer wall's sections and the spike ring, the
## works cannons on their turntables and the latest relics over the shrine. Keeps V6.2's rise animation (Ease.outBack, 1.6 s; the
## old castle sinks under it) and the kit LOD (fine relief off on lite/low, past 150 m, or when the horde governor asks).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const DIR := "res://assets/castle/"
## how brightly the castle's windows are lit in each realm (ks_castle_holes `lamp`)
static var lamps := 0.0   # how far they are lit for the evening (scripts/world/daylight.gd)
const LAMP := {"ash": 1.0, "winter": 0.55, "ruins": 0.5, "autumn": 0.4, "jungle": 0.3, "spring": 0.25}
const KIT_FAR := 150.0
const HOLES_MAT := preload("res://shaders/ks_castle_holes.tres")
const PIECE_MAT := preload("res://shaders/ks_castle_piece.tres")   # the same shader without breach holes: works, outer wall, guns, weapons, ascension parts

var group: Node3D          # the current stage
var old_group: Node3D      # the one sinking away
var rise_t := 1.0
var perim: Node3D
var perim_scene_key := ""
var _meta_cache := {}
var _perim_meta: Variant = null
var _guns: Array = []      # MeshInstance per works cannon
var _relics: Array = []
var _kit_full: Variant = null
var _lod_t := 0.0
var _stage := 0

func C() -> Node: return get_parent()

func stage_meta(s: int) -> Dictionary:
	if not _meta_cache.has(s):
		var f := FileAccess.open(DIR + "stage_%d.json" % s, FileAccess.READ)
		_meta_cache[s] = JSON.parse_string(f.get_as_text()) if f else {}
	return _meta_cache[s]

func perim_meta() -> Dictionary:
	if _perim_meta == null:
		var f := FileAccess.open(DIR + "perim.json", FileAccess.READ)
		_perim_meta = JSON.parse_string(f.get_as_text()) if f else {}
	return _perim_meta

static func _inst(path: String) -> Node3D:
	if not ResourceLoader.exists(path): return null
	var ps: PackedScene = load(path)
	return ps.instantiate() if ps else null

static func out_back(t: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3) + c1 * pow(t - 1.0, 2)

## the lamps behind its paper windows: a hint by day, all lit when evening comes (World.day)
static func lamp(land: String) -> void:
	for m: ShaderMaterial in [HOLES_MAT, PIECE_MAT]: m.set_shader_parameter(&"lamp", lerpf(LAMP.get(land, 0.25), 1.5, lamps))

func build(s: int, instant: bool) -> void:
	var c := C()
	position = Vector3(0, c.castle_h() - 0.05, 0)
	var g := Node3D.new()
	g.name = "Stage%d" % s
	var body := _inst(DIR + "stage_%d.scn" % s)
	var wd := KsU.node("World")
	var reg = wd.get("region") if wd else null
	var land: String = reg.get("base", "") if reg is Dictionary else ""
	for m: ShaderMaterial in [HOLES_MAT, PIECE_MAT]:
		m.set_shader_parameter(&"ash", 1.0 if land == "ash" else 0.0)   # V6.2 castleStage's ash colours
	lamp(land)
	if body:
		g.add_child(body)
		# the castle's own material with V6.2's KS_HOLES: a breached wall sector is cut away (Walls.push drives it)
		for mi in body.find_children("*", "GeometryInstance3D", true, false): (mi as GeometryInstance3D).material_override = HOLES_MAT
	# the works' dressing: the pieces whose level the castle has
	var wk := _inst(DIR + "works_%d.scn" % s)
	if wk:
		var lv := func(id): return c.work(id)
		for ch in wk.get_children():
			var nm := String(ch.name)
			var cut := nm.find("_body")
			if cut < 0: cut = nm.find("_kit")
			var piece := nm.substr(0, cut) if cut > 0 else nm
			ch.visible = _works_piece_on(piece, lv)
			if not ch.visible: ch.set_meta(&"off", true)   # a work the castle doesn't have: kit_lod leaves it hidden
		g.add_child(wk)
	# the latest relics float above the shrine (V6.2: the last 9, scale 0.5, spinning)
	_relics = []
	var rels: Array = c.P.relics.slice(-9)
	var m: Dictionary = stage_meta(s)
	var sh: Array = m.get("shrineLocal", [0, 0, 0])
	var k: float = c._k
	for i in rels.size():
		var path := KsU.mpath("res://assets/models/relics/%s.glb" % rels[i])
		var rm := _inst(path)
		if rm == null: continue
		var a := float(i) / maxf(1, rels.size()) * TAU
		rm.position = Vector3((sh[0] + cos(a) * 1.1) * k, (sh[1] + 1.6 + (i % 3) * 0.25) * k, (sh[2] + sin(a) * 1.1) * k)
		rm.scale = Vector3.ONE * 0.5
		rm.set_meta("spin", 0.6 + i * 0.1)
		g.add_child(rm); _relics.append(rm)
	# the works cannons on their turntables (they turn with c.cannons[i].yaw)
	_guns = []
	var L: int = c.level
	var gun_path := DIR + ("gun_epic.scn" if L >= 4 else "gun_farm_%d.scn" % clampi(L, 1, 3))
	for cn in c.cannons:
		var gm := _inst(gun_path)
		if gm == null: break
		gm.position = Vector3(cn.x, cn.y, cn.z)
		gm.rotation.y = cn.yaw
		gm.scale = Vector3.ONE * k
		g.add_child(gm); _guns.append(gm)
	_liven(land)
	if group:
		if instant: group.queue_free()
		else:
			if old_group: old_group.queue_free()
			old_group = group
	group = g
	add_child(g)
	rise_t = 1.0 if instant else 0.0
	if not instant: g.scale = Vector3(1, 0.01, 1)
	_stage = s
	ban_shown = 0
	var bt := KsU.node("Battle")
	if not (bt and bt.get("attract")): sync_banners(false)
	_kit_full = null
	kit_lod(true)
	rebuild_weapon()

## the forge's smoke (dark and light side) in each realm
const SMOKE := {"ash": ["#2a2224", "#5a4642"], "ruins": ["#77787c", "#b4b4b2"], "autumn": ["#a89c98", "#e4d8c8"]}
var _life: Node3D

## a castle somebody lives in: smoke over the forge and a few birds round the roofs
func _liven(land: String) -> void:
	var c := C()
	if _life: _life.queue_free()
	_life = Node3D.new(); _life.name = "Life"; add_child(_life)
	var f: Array = stage_meta(c.stage()).get("forgePos", [])
	if f.size() == 3:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
		mm.mesh = QuadMesh.new(); (mm.mesh as QuadMesh).size = Vector2(2, 2)
		mm.instance_count = 14
		for i in 14:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(i / 14.0, fposmod(i * 0.618, 1.0), fposmod(i * 0.387, 1.0), 0.8 + fposmod(i * 0.271, 0.4)))
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/world/ks_hearth.gdshader")
		m.set_shader_parameter(&"clouds", load("res://assets/world/flora/clouds.png"))
		var col: Array = SMOKE.get(land, ["#9aa0aa", "#eeeeee"])
		m.set_shader_parameter(&"smoke", KsU.lin(col[0])); m.set_shader_parameter(&"lit", KsU.lin(col[1]))
		var mi := MultiMeshInstance3D.new(); mi.name = "smoke"; mi.add_to_group(&"hearth_smoke"); mi.multimesh = mm; mi.material_override = m
		mi.position = Vector3(f[0], f[1], f[2]); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-4, -1, -5), Vector3(14, 14, 10)); KsBirds.join(mi)
		_life.add_child(mi)
	_life.add_child(KsBirds.roof_flock(land, 0.0, c.top, 8.0 * c._S))

func _works_piece_on(piece: String, lv: Callable) -> bool:
	var p := piece.split("_")
	var id := p[0]
	var n := int(p[1]) if p.size() > 1 else 1
	var have: int = lv.call(id)
	match id:
		"cannon", "shrine", "gate": return have == n
		"treasury": return have >= 3 if n == 3 else (have >= 1 and have < 3)
		"hall": return have >= 2
	return have >= 1

## the outer wall's sections + spike ring: the exported ring nearest this stage's radius, scaled out to it
func build_perim() -> void:
	var c := C()
	var pm := perim_meta()
	if pm.is_empty(): return
	var radii: Array = pm.radii
	var R: float = c.outer_r()
	var bi := 0
	for i in radii.size():
		if absf(radii[i] - R) < absf(radii[bi] - R): bi = i
	var key := "%d_%d" % [bi, c.wall_mat()]
	if perim == null or perim_scene_key != key:
		if perim: perim.queue_free()
		perim = _inst(DIR + "perim_%s.scn" % key)
		perim_scene_key = key
		if perim == null: return
		_fan_out(perim)
		add_child(perim)
	var sscale: float = R / float(radii[bi])
	perim.scale = Vector3(sscale, 1, sscale)
	_build_spikes(R)
	sync_perim()
	kit_lod(true)   # a new wall starts with its relief on: hide it again on Low

## the spike ring: bays of one timber frame with its stakes (assets/castle/spikes.scn, a mesh per grade), five or six side by side in each
## eighth, each on the ground where it stands. They keep clear of the foot of the wall's stones
const SPIKES := preload("res://assets/castle/spikes.scn")
const SPIKES_MAT := preload("res://shaders/ks_spikes.tres")
const SPIKES_OUT := 1.12   # m outside the wall's middle
const BAY := 2.15          # m, as modelled
static var _bays: Array[Mesh] = []
func _build_spikes(R: float) -> void:
	var c := C()
	if _bays.is_empty():
		var s := SPIKES.instantiate()
		for g in 5: _bays.append((s.get_node("g%d" % g) as MeshInstance3D).mesh)
		s.free()
	var g: int = clampi(c.work("stakes") - 8, 0, 4)
	var wd := KsU.node("World")
	var land: String = str(wd.map.get("id", "")) if wd and wd.get("map") is Dictionary else ""
	var key := "%d %.3f %s" % [g, R, land]
	var old := perim.get_node_or_null("SpikeRing")
	if old:
		if old.get_meta("key") == key: return
		old.free()
	var ring := Node3D.new(); ring.name = "SpikeRing"; ring.set_meta("key", key)
	ring.scale = Vector3(1.0 / perim.scale.x, 1, 1.0 / perim.scale.z)   # the wall is stretched out to its radius, the bays are not
	var r := R + SPIKES_OUT
	var n := roundi(r * TAU / 8.0 / BAY)
	var w := 2.0 * r * tan(TAU / 16.0 / n) / BAY
	for j in 8:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _bays[g]
		mm.instance_count = n
		for i in n:
			var a := (j + (i + 0.5) / n - 0.5) * TAU / 8.0
			var o := Vector3(cos(a), 0, sin(a))
			var side := Vector3.UP.cross(o)
			var y := 0.0
			if wd and wd.has_method("ground_y"):   # its feet are dug in: the lowest of the ground under it
				y = INF
				for q in [-0.8, 0.8]: for d in [0.1, 0.9]:
					var p: Vector3 = o * (r + d) + side * q
					y = minf(y, wd.ground_y(p.x, p.z) - position.y)
			mm.set_instance_transform(i, Transform3D(Basis(side * w, Vector3.UP, o), o * r + Vector3(0, y, 0)))
		var mi := MultiMeshInstance3D.new()
		mi.name = "spikes_%d" % j
		mi.multimesh = mm
		ring.add_child(mi)
	perim.add_child(ring)

## the packed perimeter holds sector 0 only: turned copies make the other 7 (sector j stands at angle j*45 deg)
static func _fan_out(n: Node3D) -> void:
	for ch in n.get_children():
		var nm := String(ch.name)
		if not nm.begins_with("wall_0_"): continue
		for j in range(1, 8):
			var d: Node3D = ch.duplicate()
			d.name = "wall_%d_%s" % [j, nm.substr(7)]
			d.transform = Transform3D(Basis(Vector3.UP, -j * TAU / 8.0), Vector3.ZERO) * (ch as Node3D).transform
			n.add_child(d)

func sync_perim() -> void:
	var c := C()
	if perim == null: return
	for ch in perim.get_children():
		var nm := String(ch.name)
		if nm.begins_with("wall_"):
			var j := int(nm.split("_")[1])
			var s: Dictionary = c.sec[j] if j < c.sec.size() else {}
			ch.visible = not s.is_empty() and s.on and not s.broken
	var ring := perim.get_node_or_null("SpikeRing")
	if ring:
		for ch in ring.get_children():
			ch.visible = _spike_on(c, int(String(ch.name).split("_")[1]))

func _spike_on(c: Node, j: int) -> bool: return j < c.spike_on.size() and c.spike_on[j]

## the keep's weapon (chunk 2: exported per tree / tier with Keep)
func rebuild_weapon() -> void:
	var kp := KsU.node("Keep")
	if kp and kp.has_method("rebuild_model"): kp.rebuild_model(self)

## the ascension parts' models (not exported yet: see HANDOFF)
var ban_shown := 0
var _ban_lib: Node3D

## the nobori banners (V6.2 syncBanners): the new ones since last time, popping up when it happens in battle
func sync_banners(pop: bool) -> void:
	var c := C()
	if group == null: return
	var n: int = c.banner_n()
	if n <= ban_shown: return
	if _ban_lib == null:
		_ban_lib = _inst(DIR + "banners.scn")
		if _ban_lib == null: return
		_ban_lib.visible = false; add_child(_ban_lib)
	var k: float = c._k
	var R0: float = 8.4 * c._S - 0.1
	var yy: float = c.wall_h + 0.45 * k
	for i in range(ban_shown, n):
		var src := _ban_lib.find_child("ban_%d" % mini(3, int(i / 16)), false, false) as Node3D
		if src == null: continue
		var b := src.duplicate() as Node3D
		var a: float = c.banner_at(i)
		b.position = Vector3(cos(a) * R0, yy, sin(a) * R0); b.rotation = Vector3(0, PI / 2 - a, 0)
		b.scale = Vector3(k, 0.01 * k if pop else k, k)
		group.add_child(b)
		if pop and asc: asc.pops.append([b, 0.0, k])
	if pop:
		KsU.sfx("enhance", {"x": 0, "z": 0, "level": mini(5, 1 + int(n / 16))})
		# V6.2 banPop's end: each new banner flashes once it has risen
		var i0 := ban_shown
		c._later.append([0.8, func():
			var yy2: float = c.y + c.wall_h + 2.6 * c._k
			for i in range(i0, n):
				var a: float = c.banner_at(i)
				KsU.fx(&"sparks", [cos(a) * R0, yy2, sin(a) * R0, 10, 5, [4, 3, 1.4], 0.5, 0.08]); KsU.fx(&"glow", [cos(a) * R0, yy2, sin(a) * R0, 2.2, [3, 2.4, 1], 0.4])])
	ban_shown = n

var asc: CastleAsc
var _asc_n := {}

## the ascension parts (CastleAsc), under the current stage group; the newest ones pop up
func sync_asc() -> void:
	var c := C()
	if group == null: return
	var same := asc != null and is_instance_valid(asc) and asc.get_parent() == group
	var prev: Dictionary = _asc_n if same else {}
	if asc and is_instance_valid(asc): asc.queue_free()
	asc = CastleAsc.new(); asc.name = "Asc"
	group.add_child(asc)
	asc.build(c, prev)
	_asc_n = {}
	for t in ["gun", "turret", "fire", "rod", "iron", "ward", "gold"]: _asc_n[t] = c.asc(t)

func kit_lod(force := false) -> void:
	var perf := KsU.node("Perf")
	var key: String = perf.key() if perf and perf.has_method("key") else "high"   # the tier in use (a tier picked by hand counts, not only Auto's)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var far := cam != null and cam.global_position.length_squared() > KIT_FAR * KIT_FAR
	var hl: int = int(perf.get("hl")) if perf and perf.get("hl") != null else 0
	var full := key != "lite" and key != "low" and not far and hl < 2
	for m: ShaderMaterial in [HOLES_MAT, PIECE_MAT]: m.set_shader_parameter(&"detail", perf.look.castle if perf else 2.0)   # V6.2 Q.detail (KS_CASTLE surfaces)
	SPIKES_MAT.set_shader_parameter(&"detail", perf == null or perf.look.castle > 0.5)
	if not force and full == _kit_full: return
	_kit_full = full
	for G in [group, old_group, perim]:
		if G == null: continue
		for n in G.find_children("*kit_det*", "GeometryInstance3D", true, false):
			if not n.has_meta(&"off"): n.visible = full

func update(dt: float) -> void:
	var c := C()
	_lod_t -= dt
	var pf := KsU.node("Perf")
	if _lod_t <= 0.0 or (pf and pf.gliding()):
		_lod_t = 0.5; kit_lod()
	if asc and is_instance_valid(asc): asc.tick(c, dt)
	if rise_t < 1.0 and group:
		rise_t = minf(1.0, rise_t + dt / 1.6)
		group.scale = Vector3(1, maxf(0.01, out_back(rise_t)), 1)
		if old_group:
			var s := maxf(0.01, 1.0 - rise_t * 2.2)
			old_group.scale = Vector3(1, s, 1)
			if s <= 0.011:
				old_group.queue_free(); old_group = null
	elif old_group:
		old_group.queue_free(); old_group = null
	for r in _relics:
		if is_instance_valid(r): r.rotation.y += float(r.get_meta("spin", 0.6)) * dt
	for i in mini(_guns.size(), c.cannons.size()):
		_guns[i].rotation.y = c.cannons[i].yaw
	# outer wall sections rising (V6.2 sec.riseT, 1.2 s)
	if perim:
		for ch in perim.get_children():
			var nm := String(ch.name)
			if not nm.begins_with("wall_"): continue
			var j := int(nm.split("_")[1])
			if j < c.sec.size():
				var rt: float = c.sec[j].rise_t
				ch.scale = Vector3(1, maxf(0.01, out_back(rt)) if rt < 1.0 else 1.0, 1)
