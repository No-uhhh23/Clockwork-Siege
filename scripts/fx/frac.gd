extends Node
## Frac: V6.2 batch 47-52 BREAKING APART (game.js 14314-14500), V6.2's names in snake_case, FRAC's numbers from data/fx_consts.json.
## A foe that dies doesn't vanish in a puff of plates: its OWN body comes apart. Each kind gets a second copy of its model cut into
## pieces (FracGen; baked into assets/fx/frac by scripts/render/frac_bake.gd and loaded on a thread during the break before the wave
## that brings the kind: Bus "prep" / "waveStart"; a kind with no baked file is cut on a worker thread), drawn as one MultiMesh
## per kind with shaders/fx/ks_frac.gdshader, which flies every piece in closed form from the moment of death. The CPU writes one row
## of numbers per death (add) and nothing per frame. Noah, Jan 1: no body is squashed or folded in half. Its legs give out under it and it
## drops on its belly; only who is tall and narrow (humanoids, the bell, the clock) falls over, as far as the ground; then it breaks
## open where it lies (plan: what each kind does, from data/frac_fall.json, measured by scripts/render/frac_fall.gd). The captain's blades
## cut small foes clean through (Captain.blow.cut), a blast may burst them at once. FX.ram_death calls plan / add / fall / fall_fx / lie, Bosses calls boss().

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const FracGen := preload("res://scripts/fx/frac_gen.gd")

const SH := preload("res://shaders/fx/ks_frac.gdshader")
const STRIDE := 20
const BAKED := "res://assets/fx/frac/"

const TX := 10                  # texels a row
var F := {}                     # V6.2 FRAC
var FALL := {}                  # kind -> how it goes down (data/frac_fall.json)
var on := false
var now := 0.0                  # Frac.now (FX's clock)
var live := 0
var owed := 0                  # giants still lying in pieces with foes inside (V6.2 Frac.owed: the wave waits for them)
var owed_t := 0.0
var K := {}                     # id -> {hi: M, lo: M}
var q: Array = []               # [[id, which], ...] kinds to cut, cheapest first
var D := PackedFloat32Array()   # the rows: TX texels x RGBA per death
var img: Image
var tex: ImageTexture
var free: Array = []
var dirty := false
var mat: ShaderMaterial
var root: Node3D
var guts: Dictionary = {}
var last_way := {}              # kind -> the way the last of it fell
var BK := {}                    # boss id -> {body: R, parts: {name: R}, bb} (FracGen results, cut once a boss is met)
var big: Array = []             # dead bosses in pieces: {mmi, row, end}
var _job := -1
var _job_res := {}
var _job_key: Array = []
var _load := ""                 # the baked mesh the loader thread is reading (its key is _job_key)
var _merges: Array = []        # dead bosses whose pieces a worker is putting together: {task, res, mm, mmi, root}
var use_baked := true           # frac_bake.gd turns it off: cut everything afresh

func _ready() -> void:
	var f := FileAccess.open("res://data/fx_consts.json", FileAccess.READ)
	if f: F = JSON.parse_string(f.get_as_text()).get("FRAC", {})
	FALL = JSON.parse_string(FileAccess.get_file_as_string("res://data/frac_fall.json"))
	init()
	var bus := get_node_or_null("/root/Bus")
	if bus and bus.has_method("on"):
		bus.on("prep", func(_w = null, wd = null, _c = null): want(wd))   # the whole break to get ready in
		bus.on("waveStart", func(_w = null, wd = null, _c = null): want(wd))
		bus.on("bossSpawn", func(e = null, _b = null, _c = null): if e is Object and not BK.has(str(e.id)) and not q.has([str(e.id), "boss"]): q.push_front([str(e.id), "boss"]))

func init() -> void:
	if on or F.is_empty(): return
	var rows := int(F.rows)
	D.resize(TX * rows * 4)
	img = Image.create_from_data(TX, rows, false, Image.FORMAT_RGBAF, D.to_byte_array())
	tex = ImageTexture.create_from_image(img)
	for i in range(rows - 1, -1, -1): free.append(i)
	mat = ShaderMaterial.new(); mat.shader = SH; mat.set_shader_parameter("fr_tex", tex)
	mat.set_shader_parameter("detail_tex", load("res://assets/fx/mob_detail.png"))
	var gf := FileAccess.open("res://assets/fx/geo.json", FileAccess.READ)
	if gf: guts = FracGen.guts_tris(JSON.parse_string(gf.get_as_text()).guts)
	root = Node3D.new(); root.name = "Frac"; add_child(root)
	on = true

func _tier() -> String:
	var p := KsU.node("Perf")
	return str(p.key()) if p and p.has_method("key") else "high"
func _fx() -> Node: return get_node_or_null("/root/FX")
func _gy(x: float, z: float) -> float: return KsU.ground_y(x, z)
static func _g(o: Object, k: String, d: Variant = 0.0) -> Variant:
	var v = o.get(k); return d if v == null else v

# ---------------------------------------------------------------------------------------------------------- making the pieces
## every kind this wave can bring (and what spills out of them), queued: cut one at a time on a worker thread
func want(wd: Variant, all: Array = []) -> void:
	if not on: return
	var ids := {}
	var KD := get_node_or_null("/root/KsData")
	var add_id := func(fn: Callable, id: String) -> void:
		if id == "" or ids.has(id) or KD == null: return
		var d = KD.entry("enemy", id)
		if not (d is Dictionary) or d.get("boss", false): return
		ids[id] = true
		var sp = d.get("split")
		if sp is Array: for s in sp: fn.call(fn, str(s[0]))
	if wd is Dictionary:
		for key in ["groups", "titans", "brutes"]:
			var gs = wd.get(key)
			if gs is Array: for g in gs: if g is Dictionary: add_id.call(add_id, str(g.get("id", "")))
		for key in ["heart", "warlord"]:
			var g = wd.get(key)
			if g is Dictionary: add_id.call(add_id, str(g.get("id", "")))
		if wd.get("boss") is String: _want_boss(wd.boss)
		var gi = wd.get("giants")
		if gi is Array: for g in gi: if g is Dictionary: _want_boss(str(g.get("id", "kagebo")))
	for id in all: add_id.call(add_id, str(id))
	var tier := _tier()
	for id in ids:
		for w in (["lo"] if tier == "lite" or tier == "low" else ["lo", "hi"]):
			if not (K.has(id) and K[id].has(w)) and not q.has([id, w]): q.append([id, w])
	q.sort_custom(func(a, b): return (0 if a[1] == "lo" else 1) < (0 if b[1] == "lo" else 1))

## a kind ready now (tests, KsWarm; V6.2 Frac.ready)
func ready_now(id: String, which := "lo") -> void:
	if K.has(id) and K[id].has(which): return
	var mp := BAKED + "%s_%s.res" % [id, which]
	if use_baked and ResourceLoader.exists(mp):
		var m := load(mp) as ArrayMesh
		if m: _finish_mesh(id, which, m, m.get_meta("bb")); return
	var r := _cut_input(id, which)
	if r.is_empty(): return
	_finish(id, which, FracGen.gen(r.A, r.N, r.opt))

func _cut_input(id: String, which: String) -> Dictionary:
	var KD := get_node_or_null("/root/KsData"); var E := get_node_or_null("/root/Enemies")
	var d = KD.entry("enemy", id) if KD else null
	if not (d is Dictionary) or E == null or not E.has_method("_load_mesh"): return {}
	var mesh: Mesh = E._load_mesh("enemies", id)   # Enemies draws a kind by its id
	if mesh == null: return {}
	var sz := str(d.get("size", "M"))
	var N := maxi(3, roundi(float(F.pieces.get(sz, 8)) * (float(F.loK) if which == "lo" else 1.0)))
	var opt := {}
	if F.gutsAt.has(sz) and not guts.is_empty(): opt = {"guts": guts, "gs": float(d.get("rad", 1.0)) * 0.8, "gy": float(d.get("center", 0.6))}
	# (the HD models are cut from a lighter mesh of their own: the pieces fly and tumble for a second or two)
	mesh = KsHordeMesh.lod_upto(mesh, 4500 if which == "lo" else 9000)
	return {"A": FracGen.mesh_tris(mesh), "N": N, "opt": opt, "d": d}

func _want_boss(id: String) -> void:
	if use_baked and not BK.has(id) and not q.has([id, "boss"]) and _job_key != [id, "boss"] and FileAccess.file_exists(BAKED + "boss_%s.bin" % id): q.append([id, "boss"])

static func _read_boss(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return {}
	var n := f.get_64()
	var v: Variant = bytes_to_var(f.get_buffer(f.get_length() - 8).decompress(n, FileAccess.COMPRESSION_ZSTD))
	return v if v is Dictionary else {}

func _finish(id: String, which: String, R: Dictionary) -> void:
	if R.is_empty(): return
	_finish_mesh(id, which, FracGen.to_mesh(R), R.aabb)

func _finish_mesh(id: String, which: String, m: ArrayMesh, bb: AABB) -> void:
	if not K.has(id): K[id] = {}
	if K[id].has(which): return
	var d = get_node("/root/KsData").entry("enemy", id)
	K[id][which] = _mesh(m, int(F.kind.get(str(d.get("size", "M")), 40)), bb)

func _mesh(m: ArrayMesh, cap: int, bb: AABB) -> Dictionary:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.mesh = m; mm.instance_count = cap; mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat; mmi.custom_aabb = mm.custom_aabb; mmi.visible = false
	root.add_child(mmi)
	var buf := PackedFloat32Array(); buf.resize(cap * STRIDE)
	return {"mm": mm, "mmi": mmi, "cap": cap, "n": 0, "recs": [], "buf": buf, "dirty": false, "bb": bb}

## one job at a time on a worker thread (V6.2 Frac.step: in quiet moments)
func _jobs() -> void:
	if _load != "":
		var st := ResourceLoader.load_threaded_get_status(_load)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return
		var m := ResourceLoader.load_threaded_get(_load) as ArrayMesh if st == ResourceLoader.THREAD_LOAD_LOADED else null
		_load = ""
		if m: _finish_mesh(_job_key[0], _job_key[1], m, m.get_meta("bb"))
		return   # one mesh a frame
	if _job >= 0:
		if not WorkerThreadPool.is_task_completed(_job): return
		WorkerThreadPool.wait_for_task_completion(_job); _job = -1
		if _job_key[1] == "boss":
			if not _job_res.get("r", {}).is_empty(): BK[_job_key[0]] = _job_res.r
		else: _finish(_job_key[0], _job_key[1], _job_res.get("r", {}))
	if q.is_empty(): return
	var j: Array = q.pop_front()
	if j[1] == "boss":
		if BK.has(j[0]): return
		var bp := BAKED + "boss_%s.bin" % j[0]
		var baked := use_baked and FileAccess.file_exists(bp)
		var bi := {} if baked else _boss_input(j[0])
		if bi.is_empty() and not baked: return
		_job_key = j; _job_res = {}
		var bres := _job_res
		if baked:
			_job = WorkerThreadPool.add_task(func(): bres["r"] = _read_boss(bp), false, "frac load " + str(j[0]))
			return
		_job = WorkerThreadPool.add_task(func(): bres["r"] = _boss_cut(bi), false, "frac boss " + str(j[0]))
		return
	if K.has(j[0]) and K[j[0]].has(j[1]): return
	var mp := BAKED + "%s_%s.res" % j
	if use_baked and ResourceLoader.exists(mp) and ResourceLoader.load_threaded_request(mp) == OK:
		_job_key = j; _load = mp
		return
	var r := _cut_input(j[0], j[1])
	if r.is_empty(): return
	_job_key = j; _job_res = {}
	var res := _job_res
	_job = WorkerThreadPool.add_task(func(): res["r"] = FracGen.gen(r.A, r.N, r.opt), false, "frac " + str(j[0]))

# ---------------------------------------------------------------------------------------------------------- a death
func row(v: Array) -> int:
	if free.is_empty(): return -1
	var i: int = free.pop_back()
	var o := i * TX * 4; var n := mini(v.size(), TX * 4)
	for k in n: D[o + k] = v[k]
	for k in range(n, TX * 4): D[o + k] = 0.0
	dirty = true
	return i

func room() -> bool:
	return on and live < int(F.cap.get(_tier(), 110)) and free.size() > 2

## how this foe goes down, settled once when it dies: {how: 1 it sinks / 2 falls over / 3 a flyer, tf (its belly or knees are down), tl (it
## lies), tb (it breaks open), all in seconds from its death; air (it was off the ground: seconds to come down), ux, uz (the way it falls
## over, in its own frame), ang (how far), piv (the edge it falls over), legs (0 they slide out / 1 knees / 2 it kneels), k: its FALL entry}
func plan(e: Object, dx := 0.0, dz := 0.0) -> Dictionary:
	if e.has_meta("fr_plan"): return e.get_meta("fr_plan")
	var fly: bool = _g(e, "kite", false) or e.def.get("kite", false)
	var p := _plan(str(e.id), float(e.scale), fly, Vector3(e.x, e.y, e.z), _basis(e), dx, dz)
	e.set_meta("fr_plan", p)
	return p

## is there ground to lie on all along the way it would fall?
func _holds(at: Vector3, b: Basis, p: Dictionary, L: float, sc: float) -> bool:
	var u: Vector3 = b.x.normalized() * p.ux + b.z.normalized() * p.uz; u.y = 0.0; u = u.normalized(); var g := _gy(at.x, at.z)
	var fall_off := 0.1 if _deck(at.x, at.z) > -9000.0 else 0.55   # how steeply it may drop away (from a deck hardly at all: the water may be close under it)
	for i in 4:
		var d: float = p.piv * sc + L * (i + 1) * 0.28
		if _gy(at.x + u.x * d, at.z + u.z * d) < g - 0.3 - fall_off * d: return false
	return true

## its legs give out and it drops where it stands
func _sink(p: Dictionary, sc: float, j: float) -> Dictionary:
	var k: Dictionary = p.k; var H: float = k.h * sc
	var D: float = k.drop * sc
	p.tf = clampf(1.25 * sqrt(D / 7.0), 0.2 + minf(0.25, 0.03 * H), 1.5) * j
	p.lag = p.tf * 0.22 * (1.0 if randf() < 0.5 else -1.0)
	p.lurch = p.sd * (0.06 + 0.09 * (1.0 - clampf(k.drop / (0.12 * k.h), 0.0, 1.0))) * minf(1.0, 1.4 * k.h / (k.zf + k.zb))   # (a long one hardly rolls)
	p.tl = p.tf + absf(p.lag); p.tb = p.air + p.tl + 0.08 + 0.05 * sqrt(H)
	return p

func _plan(id: String, sc: float, fly: bool, at: Vector3, b: Basis, dx: float, dz: float) -> Dictionary:
	var k: Dictionary = FALL.get(id, {"how": "sink", "hip": 0.0, "low": 0.0, "drop": 0.0, "k": 1.0, "zf": 1.0, "zb": 1.0, "w": 0.7, "h": 1.5})
	var sd := 1.0 if randf() < 0.5 else -1.0; var j := 1.0 + (randf() * 2 - 1) * float(F.tJit)
	var air := sqrt(minf(at.y - _gy(at.x, at.z), 8.0) / 8.5) if not fly and at.y - _gy(at.x, at.z) > 0.25 else 0.0
	var p := {"k": k, "how": 1, "sd": sd, "ux": sd, "uz": 0.0, "ang": 0.0, "piv": 0.0, "legs": 0, "air": air, "tl": 0.0, "lurch": 0.0, "lag": 0.0}
	var H: float = k.h * sc
	if fly:
		p.how = 3; p.tf = 0.3 * j; p.tb = p.tf; p.tl = p.tf
		return p
	if k.how == "sink": return _sink(p, sc, j)
	# which way: where the blow pushed it if it can go there, else one of its own ways, never the last one's
	p.how = 2; p.legs = {"stiff": 0, "squat": 0}.get(k.legs, 2)
	var W: Array = k.ways.duplicate(); var last: int = last_way.get(id, -1)
	if last >= 0 and W.count(0) < 2: W[last] = 0
	var f := Vector2(b.z.x, b.z.z).normalized(); var r := Vector2(b.x.x, b.x.z).normalized(); var blow := Vector2(dx, dz)
	if blow.length() > 0.5:
		var c := blow.normalized().dot(f)
		if c > 0.6: W[0] *= 4; W[1] = 0 if W[0] > 0 else W[1]
		elif c < -0.6: W[1] *= 4; W[0] = 0 if W[1] > 0 else W[0]
		else: W[2] *= 3
	var x: float = randf() * (W[0] + W[1] + W[2]); var way := 0 if x < W[0] else 1 if x < W[0] + W[1] else 2
	last_way[id] = way
	if way == 2 and blow.length() > 0.5: sd = 1.0 if blow.dot(r) >= 0 else -1.0
	# not over a bridge's rail or a cliff: another way then, and if there is none it drops where it stands
	var L := maxf(0.5, 0.75 * H); var ok := false
	for t in [[way, sd], [way, -sd], [0, sd], [1, sd], [2, sd], [2, -sd]]:
		if t[0] != way and W[t[0]] == 0 and not (k.ways[t[0]] > 0): continue
		way = t[0]; sd = t[1]
		p.ux = sd if way == 2 else 0.0; p.uz = 0.0 if way == 2 else 1.0 if way == 0 else -1.0
		p.piv = k.w if way == 2 else k.zf if way == 0 else k.zb
		if _holds(at, b, p, L, sc): ok = true; break
	if not ok:
		p.ux = 0.0; p.uz = 0.0; p.piv = 0.0; p.legs = 0; p.how = 1
		return _sink(p, sc, j)
	if p.legs == 2 and way != 0: p.legs = 1
	# it lies along the ground that is there: up a slope it falls less than a quarter turn
	var u: Vector3 = (b.x.normalized() * p.ux + b.z.normalized() * p.uz); u.y = 0.0; u = u.normalized()
	var o: Vector3 = at + u * p.piv * sc; var g := _gy(o.x, o.z); var s := -1.5
	for i in 3: s = maxf(s, (_gy(o.x + u.x * L * (0.4 + 0.3 * i), o.z + u.z * L * (0.4 + 0.3 * i)) - g) / (L * (0.4 + 0.3 * i)))
	p.ang = clampf(PI / 2 - atan(s) - asin(clampf(b.y.normalized().dot(u), -1.0, 1.0)), 0.6, PI / 2 + 0.35)
	p.tf = (0.16 + 0.085 * sqrt(H)) * j; p.tl = p.tf + (0.26 + 0.17 * sqrt(H)) * j; p.tb = p.air + p.tl + 0.1 + 0.03 * sqrt(H)
	return p

## a giant's fall (it goes down with a crash, and what it carries spills out when it breaks open): [its knees or belly are down, it breaks
## open] seconds after its death; null for the others
func fall(e: Object, dx := 0.0, dz := 0.0) -> Variant:
	if e.has_meta("fr_rip"): return null   # (the .50 took it apart where it stood)
	if e is Foe and not (e.boss or e.titan or e.heart_boss or e.warlord or e.brute) and not GREAT.has(e.def.get("size", "M")): return null   # (nearly all of them)
	var s := str(e.def.get("size", "M"))
	if _g(e, "kite", false) or e.def.get("kite", false): return null
	if not (e.boss or _g(e, "titan", false) or _g(e, "heart_boss", false) or _g(e, "warlord", false) or _g(e, "brute", false) or s == "XL" or s == "XXL"): return null
	var p := plan(e, dx, dz)
	return [p.air + p.tf, p.tb]
const GREAT := {"XL": true, "XXL": true}

## the way it was going when it died, and the blow, as a slide (m/s, world)
func slide_of(e: Object, dx: float, dz: float) -> Array:
	var mv := 0.0 if (_g(e, "at_wall", false) or e.boss) else float(F.slideK)
	var vx := float(_g(e, "vxs", 0.0)) * mv + dx * float(F.blowK); var vz := float(_g(e, "vzs", 0.0)) * mv + dz * float(F.blowK); var l := Vector2(vx, vz).length()
	if l > float(F.slide): vx *= float(F.slide) / l; vz *= float(F.slide) / l
	return [vx, vz]

## where a great foe's body comes to lie (x, z) and its plan
func lie(e: Object) -> Dictionary:
	return _lie(plan(e), e.x, e.z, _basis(e), float(e.scale))
func _lie(p: Dictionary, x: float, z: float, b: Basis, sc: float) -> Dictionary:
	var d: float = (p.piv + p.k.h * 0.38) * sc if p.how == 2 else 0.0
	var u: Vector3 = b.x.normalized() * p.ux + b.z.normalized() * p.uz
	return {"x": x + u.x * d, "z": z + u.z * d, "p": p}

## the last texels of a row: how it goes down (ks_frac.gdshader's frPose)
func _pose_row(p: Dictionary, fix: float) -> Array:
	var k: Dictionary = p.k; var over: bool = p.how == 2
	return [0.0 if over and k.legs == "stiff" else k.drop, k.get("tilt", 0.0), k.hip, k.low, p.piv if over else p.lurch, p.ang if over else p.lag, p.legs, fix]

## the ground under (x, z) where it isn't the land itself: water or a bridge's deck (else -9999: the shader reads the land)
func _deck(x: float, z: float) -> float:
	var w := get_node_or_null("/root/World"); var g := _gy(x, z)
	return g if w and w.has_method("height") and g > w.height(x, z) + 0.05 else -9999.0

func hue(e: Object) -> Array:
	var H: Dictionary = F.hue; var dt := str(_g(e, "die_type", ""))
	if float(_g(e, "void_t", 0.0)) > 0 or dt == "void": return H.void
	if float(_g(e, "poison_t", 0.0)) > 0: return H.venom
	if dt == "magic": return H.magic
	if float(_g(e, "burn_t", 0.0)) > 0 or dt == "fire": return H.fire
	return H.iron

## a foe dies: true if its body is now in pieces on the field. o = {dx, dz (m/s: the way it was struck), pw, cut: Vector3/{x,y,z}, lean, rip: blown to pieces at once, whatever it is}
func add(e: Object, o := {}) -> bool:
	if not room() or e.id == "golden": return false   # (it bursts into coins)
	var KK: Dictionary = K.get(e.id, {})
	if KK.is_empty():
		if not q.has([e.id, "lo"]): q.push_front([e.id, "lo"])
		return false
	var M = KK.get("lo") if (_g(e, "lod", false) or o.get("lean", false) or not KK.has("hi")) else KK.hi
	if M == null: M = KK.get("hi")
	if M == null or M.n >= M.cap - 1: return false
	var d: Dictionary = e.def; var sc := float(e.scale)
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and not cam.is_position_in_frustum(Vector3(e.x, e.y + float(d.get("center", 0.6)) * sc, e.z)) \
			and Vector3(e.x, e.y, e.z).distance_to(cam.global_position) > 8.0 * sc: return true   # nobody sees it
	var bb: AABB = M.bb; var H := bb.end.y; var Rw := float(d.get("rad", 1.0)) * sc
	var gy := _gy(e.x, e.z); var gx1 := clampf(_gy(e.x + 1, e.z) - gy, -0.8, 0.8); var gz1 := clampf(_gy(e.x, e.z + 1) - gy, -0.8, 0.8)
	var drop := maxf(0.0, e.y - gy); var Fv = fall(e); var hu := hue(e); var t := now
	var dtp := str(_g(e, "die_type", ""))
	var pw := float(o.get("pw", 1.0)) * (0.75 + 0.22 * sqrt(Rw)) * (1.35 if dtp == "blast" else 1.0)
	var busy: bool = o.get("lean", false) or live > int(F.cap.get(_tier(), 110)) * 0.6
	var seed := randf() * 10
	var cutv = o.get("cut")
	var is_cut: bool = cutv != null and Fv == null and drop < 1.5
	var p := _plan(str(e.id), sc, true, Vector3(e.x, e.y, e.z), Basis(), 0.0, 0.0) if o.get("rip", false) else plan(e, float(o.get("dx", 0.0)), float(o.get("dz", 0.0)))   # (blown apart: no fall to work out)
	var rip: bool = o.get("rip", false); var how: int = 0 if is_cut or rip or (Fv == null and dtp == "blast" and randf() < 0.35) else p.how   # 0: blown apart where it stands
	var tb: float = p.tb if how else 0.08
	var sl := slide_of(e, float(o.get("dx", 0.0)), float(o.get("dz", 0.0))); var slK := 0.5 if is_cut else 1.0
	var tw := (randf() * 2 - 1) * float(F.twist) if how == 2 else 0.0
	var life: float = (float(F.crowdLife) if busy else float(F.life)) + (tb + (0.8 if Fv != null else 0.0) if how else 0.0)
	if rip: life = 1.9 if busy else 3.0   # (they fly far: time to land)
	var put := func(mode: int, sd: float, f3: Array) -> bool:
		var rw := row([t, seed, pw, drop, o.get("dx", 0.0), o.get("dz", 0.0), Rw, d.get("center", 0.6), mode, how, life, sd,
			f3[0], f3[1], f3[2], f3[3], p.tf, tb, p.ux, p.uz, hu[0], hu[1], hu[2], 0, p.k.w, p.k.zf, -p.k.zb, p.k.k, sl[0] * slK, sl[1] * slK, 0, tw]
			+ _pose_row(p, _deck(e.x, e.z)))
		if rw < 0: return false
		var j: int = M.n; M.n += 1; live += 1
		_write(M, j, e, sc, rw)
		M.recs.append({"row": rw, "end": t + life + float(F.fade) + 0.1}); M.dirty = true
		return true
	if is_cut:   # cut clean through: the normal in the body's own frame, the cut a little above or below its middle
		var cv: Vector3 = cutv if cutv is Vector3 else Vector3(float(cutv.x), float(cutv.y), float(cutv.z))
		var c := cos(float(e.yaw)); var s := sin(float(e.yaw))
		var nx := c * cv.x - s * cv.z; var ny := cv.y; var nz := s * cv.x + c * cv.z
		if ny < 0: nx = -nx; ny = -ny; nz = -nz
		var a := float(d.get("center", 0.6)) * (0.9 + randf() * 0.35); var f3 := [nx, ny, nz, a * ny]
		return put.call(1, 1.0, f3) and put.call(1, -1.0, f3)
	if how and how < 3 and Fv == null and Rw > 0.9 and not busy:   # a fair weight comes down: a puff of dust under it
		var FXn := _fx(); var at := _lie(p, e.x, e.z, _basis(e), sc)
		if FXn: FXn.after(p.air + p.tl, func() -> void: FXn.smoke(at.x, _gy(at.x, at.z) + 0.2, at.z, 3, Rw * 0.7, [0.5, 0.46, 0.4], 0.35, 1.0, 0.6))
	return put.call(2 if Fv != null else 0, 0.0, [gx1, gz1, H, p.tl])

func _basis(e: Object) -> Basis:
	var yw: float; var pt: float; var rl: float
	if e is Foe: yw = e.yaw + e.tw_y * 0.5 + e.atk_y; pt = e.pitch; rl = e.roll
	else: yw = float(e.yaw) + float(_g(e, "tw_y", 0.0)) * 0.5 + float(_g(e, "atk_y", 0.0)); pt = float(_g(e, "pitch", 0.0)); rl = float(_g(e, "roll", 0.0))
	var cy := cos(yw); var sy := sin(yw); var cp := cos(pt); var sp := sin(pt); var cr := cos(rl); var sr := sin(rl)
	return Basis(Vector3(cy * cr + sy * sp * sr, cp * sr, -sy * cr + cy * sp * sr), Vector3(-cy * sr + sy * sp * cr, cp * cr, sy * sr + cy * sp * cr), Vector3(sy * cp, -sp, cy * cp))

## the body's pose at death (V6.2 Frac.mat) + its animation state, into instance j
func _write(M: Dictionary, j: int, e: Object, sc: float, rw: int) -> void:
	var b := _basis(e) * sc
	var buf: PackedFloat32Array = M.buf; var o := j * STRIDE
	M.buf = null   # the only holder now: a write to a shared packed array copies all of it
	buf[o] = b.x.x; buf[o + 1] = b.y.x; buf[o + 2] = b.z.x; buf[o + 3] = e.x
	buf[o + 4] = b.x.y; buf[o + 5] = b.y.y; buf[o + 6] = b.z.y; buf[o + 7] = e.y
	buf[o + 8] = b.x.z; buf[o + 9] = b.y.z; buf[o + 10] = b.z.z; buf[o + 11] = e.z
	buf[o + 12] = 1.0; buf[o + 13] = 1.0; buf[o + 14] = 1.0; buf[o + 15] = (rw + 0.25) / 256.0
	var full := 1.0 if (_g(e, "warlord", false) or _g(e, "brute", false) or _g(e, "heart_boss", false)) else 0.0
	buf[o + 16] = float(_g(e, "dist", 0.0)); buf[o + 17] = floorf(fposmod(float(_g(e, "phase", 0.0)), 500.0)) + 1024.0 * full
	buf[o + 18] = float(_g(e, "hide", 0)); buf[o + 19] = (float(_g(e, "bend", 0.0)) + float(_g(e, "tw_y", 0.0)) * 1.6) * float(_g(e, "bend_k", 0.15))
	M.buf = buf

## what a fall looks and sounds like on the ground: as its belly or its knees come down, when it has fallen over, and (open) when it
## breaks open. at = lie(): where, and its plan
func fall_fx(e: Dictionary, Fv: Array, R0: float, open: Callable, at: Dictionary) -> void:
	var FXn := _fx(); if not FXn: return
	var p: Dictionary = at.p; var G := get_node_or_null("/root/Ground")
	var thud := func(x: float, z: float, k: float) -> void:
		var y := _gy(x, z)
		FXn.smoke(x, y + 0.3, z, roundi(5 + R0 * 2), R0 * k, [0.5, 0.46, 0.4], 0.5, 1.4, 0.8); FXn.ring(x, y + 0.2, z, R0 * 2.1 * k, [1.6, 1.4, 1.1], 0.45, 0.8)
		if G: G.mark("crack", x, z, R0 * 1.5 * k, {"life": 12})
		FXn._shake_at(minf(0.8, 0.14 * R0 * k), x, z); KsU.sfx("boomBig" if R0 > 2.4 and k > 0.9 else "boom", {"x": x, "z": z})
	FXn.after(Fv[0], thud.bind(float(e.x), float(e.z), 0.7 if p.how == 2 else 1.1))
	if p.how == 2: FXn.after(p.air + p.tl, thud.bind(float(at.x), float(at.z), 1.1))
	FXn.after(Fv[1], func() -> void:
		var fx: float = at.x; var fz: float = at.z; var gy := _gy(fx, fz)
		var n := roundi(4 + R0 * 2.5)
		for i in n:
			var a := float(i) / n * TAU + randf() * 0.3; var r := R0 * (0.6 + randf() * 0.5)
			FXn.alpha.add(fx + cos(a) * r, gy + 0.4, fz + sin(a) * r, cos(a) * (3 + R0), 0.8 + randf(), sin(a) * (3 + R0), 1.6, R0 * 0.5, R0 * 1.4, [0.5, 0.46, 0.4], 0.42, null, -0.2, 1.6, 0, randf() * 6, 0.4)
		FXn.sparks(fx, gy + R0 * 0.4, fz, roundi(7 + R0 * 4), 6 + R0 * 1.5, [4, 2.2, 0.8], 0.8, 0.1); FXn.ring(fx, gy + 0.2, fz, R0 * 2.6, [2.6, 1.6, 0.8], 0.6, 1.2); FXn.light(fx, gy + 2, fz, R0 * 5, [6, 2.4, 0.7], 0.5, 1)
		if G:
			G.mark("crater", fx, fz, R0 * 1.5, {"life": 20, "tint": G.GTINT.earth}); G.mark("crack", fx, fz, R0 * 2.4, {"life": 18}); G.burn(fx, fz, R0 * 0.8, 0.45, 0.5)
		FXn._shake_at(minf(1.2, 0.22 * R0), fx, fz); KsU.sfx("boomBig" if R0 > 2.4 else "boom", {"x": fx, "z": fz}); KsU.sfx("plateBreak", {"x": fx, "z": fz, "size": "XXL"})
		if open.is_valid(): open.call(fx, fz))

func clear() -> void:
	for k in K:
		for w in K[k]:
			var M: Dictionary = K[k][w]
			for r in M.recs: free.append(r.row)
			M.recs.clear(); M.n = 0; M.mm.visible_instance_count = 0; M.mmi.visible = false
	for g in big:
		free.append(g.row)
		if is_instance_valid(g.mmi): g.mmi.queue_free()
	big.clear()
	for g in _merges: if is_instance_valid(g.root): g.root.queue_free()
	live = 0
	owed = 0; owed_t = 0.0   # V6.2 Frac.clear: a new battle never waits on the last one's giants

## stepped by FX.update (V6.2 FX.update -> Frac.update)
func update(dt: float) -> void:
	if owed > 0:   # (Enemies keeps the count in sim time; this only makes sure a wave is never held up for good)
		owed_t += dt
		if owed_t > 6.0: owed = 0
	if not on: return
	now += dt
	_jobs()
	if _merges.size(): _merge_step()
	mat.set_shader_parameter("fr_t", now)
	var Gr := get_node_or_null("/root/Ground")
	if Gr: mat.set_shader_parameter("has_h", 1.0 if Gr.get("_has_h") else 0.0)
	var E := get_node_or_null("/root/Enemies")
	if E and E.get("menace") != null: mat.set_shader_parameter("menace", float(E.menace))
	if dirty:
		dirty = false
		img = Image.create_from_data(TX, int(F.rows), false, Image.FORMAT_RGBAF, D.to_byte_array()); tex.update(img)   # a new Image each time: the render thread may still be reading the last (KsGlyphs)
	if big.size():
		var keep := []
		for g in big:
			if now > g.end:
				free.append(g.row)
				if is_instance_valid(g.mmi): g.mmi.queue_free()
			else: keep.append(g)
		big = keep
	for k in K:
		for w in K[k]:
			var M: Dictionary = K[k][w]
			if M.n == 0 and not M.dirty: continue
			var j: int = M.n - 1
			while j >= 0:
				if now > M.recs[j].end:
					free.append(M.recs[j].row); var l: int = M.n - 1; M.n -= 1; live -= 1; M.dirty = true
					if j != l:
						var buf: PackedFloat32Array = M.buf
						for c in STRIDE: buf[j * STRIDE + c] = buf[l * STRIDE + c]
						M.buf = buf; M.recs[j] = M.recs[l]
					M.recs.pop_back()
				j -= 1
			if M.dirty:
				M.dirty = false
				RenderingServer.multimesh_set_buffer(M.mm.get_rid(), M.buf)
				M.mm.visible_instance_count = M.n; M.mmi.visible = M.n > 0

# ---------------------------------------------------------------------------------------------------------- a great engine
## what a boss is made of, read off a live one on the main thread: the body mesh and each posed part's meshes in the part's space
func _boss_input(id: String) -> Dictionary:
	var B := get_node_or_null("/root/Bosses")
	if B == null: return {}
	var body: Mesh = B._body.get(id) if B.get("_body") is Dictionary else null
	if body == null: return {}
	var parts := {}
	for b in B.inst.values():
		if str(b.id) != id: continue
		for k in b.parts:
			var pn: Node3D = b.parts[k]
			var A := {}   # (mesh data is read here, on the main thread: a worker reading it from the RenderingServer can deadlock)
			for mi in ([pn] if pn is MeshInstance3D else []) + pn.find_children("*", "MeshInstance3D", true, false):
				if (mi as MeshInstance3D).mesh == null: continue
				var T := FracGen.mesh_tris(KsHordeMesh.lod_upto((mi as MeshInstance3D).mesh, 3000)); var xf: Transform3D = pn.global_transform.affine_inverse() * (mi as Node3D).global_transform
				var P: PackedVector3Array = T.P; var N: PackedVector3Array = T.N
				for i in P.size(): P[i] = xf * P[i]; N[i] = (xf.basis * N[i]).normalized()
				T.P = P; T.N = N
				if A.is_empty(): A = T
				else:
					for key in ["P", "N", "C", "U", "U2", "C0", "C1"]: A[key].append_array(T[key])
			if not A.is_empty(): parts[k] = A
		break
	return {"body": FracGen.mesh_tris(KsHordeMesh.lod_upto(body, 16000)), "parts": parts}

## V6.2 Frac.makeBoss: the body cut in FRAC.pieces.BOSS pieces, every part in 6 (a worker thread)
static func _boss_cut(bi: Dictionary) -> Dictionary:
	var R := FracGen.gen(bi.body, 30, {"dep": 1})
	if R.is_empty(): return {}
	var parts := {}
	for k in bi.parts:
		var Rp := FracGen.gen(bi.parts[k], 6, {"dep": 0})
		if not Rp.is_empty(): parts[k] = Rp
	return {"body": R, "parts": parts, "bb": R.aabb}

## V6.2 Frac.boss(b): a dead boss's own body, in the very pose it died in (parts where they were), falls to its knees, goes down
## its own way and breaks open; gears, keys and fire fly. b = Bosses' instance {e, uid, id, root, parts, x, y, z, col}.
## Returns true when it took the body: Frac frees the root itself once the pieces are ready to stand in for it.
func boss(b: Dictionary) -> bool:
	if not on or free.size() < 3: return false
	var id := str(b.id)
	if not BK.has(id):
		if _job >= 0 and _job_key == [id, "boss"]:
			WorkerThreadPool.wait_for_task_completion(_job); _job = -1
			if not _job_res.get("r", {}).is_empty(): BK[id] = _job_res.r
		else:
			var r := _read_boss(BAKED + "boss_%s.bin" % id) if use_baked else {}
			if r.is_empty():
				var bi := _boss_input(id)
				if bi.is_empty(): return false
				r = _boss_cut(bi)
			if r.is_empty(): return false
			BK[id] = r
	var G: Dictionary = BK[id]
	var root: Node3D = b.root; var e: Object = b.e
	var sc := root.scale.x
	var p := plan(e); var Fv := [p.air + p.tf, p.tb]
	var bb: AABB = G.bb; var H := bb.end.y
	var d: Dictionary = e.def
	var x: float = b.x; var z: float = b.z; var gy := _gy(x, z); var Rw := float(d.get("rad", 4.0)) * sc; var t := now; var life: float = Fv[1] + 4.2
	var hu: Array = F.hue.iron
	var rw := row([t, randf() * 10, 1.5 + 0.2 * sqrt(Rw), maxf(0.0, float(b.y) - gy), 0, 0, Rw, H * 0.45, 2, p.how, life, 0,
		clampf(_gy(x + 1, z) - gy, -0.5, 0.5), clampf(_gy(x, z + 1) - gy, -0.5, 0.5), H, p.tl, p.tf, p.tb, p.ux, p.uz,
		hu[0], hu[1], hu[2], 0, p.k.w, p.k.zf, -p.k.zb, p.k.k, 0, 0, 0, 0] + _pose_row(p, _deck(x, z)))
	if rw < 0: return false
	# the body's pieces + its parts' pieces where the parts were when it died (rigid with the body: part -1, no spin). A worker
	# puts them together (tens of ms of vertex work); the body stands in its last pose for those few frames (_merge_step)
	var inv := root.global_transform.affine_inverse()
	var parts := []
	for k in b.parts:
		if not G.parts.has(k): continue
		var pn: Node3D = b.parts[k]
		if pn.is_visible_in_tree(): parts.append([G.parts[k], inv * pn.global_transform, _limb(k, b.parts, G.parts, inv)])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true
	mm.instance_count = 1
	var xf0 := root.global_transform; var bs := xf0.basis
	var buf := PackedFloat32Array([bs.x.x, bs.y.x, bs.z.x, xf0.origin.x, bs.x.y, bs.y.y, bs.z.y, xf0.origin.y, bs.x.z, bs.y.z, bs.z.z, xf0.origin.z,
		1, 1, 1, (rw + 0.25) / 256.0, float(_g(e, "dist", 0.0)) / maxf(0.01, sc), 1024.0, float(_g(e, "hide", 0)), 0.0])
	RenderingServer.multimesh_set_buffer(mm.get_rid(), buf)
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm; mmi.material_override = mat
	mmi.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 3000, 10000))
	root_add(mmi)
	var res := {}; var body: Dictionary = G.body
	_merges.append({"task": WorkerThreadPool.add_task(func(): res["m"] = _boss_merge(body, parts, bb), false, "frac fall " + id), "res": res, "mm": mm, "root": root})
	big.append({"mmi": mmi, "row": rw, "end": t + life + float(F.fade)})
	# where it comes to lie, and what its fall looks like (V6.2 Bosses.render's Frac.boss branch)
	var yw := root.rotation.y; var ys := sin(yw); var yc := cos(yw)
	var at := _lie(p, x, z, root.global_basis, sc)
	var Hs := H * sc; var y: float = b.y
	var col1 = (b.col[1] if b.get("col") is Array and b.col.size() > 1 else "#c08040")
	var FXn := _fx()
	if FXn:
		var open_fn := func(fx: float, fz: float) -> void:
			var g2 := _gy(fx, fz); var GR := get_node_or_null("/root/Ground")
			for i in 7:
				var qq := (i / 6.0 - 0.5) * Hs * 0.75
				FXn.after(i * 0.07, func() -> void:
					var px := fx + ys * qq; var pz := fz + yc * qq
					FXn.explosion(px, g2 + 1.2, pz, 3.2, "fire")
					if GR: GR.burn(px, pz, 2.2, 0.8, 1))
			var gc: Array = FXn._c3(col1)
			for i in 12: FXn.gears.add(fx, g2 + 1.5, fz, (randf() - 0.5) * 10, 6 + randf() * 7, (randf() - 0.5) * 10, 0.5 + randf() * 0.6, gc, 3, 6)
			FXn.keys.add(fx, g2 + 2, fz, 0, 14, 0, 2.0, [1, 0.72, 0.28], 4, 6, 0.4)
			FXn._shake_at(1.2, fx, fz); KsU.sfx("boomBig", {"x": fx, "z": fz, "size": "XL"})
		fall_fx({"x": x, "z": z}, Fv, Rw, open_fn, at)
		for i in 5:
			FXn.after(0.2 + i * 0.32, func() -> void:
				FXn.sparks(x + (randf() - 0.5) * Rw, y + Hs * (0.3 + randf() * 0.4), z + (randf() - 0.5) * Rw, 16, 8, [4, 2.2, 0.8], 0.7, 0.1)
				FXn.fire(x + (randf() - 0.5) * Rw, y + Hs * 0.4, z + (randf() - 0.5) * Rw, 3, 1.6, 0.8))
	return true

## a boss's part as the limb it is: [the joint it hangs from, its far end seen from there], in the body's own frame. It turns up at
## that joint when it meets the ground (ks_frac.gdshader). A forearm goes with its arm.
static func _limb(k: String, parts: Dictionary, cut: Dictionary, inv: Transform3D) -> Array:
	var up := "arm" + k.trim_prefix("fore") if k.begins_with("fore") else k
	if not parts.has(up) or not cut.has(up): up = k
	var o: Vector3 = (inv * (parts[up] as Node3D).global_transform).origin; var far := o
	for n in [up, "fore" + up.trim_prefix("arm")]:
		if not parts.has(n) or not cut.has(n) or (n != up and not up.begins_with("arm")): continue
		var xf: Transform3D = inv * (parts[n] as Node3D).global_transform; var P: PackedVector3Array = cut[n].P
		for i in range(0, P.size(), 5):
			var v := xf * P[i]
			if v.distance_squared_to(o) > far.distance_squared_to(o): far = v
	return [o, far - o]

## a dead boss's mesh from its body's pieces and its parts' ([pieces, where the part was, its _limb]); runs on a worker thread
static func _boss_merge(body: Dictionary, parts: Array, bb: AABB) -> Array:
	var M := {}
	for key in ["P", "N", "C", "U", "U2", "C0", "C1", "F"]: M[key] = body[key].duplicate()
	var idx := func(R: Dictionary) -> PackedInt32Array: return R.I if R.has("I") else PackedInt32Array(range(R.P.size()))   # (baked cuts share corners)
	M.I = idx.call(body)
	for pt in parts:
		var Rp: Dictionary = pt[0]; var xf: Transform3D = pt[1]
		var Ix: PackedInt32Array = idx.call(Rp).duplicate(); var v0: int = M.P.size()
		for i in Ix.size(): Ix[i] += v0
		M.I.append_array(Ix)
		var P: PackedVector3Array = xf * (Rp.P as PackedVector3Array); var N: PackedVector3Array = Rp.N.duplicate(); var Fc: PackedFloat32Array = Rp.F.duplicate()
		var U2: PackedVector2Array = Rp.U2.duplicate(); var C0 := PackedFloat32Array(); var C1 := PackedFloat32Array()
		C0.resize(P.size() * 4); C1.resize(P.size() * 4)
		for i in P.size():
			N[i] = (xf.basis * N[i]).normalized()
			var c := xf * Vector3(Fc[i * 4], Fc[i * 4 + 1], Fc[i * 4 + 2]); Fc[i * 4] = c.x; Fc[i * 4 + 1] = c.y; Fc[i * 4 + 2] = c.z
			U2[i].y = -1.0
			for d in 3: C0[i * 4 + d] = pt[2][0][d]; C1[i * 4 + d] = pt[2][1][d]
			C0[i * 4 + 3] = 1000.0
		M.P.append_array(P); M.N.append_array(N); M.C.append_array(Rp.C); M.U.append_array(Rp.U); M.U2.append_array(U2)
		M.C0.append_array(C0); M.C1.append_array(C1); M.F.append_array(Fc)
	M.aabb = bb.grow(maxf(bb.size.length(), 4.0) * 2.0)
	return [FracGen.to_mesh(M)]   # (made here too: nothing on the main thread waits for this task, it only polls)

func _merge_step() -> void:
	var keep := []
	for g in _merges:
		if not WorkerThreadPool.is_task_completed(g.task): keep.append(g); continue
		WorkerThreadPool.wait_for_task_completion(g.task)
		if is_instance_valid(g.root): g.root.queue_free()
		g.mm.mesh = g.res.m[0]
	_merges = keep

func root_add(n: Node) -> void: root.add_child(n)
