extends RefCounted
## V6.2's "Bus listeners for battle events -> HUD feedback" (game.js ~34241-34340): toasts, banners, pings and the sounds the
## HUD itself plays for the castle, keep, towers, treasure, gear, scouts, bosses, giants, the dread and titans.
## Hud._ready calls HudEvents.wire(self). Every listener does nothing until Hud.built, and stays quiet in attract/sim runs.


@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

static func _attract() -> bool: return bool(Nb.v("Battle", "attract", false))
static func _sfx(id: String, o: Dictionary = {}) -> void: Nb.do("Sfx", "play", [id, o])
static func _e(s: Variant) -> String: return str(s).replace("[", "(").replace("]", ")")   # V6.2 escapeHtml: no markup from data

## V6.2 relicDesc: "+3% Walls · +2% Cannons · +1 villager"
static func relic_desc(rel: Variant) -> String:
	if not (rel is Dictionary): return ""
	var CB: Dictionary = KsData.table("cbuff")
	var parts := []
	for k in rel.get("fx", {}):
		if CB.has(k): parts.append("+%d%% %s" % [roundi(float(rel.fx[k]) * float(CB[k].per)), CB[k].name])
	if rel.get("flag"): parts.append(str(KsData.table("relic_flags").get(rel.flag, "")))
	return " · ".join(parts)

static func tower_name(t: Variant) -> String:
	if t == null: return ""
	if t.get("vow"): return str(KsData.entry("vows", t.vow).get("name", t.vow))
	var T: Variant = KsData.entry("towers", str(t.get("form")))
	return str(T.name) if T is Dictionary else str(t.get("form"))

static func wire(H: Node) -> void:
	var on := func(ev: String, fn: Callable): Bus.on(ev, func(a = null, b = null, c = null): if H.built: fn.call(a, b, c))
	# batch 12: a tower reached the TITAN count. The first is told by name; those of the next 15 s share one line (a late field had eleven in half a minute)
	var gods := {"n": 0, "wait": false}
	on.call("godReady", func(t, _b, _c):
		if not Nb.v("Battle", "active", false) or _attract(): return
		_sfx("enhance", {"x": t.x, "z": t.z, "level": 20})
		if gods.wait: gods.n += 1; return
		gods.wait = true; gods.n = 0
		H.tell("%s can ascend to TITAN form · [key]U[/key] beside it" % _e(tower_name(t)))
		var map: Variant = Nb.v("Battle", "map_idx", -1)
		H.get_tree().create_timer(15.0, false).timeout.connect(func():
			gods.wait = false
			if gods.n > 0 and Nb.v("Battle", "active", false) and not _attract() and Nb.v("Battle", "map_idx", -1) == map:
				H.tell("%d more tower%s can ascend to TITAN form · [key]U[/key] beside %s" % [gods.n, "" if gods.n == 1 else "s", "it" if gods.n == 1 else "one"])))
	on.call("guardHired", func(n, _b, _c):
		if not _attract(): H.toast("[ico=w_walls][b]Wall guard hired[/b] · %s/%s walk the walls" % [n, Nb.do("Guards", "max", [], "?")], "good"))
	# batch 3: castle upgrades after a wave, as coloured buff chips
	on.call("castleUps", func(got, n, _c):
		if _attract() or not (got is Dictionary): return
		var CB: Dictionary = KsData.table("cbuff")
		var ks: Array = got.keys().filter(func(k): return CB.has(k))
		ks.sort_custom(func(x, y): return float(got[x]) > float(got[y]))
		H.toast("[color=#9be37a]▲[/color] Castle +%s  %s" % [n, " ".join(ks.slice(0, 4).map(func(k): return H.b_chip(k, float(got[k]) * float(CB[k].per))))], "good")
		H._c.erase("panel"))
	on.call("royalOrder", func(ro, _b, _c):
		if not _attract(): H.toast("Every squad marches to the royal banner · %d s" % roundi(float(Nb.gv(ro, "t", 0.0)))))
	on.call("keepTier", func(T, _b, _c):
		if _attract(): return
		var C := Nb.node("Castle")
		var tr: Variant = C.P.keep.get("tree") if C else null
		if tr == null or not C.KEEP_TREES.has(tr): return
		var D: Dictionary = C.KEEP_TREES[tr]
		var st := str(Nb.v("Battle", "state", ""))
		if int(T) >= 2 and st != "victory" and st != "defeat": Nb.do("Keep", "offer_picks")
		elif int(T) < 2: H.banner(_e(D.tiers[int(T) - 1]), "The keep grows", _e(D.perks[int(T) - 1])))
	on.call("keepTree", func(id, _b, _c):
		if _attract(): return
		var C := Nb.node("Castle")
		if C == null or not C.KEEP_TREES.has(id): return
		var D: Dictionary = C.KEEP_TREES[id]
		var T := maxi(1, int(C.keep_tier()))
		H.banner(_e(D.tiers[T - 1]), str(D.name), "%s · [key]R[/key] at the wall to man it" % _e(D.perks[0])))
	on.call("outerBreach", func(_a, _b, _c): if not _attract(): H.tell("[color=#ff8a7a]⚠[/color] An outer wall has fallen", "warn"))
	on.call("plotsOpen", func(n, _b, _c):
		if _attract(): return
		var k := int(n)
		if Nb.v("Battle", "swordStart", Nb.v("Battle", "sword_start", false)): H.banner("Warlord broken", "+%d tower%s" % [k, "s" if k > 1 else ""], "Build on any glowing plot")
		else: H.banner("", "New tower plots" if k > 1 else "A new tower plot", "The warlord’s ground is yours")
		_sfx("unlock"))
	on.call("treasure", func(kind, _e2, id):
		if _attract(): return
		if kind == "gems": H.toast("[color=#9fe8ff]◆[/color] Warlord’s treasure: a pile of gems", "good")
		elif kind == "charm":
			var C: Dictionary = KsData.table("charms").get(str(id), {})
			H.tell("[ico=%s col=%s][b][color=%s]%s[/color][/b] · %s" % [C.get("ico", "m_relic"), C.get("col", "#ffd27a"), C.get("col", "#ffd27a"), _e(C.get("name", "")), _e(C.get("txt", ""))], "good")
		else: H.toast("[color=#9be37a]▲[/color] A builder’s scroll: castle upgrades", "good"))
	on.call("relicPicked", func(r, _b, _c):
		var rel: Variant = Nb.gv(r, "rel")
		var C := Nb.node("Castle")
		if rel is Dictionary and C and C.RELIC_BY.has(rel.get("id")): H.toast("[color=#ffe9a0]◆[/color] %s · %s" % [_e(rel.name), _e(relic_desc(rel))], "good"))
	on.call("checkKept", func(w, _b, _c):   # wave 10, 20, 30...: he may take the battle up again from here
		if not _attract(): H.tell("[ico=m_restart][b]Wave %d is safe[/b] · a lost battle can start again here" % int(w), "good")
		if H.vitals: H.vitals._hn = -1)   # (the hearts' tooltip says so from now on)
	on.call("blessing", func(_a, _b, _c): H.note("[b]Spirit Blessing[/b]"))
	# batch 15: a gear line reached its next ability
	on.call("gearAbility", func(sl, i, _c):
		if not Nb.v("Battle", "active", false): return
		var A: Array = KsData.table("gear_abil").get(str(sl), [])
		if int(i) < 0 or int(i) >= A.size(): return
		var a: Array = A[int(i)]
		var C := Nb.node("Captain")
		if C and Nb.gv(C, "g", Nb.gv(C, "rig")):
			var x := float(C.x); var y := float(Nb.gv(C, "y", 0.0)); var z := float(C.z)
			KsU.fx(&"glow", [x, y + 1.6, z, 4, [3, 2.4, 1.2], 0.6])
			KsU.fx(&"ring", [x, y + 0.2, z, 3.5, [3, 2.4, 1], 0.6])
			KsU.fx(&"sparks", [x, y + 1.5, z, 24, 7, [4, 3, 1.4], 0.6, 0.1])
		var nm := str(sl)
		for q in KsData.table("gear_slots"): if q[0] == sl: nm = str(q[1]).to_lower()
		var per: Variant = KsData.table("gear_per")
		H.banner("New %s look · +%d · ability %d/12" % [nm, (int(i) + 1) * int(per if per is float or per is int else 5), int(i) + 1], _e(a[1]).to_upper(), _e(a[2]), "god")
		_sfx("godMode"))
	# an engineer spots a big foe: a signal flare over the tower, a ping on the field and the minimap (the sound is Sfx's)
	on.call("scout", func(t, e, _c):
		if t == null or e == null: return
		var col := [5, 0.8, 0.4] if e.get("boss") else [5, 2.6, 0.6] if e.get("warlord") else [4, 1.6, 0.6]
		var top: float = float(Nb.gv(t, "y", 0.0)) + float(t.model.get("topY", 6.0) if t.get("model") is Dictionary else 6.0)
		KsU.fx(&"glow", [t.x, top + 16, t.z, 9, col, 0.9])
		KsU.fx(&"sparks", [t.x, top + 16, t.z, 26, 9, col, 1.0, 0.16, 0])
		H.pings.append({"x": float(e.x), "z": float(e.z), "t": 0.0, "col": Color("#ff3a2a") if e.get("boss") else Color("#ffb43a")}))
	on.call("dreadIncoming", func(Q, _b, _c):
		if not (Q is Dictionary): return
		var n := int(Q.get("n", 1))
		H.banner("", "THE DREAD COMES" if Q.get("fresh") else "THE DREAD RETURNS", "%d %s%s · notoriously hard · break them before they break the walls" % [n, _e(Q.get("name", "")), "s" if n > 1 else ""], "boss"))
	on.call("warlordIncoming", func(_wl, _g, br):
		var n: int = 1 + (br.size() if br is Array else 0)
		if n > 1: H.banner("", "THE WARBAND COMES", "[ico=m_boss] the warlord and %d giant%s · break them before the gates" % [n - 1, "s" if n > 2 else ""], "boss"))
	# batch 41: every giant announces itself by its own name
	on.call("giantIncoming", func(g, _b, _c):
		if not (g is Array) or g.is_empty(): return
		var BD: Dictionary = KsData.table("boss_defs")
		var one: bool = g.size() == 1
		var d: Dictionary = BD.get(str(g[0].get("id", "kagebo")), BD.get("kagebo", {}))
		var kage: bool = str(d.get("id", "kagebo")) == "kagebo"
		var T := str(d.get("title") if d.get("title") else d.get("name", "")).to_upper()
		var full := float(KsData.table("giant").get("full", 0.8))
		var head := ""
		if not one: head = "THE LONG SHADOWS WALK" if g.all(func(q): return str(q.get("id", "kagebo")) == "kagebo") else "THE GIANTS WALK"
		elif float(g[0].get("scale", 1.0)) < full - 0.01: head = "A SHADE OF " + T
		else: head = T + " " + ("WALKS" if kage or not d.get("verb") else str(d.verb))
		var sub := ("Its mallets break walls · keep clear of the red ring" if kage else str(d.get("hint", "") if d.get("hint") else "")) if one else "Giants break walls · keep clear of the red rings"
		H.banner("", head, _e(sub), "boss"))
	on.call("bossSpawn", func(e, _b, _c):
		if e == null or int(e.get("heart_boss")) > 0: return   # a heart warden announces itself (HeartBoss)
		var d: Dictionary = e.def if e.get("def") is Dictionary else {}
		if d.get("g") or str(e.get("id")) == "kagebo": return   # giantIncoming has just said its name, and its bar carries it
		var jp := "Boss"
		var nm: String = str(e.bar_name) if str(e.get("bar_name")) != "" else str(d.get("title") if d.get("title") else d.get("name", ""))
		H.banner(jp, _e(nm), "", "boss"))
	on.call("titanIncoming", func(L, _b, _c):
		if not (L is Array) or L.is_empty(): return
		var names: Array = L.map(func(t): return str(KsData.table("enemy").get(str(t.get("id")), {}).get("name", t.get("id"))))
		H.banner("", "TITANS" if L.size() > 1 else "A TITAN", "%s · grown to a giant’s height · it breaks walls like one" % _e(" and ".join(names)), "boss"))
	# batch 8: the seal tells you once what to do, then the boss bar carries it
	on.call("bossSeal", func(_e2, what, _c):
		if _attract(): return
		if what == "up":
			H.tell("Iron seal raised" if H.get_meta("seal_told", false) else "The boss raised an iron seal · towers barely scratch it · cut it with your blade", "warn")
			H.set_meta("seal_told", true)
		elif what == "broken": H.banner("", "Seal broken", "Exposed · everything hits it harder", "boss")
		elif what == "held": H.tell("The seal held · the boss mended", "warn"))
	on.call("warlordSpawn", func(e, _b, _c):
		if e != null and Nb.v("Possess", "active") == null: H.banner("Warlord", _e(e.def.get("name", "")), "", "boss"))
	on.call("bossDown", func(e, _b, _c):
		if e == null: return
		var nm := ""
		var hb := int(e.get("heart_boss")) if e.get("heart_boss") != null else 0
		if hb > 0: nm = str(Nb.do("Waves", "heart_def", [hb, int(Nb.v("Battle", "map_idx", 0))], {}).get("name", ""))
		if nm == "": nm = str(e.def.get("title") if e.def.get("title") else e.def.get("name", ""))
		H.banner("Defeated", _e(nm), ""))
	on.call("bossPhase", func(_e2, p, _c): H.banner("", "The Oni Ram Awakens" if int(p) == 2 else "Unwinding Frenzy", "", "boss"))
	on.call("towerUpgraded", func(t, lvl, _c):
		if int(lvl) == 4 and t != null and t.get("vow"): H.banner("Vow sworn", _e(KsData.entry("vows", t.vow).get("name", "")), ""))
	on.call("towerReset", func(t, back, _c):
		if _attract() or t == null: return
		var g := float(Nb.gv(back, "gold", 0.0))
		H.toast("[color=#9be37a]↺[/color] %s raised anew%s" % [_e(tower_name(t)), " · [b][color=#ffd27a]+%d gold[/color][/b]" % roundi(g) if g > 0 else ""], "good"))
	# the siege speaks: a second wind of the horde, the garrison's last stand, a horde that grows or thins between waves
	var charge := [-99.0]   # battle time of the last one told (a deep wave sends the next 3 s later: that is one charge to him)
	on.call("hordeCharge", func(n, nth, _c):
		if _attract(): return
		var now: float = KsU.g(KsU.node("Battle"), &"total_time", 0.0)
		if now >= charge[0] and now - charge[0] < 10.0: return
		charge[0] = now
		H.banner("", "A second charge" if int(nth) > 1 else "The horde charges", "%d foes · hold the gates!" % int(n), "charge")
		_sfx("chargeCall"); Nb.do("Music", "surge"))
	# Game.swarm: the horn, each front behind the first, and its end; the tower whose overdrive can break it glows on the radar and in the field
	on.call("swarm", func(n, nth, _c):
		if _attract(): return
		H.banner("", "The swarm" if int(nth) == 1 else "And more behind it", "%d foes at a run · overdrive breaks them" % int(n) if int(nth) == 1 else "%d more" % int(n), "charge")
		_sfx("chargeCall"); Nb.do("Music", "surge")
		var t: Variant = Game.swarm.strongest() if Game.swarm else null
		if t == null or int(nth) > 1: return
		if Possess.active != t: H.tell("[ico=m_up]%s is all but charged · get in and press [key]Space[/key]" % _e(tower_name(t)), "gold")
		for i in 3: H.pings.append({"x": float(t.x), "z": float(t.z), "t": -0.6 * i, "col": Color("#7fe0ff")}))
	on.call("swarmBroken", func(_n, g, _c):
		if _attract(): return
		H.banner("", "Swarm broken", "+%d gold · the masons are at the wall" % int(g) if int(g) > 0 else "The masons are at the wall", "asc")
		_sfx("drum"))
	on.call("behind", func(_a, _b, _c):
		if _attract(): return
		H.tell("Behind you!", "warn"))
	on.call("hunters", func(_a, _b, _c):
		if _attract(): return
		H.tell("Hunters · they come for you, not the castle", "warn"); _sfx("hornConch"))
	on.call("lastStand", func(_a, _b, _c):
		if _attract(): return
		H.banner("", "Last stand", "The garrison rallies on the walls · drive them back!", "charge")
		_sfx("standCall"); Nb.do("Music", "surge"))
	on.call("siegeLevel", func(P, up, _c):
		if not _attract() and not (up and float(P) > 1.15): H.toast("The horde %s · ×%.1f" % ["swells" if up else "thins", float(P)]))   # (above that the next wave's own title says it, a second later)
	# a new form of one of his weapons
	on.call("armsEvolve", func(k, si, _c):
		var St: Array = KsData.table("arms_paths")[k].stages
		var S0: Dictionary = St[int(si)]
		H.banner(_e(S0.name), "Your weapon evolves", "The final form · any form of this line now carries its power" if int(si) == St.size() - 1 and str(k) != "blade" else _e(S0.get("desc", "")), "asc")
		_sfx("ascend", {"level": 3 + int(si)}))
	on.call("star", func(t, _b, _c):
		if t != null: KsU.fx(&"text", [t.x, float(Nb.gv(t, "y", 0.0)) + 9, t.z, "★%d" % int(t.stars), "gold", 1.6]))
