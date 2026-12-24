extends SceneTree
## Two vows do what their cards say (until Dec 24 neither did): the weavers' black suns fall, hellfire spreads. Then what each vow of those towers does in 20 s to a crowd on its road, to compare.
##   godot --headless --fixed-fps 60 --path . --script tests/vow_words_test.gd
const DT := 1.0 / 30.0
var B: Node; var E: Node; var C: Node; var TW: Node; var U: Node; var T: Dictionary; var V: Dictionary
var bad := 0

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: bad += 1

func tower(form: String, vow: String) -> Tower:
	TW.clear(); E.clear(); C.clear()
	var P: GamePath = B.paths[0]; var o := GamePath.Out.new(); P.at(P.L * 0.6, 0.0, o)
	var x := o.x - o.tz * 6.0; var z := o.z + o.tx * 6.0
	var t: Tower = TW.create({"x": x, "z": z, "y": KsU.ground_y(x, z)}); var way: Array = [form]
	while T[way[0]].get("parent"): way.push_front(T[way[0]].parent)
	for id in way: t.choose(id)
	if vow != "": t.choose(vow)
	return t

func foes(n: int, gap := 1.2, hp := 1e7) -> Array:
	var P: GamePath = B.paths[0]; var out := []
	for i in n:
		var e: Foe = E.spawn("hitsuji", P, P.L * 0.6 - n * gap * 0.5 + i * gap, ((i % 3) - 1) * 0.9, {"hp_mul": 1.0, "spd_mul": 0.01, "grown": true})
		e.max_hp = hp; e.hp = hp; out.append(e)
	return out

func run(sec: float, on_step := Callable()) -> void:
	for i in int(sec / DT):
		E.step(DT) if E.has_method("step") else E.update(DT)
		C.update(DT); U.update(DT) if U.has_method("update") else null; TW.update(DT)
		if on_step.is_valid(): on_step.call()

func _init() -> void:
	await process_frame
	B = root.get_node("Battle"); E = root.get_node("Enemies"); C = root.get_node("Combat"); TW = root.get_node("Towers"); U = root.get_node("Units")
	T = root.get_node("KsData").table("towers"); V = root.get_node("KsData").table("vows")
	C.E = E; C.auto_tick = false; TW.auto_tick = false; U.auto_tick = false; root.get_node("Possess").auto_tick = false; B.manual = true
	seed(5); B.start(1)
	# the weavers' black suns
	var sun: String = V.keys().filter(func(k): return V[k].get("fx") is Dictionary and V[k].fx.has("unitSun"))[0]
	var t := tower(V[sun].form, sun); foes(24); var most := [0]
	run(14.0, func(): most[0] = maxi(most[0], TW.black_sun.drops.size()))
	check(most[0] > 0, "%s: a black sun falls (%d at once)" % [V[sun].name, most[0]])
	# hellfire
	t = tower("kagutsuchi", "gouka"); var L := foes(12, 2.0); C.burn(L[0], 5.0, 3.0, t); t.cd = 99.0
	run(0.7, func(): t.cd = 99.0)
	check(L[1].burn_t > 0.0 and L[1].burn_src == t, "Hellfire: the fire passes on to the foe beside")
	run(3.0, func(): t.cd = 99.0)
	check(L.filter(func(e): return e.burn_t > 0.0).size() >= 5, "and on down the road (%d of 12 burn)" % L.filter(func(e): return e.burn_t > 0.0).size())
	# beside their sisters
	for f in [V[sun].form, "kagutsuchi"]:
		var s := "  %-11s" % f
		for w in T[f].vows + (["kokuu-"] if f == V[sun].form else ["gouka-"]):   # (the last: the vow as it was, without the part that was missing)
			var sum := 0.0; var v: String = w.trim_suffix("-")
			for k in 3:
				seed(20 + k); t = tower(f, v); foes(24)
				if w != v: t.fx = t.fx.duplicate(); t.fx.erase("unitSun"); t.fx.erase("burnSpread")
				t.dmg_total = 0.0; run(20.0); sum += t.dmg_total
			s += "  %s %.0f" % [w, sum / 60.0]
		print(s, "  (damage a second, 24 foes)")
	print("VOW WORDS ", "PASS" if bad == 0 else "FAIL"); quit(bad)
