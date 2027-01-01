extends Node
## Autoload `Battle` (V6.2 section 19, game.js 23709-24297): one map's session. Prep window and intermissions (call the next
## wave early for a bonus, auto-skip), spawners for every group / boss / warlord / brute / giant / titan / heart warden / dread
## of a wave, the anti-stall frenzy, wave cleared -> build rights, castle growth, the siege director, mending; victory, endless
## freeplay, defeat, hearts, campaign XP, and the autosave snapshot (SAVE.run shape v4). Steps itself (with Waves.siege and
## Enemies) at the physics rate while a battle is on; tests set `manual = true` and call step(dt).
## Neighbours not ported yet are optional (Castle -> CastleStub, Towers, Loot, Captain, Save, Meta, Hud...): see FoeMath.sys.

@warning_ignore("shadowed_global_identifier") const FoeMath := preload("res://scripts/enemies/foe_math.gd")

const PREP_T := 20.0
const PREP_BOSS_T := 35.0
const PREP_FREE_T := 15.0
const PREP_MAX := 120.0
const AUTO_T := 5.0
const AUTO_BOSS_T := 5.0
const FIRST_PREP_T := 6.0
const CAP_HEARTS := 3
const SPAWN_HIDE := 45.0
const APPROACH_LEN := 115.0
const PATH_HW := 2.6

var active := false
var _own_sim := false            # Castle.sim_p was set by start (so a real battle takes it off again)
var sim_castle: Variant = null   # Game.simulate's castle profile for the next start (V6.2 Battle.simCastle)
var attract := false            # the title screen's battle / bots (no siege director, no saves)
var manual := false             # tests drive step(dt) themselves
var dev := false
var auto_wave := false          # SAVE.settings.autoWave (Save overrides when present)
var map_idx := 0
var harvest := 0                 # batch 47 Harvest Moon card: twice the gold up to this wave (Castle cards)
var map: Dictionary = {}
var wave := 0
var free := false
var state := "idle"             # idle | prep | wave | between | breach | victory | defeat
var spawners: Array = []
var gate := 100.0
var gate_max := 100.0
var between_t := 0.0
var between_max := 0.0
var bonus_t := 0.0
var bonus_max := 1.0
var wave_data: Dictionary = {}
var next_wave: Dictionary = {}
var wave_time := 0.0
var wave_start_t := 0.0
var total_time := 0.0
var leak_flash := 0.0
var stats: Dictionary = {}
var harm := {}   # who hurt the castle and who hurt the captain lately: {"castle": {foe id: damage}, "captain": {...}}, for the defeat screen
var harm_names := {}   # foe id: his name
var hearts := CAP_HEARTS
var hearts_out := false
var sword_start := true
var prep_started := false
var started_first := false
var hold_first := false       # First Steps (Hud.guide): the first wave waits for the player to sound the drum
var unlock_idx := 0
var rights := 0
var plot_tier := 1
var relic_due := 0
var _save: Variant = null   # the save this battle belongs to (keep_break)
var nth := 0                # which battle since the game was opened: what was started in one (a timer) must not end the next
var asc_due := 0
var begun := 0                  # the last wave begun: a wave taken up again from its start has had its early call
var up_frac := 0.0
var od_left := 1
var charms := {}                # charms from giants' chests, this battle only (V6.2 Battle.charms: Castle.charm reads them)
var rank0 := 0                 # the commander rank and the new charms since the battle began, for the result screens
var new_charms: Array = []
var won_at := 0
var wave_hp := 0.0
var gold_k := 1.0
var batter_k := 1.0
var global_detect := false
var paths: Array = []           # stub paths (until World.paths exists)
var gate_routes: Array = []
var _stub_castle := CastleStub.new()
var _why: Variant = null

func castle() -> Object:
	var c := FoeMath.sys("Castle")
	if c and c.has_method("batter") and c.has_method("outer_r"):
		return c
	return _stub_castle

func is_prep() -> bool:
	return state == "prep" or state == "between"

func waves_total() -> int:
	return int(map.get("waves", 0))

## how many waves the day is long (World.day): the sun goes down with the last of them, in a short Trial or Boss Run too
func day_waves() -> int:
	var R: Variant = KsNet.rival
	if R and R.on: return KsTrial.WAVES if R is KsTrial else R.ORDER.size() if "ORDER" in R else 24
	return waves_total()

func _settings() -> Dictionary:
	var sv := FoeMath.sys("Save")
	if sv and sv.get("data") is Dictionary and sv.data.get("settings") is Dictionary:
		return sv.data.settings
	return {"autoWave": auto_wave}

func _sys_call(name: String, method: String, args: Array = []) -> Variant:
	var s := FoeMath.sys(name)
	if s and s.has_method(method): return s.callv(method, args)
	return null

# ------------------------------------------------------------------------------------------------- start / cleanup
func start(mi: int, resume: Variant = null, title := false) -> void:   # title: the battle behind the menus, without the captain
	cleanup()
	map_idx = mi
	map = Waves.MAPS[mi]
	Enemies.set_menace(mi, 1)
	var world := FoeMath.sys("World")
	if world and world.has_method("build"): world.build(mi)
	_build_paths()
	Enemies.clear()
	for s in ["Combat", "FX", "Units"]: _sys_call(s, "clear")
	wave = 0; begun = 0; harvest = 0; free = false; hold_first = false; spawners = []; state = "prep"; between_t = 0.0; between_max = 0.0; next_wave = {}; wave_data = {}
	Waves.dread.reset()
	prep_started = false; bonus_t = 0.0; bonus_max = 1.0
	stats = {"kills": 0, "earn": 0, "leaks": 0, "dmg": 0, "bossKills": 0, "time": 0.0, "possessTime": 0, "overdrives": 0, "upgrades": 0, "cxp": 0, "wavesCleared": 0, "gold": 0, "relics": 0, "gear": 0, "batter": 0.0, "falls": 0, "low": 1.0}
	harm = {"castle": {}, "captain": {}}; harm_names = {}
	started_first = false; won_at = 0
	hearts = CAP_HEARTS; hearts_out = false
	active = true; nth += 1
	_save = FoeMath.sys("Save").data if FoeMath.sys("Save") else null
	plot_tier = 1; charms = {}
	var c := castle()
	# V6.2 batch 3: the castle is the player's; bots, sims and the title screen borrow a stand-in (sim_castle, else the castle a
	# player would have on reaching this realm, or the player's own when it is bigger)
	if "sim_p" in c:
		# (a stand-in a caller already set on Castle.sim_p is kept: castle previews and tests; Game clears it for the title)
		if attract and sim_castle is Dictionary: c.sim_p = sim_castle; _own_sim = true
		elif attract and c.sim_p == null and c.has_method("expected_castle"):
			_own_sim = true
			var sc: Dictionary = c.expected_castle(mi, true)
			var sv := FoeMath.sys("Save")
			var own: Variant = sv.data.get("castle") if sv and sv.get("data") is Dictionary else null
			c.sim_p = own.duplicate(true) if own is Dictionary and own.get("relics", []).size() > sc.get("relics", []).size() else sc
		elif not attract and _own_sim: c.sim_p = null; _own_sim = false
	if c.has_method("reset"): c.reset()
	batter_k = c.batter_k if c.get("batter_k") != null else 1.0
	gate_max = c.max_hp()
	gate = gate_max
	var G0 := FoeMath.sys("Game")
	sword_start = not attract and not (G0 != null and G0.get("bot") != null and G0.bot.on)   # V6.2: not for the Bot either
	# V6.2: real battles start with every plot shut (build rights open them, sync_plots); bots and the title open ring 1
	for pl in _plots():
		pl.tower = null; pl.open = false if sword_start else int(pl.get("lvl", 1)) <= 1
	unlock_idx = 0; rights = 0; relic_due = 0; asc_due = 0; up_frac = 0.0
	for s in ["Loot", "Villagers", "Guards"]: _sys_call(s, "reset")
	_sys_call("Captain", "stay_home" if title else "spawn")
	Waves.siege.reset(1.2)
	if _swarm(): _swarm().k = 1.0
	if resume is Dictionary: restore(resume)
	od_left = od_charges(maxi(1, wave))
	next_wave = Waves.make(map_idx, wave + 1)
	Bus.emit("battleStart", self)

func cleanup() -> void:
	for s in ["Towers", "Combat", "Units", "FX", "Loot", "Villagers"]: _sys_call(s, "clear")
	Enemies.clear()
	_sys_call("Captain", "despawn")
	active = false

static func od_charges(w: int) -> int:
	return clampi(int(w / 5), 1, 5)

# ------------------------------------------------------------------------------------------------- paths
## Foe routes: World.paths / World.gate_routes once World is ported; else built from Nav.routes; else straight stub routes
## (a march in from APPROACH_LEN m beyond each camp, then straight to the castle wall).
func _build_paths() -> void:
	paths = []; gate_routes = []
	var world := FoeMath.sys("World")
	if world and world.get("paths") is Array and world.paths.size():
		paths = world.paths; gate_routes = world.gate_routes
		return
	var spawns: Array = map.spawns
	var g_of := {}
	for gi in map.gates.size():
		for si in map.gates[gi].spawns: g_of[int(si)] = gi
	var nav := FoeMath.sys("Nav")
	var routes: Array = []
	if nav and nav.get("routes") is Array and nav.routes.size():
		routes = nav.routes
	else:
		for si in spawns.size():
			var sp := Vector2(spawns[si][0], spawns[si][1])
			var dir := sp.normalized()
			var pts := PackedVector2Array()
			var ext := 0
			for k in range(int(APPROACH_LEN / 8.0), 0, -1):
				pts.append(sp + dir * (k * 8.0)); ext += 1
			pts.append(sp)
			pts.append(sp * 0.5)
			pts.append(dir * CastleStub.R_WALL)
			routes.append({"si": si, "pts": pts, "ext_n": ext})
	for ri in routes.size():
		var r: Dictionary = routes[ri]
		var p := GamePath.new(r.pts, ri)
		p.spawn = int(r.si)
		var sp: Array = spawns[p.spawn]
		p.ext_s = p.nearest(sp[0], sp[1]).s if int(r.get("ext_n", 0)) > 0 else 0.0
		p.ground = true
		p.gi = g_of.get(p.spawn, 0)
		paths.append(p)
	gate_routes = []
	for gi in map.gates.size(): gate_routes.append([])
	for p in paths: gate_routes[p.gi].append(p.idx)
	for gi in gate_routes.size():
		if gate_routes[gi].is_empty(): gate_routes[gi].append(0)

func path_for(gi: int) -> GamePath:
	var ids: Array = gate_routes[gi % gate_routes.size()] if gate_routes.size() else [0]
	return paths[int(ids[randi() % ids.size()]) % paths.size()]

# ------------------------------------------------------------------------------------------------- the step
func _physics_process(dt: float) -> void:
	if manual or not active:
		return
	step(dt)

## One fixed simulation step of the battle: spawners and state, the siege director, the foes.
func step(dt: float) -> void:
	update(dt)
	if not KsNet.mirror(): Waves.siege.update(dt)
	var G := FoeMath.sys("Game"); var R: Variant = G.get("gold_ram") if G else null; var Sw: Variant = G.get("swarm") if G else null
	if Sw != null: Sw.pre()
	Enemies.update(dt)
	if active and Sw != null: Sw.step(dt)
	if active and R != null: R.step(dt)

func update(dt: float) -> void:
	if not active:
		return
	if KsNet.mirror(): KsNet.co.mirror_step(dt); return
	if KsNet.rival: KsNet.rival.step(dt)
	total_time += dt
	stats.time += dt
	if leak_flash > 0.0: leak_flash = maxf(0.0, leak_flash - dt)
	var meta := FoeMath.sys("Meta")
	global_detect = meta.detect_all() if meta and meta.has_method("detect_all") else false
	# spawners: every foe picks one of its sector's camps and one of that camp's routes
	if spawners.size():
		for sp in spawners:
			if sp.left <= 0: continue
			sp.t -= dt
			while sp.t <= 0.0 and sp.left > 0:
				var path := path_for(int(sp.gate))
				var opts := {"hp_mul": sp.hp_mul, "spd_mul": sp.spd_mul, "lk": sp.get("lk", 1.0)}
				if sp.get("warlord"): opts.warlord = true; opts.relic = sp.get("relic", false); opts.scale = 1.4
				if sp.get("brute"):
					opts.brute = true; opts.scale = sp.scale
					if sp.get("titan"): opts.titan = true
					if sp.get("dread"): opts.dread = true
				if sp.get("lead"): opts.scale = sp.scale
				if sp.get("boss") and sp.get("scale"): opts.scale = sp.scale
				if sp.get("heart"): opts.warlord = true; opts.relic = false; opts.scale = sp.scale; opts.heart = sp.heart
				var back := 1e9
				if sp.get("dread"): back = Waves.DREAD.back
				elif sp.get("boss") or sp.get("warlord") or sp.get("brute") or sp.get("heart"): back = 70.0
				elif sp.get("charge"): back = 50.0
				elif sword_start and sp.wave <= 2: back = SPAWN_HIDE
				var s0 := maxf(0.0, path.ext_s - back)
				var lane := 0.0 if (sp.get("boss") or sp.get("warlord") or sp.get("heart")) else (randf() * 2.0 - 1.0) * PATH_HW
				var e := Enemies.spawn(sp.id, path, s0, lane, opts)
				if e:
					e.wave_idx = sp.wave
					if sp.get("charge"): e.rush = true
					if sp.get("lead"): e.lead = true; e.hunt_r = 0.0; e.sg = 7; e.dmg_taken_mul = sp.tough
					if sp.get("swarm"): e.swarm = true; e.sg = 7   # (the siege director does not count it)
					if sp.get("boss"): e.relic = false
					if sp.get("warlord"): Bus.emit("warlordSpawn", e)
					if sp.get("heart"): _sys_call("HeartBoss", "init", [e, sp.heart])
				sp.left -= 1
				sp.t += sp.gap
		spawners = spawners.filter(func(s): return s.left > 0)
	check_unlocks()
	if state == "wave":
		if gate_max > 0.0 and gate < stats.low * gate_max: stats.low = gate / gate_max
		_sys_call("Spill", "update", [dt])
		wave_time += dt
		if spawners.is_empty() and wave_time > 110.0:
			for e in Enemies.list: e.frenzy = true
		var fr := get_node_or_null("/root/Frac")
		if spawners.is_empty() and Enemies.none_left() and Enemies._spill_q.is_empty() and not (fr and fr.owed > 0):   # batch 47: a fallen giant may still spill its horde
			wave_cleared()
	elif dev and (state == "between" or state == "prep"):
		between_t = maxf(between_t, 3.0); bonus_t = 0.0
	elif state == "between" or (state == "prep" and prep_armed()):
		between_t -= dt; bonus_t = maxf(0.0, bonus_t - dt)
		if between_t <= 0.0:
			if _settings().get("autoWave", false) and not attract and state == "between": call_wave()
			else: start_wave()

func _has_tower() -> bool:
	var t := FoeMath.sys("Towers")
	if t == null or not (t.get("list") is Array): return false
	return t.list.any(func(x): return x.get("form"))

func prep_armed() -> bool:
	if attract: return false
	if hold_first or (not sword_start and not _has_tower()): return false
	if not prep_started:
		prep_started = true
		open_intermission(1)
		if sword_start:
			between_t = FIRST_PREP_T; between_max = FIRST_PREP_T; bonus_t = FIRST_PREP_T; bonus_max = FIRST_PREP_T
	return true

# ------------------------------------------------------------------------------------------------- build rights
func check_unlocks() -> void:
	if not sword_start: return
	var uk: Array = KsData.table("unlock_kills")
	if unlock_idx < 1 and stats.get("earn", 0) >= uk[0]:
		unlock_idx = 1; grant_rights(1)

func _plots() -> Array:
	var w := FoeMath.sys("World")
	return w.plots if w and w.get("plots") is Array else map.get("plots", [])

func earned_total() -> int:
	var n := rights
	var t := FoeMath.sys("Towers")
	if t and t.get("list") is Array:
		n += t.list.filter(func(x): return x.get("form")).size()
	return n

func grant_rights(n: int) -> int:
	n = mini(n, _plots().size() - earned_total())
	if n <= 0: return 0
	rights += n
	sync_plots()
	Bus.emit("plotOpen", null, false)
	Bus.emit("plotEarned", null, earned_total())
	return n

## Spend one build right (Towers calls this when a tower is raised on an earned plot). False when none is left.
func use_right() -> bool:
	if KsNet.co and KsNet.co.in_it: return true
	if not sword_start: return true
	if rights <= 0: return false
	rights -= 1
	sync_plots()
	return true

## V6.2 syncPlots: in a real battle, while you hold a build right every empty plot is open; with none, only built ones
func sync_plots() -> void:
	if not sword_start: return
	var any := rights > 0
	for pl in _plots(): pl.open = pl.tower != null or any

## V6.2 raisePlotTier (batch 3/6/37): every warlord or great engine broken raises the ring; bots and the title open its plots
## (real battles earn one tower per wave instead)
func raise_plot_tier() -> void:
	plot_tier += 1
	if sword_start: return
	var n := 0
	for pl in _plots():
		if not pl.open and int(pl.get("lvl", 1)) <= plot_tier:
			pl.open = true; n += 1; Bus.emit("plotOpen", pl, true)
	if n: Bus.emit("plotsOpen", n)

func next_unlock_kills() -> int:
	return int(KsData.table("unlock_kills")[0]) if sword_start and unlock_idx < 1 else 0

# ------------------------------------------------------------------------------------------------- waves
func open_intermission(w: int) -> void:
	var nw: Dictionary = next_wave if next_wave.get("w") == w else {}
	var bossy := nw.get("boss") != null or nw.get("warlord") != null
	var win := PREP_BOSS_T if bossy else PREP_T
	bonus_t = win; bonus_max = win
	var auto: bool = _settings().get("autoWave", false)
	between_t = (PREP_FREE_T if free else win) if attract else ((AUTO_BOSS_T if bossy else AUTO_T) if auto else PREP_MAX)
	between_max = between_t

func set_auto(on: bool) -> void:
	_settings().autoWave = on
	_persist()
	auto_wave = on
	if state == "between" and not attract:
		var bossy := next_wave.get("boss") != null or next_wave.get("warlord") != null
		var t := AUTO_BOSS_T if bossy else AUTO_T
		if on:
			between_t = minf(between_t, t); between_max = minf(between_max, maxf(t, between_t))
		else:
			between_t = PREP_MAX; between_max = PREP_MAX
	_sys_call("Hud", "tell", ["Auto-skip on · the next wave comes %d seconds after the last one falls · [key]J[/key] turns it off" % roundi(AUTO_T) if on \
		else "Auto-skip off · up to %d minutes between waves · [key]J[/key] turns it on" % roundi(PREP_MAX / 60.0)])

## An overdrive in a tower costs one of the wave's overcharges (V6.2 batch 37b); false when none is left.
func take_overcharge() -> bool:
	if not sword_start or attract: return true
	if od_left <= 0:
		_sys_call("Hud", "tell", ["No overdrive left this wave · %d next wave" % od_charges(wave + 1)])
		return false
	od_left -= 1
	return true

## the gold a call right now would pay (0 = nothing left to win)
func early_gold() -> int:
	return roundi(bonus_t * (1.0 + wave * 0.15) * Waves.realm_gold(map_idx)) if state == "between" and bonus_t > 3.0 else 0

## The player presses Begin / Ready. Calling early pays tower XP and a little gold for the seconds left.
func call_wave() -> bool:
	if KsNet.rival and KsNet.rival.on and not (KsNet.rival is KsTrial and state == "between" and KsNet.rival.n < KsTrial.WAVES): return false   # (its waves come by the clock)
	if KsNet.co and KsNet.co.ask("drum", []): return true
	if state == "prep":
		if not sword_start and not _has_tower(): return false
		start_wave(); return true
	if state == "between":
		var left := maxf(0.0, bonus_t)
		if left > 3.0:
			var k := left / maxf(1.0, bonus_max if bonus_max else PREP_T)
			var bonus := roundi((30 + wave * 12) * k)
			var t := FoeMath.sys("Towers")
			if t and t.get("list") is Array:
				for tw in t.list:
					if tw.get("form"):
						tw.xp += bonus
						if tw.has_method("add_kills"): tw.add_kills(k * (0.5 + wave * 0.03))
						if tw.has_method("check_stars"): tw.check_stars()
			var g := early_gold()
			_sys_call("Loot", "add_gold", [g, 0, 0, true])
			Bus.emit("earlyCall", bonus, g)
		start_wave(); return true
	return false

func start_wave() -> void:
	if state == "victory" or state == "defeat": return
	wave += 1; begun = maxi(begun, wave)
	od_left = od_charges(wave)
	Enemies.set_menace(map_idx, wave)
	var W := waves_total()
	if wave > W: free = true
	var wd: Dictionary = next_wave if next_wave.get("w") == wave else Waves.make(map_idx, wave)
	# lean hordes switched during the break: compose again with the current setting
	if wd.groups.size() and wd.groups.any(func(g): return g.get("lk", 1.0) < 1.0) != (Waves.lean_k() < 1.0):
		wd = Waves.make(map_idx, wave)
	next_wave = {}
	wave_data = wd
	Waves.siege.start_wave(wd)
	wave_hp = 0.0
	for g in wd.groups:
		wave_hp += g.count * Waves.total_hp(g.id) * wd.hp_mul * g.get("hp_k", 1.0)
		spawners.append({"id": g.id, "left": g.count, "gap": g.gap, "t": g.delay, "gate": g.gate, "hp_mul": wd.hp_mul * g.get("hp_k", 1.0), "spd_mul": wd.spd_mul, "wave": wave, "lk": g.get("lk", 1.0)})
	var gs: Array = wd.gates if wd.gates.size() else [wd.boss_gate]
	var DR: Dictionary = Waves.DREAD
	if wd.dread != null:
		var Q: Dictionary = wd.dread
		for i in Q.n:
			spawners.append({"id": Q.id, "left": 1, "gap": 1.0, "t": 4.0 + i * 2.6, "gate": gs[(i * 2 + 1) % gs.size()], "hp_mul": Q.hp_mul, "spd_mul": wd.spd_mul * DR.spd, "wave": wave, "brute": true, "dread": true, "scale": Q.scale})
		Bus.emit("dreadIncoming", Q)
	if wd.dread_join != null:
		for J in wd.dread_join:
			for i in J.n:
				spawners.append({"id": J.id, "left": 1, "gap": 1.0, "t": 8.0 + i * 3.0 + randf() * 6.0, "gate": gs[(i + 2) % gs.size()], "hp_mul": J.hp_mul, "spd_mul": wd.spd_mul * DR.spd, "wave": wave, "brute": true, "dread": true, "scale": J.scale})
	var trim: Dictionary = KsData.table("boss_hp_trim")
	if wd.boss != null:
		spawners.append({"id": wd.boss, "left": 1, "gap": 1.0, "t": 6.0, "gate": wd.boss_gate, "hp_mul": maxf(wd.boss_hp * trim.get(wd.boss, 1.0) * wd.boss_k, float(wd.get("boss_floor", 0.0)) / float(Waves.BOSS_DEFS[wd.boss].hp)), "spd_mul": 1.0, "wave": wave, "boss": true})
		Bus.emit("bossIncoming", wd.boss, wd.boss_gate)
	elif wd.warlord != null:
		var wl: Dictionary = wd.warlord
		spawners.append({"id": wl.id, "left": 1, "gap": 1.0, "t": 5.0, "gate": wl.gate, "hp_mul": wl.hp_mul, "spd_mul": 1.0, "wave": wave, "warlord": true, "relic": wl.relic})
		Bus.emit("warlordIncoming", wl, wl.gate, wd.brutes)
	var G: Dictionary = Waves.GIANT
	if wd.giants != null:
		var i := 0
		for g in wd.giants:
			var gid: String = g.get("id", "kagebo")
			spawners.append({"id": gid, "left": 1, "gap": 1.0, "t": 8.0 + i * 6.0, "gate": gs[(i * 2 + 1 + (1 if (wd.boss != null or wd.warlord != null) else 0)) % gs.size()],
				"hp_mul": g.hp / float(Waves.BOSS_DEFS[gid].hp), "spd_mul": G.spd * (1.15 if g.scale < G.full else 1.0), "wave": wave, "boss": true, "scale": g.scale})
			i += 1
		Bus.emit("giantIncoming", wd.giants)
	if wd.brutes != null:
		var g0: int = wd.boss_gate if wd.boss != null else wd.warlord.gate
		var i := 0
		for b in wd.brutes:
			var gate_i: int = g0 if i == 0 else gs[(maxi(0, gs.find(g0)) + i) % gs.size()]
			spawners.append({"id": b.id, "left": 1, "gap": 1.0, "t": 3.0 + i * 2.2, "gate": gate_i, "hp_mul": b.hp_mul, "spd_mul": wd.spd_mul * Waves.BAND.spd, "wave": wave, "brute": true, "scale": b.scale})
			i += 1
	if wd.titans != null:
		var i := 0
		for t in wd.titans:
			spawners.append({"id": t.id, "left": 1, "gap": 1.0, "t": 6.0 + i * 5.0, "gate": gs[(i * 2 + 2) % gs.size()], "hp_mul": t.hp_mul, "spd_mul": wd.spd_mul * Waves.TITAN.spd, "wave": wave, "brute": true, "titan": true, "scale": t.scale})
			i += 1
		Bus.emit("titanIncoming", wd.titans)
	if wd.heart != null and sword_start and not attract:
		var H: Dictionary = wd.heart
		spawners.append({"id": H.id, "left": 1, "gap": 1.0, "t": 10.0, "gate": H.gate, "hp_mul": H.hp_mul, "spd_mul": 1.0, "wave": wave, "heart": H.n, "scale": H.scale})
	_sys_call("Loot", "sweep")
	state = "wave"; wave_time = 0.0; wave_start_t = total_time
	gold_k = pow(Waves.vol(map_idx, wave), -Waves.ENDLESS_GOLD) if wave > W else 1.0
	started_first = true
	for k in harm: for id in harm[k]: harm[k][id] *= 0.4   # what broke him is mostly in this wave
	Bus.emit("waveStart", wave, wd)
	snapshot()

func wave_cleared() -> void:
	stats.wavesCleared = maxi(stats.wavesCleared, wave)
	var loot := FoeMath.sys("Loot")
	var trial: bool = KsNet.rival is KsTrial   # (a borrowed castle: nothing grows)
	if not attract and loot and not trial:
		if wave % 10 == 0 and loot.has_method("owe"): loot.owe("gear")
		if wave % 5 == 0 and loot.has_method("owe"): loot.owe("arms")
		if loot.has_method("lay_owed"): loot.lay_owed()
	var W := waves_total()
	# one tower per wave held
	if sword_start and not attract and not trial: grant_rights(mini(_plots().size(), wave + 1) - earned_total())
	Bus.emit("waveClear", wave)
	Waves.siege.end_wave(wave_data.get("boss") != null or wave_data.get("warlord") != null)
	# every wave won makes the castle a little stronger, for good
	var k := float(map.get("oldWaves", W)) / W
	up_frac += (3 + int(map_idx / 3)) * k
	var n := int(up_frac)
	up_frac -= n
	var c := castle()
	if trial: pass
	elif n > 0 and c.has_method("gain_upgrades"): c.gain_upgrades(n, "wave")
	if c.has_method("repair_perim"): c.repair_perim()
	if not trial and c.has_method("on_wave_clear"): c.on_wave_clear(self)   # Walls.waveEnd, relic growth, ascension cards (V6.2 batch 7/9/37b)
	# masons patch the walls after every wave
	if gate_max > 0 and not attract:
		var m: float = Waves.siege.SURGE.mend + (c.shop_val("masons") if c.has_method("shop_val") else 0.0)
		gate = minf(gate_max, gate + gate_max * m)
	if not free and wave >= W and not KsNet.rival:
		victory(); return
	state = "between"
	var nxt := wave + 1
	next_wave = Waves.make(map_idx, nxt)
	open_intermission(nxt)
	Bus.emit("prep", nxt, next_wave, between_t)

## the crests a realm can earn, one bit each: won, the captain never fell, the castle never below half. Kept in SAVE.maps[id].crests over all wins
const CRESTS := [["m_rank", "Realm won"], ["m_heart", "The captain never fell"], ["m_castle", "Castle never below half"]]
var crests_new := 0
func crests() -> int:
	return 1 | (2 if int(stats.falls) == 0 else 0) | (4 if float(stats.low) >= 0.5 else 0)
static func crests_of(rec: Dictionary) -> int:   # (a realm won before there were crests has the first)
	return int(rec.get("crests", 0)) | (1 if rec.get("won") else 0)

func victory() -> void:
	state = "victory"
	if attract:
		Bus.emit("attractEnd"); return
	won_at = wave
	if hearts_out: hearts_out = false; hearts = maxi(1, hearts)   # won in the second he fell for the last time: he stands on his last heart
	_sys_call("Loot", "bank_all")
	var first := true
	var sv := FoeMath.sys("Save")
	if sv and sv.get("data") is Dictionary:
		var S: Dictionary = sv.data
		var maps: Dictionary = S.get_or_add("maps", {})
		var rec: Dictionary = maps.get_or_add(map.id, {"won": false, "best": 0, "free": 0})
		first = not rec.won
		crests_new = crests() & ~crests_of(rec)
		rec.crests = int(rec.get("crests", 0)) | crests()
		rec.won = true; rec.best = maxi(rec.get("best", 0), wave)
		S.unlocked = maxi(S.get("unlocked", 1), mini(12, map_idx + 2))
		S.get_or_add("checks", {}).erase(map.id)
	_sys_call("Arms", "pay_crests", [true])
	var cxp := compute_cxp(true, first)
	stats.cxp = cxp
	if sv and sv.get("data") is Dictionary and not (KsNet.co and KsNet.co.in_it): _drop_run(sv.data); _runs(sv.data)[map.id] = won_run()   # (after the rank XP: the kept battle says what was paid)
	_sys_call("Meta", "add_cxp", [cxp])
	_persist()
	Bus.emit("victory", {"first": first, "cxp": cxp})

## Continue after victory into endless freeplay.
func continue_free() -> void:
	if state != "victory": return
	free = true
	state = "between"
	between_t = AUTO_T if _settings().get("autoWave", false) else 6.0
	between_max = between_t; bonus_t = 0.0; bonus_max = 1.0
	next_wave = Waves.make(map_idx, wave + 1)
	stats.cxpBanked = stats.cxp; stats.cxp = 0
	Bus.emit("freeplay")

func hurt_by(what: String, e: Foe, d: float) -> void:
	if not harm.has(what): return
	if not harm_names.has(e.id): harm_names[e.id] = str(e.def.get("title") if e.def.get("title") else e.def.get("name", ""))   # (bosses and common foes stand in different tables; he himself knows)
	harm[what][e.id] = float(harm[what].get(e.id, 0.0)) + d

## the foes behind most of that harm, the worst first (at most three, each with a fair share of it)
func worst(what: String) -> Array:
	var h: Dictionary = harm.get(what, {}); var ids := h.keys()
	ids.sort_custom(func(a, b): return h[a] > h[b])
	return ids.filter(func(id): return h[id] > 0.0 and h[id] >= h[ids[0]] * 0.3).slice(0, 3)

func defeat(why: Variant = null) -> void:
	if KsNet.mirror(): return
	if KsNet.rival and KsNet.rival.on: KsNet.rival.lost(); return
	if state == "defeat": return
	# V6.2 batch 35: the castle falls in a short cinematic first (Game.cine = BreachCine); it calls defeat({final}) at its end.
	# Bots and the title's attract battle end at once.
	var fin: bool = why is Dictionary and why.get("final", false)
	if state == "breach" and not fin: return
	var G := FoeMath.sys("Game")
	if not fin and state != "breach" and not attract and G and G.get("cine") and not G.bot.on and G.get("camera") != null:   # no camera (headless sims): end at once
		state = "breach"
		G.cine.start("hearts" if why is Dictionary and why.get("hearts", false) else "castle", why)
		return
	if fin: why = why.get("why")
	state = "defeat"
	_why = why
	_sys_call("Captain", "release_control", [false])
	if attract:
		Bus.emit("attractEnd"); return
	var sv := FoeMath.sys("Save")
	if sv and sv.get("data") is Dictionary:
		var S: Dictionary = sv.data
		var maps: Dictionary = S.get_or_add("maps", {})
		var rec: Dictionary = maps.get_or_add(map.id, {"won": false, "best": 0, "free": 0})
		rec.best = maxi(rec.get("best", 0), wave)
		if free: rec.free = maxi(rec.get("free", 0), wave)
		_drop_run(S)
	_sys_call("Loot", "bank_all")
	var cxp := compute_cxp(false, false)
	stats.cxp = cxp
	_sys_call("Meta", "add_cxp", [cxp])
	if sv and sv.get("data") is Dictionary: _check_lost(sv.data, cxp)
	_persist()
	var p := FoeMath.sys("Possess")
	if p and p.get("active") and p.has_method("exit"): p.exit(true)
	Bus.emit("defeat", {"free": free, "wave": wave, "cxp": cxp, "hearts": why is Dictionary and why.get("hearts", false)})

## The captain fell: one heart lost; none left and the map starts over (V6.2 Captain.knockOut's part).
func lose_heart() -> void:
	if KsNet.mirror(): KsNet.co.link.say("fell"); return
	if KsNet.rival and KsNet.rival.on: KsNet.rival.fell(); return   # (a fall costs him time there, not hearts)
	if not active or attract or state == "victory" or state == "defeat": return
	hearts = maxi(0, hearts - 1)
	stats.falls += 1
	Bus.emit("heartLost", hearts)
	if hearts <= 0 and not hearts_out:
		hearts_out = true
		var mine := nth
		get_tree().create_timer(1.6).timeout.connect(func():
			if nth == mine and active and hearts_out and state != "victory": defeat({"hearts": true}))

## A heart warden broken: a lost heart comes back (Bus 'heartRegained'); with all three full it is gold (Loot's part).
func regain_heart() -> bool:
	if hearts >= CAP_HEARTS: return false
	hearts = mini(CAP_HEARTS, hearts + 1)
	Bus.emit("heartRegained", hearts)
	return true

func compute_cxp(won: bool, first: bool) -> int:
	var W := waves_total()
	var map_k := 1.0 + map_idx * 0.25
	var c := 0.0
	c += mini(stats.wavesCleared, W) * 16 * map_k
	if won: c += (250 if first else 80) * map_k
	if free:
		var fw := maxi(0, stats.wavesCleared - W)
		c += fw * 22 * map_k + fw * fw * 0.6
	c += stats.bossKills * 120 * map_k
	return maxi(0, roundi(c) - int(stats.get("cxpPaid", 0)))

func on_kill(e: Foe, src: Variant) -> void:
	stats.kills += 1
	if not attract: _life("kills", 1)
	if e.boss or e.heart_boss or e.titan: _sys_call("Spill", "on_death", [e])   # (only these spill)
	Waves.siege.on_death(e)
	var c := castle()
	if c.get("src") == null or src != c.src:
		stats.earn = stats.get("earn", 0) + (1 if (e.boss or e.warlord or e.brute) else roundi(1.0 / e.lk))
	if (e.boss or e.warlord) and not (KsNet.co and KsNet.co.in_it):
		stats.bossKills += 1
		if not attract: _life("bossKills", 1)
		Bus.emit("bossDown", e)
		raise_plot_tier()
		if c.has_method("gain_upgrades") and not (KsNet.rival is KsTrial): c.gain_upgrades(3 if e.boss else 1, "warlord")
	var sf := FoeMath.sys("Sfx")
	if sf and sf.has_method("kill"): sf.kill(e.x, e.z, e.size, e.boss)
	var lo := FoeMath.sys("Loot")
	if lo and lo.has_method("on_kill"): lo.on_kill(e, src)
	# tempo / thirst feedback (war drums, muramasa)
	var t := FoeMath.sys("Towers")
	if t and t.has_method("on_foe_killed"): t.on_foe_killed(e, src)

## the lifetime counts in the save (V6.2 SAVE.stats)
func _life(k: String, n: float) -> void:
	var sv := FoeMath.sys("Save")
	if sv and sv.get("data") is Dictionary and sv.data.get("stats") is Dictionary: sv.data.stats[k] = float(sv.data.stats.get(k, 0)) + n

func on_leak(e: Foe) -> void:
	castle().batter(e)

# ------------------------------------------------------------------------------------------------- save / restore
## SAVE.run (v4) for resuming the map at the start of the current wave.
func snapshot() -> void:
	if KsNet.co and KsNet.co.in_it: return   # (his save keeps his own battle)
	if state == "victory" or state == "defeat" or attract or hearts_out: return   # (his last heart is gone and defeat is a second away: what was kept before stays)
	var run := run_now()
	var sv := FoeMath.sys("Save")
	if sv and sv.get("data") is Dictionary:
		_put_run(sv.data, run)
		if sword_start and not free and wave > 0 and wave % CHECK == 0:
			var fresh := check_wave(map.id) != wave
			sv.data.get_or_add("checks", {})[map.id] = run.duplicate(true)
			if fresh: Bus.emit("checkKept", wave)
	Bus.emit("snapshot", run)
	_persist()

## the battle as SAVE.run holds it (also what a friend who joins starts from: KsCoop)
func run_now(held := wave - 1) -> Dictionary:
	var t := FoeMath.sys("Towers")
	var loot := FoeMath.sys("Loot")
	var vil := FoeMath.sys("Villagers")
	var c := castle()
	return {"v": 4, "map": map_idx, "wave": maxi(0, held), "begun": begun, "gate": gate, "gateMax": gate_max, "free": free, "t": int(Time.get_unix_time_from_system() * 1000),
		"castle": {"plotTier": plot_tier, "charms": charms.duplicate(), "rights": rights, "earnIdx": unlock_idx, "relicDue": relic_due, "ascDue": asc_due, "walls": c.walls_save() if c.has_method("walls_save") else null},
		"siege": Waves.siege.P, "swarm": _swarm().k if _swarm() else 1.0, "siegeCeil": Waves.siege.ceil_, "dread": Waves.dread.save(),
		"gold": int(loot.gold) if loot and loot.get("gold") != null else 0,
		"villagers": vil.total if vil and vil.get("total") != null else 1,
		"guards": 0, "hearts": hearts,
		"towers": t.tower_recs() if t and t.has_method("tower_recs") else [],
		"stats": stats.duplicate()}

## A won realm goes on where it was left: the endless waves after its last one, with these towers, this gold and these hearts.
func won_run() -> Dictionary:
	var run := run_now(wave); run.free = true
	run.stats.cxpBanked = stats.cxp; run.stats.cxp = 0
	return run

## left in the break after a won wave, or from the victory screen: that wave, what was built since and what still lay on the field are kept (the save of a wave under way is
## the one made as it began, and only that)
func keep_break() -> void:
	if not active or attract or hearts_out or not (state in ["between", "victory"]) or wave < 1 or KsNet.rival or (KsNet.co and KsNet.co.in_it): return
	var sv := FoeMath.sys("Save")
	var G := FoeMath.sys("Game")
	if sv == null or not is_same(sv.get("data"), _save) or (G and G.dev.on): return   # (another save was read in, or this one erased, while he stood here)
	var won := state == "victory"
	if (won or free) and run_of(map_idx, sv.data) == null: return   # (New Game+ was begun from the victory screen: this battle belongs to the last game)
	var loot := FoeMath.sys("Loot")
	var lying: Array = loot.pack() if loot and loot.has_method("pack") else []
	var run := won_run() if won else run_now(wave)
	run.relics = lying
	if loot: run.owed = loot.owed.duplicate()
	var ui := FoeMath.sys("UI")
	var ask: String = ui.asking if ui else ""
	if ask == "" and "owed_ask" in castle(): ask = castle().owed_ask
	if ask != "": run.ask = ask
	if won: _runs(sv.data)[map.id] = run
	else: _put_run(sv.data, run)
	_persist()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: keep_break()

# ---------------- one battle kept for every realm (Noah, Dec 31: leave a won realm, move on, come back and go on where it was left)
# SAVE.run is the battle played last. SAVE.runs[map id] holds the others, laid aside; a realm is never in both.
static func _runs(S: Dictionary) -> Dictionary:
	if not (S.get("runs") is Dictionary): S.runs = {}
	return S.runs

## the battle kept for realm i, or null
static func run_of(i: int, S: Dictionary = Save.data) -> Variant:
	var r: Variant = S.get("run")
	if r is Dictionary and int(r.get("map", -1)) == i: return r
	r = _runs(S).get(Waves.MAPS[i].id)
	return r if r is Dictionary and int(r.get("map", -1)) == i else null

## what the title's Continue takes up: the battle played last, else the newest one laid aside in a realm not yet won
static func last_run(S: Dictionary = Save.data) -> Variant:
	var r: Variant = S.get("run")
	if r is Dictionary and int(r.get("map", -1)) in range(Waves.MAPS.size()): return r
	var best: Variant = null
	for c in _runs(S).values():
		if c is Dictionary and not c.get("free", false) and (best == null or float(c.get("t", 0)) > float(best.get("t", 0))): best = c
	return best

## Realm i begins, with `run` or from wave 1: any other battle is laid aside. Starting over takes the kept battle's place only as wave 1 begins.
static func take_up(i: int, run: Variant, S: Dictionary = Save.data) -> void:
	var was: Variant = S.get("run")
	if was is Dictionary and not is_same(was, run) and int(was.get("map", -1)) in range(Waves.MAPS.size()): _runs(S)[Waves.MAPS[int(was.map)].id] = was
	S.run = run
	if run is Dictionary: _runs(S).erase(Waves.MAPS[i].id)

func _put_run(S: Dictionary, run: Dictionary) -> void:
	take_up(map_idx, run, S)
	if free:   # (left alive, an endless siege has its best too)
		var rec: Dictionary = S.get_or_add("maps", {}).get_or_add(map.id, {"won": true, "best": 0, "free": 0})
		rec.free = maxi(int(rec.get("free", 0)), int(run.wave))

func _drop_run(S: Dictionary) -> void:
	if S.get("run") is Dictionary and int(S.run.get("map", -1)) == map_idx: S.run = null
	_runs(S).erase(map.id)

## Noah, Dec 23: a lost realm may be taken up again from the last 10th wave (SAVE.checks[map id]: that wave's snapshot; a won realm drops it).
const CHECK := 10
## the wave a lost realm can start again from (0 = none)
static func check_wave(id: String) -> int:
	var c: Variant = Save.data.get("checks", {}).get(id)
	return int(c.wave) + 1 if c is Dictionary else 0

## what the last heart costs him, in words (the hearts' own tooltip, and his last fall)
func last_heart_words() -> String:
	var cw := 0 if free else check_wave(map.id)
	return "the siege ends" if free else "you can go again from wave %d" % cw if cw else "the map starts over"

## The copy to start from: castle whole and all hearts, so nobody is caught in a battle already lost; the towers and gold of that wave.
static func check_run(id: String) -> Dictionary:
	var c: Dictionary = Save.data.checks[id].duplicate(true)
	c.gate = 1e15; c.hearts = CAP_HEARTS
	if c.get("castle") is Dictionary: c.castle.walls = null
	return c

## A defeat marks the copy: its falls and the fallen castle still count for the crests, and rank XP already paid is not paid again
func _check_lost(S: Dictionary, paid: int) -> void:
	var c: Variant = S.get("checks", {}).get(map.id)
	if not (c is Dictionary) or free: return
	c.stats.falls = maxi(int(c.stats.get("falls", 0)), int(stats.falls)); c.stats.low = 0.0
	c.stats.cxpPaid = maxi(int(c.stats.get("cxpPaid", 0)), int(stats.get("cxpPaid", 0)) + paid)   # (a shorter battle from wave 1 in between doesn't lower it)

func _persist() -> void:
	var sv := FoeMath.sys("Save")
	if sv and sv.has_method("persist"): sv.persist()

func _swarm() -> Variant:
	var G := FoeMath.sys("Game")
	return G.get("swarm") if G else null

func restore(run: Dictionary) -> void:
	if int(run.get("v", 0)) != 4: return
	wave = int(run.get("wave", 0)); begun = int(run.get("begun", 0)); free = bool(run.get("free", false))
	Waves.siege.reset(float(run.get("siege", 1.0)))
	Waves.dread.restore(run.get("dread"))
	if _swarm(): _swarm().k = clampf(float(run.get("swarm", 1.0)), 0.5, 40.0)
	if run.get("stats") is Dictionary: stats.merge(run.stats, true)
	if wave > 0 and not (run.get("stats") is Dictionary and run.stats.has("low")): stats.low = 0.0; stats.falls = 1   # a run saved before the crests: nobody knows
	var c: Dictionary = run.get("castle", {}) if run.get("castle") is Dictionary else {}
	plot_tier = clampi(int(c.get("plotTier", 1)), 1, 9)
	charms = c.charms.duplicate() if c.get("charms") is Dictionary else {}
	var cs := castle()
	if cs.has_method("recalc"): cs.recalc()
	gate_max = cs.max_hp()
	gate = float(run.get("gate", gate_max))
	if float(run.get("gateMax", 0.0)) > 0.0: gate *= gate_max / float(run.gateMax)   # the castle grew elsewhere meanwhile: as whole as it was left
	gate = clampf(gate, 1.0, gate_max)
	if cs.has_method("walls_restore") and c.get("walls") != null: cs.walls_restore(c.walls)
	relic_due = int(c.get("relicDue", 0)); asc_due = int(c.get("ascDue", 0))
	rights = int(c.get("rights", 0)); unlock_idx = int(c.get("earnIdx", 0))
	var loot := FoeMath.sys("Loot")
	if loot and loot.get("gold") != null: loot.gold = run.get("gold", 0)
	hearts = mini(CAP_HEARTS, int(run.hearts)) if int(run.get("hearts", 0)) > 0 else CAP_HEARTS
	var t := FoeMath.sys("Towers")
	if t and t.has_method("restore_recs"): t.restore_recs(run.get("towers", []))
	sync_plots()
	if loot and loot.has_method("unpack"): loot.unpack(run)
	if run.get("ask") is String and cs.has_method("ask_again"): cs.ask_again(run.ask)
	state = "between" if wave > 0 else "prep"
	started_first = wave > 0
	if wave > 0:
		next_wave = Waves.make(map_idx, wave + 1); open_intermission(wave + 1)
		if begun > wave: bonus_t = 0.0   # (left in the wave: calling it early was paid the first time, or passed up)
	else:
		between_t = 0.0; between_max = 0.0; bonus_t = 0.0; bonus_max = 1.0

func quit() -> void:
	cleanup()
	_persist()
