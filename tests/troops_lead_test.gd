extends SceneTree
## A warrior's step in C++ (KsTroops.think) against its reference (Units._think), from the same state with the same dice, for every way a squad can
## be led: by nobody, by the captain on foot, by his rally point (held or while the tower's overcharge runs), by a royal order; with foes near
## (untouchable life, so the two runs see the same field) and with none (the empty looks around).
##   godot --headless --render-thread safe --path . --script tests/troops_lead_test.gd -- [--steps=120] [--realm=4]
const FORMS := ["ryuga", "tenrai", "hiryu", "kaminari", "kokuu", "tensei", "kikanju", "nagashino", "gunrou", "onikiri"]
var n := 0; var bad := 0; var worst := {}
var props: Array[StringName] = []; var fprops: Array[StringName] = []

func _state(u: Object) -> Array:
	var a := []
	for p in props: a.append(u.get(p))
	return a

## every plain field of a record (KsUnit's and KsFoe's own, then the script's)
func _fields(o: Object) -> Array[StringName]:
	var out: Array[StringName] = []
	for x in o.get_property_list():
		if x.type in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL, TYPE_NIL, TYPE_STRING] and not x.usage & (PROPERTY_USAGE_CATEGORY | PROPERTY_USAGE_GROUP) and not x.name in ["script", "tower"]: out.append(StringName(x.name))
	return out

func _state2(e: Object) -> Array:
	if fprops.is_empty(): fprops = _fields(e)
	var a := []
	for p in fprops: a.append(e.get(p))
	return a

func _init() -> void:
	await process_frame
	var steps := 120; var realm := 4
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv[0] == "steps": steps = int(kv[1])
		if kv[0] == "realm": realm = int(kv[1])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var E := root.get_node("Enemies"); var U := root.get_node("Units"); var TW := root.get_node("Towers")
	var P := root.get_node("Possess"); var C := root.get_node("Captain"); var T: Dictionary = root.get_node("KsData").table("towers"); var V: Dictionary = root.get_node("KsData").table("vows")
	var S := root.get_node("Save"); S.data.story = {"intro": 2}; S.settings().intros = false; S.settings().tips = false; S.settings().quality = "low"; root.get_node("Perf").apply_settings()
	seed(5); G.start_battle(realm - 1, null)
	for i in 10: await process_frame
	G.paused = true
	if U._nat == null: print("LEAD no extension: nothing to compare"); quit(0); return
	E.clear(); var i := 0
	for p in root.get_node("World").plots:
		if p.tower == null: TW.create(p)
		var t: Tower = p.tower; t.choose("heisha", false)
		for id in _way(T, V, FORMS[i % FORMS.size()]): t.kp = 1e5; t.choose(id, false)
		t.enh = 6; t.compute_stats(); i += 1
	props = _fields(U.list[0])
	print("LEAD %d warriors, kinds %s" % [U.list.size(), TW.list.map(func(t): return t.st.units.type if t.st.get("units") else "-")])
	for how in ["free", "led", "rally", "royal", "far"]:
		var lead: Tower = TW.list[0]
		for st in steps:
			C.x = lead.x + sin(st * 0.02) * 9.0; C.z = lead.z + cos(st * 0.02) * 9.0; C.yaw = st * 0.02
			U.royal = {"x": C.x, "z": C.z, "t": 15.0, "mul": 1.5, "r": 12.0, "follow": true} if how == "royal" else null
			var on: bool = how in ["led", "rally"]
			KsU.s(C, &"cmd", lead if on else null); P.active = lead if on else null; lead.possessed = on
			KsU.s(P, &"rally_override", {"x": C.x, "z": C.z} if how == "rally" else null)
			if how == "far": E.clear()
			else:
				while E.list.size() < 60:
					var p: GamePath = B.paths[E.list.size() % B.paths.size()]
					var e: Foe = E.spawn(["kohitsuji", "ushi", "uma", "inu"][E.list.size() % 4], p, randf() * p.L * 0.9, randf_range(-2.0, 2.0), {"grown": true}); e.hp = 1e12; e.max_hp = 1e12
				if st % 20 == 0: for e: Foe in E.list: e.hp = 1e12
			B.gate = B.gate_max; E.update(1.0 / 60); root.get_node("Combat").update(1.0 / 60)
			if st % 3 == 0: _compare(U, TW, how)
			U.update(1.0 / 60)
			for t in TW.list: U.update_tower(t, 1.0 / 60)
		print("LEAD %-6s %d steps compared, %d differ" % [how, n, bad])
	print("LEAD foe fields %d, own %d" % [fprops.size(), props.size()]); print("LEAD ", "PASS" if bad == 0 and n > 2000 else "FAIL %s" % worst); quit(0 if bad == 0 and n > 2000 else 1)

## the way from the root to a form or vow
func _way(T: Dictionary, V: Dictionary, id: String) -> Array:
	var w := []
	while id != "heisha" and id != "":
		w.push_front(id); var up: String = V[id].get("form", V[id].get("parent", "")) if V.has(id) else T[id].get("parent", "")
		if up == "": for k in T: if id in T[k].get("vows", []): up = k
		id = up
	return w

func _compare(U: Node, TW: Node, how: String) -> void:
	U._see_world()
	for t: Tower in TW.list:
		if not t.st.get("units") is Dictionary: continue
		U._q_volley = false; U._squad(t); var P := root.get_node("Possess"); var manual: bool = t.possessed and P.active == t
		if not U._q_nat: bad += 1; worst["not in C++"] = how; continue
		for u: Unit in t.units + ([t.cap_unit] if t.cap_unit else []):
			if u.dead or u.t_spd <= 0.0 or (U._q_roam and not u.cap): continue
			U.follow_spot(u, t); if u.pace < 0: u.pace = 1.0   # (dice thrown once in a life)
			var s0 := _state(u); var h0 := u.held.duplicate(); var foe: Array = []
			var EL: Array = root.get_node("Enemies").list; var el := EL.duplicate()
			for e: Foe in el: foe.append(_state2(e))
			var out := []
			for nat in [true, false]:
				U._q_nat = nat; seed(n + 11); U.update_unit(u, t, 1.0 / 60, false, manual); U._q_nat = true
				out.append([_state(u), u.held.duplicate()])
				for k in props.size(): u.set(props[k], s0[k])
				u.held.assign(h0)
				for j in el.size(): for k in fprops.size(): el[j].set(fprops[k], foe[j][k])
				root.get_node("Combat").projs.clear()
			n += 1
			var d := {}
			for k in props.size():
				var a: Variant = out[0][0][k]; var b: Variant = out[1][0][k]
				if typeof(a) in [TYPE_FLOAT, TYPE_INT] and typeof(b) in [TYPE_FLOAT, TYPE_INT]:
					if absf(a - b) > 1e-6 and not (is_nan(a) and is_nan(b)): d[props[k]] = [a, b]
				elif not is_same(a, b) and not (typeof(a) >= TYPE_ARRAY or a is Dictionary or typeof(a) == TYPE_VECTOR3): d[props[k]] = [a, b]
			if out[0][1] != out[1][1]: d.held = [out[0][1].size(), out[1][1].size()]
			if d.size():
				bad += 1
				if worst.size() < 6: worst["%s %s cap %s" % [how, u.type, u.cap]] = d
