extends SceneTree
## Rival Castles: X, C and N as key events send a pack, cost its price and raise the pay; before wave 1 they do nothing.
##   godot --headless --path . --script tests/rival_keys_test.gd -- --rival=alone --skill=1
func _init() -> void:
	await process_frame
	root.get_node("Save").data.story = {"intro": 99}
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	var M: Node = null
	while M == null or not M.on: await process_frame; M = load("res://scripts/net/ks_net.gd").rival
	var L := root.get_node("Loot"); var bad := []
	_key(KEY_X); await process_frame
	if M.purse.sent != 0: bad.append("sent before the first wave")
	while M.n < 1: root.get_node("Game").step_sim(1.0 / 30.0)
	L.gold = 5000
	for k in 3:
		var g: float = L.gold; var p: int = M.purse.price(k, M.n); var inc: int = M.purse.income(M.n)
		_key([KEY_X, KEY_C, KEY_N][k]); await process_frame
		if M.purse.sent != k + 1: bad.append("key %d sent nothing" % k)
		elif absf(g - L.gold - p) > 0.5: bad.append("key %d cost %s, not %d" % [k, g - L.gold, p])
		elif M.purse.income(M.n) <= inc: bad.append("key %d did not raise the pay" % k)
	print("RIVAL KEYS ", "PASS" if bad.is_empty() else "FAIL %s" % [bad]); quit(0 if bad.is_empty() else 1)
func _key(c: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new(); e.keycode = c; e.physical_keycode = c; e.pressed = down; root.push_input(e)
