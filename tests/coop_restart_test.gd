extends "res://tests/coop_menu_test.gd"
## Co-op: kill counts reach the friend's card; a tower is restarted from inside by the friend, by the host, and never with the other one in it.
##   T=coop_restart_test tools/net/coop_menu.sh DIR
func restart(to: int) -> void:   # as the keys do it: Backspace, Y, a card
	UI.tw.restart_ask(P.active); await frames(5); ok(UI.choice_open and paused, "no question")
	UI.tw._sure_yes(); await frames(5); ok(UI.choice_open, "no paths"); UI._choice_pick.call(to); await frames(5)
func tw0() -> Variant: return plots()[0].tower

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line(); mark("hosting"); await until(func(): return marked("waits"), "guest waits")
	await set_up_field(); await until(func(): return M.live, "the friend", 60); await frames(20)
	var t: Object = tw0(); t.kills = 40; t.enh = 6; t.spent = 400.0; t.compute_stats(); L.gold = 1000.0
	mark("k"); await until(func(): return t.guest_in, "friend in it", 20)
	UI.tw.restart_ask(t); ok(not UI.choice_open and tw0() == t, "asked although the friend is in it"); ok(UI.tw.reset_tower(t, "onmyo") == null and tw0() == t, "torn down under the friend")
	var g0: float = L.gold; mark("no"); await until(func(): return tw0() != null and tw0() != t, "his restart", 25)
	ok(tw0().enh == 0 and L.gold >= g0 + 190.0, "his restart: enh %d gold %s from %s" % [tw0().enh, L.gold, g0])
	await until(func(): return tw0().guest_in, "friend back in", 15); mark("seen"); await sync("out"); await until(func(): return not tw0().guest_in, "friend out", 10)
	P.enter(tw0()); await wait(0.5); ok(P.active == tw0(), "host not in"); var old: Variant = tw0(); await restart(0); await until(func(): return tw0() != old and P.active == tw0(), "host back in his new tower", 10)
	write("form", 1 if tw0().form == "heisha" else 0); mark("mine"); await sync("done", 20)

func join() -> void:
	S.data.maps = {"x": {"won": true}}
	await until(func(): return marked("hosting"), "host", 90); press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join")
	await until(func(): return says("choosing a battle"), "waiting panel", 20); M = Net.co; bad_line(); mark("waits"); await until(func(): return M.live, "the battle", 60)
	await until(func(): return marked("k") and tw0() != null and tw0().kills >= 40, "the host's 40 kills here", 15); var t: Object = tw0()
	root.get_node("Captain").x = t.x; root.get_node("Captain").z = t.z + 4.0; P.enter(t); await until(func(): return marked("no"), "host refused", 30); await wait(0.5)
	ok(P.active == t, "not in it"); await restart(0)
	await until(func(): return tw0() != null and tw0() != t, "the new tower here", 15); await until(func(): return P.active == tw0(), "friend back in the new one", 15); print("   friend's new tower: ", tw0().form, " +", tw0().enh)
	await until(func(): return marked("seen"), "host saw it", 20); await wait(0.5)
	if P.active: P.exit("foot")
	await wait(1.0); mark("out"); await until(func(): return marked("mine"), "the host's restart", 40)
	await until(func(): return tw0() != null and (tw0().form == "heisha") == (read("form") == 1) and tw0().enh == 0, "the host's new tower here", 15); mark("done"); await wait(1.0)
