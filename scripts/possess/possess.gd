extends Node
## Autoload `Possess`: V6.2 section 22 POSSESSION (Kamigakari 神懸かり). The captain inside a tower aims it himself (mouse look,
## LMB fire, RMB zoom / iron sights / scope), the tower is supercharged (x1.6 damage, x1.3 rate, +15% range, kills count double),
## hits fill the resonance bar and at 100 Space fires its OVERCHARGE (the tier-2 form decides the kind: meteor rain, lightning
## cutter, night parade, triple volley, province-breaker barrage, arrow storm...). Linked towers join the volley.
## Camera: while active this drives the viewport's Camera3D (over the shoulder of the tower's head); the camera rig should leave
## it alone while Possess.active != null. HUD: the HUD thread reads res, streak, od_t, zoom, aim_target, far and listens to Bus
## events possessEnter / possessExit / possessHit / possessKill / overdrive.
## Barracks (branch A, the automaton) and the captain on foot belong to the Captain thread; enter() hands those over via Bus.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Tower := preload("res://scripts/towers/tower.gd")

const OD_KIND := {"mahou": "storm", "kyuba": "arrows", "yari": "charge", "bushi": "senjin", "kobo": "overclock", "kaen": "meteor", "raiden": "storm", "shiki": "parade", "tane": "volley", "ozutsu": "barrage", "oyumi": "arrows", "heisha": "charge", "onmyo": "parade", "yagura": "arrows"}
const OD_NAME := {"charge": ["掛かれ", "Kakare! Spirit Charge"], "senjin": ["千刃", "Senjin, Thousand Blades"], "overclock": ["過動", "Kodo, Overclock"], "meteor": ["火雨", "Kagutsuchi's Rain"],
	"storm": ["雷切", "Raikiri, Lightning Cutter"], "parade": ["百鬼", "Hyakki Yako, Night Parade"], "volley": ["三段", "Sandan-uchi, Triple Volley"], "barrage": ["国崩", "Province-Breaker Barrage"], "arrows": ["神風", "Kamikaze, Arrow Storm"]}
const CAM_UP := 1.56
const NO_AIM_HELP := true   # batch 51 (Noah): guns you fire yourself never pick, lead or chase a foe

var active: Tower = null
var state := "idle"; var remote := false
var yaw := 0.0; var pitch := 0.0
var aim_point: Variant = null; var aim_target: Variant = null; var weak := false; var far := false
var beam_hits: Array = []; var beam_lmb := false; var wisp_target: Variant = null; var wisp_pt: Variant = null
var aura_t := 0.0; var shell_rel := 1.0; var shell_smoke_t := 0.0
var links: Array = []; var fade := 0.0
var res := 0.0; var od_t := 0.0; var od_kind := ""; var od_data := {}
var locks: Array = []; var lock_t := 0.0; var zoom := 0.0; var heat := 0.0; var alt_cd := 0.0; var pending_salvo := false; var salvo_hold_t := 0.0
var shots := 0   # trigger pulls that left the tower since he climbed in (tests count them)
var streak := 0; var last_kill_t := -9.0; var streak_mul := 1.0; var bolt_cd := 0.0
var elapsed := 0.0; var recoil_kick := 0.0; var bob := 0.0; var _last_hit := 0.0
var fov := 75.0   # SAVE.settings.fov, read each frame
var auto_tick := true
## test / bot input: when set, these replace the mouse + keys ({lmb, rmb, dx, dy})
var fake_input: Variant = null
var _mdx := 0.0; var _mdy := 0.0
var _keys := {KEY_Q: false, KEY_F: false, KEY_E: false, KEY_H: false, KEY_G: false, KEY_SPACE: false, KEY_0: false,
	KEY_1: false, KEY_2: false, KEY_3: false, KEY_4: false, KEY_5: false, KEY_6: false, KEY_7: false, KEY_8: false, KEY_9: false}
var _last_pt: Variant = null
var _rig := {}

func _process(delta: float) -> void:
	if auto_tick: update(delta, delta)
	_look(delta)

## the screen's spirit edge and overdrive tint (V6.2 R.uni.uPossess / uOver), easing in and out
func _look(dt: float) -> void:
	var F: Variant = KsU.node("FX")
	var L: Variant = F.get("look") if F else null
	if L == null: return
	L.possess = KsU.damp(L.possess, 1.0 if active != null and state == "on" else 0.0, 6, dt)
	L.over = KsU.damp(L.over, 1.0 if active != null and od_t > 0 else 0.0, 5, dt)

## the tower's glow colour (lin(model.palette.glow)) times k
static func _g(t: Tower, k: float) -> Array: return t.glow_col(k)

const TAP_KEEP := 300   # ms: a click that comes a moment before the gun is loaded fires as soon as it is
var tap_t := -9999
var _held := false      # the trigger was down last frame
func _input(ev: InputEvent) -> void:
	if active and ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mdx += ev.relative.x; _mdy += ev.relative.y
	elif active and ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: tap_t = Time.get_ticks_msec()
	elif scoped() and zoom > 0.5 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var n := KsScope.notches(ev)
		if n != 0.0: KsScope.turn("tower", n, SNIPE_FOV, KsScope.TOWER)

const SNIPE_FOV := 22.0
var snipe_fov := SNIPE_FOV   # what the sniper tower's scope shows now (the wheel turns it)
func scoped() -> bool: return active != null and active.st.get("kind") == "snipe"

func is_on() -> bool: return active != null

func _hit(code: Key) -> bool:   # a key's press edge
	var down := Input.is_physical_key_pressed(code)
	var was: bool = _keys.get(code, false); _keys[code] = down
	return down and not was

# ---------------- enter / exit ----------------
## enter a tower: the captain must be there in person (the Captain thread checks leap range), unless opts.remote
func enter(t: Tower, opts := {}) -> void:
	if t == null or not t.form or t.model.is_empty(): return
	var rem: bool = opts.get("remote", false)
	if active == t and remote == rem: return
	if t.broken: KsU.sfx("deny"); return
	if KsNet.co and KsNet.co.taken(t): KsU.sfx("deny"); KsU.call_sys("Hud", &"tell", ["Your ally is in there"]); return
	if t.branch == "A" and not rem and t.auto_dead: KsU.sfx("deny"); KsU.call_sys("Hud", &"tell", ["The automaton is wrecked · back next wave"]); return
	var cam := get_viewport().get_camera_3d()
	if active: exit("hop")
	_glide()
	active = t; remote = rem; t.remote = rem
	for k in _keys: _keys[k] = Input.is_physical_key_pressed(k)   # the key that brought him in doesn't count as a press here
	state = "on"; tap_t = -9999; _held = false; shots = 0
	t.set_possessed(true)
	links = []; res = t.res; od_t = 0; locks = []; zoom = 0; heat = 0; alt_cd = 0; streak = 0; streak_mul = 1; bolt_cd = 0; pending_salvo = false
	od_kind = overdrive_kind(t)
	# keep looking the way you were looking: hopping in never spins the view round
	if cam and opts.get("preserve_view", true):
		var f := -cam.global_transform.basis.z
		yaw = atan2(f.x, f.z); pitch = clampf(asin(clampf(f.y, -1, 1)), -0.5, 0.25)
	else: yaw = t.yaw; pitch = -0.12
	if t.branch == "A" and not rem:
		var C := KsU.node("Captain")
		var was := Vector3(KsU.f(C, &"x"), KsU.f(C, &"y"), KsU.f(C, &"z")) if C else Vector3(t.x, t.y, t.z)
		Bus.emit("possessCommand", t)   # the Captain thread takes the automaton (V6.2: Captain.cmd / setPilot)
		# a trail of spirit light from where the captain stood to the automaton, a ring and a puff of steam there
		var cp := Vector3(KsU.f(C, &"x", t.x), KsU.f(C, &"y", t.y), KsU.f(C, &"z", t.z)) if C else was
		var g := _g(t, 1); var col := [0.6 + g[0], 1.4 + g[1], 2.6 + g[2]]; var hy := cp.y + 3.4; var dd := KsU.hyp(was.x - cp.x, was.z - cp.z)
		var Fx: Variant = KsU.node("FX")
		if dd > 1 and Fx:
			var n := mini(26, 6 + roundi(dd * 1.2))
			for i in n:
				var k := float(i) / (n - 1)
				Fx.add.add(lerpf(was.x, cp.x, k), was.y + 1.4 + (hy - was.y - 1.4) * k + sin(k * PI) * 1.2, lerpf(was.z, cp.z, k), (randf() - 0.5) * 0.6, 0.6 + randf() * 0.6, (randf() - 0.5) * 0.6, 0.45 + k * 0.25, 0.28, 0.05, col, 1, null, 0, 0.6)
		KsU.fx(&"ring", [cp.x, cp.y + 0.2, cp.z, 3.2, col, 0.45]); KsU.fx(&"glow", [cp.x, hy, cp.z, 2.6, col, 0.3]); KsU.fx(&"steam", [cp.x, cp.y + 4.2, cp.z, 2])
	else:
		# spirit motes stream in from all round to the tower, a ring at its foot, steam off its head
		var g := _g(t, 1); var Fx: Variant = KsU.node("FX")
		if Fx:
			for i in 30:
				var a := randf() * TAU; var r := 6 + randf() * 10; var yy := t.y + randf() * 10
				Fx.add.add(t.x + cos(a) * r, yy, t.z + sin(a) * r, -cos(a) * r * 1.4, (t.y + 6 - yy) * 1.2, -sin(a) * r * 1.4, 0.7, 0.35, 0.05, [0.5 + g[0], 1.6 + g[1], 3 + g[2]], 1, null, 0, 0.6)
		KsU.fx(&"ring", [t.x, t.y + 0.3, t.z, 7, [1, 2.4, 3.6], 0.7]); KsU.fx(&"steam", [t.x, t.y + t._top(), t.z, 4])
	if not Engine.is_editor_hint() and DisplayServer.get_name() != "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	KsU.sfx("possessIn", {"possessed": true, "soft": rem})
	KsU.call_sys("Music", &"set_possess", [true])
	Bus.emit("possessEnter", t, rem)

func _glide() -> void:
	var C := KsU.node("Captain")
	if C and C.has_method(&"glide"): C.glide(0.28)

## mode: 'foot' (the captain hops down and keeps control), 'hop' (on to another tower or the castle: mouse and music stay as they
## are), 'map' / true (just out; whoever called sees to the view)
func exit(mode: Variant = "map") -> void:
	var t := active
	if t == null: return
	detach(t)
	active = null; remote = false; t.remote = false; state = "idle"
	KsU.call_sys("Music", &"set_overdrive", [false])
	if mode is String and mode == "hop":
		Bus.emit("possessExit", t, mode); return
	KsU.call_sys("Music", &"set_possess", [false])
	var C := KsU.node("Captain")
	if mode is String and mode == "foot" and C and C.has_method(&"leave_tower"):   # he looks on the way he was looking (at the head of a squad: his own view)
		C.leave_tower(true, false, [C.cam_yaw, C.cam_pitch] if t.branch == "A" else [yaw, pitch])
	else: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	KsU.sfx("possessOut")
	Bus.emit("possessExit", t, mode)

func detach(t: Tower) -> void:
	if od_t > 0: od_t = 0; KsU.call_sys("Music", &"set_overdrive", [false])
	streak = 0; streak_mul = 1
	t.res = res; t.manual_fire = false
	t.set_possessed(false); t.over_t = 0
	beam_hits = []; wisp_target = null; aim_point = null; aim_target = null
	for l in links: l.volley_t = 0
	links = []
	_set_fade(t, 0)

static func form_path(id: String) -> Array:
	var T: Dictionary = KsData.table("towers"); var p: Array = []; var t: Variant = T.get(id)
	while t != null: p.push_front(t.id); t = T.get(t.get("parent", ""), null) if t.get("parent") else null
	return p

func overdrive_kind(t: Tower) -> String:
	var T: Dictionary = KsData.table("towers"); var fp := form_path(t.form)
	for id in fp: if int(T[id].tier) == 2 and OD_KIND.has(id): return OD_KIND[id]
	return OD_KIND.get(fp[0], "volley")

## the turret camera rig: sized to the tower's head so every form is framed the same way
func rig(t: Tower) -> Dictionary:
	if _rig.get("model") == t.model.root: return _rig
	var aabb := AABB(); var first := true
	for mi in (t.model.headG as Node3D).find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.global_transform * mi.get_aabb()
		aabb = b if first else aabb.merge(b); first = false
	if first: aabb.position = Vector3(t.x, t.y + 4, t.z)
	var r := clampf(maxf(aabb.size.x, aabb.size.z) * 0.5, 0.8, 4)
	_rig = {"model": t.model.root, "r": r, "D": 3.2 + r * 1.6, "H": 1.0 + r * 0.55, "S": 0.8 + r * 0.9, "cy": clampf(aabb.position.y + aabb.size.y * 0.5, t.y + 2, t.y + 30)}
	return _rig

## behind and above the head, looking along the aim; the sniper's scope slides forward onto the muzzle
func cam_pose(t: Tower) -> Vector3:
	var rg := rig(t); var zz := zoom
	var cp := cos(pitch); var fx := sin(yaw) * cp; var fy := sin(pitch); var fz := cos(yaw) * cp
	var D := lerpf(rg.D, rg.D * 0.5, zz); var H := lerpf(rg.H, rg.H * 0.65, zz); var S := lerpf(rg.S, rg.S * 0.6, zz)
	var rx := -cos(yaw); var rz := sin(yaw)   # over the right shoulder, so the tower never hides the crosshair
	var out := Vector3(t.x - fx * D + rx * S, rg.cy + H - fy * D * 0.5, t.z - fz * D + rz * S)
	if t.st.get("kind") == "snipe" and zz > 0.01:
		var k := zz * zz * (3 - 2 * zz)
		out = out.lerp(Vector3(t.muzzle_x + fx * 0.9, t.muzzle_y + 0.12, t.muzzle_z + fz * 0.9), k)
	out.y = maxf(out.y, KsU.ground_y(out.x, out.z) + 1.0)
	return out

## a blow of his automaton landed: the mark on the crosshair
func hit_marker() -> void: Bus.emit("possessHit", false)

func on_hit(dmg: float, e: Variant, dot: bool) -> void:
	var t := active
	if t == null: return
	if e != null and Game.dares and Game.dares.id == "great": Game.dares.hurt(e, dmg)
	if remote:
		if not dot and elapsed - _last_hit > 0.06: _last_hit = elapsed; Bus.emit("possessHit", false)
		return
	var rk := (1.0 + _pow("odRate") / 100.0) * (1.0 + 0.15 * _castle_n(&"work", "bell"))   # the banner, the Resonance Bell
	if dot or elapsed - _last_hit < 0.06: res = minf(100, res + t.res_per_hit * 0.05 * rk); return
	_last_hit = elapsed
	res = minf(100, res + t.res_per_hit * (1.25 if KsU.call_sys("Meta", &"has", ["tengu"]) else 1.0) * rk)
	KsU.sfx("weakHit" if weak else "hitTick", {"possessed": true})
	Bus.emit("possessHit", weak)

func on_kill(e: Variant) -> void:
	streak = streak + 1 if elapsed - last_kill_t < 2.2 else 1
	last_kill_t = elapsed
	streak_mul = 1 + minf(0.5, maxf(0, streak - 1) * 0.025)
	res = minf(100, res + 1.2 + (3.0 if KsU.rad(e) > 1.4 else 0.0) + minf(3, streak * 0.1))
	KsU.sfx("killConfirm", {"possessed": true, "size": KsU.size(e)})
	Bus.emit("possessKill", streak, e)

# ---------------- per frame ----------------
func update(real_dt: float, dt: float) -> void:
	var t := active
	if t == null: return
	if not t.form or t.model.is_empty(): exit(true); return
	elapsed += real_dt
	var fi: Variant = fake_input
	var mdx: float = fi.get("dx", 0.0) if fi is Dictionary else _mdx; var mdy: float = fi.get("dy", 0.0) if fi is Dictionary else _mdy
	_mdx = 0; _mdy = 0
	var Sv := KsU.node("Save"); var So: Dictionary = Sv.settings() if Sv and Sv.has_method(&"settings") else {}
	fov = float(So.get("fov", 75.0))
	var s := 0.0022 * float(So.get("sens", 1.0)) * ((0.45 * snipe_fov / SNIPE_FOV if scoped() else 0.45) if zoom > 0.5 else 1.0)
	yaw -= mdx * s; pitch -= mdy * s * (-1.0 if So.get("invertY") else 1.0)
	pitch = clampf(pitch, -1.25, CAM_UP)
	if fi == null:
		if _hit(KEY_Q): exit("map" if remote else "foot"); return
		# E (or F): on to the tower under the crosshair, or into the castle; with neither there, out on foot. H: the castle; 1-0: that tower
		var f_ := _hit(KEY_F); var e_ := _hit(KEY_E)
		if (f_ or e_) and not (t.branch == "A" and not remote):   # leading a squad, F and E are the captain's own keys
			var tt := aim_tower()
			if tt != null:
				if hop_to(tt): return
				KsU.sfx("deny")
			elif aim_castle():
				if hop_castle(): return
				KsU.sfx("deny")
			else: exit("map" if remote else "foot"); return
		if _hit(KEY_H):
			if hop_castle(): return
			KsU.sfx("deny")
		for i in 10:
			if _hit(KEY_1 + i if i < 9 else KEY_0):
				var W := KsU.node("World")
				var pl: Variant = W.plots[i] if W and W.get("plots") is Array and i < W.plots.size() else null
				var tw: Variant = pl.get("tower") if pl != null else null
				if tw != null and tw != t and KsU.g(tw, &"form"):
					if hop_to(tw): return
					KsU.sfx("deny")
		if _hit(KEY_G) and not t.enhance():
			KsU.sfx("deny"); KsU.call_sys("Hud", &"tell", ["Upgrade costs %d gold" % int(t.enhance_cost())])
		if _hit(KEY_SPACE) and not remote and res >= 100 and od_t <= 0: overdrive()
	if not remote: update_links(real_dt)
	if od_t > 0:
		od_t -= dt
		t.over_t = maxf(t.over_t, 0.1)
		update_overdrive(dt)
		if od_t <= 0: t.over_t = 0; KsU.call_sys("Music", &"set_overdrive", [false])
	res = minf(100, res + real_dt * 0.6)
	# the possessed tower smoulders with its spirit colour
	aura_t -= real_dt
	if aura_t <= 0 and real_dt > 0:
		aura_t = 0.03 if od_t > 0 else 0.07
		var g := _g(t, 1); var a := randf() * TAU; var rr := 0.6 + randf() * 1.6; var yy := t.y + t._top() * (0.3 + randf() * 0.8)
		KsU.fx(&"add", [t.x + cos(a) * rr, yy, t.z + sin(a) * rr, cos(a) * 0.3, 1.6 + randf() * 1.4, sin(a) * 0.3, 0.9, 0.16, 0.03, [0.4 + g[0] * 2.5, 0.4 + g[1] * 2.5, 0.4 + g[2] * 2.5], 0.85])
	if t.branch == "A" and not remote: return   # a barracks: the captain leads its squad on foot (Units.command); no turret view
	update_turret(real_dt, dt)

# ---------------- hopping between towers (V6.2 aimTower / hopTo / hopCastle) ----------------
## the tower under (or near) the crosshair: anywhere from its foot to its top counts
func aim_tower() -> Tower:
	var cam := get_viewport().get_camera_3d(); var T := KsU.node("Towers")
	if cam == null or T == null: return null
	var o := cam.global_position; var d := -cam.global_basis.z
	var best: Tower = null; var bs := 0.16   # generous: a hop should not need a careful aim; the one nearest the crosshair wins
	for t2 in T.list:
		if not t2.form or t2 == active: continue
		var y := clampf(o.y + d.y * KsU.hyp(t2.x - o.x, t2.z - o.z) / maxf(0.05, KsU.hyp(d.x, d.z)), t2.y + 1.5, t2.y + maxf(3.0, t2._top()))
		var c := Vector3(t2.x, y, t2.z) - o; var tt := c.dot(d)
		if tt < 2 or tt > 140: continue
		var off := (c - d * tt).length() / tt
		if off < bs: bs = off; best = t2
	return best

func aim_castle() -> bool:
	var cam := get_viewport().get_camera_3d(); var Ca := KsU.node("Castle")
	if cam == null or Ca == null: return false
	var d := -cam.global_basis.z
	var c := Vector3(0, KsU.f(Ca, &"y") + 3, 0) - cam.global_position; var tt := c.dot(d)
	return tt >= 2 and (c - d * tt).length() < Ca.wall_r() + 2

## within a leap of the tower he is in; at the head of a squad he is on foot, so it must be right beside him
func in_leap(t2: Tower) -> bool:
	var C := KsU.node("Captain"); var squad: bool = active.branch == "A"
	var fx: float = KsU.f(C, &"x") if squad else active.x; var fz: float = KsU.f(C, &"z") if squad else active.z
	return KsU.hyp(t2.x - fx, t2.z - fz) <= (C.foot_reach() if squad else KsU.f(C, &"hop_range", 18.0))
func castle_in_leap() -> bool: return KsU.hyp(active.x, active.z) - KsU.node("Castle").wall_r() <= KsU.f(KsU.node("Captain"), &"hop_range", 18.0)

## seamless leap to a tower within reach of where the captain really is; false when it can't be done
func hop_to(t2: Tower) -> bool:
	var C := KsU.node("Captain")
	if t2 == null or not t2.form or t2 == active or t2.broken or remote or C == null: return false
	if not in_leap(t2):
		KsU.call_sys("Hud", &"tell", ["Walk up to the tower first" if active.branch == "A" else "Too far to leap · get out ([key]Q[/key]) and run"])
		return false
	if t2.branch == "A" and KsU.g(t2, &"auto_dead", false):
		KsU.call_sys("Hud", &"tell", ["The automaton is wrecked · back next wave"]); return false
	exit("hop")
	C.start_leap(t2, true)
	return true

func hop_castle(keep := false) -> bool:
	var t := active; var C := KsU.node("Captain"); var Ca := KsU.node("Castle")
	if t == null or remote or C == null or Ca == null or t.branch == "A": return false
	if not castle_in_leap(): return false
	if keep and not Ca.keep_ready(): return false
	return C.leap_castle(t, keep)

## ray from the camera: the foe under the crosshair (its body, no generous margin: batch 51) or the ground
func aim(max_d: float) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var o: Vector3; var d: Vector3
	if cam: o = cam.global_position; d = -cam.global_transform.basis.z
	else: o = cam_pose(active); d = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var S: Array = Combat.sight(o, d, 0.5, max_d, active.st.get("detect", false))
	var best: Variant = S[0]; var bt: float = S[1]; var wk := false
	var en := Combat.enemies()
	if best != null and en.has_method(&"key_world"):
		var k: Variant = en.key_world(best)
		if k is Vector3:
			var kv: Vector3 = k - o; var kt := kv.dot(d); var kr := maxf(0.3, KsU.rad(best) * 0.35)
			wk = kt > 0 and (kv - d * kt).length_squared() < kr * kr
	var pt: Vector3
	if best != null: pt = o + d * bt
	else:
		pt = o + d * max_d
		var w := KsU.node("World")
		if w and w.has_method(&"raycast_ground"):
			var g: Variant = w.raycast_ground(o, d, max_d)
			if g is Vector3: pt = g
		elif d.y < -0.001:   # flat-ground fallback
			var k := (KsU.ground_y(o.x, o.z) - o.y) / d.y
			if k > 0 and k < max_d: pt = o + d * k
	aim_point = pt; aim_target = best; weak = wk
	return pt

func lead_point(t: Tower, pt: Variant) -> Variant:
	var e: Variant = aim_target; var st := t.st
	if NO_AIM_HELP or pt == null or not KsU.alive(e) or st.get("homing") or not (st.get("kind") in ["bolt", "pellets"]): return pt
	var o := Combat.lead(e, t.muzzle_x, t.muzzle_y, t.muzzle_z, float(st.get("speed", 40)))
	return Vector3(o.x, pt.y + (o.y - (e.y + KsU.center(e))), o.z)

func _pt(pt: Vector3) -> Dictionary: return {"x": pt.x, "y": pt.y, "z": pt.z, "weak": aim_target if weak else null}

func update_turret(real_dt: float, dt: float) -> void:
	var t := active; var m := t.model; var st := t.st
	var heavy := 9.0 if st.get("kind") == "shell" or st.get("proj") == "spear" else 22.0
	var o: Dictionary = m.out
	var bp: Variant = lead_point(t, _last_pt) if t.bore() and _last_pt != null else null
	if bp != null:
		var S := t.aim_sol(null, bp, false, t.fire_mi())
		t.yaw = KsU.ang_lerp(t.yaw, S.yaw, minf(1, real_dt * heavy))
		t.pitch = KsU.damp(t.pitch, clampf(S.pitch, float(o.get("pitchMin", -0.6)), float(o.get("pitchMax", 1.1))), heavy, real_dt)
	else:
		t.yaw = KsU.ang_lerp(t.yaw, yaw, minf(1, real_dt * heavy))
		t.pitch = clampf(-pitch * (0.6 if o.get("float") else 1.0), -0.9, 0.7)
	t.update_matrices()
	# camera
	var kick := recoil_kick * (lerpf(1, 0.1, zoom) if st.get("kind") == "snipe" else lerpf(1, 0.45, zoom) if gun_sight(t) else 1.0)
	recoil_kick = KsU.damp(recoil_kick, 0, 16 if st.get("kind") == "snipe" else 12, real_dt)
	var eye := cam_pose(t)
	eye.x -= sin(yaw) * kick * 0.35; eye.z -= cos(yaw) * kick * 0.35
	bob += real_dt * 2; eye.y += sin(bob) * 0.03
	var cam := get_viewport().get_camera_3d()
	if cam:
		var lp := pitch + kick * 0.03
		cam.global_position = eye
		cam.look_at(eye + Vector3(sin(yaw) * cos(lp), sin(lp), cos(yaw) * cos(lp)) * 20, Vector3.UP)
		if scoped(): snipe_fov = KsScope.fov("tower", SNIPE_FOV, KsScope.TOWER, real_dt)
		var zf := snipe_fov if scoped() else fov / 2.3 if gun_sight(t) else fov / 1.6
		cam.fov = lerpf(fov, zf, zoom) + (6.0 if od_t > 0 else 0.0)
	var rng := t.range_() * 1.6 + 6
	var pt := aim(rng)
	_last_pt = pt
	far = st.get("kind") not in ["aura", "orbit", "units"] and (not preload("res://scripts/hud/range_ring.gd").in_reach(t, pt) or not t.can_aim_pt(lead_point(t, pt)))   # V6.2 RangeRing.inReach
	var fi: Variant = fake_input
	var lmb: bool = fi.get("lmb", false) if fi is Dictionary else Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var rmb: bool = fi.get("rmb", false) if fi is Dictionary else Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	alt_cd -= dt
	var alt_kinds := ["hook", "aura", "orbit"]
	zoom = KsU.damp(zoom, 1.0 if rmb and not (st.get("kind") in alt_kinds) else 0.0, 14, real_dt)
	var aiming: Variant = rmb and not (st.get("kind") in alt_kinds)
	fade = KsU.damp(fade, 1.0 if aiming else 0.0, 9 if aiming else 14, real_dt)
	_set_fade(t, 0.0 if fade < 0.02 else minf(1, fade * 1.25))
	if not lmb and Time.get_ticks_msec() - tap_t < TAP_KEEP and st.get("kind") in ["shell", "salvo", "zone", "sky", "chain", "ray", "snipe", "bolt", "pellets"] and not st.get("spin") and not st.get("streams"): lmb = true
	if Cam.view_off():   # the view is away at a tower's menu: nothing is fired, locked or let loose, and nothing is owed afterwards
		lmb = false; _held = false; tap_t = -9999; locks = []; pending_salvo = false
		if st.get("kind") in alt_kinds: rmb = false
	t.manual_fire = lmb
	var ready := t.cd <= 0
	# the part of a step the gun was ready early in is kept while the trigger is held, so it fires at its own rate at any game speed
	_late = clampf(t.cd, -0.12 * t.rate_mul(), 0.0) if _held and lmb else 0.0
	var was_held := _held
	_held = lmb
	var P := _pt(lead_point(t, pt))
	match st.get("kind", ""):
		"shell":
			if lmb and ready:
				var saved: float = st.dmg; st.dmg = saved * Tower.SHELL_HAND
				_fire_now(t, P)
				st.dmg = saved
				KsU.shake(0.6 if st.get("proj") == "bigshell" else 0.42)
				shell_rel = 0.0
			shell_sight(t, pt, float(st.get("splash", 3)), t.cd <= 0, real_dt)
		"salvo":
			var max_l := int(st.get("multi", 6)) + 2
			if lmb:
				lock_t -= dt
				if lock_t <= 0 and locks.size() < max_l:
					lock_t = 0.1
					var cand: Variant = aim_target if aim_target != null else Enemies.find_his(pt.x, pt.z, 4, st.get("detect", false))
					if cand != null: locks.append(cand); KsU.sfx("lock", {"possessed": true, "n": locks.size()})
			locks = locks.filter(func(e): return KsU.alive(e))
			if not lmb and was_held and locks.size(): pending_salvo = true   # let go while it reloads: what is locked is fired on as soon as it can
			if lmb and ready: salvo_hold_t += dt
			var hold_fire := lmb and ready and (locks.size() >= mini(max_l, 2) or aim_target == null or salvo_hold_t > 0.25)
			if hold_fire or (pending_salvo and ready and not lmb):
				salvo_hold_t = 0; pending_salvo = false
				var n := maxi(int(st.get("multi", 6)), locks.size() * 2)
				for i in n:
					if locks.size(): t.salvo_q.append({"t": i * 0.05, "target": locks[i % locks.size()], "manual_pt": null})
					else: t.salvo_q.append({"t": i * 0.05, "target": null, "manual_pt": Vector3(pt.x + (randf() - 0.5) * 4, pt.y, pt.z + (randf() - 0.5) * 4)})
				t.cd = 1 / float(st.rate) + _late; locks = []; recoil_kick = 1; shots += 1; tap_t = -9999; KsU.sfx("salvo", {"possessed": true})
		"beam":
			beam_hits = []; beam_lmb = lmb   # batch 50: the hunter beams burn while you hold the trigger
			if lmb:
				var reach := t.range_() * 1.3 + 2
				var prim: Variant = aim_target if KsU.alive(aim_target) and KsU.hyp(aim_target.x - t.muzzle_x, aim_target.z - t.muzzle_z) < reach + 2 else null
				if prim == null: prim = Enemies.find_his(pt.x, pt.z, 3.2, st.get("detect", false))
				if prim != null: beam_hits.append(prim)
				else:
					var mz := Vector3(t.muzzle_x, t.muzzle_y, t.muzzle_z)
					var q: Vector3 = t.barrel_pt(mz.distance_to(pt)) if t.bore() else pt   # batch 44: down the bore
					t.beam_fx(0, mz, q, 0.26 * (1 + 0.22 * sin(elapsed * 31)), 0.5, real_dt)   # batch 41: the stream wears its rings too
					if randf() < real_dt * 20: KsU.fx(&"fire", [pt.x, pt.y + 0.2, pt.z, 1, 0.5, 0.3])
					if absf(q.y - KsU.ground_y(q.x, q.z)) < 1.5: KsU.gnd(&"beam", [t, q.x, q.z, real_dt, [4, 1.9, 0.45], KsU.gpow(t), {"dps": float(st.dmg) * t.dmg_mul() * 0.3}])   # batch 47
		"orbit":
			wisp_target = (aim_target if aim_target != null else Enemies.find_his(pt.x, pt.z, 4, true)) if lmb else null
			wisp_pt = Vector3(pt.x, KsU.ground_y(pt.x, pt.z), pt.z) if lmb and wisp_target == null else null   # batch 47
			if rmb and alt_cd <= 0:
				alt_cd = 0.5
				for w in t.orbit: if w.state == "go": w.state = "back"
		"aura":
			# batch 47: held, bolts of void (the Black Sun: pairs of dark flares) at the reticle; right click opens the rift there, or hurls the sun
			bolt_cd -= dt
			var sun: bool = t.fx.get("blackSun") != null
			if lmb and bolt_cd <= 0:
				bolt_cd = maxf(bolt_cd, -dt) + (0.26 if sun else 0.34) / maxf(0.5, float(st.get("rate", 1)) * t.rate_mul() / t.rate_scale)
				var e: Variant = aim_target if KsU.alive(aim_target) else null
				t.void_bolt(e, null if e != null else pt, float(st.dmg) * t.dmg_mul() * (0.75 if sun else 1.1) * (2.0 if weak else 1.0)); KsU.sfx("voidcast", {"possessed": true}); recoil_kick = 0.5
			if rmb and alt_cd <= 0:
				alt_cd = 4.5 if sun else 6.0
				if sun: t.sun_fall(pt.x, pt.z, 1.1); KsU.shake(0.2)
				else: t.collapse(pt.x, pt.z, 4.5, float(st.dmg) * t.dmg_mul() * 8, true)
		"hook":
			var he: Variant = aim_target if aim_target != null else Enemies.find_his(pt.x, pt.z, 3.5, st.get("detect", false))
			# batch 19: LMB flings the chain at the foe under the reticle (batch 47: with nobody there it lashes the ground); RMB = Chain Fury
			var cs: KsChainSaw = Towers.chain_saw
			if lmb and (cs.launch(t, he) if he != null else cs.lash(t, Vector3(pt.x, pt.y, pt.z))): recoil_kick = 1; KsU.sfx("hook", {"possessed": true})
			if rmb and alt_cd <= 0: alt_cd = 5; t.chain_fury = Combat.sim_t + 2.5; KsU.sfx("hook", {"possessed": true})
		"zone", "sky", "chain", "ray", "cone", "snipe":
			if lmb and ready:
				if st.kind == "chain" and aim_target == null: aim_target = Enemies.find_his(pt.x, pt.z, 4, true)
				if st.kind == "chain" and aim_target == null: t.cd = 1 / float(st.get("rate", 1)); recoil_kick = 1; t.chain_ground(pt)   # batch 47: it struck nothing at all
				else:
					_fire_now(t, P)
					if st.kind == "snipe": KsU.shake(0.2)
		_:
			if st.get("streams"): aim_point = pt
			elif st.get("spin"):
				var n := 0
				while n < 4 and lmb and t.spin_up > 0.25 and t.cd <= 0:
					t.cd = 1 / (float(st.rate) * (0.25 + 0.75 * t.spin_up)) + _late; recoil_kick = 0.4; shots += 1; t.fire(aim_target, P)
					if od_t > 0 and od_kind == "volley": t.next_muzzle(); t.fire(aim_target, P)
					heat = minf(1, heat + 0.008); n += 1; _late = minf(0.0, t.cd)
				if not lmb: heat = maxf(0, heat - real_dt * 0.5)
			elif lmb and ready: _fire_now(t, P)

var _late := 0.0
func _fire_now(t: Tower, P: Dictionary) -> void:
	t.cd = 1 / float(t.st.get("rate", 1)) + _late; recoil_kick = 1; shots += 1; tap_t = -9999
	t.fire(aim_target, P)
	if weak and aim_target != null: weak_fx(aim_target)
	if od_t > 0 and od_kind == "volley":
		for k in [1, 2]:
			Combat.after(k * 0.07, func():
				if active != t or t.model.is_empty(): return
				t.update_matrices()
				t.fire(aim_target if KsU.alive(aim_target) else null, _pt(aim_point if aim_point != null else Vector3(P.x, P.y, P.z))))

## a struck weak point flares gold (V6.2 weakFx)
func weak_fx(e: Variant) -> void:
	var E := KsU.node("Enemies")
	var k: Vector3 = E.key_world(e) if E and E.has_method(&"key_world") and e is Foe else Vector3(e.x, e.y + KsU.center(e), e.z)
	KsU.fx(&"glow", [k.x, k.y, k.z, 1.4, [5, 3.6, 1.2], 0.18]); KsU.fx(&"sparks", [k.x, k.y, k.z, 10, 6, [5, 3.6, 1.2], 0.4, 0.08])

## batch 32: the Great Cannon line's reload shown in the world: the blast ring at the aim point is faint while the crew reloads, the
## muzzle smokes, and the ring flares with a clack when the breech is loaded again (rel: how far the reload is, 0..1)
func shell_sight(t: Tower, pt: Variant, r: float, ready: bool, real_dt: float) -> void:
	var per := 1.0 / float(t.st.get("rate", 1))
	var rel := 1.0 if ready else clampf(1 - t.cd / per, 0, 1)
	var was := shell_rel; shell_rel = rel
	if pt != null:
		var y := KsU.ground_y(pt.x, pt.z) + 0.15; var k := 1.0 if ready else 0.18 + 0.32 * rel
		if randf() < (0.55 if ready else 0.35): KsU.fx(&"ring", [pt.x, y, pt.z, r * (0.5 if ready else 0.32 + 0.14 * rel), [2.6, 1.7, 0.8] if ready else [1.1 * k, 1.0 * k, 0.9 * k], 0.12, 0.7 if ready else 0.45])
	shell_smoke_t -= real_dt
	if not ready and rel < 0.85 and shell_smoke_t <= 0:
		shell_smoke_t = 0.09
		KsU.fx(&"smoke", [t.muzzle_x, t.muzzle_y + 0.1, t.muzzle_z, 1, 0.55 + 0.4 * (1 - rel), [0.3, 0.29, 0.28], 0.32 * (1 - rel) + 0.08, 1.1, 0.9])
	if ready and was < 1:
		if pt != null: KsU.fx(&"ring", [pt.x, KsU.ground_y(pt.x, pt.z) + 0.15, pt.z, r * 0.7, [4, 2.4, 0.9], 0.22, 1])
		KsU.fx(&"glow", [t.muzzle_x, t.muzzle_y, t.muzzle_z, 0.9, [4, 2.2, 0.8], 0.16, 0.8])
		KsU.sfx("breechLoad", {"possessed": true})

## how far the gun's reload is (0..1), for the ring round the crosshair; 1 for the quick ones
func reload() -> float:
	var t := active
	if t == null or t.st.get("kind") not in ["shell", "salvo", "zone", "sky", "chain", "ray", "snipe", "bolt", "pellets"] or t.st.get("spin") or t.st.get("streams"): return 1.0
	var r := float(t.st.get("rate", 1))
	return 1.0 if r * t.rate_mul() > 2.6 else clampf(1.0 - t.cd * r, 0.0, 1.0)

func gun_sight(t: Tower) -> bool:
	var st := t.st
	return st.get("kind") != "snipe" and (st.get("proj") == "bullet" or st.get("proj") == "pellet" or st.get("kind") == "pellets" or (st.get("kind") == "shell" and st.get("proj") != "bomb"))

func _set_fade(t: Tower, v: float) -> void:
	if t and t.model.get("mat"): (t.model.mat as ShaderMaterial).set_shader_parameter("fade", v)

## the linked towers: the nearest few (2 + upgrades) stand ready to join an overcharge volley
func link_count() -> int:
	return 2 + int(_pow("links")) + int(_castle_n(&"work", "bell")) + int(_castle_n(&"flag_n", "link"))

func _pow(k: String) -> float:   # what his gear gives (Armory.power)
	var a: Variant = KsU.call_sys("Armory", &"power", [k])
	return float(a) if a != null else 0.0
func _castle_n(fn: StringName, k: String) -> float:
	var a: Variant = KsU.call_sys("Castle", fn, [k])
	return float(a) if a != null else 0.0

func update_links(_dt: float) -> void:
	var tw := KsU.node("Towers")
	if tw == null: return
	if od_t > 0: _draw_links(); return
	var arr: Array = []
	for o in tw.list: if o != active and o.form and not o.broken and o.branch != "A": arr.append([KsU.hyp(o.x - active.x, o.z - active.z), o])
	arr.sort_custom(func(a, b): return a[0] < b[0])
	links = []
	for i in mini(link_count(), arr.size()): if arr[i][0] < 40: links.append(arr[i][1])
	_draw_links()

## the links: faint threads while charging, blazing during the volley
func _draw_links() -> void:
	var t := active; var F: Variant = KsU.node("FX")
	if t == null or F == null: return
	var g := _g(t, 1); var od := od_t > 0; var k := 1.0 if od else 0.15 + 0.35 * (res / 100.0)
	var T := elapsed; var ay := t.y + t._top() * 0.85
	var col := [(0.3 + g[0] * 2.2) * k, (0.3 + g[1] * 2.2) * k, (0.3 + g[2] * 2.2) * k]
	for l in links:
		var by: float = l.y + l._top() * 0.85; var pts: Array = []
		for i in 9:
			var f := i / 8.0; var sag := sin(f * PI) * (0.6 if od else 1.4); var w := sin(f * PI) * sin(T * 6 + f * 9 + l.x) * (0.35 if od else 0.2)
			pts.append_array([lerpf(t.x, l.x, f) + w, lerpf(ay, by, f) + sag + w * 0.5, lerpf(t.z, l.z, f) - w])
		F.rib.add(pts, 0.16 if od else 0.07, col, 0.03, false)
		if od and randf() < 0.3:
			var f := randf()
			F.add.add(lerpf(t.x, l.x, f), lerpf(ay, by, f) + sin(f * PI) * 0.6, lerpf(t.z, l.z, f), 0, 0.5, 0, 0.3, 0.3, 0.05, [g[0] * 3, g[1] * 3, g[2] * 3], 0.8)

func overdrive() -> void:
	var t := active
	if remote or t == null: return
	var B := KsU.node("Battle")
	if B and B.has_method(&"take_overcharge") and not B.take_overcharge(): KsU.sfx("deny"); return
	res = 0
	var md: Variant = KsU.call_sys("Meta", &"overdrive_mul")
	od_t = 8.0 * (float(md) if md != null else 1.0) * (1.0 + _pow("odDur") / 100.0)
	t.over_t = od_t
	for l in links:
		if not l.form or l.broken: continue
		l.volley_t = od_t; l.over_t = od_t; l.cd = 0
		var lg: Array = l.glow_col(1)
		KsU.fx(&"ring", [l.x, l.y + 0.4, l.z, 5, [lg[0] * 3, lg[1] * 3, lg[2] * 3], 0.6]); KsU.fx(&"glow", [l.x, l.y + l._top(), l.z, 6, [lg[0] * 2.5, lg[1] * 2.5, lg[2] * 2.5], 0.3])
	if links.size(): KsU.sfx("linkVolley", {"possessed": true, "n": links.size()})
	KsU.sfx("overdrive", {"possessed": true})
	KsU.call_sys("Music", &"set_overdrive", [true])
	KsU.shake(0.8)
	var Fx: Variant = KsU.node("FX")
	var Sv: Variant = KsU.node("Save")
	if Fx and Fx.get("look"): Fx.look.flash = maxf(Fx.look.flash, 0.1 if Sv and Sv.settings().get("reduceFlash", false) else 0.35)   # KsLook fades it
	var g := _g(t, 1)
	KsU.fx(&"ring", [t.x, t.y + 0.5, t.z, 12, [g[0] * 4, g[1] * 4, g[2] * 4], 0.8]); KsU.fx(&"glow", [t.x, t.y + 6, t.z, 16, [g[0] * 3, g[1] * 3, g[2] * 3], 0.4])
	od_data = {"t": 0.0, "n": 0, "s": 0.0}
	if od_kind == "charge": spirit_charge(t)
	Bus.emit("overdrive", t, od_kind)

func spirit_charge(t: Tower) -> void:
	# phantom soldiers rush out from the squad's ground, back along the rams' routes toward their camps
	var c: Variant = KsU.call_sys("Units", &"area_center", [t])
	var cx: float = KsU.f(c, &"x", t.x) if c != null else t.x; var cz: float = KsU.f(c, &"z", t.z) if c != null else t.z
	var cand: Array = []
	for p in _paths():
		var nr: Dictionary = p.nearest(cx, cz)
		if nr.d < t.range_(): cand.append({"p": p, "s": float(nr.s), "d": float(nr.d)})
	cand.sort_custom(func(a, b): return a.d < b.d); cand = cand.slice(0, 4)
	if cand.is_empty():
		var pp: Variant = t.nearest_path_point()
		if pp != null: cand.append({"p": pp.path, "s": pp.s})
	var ch: Array = []
	if cand.size(): for i in 14:
		var q: Dictionary = cand[i % cand.size()]
		ch.append({"path": q.p, "s": q.s + 2 + (i % 4), "lat": ((i % 5) - 2) * 0.9, "hit": {}, "delay": floorf(i / 4.0) * 0.25})
	od_data.charge = ch

func _paths() -> Array:
	var W := KsU.node("World")
	return W.paths if W and W.get("paths") is Array else []

func update_overdrive(dt: float) -> void:
	var t := active; var d := od_data; var kind := od_kind
	d.t += dt
	var pt: Vector3 = aim_point if aim_point is Vector3 else Vector3(t.x, t.y, t.z)
	var dm: float = float(t.st.dmg) * t.dmg_mul() if t.st.get("dmg") else (float(t.st.units.dmg) * t.dmg_mul() if t.st.get("units") is Dictionary else 30.0)
	match kind:
		"charge":
			var o: Variant = Combat._path_out()
			for s in d.get("charge", []):
				if s.delay > 0: s.delay -= dt; continue
				s.s -= 14 * dt
				if s.s < 0: continue
				s.path.at(s.s, s.lat, o)
				KsU.fx(&"imm_add", [o.x, o.y + 1.2, o.z, 2.2, [0.8, 1.8, 3.2], 0.9])
				if randf() < 0.5: KsU.fx(&"add", [o.x, o.y + 1, o.z, 0, 1, 0, 0.4, 0.8, 0.1, [0.6, 1.6, 3], 0.6])
				for e in Combat.near(o.x, o.z, 1.6):
					if s.hit.has(e): continue
					s.hit[e] = true; Combat.damage(e, dm * 3, "melee", t); Combat.knock(e, 3)
					KsU.fx(&"hit_spark", [e.x, e.y + 1, e.z, [1.5, 2.5, 4], 6])
		"meteor":
			d.s -= dt
			if d.s <= 0 and d.n < 26:
				d.s = 0.22; d.n += 1
				var a := randf() * TAU; var r := randf() * 8; var x := pt.x + cos(a) * r; var z := pt.z + sin(a) * r
				Combat.fire({"kind": "fireball", "x": x - 12, "y": KsU.ground_y(x, z) + 40, "z": z - 6, "tx": x, "ty": KsU.ground_y(x, z), "tz": z, "speed": 34.0, "shell": true, "arc": 0.4, "dmg": dm * 4, "dtype": "fire", "src": t, "splash": 3.2, "st": {"burn": [30, 3]}, "trail": "fire"})
		"storm":
			d.s -= dt
			if d.s <= 0:
				d.s = 0.09
				var near := Combat.nearest_n(pt.x, pt.z, 26, 12, null, true)
				if near.size():
					var e: Variant = near[randi() % near.size()]; var y: float = e.y + KsU.center(e)
					KsU.fx(&"bolt", [e.x + (randf() - 0.5) * 6, y + 30, e.z + (randf() - 0.5) * 6, e.x, y, e.z, [2.4, 3.2, 5.5], 0.3, 0.2, 3])
					Combat.damage(e, dm * 2.2, "magic", t); Combat.stun(e, 0.3)
					KsU.fx(&"glow", [e.x, y, e.z, 3, [2, 3, 6], 0.15])
					if randf() < 0.3: KsU.sfx("thunder", {"x": e.x, "z": e.z, "r": 1})
		"parade":
			# batch 10: a night parade of dark spirits sweeps back along every route, rotting what it passes
			var prog: float = d.t / 6.0; var o: Variant = Combat._path_out()
			for p in _paths():
				p.at(maxf(0, p.L * (1 - prog)), 0, o)
				for k in 3: KsU.fx(&"add", [o.x + (randf() - 0.5) * 5, o.y + randf() * 3, o.z + (randf() - 0.5) * 5, (randf() - 0.5) * 3, 1.4, (randf() - 0.5) * 3, 1.0, 0.45, 0.06, [1.6, 0.35, 3.2], 0.8])
				KsU.fx(&"imm_add", [o.x, o.y + 1.5, o.z, 6, [1.4, 0.3, 2.8], 0.5])
				for e in Combat.near(o.x, o.z, 4.5):
					if is_same(KsU.g(e, &"parade_t"), d): continue
					KsU.s(e, &"parade_t", d); Combat.mark(e, 0.5, 8)
					for k in 3: Combat.afflict(e, "rot", [10, 5, 8], t)
					Combat.damage(e, dm * 2.2, "magic", t)
		"barrage":
			d.s -= dt
			if d.s <= 0 and d.n < 16:
				d.s = 0.24; d.n += 1
				var a := randf() * TAU; var r := randf() * 7; var x := pt.x + cos(a) * r; var z := pt.z + sin(a) * r
				Combat.fire({"kind": "bigshell", "x": t.muzzle_x, "y": t.muzzle_y + 2, "z": t.muzzle_z, "tx": x, "ty": KsU.ground_y(x, z), "tz": z, "speed": 30.0, "shell": true, "arc": 1.2, "dmg": dm * 2.5, "dtype": "blast", "src": t, "splash": 4.2, "st": {"knock": 2}, "ground": true})
				recoil_kick = 1
		"arrows":
			d.s -= dt
			if d.s <= 0:
				d.s = 0.025
				var a := randf() * TAU; var r := randf() * 10; var x := pt.x + cos(a) * r; var z := pt.z + sin(a) * r
				Combat.fire({"kind": "arrow", "x": x - 6, "y": KsU.ground_y(x, z) + 26, "z": z - 3, "tx": x, "ty": KsU.ground_y(x, z), "tz": z, "speed": 50.0, "dmg": dm * 1.2, "dtype": "pierce", "src": t, "pierce": 2, "st": {}, "range": 40.0, "life": 1.2})
		"volley":
			if not t.fx.get("burn"): t.fx = t.fx.duplicate(); t.fx.burn = [20, 1.5]
		"senjin":
			var C := KsU.node("Captain")
			if C: for e in Combat.near(C.x, C.z, 18): Combat.slow(e, 0.35, 0.2)
		"overclock":
			if randf() < 0.5: KsU.fx(&"steam", [t.x + (randf() - 0.5) * 4, t.y + t._top(), t.z + (randf() - 0.5) * 4, 0.6])
	if od_t - dt <= 0 and kind == "volley": t.compute_stats()
