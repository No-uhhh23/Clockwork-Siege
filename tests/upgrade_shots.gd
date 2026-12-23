extends SceneTree
## Pictures of every menu where something is upgraded, in a real battle, by the calls the keys make.
## xvfb-run -a -s "-screen 0 3840x2160x24" godot --rendering-driver opengl3 --path . --script tests/upgrade_shots.gd -- --out=shots/upgrades [--size=3840x2160] [--only=tower,vows]
var out := "shots/upgrades"
var only: PackedStringArray = []

func _init() -> void:
	await process_frame
	var size := Vector2i(1920, 1080)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--only="): only = a.substr(7).split(",")
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.get_slice("x", 1)))
	DirAccess.make_dir_recursive_absolute(out)
	root.size = size
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	var G: Node = root.get_node("Game"); var C: Node = root.get_node("Captain"); var H: Node = root.get_node("Hud")
	var U: Node = root.get_node("UI"); var B: Node = root.get_node("Battle"); var CS: Node = root.get_node("Castle")
	var LT: Node = root.get_node("Loot"); var A: Node = root.get_node("Arms"); var S: Node = root.get_node("Save")
	for i in 600:   # the title first, or it comes up over the battle
		await process_frame
		if B.active and B.attract: break
	G.dev_enter(0)
	for i in 600:
		await process_frame
		if B.active and not B.attract and C.ctl: break
	G.dev.close()
	print("battle at ", Time.get_ticks_msec())
	H.guide.l_end(true); H.guide.visible = false
	S.data.gear.slots.weapon = {"r": 2, "u": 17, "tok": 2, "tq": 12}
	S.data.gear.slots.armor = {"r": 3, "u": 22, "tok": 0, "tq": 0}
	S.data.gear.slots.helmet = {"r": 1, "u": 9, "tok": 1, "tq": 0}
	S.data.gear.slots.banner = {"r": 0, "u": 4, "tok": 0, "tq": 0}
	root.get_node("Armory")._pw = null
	B.rights = 6
	var L: Array = root.get_node("World").plots.duplicate()
	L.sort_custom(func(a, b): return Vector2(a.x, a.z).length() < Vector2(b.x, b.z).length())
	for pl in L.slice(0, 5): pl.open = true
	U.tw.build(L[0])
	await _shot("build")
	U.close_choice()
	var gun: Variant = G.raise_tower(L[0], "yagura", true)
	var sq: Variant = G.raise_tower(L[1], "heisha", true)
	var mg: Variant = G.raise_tower(L[2], "onmyo", true)
	for t in [gun, sq, mg]: U.tw.snooze[t] = 1e9
	_gold(LT, 640)
	gun.kp = 1e6
	U.tw.open_menu(gun)
	await _shot("tower_ready")
	U.tw.close_menu()
	U.tw.upgrade_choice(gun)
	await _shot("evolve")
	U.close_choice()
	gun.choose(gun.options()[0]); gun.kp = 1e6; gun.choose(gun.options()[1]); gun.kp = 1e6
	U.tw.vows(gun)
	await _shot("vows")
	U.close_choice()
	gun.choose(gun.options()[0] if gun.options().size() else root.get_node("KsData").entry("towers", gun.form).vows[0])
	LT.gold = 1e6
	for i in 6: gun.enhance(); mg.enhance()
	gun.dur = gun.dur_max * 0.6; mg.kp += 9
	_gold(LT, 1240)
	U.tw.open_menu(mg)
	await _shot("tower")
	U.tw.close_menu()
	U.tw.open_menu(sq)
	await _shot("barracks")
	U.tw.close_menu()
	U.tw.open_menu(gun)
	await _shot("tower_vowed")
	U.tw.close_menu()
	U.tw.reset_choice(mg)
	await _shot("reset")
	U.close_choice()
	LT.gold = 1e7
	for i in 26: mg.enhance()
	U.tw.open_menu(mg)
	await _shot("tower_titan")
	U.tw.close_menu()
	# the castle's menu, inside the castle
	_gold(LT, 8000)
	C.leap_castle(null, false)
	await _frames(40)
	H.select("castle")
	await _shot("castle_menu")
	H.select(gun)
	await _shot("tower_panel")
	H.select(sq)
	await _shot("barracks_panel")
	_gold(LT, 60)
	H.select("castle")
	await _shot("castle_menu_poor")
	LT.gold = 1e6
	for k in ["walls", "walls", "walls", "masons", "masons", "masons", "fangs", "loops", "arsenal", "arsenal", "arsenal", "lookout", "forge", "chest", "racks"]: CS.buy_shop(k)
	_gold(LT, 2480)
	U.openCastle()
	await _shot("castle_upgrades")
	U.close_pause()
	U.openInventory()
	await _frames(20)
	await _shot("gear")
	var f = U.forge("weapon", "Weapon", U._iredraw)
	f.ph = 0.4; f.strike()
	await create_timer(0.3).timeout
	f.lock = true; f.set_process(false)
	await _shot("forge")
	f.set_process(true); f.n = 2; f.res.assign([2, 2]); f.lock = false; f.p = f.c; f.strike()
	await create_timer(1.0).timeout
	await _shot("forge_done")
	f.close()
	await _frames(3)
	U.close_pause()
	for id in ["kunai", "bow", "horoku", "sling"]: A.grant(id)
	A.add_tok(80, true)
	for i in 14: A.upgrade("blade")
	for i in 23: A.upgrade("bow")
	for i in 6: A.upgrade("sling")
	for i in 5: A.up_throw("shuriken")
	A.set_main("bow"); A.pick_form("bow", 1)
	U.openWeapons()
	await _shot("weapons")
	U.close_pause()
	# late in a campaign: every line open, the keep's weapon, a breach, a dealt hand of castle cards; then the largest interface size
	LT.gold = 1e12
	for r in root.get_node("KsData").table("shop_order"):
		for i in 12: CS.buy_shop(r)
	var ids: Array = root.get_node("KsData").table("relic_defs").map(func(r): return r.id)
	CS.P.relics = ids.slice(0, 24); CS.P.keep.tree = CS.KEEP_TREES.keys()[0]
	CS.P.asc = {}
	for k in CS.ASC: CS.P.asc[k] = 2
	CS.P.buffs = {"hp": 6, "cannon": 14, "gold": 23, "ward": 8, "spikes": 5}
	CS.recalc()
	_gold(LT, 5200)
	U.openCastle(); await _shot("late_upgrades"); U.close_pause()
	H.select("castle"); H._c.erase("panel"); await _frames(3)
	await _shot("late_menu")
	print("late panel ", H.panel.get_global_rect())
	S.settings().ui = 1.6; U.apply_scale(); await _frames(3)
	U.openCastle(); await _shot("big_upgrades"); U.close_pause()
	U.openInventory(); await _shot("big_gear"); U.close_pause()
	U.openWeapons(); await _shot("big_weapons"); U.close_pause()
	U.tw.open_menu(gun); await _shot("big_tower"); U.tw.close_menu()
	H.select(gun); H._c.erase("panel"); await _shot("big_panel")
	S.settings().ui = 1; U.apply_scale(); await _frames(3)
	var cards: Array = []
	var pool: Array = root.get_node("CastleCards").pool(); pool.shuffle()
	for c in pool.slice(0, 4): cards.append(c)
	U.choice("The castle rises", "Choose what to add", cards, func(_i): pass, {"label": "Deal again · 200", "ico": "x_dice", "go": func(): pass})
	await _shot("late_cards")
	U.close_choice()
	quit()

## dev mode keeps the purse full: hold it at the sum the picture needs
func _gold(LT: Node, g: float) -> void:
	root.get_node("Game").dev.opts.gold = false
	LT.gold = g

func _frames(n: int) -> void: for i in n: await process_frame

func _shot(n: String) -> void:
	if only.size() and not only.has(n): await _frames(2); return
	RenderingServer.render_loop_enabled = false   # the software renderer draws only the frames that are saved
	await _frames(14)
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(n + ".png")); print("SHOT ", n, " ", Time.get_ticks_msec())
	await process_frame   # frame_post_draw comes on the render thread: the next step belongs on the main one
