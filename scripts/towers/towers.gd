extends Node
## Autoload `Towers`: V6.2 section 16 `Towers` + `TowerUp`. The tower list, kill credit (forms are earned by kills, batch 40),
## the spirit share, war-drum auras, siege bolts that heavy foes lob at towers, and the batch-49 rebuild animation (the old body
## shudders and sinks, the new form rises out of the ground with a twist). Plots: create(plot) takes any object / dictionary with
## x, y, z (World's plots); plot.tower is set. Ticks itself unless auto_tick is off (then the battle loop calls update(dt)).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Tower := preload("res://scripts/towers/tower.gd")

const UP_STOP := 0.6   # the part of the rise after which it stands
const TOWER_UP := {"sink": 0.36, "rise": 0.8, "gap": 0.3, "first": 0.6, "pulse": 0.42}
const SIEGE := {"L": [6, 14], "XL": [12, 15], "XXL": [22, 16], "BOSS": [40, 18]}
const TOWER_HEAR_N := 4

var list: Array[Tower] = []
var share_pool := 0.0; var share_t := 0.0; var max_level := 1; var k_share := 0.0
var bolts: Array = []
var up_list: Array = []
var auto_tick := true
var layer: Node3D
var _hear := {}; var _hear_at := -9.0

var black_sun: KsBlackSun
var chain_saw: KsChainSaw

func _ready() -> void:
	layer = Node3D.new(); layer.name = "TowerLayer"; add_child(layer)
	var fxl := Node3D.new(); fxl.name = "TowerFx"; add_child(fxl)   # chain links and black suns (kept apart from the tower models)
	black_sun = KsBlackSun.new(fxl)
	chain_saw = KsChainSaw.new(fxl)
	Bus.on("towerUpgraded", _on_upgraded)
	Bus.on("waveStart", func(_a = null, _b = null, _c = null): for t in list: t.wave_kills = 0)   # (the card in the corner tells them, scripts/hud/tower_card.gd)

## V6.2 Battle.upgrade's onLand burst: once the new form stands, its column of light and a ring (a vow: its colours, a shower, a shake)
func _on_upgraded(t = null, _lvl = null, _c = null) -> void:
	if not (t is Tower): return
	tower_up_on_land(t, func():
		if t.model.is_empty(): return
		var v: bool = t.level == 4
		t.ascend_fx(2.0 if v else 0.6 + t.level * 0.2)
		KsU.fx(&"ring", [t.x, t.y + 0.2, t.z, 7 if v else 4.5, t.glow_col(4) if v else [3, 2.4, 1.2], 1.0 if v else 0.6])
		if v:
			KsU.fx(&"glow", [t.x, t.y + 5, t.z, 14, t.glow_col(3), 0.5])
			var F: Variant = KsU.node("FX"); var c4: Array = t.glow_col(4)
			if F:
				for i in 60:
					var a := randf() * TAU
					F.add.add(t.x + cos(a) * 2, t.y + randf() * 8, t.z + sin(a) * 2, cos(a) * 6, 4 + randf() * 6, sin(a) * 6, 1.2, 0.3, 0.05, c4, 1, null, 4, 1.2)
			KsU.shake(0.6))

func _process(delta: float) -> void:
	if auto_tick: update(delta)

func create(plot: Variant) -> Tower:
	var t := Tower.new(plot)
	KsU.s(plot, &"tower", t)
	list.append(t)
	return t

## build a tower on a plot straight to a form path (+vow), no animation: for tests, sims and restored saves
func build(plot: Variant, path: Array, v: Variant = null) -> Tower:
	var t := create(plot); t.no_anim = true
	for id in path: t.choose(id, false)
	if v: t.choose(v, false)
	t.no_anim = false
	return t

## batch 26: reinforce many towers with one click from the castle panel. "all" = every standing tower +1; "low" = only the
## towers at the lowest reinforcement, so they catch up with the rest. All-or-nothing on gold. (V6.2 Towers.bulk / bulkUp)
func bulk(which: String) -> Dictionary:
	var live := list.filter(func(t): return t.form)
	if live.is_empty(): return {"list": [], "cost": 0.0, "lo": 0, "hi": 0}
	var lo := 1 << 30; var hi := 0
	for t in live: lo = mini(lo, t.enh); hi = maxi(hi, t.enh)
	var L: Array = (live.filter(func(t): return t.enh == lo) if lo < hi else []) if which == "low" else live
	var c := 0.0
	if which == "reach":   # as many as the purse reaches, the weakest first
		var g := float(KsU.node("Loot").gold); var by := live.map(func(t): return [t.enh, t.enhance_cost(), t]); L = []
		by.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
		for q in by:
			if c + float(q[1]) > g: break
			c += float(q[1]); L.append(q[2])
	else: for t in L: c += t.enhance_cost()
	return {"list": L, "cost": c, "lo": lo, "hi": hi}

func bulk_up(which: String) -> int:
	var B := bulk(which)
	var loot := KsU.node("Loot")
	if B.list.is_empty() or (loot and float(loot.gold) < float(B.cost)): return 0
	var n := 0
	var S := KsU.node("Sfx")
	if S: S.quiet = true   # one sound for the lot, not a dozen at once
	for t in B.list: if t.enhance(): n += 1
	if S: S.quiet = false
	if n:
		KsU.sfx("enhance", {"level": int(B.lo) + 1})
		KsU.call_sys("Hud", &"toast", ["%d tower%s caught up to +%d" % [n, "s" if n > 1 else "", int(B.lo) + 1] if which == "low" else "%d tower%s reinforced" % [n, "s" if n > 1 else ""]])
	return n
func bulkUp(which: String) -> int: return bulk_up(which)

func clear() -> void:
	for a in up_list: _up_finish(a)
	up_list.clear()
	black_sun.clear(list); chain_saw.clear()
	for t in list: t.destroy()
	list.clear(); share_pool = 0; k_share = 0; max_level = 1; bolts.clear()

func kill_pts(e: Variant) -> float:
	var K: Dictionary = KsData.table("kill_k")
	if e is Foe:
		var f: Foe = e
		var kf := float(K.boss) if f.boss else float(K.warlord) if f.warlord else float(K.brute) if f.brute else float(K.get(KsU.size(f), 1))
		return kf / f.lk / (1.0 if f.boss or f.warlord else kill_swell())
	var k := float(K.boss) if KsU.g(e, &"boss", false) else float(K.warlord) if KsU.g(e, &"warlord", false) else float(K.brute) if KsU.g(e, &"brute", false) else float(K.get(KsU.size(e), 1))
	return k / KsU.f(e, &"lk", 1.0) / (1.0 if KsU.g(e, &"boss", false) or KsU.g(e, &"warlord", false) else kill_swell())

## V6.2 Battle.ascendGod: the player chooses TITAN form for one tower (paying its price); any other TITAN gives it up.
## The UI's tower panel calls this from its "godyes" button (and shows Tower.god / god_cost() / ups() / GOD_AT).
func ascend_god(t: Tower) -> bool:
	if t == null or not t.form or not t.god or t.god_on or t.broken: return false
	if KsNet.co and KsNet.co.ask("god", [KsU.node("World").plots.find(t.plot)]): return true
	var c := t.god_cost()
	var loot := KsU.node("Loot")
	if loot and loot.has_method(&"spend") and not loot.spend(c):
		KsU.call_sys("Hud", &"tell", ["TITAN form costs %d gold" % int(c)]); return false
	for o in list: if o != t and o.god_on: o.lose_god()
	t.god_saved = true; t.check_god(true); t.god_saved = false
	if not t.god_on: return false
	t.spent += c
	t.god_fx()
	snapshot()
	return true

## V6.2 Battle.towerRecs: SAVE.run.towers (same keys as V6.2, so KRKR1 save codes carry over)
func tower_recs() -> Array:
	var out: Array = []
	for t in list:
		if not t.form: continue
		var r: Variant = t.rally
		out.append({"plot": int(KsU.g(t.plot, &"i", 0)), "path": Possess.form_path(t.form), "vow": t.vow, "xp": roundi(t.xp), "kp": snappedf(t.kp, 0.1),
			"xpV": roundi(t.xp_v), "stars": t.stars, "mode": t.mode, "modeSet": t.mode_set, "rally": [KsU.g(r, &"x", 0.0), KsU.g(r, &"z", 0.0)] if r != null else null,
			"dmg": roundi(t.dmg_total), "kills": t.kills, "enh": t.enh, "spent": roundi(t.spent), "dur": roundi(t.dur / t.dur_max * 100) if t.dur_max > 0 else 100,
			"eng": t.engineer != null, "god": t.god_on})
	return out

## V6.2 Battle.restore's tower half
func restore_recs(recs: Array) -> void:
	var W := KsU.node("World"); var plots: Array = W.plots if W and W.get("plots") is Array else []
	var KL: Variant = KsData.table("kill_level")
	for td in recs:
		var i := int(td.get("plot", -1))
		if i < 0 or i >= plots.size() or KsU.g(plots[i], &"tower") != null: continue
		var t := create(plots[i])
		for f in td.get("path", []): t.choose("bushi" if f == "yari" or f == "kobo" else str(f), false)
		if td.get("vow"): t.choose(str(td.vow), false)
		t.xp = float(td.get("xp", 0)); t.stars = int(td.get("stars", 0)); t.mode = str(td.get("mode", "first")); t.mode_set = bool(td.get("modeSet", false))
		t.kp = float(td.kp) if td.get("kp") != null else float(KL[t.level]) if KL is Array and t.level < KL.size() else 0.0
		t.xp_v = float(td.get("xpV", 0)); t.dmg_total = float(td.get("dmg", 0)); t.kills = int(td.get("kills", 0))
		if not t.form: continue
		var enh := int(td.get("enh", 0)) + int(td.get("fireRate", 0))
		t.enh = enh
		if td.get("spent") != null: t.spent = float(td.spent)
		else:
			t.spent = 0.0
			for k in enh: t.spent += round(30 * pow(1.32, k))
		t.compute_stats(); t.build_modules()
		t.god_saved = bool(td.get("god", false)); t.check_god(true)
		if t.dur_max > 0: t.dur = t.dur_max * clampf(float(td.get("dur", 100)) / 100.0, 0.05, 1.0)
		KsU.call_sys("Units", &"sync_tower", [t])
		var r: Variant = td.get("rally")
		if r is Array and r.size() == 2 and t.st.get("kind") == "units": KsU.call_sys("Units", &"set_rally", [t, r[0], r[1]])
		if td.get("eng"): KsU.call_sys("Villagers", &"assign", [t, true])

## V6.2 Battle.snapshotTowersOnly
func snapshot() -> void:
	var B := KsU.node("Battle"); var S := KsU.node("Save")
	if B == null or S == null or bool(B.get("attract")): return
	var run: Variant = S.data.get("run")
	if not (run is Dictionary) or int(run.get("map", -1)) != int(B.get("map_idx")): return
	run.towers = tower_recs()
	if S.has_method(&"persist"): S.persist()

## V6.2 killSwell: when the siege director grows the horde a kill counts for less (Waves.siege.kill_swell, Enemies thread)
func kill_swell() -> float:
	var W := KsU.node("Waves")
	var S: Variant = W.get("siege") if W else null
	return float(S.kill_swell()) if S != null and S.has_method(&"kill_swell") else 1.0

## batch 40: the killer gets the foe's worth (x2 while you're in it), up to two helpers an assist share, a slice goes to the climbers
func kill_credit(t: Tower, e: Variant) -> void:
	if t == null or not t.form: return
	var v := kill_pts(e); var K: Dictionary = KsData.table("kill_k")
	var C := KsU.node("Castle"); var M := KsU.node("Meta")
	if C and C.has_method(&"vet_k"): v *= float(C.vet_k())   # batch 37b: Veteran Crews
	if M and M.get("xp_mul") != null: v *= float(M.xp_mul)
	t.add_kills(v * (Tower.POSSESS_XP if t.possessed else 1.0))
	for o in (e.t_ast if e is Foe else KsU.g(e, &"t_ast", [])): if o != t and o is Tower and o.form and list.has(o): o.add_kills(v * float(K.assist))
	k_share += v * float(K.share)

## batch 37: only the few towers nearest the listener are heard (inside a tower: only that one)
func hears(t: Tower) -> bool:
	var P := KsU.node("Possess")
	if P and P.active != null and P.active.branch != "A" and not P.remote: return t == P.active
	var now := Time.get_ticks_msec() / 1000.0
	if now - _hear_at > 0.25:
		_hear_at = now
		var L: Variant = KsU.call_sys("Sfx", &"listener")
		var lx := KsU.f(L, &"x"); var lz := KsU.f(L, &"z")
		var arr: Array = []
		for o in list: if o.form and not o.broken: arr.append([(o.x - lx) ** 2 + (o.z - lz) ** 2, o])
		arr.sort_custom(func(a, b): return a[0] < b[0])
		_hear = {}
		for i in mini(TOWER_HEAR_N, arr.size()): _hear[arr[i][1]] = true
	return _hear.has(t)

# ---------- siege fire: heavy foes lob bolts at towers (and at the captain). The Enemies runtime calls siege_tick(e, dt) ----------
func siege_tick(e: Variant, dt: float) -> void:
	if KsU.g(e, &"kite", false):
		var bombed: Dictionary = KsU.g(e, &"bombed", {})
		for t in list:
			if not t.form or t.broken or bombed.has(t): continue
			if (t.x - e.x) ** 2 + (t.z - e.z) ** 2 < 16: bombed[t] = true; launch(e, t, 4 if KsU.size(e) == "S" else 9, true)
		KsU.s(e, &"bombed", bombed)
		return
	var S: Variant = SIEGE.get(KsU.size(e))
	if S == null and not KsU.g(e, &"warlord", false): return
	if S == null: S = [8, 14]
	KsU.s(e, &"siege_t", KsU.f(e, &"siege_t") - dt)
	if KsU.f(e, &"siege_t") > 0 or KsU.f(e, &"stun_t") > 0: return
	KsU.s(e, &"siege_t", (4.5 if KsU.g(e, &"boss", false) else 5.5) + randf() * 2)
	var best: Variant = null; var bd: float = S[1] * S[1]
	for t in list:
		if not t.form or t.broken: continue
		var dd: float = (t.x - e.x) ** 2 + (t.z - e.z) ** 2
		if dd < bd: bd = dd; best = t
	var C := KsU.node("Captain")
	if C and C.has_method(&"alive") and C.alive() and (C.x - e.x) ** 2 + (C.z - e.z) ** 2 < S[1] * S[1] and (best == null or randf() < 0.35): best = C
	if best != null: launch(e, best, S[0] * (2.0 if KsU.g(e, &"warlord", false) else 1.0), false)

func launch(e: Variant, t: Variant, dmg: float, bomb: bool) -> void:
	var sx: float = e.x; var sy: float = e.y + float(KsU.dk(e, "center", 1.0)) * (1.0 if bomb else 2.0) + (0.0 if bomb else 0.8); var sz: float = e.z
	var ty: float = t.y + 1.2 if not (t is Tower) else t.y + minf(5, t.model.get("topY", 4.0) * 0.55)
	var dh := KsU.hyp(t.x - sx, t.z - sz); var T := 0.7 if bomb else maxf(0.5, dh / 16)
	bolts.append({"x": sx, "y": sy, "z": sz, "vx": (t.x - sx) / T, "vz": (t.z - sz) / T, "vy": (ty - sy + 0.5 * 18 * T * T) / T, "t": 0.0, "T": T, "tgt": t, "dmg": dmg, "bomb": bomb})
	if not bomb:
		var l := maxf(1e-6, dh)
		KsU.fx(&"muzzle", [sx, sy, sz, (t.x - sx) / l, 0.4, (t.z - sz) / l, 1.2, [4, 1.8, 0.6]]); KsU.sfx("siegeShot", {"x": sx, "z": sz})

func update_bolts(dt: float) -> void:
	var keep: Array = []
	for b in bolts:
		b.t += dt; b.vy -= 18 * dt
		b.x += b.vx * dt; b.y += b.vy * dt; b.z += b.vz * dt
		KsU.fx(&"imm_add", [b.x, b.y, b.z, 0.9 if b.bomb else 0.7, [3, 1.4, 0.4] if b.bomb else [4, 1.8, 0.5], 1])
		if randf() < 0.6: KsU.fx(&"alpha", [b.x, b.y, b.z, 0, 0.3, 0, 0.6, 0.15, 0.6, [0.4, 0.38, 0.36], 0.35, null, 0, 1, 0, randf() * 6, 1])
		if b.t >= b.T:
			var t: Variant = b.tgt
			KsU.fx(&"explosion", [b.x, b.y, b.z, 1.2 if b.bomb else 1.0, "fire"])
			if t is Tower:
				if t.form:
					t.damage_tower(b.dmg)
					var Fx: Variant = KsU.node("FX")
					if Fx: Fx.chunks.add(b.x, b.y, b.z, (randf() - 0.5) * 5, 3, (randf() - 0.5) * 5, 0.2, [0.3, 0.22, 0.15], 1.5, 10)
			elif t != null and t.has_method(&"hurt") and KsU.hyp(t.x - b.x, t.z - b.z) < 2.5: t.hurt(b.dmg * 1.5)
			KsU.sfx("siegeHit", {"x": b.x, "z": b.z})
			continue
		keep.append(b)
	bolts = keep

## The captain's banner inspires the towers around him (V6.2 Towers.update: Armory auraDmg / auraRate, Wide Banner).
func _banner() -> void:
	var C := KsU.node("Captain"); var A := KsU.node("Armory")
	if C == null or A == null or not (C.has_method(&"alive") and C.alive()): return
	var ad: float = A.power("auraDmg") / 100.0; var ar: float = A.power("auraRate") / 100.0
	if ad <= 0.0 and ar <= 0.0: return
	var r := 22.4 if A.power("wideBanner") > 0.0 else 14.0
	for t in list:
		if t.form and KsU.hyp(t.x - C.x, t.z - C.z) < r: t.cap_aura_dmg = ad; t.cap_aura_rate = ar

## Battle.on_kill: a Muramasa tower's own kill feeds its thirst
func on_foe_killed(_e: Variant, src: Variant) -> void:
	if src is Tower and src.fx.get("thirst") is Dictionary: src.thirst = minf(float(src.fx.thirst.max), src.thirst + float(src.fx.thirst.per))

## a Tier III form's kills count towards its mastery stars, kept in the save (V6.2 Battle.trackMastery)
func master(t: Tower) -> void:
	var B := KsU.node("Battle"); var S := KsU.node("Save")
	if B == null or not B.active or B.attract or S == null or t.level < 3: return
	var M: Dictionary = S.data.mastery
	M[t.form] = int(M.get(t.form, 0)) + 1

func update(dt: float) -> void:
	update_bolts(dt)
	for t in list: t.haste = 0; t.aura_dmg = 0; t.aura_range = 0; t.cap_aura_rate = 0; t.cap_aura_dmg = 0
	_banner()
	# war drums: haste / damage / range to the towers in reach
	for s in list:
		if not (s.st.get("aura") is Dictionary) or not s.st.aura.get("haste"): continue
		var a: Dictionary = s.st.aura; var r := float(a.get("range", 10)) * (1.3 if s.possessed else 1.0)
		var tk := 1 + minf(1, s.tempo / float(s.fx.tempo.max)) if s.fx.get("tempo") else 1.0
		for t in list:
			if t == s or not t.form or KsU.hyp(t.x - s.x, t.z - s.z) > r: continue
			t.haste = maxf(t.haste, float(a.haste) * tk * (1.5 if s.possessed else 1.0))
			if a.get("dmg"): t.aura_dmg = maxf(t.aura_dmg, float(a.dmg) * tk)
			if a.get("rangeUp"): t.aura_range = maxf(t.aura_range, float(a.rangeUp))
	chain_saw.begin()
	for t in list: t.update(dt)
	chain_saw.end()
	black_sun.update(dt, list)
	tower_up_update(dt)
	# spirit share: a slice of all damage XP flows to every tower, weighted toward the ones behind
	share_t -= dt
	if share_t <= 0:
		share_t = 0.5
		var ml := 1; var wsum := 0.0
		for t in list: if t.form: ml = maxi(ml, t.level + (1 if t.level >= 4 else 0))
		max_level = ml
		for t in list: if t.form: wsum += 1 + (ml - t.level) * 1.5
		if wsum > 0 and share_pool > 0:
			for t in list: if t.form: t.xp += share_pool * (1 + (ml - t.level) * 1.5) / wsum; t.check_stars()
		share_pool = 0
		if k_share > 0:
			var ks := 0.0
			for t in list: if t.form and t.level < 4: ks += 1 + (ml - t.level) * 1.5
			if ks > 0: for t in list: if t.form and t.level < 4: t.add_kills(k_share * (1 + (ml - t.level) * 1.5) / ks)
			k_share = 0

# ---------- TowerUp (batch 49/53): an evolution is built before your eyes ----------
func tower_up_busy(t: Tower) -> bool:
	for a in up_list: if a.t == t and not a.pulse and not a.landed: return true
	return false

func tower_up_start(t: Tower, old: Dictionary) -> void:
	if t.model.is_empty(): if old.size(): Tower.free_model(old); return
	for a in up_list: if a.t == t: _up_finish(a); a.done = true
	up_list = up_list.filter(func(a): return not a.get("done", false))
	var m := t.model; var g: Node3D = m.group
	var a := {"t": t, "m": m, "old": old, "k": 0.0, "s0": TOWER_UP.gap if old.size() else 0.0, "rise": TOWER_UP.rise if old.size() else TOWER_UP.first, "landed": false, "pulse": false, "y0": g.position.y, "sc": g.scale.x, "ry": g.rotation.y, "fx": []}
	if old.size():
		a.oy = old.group.position.y; a.osc = old.group.scale.x; a.H = old.topY
		var gy := KsU.ground_y(t.x, t.z)
		KsU.fx(&"sparks", [t.x, gy + a.H * 0.6, t.z, 16, 7, [4, 2.6, 1.1], 0.5, 0.08]); KsU.fx(&"smoke", [t.x, gy + 0.5, t.z, 7, 2.2, [0.5, 0.46, 0.4], 0.45, 1.3, 0.9])
		var F: Variant = KsU.node("FX")
		if F: for i in 6: F.gears.add(t.x, gy + a.H * 0.5, t.z, (randf() - 0.5) * 7, 4 + randf() * 5, (randf() - 0.5) * 7, 0.22 + randf() * 0.2, [0.62, 0.48, 0.3], 2.4, 5)
	_up_pose(a, 0); up_list.append(a)

func tower_up_pulse(t: Tower) -> void:
	if t.model.is_empty() or tower_up_busy(t): return
	for a in up_list: if a.t == t and a.pulse: return
	up_list.append({"t": t, "m": t.model, "pulse": true, "k": 0.0, "sc": (t.model.group as Node3D).scale.x})

## run f when the tower being built stands (or now)
func tower_up_on_land(t: Tower, f: Callable) -> void:
	for a in up_list: if a.t == t and not a.pulse and not a.landed: a.fx.append(f); return
	f.call()

func _up_pose(a: Dictionary, k: float) -> void:
	var m: Dictionary = a.m; var g: Node3D = m.group; var sc: float = a.sc
	if a.pulse:
		var u := clampf(k / TOWER_UP.pulse, 0, 1); var s := 0.075 * sin(PI * minf(1, u * 1.6)) * (1 - u)
		g.scale = Vector3(sc * (1 + s), sc * (1 + s * 1.5), sc * (1 + s)); return
	var old: Dictionary = a.old
	if old.size():   # the old body: a shudder, then down into the ground
		var u := clampf(k / TOWER_UP.sink, 0, 1); var e := u * u * (3 - 2 * u); var j := (1 - e) * 0.07 * sin(k * 74)
		(old.group as Node3D).position = Vector3(a.t.x + j, a.oy - a.H * 1.05 * e, a.t.z - j * 0.7)
		if u >= 1: Tower.free_model(old); a.old = {}
	# the new form: whole and stiff, screwed up out of the earth as on a lift; it stops hard (_up_land) and shivers itself still
	var v := clampf((k - a.s0) / a.rise, 0, 1); var q := clampf(v / UP_STOP, 0, 1); var up := 1 - pow(1 - q, 2.2)
	var r := maxf(0, v - UP_STOP) / (1 - UP_STOP); var s2 := 0.03 * sin(r * 15.0) * (1 - r) * (1 - r)
	g.visible = v > 0
	g.position.y = a.y0 - (1 - up) * m.topY * 1.05
	g.scale = Vector3(sc * (1 + s2 * 0.5), sc * (1 - s2), sc * (1 + s2 * 0.5))
	g.rotation.y = a.ry + (1 - up) * 0.8
	var step := int(q * 4)
	if v > 0 and q < 1 and step != int(a.get("puff", -1)):   # earth thrown aside as it comes
		a.puff = step
		var gy := KsU.ground_y(a.t.x, a.t.z)
		for i in 3:
			var h := randf() * TAU
			KsU.fx(&"smoke", [a.t.x + cos(h) * 2.4, gy + 0.3, a.t.z + sin(h) * 2.4, 2, 1.6, [0.5, 0.44, 0.35], 0.4, 1.1, 0.8])

func tower_up_update(dt: float) -> void:
	if up_list.is_empty(): return
	for a in up_list:
		if a.t.model != a.m or not a.t.form: _up_finish(a); a.done = true; continue
		a.k += dt; _up_pose(a, a.k)
		if not a.pulse and not a.landed and a.k >= a.s0 + a.rise * UP_STOP:
			a.landed = true
			_up_land(a)
			KsU.shake(0.18, a.t.x, a.t.z); KsU.sfx("cannonBig", {"x": a.t.x, "z": a.t.z, "r": 2}); Bus.emit("towerLanded", a.t)
			for f in a.fx: f.call()
			a.fx.clear()
		if a.k >= (TOWER_UP.pulse if a.pulse else a.s0 + a.rise): _up_finish(a); a.done = true
	up_list = up_list.filter(func(a): return not a.get("done", false))

## it stands: a thump of dust round its foot, sparks, gears, a crack in the ground (V6.2 TowerUp.land)
func _up_land(a: Dictionary) -> void:
	var t: Tower = a.t; var gy := KsU.ground_y(t.x, t.z); var H := float(a.m.get("topY", 6.0)); var R0 := 2.6 + H * 0.18
	var F: Variant = KsU.node("FX")
	if F:
		for i in 18:
			var q := i / 18.0 * TAU + randf() * 0.3
			F.alpha.add(t.x + cos(q) * R0, gy + 0.3, t.z + sin(q) * R0, cos(q) * 4.5, 0.8 + randf(), sin(q) * 4.5, 1.1, 0.8, 2.6, [0.56, 0.5, 0.42], 0.45, null, -0.3, 1.5, 0, randf() * 6, 0.3)
		for i in 5: F.gears.add(t.x, gy + H * 0.3, t.z, (randf() - 0.5) * 6, 3 + randf() * 4, (randf() - 0.5) * 6, 0.18 + randf() * 0.16, [0.7, 0.55, 0.32], 2.2, 5)
	KsU.fx(&"sparks", [t.x, gy + H * 0.4, t.z, 18, 7, [4, 2.8, 1.2], 0.5, 0.08])
	KsU.gnd(&"mark", ["crack", t.x, t.z, R0 * 1.1, {"life": 10}]); KsU.fx(&"light", [t.x, gy + H * 0.6, t.z, 9, [3.2, 2.6, 1.6], 0.22, 1])

func _up_finish(a: Dictionary) -> void:
	if a.get("old", {}).size(): Tower.free_model(a.old); a.old = {}
	var m: Dictionary = a.m
	if m.size() and is_instance_valid(m.group):
		var g: Node3D = m.group
		g.visible = true; g.scale = Vector3.ONE * a.sc
		if not a.pulse: g.position.y = a.y0; g.rotation.y = a.ry
	if not a.pulse and not a.landed:
		a.landed = true
		for f in a.fx: f.call()
		a.fx.clear()
