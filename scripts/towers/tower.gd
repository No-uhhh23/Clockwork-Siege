class_name Tower
extends RefCounted
## One tower on a plot: V6.2 section 16 `class Tower` (build / forms by kills / vow / stars, stats, targeting, the batch-44 mount
## aim, every attack kind but troops). Model = the exported V6.2 model (assets/models/towers/<form>.glb or vows/<vow>.glb) with its
## `group` / `headG` / `gunG` pivots and the builder metadata sidecar (out.muzzles, out.aim, pitchMin/Max, topY, gunYW, tsc...).
## Barracks troops (kind 'units') and trap meshes are the Units thread's: this calls Units.update_tower / sync_tower if present.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const POSSESS_DMG := 1.6
const POSSESS_RATE := 1.3
const POSSESS_XP := 2.0
const RANGE_PER_G := 0.02
const RANGE_GOLD_CAP := 0.6
const SNIPER_VOW_K := 1.8
const SHELL_HAND := 1.25
const UNIT_GOLD_MAX := 12
const CASTLE_COVER := 1.6
const XP_LEVEL := [0, 0, 260, 1500, 6200]
const RESET_BACK := 0.5
const ENH_GROW := 1.2
const GOD_AT := 25
const TOWER_SCALE := 1.22
const ENG_RATE := 0.12
const ENG_RANGE := 0.08
const RANGE_MUL := {"default": 1.5, "snipe": 1.25, "sky": 1.3, "units": 1.9, "aura": 1.35, "pellets": 1.4}
const FORM_K := {"yagura": 1.85, "tane": 1.85, "ozutsu": 1.4, "oyumi": 1.55, "kikanju": 1.5, "hiyatai": 1.25, "rensha": 3.1, "odeppo": 1.25, "sanpatsu": 5, "kunikuzushi": 1.8, "tetsuhau": 3.5, "bohiya": 1.35, "renki": 1.15, "oishiyumi": 2.1, "kusarigama": 5}
const ELEM_K := {"fire": 1.2, "dark": 1.15, "magiFire": 1.65, "magiDark": 2.2}
const FORM_BAL := {"onmyo": 1.31, "kaen": 1.35, "raiden": 1.25, "ozutsu": 1.44, "oyumi": 1.08, "hiyatai": 1.4, "raijin": 1.28, "fujin": 1.22, "ikazuchi": 1.11, "ofuda": 1.24, "kagami": 1.87, "odeppo": 1.09, "bohiya": 1.18, "oishiyumi": 1.33}
## Noah, Dec 31, 2026: "magic towers need a huge boost, and cannon towers need a massive boost". Damage on top of V6.2's; measured with tests/tower_power.gd.
const POWER := {"onmyo": 1.8, "kaen": 2.0, "raiden": 1.8, "shiki": 1.7, "kagutsuchi": 1.8, "kitsunebi": 2.0, "hoo": 2.6, "raijin": 1.8, "fujin": 2.0, "ikazuchi": 1.5, "ofuda": 1.7, "tokiyomi": 2.3, "kagami": 2.0,
	"ozutsu": 2.6, "kunikuzushi": 2.8, "tetsuhau": 2.6, "bohiya": 3.4}
## a form's whole damage factor, before anything the tower has earned
static func form_k(f: String) -> float: return float(ELEM_K.get(ELEM_OF.get(f, ""), 1.0)) * float(FORM_K.get(f, 1.0)) * float(FORM_BAL.get(f, 1.0)) * float(POWER.get(f, 1.0))
const ELEM_OF := {"kaen": "fire", "kagutsuchi": "fire", "kitsunebi": "fire", "hoo": "fire", "enjutsu": "magiFire", "shiki": "dark", "ofuda": "dark", "tokiyomi": "dark", "kagami": "dark", "anjutsu": "magiDark"}
const AIM_BORE := {"bolt": 1, "pellets": 1, "shell": 1, "salvo": 1, "snipe": 1, "ray": 1, "cone": 1, "chain": 1, "beam": 1, "hook": 1}

var plot: Variant; var x := 0.0; var y := 0.0; var z := 0.0
var form: Variant = null; var level := 0; var vow: Variant = null; var xp := 0.0; var stars := 0; var kp := 0.0; var xp_v := 0.0
var god_on := false; var mode := "first"; var mode_set := false; var cd := 0.4
var model: Dictionary = {}   # {root, group, headG, gunG, out, topY, gunYW, palette, tsc, headK, mat}
var st: Dictionary = {}; var fx: Dictionary = {}
var possessed := false; var remote := false; var res := 0.0; var res_per_hit := 1.0; var dmg_total := 0.0; var kills := 0; var wave_kills := 0
var haste := 0.0; var aura_dmg := 0.0; var aura_range := 0.0; var cap_aura_rate := 0.0; var cap_aura_dmg := 0.0
var spin_up := 0.0; var yaw := 0.0; var pitch := 0.0; var recoil := 0.0; var target: Variant = null; var retarget := 0.0
var beam_t := 0.0; var beam_targets: Array = []; var orbit: Array = []; var trap_list: Array = []; var salvo_q: Array = []
var stream_cd := [0.0, 0.0, 0.0, 0.0, 0.0]; var stream_t: Array = []
var thirst := 0.0; var tempo := 0.0; var flash_t := 0.0; var over_t := 0.0; var volley_t := 0.0; var time_slow_t := 0.0; var jam_t := 0.0
var dmg_scale := 1.0; var hp_scale := 1.0; var rate_scale := 1.0; var base_range := 10.0; var range_gold := 0.0
var muzzle_idx := 0; var muzzle_x := 0.0; var muzzle_y := 0.0; var muzzle_z := 0.0
var manual_fire := false; var alive_t := 0.0
var smoke_t := 0.0
var enh := 0; var spent := 0.0; var dur := 0.0; var dur_max := 0.0; var broken := false; var engineer: Variant = null; var captain_in := false
var hit_flash_t := 0.0; var face_yaw := 0.0
var aim_err := 0.0; var aim_ok := true; var aimed_at: Variant = null; var aim_wait := 0.0; var aim_for: Variant = null; var aim_mi := 0
var col_t := -1.0; var moon := 0; var moon_t := -9.0
var chains: Array = []; var chain_fury := -1.0; var c_idle := 0.0   # batch 19/32 ChainSaw (KsChainSaw)
var sun_g: Node3D = null; var sun_k := 0.0; var sun_away := 0.0; var sun_t := -1.0   # batch 47 Black Sun (KsBlackSun)
var no_anim := false
# barracks troops (the Units port owns these: V6.2 t.units / t.capUnit / t.rally / t.leadMul / t.autoDead / t.noEng)
var units: Array = []; var cap_unit: Variant = null; var rally: Variant = null; var lead_mul := 1.0; var auto_dead := false; var auto_hp: Variant = null; var no_eng := false
var _beat := 0.0; var _arm := 0.0   # a war drum's skin struck, a trap thrower's arm swinging
var _charge := 0.0; var _heat := 0.0; var _charge0 := NAN; var _heat0 := NAN; var _mat0: ShaderMaterial = null   # as last sent to the shader

func _init(p: Variant) -> void:
	plot = p; x = float(KsU.g(p, &"x", 0.0)); y = float(KsU.g(p, &"y", KsU.ground_y(x, float(KsU.g(p, &"z", 0.0))))); z = float(KsU.g(p, &"z", 0.0))
	muzzle_x = x; muzzle_y = y + 5; muzzle_z = z

static func towers_t() -> Dictionary: return KsU.data().table("towers")
static func vows_t() -> Dictionary: return KsU.data().table("vows")
func def() -> Dictionary: return towers_t().get(form, {}) if form else {}
var branch: Variant:
	get:
		if form == null: return null
		if form != _br_of: _br_of = form; _br = def().get("br")   # (asked several times a step)
		return _br
var _br: Variant = null; var _br_of: Variant = null
func range_() -> float: return base_range * (1 + aura_range) * (1.15 if possessed and not remote else 1.0)
func poss() -> bool: return possessed and not remote

# ---------- forms by kills (batch 40), XP stars after the vow ----------
static func xp_for_star(k: int) -> float: return round(14000 * pow(1.45, k))
static func kill_level() -> Array: return KsU.data().table("kill_level")
func next_xp() -> float:
	if level <= 0: return 0
	if level < 4: return XP_LEVEL[level + 1]
	if _nx_stars == stars and _nx_v == xp_v: return _nx   # (asked for every blow the tower deals)
	var need: float = XP_LEVEL[4] + xp_v
	for k in stars + 1: need += xp_for_star(k)
	_nx = need; _nx_stars = stars; _nx_v = xp_v
	return need
var _nx := 0.0; var _nx_stars := -1; var _nx_v := 0.0
func prev_xp() -> float:
	if level < 4: return XP_LEVEL[level]
	var need: float = XP_LEVEL[4] + xp_v
	for k in stars: need += xp_for_star(k)
	return need
func can_upgrade() -> bool: return level >= 1 and level < 4 and kp >= float(kill_level()[level + 1])
func kills_left() -> int: return maxi(0, ceili(float(kill_level()[level + 1]) - kp)) if level >= 1 and level < 4 else 0
func prog_pct() -> float:
	if level >= 4: return clampf((xp - prev_xp()) / maxf(1, next_xp() - prev_xp()), 0, 1)
	if level < 1: return 0.0
	var a := float(kill_level()[level]); var b := float(kill_level()[level + 1])
	return clampf((kp - a) / maxf(1, b - a), 0, 1)
func add_kills(n: float) -> void: if n > 0 and form: kp += n
func options() -> Array:
	if level == 0: return ["heisha", "onmyo", "yagura"]
	if level < 3: return def().get("next", [])
	if level == 3: return def().get("vows", [])
	return []

## apply an upgrade choice: a form id (levels 1-3) or a vow id (level 4). anim: the batch-49 rebuild animation (TowerUp)
func choose(id: String, anim := true) -> bool:
	if level == 0: form = id; level = 1
	elif level < 3:
		if not (id in def().get("next", [])): return false
		form = id; level += 1
	elif level == 3:
		if not (id in def().get("vows", [])): return false
		vow = id; level = 4; xp_v = maxf(0, xp - XP_LEVEL[4])
	else: return false
	var old: Dictionary = model if anim and not no_anim and model.size() else {}
	if old.size(): model = {}
	rebuild()
	var tw := KsU.node("Towers")
	if anim and not no_anim and tw: tw.tower_up_start(self, old)
	elif old.size(): free_model(old)
	KsU.emit("towerBuilt" if level == 1 else "towerUpgrade", self, id)
	return true

## the model for a form (+vow): the exported V6.2 model with its pivots and builder metadata
## from: a folder of GLB files not imported yet (tests/tower_shot.gd), "" = the game's own models
## a fresh copy of a tower material. Material.duplicate() lists the shader's uniforms through the RenderingServer, which makes a
## separate render thread sync; so the template's values are read once and set on a new ShaderMaterial instead
static var _MATS := {}
static func _mat_of(path: String) -> ShaderMaterial:
	if not _MATS.has(path):
		var t := load(path) as ShaderMaterial; var vals := {}
		for u in t.shader.get_shader_uniform_list(): vals[u.name] = t.get_shader_parameter(u.name)
		_MATS[path] = [t, vals]
	var T: Array = _MATS[path]; var src: ShaderMaterial = T[0]
	var m := ShaderMaterial.new(); m.shader = src.shader; m.render_priority = src.render_priority
	if src.next_pass: m.next_pass = src.next_pass
	for k in T[1]: if T[1][k] != null: m.set_shader_parameter(k, T[1][k])
	return m

static func load_model(f: String, v: Variant, from := "") -> Dictionary:
	var cat := "vows" if v else "towers"; var id: String = v if v else f
	var root := _scene(cat, id, from); if root == null: return {}
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s/%s.json" % [from, cat, id])) if from != "" and FileAccess.file_exists("%s/%s/%s.json" % [from, cat, id]) else KsU.data().model_meta(cat, id)
	var grp: Node3D = root.find_child("group", true, false); if grp == null: grp = root
	var m := {"root": root, "group": grp, "headG": root.find_child("headG", true, false), "gunG": root.find_child("gunG", true, false), "out": meta.get("out", {}),
		"topY": float(meta.get("topY", 6.0)), "gunYW": float(meta.get("gunYW", 1.0)), "palette": meta.get("palette", {}), "tsc": float(meta.get("tsc", TOWER_SCALE)), "foot": float(meta.get("hd", {}).get("foot", 0.0)), "foot_r": float(meta.get("hd", {}).get("foot_r", 99.0)), "headK": float(meta.get("headK", 1.0))}
	if m.headG == null: m.headG = grp
	if m.gunG == null: m.gunG = m.headG
	if not m.out.has("muzzles") or m.out.muzzles.is_empty(): m.out.muzzles = [[0, 0, 1]]
	m.base_gun_pos = (m.gunG as Node3D).position
	# put together from pieces (tools/models/towers.js): the branch's body for this tier, and for a vow the head and gun of its form
	var hd: Dictionary = meta.get("hd", {})
	if hd.has("body"):
		_pieces(_scene("towers", body_file(str(hd.body)), from), {"body": grp})
		var bd: Node3D = grp.get_node_or_null("body") if hd.has("sy") else null
		if bd: bd.scale.y = float(hd.sy)   # a vow stands a little taller on its form's base
	if hd.has("form"):
		_pieces(_scene("towers", hd.form, from), {"head": m.headG, "drumMesh": m.headG, "arm": m.headG, "gun": m.gunG, "drum": m.gunG})
		var pz := float(m.out.get("pivotZ", 0.0))
		for c: Node3D in m.gunG.get_children(): if c.name.begins_with("gun"): c.position.z = -pz
	for k in ["drum", "drumMesh", "arm"]:
		var n: Node3D = grp.find_child(k, true, false); if n == null: continue
		m[k] = n
		if k == "drum": n.position.z = float(m.out.get("drumZ", n.position.z))
	_burn(m, meta, hd, f if hd.has("form") else "", from)
	# one material per tower: its colours, and its own charge / heat glow
	var mat := _mat_of("res://shaders/ks_tower.tres" if hd.size() else "res://shaders/ks_vertex_pbr.tres")
	if hd.size():
		var pal := PackedVector3Array(); for c in hd.paint: pal.append(Vector3(c[0], c[1], c[2]))
		mat.set_shader_parameter("pal", pal); mat.set_shader_parameter("gi", float(hd.gi))
	if m.palette.get("glow"): mat.set_shader_parameter("charge_col", Color(m.palette.glow))
	KsTowerMesh.use(root, mat)
	m.mat = mat
	return m

## the live fires of all the pieces it is put together from (TowerFire). m.fires: the ones on its head and gun, out while he looks through them
static func _burn(m: Dictionary, meta: Dictionary, hd: Dictionary, form_: String, from: String) -> void:
	var glow := Color(str(m.palette.get("glow", "#ff8a2a"))); var up: Array[Node3D] = []
	var lists := [[meta, 1.0]]
	if hd.has("body"): lists.append([_meta("towers", body_file(str(hd.body)), from), float(hd.get("sy", 1.0))])
	if form_ != "": lists.append([_meta("towers", form_, from), 1.0])
	for L in lists:
		for what: String in ["fires", "smokes"]:
			var by: Dictionary = L[0].get(what, {})
			for n: String in by:
				var on: Node3D = m.gunG if n.begins_with("gun") else m.headG if n.begins_with("head") or n == "mount" else m.group
				var fi := TowerFire.light(on, by[n], glow, [Transform3D()], L[1]) if what == "fires" else TowerFire.smoke(on, by[n], L[1])
				if fi and on != m.group: up.append(fi)
	m.fires = up

static func _meta(cat: String, id: String, from: String) -> Dictionary:
	var p := "%s/%s/%s.json" % [from, cat, id]
	if from != "" and FileAccess.file_exists("%s/%s/%s.glb" % [from, cat, id]):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null
		return d if d is Dictionary else {}
	return KsU.data().model_meta(cat, id)

## "A1" = a branch's body for a tier, "nagae" = the form's own base
static func body_file(b: String) -> String: return ("body_" if b.length() == 2 else "base_") + b

static func _scene(cat: String, id: String, from: String) -> Node3D:
	if from != "" and FileAccess.file_exists("%s/%s/%s.glb" % [from, cat, id]):   # (what the folder lacks is the game's own)
		var doc := GLTFDocument.new(); var gs := GLTFState.new()
		return doc.generate_scene(gs) as Node3D if doc.append_from_file("%s/%s/%s.glb" % [from, cat, id], gs) == OK else null
	var ps: Variant = KsU.data().model(cat, id)
	return ps.instantiate() as Node3D if ps else null

## moves the named meshes of a model under a tower's own pivots
static func _pieces(src: Node3D, to: Dictionary) -> void:
	if src == null: push_error("Tower: a piece is missing"); return
	for k: String in to:
		var n: Node = src.find_child(k, true, false); if n == null: continue
		n.owner = null; n.get_parent().remove_child(n); (to[k] as Node).add_child(n)
	src.free()

static func free_model(m: Dictionary) -> void:
	if m.size() and is_instance_valid(m.root): m.root.queue_free()

func rebuild() -> void:
	if model.size(): free_model(model)
	model = load_model(form, vow)
	if model.is_empty(): push_error("Tower: no model for %s/%s" % [form, vow]); return
	var tw := KsU.node("Towers")
	var layer: Node = tw.layer if tw else (Engine.get_main_loop() as SceneTree).root
	layer.add_child(model.root)
	model.group.position = Vector3(x, y - 0.32, z)
	face_yaw = atan2(x, z)
	if branch == "A": model.group.rotation.y = face_yaw
	yaw = face_yaw
	compute_stats()
	orbit = []; beam_targets = []; salvo_q = []
	if st.get("kind") == "orbit": make_orbit()
	KsU.call_sys("Units", &"sync_tower", [self])
	flash_t = 1.0
	if model.mat: model.mat.set_shader_parameter("charge", 1.0 if possessed else 0.0)
	build_modules()
	update_matrices()

# ---------- gold enhancement, durability ----------
static func nice_num(n: float) -> float:
	n = round(n)
	if n < 20: return n
	if n < 100: return round(n / 5) * 5
	var m := pow(10, floor(log(n) / log(10)) - 1)
	return round(n / m) * m
func enhance_cost() -> float:
	var C := KsU.node("Castle")   # Quartermaster takes a share off
	return nice_num(30 * pow(ENH_GROW, enh) * (1 + 0.15 * maxi(0, level - 1)) * (float(C.quarter_k()) if C and C.has_method(&"quarter_k") else 1.0))
func enhance() -> bool:
	if KsNet.co and KsNet.co.ask("enhance", [KsU.node("World").plots.find(plot)]): return true
	if not form: return false
	var c := enhance_cost()
	var loot := KsU.node("Loot")
	if loot and loot.has_method(&"spend") and not loot.spend(c): return false
	spent += c; enh += 1
	compute_stats(); build_modules()
	KsU.call_sys("Units", &"sync_tower", [self, true])
	KsU.fx(&"ring", [x, y + 0.2, z, 3.6, [3.2, 2.6, 1.0], 0.5])
	KsU.fx(&"sparks", [x, y + _top() * 0.6, z, 14, 6, [4, 3, 1.4], 0.5, 0.08])
	KsU.sfx("enhance", {"x": x, "z": z, "level": enh})
	ascend_fx(0.5 + minf(0.5, vpw() * 0.03))
	var tw := KsU.node("Towers"); if tw: tw.tower_up_pulse(self)
	KsU.emit("enhance", self)
	check_god()
	return true
func _top() -> float: return float(model.get("topY", 4.0))
func ups() -> int: return maxi(0, level - 1) + enh + stars
func vpw() -> int: return enh + stars

## V6.2 buildModules: the reinforcement / star dressing (KsDress) and the TITAN halo
func build_modules() -> void:
	for n in [mods, mods2]: if n != null and is_instance_valid(n): n.queue_free()
	mods = null; mods2 = null
	if model.is_empty(): return
	var d := KsDress.build(self)
	mods = d.mods; mods2 = d.mods2; mods_spin = d.spin
	build_god()
	if possessed: see_through(branch != "A" or remote)   # he raised it from inside

# ---------- TITAN form (V6.2 batch 9/12) ----------
## after GOD_AT upgrades a tower may ascend (the player pays god_cost in the tower panel: Towers.ascend_god(t)); one at a time.
## Every GOD_EVERY s it unleashes its branch's power, worth GOD_DPS seconds of its own fire.
const GOD_COST_K := 3.0; const GOD_EVERY := {"A": 7.0, "B": 5.0, "C": 6.0}; const GOD_DPS := 4.0
const GOD_NAME := {"A": "Titan's Roar", "B": "Divine Judgment", "C": "Heaven's Barrage"}
const GOLD := [5.0, 3.8, 1.4]
var mods: Node3D = null; var mods2: Node3D = null; var mods_spin := false   # KsDress (V6.2 buildModules)
var god_t := 0.0; var god_saved := false; var god_told := false; var god_g: Node3D = null
## eligible (god_on is the chosen form)
var god: bool:
	get: return form != null and ups() >= GOD_AT
func god_cost() -> float: return nice_num(GOD_COST_K * enhance_cost())
func god_name() -> String: return GOD_NAME.get(branch, "")

## bots, attract battles and restored saves ascend on their own; a player gets a "godReady" (Hud toast) and chooses
func check_god(silent := false) -> void:
	if not god or god_on: return
	var B := KsU.node("Battle"); var G := KsU.node("Game")
	var auto: bool = (B != null and bool(B.get("attract"))) or (G != null and G.get("bot") != null and bool(G.bot.get("on")))
	var tw := KsU.node("Towers"); var others: bool = tw != null and tw.list.any(func(o): return o != self and o.god_on)
	if silent and god_saved:
		god_saved = false
		if others: return
	elif auto:
		if others: return
	else:
		if not god_told and not silent: god_told = true; KsU.emit("godReady", self)
		return
	god_on = true; god_t = 2.0
	compute_stats(); KsU.call_sys("Units", &"sync_tower", [self, true]); build_modules()
	if silent or auto: return
	god_fx()

## the burst of light when it ascends to TITAN form (V6.2 checkGod / Battle.ascendGod)
func god_fx() -> void:
	ascend_fx(2)
	var top: float = model.get("topY", 6.0)
	KsU.fx(&"glow", [x, y + top, z, 18, GOLD, 0.6])
	for i in 4: KsU.combat().after(0.15 * i, func(): KsU.fx(&"ring", [x, y + 0.3, z, 6 + i * 4, [5, 3.6, 1.2], 0.8, 1.4]))
	KsU.shake(0.5); KsU.sfx("godMode", {"x": x, "z": z})
	KsU.call_sys("Hud", &"banner", [str(def().get("name", form)) if not vow else str(KsU.data().table("vows")[vow].get("name", vow)), "TITAN FORM", "New power · " + god_name(), "god"])
	KsU.emit("godForm", self)

func lose_god() -> void:
	if not god_on: return
	god_on = false
	compute_stats(); KsU.call_sys("Units", &"sync_tower", [self, true]); build_modules()
	if model.size():
		KsU.fx(&"ring", [x, y + 0.3, z, 6, [1.6, 1.3, 0.8], 0.6])
		KsU.fx(&"smoke", [x, y + float(model.get("topY", 6.0)), z, 6, 1.6, [0.6, 0.55, 0.45], 0.5, 1.4, 1])

## a turning golden halo crowns a TITAN tower (V6.2 buildModules godG; over an aiming tower it rings the deck at out.godY)
func build_god() -> void:
	if god_g and is_instance_valid(god_g): god_g.queue_free()
	god_g = null
	if not god_on or model.is_empty(): return
	var g := MeshInstance3D.new(); g.name = "godG"; g.mesh = KsDress.part("titan"); g.material_override = model.mat
	model.group.add_child(g)
	var out: Dictionary = model.out
	if out.has("godY"): g.position.y = float(out.godY); var k := float(out.get("godR", 1.6)) / 1.6; g.scale = Vector3(k, 1, k)
	else: g.position.y = float(model.get("topY", 6.0)) / float(model.get("tsc", 1.0)) + 1.2
	god_g = g

## V6.2 godDps: the tower's own damage a second, the base of its power
func god_dps() -> float:
	var m := dmg_mul(); var r := rate_mul() / (POSSESS_RATE if poss() else 1.0)
	var kind: String = st.get("kind", "")
	if kind == "units": var u: Dictionary = st.units; return float(u.dmg) * m * maxf(1, float(u.get("n", 1))) * float(u.get("rate", 1.0)) * 0.7
	if kind == "traps": return float(st.traps.dmg) * m * 1.6
	if kind == "aura": return 45.0 * m
	return float(st.get("dmg", 10.0)) * m * float(st.get("rate", 1.0)) * r * minf(4, float(st.get("multi", st.get("streams", 1)) if st.get("multi", st.get("streams")) else 1))

func god_update(dt: float) -> void:
	god_t -= dt
	if god_g and is_instance_valid(god_g): god_g.rotation.y += dt * 0.8
	if randf() < dt * 6:
		var a := randf() * TAU
		KsU.fx(&"add", [x + cos(a) * 2.2, y + 0.3, z + sin(a) * 2.2, 0, 2 + randf() * 2, 0, 1.2, 0.16, 0.03, [4, 3, 1.2], 0.8])
	var B := KsU.node("Battle")
	if god_t > 0 or (B and B.has_method(&"is_prep") and B.is_prep()): return
	var reach := range_() * 1.25
	var near: Array = KsU.combat().nearest_n(x, z, reach, 12, null, true)
	if near.is_empty(): god_t = 0.5; return
	god_t = GOD_EVERY.get(branch, 6.0)
	var total := god_dps() * GOD_DPS; var top: float = model.get("topY", 6.0); var C := KsU.combat()
	if branch == "C" and st.get("kind") != "units":
		# Heaven's Barrage: a fan of golden rockets, one per ram
		var n := mini(10, near.size() + 4); var per := total / n
		for i in n:
			var e: Variant = near[i % near.size()]
			C.after(i * 0.06, func():
				if not KsU.alive(e) or model.is_empty(): return
				C.fire({"kind": "rocket", "x": x, "y": y + top + 1, "z": z, "tx": e.x, "ty": e.y + 4, "tz": e.z, "target": e, "speed": 26.0, "homing": 12.0, "dmg": per, "dtype": "fire", "src": self, "splash": 1.8, "splash_frac": 0.6, "st": {}, "fx": {}, "trail": "rocket", "range": reach + 10, "life": 4.0})
				KsU.fx(&"glow", [x, y + top + 1, z, 2, GOLD, 0.15]))
		KsU.sfx("godC", {"x": x, "z": z})
	elif branch == "B":
		# Divine Judgment: pillars of light strike the three toughest rams
		var tg := near.duplicate(); tg.sort_custom(func(a, b): return KsU.f(a, &"hp", 0.0) > KsU.f(b, &"hp", 0.0)); tg = tg.slice(0, 3)
		var col := Color(str(model.palette.get("glow", "#ffcc66")))
		for i in tg.size():
			var e: Variant = tg[i]; var nt := tg.size()
			C.after(i * 0.18, func():
				if not KsU.alive(e): return
				KsU.fx(&"beam", [e.x, e.y + 40, e.z, e.x, e.y, e.z, 1.6, GOLD, 0.4]); KsU.fx(&"beam", [e.x, e.y + 40, e.z, e.x, e.y, e.z, 0.6, [col.r * 4, col.g * 4, col.b * 4], 0.5])
				KsU.fx(&"ring_train", [e.x, e.y + 40, e.z, e.x, e.y, e.z, 2.6, GOLD, 0.5])
				KsU.fx(&"ring", [e.x, e.y + 0.2, e.z, 4.5, GOLD, 0.6, 1.4]); KsU.fx(&"glow", [e.x, e.y + 1, e.z, 6, GOLD, 0.3])
				KsU.fx(&"sparks", [e.x, e.y + 1, e.z, 24, 9, GOLD, 0.6, 0.12])
				C.splash({"splash": 3.2, "dmg": total / nt, "dtype": "magic", "src": self, "st": {}, "splash_frac": 0.45, "ground": false}, e.x, e.y + 0.5, e.z, null)
				for o in C.near(e.x, e.z, 3.2): C.stun(o, 1)
				KsU.shake(0.12, e.x, e.z))
		KsU.sfx("godB", {"x": x, "z": z})
	else:
		# War God's Roar: a golden shockwave where the rams are thickest near the squad
		var c: Variant = near[0]
		KsU.fx(&"ring", [c.x, c.y + 0.2, c.z, 8, GOLD, 0.7, 2]); KsU.fx(&"ring", [c.x, c.y + 0.4, c.z, 5, [5, 2.4, 1], 0.5, 1.4])
		KsU.fx(&"glow", [c.x, c.y + 1, c.z, 8, GOLD, 0.3]); KsU.fx(&"smoke", [c.x, c.y, c.z, 8, 2.2, [0.55, 0.48, 0.38], 0.5, 1.2, 1.4])
		C.splash({"splash": 7.0, "dmg": total, "dtype": "melee", "src": self, "st": {}, "splash_frac": 0.55, "ground": true}, c.x, c.y + 0.5, c.z, null)
		for o in C.near(c.x, c.z, 7): C.stun(o, 1.3)
		KsU.shake(0.2, c.x, c.z); KsU.sfx("godA", {"x": c.x, "z": c.z})
	KsU.fx(&"glow", [x, y + top + 1.2, z, 5, GOLD, 0.25])

func damage_tower(amt: float, _src: Variant = null) -> void:
	if not form or not (amt > 0): return
	dur = maxf(0, dur - amt); hit_flash_t = 0.3
	if dur <= 0 and not broken:
		broken = true
		KsU.fx(&"explosion", [x, y + _top() * 0.5, z, 3, "fire"])
		var F: Variant = KsU.node("FX")
		if F: for i in 10: F.chunks.add(x, y + _top() * 0.6, z, (randf() - 0.5) * 8, 4 + randf() * 5, (randf() - 0.5) * 8, 0.25 + randf() * 0.3, [0.3, 0.22, 0.15], 2, 10)
		KsU.sfx("towerBreak", {"x": x, "z": z})
		KsU.emit("towerBroken", self)
		var P := KsU.node("Possess")
		if P and P.active == self: P.exit("map" if remote else "foot")
func repair(amt: float) -> void:
	if not form or dur >= dur_max: return
	dur = minf(dur_max, dur + amt)
	if broken and dur >= dur_max * 0.35: broken = false; KsU.fx(&"ring", [x, y + 0.2, z, 3, [2.4, 2.2, 1.2], 0.5]); KsU.emit("towerFixed", self)
## the tower panel's paid repair (V6.2 buyRepair)
func buy_repair() -> bool:
	if KsNet.co and KsNet.co.ask("repair", [KsU.node("World").plots.find(plot)]): return true
	var c := repair_cost()
	var loot := KsU.node("Loot")
	if c <= 0 or (loot and loot.has_method(&"spend") and not loot.spend(c)): return false
	repair(1e9)
	KsU.sfx("repair", {"x": x, "z": z}); KsU.emit("repaired", self)
	KsU.fx(&"sparks", [x, y + 2, z, 16, 5, [3.4, 2.4, 1.2], 0.5, 0.07])
	return true
func repair_cost() -> float:
	var c := ceilf((dur_max - dur) * 0.35)
	return 0.0 if c <= 0 else maxf(5, ceilf(c / 5) * 5)
func reset_value() -> Dictionary: return {"gold": maxf(0, floor(spent * RESET_BACK) - (repair_cost() if dur < dur_max else 0.0)), "xp": floor(xp * RESET_BACK), "kp": kp * RESET_BACK}

# deep copy + V6.2's vow mods ('x1.5' multiply, '=v' set, '+v' add on dotted paths)
static func apply_mods(s: Dictionary, mods: Dictionary) -> Dictionary:
	var o := s.duplicate(true)
	for key in mods:
		var path: PackedStringArray = key.split(".")
		var obj: Dictionary = o
		for i in path.size() - 1:
			if not (obj.get(path[i]) is Dictionary): obj[path[i]] = {}
			obj = obj[path[i]]
		var k := path[path.size() - 1]; var v: String = str(mods[key])
		if v.begins_with("x"): obj[k] = float(obj.get(k, 0)) * float(v.substr(1))
		elif v.begins_with("="): obj[k] = JSON.parse_string(v.substr(1)) if v.substr(1).begins_with("[") else float(v.substr(1))
		elif v.begins_with("+"): obj[k] = float(obj.get(k, 0)) + float(v.substr(1))
	return o

static func _meta_mul(t: Tower) -> Dictionary:
	var m: Variant = KsU.call_sys("Meta", &"tower_mul", [t])
	return m if m is Dictionary else {"dmg": 1.0, "range": 1.0, "rate": 1.0, "hp": 1.0}

func compute_stats() -> void:
	var T := def()
	var s: Dictionary = T.get("st", {}).duplicate(true)
	var f := {}
	if vow:
		var V: Dictionary = vows_t().get(vow, {})
		s = apply_mods(s, V.get("mods", {}))
		f = V.get("fx", {}).duplicate(true)
		if V.get("detect"): s.detect = true
	st = s; fx = f
	if st.has("mark") and not (st.mark is Array): st.mark = null
	# Mark 2: towers hit harder (you can't cover every side of a centre castle)
	if st.get("dmg"): st.dmg = float(st.dmg) * 1.3
	if st.get("units") is Dictionary: st.units.dmg = float(st.units.get("dmg", 0)) * 1.25
	if st.get("traps") is Dictionary: st.traps.dmg = float(st.traps.dmg) * 1.3
	if fx.get("spiders"): var u := {"type": "spider", "roam": true, "block": 0}; u.merge(fx.spiders, true); st.units = u
	if st.get("sweep") is Dictionary: st.sweep.dmg = float(st.sweep.dmg) * 1.3
	if st.get("kind") == "units" and st.get("units") is Dictionary:
		var one := int(st.units.get("n", 1)) <= 1
		st.units.n = int(st.units.get("n", 1)) + (mini(4, enh / 4) if one else mini(UNIT_GOLD_MAX, enh / 2)) + mini(2, stars / 3) + (1 if god_on else 0)
		st.units.respawn = float(st.units.get("respawn", 7)) * maxf(0.4, pow(0.92, enh))
	var meta := _meta_mul(self)
	dmg_scale = float(meta.dmg) * pow(1.12, stars) * (1 + 0.08 * enh) * form_k(str(form))
	for k in ["fireField", "smokeField"]: if fx.get(k) is Dictionary: fx[k].dps = float(fx[k].dps) * dmg_scale   # the fire and smoke a shell leaves grow with the tower too
	hp_scale = float(meta.hp) * (1 + 0.1 * stars) * (1 + 0.05 * enh)
	var C := KsU.node("Castle")
	if branch == "A" and C and C.has_method(&"drill_hp_k"): hp_scale *= float(C.drill_hp_k())   # Barracks Drills
	rate_scale = float(meta.rate) * (1 + 0.03 * stars)
	base_range = float(st.get("range", 10)) * float(meta.range) * float(RANGE_MUL.get(st.get("kind"), RANGE_MUL.default))
	range_gold = minf(RANGE_GOLD_CAP, RANGE_PER_G * enh)
	base_range *= 1 + range_gold
	if C: base_range *= 1 + float(C.shop_val("lookout"))   # batch 16: Watchtowers
	if form == "odeppo" and vow: base_range *= SNIPER_VOW_K
	if engineer != null and KsU.g(engineer, &"state") == "eng":
		rate_scale *= 1 + ENG_RATE; base_range *= 1 + ENG_RANGE
		if st.get("spread"): st.spread = float(st.spread) * 0.5
	var dm := roundf((110 + 40 * level + 15 * stars + 12 * enh) * (1.2 if vow else 1.0))
	if dur_max <= 0: dur_max = dm; dur = dm
	elif dm != dur_max: dur = minf(dm, dur / dur_max * dm + maxf(0, dm - dur_max) * 0.5); dur_max = dm
	var k: String = st.get("kind", "")
	var hits_per_shot := minf(float(st.chain), 4) if k == "chain" else 4.0 if k == "pellets" else minf(float(st.multi), 4) if st.get("multi") else float(st.streams) if st.get("streams") else float(st.units.get("n", 1)) if k == "units" else 1.5
	var rate := float(st.units.get("rate", 1)) if k == "units" else 4.0 if k == "beam" else float(st.orbit.n) / float(st.orbit.cd) if k == "orbit" else float(st.get("rate", 1))
	res_per_hit = 100.0 / maxf(1, 22 * rate * hits_per_shot)
	var arm: Variant = st.units.get("ranged") if k == "units" else null
	_shot_hz = 0.0 if k in ["beam", "orbit", "aura", "hook"] else float(arm.get("rate", rate)) if arm is Dictionary else rate

## co-op, host's side: the friend is in here. His own copy fires it and sends what it hits, so what this one fires is only for show
var guest_in := false
func dmg_mul() -> float:
	if guest_in: return 0.001
	var P := KsU.node("Possess")
	var pm := POSSESS_DMG * (float(P.streak_mul) if P and P.active == self else 1.0) if poss() else 1.0
	return dmg_scale * (1 + aura_dmg + cap_aura_dmg) * pm * (1.25 if captain_in and not possessed else 1.0) * (1 + thirst) * (1.5 if over_t > 0 else 1.0) * _castle_k(&"tower_dmg") * _step_k

## A gun fires in a step or it doesn't, so its rate goes by whole steps: one of 20 shots a second gives 15 at 30 steps a second and 10 at 20 steps, and one of 40
## gives 30 and 20. In a great fight (Game._pace_slow, x2, x3) a late castle would lose a third of its power that way, just when it is needed. There each
## shot counts for what the gun gives at 30 steps (and at 60, nearly): dmg_mul carries it
var _step_k := 1.0
var _shot_hz := 0.0   # shots a second before rate_mul (0: fires by the second, not by the shot)
func _step_share(dt: float) -> void:
	_step_k = 1.0
	if dt <= 0.0341 or _shot_hz <= 0.0 or possessed: return
	var r := _shot_hz * rate_mul()
	_step_k = 30.0 * dt * ceilf(1.0 / (dt * r) - 1e-6) / ceilf(30.0 / r - 1e-6)

## every upgrade (each gold reinforcement and each evolution) fires 10% faster
func rate_mul() -> float:
	return KsTrialNow.tower * rate_scale * pow(1.1, enh + maxi(0, level - 1)) * (1 + haste + cap_aura_rate) * (POSSESS_RATE if poss() else 1.0) * (1 + tempo * 0.02) * (1.6 if over_t > 0 else 1.0) * (0.5 if time_slow_t > 0 else 1.0) * _castle_k(&"tower_rate")

## the castle's branch buffs (V6.2 Castle.towerDmg / towerRate: CBUFF tracks + keep sync); 1 without a castle
func _castle_k(fn: StringName) -> float:
	var C := KsU.node("Castle")
	if C != _ck_of: _ck_of = C; _ck_has = C != null and C.has_method(&"tower_dmg") and C.has_method(&"tower_rate")
	if _ck_has: return float(C.tower_dmg(self)) if fn == &"tower_dmg" else float(C.tower_rate(self))
	return 1.0
static var _ck_of: Node = null; static var _ck_has := false

static var _xk0 := 0.0   # the two table factors of credit()'s XP share
## credit()'s factors that are the same for every tower all step (KsShots.credit): [Meta.xp_mul, the horde and castle share]
static func xp_shares() -> PackedFloat64Array:
	var M := KsU.node("Meta"); var W := KsU.node("Waves"); var S: Variant = W.get("siege") if W else null; var C := KsU.node("Castle")
	if _xk0 == 0.0: _xk0 = float(KsU.data().table("b6_hp").ram) * float(KsU.data().table("horde").txp)
	return PackedFloat64Array([1.0 * (float(M.xp_mul) if M else 1.0), 1.0 / (_xk0 * (float(S.mul()) if S != null and S.has_method(&"mul") else 1.0)),
		float(C.vet_k()) if C and C.has_method(&"vet_k") else 1.0])

## called by Enemies.damage for every point dealt by this tower (KsShots.credit is its copy for a tower's plain shots)
func credit(dmg: float, e: Variant = null, dot := false) -> void:
	if not (dmg > 0): return
	var M := KsU.node("Meta")
	var xpm := (POSSESS_XP if possessed else 1.0) * (float(M.xp_mul) if M else 1.0)
	var tw := KsU.node("Towers")
	var behind := maxf(0, (tw.max_level if tw else 1) - level)
	# batch 6/14: tougher rams and swollen hordes don't speed up tower growth
	var W := KsU.node("Waves"); var S: Variant = W.get("siege") if W else null
	if _xk0 == 0.0: _xk0 = float(KsU.data().table("b6_hp").ram) * float(KsU.data().table("horde").txp)
	var xk := 1.0 / (_xk0 * (float(S.mul()) if S != null and S.has_method(&"mul") else 1.0))
	var C := KsU.node("Castle")
	xp += dmg * xpm * 0.75 * (1 + behind * 0.6) * xk * (float(C.vet_k()) if C and C.has_method(&"vet_k") else 1.0)   # batch 37b: Veteran Crews
	if KsU.alive(e):
		var A: Array = e.t_ast if e is Foe else KsU.g(e, &"t_ast", [])
		if A.is_empty() or A[0] != self:
			A.erase(self); A.push_front(self); if A.size() > 3: A.resize(3)
			if not e is Foe: KsU.s(e, &"t_ast", A)
	if tw: tw.share_pool += dmg * xpm * 0.3
	dmg_total += dmg
	var P := KsU.node("Possess")
	if possessed and P and P.active == self: P.on_hit(dmg, e, dot)
	else: res = minf(100, res + res_per_hit * 0.35)
	check_stars()

func check_stars() -> void:
	if level < 4: return
	var gained := 0
	while xp >= next_xp() and gained < 5: stars += 1; gained += 1
	if gained: compute_stats(); KsU.call_sys("Units", &"sync_tower", [self, true]); build_modules(); KsU.emit("star", self); ascend_fx(0.7); check_god()

## the Vow of Rebirth's sparks breed: each kill sends 3, and each of those that kills sends 3 more. In a 400-foe surge that put 1,300 fireballs in the air and
## held the game at 15 frames a second. All such towers share SPARKS at a time (one lives about half a second); a full sky gives one strong spark or none.
const SPARKS := 80.0
static var _sparks_n := 0.0; static var _sparks_t := 0.0
static func _sparks_left(now: float, want: int) -> int:
	_sparks_n = 0.0 if now < _sparks_t else maxf(0.0, _sparks_n - (now - _sparks_t) * SPARKS * 2.0); _sparks_t = now
	var room := SPARKS - _sparks_n
	return want if room >= want + SPARKS * 0.3 else 1 if room >= 1.0 else 0

## called by Enemies when this tower lands the killing blow
func on_kill(e: Variant) -> void:
	kills += 1; wave_kills += 1
	var tw := KsU.node("Towers"); if tw: tw.kill_credit(self, e); tw.master(self)
	var P := KsU.node("Possess")
	if possessed and P and P.active == self: P.on_kill(e)
	var C := KsU.combat()
	if fx.get("explodeOnKill") and (not fx.explodeOnKill.get("needBurn") or KsU.f(e, &"burn_t") > 0 or vow == "kaijin"):
		var b: Dictionary = fx.explodeOnKill
		C.chain_burst(C.splash.bind({"splash": float(b.r) + KsU.rad(e) * 0.5, "dmg": maxf(30, KsU.f(e, &"max_hp") * float(b.frac)), "dtype": "fire", "src": self, "st": {"burn": [12, 2]}}, e.x, e.y + 0.5, e.z, null))
	if fx.get("killSparks"):
		var n := int(fx.killSparks); var give := _sparks_left(C.sim_t, n); var near: Variant = C.nearest_n(e.x, e.z, 9, give, null, true) if give > 0 else []
		var pw := float(n) / give if give > 0 else 1.0; _sparks_n += near.size()   # (fewer sparks, each as strong as the ones it stands for)
		for t in near: C.fire({"kind": "fireball", "x": e.x, "y": e.y + 1, "z": e.z, "target": t, "speed": 16.0, "homing": 9.0, "dmg": float(st.get("dmg", 10)) * dmg_mul() * 2.5 * pw, "dtype": "fire", "src": self, "st": {"burn": [16, 2]}, "trail": "fire", "range": 14.0, "scl": 1.0 + 0.15 * (pw - 1.0)})
	if fx.get("bloodMoon") and KsU.f(e, &"bleed_n") > 0:
		moon += 1
		if moon >= int(fx.bloodMoon.need) and absf(C.sim_t - moon_t) > 0.5: moon_t = C.sim_t; moon_lance()   # (a lance that kills a crowd must not call the next at once)
	if fx.get("abyssRift") and C.zones.size() < 60:
		var A: Dictionary = fx.abyssRift
		C.zone({"kind": "void", "x": e.x, "z": e.z, "r": A.r, "dur": A.life, "dps": float(A.dps) * dmg_mul(), "dtype": "magic", "src": self, "burst": float(st.dmg) * dmg_mul() * float(A.burst)})
	if fx.get("curseSpread") and KsU.f(e, &"mark_amt") > 0:
		for t in C.nearest_n(e.x, e.z, fx.curseSpread, 3, null, true): C.mark(t, st.mark[0] if st.get("mark") is Array else 0.6, 5)

# ---------- per frame ----------
func update(dt: float) -> void:
	if not form or model.is_empty(): return
	alive_t += dt
	_step_share(dt)
	if god_on and not broken: god_update(dt)
	if flash_t > 0: flash_t = maxf(0, flash_t - dt * 1.5)
	if flair_t > 0: flair_t -= dt
	if hit_flash_t > 0: hit_flash_t -= dt
	if over_t > 0: over_t -= dt
	if volley_t > 0: volley_t -= dt; over_t = maxf(over_t, 0.1)
	var battle := KsU.node("Battle")
	if battle and battle.has_method(&"is_prep") and battle.is_prep() and dur < dur_max: repair(dur_max * 0.015 * dt)
	var kind: String = st.get("kind", "")
	if broken:
		smoke_t -= dt
		if smoke_t <= 0:
			smoke_t = 0.25
			KsU.fx(&"smoke", [x + (randf() - 0.5) * 1.5, y + _top() * 0.6, z + (randf() - 0.5) * 1.5, 1, 1.4, [0.16, 0.15, 0.15], 0.5, 1.8, 1.4])
			if randf() < 0.3: KsU.fx(&"sparks", [x, y + _top() * 0.5, z, 3, 3, [4, 2, 0.6], 0.4, 0.06])
		if kind == "units": KsU.call_sys("Units", &"update_tower", [self, dt])
		pitch = KsU.damp(pitch, 0.5, 3, dt)
		if branch != "A": update_matrices()
		animate(dt); return
	if thirst > 0 and fx.get("thirst"): thirst = maxf(0, thirst - float(fx.thirst.decay) * dt)
	if time_slow_t > 0: time_slow_t -= dt
	if jam_t > 0:
		jam_t -= dt
		if randf() < dt * 12: KsU.fx(&"sparks", [x + (randf() - 0.5) * 2, y + _top() + 1, z + (randf() - 0.5) * 2, 3, 4, [4, 2.4, 1], 0.4, 0.07])
		if randf() < dt * 4: KsU.fx(&"smoke", [x, y + _top() + 1, z, 1, 1.2, [0.2, 0.2, 0.2], 0.5, 1.4, 1])
		if kind == "hook": _chain_saw().step(self, null, 0.0, true)   # batch 32: a jammed chain engine still shows its chain (stopped)
		if kind != "units": animate(dt); return
	if fx.get("burnSpread"): _spread_fire(dt)
	if kind == "units": KsU.call_sys("Units", &"update_tower", [self, dt]); update_aura_pulse(dt); animate(dt); return
	if kind == "traps":
		update_traps(dt)
		if st.get("units") is Dictionary: KsU.call_sys("Units", &"update_tower", [self, dt])   # the spider vow's brood
		animate(dt); return
	var P := KsU.node("Possess")
	var manual: bool = possessed and P != null and P.active == self
	if not manual and volley_t > 0 and P and P.aim_point != null and volley_fire(dt): animate(dt); return
	if not manual:
		retarget -= dt
		if not KsU.alive(target) or retarget <= 0 or not in_range(target):
			retarget = 0.15; target = acquire()
	var t: Variant = target
	if not manual and t != null:
		if model.out.get("aim"):
			var af: Variant = aim_for if KsU.alive(aim_for) else t
			if not aim_track(af, null, dt) and af == t: target = null; retarget = 0
		else:
			var tx: float = t.x - x; var tz: float = t.z - z
			yaw = KsU.ang_approach(yaw, atan2(tx, tz), dt * 6)
			var dy: float = (t.y + KsU.center(t)) - (y + model.topY + model.gunYW)
			pitch = KsU.damp(pitch, clampf(-atan2(dy, KsU.hyp(tx, tz)), -0.9, 0.6), 8, dt)
	update_matrices()
	cd -= dt * rate_mul()
	match kind:
		"beam": update_beam(dt, manual)
		"orbit": update_orbit(dt, manual)
		"aura": update_aura(dt)
		"hook": _chain_saw().step(self, t, dt, manual)   # batch 19
		_:
			if st.get("streams"): update_streams(dt, manual)
			elif kind == "bolt" and st.get("spin"):
				var firing := manual_fire if manual else target != null
				var sp := float(st.spin)
				spin_up = clampf(spin_up + (dt / (sp * (0.45 if manual else 1.0)) if firing else -dt / (sp * (3.0 if manual else 0.7))), 0, 1)
				if not manual and target != null and cd <= 0 and aim_gate(dt): cd = 1 / (float(st.rate) * (0.25 + 0.75 * spin_up)) - aim_bank(); fire(target)
			elif not manual and target != null and cd <= 0 and aim_gate(dt): cd = 1 / float(st.get("rate", 1)) - aim_bank(); fire(target)
	if salvo_q.size(): _salvo_step(dt)
	animate(dt)

func _salvo_step(dt: float) -> void:
	for q in salvo_q: q.t -= dt
	while salvo_q.size() and salvo_q[0].t <= 0:
		var q: Dictionary = salvo_q.pop_front(); launch_rocket(q.target, q.manual_pt)

static func at_castle(e: Variant) -> bool:
	if e is Foe: var q: Foe = e; return not q.kite and (q.past_outer or (q.at_wall and not q.outer_sec))
	return not KsU.g(e, &"kite", false) and (KsU.g(e, &"past_outer", false) or (KsU.g(e, &"at_wall", false) and not KsU.g(e, &"outer_sec", false)))

func in_range(e: Variant) -> bool:
	if not KsU.alive(e): return false
	var k: String = st.get("kind", "")
	var r := (range_() + KsU.rad(e) * 0.5) * (CASTLE_COVER if at_castle(e) and k != "aura" and k != "orbit" else 1.0)
	var dx: float = e.x - x; var dz: float = e.z - z
	if dx * dx + dz * dz > r * r: return false
	if st.get("minR") and dx * dx + dz * dz < float(st.minR) ** 2: return false
	if not can_see(e): return false
	return can_aim(e)

# ---------- batch 44: THE AIM. A mounted barrel points along the very shot it fires, and the tower waits until it does ----------
static var _mt := {}
func _mount() -> Dictionary:
	if _mt.is_empty(): _mt = KsU.data().table("mount")
	return _mt

static func shell_tmin(s: Dictionary) -> float: return 0.7 if float(s.get("arc", 1)) >= 1.4 else 0.35
static func shell_t(s: Dictionary, u: float, dy: float, pm: Variant) -> float:
	var T := maxf(shell_tmin(s), u / float(s.get("speed", 30))) * float(s.get("arc", 1))
	if pm != null and float(pm) < 0.5:
		var q := (u * tan(0.03 - float(pm)) - dy) / 9
		if q > T * T: T = sqrt(q)
	return T

## where a foe will be when a lobbed shell comes down: led by the time the shell really flies. (V6.2 led every shell by 1.25 x distance / speed, while a mortar's
## bomb flies 1.6 x and a cannon's 1 x: cannons fell ahead of walking foes and mortars behind them.)
func shell_lead(e: Variant) -> Vector3:
	var C := KsU.combat(); var a: Vector3 = C.aim_at(e); var d := maxf(0.05, KsU.hyp(e.x - muzzle_x, e.z - muzzle_z))
	for i in 3:
		var T := shell_t(st, KsU.hyp(a.x - muzzle_x, a.z - muzzle_z), KsU.ground_y(a.x, a.z) - muzzle_y, model.out.get("pitchMax"))
		a = C.lead(e, muzzle_x, muzzle_y, muzzle_z, d / T)
	return a

## where the barrel must point (yaw; pitch + = down) for this tower's shot to reach e (led) or the point pt; ok: the mount can lay it
func aim_sol(e: Variant, pt: Variant, lead := true, mi := -1) -> Dictionary:
	var o: Dictionary = model.out; var M := _mount()
	var k: float = model.tsc * model.headK; var pz := float(o.get("pivotZ", 0)) * k; var Py: float = y - 0.32 + model.topY + model.gunYW
	var a: Vector3
	var kind: String = st.get("kind", "")
	if pt != null: a = Vector3(pt.x, pt.y, pt.z)
	elif lead and kind == "shell": a = shell_lead(e)
	elif lead and (kind == "bolt" or kind == "pellets") and not st.get("homing"): a = KsU.combat().lead(e, muzzle_x, muzzle_y, muzzle_z, float(st.get("speed", 40)))
	else: a = Vector3(e.x, e.y + KsU.center(e), e.z)
	var S := {"x": a.x, "y": a.y, "z": a.z}
	var dx := a.x - x; var dz := a.z - z; var Dh := maxf(0.01, KsU.hyp(dx, dz)); var b := atan2(dx, dz)
	var mz: Variant = o.muzzles[mi % o.muzzles.size()] if mi >= 0 else null
	var ex: float = mz[0] * k if mz else 0.0; var ey: float = mz[1] * k if mz else 0.0
	S.yaw = b - asin(ex / Dh) if Dh > absf(ex) + 0.05 else b
	var u := Dh * cos(S.yaw - b) - pz
	var pmin := float(o.get("pitchMin", -0.6)); var pmax := float(o.get("pitchMax", M.dn))
	if kind == "shell":
		var uu := maxf(0.05, u); var gy := KsU.ground_y(a.x, a.z); var T := shell_t(st, uu, gy - Py, o.get("pitchMax"))
		S.pitch = -atan2((gy - Py + 9 * T * T) / T, uu / T)
	elif kind == "salvo" and fx.get("topAttack"): S.pitch = float(o.get("pitchMin", -0.3))
	else:
		var w := a.y - Py; var R := KsU.hyp(u, w)
		S.pitch = (asin(ey / R) if R > absf(ey) + 0.05 else 0.0) - atan2(w, u)
	S.ok = u > 0.05 and S.pitch >= pmin - 0.02 and S.pitch <= pmax + 0.02
	return S

func bore() -> bool: return model.size() > 0 and bool(model.out.get("aim", false)) and AIM_BORE.has(st.get("kind", ""))
func bore_dir() -> Variant:
	if not bore(): return null
	return ((model.gunG as Node3D).global_transform.basis.z).normalized()
func can_aim(e: Variant) -> bool:
	if not bore(): return true
	return _lays(e) if e is Foe else aim_sol(e, null, false, fire_mi()).ok
## aim_sol(e, null, false, fire_mi()).ok without building the answer: a search asks it of every foe that would win. Keep the two alike.
## In play the search does it in C++ (KsFoeStep.lays, native/src/ks_foe_step.cpp) from the numbers _lay hands it: edit all three together.
func _lays(e: Foe) -> bool:
	if not is_same(model, _lm): _lay_model()
	var kind: String = st.get("kind", "")
	var a := Vector3(e.x, e.y + KsU.center(e), e.z)
	var dx := a.x - x; var dz := a.z - z; var dh := maxf(0.01, sqrt(dx * dx + dz * dz)); var b := atan2(dx, dz)
	var mi := fire_mi(); var ex := 0.0; var ey := 0.0
	if mi >= 0: var mz: Array = model.out.muzzles[mi % model.out.muzzles.size()]; ex = mz[0] * _lk; ey = mz[1] * _lk
	var yw := b - asin(ex / dh) if dh > absf(ex) + 0.05 else b
	var u := dh * cos(yw - b) - _lz
	if not (u > 0.05): return false
	if kind == "salvo" and fx.get("topAttack"): return true
	var py: float = y - 0.32 + model.topY + model.gunYW; var pt := 0.0
	if kind == "shell":
		var gy := KsU.ground_y(a.x, a.z); var T := shell_t(st, u, gy - py, model.out.get("pitchMax"))
		pt = -atan2((gy - py + 9 * T * T) / T, u / T)
	else:
		var w := a.y - py; var R := sqrt(u * u + w * w)
		pt = (asin(ey / R) if R > absf(ey) + 0.05 else 0.0) - atan2(w, u)
	return pt >= _lp0 - 0.02 and pt <= _lp1 + 0.02
var _lm := {}; var _lk := 1.0; var _lz := 0.0; var _lp0 := 0.0; var _lp1 := 0.0
func _lay_model() -> void:
	_lm = model; var o: Dictionary = model.out
	_lk = float(model.tsc) * float(model.headK); _lz = float(o.get("pivotZ", 0)) * _lk
	_lp0 = float(o.get("pitchMin", -0.6)); _lp1 = float(o.get("pitchMax", _mount().dn))
## what KsFoeStep.lays reads: x, z, the muzzle's place across and up, the pivot, the least and greatest pitch, the pivot's height, 0 straight / 1 shell / 2 any
## pitch / 3 any way at all, then shell_t's numbers
func _lay() -> PackedFloat64Array:
	if not bore(): return PackedFloat64Array([0, 0, 0, 0, 0, 0, 0, 0, 3, 0, 1, 1, 0])
	if not is_same(model, _lm): _lay_model()
	var kind: String = st.get("kind", ""); var mi := fire_mi(); var ex := 0.0; var ey := 0.0; var pm: Variant = model.out.get("pitchMax")
	if mi >= 0: var mz: Array = model.out.muzzles[mi % model.out.muzzles.size()]; ex = mz[0] * _lk; ey = mz[1] * _lk
	return PackedFloat64Array([x, z, ex, ey, _lz, _lp0, _lp1, y - 0.32 + model.topY + model.gunYW, 2 if kind == "salvo" and fx.get("topAttack") else 1 if kind == "shell" else 0,
		shell_tmin(st), float(st.get("speed", 30)), float(st.get("arc", 1)), NAN if pm == null else float(pm)])
func can_aim_pt(pt: Variant) -> bool: return not bore() or aim_sol(null, pt, false, fire_mi()).ok
func fire_mi() -> int:
	var n: int = model.out.muzzles.size(); var k: String = st.get("kind", "")
	if n < 2: return 0
	if st.get("streams"): return aim_mi % n
	return muzzle_idx % n if k == "bolt" or k == "pellets" else -1 if k == "salvo" else (muzzle_idx + 1) % n
func aim_track(e: Variant, pt: Variant, dt: float) -> bool:
	var S := aim_sol(e, pt, true, fire_mi()); var o: Dictionary = model.out; var M := _mount()
	yaw = KsU.ang_approach(yaw, S.yaw, dt * float(M.yaw))
	var want := clampf(S.pitch, float(o.get("pitchMin", -0.6)), float(o.get("pitchMax", M.dn)))
	pitch = KsU.damp(pitch, want, float(M.damp), dt)
	if absf(pitch - want) < 0.004: pitch = want
	aim_err = KsU.hyp(absf(KsU.ang_diff(yaw, S.yaw)) * cos(want), absf(pitch - want)); aim_ok = S.ok; aimed_at = e
	return S.ok or not bore()
func aimed(e: Variant) -> bool: return not bore() or (aimed_at == e and aim_ok and aim_err < float(_mount().tol))
## may it fire? time spent waiting for the barrel is banked (up to MOUNT.wait) so the swing costs no rate of fire
func aim_gate(dt: float) -> bool:
	if not bore() or (aim_ok and aim_err < float(_mount().tol)): return true
	aim_wait += dt; return false
func aim_bank() -> float:
	var w := minf(aim_wait, float(_mount().wait)); aim_wait = 0
	return w * rate_mul()
func snap_aim(e: Variant, pt: Variant) -> bool:
	if not bore(): return true
	var o: Dictionary = model.out; var lo := float(o.get("pitchMin", -0.6)); var hi := float(o.get("pitchMax", _mount().dn))
	var S := aim_sol(e, pt, true, -1 if st.get("kind") == "salvo" else muzzle_idx)
	yaw = S.yaw; pitch = clampf(S.pitch, lo, hi); update_matrices()
	if st.get("kind") == "shell" and S.ok:
		for it in 3:
			var dh := maxf(0.05, KsU.hyp(S.x - muzzle_x, S.z - muzzle_z)); var gy := KsU.ground_y(S.x, S.z); var T := shell_t(st, dh, gy - muzzle_y, hi)
			pitch = clampf(-atan2((gy - muzzle_y + 9 * T * T) / T, dh / T), lo, hi); update_matrices()
	aim_err = 0; aim_ok = S.ok
	return S.ok
func barrel_pt(d: float) -> Vector3: return Vector3(muzzle_x, muzzle_y, muzzle_z) + aim_dir() * d
func aim_dir() -> Vector3: return (model.gunG as Node3D).global_transform.basis.z.normalized()
func can_see(e: Variant) -> bool:
	if e is Foe and (not e.smoke or e.reveal_t > 0): return true
	var b := KsU.node("Battle")
	return not KsU.g(e, &"smoke", false) or KsU.f(e, &"reveal_t") > 0 or st.get("detect", false) or (b != null and KsU.g(b, &"global_detect", false))

func acquire() -> Variant:
	var md: String = st.target if st.get("target") and mode == "first" and not mode_set else mode
	var k: String = st.get("kind", ""); var lay := _lay()
	var en: Variant = KsU.combat().enemies()
	if en and KsU.f(en, &"at_castle_n") > 0 and k != "aura" and k != "orbit":
		var c: Variant = KsU.combat().find(x, z, range_() * CASTLE_COVER, "first", {"detect": true, "ground": st.get("ground", false), "min_r": st.get("minR", 0), "inner": true, "aim": self, "lay": lay})
		if c != null: return thickest(c) if k == "shell" and md == "first" and not mode_set else c
	var t: Variant = KsU.combat().find(x, z, range_(), md, {"detect": st.get("detect", false), "ground": st.get("ground", false), "min_r": st.get("minR", 0), "aim": self, "lay": lay})
	if k == "shell" and t != null and md == "first" and not mode_set: return thickest(t)
	# the aim filter lives on the Enemies side (find opts.aim); if it doesn't apply it, re-check here
	if t != null and not can_aim(t): return null
	return t

## a cannon shoots where its blast does the most: of the front foe and a few others in reach, the one whose neighbourhood would lose the most life (a foe with less left
## than the shell does counts for what it has left). It keeps that foe until the shot is away. Before, every cannon fired at the front foe, often one ram on its own
## that died before the shells came down. Only while the player has not chosen its targets himself.
const LOB_LOOKS := 7
var _lob: Variant = null
func thickest(front: Variant) -> Variant:
	if KsU.alive(_lob) and at_castle(_lob) == at_castle(front) and in_range(_lob): return _lob
	var C := KsU.combat(); var r := float(st.splash); var dmg := float(st.dmg) * dmg_mul(); var inner := at_castle(front)
	var all: Array = C.near(x, z, range_() * (CASTLE_COVER if inner else 1.0)); var best: Variant = front; var bv := -1.0
	for i in mini(LOB_LOOKS, all.size()) + 1:
		var e: Variant = front if i == 0 else all[randi() % all.size()]
		if KsU.g(e, &"kite", false) or KsU.g(e, &"untargetable", false) or at_castle(e) != inner or (i > 0 and not in_range(e)): continue
		var v := 0.0
		for o in C.near(e.x, e.z, r):
			if o is Foe:
				var q: Foe = o
				if not q.kite: v += minf(q.hp + q.plates, dmg)
			else: v += dmg
		if v > bv: bv = v; best = e
	_lob = best
	return best

func update_matrices() -> void:
	if model.is_empty(): return
	var o: Dictionary = model.out
	if branch != "A": (model.headG as Node3D).rotation.y = yaw - (model.group as Node3D).rotation.y
	if not o.get("float") and not o.get("noAim"): (model.gunG as Node3D).rotation.x = clampf(pitch, float(o.get("pitchMin", -0.6)), float(o.get("pitchMax", _mount().dn)))
	elif o.get("float"): (model.gunG as Node3D).rotation.x = pitch * 0.5
	_set_muzzle()

func _set_muzzle() -> void:
	var mz: Array = model.out.muzzles[muzzle_idx % model.out.muzzles.size()]
	var g: Node3D = model.gunG
	var p := g.global_transform * Vector3(mz[0], mz[1], mz[2]) if g.is_inside_tree() else Vector3(x, y + 5, z)
	muzzle_x = p.x; muzzle_y = p.y; muzzle_z = p.z

func next_muzzle() -> void:
	muzzle_idx = (muzzle_idx + 1) % model.out.muzzles.size(); _set_muzzle()

# ---------- fire ----------
## pt: an optional manual aim point (Vector3 or {x,y,z,weak}); target: a foe (may be null when manual)
func fire(t: Variant, pt: Variant = null) -> bool:
	var mu_on := false
	_shot = false
	if bore():
		var k: String = st.get("kind", ""); var n: int = model.out.muzzles.size()
		if k != "bolt" and k != "pellets" and k != "salvo" and n > 1: muzzle_idx = (muzzle_idx + 1) % n; mu_on = true
		if not snap_aim(null if pt != null else t, pt): return false
	var r := fire_core(t, pt, mu_on)
	if _shot: flair()   # batch 9: every shot that really leaves the tower gets the tower's flair
	return r

func fire_core(t: Variant, pt: Variant, mu_on := false) -> bool:
	var C := KsU.combat()
	var dmg := float(st.get("dmg", 0)) * dmg_mul()
	var manual := pt != null
	var kind: String = st.get("kind", "")
	recoil = 1.0
	if kind != "bolt" and kind != "pellets" and model.out.muzzles.size() > 1 and not mu_on: next_muzzle()
	var wk: Variant = KsU.g(pt, &"weak") if manual and not (pt is Vector3) else null   # the foe whose weak point he aims at, or null (bool() takes neither; a linked tower's volley aims at a bare Vector3, which has no get())
	var weak: bool = wk != null and not (wk is bool and not wk)
	match kind:
		"bolt", "pellets":
			var n := int(st.get("multi", 1)); var sp := float(st.get("speed", 40))
			if kind == "pellets" or (n > 1 and not st.get("homing")):
				var a: Variant = _v(pt) if pt != null else (C.lead(t, muzzle_x, muzzle_y, muzzle_z, sp) if t != null else null)
				if a == null: return false
				for i in n: shoot(fx.get("proj", st.get("proj", "pellet")), a, sp, dmg, {"spread": st.get("spread", 0.15), "pierce": st.get("pierce", 1), "manual": manual, "range": range_() + 2, "weak": weak})
				if fx.get("stunSmall"):
					for e in C.near(a.x, a.z, 3): if KsU.size(e) in ["XS", "S"]: C.stun(e, fx.stunSmall)
				muzzle_fx(str(fx.get("proj", st.get("proj", "pellet"))))
				_sfx("scatter" if not st.get("proj") or st.proj == "pellet" else "shard" if st.proj == "shard" else "shot")
				return true
			var targets := [t]
			if n > 1:
				var ex := {t: true}
				for e in C.nearest_n(t.x if t != null else x, t.z if t != null else z, range_(), n - 1, ex, st.get("detect", false)): if in_range(e): targets.append(e)
				while targets.size() < n: targets.append(t)
			for i in targets.size():
				var tg: Variant = targets[i]
				if manual and i == 0:
					var seek: bool = st.get("proj") == "rocket"
					shoot(st.get("proj", "bullet"), _v(pt), sp, dmg, {"pierce": st.get("pierce", 1), "manual": true, "target": tg if seek else null, "homing": float(st.get("homing", 0)) * 0.6 if seek else 0.0, "spread": st.get("spread", 0), "weak": weak})
				elif tg != null:
					var a: Vector3 = C.aim_at(tg) if st.get("homing") else C.lead(tg, muzzle_x, muzzle_y, muzzle_z, sp)
					shoot(st.get("proj", "bullet"), a, sp, dmg, {"pierce": st.get("pierce", 1), "target": tg if st.get("homing") else null, "homing": st.get("homing", 0), "spread": st.get("spread", 0), "manual": manual})
				if model.out.muzzles.size() > 1: muzzle_fx(st.get("proj", "bullet")); next_muzzle()   # (each barrel its own flash)
			var pr: String = st.get("proj", "")
			if model.out.muzzles.size() < 2: muzzle_fx(pr)
			_sfx("shot" if pr == "bullet" else "bow" if pr == "arrow" or pr == "bolt" else "ballista" if pr == "spear" else "fireball" if pr == "fireball" else "voidcast" if pr == "void" else "bloodcast" if pr == "blood" else "cast")
		"shell":
			_lob = null
			var shots := 2 if fx.get("twin") else 1
			for k in shots:
				var a: Variant = _v(pt) if pt != null else null
				if a == null:
					if t == null: return false
					a = shell_lead(t); a.y -= KsU.center(t)
				var off := 1.6 if k and bore_dir() == null else 0.0
				if k and not off and model.out.muzzles.size() > 1: muzzle_fx(str(st.proj)); next_muzzle()
				var gx: float = a.x + ((randf() - 0.5) * 2 * off if k else 0.0); var gz: float = a.z + ((randf() - 0.5) * 2 * off if k else 0.0)
				C.fire({"kind": st.proj, "x": muzzle_x, "y": muzzle_y, "z": muzzle_z, "tx": gx, "ty": KsU.ground_y(gx, gz), "tz": gz, "speed": float(st.speed), "arc": float(st.get("arc", 1)), "tmin": shell_tmin(st), "shell": true, "ground": st.get("ground", false), "dir": bore_dir(),
					"dmg": dmg, "dtype": st.get("dtype", "blast"), "src": self, "splash": float(st.splash) * (1.15 if manual else 1.0), "st": st, "fx": fx, "cluster": st.get("cluster"), "spin_v": 6.0 if st.proj == "bomb" else 0.0, "scl": 1.9 if vow == "tentsui" else 1.0})   # (Heaven's Fall: one colossal bomb)
			muzzle_fx(str(st.proj))
			if possessed: KsU.shake(0.35)
			_sfx("cannonBig" if st.proj == "bigshell" else "mortar" if st.proj == "bomb" else "cannon")
		"salvo":
			var n := int(st.get("multi", 6))
			var pool: Array = []
			if t != null: pool = [t] + C.nearest_n(t.x, t.z, 8, n - 1, {t: true}, st.get("detect", false))
			for i in n:
				var mp: Variant = null
				if pt != null: var v := _v(pt); mp = Vector3(v.x + (randf() - 0.5) * 3, v.y, v.z + (randf() - 0.5) * 3)
				salvo_q.append({"t": i * minf(0.09, 0.9 / n), "target": pool[i % pool.size()] if pool.size() else null, "manual_pt": mp})
			_sfx("salvo")
		"chain":
			if t == null: return false
			C.chain(self, t, int(st.chain) + (2 if possessed else 0), dmg, float(st.chainR) * (1.2 if possessed else 1.0), float(st.falloff), st.get("dtype", "magic"), st, fx)
			if fx.get("thunderBeast"): thunder_beast(t, dmg)
			muzzle_fx("zap"); _sfx("zap")
		"snipe":
			if t == null and pt == null: return false
			var ap: Vector3 = _v(pt) if pt != null else C.aim_at(t)
			if bore(): ap = barrel_pt(Vector3(muzzle_x, muzzle_y, muzzle_z).distance_to(ap))
			var ad := KsU.hyp(ap.x - muzzle_x, ap.z - muzzle_z)
			if fx.get("snipeLine") or manual:
				var lst: Array = []
				if fx.get("snipeLine"): lst = C.ray(self, muzzle_x, muzzle_y, muzzle_z, ap.x - muzzle_x, ap.z - muzzle_z, range_() + 6, 0.35, 0, st.get("dtype", "pierce"), null, null, [3, 2.4, 1.4], {"y": ap.y, "d": ad, "no_fx": true})
				else:   # by hand: the first body on the line itself, not the first one below or beside it
					var mz := Vector3(muzzle_x, muzzle_y, muzzle_z); var S: Array = C.sight(mz, (ap - mz).normalized(), 0.0, range_() * 1.6 + 12)
					if S[0] != null: lst = [S[0]]
				for e in lst: snipe_hit(e, dmg, weak and KsU.g(pt, &"weak") == e)
				var last: Variant = lst[lst.size() - 1] if lst.size() else null
				if last == null: snipe_miss(ap.x, ap.y, ap.z)
				else: snipe_through(last)   # batch 47
				var ep: Vector3 = Vector3(last.x, last.y + KsU.center(last), last.z) if last != null else ap
				KsU.fx(&"streak", [muzzle_x, muzzle_y, muzzle_z, ep.x, ep.y, ep.z, [6, 4.4, 2], 240, 0.09, 0.5])
			else:
				snipe_hit(t, dmg, false); snipe_through(t)
				KsU.fx(&"streak", [muzzle_x, muzzle_y, muzzle_z, ap.x, ap.y, ap.z, [4, 3, 1.6], 200, 0.06, 0.25])
			muzzle_fx("snipe")
			if possessed: KsU.shake(0.25)
			_sfx("sniper")
		"zone":
			var a: Variant = _v(pt) if pt != null else (C.lead(t, x, y + 6, z, 22) if t != null else null)
			if a == null: return false
			var zz: Dictionary = st.zone
			var zn: Variant = C.zone({"kind": "lava" if vow == "kazan" else "pillar", "x": a.x, "z": a.z, "r": float(zz.r) * (1.1 if manual else 1.0), "delay": zz.get("delay", 0), "dmg_once": dmg, "burn": zz.get("burn"), "dur": zz.get("dur", 2), "dps": float(zz.get("dps", 0)) * dmg_mul(), "dtype": "fire", "src": self, "st": {}, "fx": fx})
			muzzle_fx("pillar"); _sfx("cast")
		"ray":
			var ap: Vector3 = _v(pt) if pt != null else C.aim_at(t)
			if bore(): ap = barrel_pt(Vector3(muzzle_x, muzzle_y, muzzle_z).distance_to(ap))
			var base := atan2(ap.x - muzzle_x, ap.z - muzzle_z)
			var n := int(fx.get("multiRay", 1)); var aim_d := KsU.hyp(ap.x - muzzle_x, ap.z - muzzle_z)
			for i in n:
				var a := base + (i - (n - 1) / 2.0) * 0.32
				var hits: Variant = C.ray(self, muzzle_x, muzzle_y, muzzle_z, sin(a), cos(a), range_() + 4, 0.7, dmg, st.get("dtype", "magic"), st, fx, st.get("rayCol", [3.4, 3, 2]), {"y": ap.y, "d": aim_d, "rings": 0.45 + 0.2 * (level - 3) if level >= 3 else 0.3})
				for e in hits:
					KsU.s(e, &"reveal_t", maxf(KsU.f(e, &"reveal_t"), 4))
					if fx.get("rayStun"): C.stun(e, fx.rayStun)
					if fx.get("doom"): C.doom(e, fx.doom, self)
				if fx.get("reflect") and hits.size(): reflect(hits[hits.size() - 1], dmg)
			muzzle_fx("ray"); _sfx("ray")
		"sky":
			var p: Vector3 = Vector3(t.x, t.y, t.z) if t != null else _v(pt)
			sky_call(); sky_strike(p.x, p.z, dmg, t, manual)
			if fx.get("crossStrike"):
				var cs: Dictionary = fx.crossStrike
				for i in int(cs.n):
					var a: Variant = (float(i) / cs.n) * TAU + PI / 4
					var sx := p.x + cos(a) * float(cs.dist); var sz := p.z + sin(a) * float(cs.dist)
					C.after(0.18 + i * 0.05, func(): sky_strike(sx, sz, dmg * float(cs.frac), null, false, true))
		"hook":
			if t == null: return false
			return _chain_saw().launch(self, t)
		_: return false
	return true

static func _v(p: Variant) -> Vector3: return p if p is Vector3 else Vector3(KsU.f(p, &"x"), KsU.f(p, &"y"), KsU.f(p, &"z"))

func shoot(kind: String, a: Vector3, speed: float, dmg: float, o: Dictionary = {}) -> Object:
	var trail: Variant = {"fireball": "fire", "orb": "spirit", "void": "void", "blood": "blood", "talisman": "paper", "rocket": "rocket"}.get(kind)
	var d := dmg
	var tg: Variant = o.get("target")
	if fx.get("eliteBonus") and tg != null and KsU.size(tg) in ["L", "XL", "XXL", "BOSS"]: d *= 1 + float(fx.eliteBonus)
	var tracer: Variant = null
	if (possessed or volley_t > 0) and trail == null:
		tracer = [3.4, 2.1, 0.7] if kind == "bullet" else [1.1, 0.6, 0.18] if kind == "pellet" else [0.13, 0.12, 0.1]   # (an arrow drags a breath of air, not a laser)
	var p: Object = KsU.combat().fire({"kind": kind, "x": muzzle_x, "y": muzzle_y, "z": muzzle_z, "tx": a.x, "ty": a.y, "tz": a.z, "target": tg, "speed": speed, "dmg": d, "dtype": st.get("dtype", "pierce"), "src": self,
		"pierce": o.get("pierce", 1), "homing": o.get("homing", 0), "splash": st.get("splash", 0), "st": st, "fx": fx, "crit": st.get("crit"), "spread": o.get("spread", 0), "manual": o.get("manual", false), "range": o.get("range", range_() + 3),
		"trail": trail, "spin_v": 14.0 if kind == "talisman" or kind == "shuriken" else 0.0, "end_blast": fx.get("endBlast"), "line_zap": fx.get("lineZap"), "tracer": tracer, "dir": bore_dir(), "weak": o.get("weak", false)})
	if p and possessed and not p.end_blast and not float(p.splash) > 0:   # (a shot that met nothing in reach)
		var C := KsU.combat(); var lf: float = p.life
		C.after(lf - 0.02, func(): if p.alive and p.src == self and p.kind == kind and p.ttl > lf - 0.1 and p.ttl < lf + 0.1:
			var gy := KsU.ground_y(p.x, p.z)   # (a great spear skims over the field and goes in where it runs out)
			if p.y < gy + 1.2: KsU.gnd(&"shot", [p, p.x, p.z])
			else: KsHitFx.fizzle(kind, p.x, p.y, p.z))
	return p

var _re_t: Variant = null; var _re_at := -9.0
func launch_rocket(t: Variant, pt: Variant) -> void:
	var dmg := float(st.dmg) * dmg_mul()
	if t == null and pt == null: t = acquire(); if t == null: return
	if t != null and not KsU.alive(t):   # its foe is gone: the rack's next ones follow it to the new one (a search for every rocket was a third of a salvo's cost)
		var now := KsU.combat().sim_t as float
		if not KsU.alive(_re_t) or now - _re_at > 0.15 or now < _re_at: _re_t = acquire(); _re_at = now
		t = _re_t
	if t == null and pt == null: return
	var a: Vector3 = _v(pt) if pt != null else KsU.combat().aim_at(t)
	var p: Object = KsU.combat().fire({"kind": "rocket", "x": muzzle_x, "y": muzzle_y, "z": muzzle_z, "tx": a.x + (randf() - 0.5) * 2, "ty": a.y + 2 + randf() * 2, "tz": a.z + (randf() - 0.5) * 2, "target": t,
		"speed": float(st.speed), "homing": float(st.get("homing", 0)), "dmg": dmg, "dtype": st.get("dtype", "blast"), "src": self, "splash": st.get("splash", 0), "st": st, "fx": fx, "trail": "rocket", "top_attack": bool(fx.get("topAttack", false)), "range": range_() + 8, "life": 4.0, "dir": bore_dir()})
	p.splash_frac = 0.7
	muzzle_fx("rocket")
	next_muzzle()

func snipe_hit(e: Variant, dmg: float, weak: bool) -> void:
	if not KsU.alive(e): return
	var crit: Variant = KsU.combat().crit_roll(st.get("crit"))
	if weak: crit = maxf(crit, 2.5)
	if fx.get("snipeLine") and KsU.f(e, &"hp") < 0.5 * KsU.f(e, &"max_hp"): crit = maxf(crit, float(st.crit[1]))   # Vow of One Shot: a wounded foe is always a critical
	if fx.get("execute") and not KsU.g(e, &"boss", false) and KsU.f(e, &"hp") / maxf(1, KsU.f(e, &"max_hp")) < float(fx.execute):
		KsU.combat().damage(e, KsU.f(e, &"hp") + KsU.f(e, &"plates") + 1, "true", self)
		KsU.fx(&"ink_splat", [e.x, e.y + KsU.center(e), e.z, 0, 1, 1.2 + KsU.rad(e) * 0.5]); return
	var d := dmg
	if fx.get("eliteBonus") and KsU.size(e) in ["L", "XL", "XXL", "BOSS"]: d *= 1 + float(fx.eliteBonus)
	KsU.combat().damage(e, d, "pierce", self, {"crit": crit, "shred": st.get("shred", 0)})
	var bk := maxf(1e-3, KsU.hyp(muzzle_x - e.x, muzzle_z - e.z)); var bx: float = (muzzle_x - e.x) / bk; var bz: float = (muzzle_z - e.z) / bk; var br := KsU.rad(e) * 0.7
	KsHitFx.foe("snipe", e.x + bx * br, e.y + KsU.center(e), e.z + bz * br, bx, bz, KsU.gpow(self), possessed)
	if fx.get("chainOnHit"): var c: Dictionary = fx.chainOnHit; KsU.combat().chain(self, e, int(c.n), d * float(c.frac), float(c.r), 0.9, "magic", {}, {}, true)

## batch 47: a sniper's miss leaves a little black spot where the round met the field
func snipe_miss(px: float, py: float, pz: float) -> void:
	var dx := px - muzzle_x; var dy := py - muzzle_y; var dz := pz - muzzle_z; var gy := KsU.ground_y(px, pz); var mx := px; var mz := pz
	if py > gy + 0.6:   # aimed over the ground: follow the round on until it meets the field
		var l := maxf(1e-6, KsU.hyp(dx, dz)); var sl := dy / l; var ok := false
		for k in range(1, 60):
			var qx := px + dx / l * k; var qz := pz + dz / l * k
			if py + sl * k < KsU.ground_y(qx, qz): mx = qx; mz = qz; ok = true; break
		if not ok: return
	var l3 := maxf(1e-6, KsU.hyp3(dx, dy, dz))
	KsU.gnd(&"miss", [mx, mz, KsU.gpow(self), {"vx": dx / l3, "vy": dy / l3, "vz": dz / l3, "own": possessed}])

## the round goes on through the foe and into the ground behind it
func snipe_through(e: Variant) -> void:
	if e == null or randf() > 0.65: return
	var c := KsU.center(e)
	var dx: float = e.x - muzzle_x; var dy: float = e.y + c - muzzle_y; var dz: float = e.z - muzzle_z; var l := maxf(1e-6, KsU.hyp(dx, dz))
	var dn := maxf(0.12, -dy / l); var k := minf(6, (c + 0.2) / dn) + randf()
	var px: float = e.x + dx / l * k; var pz: float = e.z + dz / l * k; var T := KsU.gpow(self)
	KsU.gnd(&"mark", ["hole", px, pz, 0.6 + T * 0.1, {"life": 10}]); KsU.gnd(&"kick", [px, KsU.ground_y(px, pz), pz, 0.8, {"vx": dx / l, "vy": dy / l, "vz": dz / l}])

## the tower's glow colour (V6.2 lin(model.palette.glow)) times k
func glow_col(k: float) -> Array:
	var v := KsU.lin(str(model.get("palette", {}).get("glow", "#ffcc66")))
	return [v.x * k, v.y * k, v.z * k]

## a shot of this kind (KsMuzzle.LOOK) leaves the muzzle; k scales it (a grown tower's is a little bigger)
func muzzle_fx(kind: String, k := 1.0) -> void:
	if model.is_empty(): return
	KsMuzzle.fire(kind, Vector3(muzzle_x, muzzle_y, muzzle_z), aim_dir(), k * (1.0 + 0.07 * KsU.gpow(self)), glow_col(3) if branch == "B" else null, poss())

var _shot := false; var flair_t := 0.0; var layer_t := 0.0
func _sfx(name: String) -> void:
	_shot = true
	KsU.call_sys("Music", &"fire", [self])
	KsU.emit("towerFire", self, name)
	var tw := KsU.node("Towers")
	var far: bool = not possessed and tw != null and not tw.hears(self)   # batch 37: in full only the nearest few towers (inside a tower: only that one); the rest from afar (KsField)
	if far and KsU.node("Battle").attract: return
	var o := {"x": x, "z": z, "tower": self, "possessed": possessed, "far": far}
	var S := KsU.node("Sfx")
	if S and S.has_method(&"rip_feed") and S.rip_feed(self, name, o): return
	if far and S and not S.far_room(): return
	KsU.sfx(name, o)
	if far: return
	# batch 9: higher tiers, vows and TITAN form add weight under the shot (a sub thump, the vow's element, a gold blare)
	var now: float = KsU.combat().sim_t
	if (level >= 3 or vpw() >= 6) and layer_t <= now:
		layer_t = now + (0.12 if possessed else 0.35)
		var aura: String = str(KsU.data().table("vows").get(vow, {}).get("aura", "")) if vow else ""
		KsU.sfx("pwLayer", {"x": x, "z": z, "possessed": possessed, "lv": level, "pw": vpw(), "aura": aura, "god": god_on,
			"heavy": name.contains("cannon") or name.contains("mortar") or name.contains("sniper") or name.contains("salvo") or name.contains("thunder")})

## the look of a shot grows with the tower: tier 3 adds a shock ring, a vow its own colour burst, TITAN a gold halo flash
func flair() -> void:
	if model.is_empty() or flair_t > 0 or (not vow and level < 3 and vpw() < 4 and not god_on): return
	flair_t = 0.1 if possessed else 0.22
	var px := muzzle_x; var py := muzzle_y; var pz := muzzle_z
	var pw := mini(24, vpw()); var k := 0.6 + pw * 0.03 + (0.4 if vow else 0.0)
	var col: Array = glow_col(3.2) if vow or branch == "B" else [4.4, 2.8, 1.1]
	KsU.fx(&"glow", [px, py, pz, 1.2 * k, col, 0.12])
	if vow or level >= 3: KsU.fx(&"ring", [px, py, pz, 1.1 * k, col, 0.22, 0.6])
	if vow:
		var a: String = str(KsU.data().table("vows").get(vow, {}).get("aura", ""))
		if a == "embers" or a == "ash": KsU.fx(&"fire", [px, py, pz, 3 + (pw >> 2), 0.5 * k, 0.4])
		elif a == "lightning": KsU.fx(&"crackle", [px, py, pz, col, 4 + (pw >> 2), 1.2 * k, 0.12])
		elif a == "smoke" or a == "dust" or a == "steam": KsU.fx(&"smoke", [px, py, pz, 2, 0.9 * k, [0.4, 0.38, 0.36], 0.4, 0.8, 1.6])
		else: KsU.fx(&"sparks", [px, py, pz, 5 + (pw >> 1), 5 + pw * 0.2, col, 0.35, 0.09])
	elif pw >= 4: KsU.fx(&"sparks", [px, py, pz, 3 + (pw >> 2), 5, col, 0.3, 0.07])
	if god_on: KsU.fx(&"ring", [px, py, pz, 1.8 * k, [5, 3.8, 1.4], 0.28, 0.8]); KsU.fx(&"sparks", [px, py, pz, 6, 7, [5, 4, 1.6], 0.4, 0.1])

## an upgrade lands: a column of light, rings and sparks rise through the tower (k 0..2) (V6.2 ascendFx)
func ascend_fx(k := 1.0) -> void:
	if model.is_empty(): return
	var col: Array = glow_col(3) if vow or branch == "B" else [3.6, 2.8, 1.2]; var top := _top()
	var C := KsU.combat()
	for i in 3: C.after(i * 0.12, func(): KsU.fx(&"ring", [x, y + 0.3 + i * top * 0.35, z, (2.6 + i) * (0.7 + k * 0.4), col, 0.55, 1]))
	KsU.fx(&"beam", [x, y, z, x, y + top + 10 * k, z, 0.5 + k * 0.5, col, 0.35])
	var F: Variant = KsU.node("FX")
	if F:
		for i in int(18 * k):
			var a := randf() * TAU
			F.add.add(x + cos(a) * 1.8, y + randf() * top, z + sin(a) * 1.8, cos(a) * 2, 3 + randf() * 5, sin(a) * 2, 0.9, 0.22, 0.04, col, 0.9)

## the hammer calls the bolt down: a stroke leaps from its head into the clouds before the great one falls
func sky_call() -> void:
	muzzle_fx("sky"); _sfx("skyCall")
	KsU.fx(&"bolt", [muzzle_x, muzzle_y, muzzle_z, muzzle_x + (randf() - 0.5) * 5, muzzle_y + 26, muzzle_z + (randf() - 0.5) * 5, [2.0, 2.9, 5.2], 0.13, 0.2, 2])

func sky_strike(sx: float, sz: float, dmg: float, tg: Variant, manual: bool, small := false) -> void:
	var gy := KsU.ground_y(sx, sz)
	KsU.fx(&"ring", [sx, gy + 0.1, sz, 1.6 if small else 2.6, [1.2, 2.2, 4], 0.35])
	KsU.combat().after(0.1 if small else 0.28, func():
		KsU.fx(&"bolt", [sx + (randf() - 0.5) * 4, gy + 34, sz + (randf() - 0.5) * 4, sx, gy + 0.5, sz, [2.4, 3.2, 5.5], 0.25 if small else 0.45, 0.25, 2 if small else 4])
		KsU.fx(&"glow", [sx, gy + 1, sz, 4 if small else 8, [2, 3, 6], 0.2])
		KsU.fx(&"ring", [sx, gy + 0.1, sz, 2.2 if small else 3.6, [2, 2.6, 4], 0.4])
		KsU.fx(&"sparks", [sx, gy + 0.5, sz, 24, 10, [2.4, 3, 5], 0.5, 0.09])
		var T := KsU.gpow(self)   # batch 47
		KsU.gnd(&"zap", [sx, sz, 1.2 if small else 2.0, T])
		if not small:
			KsU.gnd(&"mark", ["crater", sx, sz, 2.6 + T * 0.3, {"life": 14, "tint": KsU.gtint("earth"), "glow": KsU.ghot("zap"), "hot": 1.4}])
			KsU.gnd(&"burn", [sx, sz, 1.4, 0.5, 0.5]); KsU.gnd(&"kick", [sx, gy, sz, 2, null])
		var t: Variant = tg if KsU.alive(tg) else null
		if t != null:
			var d := dmg
			if fx.get("pctMaxHp"): d += KsU.f(t, &"max_hp") * float(fx.pctMaxHp) * _step_k * (0.35 if KsU.g(t, &"boss", false) else 1.0)
			KsU.combat().damage(t, d, "magic", self, {"crit": 1.25 if manual else 0.0})
		var r := float(st.get("splash", 2)) * (0.8 if small else 1.0)
		for e in KsU.combat().near(sx, sz, r): if e != t: KsU.combat().damage(e, dmg * float(st.get("splashFrac", 0.3)), "magic", self)
		if possessed: KsU.shake(0.15 if small else 0.45)
		else: KsU.shake(0.1 if small else 0.3, sx, sz)
		KsU.sfx("thunder", {"x": sx, "z": sz, "r": 1 if small else 2}))

# ---------- beam (Phoenix Ray line) ----------
func update_beam(dt: float, manual: bool) -> void:
	# batch 50: the first beam is the one you aim (or the tower's target); every other beam is a HUNTER (hunter_beams)
	var n := int(fx.get("multiBeam", 1))
	var P := KsU.node("Possess")
	if manual: beam_targets = (P.beam_hits as Array).slice(0, 1) if P else []
	else:
		var prim: Variant = target if target != null and in_range(target) else null
		if prim == null:
			beam_targets = []; beam_t = 0
			if n > 1: hunter_beams(dt, n, null, false)
			return
		if beam_targets.is_empty() or beam_targets[0] != prim: beam_t = 0
		beam_targets = [prim]
	if n > 1: hunter_beams(dt, n, beam_targets[0] if beam_targets.size() else null, manual)
	if beam_targets.is_empty(): beam_t = 0; return
	if bore() and not manual and not aimed(beam_targets[0]): return
	var bm: Dictionary = st.beam
	beam_t = minf(float(bm.ramp), beam_t + dt)
	var k := 1 + (float(bm.max) - 1) * (beam_t / float(bm.ramp))
	var dps := float(st.dmg) * dmg_mul() * k * rate_mul() / rate_scale
	var heat := (k - 1) / maxf(0.01, float(bm.max) - 1)
	var Fb := Vector3.ZERO
	for bi in beam_targets.size():
		var e: Variant = beam_targets[bi]
		if not KsU.alive(e): continue
		var ep := Vector3(e.x, e.y + KsU.center(e), e.z)
		var a := Vector3(muzzle_x, muzzle_y, muzzle_z)
		if bore():   # batch 44: a mounted emitter burns down its bore; other beams fork from a little way out (a prism split)
			var d0 := a.distance_to(ep)
			if bi == 0: ep = barrel_pt(d0); Fb = barrel_pt(minf(2.5, d0 * 0.3))
			else: a = Fb; KsU.fx(&"glow", [Fb.x, Fb.y, Fb.z, 0.5, [4, 1.8, 0.4], 0.05])
		if fx.get("lineBeam"):
			KsU.combat().ray(self, a.x, a.y, a.z, ep.x - a.x, ep.z - a.z, range_() + 2, 0.6, dps * dt, "fire", null, null, [4, 2.4, 1], {"y": ep.y, "d": KsU.hyp(ep.x - a.x, ep.z - a.z), "hold": _beam_key(bi), "power": 0.5 + 0.7 * heat, "ttl": _beam_ttl(dt), "gun": self if bi == 0 else null})
			if fx.get("stripPlates") and KsU.f(e, &"plates") > 0: KsU.s(e, &"plates", 0.0); KsU.call_sys("Enemies", &"break_plates", [e, self])
			beam_fx(bi, a, ep, 0.25, heat, dt, false)   # (Combat.ray draws this one and its rings)
		else:
			KsU.combat().damage(e, dps * dt, "fire", self, {"dot": true, "shred": st.get("shred", 0)})
			var w := (0.12 + 0.18 * (k / float(bm.max))) * (1 + 0.22 * sin(KsU.combat().sim_t * 31 + bi * 2.1))   # batch 41: the beam throbs
			beam_fx(bi, a, ep, w, heat, dt)
		if randf() < dt * 30: KsU.fx(&"fire", [e.x, ep.y, e.z, 1, 0.5, 0.35])
		_burn_t -= dt
		if _burn_t <= 0 and bi == 0:   # where it burns: the plate cracks and spits
			_burn_t = 0.16; var bh := maxf(1e-3, KsU.hyp(a.x - e.x, a.z - e.z))
			KsHitFx.foe("beam", e.x + (a.x - e.x) / bh * KsU.rad(e) * 0.7, ep.y, e.z + (a.z - e.z) / bh * KsU.rad(e) * 0.7, (a.x - e.x) / bh, (a.z - e.z) / bh, KsU.gpow(self), possessed)
		# batch 47: the beam goes on through its foe and plays on the ground behind it
		var dh := maxf(1e-6, KsU.hyp(ep.x - a.x, ep.z - a.z)); var sl := (ep.y - a.y) / dh
		var k2 := minf(5, (ep.y - KsU.ground_y(ep.x, ep.z)) / -sl) if sl < -0.05 else 1.2
		var gx := ep.x + (ep.x - a.x) / dh * k2; var gz := ep.z + (ep.z - a.z) / dh * k2
		if sl < -0.05: KsU.fx(&"beam", [ep.x, ep.y, ep.z, gx, KsU.ground_y(gx, gz) + 0.05, gz, 0.09 + 0.1 * (k / float(bm.max)), [3.2, 1.4, 0.3], 0.03])
		KsU.gnd(&"beam", [self, gx, gz, dt, [4, 1.9, 0.45], KsU.gpow(self), {"dps": dps * 0.2}])
		if fx.get("beamTrail") and randf() < dt * 4: KsU.combat().zone({"kind": "fire", "x": e.x, "z": e.z, "r": 1.6, "dur": fx.beamTrail.life, "dps": float(fx.beamTrail.dps) * dmg_mul(), "dtype": "fire", "src": self})
	beam_sfx_t -= dt
	if beam_sfx_t <= 0: beam_sfx_t = 0.5; _sfx("beam")

## batch 41: every beam wears burning rings, bigger and brighter the longer it has burned (heat 0..1); the air along it catches in licks
## of flame (V6.2 beamFx). Beam and rings are held by FX.beams, which draws them where the gun points in every frame (Dec 26).
func _beam_key(i: int) -> int: return get_instance_id() * 8 + i
func _beam_ttl(dt: float) -> float: return maxf(0.05, dt * 1.7)   # until the next step has surely come
var _burn_t := 0.0; var beam_sfx_t := 0.0; var _bfx := {}; var _bph := 0
func beam_fx(i: int, a: Vector3, b: Vector3, w: float, heat: float, dt: float, draw := true) -> void:
	heat = clampf(heat, 0, 1)
	var F := KsU.node("FX")
	if draw and F: F.beams.hold(_beam_key(i), a, b, [[w, [4, 1.85 + 0.5 * heat, 0.4]], [w * 1.9, [1.3, 0.42, 0.06]]], [2.9, 1.0 + 0.55 * heat, 0.18 + 0.25 * heat], 0.45 + 0.75 * heat, {"ttl": _beam_ttl(dt), "gun": self if i == 0 else null, "rings": 5 if int(fx.get("multiBeam", 1)) < 2 else 3 if i == 0 else 2})   # its heart and a tight flame jacket (batch 47)
	var t: float = _bfx.get(i, 0.0) - dt
	if t > 0: _bfx[i] = t; return
	t += 0.055 - 0.018 * heat; _bfx[i] = maxf(0.0, t)
	if i == 0 and (_bph & 1) == 0: muzzle_fx("beam", 1.0 + 0.4 * heat)   # the mouth it pours from
	_bph += 1
	if poss() or KsU.spend(0.5):   # embers shaken off along it
		var q := a.lerp(b, 0.05 + randf() * 0.7); var bd := (b - a).normalized() * 5.0
		if F: F.spk.add(q.x, q.y, q.z, bd.x + (randf() - 0.5) * 3.0, bd.y + randf() * 2.2, bd.z + (randf() - 0.5) * 3.0, 0.5 + randf() * 0.4, 0.085, 0.03, [4.2, 1.9, 0.5], 1, [2.6, 0.5, 0.08], 3.0, 1.6, 0.04)
	if randf() < 0.3 + 0.3 * heat:
		var s := 0.15 + randf() * 0.8; var p := a.lerp(b, s)
		KsU.fx(&"fire", [p.x, p.y, p.z, 1, 0.3 + 0.35 * heat, 0.22])

## batch 50: the HUNTER beams of a multi-beam tower (Vow of Rebirth). Each has its own emitter (a wing beside the gun, bobbing), its
## own foe (the nearest free one to where its beam burns now), and a burning point SPRUNG toward that foe with a living wobble: it
## sweeps, burns what it crosses a little and its own foe in full. With nobody in reach it falls back to the emitter and goes out.
var hunters: Array = []
func hunter_beams(dt: float, n: int, prim: Variant, manual: bool) -> void:
	var P := KsU.node("Possess"); var C := KsU.combat(); var T: float = C.sim_t
	var on: bool = bool(P.get("beam_lmb")) if manual and P else true
	var bm: Dictionary = st.beam
	var k := 1 + (float(bm.max) - 1) * (beam_t / float(bm.ramp)); var dps := float(st.dmg) * dmg_mul() * k * rate_mul() / rate_scale
	var F := barrel_pt(2.2) if bore() else Vector3(muzzle_x, muzzle_y, muzzle_z)
	var hd := Vector2(F.x - x, F.z - z); hd = hd.normalized() if hd.length() > 1e-4 else Vector2(0, 1)
	var taken := {}
	if prim != null: taken[prim] = true
	while hunters.size() < n: hunters.append({"p": F, "v": Vector3.ZERO, "e": null, "ph": randf() * 6, "on": 0.0, "seek": 0.0})
	for i in range(1, n):
		var h: Dictionary = hunters[i]
		var sd := 1.0 if i % 2 else -1.0; var wing := 0.75 + 0.2 * floorf((i - 1) / 2.0)
		var o := Vector3(F.x + hd.y * sd * wing, F.y + 0.3 + 0.14 * sin(T * 2.3 + h.ph), F.z - hd.x * sd * wing)
		var e: Variant = h.e
		if not on or not KsU.alive(e) or KsU.g(e, &"untargetable", false) or taken.has(e) or not in_range(e):
			e = null; h.seek -= dt
			if on and h.seek <= 0:
				h.seek = 0.12
				for c in C.nearest_n(h.p.x, h.p.z, range_() * 1.6, 6, taken, bool(st.get("detect", false))):
					if in_range(c): e = c; break
			h.e = e
		if e != null: taken[e] = true
		var tp := o + Vector3(hd.x, 0, hd.y) * 1.5
		if e != null:
			var sc := KsU.f(e, &"scale", 1.0); var w := 0.35 + 0.25 * sc
			tp = Vector3(e.x + sin(T * 3.1 + h.ph) * w, e.y + KsU.center(e) + sin(T * 2.4 + h.ph * 1.7) * 0.25, e.z + cos(T * 2.7 + h.ph * 0.6) * w)
		var om := 7.5 if e != null else 5.0
		var acc: Vector3 = om * om * (tp - h.p) - 2 * om * h.v
		h.v += acc * dt; h.p += h.v * dt
		var gy := KsU.ground_y(h.p.x, h.p.z)
		if h.p.y < gy + 0.05: h.p.y = gy + 0.05; h.v.y = maxf(h.v.y, 0)
		h.on = clampf(h.on + (dt * 5 if e != null else -dt * 4), 0, 1)
		if h.on <= 0.02: h.p = o; h.v = Vector3.ZERO; continue
		if e != null and h.p.distance_to(Vector3(e.x, e.y + KsU.center(e), e.z)) < 1.3 + KsU.rad(e):
			C.damage(e, dps * dt * 0.9, "fire", self, {"dot": true, "shred": st.get("shred", 0)})
			if randf() < dt * 20: KsU.fx(&"fire", [e.x, h.p.y, e.z, 1, 0.45, 0.3])
		for c in C.near(h.p.x, h.p.z, 1.1):
			if c != e and KsU.alive(c) and not KsU.g(c, &"kite", false): C.damage(c, dps * dt * 0.3, "fire", self, {"dot": true})
		var bw: float = (0.1 + 0.15 * (k / float(bm.max))) * (1 + 0.25 * sin(T * 29 + i * 2.3)) * (0.4 + 0.6 * h.on)
		KsU.fx(&"glow", [o.x, o.y, o.z, 0.35, [4, 1.8, 0.4], 0.05])
		beam_fx(i, o, h.p, bw, (k - 1) / maxf(0.01, float(bm.max) - 1), dt)
		if absf(h.p.y - KsU.ground_y(h.p.x, h.p.z)) < 1.6: KsU.gnd(&"beam", [self, h.p.x, h.p.z, dt, [4, 1.9, 0.45], KsU.gpow(self), {"dps": dps * 0.15}])

func _chain_saw() -> KsChainSaw: return KsU.node("Towers").chain_saw

# ---------- vow specials ----------
## Vow of the Thunder Beast: a thunder-wolf leaps from foe to foe (hops), each bite mult x half the hit
func thunder_beast(start: Variant, dmg: float) -> void:
	var tb: Dictionary = fx.thunderBeast; var C := KsU.combat()
	var cur: Variant = start; var hit := {}
	for k in int(tb.hops):
		if cur == null: break
		hit[cur] = true
		var c: Variant = cur
		C.after(k * 0.09, func():
			if not KsU.alive(c): return
			C.damage(c, dmg * float(tb.mult) * 0.5, "magic", self)
			var cy: float = c.y + KsU.center(c)
			KsU.fx(&"glow", [c.x, cy, c.z, 2.4, [1.5, 2.5, 5], 0.15]); KsU.fx(&"sparks", [c.x, cy, c.z, 10, 7, [1.5, 2.5, 5], 0.35, 0.08]))
		var nx: Array = C.nearest_n(cur.x, cur.z, 7, 1, hit, true)
		var nxt: Variant = nx[0] if nx.size() else null
		if nxt != null: KsU.fx(&"lightning", [cur.x, cur.y + KsU.center(cur) + 0.5, cur.z, nxt.x, nxt.y + KsU.center(nxt), nxt.z, [2, 3, 6], 0.16, 0.22])
		cur = nxt

## Vow of the Void Mirror: the ray reflects from foe to foe n times, mult stronger each bounce
func reflect(from: Variant, dmg: float) -> void:
	var R0: Dictionary = fx.reflect; var C := KsU.combat()
	var cur: Variant = from; var d := dmg; var hit := {from: true}
	for k in int(R0.n):
		var nx: Array = C.nearest_n(cur.x, cur.z, float(R0.r), 1, hit, true)
		if nx.is_empty(): break
		var e: Variant = nx[0]
		d *= float(R0.mult)
		KsU.fx(&"beam", [cur.x, cur.y + KsU.center(cur), cur.z, e.x, e.y + KsU.center(e), e.z, 0.14, [2.6, 0.5, 3.6], 0.24])
		KsU.fx(&"ring_train", [cur.x, cur.y + KsU.center(cur), cur.z, e.x, e.y + KsU.center(e), e.z, 0.3, [2.2, 0.5, 3.0], 0.24])
		C.damage(e, d, "magic", self)
		hit[e] = true; cur = e

## Vow of the Blood Moon: the crimson moon-lance through every ram in a line, and fresh bleeding all around
func moon_lance() -> void:
	var C := KsU.combat()
	var t: Variant = C.find(x, z, range_() + 6, "strong", {"detect": true})
	if t == null: return
	moon = 0
	var dmg := float(st.dmg) * dmg_mul() * float(fx.bloodMoon.mult); var ty: float = t.y + KsU.center(t)
	C.ray(self, muzzle_x, muzzle_y, muzzle_z, t.x - muzzle_x, t.z - muzzle_z, range_() + 10, 1.3, dmg, "magic", null, null, [5, 0.3, 0.45], {"y": ty, "d": KsU.hyp(t.x - muzzle_x, t.z - muzzle_z), "rings": 1.3})
	KsU.fx(&"glow", [muzzle_x, muzzle_y, muzzle_z, 5, [5, 0.3, 0.4], 0.35])
	for e in C.near(x, z, range_()): for k in 3: C.afflict(e, "bleed", st.get("bleed"), self)
	KsU.shake(0.3, x, z)
	KsU.sfx("moonLance", {"x": x, "z": z, "possessed": possessed})

# ---------- orbit (Fox-Fire wisps) ----------
func make_orbit() -> void:
	orbit = []
	var n := int(st.orbit.n)
	for i in n: orbit.append({"a": (float(i) / n) * TAU, "state": "orbit", "cd": i * 0.12, "x": x, "y": y + 6, "z": z, "t": null, "life": 0.0})

func update_orbit(dt: float, manual: bool) -> void:
	var o: Dictionary = st.orbit
	if orbit.size() != int(o.n): make_orbit()
	var cy: float = y + model.topY + model.gunYW; var R0: float = float(model.out.get("orbitR", 1.6)) * model.tsc
	var dmg := float(st.dmg) * dmg_mul()
	var P := KsU.node("Possess")
	for w in orbit:
		if w.state == "orbit":
			w.a += dt * 1.6
			w.x = KsU.damp(w.x, x + cos(w.a) * R0, 10, dt); w.y = KsU.damp(w.y, cy + sin(w.a * 2) * 0.3, 10, dt); w.z = KsU.damp(w.z, z + sin(w.a) * R0, 10, dt)
			w.cd -= dt * rate_mul()
			if w.cd <= 0:
				var tg: Variant = null
				if manual and P and P.get("wisp_target") != null: tg = P.wisp_target
				elif manual and P and P.get("wisp_pt") != null: w.state = "go"; w.t = null; w.pt = P.wisp_pt; w.life = 2.0   # batch 47
				else: tg = KsU.combat().find(x, z, range_(), mode if randf() < 0.5 else "close", {"detect": st.get("detect", false)})
				if tg != null: w.state = "go"; w.t = tg; w.life = 2.5
				if w.state == "go":
					KsMuzzle.fire("wisp", Vector3(w.x, w.y, w.z), aim_dir(), 1.0, w.get("col"), poss()); _sfx("wispGo")
		elif w.state == "go":
			var t: Variant = w.t
			w.life -= dt
			if w.get("pt") != null:   # batch 47: at a spot on the ground
				var q: Vector3 = _v(w.pt); var d0 := Vector3(q.x - w.x, q.y + 0.2 - w.y, q.z - w.z); var l1 := maxf(1e-6, d0.length()); var st2 := float(o.speed) * 1.3 * dt
				if l1 < maxf(0.6, st2) or w.life <= 0:
					w.pt = null; w.state = "back"; var r2 := maxf(1.6, float(o.get("burst", 0))); var T := KsU.gpow(self)
					for e2 in KsU.combat().near(q.x, q.z, r2):
						KsU.combat().damage(e2, dmg * 0.6, st.get("dtype", "fire"), self, {})
						if st.get("burn"): KsU.combat().burn(e2, st.burn[0], st.burn[1], self)
					KsU.gnd(&"mark", ["scorch", q.x, q.z, 1.6 + T * 0.35, {"life": 9, "glow": KsU.ghot("zap"), "hot": 1.6}]); KsU.gnd(&"burn", [q.x, q.z, 0.9, 0.5, 0.5])
					KsU.fx(&"sparks", [q.x, q.y + 0.2, q.z, 8, 5, [0.8, 2, 4], 0.4, 0.08])
					for i in 4: KsU.fx(&"lick_c", [q.x + randf() - 0.5, q.y + 0.1, q.z + randf() - 0.5, 0.8, 0.4, w.get("col", [0.35, 1.5, 7])])
					KsU.sfx("wisp", {"x": q.x, "z": q.z})
				else: w.x += d0.x / l1 * st2; w.y += d0.y / l1 * st2; w.z += d0.z / l1 * st2
				wisp_draw(w, dt); continue
			if not KsU.alive(t) or w.life <= 0: w.state = "back"; continue
			var d := Vector3(t.x - w.x, t.y + KsU.center(t) - w.y, t.z - w.z); var l := maxf(1e-3, d.length())
			var sp := float(o.speed) * (1.3 if manual else 1.0)
			w.x += d.x / l * sp * dt; w.y += d.y / l * sp * dt; w.z += d.z / l * sp * dt
			if l < KsU.rad(t) * 0.7 + 0.3:
				KsU.combat().damage(t, dmg, st.get("dtype", "fire"), self, {})
				KsU.combat().apply_effects(t, self, st, fx, st.get("dtype", "fire"))
				if o.get("burst"):
					for e2 in KsU.combat().near(t.x, t.z, float(o.burst)):
						if e2 == t or not KsU.alive(e2): continue
						KsU.combat().damage(e2, dmg * 0.5, st.get("dtype", "fire"), self, {})
						if st.get("burn"): KsU.combat().burn(e2, st.burn[0], st.burn[1], self)
				KsU.fx(&"glow", [t.x, t.y + KsU.center(t), t.z, 1.6, [0.8, 2, 4], 0.15])
				if KsU.spend(0.6): KsU.gnd(&"mark", ["scorch", t.x, t.z, 1.4 + KsU.gpow(self) * 0.3, {"life": 8, "glow": KsU.ghot("zap"), "hot": 1.4}])   # batch 47
				KsHitFx.foe("wisp", t.x, t.y + KsU.center(t), t.z, 0, 0, KsU.gpow(self), possessed)
				if fx.get("wispMines"): KsU.combat().zone({"kind": "wisp", "x": t.x, "z": t.z, "r": 1.4, "dur": fx.wispMines.life, "dps": float(fx.wispMines.dmg) * dmg_mul(), "dtype": "fire", "src": self})
				w.state = "back"
				KsU.sfx("wisp", {"x": t.x, "z": t.z})
		else:
			var d := Vector3(x + cos(w.a) * R0 - w.x, cy - w.y, z + sin(w.a) * R0 - w.z); var l0 := d.length()
			if l0 < 0.5: w.state = "orbit"; w.cd = float(o.cd)   # batch 37: the Fox-Fire bug (check the real distance)
			else:
				var stp := minf(l0, float(o.speed) * 0.9 * dt)
				w.x += d.x / l0 * stp; w.y += d.y / l0 * stp; w.z += d.z / l0 * stp
		wisp_draw(w, dt)   # batch 47

## batch 47: a fox-fire is a little living flame (V6.2 wispDraw)
func wisp_draw(w: Dictionary, dt: float) -> void:
	var c: Array = [1.5, 0.85, 0.5] if vow == "tamamo" else [1.3, 0.35, 6] if vow == "kitsunetsuki" else [0.35, 1.5, 7]
	w.col = c
	KsU.fx(&"imm_add", [w.x, w.y, w.z, 0.5 if w.state == "orbit" else 0.8, [c[0] * 1.6, c[1] * 1.4, minf(4, c[2])], 1])
	w.fl = float(w.get("fl", 0.0)) + dt * 34
	while w.fl > 1:
		w.fl -= 1
		KsU.fx(&"lick_c", [w.x + (randf() - 0.5) * 0.14, w.y - 0.16, w.z + (randf() - 0.5) * 0.14, 0.46 + randf() * 0.16, 0.26 + randf() * 0.12, c])

# ---------- aura (batch 10: the void rift) ----------
func update_aura(dt: float) -> void:
	var a: Dictionary = st.aura; var r: Variant = range_(); var now: Variant = KsU.combat().sim_t; var mul := dmg_mul()
	var inside: Variant = KsU.combat().near(x, z, r)
	for e in inside:
		if now - KsU.f(e, &"void_at") > 0.5: KsU.s(e, &"void_t", 0.0)
		KsU.s(e, &"void_t", KsU.f(e, &"void_t") + dt); KsU.s(e, &"void_at", now)
		if a.get("ramp"): KsU.combat().damage(e, float(a.ramp) * mul * (1 + minf(4, KsU.f(e, &"void_t") * 0.6)) * dt, "magic", self, {"dot": true})
		if fx.get("decay"):
			KsU.s(e, &"decay_t", KsU.f(e, &"decay_t") + dt)
			KsU.combat().damage(e, KsU.f(e, &"max_hp") * float(fx.decay) * dt * minf(3, KsU.f(e, &"decay_t") * 0.3) * (0.15 if KsU.g(e, &"boss", false) else 1.0), "true", self, {"dot": true})
		if randf() < dt * 2 and KsU.spend(0.2): KsU.fx(&"add", [e.x, e.y + KsU.center(e), e.z, (x - e.x) * 0.4, 0.6, (z - e.z) * 0.4, 0.5, 0.25, 0.04, [1.4, 0.3, 2.8], 0.7])
	if a.get("collapse") and inside.size():
		var c: Dictionary = a.collapse
		if col_t < 0: col_t = float(c.every)
		col_t -= dt * rate_mul() / rate_scale
		if col_t <= 0:
			col_t = float(c.every)
			var cc: Variant = crowd_in(r, float(c.r))
			if cc != null: collapse(cc.x, cc.z, float(c.r), float(st.dmg) * mul * float(c.mult))
	var P := KsU.node("Possess")
	var manual: bool = possessed and P != null and P.active == self
	# batch 47: every few seconds the black sun itself comes down on the thickest, toughest knot of foes
	if fx.get("blackSun") and not manual:
		if sun_t < 0: sun_t = float(fx.blackSun.every) * 0.5
		sun_t -= dt
		if sun_t <= 0:
			var t: Variant = KsU.combat().find(x, z, r, "strong", {"detect": true})
			var c: Variant = t
			if t != null and not KsU.g(t, &"boss", false) and not KsU.g(t, &"warlord", false) and not KsU.g(t, &"brute", false):
				var ci: Variant = crowd_in(r, float(fx.blackSun.r)); if ci != null: c = ci
			if c != null: sun_fall(c.x, c.z)
			else: sun_t = 0.5
	if cd <= 0 and not manual:
		cd = (0.5 if fx.get("blackSun") else 1.0) / float(st.get("rate", 1))
		if not KsU.alive(target) or not in_range(target): target = acquire()
		if target != null: void_bolt(target, null, float(st.dmg) * mul * (0.38 if fx.get("blackSun") else 1.0)); _sfx("voidcast")
	aura_fx_t -= dt
	if aura_fx_t <= 0: aura_fx_t = 1.0; KsU.fx(&"ring", [x, y + 0.2, z, r * 0.95, [1.2, 0.3, 2.4], 1.0, 0.5])
var aura_fx_t := 0.0

## batch 47: a bolt out of the rift (or two dark flares out of the black sun) at a foe, or at the point pt
func void_bolt(e: Variant, pt: Variant, dmg: float) -> void:
	var sun := KsBlackSun.has(self); var tw := KsU.node("Towers")
	var P := Vector3(muzzle_x, muzzle_y, muzzle_z)
	if sun and sun_g != null and not (sun_away > 0) and tw: P = tw.black_sun.home(self)
	var a: Vector3 = _v(pt) if pt != null else KsU.combat().aim_at(e)
	var n := 2 if sun else 1
	for i in n:
		var dx := a.x - P.x; var dz := a.z - P.z; var l := maxf(KsU.hyp(dx, dz), 1e-3); var sd := (1.0 if i else -1.0) * 1.1 if n > 1 else 0.0
		KsU.combat().fire({"kind": "void", "x": P.x + dz / l * sd, "y": P.y, "z": P.z - dx / l * sd, "tx": a.x + ((randf() - 0.5) * 0.8 if pt != null else 0.0), "ty": a.y, "tz": a.z + ((randf() - 0.5) * 0.8 if pt != null else 0.0),
			"target": e, "homing": 7.0 if e != null else 0.0, "speed": 30.0 if sun else 26.0, "dmg": dmg / (1.4 if n > 1 else 1.0), "dtype": "magic", "src": self, "splash": 2.1 if sun else 1.4, "splash_frac": 0.7,
			"st": {}, "fx": {}, "trail": "void", "manual": pt != null, "range": range_() + 8, "life": 3.0, "scl": 2.4 if sun else 1.8, "spin_v": 7.0, "radius": 0.4})
	KsMuzzle.fire("void", P, (a - P).normalized() if a.distance_squared_to(P) > 0.01 else aim_dir(), 1.9 if sun else 1.25, null, poss())
	recoil = 1

## lightning called down on bare ground (a hand-aimed chain tower with nobody under the reticle) (V6.2 chainGround)
func chain_ground(pt: Variant) -> void:
	var q := _v(pt); var gy := KsU.ground_y(q.x, q.z); var T := KsU.gpow(self); var dmg := float(st.dmg) * dmg_mul(); recoil = 1
	_shot = false
	if model.out.muzzles.size() > 1: next_muzzle()
	muzzle_fx("zap"); KsU.fx(&"bolt", [muzzle_x, muzzle_y, muzzle_z, q.x, gy + 0.1, q.z, [1.6, 2.6, 4.2], 0.17, 0.18, 3])
	for i in 3:
		var a := randf() * TAU; var L := 1.6 + T * 0.5 + randf()
		var mx := q.x + cos(a) * L * 0.5; var mz := q.z + sin(a) * L * 0.5; var ex := q.x + cos(a) * L; var ez := q.z + sin(a) * L
		KsU.fx(&"ground_arc", [[q.x, gy + 0.08, q.z, mx, KsU.ground_y(mx, mz) + 0.08, mz, ex, KsU.ground_y(ex, ez) + 0.08, ez], [1.4, 2.4, 4.2], 0.16, 0.03])
	KsU.gnd(&"zap", [q.x, q.z, 1.5 + T * 0.2, T]); KsU.fx(&"ring", [q.x, gy + 0.1, q.z, 2, [1.2, 2, 4], 0.25])
	for e in KsU.combat().near(q.x, q.z, 2.4 + T * 0.2): KsU.combat().damage(e, dmg * 0.7, "magic", self)
	_sfx("zap")
	if _shot: flair()

## the black sun itself comes down at (sx, sz) (Possess: right click throws it)
func sun_fall(sx: float, sz: float, k := 1.0) -> void:
	var S: Variant = fx.get("blackSun"); var tw := KsU.node("Towers")
	if S == null or tw == null: return
	sun_t = float(S.every)
	var B: KsBlackSun = tw.black_sun
	if B.drop({"src": self, "from": B.home(self), "x": sx, "z": sz, "r": float(S.r), "dmg": float(st.dmg) * dmg_mul() * float(S.mult) * k, "k": 1.15}) != null:
		sun_away = KsBlackSun.BLACKSUN.fly + KsBlackSun.BLACKSUN.hang + 0.3

func crowd_in(R: float, rr: float) -> Variant:
	var lst: Variant = KsU.combat().near(x, z, R).slice(0, 24)
	var best: Variant = null; var bn := 0
	for e in lst:
		var k := 0
		for o in lst: if (o.x - e.x) ** 2 + (o.z - e.z) ** 2 < rr * rr: k += 1
		if k > bn: bn = k; best = e
	return best

func collapse(cx: float, cz: float, r: float, dmg: float, big := false) -> void:
	var gy := KsU.ground_y(cx, cz); var tv: Variant = KsU.gtint("void"); var hv: Variant = KsU.ghot("void")
	KsU.gnd(&"mark", ["void", cx, cz, r * 2, {"life": 12, "tint": tv, "glow": hv, "hot": 3.5 if big else 2.2}])   # batch 47
	if big: KsU.gnd(&"mark", ["crack", cx, cz, r * 1.9, {"life": 12, "tint": tv, "glow": hv, "hot": 3}])
	if KsU.spend(1):
		for k in (30 if big else 16):
			var a := randf() * TAU; var rr := r * (0.8 + randf() * 0.5)
			KsU.fx(&"add", [cx + cos(a) * rr, gy + 0.4 + randf() * 1.5, cz + sin(a) * rr, -cos(a) * rr * 3.5, 0.5, -sin(a) * rr * 3.5, 0.28, 0.32, 0.05, [1.8, 0.35, 3.6], 0.9])
		KsU.fx(&"glow", [cx, gy + 1, cz, r * (2.2 if big else 1.5), [1.6, 0.3, 3.4], 0.35 if big else 0.22])
		KsU.fx(&"ring", [cx, gy + 0.15, cz, r, [1.4, 0.3, 3], 0.4])
		if big: KsU.combat().after(0.18, func(): KsU.fx(&"glow", [cx, gy + 1, cz, r * 1.8, [3, 1.2, 4.4], 0.25]); KsU.fx(&"ring", [cx, gy + 0.2, cz, r * 1.25, [2.4, 0.8, 4], 0.5, 1.4]))
	for e in KsU.combat().near(cx, cz, r): KsU.combat().damage(e, dmg * (1 - 0.4 * KsU.hyp(e.x - cx, e.z - cz) / (r + 0.01)), "magic", self)
	if possessed: KsU.shake(0.3 if big else 0.12)
	elif big: KsU.shake(0.3, cx, cz)
	KsU.sfx("collapse", {"x": cx, "z": cz, "big": big, "possessed": possessed})

# ---------- streams (the Repeating Crossbow's three streams) ----------
func update_streams(dt: float, manual: bool) -> void:
	var n := int(st.streams); var dmg := float(st.dmg) * dmg_mul(); var sp := float(st.speed)
	var P := KsU.node("Possess")
	if stream_t.size() < n: stream_t.resize(n)
	for i in n:
		stream_cd[i] -= dt * rate_mul()
		if stream_cd[i] > 0: continue
		var tg: Variant = null
		if manual:
			if not manual_fire: continue
		else:
			tg = target if i == 0 else (stream_t[i] if KsU.alive(stream_t[i]) and in_range(stream_t[i]) else null)
			if tg == null:
				var ex := {}
				for s in stream_t: if s != null: ex[s] = true
				tg = KsU.combat().find(x, z, range_(), "close" if i % 2 else mode, {"detect": st.get("detect", false), "exclude": ex, "aim": self, "lay": _lay()})
				if tg == null: tg = target
			if tg == null: continue
			stream_t[i] = tg
		stream_cd[i] = 1 / float(st.rate) + (maxf(stream_cd[i], -dt * rate_mul()) if manual else 0.0)   # (by hand: its full rate at any game speed)
		muzzle_idx = i % model.out.muzzles.size(); _set_muzzle()
		if manual:
			if P and P.aim_point != null: var a := _v(P.aim_point); shoot(st.proj, Vector3(a.x + (randf() - 0.5) * 0.6, a.y, a.z + (randf() - 0.5) * 0.6), sp, dmg, {"pierce": st.get("pierce", 1), "manual": true, "spread": 0.02})
		else:
			if bore() and not snap_aim(tg, null): continue
			shoot(st.proj, KsU.combat().lead(tg, muzzle_x, muzzle_y, muzzle_z, sp), sp, dmg, {"pierce": st.get("pierce", 1)})
		muzzle_fx(str(st.proj), 0.8)
		if i == 0: _sfx("bow")
		recoil = 1

# ---------- traps (the Caltrop Engineers) ----------
func update_traps(dt: float) -> void:
	var tr: Dictionary = st.traps
	trap_list = trap_list.filter(func(q): return q.charges > 0 and q.alive)
	cd -= dt * rate_mul()
	if cd <= 0 and trap_list.size() < int(tr.max):
		var tg: Variant = acquire()
		var pt: Variant = null
		if tg != null: var a: Variant = KsU.combat().lead(tg, x, y, z, 6); pt = Vector3(a.x, 0, a.z)
		else:   # seed the road even when idle
			var pp: Variant = nearest_path_point(range_() * 0.85)
			if pp != null:
				var o: Variant = KsU.combat()._path_out()
				pp.path.at(clampf(pp.s + (randf() - 0.5) * range_() * 0.8, 0, pp.path.L), (randf() - 0.5) * 2.6 * 1.6, o)   # World.PATH_HW
				if KsU.hyp(o.x - x, o.z - z) < range_(): pt = Vector3(o.x, 0, o.z)
		if pt != null: cd = 1 / float(st.rate); throw_trap(pt)
	for q in trap_list:
		q.tick -= dt
		if q.tick > 0: continue
		q.tick = 0.3
		for e in KsU.combat().near(q.x, q.z, q.r):
			if KsU.g(e, &"kite", false) or q.charges <= 0: continue
			if fx.get("mines"):
				q.charges -= 1
				KsU.combat().splash({"splash": fx.mines.r, "dmg": float(tr.dmg) * dmg_mul(), "dtype": "blast", "src": self, "ground": true}, q.x, q.y, q.z, null)
				continue
			KsU.combat().damage(e, float(tr.dmg) * dmg_mul() * 0.3, tr.get("dtype", "pierce"), self, {"shred": fx.get("trapShred", 0)})
			if tr.get("slow"): KsU.combat().slow(e, tr.slow[0], tr.slow[1])
			if fx.get("web") and not KsU.g(e, &"boss", false) and not KsU.g(e, &"webbed", false): KsU.s(e, &"webbed", true); KsU.combat().stun(e, fx.web)
			q.charges -= 0.3
		if q.charges <= 0:
			q.alive = false
			if q.get("mesh") and is_instance_valid(q.mesh): q.mesh.queue_free()

## the nearest point of the foes' routes (World.paths); with within > 0 a random one of the routes that pass that close
func nearest_path_point(within := 0.0) -> Variant:
	var W := KsU.node("World"); var paths: Array = W.paths if W and W.get("paths") is Array else []
	var best: Variant = null; var bd := 1e9; var cands: Array = []
	for p in paths:
		var nr: Dictionary = p.nearest(x, z)
		var rec := {"path": p, "s": float(nr.s), "x": p.x[nr.i], "z": p.z[nr.i], "y": p.y[nr.i], "d": float(nr.d)}
		if nr.d < bd: bd = nr.d; best = rec
		if within > 0 and nr.d < within: cands.append(rec)
	return cands.pick_random() if cands.size() else best

func throw_trap(pt: Vector3) -> void:
	var tr: Dictionary = st.traps
	var q := {"x": pt.x, "z": pt.z, "y": KsU.ground_y(pt.x, pt.z), "r": float(tr.r), "charges": float(tr.charges) * (1.3 if possessed else 1.0), "tick": 0.6, "alive": true}
	# visual: an arc of caltrops, then the decal of spikes
	var Fx: Variant = KsU.node("FX")
	if Fx: for i in 8: Fx.chunks.add(muzzle_x, muzzle_y, muzzle_z, (pt.x - muzzle_x) / 0.6 + (randf() - 0.5) * 3, 8, (pt.z - muzzle_z) / 0.6 + (randf() - 0.5) * 3, 0.18, [0.25, 0.24, 0.23], 1.2, 20, 0.2)
	q.mesh = KsU.call_sys("Units", &"trap_mesh", [self, q])
	trap_list.append(q)
	muzzle_fx("trap"); _sfx("trap"); _arm = 1.0

# ---------- linked volley (the possessed tower's overdrive turns this one's barrels toward the reticle) ----------
func volley_fire(dt: float) -> bool:
	var kind: String = st.get("kind", "")
	if kind in ["units", "traps", "aura", "orbit", "hook", "beam"]: return false
	var P := KsU.node("Possess")
	var pt := _v(P.aim_point)
	var tgt: Variant = P.aim_target if KsU.alive(P.aim_target) else KsU.node("Enemies").find_his(pt.x, pt.z, 5, true)
	var ax: float = (tgt.x if tgt != null else pt.x) - x; var az: float = (tgt.z if tgt != null else pt.z) - z
	var dist := KsU.hyp(ax, az)
	var laid := true
	if model.out.get("aim"): laid = aim_track(tgt, null if tgt != null else pt, dt * 1.4) and aim_err < float(_mount().tol)
	else:
		yaw = KsU.ang_approach(yaw, atan2(ax, az), dt * 10)
		var dy: float = (tgt.y + KsU.center(tgt) if tgt != null else pt.y) - (y + model.topY + model.gunYW)
		pitch = KsU.damp(pitch, clampf(-atan2(dy, dist), -0.9, 0.6), 10, dt)
	update_matrices()
	if dist > range_() * 1.6 + 8: return true
	cd -= dt * rate_mul()
	if cd <= 0 and (laid or not bore()):
		cd = 1 / float(st.get("rate", 1))
		if kind == "chain" and tgt == null: return true
		target = tgt
		fire(tgt, pt)
	if salvo_q.size(): _salvo_step(dt)
	return true

## seen from inside: nothing of the tower may cover the crosshair. The orbiting gems and the halo go, and its own shader leaves out what is near the
## crosshair and dissolves the rest while he aims (Possess._set_fade). Not for a barracks he leads on foot
const SHADER := preload("res://shaders/ks_tower.gdshader")
const INSIDE := preload("res://shaders/ks_tower_inside.gdshader")
func see_through(on: bool) -> void:
	if mods_spin and mods != null and is_instance_valid(mods): mods.visible = not on
	var m: Variant = model.get("mat")
	if m and m.shader in [SHADER, INSIDE]: m.shader = INSIDE if on else SHADER
	_fires(not on)

func _fires(on: bool) -> void:
	for f in model.get("fires", []): if is_instance_valid(f): f.visible = on
	# and those of the spires round its foot: with the iron cut away near the crosshair, their flames were left hanging there
	for g: Variant in [mods, mods2]:
		if is_instance_valid(g):
			for c in g.get_children(): if str(c.name).begins_with("fire"): c.visible = on

## dissolved by k, because the captain stands behind it (Captain._see_past); 0 = whole again; -1 = Possess has it now
func ghost(k: float) -> void:
	var m: Variant = model.get("mat")
	if not m or not m.shader in [SHADER, INSIDE]: return
	if k > 0.0:
		if m.shader != INSIDE: m.shader = INSIDE; m.set_shader_parameter("clear_r", 0.001)
		m.set_shader_parameter("fade", k); _fires(k < 0.3)
	else:
		m.set_shader_parameter("clear_r", 0.1); m.set_shader_parameter("fade", 0.0)
		if k == 0.0: m.shader = SHADER; _fires(true)

## its own menu is open (Cam.show_menu): it stands whole on the screen, whoever is in it or behind it; false: as before again
func show_whole(on: bool) -> void:
	var m: Variant = model.get("mat"); var inside: bool = possessed and (branch != "A" or remote)
	if on:
		if (m and m.shader == INSIDE) or inside: see_through(false)
	elif inside and m and m.shader == SHADER: see_through(true)

var _tall := [null, 0.0]
## how high its highest part stands (m): guns and flags rise well above topY
func tall() -> float:
	if model.is_empty() or not is_instance_valid(model.root): return 8.0
	if _tall[0] != model.root:
		var h := float(model.get("topY", 8.0))
		for mi: MeshInstance3D in (model.root as Node3D).find_children("*", "MeshInstance3D", true, false): h = maxf(h, (mi.global_transform * mi.get_aabb()).end.y - y)
		_tall = [model.root, h]
	return _tall[1]

var _reach := [null, 0.0]
## how far its walls and roofs stand out from its middle (m)
func reach() -> float:
	if _reach[0] != model.root:
		var r := 2.9
		for mi: MeshInstance3D in (model.root as Node3D).find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb()
			r = maxf(r, maxf(maxf(b.end.x - x, x - b.position.x), maxf(b.end.z - z, z - b.position.z)))
		_reach = [model.root, minf(r, 6.5)]
	return _reach[1]

func set_possessed(on: bool) -> void:
	possessed = on
	see_through(on and (branch != "A" or remote))
	compute_stats()
	KsU.call_sys("Units", &"sync_tower", [self, true])

func animate(dt: float) -> void:
	if model.is_empty(): return
	if mods_spin and mods != null and is_instance_valid(mods): mods.rotation.y += dt * 0.9
	var o: Dictionary = model.out; var g: Node3D = model.gunG
	if recoil > 0:
		recoil = maxf(0, recoil - dt * 4.5)
		var r := recoil * recoil * float(o.get("recoil", 0.22))
		var gp := g.rotation.x
		g.position.z = float(o.get("pivotZ", model.base_gun_pos.z)) - r * cos(gp)
		g.position.y = float(o.get("gunY", model.base_gun_pos.y)) + r * sin(gp) * 0.3
	if model.has("drum"): (model.drum as Node3D).rotation.z += dt * (2 + spin_up * 30)   # a rotary gun's barrels
	if model.has("drumMesh"): _beat = maxf(0, _beat - dt * 5); (model.drumMesh as Node3D).scale = Vector3.ONE * (1 + 0.12 * _beat)
	if model.has("arm"): _arm = maxf(0, _arm - dt * 2.2); (model.arm as Node3D).rotation.x = (-1.3 * sin((1 - _arm) * PI) if _arm > 0 else 0.0) - 0.2
	if o.get("float"): g.position.y = float(o.get("gunY", 1.0)) + sin(KsU.combat().sim_t * 1.6 + x) * 0.12
	if model.mat:
		var want := (0.8 + 0.2 * sin(KsU.combat().sim_t * 6)) * (1.6 if over_t > 0 else 1.0) if possessed else flash_t * 1.5
		var m: ShaderMaterial = model.mat
		_charge = KsU.damp(_charge, want, 8, dt); _heat = KsU.damp(_heat, spin_up * 0.8 if st.get("spin") else 0.0, 4, dt)
		if _charge != _charge0 or m != _mat0: _charge0 = _charge; m.set_shader_parameter("charge", _charge)
		if _heat != _heat0 or m != _mat0: _heat0 = _heat; m.set_shader_parameter("heat", _heat)
		_mat0 = m
	if vow: vow_aura(dt)

## Vow of Hellfire: a foe this tower set alight passes the fire on to those beside it, a few at a time
const FIRE_N := 10   # newly lit in one go
var _fire_t := 0.0
func _spread_fire(dt: float) -> void:
	_fire_t -= dt
	if _fire_t > 0: return
	var S: Dictionary = fx.burnSpread; _fire_t = float(S.every)
	var C := KsU.combat(); var left := FIRE_N; var dps := float(st.dmg) * dmg_mul() * 0.12
	for e in C.near(x, z, range_() + 10.0):
		if left <= 0: return
		if KsU.f(e, &"burn_t") <= 0.0 or not is_same(KsU.g(e, &"burn_src"), self): continue
		for o in C.near(e.x, e.z, float(S.r)):
			if KsU.f(o, &"burn_t") > 0.0 or not KsU.alive(o): continue
			C.burn(o, dps, 2.0, self); left -= 1
			if KsU.spend(0.5):
				var ey: float = e.y + KsU.center(e); var oy: float = o.y + KsU.center(o)
				for q in 4:   # flames leap across
					var w := (q + 1) / 4.0
					KsU.fx(&"fire", [lerpf(e.x, o.x, w), lerpf(ey, oy, w) + sin(w * PI) * 0.8, lerpf(e.z, o.z, w), 2, 0.55 + 0.25 * w, 0.4 + 0.25 * w])
			if left <= 0: return

## drum pulse and the vow assassin (barracks war drums; V6.2 updateAuraPulse; the haste aura is Towers.update's pre-pass)
var pulse_t := 0.0; var assassin_t := 0.0; var aura_fx2 := 0.0
func update_aura_pulse(dt: float) -> void:
	var C := KsU.combat()
	if st.get("pulse") is Dictionary:
		var pu: Dictionary = st.pulse
		pulse_t -= dt * rate_mul()
		if pulse_t <= 0:
			pulse_t = float(pu.every); _beat = 1.0
			var r := float(pu.r) * (1.25 if possessed else 1.0)
			var d := float(pu.dmg) * dmg_mul() * (1 + tempo * 0.03)
			for e in C.near(x, z, r):
				C.damage(e, d, "blast", self); C.stun(e, float(pu.stun))
				if fx.get("pulseLightning") and randf() < 0.5: KsU.fx(&"lightning", [x, y + 4, z, e.x, e.y + KsU.center(e), e.z, [1.6, 2.6, 4.2], 0.08, 0.14])
			KsU.fx(&"ring", [x, y + 0.4, z, r, [1.6, 2.4, 4] if fx.get("pulseLightning") else [3, 1.6, 0.8], 0.45])
			KsU.sfx("drum", {"x": x, "z": z, "tower": self, "possessed": possessed})
	if fx.get("tempo"): tempo = maxf(0, tempo - float(fx.tempo.decay) * dt)
	if fx.get("assassin"):
		assassin_t -= dt
		if assassin_t <= 0:
			var t: Variant = C.find(x, z, range_() * 1.2, "strong", {"detect": true})
			if t != null:
				assassin_t = float(fx.assassin.every)
				var d := (float(st.units.get("dmg", 30)) if st.get("units") is Dictionary else 30.0) * float(fx.assassin.mult) * dmg_mul()
				KsU.fx(&"smoke", [t.x, t.y + 0.5, t.z, 6, 1.4, [0.08, 0.08, 0.1], 0.7, 0.8, 0.5])
				C.after(0.15, func():
					if not KsU.alive(t): return
					C.damage(t, d, "melee", self, {"shred": 2})
					var cy: float = t.y + KsU.center(t)
					KsU.fx(&"sparks", [t.x, cy, t.z, 20, 9, [3, 3, 3.5], 0.4, 0.09]); KsU.fx(&"ink_splat", [t.x, cy, t.z, 0, 1, 1.4])
					KsU.sfx("slashBig", {"x": t.x, "z": t.z}))
			else: assassin_t = 0.5

## a vowed tower's ambient element over its head (V6.2 vowAura), every 0.08 s
func vow_aura(dt: float) -> void:
	aura_fx2 -= dt
	if aura_fx2 > 0: return
	aura_fx2 = 0.08
	var F: Variant = KsU.node("FX")
	if F == null: return
	var g := glow_col(1); var hy := y + _top() + 1.5
	var rx := (randf() - 0.5) * 3.5; var rz := (randf() - 0.5) * 3.5
	match str(KsU.data().table("vows").get(vow, {}).get("aura", "")):
		"embers": F.add.add(x + rx, hy - 1 + randf() * 2, z + rz, (randf() - 0.5) * 0.6, 1.5 + randf() * 1.5, (randf() - 0.5) * 0.6, 1.4, 0.14, 0.04, [4, 1.4, 0.3], 0.9, [2, 0.3, 0.05], -0.2, 0.3)
		"sparks": if randf() < 0.5: F.spk.add(x + rx * 0.6, hy, z + rz * 0.6, (randf() - 0.5) * 4, 3, (randf() - 0.5) * 4, 0.4, 0.08, 0.03, [4, 2.6, 1.2], 1, null, 12, 0.5, 0.05)
		"smoke": F.alpha.add(x + rx * 0.5, hy + 0.5, z + rz * 0.5, 0, 0.8, 0, 2.2, 0.6, 2.2, [0.18, 0.17, 0.17], 0.35, null, -0.1, 0.4, 0, randf() * 6, 0.3)
		"lightning": if randf() < 0.25: F.lightning(x + rx * 0.5, hy + 1.5, z + rz * 0.5, x + rx, hy - 1.5, z + rz, [g[0] * 3, g[1] * 3, g[2] * 3], 0.05, 0.1, 4)
		"ghost": F.add.add(x + rx, hy - 1.5 + randf(), z + rz, 0, 0.8, 0, 1.6, 0.4, 0.1, [g[0] * 2, g[1] * 2, g[2] * 2], 0.6)
		"gold": F.add.add(x + rx, hy - 1 + randf() * 2, z + rz, 0, 0.5, 0, 1.4, 0.18, 0.05, [3, 2.4, 0.9], 0.8)
		"blood": F.add.add(x + rx * 0.7, hy, z + rz * 0.7, 0, -0.5, 0, 1.2, 0.18, 0.05, [3, 0.2, 0.15], 0.8, null, 1.5)
		"petals": F.petal.add(x + rx, hy + 1, z + rz, 0.5, -0.8, 0.2, 3, 0.16, 0.14, [1.0, 0.62, 0.72], 0.95, null, 0, 0, 0, randf() * 6, 2.5)
		"wind": F.alpha.add(x + rx, hy - 1, z + rz, (randf() - 0.5) * 6, 0.5, (randf() - 0.5) * 6, 0.8, 0.3, 1.0, [0.85, 0.92, 0.9], 0.25, null, 0, 1, 0, randf() * 6, 4)
		"steam": F.steam(x + rx * 0.4, hy + 1.5, z + rz * 0.4, 0.4)
		"ink": F.alpha.add(x + rx, hy, z + rz, 0, 0.3, 0, 1.6, 0.4, 1.2, [0.05, 0.05, 0.06], 0.5, null, 0, 0.5, 0, randf() * 6, 0.5)
		"ash": F.alpha.add(x + rx, hy + 1, z + rz, 0.3, -0.4, 0, 3, 0.1, 0.1, [0.7, 0.68, 0.66], 0.8, null, 0, 0, 0, randf() * 6, 1)
		"frost": F.add.add(x + rx, hy - 1 + randf() * 2, z + rz, 0, 0.3, 0, 1.4, 0.16, 0.04, [1.4, 2.2, 3.2], 0.8)
		"paper": F.petal.add(x + rx, hy + 1, z + rz, 0.3, -0.6, 0.1, 3, 0.2, 0.2, [1, 0.96, 0.9], 0.95, null, 0, 0, 0, randf() * 6, 2)
		"lanterns": F.add.add(x + rx, hy - 0.5 + randf(), z + rz, 0, 0.4, 0, 1.6, 0.25, 0.1, [3.2, 1.6, 0.5], 0.7)
		"poison": F.add.add(x + rx * 0.5, hy - 1, z + rz * 0.5, 0, 0.6, 0, 1.4, 0.3, 0.1, [0.8, 2.6, 0.4], 0.6)
		"water": F.add.add(x + rx, hy - 1.5, z + rz, 0, 0.5, 0, 1.2, 0.2, 0.05, [0.6, 2, 2.6], 0.6)
		"dust": F.alpha.add(x + rx, y + 0.3, z + rz, 0, 0.3, 0, 1.6, 0.4, 1.4, [0.5, 0.46, 0.4], 0.3, null, 0, 0.5, 0, randf() * 6, 0.5)
		"shards": F.add.add(x + rx, hy, z + rz, 0, 0.4, 0, 1.2, 0.14, 0.04, [3, 0.4, 0.6], 0.8)
		"void": F.add.add(x + rx, hy - 1 + randf() * 2, z + rz, -rx * 0.5, -0.2, -rz * 0.5, 1.2, 0.3, 0.04, [g[0] * 1.6, g[1] * 1.6, g[2] * 1.6], 0.8)

func destroy() -> void:
	KsU.call_sys("Villagers", &"on_tower_gone", [self])
	KsU.call_sys("Units", &"remove_tower", [self])
	for q in trap_list: if q.get("mesh") and is_instance_valid(q.mesh): q.mesh.queue_free()
	if model.size(): free_model(model)
	model = {}
