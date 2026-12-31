class_name DreadKeeper
extends RefCounted
## V6.2's Dread (game.js 23225-23290): about every 6th wave a few NOTORIOUS foes. The first time a kind is dread its strength
## is set from your towers (firstT s of an average tower's fire) and it keeps it; once it has grown easy a new kind comes.
## Reached as `Waves.dread`; saved with the run (save / restore).

var W: Node
var cur: Variant = null
var hp_of: Dictionary = {}
var met: Dictionary = {}
var reps: Dictionary = {}
var _k := ""
var _r: Variant = null
var _was := ""   # the wave whose dread was already counted when the battle was left: made up again, it is no meeting more

func _init(waves: Node) -> void:
	W = waves

func reset() -> void:
	cur = null; hp_of = {}; met = {}; reps = {}; _k = ""; _r = null; _was = ""

func save() -> Dictionary:
	return {"cur": cur, "hpOf": hp_of.duplicate(), "met": met.duplicate(), "reps": reps.duplicate(), "k": _k if _k != "" else _was}

func restore(o: Variant) -> void:
	reset()
	if o is Dictionary:
		cur = o.get("cur"); hp_of = o.get("hpOf", {}).duplicate(); met = o.get("met", {}).duplicate(); reps = o.get("reps", {}).duplicate(); _was = str(o.get("k", ""))

func _busy(mi: int, x: int) -> bool:
	var Wv: int = W.waves_of(mi)
	var G: Dictionary = W.GIANT
	var T: Dictionary = W.TITAN
	return x <= 3 or x == Wv or W.is_boss_wave(mi, x) or W.mid_boss(mi, x) != null \
		or (x <= Wv and (G.waves.has(float(x)) or T.waves.has(float(x)))) or (x > Wv and ((x - Wv) % 10 == 5 or (x - Wv) % 10 == 7))

func is_wave(mi: int, w: int) -> bool:
	var D: Dictionary = W.DREAD
	var Wv: int = W.waves_of(mi)
	var ev := int(D.every)
	if w > Wv: return (w - Wv) % ev == 3 and not _busy(mi, w)
	if w % ev == 0: return not _busy(mi, w)
	if w % ev == 1: return _busy(mi, w - 1) and not _busy(mi, w)
	return false

## What an average tower on the field deals a second.
func tower_dps() -> float:
	var t := FoeMath.sys("Towers")
	if t == null or not (t.get("list") is Array): return 0.0
	var s := 0.0
	var n := 0
	for tw in t.list:
		if not tw.get("form") or float(tw.get("dur")) <= 0.0 or not tw.has_method("god_dps"): continue
		var d: float = tw.god_dps()
		if d > 0.0: s += d; n += 1
	return s / n if n else 0.0

func pick(mi: int, w: int, Dd: float, hpW: float, wave_hp: float) -> Variant:
	var key := "%d:%d" % [mi, w]
	if _k == key: return _r
	var D: Dictionary = W.DREAD
	var tdps := tower_dps()
	var win: Dictionary = W.size_win(mi, w)
	var ok := func(d): return not W.is_air_or_smoke(d) and not Enemies.TRAIN_MOBS.has(d.model)
	var L: Array = W.roster(Dd + W.WAVE_BIG_REACH).filter(ok)
	if L.is_empty(): return null
	L.sort_custom(func(a, b): return a.totalHp > b.totalHp)
	var id: Variant = cur
	var fresh := false
	if id != null and (not W.ENEMY.has(id) or (tdps > 0.0 and hp_of.get(id, 0.0) < tdps * D.easyT)):
		id = null; cur = null
	if id == null:
		var want := clampf(tdps * D.firstT, wave_hp * 0.05, maxf(1.0, wave_hp * 2.0))
		var norm := func(c): return c.totalHp * hpW * D.scale
		var lo := mini(win.lo + 1, win.hi)
		var fit := L.filter(func(c): return norm.call(c) <= want / 1.2 and W.sz_i(c) >= lo)
		var bigs := L.filter(func(c): return W.sz_i(c) >= lo)
		var d: Dictionary = {}
		for c in fit:
			if not hp_of.has(c.id): d = c; break
		if d.is_empty(): d = fit[0] if fit.size() else (bigs[bigs.size() - 1] if bigs.size() else L[L.size() - 1])
		id = d.id; cur = id; fresh = not hp_of.has(d.id)
		if not met.has(id): met[id] = w
		hp_of[id] = maxf(maxf(want, norm.call(d) * 1.2), hp_of.get(id, 0.0))
	var dd: Dictionary = W.ENEMY[id]
	if key == _was and float(reps.get(id, 0)) > 0.0: reps[id] = int(reps[id]) - 1
	_was = ""
	var n := clampi(int(D.n0) + int(mi / 4) + int(reps.get(id, 0)), int(D.n0), int(D.nMax))
	reps[id] = int(reps.get(id, 0)) + 1
	_k = key
	_r = {"id": id, "n": n, "hp_mul": hp_of[id] / dd.totalHp, "scale": D.scale, "fresh": fresh, "name": "Dread " + str(dd.name)}
	return _r

func join(_mi: int, w: int) -> Variant:
	var D: Dictionary = W.DREAD
	var ids := hp_of.keys().filter(func(id): return W.ENEMY.has(id) and w - int(met.get(id, 0)) >= D.joinFrom)
	if ids.is_empty() or randf() > D.joinP: return null
	var id: String = ids[randi() % ids.size()]
	var d: Dictionary = W.ENEMY[id]
	var n := clampi(1 + int((w - int(met.get(id, w))) / D.joinEvery), 1, int(D.joinMax))
	return [{"id": id, "n": n, "hp_mul": hp_of[id] / d.totalHp, "scale": D.scale}]
