extends SceneTree
## Finds every house, hut and ruin of the realms a place it could have been built on: a few steps along the hill and its long side along the slope, clear of
## roads, water, plots, boulders and each other, then cuts its terrace to the land AS DRAWN (KsFooting.fit). Writes assets/world/<id>/world.json in place,
## touching only those places. Run it again after moving buildings or land; a building that stands well stays where it is.
##   godot --headless --path . --script tools/world/site_buildings.gd -- [--map=N] [--dry]

const TALL := 2.3    # nobody builds a cottage on a terrace taller than this (times its scale): such a place is left out (2.5 m at most where he can walk up to it)
var W: Node; var grids := {}; var routes: Array = []; var trees: Array = []

func _init() -> void:
	var only := -1; var dry := "--dry" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args(): if a.begins_with("--map="): only = int(a.substr(6))
	await process_frame
	W = root.get_node("World"); var maps: Array = root.get_node("KsData").table("maps")
	for m in maps.size():
		if only >= 0 and m != only: continue
		var holder := Node3D.new(); root.add_child(holder); W.build(m, 0, holder); _map(maps[m].id, dry); W.dispose(); await process_frame
	quit()

func _map(id: String, dry: bool) -> void:
	var path := "res://assets/world/%s/world.json" % id; var text := FileAccess.get_file_as_string(path); var d: Dictionary = JSON.parse_string(text)
	grids = {}
	for g in d.grids: var f := FileAccess.open("res://assets/world/%s/%s.bin" % [id, g.name], FileAccess.READ); grids[g.name] = [f.get_buffer(int(g.nC) * int(g.nC) * 4).to_float32_array(), int(g.nC), float(g.x0), float(g.S)]
	routes = []
	for rt in root.get_node("Nav").routes: for k in range(0, rt.pts.size(), 2): routes.append(rt.pts[k])
	trees = []; for p in W.map.props: if KsSolids.ROUND.has(p.kind): for t in p.pts: trees.append(Vector2(t[0], t[2]))
	var all := []; var from := 0
	for p in d.props: if KsFooting.HALF.has(p.kind): for t in p.pts: all.append([p.kind, t, Vector2(t[0], t[2])])
	if all.is_empty(): return
	var before := 0.0; var after := 0.0; var worst := 0.0; var cut := 0; var gone := []; var moved := 0; var near := 0.0
	for i in all.size():
		var e: Array = all[i]; var t0: Array = e[1].slice(0, 5); var far := Vector2(t0[0], t0[2]).length() > 165.0; var R := (16.0 if far else (10.0 if Vector2(t0[0], t0[2]).length() > 90.0 else 4.0)) * (1.0 if e[0] != "ruinwall" else 0.7)
		var road := minf(_road(e[0], t0), 3.4); var best: Array = []; var bc := INF; var s: float = t0[4]; before += _fall(e[0], t0)
		for q in (1 + 12 * 4):
			var o := Vector2.ZERO if q == 0 else Vector2.from_angle((q - 1) % 12 * TAU / 12.0 + (q - 1) / 12 * 0.26) * R * ((q - 1) / 12 + 1) / 4.0; var x: float = t0[0] + o.x; var z: float = t0[2] + o.y
			var g := Vector2(_g(x + 2.0, z).x - _g(x - 2.0, z).x, _g(x, z + 2.0).x - _g(x, z - 2.0).x); var turns := [t0[3]]
			if g.length() > 0.3:   # long side along the hill, whichever way round is nearer to how it stood
				var along := atan2(g.x, g.y); var dt := angle_difference(t0[3], along); if absf(dt) > PI / 2: dt -= PI * signf(dt)
				turns.append(t0[3] + dt * 0.6); turns.append(t0[3] + dt)
			for a: float in turns:
				var t := [x, 0.0, z, a, s]; var c := pow(maxf(0.0, _fall(e[0], t) / s - 0.35), 1.5) * 1.6 + o.length() / R * 0.8 + absf(angle_difference(a, t0[3])) * 0.3
				if c >= bc: continue
				if q > 0 or a != t0[3]:
					if _wet(e[0], t) or _road(e[0], t) < road - 0.01: continue
					if W.plots.any(func(p): return Vector2(p.x - x, p.z - z).length() < 3.2 + 2.6 * s) or W.rock_solids.any(func(r): return Vector2(r[0] - x, r[1] - z).length() < r[2] + 2.0 * s): continue
				for w: Vector2 in trees: if (w - Vector2(x, z)).length_squared() < 50.0: c += maxf(0.0, 1.1 - _off(e[0], t, w)) * 1.5   # (no trunk in its walls, nor a nook between them)
				for j in all.size():
					if j == i or gone.has(j) or (all[j][2] - Vector2(x, z)).length_squared() > 170.0: continue
					c += _over(e[0], t, all[j][0], all[j][1], 1.6) * (1.5 if far else 4.0)   # (room for him to walk between)
				if c < bc: bc = c; best = t
		if best[0] != t0[0] or best[3] != t0[3]: moved += 1
		best[0] = snappedf(best[0], 0.001); best[2] = snappedf(best[2], 0.001); best[3] = snappedf(fposmod(best[3], TAU), 0.0001); var tall := KsFooting.fit(e[0], best, _g)
		var into := 0.0; for j in i: if not gone.has(j) and (all[j][2] - Vector2(best[0], best[2])).length_squared() < 170.0: into = maxf(into, _over(e[0], best, all[j][0], all[j][1]))
		if into > 0.3 or tall > TALL or (not far and tall * s > 2.5): gone.append(i); all[i][2] = Vector2(1e6, 1e6); continue
		after += tall * s; worst = maxf(worst, tall * s); near = maxf(near, 0.0 if far else tall * s); if tall > 1.5: cut += 1
		all[i][1] = best; all[i][2] = Vector2(best[0], best[2])
	var over := 0; var wood := 0; for e in all: for w in trees: if e[2].x < 1e5 and e[2].distance_squared_to(w) < 50.0 and _off(e[0], e[1], w) < 0.0: wood += 1
	for i in all.size(): for j in i: if not gone.has(i) and not gone.has(j) and (all[i][2] - all[j][2]).length_squared() < 100.0 and _over(all[i][0], all[i][1], all[j][0], all[j][1]) > 0.12: over += 1
	print("SITE %s: %d buildings, %d moved or turned, %d left out; land under them fell %.1f m, their terraces stand %.1f m (tallest %.1f, near %.1f), %d over 1.5; %d pairs in each other, %d trees in them" % [id, all.size(), moved, gone.size(), before / all.size(), after / maxi(1, all.size() - gone.size()), worst, near, cut, over, wood])
	if dry: return
	var i := 0
	for p in d.props:   # only these lists of places change in the file
		if not KsFooting.HALF.has(p.kind): continue
		var at := text.find("\"kind\":\"%s\",\"far\":%s," % [p.kind, "true" if p.far else "false"], from); at = text.find("\"pts\":[", at) + 7; var end := text.find("]]", at) + 1; var out := PackedStringArray()
		for k in p.pts.size():
			if not gone.has(i): var t: Array = all[i][1]; out.append("[" + ",".join(t.map(func(v): return String.num(v, 4))) + "]")
			i += 1
		text = text.substr(0, at) + ",".join(out) + text.substr(end); from = at
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(text)

## lowest and highest the drawn land can be at a spot (between two rings of the land it is eased from one to the other)
func _g(x: float, z: float) -> Vector2:
	var m := maxf(absf(x), absf(z))
	if m <= 111.9: var h: float = W.height(x, z); return Vector2(h, h)
	if m <= 219.9: var h := _tri("far_0", x, z); return Vector2(h, h)
	var b := _tri("far_1", x, z); if m > 262.0: return Vector2(b, b)
	var a: float = W.height(x, z); return Vector2(minf(a, b), maxf(a, b))

func _tri(nm: String, x: float, z: float) -> float:
	var G: Array = grids[nm]; var n: int = G[1]; var fx: float = (x - G[2]) / G[3]; var fz: float = (z - G[2]) / G[3]; var i := clampi(int(fx), 0, n - 2); var j := clampi(int(fz), 0, n - 2); var u := fx - i; var v := fz - j
	var a: float = G[0][j * n + i]; var b: float = G[0][j * n + i + 1]; var c: float = G[0][(j + 1) * n + i]; var d: float = G[0][(j + 1) * n + i + 1]
	return a + (b - a) * u + (d - b) * v if u >= v else a + (d - c) * u + (c - a) * v

func _pt(kind: String, t: Array, a: float, b: float, m := 0.0) -> Vector2:
	var H: Vector2 = KsFooting.HALF[kind]; var c := cos(float(t[3])); var n := sin(float(t[3])); var p: float = a * (H.x * t[4] + m); var q: float = b * (H.y * t[4] + m); return Vector2(t[0] + p * c + q * n, t[2] - p * n + q * c)

func _fall(kind: String, t: Array) -> float:   # how much the land falls under it
	var lo := INF; var hi := -INF
	for a: float in [-1.0, 0.0, 1.0]: for b: float in [-1.0, 0.0, 1.0]: var p := _pt(kind, t, a, b); var g := _g(p.x, p.y); lo = minf(lo, g.x); hi = maxf(hi, g.y)
	return hi - lo

func _wet(kind: String, t: Array) -> bool:
	for a: float in [-1.0, 0.0, 1.0]: for b: float in [-1.0, 1.0]: var p := _pt(kind, t, a, b, 0.6); if W.wet_at(p.x, p.y, 0.8): return true
	return false

func _road(kind: String, t: Array) -> float:   # to the nearest road's middle, from its wall
	if Vector2(t[0], t[2]).length() > 175.0: return 99.0
	var H: Vector2 = KsFooting.HALF[kind] * t[4]; var c := cos(float(t[3])); var n := sin(float(t[3])); var best := 99.0
	for r: Vector2 in routes:
		var x: float = r.x - t[0]; var z: float = r.y - t[2]; if x * x + z * z > 120.0: continue
		best = minf(best, Vector2(maxf(0.0, absf(x * c - z * n) - H.x), maxf(0.0, absf(x * n + z * c) - H.y)).length())
	return best

func _off(kind: String, t: Array, w: Vector2) -> float:   # how far a spot is from its walls (less than 0: inside)
	var c := cos(float(t[3])); var n := sin(float(t[3])); var x: float = w.x - t[0]; var z: float = w.y - t[2]; var a: float = absf(x * c - z * n) - KsFooting.HALF[kind].x * t[4]; var b: float = absf(x * n + z * c) - KsFooting.HALF[kind].y * t[4]
	return maxf(a, b) if a < 0.0 or b < 0.0 else Vector2(a, b).length()

func _over(k0: String, t0: Array, k1: String, t1: Array, gap := 0.3) -> float:   # how far two stand in each other or nearer than gap, metres (0 = clear)
	var A: Vector2 = KsFooting.HALF[k0] * t0[4]; var B: Vector2 = KsFooting.HALF[k1] * t1[4]; var d := Vector2(t1[0] - t0[0], t1[2] - t0[2]); var least := INF
	var a0 := Vector2(cos(float(t0[3])), -sin(float(t0[3]))); var a1 := Vector2(sin(float(t0[3])), cos(float(t0[3]))); var b0 := Vector2(cos(float(t1[3])), -sin(float(t1[3]))); var b1 := Vector2(sin(float(t1[3])), cos(float(t1[3])))
	for ax: Vector2 in [a0, a1, b0, b1]:
		least = minf(least, absf(a0.dot(ax)) * A.x + absf(a1.dot(ax)) * A.y + absf(b0.dot(ax)) * B.x + absf(b1.dot(ax)) * B.y + gap - absf(d.dot(ax))); if least <= 0.0: return 0.0
	return least
