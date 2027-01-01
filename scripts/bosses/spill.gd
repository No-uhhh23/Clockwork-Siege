extends Node
## Autoload `Spill`: V6.2 batch 46 SPILL (game.js 45545-45611). The horde a great foe carries: once a boss, a heart warden or a
## titan is on the field it bursts open every quarter of its health (and leaks a few every SPILL.every s), and when it dies the
## rest pour out. Foes are flung out in arcs (Enemies' split-pop hop: em_*), growing as they fall, then charge.
## Battle already calls Spill.update(dt) during a wave and Spill.on_death(e) on every kill.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const FoeMath := preload("res://scripts/enemies/foe_math.gd")

var SPILL: Dictionary
var _st: Dictionary = {}   # Foe -> {on, n, q, t} (V6.2 e.spOn / spN / spQ / spT)
var _great: Array[Foe] = []; var _seen_id := 0   # the bosses, heart wardens and titans on the field; the next foe's number at the last look

func _ready() -> void:
	SPILL = KsData.table("spill")

func clear() -> void:
	_st.clear(); _great.clear(); _seen_id = 0

func n_of(w: int, mi: int) -> float: return clampf(9.0 + w * 0.32 + mi * 0.9, 10.0, 32.0)   # SPILL.n (a function in V6.2)

func kind(e: Variant) -> String:
	if e.boss: return "boss"
	if e.heart_boss: return "heart"
	if e.titan: return "titan"
	return ""

func _ok(d: Variant) -> bool:
	if not (d is Dictionary) or d.get("boss", false): return false
	var i := FoeWaves.sz_i(d)
	var tr: Dictionary = d.get("traits", {}) if d.get("traits") is Dictionary else {}
	return i >= 0 and i <= 3 and not tr.get("kite", false) and not tr.get("smoke", false) and not d.get("split") and not Enemies.TRAIN_MOBS.has(d.get("model", ""))

## the smallest walkers of the wave it came with (at most two kinds)
func types() -> Array:
	var B: Node = FoeMath.sys("Battle"); var E: Node = FoeMath.sys("Enemies")
	var wd: Dictionary = B.wave_data if B else {}
	var mi: int = B.map_idx if B else 0; var w: int = maxi(1, B.wave) if B else 1
	var L := []
	for g in wd.get("groups", []):
		var d: Variant = E.defs.get(g.id)
		if _ok(d) and not L.has(d): L.append(d)
	if L.is_empty():
		var lo: int = FoeWaves.size_win(mi, w).lo
		var W: Node = FoeMath.sys("Waves")
		for d in E.defs_list:
			if _ok(d) and absi(FoeWaves.sz_i(d) - lo) <= 1 and (W == null or not W._allow_on or W._allow.has(d.id)) and not L.has(d): L.append(d)
	if L.is_empty(): L = [E.defs.get("kohitsuji", E.defs_list[0])]
	L.sort_custom(func(a, b): return float(a.get("totalHp", a.hp)) < float(b.get("totalHp", b.hp)))
	return L.slice(0, 2)

func _s(e: Variant) -> Dictionary:
	if not _st.has(e): _st[e] = {"on": 0, "n": 0, "q": 3, "t": 0.0}
	return _st[e]

## e may be a Foe or a copy of the fields a burst needs (a body that already fell)
func burst(e: Variant, share: float, dying := false) -> int:
	var k := kind(e)
	if k == "" or e.path == null: return 0
	var B: Node = FoeMath.sys("Battle"); var E: Node = FoeMath.sys("Enemies")
	var st: Dictionary = e.st if e is Dictionary else _s(e)
	var perf: Node = FoeMath.sys("Perf")
	var lean: float = perf.lean_k() if perf and perf.has_method("lean_k") else 1.0
	var n := roundi(n_of(maxi(1, B.wave), B.map_idx) * share * float(SPILL.kind[k]) * lean)
	n = mini(n, mini(int(SPILL.max) - int(st.n), int(SPILL.alive) - E.list.size()))
	if n <= 0: return 0
	var wd: Dictionary = B.wave_data
	var T := types(); var d: Dictionary = e.def; var sc: float = e.scale
	var R := maxf(1.0, float(d.get("rad", 1.0)) * sc); var H := float(d.get("center", 0.8)) * sc
	var wall: bool = e.at_wall or e.s >= e.path.L - 14.0
	var s0: float = e.s - (R * 0.5 + 4.0 if wall else 0.0)
	for i in n:
		var td: Dictionary = T[0] if randf() < 0.72 else T[T.size() - 1]
		var side := 1.0 if i % 2 else -1.0
		var c: Foe = E.spawn(td.id, e.path, maxf(0.0, s0 + (randf() - (0.85 if wall else 0.4)) * (R * 1.6 + 5.0)), side * (R * 0.5 + randf() * (R * 0.8 + 3.2)),
			{"hp_mul": float(wd.get("hp_mul", e.hp_mul)) * float(SPILL.hp), "spd_mul": float(wd.get("spd_mul", 1.0)) * float(SPILL.spd), "grown": true})
		if c == null: continue
		c.set_meta("spilt", true); c.wave_idx = B.wave
		var a := randf() * TAU
		c.em_x = e.x + cos(a) * R * 0.45; c.em_z = e.z + sin(a) * R * 0.45; c.em_y = e.y + H * (0.7 + randf() * 0.6)
		c.x = c.em_x; c.y = c.em_y; c.z = c.em_z
		c.em_t = -float(SPILL.gap) * i * (0.4 if dying else 1.0); c.em_d = 0.62 + randf() * 0.3
		c.em_h = 1.6 + minf(6.0, H * 0.5) * (0.6 + randf() * 0.6); c.spawn_t = Enemies.SPLIT_POP.s0
	st.n += n
	var W: Node = FoeMath.sys("Waves")
	if W and W.siege: W.siege.sent += n
	fx(e, R, H, 1.5 if dying else share)
	return n

func fx(e: Variant, R: float, H: float, k: float) -> void:
	var cy: float = e.y + H
	for i in 6:
		var a := i / 6.0 * TAU + randf()
		KsU.fx(&"dir_sparks", [e.x + cos(a) * R * 0.6, cy, e.z + sin(a) * R * 0.6, cos(a), 0.5, sin(a), roundi(5 * k + 2), 8, [4, 1.8, 0.6], 0.5, 0.09])
	KsU.fx(&"smoke", [e.x, cy, e.z, roundi(6 * k + 3), R * 1.1, [0.62, 0.58, 0.54], 0.5, 1.5, 1.2])
	KsU.fx(&"glow", [e.x, cy, e.z, 3 + R * 2, [4, 1.6, 0.5], 0.3])
	var Bo: Node = FoeMath.sys("Bosses")
	if Bo: Bo._ring(e.x, e.y + 0.2, e.z, R * 1.5 + 3 * k, [3, 1.6, 0.7], 0.6, 1.4)
	KsU.shake(0.12 + 0.16 * k, e.x, e.z)
	KsU.sfx("plateBreak", {"x": e.x, "z": e.z, "size": "XXL"}); KsU.sfx("ramVoice", {"x": e.x, "z": e.z, "size": "XXL", "fam": e.def.get("fam", "")})

func start(e: Foe) -> void:
	var st := _s(e); st.on = 1; st.q = 3; st.t = float(SPILL.every)
	var B: Node = FoeMath.sys("Battle")
	if burst(e, 1.0) and not B.attract:
		var H: Node = FoeMath.sys("Hud")
		if H and H.get("root") and H.has_method("note"):
			H.note("%s · a horde pours out of it" % (e.bar_name if e.bar_name != "" else str(e.def.get("name", "The boss"))), "#ff7a4a")

func update(dt: float) -> void:
	var B: Node = FoeMath.sys("Battle"); var E: Node = FoeMath.sys("Enemies")
	if B == null or B.state != "wave": return
	var edge: float = World.PLAY.edge - 4.0 if FoeMath.sys("World") else 82.0
	# the great ones, in the order they came (not every foe of a surge looked at each step)
	if E.id_seq != _seen_id:   # (the new ones stand at the end of the list)
		var i: int = E.list.size() - 1
		while i >= 0 and (E.list[i] as Foe).uid >= _seen_id: i -= 1
		for j in range(i + 1, E.list.size()):
			var f: Foe = E.list[j]
			if f.boss or f.titan or f.heart_boss: _great.append(f)
		_seen_id = E.id_seq
	if _great.is_empty(): return
	_great = _great.filter(func(f: Foe) -> bool: return f.alive and E.list.has(f))
	for e in _great:
		if not e.alive: continue
		var st := _s(e)
		if not st.on:
			if sqrt(e.x * e.x + e.z * e.z) < edge: start(e)
			continue
		# every quarter of its health: the next burst (a blow that takes two quarters at once still gives one)
		var q := int(floor(clampf(e.hp / maxf(1.0, e.max_hp), 0.0, 0.999) * 4.0))
		if q < st.q:
			st.q = q; st.t = maxf(st.t, 5.0)
			if not e.titan or q == 1: burst(e, 1.0)
		else:
			st.t -= dt
			if st.t <= 0.0:
				st.t = float(SPILL.every) * (0.85 + randf() * 0.3); burst(e, float(SPILL.trickle))
	if _st.size() > 64:   # forget the dead
		for k in _st.keys():
			if not k.alive: _st.erase(k)

func on_death(e: Foe) -> void:
	var B: Node = FoeMath.sys("Battle")
	if kind(e) == "" or not _st.has(e) or not _st[e].on or not B.active or B.state != "wave": return
	var st: Dictionary = _st[e]
	st.n = mini(int(st.n), int(SPILL.max) - 10)
	_st.erase(e)
	var F: Node = FoeMath.sys("Frac")
	var G: Variant = F.fall(e) if F and F.get("on") and F.has_method("fall") else null
	if G == null:
		var S := _copy(e, st, e.x, e.z)
		burst(S, float(SPILL.death), true); return
	# batch 47: on its knees, over, and only then does it break open (what the burst needs is copied)
	var L: Dictionary = F.lie(e)
	var S := _copy(e, st, L.x, L.z)
	var Bo: Node = FoeMath.sys("Bosses")
	Bo.after(float(G[1]), func():
		if B.active and B.state == "wave": burst(S, float(SPILL.death), true))

func _copy(e: Foe, st: Dictionary, x: float, z: float) -> Dictionary:
	return {"boss": e.boss, "heart_boss": e.heart_boss, "titan": e.titan, "path": e.path, "def": e.def, "scale": e.scale, "at_wall": e.at_wall,
		"s": e.s, "st": st, "hp_mul": e.hp_mul, "x": x, "y": e.y, "z": z, "bar_name": e.bar_name}
