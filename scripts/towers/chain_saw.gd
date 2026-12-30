class_name KsChainSaw extends RefCounted
## V6.2 batch 19/32/47 THE CHAIN REAPER'S SAW (tower kind "hook": kusarigama and its vows shinigami / kraken / hikishio).
## A loop of spiked chain runs round the machine's guide bar (drive sprocket -> nose); on a lash it is flung off the bar's nose
## round a foe, whirls there tearing up everything along the line (the foe at the tip worst) and is reeled back in.
## Links are one MultiMesh per vow look. Owned by Towers (Towers.chain_saw): begin() before the towers update, end() after.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const CHAIN_K := {"pitch": 0.31, "speed": 24.0, "out": 0.2, "rip": 1.6, "back": 0.22, "tick": 0.12, "hw": 0.42, "tickK": 0.075, "tipK": 1.6, "cap": 1600, "idle": 2.6, "whip": 0.22}
const CHAIN_LOOK := {"base": ["#8d949a", "#d4d8dc", 0.0], "shinigami": ["#e6dfcc", "#fbf6e8", 1.2], "kraken": ["#2c4a56", "#7fe0d0", 1.0], "hikishio": ["#9a6a34", "#ffcf7a", 0.4]}
const SPARK := {"shinigami": [3, 3, 3.4], "kraken": [1, 3.2, 3], "hikishio": [3.4, 2.4, 1], "base": [3.4, 2.6, 1.6]}

var meshes: Dictionary = {}     # look -> MultiMeshInstance3D
var n: Dictionary = {}
var layer: Node3D
var time := 0.0

func _init(l: Node3D) -> void: layer = l

func _init_meshes() -> void:
	if meshes.size(): return
	for k in CHAIN_LOOK:
		var L: Array = CHAIN_LOOK[k]
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _link_mesh(k, L); mm.instance_count = CHAIN_K.cap; mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.name = "chain_" + k; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-1e4, -1e3, -1e4), Vector3(2e4, 2e3, 2e4))
		layer.add_child(mi); meshes[k] = mi

## one instance = a pair of links (one upright, one flat) with the bite on the outside (+y); 1.3x scale (medium-thick chain)
static func _link_mesh(k: String, L: Array) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var link := StandardMaterial3D.new(); link.albedo_color = Color(L[0]); link.metallic = 0.95; link.roughness = 0.3
	var spike := StandardMaterial3D.new(); spike.albedo_color = Color(L[1]); spike.metallic = 1.0; spike.roughness = 0.25
	if float(L[2]) > 0: spike.emission_enabled = true; spike.emission = Color(L[1]); spike.emission_energy_multiplier = float(L[2])
	var am := ArrayMesh.new()
	var S := Transform3D().scaled(Vector3.ONE * 1.3)
	var tor := TorusMesh.new(); tor.inner_radius = 0.055; tor.outer_radius = 0.115; tor.rings = 10; tor.ring_segments = 5
	# TorusMesh lies in XZ; three's torus lies in XY (then rz / no turn). Upright link: XY plane turned about z; flat link: XY plane
	var to_xy := Basis(Vector3(1, 0, 0), PI / 2)
	_add(st, tor, S * Transform3D(Basis(Vector3(0, 0, 1), PI / 2) * Basis.from_scale(Vector3(1, 1, 1.5)) * to_xy, Vector3.ZERO))
	_add(st, tor, S * Transform3D(Basis.from_scale(Vector3(1, 1, 1.5)) * to_xy, Vector3(0, 0, 0.12)))
	am = st.commit(); st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cone := func(r: float, h: float, seg: int) -> CylinderMesh:
		var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = r; c.height = h; c.radial_segments = seg; c.rings = 1; return c
	match k:
		"shinigami":
			var bx := BoxMesh.new(); bx.size = Vector3(0.025, 0.26, 0.11)
			_add(st, bx, S * Transform3D(Basis(Vector3(1, 0, 0), -0.55), Vector3(0, 0.17, 0.03)))
			_add(st, cone.call(0.03, 0.12, 4), S * Transform3D(Basis(Vector3(1, 0, 0), -1.1), Vector3(0, 0.29, -0.06)))
		"kraken":
			_add(st, cone.call(0.045, 0.2, 5), S * Transform3D(Basis(), Vector3(0, 0.14, 0)))
			for sx in [-1.0, 1.0]: _add(st, cone.call(0.03, 0.15, 4), S * Transform3D(Basis(Vector3(0, 0, 1), -sx * 1.1), Vector3(sx * 0.1, 0.06, 0.12)))
		"hikishio":
			_add(st, cone.call(0.05, 0.22, 5), S * Transform3D(Basis(Vector3(1, 0, 0), -0.6), Vector3(0, 0.14, 0)))
			_add(st, cone.call(0.03, 0.1, 4), S * Transform3D(Basis(Vector3(1, 0, 0), -1.6), Vector3(0, 0.2, -0.06)))
		_:
			_add(st, cone.call(0.045, 0.2, 5), S * Transform3D(Basis(), Vector3(0, 0.13, 0)))
			_add(st, cone.call(0.035, 0.14, 4), S * Transform3D(Basis(Vector3(1, 0, 0), 0.4), Vector3(0, 0.1, 0.12)))
	st.commit(am)
	am.surface_set_material(0, link); am.surface_set_material(1, spike)
	return am

static func _add(st: SurfaceTool, m: PrimitiveMesh, xf: Transform3D) -> void:
	var a := ArrayMesh.new(); a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.get_mesh_arrays())
	st.append_from(a, 0, xf)

func begin() -> void:
	_init_meshes()
	for k in meshes: n[k] = 0
func end() -> void:
	for k in meshes: (meshes[k] as MultiMeshInstance3D).multimesh.visible_instance_count = n.get(k, 0)
func clear() -> void:
	begin(); end()

static func look(t: Tower) -> String: return t.vow if t.vow and CHAIN_LOOK.has(t.vow) else "base"
static func loops(t: Tower) -> Array:
	var want := maxi(1, int(t.st.get("chain", {}).get("n", 1)))
	while t.chains.size() < want: t.chains.append({"e": null, "ph": "idle", "k": 0.0, "t": 0.0, "phase": randf() * 9, "tick": 0.0, "tp": Vector3.ZERO, "grind": 0.0})
	t.chains.resize(want)
	return t.chains

func launch(t: Tower, e: Variant) -> bool:
	if t.cd > 0 or not KsU.alive(e): return false
	var C := loops(t); var L: Variant = null
	for c in C: if c.ph == "idle": L = c; break
	if L == null: return false
	L.e = e; L.ph = "out"; L.t = 0.0; L.k = 0.0
	t.cd = 1.0 / maxf(0.2, float(t.st.rate)) * 0.5 + (CHAIN_K.out + CHAIN_K.rip + CHAIN_K.back) / maxf(1, C.size())
	t.muzzle_fx("kraken" if t.vow == "kraken" else "chain"); t._sfx("hook")
	return true

## batch 47: a lash at bare ground (a hand-aimed reaper): the loop bites whatever lies between
func lash(t: Tower, pt: Vector3) -> bool:
	var d := {"alive": true, "x": pt.x, "y": KsU.ground_y(pt.x, pt.z), "z": pt.z, "center": 0.25, "rad": 0.5, "ground": true}
	var l := KsU.hyp(d.x - t.x, d.z - t.z); var R0 := t.range_()
	if l > R0: d.x = t.x + (d.x - t.x) / l * R0; d.z = t.z + (d.z - t.z) / l * R0; d.y = KsU.ground_y(d.x, d.z)
	if not launch(t, d): return false
	KsU.combat().after(0.75, func(): d.alive = false)
	return true

func step(t: Tower, target: Variant, dt: float, manual: bool) -> void:
	_init_meshes()
	var st: Dictionary = t.st; var C := loops(t); var E := KsU.combat()
	var fury: bool = t.chain_fury > E.sim_t
	var spd: float = CHAIN_K.speed * float(st.get("chain", {}).get("speed", 1)) * (2.2 if fury else 1.0)
	# auto: each idle loop takes the target, or (kraken) the next foes in range
	if not manual and target != null and t.cd <= 0:
		var busy := {}
		for c in C: if c.ph != "idle" and c.e != null: busy[c.e] = true
		var e: Variant = target if not busy.has(target) else null
		if e == null:
			for o in E.nearest_n(t.x, t.z, t.range_(), 1, busy, bool(st.get("detect", false))): if t.in_range(o): e = o; break
		if e != null:
			t.aim_for = e
			if t.aimed(e): launch(t, e)   # batch 44: flung down the bar, once the bar is laid on the foe
	var lk := look(t); var bar: Variant = _bar(t)
	var all_idle := true
	for c in C: if c.ph != "idle": all_idle = false
	# batch 32: between lashes the chain runs round the guide bar (drive sprocket -> nose and back)
	if bar != null and all_idle:
		t.c_idle += dt * CHAIN_K.idle * (3.0 if fury else 1.0)
		stadium(lk, bar.d, bar.n, bar.r, t.c_idle, 0.0, null)
	var M := Vector3(t.muzzle_x, t.muzzle_y, t.muzzle_z)
	for c in C:
		if c.ph == "idle": continue
		c.t += dt; c.phase += dt * spd
		var e: Variant = c.e
		if KsU.alive(e): c.tp = Vector3(KsU.f(e, &"x"), KsU.f(e, &"y") + KsU.center(e), KsU.f(e, &"z"))
		if c.ph == "out":
			c.k = minf(1.0, c.t / CHAIN_K.out)
			if c.k >= 1: c.ph = "rip"; c.t = 0.0
		elif c.ph == "rip":
			# the foe at the tip died or got away: lash the next one, or reel in
			if not KsU.alive(e) or KsU.hyp(KsU.f(e, &"x") - t.x, KsU.f(e, &"z") - t.z) > t.range_() + 2:
				var busy := {}
				for o in C: if o != c and o.e != null: busy[o.e] = true
				var nx: Variant = null
				for o in E.nearest_n(t.x, t.z, t.range_(), 1, busy, bool(st.get("detect", false))): if t.in_range(o): nx = o; break
				if nx != null and c.t < CHAIN_K.rip * 0.8 and not KsU.g(e, &"ground", false): c.e = nx
				else: c.ph = "back"; c.t = 0.0
			if c.t >= CHAIN_K.rip * (1.3 if fury else 1.0): c.ph = "back"; c.t = 0.0
			c.tick -= dt
			if c.tick <= 0: c.tick = CHAIN_K.tick; bite(t, c, fury)
			c.grind -= dt
			if c.grind <= 0:
				c.grind = 0.45; t._sfx("hook")
				if c.tp.y - KsU.ground_y(c.tp.x, c.tp.z) < 2.2:   # batch 47: it chews the earth
					KsU.gnd(&"mark", ["slash", c.tp.x, c.tp.z, 1.7 + KsU.gpow(t) * 0.3, {"life": 9, "tint": KsU.gtint("earth")}])
					KsU.gnd(&"kick", [c.tp.x, KsU.ground_y(c.tp.x, c.tp.z), c.tp.z, 0.9, null])
		elif c.ph == "back":
			c.k = 1 - minf(1.0, c.t / CHAIN_K.back)
			if c.t >= CHAIN_K.back: c.ph = "idle"; c.e = null; continue
		if bar != null:
			# batch 32: a stadium round the drive sprocket and round the foe; flung out from the bar's nose, taut while it rips
			var B: Vector3 = bar.n.lerp(c.tp, _e_out(c.k))
			stadium(lk, bar.d, B, bar.r, c.phase, 0.0 if c.ph == "rip" else CHAIN_K.whip * ((1 - c.k) if c.ph == "out" else 1.0), bar.n)
		else: draw(lk, c, M)

static func _e_out(k: float) -> float: return 1 - pow(1 - k, 3)

## batch 32: the bar's sprocket centres in the world (drive at the back, nose out front) and the loop's radius
static func _bar(t: Tower) -> Variant:
	var m: Dictionary = t.model
	if m.is_empty() or not m.out.has("chainBar") or m.gunG == null or not (m.gunG as Node3D).is_inside_tree(): return null
	var cb: Dictionary = m.out.chainBar; var pz := float(m.out.get("pivotZ", 0)); var G: Transform3D = (m.gunG as Node3D).global_transform
	return {"d": G * Vector3(cb.drive[0], cb.drive[1], cb.drive[2] - pz), "n": G * Vector3(cb.nose[0], cb.nose[1], cb.nose[2] - pz), "r": float(cb.r) * G.basis.get_scale().abs()[G.basis.get_scale().abs().max_axis_index()]}

static func _seg(P: Vector3, Q: Vector3) -> Dictionary:
	var d := Q - P; var L := d.length()
	d = d / L if L > 1e-4 else Vector3(0, 0, 1)
	var h := Vector2(d.z, -d.x); h = h.normalized() if h.length() > 1e-6 else Vector2(1, 0)
	return {"P": P, "L": L, "d": d, "h": Vector3(h.x, 0, h.y), "v": Vector3(-h.y * d.y, h.y * d.x - h.x * d.z, h.x * d.y)}

func _put(lk: String, p: Vector3, tang: Vector3, out: Vector3) -> void:
	var Z := tang.normalized(); var Y := (out - Z * out.dot(Z)).normalized(); var X := Y.cross(Z)
	(meshes[lk] as MultiMeshInstance3D).multimesh.set_instance_transform(n[lk], Transform3D(Basis(X, Y, Z), p))
	n[lk] += 1

## a chain LOOP as a real chain runs: straight runs and a half turn round each end (a stadium); with N (the bar's nose) it runs
## out along the bar to the nose and only then off it to B; whip lifts the flung runs in a travelling wave (0 = taut)
func stadium(lk: String, A: Vector3, B: Vector3, R: float, run: float, whip: float, N: Variant) -> void:
	var two: bool = N != null and (N as Vector3).distance_squared_to(B) > 0.04
	var s1 := _seg(A, N if two else B); var s2: Variant = _seg(N, B) if two else null
	var L1: float = s1.L; var L2: float = s2.L if two else 0.0; var E: Dictionary = s2 if two else s1
	var pitch: float = CHAIN_K.pitch; var PR := PI * R; var Lt := 2 * (L1 + L2) + TAU * R; var T: float = KsU.combat().sim_t
	var cnt := mini(int(Lt / pitch), int(CHAIN_K.cap) - n[lk]); var o0 := fposmod(run, pitch)
	for i in cnt:
		var u := i * pitch + o0
		var S: Variant = null; var w := -1.0; var sd := 1.0
		var p: Vector3; var tg: Vector3; var o: Vector3
		if u < L1: S = s1; w = u
		elif u < L1 + L2: S = s2; w = u - L1
		elif u < L1 + L2 + PR:
			var th := (u - L1 - L2) / R; var ct := cos(th); var sn := sin(th)
			o = Vector3(E.h.x * ct + E.d.x * sn, E.d.y * sn, E.h.z * ct + E.d.z * sn); p = B + o * R
			tg = Vector3(-E.h.x * sn + E.d.x * ct, E.d.y * ct, -E.h.z * sn + E.d.z * ct)
		elif u < L1 + 2 * L2 + PR: S = s2; w = L2 - (u - L1 - L2 - PR); sd = -1.0
		elif u < 2 * (L1 + L2) + PR: S = s1; w = L1 - (u - L1 - 2 * L2 - PR); sd = -1.0
		else:
			var th := (u - 2 * (L1 + L2) - PR) / R; var ct := cos(th); var sn := sin(th)
			o = Vector3(-s1.h.x * ct - s1.d.x * sn, -s1.d.y * sn, -s1.h.z * ct - s1.d.z * sn); p = A + o * R
			tg = Vector3(s1.h.x * sn - s1.d.x * ct, -s1.d.y * ct, s1.h.z * sn - s1.d.z * ct)
		if S != null:
			p = S.P + S.d * w + S.h * R * sd; tg = S.d * sd; o = S.h * sd
			if whip > 0 and S == E and S.L > 0.1: p += S.v * whip * sin(PI * w / S.L) * sin(w * 1.1 - T * 13)
		_put(lk, p, tg, o)

## the loop's frame from the muzzle toward the foe (models without a bar)
static func frame(c: Dictionary, M: Vector3) -> Dictionary:
	var d: Vector3 = c.tp - M; var full := maxf(d.length(), 1e-3); d /= full
	var h := Vector2(d.z, -d.x); h = h.normalized() if h.length() > 1e-6 else Vector2(1, 0)
	return {"d": d, "h": Vector3(h.x, 0, h.y), "v": Vector3(-h.y * d.y, h.y * d.x - h.x * d.z, h.x * d.y), "len": maxf(0.5, (full - CHAIN_K.hw * 0.4) * c.k)}

func draw(lk: String, c: Dictionary, M: Vector3) -> void:
	var F := frame(c, M); var hw: float = CHAIN_K.hw; var ln: float = F.len; var Lt := 2 * ln + PI * hw; var pitch: float = CHAIN_K.pitch
	var cnt := mini(int(Lt / pitch), int(CHAIN_K.cap) - n[lk]); var off := fmod(c.phase, pitch); var T: float = KsU.combat().sim_t
	for i in cnt:
		var u := i * pitch + off
		var p: Vector3; var tg: Vector3; var o: Vector3
		if u < ln or u > ln + PI * hw:
			var outw := u < ln; var s := u if outw else Lt - u; var side := 1.0 if outw else -1.0
			var w := hw * smoothstep(0.0, 1.2, s); var wob: Variant = sin(s * 0.8 - T * 11) * 0.16 * (s / ln) * c.k
			p = M + F.d * s + F.h * w * side + F.v * wob; tg = F.d * side; o = F.h * side
		else:
			var th := (u - ln) / hw; var ct := cos(th); var sn := sin(th)
			p = M + F.d * (ln + hw * sn) + F.h * hw * ct
			tg = F.d * ct - F.h * sn; o = F.h * ct + F.d * sn
		_put(lk, p, tg, o)

## every tick the loop tears into whatever it crosses (a band along the line), the foe at the tip worst
func bite(t: Tower, c: Dictionary, fury: bool) -> void:
	var M := Vector3(t.muzzle_x, t.muzzle_y, t.muzzle_z); var F := frame(c, M); var fx: Dictionary = t.fx; var C := KsU.combat()
	var d0 := float(t.st.dmg) * t.dmg_mul() * CHAIN_K.tickK * (1.6 if fury else 1.0)
	var ex: float = M.x + F.d.x * F.len; var ez: float = M.z + F.d.z * F.len
	var sx := ex - M.x; var sz := ez - M.z; var L2 := sx * sx + sz * sz
	if L2 <= 0: L2 = 1.0
	var cc: Array = SPARK[look(t)]
	for e in C.near((M.x + ex) / 2, (M.z + ez) / 2, sqrt(L2) / 2 + 2):
		if not KsU.alive(e) or KsU.g(e, &"kite", false): continue
		var q := clampf(((e.x - M.x) * sx + (e.z - M.z) * sz) / L2, 0, 1)
		if KsU.hyp(e.x - (M.x + sx * q), e.z - (M.z + sz * q)) > CHAIN_K.hw + 0.25 + KsU.rad(e) * 0.6: continue
		var tip: bool = is_same(e, c.e)   # (c.e may be the bare ground he aims at, a Dictionary: == with a foe is a script error)
		if fx.get("reap") and not KsU.g(e, &"boss", false) and not KsU.g(e, &"warlord", false) and KsU.f(e, &"hp") / maxf(1, KsU.f(e, &"max_hp", 1)) < float(fx.reap):
			C.damage(e, KsU.f(e, &"hp") + KsU.f(e, &"plates") + 1, "true", t)
			KsU.fx(&"ink_splat", [e.x, e.y + KsU.center(e), e.z, 1, 0, 1 + KsU.rad(e) * 0.4]); continue
		C.damage(e, d0 * (CHAIN_K.tipK if tip else 1.0), "melee", t, {"shred": fx.get("shred", 1.4), "dir": Vector3(F.d.x, 0, F.d.z)})
		if tip: KsHitFx.foe("chain", e.x, e.y + KsU.center(e), e.z, -F.d.x, -F.d.z, KsU.gpow(t), t.possessed)
		if tip or randf() < 0.35: KsU.fx(&"sparks", [e.x, e.y + KsU.center(e), e.z, 5 if tip else 2, 6, cc, 0.25, 0.06])
