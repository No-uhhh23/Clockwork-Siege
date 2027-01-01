extends Node
## Autoload `Enemies` (V6.2 section 10, game.js 12160-12984): the foes on the field. Spawning on GamePaths, the per-step
## simulation (statuses, gait, lanes, battering the castle, attack moves, long bodies on the ground), damage / plates / shells /
## boss damage pacing, death and splitting, the 4 m spatial grid with V6.2's queries, and rendering: one MultiMesh per foe kind,
## the exported model's vertex-PBR shader driven through INSTANCE_CUSTOM (x dist, y phase, z hide + tuck, w spine bend).
## Neighbours (Battle, Castle, Towers, Captain, Bosses, FX, Sfx, Combat) are reached through FoeMath.sys() and are optional.
## Not here yet (other threads): Crowd (batch 30 foes as solids: sep / follow_v / herd_v / press are kept as fields), Frac
## (great foes falling before they split), FX/Sfx bodies, the far-LOD meshes (lodGeo).

@warning_ignore("shadowed_global_identifier") const Foe := preload("res://scripts/enemies/foe.gd")
@warning_ignore("shadowed_global_identifier") const FoeMath := preload("res://scripts/enemies/foe_math.gd")

const SIZE_DPS := {"XS": 5.0, "S": 8.0, "M": 16.0, "L": 34.0, "XL": 70.0, "XXL": 160.0, "BOSS": 600.0}
const GAIT := {
	"XS": {"acc": 10.0, "weave": 0.9, "surge": 0.34, "hz": 1.6, "turn": 9.0}, "S": {"acc": 8.0, "weave": 0.8, "surge": 0.3, "hz": 1.3, "turn": 8.0},
	"M": {"acc": 5.5, "weave": 0.6, "surge": 0.18, "hz": 0.8, "turn": 6.0}, "L": {"acc": 3.8, "weave": 0.45, "surge": 0.12, "hz": 0.55, "turn": 4.2},
	"XL": {"acc": 2.6, "weave": 0.3, "surge": 0.08, "hz": 0.4, "turn": 3.0}, "XXL": {"acc": 1.8, "weave": 0.22, "surge": 0.06, "hz": 0.3, "turn": 2.3},
	"BOSS": {"acc": 1.2, "weave": 0.0, "surge": 0.0, "hz": 0.2, "turn": 1.5}}
const TRAIN_MOBS := ["centipedlet", "scythe", "centipede", "snake", "tessotrain"]
const TRAIN_GAIT := {"acc": 2.2, "weave": 0.0, "surge": 0.0, "hz": 0.2, "turn": 1.1}
const WHEEL_MOBS := ["grinder", "scuttlegrinder", "treadbeast"]
const UNDER_SLICES := [0, 2, 5, 7]
const UNDER_ALL := [0, 1, 2, 3, 4, 5, 6, 7]
const SPLIT_POP := {"t": 0.45, "h": 0.9, "s0": 0.25}
const GOLD := "golden"   # scripts/game/gold_ram.gd
const STRIDE := 20   # MultiMesh floats per foe: 12 transform, 4 colour, 4 custom
const GRID_CS := 4.0
const GRID_X0 := -172.0
const GRID_Z0 := -172.0
const GRID_W := 86
const GRID_H := 86
const SHELL := {"k": 0.35, "t": 1.3, "cd": 2.0}
const BOSS_MIN_T := {"boss": 30.0, "brute": 6.0}
const PATH_HW := 2.6
const CROWD_PRESS := 9.0
const CROWD_RELAX := 0.35
const FLANK_P := {"XS": 0.7, "S": 0.6, "M": 0.45, "L": 0.3, "XL": 0.12, "XXL": 0.05}
const ATK_STYLE := {
	"def": [0.35, 0.0, 0.0], "hitsuji": [0.45, 0.0, 0.0], "ushi": [0.3, 0.0, 0.04], "gyuki": [0.2, 0.0, 0.05],
	"inu": [-0.18, -0.05, 0.0], "komainu": [-0.15, 0.0, 0.0], "tora": [-0.22, 0.0, 0.0], "ne": [-0.1, 0.0, 0.08],
	"usagi": [0.2, 0.9, 0.0], "uma": [0.7, 0.2, 0.0], "kirin": [0.7, 0.25, 0.0],
	"saru": [0.15, 0.1, 0.35], "kame": [0.3, 0.05, 0.04], "tatsu": [0.3, 0.0, 0.0], "hebi": [0.35, 0.1, 0.05], "inoshishi": [-0.1, 0.0, 0.06]}
const ATK_MOVES := {
	"def": ["slam", "gore", "buck"], "hitsuji": ["slam", "buck", "gore"], "ushi": ["slam", "gore", "buck"], "gyuki": ["slam", "whirl", "shake"],
	"inu": ["shake", "pounce", "gore"], "komainu": ["shake", "pounce", "slam"], "tora": ["pounce", "shake", "gore"], "ne": ["shake", "whirl", "pounce"],
	"usagi": ["buck", "pounce", "whirl"], "uma": ["buck", "slam", "gore"], "kirin": ["buck", "slam", "whirl"], "saru": ["gore", "whirl", "buck"],
	"tatsu": ["whirl", "shake", "slam"], "hebi": ["whirl", "shake", "slam"], "inoshishi": ["gore", "pounce", "slam"], "kame": ["slam", "buck", "gore"]}
const ATK_DUR := {"slam": 0.5, "gore": 0.42, "buck": 0.55, "pounce": 0.45, "shake": 0.5, "whirl": 0.6, "ram": 0.5, "grind": 0.8}

var list: Array[Foe] = []
var defs: Dictionary = {}          # ENEMY (by id), boss defs merged in from boss_defs
var defs_list: Array = []          # ENEMY_DEFS order
var size_tab: Dictionary = {}
var count := 0
var max_count := 0
var at_castle_n := 0
var hp_mul := 1.0
var spd_mul := 1.0
var sim_t := 0.0
var freeze := false                # DevMode.freeze
var id_seq := 1
var ready_ := false

var _o := GamePath.Out.new()
var _cells: Array = []
var _cell_n := PackedInt32Array()
var _used := PackedInt32Array()
var _used_n := 0
var _rng := RandomNumberGenerator.new()

# rendering: one MultiMesh per kind
var root3d: Node3D
var _kinds: Dictionary = {}        # id -> {H: KsHordeMesh, top} ({} = no model)
var _mat: ShaderMaterial
var _casters := "all"               # V6.2 Q.casters
var lod_d := 40.0                  # far-mesh distance at 70 deg fov for a 2 m foe (V6.2 R.Q.lodD of the quality tier, at most 40)
var menace := 0.5
var _heights: Dictionary = {}

func _ready() -> void:
	init()

func init() -> void:
	if ready_:
		return
	defs_list = KsData.table("enemy_defs")
	for d in defs_list:
		defs[d.id] = d
	var bd: Dictionary = KsData.table("boss_defs")
	for k in bd:
		if not defs.has(k):
			defs[k] = bd[k]
	size_tab = KsData.table("size")
	_cells.resize(GRID_W * GRID_H)
	for i in _cells.size():
		_cells[i] = []
	_cell_n.resize(GRID_W * GRID_H)
	_used.resize(GRID_W * GRID_H)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/ks_mob.gdshader")
	setup_mat(_mat)
	_mat.set_shader_parameter("menace", menace)
	root3d = Node3D.new()
	root3d.name = "Foes"
	add_child(root3d)
	add_child(KsHordeMesh.LateDraw.new(render, func() -> bool: return bool(KsU.g(FoeMath.sys("Battle"), &"active", false))))
	Bus.on("perfTier", func(k = null, q = null, _c = null): _on_tier(k, q))
	var perf := FoeMath.sys("Perf")
	Bus.on("perfLook", func(L = null, _b = null, _c = null): _on_look(L))
	if perf: _on_tier(null, perf.QUALITY.get(perf.key(), {})); _on_look(perf.look)
	ready_ = true

## Move the foes' meshes under a battle scene (V6.2 attach).
func attach(parent: Node) -> void:
	if root3d.get_parent():
		root3d.get_parent().remove_child(root3d)
	parent.add_child(root3d)

func clear() -> void:
	for e in list:
		e.alive = false
	list.clear()
	_spill_q.clear()
	for k in _kinds:
		var K: Dictionary = _kinds[k]
		if K.is_empty(): continue
		K.H.clear()
	var b := FoeMath.sys("Bosses")
	if b and b.has_method("clear"):
		b.clear()

## How menacing the rank and file look this wave (V6.2 setMenace): realm 1 painted tin toys -> realm 12 soot-black iron.
func set_menace(mi: int, w: int) -> void:
	var maps: Array = KsData.table("maps")
	var W := int(maps[mi].waves) if mi < maps.size() else 50
	var f := clampf((maxi(w, 1) - 1) / float(maxi(1, W - 1)), 0.0, 1.0)
	var ngp := 0.0
	var m := FoeMath.sys("Meta")
	if m and m.has_method("ngp_on") and m.ngp_on(): ngp = 0.35
	menace = clampf(mi / 11.0 * 0.9 + f * 0.1 + ngp, 0.0, 1.0)
	_mat.set_shader_parameter("menace", menace)

## Low-detail look on the lowest perf tiers (V6.2 uDetail).
func set_detail(on: float) -> void:
	_mat.set_shader_parameter("detail", on)
	if _gmat: _gmat.set_shader_parameter("detail", on)

func def_of(id: String) -> Dictionary:
	return defs.get(id, {})

func traits_of(d: Dictionary) -> Dictionary:
	var t: Variant = d.get("traits")
	return t if t is Dictionary else {}

## nobody left on the field (the golden ram doesn't count: no wave waits for it)
func none_left() -> bool:
	return list.is_empty() or (list.size() == 1 and list[0].id == GOLD)

func size_rad(d: Dictionary) -> float:
	if d.has("rad"):
		return float(d.rad)
	var sz: Dictionary = size_tab.get(d.get("size", "M"), {})
	return float(sz.get("rad", 1.0))

func size_len(sz: String) -> float:
	var t: Dictionary = size_tab.get(sz, {})
	return float(t.get("len", 2.0))

## Is this foe battering the castle's own wall or inside the outer ring? (V6.2 atCastle)
static func at_castle(e: Foe) -> bool:
	return not e.kite and (e.past_outer or (e.at_wall and e.outer_sec == null))

# ---------------------------------------------------------------------------------------------------------------- spawn
func spawn(id: String, path: GamePath, s: float, lane: float, opts: Dictionary = {}) -> Foe:
	if KsNet.mirror(): return null   # (a co-op guest: foes are born by the host's word)
	var d: Dictionary = defs.get(id, {})
	if d.is_empty():
		push_error("Enemies: unknown enemy " + id)
		return null
	var e := Foe.new()
	var tr := traits_of(d)
	e.uid = id_seq; id_seq += 1
	e.def = d; e.id = id; e.size = d.get("size", "M"); e.path = path; e.s = maxf(0.0, s); e.lane = lane; e.lane0 = lane
	e.voice_t = 1.0 + randf() * 6.0; e.hunt_r = randf(); e.tw_t = randf() * 3.0
	e.hp_mul = opts.get("hp_mul", hp_mul) if opts.get("hp_mul", 0.0) else hp_mul
	e.spd_mul = opts.get("spd_mul", spd_mul) if opts.get("spd_mul", 0.0) else spd_mul
	e.lk = opts.get("lk", 1.0) if opts.get("lk", 0.0) else 1.0
	e.max_hp = float(d.hp) * e.hp_mul; e.hp = e.max_hp
	e.plate_max = float(tr.get("plated", 0.0)) * e.max_hp; e.plates = e.plate_max
	e.phase = randf() * 10.0
	e.hop_cd = 1.0 + randf(); e.burst_cd = 2.0 + randf() * 3.0; e.mech_t = 1.0 + randf() * 2.0
	e.spawn_t = 0.85 if opts.get("grown", false) else 0.0
	e.smoke = bool(tr.get("smoke", false)); e.kite = bool(tr.get("kite", false))
	e.boss = bool(d.get("boss", false))
	e.leak_dmg = float(d.get("totalWeight", d.get("weight", 1)))
	e.scale = opts.get("scale", 1.0) if opts.get("scale", 0.0) else 1.0
	e.warlord = opts.get("warlord", false); e.brute = opts.get("brute", false); e.relic = opts.get("relic", false)
	e.titan = opts.get("titan", false); e.dread = opts.get("dread", false); e.heart_boss = int(opts.get("heart", 0))
	if e.dread: e.bar_name = "Dread " + str(d.get("name", id))
	e.wall_off = size_rad(d) * 0.5 * e.scale + 0.2
	e.siege_t = 2.0 + randf() * 3.0
	e.gold = opts.get("gold", -1.0)
	e.train = TRAIN_MOBS.has(d.get("model", ""))
	var G: Dictionary = TRAIN_GAIT if e.train else GAIT.get(e.size, GAIT.M)
	e.gait = G
	e.v = float(d.speed) * e.spd_mul * (0.8 if opts.get("grown", false) else 0.35)
	e.w_ph = randf() * TAU; e.w_hz = (0.12 + randf() * 0.16) * (1.4 if G.weave > 0.5 else 1.0); e.g_ph = randf() * TAU
	e.lunge_cd = 1.0 + randf() * 2.0
	e.flanker = not e.train and randf() < float(FLANK_P.get(e.size, 0.0))
	e.bend_k = 1.0 if e.train else 0.32 / maxf(0.5, size_len(e.size) * e.scale)
	path.at(e.s, lane, _o)
	e.x = _o.x; e.z = _o.z; e.y = _o.y; e.yaw = atan2(_o.tx, _o.tz)
	var cb := FoeMath.sys("Combat")
	if cb and cb.has_method("is_big"):
		e.big = 1 if cb.is_big(e) else 0
	list.append(e)
	_kind(id)   # make sure its mesh exists
	Bus.emit("foeSpawn", e)
	if e.boss:
		var B := FoeMath.sys("Bosses")
		if B and B.has_method("on_spawn"):
			B.on_spawn(e)
	return e

# ---------------------------------------------------------------------------------------------------------------- update
## One fixed step for every foe, in three passes (V6.2 Enemies.update, split for speed; the per-foe logic is unchanged):
##   1. serial: statuses, damage over time, boss brains, speed, blockers, sounds, battering the wall (anything that touches
##      other systems or other foes);
##   2. lane weave + the captain hunt, the road position, heading, body pose, attack moves and the long-body ground lift
##      (pure per-foe maths: reads the world, the path and a captain / tower snapshot taken once a step; writes only its foe);
##   3. serial: the hammer fling, siege attacks on towers/captain, the spatial grid.
## The grid is rebuilt in pass 3, so pass 1's area queries (mechanic, charm) see every foe at last step's place.
## Pass 2 was tried on WorkerThreadPool (Dec 21): GDScript property access on shared objects contends on atomic refcounts,
## so 4 threads ran it ~2x SLOWER than one. Keep it serial; speed comes from fewer lookups per foe.
var native_on := true        # passes 1 and 2 in C++ (KsFoeStep) when the extension is loaded; tests flip it to compare
var native_grid := true      # the spatial grid and its queries (in_radius, find)
var _gnat := false           # this step's grid was built in C++
var native_draw := true      # render's per-foe loop
var native_p1 := true        # pass 1 alone (tests/native_test.gd compares each pass separately)
var _nat: Object = null
var _nat_tried := false
func _native() -> Object:
	if not _nat_tried:
		_nat_tried = true
		if ClassDB.class_exists(&"KsFoeStep"): _nat = ClassDB.instantiate(&"KsFoeStep")
	return _nat
var prof_us := PackedInt64Array([0, 0, 0])   # usec spent in passes 1, 2, 3 (tests/surge_profile.gd reads and resets it)
var _mv: Array[Foe] = []

class _Ctx extends RefCounted:
	var cap_on := false
	var cx := 0.0
	var cz := 0.0
	var heat := 0.0
	var full := false
	var block: Object = null
	var kites: Array = []    # [x, z, tower] for towers a crow may dive at
	var world: Object = null
var _ctx := _Ctx.new()

func update(dt: float) -> void:
	sim_t += dt
	_kids_n = 0
	if _spill_q.size(): _spill_step()
	var n := 0
	var n_in := 0
	var battle := FoeMath.sys("Battle")
	var castle: Object = battle.castle() if battle else null
	var bosses := FoeMath.sys("Bosses")
	var towers := FoeMath.sys("Towers")
	var cap := FoeMath.sys("Captain")
	_mv.clear()
	var t0 := Time.get_ticks_usec()
	# ---- pass 1
	if native_on and native_p1 and _native():   # the same pass in C++ (KsFoeStep.pass1); it calls back here for damage, FX, sounds
		_nat.set_dots(_hurt if KsNet.co == null else null)
		var csnap: Dictionary = castle.stop_snap() if castle and castle.has_method("stop_snap") else {}
		var r: PackedInt32Array = _nat.pass1(list, dt, sim_t, freeze, self, castle, csnap, bosses, cap, _mv)
		n = r[0]; n_in = r[1]
	else:
		for i in list.size():
			var e: Foe = list[i]
			if not e.alive:
				continue
			list[n] = e; n += 1
			if at_castle(e): n_in += 1
			if _pass1(e, dt, castle, bosses, cap): _mv.append(e)
	list.resize(n)
	count = n; at_castle_n = n_in
	if n > max_count: max_count = n
	var t1 := Time.get_ticks_usec()
	# ---- pass 2
	var C := _ctx
	C.world = FoeMath.world()
	C.cap_on = false; C.block = null
	if cap:
		C.block = cap.get("block")
		if cap.get("g") and not (cap.mode in ["tower", "leap", "down"]):
			C.cap_on = true; C.cx = cap.x; C.cz = cap.z
			C.heat = cap.heat() if cap.has_method("heat") else 0.0
			C.full = cap.held.size() >= cap.max_held() if (cap.has_method("max_held") and cap.get("held") is Array) else false
	C.kites.clear()
	if towers and towers.get("list") is Array:
		for t in towers.list:
			if not t.get("form") or t.get("broken"): continue
			C.kites.append([float(t.x), float(t.z), t])
	if KsNet.co and KsNet.co.split_hunt(_mv, C, func(l: Array[Foe]): _nat.pass2(l, dt, C, C.world)): pass   # two captains to hunt
	elif native_on and _native(): _nat.pass2(_mv, dt, C, C.world)   # the same pass in C++ (native/src/ks_foe_step.cpp)
	else:
		var o := _o
		for e in _mv: _pass2(e, dt, o)
	var t2 := Time.get_ticks_usec()
	# ---- pass 3
	for i in _used_n:
		_cell_n[_used[i]] = 0
	_used_n = 0
	_gnat = native_on and native_grid and _native() != null   # the grid in C++ (KsFoeStep.grid_build / in_radius / find)
	if _gnat:   # the grid is built natively below: only foes being flung or that siege need the GDScript pass
		for e: Foe in _nat.siege_due(_mv, dt, towers != null and towers.has_method("siege_tick")):
			if e.alive: _pass3(e, dt, towers, cap)
		_nat.grid_build(_mv)
	else:
		for e in _mv:
			if e.alive: _pass3(e, dt, towers, cap)
	prof_us[0] += t1 - t0; prof_us[1] += t2 - t1; prof_us[2] += Time.get_ticks_usec() - t2

## Pass 1; false when the foe died (it then skips passes 2 and 3).
func _pass1(e: Foe, dt: float, castle: Object, bosses: Node, cap: Node) -> bool:
	if not is_same(e._cdef, e.def): _cache_def(e)
	var d := e.def
	var tr := e._tr
	var rad := e._rad
	e.age += dt
	if e.spawn_t < 1.0: e.spawn_t = minf(1.0, e.spawn_t + dt * 3.5)
	if e.flash > 0.0: e.flash = maxf(0.0, e.flash - dt * 9.0)
	if e._shell:
		if e.tuck_t > 0.0:
			e.tuck_t -= dt
			if e.tuck_t <= 0.0 and (d.get("size", "M") != "S" or randf() < 0.3): _fx("steam", [e.x, e.y + e._center * e.scale, e.z, 0.4 + e.scale * 0.25])
		if e.tuck_cd > 0.0: e.tuck_cd -= dt
		e.tuck = FoeMath.damp(e.tuck, 1.0 if e.tuck_t > 0.0 else 0.0, 16.0 if e.tuck_t > 0.0 else 5.0, dt)
	elif e.tuck != 0.0:
		e.tuck = 0.0
	# statuses
	if e.slow_t > 0.0:
		e.slow_t -= dt
		if e.slow_t <= 0.0: e.slow_mul = 1.0
	if e.mark_t > 0.0:
		e.mark_t -= dt
		if e.mark_t <= 0.0: e.mark_amt = 0.0
	if e.reveal_t > 0.0: e.reveal_t -= dt
	if e.haste_t > 0.0: e.haste_t -= dt
	if e.smoke_until > 0.0 and sim_t > e.smoke_until:
		e.smoke = bool(tr.get("smoke", false)); e.smoke_until = 0.0
	if e.burn_t > 0.0:
		e.burn_t -= dt
		damage(e, e.burn_dps * dt, "fire", e.burn_src, {"dot": true})
		if not e.alive: return false
		_fx("burn_lick", [e, dt])   # batch 24: flames lick a burning foe
	if e.poison_t > 0.0:
		e.poison_t -= dt
		damage(e, e.poison_dps * dt, "true", e.poison_src, {"dot": true})
		if e.poison_t <= 0.0: e.poison_dps = 0.0
		if not e.alive: return false
	if e.bleed_t > 0.0:
		e.bleed_t -= dt
		damage(e, e.bleed_n * e.bleed_per * dt, "true", e.bleed_src, {"dot": true})
		if not e.alive: return false
		if e.bleed_t <= 0.0: e.bleed_n = 0.0; e.bleed_hemo = 0.0
		else: _fx("bleed_mote", [e, dt])
	if e.rot_t > 0.0:
		e.rot_t -= dt
		damage(e, e.rot_n * e.rot_per * dt, "true", e.rot_src, {"dot": true})
		if not e.alive: return false
		if e.rot_t <= 0.0: e.rot_n = 0.0
		else: _fx("rot_mote", [e, dt])
	if e.doom_t > 0.0:
		e.doom_t -= dt
		if e.doom_t <= 0.0:
			var dv := e.doom_acc * e.doom_frac
			e.doom_acc = 0.0
			if dv > 0.0:
				damage(e, dv, "true", e.doom_src, {"doom": true})
				_fx("doom", [e])
			if not e.alive: return false
	# self-winding springs
	if e._regen and e.age - e.last_hit_t > 2.0 and e.hp < e.max_hp:
		e.hp = minf(e.max_hp, e.hp + e.max_hp * 0.025 * dt)
	# mechanic: re-winds nearby rams
	if e._mech:
		e.mech_t -= dt
		if e.mech_t <= 0.0:
			e.mech_t = 2.2
			var amt := 0.08 if e._mech == 2 else 0.05
			for t in in_radius(e.x, e.z, 5.5):
				if t != e and t.hp < t.max_hp and not t.boss:
					t.hp = minf(t.max_hp, t.hp + t.max_hp * amt)
	if e.boss and bosses and bosses.has_method("update_boss"):
		bosses.update_boss(e, dt)
	if not e.alive: return false
	# ---- movement
	var spd := e._spd
	var sp := spd * e.spd_mul * e.slow_mul * (1.4 if e.haste_t > 0.0 else 1.0)
	if e.unwind > 0.0:
		sp *= maxf(0.05, 1.0 - e.unwind); e.unwind = maxf(0.0, e.unwind - dt * 0.12)
	if e.kb_heat > 0.0: e.kb_heat = maxf(0.0, e.kb_heat - dt * 0.8)
	if e.frenzy:
		sp = maxf(sp, spd * 1.6); e.kb_v = 0.0; e.unwind = 0.0; e.stun_t = 0.0
	# marching in over the hills: quick-step until the banner line, then the siege pace
	if e.path.ext_s > 0.0 and e.s < e.path.ext_s:
		var k := maxf(2.2, 6.5 / maxf(0.3, spd))
		sp *= 1.0 + (k - 1.0) * FoeMath.smooth(0.0, 28.0, e.path.ext_s - e.s) * (0.3 if e.boss else 1.0)
	if e._burst:
		e.burst_cd -= dt
		if e.burst_cd <= 0.0 and e.burst_t <= 0.0:
			e.burst_t = 0.9; e.burst_cd = 3.5 + randf() * 2.5
		if e.burst_t > 0.0:
			e.burst_t -= dt; sp *= 2.6
	if e._hopper:
		e.hop_cd -= dt
		if e.hop_t > 0.0:
			e.hop_t -= dt; sp *= 1.5
		elif e.hop_cd <= 0.0:
			e.hop_t = 0.5; e.hop_cd = 1.4 + randf() * 0.6
			if e.blocker:
				e.blocker.release(e); e.blocker = null
	if e.stun_t > 0.0:
		e.stun_t -= dt; sp = 0.0
	if freeze: sp = 0.0
	if e.stagger_t > 0.0:
		e.stagger_t -= dt; sp = 0.0
	if e.blocker:
		if not e.blocker.alive or not e.blocker.holds(e):
			e.blocker = null
		else:
			sp = 0.0; e.block_t += dt
			e.blocker.hurt(SIZE_DPS.get(e.size, 16.0) * (sqrt(e.hp_mul) if e.hp_mul > 1.0 else 1.0) * dt, e)
			var cblock: Object = cap.get("block") if cap else null
			if e.blocker != cblock:
				e.u_atk_t = (e.u_atk_t if e.u_atk_t != 0.0 else randf()) - dt
				if e.u_atk_t <= 0.0:
					e.u_atk_t = 1.0 + randf() * 0.7; attack_move(e)
			if e.blocker and e._charger and e.block_t > 1.2:
				e.blocker.knock(e); e.blocker = null
			if e.blocker and e.frenzy and e.block_t > 12.0:
				e.blocker.release(e); e.blocker = null; e.block_t = 0.0
	if e.charm_t > 0.0:
		e.charm_t -= dt; sp = -absf(sp) * 0.6
		e.charm_tick -= dt
		if e.charm_tick <= 0.0:
			e.charm_tick = 0.4
			for t in in_radius(e.x, e.z, 1.6 + rad):
				if t != e and t.charm_t <= 0.0:
					damage(t, e.max_hp * 0.08 + 6.0, "melee", e.last_src)
	# momentum (heavy beasts take time to get going), a gait surge, a lunge; car-following / the herd (Crowd)
	var G := e.gait
	var fwd := sp
	if not e.boss and not e.kite:
		if sp > 0.0:
			fwd = sp * (1.0 + G.surge * sin(e.age * G.hz * TAU + e.g_ph))
			if e.lunge_t > 0.0:
				e.lunge_t -= dt; fwd *= 2.2
		var held := sp <= 0.0 and not (e.charm_t > 0.0)
		e.v_want = fwd if sp > 0.0 else 0.0
		var herded := e.herd_v > fwd and sp > 0.0 and not (e.charm_t > 0.0)
		if herded: fwd = minf(e.herd_v, sp * 1.6)
		var fol := e.follow_v < fwd and sp > 0.0 and not (e.charm_t > 0.0)
		if fol: fwd = maxf(0.0, e.follow_v)
		e.crowd_v = fol or herded
		if held: e.v = FoeMath.damp(e.v, 0.0, 16.0, dt)
		elif fwd > e.v: e.v = minf(fwd, e.v + G.acc * dt)
		else: e.v = maxf(fwd, e.v - G.acc * 2.2 * dt)
		if e.charm_t <= 0.0: sp = e.v
	else:
		e.v = sp
	if e.kb_v > 0.0:
		sp -= e.kb_v; e.kb_v = maxf(0.0, e.kb_v - dt * 18.0)
	e.s = maxf(0.0, e.s + sp * dt)
	e.dist += absf(sp) * dt
	e._sp = sp
	# sounds: heavy footfalls and growls
	if not e.boss:
		var bigf := e.size == "L" or e.size == "XL" or e.size == "XXL"
		if bigf and absf(sp) > 0.05:
			e.step_acc += absf(sp) * dt
			var step_len := 0.9 if e._fam == "gyuki" else (1.6 if e.size == "L" else 2.2)
			if e.step_acc > step_len:
				e.step_acc = 0.0
				_sfx("spiderStep" if e._fam == "gyuki" else "ramStep", e)
		e.voice_t -= dt
		if e.voice_t <= 0.0:
			e.voice_t = (4.0 if bigf else 7.0) + randf() * 7.0
			_sfx("ramVoice", e)
	# at the castle wall: stop and batter it (the press: those queued close behind hit as if at the wall)
	var s_end: float = e.path.L - e.wall_off - (castle.stop_off(e) if castle else 0.0)
	if e.press_t > 0.0: e.press_t -= dt
	var pressing: bool = e.press_t > 0.0 and e.s >= s_end - CROWD_PRESS
	if e.s >= s_end or pressing:
		if e.s >= s_end: e.s = s_end
		if not e.at_wall:
			e.at_wall = true; e.wall_t = 0.5 + randf() * 0.5
		e.reveal_t = maxf(e.reveal_t, 0.5)
		if e.stun_t <= 0.0:
			e.wall_t -= dt
			if e.wall_t <= 0.0:
				e.wall_t = (1.6 if e.boss else 1.3) * (0.85 + randf() * 0.3); e.thrust_t = 1.0
				if castle: castle.batter(e)
				if not e.alive: return false
				if not e.boss:
					_fx("blow", [e]); attack_move(e)
	else:
		e.at_wall = false
	if e.thrust_t > 0.0: e.thrust_t = maxf(0.0, e.thrust_t - dt * 3.2)
	return true

## Pass 2: pure per-foe maths. Touches only e and o, and reads shared data (path, world, _ctx).
func _pass2(e: Foe, dt: float, o: GamePath.Out) -> void:
	var C := _ctx
	var rad := e._rad
	var G := e.gait
	var sp := e._sp
	# the lane breathes: a slow weave, and a swerve to hunt the captain; both fade near the wall
	if e.train:
		e.lane = e.lane0
	elif not e.boss and not e.kite:
		var wall_k := FoeMath.smooth(0.0, 8.0, e.path.L - e.s)
		var want := 0.0
		if C.cap_on and e.blocker == null:
			var dx: float = C.cx - e.x
			var dz: float = C.cz - e.z
			var d2 := dx * dx + dz * dz
			var H: float = C.heat
			var AR := 34.0 if e.heart_boss else 11.0 + 8.0 * H
			if d2 < AR * AR:
				var fx := sin(e.yaw)
				var fz := cos(e.yaw)
				var ahead := dx * fx + dz * fz
				var dd := sqrt(d2)
				if e.heart_boss or ahead > -1.0 - 3.0 * H:
					var side := -(dx * fz - dz * fx)
					var hunter := e.hunt_r < 0.62 + 0.38 * H
					var LW := 9.0 if e.heart_boss else 3.0 + 3.0 * H
					if e.flanker and not hunter and C.full:
						want = ((-1.0 if side > 0 else 1.0) * (1.5 + rad * 0.5) * (1.0 - dd / 8.0) * 1.5) if dd < 8.0 else 0.0
					else:
						want = clampf(side, -LW, LW) * (1.0 if hunter else 0.85) * (1.0 - 0.6 * dd / AR)
					if ahead > 1.5 and ahead < 6.0 and absf(side) < 2.0 and e.lunge_cd <= 0.0 and e.lunge_t <= 0.0 and e.size != "XS":
						e.lunge_t = 0.32; e.lunge_cd = 2.5 + randf() * 2.5
		e.lunge_cd -= dt
		e.flank = FoeMath.damp(e.flank, want, 3.2, dt)
		e.lane = e.lane0 + (G.weave * sin(e.age * e.w_hz * TAU + e.w_ph) + e.flank) * wall_k
		if e.hole_k: e.lane *= 1.0 - 0.75 * e.hole_k
	# position (a battering lunge pushes toward the wall)
	var px := e.x
	var pz := e.z
	if e.sep != 0.0:
		e.sep *= exp(-CROWD_RELAX * dt)
		if absf(e.sep) < 1e-3: e.sep = 0.0
	e.path.at(e.s - (sin(e.thrust_t * PI) * 0.6 if e.thrust_t > 0.0 else 0.0), e.lane + e.sep, o)
	e.x = o.x; e.z = o.z; e.tx = o.tx; e.tz = o.tz
	var y := o.y
	var P: GamePath = e.path
	var fi := mini(P.n - 2, int(e.s / P.STEP))
	var slope := 0.0
	if P.y.size() == P.n:
		slope = (P.y[mini(P.n - 1, fi + 2)] - P.y[maxi(0, fi - 2)]) / (4.0 * P.STEP)
	if e.boss or e.kite or e.at_wall or e.age < 0.05:
		e.yaw = atan2(o.tx, o.tz)
	else:
		var kk := 1.0 - exp(-6.0 * dt)
		var h0x := e.hmx if not is_nan(e.hmx) else o.tx * 0.01
		var h0z := e.hmz if not is_nan(e.hmz) else o.tz * 0.01
		e.hmx = h0x + (e.x - px - h0x) * kk; e.hmz = h0z + (e.z - pz - h0z) * kk
		var iv := 1.0 / maxf(1e-3, dt)
		e.vxs = e.hmx * iv; e.vzs = e.hmz * iv
		var ml := sqrt(e.hmx * e.hmx + e.hmz * e.hmz) / maxf(1e-3, dt)
		var head := atan2(e.hmx * 0.6 + o.tx * ml * dt * 0.4, e.hmz * 0.6 + o.tz * ml * dt * 0.4) if (ml > 0.12 and sp > 0.0) else atan2(o.tx, o.tz)
		var y0 := e.yaw
		if e.train:
			var tw_ := FoeMath.ang_diff(e.yaw, atan2(o.tx, o.tz)) * (1.0 - exp(-2.5 * dt))
			e.yaw += clampf(tw_, -G.turn * dt, G.turn * dt)
			var yr := FoeMath.ang_diff(y0, e.yaw) / dt if dt > 0.0 else 0.0
			e.bend = FoeMath.damp(e.bend, clampf(0.5 * yr / maxf(0.6, absf(e.v)), -0.12, 0.12), 3.0, dt)
			e.lean = FoeMath.damp(e.lean, clampf(-yr * absf(e.v) * 0.015, -0.06, 0.06), 4.0, dt)
		else:
			e.yaw = FoeMath.ang_approach(e.yaw, head, G.turn * dt)
			var yr := FoeMath.ang_diff(y0, e.yaw) / dt if dt > 0.0 else 0.0
			e.bend = FoeMath.damp(e.bend, clampf(yr * 0.45, -0.8, 0.8), 5.0, dt)
			e.lean = FoeMath.damp(e.lean, clampf(-yr * absf(e.v) * 0.05, -0.28, 0.28), 4.0, dt)
	# weight: the nose dips as it surges and lifts as it pulls up
	var va := (e.v - e.v_prev) / dt if dt > 0.0 else 0.0
	e.v_prev = e.v
	e.pitch_a = FoeMath.damp(e.pitch_a, clampf(va * 0.018 * (0.3 if e.crowd_v else 1.0), -0.1, 0.1), 6.0, dt)
	e.pitch = -atan(slope) * 0.9 + e.pitch_a - (e.recoil * 0.16 if e.recoil > 0.0 else 0.0)
	if e.recoil > 0.0: e.recoil = maxf(0.0, e.recoil - dt * 4.0)
	if e.kite:
		# crows flap, and dive at a tower before dropping their fire-pot
		if e.dive_t > 0.0:
			e.dive_t = maxf(0.0, e.dive_t - dt)
		else:
			e.dive_cd -= dt
			if e.dive_cd <= 0.0:
				for k in C.kites:
					if e.bombed.has(k[2]): continue
					var tdd: float = (k[0] - e.x) ** 2 + (k[1] - e.z) ** 2
					if tdd < 56.0 and tdd > 12.0:
						e.dive_t = 0.85; e.dive_cd = 2.5; break
		var dk := sin((1.0 - e.dive_t / 0.85) * PI) if e.dive_t > 0.0 else 0.0
		y += 3.2 + sin(e.age * 2.2 + e.phase) * 0.3 + sin(e.age * (8.5 if e.size == "S" else 5.5) + e.phase) * 0.14 - dk * 2.3
		e.roll = sin(e.age * 1.7 + e.phase) * 0.25; e.pitch = -0.15 + dk * 0.6
	elif e.hop_t > 0.0:
		y += sin((1.0 - e.hop_t / 0.5) * PI) * (1.2 + rad * 0.4)
		e.pitch -= 0.35 * cos((1.0 - e.hop_t / 0.5) * PI)
	elif e.burst_t > 0.0:
		e.pitch -= 0.08
	if e.stun_t > 0.0 and not e.boss: e.roll = sin(e.age * 40.0) * 0.05
	elif not e.kite: e.roll = e.lean
	if e.rear_t > 0.0:
		e.pitch -= e.rear_t * 0.3; e.rear_t = maxf(0.0, e.rear_t - dt * 4.0)
	if e.flinch > 0.0:
		e.flinch = maxf(0.0, e.flinch - dt * 5.0); e.roll += e.flinch_dir * e.flinch * 0.22; e.pitch += e.flinch * 0.1
	# twitches, head-snaps, a shudder down the spine; the readable wind-up before each blow at the wall
	if dt > 0.0:
		e.tw_t -= dt
		if e.tw_t <= 0.0:
			e.tw_t = 2.5 + randf() * 4.0; e.tw = 0.0 if e.train else 1.0; e.tw_dir = -1.0 if randf() < 0.5 else 1.0
		if e.train and e.v > 0.1: e.pitch += sin(e.age * 23.0 + e.phase) * 0.004
		if e.tw > 0.0:
			e.tw = maxf(0.0, e.tw - dt * 6.5)
			var k2 := e.tw * e.tw
			e.roll += e.tw_dir * k2 * 0.12; e.pitch += sin(e.age * 71.0) * k2 * 0.03 - k2 * 0.04
		e.tw_y = 0.0
		if e.at_wall and e.stun_t <= 0.0 and not e.kite and not e.train:
			var w := 1.0 - clampf(e.wall_t / 0.5, 0.0, 1.0)
			var st: Array = e._atk_style
			if w > 0.0:
				e.pitch -= w * w * st[0]; y += w * w * st[1]; e.roll += sin(e.age * 34.0) * w * st[2]
				if not e.tele_w and w > 0.15:
					e.tele_w = true
			else:
				e.tele_w = false
	# the attack move in progress
	if e.atk_m != "" and e.atk_t < 1.0:
		e.atk_t = minf(1.0, e.atk_t + dt / float(ATK_DUR.get(e.atk_m, 0.5)))
		var t := e.atk_t
		var s1 := sin(t * PI)
		var dr := e.atk_dir
		match e.atk_m:
			"slam": e.pitch -= (sin(t / 0.55 * PI * 0.5) * 0.5) if t < 0.55 else ((1.0 - (t - 0.55) / 0.45) * 0.5 - sin((t - 0.55) / 0.45 * PI) * 0.6)
			"gore":
				e.atk_y = dr * sin(t * PI * 2.0) * 0.5 * (1.0 - t * 0.5); e.roll += dr * s1 * 0.3; e.pitch += s1 * 0.12
			"buck":
				y += s1 * (0.25 + rad * 0.25); e.pitch += sin(t * PI * 2.0) * 0.35
			"pounce":
				y += s1 * (0.35 + rad * 0.3); e.pitch -= sin(t * PI * 2.0) * 0.25; e.thrust_t = maxf(e.thrust_t, s1)
			"shake":
				e.atk_y = sin(t * 34.0) * 0.22 * (1.0 - t); e.roll += sin(t * 34.0 + 1.0) * 0.12 * (1.0 - t); e.pitch += s1 * 0.1
			"whirl":
				var k3 := t * t * (3.0 - 2.0 * t)
				e.atk_y = dr * k3 * TAU; e.roll -= dr * s1 * 0.2
			"ram":
				e.thrust_t = maxf(e.thrust_t, s1); e.pitch += s1 * 0.04
			"grind":
				var on := minf(1.0, t * 6.0) * minf(1.0, (1.0 - t) * 5.0)
				e.dist += dt * 16.0 * on; e.thrust_t = maxf(e.thrust_t, 0.75 * on); e.atk_y = sin(t * 90.0) * 0.04 * on
				e.roll += sin(t * 77.0) * 0.06 * on; e.pitch -= 0.08 * on
		if e.atk_t >= 1.0: e.atk_y = 0.0
	else:
		e.atk_y = 0.0
	# a long body never sinks into the ground: lift it until no slice of its underside is below the terrain
	var U: Variant = e._under
	if U != null and not e.kite and not e.boss and e._under_len * e.scale > 1.2:
		var W: Object = C.world
		var sc := e.scale
		var sy := sin(e.yaw)
		var cy := cos(e.yaw)
		var zb: Array = U.zb
		var yb: Array = U.yb
		if e.train:
			var zt := float(U.z0) * sc
			var zn := float(U.z1) * sc
			var gT: float = W.ground_y(e.x + sy * zt, e.z + cy * zt) if W else 0.0
			var gN: float = W.ground_y(e.x + sy * zn, e.z + cy * zn) if W else 0.0
			e.pitch = -atan2(gN - gT, zn - zt) + (sin(e.age * 23.0 + e.phase) * 0.004 if e.v > 0.1 else 0.0)
			e.roll = clampf(e.roll, -0.05, 0.05)
		var spp := sin(e.pitch)
		var cpp := cos(e.pitch)
		var cr := cos(e.roll)
		var lift := 0.0
		# the ground under each slice is re-read only once the foe has moved 0.2 m or turned 0.04 rad (a few cm of terrain);
		# a horde of long bodies at the wall otherwise re-reads the same heights every step
		var lmx := e.x - e._lx
		var lmz := e.z - e._lz
		var fresh := e.train or lmx * lmx + lmz * lmz > 0.04 or absf(e.yaw - e._lyaw) > 0.04 or not is_equal_approx(sc, e._lsc)
		if fresh: e._lx = e.x; e._lz = e.z; e._lyaw = e.yaw; e._lsc = sc
		var lg := e._lg
		var bi := 0
		for b in (UNDER_ALL if (e._under_len * sc > 6.0 or e.train) else UNDER_SLICES):
			var zz := float(zb[b]) * sc
			if fresh: lg[bi] = W.ground_y(e.x + sy * zz * cpp, e.z + cy * zz * cpp) if W else 0.0
			var wy := y - zz * spp + float(yb[b]) * sc * cpp * cr
			if lg[bi] - wy > lift: lift = lg[bi] - wy
			bi += 1
		if fresh: e._lg = lg   # packed arrays are values: hand the written copy back
		if lift > 0.0: y += lift
	e.y = y
	# a split child bursts out of its parent and hops to its own place on the road
	if e.em_t < e.em_d:
		e.em_t += dt
		var k4 := clampf(e.em_t / e.em_d, 0.0, 1.0) if e.fl_t > 0.0 else FoeMath.smooth(0.0, 1.0, e.em_t / e.em_d)
		e.x = lerpf(e.em_x, e.x, k4); e.z = lerpf(e.em_z, e.z, k4); e.y = lerpf(e.em_y, e.y, k4) + sin(k4 * PI) * e.em_h

## Pass 3: the hammer fling, siege attacks, the grid.
func _pass3(e: Foe, dt: float, towers: Node, cap: Node) -> void:
	# flung by the captain's hammer
	if e.fl_t > 0.0:
		e.fl_t -= dt
		var q := clampf(1.0 - e.fl_t / e.fl_d, 0.0, 1.0)
		var a := e.fl_r * TAU * q
		e.roll += a; e.pitch += a * 0.45; e.y += e._center * e.scale * (1.0 - cos(a)) * 0.9; e.stagger_t = maxf(e.stagger_t, 0.2)
		if e.fl_t <= 0.0 and cap and cap.has_method("flung_land"):
			cap.flung_land(e)
			if not e.alive: return
	# heavy rams, warlords and kites attack towers and the captain
	if (e.kite or e.boss or e.warlord or e.size == "L" or e.size == "XL" or e.size == "XXL") and towers and towers.has_method("siege_tick"):
		if e.siege_t > dt and not e.kite: e.siege_t -= dt   # (all siege_tick would do: a heavy horde asks it two hundred times a step)
		else: towers.siege_tick(e, dt)
	# grid insert
	if _gnat: return
	var cx := int((e.x - GRID_X0) / GRID_CS)
	var cz := int((e.z - GRID_Z0) / GRID_CS)
	if cx >= 0 and cz >= 0 and cx < GRID_W and cz < GRID_H:
		var ci := cz * GRID_W + cx
		var cell: Array = _cells[ci]
		var kc := _cell_n[ci]
		_cell_n[ci] = kc + 1
		if kc == 0:
			_used[_used_n] = ci; _used_n += 1
		if kc < cell.size(): cell[kc] = e
		else: cell.append(e)

## The per-def values the step reads every time, kept on the foe (a Dictionary lookup each was a good share of the step).
func _cache_def(e: Foe) -> void:
	var d := e.def
	e._cdef = d
	e._siege = e.kite or e.boss or e.warlord or e.size == "L" or e.size == "XL" or e.size == "XXL"   # pass 3's siege_tick test (spawn-fixed)
	e._tr = traits_of(d)
	e._rad = size_rad(d)
	e._center = float(d.get("center", 0.6))
	e._crad = float(d.get("rad", 0.8))   # Crowd's capsule radius (its own default, not size_rad's)
	e._spd = float(d.speed)
	e._shell = bool(d.get("shell", false))
	e._fam = str(d.get("fam", ""))
	e._regen = bool(e._tr.get("regen", false))
	e._mech = int(e._tr.get("mechanic", 0))
	e._burst = bool(e._tr.get("burst", false))
	e._hopper = bool(e._tr.get("hopper", false))
	e._charger = bool(e._tr.get("charger", false))
	e._atk_style = ATK_STYLE.get(e._fam, ATK_STYLE.def)
	var U: Variant = d.get("under")
	e._under = U if U is Dictionary else null
	e._under_len = float(U.len) if U is Dictionary else 0.0

func attack_move(e: Foe) -> void:
	if e.boss or e.kite:
		return
	var m := ""
	if e.train: m = "ram"
	elif WHEEL_MOBS.has(e.def.get("model", "")): m = "grind"
	else:
		var L: Array = ATK_MOVES.get(e.def.get("fam", ""), ATK_MOVES.def)
		m = L[randi() % L.size()]
		if m == e.atk_m: m = L[(L.find(m) + 1) % L.size()]
	if m == "whirl" and (e.size == "XL" or e.size == "XXL"): m = "gore"
	e.atk_m = m; e.atk_t = 0.0; e.atk_dir = -1.0 if randf() < 0.5 else 1.0

# ---------------------------------------------------------------------------------------------------------------- damage
## dtype: pierce | blast | magic | melee | fire | true. Returns the damage dealt.
## (KsShots.land is this for a tower's blow on a common foe: edit the two together)
var _hurt: Object = null   # that KsShots, set by Combat.look
func damage(e: Foe, amt: float, dtype: String, src: Variant = null, opts: Dictionary = {}) -> float:
	if KsNet.co: KsNet.co.on_damage(e, amt, dtype, src, opts)
	if _hurt != null and src is Tower:
		var done: Variant = _hurt.hurt(e, amt, dtype, src, opts)
		if done != null: return done
	if not e.alive or not (amt > 0.0):
		return 0.0
	var d := e.def
	var tr := traits_of(d)
	var dot: bool = opts.get("dot", false)
	var m := e.dmg_taken_mul * (1.0 + e.mark_amt) * ((1.0 + minf(0.6, e.bleed_hemo * e.bleed_n)) if e.bleed_hemo else 1.0)
	var castle_mul := _castle_src_mul(e, src)
	m *= castle_mul
	if tr.get("warded", false) and (dtype == "magic" or dtype == "fire"):
		m *= 3.0 if opts.get("exorcise", false) else 0.35
	if tr.get("mantlet", false) and opts.has("dir") and dtype != "magic" and dtype != "true" and dtype != "fire":
		var dir: Vector3 = opts.dir
		if dir.x * sin(e.yaw) + dir.z * cos(e.yaw) < -0.35: m *= 0.25
	if float(opts.get("crit", 0.0)) > 0.0: m *= float(opts.crit)   # V6.2 tested truthiness: a 0 crit means none
	# shell-backs: tucked in, blows glance off; out, the blow lands and the head snaps back in
	if d.get("shell", false) and dtype != "true":
		if e.tuck_t > 0.0: m *= SHELL.k
		elif not (e.tuck_cd > 0.0) and not dot:
			e.tuck_t = SHELL.t; e.tuck_cd = SHELL.t + SHELL.cd
			if e.size != "S" or randf() < 0.25: _sfx("shellClank", e)
	var a := amt * m
	if e.boss:
		var B := FoeMath.sys("Bosses")
		if B and B.has_method("modify_damage"): a = B.modify_damage(e, a, dtype, src)
	# a boss fight is a FIGHT: bosses, warlords and brutes lose life at a set pace at most
	if e.boss or e.warlord or e.brute:
		var T: float = BOSS_MIN_T.brute if e.brute else BOSS_MIN_T.boss
		var tot := e.max_hp + e.plate_max
		if e.cap_pool == -1.0:
			e.cap_pool = tot * 0.06; e.cap_at = e.age
		e.cap_pool = minf(tot * 0.12, e.cap_pool + maxf(0.0, e.age - e.cap_at) * tot / T); e.cap_at = e.age
		if a > e.cap_pool: a = maxf(0.0, e.cap_pool)
		e.cap_pool -= a
	elif e.id == GOLD and Game.gold_ram.e == e:   # so does the golden ram, and towers left to themselves hardly scratch it
		var R: RefCounted = Game.gold_ram; a *= R.share(src)
		e.cap_pool = e.max_hp * R.POOL if e.cap_pool == -1.0 else minf(e.max_hp * R.POOL, e.cap_pool + maxf(0.0, e.age - e.cap_at) * e.max_hp / R.MIN_T); e.cap_at = e.age
		a = clampf(a, 0.0, maxf(0.0, e.cap_pool)); e.cap_pool -= a
	var dealt := 0.0
	# plates absorb first
	if e.plates > 0.0 and dtype != "true":
		var pm := 0.3 if dtype == "pierce" else (1.25 if (dtype == "blast" or dtype == "melee") else 1.0)
		if float(opts.get("shred", 0.0)) > 0.0: pm *= float(opts.shred)   # V6.2 tested truthiness: a 0 / missing shred means none (a 0 here made plates take no tower damage at all)
		var pa := a * pm
		if pa >= e.plates:
			dealt += e.plates; a = (pa - e.plates) / pm; e.plates = 0.0
			break_plates(e, src)
		else:
			e.plates -= pa; dealt += pa; a = 0.0
			var f := e.plates / e.plate_max
			var want := 7 if f < 0.25 else (3 if f < 0.5 else (1 if f < 0.75 else 0))
			if want != (e.hide & 7):
				e.hide = (e.hide & 8) | want
				_fx("plate_chip", [e])
	if a > 0.0:
		var before := e.hp
		e.hp -= a
		dealt += minf(a, before)
	if dealt > 0.0: e.hurt_t = e.age
	if not dot:
		e.flash = minf(1.0, e.flash + 0.7); e.last_hit_t = e.age
		if dealt > 0.0:
			e.recoil = minf(1.0, e.recoil + 0.25 + dealt / maxf(1.0, e.max_hp) * 2.0)
			_fx("impact", [e, dtype, dealt, opts.get("fx_dir", opts.get("dir")), src, opts])
	else:
		e.last_hit_t = e.age
	if e.doom_t > 0.0 and not opts.get("doom", false): e.doom_acc += dealt
	if src != null:
		e.last_src = src
		if src is Object and src.has_method("credit"): src.credit(dealt, e, dot)
	e.die_type = dtype
	if e.hp <= 0.0: kill(e, src, opts)
	return dealt

func _castle_src_mul(e: Foe, src: Variant) -> float:
	if src == null: return 1.0
	var b := FoeMath.sys("Battle")
	var c: Object = b.castle() if b else null
	if c == null or c.get("src") == null or typeof(src) != typeof(c.src) or src != c.src: return 1.0
	return c.auto_mul(e) if c.has_method("auto_mul") else 1.0

func break_plates(e: Foe, _src: Variant) -> void:
	e.hide = 15
	_fx("plate_break", [e])
	_sfx("plateBreak", e)

func kill(e: Foe, src: Variant = null, opts: Dictionary = {}) -> void:
	if not e.alive:
		return
	if KsNet.co and KsNet.co.hold_kill(e, src): return
	e.alive = false
	var d := e.def
	if not quiet:
		var fxn := FoeMath.sys("FX")
		if fxn and fxn.has_method("ram_death"): fxn.ram_death(e, src, opts)
	var b := FoeMath.sys("Battle")
	if b: b.on_kill(e, src)
	if src is Object and src.has_method("on_kill"): src.on_kill(e)
	# bleeding blooms (Combat); a doomed foe passes its doom to the nearest one
	if e.bleed_n > 0 and e.bleed_src is Object and e.bleed_src.get("st") is Dictionary and e.bleed_src.st.get("bloom"):
		var cb := FoeMath.sys("Combat")
		if cb and cb.has_method("bloom"): cb.bloom(e, e.bleed_src)
	if e.doom_t > 0.0 and e.doom_src != null:
		var nx: Array = nearest_n(e.x, e.z, 8.0, 1, {e: true}, true)
		if nx.size() and not (nx[0].doom_t > 0.0):
			var t: Foe = nx[0]
			t.doom_t = maxf(1.5, e.doom_t); t.doom_acc = e.doom_acc * 0.5; t.doom_frac = e.doom_frac; t.doom_src = e.doom_src
		e.doom_t = 0.0
	if d.get("split") is Array and not opts.get("no_split", false):
		# batch 47: a great foe sinks to its knees and falls first; what is inside spills out when it breaks open (Frac.owed: the wave waits)
		var fr := FoeMath.sys("Frac"); var bt := FoeMath.sys("Battle")
		var G = fr.fall(e) if fr and fr.on and bt and bt.active else null
		if G == null:
			# many split in one step (a chain of blasts): the later ones break open over the next few steps
			_kids_n += 1
			if _kids_n > 2 and KsU.spread and bt and bt.active and str(bt.get("state")) == "wave":
				_spill_q.append({"t": sim_t + 0.016 * ceilf((_kids_n - 2) / 3.0), "S": e, "d": d})
			else: spill_kids(e, d)
		else:
			var L: Dictionary = fr.lie(e)
			var S := Foe.new(); S.def = e.def; S.id = e.id; S.x = L.x; S.y = e.y; S.z = L.z; S.path = e.path; S.s = e.s; S.lane = e.lane
			S.hp_mul = e.hp_mul; S.spd_mul = e.spd_mul; S.scale = e.scale
			S.in_hole = e.in_hole; S.past_outer = e.past_outer; S.hole_k = e.hole_k
			_spill_q.append({"t": sim_t + float(G[1]), "S": S, "d": d}); fr.owed = _spill_q.size(); fr.owed_t = 0.0
	Bus.emit("foeDeath", e, src)

## giants lying in pieces with foes inside: they spill when the fall is done (sim time, V6.2 setTimeoutGame)
var _spill_q: Array = []
var _kids_n := 0            # splits this step
func _spill_step() -> void:
	var bt := FoeMath.sys("Battle"); var fr := FoeMath.sys("Frac")
	var i := _spill_q.size() - 1
	while i >= 0:
		var q: Dictionary = _spill_q[i]
		if sim_t >= q.t:
			_spill_q.remove_at(i)
			if bt and bt.active and str(bt.get("state")) == "wave": spill_kids(q.S, q.d)
		i -= 1
	if fr: fr.owed = _spill_q.size()

## The engines packed inside one that split open (they burst out of its body: SPLIT_POP).
func spill_kids(e: Foe, d: Dictionary) -> void:
	var cy := e.y + float(d.get("center", 0.6)) * e.scale   # batch 39: it cracks open
	_fx("sparks", [e.x, cy, e.z, 14, 6, [3.4, 2.4, 1.2], 0.45, 0.08]); _fx("smoke", [e.x, cy, e.z, 6, 1.4, [0.7, 0.68, 0.64], 0.5, 1.6, 1.2])
	_fx("glow", [e.x, cy, e.z, 2.5 + float(d.get("rad", 1.0)), [3, 2.2, 1], 0.2])
	var total := 0
	for sp in d.split: total += int(sp[1])
	var b := FoeMath.sys("Battle")
	var win: Dictionary = {}
	if b and b.active:
		win = FoeWaves.size_win(b.map_idx, maxi(1, b.wave))
	var rad := size_rad(d)
	var k := 0
	for sp in d.split:
		var cid: String = sp[0]
		var cd: Dictionary = defs.get(cid, {})
		var cs := 1.0
		if not win.is_empty() and not cd.is_empty():
			cs = minf(1.6, 1.0 + 0.25 * maxf(0.0, win.lo - FoeWaves.sz_i(cd)))
		for i in int(sp[1]):
			var off := (k - (total - 1) / 2.0) * maxf(0.5, rad * 0.5)
			var c := spawn(cid, e.path, e.s + off, clampf(e.lane + (randf() - 0.5) * 1.8, -PATH_HW, PATH_HW),
				{"hp_mul": e.hp_mul, "spd_mul": e.spd_mul, "grown": true, "scale": cs if cs > 1.0 else 0.0})
			if c:
				c.em_x = e.x + (randf() - 0.5) * rad * 0.4; c.em_z = e.z + (randf() - 0.5) * rad * 0.4
				c.em_y = e.y + float(d.get("center", 0.6)) * e.scale * 0.7
				c.x = c.em_x; c.y = c.em_y; c.z = c.em_z   # there from its first step (it stood on the road for one, then skipped back)
				c.em_t = -0.04 * k; c.em_d = SPLIT_POP.t + 0.04 * k; c.em_h = SPLIT_POP.h * maxf(0.6, rad); c.spawn_t = SPLIT_POP.s0
				c.slow_t = e.slow_t * 0.5; c.slow_mul = e.slow_mul; c.reveal_t = e.reveal_t
				c.wave_idx = e.wave_idx
				c.in_hole = e.in_hole; c.past_outer = e.past_outer; c.hole_k = e.hole_k   # split open inside a breach, they go on from there (they hopped back out through the wall)
				if e.unwind > 0.0: c.unwind = e.unwind * 0.5
			k += 1

func leak(e: Foe) -> void:
	e.alive = false
	var b := FoeMath.sys("Battle")
	if b: b.on_leak(e)

# ---------------------------------------------------------------------------------------------------------------- queries
## Calls fn(e) for every live foe within r (+ half its radius) of (x, z).
func for_radius(x: float, z: float, r: float, fn: Callable) -> void:
	for e in in_radius(x, z, r):
		fn.call(e)

## The live foes within r (+ half their radius) of (x, z), as an Array (no callable overhead).
func in_radius(x: float, z: float, r: float) -> Array:
	if _gnat: return _nat.in_radius(x, z, r)
	var out: Array = []
	var ca := maxi(0, int((x - r - GRID_X0) / GRID_CS))
	var cb := mini(GRID_W - 1, int((x + r - GRID_X0) / GRID_CS))
	var ra := maxi(0, int((z - r - GRID_Z0) / GRID_CS))
	var rb := mini(GRID_H - 1, int((z + r - GRID_Z0) / GRID_CS))
	for cz in range(ra, rb + 1):
		for cx in range(ca, cb + 1):
			var ci := cz * GRID_W + cx
			var cell: Array = _cells[ci]
			for i in _cell_n[ci]:
				var e: Foe = cell[i]
				if not e.alive: continue
				var dx := e.x - x
				var dz := e.z - z
				var rr := r + size_rad(e.def) * 0.5
				if dx * dx + dz * dz <= rr * rr: out.append(e)
	return out

## Target selection. mode: first | last | strong | close. opts: detect, ground, exclude (Dictionary/Array), min_r, inner, aim.
func find(x: float, z: float, rng: float, mode: String = "first", opts: Dictionary = {}) -> Foe:
	if _gnat:
		var hit: Foe = _nat.find(x, z, rng, mode, opts)
		if hit == null or hit.id != GOLD: return hit
		var o := opts.duplicate(); var ex: Dictionary = o.exclude.duplicate() if o.get("exclude") is Dictionary else {}
		ex[hit] = true; o.exclude = ex   # (no tower turns from the others for the golden ram, not even one that sees veiled foes)
		return _nat.find(x, z, rng, mode, o)
	var best: Foe = null
	var bv := -INF
	var detect: bool = opts.get("detect", false)
	var ground_only: bool = opts.get("ground", false)
	var exclude: Variant = opts.get("exclude")
	var min_r: float = opts.get("min_r", 0.0)
	var inner: bool = opts.get("inner", false)
	var aim: Object = opts.get("aim")
	if aim and not aim.has_method("can_aim"): aim = null
	for e: Foe in in_radius(x, z, rng):
		if e.untargetable or e.id == GOLD or (not detect and e.smoke and e.reveal_t <= 0.0): continue
		if inner and not at_castle(e): continue
		if ground_only and e.kite: continue
		if exclude != null and exclude.has(e): continue
		if min_r > 0.0 and (e.x - x) ** 2 + (e.z - z) ** 2 < min_r * min_r: continue
		var val := 0.0
		match mode:
			"first": val = -(e.path.L - e.s)
			"last": val = e.path.L - e.s
			"strong": val = e.hp + e.plates + (1e12 if e.boss else 0.0) + float(e.def.get("totalHp", e.def.hp)) * 0.001
			_: val = -((e.x - x) ** 2 + (e.z - z) ** 2)
		if val > bv and (aim == null or aim.can_aim(e)):   # the aim is the dear part: only asked of a foe that would win
			bv = val; best = e
	return best

## the foe nearest to where he points from a tower's seat or the keep: here the golden ram counts, veiled or not
func find_his(x: float, z: float, r: float, detect: bool) -> Foe:
	var best := find(x, z, r, "close", {"detect": detect})
	var G := FoeMath.sys("Game"); var R: Variant = G.get("gold_ram") if G else null; var g: Foe = R.e if R else null
	if g == null or not g.alive: return best
	var d := Vector2(g.x - x, g.z - z).length()
	return g if d < r + 1.0 and (best == null or d < Vector2(best.x - x, best.z - z).length()) else best

## The k foes find("first", ground, exclude) would give one after another, each left out of the next search (a squad's targets).
func firsts(x: float, z: float, r: float, k: int, detect: bool, exclude: Dictionary) -> Array:
	if _gnat:
		var got: Array = _nat.firsts(x, z, r, k, detect, exclude)
		return got.filter(func(e): return e.id != GOLD) if detect else got
	var ex := exclude.duplicate(); var out: Array = []; var o := {"detect": detect, "ground": true, "exclude": ex}
	while out.size() < k:
		var e := find(x, z, r, "first", o)
		if e == null: break
		out.append(e); ex[e] = true
	return out

## Nearest n foes (for chains).
func nearest_n(x: float, z: float, r: float, n: int, exclude: Variant = null, detect := false) -> Array:
	if _gnat and (exclude == null or exclude is Dictionary or exclude is Array): return _nat.nearest_n(x, z, r, n, exclude, detect)
	var arr: Array = []
	for e: Foe in in_radius(x, z, r):
		if exclude != null and exclude.has(e): continue
		if not detect and e.smoke and e.reveal_t <= 0.0: continue
		if e.untargetable: continue
		arr.append([(e.x - x) ** 2 + (e.z - z) ** 2, e])
	arr.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	for i in mini(n, arr.size()): out.append(arr[i][1])
	return out

## World position of a foe's weak point (the wind-up key).
func key_world(e: Foe) -> Vector3:
	var k: Array = e.def.get("keyPos", [0, 1, 0])
	var cy := cos(e.yaw) * e.scale
	var sy := sin(e.yaw) * e.scale
	return Vector3(e.x + k[0] * cy + k[2] * sy, e.y + k[1] * e.scale, e.z - k[0] * sy + k[2] * cy)

## The foe's head (x, y, z, radius) for his headshots (V6.2 Combat.headPos), measured from its model; null on a great boss
func head_pos(e: Foe) -> Variant:
	var B: Variant = FoeMath.sys("Combat").body(e)
	if B == null or B.size() < 10 or e.boss: return null
	var k := e.scale; var cy := cos(e.yaw); var sy := sin(e.yaw)
	return Vector4(e.x + (sy * B[8] + cy * B[6]) * k, e.y + B[7] * k, e.z + (cy * B[8] - sy * B[6]) * k, B[9] * k)

## Model height (bounding box top) of a kind, for titans (V6.2 mobHeight).
func mob_height(d: Dictionary) -> float:
	var id: String = d.id
	if not _heights.has(id):
		var K := _kind(id)
		_heights[id] = Bosses.top_of(id) if d.get("boss", false) else maxf(0.3, K.top) if K else maxf(0.3, float(d.get("center", 0.6)) * 2.2)
	return _heights[id]

# ---------------------------------------------------------------------------------------------------------------- rendering
## the foes' iron (tools/models/detail_tex.py), for any material that uses ks_mob
static func setup_mat(m: ShaderMaterial) -> void:
	m.set_shader_parameter("detail_tex", load("res://assets/fx/mob_detail.png"))

func _kind(id: String) -> Dictionary:
	if _kinds.has(id):
		return _kinds[id]
	var d: Dictionary = defs.get(id, {})
	if d.get("boss", false) and Bosses.has_method("render"):   # Bosses draws them, part by part: making their 100k triangles one mesh here took a whole frame
		_kinds[id] = {}
		return {}
	var cat := "bosses" if d.get("boss", false) else "enemies"
	var mesh := _load_mesh(cat, d.get("as", id))
	if mesh == null:
		_kinds[id] = {}
		return {}
	var H := KsHordeMesh.new(root3d, id, mesh, _gold_mat() if id == GOLD else _mat)
	var K := {"H": H, "top": H.top}
	H.casts = _casts(d)
	_kinds[id] = K
	return K

var _gmat: ShaderMaterial
func _gold_mat() -> ShaderMaterial:
	if _gmat == null:
		_gmat = _mat.duplicate(); _gmat.set_shader_parameter("gold", 1.0); _gmat.set_shader_parameter("menace", 0.0)
	return _gmat

## Does this kind cast a shadow at the current quality? (V6.2 `casters`: all, only big foes on Low, no foes on Lite; never the smallest)
func _casts(d: Dictionary) -> bool:
	var sz: String = d.get("size", "M")
	return sz != "XS" and (_casters == "all" or (_casters == "big" and sz in ["L", "XL", "XXL"]))

## Quality tier changed (Bus "perfTier"): shadow casters and the light meshes of the lowest ones (V6.2 casters).
func _on_tier(_key: Variant, q: Dictionary) -> void:
	_casters = str(q.get("casters", "all"))
	KsHordeMesh.light = str(_key) in ["lite", "low"]   # HD models: their lighter mesh even up close
	for k in _kinds:
		if not _kinds[k].is_empty(): _kinds[k].H.set_near(); _kinds[k].H.casts = _casts(defs.get(k, {}))

## the parts of a tier that move bit by bit (Bus "perfLook"): iron detail and how far the full meshes reach (V6.2 detail / lodD)
func _on_look(L: Dictionary) -> void:
	set_detail(L.wear); lod_d = L.lodD

## One Mesh for an exported model (merges the glb's MeshInstances, baking their transforms, if there are several).
func _load_mesh(cat: String, id: String) -> Mesh:
	var ps := KsData.model(cat, id)
	if ps == null:
		return null
	var root := ps.instantiate()
	var mis := root.find_children("*", "MeshInstance3D", true, false)
	var out: Mesh = null
	if mis.size() == 1 and (mis[0] as Node3D).transform.is_equal_approx(Transform3D.IDENTITY):
		out = (mis[0] as MeshInstance3D).mesh
	elif mis.size() > 0:
		var am := ArrayMesh.new()
		for mi: MeshInstance3D in mis:
			var xf := _global_xf(mi, root)
			for si in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(si)
				var fmt: int = mi.mesh.surface_get_format(si)
				var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for i in V.size(): V[i] = xf * V[i]
				arr[Mesh.ARRAY_VERTEX] = V
				if arr[Mesh.ARRAY_NORMAL] is PackedVector3Array:
					var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
					for i in N.size(): N[i] = (xf.basis * N[i]).normalized()
					arr[Mesh.ARRAY_NORMAL] = N
				# spin pivots / axes live in model space too
				if arr[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array and (fmt & Mesh.ARRAY_FORMAT_CUSTOM0):
					var C0: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
					var C1: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM1]
					for i in range(0, C0.size(), 4):
						var p := xf * Vector3(C0[i], C0[i + 1], C0[i + 2])
						C0[i] = p.x; C0[i + 1] = p.y; C0[i + 2] = p.z
						if C1.size() > i + 2:
							var ax := xf.basis * Vector3(C1[i], C1[i + 1], C1[i + 2])
							C1[i] = ax.x; C1[i + 1] = ax.y; C1[i + 2] = ax.z
					arr[Mesh.ARRAY_CUSTOM0] = C0; arr[Mesh.ARRAY_CUSTOM1] = C1
				am.add_surface_from_arrays(mi.mesh.surface_get_primitive_type(si), arr, [], {}, fmt)
		out = am
	root.free()
	return out

func _global_xf(n: Node3D, root: Node) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p and p != root:
		if p is Node3D: t = (p as Node3D).transform * t
		p = p.get_parent()
	if root is Node3D: t = (root as Node3D).transform * t
	return t

## Writes every live foe in or near the view into its kind's lists (KsHordeMesh). Once a frame, after the camera has moved.
func render() -> void:
	for k in _kinds:
		if not _kinds[k].is_empty(): _kinds[k].H.begin()
	var bosses := FoeMath.sys("Bosses")
	var bosses_draw := bosses != null and bosses.has_method("render")
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	var V := KsHordeMesh.View.new(cam)
	var cp0 := V.cp; var fw := V.fw; var rt := V.rt; var up := V.up
	var cx := V.cx; var sx := V.sx; var cyy := V.cy; var syy := V.sy
	var cull := V.on
	var perf := FoeMath.sys("Perf")
	var lod_k: float = lod_d * (70.0 / clampf(cam.fov if cam else 70.0, 5.0, 120.0))
	if perf and perf.has_method("horde_lod"): lod_k *= perf.horde_lod()
	if native_on and native_draw and _native():   # the same loop in C++ (KsFoeStep.render)
		_nat.render(list, _kinds, V, lod_k, cam != null, bosses_draw, self)
		for k in _kinds:
			if not _kinds[k].is_empty(): _kinds[k].H.flush()
		return
	var last_id := ""
	var H: KsHordeMesh = null
	var reach := 1.0
	var tiers := 1
	var k2 := 2.0
	for e in list:
		if not e.alive or (e.boss and bosses_draw): continue
		if e.id != last_id:   # hordes come in runs of one kind: look the kind up only when it changes
			last_id = e.id
			var k0: Variant = _kinds.get(e.id)
			H = k0.H if k0 is Dictionary and not k0.is_empty() else null
			if H: reach = H.rad; tiers = H.tiers; k2 = H.k2
		if H == null: continue
		var off := 0
		var rel := Vector3(e.x, e.y, e.z) - cp0
		if cull:
			var dep := rel.dot(fw)
			var past := maxf(absf(rel.dot(rt)) * cx - dep * sx, absf(rel.dot(up)) * cyy - dep * syy) - reach * e.scale
			if past > KsHordeMesh.VIEW_PAD:
				if past > KsHordeMesh.SHADOW_PAD: continue
				off = 1
		var lod := 0
		if cam and tiers > 1:
			if e._len_sz != e.size: e._len_sz = e.size; e._len = size_len(e.size)
			var dd: float = lod_k * clampf(e._len * e.scale * 0.5, 0.6, 3.0)
			var d2 := rel.length_squared()
			var d1 := dd * (0.92 if e.lod > 0 else 1.08)
			if d2 > d1 * d1:
				lod = 1
				if tiers > 2:
					d1 = dd * k2 * (0.92 if e.lod > 1 else 1.08)
					if d2 > d1 * d1: lod = 2
			e.lod = lod
		var S := H.slots[lod * 2 + off]
		var j := S.n
		if j >= S.cap: S.grow()
		S.n = j + 1
		var buf := S.buf
		var sc := (FoeMath.out_back(e.spawn_t) if e.spawn_t < 1.0 else 1.0) * e.scale
		var yw := e.yaw + e.tw_y * 0.5 + e.atk_y
		var cy := cos(yw) * sc; var sy := sin(yw) * sc
		# rows of R = Ry(yaw) Rx(pitch) Rz(roll), scaled (V6.2's instance matrix), then origin; the colour stays white (Slot)
		var o := j * STRIDE
		var pit := e.pitch; var rol := e.roll
		if rol == 0.0 and pit == 0.0:
			buf[o] = cy; buf[o + 1] = 0.0; buf[o + 2] = sy
			buf[o + 4] = 0.0; buf[o + 5] = sc; buf[o + 6] = 0.0
			buf[o + 8] = -sy; buf[o + 9] = 0.0; buf[o + 10] = cy
		else:
			var cp := cos(pit); var sp := sin(pit)
			var cr := cos(rol); var sr := sin(rol)
			var ysp := sy * sp; var csp := cy * sp
			buf[o] = cy * cr + ysp * sr; buf[o + 1] = ysp * cr - cy * sr; buf[o + 2] = sy * cp
			buf[o + 4] = cp * sr * sc; buf[o + 5] = cp * cr * sc; buf[o + 6] = -sp * sc
			buf[o + 8] = csp * sr - sy * cr; buf[o + 9] = sy * sr + csp * cr; buf[o + 10] = cy * cp
		buf[o + 3] = e.x; buf[o + 7] = e.y; buf[o + 11] = e.z
		buf[o + 16] = e.dist
		var fx := 0
		if e.flash > 0.0: fx = int(round(minf(e.flash, 1.0) * 15.0))
		if e.burn_t > 0.0: fx |= 16
		if e.slow_mul < 1.0 or e.stun_t > 0.0 or e.unwind > 0.2: fx |= 32
		if e.mark_amt > 0.0: fx |= 15 << 6
		elif e.charm_t > 0.0: fx |= 9 << 6
		if e.warlord or e.brute or e.heart_boss or e.boss: fx |= 1024
		buf[o + 17] = floorf(fmod(e.phase, 10.0) * 64.0) + 1024.0 * fx
		buf[o + 18] = float(e.hide) + (minf(0.98, e.tuck) if e.tuck > 0.01 else 0.0)
		buf[o + 19] = (e.bend + e.tw_y * 1.6) * e.bend_k
	for k in _kinds:
		if not _kinds[k].is_empty(): _kinds[k].H.flush()

# ---------------------------------------------------------------------------------------------------------------- hooks
var quiet := false   # tests/native_test.gd: no FX / sounds (their throttles and RNG use would differ between two runs of a step)
func _fx(what: String, args: Array) -> void:
	if quiet: return
	var fx := FoeMath.sys("FX")
	if fx and fx.has_method(what): fx.callv(what, args)

func _sfx(name: String, e: Foe) -> void:
	if quiet: return
	var s := FoeMath.sys("Sfx")
	if s and s.has_method("play"):
		s.play(name, {"x": e.x, "z": e.z, "size": e.size, "fam": e.def.get("fam", "")})
