class_name CapDual
extends RefCounted
## Two-handed and twin flurries (V6.2 batch 47/48, game.js 39459-39588).
## DualFlurry: the axes (one or two) and, in V6.2 before batch 48, the twin katanas. No list of moves: every click writes the next few
## tenths of a second on the spot. Each hand sends its blade round on an arc of its own at an angle picked by chance, level or rising,
## starting wherever the last one left that hand. In between, by chance: both across at once, a burst of hacks, a full turn with the arms
## out, a low spin, a leaping uppercut.
## TwinCuts: the twin katanas. The right blade cuts as the single katana's flurry; the left answers by chance: cross (the mirror, a beat
## behind: an X), chase (the same line a beat later: two trails), guard (held high and forward). The finisher comes down with both.

@warning_ignore("shadowed_global_identifier") const CapMoves := preload("res://scripts/captain/cap_moves.gd")
@warning_ignore("shadowed_global_identifier") const CapPose := preload("res://scripts/captain/cap_pose.gd")

const DFL := { K = 6, a0 = 0.07, a = 0.025, r = 0.26,
	kinds = {
		one = { T = 0.27, dmg = 1.4, step = 1.0, w = [5.0, 0.0, 0.0] },
		weave = { T = 0.31, dmg = 0.74, step = 0.8, w = [0.0, 5.0, 4.4] },
		cross = { T = 0.26, dmg = 1.25, step = 1.0, w = [0.0, 2.6, 3.0] },
		hack = { T = 0.36, dmg = 0.5, step = 1.3, w = [0.0, 1.5, 0.7] },
		spin = { T = 0.4, dmg = 0.8, step = 0.9, w = [1.3, 1.5, 2.0] },
		low = { T = 0.4, dmg = 0.75, step = 0.7, w = [0.7, 1.0, 0.8] },
		rise = { T = 0.31, dmg = 1.5, step = 1.1, w = [0.9, 1.0, 1.1] },
	} }
const KIND_ORDER := ["one", "weave", "cross", "hack", "spin", "low", "rise"]
const TWIN := { K = 8, lag = { cross = 0.2, chase = 0.42, guard = 0.0 }, w = { cross = 3.4, chase = 3.6, guard = 2.2 },
	dy = { cross = -0.15, chase = -0.08 }, both = 0.78, solo = 1.15 }

static var sR := -1
static var sL := 1
static var sO := -1
static var last := ""
static var last2 := ""
static var lead := 1
static var foot := 1
static var t_last := ""
static var t_last2 := ""

static func _rnd(a: float, b: float) -> float: return a + randf() * (b - a)
static func _sat(v: float) -> float: return clampf(v, 0.0, 1.0)
static func _eout(t: float) -> float: return 1.0 - pow(1.0 - t, 3.0)

## where a hand and its blade are on the way round: side -1 right hand, 1 left, 0 both on one haft; to 1 = toward his left;
## rise = how steeply it climbs; ph -1.7 (behind, where it comes from) .. 0 (ahead) .. 1.7 (behind, where it goes). Returns [h, q].
static func arc(side: int, to: float, rise: float, ph: float, y: float, long: bool) -> Array:
	var D := rise if to > 0.0 else PI - rise
	var cx := cos(D); var cy := sin(D); var c := cos(ph); var s := sin(ph)
	var fy := 0.14 if long else 0.03
	var sx := s * cx
	var cross := maxf(0.0, -side * sx)
	var wx := (0.4 if sx * side > 0.0 else 0.3) if side != 0 else 0.26
	var h := Vector3(side * 0.13 + wx * sx, maxf(0.8, y + 0.3 * s * cy), 0.15 + 0.3 * maxf(-0.35, c) + 0.22 * cross)
	var by := c * fy + s * cy
	var q := CapPose.quat(Vector3(sx, maxf(-0.35, by) if long else by, c), Vector3(c * cx, c * cy - s * fy, -s))
	return [h, q]

## a hand's pose at time t given its arcs L = [{t0, t1, to, rise, y, a0, a1}]. Returns [h, q].
static func hand(side: int, L: Array, t: float, T: float, h0: Vector3, q0: Quaternion, long: bool) -> Array:
	var e = null
	var p = null
	for i in L.size():
		var x: Dictionary = L[i]
		if t <= x.t1 or i == L.size() - 1:
			e = x; break
		p = x
	if e == null: return [h0, q0]
	if t < e.t0:   # on its way to where the arc begins
		var ps: float = p.t1 if p != null else 0.0
		var u := CapMoves.e_io(_sat((t - ps) / maxf(0.01, e.t0 - ps)))
		var a: Array = arc(side, p.to, p.rise, p.a1, p.y, long) if p != null else [h0, q0]
		var b: Array = arc(side, e.to, e.rise, e.a0, e.y, long)
		return [a[0].lerp(b[0], u), a[1].slerp(b[1], u)]
	var u2 := _sat((t - e.t0) / (e.t1 - e.t0))
	var k := u2 * 0.45 + 0.55 * CapMoves.e_io(u2)
	var ph: float = e.a0 + (e.a1 - e.a0) * k + (0.35 * (t - e.t1) / maxf(0.05, T - e.t1) if t > e.t1 else 0.0)
	var o: Array = arc(side, e.to, e.rise, ph, e.y, long)
	if p == null and e.t0 <= 0.0 and u2 < 0.4:   # out of wherever the last one left it
		var w := CapMoves.e_io(u2 / 0.4)
		return [h0.lerp(o[0], w), q0.slerp(o[1], w)]
	return o

## the next double-flurry cut. mode: 0 one axe, 1 twin axes, 2 twin katanas. P = his pose now; air = in the air
static func next(first: bool, low: bool, mode: int, fin: bool, P: CapPose, air: bool) -> Dictionary:
	var long := mode == 2
	if first:
		sR = -1; sL = 1; sO = -1 if randf() < 0.5 else 1; last = ""; last2 = ""
	var kind := "cross" if fin else ""
	if kind == "":
		var tot := 0.0
		var W := []
		for kk in KIND_ORDER:
			var w: float = DFL.kinds[kk].w[mode]
			if kk != "weave" and kk != "one" and (kk == last or (kk == last2 and kk != "cross")): w = 0.0
			if first and (kk == "rise" or kk == "low"): w = 0.0
			if kk == "low" and low: w *= 2.0
			if kk == "rise" and air: w = 0.0
			W.append([kk, w]); tot += w
		var r := randf() * tot
		for x in W:
			r -= x[1]
			if r <= 0.0 and x[1] > 0.0:
				kind = x[0]; break
		if kind == "": kind = "weave" if mode else "one"
	last2 = last; last = kind
	var D: Dictionary = DFL.kinds[kind]
	var T: float = D.T * _rnd(0.88, 1.12) * (1.08 if long else 1.0)
	var R := []
	var L := []
	var y0 := 1.0 if low else 1.2
	var add := func(list: Array, side: int, to: int, t0: float, t1: float, o := {}) -> void:
		var open := to * side > 0 if side != 0 else true
		var rise: float = o.rise if o.has("rise") else (_rnd(-0.06, 0.14) if randf() < 0.35 else _rnd(0.2, 0.85))
		list.append({ t0 = t0 * T, t1 = t1 * T, to = float(to), rise = rise, y = float(o.get("y", y0)) + _rnd(-0.07, 0.07),
			a0 = o.a0 if o.has("a0") else ((-1.2 if open else -1.7) if side != 0 else -1.55),
			a1 = o.a1 if o.has("a1") else ((1.7 if open else 1.2) if side != 0 else 1.55) })
	var R_ := func(t0: float, t1: float, o := {}) -> void:
		sR = -sR; add.call(R, -1, sR, t0, t1, o)
	var L_ := func(t0: float, t1: float, o := {}) -> void:
		sL = -sL; add.call(L, 1, sL, t0, t1, o)
	var turn := 0.0; var hipY := -0.1; var pit := _rnd(0.04, 0.2); var leg := 0.4; var hop := 0.0
	var fling = null; var heavy := 0; var multi = null; var spin_out := 0
	match kind:
		"one":
			sO = -sO; add.call(R, 0, sO, 0.0, 1.0)
		"weave":
			lead = -lead
			if lead > 0: R_.call(0.0, 0.62); L_.call(0.36, 1.0)
			else: L_.call(0.0, 0.62); R_.call(0.36, 1.0)
			multi = [3]
		"cross":
			if (sL != 1) if sR == -1 else (sL != -1): sL = -sR
			var up := 0.5 if fin else _rnd(0.05, 0.8)
			R_.call(0.0, 0.9, { y = 1.3, rise = up }); L_.call(0.06, 0.96, { y = 1.12, rise = up * _rnd(0.7, 1.1) })
			if fin: heavy = 1; hipY = -0.2
		"hack":
			for seg in [[0.0, 0.3, true], [0.22, 0.54, false], [0.46, 0.78, true], [0.68, 1.0, false]]:
				var o := { rise = _rnd(-0.08, 0.35), a0 = -0.95, a1 = 0.85 }
				if seg[2]: R_.call(seg[0], seg[1], o)
				else: L_.call(seg[0], seg[1], o)
			multi = [1, 3, 4]; pit = 0.22
		"spin", "low":
			spin_out = 1 if randf() < 0.5 else -1
			turn = spin_out * TAU; multi = [2, 4]
			if kind == "low": hipY = -0.34; pit = 0.34; leg = 0.9; fling = { d = 1.0, h = 0.9 }
			sR = -1; sL = 1
		"rise":
			if mode:
				sR = -1; sL = 1
				R_.call(0.0, 1.0, { rise = 1.2, a0 = -1.45, a1 = 1.15, y = 1.16 }); L_.call(0.05, 1.0, { rise = 1.2, a0 = -1.45, a1 = 1.15, y = 1.16 })
			else:
				sO = -sO; add.call(R, 0, sO, 0.0, 1.0, { rise = 1.15 })
			hop = 4.4; heavy = 1; fling = { d = 0.9, h = 1.9 }
	# the keys
	if randf() < 0.7: foot = -foot
	var st := foot
	var rr := _rnd(-0.1, 0.1)
	var S0 := P.duplicate_pose()
	var h0 := P.h; var q0 := P.q; var fh0 := P.free; var fq0 := P.qL
	var keys := []
	var K: int = DFL.K
	for n in K + 1:
		var k := CapPose.new()
		var t := T * n / K
		var u := float(n) / K
		var w := CapMoves.e_io(_sat(u * 2.0))
		if spin_out != 0:   # arms out, the edges leading the turn
			var tl := 0.12 * sin(u * 6.0 + rr * 20.0)
			var lo := 0.86 if kind == "low" else 1.22
			var e := float(spin_out)
			k.q = CapPose.quat(Vector3(-0.97, (0.1 if long else 0.02) + tl, 0.12), Vector3(0.1, 0, e))
			k.qL = CapPose.quat(Vector3(0.97, (0.1 if long else 0.02) - tl, 0.12), Vector3(0.1, 0, -e))
			k.h = Vector3(-0.56, lo, 0.1); k.free = Vector3(0.56, lo + tl * 0.4, 0.1)
			if not mode:
				k.h = Vector3(-0.06, lo, 0.42); k.q = CapPose.quat(Vector3(-0.25 * e, 0.03, 1), Vector3(e, 0, 0.1))
			var b := _eout(_sat(u * 3.2))
			k.h = h0.lerp(k.h, b); k.q = q0.slerp(k.q, b); k.free = fh0.lerp(k.free, b); k.qL = fq0.slerp(k.qL, b)
		else:
			var hr: Array = hand(-1 if mode else 0, R, t, T, h0, q0, long)
			k.h = hr[0]; k.q = hr[1]
			if mode:
				var hl: Array = hand(1, L, t, T, fh0, fq0, long)
				k.free = hl[0]; k.qL = hl[1]
		var hx: float = (k.h.x + k.free.x) / 2.0 if mode else k.h.x
		k.L = 0.0 if mode else 1.0; k.gl = 0.0
		k.spYaw = -0.25 * spin_out * sin(u * 3.1) if spin_out else clampf(-(2.4 if mode else 2.1) * hx, -0.8, 0.8)
		k.hipYaw = k.spYaw * 0.35
		k.spPitch = lerpf(S0.spPitch, pit - (0.4 * u if kind == "rise" else 0.0), w)
		k.spRoll = lerpf(S0.spRoll, rr + (-0.1 * spin_out if spin_out else 0.0), w)
		k.hipPitch = 0.0; k.headPitch = -0.15 * u if kind == "rise" else 0.0
		k.hipY = lerpf(S0.hipY, -0.3 if n < 2 else 0.04, w) if kind == "rise" else lerpf(S0.hipY, hipY + (-0.02 if n % 2 else 0.01), w)
		var A := [-0.36, 0.34 + leg * 0.2, 0.42, 0.3 + leg * 0.2] if st > 0 else [0.42, 0.3 + leg * 0.2, -0.36, 0.34 + leg * 0.2]
		if kind == "low": A[1] += 0.45; A[3] += 0.5; A[0] -= 0.3; A[2] += 0.25
		var pss := sin(PI * _sat(u * 1.6)) * 0.35
		k.lt = lerpf(S0.lt, A[0], w); k.lk = lerpf(S0.lk, A[1], w) + (pss if st < 0 else 0.0)
		k.rt = lerpf(S0.rt, A[2], w); k.rk = lerpf(S0.rk, A[3], w) + (pss if st > 0 else 0.0)
		k.la = 0.17 if kind == "low" or spin_out else 0.11; k.ra = k.la
		k.lf = 0.4 if kind == "rise" and u > 0.5 else 0.0; k.rf = k.lf
		keys.append(k)
	var M := { id = "flurry", name = "Flurry", kind = kind, from = keys[0], a = DFL.a0 if first else DFL.a,
		dmg = D.dmg * (2.0 if fin else 1.0) * (1.0 if mode else 1.3), step = D.step, r = 0.4 if fin else DFL.r, turn = turn, wide = 1 }
	if hop > 0.0: M.hopUp = hop
	if fling != null: M.fling = fling
	if heavy: M.heavy = 1
	if multi != null: M.multi = multi
	var segs := []
	var segT := []
	var tt: float = M.a
	for n in range(1, K + 1):
		segs.append({ to = keys[n], d = T / K, ez = CapMoves.Ez.LINEAR })
		segT.append(tt); tt += T / K
	M.segs = segs; M.segT = segT
	M.strikeEnd = tt; M.dur = tt + M.r; M.hitT0 = segT[0]; M.hitT1 = tt
	return M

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
