extends SceneTree
## Headless: builds every UI screen and the HUD with fake data. godot --headless --path . --script tests/ui_test.gd (UI PASS / FAIL)
var fails := []
func ok(c: bool, what: String) -> void:
	if not c: fails.append(what)

func _initialize() -> void:
	await process_frame
	var S: Node = root.get_node("Save"); S.dev_on = true
	var U: Node = root.get_node("UI")
	for f in [func(): U.title(), func(): U.campaign(), func(): U.settings(), func(): U.controls(), func(): U.codex("enemies"), func(): U.codex("bosses"),
			func(): U.codex("towers"), func(): U.codex("vows"), func(): U.relics("gear"), func(): U.relics("charms"), func(): U.relics("relics"),
			func(): U.victory({"first": true, "cxp": 420}), func(): U.defeat({"cxp": 80}), func(): U.vows({"form": "nagae"}), func(): U.text_box("x", "y", Callable(), true)]:
		f.call()
		await process_frame
		ok(U.root.get_child_count() > 0, "screen built: %s" % U.mode)
	U.close_choice()
	if root.has_node("Hud"):
		var H: Node = root.get_node("Hud")
		H.build(); H.toast("hello"); H.banner("城", "The castle ascends"); H.note("[b]note[/b]")
		for i in 5:
			H.update(0.05); await process_frame
		ok(H.built, "hud built")
	# the tower UI on a real battle: raise from the build cards, the panel, evolve cards, reset cards, TowerMenu
	if root.has_node("Towers") and root.has_node("Battle"):
		var B: Node = root.get_node("Battle")
		var H: Node = root.get_node("Hud")
		U.start_battle(0, null)
		for i in 3: await process_frame
		if root.has_node("Game") and root.get_node("Captain").ctl: root.get_node("Captain").release_control()   # Game puts him on foot: the map view shows the panel
		B.grant_rights(1)
		var pl: Variant = null
		for p in root.get_node("World").plots:
			if p.open and p.tower == null: pl = p; break
		ok(pl != null, "an open plot")
		U.tw.build(pl)
		ok(U.choice_open, "build cards open")
		U._choice_pick.call(1)   # Magic
		var t: Variant = pl.tower if pl else null
		ok(t != null and t.form == "onmyo", "raised onmyo")
		ok(B.rights == 0, "build right spent")
		if t:
			H.select(t); H._update_panel()
			ok(H.panel.visible and H.ui_el("enh") != null, "tower panel with Upgrade tile")
			t.kp = 1e6
			U.tw._process(0.1)
			ok(U.choice_open, "evolve cards raised by the watcher")
			U._choice_pick.call(0)
			ok(t.level == 2, "evolved to level 2")
			U.tw.reset_choice(t)
			ok(U.choice_open, "reset cards open")
			U._choice_pick.call(0)
			var n: Variant = pl.tower
			ok(n != null and n != t and n.level == 1, "reset to a new tier-I tower")
			if n and n.has_method("god_cost") and root.get_node("Towers").has_method("ascend_god"):
				n.enh += 30
				if n.has_method("compute_stats"): n.compute_stats()
				root.get_node("Loot").gold = 1e7
				H.select(n); H._update_panel()
				var gb: Variant = H.ui_el("god")
				ok(n.god and gb != null, "TITAN button on an eligible tower")
				if gb: gb.pressed.emit(); H._update_panel()
				ok(U.tw.god_ask == n, "TITAN asks first")
				ok(root.get_node("Towers").ascend_god(n) and n.god_on, "ascended to TITAN form")
				U.tw.god_ask = null; H._update_panel()
				ok(H.ui_el("god") == null, "TITAN row replaces the button")
			# what the panel and the cards promise is what the tower gets
			root.get_node("Loot").gold = 1e12
			for step in ["up", "form", "up", "form", "up", "vow", "up"]:
				var want := {}
				if step == "up":
					for l in U.tw.up_lines(n): want[l[1]] = l[3]
					n.enhance()
				else:
					n.kp = 1e6
					var o: String = n.options()[0]
					for l in U.tw.compare(n, n.form if step == "vow" else o, o if step == "vow" else null): want[l[1]] = l[3] if l[3] != "" else l[2]
					n.choose(o)
				for l in U.tw.up_lines(n): ok(want.get(l[1], l[2]) == l[2], "%s: %s promised %s, is %s (%s)" % [step, l[1], want.get(l[1]), l[2], n.form])
			U.tw.open_menu(n)
			ok(U.mode == "towermenu", "tower menu open")
			var e1: int = n.enh; var ev := InputEventKey.new(); ev.physical_keycode = KEY_G; ev.pressed = true
			U.tw._unhandled_input(ev)
			ok(n.enh == e1 + 1 and U.mode == "towermenu", "G upgrades inside the menu, which stays open")
			U.tw.close_menu()
			ok(U.mode == "none", "tower menu closed")
		# the Weapons menu and the Arms save half
		var A: Node = root.get_node("Arms")
		root.get_tree().paused = false
		A.add_tok(6, true)
		ok(not A.has("bow"), "the bow is not found yet")
		var FI: Node = root.get_node("Hud").intro
		A.check(0, 20)
		ok(A.due != null and A.due.id == "kunai" and not A.has("kunai"), "one find a break: the kunai is due")
		ok(FI.start_find() and FI.cur.id == "find" and FI.find_node != null, "the find cinematic starts with its model")
		for i in 40: FI.update(0.1)
		ok(FI.cur == null and A.has("kunai") and FI.tip_el != null, "it rises, flies to his hand, and the tip card shows")
		A.check(0, 20)
		FI.start_find(); FI.finish()
		ok(A.has("bow") and A.main() == "bow", "then the bow (realm 1 wave 20), skipped: still taken in hand")
		var C: Node = root.get_node("Captain")
		ok(C.arms.main == "bow", "synced to the captain's arms")
		U.openWeapons()
		ok(U.mode == "weapons" and root.get_tree().paused, "weapons menu open, time stops")
		var t0: int = A.tok()
		ok(A.upgrade("blade") and A.tok() == t0 - 1 and A.lv("blade") == 1, "an upgrade spends a Weapon Upgrade")
		for i in 9: A.upgrade("blade")
		ok(A.lv("blade") == 6 and A.tok() == 0, "levels climb while tokens last (%d)" % A.lv("blade"))
		ok(A.set_main("blade") and C.arms.main == "blade", "take the katana back")
		U._wredraw()
		ok(U.mode == "weapons", "menu redraws")
		U.openWeapons()
		ok(U.mode == "none" and not root.get_tree().paused, "I again closes it")
		# Upgrades & Gear (U)
		U.openInventory()
		ok(U.mode == "inventory" and root.get_tree().paused, "upgrades & gear open")
		U._iredraw(); U.openInventory()
		ok(U.mode == "none" and not root.get_tree().paused, "U again closes it")
		# castle upgrades (O)
		var CS: Node = root.get_node("Castle")
		var L: Node = root.get_node("Loot")
		L.gold = 5000
		U.openCastle()
		ok(U.mode == "castle" and root.get_tree().paused, "castle upgrades open, time stops")
		var w0: int = CS.shop("walls"); var g0: float = L.gold
		ok(U.shop_buy(CS, "walls") and CS.shop("walls") == w0 + 1 and L.gold < g0, "Thick Walls +1 for gold")
		ok(not CS.shop_open("fangs") or CS.shop("masons") >= 3, "the next line in the row is a ? until the one before has 3 levels")
		var gp: float = L.gold
		ok(U.offer_left() >= 0 and U.offer_cost(CS) > 0, "the shrine offering has a price (%s)" % str(U.offer_cost(CS)))
		L.gold = 1e6
		var np: int = root.get_node("World").plots.size(); var r0: int = root.get_node("Battle").rights
		ok(U.buy_post(CS) and root.get_node("World").plots.size() == np + 1 and CS.posts_n() >= 1 and root.get_node("Battle").rights == r0 + 1, "a tower post stands on the field at once, with a build right")
		U._credraw("walls")
		ok(U.mode == "castle", "castle menu redraws")
		U.openCastle()
		ok(U.mode == "none" and not root.get_tree().paused, "O again closes it")
		root.get_tree().paused = false
		await _brief15(H, B, t)
	for tb in ["towers", "vows"]:   # every evolve / vow card has its symbol
		var D: Variant = root.get_node("KsData").table(tb)
		for id in (D.keys() if D is Dictionary else D.map(func(x): return x.id)):
			if id in ["heisha", "onmyo", "yagura"]: continue   # the three paths use s_barracks / s_magic / s_arsenal
			ok(ResourceLoader.exists("res://assets/ui/icons/s_%s.svg" % id), "symbol for " + id)
	print("UI ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)

## brief 15: range ring, rally tile, castle panel (chips, upgrade all), HUD event listeners, button sounds, jpNum
func _brief15(H: Node, B: Node, t: Variant) -> void:
	var Kit_ := load("res://scripts/ui/kit.gd")
	ok(Kit_.jp_num(12) == "十二" and Kit_.jp_num(35) == "三十五" and Kit_.jp_num(10) == "十" and Kit_.jp_num(7) == "七", "jpNum")
	ok(ResourceLoader.exists("res://assets/ui/icons/c_spring.svg"), "c_spring icon")
	var Sf: Node = root.get_node("Sfx")
	var n0: int = Sf.n_played
	Kit_.click(func(): Sf.play("deny"))
	ok(Sf.n_played == n0 + 1, "a refused button plays only deny (no extra ui click)")
	n0 = Sf.n_played
	Kit_.click(func(): pass)
	ok(Sf.n_played == n0 + 1, "a plain button clicks ui")
	t = null
	for x in root.get_node("Towers").list: if x.form: t = x; break
	if t == null: fails.append("no live tower"); return
	var Cm: Node = root.get_node("Cam"); Cm.mode = "strategic"
	H.select(t)
	H.update(0.05); await process_frame
	ok(H.ring.visible and H.ring.shown == t, "the selected tower shows its range ring")
	var RR := load("res://scripts/hud/range_ring.gd")
	var R: Dictionary = RR.reach(t)
	ok(absf(R.r - t.range_()) < 0.01, "ring radius = tower range")
	ok(RR.in_reach(t, {"x": t.x + R.r * 0.5, "z": t.z}) and not RR.in_reach(t, {"x": t.x + R.r + 9, "z": t.z}), "inReach")
	H.select(null); H.update(0.05)
	ok(not H.ring.visible, "no selection, no ring")
	# a barracks: the Move tile arms rally mode, Units.set_rally takes a spot in reach
	var bp: Variant = null
	for p in root.get_node("World").plots:
		if p.open and p.tower == null: bp = p; break
	B.grant_rights(1)
	var bt: Variant = U().tw.raise_tower(bp, "heisha") if bp else null
	if bt != null:
		H.select(bt); H._c.erase("panel"); H.update(0.05); await process_frame
		var tile: Control = H.ui_el("rally")
		ok(tile != null, "barracks panel has the Move tile")
		if tile: tile.emit_signal("pressed")
		ok(H.rally_mode, "Move arms rally mode")
		ok(root.get_node("Units").set_rally(bt, bt.x + 3, bt.z + 2) and bt.rally != null, "set_rally in reach")
		ok(H.ui_el("eng") != null or H.ui_el("uneng") != null, "engineer tile")
	# the castle panel: chips, upgrade all
	var L: Node = root.get_node("Loot"); L.gold = 1e6
	var e0: int = t.enh
	H.select("castle"); H.update(0.05); await process_frame
	ok(H.ui_el("castup") != null and H.ui_el("upall") != null, "castle panel: upgrades + upgrade all")
	var ua: Control = H.ui_el("upall")
	if ua: ua.emit_signal("pressed")
	ok(t.enh == e0 + 1, "upgrade all reinforces every tower")
	ok(H.b_chip("hp", 3.6).contains("+4%"), "buff chip")
	var CS: Node = root.get_node("Castle")
	CS.P.buffs["cannon"] = 5; CS.recalc() if CS.has_method("recalc") else null
	H._c.erase("panel"); H.update(0.05); await process_frame
	var txt := ""
	var st: Array = [H.panel]
	while st.size():
		var n: Node = st.pop_back()
		if n is Label or n is RichTextLabel: txt += n.text + "|"
		st.append_array(n.get_children())
	ok(txt.contains(str(CS.CBUFF.cannon.name) + "|") and txt.contains("%|"), "castle panel names its bonuses and says how much")
	# HUD event listeners: they toast/banner without errors
	var Bus: Node = root.get_node("Bus")
	var KsData: Node = root.get_node("KsData")
	var c0: int = H.toasts.get_child_count()
	Bus.emit("castleUps", {"hp": 2, "cannon": 1}, 3, "wave")
	ok(H.toasts.get_child_count() == c0 + 1 or H.toasts.get_child_count() == 3, "castleUps toast")
	Bus.emit("giantIncoming", [{"id": "kagebo", "scale": 0.5}])
	Bus.emit("dreadIncoming", {"fresh": true, "n": 2, "name": "Dread"})
	Bus.emit("titanIncoming", [{"id": "ashigaru"}])
	Bus.emit("bossSeal", null, "up"); Bus.emit("outerBreach"); Bus.emit("plotsOpen", 2); Bus.emit("blessing")
	Bus.emit("treasure", "charm", null, KsData.table("charms").keys()[0])
	Bus.emit("towerReset", t, {"gold": 40}); Bus.emit("godReady", t); Bus.emit("star", t)
	Bus.emit("waveStart", 12)
	await process_frame
	ok(H.banner_l.get_child_count() > 0, "banners shown")
	H.select(null)

func U() -> Node: return root.get_node("UI")
