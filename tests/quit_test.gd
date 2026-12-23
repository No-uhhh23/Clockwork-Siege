extends SceneTree
## Does the game close cleanly? A fight with towers and forty foes, then quit: -- --mid in the middle of it, else after going back to the title.
## A crash on closing comes after QUIT PASS. On Linux look at the exit code too; on Windows it is 0 even then: look in the Windows event log.
##   godot --headless --path . --script tests/quit_test.gd [-- --mid]
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	var G := root.get_node("Game"); var W := root.get_node("World")
	await fr(30); G.dev_enter(2); await fr(20)
	var ids := ["yagura", "heisha", "yagura", "onmyo"]; var k := 0
	for q in W.plots:
		if k < 6: q.open = true; G.raise_tower(q, ids[k % 4], true); k += 1
	for id in ["kohitsuji", "inu", "usagi", "ne"]: for n in 10: G.dev.act("s", [id])
	await fr(400)
	print("FIGHT foes ", root.get_node("Enemies").list.size())
	if not ("--mid" in OS.get_cmdline_user_args()): G.to_title(); await fr(60)
	print("QUIT PASS"); quit()
