class_name KsWarm
extends Node
## Everything a battle will need, ready before it is needed, so no frame of the fight waits for a disk, a mesh build or a GPU
## read-back. Child of Game.
##   battle(mi)      behind the battle's load: the realm's foe kinds, shots, troops and pickups built at once
##   on its own      the menus' pictures and the sounds from boot on, then the models a tower / the castle / the next wave can turn into (Bus towerBuilt,
##                   towerUpgrade, castleUp, prep), read by Godot's loader threads; whatever is loaded is kept by its owner's cache
##   _draw_new()     draws one tiny copy of everything not yet seen, so its shaders are compiled then and not on the frame the first
##                   foe, shot or coin shows (a cold shader cache froze the first foe's frame for 1.8 s on an RTX 3060 Ti)
## Foe break-apart pieces warm themselves the same way (Frac, Bus prep).

const FoeIntro := preload("res://scripts/hud/foe_intro.gd")

## loader threads kept busy: the frame needs the other cores. Never all of them: a loader can wait for the main thread to take its
## mesh or picture, and a main thread that itself waits for a free loader then hangs for good (seen with 28 at once on 4 cores)
static var IN_FLIGHT := clampi(OS.get_processor_count() - 2, 1, 2)

var _q: Array = []          # [path, Callable(Resource)] waiting
var _busy: Array = []       # the ones being read
var _seen := {}
var _drawn := {}            # shader + vertex format + shadow already drawn once
var _shown: Array = []      # the tiny copies on screen now
var _shown_n := 0
var hold := false           # the loading screen is up and lets things in itself: the tiny copies and MSAA settings wait
var _msaa: Array = []       # MSAA settings still to be drawn once
var _draw_t := 0.0          # seconds until the next look for undrawn things
var _castle := {}           # the next castle stage's scenes, held until the castle gets there

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Bus.on("towerBuilt", func(t = null, _b = null, _c = null): tower(t))
	Bus.on("towerUpgrade", func(t = null, _b = null, _c = null): tower(t))
	Bus.on("castleUp", func(_a = null, _b = null, _c = null): castle())
	Bus.on("prep", func(_w = null, wd = null, _c = null): wave(wd); captain())
	if DisplayServer.get_name() != "headless" or OS.get_cmdline_user_args().has("--warm"):   # (nobody hears or sees a headless sim)
		_menus(); _sounds()

func want(path: String, then: Callable, first := false) -> void:
	if _seen.has(path): return
	_seen[path] = true
	if first: _q.push_front([path, then])
	else: _q.append([path, then])

func _process(dt: float) -> void:
	if _after_crew > 0 and not hold and _msaa.is_empty():
		_after_crew -= 1
		if _after_crew == 0 and Captain.rescue: Captain.rescue.tiny_over()
	if hold: pass
	elif _msaa.size():
		var ms: int = _msaa.pop_front()
		get_viewport().msaa_3d = ms if ms >= 0 else Perf.msaa_of(Perf.key())   # -1, the last one: back to the tier's own
		if Perf.key() in ["lite", "low"]: _hidden(ms >= 0)
	if hold: pass
	elif _shown.size():
		_shown_n -= 1
		if _shown_n <= 0:
			for n in _shown: if is_instance_valid(n): n.queue_free()
			_shown.clear()
	elif _draw_t > 0.0:
		_draw_t -= dt
		if _draw_t <= 0.0: _draw_new()
	var i := 0
	while i < _busy.size():
		var j: Array = _busy[i]
		var st := ResourceLoader.load_threaded_get_status(j[0])
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS: i += 1; continue
		_busy.remove_at(i)
		if st == ResourceLoader.THREAD_LOAD_LOADED: j[1].call(ResourceLoader.load_threaded_get(j[0]))
	while _busy.size() < IN_FLIGHT and _q.size():
		var j: Array = _q.pop_front()
		if ResourceLoader.exists(j[0]) and ResourceLoader.load_threaded_request(j[0]) == OK: _busy.append(j)

const DRAW_FROM := ["Captain", "Enemies", "Units", "Combat", "Loot", "Frac", "FX", "Ground", "Bosses"]
const DRAW_FRAMES := 4

func _draw_new() -> void:
	if DisplayServer.get_name() == "headless": return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var from: Array = [Enemies.root3d, Units.root3d]   # (both live under the battle scene, not under their autoload)
	for nm in DRAW_FROM: from.append(Nb.node(nm))
	if Castle.view and Castle.view.perim: from.append(Castle.view.perim.get_node_or_null("SpikeRing"))   # (its sections stay hidden until they are bought)
	for r: Variant in from:
		if not (r is Node): continue
		for mmi: MultiMeshInstance3D in r.find_children("*", "MultiMeshInstance3D", true, false):
			var src := mmi.multimesh
			if src == null or src.mesh == null or src.mesh.get_surface_count() == 0: continue
			var mat: Material = mmi.material_override if mmi.material_override else src.mesh.surface_get_material(0)
			var fmt: int = src.mesh.surface_get_format(0) if src.mesh is ArrayMesh else 0
			# (the Colossus's own shader on a common soldier's mesh, laid out alike: he may be raised in mid-wave, long before the next look here; the giants' on a common foe's)
			for mt: Material in ([mat, Units._mat_big] if mat == Units._mat else [mat, Bosses._part_mat(false)] if mat == Enemies._mat else [mat]):
				var sh: Variant = (mt as ShaderMaterial).shader.get_rid() if mt is ShaderMaterial and mt.shader else mt
				var key := [sh, fmt, mmi.cast_shadow, src.use_colors, src.use_custom_data]
				if not mmi.material_override and src.mesh.get_surface_count() > 1: var m2 := src.mesh.surface_get_material(1); key.append(m2.shader.get_rid() if m2 is ShaderMaterial and m2.shader else m2)   # (a cannon shell's fire)
				if _drawn.has(key): continue
				_drawn[key] = true
				var mm := MultiMesh.new()
				mm.transform_format = src.transform_format; mm.use_colors = src.use_colors; mm.use_custom_data = src.use_custom_data
				mm.mesh = src.mesh; mm.instance_count = 1
				mm.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.004), Vector3.ZERO))
				var c := MultiMeshInstance3D.new()
				c.multimesh = mm; c.material_override = mt if mmi.material_override or mt != mat else null; c.cast_shadow = mmi.cast_shadow; c.layers = mmi.layers
				c.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
				cam.add_child(c)
				c.position = Vector3(0, -0.4, -4.0)
				_shown.append(c)
	if not _drawn.has("relic"):   # the light round a relic (KsRelicCarry): not a MultiMesh, and first seen when a boss falls
		_drawn["relic"] = true
		var h := KsRelicCarry.halo([1.0, 0.8, 0.3]); h.scale = Vector3.ONE * 0.004; cam.add_child(h); h.position = Vector3(0, -0.4, -4.0); _shown.append(h)
	if not _drawn.has("heart"):   # a warden's heart and its shards: not MultiMeshes either, and first seen in mid-battle
		_drawn["heart"] = true; var sh: Array = HeartBoss._shards()
		for q in [[HeartBoss.geo(), HeartBoss.mat()], [sh[0], sh[1]], [sh[0], sh[2]]]:
			var m := MeshInstance3D.new(); m.mesh = q[0]; m.material_override = q[1]; m.scale = Vector3.ONE * 0.004; cam.add_child(m); m.position = Vector3(0, -0.4, -4.0); _shown.append(m)
	_shown_n = DRAW_FRAMES + _msaa.size()

## Auto quality moves the MSAA setting mid-battle, and every surface on screen then needs its shaders compiled again for it (17-30
## at once, on the frame it changes): draw one frame with each setting it may pick while the battle's first frames load
func _draw_msaa() -> void:
	if DisplayServer.get_name() == "headless": return
	_msaa = Perf.msaa_reach().slice(1)
	if _msaa.size(): _msaa.append(-1)

## what the lowest tiers leave out (the ink, the meadow, the birds) is drawn with each of those settings too, or a climb would stop to compile it
func _hidden(show: bool) -> void:
	KsBirds.show_all(get_tree(), show)
	if World.meadow: World.meadow.mmi.visible = show; World.meadow.mmi.multimesh.visible_instance_count = 1
	if is_instance_valid(FX.look._ink) and show: FX.look._ink_mat.set_shader_parameter("ink_k", 0.0); FX.look._ink.visible = true
	elif not show: FX.look.tier()

## a tower's shader and vertex layout, before the first one is raised; and the one it wears while he fires from inside it
func _draw_tower() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or DisplayServer.get_name() == "headless": return
	for inside in [false, true]:
		if not inside and not Towers.list.is_empty(): continue
		var m := Tower.load_model("yagura", null)
		if m.is_empty(): return
		if inside:
			m.mat.shader = Tower.INSIDE; m.mat.set_shader_parameter("clear_r", 0.0)
		var dr := KsDress.new(); dr.put("spire_fire", Vector3(0, 6, 0)); dr.node(m.group, "mods", m.mat)   # the same shader in a MultiMesh, and the live fire (TowerFire)
		TowerFire.smoke(m.group, [[0, 6, 0, 0.5, 0.8, 0.5, 1, "#4c505a"]])
		var h := Node3D.new(); h.add_child(m.root); h.scale = Vector3.ONE * 0.004
		cam.add_child(h); h.position = Vector3(0, -0.4, -4.0)
		_shown.append(h)

## the black sun's three shaders, once, while the vow that hurls it is being offered (they used to compile as the first sun fell, in the middle of a crowd)
var _sun := false
func _draw_sun() -> void:
	var cam := get_viewport().get_camera_3d()
	if _sun or cam == null or DisplayServer.get_name() == "headless": return
	_sun = true
	var g: Node3D = Towers.black_sun._build()
	g.reparent(cam, false); g.scale = Vector3.ONE * 0.004; g.position = Vector3(0, -0.4, -4.0)
	_shown.append(g); _shown_n = DRAW_FRAMES

## the shader of the slash his charged dash throws (CapSlash)
func _draw_slash() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or DisplayServer.get_name() == "headless": return
	var S: Node3D = CapArms.Slash.new(); cam.add_child(S); _shown.append(S)
	var L := CapBlade.new(); cam.add_child(L); _shown.append(L)   # and the line his blade leaves
	var J := HamJets.new(); cam.add_child(J); _shown.append(J)   # the Great Warhammer's engines
	var St := StormBolts.new(); cam.add_child(St); _shown.append(St)   # the storm axes' lightning and their cloud
	var sp := cam.global_transform * Vector3(0, -0.4, -4.0); St.strike(sp, sp + Vector3.UP * 0.01, 0.0005, 9.0); St.update(0.016)
	var Sc := CapStorm.cloud_node(); cam.add_child(Sc); _shown.append(Sc); Sc.scale = Vector3.ONE * 0.0001; Sc.global_position = sp; Sc.visible = true
	var W := cam.global_transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.004), Vector3(0, -0.4, -4.0))
	J.power = 1.0
	for i in 2: J.update(W, 1.0, i / 60.0, 1.0 / 60.0, cam.global_position)
	J.top_level = false; J.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.004), Vector3(0, -0.4, -4.0))   # (it goes along with the camera, or it is out of sight before it is drawn)

## the sculpted weapons' shader (ks_dragon.gdshader), as soon as such a weapon is his or the next form of its line
func _draw_dragon(ps: PackedScene) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or DisplayServer.get_name() == "headless": return
	var g: Node3D = ps.instantiate(); cam.add_child(g); g.scale = Vector3.ONE * 0.004; g.position = Vector3(0, -0.4, -4.0)
	_shown.append(g); _shown_n = DRAW_FRAMES

## a boss that comes this wave
func _draw_boss(id: String) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or DisplayServer.get_name() == "headless": return
	var n: Node3D = Bosses.tiny(id)
	if n: cam.add_child(n); n.scale = Vector3.ONE * 0.004; n.position = Vector3(0, -0.4, -4.0); _shown.append(n); _shown_n = DRAW_FRAMES

## the storm of a titan's entrance (TitanFilm), drawn with no strength
func _draw_storm() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or DisplayServer.get_name() == "headless": return
	var q := QuadMesh.new(); q.size = Vector2(2, 2); var m := ShaderMaterial.new(); m.shader = FoeIntro.Film.DREAD; m.render_priority = -99; m.set_shader_parameter("k", 0.0)
	var n := MeshInstance3D.new(); n.mesh = q; n.material_override = m; n.extra_cull_margin = 16384.0; cam.add_child(n); _shown.append(n)
	if World.wx: World.wx.warm()   # rain, snow or ash, before the first front
	if World.fell: var s := MeshInstance3D.new(); s.mesh = KsFell._stump_mesh(); s.material_override = World.flora_mat; cam.add_child(s); s.scale = Vector3.ONE * 0.004; s.position = Vector3(0, -0.4, -4.0); _shown.append(s)   # a tree by itself: the first one felled

## the fireworks over a won realm (KsTriumph), before its last wave: a shell with its stars burnt out
func _draw_fest() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _drawn.has("fest") or DisplayServer.get_name() == "headless": return
	_drawn["fest"] = true
	var n := KsHanabi.shell_node(); n.set_instance_shader_parameter("shell", Vector4(4.7, 0.01, 1.0, 0.0)); n.visible = true; cam.add_child(n); n.position = Vector3(0, -0.4, -4.0); _shown.append(n); _shown_n = DRAW_FRAMES

## the villagers who fetch him when he falls (CapRescue): their stage is built behind the load and drawn once, so his fall is no long frame
func _draw_crew() -> void:
	if DisplayServer.get_name() == "headless" or Captain.rig == null: return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	if Captain.rescue == null: Captain.rescue = CapRescue.new(Captain); Captain.add_child(Captain.rescue)
	Captain.rescue.ready_crew(); Captain.rescue.show_tiny(cam)
	_after_crew = DRAW_FRAMES

var _after_crew := 0

## nothing left on screen that is only there to have its shaders compiled
func drawn() -> bool: return _msaa.is_empty() and _shown.is_empty() and _after_crew == 0

func idle() -> bool: return _q.is_empty() and _busy.is_empty()

## An icon is read from disk the first time it shows: a menu's worth made its first opening a long frame. (Its letters: KsGlyphs)
func _menus() -> void:
	for d: String in ["res://assets/ui/icons/", "res://assets/ui/keys/"]:
		for f in ResourceLoader.list_directory(d):
			if f.ends_with(".svg"): want(d + f, func(t): Kit.keep(d, f.get_basename(), t))

func _sounds() -> void:
	for d: String in ["res://assets/sfx/", "res://assets/sfx/world/", "res://assets/sfx/weapons/", "res://assets/sfx/loops/", "res://assets/sfx/crowd/", "res://assets/sfx/koto/", "res://assets/music/stings/"]:
		for f in ResourceLoader.list_directory(d):
			if f.ends_with(".ogg") or f.ends_with(".wav"):
				var p: String = d + f
				want(p, func(s): KsAu.put_stream(p, s))

func model(cat: String, id: String, then := Callable()) -> void:
	var p := KsU.mpath("res://assets/models/%s/%s.glb" % [cat, id])
	want(p, func(ps):
		KsData.put_model(p, ps)
		KsData.model_meta(cat, id)
		if cat == "weapons": _draw_dragon(ps)
		if then.is_valid(): then.call(), true)

## what this tower can become next: its next forms, or its vows
func tower(t: Variant) -> void:
	if not (t is Object) or not t.has_method("def"): return
	var d: Variant = t.def()
	if not (d is Dictionary): return
	if t.st.get("units") is Dictionary and int(t.level) >= 3: _auto(str(t.form), 2 if int(t.level) == 3 else 3)
	if int(t.level) < 3: for id in d.get("next", []): _form(str(id))
	elif int(t.level) == 3:
		for id in d.get("vows", []):
			model("vows", str(id))
			var V: Variant = KsData.entry("vows", str(id))
			var X: Variant = V.get("fx") if V is Dictionary else null
			if X is Dictionary and (X.has("blackSun") or X.has("unitSun")): _draw_sun()

func _form(id: String) -> void:
	model("towers", id)
	var d: Variant = KsData.entry("towers", id)
	var hd: Dictionary = KsData.model_meta("towers", id).get("hd", {})
	if hd.has("body"): model("towers", Tower.body_file(str(hd.body)))
	model("towers", "dress", func(): KsDress.part("blade"))
	var u: Variant = d.get("st", {}).get("units") if d is Dictionary else null
	if u is Dictionary and u.get("type") is String: _troop(u.type)
	if u is Dictionary: _auto(id, 1 if d.has("vows") else 0)

## the automaton that leads a squad of this form (Units.cap_type_of) at a grade: a new one at each evolution, vow and at full strength
func _auto(form: String, g: int) -> void: _troop("acap_" + str(Units.form_arms.get(form, "spear")) + ("@%d" % g if g < 3 else ""))

func _troop(k: String) -> void:
	model("units", k, func(): if Units._kind(k): Units.ty(k))

## the look the castle rises to with its next relic
func castle() -> void:
	var c := Nb.node("Castle")
	if c == null or not c.has_method("stage"): return
	var s: int = c.stage() + 1
	for p in _castle.keys(): _castle.erase(p); _seen.erase(p)
	var fs: Array = ["stage_%d" % s, "works_%d" % s, "gold_%d" % s, "banners"]
	# and its next cannon, the next wall of this ring and this wall on the next ring (CastleView.build, build_perim)
	fs.append("gun_epic" if c.level >= 3 else "gun_farm_%d" % (c.level + 1))
	var pm: String = c.view.perim_scene_key if c.get("view") else ""
	if pm != "": var q := pm.split("_"); fs.append("perim_%s_%d" % [q[0], int(q[1]) + 1]); fs.append("perim_%d_%s" % [int(q[0]) + 1, q[1]])
	for f: String in fs:
		var p := "res://assets/castle/" + f + ".scn"
		want(p, func(ps): _castle[p] = ps, true)

## the armour look, first-person arms and katana he may grow into mid-battle (a look takes 0.1 s to read), and the arms he aims with now
func captain() -> void:
	if Captain._look_key == "": return
	var T := CapRig.look_tiers(Captain._look_key); var t := T[0]
	for q in T: model("looks", "t%d" % q)   # (the title leaves him out: Captain.stay_home)
	model("weapons", str(Captain.arms.weapon_id()))
	model("fpv", CapFPV.arms_for(t))
	for q in T: if q < 12: model("looks", "t%d" % (q + 1))
	if t < 12: model("fpv", CapFPV.arms_for(t + 1))
	if Captain.arms.blade_tier < 12: model("weapons", "w%d" % (1 if Captain.arms.blade_tier < 1 else maxi(3, Captain.arms.blade_tier + 1)))
	if Captain.gunfx and Perf.tier != "lite": Captain.gunfx.brass_ready()   # the miniguns' empty cases
	var k: String = Captain.arms.main   # the next form of the line he carries
	var n: int = Captain.arms.stage_idx(k) + 1
	if Captain.arms.paths().has(k) and n < Captain.arms.paths()[k].stages.size():
		model("weapons", ("evo%d" % n if k == "blade" else k + str(n)) if Captain.arms.is_melee(k) else "r_%s_%d" % [k, n])
	for o: String in Arms.ORDER: if Arms.has(o): _arm(o)   # every line he owns: he may take up any of them in mid-battle (Dragon Launchers: 125 ms)
	want(KsU.mpath("res://assets/models/fpv/thr_%s.glb" % str(Arms.S().thr)), func(ps): _arms.append(ps))

## a line's weapon as it is now: on his body, in his hands, and its moving parts
var _arms := []   # those scenes, kept
func _arm(k: String) -> void:
	var A: CapArms = Captain.arms
	model("weapons", A.weapon_id(k))
	if A.is_melee(k): return
	var f := CapFPV.key_for(k, A.stage_idx(k))
	for p in ["fpv/w_" + f, "tpa/" + f]: want(KsU.mpath("res://assets/models/%s.glb" % p), func(ps): _arms.append(ps))

## the next wave's foes and engines, at the start of the break before it
func wave(wd: Variant) -> void:
	for f in Arms.FIND:   # and the weapon that rises once that wave is held
		if not Arms.has(f.id) and (int(f.realm) < Battle.map_idx or (int(f.realm) == Battle.map_idx and int(f.wave) <= Battle.wave + 1)):
			var src := FoeIntro.find_src(f.id); model(src[0], src[1]); break
	if not (wd is Dictionary): return
	var ids := {}
	for k in ["groups", "titans", "brutes", "dread_join"]:
		if wd.get(k) is Array: for g in wd[k]: if g is Dictionary: ids[str(g.get("id", ""))] = true
	for k in ["heart", "warlord", "dread"]:
		if wd.get(k) is Dictionary: ids[str(wd[k].get("id", ""))] = true
	for id: String in ids: if Enemies.defs.has(id): model("enemies", id, func(): Enemies._kind(id))
	var big := {}
	if wd.get("boss") is String: big[wd.boss] = true
	if wd.get("giants") is Array: for g in wd.giants: if g is Dictionary: big[str(g.get("id", "kagebo"))] = true
	for id: String in big: model("bosses", id, func(): _draw_boss(id))
	for id: String in big: _shot(id)
	_draw_t = 1.5
	if Battle.wave + 1 >= Battle.waves_total() and not Battle.attract: _draw_fest()

## what a boss throws (scripts/bosses/boss_shots.gd)
func _shot(id: String) -> void:
	var F: Variant = {"kind": "breaker"} if id == "kunikuzushi" else Bosses.Shots.FAR.get(id)
	if F == null: return
	model("bosses" if F.kind == "boulder" else "boss_shots", "ozaru" if F.kind == "boulder" else F.kind, func(): Bosses.Shots.mesh_of(F.kind))

## behind the battle's load (Game.start_battle)
func battle(mi: int) -> void:
	var ids: Dictionary = Waves.foe_allowed(mi, Waves.waves_of(mi)).duplicate()
	for id in ids.keys():
		var sp: Variant = Enemies.def_of(id).get("split")
		if sp is Array: for s in sp: ids[str(s[0])] = true
	for id in ids: Enemies._kind(str(id))
	for k in Combat._mm: Combat._mesh_for(k)
	Nb.do("Loot", "warm")
	HeartBoss.geo(); HeartBoss.mat()
	if ids.size() and DisplayServer.get_name() != "headless": UI.preview.get_tex("enemies", str(ids.keys()[0]), func(_t): pass)   # the cards' picture room has a view of its own: its shaders too, not at the first new foe
	for f in ["heisha", "onmyo", "yagura"]: _form(f)
	for t in Towers.list: tower(t)
	castle()
	captain()
	wave(Battle.next_wave)
	Frac.want(Battle.next_wave)
	if Frac.K.is_empty() and ids.size(): Frac.ready_now(str(ids.keys()[0]))   # one kind at once: its shader joins the first _draw_new
	# at once, while the screen is still changing; a new realm's look can need new variants
	_draw_t = 0.0; _drawn.clear()
	for n in _shown: if is_instance_valid(n): n.queue_free()
	_shown.clear()
	_draw_msaa(); _draw_new(); _draw_tower(); _draw_slash(); _draw_storm(); _draw_crew()
