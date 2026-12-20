extends SceneTree
## Headless: Save / Meta / Armory / Perf. godot --headless --path . --script tests/meta_test.gd  (prints META PASS / FAIL)
var fails := []
func ok(c: bool, what: String) -> void:
	if not c: fails.append(what)

func _initialize() -> void:
	await process_frame
	var S: Node = root.get_node("Save")
	var M: Node = root.get_node("Meta")
	var A: Node = root.get_node("Armory")
	S.dev_on = true   # never touch a real save from a test
	S.data = S.fresh_save()
	ok(S.data.settings.master == 0.85 and S.data.settings.rev == 2, "fresh settings")
	# round trip through a V6.2-style code
	S.data.rank = 7; S.data.codex.enemies.append("hare")
	var code: String = S.export_code()
	ok(code.begins_with("KRKR1:"), "code prefix")
	S.data = S.fresh_save()
	ok(S.import_code(code) and int(S.data.rank) == 7 and S.data.codex.enemies.has("hare"), "import round trip")
	ok(not S.import_code("KRKR1:nonsense"), "bad code refused")
	# a code made by V6.2 itself (btoa(unescape(encodeURIComponent(JSON)))) with old named gear and a Japanese name
	var js := '{"rank":3,"cxp":10,"unlocked":4,"gear":{"owned":["kurogane","ryurin"]},"castle":{"relics":["a"],"asc":{"gun":6}},"settings":{"music":0.3},"note":"絡繰"}'
	ok(S.import_code("KRKR1:" + Marshalls.utf8_to_base64(js)), "v6.2 code")
	ok(S.data.gear.slots.weapon.r == 2 and S.data.gear.slots.armor.r == 4 and S.data.gear.slots.armor.tok == 6, "old gear converted")
	ok(S.data.castle.asc.gun == 16 and S.data.settings.music == 0.3 and S.data.settings.autoWave == false, "castle/settings sanitised")
	ok(S.data.note == "絡繰", "utf8")
	# Meta
	S.data = S.fresh_save()
	var ups: Array = M.add_cxp(260 + 312)
	ok(ups == [2, 3] and M.has("horai") and M.has("shimenawa"), "rank ups + charms: %s" % [ups])
	ok(M.rank_info().title == "Squad Leader" and M.rank_need(3) == 374, "rank info")
	# Armory
	ok(A.grant("armor_rare") and A.tier("armor") == 2, "unlock")
	ok(A.grant("tok_armor") and A.st("armor").tok == 1 and A.upgrade("armor") and A.st("armor").u == 1, "token + upgrade")
	ok(absf(A.power("hp") - (60 + 3)) < 0.001 and A.power("armor") > 22, "power")
	ok(A.roll(true, 11) != "", "roll")
	# Perf
	var P: Node = root.get_node("Perf")
	ok(P.TIERS.size() == 5 and P.q("lodD") != null and P.sim_hz() > 0, "perf tiers")
	print("META ", "PASS" if fails.is_empty() else "FAIL " + str(fails))
	quit(0 if fails.is_empty() else 1)
