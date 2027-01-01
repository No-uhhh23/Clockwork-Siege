class_name KsFell
extends Node3D
## Trees are real: whoever cuts or blasts one brings it down (World.fell, one for each realm built). A blow shakes it, and when its wood has had enough it
## goes over, away from the blow, throws up dust and leaves where it lands, and crushes the foes under it. A stump stays; a few waves later a young tree
## has grown in its place, so a realm is never bare. Roads have no trees within a metre, and foes walk round none (Nav): nothing of a battle hangs on them.
## Called by: Ground.blast (every explosion), Captain.cut_test (his blades), CapArt (slam, whirl), CapSlash, Bosses._footfall (a titan's feet).
## The trees are World's MultiMeshes: one that falls is taken out of its crowd (drawn at no size) and drawn by itself until it is gone.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
## kind -> [blows its wood takes, how much of its height its crown keeps it off the ground, leaves (sRGB, "" none), how many leaves]
const WOOD := {"pine": [2.2, 0.10, "#3f6a3a", 1.0], "snowpine": [2.2, 0.10, "#e9f2ff", 1.3], "sakura": [1.8, 0.16, "#f7b6cf", 1.8], "maple": [1.8, 0.16, "#d8502a", 1.6], "ginkgo": [1.9, 0.13, "#eebb38", 1.6],
	"bamboo": [1.1, 0.05, "#8fb04a", 0.9], "deadtree": [1.3, 0.12, "", 0.0], "burnt": [1.1, 0.10, "", 0.0], "jtree": [4.0, 0.13, "#3f7a35", 1.6], "palm": [1.9, 0.06, "#5f9a3c", 0.8]}
const REACH := 96.0        # m from the castle: further out nobody fights
const CELL := 8.0
const GIVE := {"sakura": 0.25, "maple": 0.25, "ginkgo": 0.24, "jtree": 0.28, "pine": 0.18, "snowpine": 0.18, "palm": 0.15}   # how much of its breadth a crown gives under its own weight once it is down
const AT_ONCE := 10        # lying on the field at most; the oldest goes sooner
const LIE := 11.0          # s it lies there
const SINK := 2.4          # s it takes to go
const REGROW := 3          # waves later it stands again
const LEAN := 0.26         # s of an automaton's weight for each blow its wood takes
const PULL := 15.0         # m/s2: a little heavier than life, so a fall has weight on the screen

var W: Node
var trees: Array = []      # see _init
var falling: Array = []    # the ones that are down or on the way: [tree, MeshInstance3D, ...] as Dictionaries
var shaking: Array = []
var growing: Array = []
var bent: Array = []       # the ones an automaton leans on: let go, they spring back
var _time := 0.0
var _grid := {}
var _wave := 0
var _stump: ArrayMesh
var n_down := 0            # (tests: how many fell, how many blows and how much damage on foes)
var n_crush := 0
var d_crush := 0.0

func _init(world: Node) -> void:
	W = world; name = "Felling"
	for q: Dictionary in W.props:
		if not WOOD.has(q.type) or q.mm == null: continue
		var mm: MultiMesh = q.mm.multimesh; var high: float = mm.mesh.get_aabb().end.y
		for i in q.pts.size():
			var t: Array = q.pts[i]
			if Vector2(t[0], t[2]).length() > REACH: continue
			var T := {"mm": q.mm, "i": i, "kind": q.type, "at": Vector3(t[0], t[1], t[2]), "b": Basis(Vector3.UP, t[3]).scaled(Vector3.ONE * t[4]), "s": float(t[4]), "h": high * float(t[4]) * 0.94,
				"r": float(KsSolids.ROUND.get(q.type, [0.25])[0]) * float(t[4]) * (0.45 if q.type == "bamboo" else 1.0), "life": WOOD[q.type][0] * clampf(float(t[4]), 0.6, 1.6), "full": 0.0, "up": true, "by": -1, "wave": 0, "solid": null, "stump": null}
			T.full = T.life; trees.append(T)
			var k := Vector2i(floori(t[0] / CELL), floori(t[2] / CELL))
			if not _grid.has(k): _grid[k] = []
			_grid[k].append(T)

func _near(x: float, z: float, r: float) -> Array:
	var out := []
	for i in range(floori((x - r) / CELL), floori((x + r) / CELL) + 1):
		for j in range(floori((z - r) / CELL), floori((z + r) / CELL) + 1):
			for T in _grid.get(Vector2i(i, j), []):
				if T.up and Vector2(T.at.x - x, T.at.z - z).length() < r + T.r: out.append(T)
	return out

# ------------------------------------------------------------------------------------------------- blows
## an explosion, a slam, a titan's foot: power = how much wood it breaks in the middle (a small tower shell 0.5). own: the captain's, whose deed the fall is
func blow(x: float, z: float, r: float, power: float, own := false) -> void:
	for T in _near(x, z, r):
		var d := Vector2(T.at.x - x, T.at.z - z); var l := d.length()
		_hurt(T, power * (1.0 - 0.6 * clampf(l / maxf(r, 0.1), 0.0, 1.0)), d / l if l > 0.1 else Vector2.from_angle(randf() * TAU), own, 0.35)

## a blade from a to b, going the way `way`; once in a stroke (done: what this stroke has already met)
func cut(a: Vector3, b: Vector3, way: Vector2, power: float, done: Dictionary) -> void:
	var m := (a + b) * 0.5; var r := Vector2(b.x - a.x, b.z - a.z).length() * 0.5 + 0.3
	for T in _near(m.x, m.z, r):
		if done.has(T.i * 64 + T.mm.get_index() % 64): continue
		var c := Geometry2D.get_closest_point_to_segment(Vector2(T.at.x, T.at.z), Vector2(a.x, a.z), Vector2(b.x, b.z)); var d := c.distance_to(Vector2(T.at.x, T.at.z))
		if d > T.r + 0.22: continue
		var u := clampf(Vector2(c.x - a.x, c.y - a.z).length() / maxf(0.01, Vector2(b.x - a.x, b.z - a.z).length()), 0.0, 1.0); var y: float = lerpf(a.y, b.y, u) - T.at.y
		if y < -0.3 or y > T.h * 0.7: continue
		done[T.i * 64 + T.mm.get_index() % 64] = true
		var to := Vector2(T.at.x - a.x, T.at.z - a.z).normalized(); var w := (to + way.normalized() * 0.8).normalized()
		_chips(T, Vector3(c.x, T.at.y + y, c.y), w); _hurt(T, power, w, true, clampf(y, 0.25, 1.0))

func _hurt(T: Dictionary, k: float, way: Vector2, own: bool, cut_at: float) -> void:
	if not T.up or k <= 0.02: return
	T.life -= k
	if T.life <= 0.0: _fell(T, way, own, cut_at); return
	if _on_screen(T) and not shaking.any(func(q): return q.T == T) and shaking.size() < 12: shaking.append({"T": T, "t": 0.0, "k": clampf(k / T.full, 0.15, 0.6), "way": way})
	if randf() < 0.7: _leaves(T, T.at + Vector3(0, T.h * 0.65, 0), 0.9, 5)

## an automaton walks against a trunk: the wood creaks and bends, and then it goes over, the way he is going. At a run most go at once; standing before it, a pine takes two thirds of a second, a jungle giant over one
func lean(x: float, z: float, r: float, way: Vector2, speed: float, dt: float) -> void:
	for T in _near(x, z, r + 1.1):   # (a clump of bamboo stops him further out than its blades' T.r)
		if Vector2(T.at.x - x, T.at.z - z).length() > r + 0.25 + (T.r / 0.45 if T.kind == "bamboo" else T.r): continue
		var to := Vector2(T.at.x - x, T.at.z - z).normalized()
		if to.dot(way) < 0.45: continue
		if _time - float(T.get("bent_t", -9.0)) > 0.3: T.bent = 0.0; _snd("treeCrack", T.at, 0.35)
		T.bent += dt * (1.0 + 0.45 * speed); T.bent_t = _time
		if T.bent > LEAN * T.full: _fell(T, (way + to * 0.5).normalized(), true, 0.45); continue
		_show(T, Transform3D(Basis(Vector3(way.y, 0, -way.x), 0.10 * T.bent / (LEAN * T.full)) * T.b, T.at))
		if not bent.has(T): bent.append(T)

## the friend's copy says this one came down there (KsCoop): here too, for the eye
func felled_there(at: Vector2, way: Vector2, cut_at: float) -> void:
	for T in _near(at.x, at.y, 0.3): if T.up and Vector2(T.at.x, T.at.z).distance_to(at) < 0.3: _fell(T, way.normalized() if way.length() > 0.1 else Vector2.RIGHT, false, clampf(cut_at, 0.1, 1.2), true); return

func _on_screen(T: Dictionary) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam != null and cam.global_position.distance_squared_to(T.at) < 6400.0

# ------------------------------------------------------------------------------------------------- the fall
func _fell(T: Dictionary, way: Vector2, own: bool, cut_at: float, far := false) -> void:
	if not far and KsNet.co and KsNet.co.live: KsNet.co.link.say("tree", [T.at.x, T.at.z, way.x, way.y, cut_at])
	T.up = false; T.wave = _wave; n_down += 1; cut_at = minf(cut_at, T.h * 0.2)
	shaking = shaking.filter(func(q): return q.T != T); growing = growing.filter(func(q): return q.T != T)
	_show(T, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), T.at - Vector3(0, 3, 0)))
	_solid(T, false)
	var mi := MeshInstance3D.new(); mi.mesh = T.mm.multimesh.mesh; mi.material_override = T.mm.material_override; mi.transform = Transform3D(T.b, T.at); mi.custom_aabb = mi.mesh.get_aabb().grow(1.0)
	mi.cast_shadow = T.mm.cast_shadow; add_child(mi)
	# how far down it can go: the crown keeps it up, the land under it rises or falls
	var tip: Vector2 = Vector2(T.at.x, T.at.z) + way * T.h * 0.75; var rise: float = W.height(tip.x, tip.y) - T.at.y - cut_at
	var down := clampf(PI / 2 - atan2(rise, T.h * 0.75) - float(WOOD[T.kind][1]), 0.9, 1.9)
	falling.append({"T": T, "mi": mi, "a": 0.04, "w": 0.42, "down": down, "axis": Vector3(way.y, 0, -way.x), "way": way, "t": 0.0, "own": own, "far": far, "hit": false, "sq": 0.0, "sv": 0.0, "cut": cut_at, "lie": -1.0})
	_put_stump(T, cut_at); _snd("treeCrack", T.at, clampf(T.h / 6.0, 0.6, 1.3)); _chips(T, T.at + Vector3(0, cut_at, 0), way)
	var lying := falling.filter(func(q): return q.lie >= 0.0)
	if falling.size() > AT_ONCE and lying.size(): lying[0].lie = maxf(lying[0].lie, LIE)

## Game calls this every frame on the battle's own clock: time that stands still, or runs three times as fast, does so here too
func step(dt: float) -> void:
	var w: int = int(KsU.f(KsU.node("Battle"), &"wave", 0))
	if w != _wave: _wave = w; _spring()
	_time += dt
	for T in bent: if T.up and _time - T.bent_t > 0.1: _show(T, Transform3D(T.b, T.at)); shaking.append({"T": T, "t": 0.0, "k": 0.5 * T.bent / (LEAN * T.full), "way": Vector2.RIGHT.rotated(_time)})
	bent = bent.filter(func(T): return T.up and _time - T.bent_t <= 0.1)
	if dt <= 0.0 or falling.is_empty() and shaking.is_empty() and growing.is_empty(): return
	for q in falling:
		var T: Dictionary = q.T; q.t += dt
		if q.lie < 0.0:
			q.w += 1.5 * PULL / T.h * sin(q.a) * dt; q.w -= q.w * 0.10 * dt; q.a += q.w * dt
			if q.a >= q.down:
				q.a = q.down
				if not q.hit: q.hit = true; _land(q)
				if q.w > 0.5: q.w *= -0.20
				else: q.w = 0.0; q.lie = 0.0
		else:
			q.lie += dt
			if q.lie > LIE + SINK: q.mi.queue_free(); q.mi = null; continue
		if q.hit and GIVE.has(T.kind) and q.lie < 2.0:   # the crown gives way with one soft bounce, flatter and a little wider, and lets the trunk down
			var n := ceili(dt / 0.02); for i in n: q.sv += ((1.0 - q.sq) * 150.0 - q.sv * 15.0) * dt / n; q.sq += q.sv * dt / n
		var pv: Vector3 = T.at + Vector3(0, q.cut, 0); var g: float = GIVE.get(T.kind, 0.0) * q.sq; var R := Basis(q.axis, q.a + g * float(WOOD[T.kind][1]) * 1.1)
		if g > 0.0: var F := Basis(q.axis, (R * Vector3.UP).normalized(), q.axis.cross((R * Vector3.UP).normalized())); R = F * Basis.from_scale(Vector3(1.0 + g * 0.3, 1.0, 1.0 - g)) * F.transposed() * R
		q.mi.transform = Transform3D(R * T.b, pv + R * (T.at - pv))
		if q.lie > LIE: q.mi.position.y -= pow((q.lie - LIE) / SINK, 2.0) * (1.2 + T.h * 0.16)
	falling = falling.filter(func(q): return q.mi != null)
	for q in shaking:
		q.t += dt; var T: Dictionary = q.T; var a: float = q.k * 0.16 * exp(-q.t * 5.0) * sin(q.t * 24.0)
		_show(T, Transform3D(Basis(Vector3(q.way.y, 0, -q.way.x), a) * T.b, T.at) if q.t < 0.9 else Transform3D(T.b, T.at))
	shaking = shaking.filter(func(q): return q.t < 0.9)
	for q in growing:
		q.t += dt; var T: Dictionary = q.T; var k := clampf(q.t / 5.0, 0.0, 1.0); k = 1.0 - pow(1.0 - k, 3.0) * cos(k * 5.0)
		_show(T, Transform3D(T.b.scaled(Vector3.ONE * maxf(0.001, k)), T.at))
		if q.t >= 5.0: _show(T, Transform3D(T.b, T.at))
	growing = growing.filter(func(q): return q.t < 5.0)

func _land(q: Dictionary) -> void:
	var T: Dictionary = q.T; var big := clampf(T.h / 6.0, 0.6, 1.6)
	_snd("treeFall", T.at + Vector3(q.way.x, 0, q.way.y) * T.h * 0.5, big)
	var F := KsU.node("FX"); var G := KsU.node("Ground")
	var n := int(3 + T.h * 0.7); var D: Array = G.dirt() if G else [0.3, 0.25, 0.2]
	for i in n:
		var p: Vector2 = Vector2(T.at.x, T.at.z) + q.way * T.h * (0.25 + 0.75 * i / n); var y: float = W.height(p.x, p.y)
		if F: for sg: float in [-1.0, 1.0]:
			var v := 1.6 + randf() * 2.2
			F.alpha.add(p.x, y + 0.2, p.y, -q.way.y * sg * v, 0.5 + randf() * 0.7, q.way.x * sg * v, 0.8 + randf() * 0.5, 0.5, 1.9 * big, [D[0] * 1.7 + 0.1, D[1] * 1.7 + 0.1, D[2] * 1.7 + 0.1], 0.34, null, -0.15, 2.6, 0, randf() * 6, randf() - 0.5, 0.05)
	_leaves(T, T.at + Vector3(q.way.x * T.h * 0.7, 0.9, q.way.y * T.h * 0.7), T.h * 0.3, 40)
	if F: F._shake_at(0.16 * big, T.at.x + q.way.x * T.h * 0.5, T.at.z + q.way.y * T.h * 0.5)
	_crush(q)

## whoever stands under it. Together each tree hurts in one copy only: where it was felled (a friend's copy counts only the ones he felled himself)
func _crush(q: Dictionary) -> void:
	var E := KsU.node("Enemies"); var C := KsU.node("Captain"); var B := KsU.node("Battle")
	if E == null or C == null or B == null or not B.active: return
	if q.far or KsNet.co and KsNet.co.in_it and KsNet.co.guest and not q.own: return
	var T: Dictionary = q.T; var a := Vector2(T.at.x, T.at.z); var b: Vector2 = a + q.way * T.h * 0.92; var m := (a + b) * 0.5; var dmg: float = float(C.dmg_base) * 2.2 * clampf(T.h / 6.0, 0.6, 1.6)
	var src: Variant = C.strike_src()
	C.for_foes(m.x, m.y, T.h * 0.5 + 2.0, func(e):
		if not e.alive or C.ev(e, "kite", false): return
		var p := Vector2(e.x, e.z); var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		if c.distance_to(p) > 1.1 + T.h * 0.06 + float(C.ev(e.def, "rad", 0.8)) * e.scale * 0.6: return
		n_crush += 1; d_crush += minf(dmg, e.hp + e.plates); E.damage(e, dmg, "phys", src, {"fxDir": q.way})
		if e.alive and not e.boss: e.stun_t = maxf(e.stun_t, 1.1))

# ------------------------------------------------------------------------------------------------- after it
## a new wave: who has lain long enough grows again
func _spring() -> void:
	var C := KsU.node("Captain")
	for T in trees:
		if T.up or _wave - T.wave < REGROW and _wave >= T.wave: continue
		if falling.any(func(q): return q.T == T) or C and Vector2(C.x - T.at.x, C.z - T.at.z).length() < 2.5: continue
		T.up = true; T.life = T.full; _solid(T, true); growing.append({"T": T, "t": -randf() * 2.0})
		if T.stump: T.stump.queue_free(); T.stump = null

func _show(T: Dictionary, x: Transform3D) -> void:
	T.mm.multimesh.set_instance_transform(T.i, x)
	for c in T.mm.get_children(): if c is MultiMeshInstance3D: c.multimesh.set_instance_transform(T.i, x)

func _solid(T: Dictionary, stand: bool) -> void:
	var S: KsSolids = W.solids
	if S == null: return
	if stand:
		if T.solid: S._add(T.solid); T.solid = null
		return
	for o in S.near(T.at.x, T.at.z):
		if absf(o[0] - T.at.x) < 0.02 and absf(o[1] - T.at.z) < 0.02 and o[3] == 0.0 and o.size() == 10: T.solid = o; S.take(o); return

func _put_stump(T: Dictionary, h: float) -> void:
	if T.kind == "bamboo": return
	if _stump == null: _stump = _stump_mesh()
	var mi := MeshInstance3D.new(); mi.mesh = _stump; mi.material_override = W.flora_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var r: float = maxf(0.16, T.r * 1.12); mi.transform = Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(r, h + 0.06, r)), T.at); add_child(mi); T.stump = mi

## one stump, a metre high and wide: bark outside, pale rings on its cut (the flora shader's own vertex layout, tools/world/flora.gd)
static func _stump_mesh() -> ArrayMesh:
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var K := PackedByteArray(); var I := PackedInt32Array(); const SG := 14
	var put := func(p: Vector3, n: Vector3, c: Color, uv: Vector2) -> void: P.append(p); N.append(n.normalized()); C.append(c); U.append(uv); U2.append(Vector2.ZERO); K.append_array([0, 0, 0, 0])
	var bark := Color("#5b4330"); var R := func(a: float) -> float: return 1.0 + 0.10 * sin(a * 3.0 + 1.0) + 0.06 * sin(a * 7.0)
	for i in SG + 1:
		var a := TAU * i / SG; var d := Vector3(cos(a), 0, sin(a)); var f: float = R.call(a)
		for q in [[-0.3, 1.75, 0.5], [0.12, 1.35, 0.7], [0.45, 1.05, 0.9], [1.0 + 0.05 * sin(a * 2.0), 1.0, 1.0]]: put.call(d * f * q[1] + Vector3(0, q[0], 0), d + Vector3(0, 0.25, 0), Color(bark, q[2]), Vector2(i / float(SG) * 3.0, q[0]))
	for i in SG: for j in 3: var q := i * 4 + j; I.append_array([q, q + 4, q + 1, q + 1, q + 4, q + 5])
	for ring in [[1.0, "#8a6440"], [0.86, "#d9b27c"], [0.62, "#c2935c"], [0.56, "#e0bd8a"], [0.3, "#c2935c"], [0.24, "#dcb680"], [0.0, "#b98852"]]:
		for i in SG + 1: var a := TAU * i / SG; put.call(Vector3(cos(a) * ring[0] * R.call(a), 1.0 + 0.05 * sin(a * 2.0) * ring[0], sin(a) * ring[0] * R.call(a)), Vector3.UP, Color(ring[1]), Vector2(0.1 * i, ring[0] * 0.3))
	var b0 := (SG + 1) * 4
	for j in 6: for i in SG: var q := b0 + j * (SG + 1) + i; I.append_array([q, q + 1, q + SG + 1, q + 1, q + SG + 2, q + SG + 1])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_COLOR] = C; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = U2; A[Mesh.ARRAY_CUSTOM0] = K; A[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); return m

# ------------------------------------------------------------------------------------------------- dust, chips, leaves, sound
func _chips(T: Dictionary, p: Vector3, way: Vector2) -> void:
	var F := KsU.node("FX")
	if F == null or not _on_screen(T): return
	for i in 7: F.ink.add(p.x, p.y, p.z, -way.x * (1.0 + randf() * 2.5) + (randf() - 0.5) * 3.0, 1.0 + randf() * 2.8, -way.y * (1.0 + randf() * 2.5) + (randf() - 0.5) * 3.0, 0.6, 0.11, 0.05, [0.50, 0.34, 0.18], 0.95, [0.35, 0.23, 0.12], 12, 0.4, 0, randf() * 6, 8.0)

func _leaves(T: Dictionary, p: Vector3, wide: float, n: int) -> void:
	var F := KsU.node("FX"); var c: String = WOOD[T.kind][2]
	if F == null or c == "" or not _on_screen(T): return
	var v := KsU.lin(c)
	for i in int(n * WOOD[T.kind][3]):
		var k := 0.7 + randf() * 0.5; var d := Vector3(randf() - 0.5, randf() * 0.6, randf() - 0.5) * 2.0
		F.petal.add(p.x + d.x * wide, p.y + d.y * wide * 0.6, p.z + d.z * wide, d.x * 3.4, 1.6 + randf() * 2.6, d.z * 3.4, 2.0 + randf() * 1.6, 0.20 + randf() * 0.08, 0.15, [v.x * k, v.y * k, v.z * k], 0.9, null, 2.2, 1.9, 0, randf() * 6, (randf() - 0.5) * 9.0)

func _snd(n: String, p: Vector3, k: float) -> void: KsU.sfx(n, {"x": p.x, "z": p.z, "gainK": k})
