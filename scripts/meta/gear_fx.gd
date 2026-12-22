extends Node
## Autoload `GearFX` (V6.2 section 26, batch 15/19/30): what the captain's gear abilities DO in a fight. Armory holds the gear and
## sums the powers (Armory.power(key)); this runs them. Captain calls: update(C, dt) every step on foot, hurt(C, d, src) -> the
## multiplier on a blow (thorns, spikes, retort, aegis...), hit(C, e, dmg, crit, A) on each of his cuts, kill(C, e), swing(C, yaw)
## (Shockcut), dodge(C, x0, z0) (Thunder Dash), land(C) after a leap (Featherfall), dmg_mul() (Soul Reap), waves(C, yaw) and
## wave_ground(C, x, z) (Twin Waves / Dragon's Breath). V6.2's names in snake_case, every number and effect kept.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

var trail: Array = []
var soul: Array = []
var mines: Array = []
var hits := 0
var swings := 0
var kills := 0
var ret_t := 0.0
var static_t := 0.0
var raijin_t := 0.0
var sprint_d := 0.0
var aegis := 0.0
var jugg_t := 0.0
var spike_t := 0.0
var surge_cd := 0.0
var mine_t := 0.0
var _was_run := false
var _tx := 1e9
var _tz := 1e9
var _tt := 0.0
var _ta := 0.0
var _later: Array = []   # [t, Callable] (V6.2 FX.after, on sim time)

func _ready() -> void:
	Bus.on("battleStart", func(_a = null, _b = null, _c = null): reset())

func A(k: String) -> bool:
	var ar := KsU.node("Armory")
	return ar != null and ar.has_method("power") and float(ar.power(k)) > 0.0

func reset() -> void:
	trail.clear(); mines.clear(); soul.clear(); _later.clear()
	hits = 0; swings = 0; kills = 0
	ret_t = 0.0; static_t = 0.0; raijin_t = 0.0; sprint_d = 0.0; aegis = 0.0; surge_cd = 0.0; _was_run = false

func _src(C: Node) -> Variant: return C.strike_src() if C.has_method("strike_src") else C
func _dmg(C: Node) -> float:
	var d := float(C.get("dmg_base")) if C.get("dmg_base") else 0.0
	return d if d > 0.0 else 20.0
func _t() -> float:
	var G := KsU.node("Game")
	return float(G.sim_t) if G and "sim_t" in G else Time.get_ticks_msec() / 1000.0
func _after(d: float, f: Callable) -> void: _later.append([d, f])
func _E() -> Node: return KsU.node("Enemies")
func _ty(e: Variant) -> float: return e.y + float(KsU.dk(e, "center", 1.0)) * KsU.f(e, &"scale", 1.0)
func _near(x: float, z: float, r: float) -> Array:
	var E := _E()
	return E.in_radius(x, z, r) if E else []
func _hurt(e: Variant, d: float, dt_: String, src: Variant) -> void:
	var E := _E()
	if E and KsU.alive(e): E.damage(e, d, dt_, src, {})
func _stun(e: Variant, t: float) -> void:
	var Cb := KsU.combat()
	if Cb and Cb.has_method("stun") and KsU.alive(e): Cb.stun(e, t)

func zap_fx(x: float, y: float, z: float, e: Variant, col: Array = [1.6, 2.6, 4.2]) -> void:
	var ty := _ty(e)
	KsU.fx(&"lightning", [x, y, z, e.x, ty, e.z, col, 0.1, 0.18]); KsU.fx(&"glow", [e.x, ty, e.z, 1.6, col, 0.2])

## a bolt out of the sky onto e
func bolt(C: Node, e: Variant, k: float) -> void:
	if not KsU.alive(e): return
	var ty := _ty(e)
	KsU.fx(&"lightning", [e.x + (randf() - 0.5) * 3, ty + 26, e.z + (randf() - 0.5) * 3, e.x, ty, e.z, [2.4, 3.0, 4.6], 0.22, 0.24])
	KsU.fx(&"ring", [e.x, e.y + 0.2, e.z, 2.6, [2.2, 2.8, 4.2], 0.4, 1]); KsU.fx(&"glow", [e.x, ty, e.z, 3, [2.6, 3, 4.4], 0.25])
	_hurt(e, _dmg(C) * k, "magic", _src(C)); _stun(e, 0.3)
	KsU.sfx("thunder", {"x": e.x, "z": e.z})

func blast(C: Node, r: float, k: float, stun: float, col: Array) -> void:
	var src = _src(C)
	var d := _dmg(C) * k
	for e in _near(C.x, C.z, r):
		_hurt(e, d, "blast", src)
		if stun: _stun(e, stun)
	KsU.fx(&"ring", [C.x, C.y + 0.3, C.z, r, col, 0.45, 1.3]); KsU.fx(&"glow", [C.x, C.y + 1.2, C.z, r * 0.8, col, 0.25])

# ------------------------------------------------------------------------------------------------- every step (on foot)
func update(C: Node, dt: float) -> void:
	var i := 0
	while i < _later.size():
		_later[i][0] -= dt
		if _later[i][0] <= 0.0:
			var f: Callable = _later[i][1]; _later.remove_at(i); f.call()
		else: i += 1
	if C.get("pilot") != null or not C.alive(): return
	var T: float = float(C.sim_t) if "sim_t" in C else _t()   # his own clock: last_hurt_t / combat_t are on it
	var E := _E()
	# Soul Reap stacks fade
	soul = soul.filter(func(s): return s >= T)
	# Aegis refills after 12 s without a blow
	if A("aegis"):
		if T - float(C.last_hurt_t) > 12: aegis = C.hp_max * 0.25
	else: aegis = 0.0
	# Second Wind
	if A("secondWind") and T - float(C.last_hurt_t) > 3 and T - float(C.combat_t) > 3: C.hp = minf(C.hp_max, C.hp + C.hp_max * 0.03 * dt)
	var mvx := float(C.get("mvx")) if C.get("mvx") != null else 0.0
	var mvz := float(C.get("mvz")) if C.get("mvz") != null else 0.0
	var run: bool = C.get("ctl") and C.get("sprinting") and KsU.hyp(mvx, mvz) > 6
	# batch 19: Sprint Surge: breaking into a sprint kicks off a short burst of speed
	if run and not _was_run and A("surge") and T >= surge_cd:
		C.set_meta("surge_t", T + 2); surge_cd = T + 6
		KsU.fx(&"ring", [C.x, C.y + 0.2, C.z, 2.2, [2.2, 2.6, 2.4], 0.3, 1]); KsU.sfx("dodge", {"x": C.x, "z": C.z, "possessed": true})
	_was_run = run
	if float(C.get_meta("surge_t", 0.0)) > T and randf() < dt * 40:
		KsU.fx(&"add", [C.x + (randf() - 0.5) * 0.6, C.y + 0.2 + randf() * 1.2, C.z + (randf() - 0.5) * 0.6, -mvx * 0.3, 0.4, -mvz * 0.3, 0.3, 0.22, 0.05, [2.4, 2.4, 2.0], 0.5])
	# batch 19: Powder Trail: sprinting with foes close by drops powder mines; a foe that steps on one sets it off
	if run and A("powderMines") and T > mine_t and E and E.find(C.x, C.z, 9, "close", {"ground": true}):
		mine_t = T + 1.2
		mines.append({"x": C.x, "z": C.z, "y": KsU.ground_y(C.x, C.z), "t": T + 12})
		if mines.size() > 10: mines.pop_front()
	i = mines.size() - 1
	while i >= 0:
		var m: Dictionary = mines[i]
		i -= 1
		if m.t < T: mines.erase(m); continue
		if randf() < dt * 3: KsU.fx(&"glow", [m.x, m.y + 0.15, m.z, 0.5, [3.2, 1.6, 0.5], 0.2])   # a fizzing fuse
		if not (E and E.find(m.x, m.z, 1.3, "close", {"ground": true})): continue
		mines.erase(m)
		var src = _src(C)
		for e in _near(m.x, m.z, 3.2):
			_hurt(e, _dmg(C) * 1.6, "blast", src); _stun(e, 0.4)
		KsU.fx(&"ring", [m.x, m.y + 0.2, m.z, 3.2, [3.6, 2, 0.8], 0.4, 1.2]); KsU.fx(&"fire", [m.x, m.y + 0.4, m.z, 6, 1.4, 0.6])
		KsU.fx(&"smoke", [m.x, m.y + 0.5, m.z, 3, 1.2, [0.4, 0.38, 0.35], 0.6, 1.4, 1])
		KsU.sfx("boom", {"x": m.x, "z": m.z})
	if run and A("stormTrail"):
		if KsU.hyp(C.x - _tx, C.z - _tz) > 1.4:
			_tx = C.x; _tz = C.z
			trail.append({"x": C.x, "z": C.z, "y": C.y, "t": T + (3.2 if A("charged") else 1.8), "hit": {}})
			if trail.size() > 48: trail.pop_front()
	if run and A("raiju"):
		sprint_d += KsU.hyp(mvx, mvz) * dt
		if sprint_d > 25:
			sprint_d = 0.0
			var e = E.find(C.x, C.z, 22, "close", {"detect": true}) if E else null
			if e: bolt(C, e, 4)
	if trail.size():
		var k := 0.7 if A("charged") else 0.35
		var src = _src(C)
		_tt -= dt
		var tick := _tt <= 0.0
		if tick: _tt = 0.25
		_ta -= dt
		var arcs := _ta <= 0.0
		if arcs: _ta = 0.06
		trail = trail.filter(func(p): return p.t >= T)
		if arcs:
			# batch 30: ONE thin, continuous ground channel through the sparks, broken where they are far apart, fading by age
			var run0 := 0
			for j in range(1, trail.size() + 1):
				var p: Variant = trail[j] if j < trail.size() else null
				var q: Dictionary = trail[j - 1]
				if p == null or KsU.hyp(p.x - q.x, p.z - q.z) > 3.4:
					_flush_arc(run0, j - 1, T); run0 = j
		if tick:
			for p in trail:
				for e in _near(p.x, p.z, 1.6):
					if p.hit.has(e): continue
					p.hit[e] = true
					_hurt(e, _dmg(C) * k, "magic", src); zap_fx(p.x, p.y + 0.2, p.z, e)
					if A("fujin"): _stun(e, 0.4)
					if A("chainTrail") and KsU.combat(): KsU.combat().chain(src, e, 1, _dmg(C) * k, 6, 0.9, "magic", {}, {}, true)
	# Juggernaut: sprinting into rams bowls them over
	if run and A("juggernaut"):
		jugg_t -= dt
		if jugg_t <= 0.0:
			jugg_t = 0.15
			for e in _near(C.x, C.z, 2.2):
				if e.boss or float(KsU.g(e, &"_jug", 0.0)) > T: continue
				KsU.s(e, &"_jug", T + 0.8)
				_hurt(e, _dmg(C) * 0.8, "melee", _src(C))
				if KsU.combat() and KsU.combat().has_method("knock"): KsU.combat().knock(e, 2)
				_stun(e, 0.5)
				KsU.fx(&"sparks", [e.x, e.y + 1, e.z, 6, 5, [3, 2.4, 1.4], 0.3, 0.08])
	# Static Field (+ Eye of the Storm under half health)
	if A("static"):
		static_t -= dt
		if static_t <= 0.0:
			static_t = 1.0
			var eye: bool = A("eye") and C.hp < C.hp_max * 0.5
			var n := 0
			for e in _near(C.x, C.z, 6.5 if eye else 4.5):
				n += 1
				if n > 11: break
				_hurt(e, _dmg(C) * (0.8 if eye else 0.4), "magic", _src(C)); zap_fx(C.x, C.y + 1.4, C.z, e)
			if n: KsU.sfx("zap", {"x": C.x, "z": C.z})
	# Oni Glare: rams that rush in freeze once
	if A("glare"):
		for e in _near(C.x, C.z, 5.5):
			if KsU.g(e, &"_glare", false) or e.boss: continue
			KsU.s(e, &"_glare", true); _stun(e, 0.7)
			KsU.fx(&"glow", [e.x, e.y + 1.5, e.z, 1.2, [4, 0.6, 0.3], 0.3])
	# Raijin's Crown
	if A("raijin"):
		raijin_t -= dt
		if raijin_t <= 0.0:
			var e = E.find(C.x, C.z, 25, "strong", {"detect": true}) if E else null
			raijin_t = 8.0 if e else 1.0
			if e: bolt(C, e, 6)
	if ret_t > 0.0: ret_t -= dt
	if spike_t > 0.0: spike_t -= dt

func _flush_arc(a: int, b: int, T: float) -> void:
	if b - a < 1: return
	var pts: Array = []
	for j in range(a, b + 1):
		var p: Dictionary = trail[j]
		if randf() < 0.08 and j > a and j < b: continue
		pts.append_array([p.x, p.y + 0.06, p.z])
	var f := clampf((float(trail[a].t) - T) / 0.8, 0.3, 1.0)
	KsU.fx(&"ground_arc", [pts, [1.5 * f, 2.3 * f, 4.4 * f], 0.085, 0.017, 0.6])
	if randf() < 0.35: KsU.fx(&"ground_arc", [pts, [0.6 * f, 1.0 * f, 2.2 * f], 0.07, 0.009, 0.2, 1])   # a fainter twin filament

# ------------------------------------------------------------------------------------------------- a blow lands on him
## returns the multiplier on the damage
func hurt(C: Node, d: float, src: Variant) -> float:
	if C.get("pilot") != null: return 1.0
	var m := 1.0
	if A("unbreakable"): m *= 0.9
	if A("dragonScale"): m *= 0.75
	var e: Variant = src if src is Foe and src.alive else null
	if e and A("thorns"): _hurt(e, d * (2.0 if A("dragonScale") else 1.0) * 1.2 + _dmg(C) * 0.05, "melee", _src(C))
	if A("spikes") and spike_t <= 0.0:
		spike_t = 2.0; blast(C, 3.2, 1, 0, [3, 2.6, 2.2]); KsU.fx(&"sparks", [C.x, C.y + 1, C.z, 14, 7, [3, 2.8, 2.4], 0.35, 0.08])
	if A("retort") and ret_t <= 0.0:
		var big := A("bigBlast")
		ret_t = 4.0 if big else 6.0
		blast(C, 6.0 if big else 4.0, 1.8 if big else 1.2, 0.8 if big else 0.25, [4, 2.4, 1.0])
		KsU.fx(&"explosion", [C.x, C.y + 1, C.z, 3.0 if big else 2.0, "blast"]); KsU.sfx("boom", {"x": C.x, "z": C.z, "possessed": true})
		if A("retortBolt"):
			var near := _near(C.x, C.z, 12)
			near.shuffle()
			for j in mini(3, near.size()):
				var e2 = near[j]
				_after(0.08 * j, func(): bolt(C, e2, 2.5))
	var dd := d * m
	if aegis > 0.0:
		var a := minf(aegis, dd)
		aegis -= a; dd -= a
		KsU.fx(&"ring", [C.x, C.y + 1, C.z, 1.6, [1.2, 2.4, 4], 0.2, 0.6])
		if dd <= 0.0: return 0.0
	return dd / maxf(1e-6, d)

# ------------------------------------------------------------------------------------------------- one of his cuts lands on e
func hit(C: Node, e: Variant, dmg: float, crit: bool, A0: Variant = null) -> void:
	if C.get("pilot") != null or e == null: return
	var src = _src(C)
	var Cb := KsU.combat()
	var first: bool = A0 is Dictionary and A0.get("first", false)
	if A("emberEdge") and KsU.alive(e) and Cb: Cb.burn(e, dmg * 0.25, 3, src)
	if A("bloodletter"): C.hp = minf(C.hp_max, C.hp + dmg * 0.04)
	if A("execute") and KsU.alive(e) and not e.boss:
		if e.warlord:
			if first: _hurt(e, dmg * 0.5, "melee", src)
		elif e.hp < e.max_hp * 0.18:
			_hurt(e, e.hp * 1.05 + 1, "melee", src); KsU.fx(&"text", [e.x, e.y + 2, e.z, "EXECUTE", "crit", 0.6])
	if A("spark") and crit:
		for e2 in _near(e.x, e.z, 2.6): _hurt(e2, dmg * 0.8, "blast", src)
		KsU.fx(&"explosion", [e.x, e.y + 1, e.z, 1.4, "fire"])
	if first:
		if A("cleave"):
			var n := 0
			for e2 in _near(e.x, e.z, 2.8):
				if e2 == e: continue
				n += 1
				if n > 6: break
				_hurt(e2, dmg * 0.45, "melee", src); KsU.fx(&"sparks", [e2.x, e2.y + 1, e2.z, 4, 4, [3, 3, 2.6], 0.25, 0.06])
		if A("phantom"):
			_after(0.16, func():
				if not KsU.alive(e): return
				_hurt(e, dmg * 0.5, "magic", src)
				var ty := _ty(e)
				KsU.fx(&"rib", [[e.x - 1, ty + 0.6, e.z, e.x, ty, e.z, e.x + 1, ty - 0.6, e.z], 0.08, [1.6, 2.6, 4], 0.16, true]))
		if A("thunderCall"):
			hits += 1
			if hits % 6 == 0: bolt(C, e, 3)
		if A("crown2") and KsU.alive(e) and Cb: Cb.chain(src, e, 4, dmg * 0.6, 9, 0.9, "magic", {}, {}, true)

func kill(C: Node, e: Variant) -> void:
	if C.get("pilot") != null: return
	var T: float = float(C.sim_t) if "sim_t" in C else _t()
	if A("soulReap"):
		soul.append(T + 8)
		if soul.size() > 10: soul.pop_front()
	if A("mending"): C.hp = minf(C.hp_max, C.hp + C.hp_max * 0.02)
	if A("wrath"):
		kills += 1
		if kills % 10 == 0:
			var x: float = e.x
			var z: float = e.z
			var y := KsU.ground_y(x, z)
			KsU.fx(&"explosion", [x, y + 1, z, 4, "fire"]); KsU.fx(&"fire", [x, y + 0.5, z, 18, 2.5, 1.2]); KsU.fx(&"ring", [x, y + 0.3, z, 6, [4.4, 1.8, 0.4], 0.6, 1.6])
			for e2 in _near(x, z, 6):
				_hurt(e2, _dmg(C) * 4, "fire", _src(C))
				if KsU.combat() and KsU.alive(e2): KsU.combat().burn(e2, _dmg(C) * 0.5, 3, _src(C))
			KsU.sfx("boomBig", {"x": x, "z": z}); KsU.shake(0.3)

func dmg_mul() -> float: return 1.0 + 0.03 * soul.size()

func swing(C: Node, _yaw: float) -> void:
	if C.get("pilot") != null: return
	if A("shockcut"):
		swings += 1
		if swings % 4 == 0:
			_after(0.12, func():
				blast(C, 5, 1.1, 0.6, [3.4, 3.2, 2.6]); KsU.sfx("quake", {"x": C.x, "z": C.z, "possessed": true}))

## the extra flame waves (Twin Waves) and their burning ground (Dragon's Breath)
func waves(_C: Node, yaw: float) -> Array:
	var out := [yaw]
	if A("twinWave"): out.append_array([yaw - 0.32, yaw + 0.32])
	return out

func wave_ground(C: Node, x: float, z: float) -> void:
	if not A("dragonBreath"): return
	for i in range(1, 5): _after(0.1 * i, func(): KsU.fx(&"fire", [x, KsU.ground_y(x, z) + 0.3, z, 4, 1.2, 0.8]))
	var src = _src(C)
	var d := _dmg(C) * 0.3
	for i in 6:
		_after(0.5 * i, func():
			for e in _near(x, z, 2.6):
				if KsU.combat(): KsU.combat().burn(e, d, 2, src))

func dodge(C: Node, x0: float, z0: float) -> void:
	if C.get("pilot") != null or not A("thunderDash"): return
	var zap := func(x: float, z: float) -> void:
		for e in _near(x, z, 4):
			_hurt(e, _dmg(C) * 1.5, "magic", _src(C)); zap_fx(x, C.y + 1, z, e); _stun(e, 0.3)
		KsU.fx(&"ring", [x, C.y + 0.3, z, 4, [1.8, 2.6, 4.4], 0.35, 1])
	zap.call(x0, z0)
	_after(0.3, func(): zap.call(C.x, C.z))
	KsU.sfx("zap", {"x": C.x, "z": C.z, "possessed": true})

func land(C: Node) -> void:
	if C.get("pilot") != null or not A("featherfall"): return
	blast(C, 6, 2, 0.6, [2.6, 3.2, 3.6]); KsU.fx(&"dust", [C.x, C.y, C.z, 12]); KsU.shake(0.25)
	KsU.sfx("quake", {"x": C.x, "z": C.z, "possessed": true})
