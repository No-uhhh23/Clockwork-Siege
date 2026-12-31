extends SceneTree
## Are all letters drawn ahead of time (KsGlyphs)? Walks the title, the menus and a battle in several places, then looks for letters and
## sizes Godot had to add on the way: each one is a small chance of a crash with the separate render thread. Must have a window:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . --script tests/glyph_test.gd [-- --big]
## --big: a window of 2.0 times the base size. Prints what is missing, the size to add to KsGlyphs, and GLYPH PASS / FAIL.
## --menus: only the menus. Headless has no text: there it only checks that every symbol and kanji in scripts/ and data/ is listed.
var seen := {}
var fails := 0

func fonts() -> Dictionary:
	var K = load("res://scripts/ui/kit.gd"); var o := {}
	for q in [["serif", K.serif], ["bold", K.serif_b], ["jp", K.jp]]:
		var i := 0
		for r in q[1].get_rids(): o[q[0] + ("" if i == 0 else " fallback %d" % i)] = r; i += 1
	return o
func snap() -> Dictionary:
	var ts := TextServerManager.get_primary_interface(); var o := {}; var F := fonts()
	for n in F:
		for z: Vector2i in ts.font_get_size_cache_list(F[n]):
			for g in ts.font_get_glyph_list(F[n], z): o["%s|%s|%d" % [n, z, g]] = true
	return o
func look(where: String) -> void:
	for i in 6: await process_frame
	var ts := TextServerManager.get_primary_interface(); var F := fonts(); var now := snap(); var miss := {}
	for k in now:
		if not seen.has(k):
			var p: PackedStringArray = k.split("|"); var id := p[0] + " " + p[1]
			var z: Vector2i = str_to_var("Vector2i" + p[1])
			if p[0].contains("jp") or p[0].contains("fallback"):   # Godot measures plain letters in the Japanese font at 16, whatever the scale: never drawn
				var c0 := ts.font_get_char_from_glyph_index(F[p[0]], 16, int(p[2]) & 0xffffff)
				if z == Vector2i(16, 0) and (c0 < 0x3000 or c0 >= 0xfb00): continue
			if ts.font_get_glyph_texture_idx(F[p[0]], Vector2i(z.x, z.y), int(p[2])) < 0: continue
			if not miss.has(id): miss[id] = ""
			var c := ts.font_get_char_from_glyph_index(F[p[0]], maxi(1, z.x / 64), int(p[2]) & 0xffffff)
			miss[id] += char(c) if c > 0 else "#%d " % (int(p[2]) & 0xffffff)
	seen.merge(now)
	for id in miss: fails += 1; print("  MISSING at %s: %s \"%s\"" % [where, id, miss[id]])
	if miss.is_empty(): print("  ok   ", where)

func symbols() -> void:
	var G = load("res://scripts/ui/ks_glyphs.gd"); var have: String = G.SYMBOLS + G.KANJI; var miss := {}
	var walk := func(dir: String, me: Callable) -> void:
		for d in DirAccess.get_directories_at(dir): me.call(dir.path_join(d), me)
		for f in DirAccess.get_files_at(dir):
			if not (f.ends_with(".gd") or f.ends_with(".json")): continue
			for l in FileAccess.get_file_as_string(dir.path_join(f)).split("\n"):
				if f.ends_with(".gd"):
					if l.strip_edges().begins_with("#"): continue
					if l.contains("await RenderingServer.frame_p"): fails += 1; print("  %s waits for RenderingServer.frame_post_draw: the code after it runs on the render thread (see UI.preview)" % f)
					var c := l.rfind("   #")
					if c > 0 and not l.substr(c).contains("\""): l = l.left(c)
				for ch in l:
					if ch.unicode_at(0) > 126 and not have.contains(ch): miss[ch] = f
	walk.call("res://scripts", walk); walk.call("res://data", walk)
	for ch in miss: fails += 1; print("  MISSING symbol %s (%s): add it to KsGlyphs.SYMBOLS or KANJI" % [ch, miss[ch]])
	print("  symbols and kanji checked")

func _init() -> void:
	await process_frame
	symbols()
	if DisplayServer.get_name() != "headless": await walk_all()
	print("GLYPH PASS" if fails == 0 else "GLYPH FAIL (%d)" % fails)
	quit(1 if fails else 0)

func walk_all() -> void:
	if "--big" in OS.get_cmdline_user_args(): root.size = Vector2i(3840, 2160); await create_timer(1.0).timeout
	var U: Node = root.get_node("UI"); var G: Node = root.get_node("Game"); var S: Node = root.get_node("Save"); var H: Node = root.get_node("Hud")
	var Gl = load("res://scripts/ui/ks_glyphs.gd")
	while not Gl.idle(): await process_frame
	print("  letters drawn in %.0f ms at scale %.3f" % [Gl.ms, Gl._z])
	seen = snap()
	var main: Node = load("res://scenes/main.tscn").instantiate(); root.add_child(main); current_scene = main
	await look("start"); var t0: float = Gl.ms
	S.dev_on = true; S.data = S.fresh_save()
	var d: Dictionary = S.data
	d.unlocked = 12; d.capXp = 900; d.story = {"seen": 1, "lessons": 1, "done": 1, "n": 9}
	var KD: Node = root.get_node("KsData")
	d.castle.relics = KD.table("relic_defs").slice(0, 9).map(func(r): return r.id); d.castle.rlv = 14
	d.codex.enemies = KD.table("enemy_defs").map(func(e): return e.id)
	d.run = {"v": 4, "map": 4, "wave": 17}
	for q in ["title", "campaign", "settings", "codex", "stats"]:
		if U.has_method(q): U.call(q); await look(q)
	U.Saves.open(); await look("save files"); U.Saves._rename(1, "Save 1"); await look("save name"); U.choice_open = false
	for q in ["gear", "charms", "vows", "castle", "arms"]: U.relics(q); await look("relics " + q)
	U.victory({"first": true, "cxp": 1240}); await look("victory")
	U.clear()
	if "--menus" in OS.get_cmdline_user_args(): return
	G.dev_enter(4); await create_timer(1.0).timeout; await look("battle")
	var W: Node = root.get_node("World"); var T: Node = root.get_node("Towers"); var L: Node = root.get_node("Loot")
	L.gold = 1e6
	G.dev.act("stg", ["=20"]); await look("castle stage 20")
	if U.choice_open: await look("a choice")
	for c in ["", "crit", "gold"]: root.get_node("FX").text(0, 5, 10, "1234567890 +K%.,-", c)
	await look("numbers in the world")
	H.banner("第三波", "Wave 3 · SURGE", "The horde floods in · x1.5", "charge"); await look("banner")
	H.toast("A test of the toast: 100% · ×2 → ✓"); await look("toast")
	U.close_choice()
	for q in ["openInventory", "openWeapons", "openCastle", "controls", "open_pause"]: U.call(q); await look(q); U.close_pause()
	var Tw: Node = U.tw; var P: Node = root.get_node("Possess"); var C: Node = root.get_node("Captain")
	for pl in W.plots: pl.open = true
	Tw.build(W.plots[0]); await look("build cards"); U.close_choice()
	var tower = G.raise_tower(W.plots[0], "yagura") if W.plots[0].tower == null else W.plots[0].tower
	if tower == null: tower = W.plots[0].tower
	Tw.open_menu(tower); await look("tower menu"); Tw.close_menu()
	Tw.upgrade_choice(tower); await look("upgrade cards"); U.close_choice()
	Tw.vows(tower); await look("vow cards"); U.close_choice()
	paused = false
	C.x = tower.x; C.z = tower.z + 4.0; await look("on foot")
	P.enter(tower); await create_timer(1.0).timeout; await look("in a tower")
	for id in ["kohitsuji", "inu"]: for i in 3: G.dev.act("s", [id])
	await create_timer(3.0).timeout; await look("a fight")
	var extra: Array = Gl._extra.keys(); extra.sort()
	if extra.size(): fails += 1; print("  MISSING sizes %s (drawn on demand, a stall of %.0f ms): add them to KsGlyphs.SIZES or TITLES" % [extra, Gl.ms - t0])

