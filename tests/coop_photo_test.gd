extends "res://tests/coop_menu_test.gd"
## Co-op: one of them takes photos: time stands still for both, and goes on for both when he is back.
##   T=coop_photo_test tools/net/coop_menu.sh DIR
func still() -> bool: var t: float = B.total_time; await wait(0.6); return B.total_time == t
func shoot() -> void:
	G.photo.open(); await wait(1.0); ok(G.photo.on and paused, "it does not stay open"); ok(await still(), "time runs in the photo"); mark("open"); await until(func(): return marked("saw"), "he saw", 20)
	G.photo.close(); await frames(2); ok(UI.mode == "pause", "the pause menu"); UI.close_pause(); await wait(0.6); ok(not paused and not await still(), "on it goes"); mark("back")
func watch() -> void:
	await until(func(): return marked("open"), "the photo", 30); await wait(0.5); ok(paused and UI.mode == "none" and await still(), "here time runs on"); mark("saw"); await until(func(): return marked("back"), "back", 20); await wait(0.6); ok(not paused and not await still(), "here it does not go on")

func host() -> void:
	press("Fight Together"); await frames(3); press("Host your campaign"); await frames(3); press("Choose a battle"); await frames(3); M = Net.co; bad_line()
	await set_up_field(); await wait(1.0); mark("hosting"); await until(func(): return M.live, "the friend", 60); await wait(1.5); await watch(); mark("end"); await until(func(): return marked("end"), "him", 20)

func join() -> void:
	await until(func(): return marked("hosting"), "host", 90)
	press("Fight Together"); await frames(3); root.find_children("Address", "LineEdit", true, false)[-1].text = "127.0.0.1"; press("Join"); await until(func(): return Net.co != null and Net.co.live, "in his battle", 60)
	M = Net.co; await wait(1.5); await shoot(); mark("end"); await until(func(): return marked("end"), "him", 20)
