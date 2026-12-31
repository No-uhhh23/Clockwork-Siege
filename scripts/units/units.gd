extends Node
## Autoload `Units`: V6.2 section 17 UNITS (game.js 21187-22913) runtime, ported with V6.2's names in snake_case and every tuning
## number kept. Barracks squads (towers whose st.kind is 'units', and the spider vow's brood on traps), their automaton captain,
## blocking (foes held by a soldier stop: Foe.blocker), steering, patrols, formation behind the captain, solid bodies (separate,
## solid_push), the lava/water rescue (unstick), strikes (single / line / AoE / lunge / execute), ranged troops and the automaton's
## arms (unit_shoot), roamers (ninja, hounds, spiders), and the instanced drawing with V6.2's GPU gait.
## Models: assets/models/units/<type>.glb (+ .json: speed, scale, muzzle, arms, glow). Graded automatons are `acap_<arms>[@g]`.
## Ticking: towers call update_tower(t, dt) from Tower.update; Game.step_sim calls update(dt) (separate + unstick + Crowd + Guards)
## after Towers. Without Game (auto_tick on) this node runs step(dt) (+ Villagers) a frame while the battle is on; render() every frame.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Foe := preload("res://scripts/enemies/foe.gd")
@warning_ignore("shadowed_global_identifier") const FoeMath := preload("res://scripts/enemies/foe_math.gd")
@warning_ignore("shadowed_global_identifier") const Unit := preload("res://scripts/units/unit.gd")

const CAP_HP := 2.4
const CAP_DMG := 1.6
const LEAD_MUL := 1.12
const LEAD_CMD := 1.25
const LED_R := 15.0
const TOWER_SOLID := 2.6
const GAIT_OM := 3.0
const AUTO_FULL := 18
const STRIDE := 20
const PILOT_R := 1.15
const UNIT_SFX := {"zap": "zap", "ray": "railShot", "arrow": "bow", "rocket": "salvo", "rapid": "shot", "gun": "sniper", "orb": "cast", "star": "capStar", "fireball": "fireball", "voidcast": "voidcast", "bloodcast": "bloodcast"}
const SPD := {"shuriken": 30, "arrow": 55, "bullet": 110, "rocket": 26, "fireball": 21, "orb": 20, "void": 19, "blood": 24}

var list: Array = []
var auto_tick := true
var crowd := Crowd.new()
var royal: Variant = null         # batch 3: {x, z, t, mul, r} while the King's Throne has called every squad to a spot
var warp_n := 0
var sim_t := 0.0
var root3d: Node3D

var _types := {}                  # type -> merged UNIT_TYPES entry + model sidecar
var _kinds := {}                  # type -> KsHordeMesh, or null (no model)
var _sq := {}                     # tower -> per-squad timers (assign_t, volley_cd, meteor_t, sun_t, fy)
var _mat: ShaderMaterial
var _mat_big: ShaderMaterial   # the Colossus: he dissolves where he would hide the captain
var _casters := "all"             # V6.2 Q.casters
var _trap_mesh: Mesh
var auto_arms := {}
var form_arms := {}
var grade_s: Array = [1.45, 1.75, 2.05, 2.3]
var gait := {}
var hands := {}
var native_on := true             # KsTroops (native/src/ks_troops.cpp) for separate and solid_push when the extension is loaded; tests flip it
var _nat: Object = null
var _dry := false                 # this map has no river or lake: nothing to test (read once a step, _see_world)
var _W: Node = null
var _fast := false                # living troops nobody leads think in C++ (KsTroops.think)
var _q_roam := false
var _q_nat := false               # ... and this squad is one of those
var _q_shots: Object = null       # KsShots, looking at this step (a warrior's bullets, arrows, orbs and rockets leave in C++), or null
var _seen := false                # _see_world has run in this step
# what every troop of a squad asks for, worked out once a squad and step (_squad): nothing in it changes while its troops move
var _q_t: Variant = null; var _q_st: Variant = null
var _q_c: Variant = null; var _q_r0 := 0.0; var _q_led := false; var _q_rov: Variant = null; var _q_ro: Variant = null; var _q_det := false
var _q_cap := false; var _q_medic := 1.0; var _q_hymn := 1.0
var _q_volley := false; var _q_rate := 1.0; var _q_over := false; var _q_slow := false; var _q_tempo := 0.0
var _po := GamePath.Out.new()

func _ready() -> void:
	root3d = Node3D.new(); root3d.name = "UnitLayer"; add_child(root3d)
	var D := KsU.data()
	auto_arms = D.table("auto_arms"); form_arms = D.table("form_arms"); gait = D.table("unit_gait")
	var g: Variant = D.table("auto_grade_s")
	if g is Array and g.size() == 4: grade_s = g
	var ab: Variant = D.table("acap_bake")
	hands = ab.get("hands", {}) if ab is Dictionary else {}
	if ClassDB.class_exists(&"KsTroops"): _nat = ClassDB.instantiate(&"KsTroops")
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/ks_troop.gdshader")
	_mat.set_shader_parameter("use_instance_custom", true)
	Enemies.setup_mat(_mat)   # the fine wear texture
	_mat_big = _mat.duplicate(); _mat_big.shader = load("res://shaders/ks_troop_big.gdshader")
	add_child(KsHordeMesh.LateDraw.new(render, func() -> bool: return true))
	var perf := FoeMath.sys("Perf")
	if perf: _on_tier(null, perf.QUALITY.get(perf.key(), {})); _on_look(perf.look)
	var bus := KsU.node("Bus")
	if bus:
		bus.on("perfTier", func(k = null, q = null, _c = null): _on_tier(k, q))
		bus.on("perfLook", func(L = null, _b = null, _c = null): _on_look(L))
		bus.on("possessCommand", func(t = null, _b = null, _c = null): command(t))
		bus.on("possessExit", func(t = null, _b = null, _c = null): if t != null and _cmd() == t: end_command(t))

# ------------------------------------------------------------------------------------------------------------- the captain leads
## V6.2 Possess.enter for a barracks (batch 7/34): the captain fights on foot at the head of the squad, in its automaton's place.
## Captain.cmd / Possess.captain_unit / Possess.rally_override are V6.2's names (set as metadata until those ports declare them).
## Without the pilot rig (Captain thread, V6.2 PA) the automaton is drawn where he walks and his own body is hidden.
func _cmd() -> Variant:
	var C := _C(); return KsU.g(C, &"cmd") if C else null

func command(t: Variant) -> void:
	var C := _C(); var P := _P()
	if C == null or P == null or t == null: return
	if C.mode == "tower" or C.in_tower != null: C.in_tower = null
	C.mode = "idle"; C.leap = {}
	if t.cap_unit == null: sync_tower(t, true)
	var u: Unit = t.cap_unit
	if u and not u.dead:
		C.x = u.x; C.z = u.z; C.yaw = u.yaw; u.release_all()
	C.y = KsU.ground_y(C.x, C.z)
	KsU.s(C, &"cmd", t)
	KsU.s(P, &"captain_unit", u)
	if not C.ctl and C.has_method(&"take_control"): C.take_control()
	if C.get("rig") and C.rig.g: C.rig.g.visible = u == null or u.dead
	KsU.fx(&"ring", [C.x, C.y + 0.2, C.z, 3.2, [1.2, 2.2, 3.4], 0.45])
	KsU.emit("squadCommand", t, true)

## V6.2 Possess.endCommand: the automaton steps back in where he stood
func end_command(t: Variant) -> void:
	var C := _C(); var P := _P()
	if C: KsU.s(C, &"cmd", null)
	if P: KsU.s(P, &"rally_override", null)
	var u: Variant = _captain_unit()
	if u and t and t.cap_unit == u: u.x = C.x; u.z = C.z; u.yaw = C.yaw; u.spawn_t = 0.0
	if P: KsU.s(P, &"captain_unit", null)
	if C and C.get("rig") and C.rig.g: C.rig.g.visible = true
	KsU.emit("squadCommand", t, false)

## per step while he leads: RMB (held) rallies the squad on him (V6.2 Captain.updateControl), overdrives too
func _update_command() -> void:
	var t: Variant = _cmd()
	if t == null: return
	var C := _C(); var P := _P()
	if P == null or P.active != t or not t.form:
		end_command(t); return
	var inp: Dictionary = C.inp if C.get("inp") is Dictionary else {}
	var rally: bool = bool(inp.get("aim", false)) or float(P.od_t) > 0
	KsU.s(P, &"rally_override", {"x": C.x, "z": C.z} if rally else null)
	if inp.get("aim_down", false) and not KsU.g(self, &"_rally_was", false):
		KsU.fx(&"ring", [C.x, C.y + 0.2, C.z, 3, [2.6, 1.8, 0.8], 0.4]); KsU.sfx("rally", {"possessed": true})
	set_meta(&"_rally_was", bool(inp.get("aim_down", false)))
	var u: Variant = _captain_unit()
	if u and C.get("rig") and C.rig.g and KsU.g(C, &"pilot", null) == null: C.rig.g.visible = u.dead   # (driving the automaton's own rig: it stays shown)

func _process(dt: float) -> void:
	var B := FoeMath.sys("Battle")
	if auto_tick and B and B.active and dt > 0.0: step(minf(dt, 0.1))

## V6.2 SIM_SYS 'units' + 'crowd' (after Towers, before Combat): Units.separate + unstick, then Crowd.update. Game.step_sim calls this.
func update(dt: float) -> void:
	sim_t += dt
	if not _seen: _see_world()
	_update_command()
	separate(); unstick(dt)
	_seen = false
	crowd.update(dt)
	KsU.call_sys("Guards", &"update", [dt])

## on its own (tests, no Game): update + Villagers (Game's SIM_SYS ticks Villagers itself)
func step(dt: float) -> void:
	update(dt)
	KsU.call_sys("Villagers", &"update", [dt])

# ------------------------------------------------------------------------------------------------------------- data
## UNIT_TYPES[k] (data/unit_types.json) merged with the model's sidecar (acap_<arms>[@g] carry speed, scale, muzzle, arms, glow)
func ty(k: String) -> Dictionary:
	if _types.has(k): return _types[k]
	var t: Dictionary = {}
	var base: Variant = KsU.data().entry("unit_types", k)
	if base is Dictionary:
		for key in base: if key != "geo": t[key] = base[key]
	var meta: Dictionary = KsU.data().model_meta("units", k)
	for key in meta: t[key] = meta[key]
	if not t.has("speed"): t.speed = 4.5
	if not t.has("scale"): t.scale = 1.0
	_types[k] = t
	return t

func auto_grade(t: Variant) -> int:
	if t == null or not KsU.g(t, &"form"): return 3
	if KsU.g(t, &"god_on", false): return 3
	var lv := int(KsU.g(t, &"level", 0))
	if lv >= 4: return 3 if (t.ups() if t.has_method(&"ups") else 0) >= AUTO_FULL else 2
	return 1 if lv >= 3 else 0

func auto_arms_of(t: Variant) -> Dictionary:
	var id: String = form_arms.get(KsU.g(t, &"form", ""), "spear") if t else "spear"
	var A: Variant = auto_arms.get(id, auto_arms.get("spear"))
	return A if A is Dictionary else {"id": "spear", "melee": 1}

func cap_arms(u: Unit) -> Variant:
	var A: Variant = auto_arms.get(ty(u.type).get("arms", ""))
	return A if A is Dictionary and not A.get("melee") else null

func cap_type_of(t: Variant) -> String:
	var g := auto_grade(t)
	return "acap_" + str(auto_arms_of(t).get("id", "spear")) + ("@" + str(g) if g < 3 else "")

func rad(u: Unit) -> float:
	if u.r <= 0.0:
		var k := 0.62 if u.type == "hound" else (0.5 if u.type == "colossus" or u.type == "spider" else 0.4)
		u.r = k * float(ty(u.type).scale)
	return u.r

func _units_of(t: Variant) -> Dictionary:
	var st: Variant = KsU.g(t, &"st", {})
	return st.get("units", {}) if st is Dictionary and st.get("units") is Dictionary else {}

func _sqd(t: Variant) -> Dictionary:
	if not _sq.has(t): _sq[t] = {"assign_t": 0.0, "volley_cd": 0.0, "meteor_t": NAN, "sun_t": NAN, "fy": NAN}
	return _sq[t]

func _P() -> Node: return FoeMath.sys("Possess")
func _C() -> Node: return FoeMath.sys("Captain")
func _E() -> Node: return FoeMath.sys("Enemies")
func _captain_unit() -> Variant:
	var P := _P(); return KsU.g(P, &"captain_unit") if P else null
func _rally_override() -> Variant:
	var P := _P(); return KsU.g(P, &"rally_override") if P else null
func _global_detect() -> bool:
	var B := FoeMath.sys("Battle"); return bool(B.global_detect) if B else false
func _cap_alive() -> bool:
	var C := _C(); return C != null and C.get("rig") != null and C.alive()

# ------------------------------------------------------------------------------------------------------------- squads
func clear() -> void:
	for u: Unit in list: u.release_all()
	list.clear(); _sq.clear(); royal = null
	for k in _kinds:
		if _kinds[k]: _kinds[k].clear()

func remove_tower(t: Variant) -> void:
	for u: Unit in t.units: u.release_all()
	if t.cap_unit:
		t.cap_unit.release_all()
		_clear_captain_unit(t.cap_unit)
	list = list.filter(func(u): return u.tower != t)
	t.units = []; t.cap_unit = null
	_sq.erase(t)

func _clear_captain_unit(u: Unit) -> void:
	var P := _P()
	if P and KsU.g(P, &"captain_unit") == u: KsU.s(P, &"captain_unit", null)

func _tint(t: Variant) -> Vector3:
	var v: Variant = KsU.g(t, &"vow")
	if not v: return Vector3.ONE
	var V: Variant = KsU.data().entry("vows", v)
	var pal: Variant = KsU.data().table("palette")
	var fin: Variant = V.get("fin") if V is Dictionary else null
	var lac: Variant = pal.get(fin, {}).get("lac") if pal is Dictionary and fin and pal.get(fin) is Dictionary else null
	if not (lac is String): return Vector3.ONE
	return Vector3.ONE.lerp(KsU.lin(lac), 0.45)

## every barracks squad is led by an automaton in its line's arms (batch 34; batch 40: at the barracks' grade)
func sync_cap(t: Variant, keep_hp := false) -> void:
	var st: Dictionary = t.st
	if not (st.get("kind") == "units" and st.get("units") is Dictionary):
		if t.cap_unit: remove_cap(t)
		return
	var type := cap_type_of(t)
	if t.cap_unit and t.cap_unit.type != type: remove_cap(t)
	if not t.cap_unit:
		var nu := Unit.new(t, type, -1); nu.cap = true; t.cap_unit = nu; list.append(nu); _at_foot(nu, t)
	var u: Unit = t.cap_unit; var U: Dictionary = st.units
	var frac := u.hp / u.max_hp if u.max_hp > 0 else 1.0
	u.max_hp = float(U.get("hp", 100)) * CAP_HP * float(t.hp_scale) * (1.5 if t.possessed else 1.0)
	u.hp = maxf(1.0, frac * u.max_hp) if keep_hp else u.max_hp
	u.tint = _tint(t)

func remove_cap(t: Variant) -> void:
	var u: Unit = t.cap_unit
	if not u: return
	u.release_all(); list.erase(u); _clear_captain_unit(u); t.cap_unit = null

func sync_tower(t: Variant, keep_hp := false) -> void:
	var st: Variant = t.st
	if not (st is Dictionary and st.get("units") is Dictionary):
		if t.units.size() or t.cap_unit: remove_tower(t)
		return
	var U: Dictionary = st.units
	var n := int(U.get("n", 1))
	var mix: Variant = U.get("mix")
	var type_at := func(i: int) -> String: return str(mix[i % mix.size()]) if mix is Array and mix.size() else str(U.get("type", "spear"))
	for i in t.units.size():
		if t.units[i].type != type_at.call(i): remove_tower(t); break
	while t.units.size() > n:
		var u: Unit = t.units.pop_back(); u.release_all(); list.erase(u)
	while t.units.size() < n:
		var u := Unit.new(t, type_at.call(t.units.size()), t.units.size()); t.units.append(u); list.append(u); _at_foot(u, t)
	if not t.rally: default_rally(t)
	var tint := _tint(t)
	for u: Unit in t.units:
		var frac := u.hp / u.max_hp if u.max_hp > 0 else 1.0
		u.max_hp = float(U.get("hp", 100)) * float(t.hp_scale) * (1.5 if t.possessed else 1.0)
		u.hp = maxf(1.0, frac * u.max_hp) if keep_hp else u.max_hp
		u.tint = tint
	sync_cap(t, keep_hp)
	layout_posts(t)

## a new warrior steps out at the foot of the barracks, not in the middle of it
func _at_foot(u: Unit, t: Variant) -> void:
	var a: float = atan2(t.x, t.z) + (u.slot - 0.5 * (int(t.st.units.get("n", 1)) - 1)) * 0.45
	u.x = t.x + sin(a) * (TOWER_SOLID + 0.6); u.z = t.z + cos(a) * (TOWER_SOLID + 0.6); u.yaw = a

## the squad's watch: a post just outside the tower (or where the player set the rally flag)
func default_rally(t: Variant) -> void:
	var r := KsU.hyp(t.x, t.z); if r == 0: r = 1.0
	t.rally = {"x": t.x + t.x / r * 4.2, "z": t.z + t.z / r * 4.2, "def": true}

## batch 7: the captain leads the squad on foot while he commands it from inside
func led(t: Variant) -> bool:
	var C := _C(); var P := _P()
	return C != null and P != null and KsU.g(C, &"cmd") == t and P.active == t and not P.remote

func area_center(t: Variant) -> Variant:
	if royal and t.st.get("kind") == "units": return royal
	var P := _P()
	if t.possessed and P and P.active == t and _rally_override(): return _rally_override()
	if led(t): return {"x": _C().x, "z": _C().z}
	return t.rally if t.rally and not t.rally.get("def", false) else {"x": t.x, "z": t.z}

func area_r(t: Variant) -> float:
	if royal and t.st.get("kind") == "units": return maxf(t.range_(), float(royal.r))
	return maxf(LED_R, t.range_() * 0.8) if led(t) else t.range_()

## batch 26: a loose, living crowd behind the captain
func follow_spot(u: Unit, t: Variant) -> Vector2:
	var C := _C()
	if u.fol.is_empty(): u.fol = {"a": randf() * 2 - 1, "r": randf(), "ph": randf() * TAU, "w": 0.22 + randf() * 0.3}
	var F := u.fol; var n := maxi(1, t.units.size()); var k := maxi(0, u.slot); var T := sim_t
	var ring := k / 6; var in_ring := mini(6, n - ring * 6); var j := k % 6
	var big := float(ty(u.type).scale)
	var a: float = ((j + 0.5) / in_ring - 0.5) * minf(2.6, 0.75 * in_ring) + F.a * 0.22 + sin(T * F.w + F.ph) * 0.2
	var r: float = (2.5 + ring * 1.9 + F.r * 1.1 + sin(T * F.w * 1.4 + F.ph * 2) * 0.45) * (0.75 + 0.25 * big) * (1.35 if KsU.g(C, &"pilot", null) != null else 1.0)
	var fy: float = _sqd(t).fy
	var dir: float = (C.yaw if is_nan(fy) else fy) + PI + a
	return Vector2(C.x + sin(dir) * r, C.z + cos(dir) * r)

## batch 26: soldiers are solid: no two stand in the same place, and they step round the captain
func separate() -> void:
	var cu: Variant = _captain_unit()
	if native_on and _nat:
		var Cn := _C()
		var con: bool = _cap_alive() and Cn.mode != "tower" and Cn.mode != "leap"
		_nat.separate(list, cu, self, con, Cn.x if con else 0.0, Cn.z if con else 0.0, 1.25 if con and KsU.g(Cn, &"pilot", null) != null else 0.45)
		return
	var L: Array = []
	for u: Unit in list:
		if not u.dead and not (u.leap_t > 0) and (not u.cap or cu != u): L.append(u)
	for i in L.size():
		var a: Unit = L[i]; var ra := rad(a)
		for k in range(i + 1, L.size()):
			var b: Unit = L[k]; var m := ra + rad(b); var dx := b.x - a.x; var dz := b.z - a.z
			if dx > m or dx < -m or dz > m or dz < -m: continue
			var d := KsU.hyp(dx, dz)
			if d >= m: continue
			var nx: float; var nz: float
			if d < 1e-3: var g := float((i * 7 + k * 13) % 628) / 100.0; nx = sin(g); nz = cos(g); d = 0.0
			else: nx = dx / d; nz = dz / d
			var wa := 0.15 if a.held.size() else 1.0; var wb := 0.15 if b.held.size() else 1.0; var push := (m - d) / (wa + wb)
			a.x -= nx * push * wa; a.z -= nz * push * wa; b.x += nx * push * wb; b.z += nz * push * wb
	var C := _C()
	if _cap_alive() and C.mode != "tower" and C.mode != "leap":
		var cr := 1.25 if KsU.g(C, &"pilot", null) != null else 0.45
		for u: Unit in L:
			var m := cr + rad(u); var dx: float = u.x - C.x; var dz: float = u.z - C.z
			if dx > m or dx < -m or dz > m or dz < -m: continue
			var d := KsU.hyp(dx, dz)
			if d >= m: continue
			var nx := dx / d if d > 1e-3 else sin(u.yaw); var nz := dz / d if d > 1e-3 else cos(u.yaw)
			u.x = C.x + nx * m; u.z = C.z + nz * m

static func _wet(x: float, z: float) -> bool:
	var W := FoeMath.sys("World")
	return W != null and W.has_method(&"wet_at") and W.wet_at(x, z, 0.3) and not W.on_bridge(x, z)

## the parts of the world troops test every step, read once (rivers and lakes; the solids KsTroops.push goes round)
func _see_world() -> void:
	_seen = true
	_W = FoeMath.sys("World")
	_dry = _W == null or not _W.has_method(&"wet_at") or ("rivers" in _W and _W.rivers.is_empty() and _W.lakes.is_empty())
	_fast = native_on and _nat != null and _W != null and "rivers" in _W and Enemies.native_on
	var CB := KsU.combat()
	_q_shots = CB.look() if _fast and CB and CB.has_method(&"look") else null
	if not (native_on and _nat): return
	var a := PackedFloat64Array()
	var TW := FoeMath.sys("Towers")
	if TW:
		for t in TW.list: if t.form: a.append(t.x); a.append(t.z); a.append(TOWER_SOLID)
	var M: Variant = KsU.g(_W, &"map")
	if M is Dictionary:
		for g in M.get("rocks", []): a.append(g[0]); a.append(g[1]); a.append(g[2])
		for g in M.get("groves", []): a.append(g[0]); a.append(g[1]); a.append(g[2] * 0.85)
	var CS := FoeMath.sys("Castle")
	var wall: bool = CS != null and CS.has_method(&"wall_r")
	_nat.set_solids(a, CS.wall_r() if wall else -1.0, CS.outer_r() if wall and CS.has_method(&"sec_idx") else -1e9, _W if _W and "rivers" in _W else null, self, _E())

## batch 26: steered, not on rails: eased speed, own pace, slows on arrival; batch 27: slides along a shore
func steer(u: Unit, gx: float, gz: float, sp: float, dt: float, stop_r: float) -> float:
	var dx := gx - u.x; var dz := gz - u.z; var d := KsU.hyp(dx, dz)
	if u.pace < 0: u.pace = 0.9 + randf() * 0.2
	var vx := 0.0; var vz := 0.0
	if d > stop_r:
		var v := sp * u.pace * minf(1.0, (d - stop_r) / 1.4 + 0.15); vx = dx / d * v; vz = dz / d * v
	var k := minf(1.0, dt * (7.0 if d > stop_r else 9.0))
	u.vx += (vx - u.vx) * k; u.vz += (vz - u.vz) * k
	var nx := u.x + u.vx * dt; var nz := u.z + u.vz * dt
	if _dry or not _wet(nx, nz) or _wet(u.x, u.z): u.x = nx; u.z = nz
	elif not _wet(nx, u.z): u.x = nx; u.vz = 0.0
	elif not _wet(u.x, nz): u.z = nz; u.vx = 0.0
	else: u.vx = 0.0; u.vz = 0.0
	return KsU.hyp(u.vx, u.vz)

## batch 27: nothing of the barracks may stay in lava or water
func dry_near(u: Unit) -> Dictionary:
	if not u.dry.is_empty() and u.dry.t > sim_t: return u.dry
	var W := FoeMath.sys("World")
	var best: Variant = null
	var r := 1
	while r <= 16 and best == null:
		var bd := 1e9
		for i in 16:
			var a := i / 16.0 * TAU + r * 0.37; var x := u.x + sin(a) * r; var z := u.z + cos(a) * r
			if _wet(x, z) or (W.wet_at(x, z, 0.9) and not W.on_bridge(x, z)): continue
			var t: Variant = u.tower
			var dd := KsU.hyp(x - t.x, z - t.z) if t else 0.0
			if dd < bd: bd = dd; best = {"x": x, "z": z}
		r += 1
	if best == null: best = {"x": float(KsU.g(u.tower, &"x", 0.0)), "z": float(KsU.g(u.tower, &"z", 0.0))}
	best.t = sim_t + 0.6; u.dry = best
	return best

func unstick(dt: float) -> void:
	if _dry: return
	var cu: Variant = _captain_unit()
	for u: Unit in list:
		if u.dead or u.leap_t > 0 or (u.cap and cu == u): continue
		if not _wet(u.x, u.z): u.wet_t = 0.0; continue
		u.wet_t += dt
		var p := dry_near(u); var dx: float = p.x - u.x; var dz: float = p.z - u.z; var d := KsU.hyp(dx, dz)
		if d == 0: d = 1.0
		var k := minf(1.0, (7.0 + 5.0 * maxf(0.0, u.wet_t - 1.5)) * dt / d)   # batch 35: it wades out, never a jump
		u.x += dx * k; u.z += dz * k; u.yaw = atan2(dx, dz)
		if u.wet_t > 1.5 and randf() < dt * 8: KsU.fx(&"smoke", [u.x, u.y + 0.4, u.z, 1, 0.6, [0.6, 0.6, 0.62], 0.4, 0.5, 0.3])
		u.y = KsU.ground_y(u.x, u.z)

func set_rally(t: Variant, x: float, z: float) -> bool:
	if KsU.hyp(x - t.x, z - t.z) > t.range_() + 1: return false
	var W := FoeMath.sys("World")
	if W and W.wet_at(x, z, 0.5) and not W.on_bridge(x, z): return false
	t.rally = {"x": x, "z": z}
	layout_posts(t)
	KsU.fx(&"ring", [x, KsU.ground_y(x, z) + 0.2, z, 2.5, [2.5, 1.8, 0.8], 0.6])
	return true

func layout_posts(t: Variant) -> void:
	var r: Variant = t.rally
	if not r: return
	var n: int = t.units.size()
	var out := atan2(r.z - t.z, r.x - t.x)
	for u: Unit in t.units:
		var k := u.slot - (n - 1) / 2.0
		var a := out + PI / 2; var sp := 1.1 if n > 3 else 1.5
		u.home_x = r.x + cos(a) * k * sp; u.home_z = r.z + sin(a) * k * sp
		u.home_yaw = atan2(r.x - t.x, r.z - t.z)
	if t.cap_unit:
		var u: Unit = t.cap_unit
		u.home_x = r.x - cos(out) * 1.5; u.home_z = r.z - sin(out) * 1.5; u.home_yaw = atan2(r.x - t.x, r.z - t.z)

## who goes where: every free warrior takes the unclaimed foe in the area nearest the castle (route left)
func assign(t: Variant, dt: float, units: Array) -> void:
	var S := _sqd(t)
	S.assign_t -= dt
	if S.assign_t > 0: return
	S.assign_t = 0.15
	var c: Variant = area_center(t); var R0 := area_r(t)
	var detect: bool = bool(t.st.get("detect", false)) or _global_detect()
	if not led(t): _assign_first(units, c, R0, detect); return
	var cand: Array = []
	for e: Foe in _E().in_radius(c.x, c.z, R0):
		if e.kite or e.untargetable: continue
		if e.smoke and e.reveal_t <= 0 and not detect: continue
		cand.append(e)
	var C := _C()
	cand.sort_custom(func(a, b): return KsU.hyp(a.x - C.x, a.z - C.z) < KsU.hyp(b.x - C.x, b.z - C.z))
	var claimed := {}
	for u: Unit in units:
		if not u.dead and KsU.alive(u.target) and u.held.size(): claimed[u.target] = claimed.get(u.target, 0) + 1
	for u: Unit in units:
		if u.dead: u.target = null; continue
		if u.held.size() and KsU.alive(u.target): continue
		var pick: Variant = null
		for e in cand:
			if not claimed.has(e): pick = e; break
		if pick == null and cand.size(): pick = cand[0]
		u.target = pick
		if pick: claimed[pick] = claimed.get(pick, 0) + 1

## assign by the shortest way left to the castle: the first foes in reach (on foot, seen) that no squadmate holds, one each;
## when there are fewer foes than free warriors, the rest join in on the very first
func _assign_first(units: Array, c: Variant, R0: float, detect: bool) -> void:
	var E := _E(); var held := {}; var free: Array = []
	for u: Unit in units:
		if u.dead: u.target = null
		elif u.held.size() and KsU.alive(u.target): held[u.target] = true
		else: free.append(u)
	if free.is_empty(): return
	var L: Array = E.firsts(c.x, c.z, R0, free.size(), detect, held)
	var rest: Variant = E.find(c.x, c.z, R0, "first", {"detect": detect, "ground": true}) if L.size() < free.size() else null
	for i in free.size(): free[i].target = L[i] if i < L.size() else rest

## the squad's shared numbers for this step (again if its tower's stats were rebuilt halfway: a star earned by a blow)
func _squad(t: Variant) -> void:
	var st: Dictionary = t.st
	_q_t = t; _q_st = st
	_q_c = area_center(t); _q_r0 = area_r(t); _q_led = led(t); _q_rov = _rally_override()
	_q_ro = royal if royal and st.get("kind") == "units" else null
	_q_det = st.get("detect", false) or _global_detect()
	_q_cap = _cap_alive() and KsU.g(_C(), &"pilot", null) == null
	var AR := FoeMath.sys("Armory") if _q_cap else null
	if AR and not AR.has_method(&"power"): AR = null
	_q_medic = 3.0 if AR and AR.power("medic") > 0 else 1.0
	_q_hymn = 1.3 if AR and AR.power("hymn") > 0 else 1.0
	_q_over = t.over_t > 0; _q_slow = t.time_slow_t > 0; _q_tempo = t.tempo
	_q_rate = t.rate_mul()
	_q_nat = _fast
	_q_roam = true if st.units.get("roam") else false
	if _q_nat: _squad_nat(t, st.units)

## the same numbers for KsTroops.think, in KsTroops.squad's order
func _squad_nat(t: Variant, U: Dictionary) -> void:
	var R: Variant = U.get("ranged"); var rg := R is Dictionary; var C := _C(); var fx: Dictionary = t.fx; var P := _P()
	# whom it follows (_think's order): a royal order, the captain's rally point (only the squad he sits with: the others stay native too), himself
	var ld := 3 if _q_ro else (2 if _q_rov and t.possessed and P.active == t else (1 if _q_led and not _q_rov else 0)); var at: Variant = _q_ro if ld == 3 else (_q_rov if ld == 2 else null)
	_nat.squad(PackedFloat64Array([_q_c.x, _q_c.z, _q_r0, _q_rate, float(U.get("rate", 1)), float(U.get("reach", 1.6)), 0.0,
		float(U.aoe) if U.get("aoe") else 0.0, float(U.standoff) if U.get("standoff") else 0.0, 1.3 if t.possessed else 1.0, int(U.get("block", 0)),
		1.0 if rg else 0.0, 1.0 if rg and R.get("volley") else 0.0, 1.0 if _q_volley else 0.0, float(R.range) if rg else 0.0, float(R.spin) if rg and R.get("spin") else 0.0,
		1.0 if fx.get("flameAura") or fx.get("steamCone") else 0.0, 1.0 if _q_cap else 0.0, _q_medic, C.x if _q_cap else 0.0, C.z if _q_cap else 0.0,
		float(ld), at.x if at else 0.0, at.z if at else 0.0, C.yaw if ld == 1 else 0.0, float(KsU.g(t.plot, &"i", 0)) if ld == 3 else 0.0]))
	_nat.weapon(_q_shots, t, R, ty(U.type), fx, _q_det, SPD)

## Unit.t_spd / t_scl / t_arms, once a unit
func _new_type(u: Unit) -> void:
	var T := ty(u.type)
	u.t_spd = float(T.speed); u.t_scl = float(T.scale); u.t_arms = u.cap and cap_arms(u) != null

## KsTroops.think's rare cases
func _new_patrol(u: Unit) -> void:
	u.pat_t = 2.5 + randf() * 3.5
	var pp := _pat_spot(_q_c.x, _q_c.z, _q_r0 * 0.78, 0.25, 0.75)
	u.pat_x = pp.x; u.pat_z = pp.y

func _hold_more(u: Unit, block_cap: int) -> void:
	for e: Foe in _E().in_radius(u.x, u.z, 1.6 + float(u.tower.st.units.get("reach", 1.5)) * 0.4):
		if u.held.size() >= block_cap: break
		if e.blocker or e.kite or e.hop_t > 0 or e.boss or e.charm_t > 0: continue
		if e.smoke and e.reveal_t <= 0 and not _q_det: continue
		e.blocker = u; e.block_t = 0.0; u.held.append(e)

## batch 36: on a big foe each soldier takes its own place along the body
func _big_spot(u: Unit, tgt: Foe, ax: float, az: float, reach: float) -> PackedFloat64Array:
	var CB := KsU.combat()
	if u.body_e != tgt: u.body_e = tgt; u.body_a = 0.1 + randf() * 0.8
	var Pt: Vector3 = CB.hull_pt(tgt, u.body_a, 0, 0); var syw := sin(tgt.yaw); var cyw := cos(tgt.yaw)
	var side := 1.0 if (u.x - Pt.x) * cyw - (u.z - Pt.z) * syw >= 0 else -1.0
	var w2: float = CB.hull(tgt).r + reach * 0.6
	return PackedFloat64Array([Pt.x + (ax - tgt.x) + cyw * side * w2, Pt.z + (az - tgt.z) - syw * side * w2])

func _outer_push_u(u: Unit, r: float, gx: float, gz: float) -> void:
	_outer_push(u, r, gx, gz, KsU.hyp(u.x, u.z), FoeMath.sys("Castle"))

func update_tower(t: Variant, dt: float) -> void:
	var st: Dictionary = t.st; var U: Variant = st.get("units"); var fx: Dictionary = t.fx
	if not (U is Dictionary): return
	if not _seen: _see_world()
	if t.units.size() != int(U.get("n", 1)) or (st.get("kind") == "units" and t.cap_unit == null): sync_tower(t, true)
	var S := _sqd(t)
	var P := _P(); var C := _C()
	var manual: bool = t.possessed and P != null and P.active == t
	var E := _E()
	var volley := false
	var R: Variant = U.get("ranged")
	if R is Dictionary and R.get("volley"):
		S.volley_cd -= dt * t.rate_mul()
		if S.volley_cd <= 0:
			var rx: float = t.rally.x if t.rally else t.x; var rz: float = t.rally.z if t.rally else t.z
			if E.find(rx, rz, float(R.range), "first", {"detect": st.get("detect", false)}): volley = true; S.volley_cd = 1.0 / float(R.rate)
	var cu: Unit = t.cap_unit
	var al: KsMate = ally if ally and ally.post == t else null
	var cap_in: bool = cu != null and (al != null or _captain_unit() == cu)
	t.lead_mul = LEAD_CMD if (C and KsU.g(C, &"cmd") == t) else (LEAD_MUL if cu and not cu.dead and not cap_in else 1.0)
	var cap_free: bool = cu != null and not cap_in
	if led(t): S.fy = C.yaw if is_nan(S.fy) else KsU.ang_approach(S.fy, C.yaw, dt * 1.7)
	else: S.fy = NAN
	if not U.get("roam"): assign(t, dt, t.units + [cu] if cap_free else t.units)
	elif cap_free: assign(t, dt, [cu])
	_q_volley = volley
	_squad(t)
	for u: Unit in t.units:
		var px := u.x; var pz := u.z; var dd := u.dead
		update_unit(u, t, dt, volley, manual); no_warp(u, px, pz, dd, dt)
	var anyone: bool = (fx.get("unitMeteor") or fx.get("unitSun")) and t.units.any(func(q): return not q.dead)
	# batch 31: Vow of Falling Stars
	if fx.get("unitMeteor") and R is Dictionary and anyone:
		var M: Dictionary = fx.unitMeteor
		S.meteor_t = (float(M.every) if is_nan(S.meteor_t) else S.meteor_t) - dt * t.rate_mul()
		if S.meteor_t <= 0:
			var c: Variant = area_center(t)
			var e: Foe = E.find(c.x, c.z, maxf(t.range_(), float(R.range)), "strong", {"detect": st.get("detect", false) or _global_detect()})
			if e:
				S.meteor_t = float(M.every)
				var gy := KsU.ground_y(e.x, e.z); var d: float = float(R.dmg) * t.dmg_mul() * float(M.mult)
				KsU.combat().fire({"kind": "fireball", "x": e.x + 7, "y": gy + 36, "z": e.z - 5, "tx": e.x, "ty": gy, "tz": e.z, "shell": true, "ground": true, "speed": 40.0, "arc": 2.5, "dmg": d, "dtype": "fire", "src": t,
					"splash": float(M.r), "st": {"burn": [16, 3]}, "fx": {"fireField": {"r": 2.6, "dur": 3, "dps": 30}, "rocketBoom": true}, "trail": "fire", "scl": 3.2})
				KsU.fx(&"glow", [e.x, gy + 0.3, e.z, float(M.r) * 1.3, [4, 1.6, 0.4], 0.9])
			else: S.meteor_t = 0.5
	# batch 47: Vow of the Black Sun (Towers.black_sun; until Dec 24 this called a BlackSun that isn't there, and no sun ever fell)
	var tws := FoeMath.sys("Towers") if fx.get("unitSun") else null
	if tws and R is Dictionary and anyone:
		var SN: Dictionary = fx.unitSun
		S.sun_t = (float(SN.every) * 0.5 if is_nan(S.sun_t) else S.sun_t) - dt * t.rate_mul()
		if S.sun_t <= 0:
			var c: Variant = area_center(t)
			var e: Foe = E.find(c.x, c.z, maxf(t.range_(), float(R.range)), "strong", {"detect": st.get("detect", false) or _global_detect()})
			var u: Unit = null
			for q: Unit in t.units: if not q.dead: u = q; break
			if e and u:
				S.sun_t = float(SN.every)
				tws.black_sun.drop({"src": t, "from": Vector3(u.x, u.y + 2, u.z), "x": e.x, "z": e.z, "r": float(SN.r) * 0.85, "dmg": float(R.dmg) * t.dmg_mul() * float(SN.mult), "k": 0.4, "fly": 0.3, "hang": 0.5, "arc": 1.2, "lift": 0.55, "small": true})
				u.lunge_t = 0.5
			else: S.sun_t = 0.5
	if cu:
		if al: cu.x = al.x; cu.z = al.z; cu.y = al.y; cu.release_all()
		elif cap_in: cu.x = C.x; cu.z = C.z; cu.y = C.y; cu.yaw = C.yaw; cu.release_all()
		else:
			var px := cu.x; var pz := cu.z; var dd := cu.dead
			if _q_volley: _q_volley = false; _squad(t)   # (the volley is the warriors')
			update_unit(cu, t, dt, false, manual); no_warp(cu, px, pz, dd, dt)
	if volley: KsU.sfx("volley", {"x": t.x, "z": t.z, "tower": t, "possessed": t.possessed})
	if fx.get("globalDetect"):
		var B := FoeMath.sys("Battle")
		if B: B.global_detect = true

## batch 35: no troop moves further in one step than a sprint allows (a respawn is the only exception)
func no_warp(u: Unit, px: float, pz: float, was_dead: bool, dt: float) -> void:
	if was_dead or u.dead or not (dt > 0): return
	var dx := u.x - px; var dz := u.z - pz; var d := KsU.hyp(dx, dz); var mx := 34.0 * dt + 0.06
	if d > mx: u.x = px + dx / d * mx; u.z = pz + dz / d * mx; warp_n += 1

func _outer_r() -> float:
	var B := FoeMath.sys("Battle")
	var c: Variant = B.castle() if B else null
	return c.outer_r() if c and c.has_method(&"outer_r") else 12.0

func _pat_spot(cx: float, cz: float, R0: float, a0: float, a1: float) -> Vector2:
	var W := FoeMath.sys("World")
	var px := cx; var pz := cz
	for q in 5:
		var a := randf() * TAU; var r := (a0 + a1 * sqrt(randf())) * R0
		px = cx + cos(a) * r; pz = cz + sin(a) * r
		if W == null or not W.wet_at(px, pz, 0.5) or W.on_bridge(px, pz): break
	var cr := KsU.hyp(px, pz); var min_r := _outer_r() + 1.5
	if cr < min_r: px *= min_r / maxf(0.1, cr); pz *= min_r / maxf(0.1, cr)
	return Vector2(px, pz)

## one warrior's step: C++ thinks for most of them (KsTroops.think), _think is its reference and does the rest; _act shoots and strikes
func update_unit(u: Unit, t: Variant, dt: float, volley: bool, manual: bool) -> void:
	if not is_same(_q_st, t.st) or _q_t != t or _q_over != (t.over_t > 0) or _q_slow != (t.time_slow_t > 0) or _q_tempo != t.tempo: _squad(t)
	if _q_nat and (u.cap or not _q_roam):
		if u.t_spd <= 0.0: _new_type(u)
		var k: int = _nat.think(u, dt)
		if k >= 0:
			if k & 1: _act(u, t, dt, volley, k & 2 != 0)
			elif k & 4: _melee(u, t, _dmg_base(u, t, k & 2 != 0))
			return
	_think(u, t, dt, volley, manual)

func _think(u: Unit, t: Variant, dt: float, volley: bool, manual: bool) -> void:
	var st: Dictionary = t.st; var U: Dictionary = st.units; var fx: Dictionary = t.fx; var T := ty(u.type)
	var E := _E(); var C := _C(); var CB := KsU.combat()
	u.bob += dt * 6
	if u.hurt_t > 0: u.hurt_t -= dt
	if u.lunge_t > 0: u.lunge_t = maxf(0.0, u.lunge_t - dt * 4)
	if u.knock_t > 0: u.knock_t -= dt
	if u.dead:
		if u.death_t > 0: u.death_t -= dt; return
		if u.cap and t.auto_dead:
			var tm: Variant = KsU.g(t, &"model")
			if randf() < dt * 2.5 and tm != null: KsU.fx(&"smoke", [t.x, t.y + float(KsU.g(tm, &"topY", 4.0)) * 0.7, t.z, 1, 1.2, [0.22, 0.2, 0.2], 0.5, 1.8, 1.4])
			return
		u.respawn_t -= dt
		if u.respawn_t <= 0:
			u.dead = false; u.hp = u.max_hp; u.used_stand = false; u.spawn_t = 0.0
			var ra := randf() * TAU; var rr := TOWER_SOLID + 0.6 + randf() * 0.8   # at the foot of the barracks (V6.2: inside it, shoved out a frame later)
			u.x = t.x + sin(ra) * rr; u.z = t.z + cos(ra) * rr; u.y = t.y; u.yaw = ra
			KsU.fx(&"smoke", [u.x, u.y + 0.3, u.z, 3, 0.8, [0.6, 0.58, 0.55], 0.4, 0.8, 0.6])
		return
	if u.spawn_t < 1: u.spawn_t = minf(1.0, u.spawn_t + dt * 3)
	if u.stand_t > 0:
		u.stand_t -= dt
		if u.stand_t <= 0: die2(u, t); return
	# regen when idle (batch 15: the captain's banner powers)
	var near_cap: bool = _q_cap and absf(u.x - C.x) + absf(u.z - C.z) < 20
	if u.hp < u.max_hp and not u.held.size(): u.hp = minf(u.max_hp, u.hp + u.max_hp * 0.06 * dt * (_q_medic if near_cap else 1.0))
	u.atk_cd -= dt * (float(U.get("rate", 1)) * _q_rate)
	u.ranged_cd -= dt * _q_rate
	if U.get("roam") and not u.cap: update_roamer(u, t, dt, _dmg_base(u, t, near_cap)); return
	# ---- blockers: go out and meet the foe nearest the castle ----
	for i in range(u.held.size() - 1, -1, -1):
		var e: Foe = u.held[i]
		if not e.alive or e.blocker != u: u.held.remove_at(i)
	var block_cap := 2 if u.cap else int(U.get("block", 0))
	var c: Variant = _q_c; var R0 := _q_r0
	var ro: Variant = _q_ro; var rov: Variant = _q_rov
	var is_led: bool = ro == null and _q_led and not rov
	var fs: Variant = follow_spot(u, t) if is_led else null
	var hx: float; var hz: float
	if ro:
		var ra: float = u.slot * 2.4 + float(KsU.g(t.plot, &"i", 0)) * 1.3
		hx = ro.x + cos(ra) * 2.4; hz = ro.z + sin(ra) * 2.4
	elif fs != null: hx = fs.x; hz = fs.y
	elif manual and rov: hx = rov.x; hz = rov.z
	else: hx = u.home_x; hz = u.home_z
	# batch 15: FREE ROAMING over the whole barracks range (led squads, royal orders and a manual rally hold formation)
	u.pat_t -= dt
	var roam_free: bool = not (u.cap or is_led or ro or (manual and rov))
	if u.pat_t <= 0 or is_nan(u.pat_x):
		_new_patrol(u)
	var phx := u.pat_x if roam_free else hx; var phz := u.pat_z if roam_free else hz
	var tgt: Variant = u.held[0] if u.held.size() else (u.target if KsU.alive(u.target) else null)
	if tgt and not u.held.size() and KsU.hyp(tgt.x - c.x, tgt.z - c.z) > R0 + 2: tgt = null; u.target = null
	var reach := float(U.get("reach", 1.6))
	var arm := reach if reach else 1.6
	var R: Variant = U.get("ranged")
	var shoots: bool = R is Dictionary and (not u.cap or cap_arms(u) != null)
	if tgt and block_cap > 0 and u.held.size() < block_cap and u.stand_t <= 0:
		if KsU.hyp(tgt.x - u.x, tgt.z - u.z) < _reach(arm, tgt) + 0.8 and not tgt.blocker and not tgt.kite and tgt.hop_t <= 0 and not tgt.boss and tgt.charm_t <= 0:
			tgt.blocker = u; tgt.block_t = 0.0; u.held.append(tgt)
		if u.held.size() and u.held.size() < block_cap: _hold_more(u, block_cap)
	# movement: intercept the target a little ahead of where it walks, else back to the post
	var gx := phx; var gz := phz
	if tgt:
		var ax: float = tgt.x; var az: float = tgt.z
		if not tgt.blocker and tgt.path:
			var o := _po
			tgt.path.at_flat(tgt.s + minf(3.0, KsU.hyp(tgt.x - u.x, tgt.z - u.z) * 0.35), tgt.lane, o); ax = o.x; az = o.z
		var dx := ax - u.x; var dz := az - u.z; var l := KsU.hyp(dx, dz)
		if l == 0: l = 1.0
		var trad := float(tgt.def.get("rad", 0.8))
		var want: float
		if U.get("standoff") and R is Dictionary and (not u.cap or cap_arms(u) != null): want = minf(float(U.standoff) + trad * 0.5, float(R.range) * 0.8)
		else: want = maxf(0.4, minf(_reach(arm, tgt) * 0.75, float(U.aoe) * 0.75 + trad * 0.35 if U.get("aoe") else 99.0))
		var fan := ((u.slot % 5) - 2) * 0.45; var ca := cos(fan); var sa := sin(fan); var ux := dx / l; var uz := dz / l
		gx = ax - (ux * ca - uz * sa) * want; gz = az - (ux * sa + uz * ca) * want
		# batch 36: on a big foe each soldier takes its own place along the body
		if tgt.big and not shoots:
			var bs := _big_spot(u, tgt, ax, az, reach); gx = bs[0]; gz = bs[1]
		# batch 36: a shooter fires the moment its target is in range
		if shoots and not u.held.size():
			var dT := KsU.hyp(tgt.x - u.x, tgt.z - u.z); var rg := float(R.range)
			if dT <= rg * 0.92: gx = u.x; gz = u.z
			else: var k := (dT - rg * 0.82) / dT; gx = u.x + (tgt.x - u.x) * k; gz = u.z + (tgt.z - u.z) * k
	var d := KsU.hyp(gx - u.x, gz - u.z)
	var sp: float = float(T.speed) * (1.3 if t.possessed else 1.0) * ((1.45 if is_led else 1.15) if tgt and not u.held.size() else 1.0) * (1.7 if is_led and not tgt and d > 4 else 1.0) * (0.7 if roam_free and not tgt else 1.0)
	var vel := steer(u, gx, gz, sp, dt, 0.08 if tgt else (0.55 if is_led else 0.15)) if u.knock_t <= 0 else 0.0
	_push(u, PILOT_R if u.cap else 0.4 * float(T.scale), gx, gz)
	var face: float
	if tgt: face = atan2(tgt.x - u.x, tgt.z - u.z)
	elif vel > 0.6: face = atan2(u.vx, u.vz)
	elif is_led: face = C.yaw
	else: face = u.home_yaw if u.home_yaw != null else u.yaw
	u.yaw = KsU.ang_approach(u.yaw, face, dt * 10)
	u.y = _W.ground_y(u.x, u.z) if _W else KsU.ground_y(u.x, u.z)
	if u.vault_y: u.y += u.vault_y; u.vault_y = 0.0
	# batch 31: the minigun spins up while it fires
	if R is Dictionary and not R.get("volley") and not u.cap:
		if R.get("spin"): u.spin_k = clampf(u.spin_k + dt * (1.0 / float(R.spin) if u.fire_t > 0 else -0.8), 0, 1)
		if u.fire_t > 0: u.fire_t -= dt
	_act(u, t, dt, volley, near_cap)

## a warrior's blow this step (only a blow needs it)
func _dmg_base(u: Unit, t: Variant, near_cap: bool) -> float:
	return float(t.st.units.get("dmg", 10)) * t.dmg_mul() * (CAP_DMG if u.cap else t.lead_mul) * (_q_hymn if near_cap else 1.0) if u.atk_cd <= 0 else 0.0

## the shooting and striking half of a warrior's step
func _act(u: Unit, t: Variant, dt: float, volley: bool, near_cap: bool) -> void:
	var st: Dictionary = t.st; var U: Dictionary = st.units; var fx: Dictionary = t.fx
	var E := _E(); var CB := KsU.combat()
	var R: Variant = U.get("ranged")
	var tgt: Variant = u.held[0] if u.held.size() else (u.target if KsU.alive(u.target) else null)
	var dmg_base := _dmg_base(u, t, near_cap)
	if R is Dictionary and volley: unit_shoot(u, t, R)
	# batch 31: magi / archers / gunners fire on their own cadence
	if R is Dictionary and not R.get("volley") and not u.cap:
		if u.ranged_cd <= 0:
			var k := 0.18 + 0.82 * u.spin_k if R.get("spin") else 1.0
			if unit_shoot(u, t, R): u.ranged_cd = 1.0 / (float(R.rate) * k); u.fire_t = 0.6
			else: u.ranged_cd = 0.2
	# batch 34: the automaton fires its line's weapon on its own cadence
	if u.cap and R is Dictionary and u.ranged_cd <= 0 and cap_arms(u) != null:
		var RC: Dictionary = R.duplicate()
		RC.dmg = float(R.dmg) * CAP_DMG; RC.volley = false; RC.rate = float(R.rate) * (1.5 if R.get("volley") else (0.7 if R.get("spin") else 1.0))
		u.ranged_cd = 1.0 / float(RC.rate) if unit_shoot(u, t, RC) else 0.25
	# melee (batch 36: a blow lands only on a foe within reach)
	if u.atk_cd <= 0: _melee(u, t, dmg_base)
	# steam / flame auras on colossi
	if fx.get("flameAura") and randf() < dt * 8:
		for e: Foe in E.in_radius(u.x, u.z, float(fx.flameAura.r)): E.damage(e, float(fx.flameAura.dps) * t.dmg_mul() * 0.125, "fire", t, {"dot": true})
		KsU.fx(&"fire", [u.x + (randf() - 0.5) * 3, u.y + 0.2, u.z + (randf() - 0.5) * 3, 1, 0.6, 0.5])
	if fx.get("steamCone") and tgt and randf() < dt * 10:
		for e: Foe in E.in_radius(u.x + sin(u.yaw) * 3, u.z + cos(u.yaw) * 3, float(fx.steamCone.r) * 0.5): E.damage(e, float(fx.steamCone.dps) * t.dmg_mul() * 0.1, "fire", t, {"dot": true})
		KsU.fx(&"alpha", [u.x, u.y + 3.5, u.z, sin(u.yaw) * 8, 0.5, cos(u.yaw) * 8, 0.6, 0.6, 2.2, [0.95, 0.95, 0.97], 0.4, null, -0.4, 1.2, 0, randf() * 6, 1])

## the blow whose time has come: at its own foe, else the nearest one; nobody there: it looks again shortly
func _melee(u: Unit, t: Variant, dmg_base: float) -> void:
	var U: Dictionary = t.st.units; var arm := float(U.reach) if U.get("reach") else 1.6
	var tgt: Variant = u.held[0] if u.held.size() else (u.target if KsU.alive(u.target) else null)
	var victim: Variant = tgt if tgt and KsU.combat().body_d(tgt, u.x, u.z) <= _reach(arm, tgt) + 1.0 else null
	if victim == null: victim = _E().find(u.x, u.z, arm + 0.6, "close", {"detect": _q_det, "ground": true})
	if victim: u.atk_cd = 1.0; strike(u, t, victim, dmg_base)
	else: u.atk_cd = 0.1

## how near a foe a blow lands: the arm's reach and the foe's own body
func _reach(arm: float, e: Foe) -> float:
	return arm + (KsU.combat().hull(e).r if e.big else float(e.def.get("rad", 0.8)) * 0.5 * e.scale)

func die2(u: Unit, _t: Variant) -> void:
	u.stand_t = 0.0; u.die(); u.respawn_t = 0.5

func _big(e: Foe) -> bool: return e.boss or e.size == "L" or e.size == "XL" or e.size == "XXL"

func strike(u: Unit, t: Variant, e: Foe, dmg_base: float) -> void:
	var st: Dictionary = t.st; var U: Dictionary = st.units; var fx: Dictionary = t.fx
	var E := _E(); var CB := KsU.combat()
	u.lunge_t = 1.0; u.attacks += 1
	var mult := 1.0
	var big := _big(e)
	if fx.get("bigMult") and big: mult *= float(fx.bigMult)
	if U.get("bigBonus") and big: mult *= float(U.bigBonus)
	if fx.get("critOnSlow") and (e.stun_t > 0 or e.bleed_n > 0 or e.rot_n > 0): mult *= float(fx.critOnSlow)
	var crit := float(U.crit[1]) if U.get("crit") is Array and randf() < float(U.crit[0]) else 0.0
	# execute (iai)
	if U.get("execute") and not e.boss and e.hp / e.max_hp < float(U.execute):
		E.damage(e, e.hp + e.plates + 1, "true", t)
		slash_fx(u, e, true)
		if fx.get("execBurst"):
			var b: Dictionary = fx.execBurst
			for o: Foe in E.in_radius(e.x, e.z, float(b.r)):
				if o.alive and not o.boss and o.hp / o.max_hp < float(U.execute): E.damage(o, o.hp + o.plates + 1, "true", t)
				else: E.damage(o, dmg_base * float(b.frac), "magic", t)
			KsU.fx(&"ring", [e.x, e.y + 0.3, e.z, float(b.r), [3.5, 0.3, 0.4], 0.4]); KsU.fx(&"glow", [e.x, e.y + 1, e.z, float(b.r) * 1.5, [4, 0.4, 0.5], 0.15])
		KsU.sfx("slashBig", {"x": e.x, "z": e.z, "tower": t, "possessed": t.possessed})
		return
	var d := dmg_base * mult
	var fdx := e.x - u.x; var fdz := e.z - u.z; var fl0 := KsU.hyp(fdx, fdz)
	if fl0 == 0: fl0 = 1.0
	var opts := {"crit": crit, "dir": Vector3(fdx / fl0, 0, fdz / fl0)}
	if U.get("shred"): opts.shred = float(U.shred)
	var stun := float(U.get("stun", 0))
	if fx.get("lunge") and u.attacks % int(fx.lunge.every) == 0:
		var L: Dictionary = fx.lunge
		var hits: Array = CB.ray(t, u.x, u.y + 1.1, u.z, sin(u.yaw), cos(u.yaw), float(L.reach), 0.9, d * float(L.mult), "melee", {}, null, [3, 2.8, 2.6])
		for h in hits.slice(0, int(L.line)): CB.knock(h, float(L.knock))
	elif U.get("aoe") or fx.get("whirl"):
		var r := float(U.get("aoe", 2) if U.get("aoe") else 2) * (1.2 if t.possessed else 1.0)
		var hit_main := false
		for o: Foe in E.in_radius(u.x, u.z, r):
			if o.kite: continue
			if o == e: hit_main = true
			E.damage(o, d, "melee", t, opts)
			if stun > 0: CB.stun(o, stun)
			if fx.get("stripPlates") and o.plates > 0: o.plates = 0; E.break_plates(o, t)
		if not hit_main and e.alive and not e.kite:
			E.damage(e, d, "melee", t, opts)
			if stun > 0: CB.stun(e, stun)
		KsU.fx(&"ring", [u.x, u.y + 0.6, u.z, r, [2.8, 2.6, 2.4], 0.25])
		if u.type == "colossus":
			KsU.fx(&"smoke", [u.x + sin(u.yaw) * 2, u.y + 0.2, u.z + cos(u.yaw) * 2, 5, 1.6, [0.5, 0.45, 0.4], 0.5, 1.2, 0.5]); KsU.shake(0.2)
	elif U.get("line"):
		var hits: Array = CB.ray(t, u.x, u.y + 1.1, u.z, e.x - u.x, e.z - u.z, float(U.get("reach", 2)) + 1, 0.6, d, "melee", {}, null, [2.2, 2.2, 2.2])
		if not hits.has(e): E.damage(e, d, "melee", t, opts)
		if U.get("knock"): for h in hits.slice(0, int(U.line)): CB.knock(h, float(U.knock))
	else:
		E.damage(e, d, "melee", t, opts)
		if fx.get("dual"):
			E.damage(e, d * 0.7, "melee", t, opts)
			var o2: Array = E.nearest_n(e.x, e.z, 2.5, 1, [e], true)
			if o2.size(): E.damage(o2[0], d, "melee", t, opts)
		if stun > 0: CB.stun(e, stun)
		if fx.get("stripPlates") and e.plates > 0: e.plates = 0; E.break_plates(e, t)
	if U.get("web") and e.alive and not e.boss:
		CB.stun(e, float(U.web))
		if randf() < 0.5: KsU.fx(&"ring", [e.x, e.y + 0.3, e.z, 1.2 + float(e.def.get("rad", 0.8)) * 0.4, [2.4, 2.4, 2.6], 0.35])
	if U.get("bleed") is Array and e.alive:
		e.poison_dps = maxf(e.poison_dps, float(U.bleed[0]) * t.dmg_mul()); e.poison_t = float(U.bleed[1]); e.poison_src = t
	if fx.get("biteBurn") is Array and e.alive: CB.burn(e, float(fx.biteBurn[0]), float(fx.biteBurn[1]), t)
	if fx.get("unitMark") is Array and e.alive: CB.mark(e, float(fx.unitMark[0]), float(fx.unitMark[1]))
	if fx.get("packBonus") and e.alive:
		var n := 0
		for o: Unit in t.units: if o.target == e: n += 1
		if n > 1: E.damage(e, d * float(fx.packBonus) * (n - 1), "melee", t)
	slash_fx(u, e, false)
	var snd := "bite" if u.type == "hound" or u.type == "spider" else ("slam" if u.type == "colossus" or u.type == "construct" else ("stab" if u.type == "spear" or u.type == "pike" else "slash"))
	KsU.sfx(snd, {"x": e.x, "z": e.z, "tower": t, "possessed": t.possessed})

func slash_fx(u: Unit, e: Foe, big: bool) -> void:
	var y := e.y + float(e.def.get("center", 0.6))
	var a := u.yaw + PI / 2; var L := 2.2 if big else 1.1
	KsU.fx(&"rib", [[e.x - sin(a) * L, y + 0.5, e.z - cos(a) * L, e.x, y, e.z, e.x + sin(a) * L, y - 0.5, e.z + cos(a) * L], 0.14 if big else 0.07, [4, 0.8, 0.8] if big else [2.6, 2.6, 2.8], 0.12, true])
	KsU.fx(&"hit_spark", [e.x, y, e.z, [3, 2.6, 2], 12 if big else 4])

func unit_shoot(u: Unit, t: Variant, R0: Dictionary) -> bool:
	var st: Dictionary = t.st; var fx: Dictionary = t.fx; var E := _E(); var CB := KsU.combat()
	var det: bool = st.get("detect", false) or _global_detect()
	if _fast and _q_shots and not u.cap:
		var r: int = _q_shots.shoot(u, t, R0, ty(u.type), fx, det, SPD, self)   # (-1: a weapon C++ leaves to what follows)
		if r >= 0: return r == 1
	var tg: Foe = E.find(u.x, u.z, float(R0.range), str(R0.get("target", "first")), {"detect": det})
	if tg == null: return false
	var d: float = float(R0.dmg) * t.dmg_mul()
	u.yaw = atan2(tg.x - u.x, tg.z - u.z)
	var sy := sin(u.yaw); var cy := cos(u.yaw); var T := ty(u.type)
	var sc: float = float(ty("sword").scale) * 2.0 if u.cap else float(T.scale)
	var lx := 0.0; var ly := 1.15; var lz := 0.7
	var hb: Variant = hands.get(T.get("akey", T.get("arms", "")), hands.get(T.get("arms", ""))) if u.cap and T.get("arms") else null
	if R0.get("hands") and hb is Array:
		u.hand_n += 1; var hh: Array = hb[0 if u.hand_n % 2 else 1]; lx = hh[0] * sc; ly = hh[1] * sc; lz = hh[2] * sc
	elif R0.get("hands"):
		u.hand_n += 1; lx = (0.34 if u.hand_n % 2 else -0.34) * sc; ly = (0.86 if u.cap else 1.02) * sc; lz = (0.3 if u.cap else 0.5) * sc
	elif T.get("muzzle") is Array:
		lx = T.muzzle[0] * sc; ly = T.muzzle[1] * sc; lz = T.muzzle[2] * sc
	var mx := u.x + cy * lx + sy * lz; var my := u.y + ly; var mz := u.z - sy * lx + cy * lz
	var ap: Vector3 = CB.aim_at(tg); var dist := KsU.hyp(ap.x - mx, ap.z - mz)
	var col: Variant = T.get("glow", [3, 2.6, 1.6])
	if fx.get("unitExecute") and not tg.boss and tg.hp < tg.max_hp * float(fx.unitExecute): d = maxf(d, tg.hp + 1)
	var kind := str(R0.get("kind", ""))
	if fx.get("unitShotCone") or fx.get("unitFlame"):
		var fl: bool = true if fx.get("unitFlame") else false   # an angle in the data (V6.2: !!fx.unitFlame)
		var cone := float(fx.unitFlame if fl else fx.unitShotCone); var rr := float(R0.range) * (0.8 if fl else 1.0)
		for e: Foe in E.in_radius(u.x, u.z, rr):
			var ex := e.x - u.x; var ez := e.z - u.z; var l := KsU.hyp(ex, ez)
			if l == 0: l = 1.0
			if (ex * sy + ez * cy) / l <= cos(cone): continue
			E.damage(e, d * 0.7, "fire" if fl else "pierce", t)
			var B: Variant = R0.get("burn")
			CB.burn(e, float(B[0]) if fl and B is Array else 10.0, float(B[1]) if fl and B is Array else 1.5, t)
		if fl:
			for i in 2:
				var s := (randf() - 0.5) * cone * 1.4; var v := rr * (0.45 + randf() * 0.5)
				KsU.call_sys("Ground", &"burn", [u.x + sin(u.yaw + s) * v, u.z + cos(u.yaw + s) * v, 1.1, 0.16, 0.8])
			if KsU.spend(0.3):
				for i in 5:
					var s := (randf() - 0.5) * cone * 1.6; var v := 9 + randf() * 6
					KsU.fx(&"fire", [mx + sin(u.yaw + s) * v * 0.25, my - 0.2, mz + cos(u.yaw + s) * v * 0.25, 1, 0.5 + randf() * 0.5, 0.35])
					KsU.fx(&"add", [mx, my, mz, sin(u.yaw + s) * v, 0.6, cos(u.yaw + s) * v, 0.45, 0.6, 0.3, [4, 1.5, 0.3], 0.9])
		else:
			for i in 10:
				var s := (randf() - 0.5) * cone * 2
				KsU.fx(&"add", [mx, my, mz, sin(u.yaw + s) * 16, 0, cos(u.yaw + s) * 16, 0.35, 0.5, 0.2, [4, 1.6, 0.4], 0.8])
	elif kind == "chain" and not fx.get("unitBall"):
		KsU.fx(&"bolt", [mx, my, mz, ap.x, ap.y, ap.z, [1.6, 2.6, 4.2], 0.11, 0.16, 2])
		KsU.fx(&"glow", [mx, my, mz, 0.9, [1.6, 2.6, 4.2], 0.12])
		CB.chain(t, tg, int(R0.get("chain", 3)), d, float(R0.get("chainR", 5)), float(R0.get("falloff", 0.85)), str(R0.get("dtype", "magic")), {"stun": R0.stun} if R0.get("stun") else {}, fx, true)
		KsU.fx(&"bolt", [mx, my, mz, ap.x, ap.y, ap.z, [1.6, 2.6, 4.2], 0.08, 0.12, 1])
	elif kind == "rail":
		u.shot_n += 1
		var RC: Variant = fx.get("railCharge")
		var ch: bool = RC is Dictionary and u.shot_n % int(RC.every) == 0
		var stR := {"shred": R0.get("shred", 0)}
		if fx.get("railZap") is Array: stR.zap = [fx.railZap[0], d * float(fx.railZap[1]), fx.railZap[2]]
		if ch: stR.stunAll = RC.stun
		CB.ray(t, mx, my, mz, ap.x - mx, ap.z - mz, float(R0.range) + 2, float(R0.get("w", 0.5)) * (1.8 if ch else 1.0), d * (float(RC.mult) if ch else 1.0), "pierce", stR, null,
			[5, 4.2, 6] if ch else [1.8, 3, 5.5], {"y": ap.y, "d": dist, "rail": (1.6 if ch else 1.2) if u.cap else 0.0, "rings": 0.0 if u.cap else (0.55 if ch else 0.35)})
		KsU.fx(&"glow", [mx, my, mz, 2.2 if ch else 1.2, [1.8, 3, 5.5], 0.15])
		if KsU.spend(0.2): KsU.fx(&"sparks", [mx, my, mz, 12 if ch else 5, 6, [2, 3.2, 5], 0.3, 0.05])
		if ch: KsU.shake(0.25, u.x, u.z)
	else:
		var ball: bool = fx.get("unitBall") != null and kind == "chain"
		var proj := "orb" if ball else ("blood" if fx.get("unitBlood") else str(R0.get("proj", "bullet")))
		var speed := float(R0.get("speed", SPD.get(proj, 90))) if R0.get("speed") else float(SPD.get(proj, 90))
		var trail: Variant = {"fireball": "fire", "orb": "zap" if ball else "spirit", "void": "void", "blood": "blood", "rocket": "rocket"}.get(proj)
		var pst := {}
		for k in ["burn", "rot", "shred"]: if R0.get(k): pst[k] = R0[k]
		if fx.get("unitMark"): pst.mark = fx.unitMark
		if fx.get("unitBlood"): pst.bleed = fx.unitBlood
		if ball: pst.zap = [fx.unitBall[0], d * float(fx.unitBall[1]), fx.unitBall[2]]
		var n := int(R0.get("multi", 1))
		for i in n:
			var a: Vector3 = CB.lead(tg, mx, my, mz, speed)
			var off := (i - (n - 1) / 2.0) * 0.9 if n > 1 else 0.0
			var hom: bool = R0.get("homing") or ball
			var p: Object = CB.fire({"kind": proj, "look": "zapball" if ball else "", "x": mx, "y": my, "z": mz, "tx": a.x + cy * off, "ty": a.y, "tz": a.z - sy * off, "target": tg if hom else null,
				"homing": float(R0.get("homing", 0)) if R0.get("homing") else (6.0 if ball else 0.0), "speed": speed, "dmg": d, "dtype": str(R0.get("dtype", "pierce")), "src": t,
				"pierce": int(R0.get("pierce", 1)), "splash": float(R0.get("splash", 0)), "splash_frac": float(R0.get("splashFrac", 1)), "st": pst, "crit": R0.get("crit"), "spread": float(R0.get("spread", 0)),
				"fx": {"burn": fx.get("unitShotBurn"), "explodeHit": fx.get("unitShotExplode"), "fireField": fx.get("unitFireField"), "rocketBoom": fx.get("unitBigBoom")},
				"spin_v": 20.0 if proj == "shuriken" else 0.0, "trail": trail, "range": float(R0.range) + 2, "scl": 1.8 if fx.get("unitSun") else 1.0})
			if p and fx.get("unitShotExplode") is Dictionary:
				p.splash = float(fx.unitShotExplode.r); p.splash_frac = float(fx.unitShotExplode.frac)
				if not R0.get("dtype"): p.dtype = "blast"
			if p and fx.get("unitShotSlow"): p.st["slow"] = fx.unitShotSlow
	if R0.get("hands") or kind == "chain": KsU.fx(&"glow", [mx, my, mz, 0.8, col, 0.12])
	else: KsU.fx(&"muzzle", [mx, my, mz, sy, 0, cy, 0.4 if kind == "rail" else (0.15 if R0.get("proj") == "arrow" else 0.6)])
	if not R0.get("volley") and R0.get("sfx", true) != false:
		u.sfx_n += 1
		if float(R0.rate) < 4 or u.sfx_n % 3 == 0: _shot_sfx(u, t, R0)
	u.lunge_t = 0.15 if float(R0.rate) > 4 else 0.5
	return true

func _shot_glow(mx: float, my: float, mz: float, col: Variant) -> void: KsU.fx(&"glow", [mx, my, mz, 0.8, col if col != null else [3, 2.6, 1.6], 0.12])

func _shot_sfx(u: Unit, t: Variant, R0: Dictionary) -> void:
	var fx: Dictionary = t.fx; var kind := str(R0.get("kind", ""))
	var pj := str(R0.get("proj", "bullet"))
	var k := "zap" if kind == "chain" else ("ray" if kind == "rail" else ("arrow" if pj == "arrow" else ("rocket" if pj == "rocket" else (("rapid" if float(R0.rate) > 4 else "gun") if pj == "bullet" else ("bloodcast" if fx.get("unitBlood") else ("fireball" if pj == "fireball" else ("voidcast" if pj == "void" else ("star" if pj == "shuriken" else "orb"))))))))
	KsU.sfx(UNIT_SFX.get(k, "arrow"), {"x": u.x, "z": u.z, "tower": t, "possessed": t.possessed, "gainK": 0.55 if k == "ray" else 1.0})

## ninja, hounds, spiders: hunt on their own over the barracks ground
func update_roamer(u: Unit, t: Variant, dt: float, dmg_base: float) -> void:
	var st: Dictionary = t.st; var U: Dictionary = st.units; var fx: Dictionary = t.fx; var T := ty(u.type)
	var E := _E(); var P := _P(); var rov: Variant = _rally_override()
	var manual: bool = t.possessed and P != null and P.active == t
	var ac: Variant = area_center(t); var cx: float = ac.x; var cz: float = ac.z
	var roam_r := area_r(t)
	var is_led := led(t)
	if not KsU.alive(u.target) or KsU.hyp(u.target.x - cx, u.target.z - cz) > roam_r + 2:
		u.target = E.find(cx, cz, roam_r, "first" if u.slot % 2 else "strong", {"detect": st.get("detect", false) or fx.get("ghostHounds", false) or _global_detect(), "ground": u.type == "hound"})
	var e: Foe = u.target
	var gx := u.home_x; var gz := u.home_z
	if is_led and not rov: var fs := follow_spot(u, t); gx = fs.x; gz = fs.y
	if e:
		var dx := e.x - u.x; var dz := e.z - u.z; var l := KsU.hyp(dx, dz)
		if l == 0: l = 1.0
		var reach := float(U.get("reach", 1.4)) + float(e.def.get("rad", 0.8)) * 0.4
		gx = e.x - dx / l * reach * 0.8; gz = e.z - dz / l * reach * 0.8
		# batch 35: the ninja SPRINTS in (it no longer blinks across the field)
		if u.type == "ninja" and l > 5 and u.dash_cd <= 0 and not _wet(gx, gz):
			u.dash_t = minf(0.7, l / 22.0); u.dash_cd = 2.2
			KsU.fx(&"smoke", [u.x, u.y + 0.5, u.z, 3, 0.7, [0.1, 0.1, 0.12], 0.5, 0.5, 0.35])
		if (u.type == "spider" or u.type == "hound") and l > 2.4 and l < 9 and u.dash_cd <= 0 and not (u.leap_t > 0) and not _wet(gx, gz):
			u.leap_t = 0.42; u.dash_cd = 2.2 if u.type == "hound" else 1.6
			if u.type == "hound" and randf() < 0.5: KsU.sfx("bite", {"x": u.x, "z": u.z})
		var R: Variant = U.get("ranged")
		if R is Dictionary and u.ranged_cd <= 0 and l < float(R.range): u.ranged_cd = 1.0 / float(R.rate); unit_shoot(u, t, R)
		if l < reach + 0.3 and u.atk_cd <= 0: u.atk_cd = 1.0; strike(u, t, e, dmg_base)
	elif not is_led and not (manual and rov):
		# batch 23: nothing to hunt: prowl the barracks ground, pausing to sniff now and then
		u.pat_t -= dt
		if u.pat_t <= 0 or is_nan(u.pat_x):
			u.pat_t = 1.5 + randf() * 2.5
			var pp := _pat_spot(cx, cz, roam_r * 0.8, 0.2, 0.8)
			u.pat_x = pp.x; u.pat_z = pp.y; u.prowl = randf() < 0.75
		if u.prowl: gx = u.pat_x; gz = u.pat_z
		else: gx = u.x; gz = u.z
	elif KsU.hyp(gx - u.x, gz - u.z) < 0.5: gx = u.x; gz = u.z
	u.dash_cd -= dt
	var dx := gx - u.x; var dz := gz - u.z; var d := KsU.hyp(dx, dz)
	if u.leap_t > 0: u.leap_t -= dt
	if u.dash_t > 0:
		u.dash_t -= dt
		if randf() < dt * 14: KsU.fx(&"smoke", [u.x, u.y + 0.35, u.z, 1, 0.5, [0.12, 0.12, 0.14], 0.4, 0.4, 0.3])
	var sp: float = float(U.get("speed", T.speed)) * (1.3 if t.possessed else 1.0) * (2.6 if u.leap_t > 0 else 1.0) * (2.6 if u.dash_t > 0 else 1.0) * (0.42 if not e and u.prowl and not is_led else 1.0)
	if u.leap_t > 0:
		if d > 0.1:
			var k := minf(1.0, sp * dt / d)
			if _wet(u.x + dx * k, u.z + dz * k) and not _wet(u.x, u.z): u.leap_t = 0.0
			else: u.x += dx * k; u.z += dz * k
			u.vx = dx / d * sp; u.vz = dz / d * sp; u.yaw = KsU.ang_approach(u.yaw, atan2(dx, dz), dt * 12)
	else:
		var vel := steer(u, gx, gz, sp, dt, 0.1 if e else (0.7 if is_led else 0.15))
		if vel > 0.6: u.yaw = KsU.ang_approach(u.yaw, atan2(u.vx, u.vz), dt * 10)
		elif e: u.yaw = KsU.ang_approach(u.yaw, atan2(e.x - u.x, e.z - u.z), dt * 12)
	if not (u.leap_t > 0): _push(u, 0.4 * float(T.scale), gx, gz)
	u.y = _W.ground_y(u.x, u.z) if _W else KsU.ground_y(u.x, u.z)
	if u.vault_y: u.y += u.vault_y; u.vault_y = 0.0
	if fx.get("fireTrail") and d > 0.5:
		u.trail_t -= dt
		if u.trail_t <= 0:
			u.trail_t = 0.35
			KsU.combat().zone({"kind": "fire", "x": u.x, "z": u.z, "r": 1.0, "dur": 2.5, "dps": float(fx.fireTrail) * t.dmg_mul(), "dtype": "fire", "src": t})
	if fx.get("ghostHounds") and randf() < dt * 6: KsU.fx(&"add", [u.x, u.y + 0.7, u.z, 0, 0.5, 0, 0.5, 0.4, 0.1, [0.5, 1.6, 3], 0.6])

# ------------------------------------------------------------------------------------------------------------- solids
## batch 19/36: soldiers, automatons and the captain step round towers, rocks, groves and the castle walls; gx/gz = the goal
## (a soldier vaults a standing outer-wall section toward it). o: any object with x, z (yaw, vaulting, vault_y, cap_in optional)
func solid_push(o: Object, r: float, gx: Variant = null, gz: Variant = null) -> void:
	var TW := FoeMath.sys("Towers")
	if TW:
		for t in TW.list:
			if t.form: _out(o, t.x, t.z, TOWER_SOLID + r)
	var W := FoeMath.sys("World")
	var M: Variant = W.map if W else null
	if M is Dictionary:
		for g in M.get("rocks", []): _out(o, g[0], g[1], g[2] + r)
		for g in M.get("groves", []): _out(o, g[0], g[1], g[2] * 0.85 + r)
	var CS := FoeMath.sys("Castle")
	if CS == null or not CS.has_method(&"wall_r"): return
	var rr := KsU.hyp(o.x, o.z); var wr: float = CS.wall_r() + 0.5 + r
	if rr < wr and KsU.g(o, &"cap_in", false): return
	if rr < wr:
		var k := wr / (rr if rr else 0.01); o.x = (o.x if rr else 0.01) * k; o.z *= k; return
	_outer_push(o, r, gx, gz, rr, CS)

## solid_push for a troop: everything up to the outer wall in C++ (KsTroops.push); that ring's sections here
func _push(u: Unit, r: float, gx: float, gz: float) -> void:
	if not (native_on and _nat): solid_push(u, r, gx, gz)
	elif _nat.push(u, r): _outer_push(u, r, gx, gz, KsU.hyp(u.x, u.z), FoeMath.sys("Castle"))

func _outer_push(o: Object, r: float, gx: Variant, gz: Variant, rr: float, CS: Node) -> void:
	var sec: Variant = KsU.g(CS, &"sec")
	if sec is Array and sec.size() and CS.has_method(&"sec_idx"):
		var oR: float = CS.outer_r(); var th := 0.7 + r
		if absf(rr - oR) < th:
			var sc: Variant = sec[CS.sec_idx(atan2(o.z, o.x))]
			if sc and KsU.g(sc, &"on", false) and not KsU.g(sc, &"broken", false):
				if gx != null and (KsU.g(o, &"vaulting", false) or (KsU.hyp(gx, gz) < oR) != (rr < oR)):
					KsU.s(o, &"vaulting", true)
					var f := 1.0 - absf(rr - oR) / th; var m: float = CS.wall_mat() if CS.has_method(&"wall_mat") else 0.0
					KsU.s(o, &"vault_y", maxf(KsU.f(o, &"vault_y"), ((2.75 + 0.2 * m if m else 2.6) + 0.25) * f * (2 - f)))
				else:
					var R2 := oR - th if rr < oR else oR + th; o.x *= R2 / rr; o.z *= R2 / rr
		elif KsU.g(o, &"vaulting", false): KsU.s(o, &"vaulting", false)

static func _out(o: Object, cx: float, cz: float, R: float) -> void:
	var dx: float = o.x - cx; var dz: float = o.z - cz
	if dx > R or dx < -R or dz > R or dz < -R: return
	var d := KsU.hyp(dx, dz)
	if d >= R: return
	if d < 0.01:
		var a := KsU.f(o, &"yaw") + PI; o.x = cx + sin(a) * R; o.z = cz + cos(a) * R; return
	o.x = cx + dx / d * R; o.z = cz + dz / d * R

# ------------------------------------------------------------------------------------------------------------- traps
## a caltrop patch on the ground (V6.2 trapGeo: 26 iron gems scattered in a unit disc, scaled to the trap's radius)
func trap_mesh(t: Variant, q: Dictionary) -> Node3D:
	if _trap_mesh == null: _trap_mesh = _build_trap_mesh()
	var mi := MeshInstance3D.new()
	mi.mesh = _trap_mesh
	var tint := Color(0.6, 0.3, 0.15) if t.vow == "jirai" else (Color(0.9, 0.9, 1) if t.vow == "tsuchigumo" else Color(0.23, 0.22, 0.21))
	var m := StandardMaterial3D.new(); m.albedo_color = tint; m.metallic = 0.9; m.roughness = 0.45
	mi.material_override = m
	mi.position = Vector3(q.x, q.y, q.z); mi.scale = Vector3(q.r, 1, q.r); mi.rotation.y = randf() * TAU
	root3d.add_child(mi)
	return mi

func _build_trap_mesh() -> Mesh:
	var rng := FoeMath.mulberry32(5)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 26:
		var a: float = rng.call() * TAU; var r := sqrt(rng.call())
		var b := Basis(Vector3.UP, rng.call() * 6) * Basis(Vector3.BACK, rng.call())
		var c := Vector3(cos(a) * r, 0.06, sin(a) * r)
		var p := [Vector3(0, 0.11, 0), Vector3(0.07, 0, 0), Vector3(0, 0, 0.07), Vector3(-0.07, 0, 0), Vector3(0, 0, -0.07), Vector3(0, -0.11, 0)]
		for f in [[0, 2, 1], [0, 3, 2], [0, 4, 3], [0, 1, 4], [5, 1, 2], [5, 2, 3], [5, 3, 4], [5, 4, 1]]:
			for k in f: st.add_vertex(c + b * p[k])
	st.generate_normals()
	return st.commit()

# ------------------------------------------------------------------------------------------------------------- drawing
func _kind(k: String) -> KsHordeMesh:
	if _kinds.has(k): return _kinds[k]
	var E := _E()
	var mesh: Mesh = E._load_mesh("units", k) if E else null
	var H: KsHordeMesh = KsHordeMesh.new(root3d, k, mesh, _mat_big if k == "colossus" else _mat) if mesh else null
	if H:
		H.casts = _casts(k)
		var balls := KsBall.squad(k)
		if balls: H.hold(root3d, k, balls, KsBall.squad_mat(k))
	_kinds[k] = H
	return H

## V6.2 `casters`: every warrior, on Low only the automatons, on Lite none
func _casts(k: String) -> bool: return _casters == "all" or (_casters == "big" and k.begins_with("acap"))

func _on_tier(_key: Variant, q: Dictionary) -> void:
	_casters = str(q.get("casters", "all"))
	for k in _kinds: if _kinds[k]: _kinds[k].casts = _casts(k)

func _on_look(L: Dictionary) -> void:   # the fine wear, on the squads and on the automaton the captain pilots
	for m: ShaderMaterial in [_mat, _mat_big, load("res://shaders/ks_troop.tres")]: m.set_shader_parameter("detail", L.wear)

static func _e_out(t: float) -> float: return 1.0 - pow(1.0 - t, 3)
static func _e_io(t: float) -> float: t = clampf(t, 0, 1); return 4 * t * t * t if t < 0.5 else 1 - pow(-2 * t + 2, 3) / 2

var native_draw := true
var ally: KsMate = null       # co-op: the friend, while he drives a squad's automaton (his own body is drawn by KsMate)
var draw_t := -1.0           # a test's own clock for the gait (seconds)
var _draw_nat: Object = null

## the squad's captain while he is possessed: his body stands where the captain does. true: it isn't drawn (he pilots it)
func _led(u: Unit) -> bool:
	var C := _C(); var P := _P()
	if not (u.tower.possessed and P and P.active == u.tower): return false
	u.x = C.x; u.z = C.z; u.y = C.y; u.yaw = C.yaw; u.spawn_t = 1.0
	if KsU.g(C, &"pilot", null) != null: return true
	var A: Variant = C.act   # the automaton plays its own strike when he attacks (a fresh lunge per swing)
	if A is Dictionary and A.get("kind") != "pose" and not is_same(A, u.get_meta(&"_act", null)): u.set_meta(&"_act", A); u.lunge_t = 1.0; u.attacks += 1
	return false

## his own Colossus never hides him: the shader dissolves the one that stands between the eye and the captain
func _see_captain(cam: Camera3D) -> void:
	if _kinds.get("colossus") == null: return
	var C := _C(); var on: bool = cam != null and C != null and (C.get("ctl") or C.get("chase")) and not C.mode in ["tower", "keep"]
	_mat_big.set_shader_parameter("clear_line", Vector4(cam.global_position.x, cam.global_position.z, C.x, C.z) if on else Vector4.ZERO)

## every live warrior into its type's MultiMesh (V6.2 Units.render, batch 28 blow, batch 34 gait, batch 44 far meshes)
func render() -> void:
	for k in _kinds: if _kinds[k]: _kinds[k].begin()
	if list.is_empty() and _kinds.is_empty(): return
	var L: Array = list if ally == null else list.filter(func(q): return not (q.cap and q.tower == ally.post))
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	_see_captain(cam)
	var V := KsHordeMesh.View.new(cam)
	var perf := FoeMath.sys("Perf"); var E := _E()
	var lod_k: float = (E.lod_d if E else 40.0) * (70.0 / clampf(cam.fov if cam else 70.0, 5.0, 120.0))
	if perf and perf.has_method("horde_lod"): lod_k *= perf.horde_lod()
	var held := get_tree().paused   # a paused battle seen from a moving camera: no steps to read a gait from
	var now := Time.get_ticks_msec() / 1000.0 if draw_t < 0 else draw_t
	var cu: Variant = _captain_unit()
	var sword_sc := float(ty("sword").scale) * 2.0
	if native_on and native_draw and _nat:   # the same loop in C++ (KsFoeStep.render_units): mirror any change
		if _draw_nat == null: _draw_nat = ClassDB.instantiate(&"KsFoeStep")
		_draw_nat.render_units(L, _kinds, V, lod_k, cam != null, held, now, cu, sword_sc, gait, self)
		for k in _kinds: if _kinds[k]: _kinds[k].flush()
		return
	for u: Unit in L:
		if u.dead and u.death_t <= 0: continue
		if cu == u and _led(u): continue
		var H := _kind(u.type)
		if H == null: continue
		var T := ty(u.type)
		var sc: float = (sword_sc if u.cap else float(T.scale)) * (FoeMath.out_back(u.spawn_t) if u.spawn_t < 1 else 1.0)
		if u.dead: sc *= maxf(0.0, u.death_t / 0.6)
		# batch 28: a blow is a fast thrust and a slower recovery, the body twisting into it
		var ak := 1.0 - u.lunge_t
		var strike := ((_e_out(ak / 0.22) if ak < 0.22 else 1.0 - _e_io((ak - 0.22) / 0.78)) if u.lunge_t > 0 else 0.0)
		var lunge := strike * 0.42; var twist := strike * 0.32 * (1.0 if u.attacks % 2 else -1.0)
		# batch 34: THE GAIT: cadence and stride follow the real speed; the body rides the stride
		var GT: Variant = gait.get("acap" if u.cap else u.type)
		var bob := 0.0; var g_pitch := 0.0; var g_roll := 0.0
		if u.ph < 0: u.ph = randf() * 20
		if GT is Array:
			var gdt := 0.0 if is_nan(u._gt) or held else minf(0.25, maxf(0.0, now - u._gt))
			var mv := 0.0 if is_nan(u._gx) else KsU.hyp(u.x - u._gx, u.z - u._gz)
			u._gx = u.x; u._gz = u.z; u._gt = now
			if gdt > 0:
				var vi := u.gv if (mv > 3 or u.dead) else minf(14.0, mv / gdt)
				u.gv += (vi - u.gv) * minf(1.0, gdt * 9)
			var v := u.gv; var Lw: float = GT[0] * sc; var vr := v / maxf(0.2, Lw); var f := clampf(1.55 + 0.42 * vr, 1.55, 3.6)
			var aeff := asin(minf(0.9, v / f / (2 * Lw))); var wt := clampf(aeff / GT[1], 0, 1.3) * FoeMath.smooth(0.08, 0.45, v)
			u.gw += (wt - u.gw) * minf(1.0, gdt * 10)
			u.gd += PI * f * gdt * FoeMath.smooth(0.04, 0.3, v) / GAIT_OM
			var w := u.gw; var ph := fmod(u.gd * GAIT_OM, TAU); var ha: float = GT[1] * minf(w, 1.25) * sin(ph)
			bob = -GT[0] * (1 - cos(ha)) * sc + (sin(now * 1.7 + u.ph) * 0.006 * sc * (1 - w * 4) if w < 0.25 else 0.0)
			g_pitch = w * 0.05 + maxf(0.0, w - 0.8) * 0.16
			g_roll = 0.02 * w * sin(ph)
		else:
			var sb := sin(u.bob); bob = (sqrt(sb * sb + 0.02) - 0.1414) * 0.058
			if not is_nan(u._lx): u.gd += minf(1.0, KsU.hyp(u.x - u._lx, u.z - u._lz)) / sc
			u._lx = u.x; u._lz = u.z
		var pitch := g_pitch - lunge * 0.42 + ((1 - u.death_t / 0.6) * 1.2 if u.dead else 0.0)
		var yw := u.yaw + twist; var roll := (0.15 if u.hurt_t > 0 else 0.0) + twist * 0.25 + g_roll
		# which list: in view or only its shadow, and which distance mesh (batch 44; see KsHordeMesh)
		var off := 0
		var rel := Vector3(u.x, u.y, u.z) - V.cp
		if V.on:
			var dep := rel.dot(V.fw)
			var past := maxf(absf(rel.dot(V.rt)) * V.cx - dep * V.sx, absf(rel.dot(V.up)) * V.cy - dep * V.sy) - H.rad * sc - 1.5   # (leaps)
			if past > KsHordeMesh.VIEW_PAD:
				if past > KsHordeMesh.SHADOW_PAD: continue
				off = 1
		var lod := 0
		if cam and H.tiers > 1 and cu != u:
			var dd := lod_k * clampf((2.0 if u.cap else float(T.scale)) * 0.6, 0.6, 2.5)
			var ds := rel.length()
			if ds > dd * (0.92 if u.lod > 0 else 1.08):
				lod = 2 if H.tiers > 2 and ds > dd * H.k2 * (0.92 if u.lod > 1 else 1.08) else 1
		u.lod = lod
		var S := H.slots[lod * 2 + off]
		var j := S.n
		if j >= S.cap: S.grow()
		S.n = j + 1
		var buf := S.buf
		var cy := cos(yw); var sy := sin(yw); var cpp := cos(pitch); var spp := sin(pitch); var cr := cos(roll); var sr := sin(roll)
		var px := u.x + sin(u.yaw) * lunge
		var py := u.y + bob + (sin((1 - u.leap_t / 0.42) * PI) * 1.3 if u.leap_t > 0 else 0.0)
		var pz := u.z + cos(u.yaw) * lunge
		var o := j * STRIDE
		buf[o] = (cy * cr + sy * spp * sr) * sc; buf[o + 1] = (-cy * sr + sy * spp * cr) * sc; buf[o + 2] = sy * cpp * sc; buf[o + 3] = px
		buf[o + 4] = cpp * sr * sc; buf[o + 5] = cpp * cr * sc; buf[o + 6] = -spp * sc; buf[o + 7] = py
		buf[o + 8] = (-sy * cr + cy * spp * sr) * sc; buf[o + 9] = (sy * sr + cy * spp * cr) * sc; buf[o + 10] = cy * cpp * sc; buf[o + 11] = pz
		var fl := 1.5 if u.stand_t > 0 else 1.0
		buf[o + 12] = u.tint.x * fl; buf[o + 13] = u.tint.y * (0.6 if u.stand_t > 0 else fl); buf[o + 14] = u.tint.z * (0.5 if u.stand_t > 0 else fl); buf[o + 15] = 1.0
		if GT is Array:
			var gw := maxf(u.gw, strike * 0.45)
			buf[o + 16] = u.gd + strike * 0.35; buf[o + 17] = u.ph + roundf(clampf(gw, 0, 1.3) * 64) * 512
		else:
			buf[o + 16] = u.gd + u.lunge_t * 0.6; buf[o + 17] = u.ph
		buf[o + 18] = minf(0.999, maxf(0.0, strike))
		buf[o + 19] = 0.0
	for k in _kinds: if _kinds[k]: _kinds[k].flush()

## counts for HUDs and tests
func alive_n(t: Variant = null) -> int:
	var n := 0
	for u: Unit in list: if not u.dead and (t == null or u.tower == t): n += 1
	return n
