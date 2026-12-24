extends SceneTree
## A realm WITH the captain fighting in it: the Bot builds towers and a plain scripted captain runs to the foe nearest the castle and keeps
## cutting (flying foes too; no dodging, no tower guns, no keep: weaker than a player). The castle can fall. Every 5 waves it prints how far his levels, his weapon,
## the towers, vows, gold and castle have come; at the end how far he got. Compares balance before and after a change (same --seed).
## Run: godot --headless --path . --script tests/captain_campaign.gd -- --realm=1 [--waves=30] [--max_time=1800] [--seed=1] [--line=blade]
##   [--clv=1 captain level] [--wlv=0 weapon level] [--gu=0 every gear slot's upgrade] [--gr=-1 rarity] [--rank=0] [--nocap: no captain] [--solo: no towers, a new player's first waves]
##   [--nofeats: without Game.feats' coins and health]  [--ram=off|all: no golden ram, or every one broken]  [--wave=40 --siege=6: start at that wave with the siege that strong]
##   [--omen=0..4: this omen (KsOmens.OMENS) taken every time]
##   [--hold: the castle can't fall below half, for looking at a whole realm's income]
## The weapon grows as he plays: two of three Weapon Upgrades go to --line, the third to the shuriken. Always PASSes: a measuring tool.
const DT := 1.0 / 30.0
var C: Node; var E: Node; var B: Node; var A: Node; var S: Node
var kills := 0
var kt := []   # [wave, battle time] of his every kill: how long his streaks get (Game.feats)

func _init() -> void:
	await process_frame
	var o := {"realm": "1", "waves": "30", "max_time": "1800", "seed": "1", "line": "blade", "clv": "1", "wlv": "0", "gu": "0", "gr": "-1", "rank": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	for i in 3: await process_frame
	var G := root.get_node("Game"); var L := root.get_node("Loot"); var TW := root.get_node("Towers"); var Ar := root.get_node("Armory"); var Ca := root.get_node("Castle")
	B = root.get_node("Battle"); S = root.get_node("Save"); A = root.get_node("Arms"); C = root.get_node("Captain"); E = root.get_node("Enemies")
	S.data.story = {"intro": 1}; S.settings().intros = false; S.settings().tips = false; S.settings().autoWave = true
	var mi := int(o.realm) - 1; var line := str(o.line)
	S.data.unlocked = mi + 1; S.data.rank = int(o.rank)
	S.data.castle = Ca.expected_castle(mi, false)
	A.S(); S.data.arms.got[line] = 1; S.data.arms.main = line; S.data.arms.lv[line] = int(o.wlv)
	var L0 := int(o.clv)
	S.data.capXp = 0.0
	for l in range(1, L0): S.data.capXp += C.cap_lv_need(l)
	for s in S.data.gear.slots: S.data.gear.slots[s].u = int(o.gu); S.data.gear.slots[s].r = int(o.gr)
	Ar._pw = null
	seed(int(o.seed) * 101)
	G.start_battle(mi); 
	if not o.has("solo"):
		G.bot.enable("random", int(o.seed) * 7 + mi); B.sword_start = false
		for pl in root.get_node("World").plots:
			if pl.tower == null: pl.open = int(pl.get("lvl", 1)) <= B.plot_tier
	if not C.alive(): C.spawn()
	C.player_input = false; C.set_process(false); A.sync(); C.refresh_stats(); C.hp = C.hp_max
	C.x = 0.0; C.z = 16.0; G.feats.on = not o.has("nofeats"); G.gold_ram.on = o.get("ram", "") != "off"; G.omens.ask = o.has("omen"); G.feats.ask = true; G.dares.ask = true; G.gold_ram.ask = true
	if o.has("wave"): B.wave = int(o.wave) - 1; root.get_node("Waves").siege.P = float(o.get("siege", 6)); B.next_wave = root.get_node("Waves").make(mi, B.wave + 1)
	var t := 0.0; var last := 0; var spent := 0; var downs := 0; root.get_node("Bus").on("captainKill", func(_e = null, _b = null, _c = null): kills += 1; kt.append([B.wave, B.total_time]))
	var half := false; var was_down := false; var tap := 0.0; var stuck := 0.0; var px := Vector2.ZERO
	var cam := Camera3D.new(); main.add_child(cam); var tp := {}
	var ups := []; var lv0: int = C.lv(); var low := 1.0; var xp0: float = S.data.capXp; var earned := 0.0; var gold := float(L.gold)
	var omlow := 1.0; var omgold := 0.0; var g1 := 0.0; var took := 0
	while t < float(o.max_time) and B.active and B.wave <= int(o.waves):
		if not o.has("nocap"):
			var I: Dictionary = C.inp
			I.atk = false; I.atk_down = false; I.move = Vector2.ZERO; I.sprint = false; C.ctl = true
			var tg = null; var bd := 1e9
			for e in E.list:   # the foe nearest the castle, with some pull to the one at hand
				if not e.alive or e.untargetable: continue   # (flying foes too: his sword reaches them, and left alone they fell realm 11's castle at wave 18)
				var dc := Vector2(e.x, e.z).length()
				var dd := Vector2(e.x - C.x, e.z - C.z).length()
				var k: float = dc * 0.5 + dd
				if dd < 4.5: k = dd - 1000.0   # whoever is at hand first: the one nearest the castle may stand behind its wall
				if dc < 70.0 and k < bd: bd = k; tg = e
			if tg != null and C.mode != "down":
				var d := Vector2(tg.x - C.x, tg.z - C.z)
				C.cam_yaw = atan2(d.x, d.y)
				var near: float = d.length() - float(tg.def.get("rad", 1.0)) * tg.scale
				var gun: bool = line in ["bow", "sling", "spear"]   # he shoots from where he stands once a foe is within 28 m, leading it a little
				if gun:
					var tt: float = d.length() / 60.0
					cam.position = Vector3(C.x, C.y + 2.2, C.z)
					var at := Vector3(tg.x + (tg.x - float(tp.get("x", tg.x))) / DT * tt, tg.y + float(tg.def.get("center", 0.6)) * tg.scale, tg.z + (tg.z - float(tp.get("z", tg.z))) / DT * tt) if tp.get("e") == tg else Vector3(tg.x, tg.y + 0.6, tg.z)
					cam.look_at(at); C.camera = cam; C.aim_dir = -cam.global_basis.z; tp = {e = tg, x = tg.x, z = tg.z}
					I.aim = false; I.atk = near < 28.0
				if near > (24.0 if gun else 1.8):
					I.move = Vector2(0, 1); I.sprint = near > 8.0
					stuck = stuck + DT if Vector2(C.x, C.z).distance_to(px) < 0.12 else 0.0   # held by a wall, or sliding along it
					if stuck > 1.5: C.x += d.normalized().x * 3.0; C.z += d.normalized().y * 3.0; C.y = C.ground_y(C.x, C.z); stuck = 0.0
				px = Vector2(C.x, C.z)
				tap -= DT
				if not gun and near < 3.0 and tap <= 0.0: tap = 0.17; I.atk_down = true; I.atk = true; I.atk_held = 0.0
			C.step(DT, DT)
			var dn: bool = C.mode == "down"
			if dn and not was_down: downs += 1
			was_down = dn
		var g0: float = L.gold
		if G.omens._wait > 0.0: G.omens._wait = -1.0; G.omens.dealt = [int(o.omen)]; G.omens.take(0); took += 1
		if B.wave % 10 in [7, 8] and B.gate_max > 0: omlow = minf(omlow, B.gate / B.gate_max); omgold = float(B.stats.gold) - g1   # (the two waves an omen holds)
		elif B.wave % 10 < 7: g1 = float(B.stats.gold)
		G.step_sim(DT); t += DT
		if o.get("ram", "") == "all" and G.gold_ram.e != null and G.gold_ram.e.age > 5.0: E.damage(G.gold_ram.e, 1e12, "true", C.src)
		if o.has("hold") and B.gate_max > 0: B.gate = maxf(B.gate, B.gate_max * 0.5)
		if L.gold > g0: earned += L.gold - g0
		low = minf(low, B.gate / maxf(1.0, B.gate_max))
		for g in L.gears.duplicate(): L.take_gear(g, "villager")
		for s in S.data.gear.slots:
			if int(S.data.gear.slots[s].tok) > 0: Ar.upgrade(s)
		while A.tok() > 0:
			if spent % 3 == 2:
				if not A.up_throw("shuriken"): break
			elif not A.upgrade(line): break
			spent += 1
		if C.lv() > lv0:
			lv0 = C.lv(); ups.append(int(t))
		if o.has("solo") and B.wave != last: last = B.wave; print("CC solo wave %d t%d castle %.0f/%.0f low %.0f%% captain lv %d kills %d of %d gold %d" % [B.wave, t, B.gate, B.gate_max, low * 100, C.lv(), kills, B.stats.kills, L.gold])
		if B.wave != last and B.wave % 5 == 1:
			last = B.wave
			var st := 0; var vows := 0; var forms := 0; var tl := 0; var enh := 0
			for tw in TW.list:
				if tw.form: forms += 1; tl += int(tw.level); st += int(tw.stars); enh += int(tw.enh); vows += 1 if tw.vow else 0
			print("CC r%d w%d t%d | captain lv %d (+%d) kills %d of %d downs %d dmg_base %.0f weapon lv %d | towers %d levels %d vows %d stars %d enh %d | gold earned %d in hand %d | castle %.0f/%.0f stage %s | siege x%.2f" % [mi + 1, B.wave, t, lv0, lv0 - L0, kills, B.stats.kills, downs, C.dmg_base, A.lv(line), forms, tl, vows, st, enh, earned, L.gold, B.gate, B.gate_max, str(Ca.stage()), root.get_node("Waves").siege.P])
		if B.gate_max > 0 and B.gate / B.gate_max < 0.5 and not half:   # what is bringing it down
			half = true
			var by := {}
			for e in E.list:
				if e.alive and Vector2(e.x, e.z).length() < 40.0:
					var nm: String = str(e.def.get("id", e.size)) + ("*BOSS" if e.boss else "*warlord" if e.warlord else "*brute" if e.brute else "")
					by[nm] = by.get(nm, 0) + 1
			print("CC HALF at wave %d t%d: %d foes, near the castle %s, captain %s %.0f m out hp %.0f%%" % [B.wave, t, E.list.size(), by, C.mode, Vector2(C.x, C.z).length(), 100.0 * C.hp / C.hp_max])
		elif B.gate_max > 0 and B.gate / B.gate_max > 0.8: half = false
		if B.state in ["victory", "defeat", "breach"]: break
	var gaps := []
	for i in ups.size(): gaps.append(ups[i] - (ups[i - 1] if i else 0))
	print("CC level-ups, seconds between: ", gaps)
	for gap in [1.5, 2.0, 2.5, 3.0]:   # the longest streak of every wave if a streak lasts that long between two kills
		var best := {}; var n := 0; var last_k := -99.0
		for k in kt: n = n + 1 if k[1] - last_k <= gap else 1; last_k = k[1]; best[k[0]] = maxi(best.get(k[0], 0), n)
		print("CC streak gap %.1f: %s" % [gap, " ".join(best.keys().map(func(w): return "w%d:%d" % [w, best[w]]))])
	print("OMEN %s seed %s low %.0f%% gold %d taken %d" % [o.get("omen", "none"), o.seed, omlow * 100, omgold, took])
	print("CC END realm %d %s seed %s: %s wave %d t %d low %.0f%% | captain lv %d->%d xp +%d kills %d of %d downs %d | weapon lv %s->%d | upgrades %d | gold %d" % [mi + 1, line, o.seed, B.state, B.wave, t, low * 100, L0, C.lv(), S.data.capXp - xp0, kills, B.stats.kills, downs, o.wlv, A.lv(line), spent + A.tok(), earned])
	print("CC PASS")
	quit()
