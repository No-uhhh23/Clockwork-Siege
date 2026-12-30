class_name CapBlock
extends RefCounted
## V6.2 Captain.block + updateBlock / heat / blowLands / takeBlow / parry (game.js ~39857, 41311-41395, 41708-41740).
## Foes that reach him are pinned (Foe.blocker = this, the same contract as a soldier's: alive / holds / release / hurt / knock) and
## strike in telegraphed blows: they rear, a glint shows (Sfx 'tele'), some big ones feint, and the blow LANDS when the move strikes
## (ATK_HIT of the attack's length). A blow shoves him, kicks the view and sparks where it hit; RMB a moment before turns it into a
## parry (stagger + riposte), a dodge through it makes the next cut a sure one, the guard takes it on the blade.
## Owned by Captain (Captain.block).

const CAP_BLOW_I := { XS = 0.9, S = 1.0, M = 1.2, L = 1.5, XL = 1.8, XXL = 2.0, BOSS = 2.0 }
## batch 42 (Noah #8: "enemies should be kind of ferocious towards the captain"): every = blow interval x, dmg = share of the blow,
## n / grab = how many may fight him at once and from how far, push = how far a blow shoves him (m)
const FEROCITY := { every = 0.72, dmg = 0.31, n = [8, 7], grab = [2.9, 0.6], push = { XS = 0.04, S = 0.07, M = 0.1, L = 0.16, XL = 0.24, XXL = 0.32, BOSS = 0.32 } }
const ATK_DUR := { slam = 0.5, gore = 0.42, buck = 0.55, pounce = 0.45, shake = 0.5, whirl = 0.6, ram = 0.5, grind = 0.8 }
const ATK_HIT := { slam = 0.58, gore = 0.3, buck = 0.5, pounce = 0.55, shake = 0.2, whirl = 0.5, ram = 0.45, grind = 0.2 }
const SIZE_DPS := { XS = 5.0, S = 8.0, M = 16.0, L = 34.0, XL = 70.0, XXL = 160.0, BOSS = 600.0 }
const TELE := 0.42

var C   # the Captain
var alive := true
var held: Array = []
var st := {}          # per foe: { blow, tele, feint, feint_last, strike }
var _heat := 0.0
var _heat_t := -1.0

func _init(cap) -> void: C = cap

# ---- the blocker contract (Enemies.update reads these)
func holds(e) -> bool: return held.has(e)
func release(e) -> void:
	held.erase(e); st.erase(e)
	if e is Object and e.get("blocker") == self: e.blocker = null
func hurt(_amt = 0.0, _e = null) -> void: pass   # pinned rams strike in telegraphed blows (update), not as a steady drain
func knock(e) -> void: release(e)
func release_all() -> void:
	for e in held:
		if e is Object and e.get("blocker") == self: e.blocker = null
	held.clear(); st.clear()

static func _sz(e) -> String: return "BOSS" if Captain.ev(e, "boss", false) else str(Captain.ev(Captain.ev(e, "def"), "size", "M"))
static func _rad(e) -> float: return float(Captain.ev(Captain.ev(e, "def"), "rad", 1.0)) * float(Captain.ev(e, "scale", 1.0))

## how much the horde wants him: 0 for a fresh level-1 captain in wave 1, ~1 around level 30 or wave 60, up to 1.5
func heat() -> float:
	if _heat_t == C.sim_t: return _heat
	_heat_t = C.sim_t
	var B: Node = C._n("Battle")
	var lv: int = C.lv() if C.ctl or (B and B.get("sword_start")) else 1
	var w: float = float(B.get("wave")) if B and B.get("wave") != null else 0.0
	_heat = clampf((lv - 1) / 30.0 + w / 60.0, 0.0, 1.5)
	return _heat
func max_held() -> int: return int(FEROCITY.n[0]) + roundi(heat() * float(FEROCITY.n[1]))

func update(dt: float) -> void:
	for i in range(held.size() - 1, -1, -1):
		var e = held[i]
		if not Captain.ev(e, "alive", true) or e.get("blocker") != self: held.remove_at(i); st.erase(e); continue
		# a ram knocked clear of him is no longer pinned
		if Vector2(e.x - C.x, e.z - C.z).length() > float(FEROCITY.grab[0]) + 0.9 + heat() * float(FEROCITY.grab[1]) + minf(1.6, _rad(e) * 0.6):
			e.blocker = null; held.remove_at(i); st.erase(e)
	alive = C.alive() and C.mode != "tower" and C.mode != "leap" and C.mode != "keep" and not C.air and not (C.act != null and C.act.kind == "iaiDash")
	if not alive: release_all(); return
	for e in held:
		var s: Dictionary = st.get(e, {})
		if s.is_empty(): s = { blow = (0.45 if e is Foe and e.swarm else 0.6) + randf() * 0.7, tele = false, feint = false, feint_last = false, strike = null }; st[e] = s
		if e.stun_t > 0.0 or e.stagger_t > 0.0: continue
		s.blow -= dt
		if s.blow < TELE:
			e.rear_t = maxf(e.rear_t, (1.0 - s.blow / TELE) * (0.75 if s.feint else 1.0))
			if not s.tele:
				s.tele = true
				# bigger beasts sometimes feint: they rear but no glint comes, and the real blow follows quickly
				var sz := _sz(e)
				s.feint = not Captain.ev(e, "boss", false) and sz != "XS" and sz != "S" and not s.feint_last and randf() < 0.2
				s.feint_last = s.feint
				if C.ctl and not s.feint:
					var r := _rad(e) * 0.8
					var hx: float = e.x + sin(e.yaw) * r
					var hz: float = e.z + cos(e.yaw) * r
					var hy: float = e.y + float(Captain.ev(e.def, "center", 0.6)) * float(Captain.ev(e, "scale", 1.0)) + 0.5
					C.fx(&"glow", [hx, hy, hz, 1.8, [4, 2.2, 0.8], 0.25]); C.fx(&"sparks", [hx, hy, hz, 4, 2, [4, 2.6, 1], 0.25, 0.08])
					C.snd("tele", { x = hx, z = hz, possessed = true })
		if s.blow <= 0.0 and s.feint:
			s.feint = false; s.tele = false; s.blow = TELE + 0.18 + randf() * 0.2; continue
		if s.blow <= 0.0:
			var I: float = CAP_BLOW_I.get(_sz(e), 1.4)
			s.blow = I * FEROCITY.every * (0.85 + randf() * 0.3); s.tele = false; e.thrust_t = 1.0
			var E: Node = C._n("Enemies")
			if E and E.has_method("attack_move"): E.attack_move(e)
			# batch 42: the blow LANDS when the move strikes (the slam comes down, the wheel bites), not the instant it starts
			var hm: float = float(e.get("hp_mul")) if e.get("hp_mul") != null else 1.0
			var dmg: float = SIZE_DPS.get(_sz(e), 16.0) * (sqrt(hm) if hm > 1.0 else 1.0) * I * FEROCITY.dmg * (1.0 + 0.35 * heat())
			if Game.swarm: dmg = Game.swarm.blow(e, dmg)
			var mv: String = str(e.get("atk_m")) if e.get("atk_m") != null else ""
			var du: float = ATK_DUR.get(mv, 0.5)
			s.strike = { t = du * 0.18, dmg = dmg / 3.0, n = 3, gap = du * 0.24 } if mv == "grind" else { t = du * float(ATK_HIT.get(mv, 0.4)), dmg = dmg, n = 1 }
	# blows in flight land now (if he is still in reach: a dodge or a step back makes them whiff)
	for e in held.duplicate():
		var s: Dictionary = st.get(e, {})
		var P = s.get("strike")
		if P == null: continue
		if e.stun_t > 0.0 or e.stagger_t > 0.0 or not Captain.ev(e, "alive", true): s.strike = null; continue
		P.t -= dt
		if P.t > 0.0: continue
		if Vector2(e.x - C.x, e.z - C.z).length() < 3.1 + _rad(e) * 0.75: blow_lands(e, P.dmg)
		P.n -= 1
		if P.n > 0: P.t = P.gap
		else: s.strike = null
		if not alive or not C.alive(): break
	# batch 27: how many may fight him at once grows with his level and the wave, and they close in from every side
	var HN := max_held()
	if held.size() >= HN: return
	var fx := sin(C.yaw)
	var fz := cos(C.yaw)
	var GR: float = FEROCITY.grab[0] + heat() * FEROCITY.grab[1]
	var W: Node = C._n("World")
	var lim: float = W.PLAY.roam if W and "PLAY" in W else INF   # past the end of the country he can't follow: they come in to him first
	C.for_foes(C.x + fx * 0.3, C.z + fz * 0.3, GR + 1.6, func(e):
		if not (e is Foe): return   # (test grounds' stand-in foes are plain dictionaries)
		if held.size() >= HN or e.ignore_block or e.blocker != null or e.kite or Captain.ev(e, "boss", false) or e.hop_t > 0.0 or e.fl_t > 0.0 or e.at_wall: return
		if not Captain.ev(e, "alive", true) or Vector2(e.x, e.z).length() > lim: return
		if Vector2(e.x - C.x - fx * 0.3, e.z - C.z - fz * 0.3).length() > GR + minf(1.6, _rad(e) * 0.6): return
		e.blocker = self; e.block_t = 0.0; held.append(e))

## batch 42: every blow that lands shows where it hit, shoves him, kicks the view, a heavy one holds the frame; then the damage
func blow_lands(e, dmg: float) -> void:
	var ex: float = C.x - e.x
	var ez: float = C.z - e.z
	var l := maxf(1e-6, Vector2(ex, ez).length())
	var nx := ex / l
	var nz := ez / l
	var sz := _sz(e)
	var big := sz == "L" or sz == "XL" or sz == "XXL"
	var w: float = FEROCITY.push.get(sz, 0.3)
	var hx: float = C.x - nx * 0.55
	var hz: float = C.z - nz * 0.55
	var hy: float = C.y + 1.2
	if C.iframe_t <= 0.0:
		var grind: bool = e.get("atk_m") == "grind"
		if C.fx_spend(2):
			C.fx(&"dir_sparks", [hx, hy, hz, nx, 0.35, nz, 12 if big else 7, 7 if big else 5, [4, 2.6, 1] if grind else [4, 1.4, 0.6], 0.28, 0.06])
			if big: C.fx(&"ring", [hx, C.ground_y(hx, hz) + 0.15, hz, 1.2 + float(Captain.ev(e.def, "rad", 1.0)), [2.4, 1.6, 1.1], 0.35])
		if not C.guard:   # surrounded, he is shoved less (they hold him in place)
			var sk := 9.0 / (1.0 + 0.5 * held.size())
			C.kbx += nx * w * sk; C.kbz += nz * w * sk
		if C.ctl:
			C.cam_shake(0.07 + w * 0.35)
			if big and not C.guard: C._game(&"slow_mo", [0.07, 0.3])
		C.hit_jolt = 1.0; C.hit_dir = atan2(-nx, -nz)
		C.snd("cutHit" if grind else "projHit", { x = hx, z = hz, size = sz })
	take_blow(e, dmg)

func take_blow(e, dmg: float) -> void:
	if C.iframe_t > 0.0:
		# a dodge timed through the blow: the next cut is a sure one
		if C.act != null and C.act.kind == "dodge" and C.perfect_t <= 0.0:
			C.perfect_t = 1.2
			if C.ctl: C._game(&"slow_mo", [0.22, 0.35])
		return
	var A = C.act
	var can_guard: bool = C.cmd == null and (A == null or A.kind == "pose" or (A.kind == "cut" and A.t >= A.M.strikeEnd))
	if can_guard and (C.parry_t > 0.0 or (not C.ctl and randf() < 0.2)): parry(e); return
	if C.guard:
		var ex: float = e.x - C.x
		var ez: float = e.z - C.z
		var l := maxf(1e-6, Vector2(ex, ez).length())
		C.fx(&"dir_sparks", [C.x + ex / l, C.y + 1.9, C.z + ez / l, -ex / l, 0.4, -ez / l, 6, 6, [4, 3, 1.6]])
		C.snd("capParry", { possessed = C.ctl, x = C.x, z = C.z, gainK = 0.45, big = true })
	C.hurt(dmg, e)

func parry(e) -> void:
	var ex: float = e.x - C.x
	var ez: float = e.z - C.z
	var l := maxf(1e-6, Vector2(ex, ez).length())
	var px: float = C.x + ex / l * 1.2
	var pz: float = C.z + ez / l * 1.2
	var py: float = C.y + 1.95
	var sz := _sz(e)
	var big := sz == "XL" or sz == "XXL"
	e.stagger_t = maxf(e.stagger_t, 0.8 if big else 1.6)
	var Cb: Node = C._n("Combat")
	if Cb and Cb.has_method("knock"): Cb.knock(e, 1.8)
	e.flinch = 1.0; e.flinch_dir = 1.0 if randf() < 0.5 else -1.0
	var s: Dictionary = st.get(e, {})
	if not s.is_empty(): s.blow = float(CAP_BLOW_I.get(sz, 1.4)) + 1.2
	C.art.riposte_t = 1.8; C.combat_t = C.sim_t; C.parry_t = 0.0
	if not C.ctl: C.yaw = atan2(ex, ez)
	C.act = { kind = "pose", pose = CapMoves.CP.parry, t = 0.0, dur = 0.34, inT = 0.035 }
	C.fx(&"dir_sparks", [px, py, pz, -ez / l, 0.6, ex / l, 9, 9, [5, 4, 2.4]])
	C.fx(&"dir_sparks", [px, py, pz, ez / l, 0.6, -ex / l, 9, 9, [5, 4, 2.4]])
	C.fx(&"glow", [px, py, pz, 2.6, [4, 3.4, 2.2], 0.12])
	C.snd("capParry", { x = px, z = pz, possessed = C.ctl })
	Bus.emit("captainParry", e)
	if C.ctl:
		var F: Dictionary = C.FEEL.parry
		C._game(&"hit_stop", [F.stop]); C._game(&"slow_mo", [0.4, 0.3]); C.cam_shake(F.shake); C.cam_push(-ex / l, 0.15, -ez / l, F.push); C.view_kick(0.8, 0.0, 0.0, 2.5)
		var H: Node = C._n("Hud")
		var FH = H.get("foot") if H else null
		if FH is Object and FH.has_method("hit"): FH.hit()
