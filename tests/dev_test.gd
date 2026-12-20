extends SceneTree
## Developer Mode (V6.2 batch 49) through the real main scene: enter from the title, build a vowed tower on the nearest plot,
## spawn foes and a great engine, freeze and kill them, switch realm in place, change the captain's look, exit with the save
## untouched. Prints DEV PASS / FAIL. Run: godot --headless --path . --script tests/dev_test.gd

var fails := []
func check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok: fails.append(what)

func _init() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 5: await process_frame
	var G: Node = root.get_node("Game"); var B: Node = root.get_node("Battle"); var S: Node = root.get_node("Save")
	var E: Node = root.get_node("Enemies"); var TW: Node = root.get_node("Towers"); var C: Node = root.get_node("Captain")
	S.data.rank = 7
	var before: String = JSON.stringify(S.data)
	G.dev_enter(2)
	for i in 3: await process_frame
	var D: Node = G.dev
	check(D.on and G.state == "battle" and B.active and B.map_idx == 2, "a sandbox battle on realm 3")
	check(D.chip != null, "the DEV chip is up")
	D.open()
	check(D.panel != null, "the panel opens")
	for tb in ["towers", "foes", "captain", "castle", "world"]:
		D.tab = tb; D.draw()
	check(D.panel.get_child_count() > 0, "all five tabs draw")
	var tw: Variant = D.build("tokiyomi", "makimodoshi")
	check(tw != null and tw.vow == "makimodoshi" and tw.level == 4, "a vowed tower on the nearest plot")
	D.act("star"); D.act("enh", [10])
	check(tw.stars == 1 and tw.enh == 10, "stars and reinforce")
	D.act("freeze")
	D.act("n", [5])
	check(D.act("s", ["kohitsuji"]) == true, "spawn ×5 in front of the captain")
	check(D.act("s", ["kikkosha"]) == true, "spawn a great engine")
	D.act("rm")   # no tower near the spawn point to thin them first
	for i in 5: await physics_frame
	check(E.count >= 6, "foes on the field (%d)" % E.count)
	D.act("kill")
	for i in 10: await physics_frame
	check(E.count == 0, "kill every foe (%d left)" % E.count)
	check(B.gate == B.gate_max and float(root.get_node("Loot").gold) >= 1e8, "endless gold and an unbreakable castle")
	D.act("look", [10])
	check(C.stage == 10, "the shogun look")
	D.act("fill")
	check(TW.list.size() == root.get_node("World").plots.size(), "fill every plot (%d towers)" % TW.list.size())
	D.act("map", [5])
	for i in 3: await process_frame
	check(B.map_idx == 5 and B.active and D.on, "switch realm in place")
	D.act("spd", [3]); check(G.speed == 3, "time 3×"); D.act("spd", [1])
	D.act("exit")
	for i in 3: await process_frame
	check(not D.on and G.state == "title", "exit to the title")
	check(JSON.stringify(S.data) == before, "the save is exactly as it was")
	print("DEV ", "PASS" if fails.is_empty() else "FAIL: " + ", ".join(fails))
	quit(0 if fails.is_empty() else 1)
