extends SceneTree
## The bar at the top shakes when the castle is struck. However fast the blows come, and however its numbers widen meanwhile, it ends where it was pinned.
##   HOME=$(mktemp -d) godot --headless --fixed-fps 60 --path . --script tests/hud_shake_test.gd
func fr(n := 1) -> void: for i in n: await process_frame
func _init() -> void:
	await fr(); root.size = Vector2i(1280, 720); root.add_child(load("res://scenes/main.tscn").instantiate()); await fr(20)
	var G := root.get_node("Game"); var B := root.get_node("Battle"); var H := root.get_node("Hud"); var S := root.get_node("Save"); var bad := 0
	S.data.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9, "intro": 99}; S.settings().intros = false
	G.dev_enter(0); await fr(60); G.dev.close()
	if G.story.on: G.story.finish()
	await fr(30); B.manual = true
	var mid := func() -> float: return H.top.position.x + H.top.size.x / 2.0
	var x0: float = mid.call(); var far := 0.0; var moved := 0.0; seed(3)
	for i in 900:
		if randf() < 0.3: B.gate = maxf(1.0, B.gate - 1.0) if B.gate > 2.0 else B.gate_max
		if i % 97 == 0: B.set("gate_max", B.gate_max * 3.0); B.gate = B.gate_max
		await fr(); var d := absf(mid.call() - x0); far = maxf(far, d); moved += float(d > 2.0)
	await fr(40); var rest := absf(mid.call() - x0)
	print("farthest %.1f px, at rest %.1f px beside its place, moved in %d frames" % [far, rest, int(moved)])
	if far > 8.0: bad += 1; print("BAD slides away")
	if rest > 1.0: bad += 1; print("BAD stays beside its place")
	if moved < 50: bad += 1; print("BAD never shook: nothing tested")
	print("HUD SHAKE ", "PASS" if bad == 0 else "FAIL"); quit(bad)
