extends SceneTree
## Measures how every foe and boss goes down when it dies (Frac.pose, shaders/fx/ks_frac.gdshader) from its baked pieces:
##   data/frac_fall.json  id -> {how, hip, low, drop, k, zf, zb, w, h}   in the model's own metres
##     how   "sink": its legs give out and it drops on its belly. Anything wide or low: beasts, spiders, wagons, snakes.
##           "over": it buckles and falls over, a quarter turn and no more. Only who is tall and narrow, a humanoid, or a bell.
##     hip   the highest pivot of its legs    low  where its feet stand    drop  how far the belly is from the ground
##     k     how much further out its feet are than the middle of its legs
##     zf / zb / w   how far its body reaches forward, back and to the side: the edge it falls over    h  its height
## Run again after frac_bake.gd:  godot --headless --path . --script scripts/render/frac_fall.gd
const DIR := "res://assets/fx/frac/"
## who may fall over: [forward, back, side] chances, and "squat": its legs are too short to kneel, they slide out from under it
const OVER := {
	"uma": [3, 2, 2], "tinder": [3, 2, 2], "stalker": [3, 2, 2], "kirin": [3, 2, 2], "marauder": [3, 2, 1], "golem": [2, 2, 1],
	"ushi": [1, 1, 3, "squat"],
	"kagebo": [3, 1, 1], "kagutsu": [2, 2, 0], "karasu": [2, 2, 0], "mukuro": [3, 1, 1], "raijin": [2, 2, 0],
	"mannendokei": [2, 0, 1, "squat"], "tekkosen": [2, 1, 2, "stiff"], "wanyudo": [0, 0, 1, "stiff"]}
## it stands on a big wheel in front: only its hind legs give out (drop = a + b z)
const TILT := {"tora": [0.315, -0.45]}

func _init() -> void:
	await process_frame
	var F := root.get_node("Frac"); var out := {}
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with("_hi.res"):
			var id := f.trim_suffix("_hi.res")
			if root.get_node("KsData").entry("enemy", id).get("kite", false): continue
			var a := (load(DIR + f) as ArrayMesh).surface_get_arrays(0)
			out[id] = _measure(id, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_CUSTOM0], a[Mesh.ARRAY_CUSTOM1], a[Mesh.ARRAY_CUSTOM2])
		elif f.ends_with(".bin"):
			var id := f.trim_prefix("boss_").trim_suffix(".bin"); var B: Dictionary = F._read_boss(DIR + f).body
			out[id] = _measure(id, B.P, B.C0, B.C1, B.F)
	out.sort()
	var t := PackedStringArray()
	for id in out: t.append('"%s": %s' % [id, JSON.stringify(out[id])])
	var w := FileAccess.open("res://data/frac_fall.json", FileAccess.WRITE); w.store_string("{\n" + ",\n".join(t) + "\n}\n"); w.close()
	print("FRAC FALL ", out.size(), " kinds"); quit()

func _measure(id: String, P: PackedVector3Array, C0: PackedFloat32Array, _C1: PackedFloat32Array, Fc: PackedFloat32Array) -> Dictionary:
	var low := 1e9; var top := -1e9; var still := 1e9; var L := {}; var Y: Array = []
	for i in P.size():
		var w := C0[i * 4 + 3]; var y := P[i].y
		if Fc[i * 4 + 3] > 127.5: continue   # the clockwork inside
		low = minf(low, y); top = maxf(top, y)
		if w > 999.0:
			if w < 1999.0 or w > 2999.0:
				var k := "%.2f %.2f %.2f %.2f" % [C0[i * 4], C0[i * 4 + 1], C0[i * 4 + 2], w]
				if not L.has(k): L[k] = {"p": Vector3(C0[i * 4], C0[i * 4 + 1], C0[i * 4 + 2]), "c": Vector3(Fc[i * 4], Fc[i * 4 + 1], Fc[i * 4 + 2]), "f": P[i], "r": 0.0}
				if y < L[k].f.y: L[k].f = P[i]
		elif w == 0.0: Y.append(y)
	Y.sort(); still = Y[int(Y.size() * 0.03)]; if Y[0] < low + 0.03 * (top - low): still = Y[0]   # (the belly, not the odd bolt under it)
	low = maxf(low, -0.06 * (top - low)); var H := top - low
	var over: Array = OVER.get(id, [])
	var hip := low; var kn := 0.0; var ks := 0.0
	for l in L.values():
		if l.f.y > low + 0.14 * H or (over.size() and l.p.y > 0.55 * H): continue
		hip = maxf(hip, l.p.y)
		var a := Vector2(l.c.x - l.p.x, l.c.z - l.p.z).length(); var b := Vector2(l.f.x - l.p.x, l.f.z - l.p.z).length()
		ks += a; kn += b
	if over.size() > 3 and over[3] == "stiff": low = minf(low, 0.02); still = low
	elif L.is_empty() and still < low + 0.05 * H: low = still   # treads: nothing under it can give way
	if id == "gasha": low = 0.0   # (its arms are parts of their own)
	hip = maxf(hip, low)
	var X: Array = []; var Z: Array = []
	for i in P.size():
		if C0[i * 4 + 3] == 0.0 and Fc[i * 4 + 3] < 127.5: X.append(absf(P[i].x)); Z.append(P[i].z)
	X.sort(); Z.sort(); var n := X.size() - 1
	var o := {"how": "over" if over.size() else "sink", "hip": hip, "low": low, "drop": maxf(0.0, still - low), "k": clampf(kn / ks, 1.0, 3.0) if ks > 0.05 else 1.0,
		"zf": maxf(0.05, Z[int(n * 0.95)]), "zb": maxf(0.05, -Z[int(n * 0.05)]), "w": maxf(0.05, X[int(n * 0.94)]), "h": H}
	for k in o: if o[k] is float: o[k] = snappedf(o[k], 0.001)
	if over.size(): o.ways = over.slice(0, 3); o.legs = over[3] if over.size() > 3 else "kneel"
	if hip > low + 0.1 * H and not over.size(): o.drop = minf(o.drop, snappedf((hip - low) * 0.93, 0.001))   # (flat legs, not buried ones)
	if id == "komainu": o.drop = 0.25   # (its belly rests on its great wheel)
	if TILT.has(id): o.drop = TILT[id][0]; o.tilt = TILT[id][1]
	return o
