extends Node
## Autoload `Nav`: the hidden navigation grid (V6.2 section 07 NAV, game.js 7635-7916), ported 1:1.
## No roads: at load the field is rasterised into a 1 m grid (water, groves, rock outcrops and tower pads are solid; bridges
## are the only way over a river), each open cell's clearance is measured, and Dijkstra runs from the castle wall three times
## with slightly different "terrain moods". Tracing downhill from every camp gives 2-3 gently meandering routes per camp,
## each extended by a long approach march from beyond the hills.
## Results:
##   Nav.routes   [{si, pts: PackedVector2Array, ext_n}]   what V6.2 turned into GamePaths (World.paths)
##   Nav.dist     the first distance field (metres-ish of cost to the wall), the FLOW FIELD: Nav.flow(x, z) = downhill dir
##   Nav.blocked / Nav.clr, is_blocked(x, z), clear_at(x, z)
## Call order is World.build -> Nav.build(World) -> Nav.make_paths(World). Rebuild after the plots change (bought posts).

const CS := 1.0
const X0 := -80.0
const Z0 := -80.0
const N := 161

var blocked := PackedByteArray()
var clr := PackedFloat32Array()
var dist := PackedFloat32Array()
var fields: Array = []
var routes: Array = []
var ms := 0.0

func idx(x: float, z: float) -> int:
	var i := roundi((x - X0) / CS); var j := roundi((z - Z0) / CS)
	if i < 0 or j < 0 or i >= N or j >= N:
		return -1
	return j * N + i

func clear_at(x: float, z: float) -> float:
	var k := idx(x, z)
	return 0.0 if k < 0 or clr.is_empty() else clr[k]

func is_blocked(x: float, z: float) -> bool:
	var k := idx(x, z)
	return true if k < 0 or blocked.is_empty() else blocked[k] == 1

## The flow field: the unit direction (x, z) a foe at (x, z) walks to get downhill on Nav.dist toward the castle wall
## (Vector2.ZERO at the wall or off the grid). Steers around anything solid.
func flow(x: float, z: float, field := 0) -> Vector2:
	var D: PackedFloat32Array = fields[field] if field < fields.size() else dist
	var k := idx(x, z)
	if k < 0 or D.is_empty() or not is_finite(D[k]):
		return Vector2(-x, -z).normalized()   # off the grid or inside something solid: straight for the castle
	if D[k] <= 0.0:
		return Vector2.ZERO
	var i := k % N; var j := k / N
	var best := D[k]; var bd := Vector2.ZERO
	for dj in [-1, 0, 1]:
		for di in [-1, 0, 1]:
			if di == 0 and dj == 0:
				continue
			var ii: int = i + di; var jj: int = j + dj
			if ii < 0 or jj < 0 or ii >= N or jj >= N:
				continue
			var v := D[jj * N + ii]
			if v < best:
				best = v; bd = Vector2(di, dj)
	return bd.normalized()

func build(W) -> Array:
	var t0 := Time.get_ticks_usec()
	var nat := KsMath.nat()
	if nat:
		var r: Array = nat.nav(W, W.map, W.PLAY.r + 3.0, W.R_WALL + 0.5, W.map_seed)
		blocked = r[0]; clr = r[1]; fields = r[2]
	else: _fields_gd(W)
	dist = fields[0]
	_routes(W)
	ms = (Time.get_ticks_usec() - t0) / 1000.0
	return routes

## blocked, clr and the three distance fields. KsLoad.nav (native/src/ks_load.cpp) does the same: change both, then load_test
func _fields_gd(W) -> void:
	var NN := N * N
	var B := PackedByteArray(); B.resize(NN)
	var mp: Dictionary = W.map
	var r_lim: float = W.PLAY.r + 3.0
	for j in N:
		for i in N:
			var x := X0 + i * CS; var z := Z0 + j * CS; var k := j * N + i
			if sqrt(x * x + z * z) > r_lim:
				B[k] = 1; continue
			if W.on_bridge(x, z):
				continue
			var b := 0
			for rv in W.rivers:
				if W.river_dist(rv, x, z) < rv.w + 1.3:
					b = 1; break
			if not b:
				for lk in W.lakes:
					if W.lake_dist(lk, x, z) < 1.2:
						b = 1; break
			if not b:
				for g in mp.get("groves", []):
					if Vector2(x - g[0], z - g[1]).length() < g[2] + 0.4:
						b = 1; break
			if not b:
				for g in mp.get("rocks", []):
					if Vector2(x - g[0], z - g[1]).length() < g[2] + 0.5:
						b = 1; break
			if not b:
				for p in mp.plots:
					if Vector2(x - p[0], z - p[1]).length() < 3.7:
						b = 1; break
			B[k] = b
	blocked = B
	# clearance: two-pass chamfer distance transform
	var C := PackedFloat32Array(); C.resize(NN)
	for k in NN:
		C[k] = 0.0 if B[k] else 1e6
	var D1 := CS; var D2 := CS * sqrt(2.0)
	for j in N:
		for i in N:
			var k := j * N + i; var v := C[k]
			if i > 0: v = minf(v, C[k - 1] + D1)
			if j > 0:
				v = minf(v, C[k - N] + D1)
				if i > 0: v = minf(v, C[k - N - 1] + D2)
				if i < N - 1: v = minf(v, C[k - N + 1] + D2)
			C[k] = v
	for j in range(N - 1, -1, -1):
		for i in range(N - 1, -1, -1):
			var k := j * N + i; var v := C[k]
			if i < N - 1: v = minf(v, C[k + 1] + D1)
			if j < N - 1:
				v = minf(v, C[k + N] + D1)
				if i < N - 1: v = minf(v, C[k + N + 1] + D2)
				if i > 0: v = minf(v, C[k + N - 1] + D2)
			C[k] = v
	clr = C
	fields = []
	for v in 3:
		fields.append(_dijkstra(W, v))

## every camp's routes, traced down the distance fields
func _routes(W) -> void:
	routes = []
	var spawns: Array = W.map.spawns
	for si in spawns.size():
		var sp: Array = spawns[si]
		var mine: Array = []
		for v in 3:
			var pts = _trace(W, fields[v], sp[0], sp[1])
			if pts == null:
				continue
			var dup := false
			for o in mine:
				if _same_route(o, pts):
					dup = true; break
			if not dup:
				mine.append(pts)
		if mine.is_empty():
			push_error("nav: camp %d cannot reach the castle" % si)
			var l := Vector2(sp[0], sp[1]).length()
			mine.append(PackedVector2Array([Vector2(sp[0], sp[1]), Vector2(sp[0], sp[1]) * 0.5, Vector2(sp[0], sp[1]) / l * W.R_WALL]))
		var ext := _approach(W, sp[0], sp[1], si)
		for pts in mine:
			var all := ext.duplicate(); all.append_array(pts)
			routes.append({"si": si, "pts": all, "ext_n": ext.size()})

func _dijkstra(W, variant: int) -> PackedFloat32Array:
	var NN := N * N
	var B := blocked; var C := clr
	var noise := KsMath.Noise2D.new(W.map_seed * 31 + variant * 977 + 5)
	var cost := PackedFloat32Array(); cost.resize(NN)
	var fq := 0.07 if variant == 2 else 0.04
	var amp := 0.5 if variant == 0 else 2.6
	for j in N:
		for i in N:
			var k := j * N + i
			if B[k]:
				cost[k] = 1e9; continue
			var x := X0 + i * CS; var z := Z0 + j * CS; var c := C[k]
			var q := 1.0 + ((5.0 - c) * (5.0 - c) * 0.22 if c < 5.0 else 0.0)
			var hx: float = W.height(x + 1, z) - W.height(x - 1, z)
			var hz: float = W.height(x, z + 1) - W.height(x, z - 1)
			q += sqrt(hx * hx + hz * hz) * 1.5
			q += KsMath.fbm2(noise, x * fq, z * fq, 2) * amp
			cost[k] = q
	var D := PackedFloat32Array(); D.resize(NN); D.fill(INF)
	# binary heap of (d, k)
	var hk := PackedInt32Array(); hk.resize(NN * 4)
	var hd := PackedFloat32Array(); hd.resize(NN * 4)
	var hn := 0
	var wall: float = W.R_WALL + 0.5
	for j in N:
		for i in N:
			var x := X0 + i * CS; var z := Z0 + j * CS; var k := j * N + i
			if sqrt(x * x + z * z) <= wall:
				D[k] = 0.0
				# push
				var p := hn; hn += 1; hk[p] = k; hd[p] = 0.0
				while p > 0:
					var pp := (p - 1) >> 1
					if hd[pp] <= hd[p]: break
					var tk := hk[pp]; var td := hd[pp]; hk[pp] = hk[p]; hd[pp] = hd[p]; hk[p] = tk; hd[p] = td; p = pp
	var NB := [[1, 0, 1.0], [-1, 0, 1.0], [0, 1, 1.0], [0, -1, 1.0], [1, 1, sqrt(2.0)], [1, -1, sqrt(2.0)], [-1, 1, sqrt(2.0)], [-1, -1, sqrt(2.0)]]
	while hn > 0:
		var k := hk[0]; var d := hd[0]
		hn -= 1
		if hn > 0:
			hk[0] = hk[hn]; hd[0] = hd[hn]
			var p := 0
			while true:
				var l := p * 2 + 1; var r := l + 1; var m := p
				if l < hn and hd[l] < hd[m]: m = l
				if r < hn and hd[r] < hd[m]: m = r
				if m == p: break
				var tk := hk[m]; var td := hd[m]; hk[m] = hk[p]; hd[m] = hd[p]; hk[p] = tk; hd[p] = td; p = m
		if d > D[k]:
			continue
		var i := k % N; var j := k / N
		for nb in NB:
			var di: int = nb[0]; var dj: int = nb[1]
			var ii := i + di; var jj := j + dj
			if ii < 0 or jj < 0 or ii >= N or jj >= N:
				continue
			var k2 := jj * N + ii
			if B[k2]:
				continue
			if di and dj and (B[j * N + ii] or B[jj * N + i]):
				continue
			var nd: float = d + (cost[k] + cost[k2]) * 0.5 * nb[2] * CS
			if nd < D[k2]:
				D[k2] = nd
				var p := hn; hn += 1; hk[p] = k2; hd[p] = nd
				while p > 0:
					var pp := (p - 1) >> 1
					if hd[pp] <= hd[p]: break
					var tk := hk[pp]; var td := hd[pp]; hk[pp] = hk[p]; hd[pp] = hd[p]; hk[p] = tk; hd[p] = td; p = pp
	return D

## walk downhill on a distance field from (sx, sz) to the castle wall; smoothed control points or null
func _trace(W, D: PackedFloat32Array, sx: float, sz: float) -> Variant:
	var k := idx(sx, sz)
	if k < 0 or not is_finite(D[k]):
		var best := -1; var bd := 1e9
		for dj in range(-7, 8):
			for di in range(-7, 8):
				var k2 := idx(sx + di * CS, sz + dj * CS)
				if k2 >= 0 and is_finite(D[k2]) and di * di + dj * dj < bd:
					bd = di * di + dj * dj; best = k2
		if best < 0:
			return null
		k = best
	var raw: Array[Vector2] = [Vector2(sx, sz)]
	var guard := 0
	while D[k] > 0.0 and guard < 4000:
		guard += 1
		var i := k % N; var j := k / N
		var bk := -1; var bv := D[k]
		for dj in [-1, 0, 1]:
			for di in [-1, 0, 1]:
				if di == 0 and dj == 0: continue
				var ii: int = i + di; var jj: int = j + dj
				if ii < 0 or jj < 0 or ii >= N or jj >= N: continue
				var k2 := jj * N + ii
				if D[k2] < bv:
					bv = D[k2]; bk = k2
		if bk < 0: break
		k = bk
		raw.append(Vector2(X0 + (k % N) * CS, Z0 + (k / N) * CS))
	if D[k] > 0.0:
		return null
	# resample every 5 m, keeping bridge crossings exact (ends + middle on the bridge axis)
	var cum := PackedFloat32Array([0.0])
	for q in range(1, raw.size()):
		cum.append(cum[q - 1] + raw[q].distance_to(raw[q - 1]))
	var L := cum[cum.size() - 1]
	var at := func(s: float) -> Vector2:
		var q := 1
		while q < cum.size() - 1 and cum[q] < s: q += 1
		var f := (s - cum[q - 1]) / maxf(1e-6, cum[q] - cum[q - 1])
		return raw[q - 1].lerp(raw[q], f)
	var crossings: Array = []
	var cur = null
	for q in raw.size():
		var br = W.bridge_at(raw[q].x, raw[q].y, 0.2)
		if br and (cur == null or cur.br != br):
			cur = {"br": br, "s": cum[q], "q0": q, "q1": q, "laid": false}
			crossings.append(cur)
		elif br:
			cur.q1 = q
		else:
			cur = null
	var pts: Array[Vector2] = []
	var keep := {}
	var lay := func(c: Dictionary) -> void:
		var br: Dictionary = c.br
		var before := raw[maxi(0, c.q0 - 3)]; var after := raw[mini(raw.size() - 1, c.q1 + 3)]
		var ub: float = (before.x - br.x) * br.ax + (before.y - br.z) * br.az
		var ua: float = (after.x - br.x) * br.ax + (after.y - br.z) * br.az
		if signf(ub) == signf(ua): return
		var sg := 1.0 if ub < 0.0 else -1.0
		var ax: float = br.ax * sg; var az: float = br.az * sg
		var a := Vector2(br.x - ax * br.half, br.z - az * br.half); var b := Vector2(br.x + ax * br.half, br.z + az * br.half)
		for p in [Vector2(a.x - ax * 2.5, a.y - az * 2.5), a, Vector2(br.x, br.z), b, Vector2(b.x + ax * 2.5, b.y + az * 2.5)]:
			keep[pts.size()] = true; pts.append(p)
		c.laid = true
	var ci := 0
	var s := 0.0
	while s < L:
		while ci < crossings.size() and crossings[ci].s <= s:
			lay.call(crossings[ci]); ci += 1
		var p: Vector2 = at.call(s)
		var near := false
		for c in crossings:
			if c.laid and W.bridge_at(p.x, p.y, 6.0) == c.br:
				near = true; break
		if not near:
			pts.append(p)
		s += 5.0
	while ci < crossings.size():
		lay.call(crossings[ci]); ci += 1
	# the last stretch runs straight at the castle wall
	var cut := pts.size()
	for q in pts.size():
		if pts[q].length() < 17.0 and not keep.has(q):
			cut = q; break
	var out: Array[Vector2] = []
	out.assign(pts.slice(0, maxi(1, cut)))
	var lp := out[out.size() - 1]; var lr := lp.length()
	if lr == 0.0: lr = 1.0
	if lr > W.R_WALL + 6.0:
		out.append(lp / lr * (W.R_WALL + 4.0))
	out.append(lp / lr * W.R_WALL)
	# gentle smoothing (never off the bridge axis, never into anything solid)
	for _pass in 2:
		for q in range(1, out.size() - 2):
			if keep.has(q): continue
			var np := out[q - 1] * 0.25 + out[q] * 0.5 + out[q + 1] * 0.25
			if clear_at(np.x, np.y) >= 1.6:
				out[q] = np
	out[0] = Vector2(sx, sz)
	return PackedVector2Array(out)

## a long, gently wandering march from beyond the hills to the camp point, steering clear of water
func _approach(W, sx: float, sz: float, si: int) -> PackedVector2Array:
	var noise := KsMath.Noise2D.new(W.map_seed * 53 + si * 131 + 7)
	var out := PackedVector2Array()
	var x := sx; var z := sz; var a := atan2(sz, sx)
	var step := 8.0
	var d := 0.0
	while d < W.APPROACH_LEN:
		var want := atan2(z, x) + (noise.at(d * 0.025, si * 3.1) - 0.5) * 1.1
		a = a + angle_difference(a, want) * 0.5
		var moved := false
		for da in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8, 1.1, -1.1, 1.4, -1.4]:
			var nx := x + cos(a + da) * step; var nz := z + sin(a + da) * step
			if Vector2(nx, nz).length() < Vector2(x, z).length() + step * 0.35: continue
			if W.wet_at(nx, nz, 8.0): continue
			x = nx; z = nz; a += da * 0.5; moved = true; break
		if not moved: break
		out.append(Vector2(x, z))
		d += step
	out.reverse()
	return out

func _same_route(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	var s := 0.0
	for p in b:
		var bd := 1e9
		for q in a:
			bd = minf(bd, p.distance_squared_to(q))
		s += sqrt(bd)
	return s / maxf(1, b.size()) < 2.2

## V6.2 Nav.makePaths: routes -> GamePaths with ground-following heights, bridge decks (lift) and lane caps (cap).
## GamePath is the Enemies thread's class (res://scripts/enemies/game_path.gd); until it exists this returns [].
func make_paths(W) -> Array:
	var gp_path := "res://scripts/enemies/game_path.gd"
	if not ResourceLoader.exists(gp_path):
		return []
	var GP: Script = load(gp_path)
	var out: Array = []
	for ri in routes.size():
		var r: Dictionary = routes[ri]
		var p = GP.new(r.pts, ri)
		var n: int = p.n
		p.spawn = r.si
		var sp: Array = W.map.spawns[r.si]
		p.ext_s = p.nearest(sp[0], sp[1]).s if r.ext_n else 0.0
		p.ground = true
		var lift := PackedByteArray(); lift.resize(n)
		var cap := PackedFloat32Array(); cap.resize(n)
		var raw := PackedFloat32Array(); raw.resize(n)
		for i in n:
			var x: float = p.x[i]; var z: float = p.z[i]
			var br = W.bridge_at(x, z, 0.2)
			if br:
				lift[i] = 1; raw[i] = W.deck_y(br, x, z); cap[i] = br.hw - 0.9
			else:
				raw[i] = W.height(x, z)
				cap[i] = W.PATH_HW if Vector2(x, z).length() > W.PLAY.r + 1 else clampf(clear_at(x, z) - 0.9, 0.5, W.PATH_HW)
		var y := PackedFloat32Array(); y.resize(n)
		for i in n:
			if lift[i]:
				y[i] = raw[i]; continue
			var s := 0.0; var c := 0
			for k in range(-8, 9):
				var j := clampi(i + k, 0, n - 1)
				if lift[j]: continue
				s += raw[j]; c += 1
			y[i] = s / c if c else raw[i]
		var cap2 := PackedFloat32Array(); cap2.resize(n)
		for i in n:
			var m := 99.0
			for k in range(-10, 11):
				m = minf(m, cap[clampi(i + k, 0, n - 1)])
			cap2[i] = m
		var dc: float = 0.35 * p.STEP
		for i in range(1, n):
			cap2[i] = minf(cap2[i], cap2[i - 1] + dc)
		for i in range(n - 2, -1, -1):
			cap2[i] = minf(cap2[i], cap2[i + 1] + dc)
		p.lift = lift; p.cap = cap2; p.y = y
		out.append(p)
	return out
