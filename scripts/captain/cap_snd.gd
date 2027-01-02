class_name CapSnd
## How each of the captain's weapons sounds and kicks. Sounds: assets/sfx/weapons (tools/sfx/build_weapons.py, sources in
## tools/sfx/SOURCES_WEAPONS.md). Every weapon has its own swing, bite and shot, so the stick thuds, the wooden sword knocks, the
## plain sword and the katanas slice, the evolved blades sing, the axes chop and the hammers crush.
## C = the Captain autoload (or a test's stand-in).

const SWING_LEAD := 0.07   # the swing sounds swell for ~0.1 s: started this long before the blade meets the foe
const HEAVY := { Kat = "KatH", Axe = "AxeH" }   # weapons with a heavy blow of their own (the others play lower)

## Arms' shot sound (data/arms_paths.json, auto_arms.json) -> the captain's own
const SHOT := { bow = "capBow", musket = "capMusket", rifle = "capRifle", sniperRifle = "capSniper", siege50 = "cap50", mortar = "capMortar",
	rocketLaunch = "capRocket", slingRel = "capSling", slingshotRel = "capSlingshot", chisteraRel = "capChistera", spearThrow = "capSpear" }
## the view's kick per shot: degrees up, degrees aside (either way), degrees of roll, degrees of FOV, metres back, shake
const RECOIL := {
	bow = [0.35, 0.1, 0.0, -0.8, 0.02, 0.0], musket = [1.9, 0.5, 0.5, 2.6, 0.1, 0.17], rifle = [1.7, 0.35, 0.4, 2.4, 0.1, 0.15],
	sniperRifle = [2.4, 0.4, 0.5, 3.2, 0.12, 0.2], siege50 = [3.6, 0.7, 0.9, 5.0, 0.2, 0.3], mortar = [2.2, 0.4, 0.5, 2.6, 0.12, 0.18],
	rocketLaunch = [1.5, 0.6, 0.6, 2.4, 0.09, 0.17], slingRel = [-0.4, 0.2, 0.3, 0.8, 0.02, 0.0], slingshotRel = [0.4, 0.15, 0.0, -0.6, 0.02, 0.0],
	chisteraRel = [-0.5, 0.3, 0.5, 1.0, 0.03, 0.05], spearThrow = [-0.7, 0.2, 0.4, 1.2, 0.04, 0.05], shot = [0.16, 0.16, 0.12, 0.25, 0.012, 0.05],
	storm = [0.2, 0.2, 0.2, 0.45, 0.022, 0.085] }   # the four miniguns
const THROW := { shuriken = "capStar", kunai = "capKnife", horoku = "capLob", thunder = "capLob", chakram = "capChak", fuuma = "capFuma" }

## the reload sounds and the hit of each ranged line's forms (warmed with it)
const LINE := {
	bow = [["capBow", "rlQuiver", "rlNock", "rlDraw", "hitArrow"], ["capMusket", "rlPowder", "rlRam", "rlCock", "hitBullet"], ["hitBullet"], ["hitBullet"], ["hitBullet"]],
	sling = [["capSling", "rlPouch", "hitStone"], ["capSlingshot", "rlPouch", "rlBand", "hitStone"], ["capChistera", "rlBall", "hitPelota"],
		["capMortar", "rlPouch", "rlPot"], ["capRocket", "rlTurn"]],
	spear = [["capSpear", "rlSpear", "hitArrow", "capSwSpear", "capHitSpear"], ["capMusket", "rlPowder", "rlRam", "rlCock", "hitBullet", "capSwSpear", "capHitSpear"],
		["capRifle", "rlPowder", "rlRam", "rlCock", "hitBullet", "capSwSpear", "capHitSpear"], ["capSniper", "rlBolt", "rlBoltIn", "hitBullet"],
		["cap50", "rlVent", "rlCell", "hitBullet"]] }
const ARTS := {
	Ham = ["capHamHold", "capHamLv1", "capHamLv2", "capHamLv3", "capHeave", "capSlam0", "capSlam1", "capSlam2", "capSlam3", "capSpike", "capHomer", "capKick", "capJet", "capJetHold", "capJetGo", "capJetSlam"],
	Axe = ["capRage", "capWhirl", "capAxeThrow", "capAxeCatch", "capSlam1", "capHeave"], Blade = ["capIaiHold", "capIaiReady", "capIaiGo", "capIaiCut", "capWave", "capSlam1"] }
const ALWAYS := ["capCrit", "capKillS", "capKillM", "capKillL", "capParry", "capRiposte", "capDodge", "capJump", "capPlunge", "hitSlash"]

## the weapon in his hands: Stick, Bok (wooden sword), Kat (steel: the plain sword and the katanas), Evo, Axe, Ham, Auto (his automaton)
static func voice(C) -> String:
	if C.pilot != null or C.cmd != null: return "Auto"
	match C.arms.main:
		"hammer": return "Ham"
		"axe": return "Axe"
	if C.arms.stage_idx("blade") > 0: return "Evo"
	match str(C.rig.w.get("kind", "")) if C.rig else "":
		"stick": return "Stick"
		"bokken": return "Bok"
	return "Kat"

static func _key(pre: String, v: String, heavy: bool) -> String:
	return pre + (HEAVY[v] if heavy and HEAVY.has(v) else v)

static func swing(C, heavy: bool, gain := 1.0) -> void:
	var v := voice(C)
	C.snd(_key("capSw", v, heavy), { possessed = true, x = C.x, z = C.z, big = heavy and not HEAVY.has(v), gainK = gain })

## the blow lands on foe e. gain < 1 for the foes behind the first of the same swing
static func hit(C, e, heavy: bool, crit := false, gain := 1.0) -> void:
	var v := voice(C)
	var L: bool = C.foe_sz(e) in ["L", "XL", "XXL", "BOSS"]
	C.snd(_key("capHit", v, heavy), { possessed = true, x = e.x, z = e.z, big = L or (heavy and not HEAVY.has(v)), gainK = gain })
	if crit: C.snd("capCrit", { possessed = true, x = e.x, z = e.z })
	if int(Captain.ev(e, "plates", 0)) > 0 or C.wood_foe(e): C.cut_snd(e, { gainK = 0.45 * gain })   # what it is made of, under the blow

static func kill(C, e) -> void:
	var s: String = C.foe_sz(e)
	C.snd("capKillS" if s in ["XS", "S"] else ("capKillM" if s == "M" else "capKillL"), { possessed = true, x = e.x, z = e.z })

const KICK_GAP := 0.15   # s
static var _kick_at := -1.0

## a shot leaves his weapon: its report and its kick (k scales the kick; his automaton's arms are bigger and lower)
static func shot(C, sfx: String, silent := false, auto := false) -> void:
	if not silent: C.snd(SHOT.get(sfx, sfx), { x = C.x, z = C.z, possessed = true, big = auto })
	var R: Array = RECOIL.get(sfx, [])
	if R.is_empty() or not C.ctl: return
	# a full kick needs KICK_GAP to come back: rapid fire shares it out, so the view shivers instead of climbing off his aim (x3 fires 72 a second)
	var now := Time.get_ticks_usec() / 1e6
	var room := clampf((now - _kick_at) / KICK_GAP, 0.0, 1.0); _kick_at = now
	if room <= 0.0: return
	var k := (0.6 if auto else 1.0) * room
	C.view_kick(R[0] * k, randf_range(-1.0, 1.0) * R[1] * k, randf_range(-1.0, 1.0) * R[2] * k, R[3] * k)
	C.cam_push(-sin(C.cam_yaw), 0.0, -cos(C.cam_yaw), R[4] * room)
	if R[5] > 0.0: C.cam_shake(R[5] * sqrt(room))

## the weapon or throwable in his hands changed: have its sounds ready before he uses them (called each frame)
static var _seen := ""
static func watch(C) -> void:
	var v := voice(C)
	var a = C.arms
	var k: String = "%s|%s|%d|%s" % [v, a.main, a.stage_idx(), C.throws.thr if C.throws else ""]
	if k == _seen: return
	_seen = k
	var S: Node = C._n("Sfx")
	if S == null or not S.has_method("warm_keys"): return
	var L: Array = ALWAYS.duplicate()
	if C.throws: L.append_array([THROW.get(C.throws.thr, "capStar"), "hitKnife"])
	if LINE.has(a.main) and v != "Auto": L.append_array(LINE[a.main][mini(a.stage_idx(), LINE[a.main].size() - 1)])
	else:
		L.append_array(["capSw" + v, "capHit" + v] + ARTS.get(v, ARTS.Blade if v in ["Stick", "Bok", "Kat", "Evo"] else []))
		if HEAVY.has(v): L.append_array(["capSw" + HEAVY[v], "capHit" + HEAVY[v]])
	S.warm_keys(L)
