class_name CapThrow
extends RefCounted
## The throwables on R (V6.2 batch 18/20/28/39/43/53, game.js 42375-42445, 42825-42998): shuriken (three stars that each hunt a foe and
## leave it bleeding), kunai (one heavy knife at the toughest foe, pins it), horoku (a lobbed fire-bomb that leaves the ground burning),
## war chakram (cuts a line, flies back and cuts it again), thunder pot (lightning to the 6 nearest, stuns), fuma shuriken (circles him
## for 6 s, shredding and throwing back whatever comes close). The pouch holds POUCH.max (+3 a level of the castle's racks) and fills
## again every wave. No aiming: each throw flies at the foes its role picks. On foot the free left hand throws (throw_pose winds the chest
## into it); aiming in first person, the right hand you see (CapFPV.throw_hand).
## Shots go through the contract Combat.fire(shot) (else Bus "captainShot"); the thunder pot's chain is in shot.onBurst (Callable).
## Owned by Captain (Captain.throws).

var C
var T := {}          # THROWS
var PERKS := {}
var POUCH := {}
var DROP := {}
var KEYS := {}
var REL := {}
var THROW_MAX := 15
var thr := "shuriken"    # the throwable carried
var tlv := {}            # its level per id
var pouch := 10
var throw_t := 0.0       # the hand is busy until this runs out
var thr_buf := 0.0
var anim = null          # { t0, kind, id, n, dur, fp }
var guards := []
var _later := []         # [t, Callable]
var held: Node3D         # the throwable in his left hand (third person)
var _held_id := ""

const FPV_THROW := { shuriken = "fan", kunai = "flick", horoku = "lob", chakram = "hurl", thunder = "lob", fuuma = "hurl" }
## third-person held model: [scale over the FPV model's, offset in hand space, roll about X]
const HELD := { shuriken = [1.76, Vector3(0, -0.1, 0.03), PI / 2], kunai = [1.48, Vector3(0, -0.11, 0.02), PI / 2], horoku = [1.47, Vector3(0, -0.12, 0.03), 0.0],
	thunder = [1.52, Vector3(0, -0.12, 0.03), 0.0], chakram = [1.59, Vector3(0, -0.16, 0.03), PI / 2], fuuma = [1.83, Vector3(0, -0.2, 0.04), PI / 2] }

func _init(captain) -> void:
	C = captain
	T = KsData.table("throws"); PERKS = KsData.table("throw_perks"); POUCH = KsData.table("pouch"); DROP = KsData.table("drop")
	KEYS = KsData.table("throw_keys"); REL = KsData.table("throw_rel")
	pouch = pouch_max()

## V6.2 batch 53: POUCH.max + 3 a level of the castle's Throwing Racks (15 at most)
func pouch_max() -> int:
	var racks = KsU.call_sys("Castle", &"shop", ["racks"])
	return int(POUCH.get("max", 10)) + 2 * mini(10, C.mark_n(1)) + 3 * mini(15, int(racks) if racks != null else 0)
func pouch_fill() -> void: pouch = pouch_max()
func throw_rec(id: String) -> float: return float(POUCH.get("rec", {}).get(id, POUCH.get("gap", 0.45)))
func throw_k(id: String) -> Dictionary:
	var lv: int = int(tlv.get(id, 0))
	var x := maxi(0, lv - THROW_MAX)
	var m := mini(lv, THROW_MAX)
	return { dmg = (1.0 + 0.12 * m) * pow(1.08, x), n = floori(m / 5.0) + mini(4, floori(x / 8.0)), range = 1.0 + minf(0.8, 0.01 * x), splash = 1.0 + minf(1.0, 0.015 * x) }
func perks(id: String, lv: int) -> Dictionary:
	var out := { n = 0, splash = 1.0 }
	for P in PERKS.get(id, []):
		if lv < int(P.at): continue
		for k in ["bleed", "zap", "burn", "venom", "stun", "blast", "fieldK", "fieldDur", "chainN", "pinK", "rangeK", "lifeK"]:
			if P.has(k): out[k] = P[k]
		if P.has("n"): out.n += int(P.n)
		if P.has("splash"): out.splash *= float(P.splash)
	return out
func rel_t(kind: String, i: int, n: int) -> float:
	var r: Array = REL.get(kind, REL.fan)
	if kind == "flick": return r[1] if i % 2 else r[0]
	return r[0] if n <= 1 else lerpf(r[0], r[1], float(i) / (n - 1))

# ================================================================= picking foes
func _foes(R0: float) -> Array:
	var out := []
	C.for_foes(C.x, C.z, R0, func(e):
		if not C.ev(e, "alive", true) or C.ev(e, "untargetable", false): return
		out.append(e))
	return out
func near_all(R0: float, n: int) -> Array:
	var L := _foes(R0)
	L.sort_custom(func(a, b): return Vector2(a.x - C.x, a.z - C.z).length() < Vector2(b.x - C.x, b.z - C.z).length())
	return L.slice(0, n)
func toughest(R0: float, n: int) -> Array:
	var L := _foes(R0)
	var s := func(e): return float(C.ev(e, "hp", 1.0)) * (0.5 if C.ev(e, "boss", false) else 1.0) / (1.0 + Vector2(e.x - C.x, e.z - C.z).length() / 25.0)
	L.sort_custom(func(a, b): return s.call(a) > s.call(b))
	return L.slice(0, n)
func near_front(R0: float, n: int) -> Array:
	var f := Vector2(sin(C.cam_yaw), cos(C.cam_yaw))
	var L := _foes(R0).filter(func(e):
		var d := Vector2(e.x - C.x, e.z - C.z)
		return d.length() <= R0 and d.dot(f) / maxf(0.01, d.length()) >= 0.45)
	L.sort_custom(func(a, b): return Vector2(a.x - C.x, a.z - C.z).length() < Vector2(b.x - C.x, b.z - C.z).length())
	return L.slice(0, maxi(1, n))

# ================================================================= the throw
var _out_n := -9.0
func throw_it() -> void:
	var D: Dictionary = T.get(thr, {})
	if D.is_empty() or C.mode == "tower" or C.mode == "down" or C.mode == "leap": return
	if throw_t > 0.0:
		thr_buf = C.sim_t; return
	if pouch < 1:
		thr_buf = 0.0
		C.snd("deny", {})
		if C.real_t - _out_n > 6.0:   # batch 53
			_out_n = C.real_t
			C.note("Out of throwables · they come back at the next wave", "#ff9a6a")
		Bus.emit("captainPouchEmpty")
		return
	pouch -= 1; thr_buf = 0.0
	throw_t = throw_rec(thr)
	var lv: int = int(tlv.get(thr, 0))
	var PK := perks(thr, lv)
	var TK := throw_k(thr)
	var n: int = int(D.get("n", 1)) + TK.n + PK.n
	var dmg: float = C.dmg_base * float(D.dmg) * TK.dmg * float(POUCH.get("dmg", 2.5))
	var kind: String = FPV_THROW.get(thr, "fan")
	var fp: bool = C.arms.aimK > 0.5 and C.arms.vm != null and C.arms.vm.visible
	Bus.emit("captainThrow", thr, n)
	if D.get("role", "") == "guard":
		for i in n:
			guards.append({ t = 0.0, life = float(D.life) * (1.0 + 0.02 * lv) * float(PK.get("lifeK", 1.0)), a = float(i) / n * TAU, r = float(D.orbitR) * PK.splash, dmg = dmg, D = D, hitT = {}, x = C.x, y = C.y, z = C.z })
		anim = { t0 = C.sim_t, kind = kind, id = thr, n = 1, dur = 0.56, fp = fp }
		C.snd("capFuma", { possessed = true }); C.combat_t = C.sim_t
		return
	var R0: float = float(D.get("range", 30)) * TK.range * float(PK.get("rangeK", 1.0))
	var role: String = D.get("role", "")
	var near: Array = near_all(R0, n) if role == "seek" else (toughest(R0, n) if role == "pin" else near_front(R0, n))
	C.yaw = atan2(near[0].x - C.x, near[0].z - C.z) if near.size() else C.cam_yaw
	anim = { t0 = C.sim_t, kind = kind, id = thr, n = n, dur = 0.56, fp = fp }
	var shell: bool = D.get("shell", false)
	var m: Vector3 = Vector3(C.x, C.y + 1.4, C.z)
	var aim_at := func(e) -> Dictionary:
		if e != null:
			var ey: float = C.ground_y(e.x, e.z) if shell else float(e.y) + float(C.ev(C.ev(e, "def"), "center", 0.6)) * float(C.ev(e, "scale", 1.0))
			return { x = float(e.x), y = ey, z = float(e.z), e = e }
		var d := minf(float(D.get("range", 30)), 18.0)
		var x: float = C.x + sin(C.yaw) * d; var z: float = C.z + cos(C.yaw) * d
		return { x = x, y = C.ground_y(x, z) if shell else m.y, z = z, e = null }
	var aim: Dictionary = aim_at.call(near[0] if near.size() else null)
	var st := {}
	if PK.has("bleed"): st.bleed = [dmg * PK.bleed[0], PK.bleed[1], PK.bleed[2]]
	if PK.has("venom"): st.rot = [dmg * PK.venom[0], PK.venom[1], PK.venom[2]]
	if PK.has("zap"): st.zap = [PK.zap[0], dmg * PK.zap[1], PK.zap[2]]
	if PK.has("burn"): st.burn = [dmg * PK.burn[0], PK.burn[1]]
	if D.has("bleed") and not st.has("bleed"): st.bleed = [dmg * D.bleed[0], D.bleed[1], D.bleed[2]]
	if D.get("burn", false): st.burn = [dmg * 0.25, 3]
	var stun_t = PK.get("stun", D.get("stun", null))
	if stun_t != null: st.stun = [1, stun_t]
	if D.has("pin"): st.stun = [1, float(D.pin) * (1.0 + 0.03 * mini(lv, THROW_MAX)) * float(PK.get("pinK", 1.0))]
	var yaw0 := atan2(aim.x - m.x, aim.z - m.z)
	var dist := Vector2(aim.x - m.x, aim.z - m.z).length()
	var fan: float = float(D.get("fan", 0.12))
	var blast: float = float(POUCH.get("blast", 1.25))
	var shot_id := thr
	for i in n:
		var a := yaw0 + (i - (n - 1) / 2.0) * fan
		var pt = null
		var ey: float = aim.y
		var tgt = aim.e
		if i < near.size():
			pt = aim if i == 0 else aim_at.call(near[i]); ey = pt.y; tgt = pt.e
		elif near.size():
			var k := i - near.size() + 1
			a = yaw0 + (1.0 if k % 2 else -1.0) * ceili(k / 2.0) * fan
		var fx: float = pt.x if pt != null else m.x + sin(a) * dist
		var fz: float = pt.z if pt != null else m.z + cos(a) * dist
		var shot := { kind = D.kind, look = D.get("look", ""), scl = D.get("scl", 1.0), grav = 0.0 if shell else (float(DROP.get("ring", 6)) if role == "return" else float(DROP.get("g", 18))),
			land = null if shell else "stick", tx = fx, ty = ey, tz = fz, speed = D.get("speed", 40), pierce = D.get("pierce", 1), homing = D.get("homing", 0),
			target = tgt if D.get("homing", 0) else null, spin_v = float(D.get("spin", 0)), dmg = dmg, dtype = D.get("dtype", "pierce"), src = C.src, range = float(D.get("range", 30)) * TK.range,
			shell = shell, arc = D.get("arc", 0), radius = D.get("radius", 0.25 * float(D.scl) if D.has("scl") else 0.3), manual = true, st = st.duplicate(),
			splash = float(D.splash) * (1.0 + 0.03 * mini(lv, THROW_MAX)) * PK.splash * TK.splash * blast if D.has("splash") else 0.0,
			trail = "fire" if D.kind == "bomb" else ("zap" if D.kind == "orb" or PK.has("zap") else null) }
		if D.has("field"): shot.fx = { fireField = { r = float(D.field.r) * PK.splash * TK.splash * blast, dur = float(D.field.dur) * float(PK.get("fieldDur", 1.0)), dps = dmg * float(D.field.dps) * float(PK.get("fieldK", 1.0)) } }
		if PK.has("blast"): shot.end_blast = { r = PK.blast, frac = 0.9 }
		if D.has("chain"):
			var ch: Dictionary = D.chain.duplicate(); ch.r = float(ch.r) * blast
			shot.onBurst = func(bx, by, bz): pot_chain(bx, by, bz, dmg * float(D.chain.frac), ch, PK)
		var first := i == 0
		_later.append([C.sim_t + rel_t(kind, i, n), func():
			var h := hand_pos(fp)
			shot.x = h.x; shot.y = h.y; shot.z = h.z
			_fire(shot)
			if role == "return":   # the ring flies back to his hand, cutting the line again
				var fl := maxf(0.2, Vector2(fx - h.x, fz - h.z).length() / float(D.speed))
				_later.append([C.sim_t + fl, func():
					var back := shot.duplicate(); back.x = fx; back.y = ey; back.z = fz; back.tx = C.x; back.ty = C.y + 1.2; back.tz = C.z
					back.speed = float(D.speed) * 1.1; back.pierce = 99; back.spin_v = -float(D.get("spin", 0)); back.range = Vector2(fx - C.x, fz - C.z).length() + 1.0; back.grav = 0.0
					_fire(back)])
			if first or kind == "flick" or (kind == "fan" and i % 2 == 0): C.snd(CapSnd.THROW.get(shot_id, "capStar"), { possessed = true })
			if first: C.view_kick(-0.4, 0.2, 0.2, 0.8)])
	C.combat_t = C.sim_t

func _fire(shot: Dictionary) -> void:
	var K: Node = C._n("Combat")
	if K and K.has_method("fire"): K.fire(shot)
	else: Bus.emit("captainShot", shot)

## where a thrown thing leaves from: the right hand in first person, the left on foot
func hand_pos(fp: bool) -> Vector3:
	if fp and C.arms.vm and C.arms.vm.visible: return C.arms.vm.right_hand_world()
	if C.rig and C.rig.g.visible: return C.rig.hand_pos("L")   # (already in the world: g.transform is in it. to_world() on top threw everything from 3x as far out)
	return Vector3(C.x, C.y + 1.4, C.z)

func pot_chain(x: float, y: float, z: float, dmg: float, ch: Dictionary, PK: Dictionary) -> void:
	var L := []
	C.for_foes(x, z, float(ch.r) * float(PK.get("splash", 1.0)), func(e):
		if C.ev(e, "alive", true): L.append(e))
	L.sort_custom(func(a, b): return Vector2(a.x - x, a.z - z).length() < Vector2(b.x - x, b.z - z).length())
	var p := Vector3(x, y + 0.6, z)
	for e in L.slice(0, int(ch.n) + int(PK.get("chainN", 0))):
		var ey: float = float(e.y) + float(C.ev(C.ev(e, "def"), "center", 0.6)) * float(C.ev(e, "scale", 1.0))
		C.fx("beam", [p.x, p.y, p.z, e.x, ey, e.z, 0.12, [1.4, 2.6, 4.4], 0.24, 0.0, 0.0, 1.0])
		C.fx("ring_train", [p.x, p.y, p.z, e.x, ey, e.z, 0.3, [1.2, 2.2, 3.8], 0.24])
		C.fx("glow", [e.x, ey, e.z, 2.2, [1.4, 2.4, 4], 0.25])
		C._damage(e, dmg, { dtype = "magic" })
		var K: Node = C._n("Combat")
		if K and K.has_method("stun"): K.stun(e, PK.get("stun", ch.stun))
		p = Vector3(e.x, ey, e.z)
	if L.size(): C.snd("zap", { x = x, z = z, possessed = true })

# ================================================================= per frame
func update(dt: float) -> void:
	if dt <= 0.0: return
	if throw_t > 0.0: throw_t -= dt
	if thr_buf > 0.0:
		if C.sim_t - thr_buf > 0.35: thr_buf = 0.0
		elif throw_t <= 0.0: throw_it()
	for j in range(_later.size() - 1, -1, -1):
		if C.sim_t >= _later[j][0]:
			var f: Callable = _later[j][1]
			_later.remove_at(j)
			f.call()
	_guard_update(dt)

func _guard_update(dt: float) -> void:
	for j in range(guards.size() - 1, -1, -1):
		var g: Dictionary = guards[j]
		g.t += dt
		if g.t >= g.life or C.mode == "down":
			C.fx("sparks", [g.x, g.y, g.z, 10, 6.0, [2.6, 2.8, 3.2], 0.4, 0.08])
			guards.remove_at(j); continue
		var r: float = g.r * smoothstep(0.0, 0.35, g.t)
		g.a += dt * 4.2
		g.x = C.x + cos(g.a) * r; g.z = C.z + sin(g.a) * r; g.y = C.y + 1.0 + sin(g.t * 3.0) * 0.15
		var D: Dictionary = g.D
		var hr := 0.25 * float(D.scl) + 0.4
		C.for_foes(g.x, g.z, hr + 2.0, func(e):
			if not C.ev(e, "alive", true) or C.ev(e, "untargetable", false): return
			var rr: float = hr + float(C.ev(C.ev(e, "def"), "rad", 1.0)) * float(C.ev(e, "scale", 1.0)) * 0.7
			if Vector2(e.x - g.x, e.z - g.z).length_squared() > rr * rr: return
			if C.sim_t - float(g.hitT.get(e, -9.0)) < float(D.every): return
			g.hitT[e] = C.sim_t
			C._damage(e, g.dmg, { shred = 1.3, dtype = "pierce" })
			if not C.ev(e, "boss", false):
				var d := Vector2(e.x - C.x, e.z - C.z)
				var u := d / maxf(d.length(), 1.0)
				var K: Node = C._n("Combat")
				if K and K.has_method("knock"): K.knock(e, D.knock)
				e.x += u.x * 0.4; e.z += u.y * 0.4
			C.fx("dir_sparks", [g.x, g.y, g.z, e.x - g.x, 0.2, e.z - g.z, 6, 6.0, [2.8, 2.8, 3.2], 0.25, 0.07]))
		C.fxa("rib", [[C.x + cos(g.a - 0.5) * r, g.y, C.z + sin(g.a - 0.5) * r, C.x + cos(g.a - 0.25) * r, g.y, C.z + sin(g.a - 0.25) * r, g.x, g.y, g.z], 0.18, [1.6, 1.7, 2.0], maxf(0.035, dt * 1.6), 2, 0.0])
	Bus.emit("captainGuards", guards)

## third person: the free (left) hand throws, the chest winds up and unwinds into it
func throw_pose(P: CapPose) -> void:
	if anim == null:
		if held: held.visible = false
		return
	var tt: float = C.sim_t - anim.t0
	if tt < 0.0 or tt > anim.dur:
		anim = null
		if held: held.visible = false
		return
	if anim.fp: return
	var K: Array = KEYS.get(anim.kind, KEYS.fan)
	var i := 0
	while i < K.size() - 2 and tt > float(K[i + 1][0]): i += 1
	var a: Array = K[i]; var b: Array = K[i + 1]
	var f := CapMoves.e_io(clampf((tt - float(a[0])) / maxf(1e-3, float(b[0]) - float(a[0])), 0.0, 1.0))
	var w := smoothstep(0.0, 0.045, tt) * (1.0 - smoothstep(anim.dur - 0.2, anim.dur, tt))
	if w > 0.05: P.L = 0.0
	var hp := Vector3(lerpf(a[1][0], b[1][0], f), lerpf(a[1][1], b[1][1], f), lerpf(a[1][2], b[1][2], f))
	P.free = P.free.lerp(hp, w)
	P.spYaw += lerpf(a[2], b[2], f) * w; P.spPitch += lerpf(a[3], b[3], f) * w; P.headPitch -= lerpf(a[3], b[3], f) * 0.5 * w
	_held(anim.id)
	if held:
		var r0: Array = REL.get(anim.kind, REL.fan)
		held.visible = tt < (r0[1] if anim.n > 1 or anim.kind == "flick" else r0[0])

func _held(id: String) -> void:
	if C.rig == null: return
	if held and is_instance_valid(held) and _held_id == id and held.get_parent() == C.rig.skel: return
	if held and is_instance_valid(held): held.queue_free()
	var att := BoneAttachment3D.new()
	att.bone_name = "armL.hand"
	C.rig.skel.add_child(att)
	var path := KsU.mpath("res://assets/models/fpv/thr_%s.glb" % id)
	if ResourceLoader.exists(path):
		var m: Node3D = (load(path) as PackedScene).instantiate()
		var H: Array = HELD.get(id, HELD.shuriken)
		m.transform = Transform3D(Basis.from_euler(Vector3(H[2], 0, 0)).scaled(Vector3.ONE * H[0]), H[1])
		att.add_child(m)
	held = att; _held_id = id
