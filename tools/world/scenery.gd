extends SceneTree
## Builds everything that stands in the land and is not a plant: assets/world/props/<region>/<kind>_<variant>[@far].res (rocks: shaders/world/ks_rock.gdshader,
## buildings and works: shaders/ks_tower.gdshader). Sizes match scripts/world/solids.gd: change a footprint here and there together.
##   godot --headless --path . --script tools/world/scenery.gd -- [--only=rock,house] [--region=spring]

const Kit := preload("res://tools/world/kit.gd")
const LAND := ["rock", "stones", "lantern", "banner", "pad", "gear", "torii", "jizo", "wreck"]
const REGIONS := {"spring": LAND + ["house", "well", "cart", "field"], "autumn": LAND + ["house", "bridge", "well", "cart", "hayrack"], "jungle": LAND + ["hut", "well"],
	"winter": LAND + ["house", "bridge", "well", "woodpile"], "ruins": LAND + ["ruinhouse", "ruinwall", "bridge", "cart", "well"], "ash": ["banner", "pad", "gear", "torii", "wreck"],
	"volcano": ["rock", "stones", "basalt", "ember", "banner", "pad", "gear", "torii", "wreck", "bridge"]}
const VARIANTS := {"rock": 4, "stones": 3, "basalt": 3, "ember": 2, "house": 3, "ruinhouse": 3, "ruinwall": 3, "banner": 2, "hut": 2, "field": 2}
const FAR := ["basalt", "ember", "house", "hut", "ruinhouse", "ruinwall", "lantern"]
## what each realm builds with: timber, plaster, roof, trim (bridges' and gates' lacquer), stone, banner cloth 1 and 2, crest
const PAL := {"spring": ["#5b3d28", "#efe6d0", "#8c7244", "#a8281a", "#8d8a84", "#b5261e", "#f1ead8", "#f1ead8"], "autumn": ["#54361f", "#ead9b8", "#86613a", "#9c2a18", "#8a7f72", "#d98f1f", "#243056", "#f3e6c8"],
	"jungle": ["#6a4c2c", "#cdbb8c", "#77703c", "#9c3322", "#6f7a62", "#d3a22c", "#1f5a4a", "#efe3bf"], "winter": ["#4a3427", "#e4e3de", "#7d6a58", "#a83226", "#868d98", "#27437e", "#eef2f8", "#eef2f8"],
	"ruins": ["#4a4038", "#cfc6b2", "#4d5157", "#7c4a3a", "#8f897c", "#6b2f2a", "#cbbf9f", "#cbbf9f"], "ash": ["#241b19", "#4a3f3a", "#2b2524", "#3a2422", "#413a39", "#a3261a", "#1a1416", "#e8a24a"], "volcano": ["#241b19", "#4a3f3a", "#2b2524", "#3a2422", "#413a39", "#a3261a", "#1a1416", "#e8a24a"]}

var B; var P := []; var reg := ""; var far := false; var vr := 0

func _init() -> void:
	var only := PackedStringArray(); var rg := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.substr(7).split(",")
		if a.begins_with("--region="): rg = a.substr(9)
	for r in REGIONS:
		DirAccess.make_dir_recursive_absolute("res://assets/world/props/" + r)
		if rg != "" and r != rg: continue
		reg = r
		for k: String in REGIONS[r]:
			if only.size() and not only.has(k): continue
			var line := "%s/%s" % [r, k]
			for v in VARIANTS.get(k, 1):
				for f in ([false, true] if k in FAR else [false]):
					B = Kit.new(); B.R.seed = hash(k) + v * 101; P = PAL[r]; far = f; vr = v; B.plain = f
					var m: ArrayMesh = call("_" + k); ResourceSaver.save(m, "res://assets/world/props/%s/%s_%d%s.res" % [r, k, v, "@far" if f else ""], ResourceSaver.FLAG_COMPRESS)
					line += "  %d%s:%d" % [v, "f" if f else "", m.surface_get_array_index_len(0) / 3]
			print(line)
	if (only.is_empty() or only.has("base")) and rg == "": _bases()
	quit()

## the terraces under houses and ruins (scripts/world/footing.gd, drawn by shaders/world/ks_footing.gdshader, which has the vertex layout), for all realms
func _bases() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/world/props/base")
	for k: String in KsFooting.HALF:
		if not KsFooting.has(k): continue
		for f in [false, true]:
			var H: Vector2 = KsFooting.HALF[k]; var P3 := PackedVector3Array(); var N3 := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var T := KsFooting.TOP
			var add := func(p: Vector3, n: Vector3, u: Vector2) -> void: P3.append(p); N3.append(n); U.append(u); U2.append(H)
			var rows := 1 if f else 4
			for sd in 4:   # four walls, each straight down here: the shader leans them
				var n: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][sd]; var r := Vector3(n.z, 0, -n.x); var hw := H.x if sd % 2 == 0 else H.y; var o := n * (H.y if sd % 2 == 0 else H.x); var cols := 2 if f else 2 * maxi(1, roundi(hw * 0.6))   # (even: the shader needs a corner in the middle of each side)
				for i in cols: for j in rows:
					var c := []; for q: Vector2 in [Vector2(i, j + 1), Vector2(i + 1, j + 1), Vector2(i + 1, j), Vector2(i, j)]: c.append([o + r * hw * (q.x / cols * 2.0 - 1.0) + Vector3(0, T, 0), n, Vector2(sd * 11.0, q.y / rows)])
					for q: int in [0, 2, 1, 0, 3, 2]: add.callv(c[q])
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]: add.call(Vector3(q.x * H.x, T - (0.0 if f else 0.05), q.y * H.y), Vector3.UP, Vector2(0, -0.45))
			if not f:   # flat stones laid along the rim
				B = Kit.new(); B.R.seed = hash(k)
				for sd in 4:
					var n: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][sd]; var r := Vector3(n.z, 0, -n.x); var hw := H.x if sd % 2 == 0 else H.y; var o := n * (H.y if sd % 2 == 0 else H.x); var x := -hw - 0.05
					while x < hw - 0.30:
						var L := minf(rf(0.42, 0.78), hw + 0.05 - x - (0.28 if sd % 2 else 0.0)); if hw - x - L < 0.3: L = hw + 0.05 - x
						var y := T + rf(-0.015, 0.025); var g := []; var z0 := -0.30 + rf(-0.03, 0.03); var z1 := 0.06 + rf(-0.02, 0.035); var tw := rf(-0.02, 0.02)
						for e in [[y - 0.17, 0.0], [y - 0.045, 0.0], [y, 0.035]]:
							var ring := PackedVector3Array()
							for q: Vector2 in [Vector2(x + 0.012 + e[1], z1 - e[1] + tw), Vector2(x + L - 0.012 - e[1], z1 - e[1] - tw), Vector2(x + L - 0.012 - e[1], z0), Vector2(x + 0.012 + e[1], z0)]: ring.append(o + r * q.x + n * q.y + Vector3(0, e[0], 0))
							g.append(ring)
						B.V = PackedVector3Array(); B._new(); B.skin(g, true, false); var l: PackedVector3Array = g[2]; B.tri(l[0], l[1], l[2]); B.tri(l[0], l[2], l[3]); var sh := rf(0.25, 0.8)
						for i in range(0, B.V.size(), 3):
							var fn: Vector3 = (B.V[i + 1] - B.V[i]).cross(B.V[i + 2] - B.V[i]).normalized()
							for q: int in [0, 2, 1]: add.call(B.V[i + q], fn, Vector2(0, -sh))
						x += L
			var ar := []; ar.resize(Mesh.ARRAY_MAX); ar[Mesh.ARRAY_VERTEX] = P3; ar[Mesh.ARRAY_NORMAL] = N3; ar[Mesh.ARRAY_TEX_UV] = U; ar[Mesh.ARRAY_TEX_UV2] = U2
			var st := SurfaceTool.new(); st.create_from_arrays(ar); st.index(); var m := st.commit(); m.custom_aabb = AABB(Vector3(-H.x - 1.5, -4, -H.y - 1.5), Vector3(H.x * 2 + 3, 4.5, H.y * 2 + 3))
			ResourceSaver.save(m, "res://assets/world/props/base/%s%s.res" % [k, "@far" if f else ""], ResourceSaver.FLAG_COMPRESS); print("base/%s%s:%d" % [k, "@far" if f else "", P3.size() / 3])

func rf(a: float, b: float) -> float: return B.R.randf_range(a, b)

## ---------------------------------------------------------------------------------------------------------------------- stone
## a boulder: a ball cut by a dozen planes, every edge worn round (the planes' soft minimum); top = the height its crown ends at
func stone(at: Vector3, s: Vector3, top: float, div: int, tone := 0.5, cuts := 13, worn := 11.0) -> void:
	var ns := []; for i in cuts: ns.append([Vector3(rf(-1, 1), rf(-0.55, 1), rf(-1, 1)).normalized(), rf(0.66, 0.98)])
	ns.append([Vector3(rf(-0.12, 0.12), 1, rf(-0.12, 0.12)).normalized(), 0.8])   # a crown one can stand on
	var f := func(d: Vector3) -> Vector3:
		var q := 0.0
		for n in ns: q += pow(maxf(0.0, d.dot(n[0])) / n[1], worn)
		var r := minf(1.12, pow(maxf(q, 1e-9), -1.0 / worn)); return d * r * (1.0 + 0.025 * sin(d.x * 7.0 + d.z * 5.0 + ns[0][1] * 40.0))
	var ts := Kit.sphere(div); var hi := -9.0
	for t in ts: for p: Vector3 in t: hi = maxf(hi, f.call(p).y)
	B.mat(Color(tone, 0, 0)); B._new(); var K: Transform3D = B.T; B.T = B.T.translated_local(at)
	var low := minf(0.4, s.x * 0.8)   # a small stone is round below too, not a post in the water
	var g := func(p: Vector3) -> Vector3: var q: Vector3 = f.call(p); return Vector3(q.x * s.x, q.y / hi * (top if q.y > 0.0 else low), q.z * s.z)
	for t in ts: B.tri(g.call(t[0]), g.call(t[1]), g.call(t[2]))
	B.T = K

## a boulder, one of four builds, never one loaf with crumbs: split by frost, laid down in beds, a slab leaning on its neighbour, a broad back with
## a shelf. All fill the round that World.rock_solids stops him at, with a crown at 0.9 he can stand on. Beds and cracks are the shader's (ks_rock).
func _rock() -> ArrayMesh:
	B.jit = 0.0; var K: Transform3D = B.T
	match vr:
		0:   # frost has split it: two halves lean apart, rubble in the gap
			B.T = K * Transform3D(Basis(Vector3.FORWARD, -0.05), Vector3(-0.42, 0, 0.02)); stone(Vector3.ZERO, Vector3(0.70, 1, 0.98), 0.92, 3, 0.52, 10, 12.0)
			B.T = K * Transform3D(Basis(Vector3.FORWARD, 0.12) * Basis(Vector3.UP, 0.2), Vector3(0.62, 0, 0.12)); stone(Vector3.ZERO, Vector3(0.50, 1, 0.74), 0.66, 2, 0.47, 10, 11.0); B.T = K
			stone(Vector3(0.10, -0.03, 0.72), Vector3(0.26, 1, 0.2), 0.24, 1, 0.5, 8, 11.0); stone(Vector3(0.05, -0.03, -0.80), Vector3(0.2, 1, 0.24), 0.18, 1, 0.45, 8, 11.0)
		1:   # beds of an old sea floor, each a little off the one below
			stone(Vector3(0.02, 0, 0), Vector3(1.16, 1, 1.02), 0.40, 3, 0.45, 11, 14.0)
			B.T = K * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-0.06, 0.32, 0.03)); stone(Vector3.ZERO, Vector3(1.04, 1, 0.88), 0.34, 3, 0.53, 11, 14.0)
			B.T = K * Transform3D(Basis(Vector3.UP, -0.3), Vector3(0.05, 0.60, -0.04)); stone(Vector3.ZERO, Vector3(0.86, 1, 0.78), 0.30, 2, 0.48, 11, 14.0); B.T = K
			stone(Vector3(-1.12, -0.03, 0.42), Vector3(0.34, 1, 0.26), 0.2, 1, 0.52, 8, 11.0)
		2:   # a tall one, and a slab that came to rest against it
			stone(Vector3(-0.16, 0, -0.06), Vector3(0.90, 1, 0.92), 0.92, 3, 0.5, 10, 13.0)
			B.T = K * Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.FORWARD, -0.62), Vector3(0.86, 0.12, 0.16)); stone(Vector3.ZERO, Vector3(0.24, 1, 0.62), 0.74, 2, 0.56, 8, 14.0); B.T = K
			stone(Vector3(-0.62, -0.03, 0.86), Vector3(0.42, 1, 0.3), 0.34, 2, 0.46, 8, 11.0); stone(Vector3(-0.18, -0.03, 1.02), Vector3(0.18, 1, 0.16), 0.15, 1, 0.55, 8, 11.0)
		_:   # a broad back with a shelf at its side
			stone(Vector3(0.14, 0, -0.08), Vector3(0.98, 1, 0.92), 0.90, 3, 0.48, 14, 12.0)
			B.T = K * Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.FORWARD, 0.07), Vector3(-0.72, 0, 0.38)); stone(Vector3.ZERO, Vector3(0.66, 1, 0.52), 0.46, 2, 0.53, 9, 15.0); B.T = K
			stone(Vector3(0.62, -0.03, 0.82), Vector3(0.24, 1, 0.3), 0.26, 1, 0.45, 8, 11.0)
	return B.done(20, 1.2, 62.0)

func _stones() -> ArrayMesh:   # what lies round a boulder and along a shore
	B.jit = 0.0
	for i in 5: var a := i * 2.39996; var d := 0.19 * sqrt(i) * 1.7; var q := rf(0.05, 0.17); stone(Vector3(cos(a) * d, -0.02, sin(a) * d), Vector3(q * 1.25, 1, q), q * 0.75, 1, rf(0.4, 0.62), 7, 9.0)
	return B.done(12, 0.5, 80.0)

func _ember() -> ArrayMesh:   # a lump thrown out by the mountain, still hot inside
	B.jit = 0.0; stone(Vector3.ZERO, Vector3(0.95, 1, 0.8), 0.62, 3 if not far else 1, 0.42, 11, 13.0)
	if not far: for i in 3: var a := i * 2.1 + vr * 0.8; var q := rf(0.14, 0.26); stone(Vector3(cos(a) * 1.0, -0.02, sin(a) * 0.86), Vector3(q * 1.2, 1, q), q * 0.8, 1, 0.36, 8, 9.0)
	var m: ArrayMesh = B.done(16 if not far else 6, 1.0, 70.0, func(a: Array) -> void: _heat(a, 0.62, 0.45)); return m

func _heat(a: Array, top: float, k: float) -> void:   # hot below, dark crust above
	var C: PackedColorArray = a[Mesh.ARRAY_COLOR]; var P: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in C.size(): var h := clampf(P[i].y / top, 0.0, 1.0); C[i].g = k * smoothstep(0.95, 0.15, h) * (0.6 + 0.4 * sin(P[i].x * 5.0 + P[i].z * 4.0))
	a[Mesh.ARRAY_COLOR] = C

func _basalt() -> ArrayMesh:   # columns packed like honeycomb, broken off in steps, leaning a little apart
	B.jit = 0.12; var s := 0.31; var seen := 0
	for q in range(-3, 4):
		for r in range(-3, 4):
			var x := s * sqrt(3.0) * (q + r * 0.5); var z := s * 1.5 * r; var d := sqrt(x * x + z * z); if d > 1.28: continue
			if far and (q + r * 2) % 2 != 0: continue
			var h: float = (1.0 - d / 1.75) * [4.2, 3.1, 3.6][vr] * rf(0.62, 1.05) + 0.2; if sin(x * 2.3 + vr * 2.0) + cos(z * 1.9 - vr) < -0.7: h *= 0.4
			var lean := Vector3(z, 0, -x) * 0.07; var w := s * (0.985 if not far else 1.35)
			B.mat(Color(rf(0.42, 0.56), 0, 0)); var K: Transform3D = B.T; B.T = B.T * Transform3D(Basis.from_euler(lean), Vector3(x, 0, z))
			B._new(); var g := []; var tl := rf(-0.16, 0.16); var tz := rf(-0.12, 0.12)
			for ring in ([[-0.2, 1.0], [h * 0.5, 0.97], [h - 0.07, 0.97], [h, 0.84]] if not far else [[-0.2, 1.0], [h, 0.95]]):
				var l := PackedVector3Array()
				for i in 6:
					var a := (i + 0.5) / 6.0 * TAU; var p := Vector3(cos(a) * w * ring[1], ring[0], -sin(a) * w * ring[1])
					if ring[0] > h * 0.8: p.y += p.x * tl + p.z * tz
					l.append(p)
				g.append(l)
			B.skin(g, true, true); B.T = K; seen += 1
	if not far: for i in 4: var a := i * 1.7 + vr; var q := rf(0.16, 0.3); stone(Vector3(cos(a) * 1.4, -0.03, sin(a) * 1.4), Vector3(q * 1.3, 1, q), q * 0.8, 1, 0.45, 7, 14.0)
	return B.done(20 if not far else 8, 1.4, 30.0, func(a: Array) -> void: _heat(a, 0.5, 0.35))

## ---------------------------------------------------------------------------------------------------------------------- what people built
func wood(c := "", k := 3) -> void: B.mat(P[0] if c == "" else c, k, 0.85)
func snow() -> bool: return reg == "winter"
func burnt() -> bool: return reg in ["ash", "volcano"]

## a wall from a to b (x, z), y0 to its top; broken = how much of its height may be missing along a ragged line, gap = where (0..1) it is breached
func wall(a: Vector2, b: Vector2, y0: float, y1: float, th := 0.14, broken := 0.0, gap := -1.0) -> void:
	var L := a.distance_to(b); var K: Transform3D = B.T; var d := (b - a) / L; B.T = K * Transform3D(Basis(Vector3(d.x, 0, d.y), Vector3.UP, Vector3(-d.y, 0, d.x)), Vector3(a.x, y0, a.y))
	if broken == 0.0: B.box(Vector3(L * 0.5, (y1 - y0) * 0.5, 0), Vector3(L, y1 - y0, th), 0.01); B.T = K; return
	# a mud wall crumbles in soft heaps, not like torn paper: the clay core stands a little higher than the plaster that has dropped off it, and bamboo laths stick out
	# (what breaks where is chance: long stretches that held, a sudden bite, a stump. No waves. Then every edge crumbles in hand-sized bits.)
	var H := y1 - y0; var n := maxi(4, roundi(L / (0.21 if not far else 0.9))); var core := PackedVector2Array(); var skin2 := [PackedVector2Array(), PackedVector2Array()]; var kn := []; var kx := 0.0; var up := rf(0, 1) > 0.4
	while kx < L + 1.6: kn.append(Vector2(kx, rf(0.90, 1.0) if up else 1.0 - broken * rf(0.35, 0.92))); kx += rf(0.5, 1.5) if up else rf(0.35, 0.9); up = rf(0, 1) > (0.55 if up else 0.35)
	var dr := [0.0, 0.0]
	for i in n + 1:
		var x := L * i / n; var j := 0
		while j < kn.size() - 2 and kn[j + 1].x < x: j += 1
		var u := clampf((x - kn[j].x) / (kn[j + 1].x - kn[j].x), 0.0, 1.0); var h := lerpf(kn[j].y, kn[j + 1].y, clampf(roundf(u * 3.0) / 3.0 + rf(-0.07, 0.07), 0.0, 1.0))   # it goes down in broken steps
		if gap >= 0.0: h = minf(h, 0.14 + 0.95 * smoothstep(0.04, 0.42, absf(x / L - gap) + rf(-0.02, 0.02)))
		h = clampf(h + (rf(-0.075, 0.02) if not far else 0.0), 0.06, 1.0); core.append(Vector2(x, H * h))
		for sd in 2:   # the plaster has let go in plates: its edge jumps, and hangs lower the more the wall has lost
			if rf(0, 1) < 0.45: dr[sd] = rf(0.02, 0.30) * minf(1.0, (1.0 - h) * 5.0 + 0.3)
			skin2[sd].append(Vector2(x, maxf(0.04, H * (h - dr[sd] - rf(0.0, 0.05)))))
	var c: Color = B.col; var k: int = B.cls
	var slab := func(Q: PackedVector2Array, z0: float, z1: float, side := 0) -> void:   # side: a skin on the core shows one side only
		B._new()
		for i in Q.size() - 1:
			var p := Q[i]; var r := Q[i + 1]; var bv := minf(0.05, (z1 - z0) * 0.35) if side == 0 else 0.0   # a rounded top
			if side >= 0: B.quad(Vector3(p.x, 0, z1), Vector3(r.x, 0, z1), Vector3(r.x, r.y - bv, z1), Vector3(p.x, p.y - bv, z1)); if side == 0: B.quad(Vector3(p.x, p.y - bv, z1), Vector3(r.x, r.y - bv, z1), Vector3(r.x, r.y, z1 - bv), Vector3(p.x, p.y, z1 - bv))
			if side <= 0: B.quad(Vector3(r.x, 0, z0), Vector3(p.x, 0, z0), Vector3(p.x, p.y - bv, z0), Vector3(r.x, r.y - bv, z0)); if side == 0: B.quad(Vector3(p.x, p.y, z0 + bv), Vector3(r.x, r.y, z0 + bv), Vector3(r.x, r.y - bv, z0), Vector3(p.x, p.y - bv, z0))
			B.quad(Vector3(p.x, p.y, z1 - bv), Vector3(r.x, r.y, z1 - bv), Vector3(r.x, r.y, z0 + bv), Vector3(p.x, p.y, z0 + bv))
		for e in [[Q[0], -1.0], [Q[-1], 1.0]]: var p: Vector2 = e[0]; var a0 := z1 if e[1] > 0 else z0; var a1 := z0 if e[1] > 0 else z1; B.quad(Vector3(p.x, 0, a0), Vector3(p.x, 0, a1), Vector3(p.x, p.y, a1), Vector3(p.x, p.y, a0))
	if far:   # from afar: plaster, and the brown clay along the broken edge
		var z := th * 0.5
		for part in 2:
			B.mat(c if part == 0 else (Color("#5e4c3a") if not burnt() else Color("#3a2c26")), k if part == 0 else 7, 0.95); B._new()
			for i in core.size() - 1:
				var p := core[i]; var r := core[i + 1]; var pm := maxf(0.03, p.y - 0.26 * minf(1.0, (1.0 - p.y / H) * 4.0 + 0.35)); var rm := maxf(0.03, r.y - 0.26 * minf(1.0, (1.0 - r.y / H) * 4.0 + 0.35))
				var y0a := 0.0 if part == 0 else pm; var y0b := 0.0 if part == 0 else rm; var y1a := pm if part == 0 else p.y; var y1b := rm if part == 0 else r.y
				B.quad(Vector3(p.x, y0a, z), Vector3(r.x, y0b, z), Vector3(r.x, y1b, z), Vector3(p.x, y1a, z)); B.quad(Vector3(r.x, y0b, -z), Vector3(p.x, y0a, -z), Vector3(p.x, y1a, -z), Vector3(r.x, y1b, -z))
				if part == 1: B.quad(Vector3(p.x, p.y, z), Vector3(r.x, r.y, z), Vector3(r.x, r.y, -z), Vector3(p.x, p.y, -z))
		B.mat(c, k, 0.95); B.T = K; return
	B.mat("#5e4c3a" if not burnt() else "#3a2c26", 7, 0.98); slab.call(core, -th * 0.30, th * 0.30, 0)
	B.mat(c, k, 0.95); slab.call(skin2[0], th * 0.22, th * 0.5, 1); slab.call(skin2[1], -th * 0.5, -th * 0.22, -1)
	if not far:
		B.mat("#6e5946" if not burnt() else "#3a2c26", 7, 0.98)   # where the plaster has come off the face in a plate, the clay behind it shows
		for i in maxi(1, roundi(L / 1.3)):
			var x := rf(0.12, 0.88) * L; var top: float = minf(minf(skin2[0][int(x / L * n)].y, skin2[1][int(x / L * n)].y), minf(skin2[0][int(x / L * n) + 1].y, skin2[1][int(x / L * n) + 1].y)); var q := rf(0.16, 0.34); if top < 0.7: continue
			var y := rf(0.3, top - 0.25); var sg := 1.0 if i % 2 else -1.0; var z := (th * 0.5 + 0.006) * sg; var rim := []
			for e in 9: var an := e / 9.0 * TAU; var w := q * rf(0.55, 1.15); rim.append(Vector3(x + cos(an) * w * sg * 1.2, minf(y + sin(an) * w, top - 0.04), z))
			B._new(); for e in 9: B.tri(Vector3(x, y, z), rim[e], rim[(e + 1) % 9])
		B.mat("#8f7a4a" if not burnt() else "#2a201c", 3, 0.85)
		var last := Vector2(-9, 0)   # the bamboo inside the clay stands bare where the clay has fallen off it: uprights, and crosspieces lashed to them
		for i in range(1, core.size() - 1):
			if i % 2 or core[i].y > H * 0.88 or rf(0, 1) < 0.15: continue
			var q := Vector2(core[i].x, minf(H * 0.97, core[i].y + rf(0.10, 0.42))); B.beam(Vector3(q.x, core[i].y - 0.12, 0), Vector3(q.x + rf(-0.03, 0.03), q.y, rf(-0.03, 0.03)), 0.030, 0.030, 0.0)
			if q.x - last.x < 0.6:
				for hh: float in [0.07, 0.24]:
					var y := maxf(core[i].y, core[i - 2].y) + hh; if y < minf(q.y, last.y) + 0.03: B.beam(Vector3(last.x - 0.07, y, 0.02), Vector3(q.x + 0.07, y + rf(-0.02, 0.02), 0.02), 0.024, 0.024, 0.0)
			last = q
	B.mat(c, k, 0.95); B.T = K

## a paper window: its glowing sheet and lattice, w x h, facing +z at c
func shoji(c: Vector3, w: float, h: float, nx: int, ny: int, g := 0.35, yaw := 0.0) -> void:
	var K: Transform3D = B.T; B.T = B.T * Transform3D(Basis(Vector3.UP, yaw), c)
	g *= {"winter": 1.7, "autumn": 1.35, "jungle": 1.2}.get(reg, 1.0) as float; var foot := h * 0.27 if h > 1.0 else 0.0   # tall ones are doors: boards below, paper above
	if far: B.mat("#ffd9a0", 0, 0.9, 0.0, g); B.box(Vector3(0, foot * 0.5, -0.01), Vector3(w, h - foot, 0.02), 0.0)
	else:   # sheet by sheet: aged paper, a patched one here and there, the lamp stronger in the middle
		for i in nx: for j in ny:
			var u := (i + 0.5) / nx - 0.5; var v := (j + 0.5) / ny - 0.5; var lamp := g * (1.35 - 1.5 * (u * u + v * v * 0.8)); var old := rf(0, 1)
			B.mat(Color("#ffdca6").lerp(Color("#e9b878"), old * 0.6) if old < 0.93 else Color("#fff2d8"), 0, 0.9, 0.0, lamp); B._new(); var a := Vector3((u - 0.5 / nx) * w, foot * 0.5 + (v - 0.5 / ny) * (h - foot), 0.0); var dx := Vector3(w / nx, 0, 0); var dy := Vector3(0, (h - foot) / ny, 0); B.quad(a, a + dx, a + dx + dy, a + dy)
	if foot > 0.0: wood("#6b4a30" if not burnt() else ""); B.box(Vector3(0, -h * 0.5 + foot * 0.5, 0.0), Vector3(w, foot, 0.05), 0.0)
	wood()
	if not far:
		if foot > 0.0: B.box(Vector3(0, -h * 0.5 + foot, 0.03), Vector3(w, 0.06, 0.05), 0.0)
		for i in nx + 1: B.box(Vector3(-w / 2 + w * i / nx, 0, 0.02), Vector3(0.035 if i % nx else 0.07, h, 0.035), 0.0)
		for i in ny + 1: B.box(Vector3(0, -h / 2 + foot + (h - foot) * i / ny, 0.02), Vector3(w, 0.035 if i % ny else 0.07, 0.03), 0.0)
	B.T = K

func thatch(half: Vector2, y0: float, y1: float, rx: float) -> void:
	B.jit = 0.03
	if far: B.mat(P[2], 7, 0.95); B.roof(half, y0, y1, rx, 0.12, 0.05, 0.30, 2, 1)
	else:   # laid in courses, each cut off square below and a little darker at its lip
		for q in 4:
			var t := q / 4.0; var hf := Vector2(lerpf(half.x, rx, t * 0.86), lerpf(half.y, 0.1, t * 0.86)); var y := lerpf(y0, y1, lerpf(t, t * t, 0.12) * 0.88)
			B.mat(Color(P[2]).darkened(0.30), 7, 0.95); B.roof(hf * 0.985, y - 0.02, y1 - 0.03, rx * 0.97, 0.12, 0.05, 0.30 if q == 0 else 0.10, 1, 3)
			B.mat(Color(P[2]).darkened(rf(0.0, 0.07)), 7, 0.95); B.roof(hf, y + 0.045, y1 + 0.02 - 0.015 * (3 - q), rx, 0.12, 0.06, 0.13 if q == 0 else 0.07, 2, 6)
	B.jit = 0.06
	B.mat(Color(P[2]).darkened(0.25), 7, 0.95)
	if not far:   # the ridge: bundled straw held down by crossed poles
		B.tube([Vector3(-rx - 0.18, y1 + 0.05, 0), Vector3(0, y1 + 0.02, 0), Vector3(rx + 0.18, y1 + 0.05, 0)], 0.2, 0.2, 8); wood()
		for i in 5: var x := lerpf(-rx, rx, i / 4.0); for sg: float in [-1.0, 1.0]: B.beam(Vector3(x, y1 - 0.32, 0.42 * sg), Vector3(x, y1 + 0.42, -0.16 * sg), 0.07, 0.07, 0.01)
		B.beam(Vector3(-rx - 0.3, y1 + 0.27, 0), Vector3(rx + 0.3, y1 + 0.27, 0), 0.09, 0.09, 0.02)
	else: B.box(Vector3(0, y1 + 0.05, 0), Vector3(rx * 2.2, 0.3, 0.34), 0.0)
	if snow(): white(half, y0, y1, rx)

func white(half: Vector2, y0: float, y1: float, rx: float) -> void:   # a winter's snow on a roof
	B.mat("#f3f8ff", 0, 0.85); B.jit = 0.0; B.roof(half * 0.985, y0 + 0.16, y1 + 0.24, rx * 1.02, 0.12, 0.05, 0.10, 4 if not far else 2, 5 if not far else 1); B.jit = 0.06
	if not far:
		B.ico(Vector3(0, y1 + 0.2, 0), Vector3(rx * 1.05, 0.2, 0.36), 2)
		for i in 9: B.turn(Vector3(lerpf(-half.x, half.x, (i + rf(0.2, 0.8)) / 9.0) * 0.93, y0 - 0.20, half.y * 0.97), [[-rf(0.18, 0.42), 0.005], [0.0, 0.04]], 5)

func tiles(half: Vector2, y0: float, y1: float, rx: float) -> void:
	B.mat(P[2] if reg == "ruins" else "#3f4650", 6, 0.6); B.jit = 0.03; B.roof(half, y0, y1, rx, 0.35, 0.22, 0.14, 5 if not far else 2, 6 if not far else 1); B.jit = 0.06
	if not far: rolls(half, y0, y1, rx, 0.35, 0.22)
	B.mat("#343a43" if reg != "ruins" else "#44474b", 5, 0.6); B.box(Vector3(0, y1 + 0.08, 0), Vector3(rx * 2.0 + 0.3, 0.26, 0.24), 0.05)
	if not far:
		for sx: float in [-1.0, 1.0]:
			B.ico(Vector3(sx * (rx + 0.2), y1 + 0.18, 0), Vector3(0.16, 0.24, 0.17), 1)
			for sz: float in [-1.0, 1.0]: B.tube([Vector3(sx * rx, y1 + 0.02, 0), Vector3(sx * lerpf(rx, half.x, 0.5), lerpf(y1, y0, 0.60), sz * half.y * 0.5), Vector3(sx * half.x * 0.99, y0 + 0.22, sz * half.y * 0.99)], 0.10, 0.08, 6)
	if snow(): white(half, y0 + 0.05, y1 + 0.05, rx)

## the round tiles that cover the joints: a roll down the slope every hand's breadth, on a roof made with Kit.roof(half, y0, y1, rx, sag, lift)
func rolls(half: Vector2, y0: float, y1: float, rx: float, sag: float, lift: float, step := 0.27) -> void:
	B.mat(P[2] if reg == "ruins" else "#4a525e", 6, 0.55); B.jit = 0.07
	for ax in 2:
		var e := half.x if ax == 0 else half.y; var n := roundi(e * 2.0 / step)
		for i in n:
			var p := -e + (i + 0.5) * e * 2.0 / n; var top := 1.0 if ax == 0 and absf(p) <= rx else ((half.x - absf(p)) / (half.x - rx) if ax == 0 else 1.0 - absf(p) / half.y)
			if top < 0.08: continue
			for sd: float in [-1.0, 1.0]:
				var L := []
				for j in 4:
					var t := top * j / 3.0; var k := minf(1.0, absf(p) / lerpf(e, rx if ax == 0 else 0.02, t)); var y := lerpf(y0, y1, lerpf(t, t * t, sag)) + lift * k * k * k * (1.0 - t) * (1.0 - t) + 0.015
					L.append(Vector3(p, y, sd * lerpf(half.y, 0.02, t)) if ax == 0 else Vector3(sd * lerpf(half.x, rx, t), y, p))
				L[0] += (L[0] - L[1]).normalized() * 0.03; B.tube(L, 0.066, 0.058, 5)
	B.jit = 0.06

func _house() -> ArrayMesh:   # farmhouses: 0 thatch, 1 tiles with a porch roof, 2 thatch with a lean-to and a rack
	var W := 2.2; var D := 1.45; var tp := 2.15
	B.mat(P[4], 5, 0.95); B.box(Vector3(0, 0.12, 0), Vector3(W * 2 + 0.3, 0.64, D * 2 + 0.3), 0.06)
	if not far: for i in 12: var a := i / 12.0 * TAU; B.ico(Vector3(clampf(cos(a) * 3.4, -W - 0.2, W + 0.2), 0.08, clampf(sin(a) * 2.8, -D - 0.2, D + 0.2)), Vector3(0.28, 0.24, 0.24), 1)
	wood("#7a5636" if not burnt() else "", 2); B.box(Vector3(0, 0.50, 0.28), Vector3(W * 2 + 0.5, 0.10, D * 2 + 1.0), 0.02)
	if not far: for x in 4: wood(); B.beam(Vector3(-W + x * W * 2 / 3.0, 0.1, D + 0.66), Vector3(-W + x * W * 2 / 3.0, 0.46, D + 0.66), 0.12, 0.12)
	B.mat(P[1], 8, 0.95); B.box(Vector3(0, 1.3, 0), Vector3(W * 2, 1.6, D * 2), 0.0)
	wood()
	for x in (4 if not far else 2):   # the frame
		var px := -W + x * W * 2 / (3.0 if not far else 1.0)
		for sz: float in [-1.0, 1.0]: B.beam(Vector3(px, 0.45, sz * D), Vector3(px, tp, sz * D), 0.17, 0.17, 0.02)
	for sz: float in [-1.0, 1.0]:
		B.beam(Vector3(-W - 0.2, tp - 0.06, sz * D), Vector3(W + 0.2, tp - 0.06, sz * D), 0.18, 0.18, 0.02)
		if not far: B.beam(Vector3(-W, 1.2 if sz < 0 else 0.62, sz * (D + 0.01)), Vector3(W, 1.2 if sz < 0 else 0.62, sz * (D + 0.01)), 0.12, 0.09, 0.01)
	if not far:
		for sx: float in [-1.0, 1.0]:
			B.beam(Vector3(sx * W, 1.2, -D), Vector3(sx * W, 1.2, D), 0.12, 0.12, 0.01); B.beam(Vector3(sx * W, tp - 0.06, -D - 0.2), Vector3(sx * W, tp - 0.06, D + 0.2), 0.16, 0.16, 0.02); B.beam(Vector3(sx * W, 0.5, 0), Vector3(sx * W, tp, 0), 0.13, 0.13, 0.01)
			shoji(Vector3(sx * (W + 0.03), 1.55, D * 0.5), 0.8, 0.5, 4, 2, 0.3, PI / 2 * sx)
		B.mat(P[0], 3); for i in 7: B.box(Vector3(-W * 0.66 + i * 0.13 - 0.4, 1.33, -D - 0.05), Vector3(0.11, 1.4, 0.04), 0.0)   # the back door
	for i in 3: shoji(Vector3(-W + W * (2 * i + 1) / 3.0, 1.32, D + 0.03), W * 2 / 3.0 - 0.2, 1.3, 4, 4, 0.42 if i != vr else 0.12)
	if vr == 1:
		tiles(Vector2(2.95, 2.3), 2.12, 3.5, 1.75)
		if not far: wood(); for i in 4: B.beam(Vector3(-W + i * W * 2 / 3.0, 0.5, D + 0.72), Vector3(-W + i * W * 2 / 3.0, 2.1, D + 0.72), 0.12, 0.12, 0.02)
	else: thatch(Vector2(2.95, 2.4), 2.05, 3.55, 1.45)
	if not far:
		wood("#6d4c30"); B.turn(Vector3(W + 0.28, 0.0, D + 0.2), [[0, 0.2], [0.3, 0.25], [0.62, 0.21]], 12); B.mat("#33363a", 1, 0.5, 0.8); B.turn(Vector3(W + 0.28, 0.12, D + 0.2), [[0, 0.232], [0.05, 0.236]], 12, 0, false); B.turn(Vector3(W + 0.28, 0.45, D + 0.2), [[0, 0.236], [0.05, 0.232]], 12, 0, false)
		for sx: float in [-1.0, 1.0]: paper(Vector3(sx * (W - 0.1), 1.78, D + 0.66), 0.15)
		if vr == 2:   # persimmons drying on a rack
			wood("#8a6a3e", 2)
			for k in 3: B.beam(Vector3(-W, 0.95 + k * 0.42, -D - 0.45), Vector3(W * 0.4, 0.95 + k * 0.42, -D - 0.45), 0.05, 0.05)
			B.mat("#d9793a", 0, 0.8)
			for k in 14: B.ico(Vector3(-W + 0.2 + (k % 7) * 0.4, 0.78 + (k / 7) * 0.42, -D - 0.45), Vector3(0.09, 0.11, 0.09), 1)
	return B.done(20 if not far else 8, 2.0, 38.0)

func paper(at: Vector3, r: float) -> void:   # a paper lantern
	B.mat("#ff9c50" if not burnt() else "#7a2a18", 0, 0.9, 0.0, 0.9); B.turn(at, [[-r * 1.3, r * 0.6], [-r * 0.6, r * 0.98], [0, r * 1.05], [r * 0.6, r * 0.98], [r * 1.3, r * 0.6]], 10); wood("#1f1916"); B.turn(at + Vector3(0, r * 1.3, 0), [[0, r * 0.62], [0.05, r * 0.62]], 10); B.turn(at - Vector3(0, r * 1.3 + 0.05, 0), [[0, r * 0.62], [0.05, r * 0.62]], 10); B.beam(at + Vector3(0, r * 1.3, 0), at + Vector3(0, r * 1.3 + 0.2, 0), 0.015, 0.015, 0.0)

func _hut() -> ArrayMesh:   # on stilts, woven walls, a steep palm roof
	wood("#7b5a34", 3)
	for x: float in [-1.35, 0.0, 1.35]:
		for z: float in [-1.0, 1.0]: B.tube([Vector3(x * 1.12, -2.6, z * 1.12), Vector3(x, 2.5, z)], 0.10, 0.08, 7)
	B.mat("#94763f", 2); for i in (9 if not far else 1): B.beam(Vector3(-1.75, 0.98, -1.25 + i * 0.31) if not far else Vector3(-1.75, 0.98, 0), Vector3(1.75, 0.98, -1.25 + i * 0.31) if not far else Vector3(1.75, 0.98, 0), 0.29 if not far else 2.7, 0.07, 0.01)
	B.mat(P[1], 7, 0.95); B.box(Vector3(0, 1.72, -0.12), Vector3(2.7, 1.4, 1.8), 0.02)
	if not far:
		wood("#6b4a2a"); for x: float in [-1.35, -0.45, 0.45, 1.35]: B.beam(Vector3(x, 1.0, 0.8), Vector3(x, 2.45, 0.8), 0.09, 0.09)
		for y: float in [1.35, 2.0]: B.beam(Vector3(-1.4, y, 0.8), Vector3(1.4, y, 0.8), 0.06, 0.06)
		B.mat("#241a10", 0); B.box(Vector3(0, 1.62, 0.79), Vector3(0.8, 1.2, 0.03), 0.0); B.mat(P[5], 9); B.box(Vector3(-0.2, 1.75, 0.84), Vector3(0.42, 0.95, 0.03), 0.01)
		wood("#8a6a3e"); for sx: float in [-0.35, 0.35]: B.beam(Vector3(sx, -0.1, 2.0), Vector3(sx, 1.0, 1.35), 0.07, 0.07)
		for i in 4: B.beam(Vector3(-0.35, 0.1 + i * 0.24, 1.87 - i * 0.14), Vector3(0.35, 0.1 + i * 0.24, 1.87 - i * 0.14), 0.06, 0.05)
		for sx: float in [-1.0, 1.0]: B.beam(Vector3(sx * 1.7, 1.0, 1.25), Vector3(sx * 1.7, 1.55, 1.25), 0.07, 0.07); B.beam(Vector3(sx * 1.7, 1.5, 1.25), Vector3(sx * 0.5, 1.5, 1.25), 0.05, 0.05)
		paper(Vector3(1.5, 2.0, 1.1), 0.14)
	B.mat(P[2], 7, 0.95); B.jit = 0.04
	for k in (4 if vr == 0 else 3):   # leaves laid in tiers, each hanging over the one below
		var u: float = k / (4.0 if vr == 0 else 3.0); B.roof(Vector2(2.35, 1.85) * (1.0 - u * 0.78), 2.02 + u * 1.75, 2.95 + u * 1.12, 1.0 * (1.0 - u * 0.75), 0.0, 0.0, 0.10, 2, 5 if not far else 1)
	B.jit = 0.06; if not far: wood(); for sx: float in [-1.0, 1.0]: B.beam(Vector3(sx * 0.26, 3.52, 0.26), Vector3(sx * 0.42, 4.1, -0.2), 0.06, 0.06); B.beam(Vector3(sx * 0.26, 3.52, -0.26), Vector3(sx * 0.42, 4.1, 0.2), 0.06, 0.06)
	return B.done(18 if not far else 8, 1.8, 38.0)

func rubble(n: int, r: Vector2, c: Color, q := 0.3) -> void:
	B.mat(c, 5, 0.95); for i in n: var s := rf(0.4, 1.0) * q; B.box(Vector3(rf(-r.x, r.x), s * 0.3 + (0.3 if r.y < 1.0 else 0.0), rf(-r.y, r.y)), Vector3(s * 1.5, s, s * 1.1), 0.04, Vector3(rf(-0.4, 0.4), rf(0, 3), rf(-0.4, 0.4)))

func _ruinhouse() -> ArrayMesh:   # burnt out long ago: ragged walls, bare rafters, a piece of roof come down
	var W := 2.15; var D := 1.6; B.mat(P[4], 5, 0.95); B.box(Vector3(0, 0.0, 0), Vector3(W * 2 + 0.35, 0.7, D * 2 + 0.35), 0.06); var q := [0.75, 0.45, 0.6][vr] as float
	B.mat(P[1], 8, 0.95); wall(Vector2(-W, -D), Vector2(W, -D), 0.3, 2.5, 0.18, q); wall(Vector2(-W, D), Vector2(-W, -D), 0.3, 2.5, 0.18, q, 0.5 if vr == 1 else -1.0); wall(Vector2(W, -D), Vector2(W, D), 0.3, 2.3, 0.18, 0.85); wall(Vector2(W, D), Vector2(-W, D), 0.3, 1.9, 0.18, 0.9, 0.45)
	var ch := "#2c2420"; wood(ch)
	for c: Vector2 in [Vector2(-W, -D), Vector2(W, -D), Vector2(-W, D), Vector2(W, D), Vector2(0, -D)]: B.beam(Vector3(c.x, 0.2, c.y), Vector3(c.x + rf(-0.15, 0.15), rf(1.6, 2.9), c.y + rf(-0.12, 0.12)), 0.18, 0.18, 0.02)
	B.beam(Vector3(-W - 0.1, 2.55, -D), Vector3(W * 0.5, 2.5, -D), 0.18, 0.18, 0.02)
	if vr != 1: B.beam(Vector3(-W, 2.5, -D - 0.1), Vector3(-W, 2.55, D + 0.2), 0.18, 0.18, 0.02); B.beam(Vector3(-W + 0.1, 3.3, -0.1), Vector3(W * 0.35, 3.05, 0.1), 0.16, 0.16, 0.02)
	if vr != 1: for i in (5 if not far else 2): var x := -W + 0.1 + i * (0.62 if not far else 1.6); B.beam(Vector3(x, 2.5, -D - 0.25), Vector3(x + 0.04, 3.3, -0.05), 0.09, 0.09); if i < 3: B.beam(Vector3(x, rf(1.9, 2.45), D * rf(0.5, 1.1)), Vector3(x, 3.3, 0.05), 0.09, 0.09)
	B.beam(Vector3(0.3, 0.35, 1.2), Vector3(W + 0.1, 1.9, -0.9), 0.16, 0.16, 0.02); B.beam(Vector3(W - 0.4, 0.4, 1.5), Vector3(-0.6, 0.55, 0.4), 0.14, 0.14, 0.02)
	B.mat(P[2], 6, 0.7); var K: Transform3D = B.T; B.T = K * Transform3D(Basis.from_euler(Vector3([0.72, 0.5, 0.62][vr], 0, 0.06)), Vector3(-W * 0.45, [2.85, 1.0, 2.8][vr], [-0.98, 0.7, -0.95][vr]))   # what is left of the tiles
	if far: B.box(Vector3.ZERO, Vector3(2.5, 0.09, 1.4), 0.0)
	else: for i in 5: for j in (3 if vr != 2 else 2): if rf(0, 1) > 0.18: B.box(Vector3((i - 2) * 0.5, rf(-0.02, 0.03), (j - 1) * 0.5), Vector3(0.52, 0.09, 0.53), 0.0)
	B.T = K
	if not far: rubble(8, Vector2(W * 0.85, D * 0.8), Color(P[1]).darkened(0.12), 0.34); rubble(5, Vector2(2.2, 1.65), Color(P[2]), 0.22)
	return B.done(18 if not far else 8, 2.0, 36.0)

func _ruinwall() -> ArrayMesh:   # an estate's wall: plaster on field stones under a little roof of tiles, breached
	B.mat(P[4], 5, 0.95); B.box(Vector3(0, 0.1, 0), Vector3(6.0, 0.9, 0.7), 0.05)
	if not far: for i in 22: B.ico(Vector3(-2.85 + (i / 2) * 0.57, 0.1 + rf(0, 0.36), 0.3 * (1 if i % 2 else -1)), Vector3(rf(0.24, 0.33), rf(0.18, 0.25), 0.12), 1)
	var br := [0.75, 0.2, 0.5][vr] as float; B.mat(P[1], 8, 0.95); wall(Vector2(-2.95, 0), Vector2(2.95, 0), 0.5, 2.45, 0.5, 0.55, br); wood(); 
	for i in 4: var x := -2.9 + i * 1.93; if absf(x / 5.9 + 0.5 - br) > 0.12: B.beam(Vector3(x, 0.4, 0), Vector3(x + rf(-0.05, 0.05), 2.5, 0), 0.2, 0.56, 0.02)
	for i in (12 if not far else 0):   # the tiles that are still up
		var x := -2.75 + i * 0.5; if absf(x / 5.9 + 0.5 - br) < 0.2 or (sin(i * 2.7 + vr) < -0.4): continue
		for sz: float in [-1.0, 1.0]: B.mat(P[2], 6, 0.7); B.box(Vector3(x, 2.62 + rf(-0.02, 0.02), sz * 0.24), Vector3(0.51, 0.09, 0.62), 0.0, Vector3(0.5 * sz, 0, rf(-0.03, 0.03)))
		B.mat("#44474b", 5); B.box(Vector3(x, 2.82, 0), Vector3(0.51, 0.16, 0.2), 0.0)
	if not far: B.T = Transform3D(Basis.IDENTITY, Vector3((br - 0.5) * 5.9, 0, 0)); rubble(9, Vector2(0.9, 0.22), Color(P[1]).darkened(0.1), 0.36); rubble(6, Vector2(1.2, 0.3), Color(P[2]), 0.22)
	return B.done(18 if not far else 8, 1.8, 36.0)

func _lantern() -> ArrayMesh:   # a garden lantern of carved stone
	var st := Color(P[4]).lightened(0.12); var n := 6 if not far else 5; B.jit = 0.03; B.mat(st, 5, 0.95)
	B.turn(Vector3.ZERO, [[-0.3, 0.44], [0.10, 0.44], [0.16, 0.36], [0.24, 0.30]], n); B.turn(Vector3(0, 0.2, 0), [[0, 0.17], [0.1, 0.15], [0.62, 0.13], [0.70, 0.17], [0.76, 0.15], [1.16, 0.15], [1.22, 0.2]], 12 if not far else 5)
	B.turn(Vector3(0, 1.4, 0), [[0, 0.2], [0.10, 0.38], [0.18, 0.38]], n)
	for i in 6: var a := i / 6.0 * TAU; B.beam(Vector3(cos(a) * 0.27, 1.56, sin(a) * 0.27), Vector3(cos(a) * 0.27, 1.98, sin(a) * 0.27), 0.09, 0.09, 0.015) if not far else null
	B.mat("#ffd58a", 0, 0.9, 0.0, 1.0); B.turn(Vector3(0, 1.56, 0), [[0, 0.22], [0.42, 0.22]], 6)
	B.mat(st, 5, 0.95); B._new(); var g := []
	for r in [[1.96, 0.30, 0.0], [1.98, 0.50, 0.10], [2.04, 0.50, 0.12], [2.14, 0.30, 0.03], [2.28, 0.12, 0.0]]:   # a six-cornered hat, its corners curled up
		var l := PackedVector3Array(); for i in 12: var a := (i + 0.5) / 12.0 * TAU; var c := pow(absf(cos(a * 3.0)), 3.0); l.append(Vector3(cos(a) * r[1] * (0.9 + 0.14 * c), r[0] + r[2] * c, -sin(a) * r[1] * (0.9 + 0.14 * c)))
		g.append(l)
	B.skin(g, true, true); B.turn(Vector3(0, 2.26, 0), [[0, 0.11], [0.05, 0.13], [0.14, 0.10], [0.24, 0.01]], 8)
	if snow(): B.mat("#f3f8ff", 0); B.ico(Vector3(0, 2.13, 0), Vector3(0.46, 0.14, 0.46), 2 if not far else 1); B.ico(Vector3(0, 0.2, 0.05), Vector3(0.42, 0.07, 0.42), 1)
	elif reg == "jungle" and not far: B.mat("#4f7a34", 7); B.ico(Vector3(0.08, 2.12, 0), Vector3(0.4, 0.1, 0.38), 2); B.ico(Vector3(0, 0.16, 0.1), Vector3(0.42, 0.08, 0.4), 1)
	return B.done(20 if not far else 8, 1.0, 40.0)

## a toothed wheel lying in x-z: r = to the teeth's tips, th = thickness, hole = its bore; spokes 0 = solid
func gear(at: Transform3D, r: float, th: float, teeth: int, hole: float, spokes := 0, rim := 0.24, miss := 0.0) -> void:
	var K: Transform3D = B.T; B.T = B.T * at; B._new(); var d := r * 0.12; var out := PackedVector2Array(); var inn := PackedVector2Array(); var r1 := r * (1.0 - rim) if spokes > 0 else hole
	for i in teeth:
		var gone := rf(0, 1) < miss
		for e in [[-0.36, 0.0], [-0.20, 1.0], [0.20, 1.0], [0.36, 0.0]]: var a: float = (i + e[0]) / teeth * TAU; var q: float = r - d + d * (e[1] if not gone else 0.0); out.append(Vector2(cos(a), -sin(a)) * q); inn.append(Vector2(cos(a), -sin(a)) * r1)
	_ringy(out, inn, th, minf(0.03, th * 0.3))
	if spokes > 0:
		var o2 := PackedVector2Array(); var i2 := PackedVector2Array(); for i in 16: var a := i / 16.0 * TAU; o2.append(Vector2(cos(a), -sin(a)) * hole * 2.0); i2.append(Vector2(cos(a), -sin(a)) * hole)
		B._new(); _ringy(o2, i2, th * 1.25, 0.02)
		for i in spokes: var a := (i + 0.5) / spokes * TAU; B.box(Vector3(cos(a), 0, -sin(a)) * (hole * 1.9 + r1 * 1.02) * 0.5, Vector3(r1 * 1.02 - hole * 1.9, th * 0.7, r * 0.12), 0.02, Vector3(0, a, 0))
	B.T = K

func _ringy(o: PackedVector2Array, inn: PackedVector2Array, th: float, bv: float) -> void:   # between two outlines, thick, its outer edge softened
	var lo := PackedVector3Array(); var L := []
	for q: Array in [[inn, 0.0, -1.0], [o, bv, -1.0], [o, 0.0, -1.0 + bv * 2 / th], [o, 0.0, 1.0 - bv * 2 / th], [o, bv, 1.0], [inn, 0.0, 1.0], [inn, 0.0, -1.0]]:
		lo = PackedVector3Array(); for p: Vector2 in q[0]: var s: Vector2 = p * (1.0 - q[1] / maxf(p.length(), 0.01)); lo.append(Vector3(s.x, th * 0.5 * q[2], s.y))
		L.append(lo)
	B.skin(L, true, false)

func _pad() -> ArrayMesh:   # where a tower may stand: a round of dressed stone with a bronze race for its gear. The top is at y = 0.32.
	B.jit = 0.09; B.mat(P[4], 5, 0.95); var n := 12
	for i in n:   # the kerb
		var a0 := (i + 0.03) / n * TAU; var a1 := (i + 0.97) / n * TAU; wedge(a0, a1, 2.38, 2.9, -1.0, 0.32, 0.05)
	B.mat(Color(P[4]).lightened(0.10) if not burnt() else Color(P[4]).darkened(0.2), 5, 0.95)
	for i in 9: wedge((i + 0.53) / 9.0 * TAU, (i + 1.47) / 9.0 * TAU, 1.76, 2.36, -0.1, 0.295, 0.025)
	B.mat("#1b1a1c" if not burnt() else "#ff5a18", 0, 0.9, 0.0, 0.0 if not burnt() else 0.5); B.turn(Vector3(0, 0.0, 0), [[0.0, 2.6], [0.262, 2.6]], 24)   # the joints
	B.jit = 0.02; B.mat("#a87a34" if not burnt() else "#6b4326", 1, 0.45, 0.85); ring(1.62, 1.75, 0.0, 0.325); B.mat("#2a2624", 1, 0.6, 0.7); B.turn(Vector3.ZERO, [[0.0, 1.63], [0.268, 1.63]], 24)
	B.mat("#a87a34" if not burnt() else "#6b4326", 1, 0.45, 0.85); for i in 8: var a := (i + 0.5) / 8.0 * TAU; B.box(Vector3(cos(a) * 2.63, 0.33, -sin(a) * 2.63), Vector3(0.36, 0.05, 0.13), 0.015, Vector3(0, a, 0))
	if snow(): B.mat("#eff5fd", 0); for i in 5: var a := i * 2.4; B.ico(Vector3(cos(a) * rf(2.3, 2.8), 0.31, sin(a) * rf(2.3, 2.8)), Vector3(rf(0.2, 0.45), 0.05, rf(0.15, 0.3)), 1)
	elif not burnt(): B.mat("#5f7a36" if reg != "autumn" else "#a8602c", 7); for i in 4: var a := i * 2.4 + 0.5; B.ico(Vector3(cos(a) * 2.84, 0.24, sin(a) * 2.84), Vector3(0.24, 0.10, 0.2), 1)
	return B.done(14, 1.0, 34.0)

func wedge(a0: float, a1: float, r0: float, r1: float, y0: float, y1: float, bv: float) -> void:   # a stone of a ring
	B._new(); var g := []; y1 += rf(-0.012, 0.006)
	for q in [[y0, 0.0], [y1 - bv, 0.0], [y1, bv]]:
		var l := PackedVector3Array(); var e: float = q[1]
		for i in 3: var a := lerpf(a0 + e / r1, a1 - e / r1, i / 2.0); l.append(Vector3(cos(a) * (r1 - e), q[0], -sin(a) * (r1 - e)))
		for i in 3: var a := lerpf(a1 - e / r0, a0 + e / r0, i / 2.0); l.append(Vector3(cos(a) * (r0 + e), q[0], -sin(a) * (r0 + e)))
		g.append(l)
	B.skin(g, true, true)

func ring(r0: float, r1: float, y0: float, y1: float, n := 32) -> void:
	B._new(); var g := []
	for q in [[r1, y0], [r1, y1], [r0, y1], [r0, y0]]:
		var l := PackedVector3Array(); for i in n: var a := i / float(n) * TAU; l.append(Vector3(cos(a) * q[0], q[1], -sin(a) * q[0]))
		g.append(l)
	B.skin(g, true, false)

func _gear() -> ArrayMesh:   # the wheel that lies in an empty plot and turns when it may be built on (its middle is y = 0)
	B.jit = 0.03; B.mat("#96682a" if not burnt() else "#7a4a2a", 1, 0.5, 0.85); gear(Transform3D.IDENTITY, 1.56, 0.10, 16, 0.24, 5)
	B.mat("#7d5524", 1, 0.45, 0.9); gear(Transform3D(Basis.IDENTITY, Vector3(0, 0.035, 0)), 0.82, 0.07, 10, 0.3, 0); B.mat("#3a3230", 1, 0.5, 0.8); B.turn(Vector3(0, -0.05, 0), [[0, 0.22], [0.14, 0.22], [0.19, 0.12]], 10)
	return B.done(12, 0.6, 32.0)

func _banner() -> ArrayMesh:   # a clan's field banner: the pole in a cairn, a long cloth on its arm that the wind works at
	var K := []; B.mat(P[4], 5, 0.95); for i in 5: var a := i * 1.26; B.ico(Vector3(cos(a) * 0.28, 0.06, sin(a) * 0.28), Vector3(rf(0.24, 0.32), rf(0.16, 0.24), 0.24), 0 if i % 2 else 1)
	B.ico(Vector3(0, 0.2, 0), Vector3(0.26, 0.2, 0.26), 1); wood("#3a2a1e"); B.turn(Vector3.ZERO, [[-0.4, 0.065], [5.4, 0.045]], 7); B.beam(Vector3(-0.08, 5.15, 0), Vector3(1.12, 5.15, 0), 0.05, 0.05, 0.01)
	B.mat("#d9a93f", 1, 0.35, 0.9); B.turn(Vector3(0, 5.38, 0), [[0, 0.05], [0.05, 0.09], [0.14, 0.09], [0.24, 0.04], [0.42, 0.005]], 8); B.ico(Vector3(1.14, 5.15, 0), Vector3(0.05, 0.05, 0.05), 1); B.mat("#8a1f18", 9); B.beam(Vector3(0.05, 5.2, 0), Vector3(0.24, 4.6, 0.07), 0.05, 0.05)
	var c1: String = P[5 + vr]; var c2: String = P[7] if vr == 0 else (P[5] if P[7] == P[6] else P[7]); B.spin = [Vector4(0.05, 5.1, 0, 3000.0 + 36.0 + 0.42), Vector4(0, 1, 0, 2.3)]; B.jit = 0.0
	sheet(0.06, 1.04, 5.09, 1.55, 6, 14, 0.0, c1); sheet(0.06, 1.04, 4.94, 4.80, 6, 1, 0.012, c2); sheet(0.06, 1.04, 1.95, 1.72, 6, 1, 0.012, c2)
	for sg: float in [1.0, -1.0]:   # the crest: a toothed wheel round a disc
		B.mat(c2, 9, 0.9); B._new(); var n := 24; var c := Vector3(0.55, 3.75, 0.02 * sg)
		for i in n:
			var a := i / float(n) * TAU; var b := (i + 1.0) / n * TAU; var r1 := 0.36 if i % 3 != 2 else 0.30; var p := c + Vector3(cos(a), sin(a), 0) * 0.2; var q := c + Vector3(cos(b), sin(b), 0) * 0.2; var u := c + Vector3(cos(a), sin(a), 0) * r1; var v := c + Vector3(cos(b), sin(b), 0) * r1; var d := c + Vector3(cos(a), sin(a), 0) * 0.11; var e := c + Vector3(cos(b), sin(b), 0) * 0.11
			if sg > 0: B.tri(p, u, v); B.tri(p, v, q); B.tri(c, d, e)
			else: B.tri(p, v, u); B.tri(p, q, v); B.tri(c, e, d)
	B.spin = [Vector4.ZERO, Vector4.ZERO]
	return B.done(0, 1.0, 50.0)

func sheet(x0: float, x1: float, y0: float, y1: float, nx: int, ny: int, dz: float, c: String) -> void:   # cloth, seen from both sides
	B.mat(c, 9, 0.9); B._new(); B.quad(Vector3(x0, y1, dz), Vector3(x1, y1, dz), Vector3(x1, y0, dz), Vector3(x0, y0, dz), nx, ny); B._new(0.86); B.quad(Vector3(x1, y1, -dz), Vector3(x0, y1, -dz), Vector3(x0, y0, -dz), Vector3(x1, y0, -dz), nx, ny)

func _bridge() -> ArrayMesh:   # 16 m along x, 7.2 wide; the deck's top is y = 0.55 sin(PI u), as World.deck_y has it
	var top := func(x: float) -> float: return sin(clampf(x / 16.0 + 0.5, 0.0, 1.0) * PI) * 0.55
	var old: bool = reg == "ruins" or burnt(); var deckc: String = {"autumn": "#9a6b3e", "winter": "#8a6243", "ruins": "#7d6f5c", "volcano": "#3d2f2a"}[reg]; B.jit = 0.12; var n := 34
	for i in n:
		var x := -8.0 + (i + 0.5) * 16.0 / n; var s: float = (top.call(x + 0.1) - top.call(x - 0.1)) / 0.2; B.mat(deckc, 4, 0.85); B.box(Vector3(x, top.call(x) - 0.06, rf(-0.04, 0.04)), Vector3(16.0 / n - 0.025, 0.12, 7.2 + rf(-0.12, 0.12)), 0.018, Vector3(0, rf(-0.006, 0.006), atan(s)))
	B.jit = 0.05; wood(P[0] if not burnt() else "#1d1716")
	for z: float in [-3.3, -1.1, 1.1, 3.3]: for i in 8: var x := -8.0 + i * 2.0; B.beam(Vector3(x, top.call(x) - 0.30, z), Vector3(x + 2.0, top.call(x + 2.0) - 0.30, z), 0.24, 0.34, 0.02)
	for x: float in [-4.2, 0.0, 4.2]:   # piers
		for z: float in [-2.9, 0.0, 2.9]: B.turn(Vector3(x, -4.5, z), [[0, 0.25], [4.0 + top.call(x), 0.22]], 9); 
		B.beam(Vector3(x, top.call(x) - 0.62, -3.6), Vector3(x, top.call(x) - 0.62, 3.6), 0.34, 0.32, 0.03); B.beam(Vector3(x, -2.0, -2.9), Vector3(x, top.call(x) - 0.8, 0.0), 0.13, 0.13); B.beam(Vector3(x, -2.0, 2.9), Vector3(x, top.call(x) - 0.8, 0.0), 0.13, 0.13)
		B.mat("#4a4d52" if not burnt() else "#302a2a", 1, 0.55, 0.7); for z: float in [-2.9, 0.0, 2.9]: B.turn(Vector3(x, top.call(x) - 0.98, z), [[0, 0.255], [0.12, 0.255]], 9, 0, false); 
		wood(P[0] if not burnt() else "#1d1716")
	for sz: float in [-1.0, 1.0]:
		var z := 3.42 * sz
		for i in 9:
			var x := -7.7 + i * 15.4 / 8.0; var y: float = top.call(x); var end := i in [0, 8]; if reg == "ruins" and i in [3, 6] and sz > 0: continue
			B.mat(P[3], 3, 0.55); B.beam(Vector3(x, y - 0.35, z), Vector3(x, y + (1.35 if end else 1.0), z), 0.24 if end else 0.17, 0.24 if end else 0.17, 0.03)
			B.mat("#d2a23c" if not old else "#7d6a45", 1, 0.35 if not old else 0.6, 0.9)
			if end or not old: B.turn(Vector3(x, y + (1.34 if end else 0.99), z), [[0, 0.15], [0.05, 0.16], [0.09, 0.09], [0.16, 0.13], [0.24, 0.13], [0.33, 0.05], [0.40, 0.005]] if end else [[0, 0.11], [0.05, 0.11], [0.08, 0.02]], 10)
			B.box(Vector3(x, y + 0.06, z), Vector3(0.27 if end else 0.2, 0.10, 0.27 if end else 0.2), 0.0)
		for i in 12:
			var x := -7.7 + i * 15.4 / 12.0; var x2 := x + 15.4 / 12.0; if reg == "ruins" and sz > 0 and i in [3, 4, 5, 9]: continue
			B.mat(P[3], 2, 0.55); B.beam(Vector3(x, top.call(x) + 0.92, z), Vector3(x2, top.call(x2) + 0.92, z), 0.17, 0.13, 0.03); B.beam(Vector3(x, top.call(x) + 0.52, z), Vector3(x2, top.call(x2) + 0.52, z), 0.08, 0.12, 0.0); B.beam(Vector3(x, top.call(x) + 0.16, z), Vector3(x2, top.call(x2) + 0.16, z), 0.08, 0.10, 0.0)
			if snow(): B.mat("#f3f8ff", 0); B.beam(Vector3(x, top.call(x) + 1.03, z), Vector3(x2, top.call(x2) + 1.03, z), 0.18, 0.09, 0.03)
	if reg == "ruins": B.mat("#4f7a34", 7); for i in 9: var x := rf(-7, 7); B.ico(Vector3(x, top.call(x) + 0.0, rf(-3.3, 3.3)), Vector3(rf(0.25, 0.6), 0.04, rf(0.2, 0.4)), 1)
	for sx: float in [-1.0, 1.0]:   # the banks' ends: dressed stone, stepping down into the ground
		B.mat(P[4], 5, 0.95); B.jit = 0.12
		for i in 7: B.box(Vector3(sx * 8.22, -0.24, -3.3 + i * 1.1), Vector3(0.62, 0.46, 1.06), 0.05)
		for i in 5: B.box(Vector3(sx * 8.1, -0.7, -3.0 + i * 1.5), Vector3(0.9, 0.5, 1.45), 0.05); B.box(Vector3(sx * 7.9, -1.2, -3.0 + i * 1.5), Vector3(0.9, 0.55, 1.45), 0.05)
		for sz: float in [-1.0, 1.0]:
			B.box(Vector3(sx * 8.25, 0.02, sz * 3.95), Vector3(0.75, 0.95, 0.6), 0.07); B.mat(Color(P[4]).lightened(0.08), 5, 0.95); B.box(Vector3(sx * 8.25, 0.54, sz * 3.95), Vector3(0.86, 0.14, 0.7), 0.04)
			if snow(): B.mat("#f3f8ff", 0); B.ico(Vector3(sx * 8.25, 0.61, sz * 3.95), Vector3(0.4, 0.12, 0.32), 1)
			B.mat(P[4], 5, 0.95)
	return B.done(14, 1.6, 34.0)

func _torii() -> ArrayMesh:   # 4.4 m between its posts
	var c: String = P[3]; var old: bool = reg == "ruins" or burnt(); B.jit = 0.04
	for sx: float in [-1.0, 1.0]:
		var h := 4.3 if not (old and sx > 0) else 2.4
		B.mat(P[4], 5, 0.95); B.turn(Vector3(sx * 2.2, -0.3, 0), [[0, 0.5], [0.45, 0.46], [0.55, 0.36]], 10); B.mat("#1f1a1a", 3, 0.7); B.turn(Vector3(sx * 2.2, 0.2, 0), [[0, 0.29], [0.4, 0.28]], 14)
		B.mat(c, 3, 0.6); B.turn(Vector3(sx * 2.2, 0.55, 0), [[0, 0.24], [h - 0.55, 0.20]], 14, 0, true, Vector3(0, 0, sx * 0.03))
	if old: var K: Transform3D = B.T; B.T = K * Transform3D(Basis.from_euler(Vector3(0.1, 0.12, -0.42)), Vector3(0.5, -0.9, 0.2)); lintel(c); B.T = K
	else: lintel(c)
	return B.done(16, 2.0, 38.0)

func lintel(c: String) -> void:
	B.mat(c, 2, 0.6); B.box(Vector3(0, 3.55, 0), Vector3(5.4, 0.28, 0.22), 0.03); B.box(Vector3(0, 3.98, 0), Vector3(0.34, 0.7, 0.16), 0.02)
	B.mat("#d9a93f", 1, 0.4, 0.9); B.box(Vector3(0, 3.98, 0.1), Vector3(0.24, 0.56, 0.05), 0.01)
	for k in 8:
		var x := -3.2 + k * 0.8; var y := func(q: float) -> float: return 4.45 + 0.34 * pow(absf(q) / 3.2, 2.4)
		B.mat(c, 2, 0.6); B.beam(Vector3(x, y.call(x), 0), Vector3(x + 0.8, y.call(x + 0.8), 0), 0.34, 0.26, 0.02); B.mat("#241d1d", 2, 0.6); B.beam(Vector3(x * 1.03, y.call(x) + 0.2, 0), Vector3((x + 0.8) * 1.03, y.call(x + 0.8) + 0.2, 0), 0.5, 0.14, 0.02)
		if snow(): B.mat("#f3f8ff", 0); B.beam(Vector3(x * 1.02, y.call(x) + 0.33, 0), Vector3((x + 0.8) * 1.02, y.call(x + 0.8) + 0.33, 0), 0.46, 0.14, 0.05)
	B.mat("#c9b27a" if not burnt() else "#4a382a", 7, 0.95); B.tube([Vector3(-2.0, 3.35, 0.16), Vector3(-1.0, 3.12, 0.2), Vector3(0, 3.04, 0.22), Vector3(1.0, 3.12, 0.2), Vector3(2.0, 3.35, 0.16)], 0.09, 0.09, 7)   # the straw rope and its paper streamers
	B.mat("#f0e9da" if not burnt() else "#6a5648", 9); for i in 4: var x := -1.35 + i * 0.9; for k in (3 if not burnt() else [3, 1, 2, 1][i]): B.box(Vector3(x + (0.05 if k % 2 else -0.05), 2.95 - k * 0.17, 0.22), Vector3(0.14, 0.19, 0.012), 0.0, Vector3(0, 0, 0.25 * (1 if k % 2 else -1)))

func _well() -> ArrayMesh:
	B.jit = 0.1; B.mat(P[4], 5, 0.95); for k in 3: for i in 9: wedge((i + 0.03 + k * 0.5) / 9.0 * TAU, (i + 0.97 + k * 0.5) / 9.0 * TAU, 0.68, 0.98, -0.2 + k * 0.32, 0.11 + k * 0.32, 0.04)
	B.mat("#0c1418", 0, 0.2); B.turn(Vector3(0, 0, 0), [[0.2, 0.7], [0.3, 0.7]], 14); wood()
	for sx: float in [-1.0, 1.0]: B.beam(Vector3(sx * 1.05, -0.2, 0), Vector3(sx * 1.05, 2.3, 0), 0.15, 0.15, 0.02)
	B.beam(Vector3(-1.2, 1.9, 0), Vector3(1.2, 1.9, 0), 0.12, 0.12, 0.02); B.mat("#caa86a", 7); B.tube([Vector3(0.1, 1.9, 0.08), Vector3(0.1, 1.05, 0.1)], 0.02, 0.02, 5); wood("#8a6238"); B.turn(Vector3(0.1, 0.78, 0.1), [[0, 0.13], [0.28, 0.17]], 10); wood("#7a5636", 4); B.turn(Vector3(0, 1.9, 0), [[-0.16, 0.16], [0.16, 0.16]], 12, 0, true, Vector3(0, 0, PI / 2))
	B.mat(P[2], 7 if reg != "ruins" else 6, 0.95); B.roof(Vector2(1.5, 0.95), 2.2, 2.85, 1.0, 0.15, 0.08, 0.14, 3, 4); wood(); B.beam(Vector3(-1.15, 2.88, 0), Vector3(1.15, 2.88, 0), 0.1, 0.1, 0.02)
	if snow(): white(Vector2(1.5, 0.95), 2.1, 2.8, 1.0)
	return B.done(18, 1.4, 38.0)

func _jizo() -> ArrayMesh:   # little stone guardians in red bibs, one of them clockwork
	B.jit = 0.03
	for i in 3:
		var x := (i - 1) * 0.72; var s: float = [0.9, 1.1, 0.82][i]; B.mat(P[4], 5, 0.95); B.box(Vector3(x, 0.05, 0), Vector3(0.58, 0.3, 0.55), 0.05); B.mat(Color(P[4]).lightened(0.14), 5, 0.95)
		B.turn(Vector3(x, 0.18, 0), [[0, 0.21 * s], [0.12 * s, 0.2 * s], [0.5 * s, 0.15 * s], [0.62 * s, 0.09 * s]], 14); B.ico(Vector3(x, 0.18 + 0.74 * s, 0.01), Vector3(0.155, 0.17, 0.15) * s, 2)
		B.mat("#b5261e", 9); B.turn(Vector3(x, 0.18 + 0.36 * s, 0), [[0, 0.2 * s], [0.22 * s, 0.12 * s]], 14, 0, false); B.turn(Vector3(x, 0.18 + 0.83 * s, 0), [[0, 0.16 * s], [0.06 * s, 0.13 * s], [0.1 * s, 0.04 * s]], 12)
		B.mat("#2a2522", 0); for sx: float in [-1.0, 1.0]: B.box(Vector3(x + sx * 0.05 * s, 0.18 + 0.735 * s, 0.153 * s), Vector3(0.05, 0.012, 0.012) * s, 0.0)
	B.mat("#c0903f", 1, 0.4, 0.9); gear(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.66, -0.22)), 0.16, 0.04, 10, 0.05)
	if snow(): B.mat("#f3f8ff", 0); for i in 3: B.ico(Vector3((i - 1) * 0.72, 0.18 + 0.95 * [0.9, 1.1, 0.82][i], 0), Vector3(0.15, 0.06, 0.14), 1)
	return B.done(18, 0.8, 42.0)

func _wreck() -> ArrayMesh:   # what is left of an old war machine: its great wheels, sunk in the ground and rusted
	B.jit = 0.1; var c := "#7a4a2c" if not burnt() else "#3d2a24"; B.mat(c, 1, 0.8, 0.55); gear(Transform3D(Basis.from_euler(Vector3(1.25, 0.2, 0.25)), Vector3(0, 0.9, 0)), 3.4, 0.5, 22, 0.42, 6, 0.2, 0.18)
	B.mat("#8c6238" if not burnt() else "#4a332a", 1, 0.75, 0.6); gear(Transform3D(Basis.from_euler(Vector3(0.35, 0.4, -0.5)), Vector3(3.4, 0.35, 0.9)), 1.7, 0.36, 14, 0.3, 5, 0.25, 0.1); B.mat("#5b4a40", 1, 0.8, 0.6); B.tube([Vector3(-0.4, 0.8, -1.6), Vector3(0.2, 1.4, 2.4)], 0.24, 0.24, 10)
	for i in 4: B.tube([Vector3(-3.2 + i * 0.5, -0.3, 1.0), Vector3(-3.3 + i * 0.5, 1.5 - i * 0.2, 0.7), Vector3(-2.4 + i * 0.5, 2.4 - i * 0.3, 0.1)], 0.12, 0.06, 6)   # ribs
	B.mat("#6b4a34", 1, 0.8, 0.55); B.box(Vector3(-2.6, 0.2, 1.9), Vector3(1.6, 0.12, 1.2), 0.03, Vector3(0.3, 0.5, 0.25)); B.box(Vector3(1.6, 0.1, -1.5), Vector3(1.2, 0.1, 1.5), 0.03, Vector3(-0.2, 0.9, 0.15))
	if snow(): B.mat("#f3f8ff", 0); B.ico(Vector3(3.4, 0.55, 0.9), Vector3(1.5, 0.2, 1.4), 2); B.ico(Vector3(-2.6, 0.3, 1.9), Vector3(0.9, 0.2, 0.7), 1)
	elif not burnt(): B.mat("#5f7a36" if reg != "autumn" else "#a8602c", 7); B.ico(Vector3(0.2, -0.1, 0.5), Vector3(2.4, 0.42, 1.5), 2); B.ico(Vector3(3.3, 0.45, 0.8), Vector3(0.8, 0.16, 0.7), 1)
	return B.done(18, 2.4, 34.0)

func _cart() -> ArrayMesh:   # left at the roadside
	B.jit = 0.08; wood("#7d5a38", 2); var K: Transform3D = B.T; B.T = K * Transform3D(Basis.from_euler(Vector3(0, 0, -0.16)), Vector3(0, 0.72, 0)); for i in 6: B.box(Vector3(0, 0, -0.55 + i * 0.22), Vector3(2.4, 0.06, 0.2), 0.01)
	for sz: float in [-1.0, 1.0]: B.box(Vector3(0, 0.22, sz * 0.66), Vector3(2.4, 0.32, 0.05), 0.01); B.beam(Vector3(-0.2, -0.06, sz * 0.5), Vector3(2.9, -0.02, sz * 0.42), 0.09, 0.09, 0.02)
	if reg != "ruins": B.mat("#c9a65c", 7); for i in 4: B.turn(Vector3(-0.8 + i * 0.5, 0.28 + (i % 2) * 0.04, rf(-0.15, 0.15)), [[-0.6, 0.18], [-0.5, 0.25], [0.5, 0.25], [0.6, 0.18]], 10, 0.05, true, Vector3(PI / 2, rf(-0.1, 0.1), 0))
	B.T = K
	for sz: float in [-1.0, 1.0]:
		var W := Transform3D(Basis.from_euler(Vector3(PI / 2 + (0.0 if sz < 0 or reg != "ruins" else 1.2), 0, 0)), Vector3(-0.1, 0.62 if sz < 0 or reg != "ruins" else 0.15, sz * (0.86 if sz < 0 or reg != "ruins" else 1.5))); B.T = K * W; wood("#5f4229", 0); ring(0.52, 0.64, -0.05, 0.05, 20); B.turn(Vector3.ZERO, [[-0.1, 0.12], [0.1, 0.12]], 10); for i in 8: var a := i / 8.0 * TAU; B.beam(Vector3(cos(a) * 0.1, 0, sin(a) * 0.1), Vector3(cos(a) * 0.54, 0, sin(a) * 0.54), 0.05, 0.05, 0.0)
		B.mat("#4a4d52", 1, 0.6, 0.7); ring(0.635, 0.665, -0.04, 0.04, 20); B.T = K
	return B.done(16, 1.2, 38.0)

func _field() -> ArrayMesh:   # a kitchen garden: ridged rows, cabbages or tea, a fence, a scarecrow
	B.jit = 0.08; B.mat("#5d4128", 7, 0.98)
	for r in 6:
		var z := -2.0 + r * 0.8; B.mat("#5d4128", 0, 0.98); B.ico(Vector3(0, -0.05, z), Vector3(3.2, 0.2, 0.3), 1)
		for i in 9: var x := -2.7 + i * 0.67 + rf(-0.06, 0.06); B.mat(["#7fae4a", "#4f8a3c"][vr] if r % 2 == 0 else ["#a9c45e", "#5f9a44"][vr], 7); B.turn(Vector3(x, 0.08, z), [[0, 0.12], [0.1, 0.22], [0.2, 0.14], [0.24, 0.02]] if vr == 0 else [[0, 0.2], [0.16, 0.31], [0.34, 0.24], [0.42, 0.04]], 7, 0.15)
	wood("#8a6a48"); for i in 7: B.beam(Vector3(-3.4 + i * 1.13, -0.2, 2.75), Vector3(-3.4 + i * 1.13, 0.75, 2.75), 0.08, 0.08, 0.01)
	for y: float in [0.3, 0.6]: B.beam(Vector3(-3.5, y, 2.75), Vector3(3.5, y + 0.02, 2.75), 0.05, 0.06, 0.01)
	B.beam(Vector3(1.4, -0.2, 0.4), Vector3(1.4, 1.75, 0.4), 0.07, 0.07); B.beam(Vector3(0.7, 1.3, 0.4), Vector3(2.1, 1.3, 0.4), 0.06, 0.06); B.mat("#33507e", 9); B.turn(Vector3(1.4, 0.75, 0.4), [[0, 0.3], [0.62, 0.17]], 10, 0.1); B.box(Vector3(1.4, 1.27, 0.4), Vector3(1.15, 0.2, 0.14), 0.04); B.mat("#e0c890", 7); B.ico(Vector3(1.4, 1.62, 0.4), Vector3(0.17, 0.18, 0.17), 2); B.mat("#b98f4a", 7); B.turn(Vector3(1.4, 1.7, 0.4), [[0, 0.36], [0.05, 0.3], [0.24, 0.02]], 14)
	return B.done(14, 1.0, 45.0)

func _hayrack() -> ArrayMesh:   # rice drying on poles after the harvest
	wood("#7d5f3c"); for x: float in [-2.2, 0.0, 2.2]: for sz: float in [-1.0, 1.0]: B.beam(Vector3(x, -0.2, sz * 0.55), Vector3(x, 1.75, -sz * 0.08), 0.08, 0.08, 0.01)
	B.beam(Vector3(-2.7, 1.55, 0), Vector3(2.7, 1.55, 0), 0.08, 0.08, 0.02); B.jit = 0.12; B.mat("#d3ab55", 7, 0.95)
	for i in 21: var x := -2.5 + i * 0.25; for sz: float in [-1.0, 1.0]: B.turn(Vector3(x, 1.62, sz * 0.05), [[-0.95 + rf(-0.08, 0.08), 0.17], [-0.6, 0.15], [-0.12, 0.08], [0.02, 0.05]], 6, 0.12, true, Vector3(-sz * 0.24, 0, 0))
	return B.done(14, 1.2, 45.0)

func _woodpile() -> ArrayMesh:
	B.jit = 0.14; for k in 5: for i in 9 - k % 2: wood("#8a6a48", 4); B.turn(Vector3(-1.2 + (i + (k % 2) * 0.5) * 0.3, 0.14 + k * 0.25, 0), [[-0.55, 0.14], [0.55, 0.14]], 8, 0.08, true, Vector3(PI / 2, 0, 0)); B.mat("#d8b98a", 0); B.turn(Vector3(-1.2 + (i + (k % 2) * 0.5) * 0.3, 0.14 + k * 0.25, 0.553), [[0, 0.115], [0.006, 0.115]], 8, 0, true, Vector3(PI / 2, 0, 0))
	wood(); for sx: float in [-1.0, 1.0]: B.beam(Vector3(sx * 1.42, -0.2, 0), Vector3(sx * 1.42, 1.5, 0), 0.1, 0.1, 0.01)
	B.mat("#f3f8ff", 0); B.ico(Vector3(0, 1.32, 0), Vector3(1.4, 0.18, 0.62), 2)
	B.mat("#6b4a2c", 4); B.turn(Vector3(2.1, -0.1, 0.2), [[0, 0.34], [0.5, 0.3]], 12); B.mat("#7b828c", 1, 0.4, 0.8); B.box(Vector3(2.1, 0.62, 0.2), Vector3(0.05, 0.16, 0.26), 0.01, Vector3(0.3, 0, 0)); wood("#a9845a"); B.beam(Vector3(2.1, 0.62, 0.2), Vector3(2.1, 0.95, 0.85), 0.05, 0.05, 0.01)
	return B.done(16, 1.0, 40.0)
