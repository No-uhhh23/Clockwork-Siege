extends SceneTree
## On every choice card the second line must tell something the first one does not: no run of three words said twice, and at most
## a third of its telling words already in the tag. Reads all castle cards (every level), works, and tower cards.
##   godot --headless --path . --script tests/card_text_test.gd [-- --list]
const SMALL := ["a", "an", "the", "of", "and", "or", "on", "in", "at", "to", "it", "its", "for", "every", "each", "with", "is", "are", "by", "from", "near", "all", "that", "them", "they", "foe", "foes", "castle", "tower", "towers"]
var bad := 0
var seen := {}

func words(s: String) -> Array:
	var o := []
	for m in RegEx.create_from_string("[\\p{L}\\d%+−-]+").search_all(s.to_lower().replace("·", ".")): o.append(m.get_string())
	return o
func stem(w: String) -> String: return w.trim_suffix("s").trim_suffix("ing").trim_suffix("ed").trim_suffix("e")

func check(what: String, tag: String, desc: String) -> void:
	if seen.has(what + tag + desc): return
	seen[what + tag + desc] = true
	if "--list" in OS.get_cmdline_user_args(): print("  ", what, " | ", tag, " | ", desc)
	var why := ""
	if tag == "" or desc == "": why = "an empty line"
	var a := words(tag); var b := words(desc)
	var runs := {}
	for i in a.size() - 2: runs[" ".join(a.slice(i, i + 3))] = true
	for i in b.size() - 2:
		var r := " ".join(b.slice(i, i + 3))
		if runs.has(r): why = "says \"%s\" twice" % r
	var A := {}
	for w in a: A[stem(w)] = true
	var tell := b.filter(func(w): return not w in SMALL)
	var again := tell.filter(func(w): return A.has(stem(w)))
	if again.size() * 3 > tell.size(): why = "repeats %s" % [again]
	if why != "": bad += 1; print("  FAIL ", what, ": ", why, "\n    ", tag, "\n    ", desc)

func _init() -> void:
	await process_frame
	root.add_child(load("res://scenes/main.tscn").instantiate())
	var G := root.get_node("Game"); var C := root.get_node("Castle"); var CC := root.get_node("CastleCards"); var U := root.get_node("UI"); var B := root.get_node("Battle")
	var D := root.get_node("KsData")
	for i in 10: await process_frame
	G.dev_enter(8)
	for i in 60: await process_frame
	G.dev.close()
	var keep: Dictionary = C.P.duplicate(true)
	B.gate = B.gate_max * 0.5   # Masons' Night comes only to a hurt castle
	var ids := {}
	for lv in [0, 1, 2, 4, 8, 11, 20, 38]:
		for t in ["asc", "shop", "boon", "works"]: C.P[t] = {}
		for k in C.ASC: C.P.asc[k] = mini(lv, int(C.ASC[k].max))
		for k in C.SHOP: C.P.shop[k] = lv
		for k in D.table("boon"): C.P.boon[k] = mini(lv, int(D.table("boon")[k].max))
		for k in C.WORKS: C.P.works[k] = mini(lv, int(C.WORKS[k].max))
		for r in 6:   # (each deal shuffles four of the workshop's lines in)
			for c in CC.pool():
				ids[c.id] = true; check(c.id, c.tag, c.desc)
		for k in C.SHOP:
			if C.SHOP[k].get("gift") != false and not k in ["cannons", "volley"]:
				var line: String = U.shop_line(C, k, lv + 2)
				check("shop:" + k, line, CC.said("shop", k, line, C.SHOP[k].tip)[1])
		for k in C.WORKS:
			if lv < int(C.WORKS[k].max): check("work:" + k, C.work_tag(k), C.WORKS[k].desc)
	for t in keep: C.P[t] = keep[t]
	for k in CC.MORE.boon: if not D.table("boon").has(k): bad += 1; print("  FAIL no such boon: ", k)
	for k in CC.MORE.asc: if not C.ASC.has(k): bad += 1; print("  FAIL no such part: ", k)
	for k in CC.MORE.shop: if not C.SHOP.has(k): bad += 1; print("  FAIL no such line: ", k)
	for k in D.table("boon"): if not ids.has("boon:" + k): bad += 1; print("  FAIL never dealt: ", k)
	var q := ["heisha", "onmyo", "yagura"]; var i := 0
	while i < q.size():
		var id: String = q[i]; i += 1
		var T: Dictionary = D.entry("towers", id)
		check(id, U.tw.path_says(id) if int(T.tier) == 1 else U.tw.card_says(id, U.tw.role_of(id)), U._card_desc(T.desc))
		for n in T.get("next", []): if not n in q: q.append(n)
	print("CARD TEXT PASS (%d cards)" % seen.size() if bad == 0 else "CARD TEXT FAIL (%d)" % bad); quit(mini(bad, 1))
