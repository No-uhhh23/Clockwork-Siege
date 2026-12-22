extends Node
## V6.2 Boons (section 20, batch 47/49/51): the castle's legendary cards that act on their own during a wave. The Castle Dragon
## (exported model, assets/castle/dragon.scn), Wrath of the Storm, Falling Stars, Boiling Oil, Hail of Arrows, the Great Bell,
## the Wind of the Kami, Starfall (elite), and the Phoenix Banner (Castle.batter calls rise() when the walls would fall).
## Passive boons (drums, edge, grit, tithe, banners, the other elites) are read by Castle (boon(k)) and Captain.
## Stepped by Castle.update (as V6.2). Every number is V6.2's.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Foe := preload("res://scripts/enemies/foe.gd")

const BOON_ACT := {"dragon": "dragon", "storm": "storm", "comet": "comet", "oil": "oil", "volley": "volley", "bell": "bell", "kami": "kami", "e_stars": "starfall"}

var t := {}
var rose := 0
var src := CastleSrc.new("boon")
var stars: Array = []
var dr: Dictionary = {}             # the dragon: {g, parts, legs, pts (sampled flight), cum, len, d, on, lv, hit, last, fa, fb}
var _later: Array = []
var _sim_t := 0.0
var _star_mesh: Mesh
var _o := GamePath.Out.new()

func C() -> Node: return KsU.node("Castle")
func B() -> Node: return KsU.node("Battle")
func lv(k: String) -> int: return C().boon(k) if C() else 0
func _toast(txt: String) -> void:
	var b := B()
	if b and not b.attract: KsU.call_sys("Hud", &"toast", [txt])
func _after(d: float, f: Callable) -> void: _later.append([d, f])
## Ground's tint / glow tables (V6.2 GTINT / GHOT)
func _gt(tab: String, k: String) -> Variant:
	var g := KsU.node("Ground")
	return (g.get(tab) as Dictionary).get(k) if g and g.get(tab) is Dictionary else null

func reset() -> void:
	t = {"dragon": 8.0, "storm": 10.0, "comet": 6.0, "oil": 4.0, "volley": 7.0, "bell": 12.0, "kami": 20.0, "e_stars": 16.0}
	rose = 0; _later = []
	if dr.size():
		dr.on = false; dr.g.visible = false
	for s in stars: s.m.queue_free()
	stars = []

## a share of the foe's whole health, so a boon is worth as much in the last realm as in the first; great engines shrug most of it off
func hit(e: Foe, share: float, flat: float, type: String) -> void:
	if not e.alive: return
	var k := 0.06 if e.boss else 0.22 if e.warlord else 0.4 if e.titan else 0.7 if e.brute else 1.0
	Enemies.damage(e, e.max_hp * share * k + flat, type, src)

func update(dt: float) -> void:
	if not (dt > 0.0): return
	_sim_t += dt
	var i := 0
	while i < _later.size():
		_later[i][0] -= dt
		if _later[i][0] <= 0.0:
			var f: Callable = _later[i][1]; _later.remove_at(i); f.call()
		else: i += 1
	fly(dt); fall(dt)
	var b := B()
	if not b or b.state != "wave" or Enemies.list.is_empty(): return
	var wr := 1.0 + 0.3 * lv("e_wrath")
	for k in BOON_ACT:
		var l := lv(k)
		if not l: continue
		t[k] = float(t.get(k, 6.0)) - dt * wr
		if t[k] <= 0.0:
			var nx: Variant = call(BOON_ACT[k], l)
			t[k] = float(nx) if nx else 2.0

## the thickest knot of foes among a few picked at random (r = how close counts), or null
func crowd(r: float, tries: int, near: Variant = null) -> Foe:
	var best: Foe = null
	var bn := 1
	var L := Enemies.list
	if L.is_empty(): return null
	for i in tries:
		var e: Foe = L[randi() % L.size()]
		if not e or not e.alive or (near is Callable and not near.call(e)): continue
		var n := Enemies.in_radius(e.x, e.z, r).size()
		if n > bn: bn = n; best = e
	return best

func _alive() -> bool:
	var b := B()
	return b != null and b.active

# ------------------------------------------------------------------------------------------------- boiling oil
func oil(l: int) -> float:
	var c := C()
	var R0: float = c.outer_r() if c.work("walls") else c.wall_r()
	var b := crowd(5, 24, func(e): var d := KsU.hyp(e.x, e.z); return d < R0 + 8 and d > R0 - 6)
	if not b: return 1.5
	var bx := b.x
	var bz := b.z
	var a := atan2(bz, bx)
	var wx := cos(a) * R0
	var wz := sin(a) * R0
	var wy: float = c.y + (c.wall_h if c.wall_h else 3.0) + 1.5
	var r := 4.5 + 0.5 * l
	for i in 12:
		_after(i * 0.035, func():
			var t_ := i / 11.0
			var x := lerpf(wx, bx, t_ * 0.8)
			var z := lerpf(wz, bz, t_ * 0.8)
			KsU.fx(&"fire", [x + (randf() - 0.5) * 1.2, lerpf(wy, KsU.ground_y(x, z) + 0.6, t_ * t_), z + (randf() - 0.5) * 1.2, 2, 1.5, 0.45]))
	KsU.sfx("fireball", {"x": wx, "z": wz})
	_after(0.42, func():
		if not _alive(): return
		var gy := KsU.ground_y(bx, bz)
		for i in 9:
			var q := randf() * TAU
			var rr := sqrt(randf()) * r
			KsU.fx(&"fire", [bx + cos(q) * rr, gy + 0.5, bz + sin(q) * rr, 1, 2.4, 1.0])
		KsU.fx(&"smoke", [bx, gy + 1.2, bz, 6, r * 0.6, [0.12, 0.1, 0.09], 0.5, 1.8, 1.6]); KsU.fx(&"light", [bx, gy + 2, bz, 10, [6, 2.6, 0.6], 0.3, 1])
		KsU.gnd(&"burn", [bx, bz, r * 0.75, 0.8, 0.9]); KsU.gnd(&"mark", ["scorch", bx, bz, r * 1.1, {"life": 14}])
		for e in Enemies.in_radius(bx, bz, r):
			hit(e, 0.12 + 0.04 * l, 25, "fire")
			if e.alive: KsU.combat().burn(e, 14 + 5 * l, 3, null)
		KsU.sfx("fireball", {"x": bx, "z": bz}))
	return maxf(3.2, 8.5 - 0.9 * l)

# ------------------------------------------------------------------------------------------------- a hail of arrows from the walls
func volley(l: int) -> float:
	var b := crowd(6, 18)
	if not b: return 2.0
	var bx := b.x
	var bz := b.z
	var n := 14 + 5 * l
	var r := 5.0 + 0.4 * l
	var dmg := maxf(18.0, (b.max_hp if b.max_hp else 100.0) * (0.05 + 0.012 * l))
	var a := atan2(-bz, -bx)
	var ox := cos(a)
	var oz := sin(a)
	for i in n:
		_after(0.05 + i * 0.022, func():
			if not _alive(): return
			var q := randf() * TAU
			var rr := sqrt(randf()) * r
			var tx := bx + cos(q) * rr
			var tz := bz + sin(q) * rr
			var ty := KsU.ground_y(tx, tz) + 0.3
			var sx := tx + ox * (9 + randf() * 4) + (randf() - 0.5) * 3
			var sz := tz + oz * (9 + randf() * 4) + (randf() - 0.5) * 3
			KsU.combat().fire({"kind": "arrow", "x": sx, "y": ty + 24 + randf() * 6, "z": sz, "tx": tx, "ty": ty, "tz": tz, "speed": 46 + randf() * 8, "dmg": dmg, "dtype": "pierce", "src": src, "pierce": 1, "range": 60, "life": 2.5, "st": {}}))
	for i in 3: _after(i * 0.12, func(): KsU.sfx("bow", {"x": bx, "z": bz}))
	_toast("Arrows rain from the walls")
	return maxf(8.0, 20.0 - 2 * l)

# ------------------------------------------------------------------------------------------------- the great bell
func bell(l: int) -> float:
	if Enemies.list.size() < 2: return 2.0
	var c := C()
	var R0: float = c.wall_r()
	var R1: float = c.outer_r() + 34 + 7 * l
	var dur := 1.6
	var N := 14
	var seen := {}
	var share := 0.16 + 0.05 * l
	KsU.sfx("storyToll", {"x": 0, "z": 0}); KsU.shake(0.3, 0, 0); _toast("The great bell tolls")
	for s in range(1, N + 1):
		_after(s * dur / N, func():
			if not _alive(): return
			var rad := R0 + (R1 - R0) * s / N
			var r0 := R0 + (R1 - R0) * (s - 1) / N
			var m := roundi(minf(72, 18 + rad * 0.8) * (0.5 if KsU.fxk() < 0.6 else 1.0))
			for i in m:
				var a := (i + randf() * 0.6) / m * TAU
				var x := cos(a) * rad
				var z := sin(a) * rad
				KsU.fx(&"alpha", [x, KsU.ground_y(x, z) + 0.4, z, cos(a) * 7, 2.2 + randf() * 1.5, sin(a) * 7, 1.0, 1.3, 3.8, [0.6, 0.53, 0.42], 0.55, null, -0.5, 1.4, 0, randf() * 6, 0.4])
			for e in Enemies.in_radius(0, 0, rad + 1):
				if seen.has(e) or KsU.hyp(e.x, e.z) < r0 - 1.5: continue
				seen[e] = true
				hit(e, share, 30, "magic")
				KsU.fx(&"sparks", [e.x, e.y + float(e.def.get("center", 0.6)), e.z, 5, 5, [3.4, 3.0, 1.9], 0.3, 0.06]))
	return maxf(14.0, 32.0 - 4.5 * l)

# ------------------------------------------------------------------------------------------------- the wind of the kami
func kami(l: int) -> float:
	if Enemies.list.size() < 3: return 3.0
	var a := randf() * TAU
	var dx := cos(a)
	var dz := sin(a)
	var px := -dz
	var pz := dx
	var F := 150.0
	var dur := 2.4
	var N := 24
	var share := 0.28 + 0.1 * l
	var seen := {}
	KsU.sfx("gust", {"x": 0, "z": 0, "size": "L"}); _after(0.6, func(): KsU.sfx("gust", {"x": 0, "z": 0, "size": "L"}))
	_toast("The wind of the kami")
	for s in range(0, N + 1):
		_after(s * dur / N, func():
			if not _alive(): return
			var d := -F + 2 * F * s / N
			var d0 := d - 2 * F / N
			for i in (8 if KsU.fxk() < 0.6 else 18):
				var w := (randf() - 0.5) * 2 * F * 0.92
				var x := dx * d + px * w
				var z := dz * d + pz * w
				var y := KsU.ground_y(x, z) + 0.5 + randf() * 3.5
				var L := 5 + randf() * 6
				KsU.fx(&"rib", [[x - dx * L, y, z - dz * L, x, y + 0.25, z], 0.1 + randf() * 0.08, [0.9, 0.94, 1.0], 0.45, true])
			for e in Enemies.list:
				if not e.alive or seen.has(e): continue
				var p := e.x * dx + e.z * dz
				if p >= d0 - 1 and p <= d + 1:
					seen[e] = true; hit(e, share, 60, "pierce")
					KsU.fx(&"sparks", [e.x, e.y + float(e.def.get("center", 0.6)), e.z, 6, 7, [3.2, 3.4, 3.6], 0.3, 0.06]))
	return maxf(26.0, 52.0 - 8 * l)

# ------------------------------------------------------------------------------------------------- five falling stars at once (elite)
func starfall(l: int) -> float:
	for i in 5:
		_after(i * 0.28, func():
			var b := B()
			if b and b.active and b.state == "wave": comet(3 + 2 * l))
	_toast("The sky breaks")
	return maxf(20.0, 46.0 - 8 * l)

# ------------------------------------------------------------------------------------------------- the storm
func storm(l: int) -> float:
	var L := Enemies.list.filter(func(e): return e.alive)
	if L.size() < 3: return 2.0
	var n := mini(L.size(), 8 + l * 5)
	for i in n:
		var e: Foe = L[randi() % L.size()]
		_after(0.1 + i * 0.11 + randf() * 0.08, func(): bolt(e, l, i))
	_toast("The storm breaks"); KsU.sfx("thunder", {"x": 0, "z": 0, "size": "L"}); KsU.shake(0.3, 0, 0)
	return maxf(14.0, 30.0 - l * 3)

func bolt(e: Foe, l: int, i: int) -> void:
	if not e.alive or not _alive(): return
	var y := KsU.ground_y(e.x, e.z)
	KsU.fx(&"bolt", [e.x + (randf() - 0.5) * 9, y + 38, e.z + (randf() - 0.5) * 9, e.x, e.y + float(e.def.get("center", 0.6)), e.z, [2.4, 3.2, 5.2], 0.34, 0.24, 3])
	KsU.gnd(&"zap", [e.x, e.z, 1.5, 2.5]); KsU.gnd(&"burn", [e.x, e.z, 1.1, 0.4, 0.5]); KsU.fx(&"light", [e.x, y + 2, e.z, 12, [2, 3, 6], 0.16, 1])
	KsU.fx(&"sparks", [e.x, e.y + 0.6, e.z, 12, 9, [2.4, 3.2, 5], 0.4, 0.08])
	hit(e, 0.4 + 0.08 * l, 40, "magic")
	for o in Enemies.in_radius(e.x, e.z, 2.2):
		if o != e: hit(o, 0.15, 15, "magic")
	if i % 3 == 0: KsU.sfx("zap", {"x": e.x, "z": e.z})

# ------------------------------------------------------------------------------------------------- falling stars
func comet(l: int) -> float:
	var best: Foe = null
	var bn := 0
	var L := Enemies.list
	if L.is_empty(): return 2.0
	for i in 18:
		var e: Foe = L[randi() % L.size()]
		if not e or not e.alive or e.s < (e.path.ext_s if e.path else 0.0): continue
		var n := Enemies.in_radius(e.x, e.z, 5).size()
		if n > bn: bn = n; best = e
	if not best: return 2.0
	var a := randf() * TAU
	var ox := best.x
	var oz := best.z
	if best.path:
		best.path.at(minf(best.path.L, best.s + float(best.def.get("speed", 1.0)) * 1.1), best.lane, _o); ox = _o.x; oz = _o.z
	var m := MeshInstance3D.new()
	m.mesh = _star()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var host := C().get("view") as Node3D
	(host.get_parent() if host else self).add_child(m)
	stars.append({"m": m, "t": 0.0, "x": ox, "z": oz, "y": KsU.ground_y(ox, oz), "dx": cos(a) * 34, "dz": sin(a) * 34, "r": 4.6 + l * 0.5, "lv": l})
	KsU.sfx("whoosh", {"x": ox, "z": oz})
	return maxf(9.0, 22.0 - l * 2)

## the star: a dark rock with glowing crystals (V6.2 builds it once; a sphere with an emissive skin stands in)
func _star() -> Mesh:
	if _star_mesh: return _star_mesh
	var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 12; s.rings = 6
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#3a1a12"); mt.roughness = 0.9
	mt.emission_enabled = true; mt.emission = Color("#ff8a2a"); mt.emission_energy_multiplier = 2.6
	s.material = mt
	_star_mesh = s
	return s

func fall(dt: float) -> void:
	var i := stars.size() - 1
	while i >= 0:
		var s: Dictionary = stars[i]
		s.t += dt
		var u := minf(1.0, s.t / 0.95)
		var k := 1.0 - u * u * 0.35 - u * 0.65
		var m: MeshInstance3D = s.m
		var x: float = s.x + s.dx * k
		var y: float = s.y + 0.4 + 62 * k
		var z: float = s.z + s.dz * k
		var sz: float = 1.1 + 0.16 * s.lv
		m.position = Vector3(x, y, z)
		m.scale = Vector3.ONE * sz
		m.rotation = Vector3(s.t * 5, s.t * 7, 0)
		for q in (2 if KsU.fxk() < 0.6 else 6):
			var b_ := randf() * dt * 1.6
			var px: float = x + s.dx * b_
			var py: float = y + 62 * b_
			var pz: float = z + s.dz * b_
			KsU.fx(&"fire", [px + (randf() - 0.5) * sz, py + (randf() - 0.5) * sz, pz + (randf() - 0.5) * sz, 1, 2 * sz, 0.5])
			KsU.fx(&"spk", [px, py, pz, (randf() - 0.5) * 4, 2, (randf() - 0.5) * 4, 0.5, 0.2, 0.04, [4, 2.6, 4.4], 1])
		KsU.fx(&"light", [x, y, z, 14, [5, 3, 5], 0.1, 0.8])
		if u >= 1.0:
			m.queue_free(); stars.remove_at(i)
			KsU.fx(&"explosion", [s.x, s.y + 0.5, s.z, s.r, "fire"]); KsU.gnd(&"blast", [s.x, s.y, s.z, s.r, "blast", null])
			KsU.gnd(&"mark", ["crater", s.x, s.z, s.r * 1.3, {"life": 26, "tint": _gt("GTINT", "earth"), "glow": _gt("GHOT", "fire"), "hot": 2.5}]); KsU.gnd(&"burn", [s.x, s.z, s.r * 0.75, 0.9, 1])
			for e in Enemies.in_radius(s.x, s.z, s.r):
				hit(e, (0.55 + 0.07 * s.lv) * (1.0 - 0.5 * KsU.hyp(e.x - s.x, e.z - s.z) / s.r), 60, "blast")
				if e.alive: KsU.combat().burn(e, 20, 3, null)
			KsU.shake(0.45, s.x, s.z); KsU.sfx("boomBig", {"x": s.x, "z": s.z})
		i -= 1

# ------------------------------------------------------------------------------------------------- the phoenix (true = it rose)
func rise() -> bool:
	var l := lv("phoenix")
	var b := B()
	if not b or b.attract or rose >= l: return false
	rose += 1
	b.gate = b.gate_max * 0.6
	var c := C()
	var R0: float = c.outer_r() + 3
	var y: float = c.y
	for w in 5:
		_after(w * 0.16, func():
			var r := R0 + w * 5
			KsU.fx(&"ring", [0.0, y + 0.4, 0.0, r, [6, 2.6, 0.6], 0.7, 1.4])
			var n := roundi(r * (1.0 if KsU.fxk() < 0.6 else 1.9))
			for i in n:
				var a := (i + randf() * 0.6) / n * TAU
				var x := cos(a) * r
				var z := sin(a) * r
				KsU.fx(&"fire", [x, KsU.ground_y(x, z) + 0.8, z, 1, 2.8, 0.9])
				if randf() < 0.45:
					var b_ := r + (randf() - 0.5) * 6
					KsU.gnd(&"burn", [cos(a) * b_, sin(a) * b_, 1.4 + randf() * 1.6, 0.4 + randf() * 0.4, 0.9])
			for e in Enemies.in_radius(0, 0, r + 2.5):
				if KsU.hyp(e.x, e.z) > r - 5:
					hit(e, 1.05, 200, "fire")
					if e.alive: KsU.combat().burn(e, 60, 4, null))
	# the bird itself: two wings of flame over the keep
	var cam := KsU.node("Cam")
	var ry: float = float(cam.yaw) if cam and "yaw" in cam else 0.0
	var cc := cos(ry)
	var qq := sin(ry)
	var top: float = c.top if c.top else 8.0
	for i in 190:
		var u := (i >> 1) / 95.0
		var side := 1.0 if i % 2 else -1.0
		var w := u * 15
		var up := sin(u * 2.5) * 8 - u * 1.5
		var sw := randf() * 2.2 * (1 - u * 0.4)
		_after(0.1 + u * 0.45, func(): KsU.fx(&"fire", [side * w * cc, y + top + 4 + up - sw, -side * w * qq, 1, 3.4 - u * 1.6, 1.3]))
	KsU.shake(0.7); KsU.sfx("enshrine", {"x": 0, "z": 0}); KsU.sfx("boomBig", {"x": 0, "z": 0})
	var left := l - rose
	KsU.call_sys("Hud", &"banner", ["The castle rises from its ashes", "Phoenix Banner", ("It can rise %d more time%s" % [left, "s" if left > 1 else ""]) if left > 0 else "It can rise no more this battle", "asc"])
	return true

# ------------------------------------------------------------------------------------------------- the dragon
## the exported model (Boons.dragonBuild, batch 51): part_0 the head, part_1.. the body down to the tail, legs as children
func _dragon_build() -> void:
	var ps := load("res://assets/castle/dragon.scn") as PackedScene
	var g: Node3D = ps.instantiate() if ps else Node3D.new()
	var host := C().get("view") as Node3D
	(host.get_parent() if host else self).add_child(g)
	g.visible = false
	var meta := {}
	var f := FileAccess.open("res://assets/castle/dragon.json", FileAccess.READ)
	if f: meta = JSON.parse_string(f.get_as_text())
	var parts: Array = []
	var legs: Array = []
	var ph: Array = meta.get("legs", [])
	for i in 64:
		var p := g.find_child("part_%d" % i, true, false) as Node3D
		if not p: break
		parts.append(p)
		for lg in p.get_children():
			if str(lg.name).begins_with("leg_"):
				var li := int(str(lg.name).substr(4))
				legs.append({"m": lg, "ph": float(ph[li]) if li < ph.size() else 0.0})
	dr = {"g": g, "parts": parts, "seg": meta.get("seg", []), "legs": legs, "on": false}

func dragon(l: int) -> float:
	if dr.size() and dr.on: return 4.0
	var P: GamePath = null
	var bn := 2
	for p in B().paths:
		var n := 0
		for e in Enemies.list:
			if e.alive and e.path == p and e.s > p.L - 72: n += 1
		if n > bn: bn = n; P = p
	if not P: return 2.0
	if dr.is_empty(): _dragon_build()
	var c := C()
	var top: float = c.y + (c.top if c.top else 9.0)
	var pts: Array[Vector3] = []
	P.at(maxf(0, P.L - 22), 0, _o)
	var a0 := atan2(_o.z, _o.x)
	var ca := cos(a0)
	var sa := sin(a0)
	pts.append_array([Vector3(-ca * 1.5, top - 3, -sa * 1.5), Vector3(-ca * 7 + sa * 7, top + 5, -sa * 7 - ca * 7), Vector3(-sa * 6, top + 12, ca * 6), Vector3(ca * 12, top + 7, sa * 12)])
	var sA := P.L - 8
	var sB := maxf(0, P.L - 64 - l * 4)
	var first := -1
	var o2 := GamePath.Out.new()
	var s := sA
	var i := 0
	while s >= sB:
		P.at(s, 0, _o); P.at(maxf(0, s - 2), 0, o2)
		var dx := o2.x - _o.x
		var dz := o2.z - _o.z
		var L := KsU.hyp(dx, dz)
		if L == 0.0: L = 1.0
		var w := sin(i * 1.15) * 1.5
		if first < 0: first = pts.size()
		pts.append(Vector3(_o.x - dz / L * w, KsU.ground_y(_o.x, _o.z) + 4.4 + sin(i * 0.9) * 0.8, _o.z + dx / L * w))
		s -= 7; i += 1
	var pa := pts[pts.size() - 1]
	var pb := pts[pts.size() - 2]
	var ux := pa.x - pb.x
	var uz := pa.z - pb.z
	var ul := KsU.hyp(ux, uz)
	if ul == 0.0: ul = 1.0
	for k in range(1, 6): pts.append(Vector3(pa.x + ux / ul * k * 9, pa.y + k * k * 2.6, pa.z + uz / ul * k * 9))
	# the flight: a centripetal Catmull-Rom through pts, sampled densely; fa/fb = where the fire starts and stops (as curve t)
	var samp := _catmull(pts, 12)
	var cum := PackedFloat32Array([0.0])
	for q in range(1, samp.size()): cum.append(cum[q - 1] + samp[q].distance_to(samp[q - 1]))
	dr.pts = samp; dr.cum = cum; dr.len = cum[cum.size() - 1]; dr.d = 0.0; dr.on = true; dr.g.visible = true; dr.lv = l
	dr.hit = {}; dr.last = -9.0
	var segs := float(pts.size() - 1)
	dr.fa = first / segs; dr.fb = (pts.size() - 6) / segs
	KsU.sfx("bossRoar", {}); _toast("The castle’s dragon wakes")
	return maxf(16.0, 36.0 - l * 4)

## centripetal Catmull-Rom through P (open, ends clamped like three.js), n samples per span; returns the points
func _catmull(P: Array[Vector3], n: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var m := P.size()
	for i in m - 1:
		var p0: Vector3 = P[i - 1] if i > 0 else P[0] * 2.0 - P[1]
		var p1: Vector3 = P[i]
		var p2: Vector3 = P[i + 1]
		var p3: Vector3 = P[i + 2] if i + 2 < m else P[m - 1] * 2.0 - P[m - 2]
		var t1 := maxf(1e-4, pow(p0.distance_to(p1), 0.5))
		var t2 := t1 + maxf(1e-4, pow(p1.distance_to(p2), 0.5))
		var t3 := t2 + maxf(1e-4, pow(p2.distance_to(p3), 0.5))
		for k in n:
			var t := lerpf(t1, t2, float(k) / n)
			var A1 := (t1 - t) / t1 * p0 + t / t1 * p1
			var A2 := (t2 - t) / (t2 - t1) * p1 + (t - t1) / (t2 - t1) * p2
			var A3 := (t3 - t) / (t3 - t2) * p2 + (t - t2) / (t3 - t2) * p3
			var B1 := (t2 - t) / t2 * A1 + t / t2 * A2
			var B2 := (t3 - t) / (t3 - t1) * A2 + (t - t1) / (t3 - t1) * A3
			out.append((t2 - t) / (t2 - t1) * B1 + (t - t1) / (t2 - t1) * B2)
	out.append(P[m - 1])
	return out

## point at arc length d along the flight; also the curve parameter (0..1 over the control spans)
func _at(d: float) -> Vector3:
	var cum: PackedFloat32Array = dr.cum
	var d2 := clampf(d, 0.0, dr.len)
	var i := cum.bsearch(d2)
	if i <= 0: return dr.pts[0]
	if i >= cum.size(): return dr.pts[dr.pts.size() - 1]
	var f := (d2 - cum[i - 1]) / maxf(1e-5, cum[i] - cum[i - 1])
	return (dr.pts[i - 1] as Vector3).lerp(dr.pts[i], f)
func _t_at(d: float) -> float:
	var i := (dr.cum as PackedFloat32Array).bsearch(clampf(d, 0.0, dr.len))
	return float(i) / maxf(1.0, dr.pts.size() - 1)

func fly(dt: float) -> void:
	if dr.is_empty() or not dr.on: return
	dr.d += dt * 32
	if dr.d > dr.len + 36:
		dr.on = false; dr.g.visible = false; return
	var d: float = dr.d
	var T := _sim_t
	for i in dr.parts.size():
		var m: Node3D = dr.parts[i]
		var u: float = d / dr.len
		m.visible = u > 0 and u < 1
		if m.visible:
			var p := _at(d)
			var q := _at(minf(dr.len, d + dr.len * 0.004))
			m.position = p + Vector3(0, sin(d * 0.3 + T * 6) * 0.35, 0)
			if q.distance_squared_to(p) > 1e-6: m.look_at(q + Vector3(0, m.position.y - p.y, 0), Vector3.UP, true)
			m.rotate_object_local(Vector3.FORWARD, sin(d * 0.21 + T * 2.2) * 0.12)
			var k := minf(1.0, minf(u * 14, (1 - u) * 8))
			m.scale = Vector3.ONE * maxf(0.01, k) * 2.4
		d -= (1.15 if i == 0 else 0.82 * float(dr.seg[i - 1] if i - 1 < dr.seg.size() else 1.0)) * 2.4
	for L in dr.legs: (L.m as Node3D).rotation.x = sin(T * 5.2 + L.ph) * 0.55 - 0.35
	if dr.d >= dr.len: return
	var p := _at(dr.d)
	var tt := _t_at(dr.d)
	KsU.fx(&"light", [p.x, p.y, p.z, 13, [6, 2.8, 0.8], 0.1, 0.9])
	if tt < dr.fa - 0.02 or tt > dr.fb: return
	var gy := KsU.ground_y(p.x, p.z)
	for i in (2 if KsU.fxk() < 0.6 else 5):
		var a := randf() * TAU
		var r := randf() * 2.4
		KsU.fx(&"fire", [p.x + cos(a) * r, gy + 0.6 + randf(), p.z + sin(a) * r, 1, 2.2, 0.8])
		KsU.fx(&"spk", [p.x, p.y, p.z, cos(a) * 6, -3 + randf() * 5, sin(a) * 6, 0.6, 0.14, 0.03, [5, 2.6, 0.8], 1, [3, 0.8, 0.1], 6])
	if dr.d - dr.last > 1.7:
		dr.last = dr.d
		KsU.gnd(&"burn", [p.x, p.z, 2.3, 0.9, 1]); KsU.fx(&"lick", [p.x, gy + 0.5, p.z, 2, 0.9])
	for e in Enemies.in_radius(p.x, p.z, 5.2):
		if dr.hit.has(e): continue
		dr.hit[e] = true
		hit(e, 0.55 + 0.09 * dr.lv, 80, "fire")
		if e.alive: KsU.combat().burn(e, 45, 4, null)
