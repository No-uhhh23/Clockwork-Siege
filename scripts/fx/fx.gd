extends Node
## FX: V6.2 section 11 (game.js 12985-13790) ported with V6.2's names in snake_case and every number kept.
## GPU billboards (FxPool), camera-facing ribbons (FxRibbons) and debris (FxDebris) are written once when born and flown by their
## shaders (shaders/fx/), so a live particle costs the CPU nothing. Flashes of light are a small pool of OmniLight3D (Perf.q("lights")
## of them, none on Lite / Low). Floating text is a pool of Label3D. Weather (petals, leaves, snow, embers, drips, dust) by region.
## Sprites, debris shapes and tables come from V6.2 itself (tools/extract/export_fx.js -> assets/fx/, data/fx_consts.json).
## Every system reaches it through KsU.fx(&"name", [args]) / FoeMath.sys("FX"), so a missing FX never breaks a test.
## Pools keep V6.2's names: add (motes), star, burst, spk (sparks), alpha (smoke puffs), petal, flat, flat_soft, flame, imm, ink,
## ink_flat, rib (ribbons), chunks, gears, keys, plates; call them like V6.2 (FX.spk.add(...), FX.rib.add(...)).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const FxDebris := preload("res://scripts/fx/fx_debris.gd")
@warning_ignore("shadowed_global_identifier") const FxPool := preload("res://scripts/fx/fx_pool.gd")

var native_on := true          # off (before init): the GDScript pools
var _nf: Object = null         # KsFx (native/src/ks_fx.cpp): the pools' bookkeeping, glows, lights, shots' trails and muzzle flashes
var now := 0.0:                # FX clock (game time: pauses and speeds with the game)
	set(v):
		now = v
		if _nf: _nf.now = v
var manual := false            # tests call update(dt) themselves
var k := 1.0:                  # particle share (Perf.q("fx"))
	set(v):
		k = v
		if _nf: _nf.k = v
var pri := 0:                  # batch 44: effects made while pri is set always show
	set(v):
		pri = v
		if _nf: _nf.pri = v
var budget := 0.0
var flame_b := 0.0
var root: Node3D

var add: FxPool; var star: FxPool; var burst: FxPool; var spk: FxPool; var alpha: FxPool; var petal: FxPool
var flat: FxPool; var flat_soft: FxPool; var flame: FxPool; var imm: FxPool; var ink: FxPool; var ink_flat: FxPool; var drop: FxPool
var rib: FxRibbons
var beams: FxBeams
var wisps: FxWisps              # a bullet's smoke (streak)
var look: KsLook                # the render look: grade LUT, ink, screen overlays (scripts/fx/look.gd)
var chunks: FxDebris; var gears: FxDebris; var keys: FxDebris; var plates: FxDebris

var streaks: Array = []
var later: Array = []
var b_rings: Array = []
var lights: Array = []
var texts: Array = []
var _imm_n := 0
var _sun_d := Vector3.ZERO
var _amb_t := 0.0
var _smk: Array = []
var _dc := {"t": 0.0, "n": 0.0}
var _cols := {}
var _light_nodes: Array[OmniLight3D] = []
var _text_nodes: Array[Label3D] = []
var C := {}                    # data/fx_consts.json (GTINT, GHOT, GCELL, GMARK, FRAC, DEATH_CROWD, STORM)

const TEXD := "res://assets/fx/"
const BLOW_FX := {"def": "slam", "hitsuji": "slam", "ushi": "slam", "gyuki": "slam", "inu": "bite", "komainu": "bite", "tora": "bite",
	"ne": "bite", "usagi": "stomp", "uma": "stomp", "kirin": "stomp", "saru": "claw", "kame": "slam", "tatsu": "steam", "hebi": "steam", "inoshishi": "slam"}
const TEXT_COL := {"": Color(1, 1, 1), "crit": Color("#ffd27a"), "gold": Color("#ffd27a"), "warn": Color("#ff8a6a")}

func _ready() -> void:
	var f := FileAccess.open("res://data/fx_consts.json", FileAccess.READ)
	if f: C = JSON.parse_string(f.get_as_text())
	init()
	var bus := get_node_or_null("/root/Bus")
	if bus and bus.has_method("on"):
		bus.on("fx", _on_bus_fx)
		bus.on("perfTier", func(_a = null, _b = null, _c = null): _read_tier(); look.tier())
		bus.on("perfLook", func(_a = null, _b = null, _c = null): look.tier())

func _tex(n: String) -> Texture2D:
	return load(TEXD + n + ".png")

func init() -> void:
	if root: return
	root = Node3D.new(); root.name = "FX"; add_child(root)
	look = KsLook.new(); look.name = "Look"; add_child(look)
	if ClassDB.class_exists(&"KsFx") and native_on: _nf = ClassDB.instantiate(&"KsFx")
	# (KsFx knows the first eleven by their place in this order)
	add = FxPool.new(self, root, 9000, _tex("mote"), true)   # batch 47: crisp motes, stars and bursts instead of soft round glows
	add.mat.set_shader_parameter("most", 0.12)   # (Dec 24: one near the eye was a flat pale diamond a hand wide)
	star = FxPool.new(self, root, 900, _tex("glint"), true)
	burst = FxPool.new(self, root, 700, _tex("burst"), true)
	spk = FxPool.new(self, root, 5000, _tex("spark"), true)
	alpha = FxPool.new(self, root, 4000, _tex("puff"), false, FxPool.SMOKE)
	petal = FxPool.new(self, root, 1400, _tex("petal"), false)
	flat = FxPool.new(self, root, 600, _tex("ring"), true, FxPool.FLAT)
	flat_soft = FxPool.new(self, root, 600, _tex("soft"), true, FxPool.FLAT)
	rib = FxRibbons.new(self, root, 9000)
	wisps = FxWisps.new(root)
	beams = FxBeams.new(self, root)
	flame = FxPool.new(self, root, 3500, _tex("flame"), true, FxPool.ATLAS)
	imm = FxPool.new(self, root, 4000, _tex("glint"), true)
	ink = FxPool.new(self, root, 1600, _tex("ink"), false)
	ink_flat = FxPool.new(self, root, 300, _tex("ink"), false, FxPool.FLAT)
	flat.mat.render_priority = 4   # a blast front lies on the ground: under the fire and smoke
	drop = FxPool.new(self, root, 1200, _tex("drop"), false)   # beads of water
	imm.mat.set_shader_parameter("cover", 0.25); flat_soft.mat.set_shader_parameter("cover", 0.0)
	for o in [add, spk, alpha, petal, flame, ink, drop]: o.thin = true   # batch 33: decorative pools
	var geo := _geo()
	chunks = FxDebris.new(self, root, 2400, geo.get("chunks"))
	gears = FxDebris.new(self, root, 1200, geo.get("gears"))
	keys = FxDebris.new(self, root, 400, geo.get("keys"))
	plates = FxDebris.new(self, root, 600, geo.get("plates"))
	for i in 8:
		var l := OmniLight3D.new(); l.visible = false; l.shadow_enabled = false; l.omni_attenuation = 2.0; l.light_specular = 0.6
		root.add_child(l); _light_nodes.append(l)
	_read_tier()

## the debris shapes as V6.2 builds them (assets/fx/geo.json from export_fx.js)
func _geo() -> Dictionary:
	var out := {}
	var f := FileAccess.open(TEXD + "geo.json", FileAccess.READ)
	if not f: return out
	var G: Dictionary = JSON.parse_string(f.get_as_text())
	for key in ["chunks", "gears", "keys", "plates"]:
		var g: Dictionary = G[key]
		var P: Array = g.position.a; var N: Array = g.normal.a
		var pv := PackedVector3Array(); var nv := PackedVector3Array()
		for i in P.size() / 3:
			pv.append(Vector3(P[i * 3], P[i * 3 + 1], P[i * 3 + 2])); nv.append(Vector3(N[i * 3], N[i * 3 + 1], N[i * 3 + 2]))
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = pv; a[Mesh.ARRAY_NORMAL] = nv
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
		out[key] = m
	return out

func _read_tier() -> void:
	var p := get_node_or_null("/root/Perf")
	if p and p.has_method("q"):
		var v = p.q("fx"); if v != null: k = float(v)
		for o in [alpha, flame]: if o: o.mat.set_shader_parameter("soft", 0.0 if str(p.key()) == "lite" else 1.0)

func _lights_cap() -> int:
	var p := get_node_or_null("/root/Perf")
	if p and p.has_method("q"):
		var v = p.q("lights"); return int(v) if v != null else 6
	return 6

# ------------------------------------------------------------------------------------------------------------- neighbours
func _sys(n: String) -> Node: return KsU.node(n)
func ground_y(x: float, z: float) -> float: return KsU.ground_y(x, z)
func world_built() -> bool:
	var w := _sys("World"); return w != null and bool(w.get("built_ok"))
func _shake_at(a: float, x: float, z: float) -> void:
	var c := _sys("Cam")
	if c and c.get("camera") != null: KsU.shake(a, x, z)
func _cam_pos() -> Vector3:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	return c.global_position if c else Vector3(0, 30, 40)
static func _c3(c: Variant) -> Array:
	if c is Array: return c if c.size() >= 3 else [1.0, 1.0, 1.0]
	if c is String:
		var v := KsU.lin(c); return [v.x, v.y, v.z]
	if c is Color: return [c.r, c.g, c.b]
	if c is Vector3: return [c.x, c.y, c.z]
	return [1.0, 1.0, 1.0]
static func _mul(c: Array, m: float) -> Array: return [c[0] * m, c[1] * m, c[2] * m]
static func _gv(o: Variant, k_: String, d: Variant = null) -> Variant:
	if o is Dictionary: return o.get(k_, d)
	if o is Object:
		var v = o.get(k_); return d if v == null else v
	return d

# ------------------------------------------------------------------------------------------------------------- the frame
func _process(delta: float) -> void:
	if manual: return
	# game time (V6.2 FX.update(dt)): it holds with the battle (pause, a foe's close-up, the story), speeds with Engine.time_scale
	var G := get_node_or_null("/root/Game")
	if G and str(G.get("state")) == "battle" and G.has_method("_running") and not G._running() and not G.up_hold: delta = delta / maxf(0.01, Engine.time_scale) if _filmed() else 0.0   # (a tower's rebuild, a titan's entrance: their dust still flies; the film runs on real time)
	update(delta)

func _filmed() -> bool:
	var F: Variant = Bosses.film
	return F != null and F.boss != null and not get_tree().paused

func clear() -> void:
	streaks.clear(); later.clear(); _late.clear(); _rips.clear(); b_rings.clear(); lights.clear(); _smk.clear()
	if _nf: _nf.lights_clear()
	for o in [add, spk, alpha, petal, flat, flat_soft, ink, ink_flat, drop, flame, star, burst, imm]: o.clear()
	rib.clear(); wisps.clear(); beams.clear()
	for o in [chunks, gears, keys, plates]: o.clear()
	for n in ["Ground", "BlackSun", "Frac"]:   # (Frac too: the last battle's broken giants lay on in the next one, and its first wave waited for them)
		var s := _sys(n); if s and s.has_method("clear"): s.clear()
	for t in texts: t.node.visible = false
	texts.clear()

func update(dt: float) -> void:
	now += dt
	if _nf: _nf.eye = _cam_pos()
	var W := _sys("World"); var sl = W.get("sun") if W else null   # the smoke is lit from the sun's side
	if sl is Node3D and is_instance_valid(sl) and sl.is_inside_tree():
		var sd: Vector3 = sl.global_basis.z
		if not sd.is_equal_approx(_sun_d): _sun_d = sd; alpha.mat.set_shader_parameter("sun_dir", sd)
	_run_late()
	budget = minf(900.0, budget + dt * 900.0 * k)   # batch 33
	if later.size() and not _filmed():   # (the captain's late blows wait for the fight)
		for l in later: l.t -= dt
		var i := later.size() - 1
		while i >= 0:
			if i < later.size() and later[i].t <= 0:
				var l = later[i]; later.remove_at(i); l.fn.call()
			i -= 1
	if streaks.size(): update_streaks(dt)
	flame_b = minf(260.0, flame_b + dt * 700.0 * k)   # batch 24: flames per second for burning foes (shared)
	if _rips.size(): rip_step()
	if b_rings.size(): update_beam_rings(dt)
	beams.update(dt)
	_lights_step(dt)
	for n in ["Ground", "Frac"]:
		var sy := _sys(n)
		if sy: sy.call("step" if n == "Ground" else "update", dt)
	update_texts(dt)
	update_ambient(dt)
	look.update(dt)
	for o in [add, spk, alpha, petal, flat, flat_soft, ink, ink_flat, drop, flame, star, burst]: o.flush(now)
	rib.flush(now); wisps.flush(now); KsBall.step(now)
	for o in [chunks, gears, keys, plates]: o.flush(now)
	imm_end()
	imm_start()
	lights_out()

## run fn with its effects at priority (they always show)
func with_pri(fn: Callable) -> Variant:
	var p := pri; pri = 1
	var r = fn.call()
	pri = p
	return r

func spend(n: float) -> bool:
	if pri: return true
	if budget < n: return false
	budget -= n; return true

## Sparks and smoke are born at most BIRTHS (or so) a frame: when a chain of kills asks for a thousand at once, the rest follow
## over the next two or three frames (a third of the queue a frame) instead of stalling this one.
## Dec 22: in a long surge the queue never empties (median 46 waiting, up to 500; 1.3 ms a frame, 4.4 at p95, 12 at worst), so past
## BIRTHS the third only goes on while LATE_US lasts, and what waited more than LATE_AGE frames is dropped (sparks and smoke of
## one of many deaths, seen late or not at all). Each kill's first burst is untouched. Under KsU.spread off nothing is queued.
const BIRTHS := 100
const LATE_US := 1000
const LATE_AGE := 4
var _held := false             # the queue is running: births go straight through
var _born := 0
var _late: Array = []
var _late_f := 0               # frames run, to age the queue
func _full(n: int) -> bool:
	if _born >= BIRTHS and KsU.spread and not _held and not pri: return true
	_born += n
	return false

func _run_late() -> void:
	_born = 0; _late_f += 1
	if _late.is_empty(): return
	var q := _late; _late = []
	for e in q: if e.size() == 2: e.append(_late_f)   # stamped when first seen
	var least := ceili(q.size() / 3.0)
	var t0 := Time.get_ticks_usec()
	_held = true
	var i := 0
	while i < q.size():
		if _born >= BIRTHS and (i >= least or Time.get_ticks_usec() - t0 > LATE_US): break
		(q[i][0] as Callable).callv(q[i][1]); i += 1
	_held = false
	while i < q.size() and _late_f - int(q[i][2]) >= LATE_AGE: i += 1   # oldest first: drop what waited too long
	_late = q.slice(i)

func after(t: float, fn: Callable) -> void: later.append({"t": t, "fn": fn})

# immediate-mode glow sprites (rebuilt every frame)
func imm_start() -> void:
	_imm_n = 0
	if _nf: _nf.imm_start()
func imm_add(x: float, y: float, z: float, size: float, col: Array, a := 1.0) -> void:
	if _nf: _nf.imm_add(x, y, z, size, col, a); return
	if _imm_n >= imm.cap: return
	imm.imm_put(_imm_n, x, y, z, size * 0.62, col, a, now * 0.9 + _imm_n * 1.7)
	_imm_n += 1
func imm_end() -> void:
	if _nf: _imm_n = _nf.imm_count()
	if _imm_n: imm.mat.set_shader_parameter("now", now)
	if imm.shown != _imm_n: imm.shown = _imm_n; imm.mm.visible_instance_count = _imm_n; imm.mmi.visible = _imm_n > 0

# ------------------------------------------------------------------------------------------------------------- building blocks
func sparks(x: float, y: float, z: float, n: int, speed: float, col: Array, life := 0.45, size := 0.12, up := 0.4) -> void:
	if _full(n): _late.append([sparks, [x, y, z, n, speed, col, life, size, up]]); return
	if _nf: _nf.sparks(x, y, z, n, speed, col, life, size, up); return
	for i in n:
		var a := randf() * TAU; var e := (randf() - 0.2) * 1.4
		var sp := speed * (0.4 + randf() * 0.8)
		spk.add(x, y, z, cos(a) * cos(e) * sp, sin(e) * sp + up * speed, sin(a) * cos(e) * sp, life * (0.6 + randf() * 0.6), size, size * 0.4, col, 1, col, 14, 1.2, 0.06)

## batch 47: a flash LIGHTS what is round it for a moment and leaves a small crisp star at its heart (no hazy ball)
func glow(x: float, y: float, z: float, size: float, col: Variant, life := 0.2, a := 1.0) -> void:
	if _full(4): _late.append([glow, [x, y, z, size, col, life, a]]); return
	var c := _c3(col)
	light(x, y, z, 1.8 + size * 1.25, c, maxf(0.1, minf(0.6, life)), a)
	var s := minf(3.2, 0.35 + size * 0.34)
	if size > 0.3: star.add(x, y, z, 0, 0, 0, minf(0.26, life), s, s * 0.25, c, minf(1.0, a), c, 0, 0, 0, randf() * 1.57, (randf() - 0.5) * 3)

## a flash of light at (x, y, z) reaching r metres, fading over life seconds (Perf.q("lights") at once, the strongest first)
func light(x: float, y: float, z: float, r: float, col: Variant, life := 0.12, a := 1.0) -> void:
	if _nf: _nf.light(x, y, z, r, _c3(col), life, a); return
	if _lights_cap() <= 0 or not (r > 0): return
	var c := _c3(col)
	var mx := maxf(maxf(c[0], c[1]), maxf(c[2], 0.001)); var kk := minf(1.5, 0.35 + mx * 0.22) * a
	var o = null
	for qq in lights:
		if Vector3(qq.x - x, qq.y - y, qq.z - z).length_squared() < 2.2: o = qq; break   # a rapid gun keeps ONE light going
	if o != null:
		if kk * life < o.k * o.life * 0.5: return
	elif lights.size() < 28:
		o = {}; lights.append(o)
	else:
		var lo := 1e9
		for qq in lights:
			var w: float = qq.k * qq.life / qq.max
			if w < lo: lo = w; o = qq
		if lo > kk: return
	o.x = x; o.y = y; o.z = z; o.r = minf(16.0, r); o.cr = c[0] / mx; o.cg = c[1] / mx; o.cb = c[2] / mx; o.k = kk; o.life = life; o.max = life

func _lights_step(dt: float) -> void:
	if _nf: _nf.lights_cap = _lights_cap(); _nf.lights_step(dt); return
	var L: Array = []
	for qq in lights:
		qq.life -= dt
		if qq.life > 0: L.append(qq)
	lights = L

## just before a frame is drawn: the strongest of them into OmniLight3Ds
func lights_out() -> void:
	var cap := mini(_lights_cap(), _light_nodes.size())
	if _nf:
		var top: PackedFloat32Array = _nf.lights_top(maxi(cap, 0), _cam_pos()); var m := top.size() / 8
		for i in _light_nodes.size():
			var L := _light_nodes[i]; var j := i * 8
			if i >= m: L.visible = false; continue
			L.visible = true; L.position = Vector3(top[j], top[j + 1], top[j + 2]); L.omni_range = top[j + 3]
			L.light_color = Color(top[j + 4], top[j + 5], top[j + 6]); L.light_energy = top[j + 7]
		return
	var O: Array = []
	if cap > 0 and lights.size():
		var P := _cam_pos()
		for qq in lights:
			var d := Vector3(qq.x, qq.y, qq.z).distance_to(P)
			if d > 90.0 + qq.r: continue
			qq.w = qq.k * qq.life / qq.max * qq.r / (6.0 + d); O.append(qq)
		if O.size() > cap: O.sort_custom(func(p, q2): return p.w > q2.w)
	for i in _light_nodes.size():
		var L := _light_nodes[i]
		if i >= cap or i >= O.size(): L.visible = false; continue
		var qq: Dictionary = O[i]; var f: float = qq.life / qq.max
		var kk: float = qq.k * (f / 0.75 if f < 0.75 else 1.0) * 2.1
		L.visible = true; L.position = Vector3(qq.x, qq.y, qq.z); L.omni_range = qq.r
		L.light_color = Color(qq.cr, qq.cg, qq.cb); L.light_energy = kk * 1.4

func smoke(x: float, y: float, z: float, n: int, size: float, col: Array = [0.35, 0.33, 0.32], a := 0.5, life := 1.6, rise := 1.2) -> void:
	if _full(n): _late.append([smoke, [x, y, z, n, size, col, a, life, rise]]); return
	if _nf: _nf.smoke(x, y, z, n, size, col, a, life, rise); return
	a *= 0.72
	for i in n:
		alpha.add(x + (randf() - 0.5) * size * 0.6, y + randf() * size * 0.3, z + (randf() - 0.5) * size * 0.6,
			(randf() - 0.5) * 1.2, rise * (0.5 + randf()), (randf() - 0.5) * 1.2, life * (0.7 + randf() * 0.6), size * 0.6, size * (1.4 + randf()), col, a, col, -0.3, 1.2, 0, randf() * 6, (randf() - 0.5) * 1.5, 0.12)

## batch 24: FIRE IS FLAMES: tongues that lick upward, a few embers, a curl of dark smoke
func fire(x: float, y: float, z: float, n: int, size: float, life := 0.6) -> void:
	if flame.cap - flame.live() < 40: n = mini(n, 1)
	for i in n: lick(x + (randf() - 0.5) * size * 0.9, y + randf() * size * 0.2, z + (randf() - 0.5) * size * 0.9, size * (0.8 + randf() * 0.55), life * (0.6 + randf() * 0.55), 1)
	var ne := ceili(n / 5.0) if n >= 3 else (1 if randf() < 0.25 else 0)
	for i in ne: spk.add(x + (randf() - 0.5) * size, y + size * 0.3, z + (randf() - 0.5) * size, (randf() - 0.5) * 1.6, 1.6 + randf() * 2.4, (randf() - 0.5) * 1.6, 0.7 + randf() * 0.7, 0.07, 0.03, [2.4, 1.0, 0.25], 1, [1.2, 0.2, 0.03], -0.4, 0.9, 0.03)
	var ns := ceili(n / 6.0) if n >= 3 else (1 if randf() < 0.2 else 0)
	for i in ns: alpha.add(x + (randf() - 0.5) * size * 0.6, y + size * (0.7 + randf() * 0.4), z + (randf() - 0.5) * size * 0.6, (randf() - 0.5) * 0.6, 0.9 + randf() * 0.8, (randf() - 0.5) * 0.6, life * 2.4 + 0.4, size * 0.45, size * 1.5, [0.13, 0.115, 0.105], 0.32, [0.2, 0.19, 0.18], -0.3, 0.9, 0, randf() * 6, (randf() - 0.5) * 0.8, 0.35)

## one flame tongue: rises, sways, shrinks and goes from gold to deep red (kk = brightness)
func lick(x: float, y: float, z: float, s: float, life: float, kk := 1.0, vx := 0.0, vy := 0.0, vz := 0.0) -> void:
	flame.add(x, y, z, vx + (randf() - 0.5) * 0.7, vy + 0.7 + randf() * 1.1 * maxf(0.7, s), vz + (randf() - 0.5) * 0.7,
		life, s * 1.05, s * 0.35, [1.25 * kk, 0.92 * kk, 0.62 * kk], 0.72, [0.85 * kk, 0.26 * kk, 0.07 * kk], -2.4, 1.3, 0, (randf() - 0.5) * 0.3, (randf() - 0.5) * 0.7, 0.14, randi() % 4)

## batch 47: the same flame in another colour
func lick_c(x: float, y: float, z: float, s: float, life: float, c: Array, kk := 1.0) -> void:
	flame.add(x, y, z, (randf() - 0.5) * 0.5, 0.6 + randf() * 0.9 * maxf(0.6, s), (randf() - 0.5) * 0.5, life, s * 1.05, s * 0.35, _mul(c, kk), 0.8, [c[0] * 0.5 * kk, c[1] * 0.3 * kk, c[2] * 0.6 * kk], -2.2, 1.3, 0, (randf() - 0.5) * 0.3, (randf() - 0.5) * 0.7, 0.14, randi() % 4)

## a burning foe: flames lick up its body (call every frame while e.burn_t > 0; budgeted by flame_b)
## V6.2 Enemies.update inline: a bleeding foe drips red, a rotting one gives off violet motes
func bleed_mote(e: Object, dt: float) -> void:
	if randf() < dt * (1.0 + float(e.bleed_n) * 0.5): bleed_drop(e)
## (KsFoeStep.pass1 throws the dice itself and asks only for the drop)
func bleed_drop(e: Object) -> void:
	if spend(0.3):
		var d: Dictionary = e.def; var r := float(d.get("rad", 1.0))
		add.add(e.x + (randf() - 0.5) * r, e.y + float(d.get("center", 0.6)), e.z + (randf() - 0.5) * r, 0, -2.2, 0, 0.6, 0.16, 0.05, [3, 0.1, 0.12], 0.9)

func rot_mote(e: Object, dt: float) -> void:
	if randf() < dt * (1.0 + float(e.rot_n) * 0.5): rot_drop(e)
func rot_drop(e: Object) -> void:
	if spend(0.3):
		var d: Dictionary = e.def; var r := float(d.get("rad", 1.0))
		add.add(e.x + (randf() - 0.5) * r, e.y + float(d.get("center", 0.6)) * 1.4, e.z + (randf() - 0.5) * r, 0, 1.1, 0, 0.7, 0.22, 0.04, [1.5, 0.3, 2.8], 0.8)

func burn_lick(e: Object, dt: float) -> void:
	var d: Dictionary = e.def
	var sc: float = float(e.scale) * float(d.get("rad", 1.0)); var rate := 7.0 + sc * 5.0
	var fl: float = e.fx_fl + dt * rate
	if fl < 1.0: e.fx_fl = fl; return
	e.fx_fl = fl - 1.0
	burn_tongue(e)
## (KsFoeStep.pass1 counts for itself and asks only for the tongue)
func burn_tongue(e: Object) -> void:
	var d: Dictionary = e.def; var sc: float = float(e.scale) * float(d.get("rad", 1.0))
	if flame_b < 1 or flame.live() > flame.cap - 200: return
	flame_b -= 1
	var h: float = float(d.get("center", 0.8)) * float(e.scale); var r := sc * 0.55
	lick(e.x + (randf() - 0.5) * r * 2, e.y + h * (0.4 + randf() * 1.1), e.z + (randf() - 0.5) * r * 2, 0.45 + sc * 0.35, 0.35 + randf() * 0.25, 1, float(_gv(e, "vxs", 0.0)) * 0.5, 0, float(_gv(e, "vzs", 0.0)) * 0.5)
	if randf() < 0.12: alpha.add(e.x, e.y + h * 1.9, e.z, 0, 1.1, 0, 1.4, 0.3 + sc * 0.2, 0.9 + sc * 0.5, [0.12, 0.11, 0.1], 0.28, null, -0.3, 0.9, 0, randf() * 6, 0.5, 0.3)

func ring(x: float, y: float, z: float, r: float, col: Variant, life := 0.5, width := 1.0) -> void:
	if _full(2): _late.append([ring, [x, y, z, r, col, life, width]]); return
	var c: Array = _mul(_c3(col), 2.2) if col is String else _c3(col)
	flat.add(x, y, z, 0, 0, 0, life, r * 0.3, r * 2.0, c, 0.7 * width)

## batch 47: a pool on the ground (lava, venom): a stained, glowing mark
func disc(x: float, y: float, z: float, r: float, col: Variant, life := 0.4, _a := 0.6) -> void:
	var c := _c3(col); var m := maxf(maxf(c[0], c[1]), maxf(c[2], 0.01))
	var g := _sys("Ground")
	if g: g.mark("blood", x, z, r * 2.1, {"life": life * 2 + 0.8, "tint": [c[0] / m * 0.09, c[1] / m * 0.09, c[2] / m * 0.09], "glow": c, "hot": life * 2 + 0.4})

func steam(x: float, y: float, z: float, kk := 1.0) -> void:
	for i in int(ceil(3 * kk)): alpha.add(x, y, z, (randf() - 0.5) * 2, 1 + randf() * 2, (randf() - 0.5) * 2, 0.7 + randf() * 0.5, 0.3, 1.4, [0.9, 0.9, 0.92], 0.35, null, -0.5, 1.5, 0, randf() * 6, 1, 0.1)

func lightning(ax: float, ay: float, az: float, bx: float, by: float, bz: float, col: Array = [1.6, 2.4, 4.0], width := 0.12, life := 0.16, segs := 0) -> void:
	var d := Vector3(bx - ax, by - ay, bz - az).length()
	if d > 3 and not segs: bolt(ax, ay, az, bx, by, bz, col, width, life, 3 if d > 12 else 1); return
	var n := segs if segs else clampi(roundi(d / 1.4), 3, 16)
	var pts: Array = []
	for i in n + 1:
		var t := float(i) / n; var j := 0.0 if (i == 0 or i == n) else d * 0.08
		pts.append_array([lerpf(ax, bx, t) + (randf() - 0.5) * j, lerpf(ay, by, t) + (randf() - 0.5) * j, lerpf(az, bz, t) + (randf() - 0.5) * j])
	rib.add(pts, width * 1.25, col, life, false, d * 0.03)
	light((ax + bx) / 2, (ay + by) / 2, (az + bz) / 2, 3 + d * 0.5, col, life, 0.7)

## batch 30: one continuous fractal channel (midpoint displacement)
func frac_path(pts: Array, rough: float, depth: int) -> Array:
	var P := pts
	for dd in depth:
		var Q: Array = [P[0], P[1], P[2]]; var amp := rough * pow(0.52, dd)
		var i := 0
		while i + 3 < P.size():
			var ax: float = P[i]; var ay: float = P[i + 1]; var az: float = P[i + 2]; var bx: float = P[i + 3]; var by: float = P[i + 4]; var bz: float = P[i + 5]
			var L := maxf(1e-3, Vector2(bx - ax, bz - az).length()); var nx := -(bz - az) / L; var nz := (bx - ax) / L
			var o := (randf() - 0.5) * 2 * amp * L; var t := 0.35 + randf() * 0.3
			Q.append_array([ax + (bx - ax) * t + nx * o, ay + (by - ay) * t + randf() * amp * L * 0.25, az + (bz - az) * t + nz * o, bx, by, bz])
			i += 3
		P = Q
	return P

func ground_arc(pts: Array, col: Array, life := 0.09, width := 0.016, branch := 0.55, gen := 0) -> void:
	var P := frac_path(pts, 0.42, 3 if gen else 4)
	rib.add(P, width, col, life, gen > 0, 0)
	if gen > 1: return
	var m := P.size() / 3
	for i in range(2, m - 2):
		if randf() > branch * (0.35 if gen else 1.0) / (m / 6.0): continue
		var ax: float = P[i * 3]; var ay: float = P[i * 3 + 1]; var az: float = P[i * 3 + 2]
		var tx: float = P[i * 3 + 3] - P[i * 3 - 3]; var tz: float = P[i * 3 + 5] - P[i * 3 - 1]; var tl := maxf(1e-6, Vector2(tx, tz).length())
		var a := atan2(tz / tl, tx / tl) + (-1.0 if randf() < 0.5 else 1.0) * (0.35 + randf() * 0.8); var L := (0.35 + randf() * 0.9) * (0.55 if gen else 1.0)
		var mx := ax + cos(a) * L * 0.5; var mz := az + sin(a) * L * 0.5; var a2 := a + (randf() - 0.5) * 0.7
		ground_arc([ax, ay, az, mx, ay + 0.02, mz, mx + cos(a2) * L * 0.5, ay - 0.04, mz + sin(a2) * L * 0.5], _mul(col, 0.7), life * 0.85, width * 0.62, branch, gen + 1)

## batch 45: fade > 0 = the end narrows to a point and dims away; fin > 0 = the first share swells in from the muzzle
func beam(ax: float, ay: float, az: float, bx: float, by: float, bz: float, width: float, col: Variant, life := 0.03, fade := 0.0, fin := 0.0, tip := 0.0) -> void:   # tip: the end it is shot from closes to a point (FxRibbons.add)
	var c := _c3(col)
	if _nf: _nf.beam(ax, ay, az, bx, by, bz, width, c, life, fade, fin, tip); return
	if not (fade > 0) and not (fin > 0): rib.add([ax, ay, az, bx, by, bz], width, c, life, false, 0, null, null, tip); return
	var S: Array = [0.0]
	if fin > 0: S.append_array([fin * 0.5, fin])
	if fade > 0:
		var s0 := maxf(fin, 1.0 - fade)
		for i in 5: S.append(s0 + (1.0 - s0) * i / 4.0)
	else: S.append(1.0)
	var P: Array = []
	for u in S: P.append_array([ax + (bx - ax) * u, ay + (by - ay) * u, az + (bz - az) * u])
	rib.add(P, width, c, life, false, 0, null, {"S": S, "fade": fade, "fin": fin}, tip)

## batch 38: one coil of light thrown forward from a point, swelling as it goes (the air a heavy round tears; not for beams: see beams)
func beam_ring(ax: float, ay: float, az: float, bx: float, by: float, bz: float, r: float, col: Array, o := {}) -> void:
	if b_rings.size() >= (60 if k < 0.7 else 180): return
	var L := Vector3(bx - ax, by - ay, bz - az).length()
	if L < 1: return
	b_rings.append({"ax": ax, "ay": ay, "az": az, "bx": bx, "by": by, "bz": bz, "L": L, "r": r, "col": col, "t": -float(o.get("delay", 0.0)), "delay": float(o.get("delay", 0.0)),
		"speed": float(o.get("speed", 40.0)), "grow": float(o.get("grow", 0.6)), "w": float(o.get("w", 0.05))})

## the rings of a beam that is one flash: they stand round it and go out with it (a beam that keeps burning: beams.hold)
func ring_train(ax: float, ay: float, az: float, bx: float, by: float, bz: float, p: float, col: Array, life := 0.3) -> void:
	beams.flash(Vector3(ax, ay, az), Vector3(bx, by, bz), col, p, life)

func update_beam_rings(dt: float) -> void:
	var keep: Array = []; var life := maxf(0.035, dt * 1.5); var N := 16 if k < 0.7 else 26
	for g in b_rings:
		g.t += dt
		if g.t < 0: keep.append(g); continue
		var s: float = g.t * g.speed / g.L
		if s >= 1: continue
		keep.append(g)
		var dx: float = (g.bx - g.ax) / g.L; var dy: float = (g.by - g.ay) / g.L; var dz: float = (g.bz - g.az) / g.L
		var ux := dz; var uz := -dx; var ul := Vector2(ux, uz).length()
		if ul < 1e-3: ux = 1; uz = 0; ul = 1
		ux /= ul; uz /= ul
		var vx := dy * uz; var vy := dz * ux - dx * uz; var vz := -dy * ux
		var cx: float = g.ax + (g.bx - g.ax) * s; var cy: float = g.ay + (g.by - g.ay) * s; var cz: float = g.az + (g.bz - g.az) * s
		var r: float = g.r * (1 + g.grow * s); var fade := minf(1.0, s * 10) * minf(1.0, (1 - s) * 4); var P: Array = []
		for i in N + 1:
			var a: float = float(i) / N * TAU * 1.2 + g.t * 14.0 + g.delay * 40.0; var ca := cos(a) * r; var sa := sin(a) * r; var h: float = (float(i) / N - 0.5) * r * 2.6
			P.append_array([cx + dx * h + ux * ca + vx * sa, cy + dy * h + vy * sa, cz + dz * h + uz * ca + vz * sa])
		rib.add(P, g.w * (0.75 + 0.45 * s), _mul(g.col, fade), life, 2, 0)   # a coil thrown forward round the beam, thin at both ends
	b_rings = keep

## a bright slug that visibly travels from the muzzle to (bx, by, bz), leaving a fading trail
func streak(ax: float, ay: float, az: float, bx: float, by: float, bz: float, col: Variant = [5, 3.6, 1.6], speed: Variant = 180.0, width := 0.07, trail := 0.35) -> void:
	if not (col is Array) and speed is Array: var t = col; col = speed; speed = 180.0; width = float(t)   # (width, col) as the Towers port passes them
	var L := Vector3(bx - ax, by - ay, bz - az).length()
	if L < 0.1: return
	streaks.append({"ax": ax, "ay": ay, "az": az, "bx": bx, "by": by, "bz": bz, "L": L, "d": 0.0, "col": _c3(col), "speed": float(speed), "width": width})
	var c := _c3(col); var g := maxf(maxf(c[0], c[1]), maxf(c[2], 0.01))   # smoke, faintly tinted by the shot
	wisps.add(Vector3(ax, ay, az), Vector3(bx, by, bz), 0.07 + width * 1.2, float(speed), 0.7 + trail * 1.4, [0.62 + 0.14 * c[0] / g, 0.62 + 0.14 * c[1] / g, 0.62 + 0.14 * c[2] / g], minf(0.6, 0.35 + trail * 0.4), now)

func update_streaks(dt: float) -> void:
	var keep: Array = []
	for s in streaks:
		s.d = minf(s.L, s.d + s.speed * dt)   # the round: a short bright dash at the front of its smoke
		var k0: float = maxf(0.0, s.d - 2.2) / s.L; var k1: float = s.d / s.L
		rib.add([lerpf(s.bx, s.ax, 1 - k1), lerpf(s.by, s.ay, 1 - k1), lerpf(s.bz, s.az, 1 - k1), lerpf(s.ax, s.bx, k0), lerpf(s.ay, s.by, k0), lerpf(s.az, s.bz, k0)], s.width * 0.6, s.col, 0.02, true, 0)
		imm_add(lerpf(s.ax, s.bx, k1), lerpf(s.ay, s.by, k1), lerpf(s.az, s.bz, k1), s.width * 5, s.col, 0.9)
		if s.d < s.L: keep.append(s)
	streaks = keep

## a broken path between two points: each half is knocked aside again, half as far (2 ^ depth pieces)
func _jag(P: Array, depth: int, rough: float) -> Array:
	for q in depth:
		var O: Array = [P[0], P[1], P[2]]
		for i in range(0, P.size() - 3, 3):
			var a := Vector3(P[i], P[i + 1], P[i + 2]); var b := Vector3(P[i + 3], P[i + 4], P[i + 5]); var amp: float = (b - a).length() * rough * (1.5 + 0.8 * q)
			var m := a.lerp(b, 0.36 + randf() * 0.28) + Vector3(randf() - 0.5, (randf() - 0.5) * 0.6, randf() - 0.5) * amp
			O.append_array([m.x, m.y, m.z, b.x, b.y, b.z])
		P = O
	return P

## jagged bolt with forks (every lightning attack)
func bolt(ax: float, ay: float, az: float, bx: float, by: float, bz: float, col: Variant = [1.6, 2.4, 4.0], width: Variant = 0.12, life := 0.16, forks := 2) -> void:
	if not (col is Array) and width is Array: var t = col; col = width; width = t   # (width, col) as the Combat / Towers ports pass them
	var c := _c3(col); var wd := float(width)
	if _nf: _nf.bolt(ax, ay, az, bx, by, bz, c, wd, life, forks); return
	var d := Vector3(bx - ax, by - ay, bz - az).length()
	var dd := maxf(d, 1e-6)
	var pts := _jag([ax, ay, az, bx, by, bz], 3 if d < 5 else 4 if d < 22 or k < 0.7 else 5, 0.13)
	var n := pts.size() / 3 - 1
	rib.add(pts, wd * 0.5, _mul(c, 1.3), life, false, minf(0.12, d * 0.008), null, null, 0.0, minf(3.0, d * 0.25))
	light(bx, by, bz, 4 + minf(6.0, d * 0.2), c, life, 0.9); light(ax, ay, az, 2.5, c, life, 0.6)   # batch 47: it lights what it strikes
	for f in forks:
		var i := 1 + randi() % maxi(1, n * 3 / 4)
		var sx: float = pts[i * 3]; var sy: float = pts[i * 3 + 1]; var sz: float = pts[i * 3 + 2]
		var fl := d * (0.15 + randf() * 0.25)
		var ex := sx + ((bx - ax) / dd + (randf() - 0.5) * 1.6) * fl * 0.7; var ey := sy + (randf() - 0.6) * fl * 0.8; var ez := sz + ((bz - az) / dd + (randf() - 0.5) * 1.6) * fl * 0.7
		rib.add(_jag([sx, sy, sz, ex, ey, ez], 3, 0.16), wd * 0.3, c, life * 0.85, true, minf(0.1, fl * 0.012))

## arcs crackling out of an emitter before the strike
func crackle(x: float, y: float, z: float, col: Array = [1.6, 2.4, 4.0], n := 5, r := 2.2, life := 0.12) -> void:
	for i in n:
		var a := randf() * TAU; var e := (randf() - 0.3) * 1.2; var rr := r * (0.5 + randf() * 0.6)
		var ex := x + cos(a) * cos(e) * rr; var ey := y + sin(e) * rr; var ez := z + sin(a) * cos(e) * rr
		rib.add(_jag([x, y, z, ex, ey, ez], 3, 0.17), 0.038, col, life * (0.6 + randf() * 0.6), true, rr * 0.03)
	light(x, y, z, 2 + r, col, life, 0.7)

func tracer(ax: float, ay: float, az: float, bx: float, by: float, bz: float, col: Array = [3, 2.2, 1.2], width := 0.05, life := 0.07, taper := true) -> void:
	rib.add([ax, ay, az, bx, by, bz], width, col, life, taper, 0, null, null, 1.0)   # (a flying round's steps: rib.trail)

# ------------------------------------------------------------------------------------------------------------- composite effects
## the heart of an explosion: a few billows born white hot that swell, cool from the outside in and roll up as smoke
func _fireball(x: float, y: float, z: float, r: float, hot: Array, cold: Array, n: int, life: float) -> void:
	for i in maxi(1, roundi(n * maxf(0.5, k))):
		var a: float = i * 2.4 + randf(); var d := sqrt((i + 0.3) / n) * r * 0.45; var kk := 0.8 + randf() * 0.4
		alpha.add(x + cos(a) * d, y + r * (0.1 + 0.25 * randf()), z + sin(a) * d, cos(a) * r * 1.1, r * (0.35 + randf() * 0.6) + 0.4, sin(a) * r * 1.1, life * (0.75 + randf() * 0.4),
			r * 0.45 * kk, r * 1.05 * kk, hot, 0.72, cold, -0.5, 2.6, 0, randf() * 6, (randf() - 0.5) * 1.4, 0.03)

func _dust() -> Array:
	var g := _sys("Ground"); var c: Array = g.dirt() if g and g.has_method("dirt") else [0.1, 0.08, 0.06]
	return [minf(0.8, c[0] * 3.2 + 0.05), minf(0.8, c[1] * 3.2 + 0.05), minf(0.8, c[2] * 3.2 + 0.05)]

## batch 47: a barrage on one spot doesn't pile its smoke into a wall: how many blasts went off round here in the last 1.3 s (this one is noted too)
func _heap(x: float, z: float, r: float) -> int:
	var n := 0; var m := (5.0 + r) * (5.0 + r); var i := _smk.size() - 1
	while i >= 0:
		var L: Vector3 = _smk[i]
		if now - L.z > 1.3 or L.z > now: _smk.remove_at(i)
		elif (L.x - x) * (L.x - x) + (L.y - z) * (L.y - z) < m: n += 1
		i -= 1
	_smk.append(Vector3(x, z, now))
	if _smk.size() > 48: _smk.remove_at(0)   # bounded: with the FX clock held (sims step no FX) it grew forever, ~1 ms an explosion
	return n

## In play KsFx.blast draws the common kinds: the same particles while there are few blasts, fewer and larger ones when dozens go off a second
## (the racks of a Hornet Nest). What follows is its reference and draws frost. blast_lv = how whole the last one was: 2, 1 or 0 (Ground.blast)
var native_blast := true
var blast_lv := 2
const BLAST := {"fire": 0, "blast": 0, "magic": 1, "void": 2}
func explosion(x: float, y: float, z: float, r: float, kind := "fire") -> void:
	var big := r > 3
	blast_lv = 2
	if _nf and native_blast and BLAST.has(kind):
		var b: int = BLAST[kind]
		blast_lv = _nf.blast(x, y, z, r, b, _heap(x, z, r) if b == 0 else 0, _dust())
		if big: _shake_at(minf(1.0, r * 0.1), x, z)
		return
	if kind == "fire" or kind == "blast":
		glow(x, y + 0.3, z, r * 1.3, [2.6, 1.5, 0.6], 0.09)   # batch 24: a short flash, the fire itself is flames
		_fireball(x, y, z, r, [4.2, 1.35, 0.2], [0.17, 0.15, 0.14], roundi(minf(10, 4 + r * 1.6)), 0.95 + r * 0.06)
		fire(x, y + 0.2, z, int(minf(12, 4 + r * 2)), r * 0.6, 0.6)
		sparks(x, y + 0.3, z, int(minf(40, 8 + r * 6)), 6 + r * 2, [4, 2.2, 0.8], 0.6, 0.09)
		var n := _heap(x, z, r)
		if n < 3:   # the front it pushes over the ground: a low skirt of dust
			var G: Array = _dust()
			for q in roundi(minf(12, 4 + r * 2)):
				var a := (q + randf()) / minf(12, 4 + r * 2) * TAU; var v := r * (2.2 + randf())
				alpha.add(x + cos(a) * r * 0.3, y + 0.15, z + sin(a) * r * 0.3, cos(a) * v, 0.5 + randf() * 0.5, sin(a) * v, 0.7 + randf() * 0.4, r * 0.2, r * 0.55, G, 0.34, null, -0.1, 3.2, 0, randf() * 6, randf() - 0.5, 0.05)
		smoke(x, y + 0.4, z, maxi(1, roundi(minf(11, 3 + r * 1.6) / (1 + n * 0.8))), r * 0.52, [0.27, 0.25, 0.24], 0.46 / (1 + 0.35 * n), (1.25 + r * 0.1) / (1 + 0.1 * n))
		ring(x, y + 0.15, z, r, [3, 1.6, 0.6], 0.38)
	elif kind == "magic":
		glow(x, y + 0.3, z, r * 2, [1.0, 2.4, 3.6], 0.18)
		_fireball(x, y, z, r, [0.9, 2.8, 5.0], [0.10, 0.24, 0.42], roundi(minf(6, 2 + r)), 0.7)
		sparks(x, y + 0.3, z, int(minf(30, 8 + r * 5)), 5 + r * 2, [1.2, 2.6, 4], 0.5, 0.08)
		ring(x, y + 0.15, z, r, [0.8, 2.0, 3.2], 0.4)
	elif kind == "void":   # batch 47: an implosion: everything rushes in, then a dark ring
		for i in int(minf(16, 5 + r * 4)):
			var a := randf() * TAU; var rr := r * (0.7 + randf() * 0.5); var h := 0.2 + randf() * 1.2
			spk.add(x + cos(a) * rr, y + h, z + sin(a) * rr, -cos(a) * rr * 5, -h * 3, -sin(a) * rr * 5, 0.19, 0.13, 0.04, [1.7, 0.4, 3.2], 1, [0.8, 0.1, 1.6], 0, 0, 0.06)
		_fireball(x, y, z, r * 0.8, [2.4, 0.4, 4.4], [0.07, 0.015, 0.13], roundi(minf(6, 2 + r)), 0.7)
		light(x, y + 0.6, z, r * 2 + 1, [1.6, 0.4, 3], 0.16); star.add(x, y + 0.6, z, 0, 0, 0, 0.14, 0.5 + r * 0.5, 0.1, [1.7, 0.6, 3.2], 1); ring(x, y + 0.12, z, r * 0.9, [1.2, 0.25, 2.5], 0.28)
	elif kind == "frost":
		glow(x, y + 0.3, z, r * 2, [1.6, 2.4, 3.4], 0.2)
		sparks(x, y + 0.3, z, 14, 4, [1.6, 2.6, 3.6], 0.6, 0.1)
		for q in roundi(minf(9, 3 + r * 2)):   # a breath of freezing mist that lies along the ground
			var a := randf() * TAU; var v := r * (1.0 + randf())
			alpha.add(x + cos(a) * r * 0.25, y + 0.25, z + sin(a) * r * 0.25, cos(a) * v, 0.3 + randf() * 0.6, sin(a) * v, 0.9 + randf() * 0.5, r * 0.35, r * 0.8, [0.74, 0.88, 1.0], 0.36, null, 0.1, 2.4, 0, randf() * 6, randf() - 0.5, 0.06)
		ring(x, y + 0.1, z, r, [1.2, 2.2, 3.2], 0.5)
	if big: _shake_at(minf(1.0, r * 0.1), x, z)

## batch 47: a burst of sharp tongues, a spike of flame down the barrel's line, and its light on everything near
func muzzle(x: float, y: float, z: float, dx: float, dy: float, dz: float, size := 1.0, col: Array = [5, 3, 1.2]) -> void:
	if _nf: _nf.muzzle(x, y, z, dx, dy, dz, size, col); return
	light(x, y, z, 2.2 + 1.5 * size, col, 0.08, 0.9)
	burst.add(x + dx * 0.22 * size, y + dy * 0.22 * size, z + dz * 0.22 * size, dx * 2, dy * 2, dz * 2, 0.055, 0.75 * size, 1.05 * size, col, 1, col, 0, 0, 0, randf() * TAU, 0)
	rib.add([x, y, z, x + dx * 0.95 * size, y + dy * 0.95 * size, z + dz * 0.95 * size], 0.13 * size, col, 0.05, true, 0)
	for i in 5:
		var sp := 10 + randf() * 12
		spk.add(x, y, z, dx * sp + (randf() - 0.5) * 3, dy * sp + (randf() - 0.5) * 3, dz * sp + (randf() - 0.5) * 3, 0.12, 0.12 * size, 0.04, col, 1, col, 0, 2, 0.04)
	alpha.add(x + dx * 0.4, y + dy * 0.4, z + dz * 0.4, dx * 2, dy * 2 + 0.5, dz * 2, 0.6, 0.3 * size, 1.4 * size, [0.7, 0.68, 0.65], 0.3, null, -0.4, 2, 0, randf() * 6, 0.5)

func hit_spark(x: float, y: float, z: float, col: Array = [4, 2.6, 1.2], n := 5) -> void: sparks(x, y, z, n, 5, col, 0.3, 0.07)

## metal hits: a tight fan of streaking sparks thrown back off the struck plate
func dir_sparks(x: float, y: float, z: float, nx: float, ny: float, nz: float, n: int, speed: float, col: Array, life := 0.3, size := 0.13) -> void:
	if _full(n): _late.append([dir_sparks, [x, y, z, nx, ny, nz, n, speed, col, life, size]]); return
	if _nf: _nf.dir_sparks(x, y, z, nx, ny, nz, n, speed, col, life, size); return
	var c2 := [col[0] * 0.8, col[1] * 0.35, col[2] * 0.1]
	for i in n:
		var rx := nx + (randf() - 0.5) * 1.0; var ry := ny + randf() * 0.7; var rz := nz + (randf() - 0.5) * 1.0
		var l := maxf(1e-6, Vector3(rx, ry, rz).length()); var sp := speed * (0.55 + randf() * 0.8)
		spk.add(x, y, z, rx / l * sp, ry / l * sp, rz / l * sp, life * (0.6 + randf() * 0.6), size, size * 0.3, col, 1, c2, 16, 2.4, 0.09)
	star.add(x, y, z, 0, 0, 0, 0.07, size * 3.4, size * 1.2, col, 0.8, col, 0, 0, 0, randf() * 1.57)

## heavy blows: a compact sumi-ink splatter (a quick blot, flung droplets, a brief stain on the ground)
func ink_splat(x: float, y: float, z: float, dx: float, dz: float, size: float) -> void:
	var c := [0.03, 0.022, 0.04]
	var v := _cam_pos() - Vector3(x, y, z); var vl := maxf(1e-6, v.length())   # lift the blot a little toward the eye
	x += v.x / vl * size * 0.45; y += v.y / vl * size * 0.45; z += v.z / vl * size * 0.45
	ink.add(x, y, z, dx * 0.6, 0.3, dz * 0.6, 0.32, size * 0.6, size * 1.2, c, 0.92, c, 0, 5, 0, randf() * TAU, (randf() - 0.5) * 2)
	for kq in 4 + roundi(size * 2):
		var sp := 3 + randf() * 4 + size
		ink.add(x, y, z, (dx * 0.8 + (randf() - 0.5) * 1.1) * sp, (0.3 + randf() * 0.9) * sp * 0.6, (dz * 0.8 + (randf() - 0.5) * 1.1) * sp, 0.42 + randf() * 0.2, size * (0.1 + randf() * 0.08), size * 0.05, c, 0.95, c, 16, 0.8, 0.04, randf() * TAU)
	var gx := x + dx * size * 0.7; var gz := z + dz * size * 0.7
	if world_built(): ink_flat.add(gx, ground_y(gx, gz) + 0.05, gz, 0, 0, 0, 1.4, size * 0.45, size * 0.75, c, 0.45, c, 0, 0, 0, randf() * TAU, 0, 0)

## the shot whose hit is being dealt (Combat.hit_enemy): its kind, who fired it by hand. "" for blasts, blades and KsShots.strike's plain shots
var shot_kind := ""
var shot_own := false
var shot_loud := true
## what a tower or its barracks shoots, for the shots KsShots.strike lands itself
func _tower_shot(src: Variant, dtype: String) -> String:
	if not (src is Object) or dtype == "melee" or not (src.get("st") is Dictionary): return ""
	var st: Dictionary = src.st
	if st.get("kind") == "units":
		var U: Variant = st.get("units"); var R: Variant = U.get("ranged") if U is Dictionary else null
		return str(R.get("proj", "bullet")) if R is Dictionary else ""
	var fx: Variant = src.get("fx")   # (the captain and the castle's own guns have none)
	return str(fx.get("proj", st.get("proj", "pellet"))) if fx is Dictionary else ""

## one entry point for every direct hit on a foe (replaces the old full-body white flash)
func impact(e: Object, dtype: String, dealt: float, dir: Variant = null, src: Variant = null, opts: Variant = null) -> void:
	var real := Time.get_ticks_msec() / 1000.0
	if real - float(e.fx_t if e is Foe else e.get_meta("fx_t", -9.0)) < 0.07 or dtype == "fire": return
	if e is Foe: e.fx_t = real
	else: e.set_meta("fx_t", real)
	var d: Dictionary = e.def; var sc: float = e.scale; var r: float = float(d.get("rad", 1.0)) * sc
	var dx: float; var dz: float
	if dir is Vector3 or dir is Vector2: dx = -dir.x; dz = -(dir.z if dir is Vector3 else dir.y)
	elif dir is Dictionary: dx = -float(dir.get("x", 0.0)); dz = -float(dir.get("z", 0.0))
	elif src is Object and _gv(src, "x") != null: dx = float(src.x) - e.x; dz = float(src.z) - e.z
	else: dx = randf() - 0.5; dz = randf() - 0.5
	var l := maxf(1e-6, Vector2(dx, dz).length()); dx /= l; dz /= l
	var hx: float = e.x + dx * r * 0.78; var hz: float = e.z + dz * r * 0.78; var hy: float = e.y + float(d.get("center", 0.6)) * sc + (randf() - 0.3) * r * 0.3
	var o: Dictionary = opts if opts is Dictionary else {}
	var at: Variant = o.get("at")   # (a Vector3 from Combat: a big foe's own struck point)
	if at is Array or at is Vector3: hx = at[0]; hy = at[1]; hz = at[2]
	var crit := bool(o.get("crit", false))
	var heavy := (dtype in ["blast", "melee", "pierce", "true"]) and (dealt >= maxf(36.0, e.max_hp * 0.12) or crit or dtype == "blast")
	var sk := "" if not o.has("dir") else shot_kind if shot_kind != "" else _tower_shot(src, dtype)
	if sk != "" and dtype != "magic" and KsHitFx.KIND.has(sk):   # (magic shots land through Combat._hit_look)
		KsHitFx.foe(sk, hx, hy, hz, dx, dz, KsU.gpow(src) if src is Object and src.get("form") else 1.0, shot_own, shot_loud)
	elif dtype == "pierce" or dtype == "melee" or e.plates > 0:
		var n := mini(9, 3 + roundi(sqrt(dealt) * 0.35))
		if spend(n * 0.5): dir_sparks(hx, hy, hz, dx, 0.35, dz, n, 7 + minf(6.0, dealt * 0.04), [4.4, 3.4, 2.0] if e.plates > 0 else [4.0, 2.6, 1.2])
	if heavy and spend(4): ink_splat(hx, hy, hz, dx, dz, clampf(0.5 + r * 0.35 + sqrt(dealt) * 0.01, 0.5, 1.9 if e.boss else 1.15))

func plate_chip(e: Object) -> void:
	if not spend(2): return
	var d: Dictionary = e.def; var c := [0.24, 0.23, 0.22]
	plates.add(e.x, e.y + float(d.get("center", 0.6)), e.z, (randf() - 0.5) * 6, 4 + randf() * 3, (randf() - 0.5) * 6, float(d.get("rad", 1.0)) * 0.35, c, 1.6, 12)
	sparks(e.x, e.y + float(d.get("center", 0.6)), e.z, 6, 6, [4, 3, 1.6], 0.35, 0.07)

func plate_break(e: Object) -> void:
	var d: Dictionary = e.def; var rad := float(d.get("rad", 1.0)); var cy: float = e.y + float(d.get("center", 0.6))
	for i in mini(8, 3 + roundi(rad * 2)):
		var a := randf() * TAU
		plates.add(e.x, cy, e.z, cos(a) * 6, 5 + randf() * 4, sin(a) * 6, rad * 0.4, [0.24, 0.23, 0.22], 2.0, 14)
	sparks(e.x, cy, e.z, 18, 8, [4, 3, 1.6], 0.5, 0.09)
	ring(e.x, e.y + 0.2, e.z, rad * 2, [2.5, 2.2, 1.8], 0.3)

## batch 7: every family lands its blow differently (V6.2 Enemies.blowFx)
func blow(e: Object) -> void:
	if not spend(3): return
	var d: Dictionary = e.def; var rad := float(d.get("rad", 1.0))
	var hx: float = e.x + sin(e.yaw) * rad; var hz: float = e.z + cos(e.yaw) * rad; var gy := ground_y(hx, hz); var hy: float = e.y + float(d.get("center", 1.0))
	var big: bool = str(d.get("size", "M")) in ["L", "XL", "XXL"]
	match BLOW_FX.get(str(d.get("fam", "")), "slam"):
		"slam": ring(hx, gy + 0.15, hz, 1.4 + rad * 1.2, [2.2, 1.6, 1.1], 0.4); smoke(hx, gy + 0.3, hz, 6 if big else 3, 0.8 + rad * 0.4, [0.55, 0.48, 0.4], 0.5, 0.7, 0.6)
		"bite": dir_sparks(hx, hy, hz, sin(e.yaw), 0.4, cos(e.yaw), 10 if big else 6, 6, [4, 1.2, 0.4], 0.3, 0.06)
		"steam": smoke(hx, hy, hz, 7 if big else 4, 1 + rad * 0.5, [0.85, 0.85, 0.9], 0.45, 0.6, 0.5)
		"claw":
			for i in 2: dir_sparks(hx, hy + i * 0.3, hz, sin(e.yaw + (0.6 if i else -0.6)), 0.3, cos(e.yaw + (0.6 if i else -0.6)), 5, 5, [3.6, 2.2, 1], 0.25, 0.05)
		"stomp": ring(hx, gy + 0.15, hz, 2 + rad * 1.4, [2.6, 2, 1.2], 0.45)

## V6.2's doom burst (Enemies.update, doomT runs out)
func doom(e: Object) -> void:
	var d: Dictionary = e.def; var cy: float = e.y + float(d.get("center", 0.6))
	glow(e.x, cy, e.z, 3 + float(d.get("rad", 1.0)), [4, 0.4, 1.6], 0.25)
	sparks(e.x, cy, e.z, 14, 8, [3.4, 0.3, 1.2], 0.45, 0.09)

## Raijin's Drum (Meta): the sky splits onto the strongest foe
func lightning_strike(e: Object) -> void:
	var y := ground_y(e.x, e.z)
	lightning(e.x + 2, y + 34, e.z + 1, e.x, y + 0.5, e.z, [2.4, 3.2, 5.5], 0.5, 0.3, 12)
	glow(e.x, y + 1, e.z, 8, [2, 3, 6], 0.25)

## batch 51: how many foes died in the last moment (real time)
func death_crowd() -> float:
	var t := Time.get_ticks_msec() / 1000.0; var D: Dictionary = C.get("DEATH_CROWD", {"free": 8, "decay": 10})
	_dc.n = maxf(0.0, _dc.n - (t - _dc.t) * float(D.decay)); _dc.t = t; _dc.n += 1
	return _dc.n

## the Siegebreaker's kill (Noah, Jan 2: "throw the parts of enemies in all directions"): the body bursts where it stands, no fall, whatever its size. Its own
## pieces fly out hard to every side (Frac), with gears, plates, the key, oil and a flash. d = the way the blow went. The more at once, the less of the small stuff;
## it is thrown by rip_step, three bodies a frame, so that thirty dying in one step cost no long frame
func rip(e: Object, d: Vector3) -> void:
	e.set_meta("fr_rip", true)
	var df: Dictionary = e.def; var r: float = float(df.get("rad", 1.0)) * e.scale; var x: float = e.x; var z: float = e.z; var cy: float = e.y + float(df.get("center", 0.6)) * e.scale
	var Fr := _sys("Frac"); var crowd := death_crowd(); var lean := crowd > 14.0; var q := clampf(0.7 + r * 0.45, 0.8, 2.2)
	var shown: bool = Fr != null and bool(Fr.get("on")) and Fr.add(e, {"dx": d.x * 4.5, "dz": d.z * 4.5, "pw": 2.1 + randf() * 1.1, "lean": lean, "rip": true})
	if (shown and crowd > 30.0) or _rips.size() > 40: return   # a horde at once: their own pieces fill the air already
	_rips.append([x, cy, z, d, r, q, lean, shown, str(df.get("col", ["#555555"])[0]), e.y])

var _rips: Array = []
func rip_step() -> void:
	for i in mini(3, _rips.size()): _rip_bits.callv(_rips.pop_front())

func _rip_bits(x: float, cy: float, z: float, d: Vector3, r: float, q: float, lean: bool, shown: bool, col: String, ey: float) -> void:
	var cols: Array = [_c3(col), [0.24, 0.23, 0.22]]; var brass := [0.72, 0.56, 0.3]
	var n := (1 if lean else 5) + (0 if shown else 4)
	for i in n:   # torn iron, every way and up
		var a := TAU * (i + randf()) / n; var s := 5.0 + randf() * 9.0
		chunks.add(x, cy, z, cos(a) * s + d.x * 3, 4 + randf() * 9, sin(a) * s + d.z * 3, r * (0.12 + randf() * 0.16), cols[i % 2], 2.2 + randf(), 14)
	for i in (1 if lean else 4):
		var a := randf() * TAU; var s := 4.0 + randf() * 8.0
		gears.add(x, cy, z, cos(a) * s + d.x * 2, 5 + randf() * 8, sin(a) * s + d.z * 2, (0.16 + randf() * 0.2) * q, brass, 2.6, 9)
	if lean:
		if randf() < 0.4: sparks(x, cy, z, 4, 9, [4, 2.5, 1.1], 0.4, 0.07)
		return
	pri += 1
	for i in 2: var a := randf() * TAU; plates.add(x, cy, z, cos(a) * (6 + randf() * 6), 6 + randf() * 6, sin(a) * (6 + randf() * 6), 0.3 * q, cols[0], 2.4, 16)
	keys.add(x, cy + r * 0.4, z, (randf() - 0.5) * 7, 10 + randf() * 4, (randf() - 0.5) * 7, maxf(0.35, r * 0.45), [1.0, 0.72, 0.28], 2.6, 24, 0.45)
	sparks(x, cy, z, roundi(8 * q), 10, [4, 2.3, 0.9], 0.5, 0.09, 0.7); dir_sparks(x, cy, z, d.x, 0.35, d.z, 7, 13, [0.9, 2.6, 3.4], 0.35, 0.09)
	for i in 4:   # a burst of black oil
		var a := randf() * TAU
		alpha.add(x, cy, z, cos(a) * 3.2 * q + d.x * 2, 1.5 + randf() * 2.5, sin(a) * 3.2 * q + d.z * 2, 0.55 + randf() * 0.35, 0.35 * q, 1.25 * q, [0.05, 0.04, 0.036], 0.6, null, 2.5, 2.2, 0, randf() * 6)
	light(x, cy, z, 4 + r * 2, [4, 2.4, 1.0], 0.16, 0.8)
	var g := _sys("Ground")
	if g: g.mark("blood", x, z, 1.1 + r * 0.9, {"life": 12, "tint": [0.012, 0.01, 0.009]})
	pri -= 1
	if r > 1.4: ring(x, ey + 0.15, z, r * 2.2, [2.4, 1.6, 0.8], 0.35); _shake_at(minf(0.9, r * 0.2), x, z)

## the same round on something that stands: iron torn out of it, thrown back and to the sides
func rip_hit(x: float, y: float, z: float, d: Vector3, r: float) -> void:
	if not spend(3): return
	var q := clampf(0.6 + r * 0.35, 0.7, 2.0)
	for i in 4: chunks.add(x, y, z, -d.x * 3 + (randf() - 0.5) * 11, 3 + randf() * 6, -d.z * 3 + (randf() - 0.5) * 11, (0.1 + randf() * 0.12) * q, [0.24, 0.23, 0.22], 2.0, 14)
	for i in 2: gears.add(x, y, z, -d.x * 3 + (randf() - 0.5) * 9, 4 + randf() * 5, -d.z * 3 + (randf() - 0.5) * 9, 0.16 * q, [0.72, 0.56, 0.3], 2.2, 9)
	dir_sparks(x, y, z, -d.x, 0.4, -d.z, 8, 10, [0.9, 2.6, 3.4], 0.35, 0.09); light(x, y, z, 3.5, [0.5, 1.9, 2.9], 0.12, 0.7)

## batch 47: the body itself comes apart (Frac); here is what flies with it: sparks, oil, a puff of soot, the wind-up key
func ram_death(e: Object, src: Variant = null, opts: Variant = null) -> void:
	if opts is Dictionary and opts.get("rip") is Vector3 and not e.boss and not e.heart_boss and e.id != "golden": rip(e, opts.rip); return
	var d: Dictionary = e.def; var sc: float = e.scale; var r: float = float(d.get("rad", 1.0)) * sc; var cy: float = e.y + float(d.get("center", 0.6)) * sc; var big := r > 1.4
	var Fr := _sys("Frac"); var fr_on: bool = Fr != null and bool(Fr.get("on"))
	var dx := 0.0; var dz := 0.0
	if src is Object and _gv(src, "x") != null:
		var ax: float = e.x - float(src.x); var az: float = e.z - float(src.z); var l := maxf(1e-6, Vector2(ax, az).length()); dx = ax / l * 1.5; dz = az / l * 1.5
	var cap := _sys("Captain"); var W = _gv(cap, "blow") if cap else null
	if W is Dictionary and W.get("src") == src: dx = W.get("dx", dx); dz = W.get("dz", dz)
	else: W = null
	# the way it goes down, pushed along by the blow (one nobody sees needs none: Frac.add settles it when it is drawn)
	if fr_on and not KsU.spread: Fr.plan(e, dx, dz)
	var G: Variant = Fr.fall(e, dx, dz) if fr_on else null
	var crowd := death_crowd(); var lean: bool = G == null and not e.boss and r < 1.4 and crowd > float(C.get("DEATH_CROWD", {}).get("free", 8))
	if lean:   # batch 51: one of many at once
		if fr_on: Fr.add(e, {"dx": dx, "dz": dz, "pw": 0.85, "lean": true})
		if spend(2):
			sparks(e.x, cy, e.z, 3, 4, [4, 2.5, 1.1], 0.3, 0.06)
			if randf() < 0.35: smoke(e.x, cy, e.z, 1, 0.4 + r * 0.3, [0.07, 0.05, 0.045], 0.5, 0.7, 1.1)
		if randf() < 0.15: keys.add(e.x, cy + r * 0.4, e.z, (randf() - 0.5) * 2, 5 + r, (randf() - 0.5) * 2, maxf(0.3, r * 0.4), [1.0, 0.72, 0.28], 2.0, 22, 0.4)
		return
	var shown: bool = e.boss or (fr_on and Fr.add(e, {"dx": dx, "dz": dz, "pw": W.get("pw", 1.0) if W else 1.0, "cut": W.get("cut") if W else null}))
	var cols: Array = _cols.get(e.id, [])
	if cols.is_empty():
		for h in d.get("col", ["#555555", "#333333"]): cols.append(_c3(str(h)))
		if cols.size() < 2: cols.append(cols[0] if cols.size() else [0.1, 0.1, 0.1])
		_cols[e.id] = cols
	if G != null and shown:   # a great foe: oil and sparks as the spring lets go, then the fall
		sparks(e.x, cy, e.z, roundi(5 + r * 3), 6, [4, 2.5, 1.1], 0.6, 0.09); smoke(e.x, cy, e.z, 4, r * 0.7, [0.06, 0.04, 0.035], 0.6, 1.4, 1.2)
		if not e.boss and Fr.has_method("fall_fx"):
			var open_fn := func(x: float, z: float) -> void:
				var y := ground_y(x, z)
				keys.add(x, y + 0.8, z, 0, 8, 0, maxf(0.5, r * 0.4), [1.0, 0.72, 0.28], 2.4, 18, 0.45)
				if r > 2: explosion(x, y + 0.8, z, r * 0.9, "fire")
			Fr.fall_fx({"x": e.x, "z": e.z}, G, r, open_fn, Fr.lie(e))
		return
	var n := 0 if shown else roundi(1 + r * 1.2)   # too many at once (or not ready yet): a few plates
	if not spend(2 + n):
		if not shown: sparks(e.x, cy, e.z, 4, 5, [4, 2.5, 1.1], 0.35, 0.08)
		return
	var g := _sys("Ground")
	if r > 0.6 and g: g.mark("blood", e.x, e.z, 0.5 + r * 0.55, {"life": 9, "tint": [0.012, 0.01, 0.009]})   # a stain of oil
	for i in n:
		var a := randf() * TAU; var sp := 2 + randf() * 3
		chunks.add(e.x + (randf() - 0.5) * r, cy, e.z + (randf() - 0.5) * r, cos(a) * sp + dx, 3 + randf() * 4, sin(a) * sp + dz, r * (0.14 + randf() * 0.14), cols[i % 2], 1.6 + randf(), 12)
	dir_sparks(e.x, cy, e.z, dx * 0.25, 1, dz * 0.25, roundi(3 + r * 2.5), 5 + r * 2, [4, 1.6, 0.4], 0.38, 0.07)   # batch 51: one tight, directional spray
	if r > 0.8: sparks(e.x, cy, e.z, roundi(2 + r * 2), 4 + r * 2, [4, 2.5, 1.1], 0.4, 0.08)
	smoke(e.x, cy, e.z, roundi(1 + r * 0.8), 0.5 + r * 0.45, [0.07, 0.05, 0.045], 0.6, 0.9, 1.3)
	if r > 1: light(e.x, cy, e.z, 3 + r * 2.4, [4, 2, 0.7], 0.14, 0.5)
	if big or crowd <= 3 or randf() < 0.5: keys.add(e.x, cy + r * 0.4, e.z, (randf() - 0.5) * 2, 6 + r * 1.2, (randf() - 0.5) * 2, maxf(0.35, r * 0.45), [1.0, 0.72, 0.28], 2.0, 22, 0.45)   # the wind-up key: signature beat
	if big: ring(e.x, e.y + 0.15, e.z, r * 1.8, [2.4, 1.6, 0.8], 0.35); _shake_at(minf(0.9, r * 0.12), e.x, e.z)

# ------------------------------------------------------------------------------------------------------------- floating text
func text(x: float, y: float, z: float, s: String, cls := "", life := 0.9) -> void:
	if texts.size() > 40: return
	var L: Label3D = null
	for n in _text_nodes:
		if not n.visible: L = n; break
	if L == null:
		L = Label3D.new(); L.billboard = BaseMaterial3D.BILLBOARD_ENABLED; L.no_depth_test = true; L.fixed_size = true
		L.pixel_size = 0.0011; L.outline_size = 10; L.outline_modulate = Color(0, 0, 0, 0.75); L.render_priority = 20; L.outline_render_priority = 19
		L.shaded = false; L.double_sided = true
		var ff = load("res://assets/ui/fonts/clockwork_serif_normal_700.woff")
		if ff is Font: L.font = ff
		root.add_child(L); _text_nodes.append(L)
	L.text = s; L.font_size = 34 if cls.begins_with("crit") else 30
	L.modulate = TEXT_COL.get(cls.split(" ")[0], TEXT_COL[""]); L.position = Vector3(x, y, z); L.visible = true
	texts.append({"node": L, "x": x, "y": y, "z": z, "life": life, "max": life})

func update_texts(dt: float) -> void:
	var keep: Array = []
	for t in texts:
		t.life -= dt
		var L: Label3D = t.node
		if t.life <= 0: L.visible = false; continue
		keep.append(t)
		t.y += dt * 1.6
		var kq: float = t.life / t.max; var u := minf(1.0, (1 - kq) * 4)
		var ob := 1.0 + 2.70158 * pow(u - 1.0, 3) + 1.70158 * pow(u - 1.0, 2)   # Ease.outBack
		L.position = Vector3(t.x, t.y, t.z); L.scale = Vector3.ONE * (0.8 + 0.4 * ob); L.modulate.a = minf(1.0, kq * 2.5)
	texts = keep

# ------------------------------------------------------------------------------------------------------------- ambient weather
func update_ambient(dt: float) -> void:
	if not world_built(): return
	var w := _sys("World"); var reg: Dictionary = w.get("region") if w.get("region") is Dictionary else {}
	var kind := str(reg.get("particle", ""))
	if kind == "": return
	_amb_t += dt
	var rate := 70.0 if kind == "snow" else 45.0 if kind == "embers" else 22.0
	var n := floori(_amb_t * rate)
	if n <= 0: return
	_amb_t -= n / rate
	var cp := _cam_pos()
	for i in mini(n, 40):
		var x := cp.x + (randf() - 0.5) * 90; var z := cp.z - 20 + (randf() - 0.5) * 90
		match kind:
			"petals": petal.add(x, 14 + randf() * 8, z, 1.4 + randf(), -1.2, 0.4, 9, 0.16, 0.14, [1.0, 0.62, 0.72], 0.95, null, 0, 0, 0, randf() * 6, 2.5, 0.08)
			"leaves": petal.add(x, 14 + randf() * 8, z, 1.8 + randf(), -1.6, 0.6, 8, 0.22, 0.2, [0.85, 0.22, 0.05] if randf() < 0.5 else [0.95, 0.55, 0.08], 0.95, null, 0, 0, 0, randf() * 6, 3, 0.08)
			"drips": petal.add(x, 12 + randf() * 6, z, 0.4, -5.5, 0.2, 3, 0.05, 0.16, [0.75, 0.9, 0.85], 0.7, null, 0, 0, 0, 0, 0.2, 0.02)
			"dust": petal.add(x, 2 + randf() * 8, z, 1.0 + randf(), -0.3, 0.3, 9, 0.1, 0.1, [0.72, 0.68, 0.6], 0.6, null, 0, 0, 0, randf() * 6, 1.2, 0.05)
			"snow": petal.add(x, 16 + randf() * 8, z, 0.6, -2.0, 0.2, 9, 0.12, 0.12, [1, 1, 1], 0.9, null, 0, 0, 0, 0, 0.5, 0.1)
			"embers": add.add(x, randf() * 3, z, (randf() - 0.5), 1.6 + randf() * 1.5, (randf() - 0.5), 4.5, 0.12, 0.05, [4, 1.3, 0.2], 0.9, [2, 0.3, 0.05], -0.1, 0.2)

# ------------------------------------------------------------------------------------------------------------- Bus "fx" (Captain's arts)
## The Captain port sends its visual extras as Bus "fx"(kind, {x, y, z, r, lv, ...}): drawn here with V6.2's own calls for them.
func _on_bus_fx(kind = null, o = null, _c = null) -> void:
	if not (o is Dictionary): o = {}
	var x := float(o.get("x", 0.0)); var y := float(o.get("y", 0.0)); var z := float(o.get("z", 0.0)); var r := float(o.get("r", 1.0)); var lv := int(o.get("lv", 1))
	match str(kind):
		"ring":
			pri += 1; ring(x, y, z, r, [2.6, 2.0, 1.2], 0.4 + 0.05 * lv); smoke(x, y + 0.2, z, 2 + lv, 0.6 + r * 0.25, [0.55, 0.48, 0.4], 0.45, 0.7, 0.6); pri -= 1
		"slam":
			pri += 1; explosion(x, y, z, r, "blast"); ring(x, y + 0.15, z, r * 1.4, [2.6, 1.8, 0.9], 0.5); pri -= 1
			var g := _sys("Ground")
			if g: g.blast(x, y, z, r, "blast", null)
		"spike":
			pri += 1; dir_sparks(x, y + 0.2, z, 0, 1, 0, 6, 7, [4, 2.2, 0.8], 0.35, 0.08); smoke(x, y + 0.2, z, 2, 0.8, [0.5, 0.45, 0.4], 0.45, 0.8, 1.0); pri -= 1
			var g := _sys("Ground")
			if g: g.mark("crack", x, z, 1.4, {"life": 8})
		"beam":
			var a = o.get("a"); var b = o.get("b")
			if a is Vector3 and b is Vector3: beam(a.x, a.y, a.z, b.x, b.y, b.z, float(o.get("w", 0.08)), o.get("col", [3, 2.2, 1.2]), float(o.get("life", 0.06)))
		"sparks": sparks(x, y, z, int(o.get("n", 8)), float(o.get("speed", 5.0)), o.get("col", [4, 2.6, 1.2]), 0.4, 0.08)
		_:
			if has_method(str(kind)) and o.has("args"): callv(str(kind), o.args)
