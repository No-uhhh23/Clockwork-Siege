extends Node
## Frac: V6.2 batch 47-52 BREAKING APART (game.js 14314-14500), V6.2's names in snake_case, FRAC's numbers from data/fx_consts.json.
## A foe that dies doesn't vanish in a puff of plates: its OWN body comes apart. Each kind gets a second copy of its model cut into
## pieces (FracGen; baked into assets/fx/frac by scripts/render/frac_bake.gd and loaded on a thread during the break before the wave
## that brings the kind: Bus "prep" / "waveStart"; a kind with no baked file is cut on a worker thread), drawn as one MultiMesh
## per kind with shaders/fx/ks_frac.gdshader, which flies every piece in closed form from the moment of death. The CPU writes one row
## of numbers per death (add) and nothing per frame. Three ways to die: bursts (with a last moment: staggers, wrenched round, sags,
## thrown up), cut clean through (the captain's blades: Captain.blow.cut), or a giant (warlords, brutes, titans, XL/XXL kinds) sinks to
## its knees and goes down its own way (topple, flat, tuck, curl, splay, slump, over backwards, onto its side) and breaks open there.
## FX.ram_death calls add / fall / fall_fx / lie. Bosses: not yet (the Bosses port can call add() for its own engines later; see HANDOFF).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const FracGen := preload("res://scripts/fx/frac_gen.gd")

const SH := preload("res://shaders/fx/ks_frac.gdshader")
const STRIDE := 20
const BAKED := "res://assets/fx/frac/"

var F := {}                     # V6.2 FRAC
var on := false
var now := 0.0                  # Frac.now (FX's clock)
var live := 0
var owed := 0                  # giants still lying in pieces with foes inside (V6.2 Frac.owed: the wave waits for them)
var owed_t := 0.0
var K := {}                     # id -> {hi: M, lo: M}
var q: Array = []               # [[id, which], ...] kinds to cut, cheapest first
var D := PackedFloat32Array()   # the rows: 8 texels x RGBA per death
var img: Image
var tex: ImageTexture
var free: Array = []
var dirty := false
var mat: ShaderMaterial
var root: Node3D
var guts: Dictionary = {}
var last_s := {}
var last_v := {}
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
	init()
	var bus := get_node_or_null("/root/Bus")
	if bus and bus.has_method("on"):
		bus.on("prep", func(_w = null, wd = null, _c = null): want(wd))   # the whole break to get ready in
		bus.on("waveStart", func(_w = null, wd = null, _c = null): want(wd))
		bus.on("bossSpawn", func(e = null, _b = null, _c = null): if e is Object and not BK.has(str(e.id)) and not q.has([str(e.id), "boss"]): q.push_front([str(e.id), "boss"]))

func init() -> void:
	if on or F.is_empty(): return
	var rows := int(F.rows)
	D.resize(8 * rows * 4)
	img = Image.create_from_data(8, rows, false, Image.FORMAT_RGBAF, D.to_byte_array())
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
	for k in 32: D[i * 32 + k] = float(v[k]) if k < v.size() else 0.0
	dirty = true
	return i

func room() -> bool:
	return on and live < int(F.cap.get(_tier(), 110)) and free.size() > 2

## the way this foe goes: null = it bursts, else [knees, down] seconds
func fall(e: Object) -> Variant:
	var G: Dictionary = F.giant; var d: Dictionary = e.def; var s := str(d.get("size", "M"))
	var Fv = null
	if _g(e, "kite", false) or d.get("kite", false): Fv = null
	elif e.boss: Fv = G.boss
	elif _g(e, "titan", false): Fv = G.titan
	elif _g(e, "heart_boss", false): Fv = G.heart
	elif _g(e, "warlord", false) or _g(e, "brute", false): Fv = G.war
	elif s == "XL" or s == "XXL": Fv = G.big
	if Fv == null: return null
	var kk: Array = F.styleT.get(str(style(e)), F.styleT["0"]); var j: float = e.get_meta("fr_tk", 1.0)
	return [float(Fv[0]) * kk[0] * j, float(Fv[1]) * kk[1] * j]

## the way this kind goes down (FRAC.STY), picked once when it dies, never the same as the last of its kind
func style(e: Object) -> int:
	if e.has_meta("fr_sty"): return e.get_meta("fr_sty")
	var key := str(e.id) if e.boss else str(e.def.get("model", e.id))
	var base := str(F.styleOf.get(key, "flat" if not e.boss and key in F.flat else "topple"))
	var P: Array = F.pool.get(base, [[base, 1]]); var last = last_s.get(key, -1); var tot := 0.0
	for p in P: if int(F.STY[p[0]]) != last or P.size() < 2: tot += float(p[1])
	var r := randf() * tot; var pick := base
	for p in P:
		if int(F.STY[p[0]]) == last and P.size() > 1: continue
		r -= float(p[1])
		if r <= 0: pick = p[0]; break
	var s := int(F.STY[pick]); last_s[key] = s
	e.set_meta("fr_sty", s); e.set_meta("fr_sd", 1 if randf() < 0.5 else -1); e.set_meta("fr_tk", 1 + (randf() * 2 - 1) * float(F.tJit))
	return s

## a small foe's last moment (FRAC.vars), never the same as the last of its kind
func variant(e: Object, kind: String) -> Array:
	var W: Array = F.varW.get(kind, F.varW.norm); var key := str(e.def.get("model", e.id)); var last = last_v.get(key, -1); var tot := 0.0
	for i in W.size(): if i != last: tot += float(W[i])
	var r := randf() * tot; var v := 0
	for i in W.size():
		if i == last: continue
		r -= float(W[i])
		if r <= 0 and W[i] > 0: v = i; break
	last_v[key] = v
	var V: Array = F.vars[v]
	return [v, float(V[1]) + randf() * (float(V[2]) - float(V[1]))]

## the way it was going when it died, and the blow, as a slide (m/s, world)
func slide_of(e: Object, dx: float, dz: float) -> Array:
	var mv := 0.0 if (_g(e, "at_wall", false) or e.boss) else float(F.slideK)
	var vx := float(_g(e, "vxs", 0.0)) * mv + dx * float(F.blowK); var vz := float(_g(e, "vzs", 0.0)) * mv + dz * float(F.blowK); var l := Vector2(vx, vz).length()
	if l > float(F.slide): vx *= float(F.slide) / l; vz *= float(F.slide) / l
	return [vx, vz]

## where a body of this style comes to lie, in its own frame (b = its model's bounding box), and the numbers its fall needs
func pose(sty: int, rs: float, b: AABB, sc: float, model: String, boss: bool) -> Dictionary:
	var S: Dictionary = F.STY; var H := b.end.y; var len := b.size.z; var W := maxf(0.1, maxf(absf(b.position.x), absf(b.end.x)))
	var o := {"side": 0.0, "piv": 1.0, "H": H, "sty": sty, "W": W, "zN": b.end.z, "zT": b.position.z, "cu": float(F.curl.get(model, 4)) if sty == int(S.curl) else 0.0, "lx": 0.0, "lz": 0.0}
	if sty == int(S.topple):
		o.side = 0.0 if (boss or H > len * 1.15) else rs
		o.piv = maxf(0.1, b.end.x * 0.8) if o.side else maxf(0.1, minf(b.end.z * 0.7, H * 0.3))
		var d: float = (o.piv + H * 0.34) * sc
		if o.side: o.lx = d * o.side
		else: o.lz = d
	elif sty == int(S.side): o.side = rs; o.piv = maxf(0.1, W * 0.8); o.lx = rs * (o.piv + H * 0.34) * sc
	elif sty == int(S.toppleB): o.piv = maxf(0.1, minf(-b.position.z * 0.7, H * 0.3)); o.lz = -(o.piv + H * 0.34) * sc
	elif sty == int(S.tuck): o.side = rs
	elif sty == int(S.curl): o.side = rs; o.piv = maxf(0.1, W * 0.8); o.lx = rs * (o.piv + 0.45 * H) * 0.8 * sc
	elif sty == int(S.splay): o.side = rs
	elif sty == int(S.slump): o.side = rs; o.lz = b.end.z * 0.15 * sc
	return o

func _bb(e: Object) -> Variant:
	if e.boss and BK.has(str(e.id)): return BK[str(e.id)].bb
	var k: Dictionary = K.get(e.id, {})
	var M = k.get("hi", k.get("lo"))
	return M.bb if M is Dictionary else null

## where a great foe's body comes to lie: {x, z, side, piv, H, sty, W, zN, zT, cu}
func lie(e: Object) -> Dictionary:
	var bb = _bb(e); var sc := float(e.scale); var yaw := float(e.yaw); var sty := style(e)
	if bb == null: return {"x": e.x, "z": e.z, "side": 0.0, "piv": 1.0, "H": 2.0, "sty": sty, "W": 1.0, "zN": 1.0, "zT": -1.0, "cu": 0.0}
	var o := pose(sty, float(e.get_meta("fr_sd", 1 if int(e.uid) % 2 else -1)), bb, sc, str(e.id) if e.boss else str(e.def.get("model", e.id)), e.boss)
	var s := sin(yaw); var c := cos(yaw)
	o.x = e.x + c * o.lx + s * o.lz; o.z = e.z - s * o.lx + c * o.lz
	return o

func hue(e: Object) -> Array:
	var H: Dictionary = F.hue; var dt := str(_g(e, "die_type", ""))
	if float(_g(e, "void_t", 0.0)) > 0 or dt == "void": return H.void
	if float(_g(e, "poison_t", 0.0)) > 0: return H.venom
	if dt == "magic": return H.magic
	if float(_g(e, "burn_t", 0.0)) > 0 or dt == "fire": return H.fire
	return H.iron

## a foe dies: true if its body is now in pieces on the field. o = {dx, dz (m/s: the way it was struck), pw, cut: Vector3/{x,y,z}, lean}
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
	var at = lie(e) if Fv != null else null
	var side: float = at.side if at else 0.0; var piv: float = at.piv if at else 1.0; var sty: int = at.sty if at else 0
	var cutv = o.get("cut")
	var is_cut: bool = cutv != null and Fv == null and drop < 1.5
	var VH: Array = [0, 0.0] if (Fv != null or is_cut) else variant(e, "crowd" if o.get("lean", false) else "blast" if dtp == "blast" else "heavy" if float(o.get("pw", 1.0)) > 1.3 else "norm")
	var sl := slide_of(e, float(o.get("dx", 0.0)), float(o.get("dz", 0.0))); var slK := 0.5 if is_cut else 1.0
	var tw := (randf() * 2 - 1) * float(F.twist) if Fv != null else 0.0; var sgn := 1.0 if randf() < 0.5 else -1.0
	var life: float = (float(F.crowdLife) if busy else float(F.life)) + (float(Fv[1]) + 0.8 if Fv != null else (VH[1] if VH[1] > 0.1 else 0.0))
	var W0 := maxf(0.1, maxf(absf(bb.position.x), absf(bb.end.x)))
	var put := func(mode: int, sd: float, f3: Array) -> bool:
		var rw := row([t, seed, pw, drop, o.get("dx", 0.0), o.get("dz", 0.0), Rw, d.get("center", 0.6), mode, sty if mode == 2 else 0, life, sd,
			f3[0], f3[1], f3[2], f3[3], Fv[0] if Fv != null else 0.0, Fv[1] if Fv != null else (VH[1] if mode == 0 and VH[1] > 0.1 else 0.0),
			side if Fv != null else sgn, piv, hu[0], hu[1], hu[2], 0, at.W if at else W0, at.zN if at else bb.end.z, at.zT if at else bb.position.z,
			at.cu if at else 0.0, sl[0] * slK, sl[1] * slK, VH[0], tw])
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
	return put.call(2 if Fv != null else 0, 0.0, [gx1, gz1, H, 0.0])

## the body's pose at death (V6.2 Frac.mat) + its animation state, into instance j
func _write(M: Dictionary, j: int, e: Object, sc: float, rw: int) -> void:
	var yw := float(e.yaw) + float(_g(e, "tw_y", 0.0)) * 0.5 + float(_g(e, "atk_y", 0.0))
	var cy := cos(yw); var sy := sin(yw); var cp := cos(float(_g(e, "pitch", 0.0))); var sp := sin(float(_g(e, "pitch", 0.0))); var cr := cos(float(_g(e, "roll", 0.0))); var sr := sin(float(_g(e, "roll", 0.0)))
	var b := Basis(Vector3(cy * cr + sy * sp * sr, cp * sr, -sy * cr + cy * sp * sr), Vector3(-cy * sr + sy * sp * cr, cp * cr, sy * sr + cy * sp * cr), Vector3(sy * cp, -sp, cy * cp)) * sc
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

## what a fall looks and sounds like on the ground: at the knees, when it lands, and (open) when it breaks open
func fall_fx(e: Dictionary, Fv: Array, R0: float, H: float, open: Callable, at: Variant) -> void:
	var FXn := _fx(); if not FXn: return
	var x: float = e.x; var z: float = e.z; var y := _gy(x, z); var yaw: float = e.get("yaw", 0.0)
	var S: Dictionary = F.STY; var st: int = at.sty if at is Dictionary else -1
	var land: float = Fv[0] * 0.95 if st == int(S.tuck) else Fv[1] * 0.62 if st == int(S.curl) else Fv[0] if st == int(S.splay) else Fv[1] * 0.5 if st == int(S.slump) else -1.0
	var G := get_node_or_null("/root/Ground")
	if land > 0 and land < Fv[1] - 0.15:   # a body that comes to rest before it breaks open thuds down then
		FXn.after(land, func() -> void:
			var lx: float = at.x; var lz: float = at.z; var ly := _gy(lx, lz)
			FXn.smoke(lx, ly + 0.3, lz, roundi(6 + R0 * 2), R0 * 1.1, [0.5, 0.46, 0.4], 0.5, 1.4, 0.8); FXn.ring(lx, ly + 0.2, lz, R0 * 2.2, [1.6, 1.4, 1.1], 0.45, 0.8)
			if G: G.mark("crack", lx, lz, R0 * 1.4, {"life": 12})
			FXn._shake_at(minf(0.8, 0.14 * R0), lx, lz); KsU.sfx("boomBig" if R0 > 2.4 else "boom", {"x": lx, "z": lz}))
	FXn.after(Fv[0] * 0.5, func() -> void:
		FXn.smoke(x, y + 0.3, z, roundi(5 + R0 * 2), R0 * 0.9, [0.5, 0.46, 0.4], 0.5, 1.4, 0.8); FXn.ring(x, y + 0.2, z, R0 * 2, [1.6, 1.4, 1.1], 0.45, 0.8)
		if G: G.mark("crack", x, z, R0 * 1.6, {"life": 12})
		FXn._shake_at(minf(0.6, 0.1 * R0), x, z); KsU.sfx("boom", {"x": x, "z": z}))
	FXn.after(Fv[1], func() -> void:
		var fx: float = at.x if at is Dictionary else x + sin(yaw) * H * 0.3; var fz: float = at.z if at is Dictionary else z + cos(yaw) * H * 0.3; var gy := _gy(fx, fz)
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
	var E := get_node_or_null("/root/Enemies")
	if E and E.get("menace") != null: mat.set_shader_parameter("menace", float(E.menace))
	if dirty:
		dirty = false
		img = Image.create_from_data(8, int(F.rows), false, Image.FORMAT_RGBAF, D.to_byte_array()); tex.update(img)   # a new Image each time: the render thread may still be reading the last (KsGlyphs)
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
	var S: Dictionary = F.STY
	var sty: int = int(S[F.styleOf[id]]) if F.styleOf.has(id) else 0
	var sk: Array = F.styleT.get(str(sty), F.styleT["0"])
	var Fv := [float(F.giant.boss[0]) * sk[0], float(F.giant.boss[1]) * sk[1]]
	var bb: AABB = G.bb; var H := bb.end.y
	var d: Dictionary = e.def
	var x: float = b.x; var z: float = b.z; var gy := _gy(x, z); var Rw := float(d.get("rad", 4.0)) * sc; var t := now; var life: float = Fv[1] + 4.2
	var po := pose(sty, 1.0 if int(b.uid) % 2 else -1.0, bb, sc, id, true)
	if sty == int(S.topple): po.piv = maxf(0.5, po.piv)
	var hu: Array = F.hue.iron
	var rw := row([t, randf() * 10, 1.5 + 0.2 * sqrt(Rw), maxf(0.0, float(b.y) - gy), 0, 0, Rw, H * 0.45, 2, sty, life, 0,
		clampf(_gy(x + 1, z) - gy, -0.5, 0.5), clampf(_gy(x, z + 1) - gy, -0.5, 0.5), H, 0, Fv[0], Fv[1], po.side, po.piv,
		hu[0], hu[1], hu[2], 0, po.W, po.zN, po.zT, po.cu, 0, 0, 0, 0])
	if rw < 0: return false
	# the body's pieces + its parts' pieces where the parts were when it died (rigid with the body: part -1, no spin). A worker
	# puts them together (tens of ms of vertex work); the body stands in its last pose for those few frames (_merge_step)
	var inv := root.global_transform.affine_inverse()
	var parts := []
	for k in b.parts:
		if not G.parts.has(k): continue
		var pn: Node3D = b.parts[k]
		if pn.is_visible_in_tree(): parts.append([G.parts[k], inv * pn.global_transform])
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
	po.x = x + yc * po.lx + ys * po.lz; po.z = z - ys * po.lx + yc * po.lz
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
		fall_fx({"x": x, "z": z, "yaw": yw}, Fv, Rw, Hs, open_fn, po)
		for i in 5:
			FXn.after(0.2 + i * 0.32, func() -> void:
				FXn.sparks(x + (randf() - 0.5) * Rw, y + Hs * (0.3 + randf() * 0.4), z + (randf() - 0.5) * Rw, 16, 8, [4, 2.2, 0.8], 0.7, 0.1)
				FXn.fire(x + (randf() - 0.5) * Rw, y + Hs * 0.4, z + (randf() - 0.5) * Rw, 3, 1.6, 0.8))
	return true

## a dead boss's mesh from its body's pieces and its parts' ([pieces, where the part was]); runs on a worker thread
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
			U2[i].y = -1.0; C1[i * 4 + 1] = 1.0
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
