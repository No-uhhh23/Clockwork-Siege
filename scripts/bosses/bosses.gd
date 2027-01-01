extends Node
## Autoload `Bosses`: V6.2 section 21 BOSSES (game.js 30336-31217) ported with V6.2's names in snake_case and every tuning number.
##   * the four siege engines (kikkosha shell + brood, mannendokei bell / haste / rewind, kunikuzushi province gun + smoke,
##     tekkosen phases / bombs / escorts / fire), batch 8 THE SEAL (only the captain's own blows break it), batch 52 BOSS_MENACE
##     (trampling, the shockwave at its feet, rage), batch 25 KAGEBOSHI the Long Shadow (mallet swings, red rings, wall blows),
##     batch 41 THE GIANTS' FIGHT (one state machine for ten giants: slam2 / sweep / stomp / cleave / roll / breath / bolt /
##     feathers / venom / throw, with their shots and venom pools), and the boss bodies with animated part pivots.
## Hooks Enemies already calls: on_spawn(e), update_boss(e, dt), modify_damage(e, a, dtype, src), clear(), render().
## Each boss is drawn here (Enemies skips bosses once render() exists): the body as a one-instance MultiMesh on Enemies' foe
## material (menace, status rims, the boss flag) and the part pivots from the model's sidecar (assets/models/bosses/<id>.json).
## Neighbours are optional (FoeMath.sys / KsU): Towers, Captain, Castle (via Battle.castle()), Combat, Cam, Sfx, Hud, FX, Frac, Game.
## FX calls use V6.2's FX names (ring, glow, smoke, steam, sparks, explosion, beam, muzzle, tracer, fire, bolt, crackle, streak,
## disc, chunks...). Until an FX autoload offers `ring`, the red telegraphs are drawn by BossMarks so blows can always be dodged.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Foe := preload("res://scripts/enemies/foe.gd")
@warning_ignore("shadowed_global_identifier") const FoeMath := preload("res://scripts/enemies/foe_math.gd")
const Shots := preload("res://scripts/bosses/boss_shots.gd")

const SEAL_NEED := {"kikkosha": 3, "mannendokei": 4, "kunikuzushi": 5, "tekkosen": 6, "kagebo": 5,
	"gasha": 5, "daidara": 5, "nio": 5, "raijin": 5, "kagutsu": 5, "karasu": 5, "ushioni": 5, "mukuro": 5, "ozaru": 5, "wanyudo": 5}
const GIANT_RED := [3.6, 0.5, 0.25]
const BOSS_MENACE := {"touch": 0.16, "touchR": 0.85, "push": 12.0, "near": 4.5, "r": 1.1, "pad": 3.4, "wind": 0.8, "cd": [2.4, 3.4], "dmg": 0.4,
	"foot": 0.14, "footR": 2.3, "rage": 0.5, "rageSpd": 1.3, "rageK": 0.7, "wall": 0.065, "wallRage": 1.25, "outer": 0.2, "spd": 1.2, "hush": 16.0}
const KAGE_ARM := {"elbow": [0.0, -5.4, 0.3], "mallet": [0.0, -6.15, 0.12], "reach": 11.4}
const WAN_R := 8.2
const ENGINE_KIDS := ["ne", "ushi", "tora", "usagi", "tatsu", "hebi", "uma", "hitsuji", "saru", "tori", "inu", "inoshishi"]
const ENGINE_KID_MAP := {"ushi": "hitsuji", "tatsu": "kirin", "hebi": "hebi", "usagi": "usagi"}

var inst: Dictionary = {}        # uid -> {e, uid, id, root, mm, buf, parts, x, y, z, col}
var g_shots: Array = []
var g_pools: Array = []
var falls: Array = []            # bodies toppling (until a Frac autoload takes them)
var marks: BossMarks
var cap_hit := false
var manual := false              # tests call g_tick(dt) / render() themselves
var root3d: Node3D
var _timers: Array = []          # V6.2 setTimeoutGame: [t_left, Callable], ticked on sim time
var _meta: Dictionary = {}       # id -> sidecar parts
var shot_mesh: Dictionary = {}   # kind -> Mesh (boss_shots.gd)
var _body: Dictionary = {}       # id -> body Mesh

func _ready() -> void:
	root3d = Node3D.new(); root3d.name = "Bosses"
	add_child(root3d)
	marks = BossMarks.new(); marks.name = "Marks"
	root3d.add_child(marks)

## Move the bosses under a battle scene (like Enemies.attach).
func attach(parent: Node) -> void:
	if root3d.get_parent(): root3d.get_parent().remove_child(root3d)
	parent.add_child(root3d)

func _physics_process(dt: float) -> void:
	if manual: return
	var B := FoeMath.sys("Battle")
	if B and B.active and not B.manual: g_tick(dt)

## Game.step_sim calls this (SIM_SYS 'Bosses' = V6.2's 'giants' entry): the shots, pools and sim-time timers.
func update(dt: float) -> void: g_tick(dt)

func _process(dt: float) -> void:
	if inst.size() or falls.size(): render()
	if falls.size(): _fall_step(dt)
	if g_shots.size(): _draw_shots()
	marks.step(dt)

# ------------------------------------------------------------------------------------------------------------------ helpers
func _E() -> Node: return FoeMath.sys("Enemies")
func _C() -> Node: return FoeMath.sys("Captain")
func _towers() -> Array:
	var T := FoeMath.sys("Towers")
	return T.list if T else []
var film: Variant = null    # TitanFilm: the boss whose entrance is on the screen is placed and posed by it
var idle_t := 0.0           # (and its swaying goes on though the fight holds still)
func _films(e: Foe) -> bool: return film != null and film.boss == e
func _sim_t() -> float:
	var E := _E()
	return E.sim_t if E else 0.0
func _gy(x: float, z: float) -> float: return KsU.ground_y(x, z)
func _fx(m: StringName, args: Array) -> void: KsU.fx(m, args)
func _sfx(n: String, o: Dictionary = {}) -> void:
	if o.has("size") and not (o.size is String): o.size = "XXL"   # V6.2 passed a number (a giant's scale): Sfx wants a size class
	KsU.sfx(n, o)
## a line effect in V6.2's FX argument order (bolt / streak / tracer: ..., col, width, ...); without an FX autoload, Combat's line stand-in
func _line(m: StringName, a: Array, col: Array, width: float, life := 0.2, more: Array = []) -> void:
	var F := FoeMath.sys("FX")
	if F and F.has_method(m): F.callv(m, a + [col, width, life] + more)
	else: CombatLines.add(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), col, width, life)
func _shake(k: float, x: float = INF, z: float = 0.0) -> void: KsU.shake(k, x, z)
func _hyp(x: float, z: float) -> float: return sqrt(x * x + z * z)
func _sat(v: float) -> float: return clampf(v, 0.0, 1.0)
func _ease(p: float) -> float: return p * p * (3.0 - 2.0 * p)   # V6.2 gEase
var rings_drawn := 0   # telegraph rings sent to FX (or drawn as marks): bosses_test counts them
func _ring(x: float, y: float, z: float, r: float, col: Array, life := 0.5, width := 1.0) -> void:
	rings_drawn += 1
	var F := FoeMath.sys("FX")
	if F and F.has_method("ring"): F.ring(x, y, z, r, col, life, width)
	else: marks.add(x, y, z, r, col, life)
func after(t: float, fn: Callable) -> void: _timers.append([t, fn])
func _note(txt: String, col := "#ff6a4a", ms := 2400) -> void:
	var H := FoeMath.sys("Hud")
	if H and H.has_method("note") and H.get("root"): H.note(txt, col, ms)

## Captain helpers: is he on foot and in the fight (not in a tower, the keep, a leap or the village)?
func _cap() -> Object:
	var C := _C()
	return C if C and C.has_method("alive") and C.alive() else null
func _cap_on_foot(C: Object, no_leap := false) -> bool:
	if C == null: return false
	var m: String = C.mode
	if m == "tower" or m == "keep" or (no_leap and m == "leap"): return false
	if C.has_method("in_village") and C.in_village(): return false
	return true
func _cap_hurt(C: Object, amt: float, src: Variant) -> void:
	if C.has_method("hurt"): C.hurt(amt, src)

func _castle() -> Variant:
	var B := FoeMath.sys("Battle")
	return B.castle() if B and B.has_method("castle") else null

func _batter(e: Foe, k: float, n: int) -> void:
	var c: Variant = _castle()
	if c == null or not c.has_method("batter"): return
	KsU.s(e, &"bat_k", k)   # V6.2 e.batK: Castle.batter scales a boss blow by it
	for i in n:
		if not e.alive: break
		c.batter(e)
	KsU.s(e, &"bat_k", 1.0)

func _spawn(id: String, e: Foe, s: float, lane: float, hp_k: float) -> Foe:
	var E := _E()
	if E == null or not E.defs.has(id) or (KsNet.co and KsNet.co.in_it): return null   # (a co-op guest: the host sends the young)
	return E.spawn(id, e.path, maxf(0.0, s), lane, {"hp_mul": e.hp_mul * hp_k, "spd_mul": 1.0, "grown": true, "lk": e.lk})

func _tower_hit(t: Object, frac: float, jam: float, jam_poss: float) -> void:
	t.damage_tower(t.dur_max * frac)
	t.jam_t = maxf(t.jam_t, jam_poss if t.possessed else jam)

# ------------------------------------------------------------------------------------------------------------------ bodies
func _model(id: String) -> Node3D:
	var ps := KsData.model("bosses", id)
	if ps == null: return null
	if not _meta.has(id): _meta[id] = KsData.model_meta("bosses", id).get("parts", {})
	return ps.instantiate() as Node3D

## how tall its model is (scale 1)
func top_of(id: String) -> float:
	var m := _model(id); var top := 0.0
	if m == null: return 10.0
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var x := mi.transform; var p := mi.get_parent()
		while p is Node3D: x = (p as Node3D).transform * x; p = p.get_parent()
		top = maxf(top, (x * mi.mesh.get_aabb()).end.y)
	m.free()
	return top

## itself, for KsWarm to draw once and tiny: body and parts in the materials _make_inst gives them
func tiny(id: String) -> Node3D:
	var m := _model(id)
	if m == null: return null
	var g: Variant = Enemies.defs.get(id, {}).get("g")
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi.name != "body": mi.material_override = _part_mat(g is Dictionary and g.get("ownGlow", false)); continue
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true
		mm.mesh = mi.mesh; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D.IDENTITY)
		var b := MultiMeshInstance3D.new(); b.multimesh = mm; b.material_override = _part_mat(false); m.add_child(b); mi.visible = false
	return m

func clear() -> void:
	for b in inst.values(): b.root.queue_free()
	inst.clear()
	for f in falls: f.root.queue_free()
	falls.clear()
	g_clear()
	_timers.clear()
	marks.clear()
	for n in ["Spill", "HeartBoss"]:
		var s := FoeMath.sys(n)
		if s and s.has_method("clear"): s.clear()

func on_spawn(e: Foe) -> void:
	var b := _make_inst(e)
	e.boss_state = {"t": 0.0, "withdraw_t": 0.0, "withdraw_cd": 8.0, "brood_cd": 5.0, "bell_cd": 7.0, "rewound": 0, "shot_cd": 6.0, "aim_t": 0.0,
		"aim_tower": null, "smoke_cd": 10.0, "phase": 1, "bomb_cd": 5.0, "spawn_cd": 6.0, "fire_t": 0.0, "intro": 2.5,
		"seal_t": 0.0, "seal_cd": 14.0, "exposed_t": 0.0, "ring_t": 0.0, "seal_hits": 0, "seal_need": 4, "last_seal_hit": -9.0,
		"heal_left": 0.0, "rage": false, "qk": null, "q_cd": 2.0, "sw": null, "shade": false, "look": 0.0, "lean_v": 0.0, "yaw_v": 0.0,
		"hurl": null, "gun_to": null, "gun_t": 0.0, "kick": 0.0}
	if e.id == "kagebo": kage_spawn(e, b)
	elif e.def.has("g"): g_spawn(e, b)
	else: e.spd_mul *= BOSS_MENACE.spd   # batch 52: the engines come on faster
	Bus.emit("bossSpawn", e)
	var I: Variant = Hud.intro
	if I == null or not I.on(): _sfx("roar_" + String(e.id), {"x": e.x, "z": e.z})   # (else its entrance begins with its roar: TitanFilm)
	_shake(0.6)

## the turning parts wear the body's own iron (they are plain meshes, without the body's per-instance data): full menace, like the body
var _pmat := {}
func _part_mat(own: bool) -> ShaderMaterial:
	if not _pmat.has(own):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/ks_mob_big.gdshader")
		m.set_shader_parameter("menace", 1.0); m.set_shader_parameter("own_glow", own)
		load("res://scripts/enemies/enemies.gd").setup_mat(m); _pmat[own] = m
	var E := _E()
	if E and E.get("_mat"):
		var d: Variant = E._mat.get_shader_parameter("detail")
		_pmat[own].set_shader_parameter("detail", d if d != null else 1.0)
	return _pmat[own]

func _make_inst(e: Foe) -> Dictionary:
	var root := Node3D.new(); root.name = "%s_%d" % [e.id, e.uid]
	root.rotation_order = EULER_ORDER_YXZ
	var parts := {}
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.use_colors = true
	var model := _model(e.id)
	if model:
		var meta: Dictionary = _meta.get(e.id, {})
		var body_n := model.find_child("body", true, false)
		var holder: Node = body_n.get_parent() if body_n else model
		for c in holder.get_children():
			if c.name == "body" and c is MeshInstance3D:
				if not _body.has(e.id): _body[e.id] = (c as MeshInstance3D).mesh
			elif meta.has(String(c.name)):
				var p: Array = meta[String(c.name)]
				c.owner = null   # (it leaves its model's scene: no "owner inconsistent" warnings)
				holder.remove_child(c)
				root.add_child(c)
				(c as Node3D).position = Vector3(p[0], p[1], p[2])
				(c as Node3D).rotation_order = EULER_ORDER_XYZ   # three.js Euler 'XYZ'
				parts[String(c.name)] = c
				var pm := _part_mat(e.def.has("g") and e.def.g.get("ownGlow", false))
				for mi: MeshInstance3D in ([c] if c is MeshInstance3D else []) + c.find_children("*", "MeshInstance3D", true, false): mi.material_override = pm
		model.free()
	mm.mesh = _body.get(e.id)
	mm.instance_count = 1
	var mmi := MultiMeshInstance3D.new(); mmi.name = "body"; mmi.multimesh = mm
	var E := _E()
	if E and E.get("_mat"): mmi.material_override = _part_mat(false)   # (the body's own instance data still says who keeps his glow)
	mmi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 60, 80))
	root.add_child(mmi)
	root.position = Vector3(e.x, e.y, e.z)
	root3d.add_child(root)
	var buf := PackedFloat32Array(); buf.resize(20)
	var b := {"e": e, "uid": e.uid, "id": e.id, "root": root, "mm": mm, "buf": buf, "parts": parts, "x": e.x, "y": e.y, "z": e.z, "col": e.def.get("col", [])}
	inst[e.uid] = b
	return b

# ------------------------------------------------------------------------------------------------------- batch 8: THE SEAL
## Every ~30 s a boss raises an iron seal: towers, soldiers and the castle barely scratch it (x0.25) until the captain's own
## blade lands enough blows on it. Broken, the boss reels and is EXPOSED (x1.6 for 7 s); left alone 15 s it mends 4% of its life.
## V6.2 Bosses.capDmg: the captain's blows go through here. The Captain port calls Enemies.damage with src = Captain.src
## ({kind: "captain"}), so modify_damage also treats those melee / blast blows as his.
func cap_dmg(e: Foe, a: float, dtype: String, src: Variant, opts: Dictionary = {}) -> float:
	cap_hit = true
	var r := 0.0
	var E := _E()
	if E: r = E.damage(e, a, dtype, src, opts)
	cap_hit = false
	var H := FoeMath.sys("Hud")
	if H and H.has_method("cap_struck"): H.cap_struck(e)
	return r

func seal(e: Foe, s: Dictionary, dt: float) -> void:
	var B := FoeMath.sys("Battle")
	if B == null or not B.sword_start or B.attract or s.t < 4.0 or s.shade: return
	var cy: float = e.y + float(e.def.get("center", 3.0)) * e.scale
	if s.exposed_t > 0.0:
		s.exposed_t -= dt
		if randf() < dt * 10.0: _fx(&"sparks", [e.x, cy * 1.4 - e.y * 0.4, e.z, 3, 5, [4, 1.6, 0.6], 0.35, 0.07])
	if s.seal_t > 0.0:
		s.seal_t -= dt; s.ring_t -= dt
		if s.ring_t <= 0.0:
			s.ring_t = 0.4; _fx(&"glow", [e.x, e.y + float(e.def.get("center", 3.0)) * e.scale * 1.6, e.z, 3, [3, 2.2, 0.6], 0.3])
		if s.seal_t <= 0.0: _act(e, s, "seal_held")
		return
	s.seal_cd -= dt
	if s.seal_cd <= 0.0: _act(e, s, "seal_up")

func seal_hit(e: Foe, s: Dictionary) -> void:
	if s.t - s.last_seal_hit < 0.22: return
	s.last_seal_hit = s.t
	_fx(&"sparks", [e.x, e.y + float(e.def.get("center", 3.0)) * e.scale * 1.5, e.z, 16, 8, [4.4, 3.4, 1.4], 0.4, 0.09])
	_sfx("parry", {"x": e.x, "z": e.z, "possessed": true})
	var n: int = s.seal_hits + 1
	_act(e, s, "seal_crack" if n < s.seal_need else "seal_broken", [], n)

func _is_cap_blow(src: Variant, dtype: String) -> bool:
	return cap_hit or (KsU.g(src, &"kind") == "captain" and (dtype == "melee" or dtype == "blast"))

func modify_damage(e: Foe, a: float, dtype: String, src: Variant) -> float:
	var s: Variant = e.boss_state
	if not (s is Dictionary): return a
	if s.seal_t > 0.0:
		if _is_cap_blow(src, dtype):
			seal_hit(e, s); return a * 0.6
		return a * 0.25
	if s.exposed_t > 0.0: a *= 1.6
	if e.id == "kikkosha" and s.withdraw_t > 0.0: return a * 0.12
	if e.id == "tekkosen" and s.phase == 3: return a * 1.25
	return a

# ------------------------------------------------------------------------------------------------------- per-step update
## V6.2 Bosses.update(e, dt), called by Enemies.update for every live boss.
func update_boss(e: Foe, dt: float) -> void:
	var s: Variant = e.boss_state
	if not (s is Dictionary): return
	s.t += dt
	seal(e, s, dt)
	var hpf := e.hp / maxf(1.0, e.max_hp)
	menace(e, s, dt)
	hurl_step(e, s, dt)
	if e.def.has("g"): g_update(e, s, dt)
	match e.id:
		"kagebo": kage_update(e, s, dt)
		"kikkosha": _kikkosha(e, s, dt, hpf)
		"mannendokei": _mannendokei(e, s, dt, hpf)
		"kunikuzushi": _kunikuzushi(e, s, dt)
		"tekkosen": _tekkosen(e, s, dt, hpf)

func _kikkosha(e: Foe, s: Dictionary, dt: float, hpf: float) -> void:
	if s.withdraw_t > 0.0:
		s.withdraw_t -= dt; e.stun_t = maxf(e.stun_t, 0.05)
		if s.withdraw_t <= 0.0: _fx(&"steam", [e.x, e.y + 3, e.z, 3])
		return
	s.withdraw_cd -= dt
	if s.withdraw_cd <= 0.0: _act(e, s, "withdraw")
	s.brood_cd -= dt
	if s.brood_cd <= 0.0: _act(e, s, "brood", [], 1 if hpf < 0.5 else 0)

func _mannendokei(e: Foe, s: Dictionary, dt: float, hpf: float) -> void:
	s.bell_cd -= dt
	if s.bell_cd <= 0.0: _act(e, s, "bell", _towers().filter(func(t): return t.form and _hyp(t.x - e.x, t.z - e.z) < 22.0))
	var E := _E()
	if E: E.for_radius(e.x, e.z, 10.0, func(o): if o != e: o.haste_t = 0.3)   # haste aura
	if s.rewound < 3 and hpf < [0.75, 0.5, 0.25][s.rewound]: _act(e, s, "rewind", [], s.rewound + 1)
	if s.heal_left > 0.0:
		var h := minf(s.heal_left, e.max_hp * 0.03 * dt)
		e.hp = minf(e.max_hp, e.hp + h); s.heal_left -= h

func _kunikuzushi(e: Foe, s: Dictionary, dt: float) -> void:
	if s.aim_t > 0.0:
		s.aim_t -= dt
		var t: Variant = s.aim_tower
		if t and t.form:
			var F := get_node_or_null("/root/FX")
			if F: F.beams.hold(e.get_instance_id() * 8, muzzles(e)[0], Vector3(t.x, t.y + 3, t.z), [[0.06, [5, 0.4, 0.2]]], [3.2, 0.3, 0.15], 0.2, {"ttl": maxf(0.05, dt * 1.7)})
			if s.aim_t <= 0.0: province_shot(e, t)
	else:
		s.shot_cd -= dt
		if s.shot_cd <= 0.0:
			var best: Variant = null; var bd := 1e9
			for t in _towers():
				if not t.form: continue
				var d := _hyp(t.x - e.x, t.z - e.z)
				var score: float = d - t.level * 3.0 - (6.0 if t.possessed else 0.0)
				if d < 38.0 and score < bd: bd = score; best = t
			s.shot_cd = 1.0
			if best: _act(e, s, "aim", [best])
	s.smoke_cd -= dt
	if s.smoke_cd <= 0.0: _act(e, s, "smoke")

func _tekkosen(e: Foe, s: Dictionary, dt: float, hpf: float) -> void:
	var ph := 1 if hpf > 0.66 else (2 if hpf > 0.33 else 3)
	if ph != s.phase: _act(e, s, "phase", [], ph)
	s.bomb_cd -= dt
	if s.bomb_cd <= 0.0:
		var targets := _towers().filter(func(t): return t.form and _hyp(t.x - e.x, t.z - e.z) < 32.0)
		var at := []
		for i in mini(targets.size(), ph): at.append(targets[randi() % targets.size()])
		_act(e, s, "bombs", at, ph)
	if ph >= 2:
		s.spawn_cd -= dt
		if s.spawn_cd <= 0.0: _act(e, s, "wing", [], ph)
	if ph == 3:
		s.fire_t -= dt
		if s.fire_t <= 0.0:
			s.fire_t = 0.4
			var cb := FoeMath.sys("Combat")
			if cb and cb.has_method("zone"): cb.zone({"kind": "fire", "x": e.x, "z": e.z, "r": 3.0, "dur": 4.0, "dps": 0.0, "src": null})
			_fx(&"fire", [e.x, e.y + 5, e.z, 4, 1.5, 0.8])

## an engine's move or a seal's turn falls due. Two players: the host's copy decides and tells the friend's (KsCoop.boss_act)
func _act(e: Foe, s: Dictionary, what: String, at: Array = [], n := 0) -> void:
	if KsNet.co and KsNet.co.boss_act(e, what, at, n): return
	act(e, s, what, at, n)

## the move itself, the same on both copies. at: the towers it goes for
func act(e: Foe, s: Dictionary, what: String, at: Array, n: int) -> void:
	match what:
		"seal_up":
			s.seal_t = 15.0; s.seal_hits = 0; s.seal_need = SEAL_NEED.get(e.id, 4)
			_ring(e.x, e.y + 0.3, e.z, 10, [3.6, 2.7, 0.8], 0.7, 1.6)
			_sfx("shellClank", {"x": e.x, "z": e.z})
			Bus.emit("bossSeal", e, "up")
		"seal_held":
			s.seal_t = 0.0
			e.hp = minf(e.max_hp, e.hp + e.max_hp * 0.04); s.seal_cd = 26.0
			_ring(e.x, e.y + 0.3, e.z, 9, [0.8, 3, 1.4], 0.8, 1.4)
			Bus.emit("bossSeal", e, "held")
		"seal_crack": s.seal_hits = n; Bus.emit("bossSeal", e, "crack")
		"seal_broken":
			s.seal_hits = n; s.seal_t = 0.0; s.exposed_t = 7.0; s.seal_cd = 30.0
			e.stun_t = maxf(e.stun_t, 2.5)
			var c: float = float(e.def.get("center", 3.0)) * e.scale
			_ring(e.x, e.y + 0.3, e.z, 12, [4.4, 3.2, 1.2], 0.6, 2)
			_fx(&"glow", [e.x, e.y + c * 1.6, e.z, 8, [4.4, 3, 1.2], 0.5])
			_sfx("bossBell", {"x": e.x, "z": e.z}); _sfx("plateBreak", {"x": e.x, "z": e.z, "possessed": true})
			KsU.call_sys("Game", &"slow_mo", [0.3, 0.45]); _shake(0.5)
			Bus.emit("bossSeal", e, "broken")
		"withdraw":
			s.withdraw_cd = 9.0; s.withdraw_t = 3.5
			Bus.emit("bossAct", e, "withdraw"); _sfx("shellClank", {"x": e.x, "z": e.z})
			_ring(e.x, e.y + 0.3, e.z, 6, [1.5, 1.6, 1.2], 0.5)
		"brood":
			s.brood_cd = 4.5 if n else 6.0
			var kinds := ["ne", "ne", "ne", "kohitsuji", "kohitsuji", "hitsuji"] if n else ["ne", "ne", "ne", "ne", "kohitsuji", "kohitsuji"]
			for i in kinds.size(): _spawn(kinds[i], e, e.s - 3.0 - i * 0.6, (1.0 if i % 2 else -1.0) * 1.4, 0.8)
			_fx(&"smoke", [e.x, e.y + 2.3, e.z, 8, 2.5, [0.4, 0.38, 0.35], 0.5, 1.2, 1.0])
			_sfx("hatch", {"x": e.x, "z": e.z})
		"bell":
			s.bell_cd = 8.0
			for t in at: t.time_slow_t = 3.2; _ring(t.x, t.y + 0.4, t.z, 3.5, [3, 2.4, 1], 0.8)
			_ring(e.x, e.y + 0.4, e.z, 22, [3, 2.4, 1], 1.0)
			_fx(&"glow", [e.x, e.y + 12, e.z, 8, [4, 3, 1.2], 0.3])
			_sfx("bossBell", {"x": e.x, "z": e.z})
			Bus.emit("bossAct", e, "bell", at.size())
		"rewind":
			s.rewound = n; s.heal_left = e.max_hp * 0.06
			var E := _E(); var kinds := []
			for k in ENGINE_KIDS:
				var id: String = ENGINE_KID_MAP.get(k, k)
				if E and E.defs.has(id): kinds.append(id)
			for i in kinds.size(): _spawn(kinds[i], e, e.s - 4.0 - i * 0.7, ((i % 3) - 1) * 1.5, 0.7)
			_ring(e.x, e.y + 0.4, e.z, 10, [1, 1.8, 3], 1.2)
			Bus.emit("bossAct", e, "rewind")
			_sfx("rewind", {"x": e.x, "z": e.z})
		"aim":
			s.shot_cd = 7.0
			if at.is_empty(): return
			s.aim_tower = at[0]; s.aim_t = 2.0
			Bus.emit("bossAct", e, "aim", at[0]); _sfx("bossAim", {"x": e.x, "z": e.z})
		"smoke":
			s.smoke_cd = 15.0
			var E := _E(); var until := _sim_t() + 6.0
			if E: E.for_radius(e.x, e.z, 12.0, func(o):
				if o != e: o.smoke = true; o.reveal_t = 0.0; o.smoke_until = until)
			_fx(&"smoke", [e.x, e.y + 2, e.z, 30, 6, [0.2, 0.19, 0.19], 0.6, 3, 0.5])
		"phase":
			s.phase = n
			Bus.emit("bossPhase", e, n)
			_sfx("roar_" + String(e.id), {"x": e.x, "z": e.z})
			_fx(&"explosion", [e.x, e.y + 3, e.z, 6, "fire"]); _shake(0.9)
			if n == 3: e.spd_mul *= 1.8
			elif n == 2: e.spd_mul *= 1.4
		"bombs":
			s.bomb_cd = 3.5 if n == 3 else 5.0
			for i in at.size(): _gun_at(e, at[i], i * 0.7)   # the great gun on its crown swings to each in turn
		"wing":
			s.spawn_cd = 7.0
			var kinds := ["byakko", "tengudako", "kirin"] if n == 2 else ["tora", "tora", "tengudako", "oinoshishi"]
			for i in kinds.size(): _spawn(kinds[i], e, e.s - 6.0 - i, ((i % 3) - 1) * 1.4, 0.6)

func province_shot(e: Foe, t: Object) -> void:
	var o: Vector3 = muzzles(e)[0]; var to := Vector3(t.x, t.y + 3, t.z)
	e.boss_state.kick = 1.0
	_line(&"tracer", [o.x, o.y, o.z, to.x, to.y, to.z], [6, 3, 1], 0.4, 0.25)
	throw_shot(e, "breaker", e.scale, o, to, 0.25, 0.0, 2.6, {"ring": false, "hit": func():
		if t.form: t.jam_t = 1.5 if t.possessed else 4.0; t.damage_tower(t.dur_max * 0.35)})
	_sfx("cannonBig", {"x": e.x, "z": e.z})

## the keep's gun turns to a tower, then fires (sim time; nothing comes if the keep falls first)
func _gun_at(e: Foe, t: Object, wait: float) -> void:
	var uid := e.uid
	var live := func() -> bool: return e.alive and e.uid == uid and e.boss_state is Dictionary
	after(wait, func(): if live.call(): e.boss_state.gun_to = Vector2(t.x, t.z); e.boss_state.gun_t = 1.2)
	after(wait + 0.6, func(): if live.call() and t.form: boss_bomb(e, t))

func boss_bomb(e: Foe, t: Object) -> void:
	var o: Vector3 = muzzles(e)[0]
	e.boss_state.kick = 1.0
	throw_shot(e, "shell", e.scale, o, Vector3(t.x, t.y + 1.0, t.z), maxf(0.35, _hyp(t.x - e.x, t.z - e.z) / 14.0) * 1.2, 4.0, 2.4, {"ring": false, "hit": func():
		if t.form: t.jam_t = maxf(t.jam_t, 1.0 if t.possessed else 2.5); t.damage_tower(t.dur_max * 0.18)})
	_sfx("cannonBig", {"x": e.x, "z": e.z})

# --------------------------------------------------------------------------------------- the shots: where they leave, the send-off
## the places on its body this boss's shots leave from (Shots.FROM), as it stands in its pose now
func muzzles(e: Foe) -> Array:
	var b: Variant = inst.get(e.uid); var out := []
	var on: bool = b is Dictionary and (b.root as Node3D).is_inside_tree() and (b.root as Node3D).position.distance_squared_to(Vector3(e.x, e.y, e.z)) < 16.0
	for f in Shots.FROM.get(e.id, [["", 0.0, float(e.def.get("center", 3.0)), 0.0]]):
		var n: Node3D = b.parts.get(f[0], b.root if f[0] == "" else null) if on else null
		if n and f[0] != "rock": out.append(n.global_transform * Vector3(f[1], f[2], f[3]))
		elif n: out.append(n.global_position)   # (the rock shrinks to nothing when the bucket is empty)
		else:   # not drawn (yet): where that part rests
			var p: Array = _meta.get(e.id, {}).get(f[0], [0.0, 0.0, 0.0])
			out.append(g_local(e, [f[1] + p[0], f[2] + p[1], f[3] + p[2]], e.scale))
	if e.id == "raijin": out = [(out[0] + out[1]) * 0.5]   # between the two sticks
	return out

## one shot on its way: T seconds, H metres above the straight line at the middle. o: hit (called as it lands; else the giants' own blow), ring
## (the red ring under it), lead (false = one of a volley that only looks the part), pool (venom that stays), mul
func throw_shot(e: Foe, kind: String, k: float, from: Vector3, to: Vector3, T: float, H: float, r: float, o := {}) -> void:
	var n := Shots.node(kind, k); root3d.add_child(n)
	var m := {"kind": kind, "e": e, "k": k, "a": from, "b": to, "at": from, "was": from, "frame": -1, "T": T, "H": H, "t": 0.0, "ring_t": 0.0, "fx_t": 0.0, "r": r, "mul": 1.0,
		"ring": true, "lead": true, "pool": false, "hit": null, "mesh": n}
	m.merge(o, true)
	g_shots.append(m)
	n.transform = Transform3D(Shots.basis_of(kind, _shot_dir(m, 0.0), 0.0, float(n.get_meta(&"s")) * Shots.grown(kind, 0.0)), from)
	Shots.off(kind, from, _shot_dir(m, 0.0), k)

func _shot_dir(m: Dictionary, s: float) -> Vector3: return m.b - m.a + Vector3(0, 4.0 * m.H * (1.0 - 2.0 * s), 0)

## drawn between the last two steps, like everything else that moves
func _draw_shots() -> void:
	var f := Engine.get_physics_interpolation_fraction()
	for m in g_shots:
		var n: Node3D = m.mesh
		n.transform = Transform3D(Shots.basis_of(m.kind, _shot_dir(m, minf(1.0, m.t / m.T)), m.t, float(n.get_meta(&"s")) * Shots.grown(m.kind, m.t)), (m.was as Vector3).lerp(m.at, f))

## a shot at somebody far off, with its own wind-up (Boss Run). aim: called as it leaves, gives the spot (Vector3); hit: called as it lands there.
## false = it is busy with something else
func hurl(e: Foe, T: float, r: float, aim: Callable, hit: Callable) -> bool:
	var s: Variant = e.boss_state
	if not (s is Dictionary) or not Shots.FAR.has(e.id) or s.hurl != null or s.sw != null or s.qk != null or e.stun_t > 0.0 or e.at_wall: return false
	var F: Dictionary = Shots.FAR[e.id]
	s.hurl = {"style": F.style, "kind": "hurl", "t": 0.0, "wind": F.wind, "strike": F.strike, "rec": F.rec, "yaw": e.yaw, "loosed": false, "fx_t": 0.0, "hold_s": e.s, "T": T, "r": r, "aim": aim, "on": hit}
	_sfx(F.sfx[0], {"x": e.x, "z": e.z, "size": "XXL"})
	return true

func hurl_step(e: Foe, s: Dictionary, dt: float) -> void:
	s.gun_t = maxf(0.0, s.gun_t - dt)
	var W: Variant = s.hurl
	if not (W is Dictionary): return
	if e.stun_t > 0.0: s.hurl = null; return   # struck out of it
	var F: Dictionary = Shots.FAR[e.id]; var k := e.scale; var C := _C()
	W.t += dt
	if not W.loosed and C:
		var a := atan2(C.x - e.x, C.z - e.z)
		if F.turn: W.yaw = a
		s.gun_to = Vector2(C.x, C.z); s.gun_t = 0.6
	if F.turn and absf(KsU.ang_diff(W.yaw, e.yaw)) > 0.9 and W.t < W.wind + W.strike: e.s = W.hold_s; e.v = 0.0   # turned round to him: it stands meanwhile
	else: W.hold_s = e.s
	if not W.loosed:
		W.fx_t -= dt
		if W.fx_t <= 0.0:
			W.fx_t = 0.06
			for o in muzzles(e).slice(0, 2): Shots.charge(F.kind, o, _sat(W.t / W.wind), k)
		if W.t >= W.wind + F.rel * W.strike:
			W.loosed = true; s.kick = 1.0
			var to: Vector3 = W.aim.call(); var from := muzzles(e)
			for i in int(F.n):
				var q := to; var lead := i == 0
				if not lead:
					var a := (i + randf() * 0.5) / float(F.n - 1) * TAU; q.x += sin(a) * W.r * 0.62; q.z += cos(a) * W.r * 0.62; q.y = _gy(q.x, q.z)
				throw_shot(e, F.kind, k, from[i % from.size()], q, W.T if lead else W.T * (0.9 + 0.13 * randf()), F.arc, W.r, {"hit": W.on if lead else Callable(), "ring": lead, "lead": lead})
			_sfx(F.sfx[1], {"x": e.x, "z": e.z, "size": "XXL"})
	if W.t >= W.wind + W.strike + W.rec: s.hurl = null

# ------------------------------------------------------------------------------------------------- batch 52: BOSS_MENACE
## What makes every boss dangerous to stand near: trampling, the shockwave at its feet, and its rage under half its life.
func menace(e: Foe, s: Dictionary, dt: float) -> void:
	var M := BOSS_MENACE; var k := e.scale; var R0 := float(e.def.get("rad", 3.0)) * k
	if not s.rage and e.alive and e.hp < e.max_hp * M.rage:
		s.rage = true; e.spd_mul *= M.rageSpd
		e.bar_name = (e.bar_name if e.bar_name != "" else str(e.def.get("title", e.def.get("name", "")))) + " · Enraged"
		_sfx("roar_" + String(e.id), {"x": e.x, "z": e.z}); _shake(0.9, e.x, e.z)
		_ring(e.x, e.y + 0.3, e.z, R0 * 3.0, GIANT_RED, 0.8, 1.6)
		_fx(&"light", [e.x, e.y + R0, e.z, R0 * 4.0, [6, 1.2, 0.4], 0.6, 1])
		for t in _towers():   # its roar stops every tower round it
			if t.form and _hyp(t.x - e.x, t.z - e.z) < M.hush * k + R0: t.jam_t = maxf(t.jam_t, 0.8 if t.possessed else 2.5)
		Bus.emit("bossRage", e)
	var C := _cap()
	var on := C != null and _cap_on_foot(C, true) and not (e.stun_t > 0.0)
	var dx: float = (C.x - e.x) if C else 1e9; var dz: float = (C.z - e.z) if C else 0.0
	var d := maxf(0.01, _hyp(dx, dz)); var gy := _gy(e.x, e.z)
	if on and not C.air and d < R0 * M.touchR + 0.6:   # trampled
		_cap_hurt(C, C.hp_max * M.touch * dt, e); C.kbx = dx / d * M.push; C.kbz = dz / d * M.push
	var rr: float = R0 * M.r + M.pad
	var Q: Variant = s.qk
	if Q is Dictionary:
		Q.t += dt; var p := _sat(Q.t / Q.w)
		Q.ring_t -= dt
		if Q.ring_t <= 0.0:
			Q.ring_t = 0.18; _ring(e.x, gy + 0.15, e.z, rr * (1.5 - 0.5 * p), GIANT_RED, 0.3)
			if randf() < 0.5: _fx(&"steam", [e.x + (randf() - 0.5) * R0, e.y + R0 * 0.6, e.z + (randf() - 0.5) * R0, 2])
		if Q.t >= Q.w:   # it throws everything off: a shockwave from its feet
			s.qk = null; s.q_cd = (M.cd[0] + randf() * (M.cd[1] - M.cd[0])) * (M.rageK if s.rage else 1.0)
			var A := {"kind": "c", "x": e.x, "z": e.z, "r": rr}
			if on:
				var f := g_in(A, C.x, C.z, 0.0)
				if f > 0.0:
					_cap_hurt(C, C.hp_max * M.dmg * f * (1.15 if s.rage else 1.0), e)
					C.kbx = dx / d * M.push * 1.6; C.kbz = dz / d * M.push * 1.6; _shake(0.7)
			for t in _towers():
				if t.form and _hyp(t.x - e.x, t.z - e.z) < rr + 1.5: t.jam_t = maxf(t.jam_t, 0.6 if t.possessed else 1.5)
			_ring(e.x, gy + 0.2, e.z, rr * 1.1, [2.4, 1.8, 1.2], 0.5, 1.4)
			_fx(&"smoke", [e.x, gy + 0.5, e.z, 14, rr * 0.8, [0.5, 0.46, 0.4], 0.5, 1.6, 0.9])
			KsU.call_sys("Ground", &"mark", ["crack", e.x, e.z, rr * 0.9, {"life": 12}])
			_shake(1.0, e.x, e.z); _sfx("kageSlam", {"x": e.x, "z": e.z, "size": k})
		return
	s.q_cd -= dt
	if s.q_cd > 0.0 or not on or s.sw != null or s.hurl != null or (e.at_wall and d > rr + 2.0): return
	if d < R0 * M.r + M.near:
		if KsNet.co and KsNet.co.boss_move(e, s, "quake", "", []): return
		s.qk = {"t": 0.0, "w": M.wind * (0.8 if s.rage else 1.0), "ring_t": 0.0}
		_sfx("kageWind", {"x": e.x, "z": e.z, "size": k})
		var B := FoeMath.sys("Battle")
		if B:
			var mn := int(B.get_meta("menace_n", 0)) + 1; B.set_meta("menace_n", mn)
			if mn <= 3: _note("Get clear! It throws off whatever is at its feet", "#ff6a4a", 1600)

# ------------------------------------------------------------------------------------- batch 25: KAGEBOSHI, the Long Shadow
func _G() -> Dictionary:
	var W := FoeMath.sys("Waves")
	return W.GIANT if W else KsData.table("giant")

func kage_spawn(e: Foe, b: Dictionary) -> void:
	var G := _G(); var k := e.scale
	var s: Dictionary = e.boss_state
	s.shade = k < float(G.full) - 0.01
	e.bar_name = "Shade of the Long Shadow" if s.shade else ("The Long Shadow Risen" if k > float(G.full) + 0.05 else "The Long Shadow")
	e.wall_off = float(G.stand) * k   # it stops back from the wall: its reach does the rest
	s.sw = null; s.atk_cd = 3.0 + randf() * 2.0; s.step_acc = 0.0; s.roar_cd = 4.0; s.alt = 0; s.look = 0.0; s.foot = false
	var P: Dictionary = b.parts
	if P.has("armA") and P.has("foreA"):   # joint the forearms at the elbows
		for pr in [["armA", "foreA"], ["armB", "foreB"]]:
			var F: Node3D = P[pr[1]]
			F.reparent(P[pr[0]], false); F.position = Vector3(KAGE_ARM.elbow[0], KAGE_ARM.elbow[1], KAGE_ARM.elbow[2])

## where a mallet lands: in front of it, on the side of the arm that swings
func kage_impact(e: Foe, side: String) -> Vector3:
	var G := _G(); var k := e.scale
	var fx := sin(e.yaw); var fz := cos(e.yaw); var rx := cos(e.yaw); var rz := -sin(e.yaw)
	var lat := 0.0 if side == "AB" else (1.0 if side == "A" else -1.0) * 1.9 * k
	var x := e.x + fx * float(G.reach) * k + rx * lat; var z := e.z + fz * float(G.reach) * k + rz * lat
	return Vector3(x, _gy(x, z), z)

func kage_swing(e: Foe, s: Dictionary, kind: String, target: Variant) -> void:
	if KsNet.co and KsNet.co.boss_move(e, s, "kage", kind, [target] if target != null else []): return
	var G := _G()
	s.alt = (s.alt + 1) % 3
	var side := "AB" if (kind == "wall" and s.alt == 0) else ("A" if randf() < 0.5 else "B")
	var k := e.scale; var sp := 0.62 + 0.38 * k   # the small shades swing quicker
	s.sw = {"side": side, "t": 0.0, "wind": float(G.wind) * sp, "slam": 0.26 * sqrt(sp), "rec": 0.95 * sp, "kind": kind, "target": target, "hit": false, "hold_s": e.s, "ring_t": 0.0}
	if kind != "wall" and target != null:   # the blow lands on the side the target stands
		var a := atan2(target.x - e.x, target.z - e.z) - e.yaw
		s.sw.side = "A" if sin(a) >= 0.0 else "B"
	_sfx("kageWind", {"x": e.x, "z": e.z, "size": k})

func _footfall(e: Foe, o: Vector3, k: float, foot_hurt: bool) -> void:
	_ring(o.x, o.y + 0.2, o.z, 3.2 * k, [0.5, 0.45, 0.4], 0.45)
	_fx(&"smoke", [o.x, o.y + 0.4, o.z, 3, 1.2 * k, [0.42, 0.38, 0.34], 0.4, 1.1, 0.6])
	_shake(0.3 * k, o.x, o.z)
	var Wd := KsU.node("World")
	if Wd and Wd.fell: Wd.fell.blow(o.x, o.z, 2.6 * k, 9.0)   # no tree stands under a titan's foot
	_sfx("ramStep", {"x": o.x, "z": o.z, "size": "XXL"})
	if foot_hurt:   # batch 52: a foot comes down on him
		var C := _cap()
		if C and not C.air and _cap_on_foot(C, true):
			var fd := _hyp(C.x - o.x, C.z - o.z)
			if fd < BOSS_MENACE.footR * k + 0.8:
				_cap_hurt(C, C.hp_max * BOSS_MENACE.foot, e)
				C.kbx = (C.x - o.x) / maxf(fd, 1.0) * 9.0; C.kbz = (C.z - o.z) / maxf(fd, 1.0) * 9.0

func _roar(e: Foe, s: Dictionary, dt: float) -> void:
	s.roar_cd -= dt
	if s.roar_cd <= 0.0:
		s.roar_cd = 14.0 + randf() * 10.0
		var C := _C()
		if C and _hyp(C.x - e.x, C.z - e.z) < 70.0: _sfx("roar_" + String(e.id), {"x": e.x, "z": e.z})

func kage_update(e: Foe, s: Dictionary, dt: float) -> void:
	var G := _G(); var k := e.scale
	s.step_acc += absf(e.v) * dt
	if s.step_acc > float(G.step) * k:   # footfalls: the ground shakes under it
		s.step_acc = 0.0
		s.foot = not s.foot
		var side := 1.0 if s.foot else -1.0
		var fx := sin(e.yaw); var fz := cos(e.yaw)
		var x := e.x + cos(e.yaw) * side * 1.2 * k + fx * 1.4 * k; var z := e.z - sin(e.yaw) * side * 1.2 * k + fz * 1.4 * k
		_footfall(e, Vector3(x, _gy(x, z), z), k, false)
	_roar(e, s, dt)
	if e.at_wall: e.wall_t = 99.0   # at the wall: no ordinary battering, the mallets do it
	var W: Variant = s.sw
	if W is Dictionary:
		W.t += dt
		e.s = W.hold_s; e.v = 0.0   # planted while it swings
		var t_hit: float = W.wind + W.slam
		if not W.hit and W.t < t_hit:   # the wind-up: a red ring where it will land, tightening
			var o := kage_impact(e, W.side)
			W.ring_t -= dt
			if W.ring_t <= 0.0:
				W.ring_t = 0.22; _ring(o.x, o.y + 0.15, o.z, float(G.blast) * k * (1.6 - 0.6 * _sat(W.t / t_hit)), GIANT_RED, 0.3)
		if not W.hit and W.t >= t_hit:
			W.hit = true; kage_slam(e, s, W)
		if W.t >= t_hit + W.rec:
			s.sw = null
			s.atk_cd = float(G.wallCD) * (0.85 + randf() * 0.3) if e.at_wall else float(G.fieldCD) * (0.8 + randf() * 0.4)
		return
	s.atk_cd -= dt
	if s.atk_cd > 0.0 or e.stun_t > 0.0: return
	if e.at_wall:
		kage_swing(e, s, "wall", null); return
	var reach := (float(G.reach) + float(G.blast)) * k; var fx := sin(e.yaw); var fz := cos(e.yaw)
	var in_front := func(x: float, z: float) -> bool:
		var dx := x - e.x; var dz := z - e.z; var d := _hyp(dx, dz)
		return d < reach and d > 2.5 * k and (dx * fx + dz * fz) / maxf(d, 1e-6) > 0.35
	var C := _cap()
	if KsNet.co and KsNet.co.mate_on_foot() and in_front.call(KsNet.co.mate.x, KsNet.co.mate.z):   # (the friend beside him is as good a mark)
		kage_swing(e, s, "field", {"x": KsNet.co.mate.x, "z": KsNet.co.mate.z}); return
	if C and _cap_on_foot(C) and in_front.call(C.x, C.z):
		kage_swing(e, s, "field", C); return
	var best: Variant = null; var bd := 1e9
	for t in _towers():
		if not t.form or not in_front.call(t.x, t.z): continue
		var d := _hyp(t.x - e.x, t.z - e.z)
		if d < bd: bd = d; best = t
	if best:
		kage_swing(e, s, "field", best); return
	s.atk_cd = 0.5

func kage_slam(e: Foe, s: Dictionary, W: Dictionary) -> void:
	var G := _G(); var k := e.scale; var o := kage_impact(e, W.side); var r := float(G.blast) * k; var two: bool = W.side == "AB"
	_ring(o.x, o.y + 0.2, o.z, r * 1.8, [0.7, 0.6, 0.5], 0.7, 1.6)
	_ring(o.x, o.y + 0.3, o.z, r, [4, 1.2, 0.4], 0.35)
	_fx(&"smoke", [o.x, o.y + 0.6, o.z, 14, r * 0.9, [0.4, 0.36, 0.32], 0.55, 2.2, 1.4])
	_fx(&"glow", [o.x, o.y + 0.8, o.z, r * 0.8, [4, 1.4, 0.5], 0.3])
	for i in 18: _fx(&"chunks", [o.x, o.y + 0.4, o.z, (randf() - 0.5) * 12 * k, 5 + randf() * 9 * k, (randf() - 0.5) * 12 * k, 0.25 + randf() * 0.5 * k, [0.3, 0.24, 0.18], 2, 8])
	_shake(minf(1.1, 0.55 + 0.5 * k), o.x, o.z)
	_sfx("kageSlam", {"x": o.x, "z": o.z, "size": k})
	if W.kind == "wall" and e.at_wall and e.alive: _batter(e, float(G.wallDmg) * k, 2 if two else 1)
	for t in _towers():
		if not t.form: continue
		var d := _hyp(t.x - o.x, t.z - o.z)
		if d < r + 1.5:
			t.damage_tower(t.dur_max * float(G.towerDmg) * k * (1.5 if two else 1.0) * (1.0 - 0.4 * d / (r + 1.5)))
			t.jam_t = maxf(t.jam_t, 0.8 if t.possessed else 2.0)
	var C := _cap()
	if C and _cap_on_foot(C):
		var d := _hyp(C.x - o.x, C.z - o.z)
		if d < r:
			_cap_hurt(C, C.hp_max * float(G.capDmg) * (0.6 + 0.4 * k) * (1.0 - 0.5 * d / r), e); _shake(0.6)
	Bus.emit("bossAct", e, "slam")

## the arms hang and sway as it walks; on a swing, raised forward over the head, then brought down in front
func kage_render(e: Foe, s: Dictionary, b: Dictionary) -> void:
	var P: Dictionary = b.parts
	if not P.has("armA"): return
	var om := PI / 6.6; var ph := (e.dist / e.scale) * om; var T := _sim_t() + idle_t
	var sway := sin(ph) * 0.2; var breathe := sin(T * 0.9 + e.uid) * 0.04
	var aA := sway + breathe; var aB := -sway + breathe
	var fA := -0.22 + sin(ph - 0.7) * 0.12; var fB := -0.22 - sin(ph - 0.7) * 0.12; var lean := 0.0
	var W: Variant = film.W if _films(e) else s.sw
	if W is Dictionary:
		var tH: float = W.wind + W.slam; var a := 0.0; var f := 0.0
		if W.t < W.wind:
			var q := _ease(W.t / W.wind); a = -2.95 * q; f = -1.25 * sin(q * PI * 0.9); lean = -0.08 * q
		elif W.t < tH:
			var p: float = (W.t - W.wind) / W.slam; var q := p * p * p; a = -2.95 + 2.6 * q; f = -1.1 + 1.25 * q; lean = -0.08 + 0.5 * q
		else:
			var q := _ease(minf(1.0, (W.t - tH) / W.rec)); a = -0.35 * (1.0 - q) + sway * q; f = 0.15 * (1.0 - q) - 0.22 * q; lean = 0.42 * (1.0 - q)
		if W.side == "A" or W.side == "AB": aA = a; fA = f
		if W.side == "B" or W.side == "AB": aB = a; fB = f
	P.armA.rotation = Vector3(aA, 0, -0.07); P.armB.rotation = Vector3(aB, 0, 0.07)
	P.foreA.rotation = Vector3(fA, 0, 0); P.foreB.rotation = Vector3(fB, 0, 0)
	s.lean_v = KsU.damp(s.lean_v, lean, 12.0, 1.0 / 60.0)
	b.root.rotation.x += s.lean_v
	if P.has("skull"):   # the head turns to watch the captain when he is near, and dips into the blow
		_look(e, s)
		P.skull.rotation = Vector3(0.15 + (lean * 0.8 if W else sin(T * 0.7 + e.uid) * 0.06), s.look, sin(T * 0.43 + e.uid) * 0.05)

func _look(e: Foe, s: Dictionary) -> void:
	var want := 0.0
	var C := _C()
	if C:
		var dx: float = C.x - e.x; var dz: float = C.z - e.z
		if _hyp(dx, dz) < 60.0: want = clampf(KsU.ang_diff(e.yaw, atan2(dx, dz)), -0.9, 0.9)   # V6.2 angDiff(a, b) = b - a; KsU.ang_diff(a, b) = a - b
	s.look = KsU.ang_lerp(s.look, want, 0.05)

# ------------------------------------------------------------------------------------------- batch 41: THE GIANTS' FIGHT
## One state machine for ten giants. A swing: WIND (a red telegraph marks where the blow will land), STRIKE, RECOVER.
func g_spawn(e: Foe, b: Dictionary) -> void:
	var G: Dictionary = e.def.g; var GI := _G(); var k := e.scale
	var s: Dictionary = e.boss_state
	s.shade = k < float(GI.full) - 0.01
	var title := str(e.def.get("title", e.def.get("name", "")))
	e.bar_name = ("Shade of " + (("the " + title.substr(4)) if title.begins_with("The ") else title)) if s.shade else (title + " Risen" if k > float(GI.full) + 0.05 else title)
	e.wall_off = float(G.stand) * k
	s.sw = null; s.atk_cd = 3.0 + randf() * 2.0; s.step_acc = 0.0; s.roar_cd = 4.0; s.look = 0.0; s.tr_t = 0.0; s.foot = false
	s.drum_a = 0.0; s.spin_x = 0.0
	if G.has("joints"):
		for c in G.joints:
			var jp: Array = G.joints[c]
			if b.parts.has(c) and b.parts.has(jp[0]):
				var C: Node3D = b.parts[c]
				C.reparent(b.parts[jp[0]], false); C.position = Vector3(jp[1][0], jp[1][1], jp[1][2])

## a point of the model (metres, facing +z) in the world
func g_local(e: Foe, p: Array, k: float, yaw: float = NAN) -> Vector3:
	if is_nan(yaw): yaw = e.yaw
	var c := cos(yaw); var s := sin(yaw)
	return Vector3(e.x + (p[0] * c + p[2] * s) * k, e.y + p[1] * k, e.z + (-p[0] * s + p[2] * c) * k)

func g_shot_r(e: Foe, k: float) -> float: return 1.2 + float(e.def.g.get("blast", 2.0)) * k

func g_update(e: Foe, s: Dictionary, dt: float) -> void:
	var G: Dictionary = e.def.g; var GI := _G(); var k := e.scale
	if G.get("step", 0):   # footfalls (hands, for the crawlers)
		s.step_acc += absf(e.v) * dt
		if s.step_acc > float(G.step) * k:
			s.step_acc = 0.0; s.foot = not s.foot
			var o := g_local(e, [(1.0 if s.foot else -1.0) * float(G.get("stepW", 1.4)), 0.0, float(G.get("stepF", 1.4))], k)
			o.y = _gy(o.x, o.z)
			_footfall(e, o, k, true)
	if G.get("burn", false):   # the wheel leaves the road burning behind it
		s.tr_t -= dt
		if s.tr_t <= 0.0 and (absf(e.v) > 0.05 or s.sw != null):
			s.tr_t = 0.1
			var o := g_local(e, [(randf() - 0.5) * 2.4, 0.0, -WAN_R * 0.55], k); o.y = _gy(o.x, o.z)
			_fx(&"fire", [o.x, o.y + 0.2, o.z, 2, 1.1 * k + 0.4, 0.9])
			if randf() < 0.3: _fx(&"smoke", [o.x, o.y + 1, o.z, 1, 1.4 * k, [0.2, 0.18, 0.17], 0.45, 2, 1.4])
	_roar(e, s, dt)
	if e.at_wall: e.wall_t = 99.0
	var W: Variant = s.sw
	if W is Dictionary:
		W.t += dt
		var tS: float = W.wind; var tE: float = W.wind + W.strike
		if W.style == "roll" and W.t >= tS and not W.hit:   # the wheel bursts forward along its road
			var c: Variant = _castle()
			var stop: float = c.stop_off(e) if c and c.has_method("stop_off") else 0.0
			var ns := minf(W.s0 + W.lunge * _ease(_sat((W.t - tS) / W.strike)), e.path.L - e.wall_off - stop)   # never through a wall
			if ns > e.s: e.dist += ns - e.s
			W.hold_s = ns
		e.s = W.hold_s; e.v = 0.0   # planted while it swings
		var shot: bool = W.style == "feathers" or W.style == "venom" or W.style == "throw"
		if (not W.hit and W.t < tE and not shot) or (shot and not W.loosed):
			W.ring_t -= dt
			if W.ring_t <= 0.0:
				W.ring_t = 0.22; g_warn(e, W, _sat(W.t / tE), k)
		if W.style == "breath" and W.t >= tS and W.t < tE: g_breath(e, W, dt, k)
		if not W.loosed and shot and W.t >= tS + W.strike * float(Shots.FAR[e.id].rel):   # as the wing, the head or the tail comes through
			W.loosed = true; g_loose(e, W, k)
		if not W.hit and W.t >= tE:
			W.hit = true; g_strike(e, W, k)
		if W.t >= tE + W.rec:
			s.sw = null
			s.atk_cd = ((float(G.get("wallCD", GI.wallCD)) * (0.85 + randf() * 0.3)) if e.at_wall else (float(G.get("fieldCD", GI.fieldCD)) * (0.8 + randf() * 0.4))) * (BOSS_MENACE.rageK if s.rage else 1.0)
		return
	s.atk_cd -= dt
	if s.atk_cd > 0.0 or e.stun_t > 0.0 or s.qk != null or s.hurl != null: return
	if e.at_wall:
		g_swing(e, s, "wall", []); return
	var L := g_pick(e, k)
	if L.size():
		g_swing(e, s, "field", L); return
	s.atk_cd = 0.5

## a co-op guest's copy: the host's word that this boss strikes now (KsCoop.boss_move)
func begin_blow(e: Foe, which: String, kind: String, at: Array, rage: bool) -> void:
	var s: Variant = e.boss_state
	if not (s is Dictionary): return
	if rage and not s.get("rage", false): s.rage = true
	match which:
		"kage": if s.get("sw") == null: kage_swing(e, s, kind, at[0] if at.size() else null)
		"g": if s.get("sw") == null: g_swing(e, s, kind, at)
		"quake":
			s.qk = {"t": 0.0, "w": BOSS_MENACE.wind * (0.8 if s.get("rage", false) else 1.0), "ring_t": 0.0}
			_sfx("kageWind", {"x": e.x, "z": e.z, "size": e.scale})

## what it goes for on the march: the captain first, then towers (in reach for the melee styles, in range for the rest)
func g_pick(e: Foe, k: float) -> Array:
	var G: Dictionary = e.def.g; var st: String = G.style; var fx := sin(e.yaw); var fz := cos(e.yaw)
	var C := _cap(); var cap_ok := C != null and _cap_on_foot(C)
	if st == "bolt" or st == "feathers" or st == "venom" or st == "throw":
		var R: float = float(G.range) * (0.55 + 0.45 * k); var r0 := float(G.get("minR", 3.0)) * k
		var L := []; var T := []
		if cap_ok:
			var d := _hyp(C.x - e.x, C.z - e.z)
			if d < R and d > r0: L.append({"x": C.x, "z": C.z, "cap": true})
		if KsNet.co and KsNet.co.mate_on_foot():
			var m: KsMate = KsNet.co.mate; var d := _hyp(m.x - e.x, m.z - e.z)
			if d < R and d > r0: L.append({"x": m.x, "z": m.z, "cap": true})
		for t in _towers():
			if not t.form: continue
			var d := _hyp(t.x - e.x, t.z - e.z)
			if d < R and d > r0: T.append({"t": t, "x": t.x, "z": t.z, "d": d})
		if L.is_empty() and T.is_empty(): return []
		if st == "throw": T.sort_custom(func(a, b): return a.d > b.d)   # the ape throws at the furthest
		else: T.sort_custom(func(a, b): return a.d < b.d)
		var n := int(G.get("n", 1))
		while L.size() < n and T.size():
			L.append(T.pop_at(randi() % mini(T.size(), 2)))
		return L
	var ring := st == "stomp"
	var reach: float
	if ring: reach = float(G.blast) * k * 0.95
	elif st == "roll": reach = (float(G.lunge) + float(G.blast)) * k
	else: reach = (float(G.reach) + (0.0 if (st == "sweep" or st == "breath") else float(G.blast) * 0.6)) * k
	var cos_min := -0.1 if st == "sweep" else 0.35
	var ok := func(x: float, z: float) -> bool:
		var dx := x - e.x; var dz := z - e.z; var d := _hyp(dx, dz)
		return d < reach and (ring or (d > 2.5 * k and (dx * fx + dz * fz) / maxf(d, 1e-6) > cos_min))
	if cap_ok and ok.call(C.x, C.z): return [{"x": C.x, "z": C.z, "cap": true}]
	if KsNet.co and KsNet.co.mate_on_foot() and ok.call(KsNet.co.mate.x, KsNet.co.mate.z): return [{"x": KsNet.co.mate.x, "z": KsNet.co.mate.z, "cap": true}]
	var best: Variant = null; var bd := 1e9
	for t in _towers():
		if not t.form or not ok.call(t.x, t.z): continue
		var d := _hyp(t.x - e.x, t.z - e.z)
		if d < bd: bd = d; best = t
	return [{"t": best, "x": best.x, "z": best.z}] if best else []

func g_swing(e: Foe, s: Dictionary, kind: String, L: Array) -> void:
	if KsNet.co and KsNet.co.boss_move(e, s, "g", kind, L): return
	var G: Dictionary = e.def.g; var GI := _G(); var k := e.scale; var sp := 0.62 + 0.38 * k
	var style: String = G.get("wall", G.style) if kind == "wall" else G.style
	var W := {"style": style, "kind": kind, "t": 0.0, "wind": float(G.get("wind", GI.wind)) * sp * (0.8 if s.rage else 1.0),
		"strike": (float(G.get("pour", 1.6)) if style == "breath" else float(G.get("strike", 0.28))) * sqrt(sp), "rec": float(G.get("rec", 0.95)) * sp,
		"hit": false, "loosed": false, "hold_s": e.s, "s0": e.s, "ring_t": 0.0, "tick": 0.0, "ticks": 0, "pts": [], "ax": e.x, "az": e.z,
		"fx": sin(e.yaw), "fz": cos(e.yaw), "lunge": 0.0, "area": {}, "yaw": e.yaw}
	s.sw = W
	for q in L: W.pts.append({"x": q.x, "z": q.z})   # where the blow lands is fixed now, so it can be dodged
	if kind == "wall" and style == "bolt":
		W.pts = []
		for j in [-1, 0, 1]:
			var o := g_local(e, [j * 3.2, 0.0, float(G.reach)], k); W.pts.append({"x": o.x, "z": o.z})
	if style == "roll": W.lunge = float(G.get("lunge", 10.0)) * k
	if kind != "wall" and L.size() == 1 and style != "stomp" and style != "throw":   # it turns toward a lone target
		var a := atan2(L[0].x - e.x, L[0].z - e.z)
		if absf(KsU.ang_diff(a, e.yaw)) < 0.9:
			W.yaw = KsU.ang_lerp(e.yaw, a, 0.6); W.fx = sin(W.yaw); W.fz = cos(W.yaw)
	_sfx("kageWind", {"x": e.x, "z": e.z, "size": k})

## the ground the blow covers (circle 'c', sector 's' or line 'l'), from where it stands now
func g_area(e: Foe, W: Dictionary, k: float) -> Dictionary:
	var G: Dictionary = e.def.g
	if W.kind == "wall" and G.has("wallA"): G = G.merged(G.wallA, true)
	var A: Dictionary = W.area; var fx: float = W.fx; var fz: float = W.fz
	match W.style:
		"slam2":
			A.kind = "c"; A.x = e.x + fx * float(G.reach) * k; A.z = e.z + fz * float(G.reach) * k; A.r = float(G.blast) * k
		"stomp":
			var f := float(G.get("stompF", 1.5))
			A.kind = "c"; A.x = e.x + fx * f * k; A.z = e.z + fz * f * k; A.r = float(G.blast) * k
		"sweep", "breath":
			A.kind = "s"; A.x = e.x; A.z = e.z; A.yaw = atan2(fx, fz); A.r0 = 2.5 * k; A.r1 = float(G.reach) * k
			A.half = float(G.get("half", 0.42 if W.style == "breath" else 1.1))
		"cleave":
			A.kind = "l"; A.x = e.x + fx * 2.5 * k; A.z = e.z + fz * 2.5 * k; A.bx = e.x + fx * float(G.reach) * k; A.bz = e.z + fz * float(G.reach) * k; A.w = float(G.blast) * k
		"roll":
			var Lr: float = W.lunge + float(G.blast) * k
			A.kind = "l"; A.x = W.ax; A.z = W.az; A.bx = W.ax + fx * Lr; A.bz = W.az + fz * Lr; A.w = float(G.blast) * k
		_: return {}
	A.y = _gy(A.x, A.z)
	return A

## how deep in the area a point stands: 0 = outside, else 0.6..1 (1 at the heart of the blow)
func g_in(A: Dictionary, x: float, z: float, pad: float) -> float:
	if A.kind == "c":
		var d := _hyp(x - A.x, z - A.z); var R: float = A.r + pad
		return 1.0 - 0.4 * d / R if d < R else 0.0
	if A.kind == "s":
		var dx: float = x - A.x; var dz: float = z - A.z; var d := _hyp(dx, dz)
		if d < A.r0 - pad or d > A.r1 + pad: return 0.0
		var da := absf(KsU.ang_diff(atan2(dx, dz), A.yaw)); var h: float = A.half + pad / maxf(2.0, d)
		return 1.0 - 0.35 * da / h if da < h else 0.0
	var vx: float = A.bx - A.x; var vz: float = A.bz - A.z; var L2 := vx * vx + vz * vz
	if L2 == 0.0: L2 = 1.0
	var t := clampf(((x - A.x) * vx + (z - A.z) * vz) / L2, 0.0, 1.0)
	var d := _hyp(A.x + vx * t - x, A.z + vz * t - z); var R: float = A.w + pad
	return 1.0 - 0.4 * d / R if d < R else 0.0

## the red telegraph, drawn every 0.22 s while it winds up (tightening as the blow nears)
func g_warn(e: Foe, W: Dictionary, p: float, k: float) -> void:
	var sz := 1.6 - 0.6 * p
	if W.style == "bolt" or W.style == "feathers" or W.style == "venom" or W.style == "throw":
		var r := g_shot_r(e, k)
		for q in W.pts: _ring(q.x, _gy(q.x, q.z) + 0.15, q.z, r * sz, GIANT_RED, 0.3)
		return
	var A := g_area(e, W, k)
	if A.is_empty(): return
	if A.kind == "c": _ring(A.x, A.y + 0.15, A.z, A.r * sz, GIANT_RED, 0.3)
	elif A.kind == "s":
		var rm: float = (A.r0 + A.r1) / 2.0
		for i in 6:
			var a: float = A.yaw + A.half * (i / 5.0 * 2.0 - 1.0); var x: float = A.x + sin(a) * rm; var z: float = A.z + cos(a) * rm
			_ring(x, _gy(x, z) + 0.15, z, (A.r1 - A.r0) * 0.4 * sz, GIANT_RED, 0.3)
	else:
		for i in 6:
			var f := i / 5.0; var x: float = lerpf(A.x, A.bx, f); var z: float = lerpf(A.z, A.bz, f)
			_ring(x, _gy(x, z) + 0.15, z, A.w * sz, GIANT_RED, 0.3)

## the blow lands: towers (a share of their durability, jammed a moment) and the captain (a share of his health)
func g_hit_at(src: Variant, A: Dictionary, mul: float, k: float, dot := false) -> void:
	var GI := _G()
	for t in _towers():
		if not t.form: continue
		var f := g_in(A, t.x, t.z, 1.5)
		if f > 0.0:
			t.damage_tower(t.dur_max * float(GI.towerDmg) * k * mul * f)
			if not dot: t.jam_t = maxf(t.jam_t, 0.8 if t.possessed else 2.0)
	var C := _cap()
	if C and _cap_on_foot(C):
		var f := g_in(A, C.x, C.z, 0.0)
		if f > 0.0:
			_cap_hurt(C, C.hp_max * float(GI.capDmg) * (0.6 + 0.4 * k) * mul * f, src)
			if not dot: _shake(0.6)

func g_wall(e: Foe, k: float, n: int) -> void:
	if not (e.at_wall and e.alive): return
	_batter(e, float(_G().wallDmg) * k * float(e.def.g.get("wallK", 1.0)), n)

func g_strike(e: Foe, W: Dictionary, k: float) -> void:
	var G: Dictionary = e.def.g; var st: String = W.style
	if st == "feathers" or st == "venom" or st == "throw" or st == "breath": return   # their shots and their fire carry the blow
	if st == "bolt":
		var r := g_shot_r(e, k)
		for q in W.pts:
			var y := _gy(q.x, q.z)
			_line(&"bolt", [q.x + (randf() - 0.5) * 6, y + 36, q.z + (randf() - 0.5) * 6, q.x, y, q.z], [2.2, 3.2, 6], 0.3 * sqrt(k + 0.25), 0.32, [3])
			_fx(&"crackle", [q.x, y + 0.6, q.z, [2, 3, 6], 9, r, 0.22]); _fx(&"glow", [q.x, y + 1.2, q.z, r * 2.2, [2.4, 3.2, 6], 0.25])
			_ring(q.x, y + 0.2, q.z, r * 1.3, [1.6, 2.4, 5], 0.5, 1.4)
			_fx(&"smoke", [q.x, y + 0.4, q.z, 5, r * 0.7, [0.3, 0.3, 0.34], 0.5, 1.4, 1.0])
			g_hit_at(e, {"kind": "c", "x": q.x, "z": q.z, "r": r}, float(G.get("mulEach", 0.55)), k)
		var o: Vector3 = muzzles(e)[0]   # he calls it down: it leaps up from between his sticks first
		_line(&"bolt", [o.x, o.y, o.z, o.x + (randf() - 0.5) * 8, o.y + 26, o.z + (randf() - 0.5) * 8], [2.2, 3.2, 6], 0.25, 0.3, [2])
		Shots.off("thunder", o, Vector3.UP, k)
		_sfx("thunder", {"x": e.x, "z": e.z, "size": 5}); _shake(0.45, e.x, e.z)
		if W.kind == "wall": g_wall(e, k, int(G.get("wallN", 1)))
		Bus.emit("bossAct", e, st)
		return
	var A := g_area(e, W, k)
	if A.is_empty(): return
	g_dust(e, W, A, k)
	g_hit_at(e, A, float(G.get("mul", 1.0)), k)
	if W.kind == "wall": g_wall(e, k, int(G.get("wallN", 1)))
	_sfx("kageSlam", {"x": A.x, "z": A.z, "size": k})
	if G.has("hitSfx2"): _sfx(G.hitSfx2, {"x": A.x, "z": A.z, "size": 4})
	_shake(minf(1.1, 0.55 + 0.5 * k), A.x, A.z)
	Bus.emit("bossAct", e, st)

func g_dust(e: Foe, W: Dictionary, A: Dictionary, k: float) -> void:
	var tint: Array = e.def.g.get("tint", [4, 1.2, 0.4]); var dust := [0.42, 0.37, 0.32]
	var at := func(x: float, z: float, r: float, n: int) -> void:
		var y := _gy(x, z)
		_ring(x, y + 0.2, z, r * 1.6, [0.7, 0.6, 0.5], 0.7, 1.6)
		_fx(&"smoke", [x, y + 0.6, z, n, r * 0.8, dust, 0.55, 2.0, 1.3])
		for i in n: _fx(&"chunks", [x, y + 0.4, z, (randf() - 0.5) * 10 * k, 4 + randf() * 8 * k, (randf() - 0.5) * 10 * k, 0.25 + randf() * 0.45 * k, [0.3, 0.24, 0.18], 2, 8])
	if A.kind == "c":
		at.call(A.x, A.z, A.r, 14); _ring(A.x, A.y + 0.3, A.z, A.r, tint, 0.35); _fx(&"glow", [A.x, A.y + 0.8, A.z, A.r * 0.8, tint, 0.3])
		if W.style == "stomp": _ring(A.x, A.y + 0.25, A.z, A.r * 2.0, [0.9, 0.8, 0.7], 0.9, 2.2)
	elif A.kind == "s":
		for i in 6:
			var a: float = A.yaw + A.half * (i / 5.0 * 2.0 - 1.0); var d := lerpf(A.r0, A.r1, 0.75)
			at.call(A.x + sin(a) * d, A.z + cos(a) * d, (A.r1 - A.r0) * 0.22, 4)
	else:
		for i in 6:
			var f := i / 5.0; var x := lerpf(A.x, A.bx, f); var z := lerpf(A.z, A.bz, f)
			at.call(x, z, A.w * 0.8, 4)
			if W.style == "roll": _fx(&"fire", [x, _gy(x, z) + 0.3, z, 4, 1.4 * k + 0.6, 0.9])
		if W.style == "cleave":
			var F := FoeMath.sys("FX")
			if F and F.has_method("streak"): F.streak(A.x, A.y + 0.6, A.z, A.bx, _gy(A.bx, A.bz) + 0.6, A.bz, tint, 120, 0.12, 0.5)
			else: CombatLines.add(Vector3(A.x, A.y + 0.6, A.z), Vector3(A.bx, _gy(A.bx, A.bz) + 0.6, A.bz), tint, 0.12, 0.5)

## the fire-breather's pour: flame from the furnace door fanning over the cone; the blow lands in ticks
func g_breath(e: Foe, W: Dictionary, dt: float, k: float) -> void:
	var G: Dictionary = e.def.g; var A := g_area(e, W, k); var m := g_local(e, G.mouth, k, W.yaw)
	for i in 4:
		var a: float = A.yaw + (randf() * 2 - 1) * A.half * 0.85; var d := lerpf(A.r0, A.r1, sqrt(randf()))
		var x: float = A.x + sin(a) * d; var z: float = A.z + cos(a) * d; var gy := _gy(x, z); var f := randf()
		_fx(&"fire", [lerpf(m.x, x, f), lerpf(m.y, gy + 0.6, f), lerpf(m.z, z, f), 1, (0.6 + f * 1.6) * (0.5 + 0.5 * k) * 1.6, 0.45])
		if i < 2: _fx(&"fire", [x, gy + 0.2, z, 1, 1.2 * k + 0.5, 0.6])
	W.tick -= dt
	if W.tick <= 0.0:
		W.tick = 0.2; W.ticks += 1
		g_hit_at(e, A, float(G.get("mul", 1.0)) / 8.0, k)
		if W.kind == "wall" and W.ticks % 4 == 1: g_wall(e, k, 1)
		if W.ticks % 3 == 1:
			var x: float = A.x + sin(A.yaw) * A.r1 * 0.5; var z: float = A.z + cos(A.yaw) * A.r1 * 0.5
			_sfx("fireball", {"x": x, "z": z, "size": 4})
			var cb := FoeMath.sys("Combat")
			if cb and cb.has_method("zone"): cb.zone({"kind": "fire", "x": x, "z": z, "r": 2.0 * k + 1.0, "dur": 2.2, "dps": 0.0, "src": null})
		if W.ticks == 1: _shake(0.4, A.x, A.z)

## the shots (boulder, venom, feathers) leave with the swing for the ringed spots
func g_loose(e: Foe, W: Dictionary, k: float) -> void:
	var G: Dictionary = e.def.g; var st: String = W.style; var o := g_local(e, G.get("hand", [0, 15, 2]), k); var r := g_shot_r(e, k)
	var from := muzzles(e); var n := 0; var kind: String = Shots.FAR[e.id].kind
	for q in W.pts:
		var d := _hyp(q.x - o.x, q.z - o.z); var y1 := _gy(q.x, q.z)
		var T := clampf(0.9 + d / 32.0, 1.0, 2.0) if st == "throw" else (clampf(0.7 + d / 40.0, 0.8, 1.5) if st == "venom" else clampf(0.35 + d / 70.0, 0.45, 0.85))
		var H := 1.5 + d * 0.05 if st == "feathers" else 5.0 + d * 0.22
		throw_shot(e, kind, k, from[n % from.size()], Vector3(q.x, y1, q.z), T, H, r, {"mul": float(G.get("mulEach", G.get("mul", 1.0))), "pool": st == "venom"}); n += 1
		if st == "feathers":   # a second quill beside it
			var a := randf() * TAU
			throw_shot(e, kind, k * 0.8, from[(n + 2) % from.size()], Vector3(q.x + sin(a) * r * 0.6, y1, q.z + cos(a) * r * 0.6), T * 1.06, H, r, {"ring": false, "lead": false})
	_sfx("trebLaunch" if st == "throw" else ("gust" if st == "venom" else "volley"), {"x": o.x, "z": o.z, "size": 4})
	if st == "feathers": _sfx("gust", {"x": o.x, "z": o.z, "size": 4})

func g_land(m: Dictionary) -> void:
	var p: Vector3 = m.b
	Shots.land(m.kind, p.x, p.y, p.z, m.r, m.k, _shot_dir(m, 1.0).normalized(), m.lead)
	if not m.lead: return
	if m.pool: g_pools.append({"e": m.e, "k": m.k, "x": p.x, "y": p.y, "z": p.z, "r": m.r * 1.1, "t": 0.0, "dur": 5.0, "tick": 0.5, "fx_t": 0.0, "dps": 0.08, "mark": marks.add(p.x, p.y + 0.08, p.z, m.r * 1.1, [0.9, 2.6, 0.4], 5.0, true)})
	if m.hit is Callable: m.hit.call()
	else: g_hit_at(m.e, {"kind": "c", "x": p.x, "z": p.z, "r": m.r}, m.mul, m.k)

## the shots in flight, the venom pools and the sim-time timers (V6.2 Game.stepSim 'giants')
func g_tick(dt: float) -> void:
	if _timers.size():
		var keep := []
		var due := []
		for T in _timers:
			T[0] -= dt
			if T[0] <= 0.0: due.append(T[1])
			else: keep.append(T)
		_timers = keep
		for fn in due: fn.call()
	if g_shots.is_empty() and g_pools.is_empty(): return
	var n := 0
	var now := Engine.get_physics_frames()
	var fly := g_shots; g_shots = []   # (a blow may end the fight and clear them: it finds the list whole)
	for m in fly:
		if m.frame != now: m.frame = now; m.was = m.at
		m.t += dt
		var s := minf(1.0, m.t / m.T); m.at = (m.a as Vector3).lerp(m.b, s) + Vector3(0, 4.0 * m.H * s * (1.0 - s), 0)
		if m.ring:
			m.ring_t -= dt
			if m.ring_t <= 0.0: m.ring_t = 0.22; _ring(m.b.x, m.b.y + 0.15, m.b.z, m.r * (1.5 - 0.5 * s), GIANT_RED, 0.3)
		m.fx_t -= dt
		if m.fx_t <= 0.0: m.fx_t = 0.045; Shots.trail(m.kind, m.at.x, m.at.y, m.at.z, m.k)
		if s < 1.0: g_shots.append(m)
		else: m.mesh.queue_free(); g_land(m)
	var q := 0
	for p in g_pools:   # venom pools eat whatever stands in them
		p.t += dt
		if p.t >= p.dur: continue
		p.fx_t -= dt
		if p.fx_t <= 0.0: p.fx_t = 0.35; _fx(&"disc", [p.x, p.y + 0.06, p.z, p.r, [0.9, 2.6, 0.4], 0.5, 0.5])
		p.tick -= dt
		if p.tick <= 0.0: p.tick = 0.5; g_hit_at(p.e, {"kind": "c", "x": p.x, "z": p.z, "r": p.r}, p.dps * 0.5, p.k, true)
		g_pools[q] = p; q += 1
	g_pools.resize(q)

func g_clear() -> void:
	for m in g_shots:
		if m.mesh: m.mesh.queue_free()
	g_shots.clear(); g_pools.clear()

# ---------------------------------------------------------------------------------------------- the giants' poses (V6.2 def.g.pose)
## A = {u, ph, p, W, walk, T}; returns the body lean. Rotations are three.js Euler XYZ (the part nodes use EULER_ORDER_XYZ).
func g_curve(W: Variant) -> Dictionary:
	if not (W is Dictionary): return {"u": 0.0, "ph": 0, "p": 0.0}
	var tS: float = W.wind; var tE: float = W.wind + W.strike
	if W.t < tS: var p: float = W.t / tS; return {"u": _ease(p), "ph": 1, "p": p}
	if W.t < tE: var p: float = (W.t - tS) / W.strike; return {"u": 1.0 - 1.25 * p * p * p, "ph": 2, "p": p}
	var p := minf(1.0, (W.t - tE) / W.rec); return {"u": -0.25 * (1.0 - _ease(p)), "ph": 3, "p": p}

func _mix(u: float, rest: float, up: float, down: float) -> float:   # V6.2 gMix
	return rest + (up - rest) * u if u >= 0.0 else rest + (down - rest) * (-u / 0.25)

func _rot(P: Dictionary, n: String, x: float, y: float, z: float) -> void:
	if P.has(n): (P[n] as Node3D).rotation = Vector3(x, y, z)

func g_pose(e: Foe, s: Dictionary, P: Dictionary, A: Dictionary) -> float:
	var T: float = A.T; var u: float = A.u; var ph: int = A.ph; var p: float = A.p; var W: Variant = A.W; var uid := float(e.uid)
	var lean := 0.0
	match e.id:
		"gasha":   # it crawls on its hands; on a swing both rise over the skull and come down together
			var sw: float = sin(A.walk); var u1 := maxf(0.0, sw); var u2 := maxf(0.0, -sw)
			var a1 := -0.3 * u1; var a2 := -0.3 * u2; var f1 := -0.16 * u1; var f2 := -0.16 * u2
			var sk := 0.08 + sin(T * 0.6 + uid) * 0.05; var jw := 0.22 + sin(T * 1.3 + uid) * 0.06
			if W: a1 = _mix(u, 0, -2.0, 0.32); a2 = a1; f1 = _mix(u, 0, -1.1, 0.2); f2 = f1; lean = _mix(u, 0, -0.1, 0.16); sk = _mix(u, 0.05, -0.5, 0.3); jw = _mix(u, 0.22, 0.75, 0.05)
			if W and W.style == "scream":   # the skull draws back, gulping, then lunges with its jaw wide
				a1 = -0.3 * u1; a2 = -0.3 * u2; f1 = -0.16 * u1; f2 = -0.16 * u2; lean = _mix(u, 0, -0.12, 0.12); sk = _mix(u, 0.05, -0.65, 0.12); jw = 0.95 * _sat(p * 1.2) if ph == 1 else (0.95 if ph == 2 else lerpf(0.95, 0.22, p))
			_rot(P, "arm1", a1, 0, 0); _rot(P, "arm2", a2, 0, 0); _rot(P, "fore1", f1, 0, 0); _rot(P, "fore2", f2, 0, 0)
			_rot(P, "skull", sk, s.look * 0.8, sin(T * 0.4 + uid) * 0.06); _rot(P, "jaw", jw, 0, 0)
		"daidara":   # the neck sways, hunting; the blow draws the head up and back, then drags it low across the front
			var ax := 0.1 * sin(T * 0.7 + uid); var ay: float = 0.28 * sin(T * 0.42 + uid * 1.3) + s.look * 0.5; var az := 0.05 * sin(T * 0.33)
			if W:
				if ph == 1: var q := _ease(p); ay = lerpf(ay, 1.15, q); ax = lerpf(ax, -0.42, q); lean = -0.05 * q
				elif ph == 2: ay = lerpf(1.15, -1.55, _ease(p)); ax = lerpf(-0.42, 0.42, minf(1.0, p * 2.0)); lean = 0.06 * p
				else: var q := _ease(p); ay = lerpf(-1.55, 0, q); ax = lerpf(0.42, 0, q); lean = 0.06 * (1.0 - q)
			_rot(P, "neck", ax, ay, az)
		"nio":   # the bell crawls, the serpent sways and hunts; the stamp: front legs and serpent rear up, then all of it comes down
			var sw: float = sin(A.walk)
			var la := 0.22 * sw; var lb := -0.22 * sw; var hx := 0.06 * sin(T * 0.8 + uid); var hy: float = 0.3 * sin(T * 0.5 + uid) + s.look * 0.6
			if W: la = _mix(u, 0, -1.0, 0.18); lb = la; hx = _mix(u, 0, -0.55, 0.6); hy *= 1.0 - absf(u); lean = _mix(u, 0, -0.14, 0.08)
			_rot(P, "legA", la, 0, 0); _rot(P, "legB", lb, 0, 0); _rot(P, "head", hx, hy, 0)
		"raijin":   # the sticks beat a rhythm; on a swing both rise and come down, the drum ring spins up
			var beat := sin(T * 2.4 + uid)
			var a1 := 0.15 * beat; var a2 := -0.15 * beat; var z1 := 0.0; var spin := 0.25
			if W:
				a1 = _mix(u, 0, -2.4, 0.5); a2 = a1; z1 = _mix(u, 0, 0.35, 0); lean = _mix(u, 0, -0.1, 0.12)
				spin = (0.25 + 2.5 * p) if ph == 1 else (3.0 if ph == 2 else 0.25 + 2.75 * (1.0 - p))
			_rot(P, "arm1", a1, 0, z1); _rot(P, "arm2", a2, 0, -z1)
			s.drum_a += spin / 60.0; _rot(P, "drums", 0, 0, s.drum_a)
		"kagutsu":   # the furnace door swings open for the whole pour
			var d := 0.0
			if W:
				if ph == 1: d = _ease(p); lean = -0.08 * d
				elif ph == 2: d = 1.0; lean = 0.06
				else: d = 1.0 - _ease(p); lean = 0.06 * (1.0 - p)
			if W and W.style == "slag": lean = _mix(u, 0, -0.16, 0.2)   # it heaves the gob out with its whole belly
			_rot(P, "door", 0, -1.9 * d, 0)
		"karasu":   # wings folded down and back; spread wide on the wind-up; beaten forward to throw the feathers
			var fold := [-1.2, 0.38]; var open := [0.15, -0.1]; var bt := [-0.25, -0.85]
			var k1 := 0.0; var kb := 0.0; var ax := 0.1 * sin(A.walk); var ay := 0.0; var az := 0.05
			if W and W.style == "feathers":
				if ph == 1: k1 = _ease(minf(1.0, p * 1.4))
				elif ph == 2: k1 = 1.0; kb = _ease(p)
				else: k1 = 1.0 - _ease(p); kb = 1.0 - _ease(p)
				lean = -0.06 * k1 + 0.1 * kb
			elif W:   # the naginata at the wall: a sweep like the mountain's
				if ph == 1: var q := _ease(p); az = lerpf(0.05, 1.2, q); ay = lerpf(0, 0.9, q); ax = 0.0
				elif ph == 2: az = lerpf(1.2, 0.7, p); ay = lerpf(0.9, -2.3, p * p); ax = 0.0; lean = 0.06 * p
				else: var q := _ease(p); az = lerpf(0.7, 0.05, q); ay = lerpf(-2.3, 0, q)
			for wn in [["wing1", 1.0], ["wing2", -1.0]]:
				var zr := lerpf(lerpf(fold[0], open[0], k1), bt[0], kb); var yr := lerpf(lerpf(fold[1], open[1], k1), bt[1], kb)
				_rot(P, wn[0], 0, wn[1] * yr, wn[1] * zr)
			_rot(P, "arm1", ax, ay, az)
		"ushioni":   # the ox head rears back to spit; at the wall the whole body rears and crashes down
			var ox := sin(T * 0.8 + uid) * 0.05
			if W:
				if W.style == "venom": ox = _mix(u, 0, -0.55, 0.3)
				else: lean = _mix(u, 0, -0.28, 0.12); ox = _mix(u, 0, -0.3, 0.2)
			_rot(P, "ox", ox, s.look * 0.6, 0)
		"mukuro":   # the nodachi: raised overhead, brought straight down along a line
			var bl := 0.06 * sin(A.walk)
			if W: bl = _mix(u, 0, -2.75, 0.12); lean = _mix(u, 0, -0.08, 0.14)
			_rot(P, "blade", bl, 0, 0)
			_rot(P, "kabuto", _mix(u, 0, -0.2, 0.15) if W else sin(T * 0.5 + uid) * 0.04, s.look, 0)
		"ozaru":   # the tail sways; the throw: load, cock it far back, whip it over; at a wall the claws snap and the tail stabs
			var a1 := 0.05 * sin(T * 0.9 + uid); var a2 := 0.08 * sin(A.walk); var rock := 0.0
			if W and W.style == "throw":
				if ph == 1:
					a1 = 0.18 * _ease(p / 0.3) if p < 0.3 else lerpf(0.18, -0.95, _ease((p - 0.3) / 0.7)); rock = 1.0 if p > 0.25 else 0.0; lean = -0.06 * _ease(p)
				elif ph == 2: a1 = lerpf(-0.95, 0.55, _ease(p)); lean = 0.08 * p; rock = 1.0 if p < 0.5 else 0.0
				else: a1 = lerpf(0.55, 0, _ease(p)); lean = 0.08 * (1.0 - p)
				a2 = 0.0
			elif W: a1 = _mix(u, 0, -0.5, 0.75); a2 = _mix(u, 0, -0.45, 0.3); lean = _mix(u, 0, -0.06, 0.1)
			_rot(P, "arm1", a1, 0, 0); _rot(P, "arm2", a2, 0, 0)
			if P.has("rock"): (P.rock as Node3D).scale = Vector3.ONE * (1.0 if rock > 0.0 else 0.001)
		"wanyudo":   # the wheel rolls with the ground; on the wind-up it rears back and spins up in place, then bursts forward
			if W:
				if ph == 1: lean = -0.18 * _ease(p); s.spin_x += p * 0.22
				elif ph == 2:
					lean = 0.1
					if e.at_wall: s.spin_x += 0.3
				else: lean = 0.1 * (1.0 - p)
			_rot(P, "rim", e.dist / e.scale / WAN_R + s.spin_x, 0, 0)
	return lean

func g_render(e: Foe, s: Dictionary, b: Dictionary) -> void:
	var G: Dictionary = e.def.g
	var W: Variant = film.W if _films(e) else s.sw if s.sw is Dictionary else s.hurl
	var A := g_curve(W); A.W = W; A.walk = (e.dist / e.scale) * float(G.get("om", PI / 6.0)); A.T = _sim_t() + idle_t
	_look(e, s)
	var lean := g_pose(e, s, b.parts, A)
	s.lean_v = KsU.damp(s.lean_v, lean, 12.0, 1.0 / 60.0)
	s.yaw_v = KsU.damp(s.yaw_v, KsU.ang_diff(W.yaw, e.yaw) if (W is Dictionary and A.ph < 3) else 0.0, 6.0, 1.0 / 60.0)
	b.root.rotation.x += s.lean_v; b.root.rotation.y += s.yaw_v   # turned toward the blow (sw.yaw)

# ------------------------------------------------------------------------------------------------------------------ render
## V6.2 Bosses.render: place every boss, pose its parts, hand dead ones to Frac (or topple them here until Frac exists).
func render() -> void:
	var T := _sim_t() + idle_t
	for uid in inst.keys():
		var b: Dictionary = inst[uid]
		var e: Foe = b.e
		if not e.alive or e.uid != b.uid or not (e.boss_state is Dictionary):
			_die(b); inst.erase(uid); continue
		b.x = e.x; b.y = e.y; b.z = e.z
		var s: Dictionary = e.boss_state
		var root: Node3D = b.root
		root.position = Vector3(e.x, e.y, e.z)
		root.rotation = Vector3(e.pitch * 0.5, e.yaw, 0.0)
		root.scale = Vector3.ONE * e.scale
		if _films(e): film.place(root)
		if e.id == "kagebo": kage_render(e, s, b)
		elif e.def.has("g"): g_render(e, s, b)
		var fx := int(round(clampf(e.flash, 0.0, 0.99) * 15.0)) | (16 if e.burn_t > 0.0 else 0) | (32 if e.slow_mul < 1.0 else 0)
		fx |= (15 << 6) if e.mark_amt > 0.0 else 0
		fx |= 1024   # a great engine is always terrifying
		if e.def.has("g") and e.def.g.get("ownGlow", false): fx |= 2048
		var buf: PackedFloat32Array = b.buf
		buf[0] = 1; buf[5] = 1; buf[10] = 1   # identity (the node carries the transform)
		buf[12] = 1; buf[13] = 1; buf[14] = 1; buf[15] = 1
		buf[16] = e.dist / e.scale; buf[17] = 1024.0 * fx; buf[18] = float(e.hide); buf[19] = 0.0   # no bend (bosses twisted when shot)
		RenderingServer.multimesh_set_buffer(b.mm.get_rid(), buf)
		var P: Dictionary = b.parts
		if P.has("head"): P.head.position.z = KsU.damp(P.head.position.z, 4.4 - (2.6 if s.withdraw_t > 0.0 or (s.hurl is Dictionary and not s.hurl.loosed) else 0.0), 6.0, 1.0 / 60.0)
		if P.has("pendulum"): P.pendulum.rotation.z = sin(T * 2.2) * 0.5
		if P.has("gun"):
			var t: Variant = s.aim_tower
			if t and s.aim_t > 0.0: P.gun.rotation.y = KsU.ang_lerp(P.gun.rotation.y, atan2(t.x - e.x, t.z - e.z) - e.yaw, 0.1)
			else: P.gun.rotation.y = KsU.ang_lerp(P.gun.rotation.y, 0.0, 0.05)
			_kick(e, s, P.gun, "gun", 1.1)
		if P.has("turret"):   # it looks about, and swings to whoever it is going to fire at
			var g: Variant = s.gun_to if s.gun_t > 0.0 else null
			P.turret.rotation.y = KsU.ang_lerp(P.turret.rotation.y, atan2(g.x - e.x, g.y - e.z) - e.yaw if g != null else sin(T * 0.5) * 0.8, 0.13 if g != null else 0.05)
			_kick(e, s, P.turret, "turret", 1.0)
			root.rotation.x -= 0.05 * s.kick * cos(P.turret.rotation.y)
		if e.id == "kikkosha" and s.hurl is Dictionary:   # it crouches on its legs, then bucks and the spikes fly off its back
			var u: float = g_curve(s.hurl).u
			root.scale.y *= _mix(u, 1.0, 0.8, 1.1); root.rotation.x += _mix(u, 0.0, 0.07, -0.1)
		if s.withdraw_t > 0.0 and randf() < 0.3: _fx(&"steam", [e.x + (randf() - 0.5) * 6, e.y + 2, e.z + (randf() - 0.5) * 6, 0.5])
		if e.id == "tekkosen" and randf() < 0.3:
			_fx(&"smoke", [e.x + sin(e.yaw) * 3 + (1.6 if randf() < 0.5 else -1.6), e.y + 9, e.z + cos(e.yaw) * 3, 1, 1.4, [0.15, 0.14, 0.14], 0.5, 2, 2])

## a gun kicks back along its barrel as it fires, and runs out again
func _kick(e: Foe, s: Dictionary, n: Node3D, part: String, far: float) -> void:
	var p: Array = _meta[e.id][part]; var a := n.rotation.y
	n.position = Vector3(p[0] - sin(a) * s.kick * far, p[1], p[2] - cos(a) * s.kick * far)
	s.kick = KsU.damp(s.kick, 0.0, 7.0, 1.0 / 60.0)

## batch 47: a dead boss falls to its knees, topples over and breaks open. Frac (FX thread) owns the real fracture: it gets the
## body in the pose it died in via Frac.boss(b); until then the body topples here and sinks away.
func _die(b: Dictionary) -> void:
	var x: float = b.x; var y: float = b.y; var z: float = b.z; var root: Node3D = b.root
	_sfx("bossDie", {"x": x, "z": z})
	var F := FoeMath.sys("Frac")
	if F and F.has_method("boss") and F.boss(b): return   # Frac frees the root a few frames later, when its pieces are ready
	var yaw := root.rotation.y
	falls.append({"root": root, "t": 0.0, "x": x, "y": y, "z": z, "yaw": yaw, "pitch0": root.rotation.x, "s": root.scale.x, "boom": false, "col": b.col})
	for i in 5:
		after(0.2 + i * 0.32, func():
			var r := 3.0 * root.scale.x
			_fx(&"sparks", [x + (randf() - 0.5) * r, y + r * (1.2 + randf()), z + (randf() - 0.5) * r, 16, 8, [4, 2.2, 0.8], 0.7, 0.1])
			_fx(&"fire", [x + (randf() - 0.5) * r, y + r, z + (randf() - 0.5) * r, 3, 1.6, 0.8]))

func _fall_step(dt: float) -> void:
	var keep := []
	for f in falls:
		f.t += dt
		var root: Node3D = f.root
		if not is_instance_valid(root): continue
		var t: float = f.t
		# knees (sinks a little), then over forwards
		var knee := _ease(_sat(t / 0.7)); var over := _sat((t - 0.6) / 1.0); over = over * over
		root.rotation.x = f.pitch0 + over * 1.45
		root.position.y = f.y - knee * 0.8 * f.s - _sat((t - 2.4) / 2.0) * 6.0 * f.s
		if t > 1.6 and not f.boom:
			f.boom = true
			var fx: float = f.x + sin(f.yaw) * 6.0 * f.s; var fz: float = f.z + cos(f.yaw) * 6.0 * f.s; var gy := _gy(fx, fz)
			for i in 7: _fx(&"explosion", [fx + (randf() - 0.5) * 6, gy + 1.2, fz + (randf() - 0.5) * 6, 3.2, "fire"])
			_ring(fx, gy + 0.2, fz, 10.0 * f.s, [3, 1.6, 0.7], 0.8, 1.6)
			_shake(1.2, fx, fz); _sfx("boomBig", {"x": fx, "z": fz, "size": 4})
		if t > 4.4: root.queue_free(); continue
		keep.append(f)
	falls = keep
