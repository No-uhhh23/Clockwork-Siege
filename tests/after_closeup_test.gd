extends SceneTree
## After the close-up of a new foe the HUD comes back as it was: the hit flash used to be faded in with it, and the screen went red though
## nothing had touched him.
##   godot --headless --fixed-fps 60 --path . --script tests/after_closeup_test.gd
var fails := 0
func ok(c: bool, what: String) -> void:
	print("  ok   " if c else "  FAIL ", what); fails += int(not c)
func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	await fr(10)
	var G := root.get_node("Game"); var C := root.get_node("Captain"); var P := root.get_node("Possess"); var H := root.get_node("Hud"); var E := root.get_node("Enemies")
	G.dev_enter(1); await fr(60); G.dev.close(); await fr(20)
	if P.active: P.exit("foot")
	await fr(30)
	var I: Object = H.intro; var fl: ColorRect = H.vitals.flash
	var e: Object = E.spawn(E.defs.keys()[0], root.get_node("World").paths[0], 5.0, 0.0); await fr(2)
	ok(e != null, "a foe on the field")
	if I.cur != null: I.finish(); await fr(120)
	for hit in [false, true]:
		if hit: H.vitals.pulse("you"); await fr(1); ok(fl.modulate.a > 0.9, "a blow reddens the edge")
		I.start(e); await fr(3); ok(I.cur != null and fl.modulate.a == 0.0, "the close-up is clean")
		await fr(40); ok(H.vitals.modulate.a < 0.05, "the HUD steps aside"); I.finish()
		var most := 0.0
		for i in 60: await fr(1); most = maxf(most, fl.modulate.a)
		ok(most == 0.0, "no red afterwards%s (%.2f)" % [", also when he was hit just before" if hit else "", most])
		ok(H.vitals.modulate.a > 0.95, "the HUD is back")
	print("AFTER CLOSE-UP PASS" if fails == 0 else "AFTER CLOSE-UP FAIL"); quit(fails)
