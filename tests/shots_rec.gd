extends "res://scripts/combat/combat.gd"
## tests/shots_test.gd's Combat: the step's callbacks only write down what they were handed (no damage, FX or sound), so the
## GDScript step and the C++ step (KsShots) can be run from the same shots and compared call by call.
var rec: Array = []
var pidx := {}

func _i(p: Variant) -> int: return int(pidx.get(p, -1))

func hit_enemy(p: Object, e: Variant, hx: float, hy: float, hz: float) -> float:
	rec.append(["hit", _i(p), e.get_instance_id(), hx, hy, hz])
	p.hit[e] = true
	if p.pierce >= 50 and p.homing <= 0:
		p.vy = 0; var l := maxf(1e-6, KsU.hyp(p.vx, p.vz)); p.vx = p.vx / l * p.speed; p.vz = p.vz / l * p.speed
	p.pierce -= 1
	if p.pierce <= 0:
		if p.end_blast: end_blast(p)
		p.alive = false
	return 0.0
func detonate(p: Object, x: float, y: float, z: float) -> void: rec.append(["det", _i(p), x, y, z])
func end_blast(p: Object) -> void: rec.append(["eb", _i(p), p.x, p.y, p.z])
func in_ground(p: Object, ox: float, oy: float, oz: float) -> void: rec.append(["ig", _i(p), ox, oy, oz, p.x, p.y, p.z, p.vx, p.vy, p.vz]); p.alive = false
func wave_step(p: Object, ox: float, oy: float, oz: float) -> void: rec.append(["wv", _i(p), ox, oy, oz, p.x, p.y, p.z])
func _trail(p: Object) -> void: rec.append(["tr", _i(p), p.x, p.y, p.z, p.vx, p.vy, p.vz, p.trail_t])
func _tracer(p: Object, ox: float, oy: float, oz: float) -> void: rec.append(["tc", _i(p), ox, oy, oz, p.x, p.y, p.z])
func _rock_step(p: Object, ox: float, oy: float, oz: float) -> bool:
	var r := _rock_hit(p.x, p.y, p.z); rec.append(["rk", _i(p), r, ox, oy, oz, p.x, p.y, p.z])
	if r: p.alive = false
	return r
func _home(p: Object, dt: float) -> void:
	super(p, dt)
func _big_try(p: Object, e: Variant, bx: float, bz: float, reach: float, ox: float, oy: float, oz: float, sy: float) -> bool:
	rec.append(["bt", _i(p), e.get_instance_id(), bx, bz, reach, ox, oy, oz, sy])
	return super(p, e, bx, bz, reach, ox, oy, oz, sy)
