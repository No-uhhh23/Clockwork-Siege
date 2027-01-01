extends "res://tests/coop_menu_test.gd"
## Co-op: one dare for two captains and one purse. The friend's steps count, it is paid once, late, wrong and repeated claims count for nothing,
## and an untouched castle pays the host's amount on both screens.
##   T=coop_dares_test tools/net/coop_menu.sh DIR
var paid := []          # every dare that rang here
func D() -> Object: return G.dares
func dare(id: String, need: int, w: int) -> void:
	D()._drop(); D().id = id; D().need = need; D().pay = 1000; D()._wave = w; D()._tell()
func listen() -> void:
	B.get_node("/root/Bus").on("dareDone", func(i = null, p = null, _c = null): paid.append([i, p]))

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line(); mark("hosting"); await sync("waits")
	await set_up_field(); listen(); D()._offer(4, 100.0); var first: Array = D().state(); ok(first[0] != "", "no dare")
	await until(func(): return M.live, "the friend", 60); await frames(20)
	write("pay", first[3]); mark("offer"); await sync("offer")
	var keep: Object = E.spawn("ne", B.paths[0], 5.0, 0.0, {"hp_mul": 1e6}); keep.spd_mul = 0.01   # (a wave without foes ends at once)
	B.wave = 6; B.state = "wave"; B.wave_data = {"w": 6}; B.between_t = 1e9
	# three towers between them: he strikes from two, the host from one of the same and a third
	dare("hop", 3, 6); L.gold = 0.0; mark("hop"); await sync("hop"); await wait(0.8); ok(D().have == 2, "his towers: %d" % D().have)
	D()._step(0); ok(D().have == 2, "one tower twice"); D()._step(2); ok(D().done and paid.size() == 1, "not done")
	ok(L.gold >= 1000.0 and L.gold < 1100.0, "paid %s" % L.gold); mark("hopped"); await sync("hopped"); await wait(0.5); ok(L.gold < 1100.0 and paid.size() == 1, "paid again: %s" % L.gold)
	# he does the last step himself, then again and again
	dare("seat", 3, 6); L.gold = 0.0; mark("seat"); await sync("seat"); await wait(0.8); ok(D().done and paid.size() == 2, "his steps don't count: %s" % [D().state()]); ok(L.gold >= 1000.0 and L.gold < 1100.0, "paid %s" % L.gold)
	# rubbish, a dare that isn't running, another wave, after the wave
	dare("parry", 1, 6); L.gold = 0.0; mark("wrong"); await sync("wrong"); await wait(0.8); ok(D().have == 0 and not D().done, "a wrong claim counted: %s" % [D().state()])
	B.state = "between"; mark("late"); await sync("late"); await wait(0.8); ok(D().have == 0, "a late claim counted"); ok(L.gold < 100.0, "gold for nothing: %s" % L.gold)
	# a foe he breaks himself, with his own sword
	B.state = "wave"; dare("plunge", 1, 6); L.gold = 0.0
	var e: Object = E.spawn("ne", B.paths[0], maxf(0.0, B.paths[0].L - 60.0), 0.0, {"hp_mul": 1.0}); write("uid", e.uid & 0xffff); mark("foe"); await sync("foe"); await wait(0.8); ok(D().done, "his jump attack doesn't count"); ok(not e.alive, "it lives")
	# the castle untouched, then touched
	for i in 2:
		var S: Dictionary = B.stats; B.wave = 6; B.state = "wave"; G.feats._wave_new(); S.kills = int(S.get("kills", 0)) + 5; S.gold = float(S.get("gold", 0.0)) + 1000.0
		if i == 1: S.batter = float(S.get("batter", 0.0)) + 10.0
		M.link.say("wave", [6, B.wave_data]); await wait(1.0); L.gold = 0.0
		root.get_node("Bus").emit("waveClear", 6); print("   untouched %d: host's purse %s" % [i, L.gold]); ok(L.gold >= 80.0 and L.gold < 95.0 if i == 0 else L.gold < 1.0, "purse %s" % L.gold)
		B.state = "between"; M.link.say("prep", [7, {"w": 7}]); write("held%d" % i, int(L.gold)); mark("held%d" % i); await sync("held%d" % i); await wait(0.5); ok(L.gold < 95.0, "paid twice: %s" % L.gold)
	# the golden ram: he breaks one, one slips away; the same on both screens, the host's purse counts
	var R: Object = G.gold_ram; R.on = true; B.wave = 9; B.state = "wave"; M.link.say("wave", [9, B.wave_data]); await wait(0.5); R._earned = 500.0; R._due = -1.0
	root.get_node("Captain").x = 150.0; R.let_out(); ok(R.e != null, "no ram"); L.gold = 0.0; mark("ram"); await sync("ram", 60); await wait(0.8); ok(R.broken == 1 and R.e == null, "his blow did not break it here"); print("   the ram: host broken %d, slipped %d" % [R.broken, R.slipped])
	R.let_out(); var r: Object = R.e; mark("ram2"); await sync("ram2"); R._stay = 3.0; await until(func(): return R.e == null, "it slips away", 30); ok(R.slipped == 1, "slipped %d" % R.slipped); mark("slip"); await sync("slip")
	# the friend's last blow ends the wave: it still counts, the next dare comes a moment later
	for q in E.list.duplicate(): q.alive = false
	B.between_t = 1e9; B.wave = 7; B.state = "wave"; M.link.say("wave", [7, B.wave_data]); B.next_wave = {"w": 8}; D()._late = []; dare("plunge", 1, 7); L.gold = 0.0; paid.clear()
	var z: Object = E.spawn("ne", B.paths[0], maxf(0.0, B.paths[0].L - 60.0), 0.0, {"hp_mul": 1.0}); write("uid2", z.uid & 0xffff); mark("last"); await until(func(): return B.state != "wave", "the wave's end", 10)
	await wait(1.0); ok(paid.size() == 1 and L.gold >= 1000.0, "his last blow doesn't count: %s, gold %s" % [paid, L.gold]); await wait(1.2); ok(D()._late.is_empty() and not D().done and D().id != "plunge" or D()._wave == 8, "the next dare: %s" % [D().state()]); mark("lastk"); await sync("last")
	Net.rival = self; ok(not D()._live() and not G.feats._live(), "in Rival Castles"); Net.rival = null
	mark("end"); await sync("end")

func join() -> void:
	await sync("hosting", 90); press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join")
	await until(func(): return says("choosing a battle"), "waiting panel", 20); M = Net.co; bad_line(); mark("waits"); await until(func(): return M.live, "the battle", 60); listen()
	await sync("offer"); await until(func(): return D().id != "" and D().pay == read("pay"), "the host's dare", 5); mark("offer")
	await sync("hop"); await until(func(): return D().id == "hop", "hop", 5); await until(func(): return B.state == "wave" or true, "", 1); B.state = "wave"; B.wave = 6
	for p in [0, 0, 1, 1]: D()._step(p)
	mark("hop"); await sync("hopped"); await until(func(): return D().done, "done here", 5); ok(paid == [["hop", 1000]], "rang %s" % [paid]); D()._step(2); D().done = false; D()._seats.clear(); D()._step(1); mark("hopped")
	await sync("seat"); await until(func(): return D().id == "seat", "seat", 5); for i in 9: D()._step()
	await until(func(): return D().done, "his own done", 5); D().done = false; D()._step(); mark("seat")
	await until(func(): return L.gold >= 1000.0, "the pay in his purse", 5)
	await sync("wrong"); for a in [["seat", 6, -1], ["parry", 5, -1], ["parry", 6, 9999], ["nonsense", 6, 0], ["parry", 6], ["parry", "x", 1]]: M.link.say("ask", ["dare", a])
	mark("wrong"); await sync("late"); M.link.say("ask", ["dare", ["parry", 6, -1]]); mark("late")
	await sync("foe"); var u := read("uid"); await until(func(): return M.by_id.has(u), "the foe"); var e: Object = M.by_id[u]; var C := root.get_node("Captain")
	C.x = e.x; C.z = e.z; C.act = {"kind": "plunge", "t": 0.0}; E.damage(e, 1e6, "true", C.src); await wait(0.3); C.act = null; mark("foe")
	for i in 2:
		await sync("held%d" % i); await wait(0.6); var g: int = G.feats.host_paid; print("   untouched %d: told %d" % [i, g]); ok(g == read("held%d" % i), "told %d" % g); ok(L.gold < 95.0, "purse %s" % L.gold); mark("held%d" % i)
	var R: Object = G.gold_ram; R.on = true; await sync("ram"); await until(func(): return R.e != null, "the ram here", 5); await wait(0.6); var gone := 0.0
	while R.e != null and gone < 40.0: E.damage(R.e, 1e6, "true", root.get_node("Captain").src); gone += 0.3; await wait(0.3)
	ok(R.broken == 1 and gone > 8.0, "broken here %d after %.0f s" % [R.broken, gone]); mark("ram")
	await sync("ram2"); await until(func(): return R.e != null, "the next one", 5); mark("ram2"); await wait(1.0); ok(absf(R.v) > 6.0, "it runs here at %.1f" % R.v); await sync("slip", 40); await wait(0.5); ok(R.e == null and R.slipped == 1 and R.broken == 1, "here: broken %d, slipped %d" % [R.broken, R.slipped]); print("   the ram: friend broken %d, slipped %d" % [R.broken, R.slipped]); mark("slip")
	paid.clear(); await sync("last"); u = read("uid2"); await until(func(): return M.by_id.has(u) and D().id == "plunge", "the last foe"); await wait(0.3); e = M.by_id[u]
	C.act = {"kind": "plunge", "t": 0.0}; E.damage(e, 1e6, "true", C.src); await wait(0.6); C.act = null; ok(paid.size() == 1, "his last blow rings here: %s" % [paid]); await sync("lastk"); await wait(0.4); ok(D().pay != 1000, "the next dare here: %s" % [D().state()]); mark("last")
	await sync("end"); mark("end")
