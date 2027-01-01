class_name CastleAsc
extends Node3D
## The castle's ascension parts (V6.2 Castle.syncAsc / ascPart / wardPart / sunCrest), drawn from the exported pieces
## (assets/castle/asc.scn: each variant in its own frame, +z out over the field, k = 1; gold_<stage>.scn in the castle's frame).
## Placed at Castle.asc_slot() exactly as ascPart's at(r, y). A child of the stage group, so it rises and sinks with the castle.
## Parts on an outer wall section are hidden while that section is down or broken; the sun crest hides while the keep is manned.
## The newest parts rise with a bounce (V6.2 ascPop).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const DIR := "res://assets/castle/"
static var _lib: Node3D            # asc.scn, instanced once; variants are duplicated out of it

var by_sec: Array = []             # [[node, sec]]
var by_wall: Array = []            # [[node, wj]]: on the castle's own wall sector wj (drops while that sector is breached)
var _c: Node
var crest: Array = []
var pops: Array = []               # [[node, t]]

static func lib() -> Node3D:
	if _lib == null or not is_instance_valid(_lib):
		var ps := load(DIR + "asc.scn") as PackedScene
		_lib = ps.instantiate() if ps else Node3D.new()
		# kept (hidden, out of the tree's draw) under Castle so it is freed with the game
		_lib.visible = false
		var c := KsU.node("Castle")
		if c: c.add_child(_lib)
	return _lib

static func piece(name: String) -> Node3D:
	var src := lib().find_child(name, false, false) as Node3D
	if src == null: return null
	var n := src.duplicate() as Node3D
	n.transform = Transform3D.IDENTITY
	return n

## place a piece as ascPart's at(r, y): (cos a * r, y, sin a * r), turned so +z points out (ry(pi/2 - a)), scaled by s
func _at(n: Node3D, a: float, r: float, yy: float, s: float, sec: int, fresh: bool) -> void:
	if n == null: return
	n.position = Vector3(cos(a) * r, yy, sin(a) * r)
	n.rotation = Vector3(0, PI / 2 - a, 0)
	n.scale = Vector3.ONE * s
	add_child(n)
	if sec >= 0: by_sec.append([n, sec])
	elif _c: by_wall.append([n, int(_c.sec_idx(a))])
	if fresh:
		n.scale = Vector3(s, 0.01 * s, s); pops.append([n, 0.0, s])

## build every part the castle has. prev: {type: count before} so the new ones pop
func build(c: Node, prev: Dictionary) -> void:
	for ch in get_children(): ch.queue_free()
	by_sec = []; by_wall = []; crest = []; pops = []
	_c = c
	var k: float = c._k
	var lvl: int = c.level
	var farm := lvl < 4
	# ---- guns (battlement row, hatch ports, sniper nests / keep windows)
	var gn: int = c.gun_n(c.asc("gun"))
	var gl: float = c.gun_l()
	var g0: int = c.gun_n(int(prev.gun)) if prev.has("gun") else gn
	for i in gn:
		var P: Dictionary = c.asc_slot("gun", i)
		var lv := maxi(int(i / 4), int(floor(gl)) - 1)
		var long: bool = gl >= c.GUN_LONG
		var key := _epic_key(lv, long)
		var row := int(P.get("row", 0))
		var fresh := i >= g0
		var sec := int(P.get("sec", -1))
		if row == 1:
			var nm := ("gun1_farm%d" % clampi(lvl, 1, 3)) if farm else "gun1_" + key
			_at(piece(nm), P.a, float(P.face), float(P.y), float(P.get("sc", k)), sec, fresh)
		elif row == 2 and P.get("win"):
			var n := piece("gun2_win")
			if n:
				n.position = Vector3(P.x, P.y, P.z); n.rotation.y = PI / 2 - float(P.a); n.scale = Vector3.ONE * k; add_child(n)
		elif row == 2:
			_at(piece("gun2_nest_farm" if farm else "gun2_nest_brass" if lv >= 11 else "gun2_nest_epic"), P.a, float(P.R), float(P.y), k, sec, fresh)
			if by_wall.size(): by_wall.pop_back()   # high on the castle: never in the gap
		else:
			var outer := bool(P.get("outer", false))
			var nm := ("gun0_farm%d" % clampi(lvl, 1, 3)) if farm else "gun0_" + key
			_at(piece(nm), P.a, float(P.R) + (0.05 if outer else 0.15), float(P.y) + (0.2 if outer else -0.08 * k), k, sec, fresh)
	# ---- turrets, braziers, thunder rods
	for i in c.asc("turret"):
		var P: Dictionary = c.asc_slot("turret", i)
		var outer := bool(P.get("outer", false)); var tn := piece("turret")
		if tn: tn.set_meta("tall", true)   # (Castle._clear_view)
		_at(tn, P.a, float(P.R) - (0.0 if outer else 0.3), float(P.y) - (0.2 if outer else 0.0), k, int(P.get("sec", -1)), i >= int(prev.get("turret", 99)))
	var fl: int = c.asc("fire")
	var fn := mini(16, fl * 4)
	for i in fn:
		var P: Dictionary = c.asc_slot("fire", i)
		var great := fl >= 6 or (fl >= 5 and i < 8)
		var gr := bool(P.get("ground", false))
		_at(piece(("fire_ground" if gr else "fire") + ("_great" if great else "")), P.a, float(P.R) - (0.0 if gr else 0.1), float(P.y) + 0.05 * k, k, int(P.get("sec", -1)), i >= int(prev.get("fire", 99)) * 4)
	for i in c.asc("rod"):
		var P: Dictionary = c.asc_slot("rod", i)
		_at(piece("rod"), P.a, float(P.R) - (0.0 if P.get("on_top") else 0.2), float(P.y), k, int(P.get("sec", -1)), i >= int(prev.get("rod", 99)))
	# ---- iron bastion: closed plates in the wall's square ports (bays +-1..3 of section i), not where a hatch gun stands
	var hatch := clampi(gn - c.GUN_ROWS[0], 0, c.GUN_ROWS[1])
	for i in c.asc("iron"):
		var on: bool = c.sec_on(i)
		var gate: bool = not on and c.gate_at(i)
		var busy := {}
		for n in hatch:
			if c.GUN_P8[n % 8] == i: busy[c.HATCH_U[int(n / 8)]] = true
		for u in [-3, -2, -1, 1, 2, 3]:
			if busy.has(u) or (gate and absi(u) < 3): continue
			var b: float = c.bay_a(i, u)
			var R: float
			var yy: float
			var cc: float
			if on:
				R = c.outer_r(); yy = c.wall_base(cos(b) * R, sin(b) * R) + c.port_y(); R += 0.22; cc = 1.0
			else:
				R = 8.4 * c._S + 0.12; yy = c.wall_h - 1.35 * k; cc = k
			_at(piece("iron"), b, R, yy, cc, i if on else -1, i >= int(prev.get("iron", 99)))
	# ---- the spirit ward: blade spires evenly round one circle outside the outer wall, a glowing channel, strands between them
	var wl: int = c.asc("ward")
	if wl > 0: _ward(c, wl)
	# ---- golden roofs (in the castle's frame, per stage)
	var gd: int = c.asc("gold")
	if gd > 0:
		var gs := _inst_gold(c.stage())
		if gs:
			for i in 8:
				var p := gs.find_child("gold_%d" % i, false, false) as Node3D
				if p == null: continue
				if i >= gd: p.queue_free(); continue
				if i == 4:
					# one gate's lanterns at angle pi/2: a copy turned to each gate
					for g in c.gate_angles:
						var q := p.duplicate() as Node3D
						q.rotation.y = PI / 2 - float(g)
						add_child(q)
					p.queue_free(); continue
				gs.remove_child(p); add_child(p)
				if i >= 6: crest.append(p)
			gs.queue_free()

static func _epic_key(lv: int, long: bool) -> String:
	# exported at gunL 1, 4, 6, 9 (short) and 10, 11 (long): lv = gunL - 1
	if long: return "epic11" if lv >= 10 else "epic10"
	return "epic9" if lv >= 8 else "epic6" if lv >= 5 else "epic4" if lv >= 3 else "epic1"

func _inst_gold(s: int) -> Node3D:
	var path := DIR + "gold_%d.scn" % s
	if not ResourceLoader.exists(path): return null
	var ps := load(path) as PackedScene
	var n := ps.instantiate() as Node3D
	add_child(n)
	return n

## V6.2 wardOrder: the oldest spire first, each next one into the widest gap
static func ward_order(N: int) -> Array:
	var o: Array = []
	var free := {}
	for q in N: free[q] = true
	while free.size():
		var best := -1
		var bd := -1
		for q in free:
			var d := 1000000000
			for u in o:
				var e := absi(u - q)
				d = mini(d, mini(e, N - e))
			if o.is_empty(): d = 1
			if d > bd: bd = d; best = q
		o.append(best); free.erase(best)
	return o

## one of the four ward spires (assets/castle/ward.scn, tools/models/build_boss_shots.js): V6.2 had crystals here, Noah wants none
static var _spires := {}
static func _spire(wb: int) -> MeshInstance3D:
	if _spires.is_empty():
		var ps := load(DIR + "ward.scn") as PackedScene
		if ps == null: return null
		var s := ps.instantiate()
		for q: MeshInstance3D in s.get_children(): _spires[str(q.name)] = q.mesh
		s.free()
	var n := MeshInstance3D.new(); n.mesh = _spires.get("ward_%d" % wb)
	return n

func _ward(c: Node, wl: int) -> void:
	var rw: float = c.outer_r() + c.WARD_OUT
	var N := 6 + 2 * maxi(1, wl)
	var up := 0.9 + 0.085 * wl
	var wb := 10 if wl >= 10 else 7 if wl >= 7 else 4 if wl >= 4 else 1
	var ord := ward_order(N)
	var cy: float = c.castle_h() - 0.05
	var tops: Array = []
	var guns: Array = range(c.GUN_ROWS[0]).map(func(i): return c.asc_slot("gun", i)).filter(func(P): return P.get("outer", false)).map(func(P): return float(P.a))
	for s in N:
		var at: int = ord[s]
		var a := at / float(N) * TAU + 0.2
		for g: float in guns:   # never under a gun of the outer wall: the long barrels reach out over the spires of a low wall
			var d := KsU.ang_diff(a, g)
			if absf(d) * rw < 0.95: a = g + (0.95 if d >= 0.0 else -0.95) / rw; break
		var x := cos(a) * rw
		var z := sin(a) * rw
		var yy := KsU.ground_y(x, z) - cy
		var n := _spire(wb)
		if n:
			n.position = Vector3(x, yy - 0.12, z); n.rotation.y = -a; n.name = "WardSpire%d" % at; add_child(n)
		tops.append([at, Vector3(x, yy + 0.62 + up * 0.75, z), a])
	tops.sort_custom(func(p, q): return p[0] < q[0])
	# the channel (a bright line on the ground between two stone kerbs) and the strands of light, as one mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 160
	for q in seg:
		var a0 := q / float(seg) * TAU
		var a1 := (q + 1) / float(seg) * TAU
		for band in [[rw - 0.3, rw - 0.085, Color("#6b655b"), 0.0], [rw + 0.085, rw + 0.3, Color("#6b655b"), 0.0], [rw - 0.085, rw + 0.085, Color("#4fe9d0"), 1.1]]:
			var p := func(a: float, r: float) -> Vector3:
				var px := cos(a) * r
				var pz := sin(a) * r
				return Vector3(px, KsU.ground_y(px, pz) - cy + (0.085 if band[3] > 0 else 0.13), pz)
			_quad(st, p.call(a0, band[0]), p.call(a1, band[0]), p.call(a1, band[1]), p.call(a0, band[1]), band[2], band[3])
	for i in tops.size():
		var A: Vector3 = tops[i][1]
		var Bp: Vector3 = tops[(i + 1) % tops.size()][1]
		var a0: float = tops[i][2]; var da := fposmod(float(tops[(i + 1) % tops.size()][2]) - a0, TAU)
		var K := 14
		var on := func(u: float) -> Vector3:   # along the circle, not straight across: a chord between two of eight spires would cut through the spikes
			var p := A.lerp(Bp, u); var b := a0 + u * da
			return Vector3(cos(b) * rw, p.y - sin(u * PI) * 0.35, sin(b) * rw)
		for q in K:
			var u0 := q / float(K)
			var u1 := (q + 1) / float(K)
			var p0: Vector3 = on.call(u0)
			var p1: Vector3 = on.call(u1)
			var w := Vector3(0, 0.025, 0)
			_quad(st, p0 - w, p1 - w, p1 + w, p0 + w, Color("#4ff0d4"), 1.5)
	var mi := MeshInstance3D.new(); mi.name = "WardLight"
	mi.mesh = st.commit()
	mi.material_override = load("res://shaders/ks_vertex_pbr.tres")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

## a two-sided quad in the KS vertex layout (COLOR = albedo, UV = (rough, metal), UV2 = (emissive, part))
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, em: float) -> void:
	for tri in [[a, b, c], [a, c, d], [a, c, b], [a, d, c]]:
		for v in tri:
			st.set_color(col); st.set_uv(Vector2(0.6, 0.0)); st.set_uv2(Vector2(em, 0.0)); st.add_vertex(v)

## per frame (CastleView.update): pops, broken sections, the crest under the manned keep
func tick(c: Node, dt: float) -> void:
	var i := 0
	while i < pops.size():
		var P: Array = pops[i]
		P[1] += dt / 0.7
		var n: Node3D = P[0]
		if not is_instance_valid(n): pops.remove_at(i); continue
		var s: float = P[2]
		n.scale = Vector3(s, s * maxf(0.01, CastleView.out_back(minf(1.0, P[1]))), s)
		if P[1] >= 1.0: pops.remove_at(i)
		else: i += 1
	for e in by_sec:
		var sc: Array = c.sec
		var j: int = e[1]
		var live: bool = j < sc.size() and sc[j].on and not sc[j].get("broken", false)
		if is_instance_valid(e[0]): (e[0] as Node3D).visible = live
	var W := KsU.node("Walls")
	if W and W.segs.size() == 8:
		for e in by_wall:
			if not is_instance_valid(e[0]): continue
			var q := 1.0 - clampf(float(W.segs[e[1]].open) * 1.6, 0.0, 1.0)
			var n: Node3D = e[0]
			n.visible = q > 0.002
			if n.visible and not pops.any(func(p): return p[0] == n): n.scale.y = maxf(0.001, q) * n.scale.x
	var kp := KsU.node("Keep")
	var manned: bool = kp != null and kp.get("state") == "on"
	for n in crest:
		if is_instance_valid(n): n.visible = not manned
