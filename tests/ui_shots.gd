extends SceneTree
## Screenshots of the menus and the HUD with a fake mid-campaign save.
## xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/ui_shots.gd -- --out=shots/ui [--only=title,hud]
var out := "shots/ui"
var only := []
var size := Vector2i(1920, 1080)

func fake_save(S: Node) -> void:
	S.dev_on = true
	S.data = S.fresh_save()
	var d: Dictionary = S.data
	d.unlocked = 5; d.capXp = 900; d.ngReady = false
	for id in ["kofu", "ford", "jinju", "pass"]:
		d.maps[id] = {"won": true, "best": 50}
	d.maps["kofu"].free = 64; d.maps["kofu"].crests = 7; d.maps["ford"].crests = 5; root.get_node("Battle").crests_new = 6
	d.castle.relics = ["mirror", "jewel", "sword"].filter(func(x): return true)
	var rd: Array = root.get_node("KsData").table("relic_defs")
	d.castle.relics = rd.slice(0, 9).map(func(r): return r.id)
	d.castle.rlv = 14
	d.castle.keep.tree = "tesla"
	d.run = {"v": 4, "map": 4, "wave": 17}
	d.codex.enemies = root.get_node("KsData").table("enemy_defs").slice(0, 22).map(func(e): return e.id)
	d.codex.vows = ["tetsugaki", "benkei"]
	d.codex.forms = ["nagae"]
	d.gear.slots.weapon = {"r": 2, "u": 17, "tok": 2, "tq": 12}
	d.gear.slots.armor = {"r": 3, "u": 22, "tok": 0, "tq": 0}
	d.gear.slots.helmet = {"r": 1, "u": 9, "tok": 1, "tq": 0}
	d.gear.slots.banner = {"r": 0, "u": 4, "tok": 0, "tq": 0}
	root.get_node("Meta").add_cxp(9000)
	root.get_node("Armory")._pw = null

func shot(name: String) -> void:
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw; await process_frame   # (that signal comes from the render thread: back to the main one before anything else)
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)

func want(n: String) -> bool: return only.is_empty() or only.has(n)

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--only="): only = a.substr(7).split(",")
		if a.begins_with("--size="): size = Vector2i(int(a.substr(7).get_slice("x", 0)), int(a.get_slice("x", 1)))
	DirAccess.make_dir_recursive_absolute(out)
	root.size = size
	await process_frame
	fake_save(root.get_node("Save"))
	var U: Node = root.get_node("UI")
	if want("title"): U.title(); await shot("title")
	if want("campaign"): U.campaign(); await shot("campaign")
	if want("campaign_lost"):
		var SV: Node = root.get_node("Save"); var was: Variant = SV.data.run
		SV.data.run = null; SV.data.checks = {"twin": {"v": 4, "map": 4, "wave": 29, "stats": {}}}; U.campaign(); await shot("campaign_lost"); SV.data.run = was
	if want("settings"): U.settings(); await shot("settings")
	if want("codex"):
		U.codex("enemies")
		for i in 60: await process_frame
		await shot("codex")
	if want("armory"): U.relics("gear"); await shot("armory")
	if want("forge"):
		U.relics("gear")
		var f = U.forge("weapon", "Weapon")
		for i in 8: await process_frame
		f.strike()
		await shot("forge")
		f.n = 2; f.res.assign([2, 2]); f.lock = false; f.p = f.c; f.strike()
		await create_timer(0.8).timeout
		await shot("forge_done")
		f.close()
	if want("charms"): U.relics("charms"); await shot("charms"); U.relics("relics"); await shot("relics")
	if want("vows"):
		U.vows({"form": "nagae"})
		for i in 20: await process_frame
		await shot("vows"); U.close_choice()
	if want("victory") or want("defeat"):
		var B: Node = root.get_node("Battle"); B.map = root.get_node("Waves").MAPS[0]; B.wave = 50; B.stats = {"kills": 1384, "gear": 3}
		if want("victory"): root.get_node("Arms").crest_paid = {"kofu": 5}; root.get_node("Battle").crests_new = 5; U.victory({"first": true, "cxp": 1240}); await create_timer(2.6).timeout; await shot("victory")
		if want("defeat"): root.get_node("Save").data.checks = {B.map.get("id", "kofu") if B.map else "kofu": {"v": 4, "map": 0, "wave": 29, "stats": {}}}; B.wave = 31; U.defeat({"cxp": 420}); await create_timer(2.0).timeout; await shot("defeat")
	if only.has("pause"):
		U.start_battle(0, null)
		for i in 60: await process_frame
		U.open_pause(); await shot("pause"); U.close_pause()
	if only.has("battle"):   # the real thing: UI starts realm 1 through Battle, World builds it, the HUD reads it
		U.start_battle(0, null)
		for i in 240: await process_frame
		await shot("battle")
	if only.has("weapons"):   # the Weapons menu (I): a few lines found and grown, throwables
		U.start_battle(0, null)
		for i in 30: await process_frame
		var A: Node = root.get_node("Arms")
		for id in ["kunai", "bow", "horoku", "sling"]: A.grant(id)
		A.add_tok(80, true)
		for i in 14: A.upgrade("blade")
		for i in 23: A.upgrade("bow")
		for i in 6: A.upgrade("sling")
		for i in 5: A.up_throw("shuriken")
		A.set_main("bow"); A.pick_form("bow", 1)
		U.openWeapons()
		await shot("weapons")
		U.close_pause()
	if only.has("inventory"):   # Upgrades & Gear (U)
		U.start_battle(0, null)
		for i in 60: await process_frame
		U.openInventory()
		for i in 30: await process_frame
		await shot("inventory")
		U.close_pause()
	if only.has("castle"):   # Castle Upgrades (O)
		U.start_battle(0, null)
		for i in 30: await process_frame
		var CS: Node = root.get_node("Castle")
		root.get_node("Loot").gold = 1e6
		for k in ["walls", "walls", "walls", "masons", "masons", "masons", "fangs", "loops", "arsenal", "arsenal", "arsenal", "lookout", "forge", "chest", "racks"]: CS.buy_shop(k)
		root.get_node("Loot").gold = 2480
		U.openCastle()
		await shot("castle")
		U.close_pause()
	if only.has("find"):   # WeaponFind: the bow rising out of the ground in front of the captain (the game's own camera)
		U.start_battle(0, null)
		for i in 200: await process_frame
		for n in ["Enemies", "Battle"]: root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
		var A: Node = root.get_node("Arms"); A.S().got.erase("bow"); A.due = A.FIND_BY.bow
		var H: Node = root.get_node("Hud"); var FI: Node = H.intro
		FI.queue.clear(); FI.gap_t = 99.0; H.guide.visible = false
		var w3 := Node3D.new(); root.add_child(w3)
		var env := WorldEnvironment.new(); env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.42, 0.5, 0.6)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.6, 0.62, 0.7)
		env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment.glow_enabled = true; w3.add_child(env)
		var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); sun.light_energy = 1.2; w3.add_child(sun)
		var cam := Camera3D.new(); w3.add_child(cam); cam.fov = 40; cam.current = true
		FI.start_find()
		var c: Dictionary = FI.cur
		cam.position = Vector3(c.x + 3.5, c.y + 2.4, c.z + 4.0); cam.look_at(Vector3(c.x, c.y + 1.1, c.z))
		H.process_mode = Node.PROCESS_MODE_DISABLED
		for i in 17: FI.update(0.1)
		for i in 20: await process_frame
		await shot("find")
		H.process_mode = Node.PROCESS_MODE_INHERIT
		FI.finish(); FI.gap_t = 99.0
		for i in 30: await process_frame
		await shot("find_tip")
	if only.has("loot"):   # field loot: a great engine's hoard (coins, gems, a relic, gear and the outlined upgrades)
		U.start_battle(0, null)
		for i in 200: await process_frame
		for n in ["Enemies", "Battle"]: root.get_node(n).process_mode = Node.PROCESS_MODE_DISABLED
		var L: Node = root.get_node("Loot"); var B: Node = root.get_node("Battle"); B.wave = 10
		seed(3)
		var gx := 26.0; var gz := 14.0
		L.on_kill({"def": {"size": "XXL", "weight": 1, "center": 1.5}, "size": "XXL", "x": gx, "y": 0.0, "z": gz, "boss": true, "lk": 1.0}, null)
		L.drop_gear(gx - 3, gz + 2, "tok_arms"); L.drop_gear(gx + 3, gz + 2, "tok_head")
		for i in 90: await process_frame
		var w3 := Node3D.new(); root.add_child(w3)
		var env := WorldEnvironment.new(); env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0.42, 0.5, 0.6)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.6, 0.62, 0.7)
		env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment.glow_enabled = true; w3.add_child(env)
		var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -30, 0); sun.light_energy = 1.2; sun.shadow_enabled = true; w3.add_child(sun)
		var cam := Camera3D.new(); w3.add_child(cam); cam.fov = 42; cam.current = true
		var gy: float = root.get_node("World").ground_y(gx, gz)
		cam.position = Vector3(gx, gy + 9.0, gz + 13.0); cam.look_at(Vector3(gx, gy + 0.5, gz + 1.0))
		root.get_node("Hud").guide.visible = false
		L.drop_relic(gx - 60, gz - 30, L.RELIC_DEFS[0].id); L.drop_gear(gx + 50, gz - 40, "tok_head")
		for i in 30: await process_frame
		print("loot: coins %d relics %d gears %d" % [L.coins.size(), L.relics.size(), L.gears.size()])
		await shot("loot")
	if only.has("towers"):   # the real Towers port: build cards, the tower panel, the possession HUD
		U.start_battle(0, null)
		for i in 60: await process_frame
		var B: Node = root.get_node("Battle"); B.rights = 2
		var pl: Variant = null
		for p in root.get_node("World").plots:
			if p.open and p.tower == null: pl = p; break
		if pl == null:   # a sword-start realm opens no plot before the first warlord: open one for the pictures
			for p in root.get_node("World").plots:
				if p.tower == null: pl = p; pl.open = true; break
		U.tw.build(pl)
		await shot("build_cards")
		U._choice_pick.call(2)
		var t: Variant = pl.tower
		U.tw.snooze[t] = 1e9   # no evolve cards popping up over the pictures
		t.kp = 1e6; t.dur = t.dur_max * 0.6
		root.get_node("Loot").gold = 640
		if root.get_node("Captain").ctl: root.get_node("Captain").release_control()   # Game puts him on foot: the map view shows the panel
		root.get_node("Cam").focus(t.x, t.z)
		root.get_node("Hud").select(t)
		for i in 10: await process_frame
		await shot("tower_panel")   # with its range ring on the ground (brief 15)
		root.get_node("Loot").gold = 4000
		root.get_node("Castle").P.buffs.merge({"hp": 6, "cannon": 4, "gold": 3}, true)
		root.get_node("Castle").recalc()
		root.get_node("Hud").select("castle")
		for i in 5: await process_frame
		await shot("castle_panel")
		root.get_node("Hud").select(t)
		root.get_node("Possess").enter(t, {"preserve_view": false})
		root.get_node("Possess").res = 72
		for i in 40: await process_frame
		await shot("possess")
	if want("hud") and root.has_node("Hud"):
		U.clear()
		var fake: Node = load("res://tests/hud_fake.gd").new()
		fake.name = "FakeWorld"
		root.add_child(fake)
		fake.install(root)
		await shot("hud")
		if want("foot"):   # on foot: vitals, radar, crosshair, level badge, prompt, weapon
			root.get_node("Captain").ctl = true
			root.get_node("Battle").gate = 140.0
			await shot("foot")
		if want("intro"):   # a newcomer's close-up (title + letterbox) and two cards at the right
			var H: Node = root.get_node("Hud")
			var L: Array = root.get_node("Enemies").list
			H.intro.card(L[0]); H.intro.card(L[3])
			var defs: Array = root.get_node("KsData").table("enemy_defs")
			L[5].def = defs.filter(func(d): return d.has("lore"))[0] if defs.any(func(d): return d.has("lore")) else defs[20]
			H.intro.start(L[5])
			H.intro.cur.dur = 60.0   # hold it for the picture (software rendering is slow)
			for i in 30: await process_frame
			await shot("intro")
	quit()
