class_name KsBlackSun extends RefCounted
## V6.2 batch 47 THE BLACK SUN (Vow of the Black Sun, mannen; the Void Weavers' unitSun uses drop() too, small = true).
## A black sun hangs over the tower: a disc of nothing with a burning rim, tongues of violet fire and a ring of matter falling in.
## Every few seconds it is hurled at the thickest knot of foes (Tower.sun_fall): it flies, hangs over them dragging them in and
## grinding them, then falls shut in a burst. Owned by Towers (Towers.black_sun); update(dt) each sim step.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const BLACKSUN := {"r": 1.15, "fly": 0.55, "hang": 1.15, "pull": 6.5, "tick": 0.14, "hangK": 0.5}
const PULL_W := {"XS": 1.0, "S": 1.0, "M": 0.8, "L": 0.45, "XL": 0.18, "XXL": 0.06}

var drops: Array = []
var free: Array = []
var layer: Node3D
var time := 0.0
static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}

func _init(l: Node3D) -> void: layer = l

func _build() -> Node3D:
	if _mats.is_empty():
		for k in ["core", "fire", "ring"]:
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/towers/black_sun_%s.gdshader" % k); _mats[k] = m
		var core := SphereMesh.new(); core.radius = 1.0; core.height = 2.0; core.radial_segments = 32; core.rings = 16
		var fire := QuadMesh.new(); fire.size = Vector2(4.6, 4.6)
		_meshes = {"core": core, "fire": fire, "ring": _ring_mesh(1.25, 2.4, 64, 4)}
	var g := Node3D.new(); g.name = "BlackSun"
	for k in ["core", "fire", "ring"]:
		var mi := MeshInstance3D.new(); mi.mesh = _meshes[k]; mi.material_override = _mats[k]; mi.name = k
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.extra_cull_margin = 4.0
		g.add_child(mi)
	(g.get_node("ring") as Node3D).rotation = Vector3(-1.25, 0.2, 0)
	(g.get_node("fire") as GeometryInstance3D).sorting_offset = 5; (g.get_node("ring") as GeometryInstance3D).sorting_offset = 6
	layer.add_child(g)
	return g

static func _ring_mesh(r0: float, r1: float, seg: int, rings: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings:
		var a0 := lerpf(r0, r1, float(j) / rings); var a1 := lerpf(r0, r1, float(j + 1) / rings)
		for i in seg:
			var t0 := float(i) / seg * TAU; var t1 := float(i + 1) / seg * TAU
			var p := [Vector3(cos(t0) * a0, sin(t0) * a0, 0), Vector3(cos(t1) * a0, sin(t1) * a0, 0), Vector3(cos(t1) * a1, sin(t1) * a1, 0), Vector3(cos(t0) * a1, sin(t0) * a1, 0)]
			for q in [0, 1, 2, 0, 2, 3]: st.set_normal(Vector3(0, 0, 1)); st.add_vertex(p[q])
	return st.commit()

func take() -> Node3D:
	var g: Node3D = free.pop_back() if free.size() else _build()
	g.visible = true
	return g
func give(g: Variant) -> void:
	if g == null or not is_instance_valid(g): return
	g.visible = false; free.append(g)

## where a vowed tower's sun hangs
func home(t: Tower) -> Vector3:
	var m: Dictionary = t.model
	return Vector3(t.x, t.y + float(m.topY) + (3.4 * float(m.tsc) * float(m.headK) if t.form == "tokiyomi" else 4.2) + sin(time * 1.1 + t.x) * 0.22, t.z)
static func has(t: Tower) -> bool:
	if not t.form or not t.vow or t.model.is_empty() or t.broken: return false
	return str(KsU.data().table("vows")[t.vow].get("fin", "")) == "blackSun"

## hurl a sun: o = {src, from: Vector3, x, z, r, dmg, k (size), fly, hang, arc, lift, small}
func drop(o: Dictionary) -> Variant:
	if drops.size() >= 6: return null
	var d := {"t": 0.0, "ph": "fly", "tick": 0.0, "k": 1.0, "fly": BLACKSUN.fly, "hang": BLACKSUN.hang, "arc": 4.0, "lift": 1.0, "small": false}
	d.merge(o, true)
	d.g = take(); d.gy = KsU.ground_y(o.x, o.z); d.p0 = o.from
	drops.append(d)
	KsU.sfx("voidcast", {"x": o.from.x, "z": o.from.z, "possessed": bool(KsU.g(o.get("src"), &"possessed", false))})
	return d

func clear(towers: Array) -> void:
	for d in drops: give(d.g)
	drops.clear()
	for t in towers: if t.sun_g != null: give(t.sun_g); t.sun_g = null

func update(dt: float, towers: Array) -> void:
	time += dt
	for t in towers:
		var on: bool = has(t) and t.form == "tokiyomi"
		if not on:
			if t.sun_g != null: give(t.sun_g); t.sun_g = null
			continue
		if t.sun_g == null: t.sun_g = take()
		var away: bool = t.sun_away > 0
		if away: t.sun_away -= dt
		t.sun_k = KsU.damp(t.sun_k, 0.0 if away else 1.0, 18.0 if away else 2.2, dt)
		var P := home(t)
		t.sun_g.position = P
		t.sun_g.scale = Vector3.ONE * maxf(0.001, BLACKSUN.r * t.sun_k * (1 + 0.03 * sin(time * 5)))
		(t.sun_g.get_node("ring") as Node3D).rotation.z = time * 0.5
		if dt > 0 and t.sun_k > 0.7 and randf() < dt * 5:
			var a := randf() * TAU
			KsU.fx(&"spk", [P.x + cos(a) * 3, P.y + (randf() - 0.5) * 2.4, P.z + sin(a) * 3, -cos(a) * 5, 0, -sin(a) * 5, 0.5, 0.11, 0.03, [1.6, 0.4, 3], 1, [0.6, 0.1, 1.4], 0, 0, 0.05])
	if not (dt > 0): return
	var C := KsU.combat(); var keep: Array = []
	for d in drops:
		d.t += dt
		var hy: float = d.gy + (1.5 + 1.3 * d.k) * d.lift
		if d.ph == "fly":
			var u := minf(1.0, d.t / d.fly); var e := u * u * (3 - 2 * u)
			var p := Vector3(lerpf(d.p0.x, d.x, e), lerpf(d.p0.y, hy, e) + sin(u * PI) * d.arc, lerpf(d.p0.z, d.z, e))
			d.g.position = p; d.g.scale = Vector3.ONE * BLACKSUN.r * (0.5 + 0.5 * u) * d.k
			KsU.fx(&"spk", [p.x + randf() - 0.5, p.y + randf() - 0.5, p.z + randf() - 0.5, 0, 0, 0, 0.35, 0.3, 0.05, [1.3, 0.3, 2.6], 1]); KsU.fx(&"add", [p.x, p.y, p.z, 0, 0, 0, 0.3, 0.5, 0.1, [1.1, 0.2, 2.2], 0.8])
			if u >= 1: d.ph = "hang"; d.t = 0.0; KsU.sfx("chargeStart", {"x": d.x, "z": d.z})
		else:
			var u := minf(1.0, d.t / d.hang)
			var k: float = d.k * (1 + (0.25 if d.small else 0.55) * u) * (1 + 0.05 * sin(d.t * 40) * u)
			var sh := 1 - (u - 0.86) / 0.14 * 0.75 if u > 0.86 else 1.0
			d.g.position = Vector3(d.x, hy, d.z); d.g.scale = Vector3.ONE * BLACKSUN.r * 1.25 * k * sh
			KsU.fx(&"light", [d.x, hy, d.z, d.r * 0.8 + 1.5 if d.small else d.r + 5, [1.6, 0.5, 3], 0.06 if d.small else 0.1, 0.55 if d.small else 0.9])
			# matter is dragged in
			var F: Variant = KsU.node("FX")
			if F:
				for i in (1 if F.k < 0.6 else 3):
					var a := randf() * TAU; var rr: float = d.r * (0.7 + randf() * 0.7); var yy: float = d.gy + 0.2 + randf() * 1.6
					F.spk.add(d.x + cos(a) * rr, yy, d.z + sin(a) * rr, -cos(a) * rr * 2.4 - sin(a) * 5, (hy - yy) * 1.6, -sin(a) * rr * 2.4 + cos(a) * 5, 0.4, 0.13, 0.04, [1.5, 0.35, 3], 1, [0.5, 0.1, 1.2], 0, 0, 0.06)
					if randf() < 0.4: F.ink.add(d.x + cos(a) * rr, d.gy + 0.1, d.z + sin(a) * rr, -cos(a) * rr * 1.9, 3 + randf() * 2, -sin(a) * rr * 1.9, 0.5, 0.16, 0.05, _dirt(), 0.95, null, 0, 0, 0, randf() * 6)
			# foes are dragged in and ground
			d.tick -= dt; var bite: bool = d.tick <= 0
			if bite: d.tick = BLACKSUN.tick
			for e in C.near(d.x, d.z, d.r * 1.35):
				if bite: C.damage(e, d.dmg * 0.045 * BLACKSUN.hang / d.hang, "magic", d.get("src"), {"dot": true})
				if KsU.g(e, &"boss", false) or KsU.g(e, &"kite", false) or not KsU.alive(e) or KsU.g(e, &"path") == null: continue
				if KsU.g(e, &"titan", false) or KsU.g(e, &"brute", false) or KsU.g(e, &"warlord", false): continue
				var w: float = PULL_W.get(KsU.size(e), 0.5)
				var dx: float = d.x - e.x; var dz: float = d.z - e.z; var q := KsU.hyp(dx, dz)
				if q < 0.4: continue
				var s := minf(q, BLACKSUN.pull * w * dt) / q
				var o: Variant = C._path_out(); e.path.at(e.s, e.lane, o)
				e.s = maxf(0, e.s + (dx * o.tx + dz * o.tz) * s); e.lane += (-dx * o.tz + dz * o.tx) * s
			if u >= 1: burst(d); give(d.g); continue
		keep.append(d)
	drops = keep

## V6.2 Ground.dirt(): the local soil colour for flung clods
func _dirt() -> Array:
	var d: Variant = KsU.gnd(&"dirt")
	return d if d is Array else [0.2, 0.16, 0.12]

func burst(d: Dictionary) -> void:
	var x: float = d.x; var z: float = d.z; var gy: float = d.gy; var r: float = d.r; var C := KsU.combat()
	for e in C.near(x, z, r): C.damage(e, d.dmg * (1 - 0.35 * KsU.hyp(e.x - x, e.z - z) / (r + 0.01)), "magic", d.get("src"))
	if d.small:
		KsU.fx(&"light", [x, gy + 1.2, z, 6, [1.6, 0.6, 2.8], 0.18, 0.9]); KsU.fx(&"ring", [x, gy + 0.15, z, r * 0.8, [1.2, 0.3, 2.4], 0.3, 0.9])
		var F0: Variant = KsU.node("FX")
		if F0:
			for i in (6 if F0.k < 0.6 else 12):
				var a := randf() * TAU; var sp := 4 + randf() * 5
				F0.spk.add(x, gy + 0.8, z, cos(a) * sp, 1 + randf() * 4, sin(a) * sp, 0.45, 0.12, 0.03, [1.6, 0.45, 3], 1)
		KsU.gnd(&"mark", ["void", x, z, r * 1.3, {"life": 8, "tint": KsU.gtint("void"), "glow": KsU.ghot("void"), "hot": 1.5}])
		KsU.sfx("voidcast", {"x": x, "z": z})
		return
	KsU.fx(&"light", [x, gy + 2, z, 14, [2, 0.8, 3.4], 0.35, 1.4])
	KsU.fx(&"star", [x, gy + 2.2, z, 0, 0, 0, 0.22, r * 1.5, r * 0.4, [2.4, 1.4, 3.6], 1, [1, 0.2, 2], 0, 0, 0, randf() * 1.5, 2])
	for i in 3:
		var rc: Array = [1.2, 0.25, 2.6] if i else [2.6, 1.8, 3]
		C.after(i * 0.07, func(): KsU.fx(&"ring", [x, gy + 0.2, z, r * (0.75 + i * 0.35), rc, 0.45, 1.3]))
	var F: Variant = KsU.node("FX")
	if F:
		for i in (14 if F.k < 0.6 else 34):
			var a := randf() * TAU; var sp := 7 + randf() * 11
			F.spk.add(x, gy + 1.2, z, cos(a) * sp, 2 + randf() * 9, sin(a) * sp, 0.7, 0.16, 0.04, [1.8, 0.5, 3.4], 1, [0.5, 0.05, 1.2], 12, 1, 0.06)
		for i in 10:
			var a := randf() * TAU
			F.ink.add(x, gy + 0.5, z, cos(a) * 7, 4 + randf() * 6, sin(a) * 7, 0.9, 0.3, 0.1, _dirt(), 0.95, null, 14, 0.5, 0, randf() * 6)
	var tv: Variant = KsU.gtint("void"); var hv: Variant = KsU.ghot("void")
	KsU.gnd(&"mark", ["void", x, z, r * 2.3, {"life": 16, "tint": tv, "glow": hv, "hot": 4}])
	KsU.gnd(&"mark", ["crack", x, z, r * 2.2, {"life": 14, "tint": tv, "glow": hv, "hot": 3}])
	KsU.gnd(&"mark", ["crater", x, z, r * 1.5, {"life": 14, "tint": tv}])
	KsU.gnd(&"burn", [x, z, r * 0.6, 0.8, 0])
	if bool(KsU.g(d.get("src"), &"possessed", false)): KsU.shake(0.4)
	else: KsU.shake(0.45, x, z)
	KsU.sfx("collapse", {"x": x, "z": z, "big": true, "possessed": bool(KsU.g(d.get("src"), &"possessed", false))})
