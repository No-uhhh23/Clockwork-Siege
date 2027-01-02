class_name CapArt
extends RefCounted
## The captain's weapon arts (V6.2 batch 36-47, game.js 39407-39414, 40948-40996, 41371-41745): the katana's flying white waves (KWAVE),
## THE HAMMER (weight: sweeps that bat foes away, the 3-level charge and leap slam, the earth-splitting fissure, the vaulting kick, the falling
## slam and its bounce) and THE AXES (fury: every bite fills the gauge and speeds him up, full = Blood Rage; the whirlwind; the thrown axes
## that wheel back to his hands). Owned by Captain (Captain.art). Foes are flung through the contract Enemies.fling(e, dx, dz, dist, h, opts)
## when the Enemies system offers it (else they only stagger). Visual-only extras (rocks, cracks, dust, rings) are announced on the Bus as
## FX go straight to the FX autoload (C.fx / C.fxa: V6.2 FX.* in snake_case).

@warning_ignore("shadowed_global_identifier") const CapMoves := preload("res://scripts/captain/cap_moves.gd")

const KWAVE := { v = 24.0, life = 0.36, gap = 0.035, dmg = 0.5, k0 = 0.3 }
## the flying cuts' share by the sword's form. Until Jan 1 a quick next click lost them, so only the last of a flurry flew; now every cut's does, each weaker
const WAVE_FORM := [1.0, 1.0, 1.0, 0.35, 0.3]
const HAM := { t = [0.3, 0.85, 1.5], r = [3.2, 4.8, 6.6, 8.6], dmg = [0.9, 2.6, 4.6, 7.6], leap = [0, 4, 8, 12], vy = [0, 7.5, 9.5, 11.5],
	fd = [1.6, 2.4, 3.6, 5], fh = [1.2, 1.8, 2.6, 3.6], walk = 0.55, fis = { n = 11, gap = 1.9, r = 2.3, dmg = 2.2 }, bounce = 10.5 }
const AXE := { gain = 2.0, kill = 4.0, hold = 2.6, decay = 16.0, rate = 0.35, rageT = 7.0, rageRate = 1.55, rageDmg = 1.25, heal = 0.012, exec = 0.2,
	whirl = { t = 2.2, perKill = 0.22, max = 5.5, spin = 15.5, tick = 0.19, dmg = 0.62, r = 2.9, walk = 0.95, cd = 1.4 },
	fly = { r = 15.0, t = 0.44, dmg = 1.45, w = 1.2, side = 3.4 } }
const FLING_K := { XS = 1.2, S = 1.0, M = 0.7, L = 0.26 }

var C   # the Captain
var waves := []
var fury := 0.0
var fury_t := -9.0
var rage_t := 0.0
var whirl_cd := 0.0
var fly_ax := []
var _fly_rig = null   # whose hands threw them: he may have stepped into an automaton's body before they are back
var fly_buf := -9.0   # a cut clicked while the axes are out: it falls as they come back
var fis := []
var riposte_t := 0.0
var wave_mesh: CapWaves
var storm: CapStorm   # the last axes: lightning in every blow, and the storm he calls with C

func _init(captain) -> void:
	C = captain
	storm = CapStorm.new(self)

## which art is in his hands: "hammer", "axe" or ""
func art() -> String:
	if C.rig == null or not C.arms.is_melee(): return ""
	var k: String = C.rig.w.get("kind", "")
	return k if k == "hammer" or k == "axe" else ""

## Arms.meleeK: the carried form's own swing (dmg, rate, aoe, aoeK, bleed, twin)
func melee_k() -> Dictionary:
	var k: String = C.arms.main
	if k == "blade":
		var s: int = C.arms.stage_idx(k)
		if s >= 4 and C.rig and C.rig.weaponL: return CapArms.TWIN_KAT
		return { dmg = CapArms.BLADE_POWER[clampi(maxi(s, C.arms.top_form(k)), 0, 3)], rate = 1.0 }
	var m: Dictionary = C.arms.stage(k).get("m", { dmg = 1.0, rate = 1.0 })
	var tm: Dictionary = C.arms.paths()[k].stages[C.arms.top_form(k)].get("m", m)
	if float(tm.dmg) > float(m.dmg):   # an older form carried at the newest form's power (V6.2)
		m = m.duplicate(); m.dmg = tm.dmg
	return m

func fury_rate() -> float:
	if art() != "axe": return 1.0
	return AXE.rageRate if rage_t > 0.0 else 1.0 + AXE.rate * fury / 100.0
func fury_dmg() -> float: return AXE.rageDmg if rage_t > 0.0 and art() == "axe" else 1.0
func art_dmg(k: float) -> float: return C.dmg_base * k * C.gear_dmg_mul() * C.arms.edge_mul() * float(melee_k().get("dmg", 1.0)) * fury_dmg()

func _shake(k: float) -> void:
	var K: Node = C._n("Cam")
	if K and K.has_method("shake"): K.shake(k)

func _ev(o, k: String, d = null): return C.ev(o, k, d)
## how high its middle stands over its feet
func _up(e) -> float: return float(_ev(_ev(e, "def"), "center", 0.6)) * float(_ev(e, "scale", 1.0))
func _rad(e) -> float: return float(_ev(_ev(e, "def"), "rad", 1.0)) * float(_ev(e, "scale", 1.0))
func _hp(e) -> float: return float(_ev(e, "hp", 1e9)) + float(_ev(e, "plates", 0.0))

# ================================================================= flinging foes
## sends a small or middling foe flying dist m along (dx, dz), h high (V6.2 Captain.fling; Enemies.update flies it and calls
## Captain.flung_land when it comes down)
func fling(e, dx: float, dz: float, dist: float, h: float, o := {}) -> bool:
	var sz := str(_ev(_ev(e, "def"), "size", "M"))
	if not (e is Foe):   # a test ground's stand-in foe: its own Enemies stub flies it
		if not FLING_K.has(sz) or _ev(e, "boss", false) or _ev(e, "kite", false): return false
		var E: Node = C._n("Enemies")
		if E and E.has_method("fling"): return E.fling(e, dx, dz, dist * FLING_K[sz], maxf(0.35, h * sqrt(FLING_K[sz])), o)
		return false
	var k: float = FLING_K.get(sz, 0.0)
	if k <= 0.0 or e.boss or e.warlord or e.brute or e.titan or e.heart_boss or e.kite or e.train or e.in_hole or e.fl_t > 0.0 or is_nan(e.tx) or e.path == null: return false
	var W: Node = C._n("World")
	var out_by: float = Vector2(e.x, e.z).length() - float(W.PLAY.roam) if W and "PLAY" in W else -INF
	if out_by > 0.0 and not o.get("kill", false): return false   # beyond the end of the country it keeps walking: thrown again and again it would never come in
	if e.blocker: e.blocker.release(e); e.blocker = null
	var D := dist * k
	var hh := maxf(0.35, h * sqrt(k))
	var T := 2.0 * sqrt(2.0 * hh / 24.0) + 0.06
	e.em_x = e.x; e.em_y = e.y; e.em_z = e.z; e.em_t = 0.0; e.em_d = T; e.em_h = hh
	var back: float = (dx * e.tx + dz * e.tz) * D
	if back < 0.0 and not o.get("kill", false): back = maxf(back, minf(0.0, out_by + 2.0))   # it comes down inside the country, where he can follow
	e.s = clampf(e.s + back, 0.0, maxf(0.5, e.path.L - e.wall_off - 3.0))
	# how far the crowd had pushed it aside goes into its own lane: left in e.sep it is out of range beside the new one, and Crowd.shove put it back at once (2 to 4 m)
	e.lane0 = clampf(e.lane0 + e.sep + (-dx * e.tz + dz * e.tx) * D, -2.6 - 6.0, 2.6 + 6.0); e.sep = 0.0
	e.fl_t = T; e.fl_d = T
	e.hop_t = 0.0; e.hop_cd = maxf(e.hop_cd, T + 0.6)   # a rabbit's own hop ends here: it used to go on in the flight, and he came down on thin air
	e.fl_r = (-1.0 if randf() < 0.5 else 1.0) * ((1.0 + floorf(randf() * 2.0)) if k >= 1.0 else (1.0 if k > 0.5 else 0.12))
	if k > 0.5 and k < 1.0 and h < 1.3: e.fl_r *= 0.3
	e.set_meta("fl_dmg", float(o.get("dmg", 0.0))); e.set_meta("fl_src", o.get("src")); e.set_meta("fl_kill", bool(o.get("kill", false)))
	e.v = 0.0; e.kb_v = 0.0; e.at_wall = false; e.stagger_t = maxf(e.stagger_t, T + 0.3)
	if o.get("kill", false): e.untargetable = true
	return true

## the blow that would break it: out of the park, bursting where it lands
func home_run(e, dx: float, dz: float, dmg: float) -> bool:
	if not fling(e, dx, dz, 9.0 + randf() * 5.0, 2.6 + randf() * 1.4, { kill = true, dmg = dmg * 0.55, src = C.strike_src() }): return false
	var y: float = e.y + float(_ev(_ev(e, "def"), "center", 0.6)) * float(_ev(e, "scale", 1.0))
	C.fx(&"sparks", [e.x, y, e.z, 5, 8, [4, 3, 1.4], 0.4, 0.08])
	if not (C.sim_t - _hr_t < 0.12):
		_hr_t = C.sim_t; C.fx(&"glow", [e.x, y, e.z, 1.7, [2.2, 1.8, 1], 0.12]); C.snd("capHomer", { x = e.x, z = e.z, possessed = true })
	return true
var _hr_t := -9.0
var _hl_t := -9.0

## a flung foe comes down: dust, its weight on whoever is under it, and a home run bursts
func flung_land(e) -> void:
	var gy: float = C.ground_y(e.x, e.z)
	var r: float = 1.2 + float(_ev(_ev(e, "def"), "rad", 0.6)) * float(_ev(e, "scale", 1.0))
	var src_ = e.get_meta("fl_src", null) if e is Object and e.has_meta("fl_src") else null
	if src_ == null: src_ = C.strike_src()
	if not C.ground_splash(e.x, e.z, 0.5 + r * 0.3) and C.fx_spend(3):
		C.fx(&"ring", [e.x, gy + 0.12, e.z, r * 0.8, [1.6, 1.3, 0.9], 0.3]); C.fx(&"smoke", [e.x, gy + 0.2, e.z, 4, r * 0.6, [0.58, 0.52, 0.44], 0.45, 0.8, 0.7])
	var dm: float = float(e.get_meta("fl_dmg", 0.0)) if e is Object else 0.0
	if dm > 0.0:
		e.set_meta("fl_dmg", 0.0)
		var n := [0]
		C.for_foes(e.x, e.z, r + 0.8, func(o):
			if o == e or not _ev(o, "alive", true) or _ev(o, "kite", false) or float(_ev(o, "fl_t", 0.0)) > 0.0 or n[0] >= 6: return
			n[0] += 1
			C.cap_dmg(o, dm, "blast", src_, { fxDir = Vector2(0, 1) })
			if _ev(o, "alive", true) and not _ev(o, "boss", false) and FLING_K.has(str(_ev(_ev(o, "def"), "size", "M"))) and o is Object: o.stagger_t = maxf(o.stagger_t, 0.4)
			if not _ev(o, "alive", true): C.art_kill(o))
		if n[0]: C.snd("slam", { x = e.x, z = e.z })
	if e is Object and e.get_meta("fl_kill", false):
		e.set_meta("fl_kill", false); e.untargetable = false
		if not (C.sim_t - _hl_t < 0.1): _hl_t = C.sim_t; C.fx(&"explosion", [e.x, e.y + 0.6, e.z, 1.2 + r * 0.4, "blast"])
		var E: Node = C._n("Enemies")
		if E and E.has_method("damage"): E.damage(e, 1e12, "true", src_, { noSplit = false })
		if not _ev(e, "alive", true):
			C.art_kill(e); CapSnd.kill(C, e)

# ================================================================= the katana's waves (batch 36/39/47)
## how strong the blade's white slashes are: -1 = none (no katana, or still the plain sword). They are won with the sword line's
## forms (Dec 22, Noah: "The sword shouldn't have those slice trails yet, those should come later"): the Wind Edge draws the white line
## and its dash throws a slash, the Gale Nodachi's finisher throws one, the Storm Cleaver's every cut, the Heaven Splitters more
func katana_k() -> float:
	if C.rig == null or C.rig.w.get("kind", "") != "katana" or not C.arms.is_melee(): return -1.0
	return [-1.0, 0.3, 0.55, 0.8, 1.0][clampi(C.arms.stage_idx("blade"), 0, 4)]
## how many slashes a cut lets fly, by form (+1 for the finisher from the Gale Nodachi on)
const SLASHES := [0, 0, 0, 1, 2]

func echo(A: Dictionary) -> void:
	if A.echoed: return
	A.echoed = true
	var k0 := katana_k()
	if k0 < 0.0: return
	for key in ["tipP", "tipPL"]:
		var P0: Array = A.get(key, [])
		if P0.size() >= 4:
			_echo_wave(A, P0, maxf(KWAVE.k0, k0), 1 if A.has("tipPL") else 0)
			if key == "tipP" and A.get("player", false): C.snd("capWave", { possessed = true, x = C.x, z = C.z, gainK = 0.4 + 0.3 * k0 })

func _echo_wave(A: Dictionary, P0: Array, k: float, twin: int) -> void:
	var M: Dictionary = A.get("M", {})
	var form: int = clampi(C.arms.stage_idx("blade"), 0, 4)
	var n: int = SLASHES[form] + (1 if M.get("heavy", 0) and form >= 2 else 0) - (twin if M.get("heavy", 0) else 0)
	if n <= 0: return
	var raw := CapBlade.sweep_of(PackedVector3Array(P0))
	if raw.size() < 4: return
	for i in raw.size(): raw[i] = C._over_ground(raw[i]) + Vector3(0, 0.12, 0)
	var R := CapBlade.even(raw, raw, 3); R = CapBlade.unhook(R[0], R[0], R[2])
	if float(R[2]) < 1.5: return
	R = CapBlade.even(R[0], R[0], 5)   # (it grows tenfold as it flies: a corner of a hand's width would be one of a metre)
	var P: PackedVector3Array = R[0]; var n_ := CapBlade.N
	var life: float = KWAVE.life + 0.1 * k; var v: float = KWAVE.v * (1 + 0.3 * k)
	# the way each point flies: one even fan from the cut's one end to its other, so it opens and never folds; the steeper the cut the narrower, down to
	# straight ahead as one (each point straight out from him, an overhead cut's top flew apart into a hairpin)
	var lo := INF; var hi := -INF; var turn := 0.0; var last := NAN; var a0 := 0.0
	for q in P:
		lo = minf(lo, q.y); hi = maxf(hi, q.y)
		if Vector2(q.x - C.x, q.z - C.z).length() < 0.6: continue   # over his head: no side to speak of
		var an: float = atan2(q.x - C.x, q.z - C.z) - C.yaw
		if is_nan(last): a0 = wrapf(an, -PI, PI); turn = a0
		else: turn += wrapf(an - last, -PI, PI)
		last = an
	var wide := 1.0 - 0.85 * smoothstep(0.12, 0.45, (hi - lo) / maxf(0.1, R[2]))
	a0 = clampf(a0, -2.0, 2.0) * wide; var a1 := clampf(turn, -2.0, 2.0) * wide
	var back := PackedVector3Array(); back.resize(n_)
	for i in n_:
		var an: float = C.yaw + lerpf(a0, a1, float(i) / (n_ - 1)); back[i] = Vector3(-sin(an), 0, -cos(an))
	# how the field climbs on each point's way out: it flies over the land, not into the hill
	var rise := PackedVector4Array(); rise.resize(n_)
	for i in range(0, n_ + 1, 2):
		i = mini(i, n_ - 1)
		var q := P[i]; var d := Vector2(-back[i].x, -back[i].z) * v * life * 0.25
		var g: float = C.ground_y(q.x, q.z); var y := Vector4.ZERO
		for j in 4: y[j] = C.ground_y(q.x + d.x * (j + 1), q.z + d.y * (j + 1)) - g
		rise[i] = y
	for i in range(1, n_ - 1, 2): rise[i] = (rise[i - 1] + rise[i + 1]) * 0.5
	for e in 3:
		var was := rise.duplicate()
		for i in range(1, n_ - 1): rise[i] = was[i] * 0.5 + (was[i - 1] + was[i + 1]) * 0.25
	var dmg: float = C.dmg_base * float(M.get("dmg", 1.0)) * C.dmg_mul() * (C.arms.edge_mul() if A.get("player", false) and C.pilot == null and C.cmd == null else 1.0) * KWAVE.dmg * WAVE_FORM[form] * (0.7 + 0.3 * k)
	var hits: Dictionary = A.get("hits", {}).duplicate()
	for i in n:
		waves.append({ cx = C.x, cz = C.z, pts = P, back = back, rise = rise, len = R[2], form = form, blade = null, t = -KWAVE.gap * i, life = life + 0.04 * i, v = v * (1 - 0.1 * i),
			w = (0.04 + 0.06 * k) * (1.0 - 0.4 * i), pw = 1.0 - 0.35 * i, dy = 0.07 * i, cut = i == 0, hits = hits, dmg = dmg, player = A.get("player", true) })

func clear_waves() -> void:
	if wave_mesh: for w in waves: wave_mesh.close(w.blade)
	waves.clear()

## the charged dash's slash (CapSlash): its own step, drawing and cuts
var slashes := []
func fly_slash(o: Dictionary) -> void:
	if C._root == null or not is_instance_valid(C._root): return
	var S: Node3D = CapArms.Slash.new(C, o); C._root.add_child(S); slashes.append(S)
func clear_slashes() -> void:
	for S in slashes: if is_instance_valid(S): S.queue_free()
	slashes.clear()

func step_slashes(dt: float) -> void:
	for i in range(slashes.size() - 1, -1, -1):
		var S = slashes[i]
		if not is_instance_valid(S): slashes.remove_at(i)
		elif not S.step(dt): S.queue_free(); slashes.remove_at(i)

func update_waves(dt: float) -> void:
	for j in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[j]
		w.t += dt
		if w.t >= w.life:
			if wave_mesh: wave_mesh.close(w.blade)
			waves.remove_at(j); continue
		if w.t < 0.0: continue
		var f: float = w.t / w.life; var fly: float = w.v * w.t
		if wave_mesh:
			if w.blade == null: w.blade = wave_mesh.open(w.pts, w.back, w.rise, w.len, w.form)
			if w.blade != null: wave_mesh.draw(w.blade, f, fly, w.len, w.w, w.pw)
		if not w.cut or dt <= 0.0: continue
		var P: PackedVector3Array = w.pts; var D: PackedVector3Array = w.back; var R: PackedVector4Array = w.rise; var q4 := minf(f, 1.0) * 4.0; var j4 := mini(int(q4), 3); var out := PackedVector3Array(); out.resize(P.size())
		var r_max := 0.0
		for i in P.size():   # as in the shader
			var p := P[i]; var x: float = p.x - D[i].x * fly; var z: float = p.z - D[i].z * fly
			out[i] = Vector3(x, p.y + w.dy + lerpf(R[i][j4 - 1] if j4 else 0.0, R[i][j4], q4 - j4), z)
			r_max = maxf(r_max, Vector2(x - w.cx, z - w.cz).length())
		C.for_foes(w.cx, w.cz, r_max + 3.0, func(e):
			if not _ev(e, "alive", true) or w.hits.has(e): return
			var rr := _rad(e) * 0.85 + 0.6
			var ey: float = e.y; var top: float = ey + float(_ev(_ev(e, "def"), "center", 0.6)) * float(_ev(e, "scale", 1.0)) * 2.0 + 1.0
			var c := Vector3(e.x, 0, e.z)
			for i in out.size() - 1:
				var a := out[i]; var b := out[i + 1] - a; var l := b.x * b.x + b.z * b.z
				var q := a + b * clampf(((c.x - a.x) * b.x + (c.z - a.z) * b.z) / maxf(l, 1e-6), 0.0, 1.0)
				if (q.x - c.x) * (q.x - c.x) + (q.z - c.z) * (q.z - c.z) > rr * rr or q.y < ey - 1.2 or q.y > top: continue
				w.hits[e] = true
				C.set_blow(C.strike_src(), (q.x - w.cx) * 0.25, (q.z - w.cz) * 0.25, 1.0, { x = (randf() - 0.5) * 0.7, y = 1.0, z = (randf() - 0.5) * 0.7 })
				C._damage(e, w.dmg, { shred = 1.2 }); C.blow = null
				C.fx(&"sparks", [q.x, q.y, q.z, 5, 5, [2.6, 2.7, 3], 0.25, 0.06])
				if w.player and randf() < 0.5: C.snd("hitSlash", { possessed = true, x = e.x, z = e.z })
				if not _ev(e, "alive", true): C.art_kill(e)
				return)

# ================================================================= the hammer
func start_charge() -> void:
	C._start.copy_from(C.P)
	C.act = { kind = "hamCharge", t = 0.0, lv = 0, player = true }
	C.combo_n = 0; C.buf = false
	C.snd("capHamHold", { possessed = true })
	if HamJets.fits(C.rig): C.snd("capJetHold", { possessed = true })

func charge_step(A: Dictionary, _dt: float) -> void:
	var lv := 0
	for i in 3:
		if A.t >= HAM.t[i]: lv = i + 1
	var p := ham_head()
	C.fx(&"imm_add", [p.x, p.y, p.z, 0.5 + 0.5 * lv + 0.3 * sin(A.t * 20.0), [[0.4, 0.3, 0.15], [1, 0.75, 0.3], [1.6, 0.9, 0.25], [2.6, 0.9, 0.3]][lv], 0.6])
	if lv > 0 and randf() < _dt * (8.0 + lv * 14.0):
		var a := randf() * TAU
		var r := 1.2 + randf() * 1.6
		C.fxa(&"add", [C.x + cos(a) * r, C.y + 0.2, C.z + sin(a) * r, -cos(a) * 1.4, 2.0 + randf() * 2.0, -sin(a) * 1.4, 0.5, 0.16, 0.03, [4, 1.4, 0.5] if lv > 2 else [3, 2.2, 0.9], 1.0])
	if lv > A.lv:
		A.lv = lv
		C.snd("capHamLv%d" % lv, { possessed = true })
		_shake(0.06 + 0.06 * lv)
		C.fx(&"ring", [C.x, C.y + 0.15, C.z, 1.2 + 0.7 * lv, [4, 1.6, 0.6] if lv > 2 else [3, 2.4, 1.2], 0.35, 1.2])
		C.fx(&"glow", [p.x, p.y, p.z, 1.2 + 0.7 * lv, [4, 1.5, 0.5] if lv > 2 else [3, 2.2, 1], 0.25])
		C.fx(&"sparks", [p.x, p.y, p.z, 6 + 4 * lv, 5, [4, 2.8, 1.2], 0.35, 0.07])
	if not C.ctl or not C.inp.atk: release_charge(A)

func release_charge(A: Dictionary) -> void:
	var lv: int = A.lv
	if lv == 0 or C.air:   # let go at once: a plain swing
		C.act = null
		C.start_cut(true, C.cam_yaw)
		C.act.fresh = false
		return
	var want: float = HAM.leap[lv]
	var yaw: float = C.cam_yaw if C.ctl else C.yaw
	var t = C.pick_target(yaw, 0.6, want + 5.0)
	var dist := want * 0.8
	if t != null:
		dist = clampf(Vector2(t.x - C.x, t.z - C.z).length() - 1.1, 0.5, want)
		C.yaw = atan2(t.x - C.x, t.z - C.z)
	else:
		C.yaw = yaw
	C._start.copy_from(C.P)
	C.vy = HAM.vy[lv]; C.air = true; C.iframe_t = maxf(C.iframe_t, 0.35 + 0.1 * lv)
	C.act = { kind = "hamLeap", t = 0.0, lv = lv, dur = 2.0 * HAM.vy[lv] / 24.0, dist = dist, last = 0.0, player = true }
	C.snd("capHeave", { possessed = true, x = C.x, z = C.z })
	C.fx(&"ring", [C.x, C.y + 0.15, C.z, 2.2, [2.4, 2, 1.4], 0.35]); C.fx(&"smoke", [C.x, C.y + 0.2, C.z, 6, 1.2, [0.6, 0.55, 0.46], 0.5, 1.2, 1])

## the hammer's head in the world (V6.2 hamHead)
func ham_head() -> Vector3:
	if C.rig == null or C.rig.weapon == null: return Vector3(C.x, C.y + 1.5, C.z)
	return C.rig.to_world(C.rig.weapon.transform * Vector3(0, float(C.rig.w.get("tip", 1.0)) - 0.2, 0))

func leap_step(A: Dictionary, t_prev: float) -> void:
	var k := clampf(A.t / A.dur, 0.0, 1.0)
	var d: float = (k - A.last) * A.dist
	A.last = k
	C.x += sin(C.yaw) * d; C.z += cos(C.yaw) * d
	if A.t > A.dur * 0.55: C.trail_samples(A, t_prev, A.t)
	if not C.air and A.t > 0.12: leap_land()

func leap_land() -> void:
	var A: Dictionary = C.act
	C._start.copy_from(C.P)
	C.act = { kind = "seq", M = CapMoves.SPECIAL.hamLand, t = 0.0, player = true }
	ham_slam(A.lv, 1.5)

## dust driven out along the ground from a blow, low and gone soon: it must never hide him (it used to stand round him in a cloud, and nobody saw the kick)
func _dust_out(x: float, y: float, z: float, n: int, r: float, v: float, k := 1.0) -> void:
	for i in n:
		var a := (i + randf() * 0.7) / n * TAU; var q := v * randf_range(0.75, 1.15)
		C.fxa(&"alpha", [x + cos(a) * r, y + 0.15, z + sin(a) * r, cos(a) * q, 0.5, sin(a) * q, 0.5 + 0.2 * k, 0.35 * k, 1.25 * k, [0.62, 0.56, 0.48], 0.36, null, -0.2, 3.2, 0.0, randf() * 6.0, 0.4])

## the Great Warhammer's engines drive it into the ground: fire bursts out from under the head along the field
func _slam_fire(x: float, y: float, z: float, r: float, lv: int) -> void:
	var F: Node = C._n("FX")
	if F == null or not F.has_method("lick"): return
	var n := 14 + 5 * lv
	for i in n:
		var a := (i + randf() * 0.6) / n * TAU; var v := r * randf_range(1.6, 2.6)
		F.add.add(x + cos(a) * 0.5, y + 0.2, z + sin(a) * 0.5, cos(a) * v, randf_range(0.2, 1.2), sin(a) * v, randf_range(0.14, 0.26), randf_range(0.5, 0.8), 0.12, [0.3, 1.1, 3.4], 0.75, [0.02, 0.12, 1.2], 0.0, 2.5)
	C.fx(&"sparks", [x, y + 0.3, z, 18 + 6 * lv, 10, [1.3, 2.8, 5.0], 0.45, 0.08]); C.fx(&"light", [x, y + 1.2, z, 10.0, [0.6, 1.7, 3.8], 0.22])

## the smear behind its head: steel, and for the Great Warhammer the blue glow of its engines
func ham_trail() -> void:
	if C.trail: C.trail.rich = 0.15; C.trail.col = Color(0.16, 0.55, 1.7) * 0.5 if HamJets.fits(C.rig) else Color(0.62, 0.58, 0.52)

var jets: HamJets
## the Great Warhammer's four exhausts, every frame after his pose: lit as he coils, full through the strike, coughing out after it
func ham_burn(dt: float, eye: Vector3) -> void:
	var on: bool = art() == "hammer" and HamJets.fits(C.rig) and C.pilot == null and C.rig.g.visible and C._root != null and is_instance_valid(C._root)
	if not on:
		if jets and is_instance_valid(jets): jets.clear()
		return
	if jets == null or not is_instance_valid(jets): jets = HamJets.new(); C._root.add_child(jets)
	var want := _throttle(C.act) if burn < 0.0 else burn
	if want > 0.9 and jets.power < 0.5 and dt > 0.0 and not _roar: _roar = true; C.snd("capJetGo" if C.act != null and C.act.kind == "hamLeap" else "capJet", { possessed = true, x = C.x, z = C.z })
	elif want < 0.5: _roar = false
	jets.update(C.rig.weapon.global_transform, want, C.sim_t, dt, eye, C._n("FX"))
var _roar := false
var burn := -1.0   # >= 0: how hard they burn, told from the friend's copy (KsMateShow)

func _throttle(A) -> float:
	if A == null: return 0.0
	match A.kind:
		"cut":
			if A.M.get("id", "") != "hammer": return 0.0
			if A.t >= A.M.hitT0 + (0.045 if A.M.get("turn", 0.0) else -0.035) and A.t < A.M.hitT1: return 1.0   # (the gyre: once the head has rolled over)
			return 0.25 if A.t < A.M.hitT1 and A.t > A.M.a * 0.3 and not A.M.get("turn", 0.0) or A.M.get("turn", 0.0) and A.t >= A.M.hitT1 and A.t < A.M.strikeEnd else 0.0
		"hamCharge": return [0.1, 0.25, 0.45, 0.8][A.lv]
		"hamLeap": return 0.35 if A.t > A.dur * 0.25 and A.t < A.dur * 0.55 else 1.0
		"hamKick": return 1.0 if A.t > CapHam.TEAR - 0.06 and A.t < A.dur - 0.05 else 0.15
		"plunge": return 1.0
	return 0.0

func slam_look(cx: float, cz: float, lv: int, R0: float) -> void:
	var gy: float = C.ground_y(cx, cz)
	var hot := HamJets.fits(C.rig)   # (the shock of its engines: blue)
	C.fx(&"ring", [cx, gy + 0.15, cz, R0, [0.35, 1.2, 3.2] if hot else [3, 2.3, 1.3], 0.38 if hot else 0.45, 1.1 if hot else 1.6]); C.fx(&"ring", [cx, gy + 0.2, cz, R0 * 0.5, [1.1, 2.4, 3.8] if hot else [3.4, 2.8, 1.8], 0.28])
	if lv >= 2: C.fx(&"ring", [cx, gy + 0.25, cz, R0 * 1.25, [0.5, 1.1, 2.4] if hot else [2, 1.5, 0.9], 0.6, 1.2])
	var wet: bool = C.ground_splash(cx, cz, 1.5 + 0.45 * lv)
	if wet:   # into the river: a great crown of spray
		var m := 4 + 2 * lv
		for i in m:
			var a := float(i) / m * TAU
			var sx := cx + cos(a) * R0 * 0.5
			var sz := cz + sin(a) * R0 * 0.5
			C.fx_after(0.08, func(): C.ground_splash(sx, sz, 0.8))
	else:
		_dust_out(cx, gy, cz, 10 + 5 * lv, R0 * 0.5, 7.0 + lv * 2.0, 1.0 + 0.25 * lv)
		for i in 6 + 6 * lv:
			C.fxa(&"chunks", [cx + (randf() - 0.5) * 2.0, gy + 0.2, cz + (randf() - 0.5) * 2.0, (randf() - 0.5) * (6.0 + 2.0 * lv), 5.0 + randf() * (4.0 + 2.0 * lv), (randf() - 0.5) * (6.0 + 2.0 * lv), 0.1 + randf() * 0.15, [0.4, 0.33, 0.25], 1.3, 12])
		if C.world_built(): C.fxa(&"ink_flat", [cx, gy + 0.06, cz, 0, 0, 0, 2, R0 * 0.45, R0 * 0.75, [0.03, 0.022, 0.02], 0.4, [0.03, 0.022, 0.02], 0, 0, 0, randf() * TAU, 0, 0])
	if C.rocks:
		C.rocks.add_crack(cx, cz, R0 * (0.75 + 0.05 * lv), 1.0 if lv >= 3 else (0.5 if lv == 2 else 0.0))
		if lv >= 1:
			var m := 4 + 3 * lv
			for i in m:
				var a := (i + randf() * 0.6) / m * TAU
				var r := R0 * (0.5 + 0.16 * randf())
				C.rocks.add_rock(cx + cos(a) * r, cz + sin(a) * r, 0.55 + 0.16 * lv, 0.02 + randf() * 0.06)
	if hot:
		C.snd("capJetSlam", { x = cx, z = cz, possessed = true, gainK = 0.8 + 0.1 * lv })
		if not wet: _slam_fire(cx, gy, cz, R0, lv)
	C.snd("capSlam%d" % clampi(lv, 0, 3), { x = cx, z = cz, possessed = true })
	if lv >= 1: C.snd("quake", { x = cx, z = cz, possessed = true, gainK = 0.6 })   # the deep end under it

## the hammer comes down: lv 0 (the combo's third blow) .. 3 (a full charge). Returns how many it struck.
func ham_slam(lv: int, off: float, o := {}) -> int:
	var fx := sin(C.yaw); var fz := cos(C.yaw)
	var cx: float = C.x + fx * off; var cz: float = C.z + fz * off
	var MK := melee_k()
	var R0: float = HAM.r[lv] * (0.8 + 0.09 * float(MK.get("aoe", 2.0))) * float(o.get("rk", 1.0))
	var dmg := art_dmg(HAM.dmg[lv] * float(o.get("dk", 1.0)))
	var n := [0]
	var s_ = C.strike_src()
	if C._n("World").get("fell"): C._n("World").fell.blow(cx, cz, R0, 1.6 + lv * 0.9, true)
	C.with_pri(func(): C.for_foes(cx, cz, R0 + 3.0, func(e):
		if not _ev(e, "alive", true) or _ev(e, "kite", false) or float(_ev(e, "fl_t", 0.0)) > 0.0: return
		var ex: float = e.x - cx; var ez: float = e.z - cz
		var d := Vector2(ex, ez).length()
		if d - _rad(e) * 0.6 > R0: return
		n[0] += 1
		var l := d if d > 0.0 else 1.0
		var dm := dmg * (1.0 - 0.45 * clampf(d / R0, 0.0, 1.0))
		var ux := ex / l if d > 0.2 else fx
		var uz := ez / l if d > 0.2 else fz
		if _hp(e) <= dm and n[0] < 24 and home_run(e, ux, uz, dm): return
		C.set_blow(s_, ux * 3.5, uz * 3.5, 1.8)
		C._damage(e, dm, { shred = 1.7, fxDir = Vector2(ux, uz), dtype = "blast" }); C.blow = null
		if not _ev(e, "alive", true): C.art_kill(e); return
		if not fling(e, ux, uz, HAM.fd[lv], HAM.fh[lv] * (0.8 + 0.4 * randf()), { dmg = dm * 0.2, src = s_ }) and not _ev(e, "boss", false) and e is Object: e.stagger_t = maxf(e.stagger_t, 0.5 + 0.25 * lv)
		if e is Object: e.flinch = 1.0))
	C.tell(KsShow.SLAM, [cx, cz, float(lv), R0]); slam_look(cx, cz, lv, R0)
	C.view_kick(-0.8 - 0.6 * lv, 0.0, 0.0, 1.5 + 1.2 * lv)
	_shake(0.3 + 0.18 * lv)
	if C.ctl: C.cam_push(fx * 0.3, -1, fz * 0.3, 0.12 + 0.06 * lv)
	C._game(&"hit_stop", [0.06 + 0.02 * lv])
	if lv >= 2 and n[0]: C._game(&"slow_mo", [0.16 + 0.08 * (lv - 1), 0.4])
	if n[0]: C._foot_hit()
	if lv >= 3:
		fis.append({ x = cx, z = cz, fx = fx, fz = fz, i = 0, t = 0.0, hits = {}, dmg = art_dmg(HAM.fis.dmg) })
	return n[0]

## the third level's fissure: a line of rock spikes tears out from the crater
func fis_step(dt: float) -> void:
	var F: Dictionary = HAM.fis
	for j in range(fis.size() - 1, -1, -1):
		var f: Dictionary = fis[j]
		f.t += dt
		while f.i < F.n and f.t >= f.i * 0.045:
			var L: float = 2.0 + f.i * F.gap
			var w := randf_range(-0.45, 0.45)
			var x: float = f.x + f.fx * L - f.fz * w
			var z: float = f.z + f.fz * L + f.fx * w
			var y: float = C.ground_y(x, z)
			f.i += 1
			if C.rocks:
				if f.i % 3 == 1: C.rocks.add_crack(x, z, 2.6, 1.0)
				C.rocks.add_rock(x, z, 0.85 + 0.35 * randf() + 0.03 * f.i, 0.0); C.rocks.add_rock(x + (randf() - 0.5) * 2.0, z + (randf() - 0.5) * 2.0, 0.5, 0.03)
			if not C.ground_splash(x, z, 1.1): C.fx(&"smoke", [x, y + 0.3, z, 4, 1.2, [0.58, 0.52, 0.44], 0.5, 1.4, 1.2])
			if C.world_wet(x, z) <= 0.0:
				for i in 4: C.fxa(&"chunks", [x, y + 0.2, z, (randf() - 0.5) * 5.0, 5.0 + randf() * 5.0, (randf() - 0.5) * 5.0, 0.12 + randf() * 0.14, [0.4, 0.33, 0.25], 1.2, 11])
			C.cam_shake_at(0.22, x, z)
			if f.i % 2: C.snd("capSpike", { x = x, z = z, possessed = true })
			C.for_foes(x, z, F.r + 1.0, func(e):
				if not _ev(e, "alive", true) or _ev(e, "kite", false) or f.hits.has(e) or Vector2(e.x - x, e.z - z).length() > F.r + _rad(e) * 0.5: return
				f.hits[e] = true
				if _hp(e) <= f.dmg and home_run(e, f.fx, f.fz, f.dmg): return
				C._damage(e, f.dmg, { shred = 1.6, fxDir = Vector2(f.fx, f.fz), dtype = "blast" })
				if not _ev(e, "alive", true): C.art_kill(e); return
				fling(e, f.fx * 0.4 + randf_range(-0.5, 0.5), f.fz * 0.4 + randf_range(-0.5, 0.5), 2.0, 3.0, { dmg = 0.0, src = C.src }))
		if f.i >= F.n: fis.remove_at(j)

## the falling strike with either art (a click in the air)
func art_land(A: Dictionary, a: String) -> void:
	C._start.copy_from(C.P)
	if a == "hammer":
		var hgt := clampf(float(A.get("y0", 1.0)) / 4.5, 0.0, 1.0)
		var n := ham_slam(2 if hgt > 0.55 else 1, 0.7, { dk = 0.8 + 0.5 * hgt })
		if n > 0 and C.ctl and C.inp.get("jump_held", false):   # the bounce: he rides the blow back up
			C.vy = HAM.bounce; C.air = true; C.hop2 = false; C.act = null; C.jump_buf = null; C.iframe_t = maxf(C.iframe_t, 0.3)
			C.snd("capJump", { possessed = true }); C.fx(&"ring", [C.x, C.y + 0.2, C.z, 2.4, [3, 2.6, 1.6], 0.35])
			return
		C.act = { kind = "seq", M = CapMoves.SPECIAL.hamLand, t = 0.0, player = true }
		return
	if C.ctl: C.yaw = C.cam_yaw
	var dmg := art_dmg(2.2)
	var MK := melee_k()
	var s_ = C.strike_src()
	var n := [0]
	C.for_foes(C.x, C.z, 5.5, func(e):
		var d := Vector2(e.x - C.x, e.z - C.z).length()
		if not _ev(e, "alive", true) or d > 3.6 + _rad(e) * 0.6: return
		n[0] += 1
		var dl := d if d > 0.0 else 1.0
		C._damage(e, dmg * (1.0 - 0.3 * clampf(d / 4.0, 0.0, 1.0)), { shred = 1.6, fxDir = Vector2((e.x - C.x) / dl, (e.z - C.z) / dl) })
		if not _ev(e, "alive", true): C.art_kill(e)
		else:
			var Cb: Node = C._n("Combat")
			if MK.get("bleed") and Cb and Cb.has_method("afflict"): Cb.afflict(e, "bleed", [dmg * float(MK.bleed), 3.5, 6], s_)
			fling(e, (e.x - C.x) / dl, (e.z - C.z) / dl, 1.6, 1.1, { src = s_ })
		axe_bite(e, dmg))
	var gy: float = C.ground_y(C.x, C.z)
	C.fx(&"ring", [C.x, gy + 0.15, C.z, 3.6, [3, 1.4, 0.8], 0.4, 1.4])
	if not C.ground_splash(C.x, C.z, 1.3): C.fx(&"smoke", [C.x, gy + 0.2, C.z, 8, 1.6, [0.58, 0.5, 0.44], 0.5, 1.2, 1])
	for sd in [-1.0, 1.0]:
		var c := cos(C.yaw + sd * 0.8)
		var q := sin(C.yaw + sd * 0.8)
		C.fxa(&"rib", [[C.x - q * 2.6, gy + 0.2, C.z - c * 2.6, C.x, gy + 0.25, C.z, C.x + q * 3.4, gy + 0.2, C.z + c * 3.4], 0.12, [1.6, 0.4, 0.25], 0.22, true])
	C.snd("capHitAxeH", { x = C.x, z = C.z, possessed = true }); C.snd("capSlam1", { x = C.x, z = C.z, possessed = true, gainK = 0.8 })
	_shake(0.45); C.view_kick(-1.3, 0.0, 0.0, 2.5)
	if n[0]: C._game(&"hit_stop", [0.09]); C._foot_hit()
	var SP := CapMoves.SPECIAL
	C.act = { kind = "seq", M = SP.kkLand if C.rig.w.get("twinKat", false) and C.rig.weaponL else (SP.axLand if C.rig.weaponL else SP.plungeLand), t = 0.0, player = true }

## the somersault over the planted hammer and the kick out of it (after the overhead blow): CapHam has its poses and times
func start_kick(A0: Dictionary) -> void:
	C._start.copy_from(C.P)
	var p := ham_head()
	var yaw: float = C.cam_yaw if C.ctl else C.yaw
	var t = C.pick_target(yaw, 0.9, 7.0)
	if t != null: C.yaw = C.ang_approach(C.yaw, atan2(t.x - C.x, t.z - C.z), 0.5)
	var dist := clampf(Vector2(t.x - C.x, t.z - C.z).length() - _rad(t) * 0.5 - 0.9, 2.2, 4.2) if t != null else 3.6
	C.act = { kind = "hamKick", t = 0.0, dur = CapHam.VAULT, dist = dist, last = 0.0, hx = p.x, hy = maxf(C.ground_y(p.x, p.z) + 0.1, p.y), hz = p.z, hits = {}, kicked = false, player = A0.get("player", true) }
	C.iframe_t = maxf(C.iframe_t, 0.45); C.combat_t = C.sim_t; C.snd("capJump", { possessed = true })

func kick_step(A: Dictionary, t_prev: float, _dt: float) -> void:
	var k := clampf(A.t / A.dur, 0.0, 1.0)
	var e_ := CapHam.run(A.t)
	var d: float = (e_ - A.last) * A.dist
	A.last = e_
	var fx := sin(C.yaw); var fz := cos(C.yaw)
	C.x += fx * d; C.z += fz * d
	if A.t >= CapHam.BOOTS[0] and t_prev < CapHam.BOOTS[1]:
		var dmg := art_dmg(2.4)
		var s_ = C.strike_src()
		var cx: float = C.x + fx * 1.5
		var cz: float = C.z + fz * 1.5
		var nk := [0]
		C.with_pri(func(): C.for_foes(cx, cz, 4.0, func(e):
			if not _ev(e, "alive", true) or A.hits.has(e) or float(_ev(e, "fl_t", 0.0)) > 0.0: return
			var ex: float = e.x - C.x; var ez: float = e.z - C.z
			var al := ex * fx + ez * fz
			var off := absf(ex * fz - ez * fx)
			var r := _rad(e) * 0.7
			if al < -0.6 or al > 2.7 + r or off > 1.25 + r: return
			A.hits[e] = true; nk[0] += 1
			var side := 1.0 if ex * fz - ez * fx > 0.0 else -1.0
			var ux := fx * 0.94 + fz * side * 0.3; var uz := fz * 0.94 - fx * side * 0.3
			var ey: float = e.y + float(_ev(_ev(e, "def"), "center", 0.6)) * float(_ev(e, "scale", 1.0))
			C.fx(&"sparks", [e.x - fx * r, ey, e.z - fz * r, 12, 8, [4, 3.2, 1.8], 0.35, 0.08]); C.fx(&"ring", [e.x - fx * r, e.y + 0.15, e.z - fz * r, 1.4 + r, [2.6, 2.2, 1.5], 0.3, 1.1])
			if _hp(e) <= dmg and home_run(e, ux, uz, dmg): return
			C.set_blow(s_, ux * 4.5, uz * 4.5, 1.6)
			C._damage(e, dmg, { shred = 1.5, fxDir = Vector2(fx, fz) }); C.blow = null
			if not _ev(e, "alive", true): C.art_kill(e); return
			fling(e, ux, uz, 6.5, 1.9, { dmg = dmg * 0.4, src = s_ })
			if e is Object:
				e.flinch = 1.0
				if not e.boss: e.stagger_t = maxf(e.stagger_t, 0.6)))
		if nk[0] and not A.kicked:
			A.kicked = true
			C.snd("capKick", { possessed = true, x = cx, z = cz }); C.view_kick(0.6, 0.0, 0.0, 2.0)
			C._game(&"hit_stop", [0.05]); _shake(0.3)
			if C.ctl: C.cam_push(fx, 0.1, fz, 0.16)
			C._foot_hit()
	if t_prev < CapHam.TEAR and A.t >= CapHam.TEAR:   # the hammer comes out of the ground with the earth still on it
		C.view_kick(0.5, 0.0, 0.0, 1.5); _shake(0.2)
		if C.world_wet(A.hx, A.hz) <= 0.0:
			for i in 7: C.fxa(&"chunks", [A.hx, A.hy, A.hz, (randf() - 0.5) * 4.0 + fx * 2.0, 3.5 + randf() * 4.0, (randf() - 0.5) * 4.0 + fz * 2.0, 0.08 + randf() * 0.12, [0.4, 0.33, 0.25], 1.1, 12])
	if t_prev < A.dur - 0.05 and A.t >= A.dur - 0.05:
		C.fx(&"smoke", [C.x, C.y + 0.1, C.z, 3, 0.6, [0.58, 0.52, 0.44], 0.35, 0.6, 0.5]); C.land_k = maxf(C.land_k, 0.5); C.snd("jump", { soft = true })
	if k >= 1.0:   # the hammer rips free and the next sweep is already coming
		var go: bool = C.buf or (C.ctl and C.inp.atk) or C.nearest_foe(6.0) != null
		C.act = null; C.combo_t = 0.4
		if go:
			C.combo_n = 3
			C.start_cut(A.player, C.cam_yaw if C.ctl else null, false, true)
			if C.act: C.act.fresh = false
		else:
			C.combo_n = 1

## batch 42/46: a hammer (or an aoe form's first blow) lands like a quake round where it struck
func hammer_ring(x: float, z: float, dmg: float, r: float, hit_e) -> void:
	var hn := [0]
	C.for_foes(x, z, r, func(o):
		if o == hit_e or not _ev(o, "alive", true) or _ev(o, "kite", false): return
		var d := Vector2(o.x - x, o.z - z).length()
		var k := 1.0 - 0.5 * clampf(d / r, 0.0, 1.0)
		var u := (Vector2(o.x - x, o.z - z) / maxf(d, 0.01) + Vector2(sin(C.yaw), cos(C.yaw)) * 0.7).normalized()
		if _hp(o) <= dmg * k * 0.9 and hn[0] < 8 and home_run(o, u.x, u.y, dmg * k):
			hn[0] += 1; return
		var dl := maxf(d, 0.01)
		C._damage(o, dmg * k, { dtype = "blast", fxDir = Vector2((o.x - x) / dl, (o.z - z) / dl) })
		var sz := str(_ev(_ev(o, "def"), "size", "M"))
		if _ev(o, "alive", true) and not _ev(o, "boss", false) and sz != "XL" and sz != "XXL":
			if o is Object: o.stagger_t = maxf(o.stagger_t, 0.35)
			fling(o, u.x, u.y, 2.2 * k, 0.9, { src = C.strike_src() })
		if not _ev(o, "alive", true): C.art_kill(o))
	var y: float = C.ground_y(x, z)
	C.fx(&"ring", [x, y + 0.12, z, r, [0.5, 1.3, 3.0] if art() == "hammer" and HamJets.fits(C.rig) else [2.6, 2.0, 1.3], 0.45, 1.5])
	if not C.ground_splash(x, z, 1.0 + r * 0.15): _dust_out(x, y, z, 6 + roundi(r), r * 0.35, 3.0 + r)
	if C.rocks: C.rocks.add_crack(x, z, r * 0.7, 0.0)
	C.cam_shake_at(0.18 + 0.04 * r, x, z)
	C.snd("capSlam0", { x = x, z = z, possessed = true, gainK = 0.75 })

# ================================================================= the axes
func add_fury(v: float) -> void:
	if rage_t > 0.0: return
	fury_t = C.sim_t
	fury = minf(100.0, fury + v)
	if fury >= 100.0:
		rage_t = AXE.rageT; fury = 100.0
		if C.trail: C.trail.col = Color(2.2, 0.35, 0.2)
		var hot := [0.9, 2.0, 4.8] if storm.fits() else [5, 0.6, 0.3]
		C.fx(&"glow", [C.x, C.y + 1.8, C.z, 6, hot, 0.5]); C.fx(&"ring", [C.x, C.y + 0.2, C.z, 5, hot, 0.6, 1.5])
		C.fx(&"sparks", [C.x, C.y + 1.6, C.z, 26, 9, hot, 0.7, 0.1])
		C.snd("capRage", { possessed = true }); _shake(0.4); C.view_kick(0.0, 0.0, 0.0, 5.0); C._game(&"slow_mo", [0.25, 0.4])
		var Sv: Node = C._n("Save")   # told three times; after that the red gauge, the glow and the roar say it (it comes three times a wave)
		var told: Dictionary = Sv.data.tutorial if Sv and Sv.get("data") is Dictionary and Sv.data.get("tutorial") is Dictionary else {}
		if int(told.get("rage", 0)) < 3:
			told.rage = int(told.get("rage", 0)) + 1
			C.note("[b]BLOOD RAGE[/b] · faster, harder, every bite heals", "#ff5a3a")
		Bus.emit("captainRage", true)

## an axe bites: the fury grows, a worn foe is finished on the spot
func axe_bite(e, _dmg: float) -> void:
	add_fury(AXE.gain if _ev(e, "alive", true) else AXE.kill)
	storm.fill(not _ev(e, "alive", true)); storm.zap(e, _dmg)
	if rage_t > 0.0: C.hp = minf(C.hp_max, C.hp + C.hp_max * AXE.heal * (0.4 if _ev(e, "alive", true) else 1.0))
	var y: float = e.y + float(_ev(_ev(e, "def"), "center", 0.6)) * float(_ev(e, "scale", 1.0))
	if C.fx_spend(2): C.fx(&"dir_sparks", [e.x, y, e.z, randf() - 0.5, 0.8, randf() - 0.5, 6, 6, [3.6, 0.5, 0.25], 0.35, 0.07])
	if _ev(e, "alive", true) and not _ev(e, "boss", false) and not _ev(e, "warlord", false) and not _ev(e, "brute", false) and not _ev(e, "titan", false) and not _ev(e, "heart_boss", 0):
		var mx: float = float(_ev(e, "max_hp", _ev(e, "maxHp", 1e12)))
		if _hp(e) < mx * AXE.exec:
			C._damage(e, 1e12, { dtype = "true" })
			if not _ev(e, "alive", true):
				C.fx(&"dir_sparks", [e.x, y, e.z, 0, 1, 0, 16, 9, [4, 0.5, 0.25], 0.5, 0.09]); C.fx(&"glow", [e.x, y, e.z, 2.0 + float(_ev(_ev(e, "def"), "rad", 1.0)), [4, 0.7, 0.4], 0.18])
				CapSnd.kill(C, e)
				C.art_kill(e); add_fury(AXE.kill)

## the axes' smear: a broad arc of steel that reddens as the fury fills. Set at each cut (every other weapon keeps the thin one)
func axe_trail() -> void:
	var f := 1.0 if rage_t > 0.0 else fury / 100.0
	var blue := storm.fits()
	var c := Color(0.7, 1.5, 3.4).lerp(Color(0.9, 1.9, 4.8), f) if blue else Color(1.0, 0.92, 0.8).lerp(Color(2.4, 0.5, 0.2), f * f)
	for t in [C.trail, C.trail_l]:
		if t: t.rich = 0.3 if blue else 0.2; t.col = c

## what an axe throws up where it bites, the way it goes: sparks, and splinters off the wood
func axe_spray(x: float, y: float, z: float, d: Vector3, heavy: bool) -> void:
	if not C.fx_spend(2): return
	C.fx(&"dir_sparks", [x, y, z, d.x, d.y + 0.25, d.z, 18 if heavy else 11, 13.0 if heavy else 9.0, [4.0, 2.2, 0.9], 0.38, 0.09])
	for i in 7 if heavy else 4:
		var s := randf_range(3.0, 8.0) * (1.3 if heavy else 1.0)
		C.fxa(&"chunks", [x, y, z, d.x * s + randf_range(-1.6, 1.6), maxf(0.0, d.y) * s + randf_range(1.5, 4.5), d.z * s + randf_range(-1.6, 1.6), randf_range(0.06, 0.15), [0.36, 0.24, 0.14], 1.0, 12])

## the leap comes down: the axe goes into the ground to the haft (the shock and the dust are Captain.quake's)
func axe_buried(M: Dictionary) -> void:
	var x: float = C.x + sin(C.yaw) * 1.9; var z: float = C.z + cos(C.yaw) * 1.9
	var y: float = C.ground_y(x, z)
	if C.rocks and C.world_built(): C.rocks.add_crack(x, z, float(M.quake.r) * 0.85, 0.5 if rage_t > 0.0 else 0.15)
	C.fx(&"dir_sparks", [x, y + 0.2, z, 0.0, 1.0, 0.0, 16, 9, [4.0, 2.4, 1.0], 0.4, 0.09])
	storm.struck_ground(x, y, z)
	C.snd("capSlam1", { x = x, z = z, possessed = true, gainK = 0.8 })
	_shake(0.55); C.view_kick(-1.5, 0.0, 0.0, 3.0); C.cam_push(0.0, -1.0, 0.0, 0.12)

func start_whirl() -> void:
	C._start.copy_from(C.P)
	C.act = { kind = "whirl", t = 0.0, left = AXE.whirl.t, total = 0.0, tick = 0.0, wt = 0.0, player = true }
	C.combo_n = 0; C.buf = false; C.combat_t = C.sim_t
	C.snd("capWhirl", { possessed = true, x = C.x, z = C.z })

func whirl_step(A: Dictionary, dt: float) -> void:
	var W: Dictionary = AXE.whirl
	var sp: float = W.spin * (0.85 + 0.15 * fury_rate()) * minf(1.0, 0.35 + A.t * 3.0)
	var y0: float = C.yaw
	A.left -= dt; A.total += dt
	C.combat_t = C.sim_t
	axe_trail()
	for i in range(1, 7):   # the trail through the spin, six steps a frame
		C.yaw = y0 + sp * dt * i / 6.0
		for left in ([false, true] if C.rig.weaponL else [false]):
			var bt: Array = C.blade_at(A, A.t, left)
			var tr: CapTrail = C.trail_l if left else C.trail
			if tr: tr.push(bt[0].lerp(bt[1], -0.35), bt[1], C.sim_t - dt * (6 - i) / 6.0)
	C.vyaw = C.yaw
	A.wt -= dt * sp
	if A.wt <= 0.0:
		if C._n("World").get("fell"): C._n("World").fell.blow(C.x, C.z, 3.0, 1.2 + C.lv() * 0.05, true)
		A.wt = PI * 1.1
		C.snd("capWhirl", { possessed = true, x = C.x, z = C.z })
		if C.fx_spend(2):
			var a := randf() * TAU
			C.fx(&"smoke", [C.x + cos(a), C.y + 0.2, C.z + sin(a), 2, 1, [0.6, 0.55, 0.47], 0.35, 1, 0.5])
	A.tick -= dt * fury_rate()
	if A.tick <= 0.0:
		A.tick = W.tick
		var MK := melee_k()
		var r: float = W.r + C.reach_extra()
		var dmg := art_dmg(W.dmg) * (1.0 + float(MK.get("twin", 0.0)) * 0.7)
		var nk := [0, 0]
		var s_ = C.strike_src()
		C.with_pri(func(): C.for_foes(C.x, C.z, r + 3.0, func(e):
			if not _ev(e, "alive", true) or float(_ev(e, "fl_t", 0.0)) > 0.0: return
			var dx: float = e.x - C.x
			var dz: float = e.z - C.z
			var d := maxf(Vector2(dx, dz).length(), 0.01)
			if d - _rad(e) * 0.6 > r: return
			nk[0] += 1
			C.set_blow(s_, (dz * 0.8 + dx * 0.5) / d * 3.0, (-dx * 0.8 + dz * 0.5) / d * 3.0, 1.3, { x = (randf() - 0.5) * 0.5, y = 1.0, z = (randf() - 0.5) * 0.5 } if randf() < 0.6 else null)
			C._damage(e, dmg, { shred = 1.4, fxDir = Vector2(-dz / d, dx / d) }); C.blow = null
			if nk[0] <= 3: CapSnd.hit(C, e, false, false, 0.85 if nk[0] == 1 else 0.5)
			var Cb: Node = C._n("Combat")
			if _ev(e, "alive", true) and MK.get("bleed") and randf() < 0.4 and Cb and Cb.has_method("afflict"): Cb.afflict(e, "bleed", [dmg * float(MK.bleed), 3.5, 6], s_)
			axe_bite(e, dmg)
			if not _ev(e, "alive", true): nk[1] += 1
			elif e is Object: e.flinch = 1.0))
		if nk[0] > 0: _shake(0.1); C._foot_hit()
		if nk[1] > 0: A.left = minf(A.left + nk[1] * W.perKill, W.max - A.total)
	if not C.ctl or A.left <= 0.0 or (not C.inp.atk and A.t > 0.25):   # out of it: both axes rip outward
		whirl_cd = C.sim_t + W.cd
		C.yaw = C.cam_yaw if C.ctl else C.yaw
		C.act = null; C.combo_n = 1; C.combo_t = 0.3
		if C.ctl:
			C.start_cut(true, C.cam_yaw)
			if C.act: C.act.fresh = false

## RMB with the axes: they spin out through everything, wheel round and come back to his hands
func throw_axes() -> void:
	if fly_ax.size() or (C.mode != "idle" and C.mode != "move"): return
	var B = C.act
	if B != null and B.kind != "pose" and not (B.kind == "cut" and B.t >= B.M.strikeEnd): return
	var W: Dictionary = AXE.fly
	var yaw: float = C.cam_yaw if C.ctl else C.yaw
	var t = C.pick_target(yaw, 0.45, W.r + 4.0)
	var aim: float = atan2(t.x - C.x, t.z - C.z) if t != null else yaw
	var rr: float = clampf(Vector2(t.x - C.x, t.z - C.z).length() + 3.0, 6.0, W.r) if t != null else W.r
	C.yaw = aim; C.combat_t = C.sim_t
	C._start.copy_from(C.P)
	C.act = { kind = "pose", M = CapAxe.blow("hurl2" if C.rig.weaponL else "hurl"), t = 0.0, dur = 0.4 }
	for s in ([-1, 1] if C.rig.weaponL else [1]):
		var g: Node3D = Node3D.new()
		var m: Node3D = C.rig.weapon.duplicate()
		m.transform = Transform3D(Basis.from_euler(Vector3(PI / 2, 0, 0)), Vector3(0, 0, -0.35))
		g.add_child(m)
		g.scale = Vector3.ONE * C.rig.scl
		C._root.add_child(g)
		fly_ax.append({ g = g, s = s, t = 0.0, yaw = aim, rr = rr, x0 = C.x, z0 = C.z, y0 = C.y + 1.5, hitO = {}, hitI = {}, px = C.x, pz = C.z, ax = C.x, az = C.z })
	C.rig.weapon.visible = false; _fly_rig = C.rig
	if C.rig.weaponL: C.rig.weaponL.visible = false
	C.snd("capAxeThrow", { possessed = true, x = C.x, z = C.z }); _shake(0.14); C.view_kick(-0.6, 0.0, 0.0, 1.5)

func fly_step(dt: float) -> void:
	var W: Dictionary = AXE.fly
	var MK := melee_k()
	var back := 0
	for f in fly_ax:
		f.t += dt
		var T: float = W.t * (0.7 + 0.3 * f.rr / W.r)
		var q: float = f.t / T
		var fx := sin(f.yaw); var fz := cos(f.yaw); var rx := -fz; var rz := fx
		var x: float; var z: float
		if q < 1.0:
			var k := CapMoves.ease_k(CapMoves.Ez.OUT, q) * 0.75 + q * 0.25
			var sd: float = -f.s * sin(q * PI * 0.85) * W.side
			x = f.x0 + fx * f.rr * k + rx * sd; z = f.z0 + fz * f.rr * k + rz * sd
			f.ax = x; f.az = z
		else:
			var u := clampf(q - 1.0, 0.0, 1.0)
			var k2 := CapMoves.ease_k(CapMoves.Ez.IN, u) * 0.55 + u * 0.45
			var sd2: float = f.s * sin(u * PI) * W.side * 0.8
			x = lerpf(f.ax, C.x, k2) + rx * sd2; z = lerpf(f.az, C.z, k2) + rz * sd2
			if u >= 1.0: f.done = true; back += 1
		var y := maxf(C.ground_y(x, z) + 1.25, lerpf(f.y0, C.y + 1.5, clampf(q - 1.0, 0.0, 1.0)))
		var hd: float = atan2(x - f.px, z - f.pz) if Vector2(x - f.px, z - f.pz).length_squared() > 1e-6 else f.yaw
		f.hd = hd if not f.has("hd") else C.ang_approach(f.hd, hd, dt * 16.0)
		f.g.position = Vector3(x, y, z)
		f.g.basis = Basis.from_euler(Vector3(f.t * 21.0, f.hd, f.s * 0.28), EULER_ORDER_YZX).scaled(Vector3.ONE * C.rig.scl)
		if not storm.fits(): C.fxa(&"rib", [[f.px, f.get("py", y), f.pz, x, y, z], 0.08, [1.6, 0.35, 0.2] if rage_t > 0.0 else [0.5, 0.48, 0.44], 0.16, true])
		var H: Dictionary = f.hitO if q < 1.0 else f.hitI
		var dmg := art_dmg(W.dmg) * (1.0 if f.s < 0 else float(MK.get("twin", 1.0)))
		var a := Vector3(f.px, 0, f.pz); var b := Vector3(x, 0, z)
		C.for_foes((x + f.px) / 2.0, (z + f.pz) / 2.0, Vector2(x - f.px, z - f.pz).length() / 2.0 + 3.0, func(e):
			if not _ev(e, "alive", true) or H.has(e) or float(_ev(e, "fl_t", 0.0)) > 0.0: return
			var h: Dictionary = C.seg_seg(a, b, Vector3(e.x, 0, e.z), Vector3(e.x, 0, e.z))
			if h.d > W.w + _rad(e) * 0.7 or (_ev(e, "kite", false) and e.y - y > 3.5): return
			H[e] = true
			C._damage(e, dmg, { shred = 1.5, fxDir = Vector2(fx, fz) })
			var Cb: Node = C._n("Combat")
			if _ev(e, "alive", true) and MK.get("bleed") and Cb and Cb.has_method("afflict"): Cb.afflict(e, "bleed", [dmg * float(MK.bleed), 3.5, 6], C.strike_src())
			CapSnd.hit(C, e, false)
			C.fx(&"sparks", [e.x, y, e.z, 6, 6, [3.6, 2, 1], 0.3, 0.07])
			axe_bite(e, dmg))
		f.px = x; f.pz = z; f.py = y
	if storm.fits() and fly_ax.size() == 2: _net(fly_ax[0], fly_ax[1])
	var far := 0.0   # s until the last one is home: his open hand goes out for it
	for f in fly_ax: far = maxf(far, 2.0 * W.t * (0.7 + 0.3 * f.rr / W.r) - f.t)
	if far > 0.0 and far < 0.2 and C.act == null and not C.air:
		C._start.copy_from(C.P)
		C.act = { kind = "pose", M = CapAxe.blow("reach2" if C.rig.weaponL else "reach"), t = 0.0, dur = 0.4 }
	if back:
		for f in fly_ax.duplicate():
			if f.get("done", false):
				f.g.queue_free(); fly_ax.erase(f)
		if fly_ax.is_empty(): catch_axes(false)

## the storm axes fly with a live arc between them: whoever it sweeps over is struck once a throw
func _net(f: Dictionary, g: Dictionary) -> void:
	var H: Dictionary = f.get_or_add("net", {}); var dmg := art_dmg(AXE.fly.dmg * 0.45); var n := [0]
	var a := Vector3(f.px, 0, f.pz); var b := Vector3(g.px, 0, g.pz)
	C.for_foes((a.x + b.x) / 2.0, (a.z + b.z) / 2.0, a.distance_to(b) / 2.0 + 3.0, func(e):
		if not _ev(e, "alive", true) or H.has(e) or n[0] >= 8: return
		if C.seg_seg(a, b, Vector3(e.x, 0, e.z), Vector3(e.x, 0, e.z)).d > 0.7 + _rad(e) * 0.6 or (_ev(e, "kite", false) and e.y - f.py > 3.5): return
		H[e] = true; n[0] += 1
		C.cap_dmg(e, dmg, "magic", C.strike_src(), { shred = 1.2, fxDir = Vector2(sin(f.yaw), cos(f.yaw)) })
		if C.fx_spend(1): C.fx(&"crackle", [e.x, e.y + _up(e), e.z, [1.5, 2.6, 4.6], 2, 1.0, 0.12])
		if not _ev(e, "alive", true): C.art_kill(e))

func catch_axes(quiet: bool) -> void:
	for f in fly_ax: f.g.queue_free()
	fly_ax.clear()
	if _fly_rig and is_instance_valid(_fly_rig.weapon):
		_fly_rig.weapon.visible = true
		if _fly_rig.weaponL: _fly_rig.weaponL.visible = true
	_fly_rig = null
	if quiet: return
	riposte_t = maxf(riposte_t, 1.1)   # the next cut after the catch is a sure one
	if (C.act == null or C.act.kind == "pose") and C.ctl:
		C._start.copy_from(C.P)
		C.act = { kind = "pose", M = CapAxe.blow("catch2" if C.rig.weaponL else "catch"), t = 0.0, dur = 0.4 }
	if C.sim_t - fly_buf < 0.5 and C.ctl and (C.act == null or C.act.kind == "pose"):
		C.start_cut(true, C.cam_yaw)
		if C.act: C.act.fresh = false
	fly_buf = -9.0
	add_fury(6.0)
	C.snd("capAxeCatch", { possessed = true, x = C.x, z = C.z }); C.view_kick(0.5, 0.0, 0.0, 1.0); C.fx(&"sparks", [C.x, C.y + 1.8, C.z, 10, 5, [3.6, 3, 1.6], 0.3, 0.07]); _shake(0.24); C.cam_push(-sin(C.cam_yaw), 0.0, -cos(C.cam_yaw), 0.09)

## every frame: the fury cools, the rage runs out, the axes fly, the ground breaks, the waves cut
func update(_real_dt: float, dt: float) -> void:
	if riposte_t > 0.0: riposte_t -= dt
	if rage_t > 0.0:
		rage_t -= dt
		fury = 100.0 * clampf(rage_t / AXE.rageT, 0.0, 1.0)
		if randf() < dt * 40.0:
			var a := randf() * TAU
			C.fxa(&"add", [C.x + cos(a) * 0.6, C.y + randf() * 2.0, C.z + sin(a) * 0.6, 0, 1.8 + randf() * 2.0, 0, 0.5, 0.2, 0.03, [0.6, 1.6, 3.6] if storm.fits() else [3.4, 0.4, 0.2], 0.9])
		if rage_t <= 0.0:
			rage_t = 0.0; fury = 0.0
			if C.trail: C.trail.col = Color(1.0, 0.97, 0.9)
			Bus.emit("captainRage", false)
	elif fury > 0.0 and C.sim_t - fury_t > AXE.hold:
		fury = maxf(0.0, fury - AXE.decay * dt)
	if art() != "axe":
		if fly_ax.size(): catch_axes(true)
		if rage_t > 0.0: rage_t = 0.0; fury = 0.0
	elif fly_ax.size() and dt > 0.0 and not storm.on():
		fly_step(dt)
	if fis.size(): fis_step(dt)
	update_waves(dt)
