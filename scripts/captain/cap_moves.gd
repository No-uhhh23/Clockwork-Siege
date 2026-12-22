class_name CapMoves
extends RefCounted
## The captain's keyframed sword work (V6.2 section 28b, game.js 39212-39600), loaded from the exported tables:
## data/cp.json (CP: the key poses), data/moves.json (MOVES: the sets), data/special.json (SPECIAL: iai, dashes, landings).
## A move: {a: wind-up s, from: CapPose, segs: [{to, d, ez}], hit: [first, last seg], r: recovery s, dmg, step, heavy, wide,
## quake, segT, strikeEnd, dur, hitT0, hitT1}. Easings E_IN / E_OUT / E_IO are V6.2's.

@warning_ignore("shadowed_global_identifier") const CapPose := preload("res://scripts/captain/cap_pose.gd")

enum Ez { IN, OUT, IO, SNAP, LINEAR }
## batch 38/39: the katana flurry (FlurryMoves)
const FLURRY := { a0 = 0.1, a = 0.05, d1 = 0.06, d2 = 0.085, r = 0.3, dmg = 1.25, step = 0.55, grace = 0.16, minFin = 2 }
## batch 26: seconds (real time) LMB must be held to count as a hold
const CAP_HOLD := 0.22

static var CP := {}          # name -> CapPose
static var MOVES := {}       # set -> Array of moves (plungeLand: one move)
static var SPECIAL := {}     # name -> move
static var _loaded := false

static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	var cp: Dictionary = KsData.table("cp")
	for k in cp:
		CP[k] = CapPose.from_json(cp[k])
	var mv: Dictionary = KsData.table("moves")
	for set_name in mv:
		var v = mv[set_name]
		if v is Array:
			var arr := []
			for m in v:
				arr.append(_move(m))
			MOVES[set_name] = arr
		elif v is Dictionary:
			MOVES[set_name] = _move(v)
	var sp: Dictionary = KsData.table("special")
	for k in sp:
		SPECIAL[k] = _move(sp[k])

static func _ez(f) -> int:
	var s := str(f.get("__fn", "")) if f is Dictionary else ""
	if s.contains("1 - Math.pow(1 - t, 3)"): return Ez.OUT
	if s.contains("(3 - 2 * t)"): return Ez.IO
	if s.contains("t * t * t"): return Ez.IN
	if s.contains("Math.pow(-2 * t + 2, 3)"): return Ez.SNAP
	return Ez.LINEAR

static func _move(m: Dictionary) -> Dictionary:
	var o := m.duplicate(true)
	o.from = CapPose.from_json(m.from)
	var segs := []
	for s in m.segs:
		segs.append({ to = CapPose.from_json(s.to), d = float(s.d), ez = _ez(s.get("ez")) })
	o.segs = segs
	_timing(o)
	return o

## segT / strikeEnd / dur / hitT0 / hitT1 from a, segs, r (V6.2 does this once per move at load)
static func _timing(o: Dictionary) -> void:
	var t: float = o.a
	var segT := []
	for s in o.segs:
		segT.append(t)
		t += s.d
	o.segT = segT
	o.strikeEnd = t
	o.dur = t + float(o.get("r", 0.3))
	if o.has("hit") and o.hit is Array and o.hit.size() == 2:
		o.hitT0 = segT[int(o.hit[0])]
		o.hitT1 = segT[int(o.hit[1])] + o.segs[int(o.hit[1])].d

static func ease_k(kind: int, t: float) -> float:
	match kind:
		Ez.IN: return t * t * t
		Ez.OUT: return 1.0 - pow(1.0 - t, 3.0)
		Ez.IO: return t * t * (3.0 - 2.0 * t)
		Ez.SNAP: return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) / 2.0
	return t

static func e_io(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)

## capSample: the pose of move M at time t (wind-up from start, the keyed strike, then the follow-through held a beat and eased to rest)
static func sample(M: Dictionary, t: float, start: CapPose, rest: CapPose, out: CapPose) -> CapPose:
	var a: float = M.a
	if t < a:
		return out.lerp_from(start, M.from, e_io(t / a if a > 0.0 else 1.0))
	var prev: CapPose = M.from
	var segs: Array = M.segs
	for i in segs.size():
		var s: Dictionary = segs[i]
		var t0: float = M.segT[i]
		if t < t0 + s.d:
			return out.lerp_from(prev, s.to, ease_k(s.ez, (t - t0) / s.d))
		prev = s.to
	var k := clampf((t - float(M.strikeEnd)) / maxf(0.01, float(M.r)), 0.0, 1.0)
	return out.lerp_from(prev, rest, e_io(clampf((k - 0.3) / 0.7, 0.0, 1.0)))

# ---------------- the flurry (batch 38/39): every click a cut at a fresh angle, the side a coin toss ----------------
static var _pool := []
static var _pi := 0
static var _th := 0.0
static var _th2 := 9.0
static var _mir := false

static func flurry_pose(src: CapPose, th: float, mir: bool, out: CapPose) -> CapPose:
	out.copy_from(src)
	var py := 1.22
	var hx := out.h.x
	var hy := out.h.y - py
	if mir:
		hx = -hx
		out.q = Quaternion(out.q.x, -out.q.y, -out.q.z, out.q.w)
		out.spYaw = -out.spYaw; out.hipYaw = -out.hipYaw; out.spRoll = -out.spRoll
	var c := cos(th)
	var s := sin(th)
	out.h = Vector3(hx * c - hy * s, maxf(0.78, py + hx * s + hy * c), out.h.z)
	out.q = Quaternion(Vector3(0, 0, 1), th) * out.q
	out.spRoll += -th * 0.14
	out.spPitch += absf(th) * 0.06
	return out

## FlurryMoves.next: tgt_low = the foe is small and low (draws steeper cuts)
static func flurry_next(first: bool, tgt_low: bool) -> Dictionary:
	if _pool.is_empty():
		for k in 3:
			_pool.append({ id = "flurry", name = "Flurry", flurry = 1, from = CapPose.new(),
				segs = [{ to = CapPose.new(), d = FLURRY.d1, ez = Ez.IN }, { to = CapPose.new(), d = FLURRY.d2, ez = Ez.OUT }],
				hit = [0, 1], r = FLURRY.r, dmg = FLURRY.dmg, step = FLURRY.step, sfx = "whoosh" })
	_pi = (_pi + 1) % _pool.size()
	var m: Dictionary = _pool[_pi]
	var th := 0.0
	for tries in 10:
		th = randf_range(-1.0, 1.0) * 1.35
		if tgt_low and absf(th) < 0.55:
			continue
		if absf(th - _th) > 0.45 and absf(th - _th2) > 0.3:
			break
	_th2 = _th
	_th = th
	_mir = randf() < 0.5 if first else (not _mir if randf() < 0.6 else _mir)
	flurry_pose(CP.yoko0, th, _mir, m.from)
	flurry_pose(CP.yoko1, th, _mir, m.segs[0].to)
	flurry_pose(CP.yoko2, th, _mir, m.segs[1].to)
	m.a = FLURRY.a0 if first else FLURRY.a
	m.wide = 1 if absf(th) < 0.45 else 0
	var tk := 0.85 + randf() * 0.3
	m.segs[0].d = FLURRY.d1 * tk
	m.segs[1].d = FLURRY.d2 * tk
	_timing(m)
	return m
