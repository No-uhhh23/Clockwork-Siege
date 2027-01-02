extends Node
## V6.2 CastleCards (section 20, batch 47/49/53): every few waves the castle ascends and deals cards by rarity (common, rare, epic,
## legendary, elite from the seventh realm), with a pity counter (Castle.P.luck), Loaded Dice, a paid re-deal, and the founding
## cards it must have (the outer wall's sections, the first works cannon). Castle.offer_ascend calls deal/take (bots) or offer.
## The screen is UI.choice. Every weight is V6.2's.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const RAR_LUCK := {"epic": 3.2, "legendary": 0.55, "dice": 2.6}
const FOUNDING := {"name": "Foundation", "col": "#e6c58c", "w": 0}

var last := {}          # families dealt last time (a set)
var _work: Callable

## A card has two lines: the tag gives the numbers, the line under it says something the tag does not (how it works, what it looks like,
## what a higher level adds). V6.2's tips repeat the tag, so the cards take their second line from here: id: line, or id: [tag, line].
## The tips stay in data/ for the castle panel and the banners, where they stand alone. tests/card_text_test.gd reads every card.
const MORE := {
	"asc": {
		"gun": "They stand in the gaps of the wall and fire at any engine in reach. A long row of them earns long guns and snipers.",
		"turret": ["+1 wall turret", "Turret archers loose three arrows at a time at the closest foe."],
		"fire": ["Beacon fires burn foes near the walls", "Braziers blaze along the parapet. Every level burns hotter."],
		"ward": ["Sears every foe near the castle", "A ring of spirit light around the walls, wider and stronger with every level."],
		"gold": "Gold leaf spreads over the roofs and gates, for all the land to see.",
		"rod": ["+1 thunder rod", "Each one throws lightning at a foe near the castle and stuns it for a moment. The more there are, the more often they strike."],
		"iron": ["+8% castle health", "Spiked iron plates on one side of the wall. Engines that batter the castle are cut by them."],
		"gunR": "Longer, rifled barrels. The snipers at the windows get them too.",
		"gunF": "Drilled crews. The snipers at the windows learn it too.",
		"gunD": "Heavier iron shot. The snipers at the windows load it too."},
	"shop": {
		"walls": "Another course of stone, all the way round.",
		"outer": "For every section that stands, and every one still to come.",
		"masonry": "Engineers mend the holes faster too.",
		"masons": "They climb the scaffolds as soon as the last foe has fallen.",
		"gatearm": "Thick iron plating where the rams strike.",
		"fangs": "They bite back at whoever batters the castle.",
		"spikes": "Fresh points for the stakes outside the wall.",
		"loops": "It counts for the wall turrets as well.",
		"keep": "The thunder rods on the wall strike harder with it.",
		"reload": "Worth most when you man the great weapon yourself.",
		"arsenal": "Better powder, steel and charms for every crew.",
		"lookout": "Watchers on the roofs call out foes before the crews can see them.",
		"veteran": "Their next form comes sooner.",
		"quarter": "Spare parts lie sorted and ready, so less goes to waste.",
		"drills": "It holds for every squad your Barracks send out.",
		"forge": "Fresh steel from the castle’s own anvil.",
		"chest": "It adds to the Treasury and the Golden Roofs.",
		"racks": "Whatever you throw is back in your pouch at the next one.",
		"purse": "It counts from the next battle on."},
	"boon": {
		"dragon": "It sleeps coiled around the keep between flights. Each level: hotter fire, shorter sleep.",
		"storm": "The sky darkens again and again through a wave. Each level: five more bolts, and a shorter wait.",
		"phoenix": ["The castle rises again when it falls", "Back to 60% health, in a blast of fire that sweeps the walls clear. Once a battle for every level."],
		"comet": "It leaves a crater, and what survives it burns. Each level: a wider blast, and a shorter wait.",
		"drums": "The drums on the wall never stop, in this battle or any after it.",
		"edge": "An oath sworn before the whole garrison. It holds in every battle from now on.",
		"grit": "The masons set every stone deeper. It stays that way for good.",
		"tithe": "The villages send their rice tithe up the road, now and in every battle to come.",
		"oil": "Cauldrons on the parapet tip over where the crowd is thickest. Each level: more oil, and a shorter wait.",
		"volley": "The whole garrison shoots over the walls at once. Each level: five more arrows, and a shorter wait.",
		"bell": "The sound rolls out from the keep like a wave. Each level: farther, harder and sooner.",
		"banners": "The allied clans fly their colours over the field, in this battle and all to come.",
		"kami": "It crosses the land from one end to the other. Each level: a deeper cut, and a shorter wait.",
		"e_wrath": "That is the dragon, the storm, the stars, the bell, the oil, the arrows and the wind: all that you own.",
		"e_mountain": "Iron is poured over the stone until the walls stand like a cliff.",
		"e_mint": "The castle strikes its own koban, stamped with your crest.",
		"e_standard": "The shogun’s own colours fly over the field, and no crew wants to be seen resting.",
		"e_blade": "The shogun’s own sword is given into your keeping.",
		"e_stars": "The sky breaks open over the thickest crowds. Each level: bigger blasts, and a shorter wait."}}

## [tag, second line] of a card
func said(kind: String, id: String, tag: String, tip: String) -> Array:
	var m: Variant = MORE[kind].get(id, tip)
	return m if m is Array else [tag, m]

func C() -> Node: return KsU.node("Castle")
func B() -> Node: return KsU.node("Battle")
func _bv(k: String, d: Variant = 0) -> Variant:
	var b := B()
	var v: Variant = b.get(k) if b else null
	return d if v == null else v
func rar_def(r: String) -> Dictionary:
	return FOUNDING if r == "founding" else KsData.table("card_rar").get(r, FOUNDING)
func roman(n: int) -> String: return C().roman(n)
func fmt(v: float) -> String: return Kit.fmt(v)
func _banner(a: String, b: String, c: String) -> void: KsU.call_sys("Hud", &"banner", [a, b, c, "asc"])

## every card that could come up now: {id, rar, w, fam, ico, col, name, tag, desc, take: Callable(quiet)}
func pool() -> Array:
	var c := C()
	var b := B()
	var out: Array = []
	var ASC: Dictionary = c.ASC
	var SHOP: Dictionary = c.SHOP
	var BOON: Dictionary = KsData.table("boon")
	var add := func(rar: String, w: float, id: String, o: Dictionary) -> void:
		var d := {"id": id, "rar": rar, "w": w, "fam": id}
		d.merge(o, true); out.append(d)
	var can := func(id: String, n := 1) -> bool: return c.asc(id) + n <= int(ASC[id].max)
	var asc := func(id: String, n: int, over := {}) -> Dictionary:
		var A: Dictionary = ASC[id]
		var L := said("asc", id, A.get("tag", ""), A.get("tip", ""))
		var d := {"ico": A.ico, "col": A.col, "name": "%s %s" % [A.name, roman(c.asc(id) + n)], "tag": L[0], "desc": L[1], "fam": id, "take": func(q): return c.ascend(id, q, n)}
		d.merge(over, true); return d
	var shop := func(k: String) -> Dictionary:
		var D: Dictionary = SHOP[k]
		var n: int = c.shop(k) + 2
		var ui := KsU.node("UI")
		var line: String = ui.shop_line(c, k, n) if ui and ui.has_method("shop_line") else ""
		return {"ico": D.get("ico", ""), "col": D.get("col", "#d7b05a"), "name": "%s %s" % [D.name, roman(n)], "tag": line, "desc": said("shop", k, line, D.get("tip", ""))[1], "shop": k,
			"take": func(q):
				for i in 2: c.buy_shop(k, true)
				if not q: _banner("%s %s" % [D.name, roman(n)], "The castle grows", D.get("tip", ""))}
	var work := func(id: String) -> Dictionary:
		var W: Dictionary = c.WORKS[id]
		var n: int = c.work(id)
		return {"ico": W.ico, "col": W.col, "name": W.name + (" " + roman(n + 1) if n and id != "walls" else ""), "tag": c.work_tag(id), "desc": W.desc,
			"take": func(q):
				c.choose_work(id)
				if not q: _banner(W.name, "The castle grows", c.work_tag(id))}
	var boon := func(id: String) -> Dictionary:
		var D: Dictionary = BOON[id]
		var l: int = c.boon(id) + 1
		var L := said("boon", id, D.tag, D.tip)
		return {"ico": D.ico, "col": D.col, "name": "%s %s" % [D.name, roman(l)] if int(D.max) > 1 and l > 1 else D.name, "tag": L[0], "desc": L[1], "take": func(q): return c.take_boon(id, q)}
	var once := func(name: String, tag: String, ico: String, col: String, desc: String, take: Callable) -> Dictionary:
		return {"ico": ico, "col": col, "name": name, "tag": tag, "desc": desc, "take": func(q):
			take.call(q)
			if not q: _banner(name, "The castle’s fortune", tag)}
	var lines: Array = KsData.table("shop_order").filter(func(k): return SHOP.has(k) and SHOP[k].get("gift") != false and not (k in ["cannons", "volley", "missiles"]))
	lines.shuffle()
	var mi := int(_bv("map_idx", 0))
	# common
	for id in ["iron", "gold", "fire"]:
		if can.call(id): add.call("common", 1.0, id, asc.call(id, 1))
	if can.call("gun"):
		var n := mini(2, int(ASC.gun.max) - c.asc("gun"))
		add.call("common", 0.4, "gun", asc.call("gun", n, {"tag": "%d more wall cannons" % (n * 2), "fam": "cannon"}))
	for k in lines.slice(0, 4): add.call("common", 0.8, "shop:" + k, shop.call(k))
	# rare
	for id in ["turret", "ward", "rod"]:
		if can.call(id): add.call("rare", 1.0, id, asc.call(id, 1))
	for id in c.WORKS:
		if id != "walls" and c.work(id) < int(c.WORKS[id].max): add.call("rare", 0.5 if id == "stakes" else 0.45, "work:" + id, work.call(id))
	var g := cart_gold()
	add.call("rare", 0.8, "cart", once.call("Treasure Cart", "+%s gold, now" % fmt(g), "w_treasury", "#ffd24a", "A cart rolls in at the gate, heavy on its axles.", func(_q): _gold(g)))
	add.call("rare", 0.5, "dice", once.call("Loaded Dice", "Next time: four cards, and better ones", "x_dice", "#9be37a", "Epics and legendaries come up far more often in that deal.", func(_q):
		var L: Dictionary = c.P.get("luck", {}) if c.P.get("luck") is Dictionary else {}
		L.dice = 1; c.P.luck = L; c._persist()))
	if SHOP.has("missiles"):
		var ms: Dictionary = shop.call("missiles"); ms.fam = "artillery"
		add.call("rare", 0.4, "shop:missiles", ms)
	if c.asc("gun") >= 8 and ["gunR", "gunF", "gunD"].any(func(k): return can.call(k)):
		add.call("rare", 0.3, "gunX", asc.call("gunR", 1, {"ico": "w_cannon", "col": "#ffc88a", "name": "Master Gunners %s" % roman(maxi(c.asc("gunR"), maxi(c.asc("gunF"), c.asc("gunD"))) + 1),
			"tag": "Wall cannons: +15% reach and damage, 12% faster", "desc": "Old hands take over the wall’s guns, and the snipers at the windows learn from them.", "fam": "cannon",
			"take": func(q): return c.asc_raise({"gunR": 1, "gunF": 1, "gunD": 1}, q)}))
	# epic
	for id in ["turret", "ward", "rod"]:
		if can.call(id, 2):
			add.call("epic", 0.5, id + "2", asc.call(id, 2, {"name": {"turret": "Twin Turrets", "ward": "Great Spirit Ward", "rod": "Storm Spires"}[id], "tag": {"turret": "Two turrets at once", "ward": "Two levels of the Spirit Ward", "rod": "Two thunder rods at once"}[id]}))
	if can.call("gun", 3):
		var n := mini(5, int(ASC.gun.max) - c.asc("gun"))
		add.call("epic", 0.35, "gun5", asc.call("gun", n, {"name": "Broadside", "tag": "%d wall cannons at once" % (n * 2), "fam": "cannon"}))
	for id in ["comet", "drums", "edge"]:
		if c.boon(id) < int(BOON[id].max): add.call("epic", 1.0, "boon:" + id, boon.call(id))
	add.call("epic", 0.8, "harvest", once.call("Harvest Moon", "Twice the gold for 3 waves", "x_moon", "#ffe08a", "The moon hangs low and golden over the field, and every purse is heavier.", func(_q):
		if b: b.set("harvest", maxi(int(_bv("harvest", 0)), int(_bv("wave", 0))) + 3)))
	var T := KsU.node("Towers")
	if T and T.list.any(func(t): return t.form):
		add.call("epic", 0.8, "smiths", once.call("Master Smiths", "Every tower is reinforced, free", "w_forge", "#ff9a5a", "The best smiths of the land climb them all in one night. Broken towers are left out.", func(_q):
			for t in T.list:
				if t.form and not t.broken:
					t.enh += 1; t.compute_stats()
					KsU.call_sys("Units", &"sync_tower", [t, true])
			KsU.sfx("enhance", {"x": 0, "z": 0})))
	# legendary (batch 53: the dragon from realm 3 seldom, from realm 4 as before)
	for id in ["dragon", "storm", "phoenix"]:
		var w := (1.0 if mi >= 3 else 0.3 if mi >= 2 else 0.0) if id == "dragon" else 0.8 if id == "phoenix" else 1.0
		if w > 0 and c.boon(id) < int(BOON[id].max): add.call("legendary", w, "boon:" + id, boon.call(id))
	var ks: Array = ["turret", "fire", "ward", "gold", "rod", "iron"].filter(func(k): return can.call(k))
	if ks.size() >= 3:
		var M := {}
		for k in ks: M[k] = 1
		add.call("legendary", 0.8, "crown", once.call("Crown of the Shogun", "One more of everything", "rs_crown", "#ffd24a", "A turret, braziers, the ward, gold roofs, a thunder rod and an iron bastion: all of them rise at once.", func(_q): c.asc_raise(M, true)))
	var hg := cart_gold() * 5
	add.call("legendary", 0.6, "hoard", once.call("The Dragon’s Hoard", "+%s gold, now" % fmt(hg), "c_purse", "#ffd24a", "What a dragon gathered in a hundred years: five carts could not carry it.", func(_q): _gold(hg)))
	# batch 49: the new cards (and Elite, from the seventh realm)
	for id in ["grit", "tithe"]:
		if c.boon(id) < int(BOON[id].max): add.call("common", 0.9, "boon:" + id, boon.call(id))
	var Wl := KsU.node("Walls")
	if b and b.active and float(b.gate_max) > 0 and (float(b.gate) < float(b.gate_max) * 0.85 or (Wl and Wl.holes().size())):
		add.call("common", 0.7, "mend", once.call("Masons’ Night", "Full castle health, every breach closed", "x_mend", "#c8e0b8", "The masons work by lantern light until the walls look new.", func(_q):
			b.gate = b.gate_max
			if Wl:
				for sg in Wl.holes(): Wl.close(sg, true)
			KsU.sfx("enhance", {"x": 0, "z": 0})))
	for id in ["oil", "volley"]:
		if c.boon(id) < int(BOON[id].max): add.call("rare", 0.9, "boon:" + id, boon.call(id))
	for id in ["bell", "banners"]:
		if c.boon(id) < int(BOON[id].max): add.call("epic", 0.9, "boon:" + id, boon.call(id))
	if c.boon("kami") < int(BOON.kami.max): add.call("legendary", 0.9, "boon:kami", boon.call("kami"))
	if mi >= int(rar_def("elite").from) or _bv("dev_elite", false):
		for id in BOON:
			if BOON[id].get("elite") and c.boon(id) < int(BOON[id].max): add.call("elite", 1.0, "boon:" + id, boon.call(id))
	_work = work
	return out

func _gold(g: float) -> void:
	KsU.call_sys("Loot", &"add_gold", [g, 0.0, 0.0, true])
	KsU.sfx("coin", {"n": g})

## about what three waves here pay (measured over this battle; a floor for the first deals)
func cart_gold() -> float:
	var S: Dictionary = _bv("stats", {})
	var w := maxi(1, int(S.get("waves_cleared", S.get("wavesCleared", _bv("wave", 1)))))
	var avg := float(S.get("gold", 0)) / w
	return C().nice_num(maxf(120.0 + 30.0 * int(_bv("wave", 1)), avg * 2.2))

func luck() -> Dictionary:
	var L: Variant = C().P.get("luck")
	return L if L is Dictionary else {}

func leg_open() -> bool:
	return int(_bv("map_idx", 0)) > 0 or int(_bv("wave", 0)) >= int(rar_def("legendary").fromW) or bool(_bv("dev_elite", false))

## the odds of one card, as weights
func odds(dice: bool) -> Dictionary:
	var L := luck()
	var mi := int(_bv("map_idx", 0))
	var m := mi * 0.15
	var k: float = RAR_LUCK.dice if dice else 1.0
	var E := rar_def("elite")
	return {"common": 14.0 if dice else float(rar_def("common").w), "rare": float(rar_def("rare").w),
		"epic": (float(rar_def("epic").w) + m + RAR_LUCK.epic * float(L.get("epic", 0))) * k,
		"legendary": (float(rar_def("legendary").w) + m * 0.25 + RAR_LUCK.legendary * float(L.get("legendary", 0))) * k if leg_open() else 0.0,
		"elite": (float(E.w0) + float(E.wPer) * maxi(0, mi - int(E.from))) * (1.6 if dice else 1.0) if mi >= int(E.from) or _bv("dev_elite", false) else 0.0}

## the chance that at least one of n cards is legendary
func chance(n: int, dice: bool) -> float:
	var o := odds(dice)
	var t: float = o.common + o.rare + o.epic + o.legendary + o.elite
	return 1.0 - pow(1.0 - o.legendary / t, n)

func draw(list: Array, key: String) -> Variant:
	var t := 0.0
	for c in list: t += float(c[key])
	var r := randf() * t
	for c in list:
		r -= float(c[key])
		if r <= 0: return c
	return list[list.size() - 1]

## what the castle must have: the outer wall's sections (waves 3, 12, 21 ...) and the first works cannon
func founding() -> Variant:
	var c := C()
	var d := maxi(1, roundi(float(_bv("wave", 3)) / c.ASC_EVERY))
	var W: int = c.work("walls")
	if (d % 3 == 1) if W < 8 else (W < int(c.WORKS.walls.max) and d % 5 == 0): return "walls"
	return "cannon" if not c.work("cannon") else null

func deal(n: int, dice := false) -> Array:
	var pl := pool()
	var got: Array = []
	var F: Variant = founding()
	if F:
		var f: Dictionary = _work.call(F)
		f.merge({"id": "work:" + F, "rar": "founding", "fam": "work:" + F}, true)
		got.append(f)
	var guard := 0
	while got.size() < n and guard < 80:
		guard += 1
		var o := odds(dice)
		for k in o:
			if not pl.any(func(c): return c.rar == k): o[k] = 0.0
		var rar: String = draw(o.keys().map(func(k): return {"k": k, "w": o[k]}), "w").k
		var list := pl.filter(func(c): return (c.rar == rar or guard > 50) and not got.any(func(g): return g.fam == c.fam or g.id == c.id) and not (last.has(c.fam) and randf() < 0.6))
		if list.size(): got.append(draw(list, "w"))
	var L := luck().duplicate()
	for k in ["epic", "legendary"]:
		L[k] = 0 if got.any(func(c): return c.rar == k) or (k == "legendary" and not leg_open()) else int(L.get(k, 0)) + 1
	if dice: L.dice = 0
	C().P.luck = L
	last = {}
	for c in got:
		if c.rar != "founding": last[c.fam] = true
	got.shuffle()
	return got

func take(card: Dictionary, quiet := false) -> void:
	var c := C()
	var s0: Variant = null if quiet else c.stat_snap()
	c.set("_rar", card.rar)
	card.take.call(quiet)
	c.set("_rar", null)
	c._persist()
	if not quiet: c.stat_show(s0, card)   # batch 53: what it changed, in numbers

func reroll_cost(n: int) -> float: return C().nice_num(maxf(20.0, cart_gold() * 0.22) * pow(1.8, n))

## the screen: UI.choice with the cards, a paid re-deal
func offer() -> void:
	var dice := bool(luck().get("dice", 0))
	var n := 4 if dice else 3
	_show(deal(n, dice), n, dice, 0)

func _show(cards: Array, n: int, dice: bool, rolls: int) -> void:
	var c := C()
	var ui := KsU.node("UI")
	if not ui or not ui.has_method("choice"):
		if cards.size(): take(cards[0], false)
		return
	var ch := roundi(100 * chance(n, false))
	var cost := reroll_cost(rolls)
	var gold := float(Nb.v("Loot", "gold", 0))
	var sub := ("Loaded dice · choose one" if dice else "Choose one" + (" · legendary chance next time %d%%" % ch if ch > 0 else "")) + (" · Elite cards in the deck" if odds(false).elite > 0 else "")
	var view: Array = cards.map(func(q): return {"name": q.name, "ico": q.get("ico", ""), "rar": q.rar, "col": rar_def(q.rar).col, "tag": "%s · %s" % [rar_def(q.rar).name, q.get("tag", "")], "desc": q.get("desc", "")})
	var rank := roman(maxi(1, roundi(float(_bv("wave", 3)) / c.ASC_EVERY)))
	ui.choice("The castle ascends · Rank %s" % rank, sub, view, func(i: int): UI.tw.castle_done(); take(cards[i], false),
		UI.tw.castle_first().merged({"pop": rolls == 0, "label": "Deal again · %s gold" % fmt(cost), "dis": gold < cost, "go": func():
			if not KsU.call_sys("Loot", &"spend", [cost]):
				KsU.sfx("deny"); _show(cards, n, dice, rolls); return
			KsU.sfx("coin", {"n": cost})
			_show(deal(n, dice), n, dice, rolls + 1)}))
	if "asking" in ui: ui.asking = "cards"
