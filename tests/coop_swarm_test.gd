extends "res://tests/coop_menu_test.gd"
## Co-op: the swarm (Game.swarm) comes once, from the host; the friend hears the horn and its end, sees its foes, may fire one overdrive; nobody is hunted.
##   T=coop_swarm_test tools/net/coop_menu.sh DIR
var told := {}
func listen() -> void:
	for ev in ["swarm", "swarmBroken"]: B.get_node("/root/Bus").on(ev, func(n = null, _b = null, _c = null): told[ev] = told.get(ev, 0) + 1; told[ev + "_n"] = n)

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line(); mark("hosting"); await sync("waits")
	await set_up_field(); listen(); await until(func(): return M.live, "the friend", 60); await frames(20)
	var Sw: RefCounted = G.swarm; Sw.ask = true; B.map_idx = 2
	var keep: Object = E.spawn("ne", B.paths[0], 5.0, 0.0, {"hp_mul": 1e6}); keep.spd_mul = 0.01   # (a wave without foes ends at once)
	B.wave = 14; B.state = "wave"; B.wave_data = root.get_node("Waves").make(2, 14); B.between_t = 1e9; B.od_left = 0; mark("ready"); await sync("ready")
	Sw.call_in(); write("sent", Sw.sent); mark("horn"); ok(Sw.sent > 20 and told.get("swarm") == 1, "no swarm: %s" % [told]); await sync("horn")
	await wait(9.0); write("field", E.list.size()); ok(E.list.filter(func(e): return e.swarm).size() > Sw.sent * 0.5, "few came: %d" % E.list.size()); ok(Sw.hunters.is_empty(), "hunted"); mark("field"); await sync("field")
	await sync("od"); await wait(0.4); var one: Foe = E.list.filter(func(e): return e.swarm)[0]; ok(Sw.od_friend > B.total_time and Sw._soft.has(one), "his overdrive does not break it"); mark("od2")
	Sw.front = 9; B.spawners.clear(); for e in E.list.duplicate(): if e.swarm: E.damage(e, 1e12, "true", root.get_node("Captain").src)
	await wait(1.5); ok(told.get("swarmBroken") == 1, "not broken: %s left %d" % [told, Sw.left]); mark("broken"); await sync("broken"); mark("end"); await sync("end")

func join() -> void:
	await sync("hosting", 90); press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join")
	await until(func(): return says("choosing a battle"), "waiting panel", 20); M = Net.co; bad_line(); mark("waits"); await until(func(): return M.live, "the battle", 60); listen()
	await sync("ready"); B.od_left = 0; mark("ready"); await sync("horn"); await until(func(): return told.get("swarm") == 1, "the horn", 5)
	ok(told.get("swarm_n") == read("sent"), "told %s of %s" % [told.get("swarm_n"), read("sent")]); ok(B.od_left >= 1, "no overdrive for him"); mark("horn")
	await sync("field"); await wait(0.6); ok(E.list.size() > read("field") * 0.7, "he sees %d of %d" % [E.list.size(), read("field")]); ok(G.swarm.hunters.is_empty() and not G.swarm.up, "a second swarm of his own"); mark("field")
	root.get_node("Possess").od_t = 6.0; B.get_node("/root/Bus").emit("overdrive", null, "volley"); root.get_node("Possess").od_t = 0.0; mark("od"); await sync("od2")
	await sync("broken"); await until(func(): return told.get("swarmBroken") == 1, "its end", 5); ok(told.get("swarm") == 1, "heard twice"); mark("broken"); await sync("end"); mark("end")
