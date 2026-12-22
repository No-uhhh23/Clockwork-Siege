extends Node
## V6.2 SkyMissiles (batch 38/41): the workshop's "missiles" line. Four pads on the castle wall at the diagonals throw at the
## biggest foes on the field: trebuchets (levels 1-9, boulders), mortars (10-19, bombs), then sky missiles (20+, homing rockets
## that climb and dive). Each hit takes a share of the target's whole health (capped, bosses and warlords shrug most of it off).
## Models: the frames / racks and the moving arm / barrel exported into assets/castle/asc.scn (sky_*), the shots are the
## projectile models (boulder, mbomb, krocket). Stepped by Castle.update; every number is V6.2's.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const SKY_MISSILE := {"every": 9.0, "rateK": 0.055, "pct": 0.12, "pctLv": 0.012, "pctMax": 0.6, "warlordK": 0.3, "bossK": 0.08, "splash": 4.0, "splashK": 0.4, "apex": 34.0, "speed": 72.0, "mast": 2.2, "rackS": 1.45, "body": 0.8}
const SKY_STAGES := [
	{"at": 1, "kind": "treb", "name": "Trebuchets", "shot": "boulder", "T": [1.9, 3.1], "H": [16.0, 0.22], "splash": 3.2, "splashK": 0.4, "stun": 0.45},
	{"at": 10, "kind": "mortar", "name": "Mortars", "shot": "bomb", "T": [1.6, 2.6], "H": [20.0, 0.28], "splash": 4.5, "splashK": 0.45, "stun": 0.0},
	{"at": 20, "kind": "missile", "name": "Sky Missiles", "shot": "missile"},
]
const SKY_LOB := {"track": 9.0, "stoneS": 1.5, "bombS": 1.05, "armL": 3.9, "armC": 1.2, "axle": 2.5, "release": 1.95, "cock": -0.38, "swing": 0.32, "rewind": 2.2, "mortarA": 0.85}
const EDGE := 86.0     # PLAY.edge

var list: Array = []
var fired := 0                 # shots launched this session (tests)
var hits := 0.0                # damage dealt (tests)
var t := 2.0
var parts: Array = []          # [{g, piv, stone, kind, ph, t, i}]
var racks: Array = []
var src := CastleSrc.new("skyMissile")
var _host: Node3D
var _lvk := -1.0
var _stg := -1
var _later: Array = []
var _shot_mm := {}             # kind -> MultiMeshInstance3D

func C() -> Node: return KsU.node("Castle")
func lv() -> int: return C().shop("missiles") if C() else 0
func stage(l: int) -> int: return 2 if l >= 20 else 1 if l >= 10 else 0
func interval(l: int) -> float: return SKY_MISSILE.every / (1.0 + SKY_MISSILE.rateK * (maxf(1.0, C().shop_eff("missiles", l)) - 1.0))
func salvo(l: int) -> int: return 3 if l >= 20 else 2 if l >= 10 else 1
func pct(l: int) -> float: return minf(SKY_MISSILE.pctMax, SKY_MISSILE.pct + SKY_MISSILE.pctLv * (maxf(1.0, C().shop_eff("missiles", l)) - 1.0))
func _after(d: float, f: Callable) -> void: _later.append([d, f])

func clear() -> void:
	list = []; t = 2.0; _later = []
	for P in parts: P.ph = 0; P.t = 0.0

## the four pads on the wall line at the diagonals (between the gates), in the castle group's frame
func pads() -> Array:
	var c := C()
	var R0: float = c.get("_wr") if c.get("_wr") else 9.6
	R0 *= 0.875
	var yy: float = c.wall_h + 0.15 * c._k
	var o: Array = []
	for i in 4:
		var a := PI / 4 + i * PI / 2
		o.append({"x": cos(a) * R0, "y": yy, "z": sin(a) * R0, "a": a, "i": i})
	return o

## a point in a pad's own frame (+z = out over the field) -> world
func pad_pt(p: Dictionary, lx: float, ly: float, lz: float) -> Vector3:
	var c := C()
	var k: float = c._k
	var th: float = -p.a + PI / 2
	var cs := cos(th)
	var sn := sin(th)
	return Vector3(p.x + (lx * cs + lz * sn) * k, c.y - 0.05 + p.y + ly * k, p.z + (-lx * sn + lz * cs) * k)

func build_racks() -> void:
	for n in racks: if is_instance_valid(n): n.queue_free()
	for P in parts: if is_instance_valid(P.g): P.g.queue_free()
	racks = []; parts = []
	var c := C()
	var view: Node3D = c.get("view")
	_host = view.group if view and view.group else view
	if _host == null: return
	var k: float = c._k
	var st := stage(lv())
	var kind: String = SKY_STAGES[st].kind
	for p in pads():
		var fr := CastleAsc.piece("sky_" + kind)
		if fr:
			fr.position = Vector3(p.x, p.y, p.z); fr.rotation.y = -p.a + PI / 2; fr.scale = Vector3.ONE * k
			_host.add_child(fr); racks.append(fr)
		if kind != "missile":
			var g := Node3D.new()
			g.position = Vector3(p.x, p.y, p.z); g.rotation.y = -p.a + PI / 2; g.scale = Vector3.ONE * k
			var piv := Node3D.new(); g.add_child(piv)
			var m := CastleAsc.piece("sky_arm" if kind == "treb" else "sky_barrel")
			if m: piv.add_child(m)
			var stone: Node3D = null
			if kind == "treb":
				piv.position = Vector3(0, SKY_LOB.axle, 0); piv.rotation.x = SKY_LOB.cock
				stone = _proj("boulder")
				if stone:
					stone.scale = Vector3.ONE * SKY_LOB.stoneS * 0.62; stone.position = Vector3(0, -0.35, -SKY_LOB.armL - 0.1); piv.add_child(stone)
			else:
				piv.position = Vector3(0, 1.05, -0.15); piv.rotation.x = -SKY_LOB.mortarA
			_host.add_child(g)
			parts.append({"g": g, "piv": piv, "stone": stone, "kind": kind, "ph": 0, "t": 0.0, "i": p.i})
	_lvk = k; _stg = st

func _proj(nm: String) -> Node3D:
	var path := KsU.mpath("res://assets/models/projectiles/%s.glb" % nm)
	if not ResourceLoader.exists(path): return null
	return (load(path) as PackedScene).instantiate()

func update(dt: float) -> void:
	var l := lv()
	var c := C()
	_tick_later(dt)
	if l > 0 and (racks.is_empty() or not is_instance_valid(racks[0]) or racks[0].get_parent() != (c.view.group if c.view.group else c.view) or _lvk != c._k or _stg != stage(l)):
		build_racks()
	for n in racks: if is_instance_valid(n): n.visible = l > 0
	for P in parts:
		if is_instance_valid(P.g): P.g.visible = l > 0; anim_part(P, dt)
	var B := KsU.node("Battle")
	if l > 0 and B and B.active and B.state == "wave":
		t -= dt
		if t <= 0.0:
			var tg: Array = Enemies.in_radius(0, 0, EDGE).filter(func(e): return e.alive and not e.get("untargetable") and KsU.hyp(e.x, e.z) <= EDGE)
			if tg.size():
				tg.sort_custom(func(a, b): return a.max_hp > b.max_hp if a.max_hp != b.max_hp else a.hp > b.hp)
				t = interval(l)
				var pd_all := pads()
				var n := mini(salvo(l), tg.size())
				var used := {}
				for i in n:
					var e: Foe = tg[i]
					var pd: Dictionary = pd_all[0]
					var bd := 1e9
					for p in pd_all:
						var d := KsU.hyp(p.x - e.x, p.z - e.z) + (30.0 if used.has(p.i) else 0.0)
						if d < bd: bd = d; pd = p
					used[pd.i] = true
					_after(i * 0.28, func(): launch(pd, e, l))
			else: t = 0.5
	var keep: Array = []
	for m in list:
		if fly(m, dt): keep.append(m)
	list = keep
	_draw()

func _tick_later(dt: float) -> void:
	var i := 0
	while i < _later.size():
		_later[i][0] -= dt
		if _later[i][0] <= 0.0:
			var f: Callable = _later[i][1]; _later.remove_at(i); f.call()
		else: i += 1

## the trebuchet's swing (ph 1: up and over; ph 2: wound back down) and the mortar's kick
func anim_part(P: Dictionary, dt: float) -> void:
	if not P.ph: return
	P.t += dt
	var piv: Node3D = P.piv
	if P.kind == "treb":
		if P.ph == 1:
			var u := minf(1.0, P.t / SKY_LOB.swing)
			piv.rotation.x = SKY_LOB.cock + (SKY_LOB.release + 0.35 - SKY_LOB.cock) * (u * u * (3 - 2 * u))
			if u >= 1.0: P.ph = 2; P.t = 0.0
		else:
			var u := minf(1.0, P.t / SKY_LOB.rewind)
			var s := u * u * (3 - 2 * u)
			piv.rotation.x = SKY_LOB.release + 0.35 + (SKY_LOB.cock - SKY_LOB.release - 0.35) * s
			if u >= 1.0:
				P.ph = 0
				if P.stone: P.stone.visible = true
	else:
		var u: float = P.t / 0.9
		var kick := u / 0.08 if u < 0.08 else maxf(0.0, 1.0 - (u - 0.08) / 0.92)
		piv.position.z = -0.15 - 0.32 * kick * kick
		if u >= 1.0: P.ph = 0; piv.position.z = -0.15

func launch(pd: Dictionary, e: Foe, l: int) -> void:
	if not e or not e.alive: return
	fired += 1
	var S: Dictionary = SKY_STAGES[stage(l)]
	var c := C()
	var k: float = c._k
	if S.kind == "missile":
		var o := pad_pt(pd, 0, SKY_MISSILE.mast + 1.6 * SKY_MISSILE.rackS, 0)
		list.append({"kind": "missile", "x": o.x, "y": o.y, "z": o.z, "vx": 0.0, "vy": 10.0, "vz": 0.0, "ph": 0, "t": 0.0, "e": e, "lv": l, "tx": e.x, "ty": e.y, "tz": e.z, "y0": o.y, "sm_t": 0.0})
		KsU.fx(&"muzzle", [o.x, o.y, o.z, 0, 1, 0, 2.6, [4, 2.4, 0.9]])
		var sm := pad_pt(pd, 0, SKY_MISSILE.mast + 0.6, 0)
		KsU.fx(&"smoke", [sm.x, sm.y, sm.z, 8, 1.6, [0.55, 0.52, 0.5], 0.5, 1.6, 1.4])
		KsU.sfx("rocketLaunch", {"x": o.x, "z": o.z})
		return
	var P: Variant = null
	for q in parts:
		if q.i == pd.i: P = q
	if S.kind == "treb":
		if P: P.ph = 1; P.t = 0.0
		var L: float = SKY_LOB.armL
		var a: float = SKY_LOB.release
		var o := pad_pt(pd, 0, SKY_LOB.axle + L * sin(a), -L * cos(a))
		_after(SKY_LOB.swing * 0.8, func():
			if P and P.stone: P.stone.visible = false
			lob(S, o, e, l)
			KsU.fx(&"smoke", [o.x, o.y, o.z, 3, 0.8, [0.5, 0.45, 0.38], 0.35, 0.9, 0.8]))
		var b := pad_pt(pd, 0, 0.4, 0)
		KsU.fx(&"smoke", [b.x, b.y, b.z, 5, 1.4, [0.52, 0.46, 0.38], 0.4, 1.2, 1.1])   # dust off the frame as the weight drops
		KsU.sfx("trebLaunch", {"x": o.x, "z": o.z})
	else:
		if P: P.ph = 1; P.t = 0.0
		var ang: float = SKY_LOB.mortarA
		var mz := 1.05 + sin(ang) * 1.0
		var o := pad_pt(pd, 0, mz, -0.15 + cos(ang) * 1.0)
		var d := pad_pt(pd, 0, mz + sin(ang), -0.15 + cos(ang) * 2.0)
		var dv := (d - o).normalized()
		KsU.fx(&"muzzle", [o.x, o.y, o.z, dv.x, dv.y, dv.z, 3.2, [4.5, 2.6, 1]])
		KsU.fx(&"smoke", [o.x, o.y + 0.4, o.z, 12, 2.0, [0.6, 0.58, 0.55], 0.5, 2.0, 1.6])
		KsU.fx(&"glow", [o.x, o.y, o.z, 5, [5, 3, 1.2], 0.12])
		lob(S, o, e, l)
		KsU.sfx("mortar", {"x": o.x, "z": o.z, "size": "L"})

## a lobbed shot: a fixed-time arc from o to the foe; the landing point eases after the foe at up to SKY_LOB.track m/s
func lob(S: Dictionary, o: Vector3, e: Foe, l: int) -> void:
	if not e or not e.alive: return
	var d := KsU.hyp(e.x - o.x, e.z - o.z)
	var T := clampf(S.T[0] + d / 45.0, S.T[0], S.T[1])
	var H: float = S.H[0] + d * S.H[1]
	var ty := e.y + float(e.def.get("center", 0.6)) * e.scale * 0.8
	list.append({"kind": S.kind, "S": S, "x0": o.x, "y0": o.y, "z0": o.z, "ex": e.x, "ey": ty, "ez": e.z, "T": T, "H": H, "t": 0.0, "x": o.x, "y": o.y, "z": o.z, "vx": 0.0, "vy": 1.0, "vz": 0.0, "e": e, "lv": l, "spin": randf() * TAU, "sm_t": 0.0})

func fly(m: Dictionary, dt: float) -> bool:
	m.t += dt
	var e: Foe = m.e if m.e and is_instance_valid(m.e) and m.e.alive else null
	if m.kind != "missile":
		var s := minf(1.0, m.t / m.T)
		if e:
			var stp: float = SKY_LOB.track * (0.5 + s) * dt
			var dx: float = e.x - m.ex
			var dz: float = e.z - m.ez
			var l := KsU.hyp(dx, dz)
			if l > 1e-4:
				var q := minf(1.0, stp / l); m.ex += dx * q; m.ez += dz * q
			var ty := e.y + float(e.def.get("center", 0.6)) * e.scale * 0.8
			m.ey = lerpf(m.ey, ty, 1.0 - exp(-3.0 * dt))
		var px: float = m.x
		var py: float = m.y
		var pz: float = m.z
		m.x = lerpf(m.x0, m.ex, s); m.z = lerpf(m.z0, m.ez, s); m.y = lerpf(m.y0, m.ey, s) + 4.0 * m.H * s * (1.0 - s)
		if dt > 0: m.vx = (m.x - px) / dt; m.vy = (m.y - py) / dt; m.vz = (m.z - pz) / dt
		m.spin += dt * (5.0 if m.kind == "treb" else 2.0)
		m.sm_t -= dt
		if m.sm_t <= 0.0:
			m.sm_t = 0.06 if m.kind == "treb" else 0.035
			if m.kind == "treb": KsU.fx(&"alpha", [m.x, m.y, m.z, 0, 0.2, 0, 0.9, 0.5, 1.2, [0.5, 0.45, 0.4], 0.25, null, 0, 1, 0, randf() * 6, 1])   # dust shed
			else:   # the fuse and its smoke
				KsU.fx(&"add", [m.x, m.y + 0.5, m.z, 0, 0, 0, 0.12, 0.5, 0.1, [6, 3.5, 1.2], 1])
				KsU.fx(&"alpha", [m.x, m.y, m.z, 0, 0.3, 0, 0.7, 0.5, 1.4, [0.55, 0.53, 0.5], 0.3, null, 0, 1, 0, randf() * 6, 1])
		var gy := KsU.ground_y(m.x, m.z)
		if s >= 1.0 or (s > 0.55 and m.y < gy + 0.1):
			boom(m, e); return false
		return true
	if e: m.tx = e.x; m.ty = e.y + float(e.def.get("center", 0.6)) * e.scale; m.tz = e.z
	if m.ph == 0:
		m.vy = minf(60.0, m.vy + 85.0 * dt); m.y += m.vy * dt
		var dx: float = m.tx - m.x
		var dz: float = m.tz - m.z
		var d := KsU.hyp(dx, dz)
		if d == 0.0: d = 1.0
		m.vx = dx / d * 4; m.vz = dz / d * 4; m.x += m.vx * dt; m.z += m.vz * dt
		if m.y >= m.y0 + SKY_MISSILE.apex or m.t > 1.4: m.ph = 1
	else:
		var dv := Vector3(m.tx - m.x, m.ty - m.y, m.tz - m.z)
		var d := dv.length()
		if d == 0.0: d = 1.0
		var sp: float = SKY_MISSILE.speed
		var k := minf(1.0, dt * 3.2)
		m.vx += (dv.x / d * sp - m.vx) * k; m.vy += (dv.y / d * sp - m.vy) * k; m.vz += (dv.z / d * sp - m.vz) * k
		m.x += m.vx * dt; m.y += m.vy * dt; m.z += m.vz * dt
		if d < 1.6 or m.y < KsU.ground_y(m.x, m.z) + 0.15 or m.t > 7:
			boom(m, e); return false
	# the exhaust: a flame, sparks and a thick smoke trail
	var v := KsU.hyp3(m.vx, m.vy, m.vz)
	if v == 0.0: v = 1.0
	var bk: float = 1.4 * SKY_MISSILE.body
	var bx: float = m.x - m.vx / v * bk
	var by: float = m.y - m.vy / v * bk
	var bz: float = m.z - m.vz / v * bk
	KsU.fx(&"imm_add", [bx, by, bz, 1.7, [5, 2.8, 1], 0.95])
	KsU.fx(&"add", [bx, by, bz, -m.vx * 0.08, -m.vy * 0.08, -m.vz * 0.08, 0.16, 0.9, 0.2, [5, 2.2, 0.5], 1]); KsU.fx(&"add", [bx, by, bz, 0, 0, 0, 0.1, 0.5, 0.1, [6, 5, 3], 1])
	KsU.fx(&"rib", [[bx - m.vx / v * 2.2, by - m.vy / v * 2.2, bz - m.vz / v * 2.2, bx, by, bz], 0.34, [4.4, 2.2, 0.7], maxf(0.035, dt * 1.5), true, 0])
	m.sm_t -= dt
	if m.sm_t <= 0.0:
		m.sm_t = 0.03
		KsU.fx(&"alpha", [bx, by, bz, (randf() - 0.5) * 0.8, 0.5, (randf() - 0.5) * 0.8, 1.8, 0.6, 2.2, [0.62, 0.6, 0.58], 0.45, null, 0, 1, 0, randf() * 6, 1])
	return true

func boom(m: Dictionary, e: Foe) -> void:
	var x: float = m.x
	var z: float = m.z
	var gy := KsU.ground_y(x, z)
	var y := maxf(m.y, gy)
	var P := pct(m.lv)
	var kf := func(o: Foe) -> float: return SKY_MISSILE.bossK if o.boss else SKY_MISSILE.warlordK if o.warlord or o.get("heart_boss") else 1.0
	var S: Dictionary = m.get("S", {"splash": SKY_MISSILE.splash, "splashK": SKY_MISSILE.splashK, "stun": 0.0})
	if e:
		hits += Enemies.damage(e, e.max_hp * P * kf.call(e), "blast", src)
		if float(S.get("stun", 0)) > 0 and e.alive: KsU.combat().stun(e, S.stun)
	for o in Enemies.in_radius(x, z, S.splash):
		if o == e or not o.alive: continue
		hits += Enemies.damage(o, o.max_hp * P * S.splashK * kf.call(o), "blast", src)
	if m.kind == "treb":   # the boulder lands: no fire, a crash of dust and rubble
		KsU.fx(&"smoke", [x, gy + 0.6, z, 14, 3.4, [0.5, 0.44, 0.36], 0.55, 2.4, 1.8])
		KsU.fx(&"ring", [x, gy + 0.15, z, 4.2, [1.4, 1.2, 0.9], 0.45, 1.5])
		KsU.fx(&"sparks", [x, gy + 0.6, z, 22, 9, [0.55, 0.5, 0.42], 0.9, 0.2, 1.5])
		KsU.fx(&"sparks", [x, gy + 0.4, z, 8, 6, [2.4, 1.6, 0.7], 0.4, 0.08, 1.2])
		KsU.shake(0.3, x, z); KsU.sfx("siegeHit", {"x": x, "z": z, "size": "L"})
		return
	if m.kind == "mortar":
		KsU.fx(&"explosion", [x, y, z, 2.9, "blast"])
		KsU.fx(&"glow", [x, y + 1.2, z, 7, [6, 3, 1], 0.2])
		KsU.fx(&"ring", [x, gy + 0.2, z, 4.5, [4, 2.2, 0.8], 0.45, 1.5])
		KsU.fx(&"smoke", [x, y + 1, z, 10, 2.8, [0.22, 0.2, 0.18], 0.6, 2.4, 1.8])
		KsU.shake(0.4, x, z); KsU.sfx("boom", {"x": x, "z": z, "size": "L"})
		return
	KsU.fx(&"explosion", [x, y, z, 3.2, "blast"])
	KsU.fx(&"glow", [x, y + 1.5, z, 9, [6, 3, 1], 0.22])
	KsU.fx(&"ring", [x, y + 0.2, z, 5, [4, 2.2, 0.8], 0.5, 1.6])
	KsU.fx(&"sparks", [x, y + 0.5, z, 26, 12, [4.5, 2.4, 0.8], 1.0, 0.15, 1.3])
	KsU.fx(&"smoke", [x, y + 1.2, z, 10, 3.2, [0.2, 0.18, 0.17], 0.6, 2.6, 2.0])
	KsU.shake(0.5, x, z); KsU.sfx("boomBig", {"x": x, "z": z})

## the shots in flight: one MultiMesh per model (V6.2 draws them in Combat.render's instanced meshes)
func _draw() -> void:
	var by := {"treb": [], "mortar": [], "missile": []}
	for m in list: by[m.kind].append(m)
	for kind in by:
		var mm := _mm(kind)
		if mm == null: continue
		var arr: Array = by[kind]
		mm.multimesh.instance_count = arr.size()
		for i in arr.size():
			var m: Dictionary = arr[i]
			var b: Basis
			if kind == "missile":
				var dir := Vector3(m.vx, m.vy, m.vz)
				dir = dir.normalized() if dir.length() > 1e-5 else Vector3.UP
				b = Basis(Quaternion(Vector3(0, 0, 1), dir)).scaled(Vector3.ONE * SKY_MISSILE.body)
			else:
				b = Basis(Vector3(0.6, 0.3, 0.74).normalized(), m.spin).scaled(Vector3.ONE * (SKY_LOB.stoneS if kind == "treb" else SKY_LOB.bombS))
			mm.multimesh.set_instance_transform(i, Transform3D(b, Vector3(m.x, m.y, m.z)))

func _mm(kind: String) -> MultiMeshInstance3D:
	if _shot_mm.has(kind): return _shot_mm[kind]
	var n := _proj({"treb": "boulder", "mortar": "mbomb", "missile": "krocket"}[kind])
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0] if n and n.find_children("*", "MeshInstance3D", true, false).size() else null
	if mi == null:
		_shot_mm[kind] = null; return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mi.mesh
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	n.free()
	_shot_mm[kind] = mmi
	return mmi
