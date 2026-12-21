class_name FracGen
extends RefCounted
## V6.2 fracGen (batch 47-52, game.js 14240-14310): a copy of a model cut into pieces, ported. Limbs, wheels and heads (triangles
## that turn together: the same spin pivot) stay whole; the still body's connected parts are split into ~N jagged shards round
## seeds spread over it (big triangles are cut so a shard's edge can run through them); a few gears and springs (the clockwork
## guts, from V6.2 via assets/fx/geo.json) can be packed inside. Every vertex gets CUSTOM2 = its piece's centre, w = the piece's
## size + 64 where it meets another piece + 128 for the guts (what shaders/fx/ks_frac.gdshader flies).
## Pure data in, data out: safe on a worker thread (Frac runs it with WorkerThreadPool and builds the mesh on the main thread).

const GROW := 1.5

## The triangles of a mesh (every surface, de-indexed) as the arrays gen() takes.
static func mesh_tris(m: Mesh) -> Dictionary:
	# (COLOR.a is the baked occlusion; a piece's instance alpha is its row, so the hollows are folded into the colour here, sRGB-encoded)
	var P := PackedVector3Array(); var Nn := PackedVector3Array(); var Cc := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var C0 := PackedFloat32Array(); var C1 := PackedFloat32Array(); var spin := false
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si)
		var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		if idx.is_empty():
			idx.resize(V.size()); for i in V.size(): idx[i] = i
		var N: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] is PackedVector3Array else PackedVector3Array()
		var Co: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] is PackedVector2Array else PackedVector2Array()
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2] if a[Mesh.ARRAY_TEX_UV2] is PackedVector2Array else PackedVector2Array()
		var c0: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0] if a[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array else PackedFloat32Array()
		var c1: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM1] if a[Mesh.ARRAY_CUSTOM1] is PackedFloat32Array else PackedFloat32Array()
		if c0.size() >= V.size() * 4: spin = true
		for i in idx:
			P.append(V[i]); Nn.append(N[i] if N.size() else Vector3.UP); Cc.append(_ao(Co[i]) if Co.size() else Color(1, 1, 1)); U.append(uv[i] if uv.size() else Vector2(1, 0)); U2.append(uv2[i] if uv2.size() else Vector2(0, -1))
			if c0.size() >= V.size() * 4: C0.append_array([c0[i * 4], c0[i * 4 + 1], c0[i * 4 + 2], c0[i * 4 + 3]]); C1.append_array([c1[i * 4], c1[i * 4 + 1], c1[i * 4 + 2], c1[i * 4 + 3]])
			else: C0.append_array([0.0, 0.0, 0.0, 0.0]); C1.append_array([0.0, 1.0, 0.0, 0.0])
	return {"P": P, "N": Nn, "C": Cc, "U": U, "U2": U2, "C0": C0, "C1": C1, "spin": spin}

static func _ao(c: Color) -> Color:
	var k := pow(lerpf(0.37, 1.0, c.a), 0.4545)
	return Color(c.r * k, c.g * k, c.b * k, 1.0)

## The clockwork guts (V6.2 Frac.guts / gutsOwn), from assets/fx/geo.json
static func guts_tris(g: Dictionary) -> Dictionary:
	var P := PackedVector3Array(); var Nn := PackedVector3Array(); var Cc := PackedColorArray(); var U := PackedVector2Array(); var U2 := PackedVector2Array()
	var C0 := PackedFloat32Array(); var C1 := PackedFloat32Array()
	var p: Array = g.position.a; var n: Array = g.normal.a; var c: Array = g.color.a; var pb: Array = g.pbr.a
	for i in p.size() / 3:
		P.append(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2])); Nn.append(Vector3(n[i * 3], n[i * 3 + 1], n[i * 3 + 2]))
		Cc.append(Color(c[i * 3], c[i * 3 + 1], c[i * 3 + 2])); U.append(Vector2(pb[i * 3], pb[i * 3 + 1])); U2.append(Vector2(pb[i * 3 + 2], -1))
		C0.append_array([0.0, 0.0, 0.0, 0.0]); C1.append_array([0.0, 1.0, 0.0, 0.0])
	return {"P": P, "N": Nn, "C": Cc, "U": U, "U2": U2, "C0": C0, "C1": C1, "own": PackedInt32Array(g.own)}

static func _find(par: Array, i: int) -> int:
	while par[i] != i:
		par[i] = par[par[i]]; i = par[i]
	return i

static func _near(seeds: Array, p: Vector3) -> int:
	var b := 0; var bd := 1e9
	for kq in seeds.size():
		var d: float = p.distance_squared_to(seeds[kq][0]) * seeds[kq][1]
		if d < bd: bd = d; b = kq
	return b

static func _cut(cx: Dictionary, t: int, w: PackedFloat32Array, dep: int) -> void:
	var P: PackedVector3Array = cx.P
	var p: Array = []
	for c in 3: p.append(P[t * 3] * w[c * 3] + P[t * 3 + 1] * w[c * 3 + 1] + P[t * 3 + 2] * w[c * 3 + 2])
	var L := [p[0].distance_to(p[1]), p[1].distance_to(p[2]), p[2].distance_to(p[0])]
	var m := 0 if (L[0] >= L[1] and L[0] >= L[2]) else (1 if L[1] >= L[2] else 2)
	if dep > 0 and L[m] > cx.big and cx.src.size() < cx.lim:
		var a := m; var b := (m + 1) % 3; var c := (m + 2) % 3
		var Wa := w.slice(a * 3, a * 3 + 3); var Wb := w.slice(b * 3, b * 3 + 3); var Wc := w.slice(c * 3, c * 3 + 3)
		var M := PackedFloat32Array([(Wa[0] + Wb[0]) / 2, (Wa[1] + Wb[1]) / 2, (Wa[2] + Wb[2]) / 2])
		var w1 := Wa.duplicate(); w1.append_array(M); w1.append_array(Wc)
		var w2 := M.duplicate(); w2.append_array(Wb); w2.append_array(Wc)
		_cut(cx, t, w1, dep - 1); _cut(cx, t, w2, dep - 1)
		return
	cx.src.append(t); cx.bar.append(w); cx.own.append(_near(cx.seeds, (p[0] + p[1] + p[2]) / 3.0))

static func _hk(v: Vector3) -> int:
	return roundi(v.x * 400) * 67108859 + roundi(v.y * 400) * 8191 + roundi(v.z * 400)

## V6.2 fracGen(geo, N, opt): opt.guts (guts_tris), opt.gs / opt.gy (their scale and height), opt.dep (how often big triangles split)
static func gen(A: Dictionary, N: int, opt := {}) -> Dictionary:
	var P: PackedVector3Array = A.P; var nt := P.size() / 3
	if nt < 4: return {}
	var SC: PackedFloat32Array = A.C0; var SA: PackedFloat32Array = A.C1; var has_spin: bool = A.get("spin", false)
	var rng := RandomNumberGenerator.new(); rng.seed = nt * 31 + N
	# which triangles turn together (a leg, a wheel, the head): each such set is one piece
	var gOf := PackedInt32Array(); gOf.resize(nt)
	var gk := {}; var gN := 1
	if has_spin:
		for t in nt:
			var v := t * 3 * 4; var w := SC[v + 3]; var q := SA[v + 3]
			if w == 0 and q == 0: continue
			var k := roundi(SC[v] * 64) * 73.13 + roundi(SC[v + 1] * 64) * 991.7 + roundi(SC[v + 2] * 64) * 12289.3 + w * 7.77 + q * 3.33 + SA[v] * 11 + SA[v + 1] * 17 + SA[v + 2] * 29
			if not gk.has(k): gk[k] = gN; gN += 1
			gOf[t] = gk[k]
	# the still body: its connected parts (vertices welded at 2.5 mm)
	var weld := {}; var wid := PackedInt32Array(); wid.resize(nt * 3); var par: Array = []
	for i in nt * 3:
		var k := _hk(P[i])
		var w: int = weld.get(k, -1)
		if w < 0: w = par.size(); weld[k] = w; par.append(w)
		wid[i] = w
	for t in nt:
		if gOf[t]: continue
		var a: int = _find(par, wid[t * 3]); var b: int = _find(par, wid[t * 3 + 1])
		if a != b: par[a] = b
		var c: int = _find(par, wid[t * 3 + 1]); var d: int = _find(par, wid[t * 3 + 2])
		if c != d: par[c] = d
	var comp := {}; var cen := PackedVector3Array(); cen.resize(nt)
	for t in nt:
		var a := P[t * 3]; var b := P[t * 3 + 1]; var c := P[t * 3 + 2]
		cen[t] = (a + b + c) / 3.0
		if gOf[t]: continue
		var r: int = _find(par, wid[t * 3])
		if not comp.has(r): comp[r] = {"t": PackedInt32Array(), "lo": a, "hi": a}
		var C: Dictionary = comp[r]; C.t.append(t)
		for v in [a, b, c]: C.lo = C.lo.min(v); C.hi = C.hi.max(v)
	# the seeds of the shards: spread over the body (each the triangle furthest from the ones before)
	var seeds: Array = []; var spc := 1.0
	if comp.size():
		var st := PackedInt32Array()
		for t in nt: if not gOf[t]: st.append(t)
		var step := maxi(1, st.size() / 500); var S := PackedInt32Array()
		for i in range(0, st.size(), step): S.append(st[i])
		var md := PackedFloat32Array(); md.resize(S.size()); md.fill(1e9)
		var cur := S[rng.randi() % S.size()]
		for kq in N:
			var s := cen[cur]; seeds.append([s, 0.8 + rng.randf() * 0.4])
			var best := -1; var bd := -1.0
			for i in S.size():
				var d := cen[S[i]].distance_squared_to(s)
				if d < md[i]: md[i] = d
				if md[i] > bd: bd = md[i]; best = S[i]
			if bd < 1e-6: break
			cur = best; spc = sqrt(bd)
	# the pieces: triangles (or parts of one: src triangle + three corners as weights on its vertices), and the piece each belongs to
	var src: Array = []; var bar: Array = []; var own: Array = []; var NB := seeds.size()
	var W0 := PackedFloat32Array([1, 0, 0, 0, 1, 0, 0, 0, 1])
	var big := spc * 0.95
	var dep0: int = opt.get("dep", 4)
	var cx := {"P": P, "src": src, "bar": bar, "own": own, "big": big, "lim": nt * GROW + 200, "seeds": seeds}
	for C in comp.values():
		var rad: float = (C.hi - C.lo).length() / 2
		if rad < spc * 0.8:
			var kq: int = _near(seeds, (C.lo + C.hi) / 2)
			for t in C.t: src.append(t); bar.append(W0); own.append(kq)
		else:
			for t in C.t: _cut(cx, t, W0, dep0)
	for t in nt:
		if gOf[t]: src.append(t); bar.append(W0); own.append(NB + gOf[t])
	# the clockwork inside
	var G = opt.get("guts"); var gnt := 0; var gs: float = opt.get("gs", 1.0); var gy: float = opt.get("gy", 0.0)
	if G is Dictionary: gnt = G.P.size() / 3
	var gk0 := NB + gN
	var M := src.size() + gnt
	var oP := PackedVector3Array(); oP.resize(M * 3); var oN := PackedVector3Array(); oN.resize(M * 3); var oC := PackedColorArray(); oC.resize(M * 3)
	var oU := PackedVector2Array(); oU.resize(M * 3); var oU2 := PackedVector2Array(); oU2.resize(M * 3)
	var o0 := PackedFloat32Array(); o0.resize(M * 12); var o1 := PackedFloat32Array(); o1.resize(M * 12)
	var Nn: PackedVector3Array = A.N; var Cc: PackedColorArray = A.C; var U: PackedVector2Array = A.U; var U2: PackedVector2Array = A.U2
	for j in src.size():
		var t: int = src[j]; var w: PackedFloat32Array = bar[j]; var v := t * 3
		for c in 3:
			var o := j * 3 + c
			var a0 := w[c * 3]; var a1 := w[c * 3 + 1]; var a2 := w[c * 3 + 2]
			if w == W0:
				var s := v + c
				oP[o] = P[s]; oN[o] = Nn[s]; oC[o] = Cc[s]; oU[o] = U[s]; oU2[o] = U2[s]
				for d in 4: o0[o * 4 + d] = SC[s * 4 + d]; o1[o * 4 + d] = SA[s * 4 + d]
			else:
				oP[o] = P[v] * a0 + P[v + 1] * a1 + P[v + 2] * a2; oN[o] = (Nn[v] * a0 + Nn[v + 1] * a1 + Nn[v + 2] * a2).normalized()
				oC[o] = Cc[v] * a0 + Cc[v + 1] * a1 + Cc[v + 2] * a2; oU[o] = U[v] * a0 + U[v + 1] * a1 + U[v + 2] * a2; oU2[o] = U2[v] * a0 + U2[v + 1] * a1 + U2[v + 2] * a2
				for d in 4:
					o0[o * 4 + d] = SC[v * 4 + d] * a0 + SC[(v + 1) * 4 + d] * a1 + SC[(v + 2) * 4 + d] * a2
					o1[o * 4 + d] = SA[v * 4 + d] * a0 + SA[(v + 1) * 4 + d] * a1 + SA[(v + 2) * 4 + d] * a2
	if gnt:
		var b0 := src.size() * 3
		for i in gnt * 3:
			var o := b0 + i
			oP[o] = G.P[i] * gs + Vector3(0, gy, 0); oN[o] = G.N[i]; oC[o] = G.C[i]; oU[o] = G.U[i]; oU2[o] = Vector2(G.U2[i].x, -1)
			o0[o * 4] = 0; o0[o * 4 + 1] = 0; o0[o * 4 + 2] = 0; o0[o * 4 + 3] = 0
			o1[o * 4] = 0; o1[o * 4 + 1] = 1; o1[o * 4 + 2] = 0; o1[o * 4 + 3] = 0
	var own2 := PackedInt32Array(); own2.resize(M)
	var nP := gk0 + 64
	var cs := PackedVector3Array(); cs.resize(nP); var ca := PackedFloat64Array(); ca.resize(nP); var rad := PackedFloat32Array(); rad.resize(nP)
	var gown: PackedInt32Array = G.own if G is Dictionary else PackedInt32Array()
	for j in M:
		var kq: int = own[j] if j < src.size() else gk0 + (gown[j - src.size()] if gown.size() > j - src.size() else 0)
		own2[j] = kq
		var a := oP[j * 3]; var b := oP[j * 3 + 1]; var c := oP[j * 3 + 2]
		var ar := (b - a).cross(c - a).length() + 1e-6
		cs[kq] += (a + b + c) / 3.0 * ar; ca[kq] += ar
	for kq in nP: if ca[kq] > 0: cs[kq] /= ca[kq]
	for j in M:
		var kq := own2[j]
		for c in 3: rad[kq] = maxf(rad[kq], oP[j * 3 + c].distance_to(cs[kq]))
	# where one shard meets another (there the metal glows): an edge it shares with a triangle of another piece
	var vid := {}; var eid := PackedInt32Array(); eid.resize(src.size() * 3)
	for j in src.size() * 3:
		var k := _hk(oP[j])
		if not vid.has(k): vid[k] = vid.size()
		eid[j] = vid[k]
	var VN := vid.size() + 1; var edge := {}
	for j in src.size():
		if own2[j] >= NB: continue
		for c in 3:
			var a := eid[j * 3 + c]; var b := eid[j * 3 + (c + 1) % 3]; var k := a * VN + b if a < b else b * VN + a
			if not edge.has(k): edge[k] = own2[j]
			elif edge[k] != own2[j]: edge[k] = -1
	var fC := PackedFloat32Array(); fC.resize(M * 12)
	for j in M:
		var kq := own2[j]; var on := -1
		if j < src.size() and kq < NB:
			for c in 3:
				var a := eid[j * 3 + c]; var b := eid[j * 3 + (c + 1) % 3]; var k := a * VN + b if a < b else b * VN + a
				if edge.get(k, 0) == -1: on = c; break
		for c in 3:
			var o := (j * 3 + c) * 4
			fC[o] = cs[kq].x; fC[o + 1] = cs[kq].y; fC[o + 2] = cs[kq].z
			fC[o + 3] = minf(60.0, rad[kq]) + (64.0 if on >= 0 and (c == on or c == (on + 1) % 3) else 0.0) + (128.0 if j >= src.size() else 0.0)
	var lo := oP[0]; var hi := oP[0]
	for v in oP: lo = lo.min(v); hi = hi.max(v)
	return {"P": oP, "N": oN, "C": oC, "U": oU, "U2": oU2, "C0": o0, "C1": o1, "F": fC, "aabb": AABB(lo, hi - lo), "tris": M}

## The same cut with every corner stored once and an index list "I" (frac_bake: about a third smaller files, the picture is the same).
static func weld(R: Dictionary) -> Dictionary:
	var at := {}
	var keep := PackedInt32Array()
	var I := PackedInt32Array(); I.resize(R.P.size())
	for v in I.size():
		var k := [R.P[v], R.N[v], R.C[v], R.U[v], R.U2[v], R.C0.slice(v * 4, v * 4 + 4), R.C1.slice(v * 4, v * 4 + 4), R.F.slice(v * 4, v * 4 + 4)]
		if not at.has(k): at[k] = keep.size(); keep.append(v)
		I[v] = at[k]
	var o := R.duplicate()
	for n in ["P", "N", "C", "U", "U2", "C0", "C1", "F"]:
		var st: int = R[n].size() / I.size()
		var a: Variant = R[n].duplicate(); a.resize(keep.size() * st)
		for j in keep.size():
			for c in st: a[j * st + c] = R[n][keep[j] * st + c]
		o[n] = a
	o["I"] = I
	return o

## The arrays as an ArrayMesh (main thread, or a worker task the main thread never waits on)
static func to_mesh(R: Dictionary) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = R.P; a[Mesh.ARRAY_NORMAL] = R.N; a[Mesh.ARRAY_COLOR] = R.C; a[Mesh.ARRAY_TEX_UV] = R.U; a[Mesh.ARRAY_TEX_UV2] = R.U2
	a[Mesh.ARRAY_CUSTOM0] = R.C0; a[Mesh.ARRAY_CUSTOM1] = R.C1; a[Mesh.ARRAY_CUSTOM2] = R.F
	if R.has("I"): a[Mesh.ARRAY_INDEX] = R.I
	var fmt := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fmt)
	m.custom_aabb = R.aabb.grow(maxf(4.0, R.aabb.size.length() * 2.0))
	return m
