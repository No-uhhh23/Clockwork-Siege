extends SceneTree
## A save two thirds through the campaign (Noah, Dec 24, 2026): 8 of the 12 realms won, everything a player would normally hold by then, so
## the late game can be played without playing up to it. Numbers: HANDOFF "Save files". It only writes OUT, never the game's own files.
##   godot --headless --path . --script tools/saves/make_two_thirds.gd -- --out=/tmp/karakuri.save.v1.slot2.json
const WON := 8
const CAP_LV := 80
# tests/progress_sim.gd: a realm pays about 30 Weapon Upgrades and 4 to 5 upgrades for each piece of gear. The sword and the bow raised, the others as found
const LINES := {"blade": 46, "bow": 36, "axe": 12, "hammer": 18, "sling": 16, "spear": 24}
const THROWS := {"shuriken": 15, "kunai": 10, "horoku": 8, "chakram": 10, "thunder": 10, "fuuma": 12}
const IN_HAND := 14
const GEAR := {"weapon": [3, 39, 2, 14], "armor": [3, 38, 2, 9], "helmet": [2, 37, 1, 6], "banner": [2, 36, 1, 4], "boots": [3, 37, 2, 6]}   # rarity, upgrades, in hand, tempering
const SHOP := {"walls": 9, "outer": 7, "masonry": 5, "masons": 4, "cannons": 8, "loops": 6}   # the first lines of each column; the rest below
const POSTS := 2

func _init() -> void:
	await process_frame
	var out := "/tmp/two_thirds.json"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--out="): out = a.substr(6)
	var S := root.get_node("Save"); var A := root.get_node("Arms"); var C := root.get_node("Castle"); var M := root.get_node("Meta"); var K := root.get_node("KsData"); var W := root.get_node("Waves")
	var maps: Array = K.table("maps")
	S.data = S.fresh_save(); var d: Dictionary = S.data
	d.label = "Two thirds through"
	d.unlocked = WON + 1
	var cxp := 0.0; var kills := 0.0; var bosses := 0; var met := {}
	for i in WON:
		d.maps[maps[i].id] = {"won": true, "best": int(maps[i].waves), "free": 0, "crests": [7, 7, 5, 7, 1, 5, 1, 3][i]}
		cxp += (int(maps[i].waves) * 16 + 250) * (1.0 + i * 0.25)
		for w in range(1, int(maps[i].waves) + 1):
			var wd: Dictionary = W.make(i, w)
			for g in wd.groups: met[g.id] = true; kills += g.count
			for k in ["heart", "warlord", "dread"]: if wd.get(k) is Dictionary and wd[k].get("id"): met[wd[k].id] = true
			for k in ["titans", "brutes", "dread_join", "giants"]: if wd.get(k) is Array: for g in wd[k]: met[g.get("id", "kagebo")] = true
			if wd.boss != null: met[wd.boss] = true; bosses += 1; cxp += 120 * (1.0 + i * 0.25)
			if wd.warlord != null: bosses += 1; cxp += 120 * (1.0 + i * 0.25)
	M.add_cxp(cxp)
	for l in range(1, CAP_LV): d.capXp += 10 + 6 * (l - 1)
	# what he has met and been told
	d.codex.enemies = met.keys(); d.codex.intro = met.keys()
	d.story = {"intro": load("res://scripts/game/story.gd").VER, "lessons": 1, "castleLesson": 1}
	for id in ["block", "throw", "move", "build", "drum", "aim", "lead", "repair", "evolve", "relic", "carry", "climb", "hop", "gold", "guard", "gear", "arms", "keep", "sword", "fire", "castle", "upall", "out"]: d.guide.done[id] = 1
	d.tutorial = {"earlyCall": 1, "rage": 3}
	d.stats.merge({"kills": roundf(kills), "bossKills": bosses, "battles": WON + 3, "wins": WON}, true)
	# weapons: all that the first realms hold, the sword ahead
	var arms: Dictionary = A.S()
	for f in A.FIND: if int(f.realm) < WON: (arms.got if f.main else arms.own)[f.id] = 1
	for k in LINES: arms.lv[k] = LINES[k]
	for k in THROWS: arms.tlv[k] = THROWS[k]
	A.pay_crests(true); arms.tok = IN_HAND
	for s in GEAR: var g: Array = GEAR[s]; d.gear.slots[s] = {"r": g[0], "u": g[1], "tok": g[2], "tq": g[3]}
	# the castle Castle.expected_castle gives a player on reaching this realm, with what gold bought on top
	var c: Dictionary = C.expected_castle(WON, false); d.castle = c
	c.shop = SHOP.duplicate(); c.posts = POSTS; c.shop.posts = POSTS
	for k in C.SHOP: if not c.shop.has(k) and not (k in ["offering", "posts"]): c.shop[k] = 3
	c.keep = {"tree": "gun", "picks": {"gun": {}}}
	for t in range(2, 6): if 1 + c.relics.size() >= C.KEEP_AT[t]: c.keep.picks.gun[str(t)] = "a"
	d.settings = {}   # (the player's own come along when he opens it)
	var f := FileAccess.open(out, FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
	var b: Dictionary = S.sanitize(JSON.parse_string(FileAccess.get_file_as_string(out)))
	print("MADE %s: %d realms, captain %d, rank %d, castle stage %d, sword %d, %d foes met, %d kills, shop %s" % [out, b.maps.size(), CAP_LV, b.rank, 1 + b.castle.relics.size(), b.arms.lv.blade, b.codex.enemies.size(), b.stats.kills, b.castle.shop])
	print("arms ", b.arms); print("buffs ", b.castle.buffs, " works ", b.castle.works, " asc ", b.castle.asc)
	quit()
