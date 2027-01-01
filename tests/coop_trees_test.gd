extends "res://tests/coop_menu_test.gd"
## Co-op: a tree either of them fells comes down for both, once, and hurts foes in one copy only.
##   T=coop_trees_test tools/net/coop_menu.sh DIR
func play(mine: int, his: int) -> void:
	var F: KsFell = root.get_node("World").fell; var up0 := F.trees.filter(func(t): return t.up).size(); mark("in"); await until(func(): return marked("in"), "both in", 30)
	F._hurt(F.trees[mine], 99.0, Vector2(-1, 0), true, 0.35); ok(not F.trees[mine].up, "mine did not fall")
	await until(func(): return not F.trees[his].up, "his tree falls here too", 15); var q: Array = F.falling.filter(func(z): return z.T == F.trees[his]); ok(q.size() == 1 and q[0].far and absf(q[0].way.x + 1.0) < 0.05, "it falls the same way: %s" % [q.map(func(z): return z.way)])
	await wait(4.0); ok(F.n_down == up0 - F.trees.filter(func(t): return t.up).size(), "each once (%d)" % F.n_down); ok(M.live, "together"); mark("end"); await until(func(): return marked("end"), "him", 20)

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line()
	await set_up_field(); await wait(1.0); mark("hosting"); await until(func(): return M.live, "the friend", 60); await wait(2.0); await play(3, 9)

func join() -> void:
	await until(func(): return marked("hosting"), "host", 90)
	press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join"); await until(func(): return Net.co != null and Net.co.live, "in his battle", 60)
	M = Net.co; await wait(1.0); await play(9, 3)
