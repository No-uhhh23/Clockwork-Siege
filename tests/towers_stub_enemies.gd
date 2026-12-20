extends Node
## Test stand-in for the Enemies autoload (thread 2), with the same snake_case API Combat / Towers call:
## damage, kill, for_radius, find, nearest_n, list, key_world, at_castle_n. Dummies walk a straight line (or stand) and never hurt.

class DummyFoe extends RefCounted:
	var x := 0.0; var y := 0.0; var z := 0.0; var yaw := 0.0; var hp := 1e9; var max_hp := 1e9; var plates := 0.0
	var def := {"center": 0.6, "rad": 0.8, "size": "M", "speed": 0.0}
	var alive := true; var uid := 0; var scale := 1.0; var s := 0.0; var smoke := false; var reveal_t := 0.0
	var kite := false; var boss := false; var untargetable := false; var big := false
	var vx := 0.0; var vz := 0.0; var dealt := 0.0
	var node: Node3D

var list: Array = []
var at_castle_n := 0
var total := 0.0
var kills := 0
var _uid := 0
var use_crit := true   # the DPS test turns crits off (they are a plain multiplier; luck made it flaky)

func spawn(p: Vector3, d: Dictionary = {}, vel := Vector3.ZERO, hp := 1e9) -> DummyFoe:
	var e := DummyFoe.new(); e.x = p.x; e.y = p.y; e.z = p.z; e.hp = hp; e.max_hp = hp; _uid += 1; e.uid = _uid
	e.def = e.def.duplicate(); e.def.merge(d, true)
	e.vx = vel.x; e.vz = vel.z; e.def.speed = vel.length(); e.yaw = atan2(vel.x, vel.z)
	list.append(e)
	return e

func step(dt: float) -> void:
	for e in list:
		if not e.alive: continue
		var k := 0.0 if KsU.f(e, &"stun_t") > 0 else 1.0
		e.x += e.vx * dt * k; e.z += e.vz * dt * k
		if e.has_meta(&"stun_t"): e.set_meta(&"stun_t", maxf(0, e.get_meta(&"stun_t") - dt))
		if e.node: e.node.position = Vector3(e.x, e.y, e.z); e.node.rotation.y = e.yaw
	list = list.filter(func(e): return e.alive)

func damage(e: Variant, amt: float, _dtype: String, src: Variant, opts := {}) -> float:
	if not e.alive or not (amt > 0): return 0.0
	var c := float(opts.get("crit", 0.0)) if opts.get("crit") != null else 0.0
	var d := amt * (c if c > 0 and use_crit else 1.0)
	d = minf(d, e.hp)
	e.hp -= d; e.dealt += d; total += d
	if src is Object and src.has_method(&"credit"): src.credit(d, e, opts.get("dot", false))
	if e.hp <= 0: kill(e, src)
	return d

func kill(e: Variant, src: Variant, _opts := {}) -> void:
	if not e.alive: return
	e.alive = false; kills += 1
	if e.node: e.node.queue_free()
	if src is Object and src.has_method(&"on_kill"): src.on_kill(e)

func for_radius(x: float, z: float, r: float, fn: Callable) -> void:
	for e in list.duplicate():
		if not e.alive: continue
		var rr: float = r + e.def.rad * 0.5
		if (e.x - x) ** 2 + (e.z - z) ** 2 <= rr * rr: fn.call(e)

func find(x: float, z: float, r: float, mode: String, opts := {}) -> Variant:
	var best: Variant = null; var bv := -INF
	var ex: Variant = opts.get("exclude"); var aim: Variant = opts.get("aim")
	for e in list:
		if not e.alive or e.untargetable: continue
		if (e.x - x) ** 2 + (e.z - z) ** 2 > (r + e.def.rad * 0.5) ** 2: continue
		if ex is Dictionary and ex.has(e): continue
		if opts.get("min_r") and (e.x - x) ** 2 + (e.z - z) ** 2 < float(opts.min_r) ** 2: continue
		if aim is Object and aim.has_method(&"can_aim") and not aim.can_aim(e): continue
		var v: float = e.hp if mode == "strong" else -((e.x - x) ** 2 + (e.z - z) ** 2) if mode == "close" else e.s
		if v > bv: bv = v; best = e
	return best

func nearest_n(x: float, z: float, r: float, n: int, exclude: Variant, _detect: bool) -> Array:
	var arr: Array = []
	for_radius(x, z, r, func(e):
		if exclude is Dictionary and exclude.has(e): return
		arr.append([(e.x - x) ** 2 + (e.z - z) ** 2, e]))
	arr.sort_custom(func(a, b): return a[0] < b[0])
	return arr.slice(0, n).map(func(a): return a[1])

func key_world(e: Variant) -> Vector3: return Vector3(e.x, e.y + 1.2, e.z - 0.5)
