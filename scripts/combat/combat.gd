extends Node
## Autoload `Combat`: V6.2 section 15 COMBAT. Projectiles (pooled, drawn as one MultiMesh per kind from
## assets/models/projectiles), ground zones, chains, rays, hooks and the hit logic every tower / the captain's arms use.
## Names follow V6.2 in snake_case. Combat.fire(o) takes V6.2's option keys in snake_case:
##   kind, x,y,z, tx,ty,tz | target, speed, dmg, dtype, src, pierce, homing, splash, splash_frac, fx, st, life, crit, manual,
##   shell, ground, arc, tmin, grav, spread, inherit, land, trail, tracer, spin_v, radius, cluster, is_child, end_blast,
##   line_zap, top_attack, wob, scl, hug, look, dir (Vector3: the barrel's bore), range
## Foes come from the `Enemies` autoload (or a stub in tests: set Combat.E). Ticking: with auto_tick on (default) Combat
## runs itself in _process; the battle loop can turn it off and call update(dt) itself.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Foe := preload("res://scripts/enemies/foe.gd")

const HEADSHOT_K := 2.0
const G_SHELL := 18.0
## his rifles' rounds (manual bullets that go through everything) carry this pierce, and it never runs down (hit_enemy): 50 and more is the towers' great
## bolts, which are levelled out by what they strike and skim over the ground (step, KsShots.step). In a rifle that looked like a bounce (Noah, Dec 31)
const THROUGH := 49
## V6.2 PROJ_GLOW: the glow sprite riding each projectile kind [size, colour] (drawn with FX.imm_add, not for model looks; the balls of KsBall glow by themselves)
const PROJ_GLOW := {"pelota": [0.25, [1.2, 1.1, 0.9]], "bullet": [0.32, [2.6, 1.8, 0.8]],
	"pellet": [0.22, [2.6, 1.5, 0.5]], "talisman": [0.4, [2.2, 0.6, 0.4]], "shard": [0.25, [1.2, 2.6, 3.4]],
	"shardFrost": [0.28, [1.6, 2.8, 3.6]], "shardObs": [0.22, [2.6, 0.3, 0.2]], "shardStar": [0.3, [3.4, 3, 1.4]], "rocket": [0.5, [3, 1.4, 0.4]], "krocket": [1.4, [4, 1.8, 0.5]],
	"bomb": [0.3, [2.4, 1.2, 0.3]], "bigshell": [0.3, [1.5, 0.8, 0.3]]}

class Proj extends RefCounted:
	var kind := ""; var look := ""; var alive := false
	var x := 0.0; var y := 0.0; var z := 0.0; var vx := 0.0; var vy := 0.0; var vz := 0.0
	var tx := 0.0; var ty := 0.0; var tz := 0.0; var T := 0.0
	var src: Object = null; var target: Variant = null
	var dmg := 0.0; var dtype := "pierce"; var speed := 40.0; var pierce := 1; var homing := 0.0
	var splash := 0.0; var splash_frac := 1.0; var fx: Dictionary = {}; var st: Dictionary = {}
	var life := 3.0; var ttl := 0.0; var grav := 0.0; var hs := 1.0
	var hit := {}   # foe -> true
	var shell := false; var ground := false; var crit: Variant = null; var manual := false; var weak := false
	var trail: Variant = null; var tracer: Variant = null; var spin_a := 0.0; var spin_v := 0.0; var trail_t := 0.0
	var radius := 0.25; var cluster: Variant = null; var is_child := false; var end_blast: Variant = null; var line_zap: Variant = null
	var top_attack := false; var dive := 0; var wob := 0.0; var scl := 1.0; var hug := 0.0
	var stuck_t := 0.0; var bounce := 0; var land: Variant = null; var pinned := false
	var tumble := false; var tax := Vector3.UP
	var ao_e: Variant = null; var ao := Vector3.ZERO   # batch 36: its own point on a big foe's hull
	var on_burst: Callable
	var wave: Variant = null; var wave_hit := {}   # batch 50: the .50's torn air (wave_step)

var E: Object = null           # Enemies (autoload or test stub)
var _near_of: Object = null
var _near_fast := false      # E hands over the foes in a radius itself (the real Enemies; test stubs only have for_radius)
var auto_tick := true
var sim_t := 0.0
var projs: Array = []            # KsProj (native/src/ks_proj.h) when the extension is there, else Proj: the same fields
var pool: Array = []
var zones: Array = []
var hooks: Array = []
var bigs: Array = []           # [{e, uid}]
var big_r := 0.0
var _timers: Array = []        # setTimeoutGame: [t, Callable]
var _mm := {}                  # kind -> {mmi, cap}
var _ao := {"e": null, "a": 0.0, "l": 0.0, "h": 0.0}
var _z_t := 0.0; var _z_n := 0
var _layer: Node3D

func _ready() -> void:
	_layer = Node3D.new(); _layer.name = "CombatLayer"; add_child(_layer)
	if E == null: E = KsU.node("Enemies")
	var meta_dir := "res://assets/models/projectiles"
	for f in DirAccess.get_files_at(meta_dir):
		if not (f.ends_with(".glb") or f.ends_with(".scn")): continue
		var k := f.get_basename()
		var cap := 700
		var mt := KsData.model_meta("projectiles", k)
		if mt.has("cap"): cap = int(mt.cap)
		_mm[k] = {"cap": cap, "mmi": null}
	_mm["zapball"] = {"cap": 300, "mmi": null}   # (drawn by KsBall's shader: it has no model)

func _process(delta: float) -> void:
	if auto_tick: update(delta)
	CombatLines.update(delta, _layer)

## a V6.2 setTimeoutGame: runs fn after t seconds of game time
func after(t: float, fn: Callable) -> void: _timers.append([t, fn])

## a burst set off by a kill (a blood bloom, the Vow of Ash's explosion): those kills burst too, so in a 400-foe surge one step set off hundreds and took 200 ms.
## CHAIN of them go off at once, as ever; the rest wait for the next steps, CHAIN_Q at most, and the chain rolls through the crowd
const CHAIN := 5
const CHAIN_Q := 30
var _chain: Array = []; var _chain_n := 0
func chain_burst(fn: Callable) -> void:
	if _chain_n < CHAIN: _chain_n += 1; fn.call()
	elif _chain.size() < CHAIN_Q: _chain.append(fn)

func _chain_step() -> void:
	_chain_n = 0
	if _chain.is_empty(): return
	var go := _chain.slice(0, CHAIN); _chain = _chain.slice(CHAIN); _chain_n = go.size()
	for fn: Callable in go: if fn.is_valid(): fn.call()

func enemies() -> Object:
	if E == null or not is_instance_valid(E): E = KsU.node("Enemies")
	return E

func near(x: float, z: float, r: float) -> Array:
	var en := enemies()
	if en != _near_of: _near_of = en; _near_fast = en != null and en.has_method(&"in_radius")
	if _near_fast: return en.in_radius(x, z, r)
	var out: Array = []
	if en: en.for_radius(x, z, r, func(e): out.append(e))
	return out

func damage(e: Variant, amt: float, dtype: String, src: Variant, opts: Dictionary = {}) -> float:
	var en := enemies()
	if en == null: return 0.0
	# V6.2 tested opts.crit / opts.at for truth: a 0 crit or a null point means none (the Enemies port tests has())
	if opts.has("crit") and not (float(opts.crit) > 0): opts.erase("crit")
	if opts.has("at") and opts.at == null: opts.erase("at")
	return en.damage(e, amt, dtype, src, opts)

func nearest_n(x: float, z: float, r: float, n: int, exclude: Variant, detect: bool) -> Array:
	var en := enemies()
	return en.nearest_n(x, z, r, n, exclude, detect) if en else []

func find(x: float, z: float, r: float, mode: String, opts: Dictionary = {}) -> Variant:
	var en := enemies()
	return en.find(x, z, r, mode, opts) if en else null

func clear() -> void:
	bigs.clear(); big_r = 0.0
	for p in projs: pool.append(p)
	projs.clear(); zones.clear(); hooks.clear(); _timers.clear(); _chain.clear(); _hops.clear(); _gusts.clear()
	CombatLines.clear()
	for k in _mm: if _mm[k].mmi: (_mm[k].mmi as MultiMeshInstance3D).multimesh.visible_instance_count = 0

# ---------- batch 36: big foes are struck all over a hull (a capsule along their heading) ----------
func is_big(e: Variant) -> bool:
	if e is Foe: _hull_foe(e); return (e as Foe)._hbig
	return _is_big(e)

func _is_big(e: Variant) -> bool:
	var sz := KsU.size(e); var sc := KsU.f(e, &"scale", 1.0)
	var under: Variant = KsU.dk(e, "under", null)
	return bool(KsU.g(e, &"boss", false)) or sc > 1.25 or sz == "XL" or sz == "XXL" or sz == "BOSS" or (under is Dictionary and float(under.get("len", 0)) * sc > 3.4)

## {r, z0, z1, y1, ext}: ext = how far it reaches from the foe's middle. Kept on the Foe while nothing it depends on changes
func hull(e: Variant) -> Dictionary:
	if e is Foe: _hull_foe(e); return (e as Foe)._hull
	return _hull_of(e)

func _hull_foe(e: Foe) -> void:
	if e._hsc == e.scale and e._hboss == e.boss and is_same(e._hdef, e.def): return
	e._hsc = e.scale; e._hboss = e.boss; e._hdef = e.def
	e._hull = _hull_of(e); e._hbig = _is_big(e)

func _hull_of(e: Variant) -> Dictionary:
	var df: Variant = KsU.g(e, &"def")
	var H: Variant = df.get("_hull") if df is Dictionary else null
	if H == null:
		var r := maxf(0.3, float(KsU.dk(e, "rad", 0.8)) * 0.62)
		var z0 := -r; var z1 := r; var y1 := maxf(0.8, float(KsU.dk(e, "center", 0.6)) * 2.0)
		var under: Variant = KsU.dk(e, "under", null)
		if under is Dictionary: z0 = float(under.get("z0", z0)); z1 = float(under.get("z1", z1))
		var hl: Variant = KsU.g(e, &"hull_def")   # bosses: their thread may hand over a measured hull {z0, z1, y1, r}
		if hl is Dictionary: r = hl.r; z0 = hl.z0; z1 = hl.z1; y1 = hl.y1
		var k := minf(r * 0.85, (z1 - z0) * 0.45); z0 += k; z1 -= k
		H = {"z0": z0, "z1": z1, "y1": y1, "r": r}
		if df is Dictionary: df["_hull"] = H
	var sc := KsU.f(e, &"scale", 1.0)
	return {"r": H.r * sc, "z0": H.z0 * sc, "z1": H.z1 * sc, "y1": H.y1 * sc, "ext": (maxf(absf(H.z0), absf(H.z1)) + H.r) * sc}

## a point on the hull: a = 0..1 tail to nose, l = -1..1 across, h = 0..1 up
func hull_pt(e: Variant, a: float, l: float, h: float) -> Vector3:
	var H := hull(e); var yw := KsU.f(e, &"yaw"); var sy := sin(yw); var cy := cos(yw)
	var al: float = H.z0 + (H.z1 - H.z0) * a; var la: float = l * H.r
	return Vector3(e.x + sy * al + cy * la, e.y + H.y1 * h, e.z + cy * al - sy * la)

func body_d(e: Variant, x: float, z: float) -> float:
	if not KsU.g(e, &"big", false): return KsU.hyp(e.x - x, e.z - z)
	var H := hull(e); var yw := KsU.f(e, &"yaw"); var sy := sin(yw); var cy := cos(yw)
	var ax: float = e.x + sy * H.z0; var az: float = e.z + cy * H.z0; var vx: float = sy * (H.z1 - H.z0); var vz: float = cy * (H.z1 - H.z0)
	var L2 := vx * vx + vz * vz
	var t := clampf(((x - ax) * vx + (z - az) * vz) / L2, 0, 1) if L2 > 1e-6 else 0.0
	return KsU.hyp(ax + vx * t - x, az + vz * t - z)

## where a shot at this foe should go: its own fresh point on a big one (remembered for the shot's homing), the centre else
func aim_at(e: Variant) -> Vector3:
	if e is Foe and native_on and _nat_shots(): return _ns.aim_at(e)
	if not KsU.g(e, &"big", false): return Vector3(e.x, e.y + KsU.center(e), e.z)
	_ao.e = e; _ao.a = 0.08 + randf() * 0.84; _ao.l = (randf() - 0.5) * 1.1; _ao.h = 0.28 + randf() * 0.56
	return hull_pt(e, _ao.a, _ao.l, _ao.h)

static func seg2(ax: float, az: float, bx: float, bz: float, cx: float, cz: float, dx: float, dz: float) -> Array:
	var p := Geometry3D.get_closest_points_between_segments(Vector3(ax, 0, az), Vector3(bx, 0, bz), Vector3(cx, 0, cz), Vector3(dx, 0, dz))
	return [p[0].x, p[0].z, p[1].x, p[1].z]

## the closest meeting of the segment with a big foe's hull: [] or [px, pz, s]
func hull_hit(e: Variant, x0: float, z0: float, x1: float, z1: float, pad: float) -> Array:
	var H := hull(e); var yw := KsU.f(e, &"yaw"); var sy := sin(yw); var cy := cos(yw)
	var q := seg2(x0, z0, x1, z1, e.x + sy * H.z0, e.z + cy * H.z0, e.x + sy * H.z1, e.z + cy * H.z1)
	var dx: float = q[0] - q[2]; var dz: float = q[1] - q[3]; var rr: float = H.r + pad
	if dx * dx + dz * dz > rr * rr: return []
	var sx := x1 - x0; var sz := z1 - z0; var L2 := sx * sx + sz * sz
	var s := clampf(((q[0] - x0) * sx + (q[1] - z0) * sz) / L2, 0, 1) if L2 > 1e-8 else 0.0
	var l := sqrt(dx * dx + dz * dz); if l == 0: l = 1
	var k := minf(1.0, H.r / l)
	return [q[2] + dx * k, q[3] + dz * k, s]

func track_bigs() -> void:
	var out: Array = []; var br := 0.0
	var en := enemies()
	if en and "list" in en:
		for e in en.list:
			var b: bool
			if e is Foe:
				var fe: Foe = e
				if not fe.alive: continue
				_hull_foe(fe); b = fe._hbig; fe.big = 1 if b else 0
			else:
				if not KsU.alive(e): continue
				b = is_big(e); KsU.s(e, &"big", 1 if b else 0)
			if b:
				out.append(e); var H := hull(e); br = maxf(br, maxf(-H.z0, H.z1) + H.r)
	bigs = out; big_r = br

# ---------- projectile spawn ----------
func new_proj() -> Object: return ClassDB.instantiate(&"KsProj") if ClassDB.class_exists(&"KsProj") else Proj.new()

## a cannon's round without a trail of its own burns its way there (_trail); the rifled great shell turns as it flies
const SHELL_TRAIL := {"shell": "hot_shell", "bigshell": "hot_bigshell", "bomb": "hot_bomb"}

func fire(o: Dictionary) -> Object:
	if o.get("manual", false) and o.get("kind") == "bullet" and int(o.get("pierce", 1)) >= THROUGH: o.pierce = THROUGH
	if o.get("wave") is Dictionary: o.radius = float(o.wave.get("core", 0.25))   # the .50 strikes all that comes this near its line, whichever side
	if o.get("trail") == null and o.get("shell", false) and SHELL_TRAIL.has(o.get("kind")):
		o.trail = SHELL_TRAIL[o.kind]
		if o.kind == "bigshell" and not o.get("spin_v"): o.spin_v = 9.0
	if o.get("trail") is String and (o.trail == "rocket" or o.trail == "smoke") and (o.get("manual", false) or (o.get("src") is Object and o.src.get("possessed"))):
		o.trail = "own_" + o.trail   # what he fires himself: smoke that starts as a fine point (_trail; KsFx draws the plain kinds)
	if native_on and _nat_shots():
		var q: Object = _ns.fire(o)   # null: one of the rarer kinds
		if q: return q
	var p: Object = pool.pop_back() if pool.size() else new_proj()
	p.kind = o.get("kind", "bullet"); p.x = o.x; p.y = o.y; p.z = o.z
	p.src = o.get("src"); p.dmg = o.get("dmg", 0.0); p.dtype = o.get("dtype", "pierce") if o.get("dtype") else "pierce"
	p.speed = o.get("speed", 40.0); p.pierce = int(o.get("pierce", 1) if o.get("pierce") else 1); p.homing = float(o.get("homing", 0) if o.get("homing") else 0)
	p.target = o.get("target"); p.splash = float(o.get("splash", 0) if o.get("splash") else 0); p.splash_frac = o.get("splash_frac", 1.0)
	p.fx = o.get("fx", {}) if o.get("fx") is Dictionary else {}; p.st = o.get("st", {}) if o.get("st") is Dictionary else {}
	p.life = o.get("life", 3.0); p.grav = 0.0; p.hit.clear()
	p.shell = o.get("shell", false); p.ground = o.get("ground", false); p.crit = o.get("crit"); p.manual = o.get("manual", false); p.weak = o.get("weak", false)
	p.trail = o.get("trail"); p.trail_t = 0.0; p.tracer = o.get("tracer"); p.spin_a = 0.0; p.spin_v = o.get("spin_v", 0.0); p.alive = true
	p.radius = o.get("radius", 0.25); p.ttl = 0.0; p.cluster = o.get("cluster"); p.is_child = o.get("is_child", false)
	p.end_blast = o.get("end_blast"); p.line_zap = o.get("line_zap"); p.on_burst = Callable()
	p.wave = null; p.wave_hit.clear()
	if o.get("wave") is Dictionary: p.wave = (o.wave as Dictionary).duplicate(); p.wave.merge({"n": 0, "kills": 0, "run": 0.0, "ring_d": 1.5}, true)
	p.top_attack = o.get("top_attack", false); p.dive = 0; p.wob = o.get("wob", 0.0)
	p.scl = o.get("scl", 1.0); p.hug = o.get("hug", 0.0); p.look = o.get("look", ""); p.pinned = false
	p.stuck_t = 0.0; p.bounce = 0; p.land = null; p.hs = 1.0; p.T = 0.0
	# batch 49: a stone tumbles about an axis of its own
	p.tumble = p.kind == "stone" or p.look == "stone" or p.kind == "boulder"
	if p.tumble:
		var u := randf() * 2 - 1; var a := randf() * TAU; var r := sqrt(1 - u * u)
		p.tax = Vector3(r * cos(a), u, r * sin(a)); p.spin_v = (-1.0 if randf() < 0.5 else 1.0) * (2 + randf() * 3 if p.kind == "boulder" else 16 + randf() * 20); p.spin_a = randf() * TAU
	var tx: Variant = o.get("tx"); var ty: Variant = o.get("ty"); var tz: Variant = o.get("tz")
	# batch 36: a shot at a big foe flies at its own point on the hull
	p.ao_e = null
	if p.target != null and KsU.g(p.target, &"big", false) and not p.manual:
		var e: Variant = p.target
		if _ao.e == e: p.ao = Vector3(_ao.a, _ao.l, _ao.h); _ao.e = null
		else: p.ao = Vector3(0.08 + randf() * 0.84, (randf() - 0.5) * 1.1, 0.28 + randf() * 0.56)
		p.ao_e = e
		if tx == null: var P := hull_pt(e, p.ao.x, p.ao.y, p.ao.z); tx = P.x; ty = P.y; tz = P.z
	if p.target != null and tx == null:
		tx = p.target.x; ty = p.target.y + KsU.center(p.target); tz = p.target.z
	if tx == null: tx = p.x; ty = p.y; tz = p.z + 1
	var D: Variant = o.get("dir")   # batch 44: the barrel's direction: the shot leaves exactly along it
	if p.shell:
		var dx: float = tx - p.x; var dz: float = tz - p.z; var dh := KsU.hyp(dx, dz)
		var T := maxf(o.get("tmin", 0.35), dh / p.speed) * float(o.get("arc", 1.0))
		p.grav = G_SHELL
		p.vx = dx / T; p.vz = dz / T; p.vy = (ty - p.y + 0.5 * G_SHELL * T * T) / T
		if D is Vector3:
			var hl := KsU.hyp(D.x, D.z)
			if hl > 1e-3:
				var d: float = dx * D.x / hl + dz * D.z / hl; var q: float = p.y + d * D.y / hl - ty
				if d > 0.05 and q > 0:
					T = sqrt(2 * q / G_SHELL); var hs := d / T
					p.vx = D.x / hl * hs; p.vz = D.z / hl * hs; p.vy = D.y / hl * hs; tx = p.x + D.x / hl * d; tz = p.z + D.z / hl * d
		p.life = T + 0.5; p.tx = tx; p.ty = ty; p.tz = tz; p.T = T
	elif p.top_attack:
		if D is Vector3: p.vx = D.x * p.speed * 0.9; p.vy = D.y * p.speed * 0.9; p.vz = D.z * p.speed * 0.9
		else: p.vx = (randf() - 0.5) * 3; p.vz = (randf() - 0.5) * 3; p.vy = p.speed * 0.9
		p.tx = tx; p.ty = ty; p.tz = tz; p.life = 6
	elif o.get("grav"):
		# batch 43: thrown things fly a gravity arc solved to come down on the aim point
		var g: float = o.grav; p.grav = g
		var dx: float = tx - p.x; var dz: float = tz - p.z; var dy: float = ty - p.y; var d := KsU.hyp(dx, dz); if d == 0: d = 1e-3
		var v: float = p.speed; var v2: float = v * v; var disc: float = v2 * v2 - g * (g * d * d + 2 * dy * v2)
		var cth: float; var sth: float
		if disc >= 0: var th := atan2(v2 - sqrt(disc), g * d); cth = cos(th); sth = sin(th)
		else: var l := KsU.hyp(d, dy); cth = d / l; sth = dy / l
		p.vx = dx / d * v * cth; p.vz = dz / d * v * cth; p.vy = v * sth
		_spread(p, o)
		p.hs = maxf(KsU.hyp(p.vx, p.vz), 1e-3); p.land = o.get("land"); p.life = o.get("life", 6.0)
	else:
		var dx: float = tx - p.x; var dy: float = ty - p.y; var dz: float = tz - p.z; var l := KsU.hyp3(dx, dy, dz); if l == 0: l = 1
		if D is Vector3: p.vx = D.x * p.speed; p.vy = D.y * p.speed; p.vz = D.z * p.speed
		else: p.vx = dx / l * p.speed; p.vy = dy / l * p.speed; p.vz = dz / l * p.speed
		_spread(p, o)
		p.life = o.get("life", minf(3.0, float(o.get("range", 30.0)) / p.speed + 0.15))
	projs.append(p)
	return p

func _spread(p: Object, o: Dictionary) -> void:
	if o.get("spread"):
		var s: float = o.spread
		p.vx += (randf() - 0.5) * s * p.speed; p.vy += (randf() - 0.5) * s * p.speed * 0.4; p.vz += (randf() - 0.5) * s * p.speed
	if o.get("inherit"): p.vx += o.inherit[0]; p.vz += o.inherit[1]

## lead a moving foe: the aim point after the time of flight
func lead(e: Variant, ox: float, oy: float, oz: float, speed: float) -> Vector3:
	if e is Foe and e.path != null:   # the same sums, read straight from a real foe (every aiming tower, every step)
		var q: Foe = e; var tt := sqrt((q.x - ox) * (q.x - ox) + (q.z - oz) * (q.z - oz)) / speed
		if q.blocker or q.stun_t > 0: tt = 0
		if q.em_t < q.em_d or q.at_wall:   # off the road (thrown, burst out of another, hunting him) or held by the wall: where it really is, not where the road would have it
			var a0 := aim_at(q)
			if Game.swarm and tt > 0.0 and Game.swarm.hunters.has(q): var dr: Vector2 = Game.swarm.drift(q, tt); a0.x += dr.x; a0.z += dr.y   # (a hunter runs: ahead of it)
			return a0
		var ps: GamePath.Out = _path_out()
		q.path.at(q.s + float(q.def.get("speed", 0.0)) * q.spd_mul * q.slow_mul * (2.6 if q.burst_t > 0 else 1.0) * tt * 0.95, q.lane, ps)
		var v := Vector3(ps.x, ps.y, ps.z); var h: float = q.y if q.kite else v.y
		v.y = h + KsU.center(q)
		if q.big: var A := aim_at(q); v.x += A.x - q.x; v.z += A.z - q.z; v.y = h + (A.y - q.y)
		return v
	var d := KsU.hyp(e.x - ox, e.z - oz); var t := d / speed
	if KsU.g(e, &"blocker", false) or KsU.f(e, &"stun_t") > 0: t = 0
	var sp := float(KsU.dk(e, "speed", 0.0)) * KsU.f(e, &"spd_mul", 1.0) * KsU.f(e, &"slow_mul", 1.0) * (2.6 if KsU.f(e, &"burst_t") > 0 else 1.0)
	var out := Vector3(e.x, e.y, e.z)
	var path: Variant = KsU.g(e, &"path")
	if path is Object and path.has_method(&"at"):
		var o: Variant = _path_out()
		path.at(KsU.f(e, &"s") + sp * t * 0.95, KsU.f(e, &"lane"), o)
		out = Vector3(KsU.f(o, &"x", e.x), KsU.f(o, &"y", e.y), KsU.f(o, &"z", e.z))
	elif t > 0:
		var yw := KsU.f(e, &"yaw"); out.x += sin(yw) * sp * t * 0.95; out.z += cos(yw) * sp * t * 0.95
	var y0: float = e.y if KsU.g(e, &"kite", false) else out.y
	out.y = y0 + KsU.center(e)
	if KsU.g(e, &"big", false):
		var P := aim_at(e); out.x += P.x - e.x; out.z += P.z - e.z; out.y = y0 + (P.y - e.y)
	return out

var _po: Variant = null
## GamePath.at writes into a GamePath.Out (Enemies thread); a dictionary for anything else
func _path_out() -> Variant:
	if _po == null:
		var gp: Variant = load("res://scripts/enemies/game_path.gd") if ResourceLoader.exists("res://scripts/enemies/game_path.gd") else null
		_po = gp.Out.new() if gp != null else {}
	return _po

func update(dt: float) -> void:
	_rounds = 0
	sim_t += dt; _dt = dt
	_chain_step(); _hop_step(dt)
	if _gusts.size(): _gust_step()
	if _timers.size():
		var due: Array = []; var keep: Array = []
		for tm in _timers:
			tm[0] -= dt
			if tm[0] <= 0: due.append(tm[1])
			else: keep.append(tm)
		_timers = keep
		for fn in due: if fn.is_valid(): fn.call()
	hand_sweep(dt)
	var ns := _shots_nat()
	if ns != null:
		look()
		var tb: Variant = ns.track(enemies().list, Foe, self)
		if tb == null: track_bigs()
		else: bigs = tb[0]; big_r = tb[1]
		ns.begin(self, KsU.node("World"), E._nat if E._gnat else null, Foe, bigs, big_r)
		ns.run(dt)
	else:
		track_bigs()
		var n := 0; var i := 0
		while i < projs.size():   # (grows as it goes: a bomb's bomblets, a ricochet, a kill's sparks are shot by the shots themselves)
			var p: Object = projs[i]
			if p.alive: step(p, dt)
			if p.alive: projs[n] = p; n += 1
			else: pool.append(p)
			i += 1
		projs.resize(n)
	update_zones(dt)
	update_hooks(dt)
	render()

# ---------- what he aims himself strikes the body he sees ----------
## A shot of a tower's or a soldier's is tested against a post at the foe's middle (step). His own go by the drawn body: a box round it and its head
## (data/foe_bodies.json, scripts/render/foe_bodies.gd). The crosshair asks the same box (sight), so what it marks is what the shot hits.
var _bodies := {}
var _reach := {}   # id -> how far its body reaches from its foot, any way
func body(e: Variant) -> Variant:   # [x0, x1, y0, y1, z0, z1, head x, y, z, r, key x, y, z, r]; neither on a great boss; null: a foe with no model (tests)
	if _bodies.is_empty():
		_bodies = KsU.data().table("foe_bodies").duplicate(); _bodies["golden"] = _bodies["kohitsuji"]   # (the same shape, gilded)
		for id in _bodies:
			var b: Array = _bodies[id]; var r := Vector3(maxf(-b[0], b[1]), maxf(absf(b[2]), b[3]), maxf(-b[4], b[5])).length()
			for i in [6, 10]: if b.size() >= i + 4: r = maxf(r, Vector3(b[i], b[i + 1], b[i + 2]).length() + b[i + 3])
			_reach[id] = r
	return _bodies.get(e.id) if e is Foe else null

## how far along o + d * t (0..1) the line meets the foe's body, pad m fatter: Vector2(in, out), or Vector2(2, 2) if it misses
func body_ray(e: Variant, B: Array, o: Vector3, d: Vector3, pad: float) -> Vector2:
	var k: float = e.scale; var sy := sin(e.yaw); var cy := cos(e.yaw)
	var px: float = o.x - e.x; var pz: float = o.z - e.z
	var p := Vector3(px * cy - pz * sy, o.y - e.y, px * sy + pz * cy); var v := Vector3(d.x * cy - d.z * sy, d.y, d.x * sy + d.z * cy)
	var a := 0.0; var b := 1.0; var hit := true
	for i in 3:
		var lo: float = B[i * 2] * k - pad; var hi: float = B[i * 2 + 1] * k + pad
		if absf(v[i]) < 1e-9:
			if p[i] < lo or p[i] > hi: hit = false; break
			continue
		var t0 := (lo - p[i]) / v[i]; var t1 := (hi - p[i]) / v[i]
		a = maxf(a, minf(t0, t1)); b = minf(b, maxf(t0, t1))
		if a > b: hit = false; break
	var out := Vector2(a, b) if hit else Vector2(2, 2)
	for i in [6, 10]:   # its head and its wind-up key may stand out of the box
		if B.size() < i + 4: break
		var c := Vector3(B[i], B[i + 1], B[i + 2]) * k - p; var r: float = B[i + 3] * k + pad * 0.5; var vv := v.length_squared(); var m := c.dot(v) / vv; var q := r * r - (c - v * m).length_squared()
		if q <= 0: continue
		var h := sqrt(q / vv)
		if m + h < 0 or m - h > 1: continue
		out = Vector2(minf(out.x, maxf(0, m - h)), maxf(out.y if out.x <= 1 else 0.0, minf(1, m + h)))
	return out

## the first foe the line of sight o + d (d a unit) meets between from and to metres: [foe or null, how far: a little inside its body]
func sight(o: Vector3, d: Vector3, from: float, to: float, smoke := true) -> Array:
	var best: Variant = null; var bt := to
	var en := enemies(); if en == null or not ("list" in en): return [null, to]
	var flat := maxf(0.02, KsU.hyp(d.x, d.z)); var t0 := maxf(0.0, from - SIGHT_REACH); var seen := {}
	var stage := 0; var lst: Array = bigs   # the big ones first, then stretch by stretch along the line, nearest first
	while true:
		for e in lst:
			if not (e is Foe) or not e.alive or e.untargetable or (stage > 0 and (e.big or seen.has(e))): continue
			if stage > 0: seen[e] = true
			var B: Variant = body(e)
			var c := Vector3(e.x, e.y, e.z) - o; var t := c.dot(d); var k: float = e.scale
			var reach: float = (float(e.def.rad) * 3.0 + 1.0) * k if B == null else _reach[e.id] * k
			if t < from - reach or t > bt + reach or (c - d * t).length_squared() > reach * reach: continue
			if not smoke and e.smoke and e.reveal_t <= 0 and e.id != "golden": continue
			var a: float; var b: float
			if B == null:
				var r: float = float(e.def.rad) * k * 0.92; c.y += KsU.center(e); t = c.dot(d); var q := r * r - (c - d * t).length_squared()
				if q <= 0: continue
				a = t - sqrt(q); b = t + sqrt(q)
			else:
				var h := body_ray(e, B, o, d * to, 0.08)
				if h.x > 1: continue
				a = h.x * to; b = h.y * to
			if b < from: continue
			a = maxf(a, from) + minf((b - maxf(a, from)) * 0.5, 0.5 * k)   # past the skin, so a shot from the side of the eye still meets the body
			if a < bt: bt = a; best = e
		if t0 >= to + SIGHT_REACH or (stage > 0 and bt < t0 - SIGHT_REACH): break
		var L := minf(SIGHT_STEP / flat, to + SIGHT_REACH - t0); var m := o + d * (t0 + L * 0.5)
		lst = near(m.x, m.z, L * flat * 0.5 + SIGHT_REACH); t0 += L; stage += 1
	return [best, bt]
const SIGHT_REACH := 3.5   # further than any foe that is not one of the bigs reaches from its middle
const SIGHT_STEP := 12.0   # metres of ground looked at in one go

## his shots' next step against the bodies near it, nearest first (before the common step, which skips a foe already struck)
func hand_sweep(dt: float) -> void:
	var mine: Array = []; var box := AABB()
	var ns := _shots_nat()
	for p in (projs if ns == null else ns.manuals()):   # (only his own: hundreds of others may be in the air)
		if not p.manual or not p.alive or p.stuck_t > 0 or p.life <= dt or p.top_attack: continue
		if p.shell and not p.fx.get("rocketBoom", false): continue   # a rocket bursts on what it meets; lobbed shells come down where they were sent
		var o := Vector3(p.x, p.y, p.z); var v := Vector3(p.vx, p.vy - 0.5 * p.grav * dt, p.vz) * dt
		if v.length_squared() < 1e-6: continue
		box = (AABB(o, Vector3.ZERO) if mine.is_empty() else box).expand(o).expand(o + v); mine.append([p, o, v])
	if mine.is_empty(): return
	var big: Array = []; var bp := PackedVector3Array(); var br := PackedFloat32Array()   # the big ones his shots may reach (the others come from the grid)
	for e in bigs:
		if not (e is Foe) or not e.alive or body(e) == null: continue
		var at := Vector3(e.x, e.y, e.z); var r: float = _reach[e.id] * e.scale + 1.25
		if box.grow(r).has_point(at): big.append(e); bp.append(at); br.append(r)
	for S in mine:
		var p: Object = S[0]; var o: Vector3 = S[1]; var v: Vector3 = S[2]; var L := v.length(); var u := v / L; var pr_: float = p.radius
		var met: Array = []; var lst := near(o.x + v.x * 0.5, o.z + v.z * 0.5, L * 0.5 + 2.75 + pr_)
		for j in lst.size(): if lst[j].big: lst[j] = null
		for j in bp.size():
			var c := bp[j] - o
			if (c - u * clampf(c.dot(u), 0.0, L)).length_squared() <= br[j] * br[j]: lst.append(big[j])
		for e in lst:
			if not (e is Foe) or not e.alive or e.untargetable or p.hit.has(e): continue
			var B: Variant = body(e)
			if B == null: continue
			var c := Vector3(e.x, e.y, e.z) - o; var rr: float = _reach[e.id] * e.scale + pr_
			if (c - u * clampf(c.dot(u), 0.0, L)).length_squared() > rr * rr: continue
			var h := body_ray(e, B, o, v, pr_)
			if h.x <= 1: met.append([h.x, e])
		if met.is_empty(): continue
		var stop := 1.0; var gy := KsU.ground_y(o.x + v.x, o.z + v.z)
		if o.y + v.y < gy - 0.1:   # the step ends in the ground: only as far as that
			var d0 := o.y - KsU.ground_y(o.x, o.z); stop = clampf(d0 / maxf(1e-6, d0 - (o.y + v.y - gy)), 0.0, 1.0) if d0 > 0 else 0.0
		if stop <= 0.0 or _rock_hit(o.x + v.x * stop, o.y + v.y * stop, o.z + v.z * stop): continue
		if met.size() > 1: met.sort_custom(func(a, b): return a[0] < b[0])
		var struck := 0
		for m in met:
			if m[0] > stop: break
			if p.wave != null:
				struck += 1
				if p.dmg <= 0.0: p.hit[m[1]] = true; continue   # (a friend's round, drawn here: KsMateShow)
				if struck > BLOWS:   # a packed horde: the rest of this stretch takes the round over the next steps (_gust_step), as hard
					p.hit[m[1]] = true; _gusts.append([m[1], p.dmg, Vector2(u.x, u.z).normalized(), 1.0, 1.2, p.wave, p.src, true]); continue
			var q: Vector3 = o + v * m[0]
			if p.shell: detonate(p, q.x, q.y, q.z); p.alive = false; break
			if pr_ > 0.6: q = _graze(m[1], o, v, q)
			p.x = o.x + v.x; p.y = o.y + v.y; p.z = o.z + v.z   # (head_hit looks back along the stretch just flown)
			hit_enemy(p, m[1], q.x, q.y, q.z)
			if not p.alive: break
			p.x = o.x; p.y = o.y; p.z = o.z

## where a wide round (the .50) marks a foe: where its line goes through the body, or else on the side of the body nearest to the line
func _graze(e: Variant, o: Vector3, v: Vector3, q: Vector3) -> Vector3:
	var h := body_ray(e, body(e), o, v, 0.1)
	if h.x <= 1: return o + v * h.x
	var c := Vector3(e.x, e.y + KsU.center(e), e.z); var n := o + v * clampf((c - o).dot(v) / v.length_squared(), 0.0, 1.0)
	return c + (n - c).limit_length(KsU.rad(e) * 0.8) if n.distance_squared_to(c) < q.distance_squared_to(c) + 4.0 else q

## the C++ step (native/src/ks_shots.cpp, KsShots) when the extension is there and Enemies is the real one. native_on off: GDScript
var native_on := true
var _ns: Object = null
var _ns_tried := false
func _shots_nat() -> Object:
	if not native_on: return null
	var en := enemies()
	if en == null or not ("_gnat" in en) or not ("list" in en): return null
	return _nat_shots()

func _nat_shots() -> Object:
	if not _ns_tried:
		_ns_tried = true
		if ClassDB.class_exists(&"KsShots"): _ns = ClassDB.instantiate(&"KsShots"); _ns.setup(self, projs, pool, _ao); _ns.look(null, null, Foe, null)
	return _ns

## KsShots' world, foe grid and effects for this step: the towers and the barracks fire before update(). null: GDScript does the shots
func look() -> Object:
	var ns := _shots_nat()
	if ns != null:
		var F := KsU.node("FX")
		ns.look(KsU.node("World"), E._nat if E._gnat else null, Foe, F.get("_nf") if F else null)
		var TW := KsU.node("Towers"); var ok := native_hits and TW != null and "share_pool" in TW
		if ok:
			if _tower_gd == null: _tower_gd = load("res://scripts/towers/tower.gd")
			var K: PackedFloat64Array = _tower_gd.xp_shares()
			ns.hits(enemies(), TW, _tower_gd, Time.get_ticks_msec() / 1000.0, K[0], K[1], K[2])
			E._hurt = ns
		else:
			if "_hurt" in E: E._hurt = null
			ns.hits(null, null, null, 0.0, 1.0, 1.0, 1.0)
	return ns
var native_hits := true
var _tower_gd: Variant = null

## KsShots.draw's question, once a kind: [is there a model, its MultiMesh, most of them, glow size, glow colour]
func _model_info(k: String, is_look: bool) -> Array:
	var M := _mesh_for(k); var G: Array = PROJ_GLOW.get(k, [0.0, [0, 0, 0]]) if not is_look else [0.0, [0, 0, 0]]
	return [not M.is_empty(), (M.mmi as MultiMeshInstance3D).multimesh.get_rid() if not M.is_empty() else RID(), int(M.get("cap", 0)), float(G[0]), G[1]]

func step(p: Object, dt: float) -> void:
	if p.stuck_t > 0:
		p.stuck_t -= dt
		if p.stuck_t <= 0: p.alive = false
		return
	p.life -= dt; p.ttl += dt
	if p.life <= 0:
		if p.shell: detonate(p, p.x, maxf(p.y, KsU.ground_y(p.x, p.z)), p.z)
		elif p.end_blast: end_blast(p)
		p.alive = false; return
	if p.homing > 0 and not p.shell: _home(p, dt)
	if p.top_attack and not p.dive:
		p.vy -= 4 * dt
		if p.ttl > 0.55: p.dive = 1; p.homing = maxf(p.homing, 6); p.speed *= 1.4
	var ox: float = p.x; var oy: float = p.y; var oz: float = p.z
	if p.grav > 0: p.y += p.vy * dt - 0.5 * p.grav * dt * dt; p.vy -= p.grav * dt
	else: p.y += p.vy * dt
	p.x += p.vx * dt; p.z += p.vz * dt
	if p.wob:
		var w := cos(p.ttl * 17 + p.wob) * 2.2 * maxf(0, 1 - p.ttl / (p.T if p.T > 0 else 1.0)) * dt; var l := maxf(1e-6, KsU.hyp(p.vx, p.vz))
		p.x += -p.vz / l * w; p.z += p.vx / l * w; p.y += sin(p.ttl * 13 + p.wob) * 0.8 * dt
	p.spin_a += p.spin_v * dt
	if p.wave != null: wave_step(p, ox, oy, oz)   # batch 50: the .50's torn air
	if p.hug: p.y = KsU.ground_y(p.x, p.z) + p.hug
	# batch 42 (#11): the captain's (and automaton's) shots stop at rocks: a shell bursts there, anything else breaks on the stone
	if p.manual and p.ttl > 0.03 and _rock_step(p, ox, oy, oz): return
	if p.trail:
		p.trail_t -= dt
		if p.trail_t <= 0: p.trail_t = 0.03; _trail(p)
	if p.tracer: _tracer(p, ox, oy, oz)
	if p.shell:
		# batch 41: a shell bursts wherever it meets the ground (after its first 0.12 s), where its path crossed the surface
		var gy := KsU.ground_y(p.x, p.z)
		if p.y <= gy + 0.05 and (p.vy < 0 or p.ttl > 0.12):
			var d0: float = oy - KsU.ground_y(ox, oz); var d1: float = p.y - gy
			var f := clampf(d0 / maxf(1e-6, d0 - d1), 0, 1) if d0 > 0 else 1.0
			var hx := lerpf(ox, p.x, f); var hz := lerpf(oz, p.z, f)
			detonate(p, hx, KsU.ground_y(hx, hz), hz); p.alive = false
		return
	# batch 43: a fast shot also looks at the middle of its step (a ridge between two steps)
	if p.ttl > 0.05 and (p.x - ox) ** 2 + (p.y - oy) ** 2 + (p.z - oz) ** 2 > 2.25:
		var mx0: float = (ox + p.x) * 0.5; var my0: float = (oy + p.y) * 0.5; var mz0: float = (oz + p.z) * 0.5
		if my0 < KsU.ground_y(mx0, mz0) - 0.1 and p.y >= KsU.ground_y(p.x, p.z) - 0.1: p.x = mx0; p.y = my0; p.z = mz0
	# batch 47: the step stops where its path meets the ground, the foes on the way are tested, then the field
	var in_earth := false
	if p.ttl > 0.05 or p.y < oy:
		var g1 := KsU.ground_y(p.x, p.z)
		if p.y < g1 - 0.1 and (p.ttl > 0.05 or oy > KsU.ground_y(ox, oz) + 0.5):
			if p.pierce >= 50: p.y = g1 + 0.6; p.vy = maxf(0, p.vy)   # batch 37: a through-everything round skims on
			else:
				in_earth = true
				var d0: float = oy - KsU.ground_y(ox, oz); var d1: float = p.y - g1
				var f := clampf(d0 / maxf(1e-6, d0 - d1), 0, 1) if d0 > 0 else 1.0
				p.x = lerpf(ox, p.x, f); p.y = lerpf(oy, p.y, f); p.z = lerpf(oz, p.z, f)
	# swept collision with foes (segment o..p)
	var sx: float = p.x - ox; var sz: float = p.z - oz; var sy: float = p.y - oy; var seg_l := KsU.hyp(sx, sz)
	for e in near((ox + p.x) / 2, (oz + p.z) / 2, seg_l / 2 + 1.2):
		if not p.alive: break
		if e.untargetable or e.big or p.hit.has(e): continue
		var ex: float = e.x - ox; var ez: float = e.z - oz
		var t := clampf((ex * sx + ez * sz) / (seg_l * seg_l), 0, 1) if seg_l > 1e-6 else 0.0
		var cx: float = ox + sx * t; var cz: float = oz + sz * t; var cy: float = oy + sy * t
		var r: float = KsU.rad(e) * 0.62 + p.radius
		var dx: float = e.x - cx; var dz: float = e.z - cz
		if dx * dx + dz * dz > r * r: continue
		if cy < e.y - 0.2 or cy > e.y + float(KsU.dk(e, "center", 0.6)) * 2 + 0.6: continue
		if KsU.g(e, &"smoke", false) and KsU.f(e, &"reveal_t") <= 0 and not p.st.get("detect", false) and not p.manual: continue
		hit_enemy(p, e, cx, cy, cz)
	if p.alive and bigs.size():
		var mx: float = (ox + p.x) / 2; var mz: float = (oz + p.z) / 2; var reach: float = KsU.hyp(p.x - ox, p.z - oz) / 2 + p.radius + 0.01
		var far2: float = (reach + big_r) * (reach + big_r)   # big_r = the largest hull reach (track_bigs): most bigs are rejected before hull()
		for e in bigs:
			if not e.alive or e.untargetable: continue
			var bx: float = e.x - mx; var bz: float = e.z - mz
			if bx * bx + bz * bz > far2: continue
			if not _big_try(p, e, bx, bz, reach, ox, oy, oz, sy): break
	if in_earth and p.alive: in_ground(p, ox, oy, oz)

## the step's rarer parts, shared with the C++ step (native/src/ks_shots.cpp calls these)
func _home(p: Object, dt: float) -> void:
	var t: Variant = p.target
	if not KsU.alive(t): t = find(p.x, p.z, 10, "close", {"detect": true, "exclude": p.hit}); p.target = t
	if t != null and (not p.top_attack or p.dive):
		var h := Vector3(t.x, t.y + KsU.center(t), t.z)
		if KsU.g(t, &"big", false):
			if p.ao_e != t: p.ao_e = t; p.ao = Vector3(0.08 + randf() * 0.84, (randf() - 0.5) * 1.1, 0.28 + randf() * 0.56)
			h = hull_pt(t, p.ao.x, p.ao.y, p.ao.z)
		var k := minf(1.0, p.homing * dt)
		if p.grav > 0:
			var ddx: float = h.x - p.x; var ddz: float = h.z - p.z; var dd := maxf(1e-3, KsU.hyp(ddx, ddz)); var T := maxf(0.06, dd / p.hs)
			p.vx = lerpf(p.vx, ddx / dd * p.hs, k); p.vz = lerpf(p.vz, ddz / dd * p.hs, k); p.vy = lerpf(p.vy, (h.y - p.y) / T + 0.5 * p.grav * T, k)
		else:
			var d: Vector3 = Vector3(h.x - p.x, h.y - p.y, h.z - p.z).normalized() * p.speed
			var v: Vector3 = Vector3(lerpf(p.vx, d.x, k), lerpf(p.vy, d.y, k), lerpf(p.vz, d.z, k)).normalized() * p.speed
			p.vx = v.x; p.vy = v.y; p.vz = v.z

# batch 42 (#11): the captain's (and automaton's) shots stop at rocks: a shell bursts there, anything else breaks on the stone
func _rock_step(p: Object, ox: float, oy: float, oz: float) -> bool:
	if not _rock_hit(p.x, p.y, p.z): return false
	if p.shell or p.end_blast or p.splash > 2:
		if p.shell: detonate(p, p.x, p.y, p.z)
		elif p.end_blast: end_blast(p)
	else:
		KsHitFx.rock(p.kind, ox, oy, oz, true)
		if p.wave != null: rail_burst(p, ox, oy, oz); KsU.fx(&"rip_hit", [ox, oy, oz, -Vector3(p.vx, p.vy, p.vz).normalized(), 2.0])
	p.alive = false
	return true

func _tracer(p: Object, ox: float, oy: float, oz: float) -> void:
	var F := KsU.node("FX")
	if F == null: return
	var off: float = F.now - sim_t   # the steps' own times on FX's clock, exactly a step apart, so the pieces' ends meet in one smooth tail
	if F.now != _tr_now:   # (looked at once a frame: at x3 several steps fall in one)
		_tr_now = F.now
		if absf(off - _tr_off) > maxf(0.04, _dt * 1.5): _tr_off = off
	var a := Vector3(ox, oy, oz); var b := Vector3(p.x, p.y, p.z)
	F.rib.trail(a, b, 0.06 if p.kind == "bullet" or p.kind == "pellet" else 0.045, p.tracer, 0.11, _dt, maxf(0.0, p.ttl - _dt) * p.speed, _tr_off - off)
var _tr_off := 0.0; var _tr_now := -1.0; var _dt := 1.0 / 60

## one big foe near the step (already within reach + big_r): its hull, then the hit. false once the shot is spent
func _big_try(p: Object, e: Variant, bx: float, bz: float, reach: float, ox: float, oy: float, oz: float, sy: float) -> bool:
	var H := hull(e); var lim: float = reach + H.ext
	if bx * bx + bz * bz > lim * lim: return true   # too far to touch any part of its hull
	if p.hit.has(e): return true
	if e.smoke and e.reveal_t <= 0 and not p.st.get("detect", false) and not p.manual: return true
	var q := hull_hit(e, ox, oz, p.x, p.z, p.radius)
	if q.is_empty(): return true
	var cy: float = oy + sy * q[2]
	if cy < e.y - 0.3 or cy > e.y + H.y1 + 0.5: return true
	hit_enemy(p, e, q[0], cy, q[1])
	return p.alive

## World.rockHit: a point inside one of the map's rocks ([x, z, radius, top])
func _rock_hit(x: float, y: float, z: float) -> bool:
	var W := KsU.node("World")
	if W == null or not (W.get("rock_solids") is Array): return false
	for r in W.rock_solids:
		var dx: float = x - r[0]; var dz: float = z - r[1]
		if dx * dx + dz * dz < r[2] * r[2] and y < float(r[3]): return true
	return false

## s flown since this shot's last puff (its own table: the native shots have no field for it)
var _puff_at := {}
func _since_puff(p: Object) -> float:
	var i := p.get_instance_id(); var last: float = _puff_at.get(i, 0.0); _puff_at[i] = p.ttl
	return p.ttl - last if last <= p.ttl else p.ttl   # (a shot out of the pool starts anew)

## V6.2's projectile trails (every 0.03 s)
func _trail(p: Object) -> void:
	var F: Variant = KsU.node("FX")
	if F == null: return
	var own: bool = p.manual and F.get("pri") != null
	if own: F.pri += 1   # (what he fires himself: thinned out for speed, its smoke had holes)
	match str(p.trail):
		"fire":
			var sz: float = 0.5 * p.scl
			F.lick(p.x, p.y - sz * 0.3, p.z, sz, 0.22 + randf() * 0.1, 1, -p.vx * 0.15, -0.6, -p.vz * 0.15)
			if randf() < 0.5: F.lick(p.x, p.y - sz * 0.3, p.z, sz * 0.7, 0.3, 0.8, -p.vx * 0.3, -0.6, -p.vz * 0.3)
		"own_rocket", "own_smoke":
			var rk: bool = p.trail == "own_rocket"; var far: float = p.ttl * p.speed; var gone := _since_puff(p)
			var n := clampi(ceili(gone * p.speed / 0.3), 1, 8)   # puffs all along the way since the last turn: one line, without gaps
			if rk: F.add.add(p.x, p.y, p.z, 0, 0, 0, 0.18, 0.35, 0.05, [4, 1.6, 0.4], 0.9)
			for q in n:
				var b := gone * q / n; var g := 0.15 + 0.85 * smoothstep(0.0, 9.0, far - b * p.speed)
				F.alpha.add(p.x - p.vx * b, p.y - p.vy * b, p.z - p.vz * b, 0, 0.35, 0, (0.75 if rk else 0.85) * (0.4 + 0.6 * g), 0.18 * g, 0.62 * g, [0.55, 0.53, 0.5], 0.4, null, 0, 1, 0, randf() * 6, 1)
		"hot_shell", "hot_bigshell", "hot_bomb": _shell_trail(F, p)
		"smoke": F.alpha.add(p.x, p.y, p.z, 0, 0.4, 0, 0.8, 0.15, 0.6, [0.5, 0.48, 0.46], 0.35, null, 0, 1, 0, randf() * 6, 1)
		"krocket":
			var l := maxf(1e-6, KsU.hyp3(p.vx, p.vy, p.vz)); var bx: float = p.x - p.vx / l * 1.3; var by: float = p.y - p.vy / l * 1.3; var bz: float = p.z - p.vz / l * 1.3
			F.add.add(bx, by, bz, -p.vx * 0.08, -p.vy * 0.08, -p.vz * 0.08, 0.16, 0.9, 0.2, [5, 2.2, 0.5], 1)
			F.add.add(bx, by, bz, 0, 0, 0, 0.1, 0.5, 0.1, [6, 5, 3], 1)
			var gone := _since_puff(p)
			var n := clampi(ceili(gone * l / (0.5 if p.ttl < 0.2 else 0.8)), 1, 6)   # the smoke grows out of a fine point where it was fired, and that end is gone first
			for q in n:
				var b := gone * q / n; var g := 0.15 + 0.85 * smoothstep(0.0, 0.2, p.ttl - b)
				F.alpha.add(bx - p.vx * b, by - p.vy * b, bz - p.vz * b, (randf() - 0.5) * 0.8 * g, 0.5, (randf() - 0.5) * 0.8 * g, 0.7 + 0.9 * g, 0.5 * g, 1.9 * g, [0.62, 0.6, 0.58], 0.42, null, 0, 1, 0, randf() * 6, 1)
		"rocket":
			F.add.add(p.x, p.y, p.z, 0, 0, 0, 0.18, 0.35, 0.05, [4, 1.6, 0.4], 0.9)
			F.alpha.add(p.x, p.y, p.z, 0, 0.3, 0, 0.7, 0.12, 0.5, [0.55, 0.53, 0.5], 0.3, null, 0, 1, 0, randf() * 6, 1)
		"spirit": F.add.add(p.x, p.y, p.z, 0, 0, 0, 0.3, 0.3, 0.05, [0.5, 1.8, 1.5], 0.7)
		"paper": F.add.add(p.x, p.y, p.z, 0, 0, 0, 0.25, 0.18, 0.04, [2, 0.5, 0.3], 0.6)
		"void": F.add.add(p.x, p.y, p.z, (randf() - 0.5) * 0.6, (randf() - 0.5) * 0.6, (randf() - 0.5) * 0.6, 0.35, 0.34, 0.04, [1.6, 0.35, 3], 0.7)
		"blood": F.add.add(p.x, p.y, p.z, 0, -1.2, 0, 0.4, 0.16, 0.04, [3, 0.12, 0.15], 0.8)
		"zap": F.add.add(p.x, p.y, p.z, 0, 0, 0, 0.2, 0.25, 0.05, [1, 2, 4], 0.8)
	if own: F.pri -= 1

## what a cannon's round leaves in the air: smoke still lit by the fire where it is born, embers falling out of it.
## All of it begins as a fine point at the mouth, and that end is gone first. (The fire on the shell itself is part of its mesh: shell_fire.gdshader.)
const _HOT_SMOKE := [2.6, 0.85, 0.16]; const _COLD_SMOKE := [0.3, 0.285, 0.27]; const _EMBER := [5.0, 2.4, 0.6]; const _EMBER_END := [2.4, 0.5, 0.08]
func _shell_trail(F: Object, p: Object) -> void:
	var gone := _since_puff(p); var at := Vector3(p.x, p.y, p.z); var v := Vector3(p.vx, p.vy, p.vz); var sp := maxf(1e-3, v.length()); var far: float = p.ttl * sp
	var own: bool = p.manual or (p.src != null and p.src.get("possessed") == true)
	var d2 := at.distance_squared_to(F._cam_pos())
	if not own and (d2 > 8100.0 or not F.spend(1.0)): return
	var big: float = p.scl * (1.0 if p.trail == "hot_bigshell" else 0.72)
	if p.kind == "bomb": at += Basis.looking_at(-v / sp, Vector3.UP if absf(v.y) < 0.99 * sp else Vector3.RIGHT) * Vector3(-sin(p.spin_a), cos(p.spin_a), 0) * 0.47 * p.scl   # (from its fuse: a corkscrew)
	else: at -= v / sp * 0.3 * p.scl
	if own: F.pri += 1
	var n := clampi(ceili(gone * sp / (0.26 * big)), 1, 6) if own else 2 if d2 < 1600.0 else 1   # (a surge has thirty in the air: fewer, larger puffs)
	if not own: big *= 1.25
	for q in n:
		var b := gone * (q + randf() * 0.5) / n; var g := 0.12 + 0.88 * smoothstep(0.0, 4.5, far - b * sp); var o := at - v * b
		F.alpha.add(o.x, o.y, o.z, v.x * 0.05 + (randf() - 0.5) * 0.5 * g, 0.35 + randf() * 0.3, v.z * 0.05 + (randf() - 0.5) * 0.5 * g, (0.45 + 0.6 * g) * (0.8 + 0.35 * randf()), 0.42 * g * big, (0.85 + 0.35 * randf()) * g * big, _HOT_SMOKE, 0.62, _COLD_SMOKE, 0, 1, 0, randf() * 6, 1)
	if own or (d2 < 1600.0 and randf() < 0.5):
		var e := v * 0.45 + Vector3(randf() - 0.5, randf() - 0.3, randf() - 0.5) * 4.0
		F.spk.add(at.x, at.y, at.z, e.x, e.y, e.z, 0.35 + randf() * 0.35, 0.09 * big, 0.03, _EMBER, 1, _EMBER_END, 9.0, 1.4, 0.04)
	if own: F.pri -= 1

## V6.2 `src && src.form ? Ground.pow(src) : d`
func _gp(src: Variant, d: float) -> float:
	return KsU.gpow(src) if src is Object and src.get("form") else d

## batch 47: a shot that met no foe meets the field (knives / arrows stick, stones skip once, the rest burst or mark it)
func in_ground(p: Object, ox: float, oy: float, oz: float) -> void:
	if p.grav > 0 and not p.shell and not p.hug:
		var d0 := oy - KsU.ground_y(ox, oz); var d1: float = p.y - KsU.ground_y(p.x, p.z)
		var f := clampf(d0 / maxf(1e-6, d0 - d1), 0, 1) if d0 > 0 else 1.0
		var hx := lerpf(ox, p.x, f); var hz := lerpf(oz, p.z, f); var hy := KsU.ground_y(hx, hz)
		if p.splash: splash(p, hx, hy, hz, null)
		if p.land == "skip" and p.bounce < 1 and p.vy < -3:
			p.bounce += 1; p.x = hx; p.z = hz; p.y = hy + 0.06; p.vy = -p.vy * 0.3; p.vx *= 0.55; p.vz *= 0.55; p.dmg *= 0.5; p.life = minf(p.life, 1.5)
			if KsU.spend(1): KsU.fx(&"smoke", [hx, hy + 0.1, hz, 2, 0.35, [0.62, 0.56, 0.48], 0.45, 0.5, 0.5])
			return
		if p.land == "stick":
			var sp := maxf(1e-3, KsU.hyp3(p.vx, p.vy, p.vz)); var sink: float = 0.16 * p.scl
			p.x = hx + p.vx / sp * sink; p.y = hy + p.vy / sp * sink; p.z = hz + p.vz / sp * sink; p.stuck_t = 1.8; p.spin_v = 0; p.tracer = null; p.trail = null
			KsHitFx.earth(p.kind, hx, hy, hz, 1.0, p.manual, Vector3(p.vx, p.vy, p.vz))
			return
		if not p.splash: KsU.call_sys("Ground", &"shot", [p, hx, hz])
		p.alive = false; return
	if p.splash: splash(p, p.x, p.y, p.z, null)
	elif p.wave != null: rail_burst(p, p.x, p.y, p.z); KsU.call_sys("Ground", &"rail", [p.x, p.z, Vector3(p.vx, p.vy, p.vz)])
	else: KsU.call_sys("Ground", &"shot", [p, p.x, p.z])
	p.alive = false

func crit_roll(crit: Variant) -> float:
	return float(crit[1]) if crit is Array and randf() < float(crit[0]) else 0.0

## batch 38: headshots (his own aimed shots, x2). The head sphere comes from the Enemies side (head_pos(e) -> Vector4 x,y,z,r)
func head_hit(e: Variant, p: Object) -> bool:
	var en := enemies()
	if en == null or not en.has_method(&"head_pos"): return false
	var H: Variant = en.head_pos(e)
	if not (H is Vector4): return false
	var vl := maxf(1e-6, KsU.hyp3(p.vx, p.vy, p.vz)); var u := Vector3(p.vx, p.vy, p.vz) / vl
	var d := Vector3(H.x - p.x, H.y - p.y, H.z - p.z); var t := d.dot(u)
	if t < -(vl * 0.07 + H.w + 1.5) or t > H.w + 0.6: return false
	var r: Variant = H.w * 1.1 + minf(p.radius, 0.25) * 0.5   # (the .50 is wide, a headshot is not)
	return (d - u * t).length_squared() <= r * r

## batch 50 (the captain's Siegebreaker .50, o.wave = {r, core, k, fl, max, br, bk}): the air the round drags tears into every foe
## within r of its line (once each, at most max a shot): k of the round's damage at the line (x0.4 at the edge), thrown aside fl m. Who dies of it is ripped
## apart (FX.rip). Where the round meets the ground or a rock it bursts: br m wide, bk of its damage (rail_burst)
func wave_step(p: Object, ox: float, oy: float, oz: float) -> void:
	var W: Dictionary = p.wave; var sx: float = p.x - ox; var sz: float = p.z - oz; var py: float = p.y
	var g1 := py - KsU.ground_y(p.x, p.z)
	if g1 < 0.0:   # this step ends in the ground: the air is torn only as far as that
		var g0 := oy - KsU.ground_y(ox, oz); var f := clampf(g0 / maxf(1e-6, g0 - g1), 0.0, 1.0); sx *= f; sz *= f; py = lerpf(oy, py, f)
	var L := KsU.hyp(sx, sz)
	if L < 1e-4: return
	var ux: float = sx / L; var uz: float = sz / L; var R := float(W.r)
	W.run += L; W.ring_d -= L
	if W.ring_d <= 0 and W.run < 200:
		W.ring_d = 5.5 if W.run < 60 else 16.0; var k := 1.4 / maxf(1.0, p.speed)
		KsU.fx(&"beam_ring", [p.x, p.y, p.z, p.x + p.vx * k, p.y + p.vy * k, p.z + p.vz * k, 0.24, [0.3, 1.5, 2.0], {"speed": 3.2, "grow": 5, "w": 0.026}])
	var F := KsU.node("FX")
	if F and W.run < 160.0: F.wisps.add(Vector3(ox, oy, oz), Vector3(ox + sx, py, oz + sz), 0.16, maxf(1.0, p.speed), 1.5, [0.62, 0.8, 0.88], 0.5, F.now)   # its wake hangs in the air
	if W.n >= int(W.max): return
	var E := enemies()
	for e in near(ox + sx / 2, oz + sz / 2, L / 2 + R + 3):
		if W.n >= int(W.max): break
		if not KsU.alive(e) or KsU.g(e, &"kite", false) or KsU.f(e, &"fl_t") > 0 or KsU.g(e, &"untargetable", false) or p.wave_hit.has(e): continue
		var rx: float = e.x - ox; var rz: float = e.z - oz; var t: float = rx * ux + rz * uz
		if t < -1 or t > L + 1: continue
		var lat: float = -rx * uz + rz * ux; var d := maxf(0, absf(lat) - KsU.rad(e))
		if d > R: continue
		var hy: float = oy + (py - oy) * clampf(t / L, 0, 1); var top: float = e.y + KsU.center(e) * 2
		if hy > top + R * 0.6 or hy < e.y - R * 0.6: continue
		p.wave_hit[e] = true; W.n += 1
		var f := 1 - 0.6 * d / R; var dmg: float = p.dmg * float(W.k) * f; var sg := 1.0 if lat >= 0 else -1.0
		var fl := Vector2(-uz * sg * 0.85 + ux * 0.5, ux * sg * 0.85 + uz * 0.5).normalized()
		_gusts.append([e, dmg, fl, f, 0.9 + 0.9 * f, W, p.src, true])

## the blows of the torn air and of the burst, BLOWS a step, nearest to the muzzle first: eighty at once made one long frame in a packed horde
const BLOWS := 8
var _gusts: Array = []          # [foe, damage, the way it is thrown, strength 0..1, how high, the shot's wave, source, sparks?]
func _gust_step() -> void:
	var art: Variant = null; var cap: Variant = KsU.node("Captain"); var n := 0; var i := 0
	if cap: art = cap.get("art")
	while i < _gusts.size() and n < BLOWS:
		var g: Array = _gusts[i]; i += 1
		var e: Variant = g[0]; var fl: Vector2 = g[2]; var f: float = g[3]; var W: Dictionary = g[5]; var src: Variant = g[6]
		if not KsU.alive(e) or KsU.g(e, &"untargetable", false): continue   # (the round itself had it)
		n += 1; var d := Vector3(fl.x, 0, fl.y)
		damage(e, g[1], "blast", src, {"dir": d, "shred": 1.4, "rip": d})
		if src is CapSrc: cap.shot_hit(e, false)
		if not KsU.alive(e): _ripped(W, src, e)
		elif not KsU.g(e, &"boss", false):
			var flung: bool = art != null and art.has_method(&"fling") and art.fling(e, fl.x, fl.y, float(W.fl) * f, g[4], {"src": src})
			if not flung: KsU.s(e, &"stagger_t", maxf(KsU.f(e, &"stagger_t"), 0.2 + 0.35 * f))
		if g[7]: KsU.fx(&"dir_sparks", [e.x, e.y + KsU.center(e), e.z, fl.x, 0.4, fl.y, 5, 7, [0.8, 2.6, 3.4], 0.28, 0.07])
	_gusts = _gusts.slice(i)

## the .50 killed someone: the first of a shot is FELT however far off it is: a beat of stillness, a jolt, the crash of iron brought to his ear
func _ripped(W: Dictionary, src: Variant, e: Variant) -> void:
	W.kills += 1
	if W.kills > 1 or not (src is CapSrc): return
	var gk := KsHitFx.reach(e.x, e.z)
	KsU.sfx("plateBreak", {"possessed": true, "x": e.x, "z": e.z, "size": "XXL", "gainK": gk}); KsU.sfx("boomBig", {"possessed": true, "x": e.x, "z": e.z, "gainK": gk * 0.7})
	KsU.call_sys("Game", &"hit_stop", [0.05]); KsU.shake(0.3)

## the .50's round strikes the ground (or a rock) and bursts: who stands near is ripped apart or thrown outward. The ones the round itself struck are spared it
func rail_burst(p: Object, x: float, y: float, z: float) -> void:
	var W: Dictionary = p.wave; var R := float(W.get("br", 0.0)); var n := 0
	if R <= 0.0: return
	for e in near(x, z, R):
		if n >= 30: break
		if not KsU.alive(e) or KsU.g(e, &"untargetable", false) or p.hit.has(e) or absf(float(e.y) - y) > R: continue
		n += 1
		var v := Vector2(e.x - x, e.z - z); var d := v.length(); v = v / d if d > 0.05 else Vector2(p.vx, p.vz).normalized(); var f := 1.0 - 0.5 * minf(1.0, d / R)
		_gusts.append([e, p.dmg * float(W.bk) * f, v, f, 1.0 + f, W, p.src, false])

## spirit, void, blood and shard shots land. (KsShots.strike calls it too, for the shots it deals itself: they are never his own)
func _hit_look(kind: String, hx: float, hy: float, hz: float, own := false, loud := true, T := 1.0) -> void:
	if kind in ["orb", "talisman", "void", "blood"] or kind.begins_with("shard"): KsHitFx.foe(kind, hx, hy, hz, 0, 0, T, own, loud)

## a shot meets a foe. (KsShots.strike does this and Enemies.damage for a tower's plain shots: edit them together)
func hit_enemy(p: Object, e: Variant, hx: float, hy: float, hz: float) -> float:
	p.hit[e] = true
	var st: Dictionary = p.st
	var crit := crit_roll(p.crit)
	if p.manual and p.weak: crit = maxf(crit if crit > 0 else 1.0, float(KsU.call_sys("Meta", &"weak_mul") if KsU.node("Meta") else 2.0))
	var pos := KsU.node("Possess")
	if p.src and KsU.f(p.src, &"over_t") > 0 and pos and pos.active == p.src and pos.od_kind == "volley": crit = maxf(crit if crit > 0 else 1.0, 2.0)
	var dir := Vector3(p.vx, 0, p.vz).normalized()
	var dmg: float = p.dmg
	if p.fx.get("burnBonus") and KsU.f(e, &"burn_t") > 0: dmg *= 1 + float(p.fx.burnBonus)
	var head: Variant = not KsU.g(e, &"boss", false) and not p.is_child and not p.shell and p.kind != "bomb" and p.kind != "krocket" and p.manual and head_hit(e, p)
	if head: dmg *= HEADSHOT_K
	var his: bool = p.src is CapSrc
	var own: bool = his or p.manual or (p.src is Tower and p.src.possessed)
	var F := KsU.node("FX")   # (FX.impact lands the shot: it knows the body)
	if F and "shot_kind" in F: F.shot_kind = p.kind; F.shot_own = own; F.shot_loud = not his
	var dealt := damage(e, dmg, p.dtype, p.src, {"dir": dir, "crit": crit, "shred": st.get("shred", p.fx.get("shredHit", 0)), "at": Vector3(hx, hy, hz) if KsU.g(e, &"big", false) else null, "rip": dir if p.wave != null else null})
	if p.wave != null:
		if not KsU.alive(e): _ripped(p.wave, p.src, e)
		elif F: F.rip_hit(hx, hy, hz, dir, KsU.rad(e))
	if F and "shot_kind" in F: F.shot_kind = ""; F.shot_own = false; F.shot_loud = true
	if his: KsU.node("Captain").shot_hit(e, head)
	if his and p.kind != "bomb" and p.kind != "krocket":   # batch 30: his own shots land with a sound
		KsU.sfx("projHit", {"possessed": true, "x": hx, "z": hz, "k": p.kind, "size": KsU.size(e), "kill": not KsU.alive(e), "gainK": KsHitFx.reach(hx, hz)})
	if head: head_fx(e, hx, hy, hz, his)
	apply_effects(e, p.src, st, p.fx, p.dtype)
	# (metal hits spark and heavy hits splatter ink from Enemies.damage -> FX.impact)
	_hit_look(p.kind, hx, hy, hz, own, not his, _gp(p.src, 1.0))
	# batch 10: star shards lodge and detonate a moment later (one burst per foe per volley, carrying every shard in it)
	if p.fx.get("lodge"):
		var L: Dictionary = p.fx.lodge; var src: Variant = p.src
		KsU.s(e, &"lodge_acc", KsU.f(e, &"lodge_acc") + p.dmg * float(L.frac))
		if not (KsU.f(e, &"lodge_t") > sim_t):
			KsU.s(e, &"lodge_t", sim_t + float(L.delay))
			after(float(L.delay), func():
				var v := KsU.f(e, &"lodge_acc"); KsU.s(e, &"lodge_acc", 0.0); KsU.s(e, &"lodge_t", 0.0)
				if v > 0:
					var y: float = e.y + float(KsU.dk(e, "center", 0.5))
					splash({"splash": float(L.r), "dmg": v, "dtype": "magic", "src": src}, e.x, y, e.z, null)
					KsU.fx(&"glow", [e.x, y, e.z, float(L.r) * 1.6, [4, 3.4, 1.6], 0.2]))
	if p.splash: splash(p, hx, hy, hz, e)
	if p.fx.get("ricochet") and not p.is_child:
		var n2 := nearest_n(e.x, e.z, 8, 1, p.hit, true)
		if n2.size(): fire({"kind": p.kind, "x": hx, "y": hy, "z": hz, "target": n2[0], "speed": p.speed, "dmg": p.dmg * 0.8, "dtype": p.dtype, "src": p.src, "st": p.st, "is_child": true, "range": 10.0})
	if p.fx.get("chainOnHit"):
		var c: Dictionary = p.fx.chainOnHit
		chain(p.src, e, int(c.n), p.dmg * float(c.frac), float(c.r), 0.9, "magic", {}, {}, true)
	if p.fx.get("fragment"):
		var fr: Dictionary = p.fx.fragment
		for t in near(hx, hz, float(fr.r)): if t != e: damage(t, p.dmg * float(fr.frac), "pierce", p.src)
		KsU.fx(&"sparks", [hx, hy, hz, 8, 6, [3, 1.6, 2], 0.35, 0.08])
	if p.fx.get("pin") and not p.pinned and (KsU.size(e) in ["L", "XL", "XXL", "BOSS"]):
		p.pinned = true
		if not KsU.g(e, &"boss", false): KsU.s(e, &"stun_t", maxf(KsU.f(e, &"stun_t"), float(p.fx.pin)))
	if st.get("knock") or p.fx.get("knockOnHit"): knock(e, float(st.get("knock", 0)) * (1.5 if p.manual else 1.0))
	if p.pierce >= 50 and p.homing <= 0:
		p.vy = 0; var l := maxf(1e-6, KsU.hyp(p.vx, p.vz)); p.vx = p.vx / l * p.speed; p.vz = p.vz / l * p.speed
	if not (p.pierce == THROUGH and p.manual and p.kind == "bullet"): p.pierce -= 1
	if p.pierce <= 0:
		if p.end_blast: end_blast(p)
		p.alive = false
	return dealt

## batch 38: a headshot's burst at the head (V6.2 Combat.headFx), sound + HUD once per 0.08 s of real time
var _hs_t := -1.0
func head_fx(e: Variant, hx: float, hy: float, hz: float, his := false) -> void:
	var en := enemies()
	var H: Variant = en.head_pos(e) if en and en.has_method(&"head_pos") else null
	var hp: Vector4 = H if H is Vector4 else Vector4(hx, hy, hz, 0.35)
	KsU.fx(&"hit_spark", [hp.x, hp.y, hp.z, [4.2, 2.4, 0.8], 12])
	KsU.fx(&"glow", [hp.x, hp.y, hp.z, maxf(0.8, hp.w * 2.4), [4, 1.6, 0.5], 0.12])
	var now := Time.get_ticks_msec() / 1000.0
	if now - _hs_t > 0.08: _hs_t = now; KsU.sfx("capCrit" if his else "weakHit", {"possessed": true}); Bus.emit("headshot", e)

func knock(e: Variant, m: float) -> void:
	if KsNet.co: KsNet.co.on_shove("knock", e, m)
	if KsU.g(e, &"boss", false) or m <= 0: return
	# at the end of the country the captain can go no farther: a foe struck back there would only stand out of his reach
	if Vector2(KsU.f(e, &"x"), KsU.f(e, &"z")).length() > float(World.PLAY.roam) - 2.0: return
	var sz := KsU.size(e)
	var k := m * (1.4 if sz == "XS" else 1.2 if sz == "S" else 0.8 if sz == "M" else 0.45 if sz == "L" else 0.2) / (1 + KsU.f(e, &"kb_heat") * 0.6)
	KsU.s(e, &"kb_heat", KsU.f(e, &"kb_heat") + 1)
	KsU.s(e, &"kb_v", maxf(KsU.f(e, &"kb_v"), k * 6))

func _dmg_mul(src: Variant) -> float:
	return float(src.dmg_mul()) if src is Object and src.has_method(&"dmg_mul") else 1.0

## shared effects from stats / vows (statuses live on the foe; the Enemies runtime ticks them as V6.2 did)
func apply_effects(e: Variant, src: Variant, st: Dictionary, fx: Dictionary, _dtype: String = "") -> void:
	if not KsU.alive(e): return
	if st.get("burn"): burn(e, st.burn[0], st.burn[1], src)
	if fx.get("burn"): burn(e, fx.burn[0], fx.burn[1], src)
	if st.get("slow"): slow(e, st.slow[0], st.slow[1])
	if st.get("bleed"): afflict(e, "bleed", st.bleed, src)
	if st.get("rot"): afflict(e, "rot", st.rot, src)
	if st.get("mark") is Array: mark(e, st.mark[0], st.mark[1])
	if st.get("stun") is Array and randf() < float(st.stun[0]): stun(e, st.stun[1])
	if st.get("zap"): zap_from(e, st.zap, src)
	if fx.get("poison"):
		var dsc := KsU.f(src, &"dmg_scale", 1.0) if src is Object else 1.0
		KsU.s(e, &"poison_dps", minf(KsU.f(e, &"poison_dps") + float(fx.poison[0]), float(fx.poison[0]) * 8 * dsc)); KsU.s(e, &"poison_t", float(fx.poison[1])); KsU.s(e, &"poison_src", src)
	if st.get("seal") and not KsU.g(e, &"boss", false):
		var sz := KsU.size(e); stun(e, float(st.seal) * (0.3 if sz == "XXL" else 0.5 if sz == "XL" else 1.0))
	if fx.get("exorcise") and KsU.dk(e, "traits", null): KsU.s(e, &"smoke", false); KsU.s(e, &"reveal_t", 99.0)
	if fx.get("charm") and randf() < float(fx.charm[0]) and not KsU.g(e, &"boss", false) and KsU.size(e) != "XXL":
		KsU.s(e, &"charm_t", float(fx.charm[1])); KsU.s(e, &"last_src", src)

func burn(e: Variant, dps: float, dur: float, src: Variant) -> void:
	var sc := KsU.f(src, &"dmg_scale", 1.0) if src is Object else 1.0
	if dps * sc >= KsU.f(e, &"burn_dps") or KsU.f(e, &"burn_t") <= 0: KsU.s(e, &"burn_dps", dps * sc); KsU.s(e, &"burn_src", src)
	KsU.s(e, &"burn_t", maxf(KsU.f(e, &"burn_t"), dur))

func slow(e: Variant, mul: float, dur: float) -> void:
	if KsU.g(e, &"boss", false): mul = lerpf(1, mul, 0.5)
	var sm := KsU.f(e, &"slow_mul", 1.0)
	if mul <= sm or KsU.f(e, &"slow_t") <= 0: KsU.s(e, &"slow_mul", minf(sm, mul))
	KsU.s(e, &"slow_t", maxf(KsU.f(e, &"slow_t"), dur))

func mark(e: Variant, amt: float, dur: float) -> void:
	KsU.s(e, &"mark_amt", maxf(KsU.f(e, &"mark_amt"), amt)); KsU.s(e, &"mark_t", maxf(KsU.f(e, &"mark_t"), dur))

func stun(e: Variant, dur: float) -> void:
	if KsNet.co: KsNet.co.on_shove("stun", e, dur)
	if KsU.g(e, &"boss", false): return
	KsU.s(e, &"stun_t", maxf(KsU.f(e, &"stun_t"), dur * (0.35 if KsU.size(e) == "XXL" else 1.0)))

## batch 18: lightning leaps from a struck foe to up to z[0] others within z[2] m for z[1] damage each
func zap_from(e: Variant, zz: Array, src: Variant) -> void:
	if sim_t - _z_t > 0.1: _z_t = sim_t; _z_n = 0
	_z_n += 1
	if _z_n > 4: return
	var ey: float = e.y + float(KsU.dk(e, "center", 0.6)); var hit_any := false
	for o in nearest_n(e.x, e.z, zz[2], int(zz[0]), {e: true}, true):
		if not KsU.alive(o): continue
		if KsU.spend(0.3): KsU.fx(&"bolt", [e.x, ey, e.z, o.x, o.y + float(KsU.dk(o, "center", 0.6)), o.z, [1.6, 2.6, 4.2], 0.12, 0.14, 1])
		damage(o, zz[1], "magic", src)
		hit_any = true
	if hit_any and KsU.spend(0.3): KsU.fx(&"glow", [e.x, ey, e.z, 1.4, [1.2, 2, 3.5], 0.12])

## batch 10: stacking wounds. a = [damage per second per stack, seconds, most stacks]
func afflict(e: Variant, kind: String, a: Variant, src: Variant, times := 1) -> void:
	if not KsU.alive(e) or not (a is Array): return
	if e is Foe and kind == "bleed":   # (a blood-bloom chain does this hundreds of times in one step)
		var f: Foe = e
		f.bleed_n = mini(int(a[2]) if a.size() > 2 else 6, int(f.bleed_n) + times)
		f.bleed_per = maxf(f.bleed_per, float(a[0]) * _dmg_mul(src)); f.bleed_t = maxf(f.bleed_t, a[1]); f.bleed_src = src
		if src is Tower:
			if src.fx.get("hemorrhage"): f.bleed_hemo = src.fx.hemorrhage
		elif src is Object and KsU.g(src, &"fx", {}).get("hemorrhage"): f.bleed_hemo = src.fx.hemorrhage
		return
	if times > 1:
		for i in times: afflict(e, kind, a, src)
		return
	var per := float(a[0]) * _dmg_mul(src)
	if kind == "bleed":
		KsU.s(e, &"bleed_n", mini(int(a[2]) if a.size() > 2 else 6, int(KsU.f(e, &"bleed_n")) + 1)); KsU.s(e, &"bleed_per", maxf(KsU.f(e, &"bleed_per"), per)); KsU.s(e, &"bleed_t", maxf(KsU.f(e, &"bleed_t"), a[1]))
		KsU.s(e, &"bleed_src", src)
		if src is Object and KsU.g(src, &"fx", {}).get("hemorrhage"): KsU.s(e, &"bleed_hemo", src.fx.hemorrhage)
	elif kind == "burn": burn(e, a[0], a[1], src)
	else:
		KsU.s(e, &"rot_n", mini(int(a[2]) if a.size() > 2 else 5, int(KsU.f(e, &"rot_n")) + 1)); KsU.s(e, &"rot_per", maxf(KsU.f(e, &"rot_per"), per)); KsU.s(e, &"rot_t", maxf(KsU.f(e, &"rot_t"), a[1])); KsU.s(e, &"rot_src", src)

## Vow of Doom: d.dur s later the foe takes a share of everything dealt to it meanwhile, again (the Enemies runtime pays it out)
func doom(e: Variant, d: Dictionary, src: Variant) -> void:
	if not KsU.alive(e) or KsU.f(e, &"doom_t") > 0: return
	KsU.s(e, &"doom_t", float(d.dur)); KsU.s(e, &"doom_acc", 0.0); KsU.s(e, &"doom_frac", float(d.frac)); KsU.s(e, &"doom_src", src)
	if KsU.spend(0.5): KsU.fx(&"glow", [e.x, e.y + KsU.center(e) + 1, e.z, 1.6, [3.4, 0.3, 1.2], 0.3])

## Blood Altar: a foe that dies bleeding bursts and bleeds everything around it (the Enemies side calls this on such a death)
func bloom(e: Variant, t: Variant) -> void:
	if t == null or not (t.st is Dictionary) or not t.st.get("bloom") or not t.form: return
	chain_burst(_bloom.bind(Vector3(e.x, e.y, e.z), KsU.rad(e), float(KsU.dk(e, "center", 0.5)), KsU.f(e, &"max_hp"), t))   # (by value: it may wait a few steps)

func _bloom(at: Vector3, rad: float, center: float, max_hp: float, t: Variant) -> void:
	if not is_instance_valid(t) or not (t.st is Dictionary) or not t.st.get("bloom") or not t.form: return
	var b: Dictionary = t.st.bloom; var r := float(b.r) + rad * 0.4; var base: float = t.st.dmg * t.dmg_mul()
	var dmg := minf(base * 6, base * float(b.k) + max_hp * float(b.pct))
	var y := at.y + center; var gy := KsU.ground_y(at.x, at.z)
	if KsU.spend(1):
		KsU.fx(&"glow", [at.x, y, at.z, r * 1.3, [4, 0.25, 0.35], 0.25]); KsU.fx(&"ring", [at.x, gy + 0.15, at.z, r, [3.2, 0.15, 0.25], 0.45])
		KsU.fx(&"sparks", [at.x, y, at.z, 12, 7, [3, 0.12, 0.18], 0.5, 0.1])
	for o in near(at.x, at.z, r):
		if not KsU.alive(o): continue
		if int(b.spread) > 0: afflict(o, "bleed", t.st.get("bleed"), t, int(b.spread))
		damage(o, dmg, "magic", t)
	if t.fx.get("bloomLance"):
		var nx := nearest_n(at.x, at.z, 10, 1, null, true)
		if nx.size(): fire({"kind": "blood", "x": at.x, "y": at.y + 1.0, "z": at.z, "target": nx[0], "speed": 26.0, "homing": 10.0, "dmg": base * 2, "dtype": "magic", "src": t, "st": {"bleed": t.st.get("bleed")}, "trail": "blood", "range": 14.0})
	KsU.sfx("bloom", {"x": at.x, "z": at.z})

const ST_FX := ["burn", "slow", "bleed", "rot", "mark", "stun", "zap", "seal", "knock"]   # apply_effects' keys, in a tower's st and in its fx
const FX_FX := ["burn", "poison", "exorcise", "charm"]
## p: a Proj or a dictionary with splash, dmg, dtype, src, st, fx, splash_frac, ground, kind
func splash(p: Variant, x: float, y: float, z: float, direct: Variant) -> void:
	var r := float(KsU.g(p, &"splash", 0.0)); var dmg := float(KsU.g(p, &"dmg", 0.0)) * float(KsU.g(p, &"splash_frac", 1.0))
	var st: Dictionary = KsU.g(p, &"st", {}); var fxd: Dictionary = KsU.g(p, &"fx", {}); var src: Variant = KsU.g(p, &"src")
	var dtype: String = KsU.g(p, &"dtype", "blast"); var gnd: bool = KsU.g(p, &"ground", false)
	var more := false   # does it do anything but hurt? (what apply_effects and the knock below look for)
	for k in ST_FX: if st.get(k): more = true; break
	if not more and st.size():
		for k in FX_FX: if fxd.get(k): more = true; break
	if not more and KsNet.co == null and _ns and E and "_hurt" in E and E._hurt == _ns and src is Tower: _ns.splash_hurt(near(x, z, r), direct, x, z, r, dmg, dtype, src, st.get("shred", 0), gnd)
	else: for e in near(x, z, r):
		if e == direct or (gnd and KsU.g(e, &"kite", false)): continue
		var f := 1 - 0.5 * (KsU.hyp(e.x - x, e.z - z) / (r + 0.01))
		damage(e, dmg * f, dtype, src, {"shred": st.get("shred", 0)})
		if st.size(): apply_effects(e, src, st, fxd, dtype)
		if st.get("knock"): knock(e, float(st.knock) * f)
	if fxd.get("quiet"):   # a plain ball or stone: a puff where it lands, no fireball (a bullet's landing is KsHitFx's alone)
		if KsU.g(p, &"kind", "") != "bullet" and KsU.spend(0.5): KsU.fx(&"smoke", [x, y, z, 2, 0.35, [0.6, 0.55, 0.48], 0.4, 0.45, 0.5])
		return
	var kind := "fire" if dtype == "fire" or fxd.get("fireBoom") else "void" if KsU.g(p, &"kind", "") == "void" else "magic" if dtype == "magic" else "blast"
	KsU.fx(&"explosion", [x, y, z, r, kind])
	var F := KsU.node("FX")
	KsU.call_sys("Ground", &"blast", [x, y, z, r, kind, src, F.blast_lv if F and "blast_lv" in F else 2])
	KsU.sfx("boomBig" if r > 3 else "boom", {"x": x, "z": z, "r": r})
	Bus.emit("blast", Vector3(x, y, z), r, kind)

func detonate(p: Object, x: float, y: float, z: float) -> void:
	splash(p, x, y, z, null)
	if p.on_burst.is_valid(): var fb: Callable = p.on_burst; p.on_burst = Callable(); fb.call(x, y, z)
	var fx: Dictionary = p.fx
	if p.cluster is Array and p.cluster[0] > 0 and not p.is_child:
		var n := int(p.cluster[0]); var frac: float = p.cluster[1]; var rr: float = p.cluster[2]
		for i in n:
			var a := (float(i) / n) * TAU + randf() * 0.5; var d := rr * (0.4 + randf() * 0.6)
			var gx := x + cos(a) * d; var gz := z + sin(a) * d
			fire({"kind": "shell", "x": x, "y": y + 0.4, "z": z, "tx": gx, "ty": KsU.ground_y(gx, gz), "tz": gz, "speed": 9.0, "arc": 1.2, "shell": true, "dmg": p.dmg * frac, "dtype": p.dtype, "src": p.src, "splash": maxf(1.2, p.splash * 0.55), "st": p.st, "ground": true, "is_child": true, "trail": "smoke"})
	if fx.get("rocketBoom"):
		# batch 12: the keep rocket explodes like a rocket: fireball, shock ring, debris and embers, a shake you feel close by
		var r: float = p.splash
		KsU.fx(&"explosion", [x, y, z, r, "blast"]); KsU.fx(&"glow", [x, y + 1.5, z, r * 3.2, [6, 3, 1], 0.22]); KsU.fx(&"fire", [x, y + 0.8, z, 18, r * 0.8, 0.8])
		KsU.fx(&"ring", [x, y + 0.2, z, r * 1.5, [4, 2.2, 0.8], 0.5, 1.6])
		KsU.fx(&"sparks", [x, y + 0.5, z, 34, 14, [4.5, 2.4, 0.8], 1.1, 0.16, 1.4]); KsU.fx(&"sparks", [x, y + 0.4, z, 16, 9, [0.3, 0.25, 0.22], 1.3, 0.22, 1.2])
		KsU.fx(&"smoke", [x, y + 1.2, z, 12, r * 1.1, [0.2, 0.18, 0.17], 0.6, 2.6, 2.2])
		KsU.shake(0.75, x, z); KsU.sfx("boomBig", {"x": x, "z": z})
	if fx.get("fireField"): zone({"x": x, "z": z, "r": fx.fireField.r, "dur": fx.fireField.dur, "dps": fx.fireField.dps, "dtype": "fire", "src": p.src, "kind": "fire"})
	if fx.get("smokeField"): zone({"x": x, "z": z, "r": fx.smokeField.r, "dur": fx.smokeField.dur, "dps": fx.smokeField.dps, "slow": fx.smokeField.get("slow", 0), "dtype": "true", "src": p.src, "kind": "smoke"})
	if fx.get("quake"):
		for e in near(x, z, fx.quake.r): stun(e, fx.quake.stun)
		KsU.fx(&"ring", [x, y + 0.1, z, fx.quake.r, [2.2, 1.8, 1.2], 0.6]); KsU.fx(&"smoke", [x, y, z, 8, 2.2, [0.45, 0.4, 0.35], 0.5, 1.5, 0.6])
		KsU.shake(0.5, x, z)

func end_blast(p: Object) -> void:
	var b: Dictionary = p.end_blast
	splash({"splash": b.r, "dmg": p.dmg * float(b.frac), "dtype": "blast", "src": p.src}, p.x, p.y, p.z, null)
	if p.manual:
		KsU.fx(&"glow", [p.x, p.y, p.z, b.r, [4, 1.8, 0.6], 0.25])
		if KsU.spend(0.4): KsU.fx(&"sparks", [p.x, p.y, p.z, 10, 7, [4, 2, 0.8], 0.4, 0.08])
	p.end_blast = null

# ---------- instant attacks ----------
## chain lightning: first target e0, hop n times within r
## It leaps as it is drawn, 0.03 s a foe: each one is struck when the arc reaches it, and looks for the next from there. (Six kills in
## one step were 5 ms of a frame. KsU.spread off: all at once.)
const HOP_T := 0.03
var _hops: Array[Dictionary] = []
var native_hops := true
func chain(src: Variant, e0: Variant, n: int, dmg: float, r: float, falloff: float, dtype: String, st: Dictionary, fx: Dictionary, no_first_fx := false) -> void:
	if e0 == null or n < 1: return
	var from_tower: Variant = src is Object and "muzzle_x" in src
	var px: float = src.muzzle_x if from_tower else e0.x; var py: float = src.muzzle_y if from_tower else e0.y + 3; var pz: float = src.muzzle_z if from_tower else e0.z
	# the arc crackles out of the emitter, then snaps onto the first foe and leaps on from there
	var crackle: bool = from_tower and not no_first_fx and src.get("model") != null
	var big: bool = crackle and (bool(src.get("possessed")) or KsU.f(src, &"over_t") > 0)
	if crackle: KsU.fx(&"crackle", [px, py, pz, [1.6, 2.6, 4.2], 7 if big else 4, 2.8 if big else 1.8, 0.16 if big else 0.1])
	var q := {"src": src, "k": 0, "n": n, "d": dmg, "r": r, "fall": falloff, "dtype": dtype, "st": st, "fx": fx, "plain": no_first_fx, "tower": from_tower, "big": big, "hit": {}, "x": px, "y": py, "z": pz, "t": HOP_T, "gp": _gp(src, 1.0)}
	q.fast = native_hops and KsU.spread and st.is_empty() and from_tower and not bool(src.get("possessed")) and not big and KsNet.co == null and dtype != "fire" and _shots_nat() != null   # (its leaps are KsShots.leap's)
	_hop(q, e0)
	if KsU.spread:
		if n > 1: _hops.append(q)
		return
	while q.k < n and _hop_on(q): pass

## the arc's next foe, from where it stands; none in reach: it ends
func _hop_on(q: Dictionary) -> bool:
	if q.fast:
		var did: int = _shots_nat().leap(q)
		if did == 0: return false
		if did == 1:
			var F := KsU.node("FX")
			if F and (F.budget >= 0.8 or F.pri):   # (without: neither would be drawn)
				if F.spend(0.8): KsU.gnd(&"zap", [q.x + (randf() - 0.5), q.z + (randf() - 0.5), 0.9, q.gp])
				KsHitFx.foe("zap", q.x, q.y, q.z, 0, 0, q.gp, false, false)
			return true
	var nx := nearest_n(q.x, q.z, q.r, 1, q.hit, true)
	if nx.is_empty(): return false
	_hop(q, nx[0]); return true

func _hop_step(dt: float) -> void:
	if _hops.is_empty(): return
	var L := _hops; _hops = []   # (a kill may set off another chain)
	for q in L:
		q.t -= dt
		var on: bool = not (q.src is Object) or is_instance_valid(q.src)
		while on and q.t <= 1e-6 and q.k < q.n: q.t += HOP_T; on = _hop_on(q)
		if on and q.k < q.n: _hops.append(q)

func _hop(q: Dictionary, cur: Variant) -> void:
	var src: Variant = q.src; var k: int = q.k; var big: bool = q.big; var dtype: String = q.dtype; var st: Dictionary = q.st
	q.hit[cur] = true; q.k = k + 1
	var cy: float = cur.y + float(KsU.dk(cur, "center", 0.6))
	if not (q.plain and k == 0):
		var a := [q.x, q.y, q.z, cur.x, cy, cur.z]; var delay: float = 0.06 if k == 0 and big else 0.0 if KsU.spread else k * HOP_T
		if delay > 0: KsU.fx(&"after", [delay, func(): KsU.fx(&"bolt", a + [[1.6, 2.6, 4.2], 0.16 if k == 0 else 0.11, 0.18, 3 if k == 0 else 1])])
		else: KsU.fx(&"bolt", a + [[1.6, 2.6, 4.2], 0.15 if k == 0 else 0.11, 0.16 if k == 0 else 0.18, 2 if k == 0 else 1])
		if k == 0 or KsU.spend(0.8): KsU.gnd(&"zap", [cur.x + (randf() - 0.5), cur.z + (randf() - 0.5), 0.9, q.gp])   # batch 47
		if KsNet.co and src is CapSrc: KsNet.co.show(KsShow.HOP, [a[0], a[1], a[2], a[3], a[4], a[5]])
	else: KsU.gnd(&"struck", ["zap", cur.x, cy, cur.z, 0.0, 0.0, 0.5, false])   # (his men draw their own first stroke)
	var x: float = cur.x; var z: float = cur.z
	damage(cur, q.d, dtype, src, {})
	KsHitFx.foe("zap", cur.x, cy, cur.z, 0, 0, q.gp, q.tower and k < 3 and bool(src.get("possessed")), k == 0)
	if st.size(): apply_effects(cur, src, st, q.fx, dtype)
	if st.get("stunAll"): stun(cur, st.stunAll)
	q.x = x; q.y = cy; q.z = z; q.d *= q.fall

## straight ray from (ax,ay,az) along (dx,dz), length L, width w: hits all foes along it (aim {y, d}: the slope; rail, rings, no_fx)
func ray(src: Variant, ax: float, ay: float, az: float, dx: float, dz: float, L: float, w: float, dmg: float, dtype: String, st: Variant, fx: Variant, colr: Variant, aim: Dictionary = {}) -> Array:
	var l := KsU.hyp(dx, dz); if l == 0: l = 1
	dx /= l; dz /= l
	var slope: float = (aim.y - ay) / aim.d if aim.get("d", 0) > 0.5 else -0.08
	var ns := _shots_nat()
	var hits: Array = ns.ray_hits(ax, ay, az, dx, dz, L, w, slope, bigs) if ns != null and native_rays else []   # (its copy: _ray_hits)
	if hits.is_empty(): hits = _ray_hits(ax, ay, az, dx, dz, L, w, slope)
	L = hits.pop_front()
	var gp := _gp(src, 1.0); var plain: bool = st is Dictionary and st.size() == 1 and st.has("shred") and not (fx is Dictionary and fx.size())   # (nothing to lay on him)
	var out: Array = []; var tick := dtype == "fire" and not (st is Dictionary)   # a beam tower's line burns every step: Tower.update_beam lands that one
	# in C++ (KsShots.blows) when the round only hurts: all the blows, then the looks of the first few, and of the rest while the effects' budget lasts
	if ns != null and plain and native_rays and dmg > 0 and not tick and dtype != "melee" and KsNet.co == null and src is Tower and not src.possessed:
		var at := PackedVector3Array(); var F := KsU.node("FX"); var c: Array = colr if colr is Array else [3, 2.6, 1.6]; var zap: bool = colr is Array and colr[2] > colr[0] * 1.2
		for e in hits: at.append(Vector3(e.x, e.y + KsU.center(e), e.z))
		ns.blows(hits, dmg, dtype, src, st.shred); _rounds += 1
		var crowded: bool = _rounds > 2 or F == null or F.budget < 450.0   # (a lone railgun's round flashes on every foe it strikes)
		for i in at.size():
			if i >= LOOKS and (F == null or F.budget < 4.0 or crowded and F._born >= F.BIRTHS): break
			var v := at[i]
			KsU.fx(&"glow", [v.x, v.y, v.z, 1, c, 0.12])
			KsHitFx.foe("zap" if zap else "ray", v.x, v.y, v.z, -dx, -dz, gp, false, i == 0)
		out = hits; hits = []
	for e in hits:
		if dmg > 0: damage(e, dmg, dtype, src, {"shred": st.get("shred", 0) if st is Dictionary else 0})
		if st is Dictionary and st.size() and not plain: apply_effects(e, src, st, fx if fx is Dictionary else {}, dtype)
		KsU.fx(&"glow", [e.x, e.y + KsU.center(e), e.z, 1, colr if colr is Array else [3, 2.6, 1.6], 0.12])
		if dmg > 0 and dtype != "melee" and not tick:
			var vio: bool = colr is Array and colr[2] > colr[0] * 1.2   # a blue or violet ray strikes like lightning
			KsHitFx.foe("zap" if vio else "ray", e.x, e.y + KsU.center(e), e.z, -dx, -dz, gp, out.size() < 3 and src is Object and bool(src.get("possessed")), out.is_empty())
		out.append(e)
	if not aim.get("no_fx", false): _ray_fx(src, ax, ay, az, dx, dz, L, slope, colr if colr is Array else [3.2, 2.8, 1.8], aim, tick or dtype == "melee")
	return out

## how far a ray gets before the ground, then the foes it goes through, nearest first (KsShots.ray_hits is this in C++)
var native_rays := true
const LOOKS := 4   # foes along a troop's ray who flash however many rounds fly (while the effects' budget lasts, as ever)
const MANY := 12   # past so many in one step a round draws its bright core alone, no halo and no mark where it ends
var _rounds := 0   # such rounds since the last step
func _ray_hits(ax: float, ay: float, az: float, dx: float, dz: float, L: float, w: float, slope: float) -> Array:
	var k := 1.0
	while k <= L:
		if ay + slope * k < KsU.ground_y(ax + dx * k, az + dz * k): L = maxf(2, k); break
		k += 1
	var hits: Array = []
	for e in near(ax + dx * L / 2, az + dz * L / 2, L / 2 + 1):
		if KsU.g(e, &"untargetable", false) or KsU.g(e, &"big", false): continue
		var ex: float = e.x - ax; var ez: float = e.z - az; var t := ex * dx + ez * dz
		if t < 0 or t > L: continue
		var qx := ex - dx * t; var qz := ez - dz * t
		if qx * qx + qz * qz > (w + KsU.rad(e) * 0.5) ** 2: continue
		hits.append([t, e])
	for e in bigs:
		if not KsU.alive(e) or KsU.g(e, &"untargetable", false): continue
		var q := hull_hit(e, ax, az, ax + dx * L, az + dz * L, w)
		if q.size(): hits.append([q[2] * L, e])
	hits.sort_custom(func(a, b): return a[0] < b[0])
	return [L] + hits.map(func(h): return h[1])

## batch 45/47: a beam that runs out of reach in the air is drawn a little past it and dies away; one that meets the ground splashes
func _ray_fx(src: Variant, ax: float, ay: float, az: float, dx: float, dz: float, L: float, slope: float, c: Array, aim: Dictionary, quiet := false) -> void:
	var ex := ax + dx * L; var ey := ay + slope * L; var ez := az + dz * L
	var air := ey > KsU.ground_y(ex, ez) + 0.6
	var fade := 0.0
	if air:
		var ext := minf(L * 0.3, 12)
		while ext > 1 and ay + slope * (L + ext) < KsU.ground_y(ax + dx * (L + ext), az + dz * (L + ext)) + 0.3: ext *= 0.5
		var T := L + ext; ex = ax + dx * T; ey = ay + slope * T; ez = az + dz * T; fade = clampf((ext + L * 0.22) / T, 0.2, 0.55)
	var ln := maxf(1e-6, KsU.hyp3(ex - ax, ey - ay, ez - az)); var fin := clampf(float(aim.fin) / ln, 0, 0.3) if aim.get("fin") else 0.0
	var cm := func(m: float) -> Array: return [c[0] * m, c[1] * m, c[2] * m]
	if aim.has("hold"):   # a beam that burns on: one beam that follows its gun, not a new flash every step
		var F := KsU.node("FX")
		if F: F.beams.hold(aim.hold, Vector3(ax, ay, az), Vector3(ex, ey, ez), [[0.2, c], [0.36, cm.call(0.3)]], cm.call(0.75), float(aim.power), {"ttl": aim.ttl, "gun": aim.gun, "fade": fade, "fin": fin})
	elif aim.get("rail"):
		var k := float(aim.rail); var lk := 1.0 / sqrt(clampf(float(aim.get("rate", 1)), 1, 8))
		KsU.fx(&"beam", [ax, ay, az, ex, ey, ez, 0.03 * k, [1.05, 1.5, 2.2], 0.22 * lk, fade, fin, 1.0])
		KsU.fx(&"beam", [ax, ay, az, ex, ey, ez, 0.1 * k, cm.call(0.55), 0.34 * lk, fade, fin, 1.0])
		KsU.fx(&"ring_train", [ax, ay, az, ex, ey, ez, k * 0.6, cm.call(0.6), 0.34 * lk])
	else:
		KsU.fx(&"beam", [ax, ay, az, ex, ey, ez, 0.18, c, 0.14, fade, fin, 1.0])
		if _rounds <= MANY: KsU.fx(&"beam", [ax, ay, az, ex, ey, ez, 0.3, cm.call(0.3), 0.3 if aim.get("rings") else 0.18, fade, fin, 1.0])
		if float(aim.get("rings", 0)) > 0: KsU.fx(&"ring_train", [ax, ay, az, ex, ey, ez, float(aim.rings), cm.call(0.8), 0.3])
	if not air and _rounds <= MANY:
		KsU.fx(&"light", [ex, ey + 0.4, ez, 4, c, 0.15]); KsU.fx(&"sparks", [ex, ey + 0.2, ez, 5, 4, c, 0.3, 0.06])
		var soft: bool = not (src is Object and src.get("form") and src.get("st") is Dictionary and src.st.get("kind") == "ray")
		KsU.gnd(&"ray", [src, ex, ez, dx, dz, c, _gp(src, 1.2), {"soft": soft, "quiet": quiet}])

# ---------- ground zones ----------
func zone(o: Dictionary) -> Dictionary:
	var z := {"t": 0.0, "dur": 2.0, "dps": 0.0, "r": 2.0, "slow": 0.0, "kind": "fire", "tick": 0.0, "delay": 0.0, "dmg_once": 0.0, "hold": 0, "moving": 0.0, "air": false, "done": false}
	z.merge(o, true)
	z.y = KsU.ground_y(z.x, z.z)
	if (z.kind == "fire" or z.kind == "lava") and not z.get("small") and not z.dmg_once:   # batch 47
		KsU.gnd(&"mark", ["scorch", z.x, z.z, z.r * 2.2, {"life": z.dur + 8, "glow": KsU.ghot("fire"), "hot": z.dur + 1}]); KsU.gnd(&"burn", [z.x, z.z, z.r * 0.85, 0.7, 1])
	zones.append(z)
	Bus.emit("zone", z)
	return z

func update_zones(dt: float) -> void:
	var keep: Array = []
	for z in zones:
		z.t += dt
		if z.t < z.delay:
			if z.kind == "pillar" and randf() < dt * 30: KsU.fx(&"add", [z.x + (randf() - 0.5) * z.r, z.y + 0.1, z.z + (randf() - 0.5) * z.r, 0, 0.5, 0, 0.3, 0.3, 0.6, [3, 0.8, 0.2], 0.6])
			keep.append(z); continue
		if z.dmg_once and not z.done:
			z.done = true
			for e in near(z.x, z.z, z.r):
				if KsU.g(e, &"kite", false) and not z.air: continue
				damage(e, z.dmg_once, z.get("dtype", "fire"), z.get("src"))
				if z.get("st") is Dictionary and z.st.size(): apply_effects(e, z.get("src"), z.st, z.get("fx", {}), z.get("dtype", "fire"))
				if z.get("burn") is Array: burn(e, z.burn[0], z.burn[1], z.get("src"))
			var T := _gp(z.get("src"), 1.2)
			if z.kind == "pillar" or z.kind == "lava":   # batch 47
				KsU.gnd(&"mark", ["ring", z.x, z.z, z.r * 2.3, {"life": 14 + T * 2, "glow": KsU.ghot("fire"), "hot": 2 + T}]); KsU.gnd(&"burn", [z.x, z.z, z.r, 0.9, 1])
				if z.kind == "lava" or T > 2: KsU.gnd(&"mark", ["lava", z.x, z.z, z.r * 1.9, {"life": 10 + T, "glow": KsU.ghot("lava"), "hot": maxf(4, z.dur)}])
			if z.kind == "pillar":
				KsU.fx(&"glow", [z.x, z.y + 2, z.z, z.r * 2.5, [5, 2, 0.5], 0.25])
				for k in 26: KsU.fx(&"add", [z.x + (randf() - 0.5) * z.r, z.y + randf() * 1.5, z.z + (randf() - 0.5) * z.r, (randf() - 0.5) * 2, 6 + randf() * 9, (randf() - 0.5) * 2, 0.6 + randf() * 0.4, 0.9, 0.2, [4, 1.5, 0.3], 0.9, [1.5, 0.2, 0.05], 2, 1])
				KsU.fx(&"ring", [z.x, z.y + 0.1, z.z, z.r, [3, 1.2, 0.3], 0.4])
				KsU.shake(0.25, z.x, z.z)
			if z.kind == "pillar" or z.kind == "lava": KsU.sfx("pillar", {"x": z.x, "z": z.z})
		var life: float = z.t - z.delay
		if life >= z.dur:
			if z.get("burst") and not z.get("burst_done", false):
				z.burst_done = true
				var zr: float = z.r * 1.3
				for e in near(z.x, z.z, zr): damage(e, z.burst, "magic", z.get("src"))
				if KsU.spend(1): KsU.fx(&"glow", [z.x, z.y + 1, z.z, zr * 1.6, [1.8, 0.4, 3.6], 0.25]); KsU.fx(&"ring", [z.x, z.y + 0.15, z.z, zr, [1.4, 0.3, 3], 0.4])
				KsU.sfx("collapse", {"x": z.x, "z": z.z})
			continue
		if z.moving and z.get("path") is Object:
			z.s = maxf(0, float(z.get("s", 0)) - z.moving * dt); var oo: Variant = _path_out(); z.path.at(z.s, 0, oo); z.x = KsU.f(oo, &"x"); z.z = KsU.f(oo, &"z"); z.y = KsU.f(oo, &"y")
		z.tick -= dt
		var tick_now: bool = z.tick <= 0
		if tick_now: z.tick = 0.25
		if (z.dps and tick_now) or z.slow or z.hold:
			for e in near(z.x, z.z, z.r):
				if KsU.g(e, &"kite", false) and not z.air: continue
				if z.dps and tick_now: damage(e, z.dps * 0.25, z.get("dtype", "fire"), z.get("src"), {"dot": true})
				if z.slow: slow(e, z.slow, 0.3)
				if z.hold and not KsU.g(e, &"boss", false): KsU.s(e, &"stun_t", maxf(KsU.f(e, &"stun_t"), 0.1))
		_zone_fx(z, dt)
		keep.append(z)
	zones = keep

## a live zone's look (V6.2 updateZones "visuals")
func _zone_fx(z: Dictionary, dt: float) -> void:
	var r: float = z.r
	match str(z.kind):
		"fire": if randf() < dt * (8 + r * 6): KsU.fx(&"fire", [z.x + (randf() - 0.5) * r * 1.4, z.y + 0.05, z.z + (randf() - 0.5) * r * 1.4, 1, 0.5, 0.5])
		"lava":
			if randf() < dt * 14:
				KsU.fx(&"fire", [z.x + (randf() - 0.5) * r * 1.4, z.y + 0.05, z.z + (randf() - 0.5) * r * 1.4, 1, 0.6, 0.7])
				if randf() < 0.3: KsU.fx(&"disc", [z.x, z.y + 0.04, z.z, r, [1.2, 0.25, 0.03], 0.3, 0.5])
		"smoke": if randf() < dt * 10: KsU.fx(&"smoke", [z.x + (randf() - 0.5) * r, z.y, z.z + (randf() - 0.5) * r, 1, r * 0.6, [0.12, 0.11, 0.11], 0.55, 1.6, 0.4])
		"vortex":
			if randf() < dt * 20:
				var a := randf() * TAU
				KsU.fx(&"add", [z.x + cos(a) * r, z.y + 0.3, z.z + sin(a) * r, -sin(a) * 4, 1, cos(a) * 4, 0.4, 0.25, 0.1, [1.2, 2.2, 1.8], 0.5])
		"tornado":
			for k in 3:
				var a := randf() * TAU; var h := randf() * 7
				KsU.fx(&"alpha", [z.x + cos(a) * r * (0.3 + h / 9), z.y + h, z.z + sin(a) * r * (0.3 + h / 9), -sin(a) * 9, 2, cos(a) * 9, 0.35, 0.6, 1.2, [0.75, 0.82, 0.8], 0.35, null, 0, 0.5, 0, a, 4])
		"zap":
			if randf() < dt * 20 and z.has("ax"):
				var a := randf()
				KsU.fx(&"lightning", [lerpf(z.ax, z.bx, a), z.y + 0.4, lerpf(z.az, z.bz, a), lerpf(z.ax, z.bx, a + 0.08), z.y + 0.4, lerpf(z.az, z.bz, a + 0.08), [1.4, 2.4, 4], 0.06, 0.1, 3])
		"wisp": if randf() < dt * 12: KsU.fx(&"add", [z.x, z.y + 0.6, z.z, 0, 0.6, 0, 0.4, 0.5, 0.1, [0.6, 1.8, 3], 0.8])
		"void":
			if randf() < dt * 16:
				var a := randf() * TAU
				KsU.fx(&"add", [z.x + cos(a) * r, z.y + 0.3, z.z + sin(a) * r, -cos(a) * r * 1.6, 0.8, -sin(a) * r * 1.6, 0.6, 0.3, 0.05, [1.6, 0.3, 3.2], 0.8])
		"time": if randf() < dt * 8: KsU.fx(&"ring", [z.x, z.y + 0.2, z.z, r, [1.0, 1.8, 3.0], 0.6, 0.6])

# ---------- hooks (the chain reaper drags a foe back along its route) ----------
func hook_enemy(src: Variant, e: Variant, drag: float, stun_dur: float, dmg: float) -> void:
	if KsU.g(e, &"boss", false): KsU.fx(&"sparks", [e.x, e.y + KsU.center(e), e.z, 14, 7, [3, 2.6, 2], 0.4, 0.09]); return   # a chain cannot drag a fortress
	for h in hooks: if h.e == e: return
	hooks.append({"src": src, "e": e, "drag": drag, "t": 0.0, "dur": 0.45 if KsU.size(e) == "XXL" else 0.9, "start_s": KsU.f(e, &"s"), "drag_dmg": src.fx.get("dragDamage", 0) if src is Object else 0})
	KsU.s(e, &"stun_t", maxf(KsU.f(e, &"stun_t"), stun_dur + 0.9))

func update_hooks(dt: float) -> void:
	var keep: Array = []
	for h in hooks:
		h.t += dt
		var e: Variant = h.e
		if not KsU.alive(e) or h.t > h.dur:
			if KsU.alive(e) and h.drag_dmg: damage(e, h.drag_dmg * h.drag * KsU.f(h.src, &"dmg_scale", 1.0), "melee", h.src)
			continue
		var k := 0.35 if KsU.size(e) == "XXL" else 1.0
		var u: float = h.t / h.dur; var ease := 1.0 - pow(1.0 - u, 3)
		KsU.s(e, &"s", maxf(0, h.start_s - h.drag * k * ease))
		var s: Variant = h.src
		if s is Object and "muzzle_x" in s: KsU.fx(&"beam", [s.muzzle_x, s.muzzle_y, s.muzzle_z, e.x, e.y + KsU.center(e), e.z, 0.06, [0.9, 0.85, 0.8], 0.03])
		keep.append(h)
	hooks = keep

# ---------- rendering: one MultiMesh per projectile model ----------
func _mesh_for(k: String) -> Dictionary:
	if not _mm.has(k): return {}
	var M: Dictionary = _mm[k]
	if M.mmi == null:
		var ball: Array = KsBall.OF.get(k, [])   # balls of fire, lightning and so on live in a shader
		var ps: PackedScene = KsData.model("projectiles", k) if ball.is_empty() else null
		var src: Node = ps.instantiate() if ps else null
		var mi: MeshInstance3D = src.find_children("*", "MeshInstance3D", true, false)[0] if src else null
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = KsBall.mesh(KsBall.mat(ball[0], ball[1], false)) if ball.size() else mi.mesh if mi else SphereMesh.new()
		mm.instance_count = M.cap; mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.name = "proj_" + k
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.extra_cull_margin = 16384
		_layer.add_child(mmi); M.mmi = mmi; M.n = 0
		if src: src.free()
	return M

## a rocket, bomb or shell he fires from the eye: a metre before it, it filled half the view. It leaves about as wide as the barrel's mouth and is
## itself 6 m from the eye (set where it is drawn, so it is right between two steps too)
var _leaving := []   # [shot, its own size, age, the muzzle]
func leave_small(p: Object, from: Vector3) -> void: _leaving.append([p, float(p.scl), 0.0, from])
func _leave_step() -> void:
	for i in range(_leaving.size() - 1, -1, -1):
		var q: Array = _leaving[i]; var p: Object = q[0]
		if not is_instance_valid(p) or not p.alive or p.ttl < q[2]: _leaving.remove_at(i); continue   # (gone, or already another shot)
		q[2] = p.ttl
		var k := clampf((Vector3(p.x, p.y, p.z).distance_to(q[3]) + 0.9) / 6.0, 0.15, 1.0)
		p.scl = q[1] * k
		if k >= 1.0: _leaving.remove_at(i)

func render() -> void:
	if not is_inside_tree(): return
	if not _leaving.is_empty(): _leave_step()
	if _shots_nat() and KsU.node("FX") and KsU.node("FX").get("_nf"): _ns.draw(); return
	for k in _mm: _mm[k].n = 0
	var F: Variant = KsU.node("FX")
	for p in projs:
		var mk: String = p.look if p.look != "" else p.kind
		var M := _mesh_for(mk)
		if M.is_empty() or M.n >= M.cap: continue
		var d := Vector3(p.vx, p.vy, p.vz)
		d = d.normalized() if d.length_squared() > 1e-10 else Vector3.BACK
		var b: Basis
		if p.tumble: b = Basis(p.tax, p.spin_a)
		else:
			var up := Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT
			b = Basis.looking_at(-d, up)   # +Z along the flight
			if p.spin_v: b = b * Basis(Vector3.BACK, p.spin_a)
		(M.mmi as MultiMeshInstance3D).multimesh.set_instance_transform(M.n, Transform3D(b.scaled_local(Vector3.ONE * p.scl), Vector3(p.x, p.y, p.z)))
		M.n += 1
		if p.look == "" and PROJ_GLOW.has(p.kind) and F != null: F.imm_add(p.x, p.y, p.z, PROJ_GLOW[p.kind][0], PROJ_GLOW[p.kind][1], 0.9)
	for k in _mm:
		var M: Dictionary = _mm[k]
		if M.mmi: (M.mmi as MultiMeshInstance3D).multimesh.visible_instance_count = M.n
