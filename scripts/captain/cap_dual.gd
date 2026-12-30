class_name CapDual
extends RefCounted
## The twin katanas' TwinCuts (V6.2 batch 47/48, game.js 39459-39588; the axes' random flurry that lived here gave way to CapAxe). The right
## blade cuts as the single katana's flurry; the left answers by chance: cross (the mirror, a beat behind: an X), chase (the same line a
## beat later: two trails), guard (held high and forward). The finisher comes down with both.

@warning_ignore("shadowed_global_identifier") const CapMoves := preload("res://scripts/captain/cap_moves.gd")
@warning_ignore("shadowed_global_identifier") const CapPose := preload("res://scripts/captain/cap_pose.gd")

const TWIN := { K = 8, lag = { cross = 0.2, chase = 0.42, guard = 0.0 }, w = { cross = 3.4, chase = 3.6, guard = 2.2 },
	dy = { cross = -0.15, chase = -0.08 }, both = 0.78, solo = 1.15 }

static var t_last := ""
static var t_last2 := ""

static func _sat(v: float) -> float: return clampf(v, 0.0, 1.0)

# ================================================================= the twin katanas
## a move's right-hand pose t seconds after its wind-up (from M.from through its keys)
static func _at(M: Dictionary, t: float, out: CapPose) -> CapPose:
	var prev: CapPose = M.from
	var t0 := 0.0
	for s in M.segs:
		if t < t0 + s.d: return out.lerp_from(prev, s.to, CapMoves.ease_k(s.ez, _sat((t - t0) / s.d)))
		t0 += s.d; prev = s.to
	return out.copy_from(prev)

static func _left(kind: String, R: Dictionary, t: float, ln: float, u: float, out: CapPose) -> void:
	if kind == "guard":
		var G: CapPose = CapMoves.CP.kkGuard
		var b := sin(u * PI)
		out.free = Vector3(G.free.x - 0.06 * b, G.free.y + 0.12 + 0.04 * b, G.free.z + 0.04 * b); out.qL = G.qL
		return
	var p := _at(R, clampf(t - TWIN.lag[kind] * ln, 0.0, ln), CapPose.new())
	if kind == "cross":
		out.free = Vector3(-p.h.x, p.h.y + TWIN.dy.cross, p.h.z + 0.03); out.qL = Quaternion(p.q.x, -p.q.y, -p.q.z, p.q.w)
	else:
		out.free = Vector3(p.h.x, p.h.y + TWIN.dy.chase, p.h.z - 0.05); out.qL = p.q

static func twin_next(first: bool, low: bool, fin: bool, set_: Array) -> Dictionary:
	if first: t_last = ""; t_last2 = ""
	var R: Dictionary = set_[3] if fin else CapMoves.flurry_next(first, low)
	var kind := "cross" if fin else ""
	if kind == "":
		var tot := 0.0
		var W := {}
		for k in ["cross", "chase", "guard"]:
			var w: float = TWIN.w[k]
			if k == "guard" and (first or t_last == "guard"): w = 0.0
			if k == t_last and k == t_last2: w = 0.0
			W[k] = w; tot += w
		var r := randf() * tot
		for k in W:
			r -= W[k]
			if r <= 0.0 and W[k] > 0.0:
				kind = k; break
		if kind == "": kind = "cross"
	t_last2 = t_last; t_last = kind
	var ln: float = R.strikeEnd - R.a
	var lagT: float = TWIN.lag[kind] * ln
	var T := ln + lagT
	var K: int = TWIN.K
	var keys := []
	for n in K + 1:
		var k := CapPose.new()
		var t := T * n / K
		_at(R, minf(t, ln), k)
		k.L = 0.0
		_left(kind, R, t, ln, float(n) / K, k)
		keys.append(k)
	var M := { id = "twin", name = "Twin Cut", flurry = 1, kind = kind, from = keys[0], a = R.a, r = R.r, step = R.step, wide = 1, turn = 0.0,
		dmg = float(R.dmg) * (TWIN.solo if kind == "guard" else TWIN.both) }
	if fin: M.heavy = 1
	var segs := []
	var segT := []
	var tt: float = M.a
	for n in range(1, K + 1):
		segs.append({ to = keys[n], d = T / K, ez = CapMoves.Ez.LINEAR })
		segT.append(tt); tt += T / K
	M.segs = segs; M.segT = segT
	M.strikeEnd = tt; M.dur = tt + M.r; M.hitT0 = R.hitT0; M.hitT1 = minf(tt, R.hitT1 + lagT)
	return M
