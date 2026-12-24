extends "res://tests/coop_menu_test.gd"
## Co-op: the host takes an omen; the friend is never asked, but the wave he sees and fights carries it, for him too, and it ends for both.
##   T=coop_omens_test tools/net/coop_menu.sh DIR
var Now: GDScript = load("res://scripts/game/omen_now.gd")
func U_() -> Node: return root.get_node("UI")

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line(); mark("hosting"); await sync("waits")
	await set_up_field(); await until(func(): return M.live, "the friend", 60); await frames(20)
	G.omens.ask = true; B.wave = 16; B.state = "between"; B.between_t = 1e9; B.next_wave = root.get_node("Waves").make(B.map_idx, 17)
	root.get_node("Bus").emit("prep", 17, B.next_wave, 1e9); M.link.say("prep", [17, B.next_wave]); await until(func(): return U_().choice_open, "the cards", 10)
	mark("cards"); await sync("cards"); G.omens.dealt = [2, 3]; U_()._choice_pick.call(0); await frames(3); ok(B.next_wave.get("omen") == "blade", "not on the wave"); mark("taken"); await sync("taken")
	B.start_wave(); M.link.say("wave", [17, B.wave_data]); await wait(0.5); ok(is_equal_approx(Now.tower, 0.67) and is_equal_approx(Now.gold, 1.4), "it doesn't hold here"); mark("wave"); await sync("wave")
	for e in E.list.duplicate(): e.alive = false
	B.spawners.clear(); B.state = "between"; root.get_node("Bus").emit("waveClear", 18); G.omens.id = ""; M.link.say("prep", [19, {"w": 19}]); await wait(0.5); ok(Now.tower == 1.0, "it stays here"); mark("over"); await sync("over")
	mark("end"); await sync("end")

func join() -> void:
	await sync("hosting", 90); press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join")
	await until(func(): return says("choosing a battle"), "waiting panel", 20); M = Net.co; bad_line(); mark("waits"); await until(func(): return M.live, "the battle", 60)
	var C := root.get_node("Captain"); G.omens.ask = true
	await sync("cards"); await wait(2.0); ok(not U_().choice_open, "the friend is asked too"); C.refresh_stats(); var base: float = C.dmg_base; mark("cards")
	await sync("taken"); await until(func(): return B.next_wave.get("omen") == "blade", "the omen on his coming wave", 5); mark("taken")
	await sync("wave"); await until(func(): return B.state == "wave" and is_equal_approx(Now.tower, 0.67), "it holds for him", 5); ok(absf(C.dmg_base / base - 2.0) < 0.02 and is_equal_approx(Now.gold, 1.4), "his blade %.2f" % (C.dmg_base / base)); mark("wave")
	await sync("over"); await until(func(): return Now.tower == 1.0, "it ends for him", 5); ok(absf(C.dmg_base / base - 1.0) < 0.02, "his blade stays"); mark("over")
	await sync("end"); mark("end")
