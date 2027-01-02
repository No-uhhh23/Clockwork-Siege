extends Node
## V6.2 section 20c KEEP (batch 3/4/12/36/38): the castle itself becomes a weapon, manned from the top of the keep. Great Cannon
## (a rocket battery; every Arrow Turret fires with it), Thunder Spire (chain lightning; every Spirit Shrine discharges with it),
## War Ballista (save id 'throne': a bolt that skewers its whole line; every Barracks hurls spears). Tiers I-V by castle stage
## (KEEP_AT), tiers II-V each a card: the tree's signature perk ('a') or a plainer power ('b'), kept in SAVE.castle.keep.picks.
## Models: assets/castle/keep_<tree>_<stage>_<p2>.scn (exported: tools/extract/export_castle.js keep), weapon > head (yaw) > cradle (pitch).
## Enter: R in the castle menu or at the wall (or Keep.enter()); LMB fire (hold = again on reload), RMB / wheel
## zoom, Q hop down, E (or F) hop to the tower under the crosshair, else down, 1-0 hop to plot N's tower.
## Z = your own rifle from the keep (V6.2 batch 39 rifleGun/toggleRifle/rifleUpdate). Not ported: the keep's own HUD styling (plain here).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

const CASTLE_REACH := 9.0
const CAM_UP := 1.45
const INF_RANGE := 400.0
const STAGES := [6, 16, 20, 26, 36, 46]
const KEEP_RIFLE := {"k": 1.5}   # V6.2: the perch adds half again to your own gun
const AIM_BONUS := 1.25
const ARMS_LV_G := 1.1
const RANGED_BURST := {"r": 1.6, "frac": 0.5}

var active := false
var state := "idle"
var yaw := 0.0
var pitch := -0.3
var charge := 0.0
var charging := false
var cd := 0.0
var _was_full := true
var _m0: Variant = null
var _b0: Variant = null
var zoom := 0.0
var wz := 0.0
var flash := 0.0
var link_t := 0.0
var post_t := 0.0
var last_pt := Vector3.ZERO
var synced: Array = []
var aim_point: Variant = null
var aim_target: Variant = null
var fov_now := 75.0
var src := CastleSrc.new("keep")
var weapon: Node3D            # the model (CastleView's child)
var head: Node3D
var cradle: Node3D
var wmeta := {}
var _kick := 0.0
var _mdx := 0.0
var _mdy := 0.0
var _wheel := 0.0
var _hits := {}
var _later: Array = []
var _cam: Camera3D
var _hud: CanvasLayer
var _hud_lbl: Label
var _hud_bar: ColorRect
var _meta_all: Variant = null
var rifle := false            # Z: your own gun from the keep instead of the keep's weapon
var rifle_cd := 0.0
var _scope: Control

func _ready() -> void:
	process_priority = 100   # after Cam, so the gunner's view wins
	src.possessed = true

func C() -> Node: return KsU.node("Castle")
func B() -> Node: return KsU.node("Battle")

func tree() -> Variant: return C().P.keep.get("tree")
func tier() -> int: return C().keep_tier()
func def() -> Dictionary: return C().KEEP_TREES.get(tree(), {})
func ready_() -> bool:
	var b := B()
	return b != null and b.active and C().keep_ready() and b.state != "victory" and b.state != "defeat"
func charge_time() -> float: return float(def().get("charge", 3.0)) / C().mul("charge") / (1.35 if alt(3) else 1.0)
func cooldown() -> float: return charge_time() * 0.42
func shot_mul() -> float: return cooldown() / (charge_time() + 0.8) * 1.25
func pick(k: int) -> String:
	var K: Dictionary = C().P.keep
	var pk: Variant = K.get("picks", {}).get(K.get("tree"))
	if pk is Dictionary:
		var v: Variant = pk.get(str(k), pk.get(k))
		if v: return str(v)
	return "a"
func has(k: int) -> bool: return tier() >= k and pick(k) != "b"
func alt(k: int) -> bool: return tier() >= k and pick(k) == "b"
func tier_name() -> String:
	var T := tier()
	var D := def()
	if D.is_empty() or T < 1: return ""
	return str(KsData.table("keep_alts")[tree()][str(T)].name) if T >= 2 and pick(T) == "b" else str(D.tiers[T - 1])
func power() -> float: return (150.0 + 30.0 * C().stage()) * [0, 1, 1.3, 1.6, 1.9, 2.2][tier()] * C().mul("keep")
func rockets() -> int: return (2 if has(2) else 1) * (2 if tier() >= 4 else 1)

## the keep's tier cards (V6.2 Castle.keepPending / offerKeepPicks / setKeepPick)
func pending() -> Array:
	var tr: Variant = tree()
	if tr == null: return []
	var out: Array = []
	for k in range(2, tier() + 1):
		var p := pick_raw(k)
		if p != "a" and p != "b": out.append(k)
	return out
func pick_raw(k: int) -> String:
	var K: Dictionary = C().P.keep
	var pk: Variant = K.get("picks", {}).get(K.get("tree"))
	return str(pk.get(str(k), "")) if pk is Dictionary else ""
func set_pick(tr: String, k: int, id: String) -> void:
	var K: Dictionary = C().P.keep
	if not (K.get("picks") is Dictionary): K.picks = {}
	if not (K.picks.get(tr) is Dictionary): K.picks[tr] = {}
	K.picks[tr][str(k)] = id
	C()._persist()
	if K.get("tree") == tr: C().view.rebuild_weapon()
func offer_picks() -> bool:
	var tr: Variant = tree()
	if tr == null: return false
	var pend := pending()
	if pend.is_empty(): return false
	if C().bot():
		for k in pend: set_pick(tr, k, "a")
		return false
	var k: int = pend[0]
	var D: Dictionary = def()
	var A: Dictionary = KsData.table("keep_alts")[tr]
	var Bc: Dictionary = A[str(k)]
	var cards := [{"name": D.tiers[k - 1], "ico": A.aIco[k], "col": D.col, "tag": D.perks[k - 1]}, {"name": Bc.name, "ico": Bc.ico, "col": A.col, "tag": Bc.tag}]
	KsU.node("UI").choice("The keep grows", "%s · tier %s of V · choose one" % [D.name, C().roman(k)], cards, func(i):
		set_pick(tr, k, "a" if i == 0 else "b")
		KsU.call_sys("Hud", &"toast", ["%s · the keep is ready" % cards[i].name, "good"])
		UI.tw.castle_done()
		offer_picks(), UI.tw.castle_first().merged({"pop": true}))
	return true

func reset() -> void:
	if active: exit(true)
	_later = []; synced = []

# ------------------------------------------------------------------------------------------------- the model
func _keep_meta() -> Dictionary:
	if _meta_all == null:
		var f := FileAccess.open("res://assets/castle/keep.json", FileAccess.READ)
		_meta_all = JSON.parse_string(f.get_as_text()) if f else {}
	return _meta_all

func model_key() -> String:
	var T := tier()
	var s: int = [0, 6, 16, 26, 36, 46][T]
	if T == 2 and C().level >= 4: s = 20
	return "keep_%s_%d_%s" % [tree(), s, pick(2) if T >= 2 and pick(2) == "b" else "a"]

## CastleView.rebuild_weapon calls this when the castle or the keep's build changes
func rebuild_model(view: Node3D) -> void:
	if weapon and is_instance_valid(weapon): weapon.queue_free()
	weapon = null; head = null; cradle = null; wmeta = {}
	if tree() == null or tier() < 1: return
	var key := model_key()
	var path := "res://assets/castle/%s.scn" % key
	if not ResourceLoader.exists(path): return
	weapon = (load(path) as PackedScene).instantiate()
	wmeta = _keep_meta().get(key, {})
	head = weapon.find_child("head", true, false)
	cradle = weapon.find_child("cradle", true, false)
	if cradle: cradle.rotation.x = 0.1
	var w: Array = C().weapon_at
	weapon.position = Vector3(w[0], w[1] + 0.05, w[2])   # CastleView sits at castle y - 0.05
	weapon.scale = Vector3.ONE * maxf(1.0, C()._k)
	view.add_child(weapon)

## the weapon's firing point and the top of the piece (V6.2 Castle.weaponWorld)
func weapon_world() -> Dictionary:
	var c := C()
	var w: Array = c.weapon_at
	var sc := maxf(1.0, c._k)
	var tr: Variant = tree()
	var orb: float = float(wmeta.get("orbY")) if wmeta.get("orbY") != null else 4.0
	var tip: float = orb if tr == "tesla" else 2.6
	return {"x": float(w[0]), "y": c.y + float(w[1]) + (tip if tr == "tesla" else 1.85 if tr in ["gun", "throne"] else 1.3) * sc, "z": float(w[2]), "top": c.y + float(w[1]) + tip * sc}

# ------------------------------------------------------------------------------------------------- enter / exit
func enter() -> bool:
	if KsNet.rival is KsBossRun: return false   # (no hiding from an engine)
	var b := B()
	if not b or not b.active or b.state in ["victory", "defeat", "breach"]: return false
	var c := C()
	if c.keep_tier() < 1:
		KsU.sfx("deny"); return false
	if KsNet.co and KsNet.co.live:
		var why := "Your ally is in there" if KsNet.co.taken(self) else "Your ally has not armed the keep yet" if KsNet.co.guest and (tree() == null or pending().size()) else ""
		if why != "": KsU.sfx("deny"); KsU.call_sys("Hud", &"tell", [why]); return false
	if tree() == null:
		c.offer_tree(); return false
	if pending().size() and not c.bot():
		offer_picks(); return false
	var P := KsU.node("Possess")
	if P and P.get("active"): P.exit(true)
	_cam = get_viewport().get_camera_3d()
	if _cam:
		var view := -_cam.global_basis.z
		yaw = atan2(view.x, view.z); pitch = clampf(asin(clampf(view.y, -1, 1)), -0.42, 0.05)
	var cap := KsU.node("Captain")
	if cap:
		if cap.has_method("glide"): cap.glide(0.4)
		if cap.get("ctl"): cap.release_control(false)
		cap.set("mode", "keep")
		var g: Variant = cap.get("g")
		if g is Node3D: g.visible = false
	var K := KsU.node("Cam")
	if K:
		K.mode = "external"; K.allow_input = false
	active = true; state = "on"; charge = 1.0; charging = false; cd = 0.4; zoom = 0.0; wz = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var w := weapon_world()
	var lc := KsU.lin(str(def().get("col", "#ffffff")))
	var col := [lc.x * 3, lc.y * 3, lc.z * 3]
	KsU.fx(&"ring", [0.0, c.y + 0.3, 0.0, c.wall_r(), col, 0.8])
	KsU.fx(&"glow", [w.x, w.y, w.z, 8, col, 0.5])
	CastleView.HOLES_MAT.set_shader_parameter(&"cut_y", w.y + 0.6)
	_build_hud()
	KsU.sfx("possessIn", {})
	KsU.call_sys("Music", &"set_possess", [true])
	KsU.emit("keepEnter")
	return true

## mode: "foot" (hop down outside the wall, facing where you looked), "map" (castle view), true (instant)
func exit(mode: Variant = "foot") -> void:
	if not active: return
	if rifle: rifle = false; _scope_on(false)   # batch 39
	active = false; state = "idle"; charging = false; charge = 0.0
	if weapon: weapon.visible = true
	CastleView.HOLES_MAT.set_shader_parameter(&"cut_y", 1000.0)
	_end_sync()
	_destroy_hud()
	KsU.call_sys("Music", &"set_possess", [false])
	if not (mode is String and mode == "foot"): Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var K := KsU.node("Cam")
	if K:
		K.allow_input = true
		if K.has_method("set_fov") and K.get("camera") != null: K.set_fov(float(K.get("fov")))
	var cap := KsU.node("Captain")
	var b := B()
	if cap:
		cap.set("mode", "idle")
		var g: Variant = cap.get("g")
		if g is Node3D: g.visible = true
	if typeof(mode) == TYPE_STRING and mode == "foot" and b and b.active and b.state != "defeat" and cap:
		var r: float = cap._out_r()
		cap.x = sin(yaw) * r; cap.z = cos(yaw) * r
		cap.y = KsU.ground_y(cap.x, cap.z) + 2.5
		cap.set("yaw", yaw)
		if cap.has_method("glide"): cap.glide(0.35)
		cap.take_control(_cam)
		KsU.sfx("leap", {"x": cap.x, "z": cap.z, "soft": true})
		return
	if K: K.mode = "external" if b and b.active and not (b.state in ["victory", "defeat", "breach"]) else "strategic"
	KsU.sfx("possessOut")

## hop from the keep to a tower within a leap
func hop_to(t: Variant) -> void:
	var cap := KsU.node("Captain")
	if t == null or not KsU.g(t, &"form") or KsU.g(t, &"broken", false) or cap == null:
		KsU.sfx("deny"); return
	if KsU.hyp(KsU.f(t, &"x"), KsU.f(t, &"z")) > float(cap.get("hop_range")) + C().wall_r():
		KsU.sfx("deny"); return
	exit(true)
	var a := atan2(KsU.f(t, &"x"), KsU.f(t, &"z"))
	var r: float = C().wall_r() - 1.0
	cap.x = sin(a) * r; cap.z = cos(a) * r; cap.y = C().y + C().wall_h + 1.0
	cap.start_leap(t, true)

# ------------------------------------------------------------------------------------------------- camera
func dir() -> Vector3:
	var cp := cos(pitch)
	return Vector3(sin(yaw) * cp, sin(pitch), cos(yaw) * cp)

func gun_eye() -> Vector3:
	var w := weapon_world()
	var sc := maxf(1.0, C()._k)
	var cp := clampf(pitch, -1.05, 0.3)
	var f := Vector3(sin(yaw) * cos(cp), sin(cp), cos(yaw) * cos(cp))
	var u := Vector3(-sin(yaw) * sin(cp), cos(cp), -cos(yaw) * sin(cp))
	var st := clampf((-cp - 0.25) / 0.6, 0.0, 1.0)
	var back := lerpf(1.8, 0.95, st) * sc
	var up := lerpf(1.45, 1.7, st) * sc
	return Vector3(w.x, w.y, w.z) - f * back + u * up

func eye() -> Vector3:
	if tree() == "gun" or tree() == "throne": return gun_eye()
	var w := weapon_world()
	var cp := cos(pitch)
	var sc := maxf(1.0, C()._k)
	var up: float = (w.top - w.y) + 2.4 * sc
	var D := lerpf(6.6, 2.6, zoom) * sc
	var H := lerpf(up, up * 0.75, zoom)
	var lean := clampf((-pitch - 0.1) / 0.45, 0.0, 1.0)
	var ez := lean * lean * (3.0 - 2.0 * lean)
	var out0 := KsU.hyp(w.x, w.z)
	var reach_out := maxf(0.0, C().wall_r() + 2.2 * sc - out0)
	var F := lerpf(-D * cp, reach_out, ez)
	return Vector3(w.x + sin(yaw) * F, w.y + H + lerpf(-sin(pitch) * D * 0.5, 1.2 * sc, ez), w.z + cos(yaw) * F)

# ------------------------------------------------------------------------------------------------- input
func _unhandled_input(ev: InputEvent) -> void:
	if active:
		if ev is InputEventMouseMotion:
			_mdx += ev.relative.x; _mdy += ev.relative.y
		elif ev is InputEventMouseButton and ev.pressed:
			_wheel -= 120.0 * KsScope.notches(ev)
		elif ev is InputEventKey and ev.pressed and not ev.echo:
			_hits[ev.physical_keycode] = true
		return
	# R in the castle menu: man the keep (the same key as at the wall)
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_R:
		var b := B()
		if not b or not b.active or b.get("attract"): return
		var hud := KsU.node("Hud")
		var cap := KsU.node("Captain")
		if cap and cap.in_castle() and not (hud and hud.get("sel") is Object):   # (a picked tower: R repairs it)
			if C().keep_ready(): enter()
			elif C().keep_tier() >= 1: C().offer_tree()
			get_viewport().set_input_as_handled()

func _hit(k: Key) -> bool:
	var v: bool = _hits.get(k, false)
	return v

# ------------------------------------------------------------------------------------------------- per frame
func _process(real_dt: float) -> void:
	_tick_later(real_dt)
	if not active: return
	var G := KsU.node("Game")
	var paused: bool = G != null and bool(G.get("paused"))
	update(real_dt, 0.0 if paused or get_tree().paused else real_dt * Engine.time_scale)
	_hits.clear(); _mdx = 0.0; _mdy = 0.0; _wheel = 0.0

func update(real_dt: float, dt: float) -> void:
	var b := B()
	if not b or not b.active or b.state in ["defeat", "victory", "breach"]:
		exit(true); return
	var S: Dictionary = KsU.call_sys("Save", &"settings") if KsU.node("Save") and KsU.node("Save").has_method("settings") else {}
	if dt > 0.0:
		var sens := 0.0022 * float(S.get("sens", 1.0)) * maxf(KsScope.slow(0.22, fov_now), fov_now / float(S.get("fov", 75.0)))
		yaw -= _mdx * sens
		pitch -= _mdy * sens * (-1.0 if S.get("invertY") else 1.0)
		pitch = clampf(pitch, -1.05 if tree() == "gun" else -1.15, CAM_UP)
		if _hit(KEY_Q):
			exit("foot"); return
		if _hit(KEY_E) or _hit(KEY_F):
			var t: Variant = aim_tower()
			if t: hop_to(t)
			else: exit("foot")
			return
		for i in 10:
			if _hit(KEY_1 + i if i < 9 else KEY_0):
				var W := KsU.node("World")
				var pl: Variant = W.plots[i] if W and W.get("plots") is Array and i < W.plots.size() else null
				var tw: Variant = pl.get("tower") if pl is Dictionary else null
				if tw and KsU.g(tw, &"form"):
					hop_to(tw); return
	# the weapon turns with the view; the tubes pitch with the aim and kick back when they fire
	if head: head.rotation.y = yaw
	if cradle:
		cradle.rotation.x = -clampf(pitch, -1.05, 0.3)
		_kick = KsU.damp(_kick, 0.0, 9.0, real_dt)
		var cm: Node3D = cradle.find_child("cradle_mesh", true, false)
		if cm: cm.position.z = -0.32 * _kick
	# the camera
	_cam = get_viewport().get_camera_3d()
	if _cam:
		zoom = KsU.damp(zoom, 1.0 if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) else 0.0, 12.0, real_dt)
		var e := eye()
		_cam.global_position = e
		var d := dir()
		_cam.look_at(e + d * 20.0, Vector3.UP)
		var fov0 := float(S.get("fov", 75.0))
		var rz: Variant = rifle_gun().ST if rifle else null   # batch 39: your own rifle's sights / scope zoom further
		var zk := 0.8
		if rz != null and not rz.has("zoom"): zk = 1.4
		var scp: bool = rz != null and rz.has("zoom")
		if scp and zoom > 0.5:   # the wheel turns the rifle's scope while he looks down it, else the view
			if _wheel != 0.0: KsScope.turn(str(rz.name), -_wheel / 120.0, float(rz.zoom), KsScope.limits(rz))
		elif _wheel != 0.0: wz = clampf(wz - _wheel * 0.0011, 0.0, 1.0)
		fov_now = fov0 / (1.0 + 1.7 * wz) / (1.0 + zk * zoom)
		if scp: fov_now = 1.0 / lerpf((1.0 + 1.7 * wz) / fov0, 1.0 / KsScope.fov(str(rz.name), float(rz.zoom), KsScope.limits(rz), real_dt), zoom)
		_cam.fov = fov_now
	if dt <= 0.0: return
	var pt := aim(INF_RANGE)
	if _hit(KEY_Z): toggle_rifle()
	if rifle: rifle_update(dt, pt); _update_hud(); return
	cd -= dt
	var cd_max := cooldown()
	charge = clampf(1.0 - cd / cd_max, 0.0, 1.0) if cd > 0.0 else 1.0
	if charge >= 1.0 and not _was_full and tree() in ["gun", "throne"] and state == "on": KsU.sfx("breechLoad", {"possessed": true})   # batch 32: the breech clacks shut
	_was_full = charge >= 1.0
	charging = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Cam.view_off()
	if charging and cd <= 0.0:
		fire(1.0, pt); cd = cd_max; charge = 0.0; post_t = 0.7; last_pt = pt
	if post_t > 0.0: post_t -= dt
	link_t -= real_dt
	if link_t <= 0.0:
		link_t = 0.4; synced = sync_list()
	if tree() == "gun":
		var hold := charging or post_t > 0.0
		var P := KsU.node("Possess")
		if P:
			P.aim_point = pt if charging else (last_pt if hold else null)
			P.aim_target = aim_target if charging else null
		if hold:
			for t in synced: t.volley_t = maxf(t.volley_t, 0.2)
	draw_links()
	_update_hud()

func _top_y(t: Variant) -> float:
	var m: Variant = KsU.g(t, &"model")
	return float(m.get("topY", 4.0)) if m is Dictionary else 4.0

## V6.2 drawLinks: a sagging ribbon of light from the weapon to every synced tower (brighter while charging)
func draw_links() -> void:
	if synced.is_empty(): return
	var w := weapon_world()
	var lc := KsU.lin(str(def().get("col", "#ffffff")))
	var k := 0.6 if charging else 0.12
	var T := Time.get_ticks_msec() / 1000.0
	var col := [(0.3 + lc.x * 2.4) * k, (0.3 + lc.y * 2.4) * k, (0.3 + lc.z * 2.4) * k]
	for t in synced:
		var tx := KsU.f(t, &"x")
		var tz := KsU.f(t, &"z")
		var by := KsU.f(t, &"y") + _top_y(t) * 0.85
		var pts: Array = []
		for i in 11:
			var f := i / 10.0
			var sag := sin(f * PI) * 2.2
			var wv := sin(f * PI) * sin(T * 5 + f * 8 + tx) * 0.3
			pts.append_array([lerpf(w.x, tx, f) + wv, lerpf(w.y, by, f) + sag, lerpf(w.z, tz, f) - wv])
		KsU.fx(&"rib", [pts, 0.14 if charging else 0.06, col, 0.03, false])

## the camera ray: the first foe on it, else the ground
func aim(max_d: float) -> Vector3:
	var o := _cam.global_position if _cam else eye()
	var d := -_cam.global_basis.z if _cam else dir()
	var best: Variant = null
	var bt := max_d
	var gd: bool = KsU.g(B(), &"global_detect", false)
	for e in Enemies.list:
		if not e.alive or e.untargetable: continue
		if e.smoke and e.reveal_t <= 0.0 and not gd: continue
		var c := Vector3(e.x, e.y + float(e.def.get("center", 0.6)), e.z) - o
		var tt := c.dot(d)
		if tt < 0.0 or tt > bt: continue
		var r := float(e.def.get("rad", 0.8)) * 0.9 + 0.6
		if (c - d * tt).length_squared() < r * r:
			bt = tt; best = e
	var pt: Vector3
	if best: pt = o + d * bt
	else:
		var W := KsU.node("World")
		var g: Variant = W.raycast_ground(o, d) if W and W.has_method("raycast_ground") else null
		if g is Vector3 and o.distance_to(g) <= max_d: pt = g
		else:
			var f := o + d * max_d
			pt = Vector3(f.x, KsU.ground_y(f.x, f.z), f.z)
	aim_point = pt; aim_target = best
	return pt

func aim_tower() -> Variant:
	if _cam == null: return null
	var o := _cam.global_position
	var d := -_cam.global_basis.z
	var best: Variant = null
	var bs := 1e9
	var T := KsU.node("Towers")
	if not T: return null
	for t in T.list:
		if not KsU.g(t, &"form"): continue
		var c := Vector3(KsU.f(t, &"x"), KsU.f(t, &"y") + 3.0, KsU.f(t, &"z")) - o
		var tt := c.dot(d)
		if tt < 2.0 or tt > 140.0: continue
		var off := (c - d * tt).length() / tt
		if off < 0.1 and off < bs:
			bs = off; best = t
	return best

## the synced branch: the towers the keep commands while you fire
func sync_list() -> Array:
	var T := KsU.node("Towers")
	if not T: return []
	var br: Variant = def().get("br")
	return T.list.filter(func(t): return KsU.g(t, &"form") and not KsU.g(t, &"broken", false) and KsU.g(t, &"branch") == br)

func _end_sync() -> void:
	for t in synced: t.volley_t = 0.0
	synced = []
	var P := KsU.node("Possess")
	if P:
		P.aim_point = null; P.aim_target = null

func _tick_later(dt: float) -> void:
	var i := 0
	while i < _later.size():
		_later[i][0] -= dt
		if _later[i][0] <= 0.0:
			var f: Callable = _later[i][1]; _later.remove_at(i); f.call()
		else: i += 1
func _after(t: float, f: Callable) -> void: _later.append([t, f])

# ------------------------------------------------------------------------------------------------- the three weapons
func fire(pw: float, pt: Vector3) -> void:
	var tr: Variant = tree()
	var T := tier()
	var w := weapon_world()
	var Cb: Node = KsU.combat()
	var dmg := power() * shot_mul() * (0.3 + 0.7 * pw * pw) * (1.3 if tr == "gun" and has(5) else 1.0) * ((1.35 if tr == "tesla" else 1.8) if alt(2) else 1.0) * (1.6 if alt(5) else 1.0)
	src.muzzle_x = w.x; src.muzzle_y = w.y; src.muzzle_z = w.z
	KsU.shake(0.32 if tr == "gun" else 0.25 + pw * 0.5)
	var sx := sin(yaw)
	var sz := cos(yaw)
	if tr == "gun":
		var n := rockets()
		var tubes: Array = wmeta.get("tubes", [[0, 0]])
		var length: float = float(wmeta.get("len", 4.0))
		var per := 0.6 if n >= 4 or (n == 2 and not has(2)) else 1.0
		_kick = 1.0
		for i in n:
			var tb: Array = tubes[i % tubes.size()]
			var lat: float = (signf(tb[0]) * (1.3 if absf(tb[0]) < 1.0 else 3.9)) if n >= 4 else signf(tb[0]) * 2.2
			var row: float = (1.4 if absf(tb[0]) < 1.0 else -1.4) if n >= 4 else 0.0
			var rx := cos(yaw) * lat
			var rz := -sin(yaw) * lat
			var tx := pt.x + rx + sx * row
			var tz := pt.z + rz + sz * row
			var fx := {"rocketBoom": true}
			if has(4): fx.fireField = {"r": 3.5, "dur": 4, "dps": dmg * 0.06}
			if has(5): fx.quake = {"r": 6, "stun": 1.2}
			var m := Vector3(w.x + sx * 2.5 + rx * 0.3, w.y + 0.3, w.z + sz * 2.5 + rz * 0.3)
			var bk: Variant = null
			if cradle and cradle.is_inside_tree():
				m = cradle.global_transform * Vector3(float(tb[0]), float(tb[1]), length - 0.8)
				bk = cradle.global_transform * Vector3(float(tb[0]), float(tb[1]), -1.4)
			if i == 0: _m0 = m; _b0 = bk
			var splash := (4.4 + T * 0.4) * (1.25 if alt(2) else 1.0) * (1.8 if alt(4) else 1.0) * (0.85 if n >= 4 else 1.0)
			var shot := {"kind": "krocket", "x": m.x, "y": m.y, "z": m.z, "tx": tx, "ty": KsU.ground_y(tx, tz), "tz": tz, "speed": 62.0, "arc": 1.0, "shell": true, "dmg": dmg * per, "dtype": "blast", "src": src, "splash": splash, "st": {}, "fx": fx, "manual": true, "trail": "krocket", "wob": randf() * 6.0,
				"cluster": [5, 0.25, 4.5] if has(3) else null}   # tier III: the rocket bursts into bomblets
			if i == 0: Cb.fire(shot)
			else:
				_after(i * 0.085, func():
					KsU.fx(&"muzzle", [m.x, m.y, m.z, sx, 0.15, sz, 4]); KsU.fx(&"glow", [m.x, m.y, m.z, 5, [5, 2.6, 0.8], 0.1])
					if bk is Vector3: KsU.fx(&"smoke", [bk.x, bk.y, bk.z, 6, 1.6, [0.55, 0.52, 0.5], 0.45, 1.6, 1.0])
					KsU.sfx("rocketLaunch", {"possessed": true})
					Cb.fire(shot))
		var m0: Vector3 = _m0 if _m0 is Vector3 else Vector3(w.x + sx * 3, w.y + 0.3, w.z + sz * 3)
		var b0: Vector3 = _b0 if _b0 is Vector3 else Vector3(w.x - sx * 2.5, w.y + 0.4, w.z - sz * 2.5)
		KsU.fx(&"muzzle", [m0.x, m0.y, m0.z, sx, 0.15, sz, 5])
		KsU.fx(&"glow", [m0.x, m0.y, m0.z, 7, [5, 2.6, 0.8], 0.12])
		# back-blast: a cloud of smoke thrown out behind the launcher
		KsU.fx(&"smoke", [b0.x, b0.y, b0.z, 10, 2.2, [0.55, 0.52, 0.5], 0.5, 1.8, 1.2])
		KsU.fx(&"sparks", [b0.x, b0.y, b0.z, 12, 7, [4, 2, 0.6], 0.4, 0.1, 0.6])
		KsU.sfx("rocketLaunch", {"possessed": true})
		for t in synced:
			if KsU.g(t, &"form") and str(KsU.g(t, &"kind", "")) != "units":
				t.cd = 0.0; t.volley_t = maxf(t.volley_t, 0.7)
	elif tr == "tesla":
		var n := (8 if has(2) else 5) + T + (4 if alt(4) else 0)
		var st := {"stunAll": 0.8} if has(4) else {}
		var cr := 13.5 if alt(4) else 9.0
		var e0: Variant = aim_target if aim_target and aim_target.alive else Enemies.find_his(pt.x, pt.z, 6.0, true)
		KsU.fx(&"bolt", [w.x, w.y + 1.0, w.z, pt.x, pt.y + 0.5, pt.z, [2.4, 3.4, 5.2], 0.35, 0.3, 4])
		KsU.fx(&"glow", [pt.x, pt.y + 1, pt.z, 6, [2, 3, 5], 0.3])
		if e0: Cb.chain(src, e0, n, dmg, cr, 0.85, "magic", st, {}, true)
		else:
			for e in Enemies.in_radius(pt.x, pt.z, 3.5): Enemies.damage(e, dmg * 0.6, "magic", src)
		if has(5):
			for i in 3:
				var a := i / 3.0 * TAU + randf()
				var r := 4.0 + randf() * 3.0
				var x := pt.x + cos(a) * r
				var z := pt.z + sin(a) * r
				_after(0.12 * (i + 1), func():
					var y := KsU.ground_y(x, z)
					KsU.fx(&"bolt", [x, y + 22.0, z, x, y, z, [2.4, 3.4, 5.2], 0.3, 0.25, 3])
					for e in Enemies.in_radius(x, z, 3.0): Enemies.damage(e, dmg * 0.4, "magic", src))
		for t in synced:
			var ty := KsU.f(t, &"y") + _top_y(t)
			KsU.fx(&"bolt", [w.x, w.y + 1.0, w.z, KsU.f(t, &"x"), ty, KsU.f(t, &"z"), [1.6, 2.6, 4.2], 0.16, 0.25, 2])
			var e1: Variant = Enemies.find(KsU.f(t, &"x"), KsU.f(t, &"z"), t.range_() * 1.2, "close", {"detect": true})
			if e1: _after(0.08, func(): if e1.alive: Cb.chain(t, e1, 3 + T, dmg * 0.35, 7.0, 0.8, "magic", st, {}, false))
		KsU.sfx("thunder", {"possessed": true})
	else:
		var tubes: Array = wmeta.get("tubes", [[0, 0.3]])
		var length: float = float(wmeta.get("len", 5.0))
		_kick = 1.0
		var far := KsU.hyp(pt.x - w.x, pt.z - w.z) + (70.0 if alt(4) else 35.0)
		var per := 0.62 if tubes.size() > 1 else 1.0
		for tb in tubes:
			var m := Vector3(w.x + sx * 3.0, w.y + 0.3, w.z + sz * 3.0)
			if cradle and cradle.is_inside_tree(): m = cradle.global_transform * Vector3(float(tb[0]), float(tb[1]), length - 1.2)
			var lat := float(tb[0]) * 1.1
			var tx := pt.x + cos(yaw) * lat
			var tz := pt.z - sin(yaw) * lat
			var fx := {}
			if has(3): fx.pin = 1.2
			if has(4): fx.chainOnHit = {"n": 2, "frac": 0.35, "r": 7}
			Cb.fire({"kind": "spear", "scl": 2.8, "x": m.x, "y": m.y, "z": m.z, "tx": tx, "ty": pt.y + 0.6, "tz": tz, "speed": 150.0, "dmg": dmg * per, "dtype": "pierce", "src": src, "pierce": 999, "range": far,
				"radius": 1.1 if alt(4) else 0.7, "splash": 2.8 if has(5) else 0.0, "splash_frac": 0.6, "st": {}, "fx": fx, "manual": true, "tracer": [2.4, 3.2, 5] if has(4) else [4, 3.4, 2.2], "trail": "zap" if has(4) else null})
			KsU.fx(&"muzzle", [m.x, m.y, m.z, sx, 0.1, sz, 3, [3.4, 2.8, 1.8]])
		KsU.fx(&"sparks", [w.x, w.y + 0.6, w.z, 10, 6, [3.4, 2.6, 1.2], 0.35, 0.08])
		KsU.sfx("ballista", {"possessed": true})
		for t in synced:
			var us: Variant = KsU.g(t, &"units")
			if not (us is Array): continue
			var k := 0
			for u in us:
				if KsU.g(u, &"dead", false) or k >= 4: continue
				k += 1
				var a := randf() * TAU
				var r := randf() * 3.5
				var x := pt.x + cos(a) * r
				var z := pt.z + sin(a) * r
				var ux := KsU.f(u, &"x")
				var uz := KsU.f(u, &"z")
				var uy := KsU.f(u, &"y", KsU.ground_y(ux, uz))
				_after(0.05 + 0.06 * k, func(): Cb.fire({"kind": "spear", "x": ux, "y": uy + 1.8, "z": uz, "tx": x, "ty": KsU.ground_y(x, z), "tz": z, "speed": 34.0, "arc": 1.3, "shell": true, "dmg": dmg * 0.1, "dtype": "pierce", "src": t, "splash": 1.6, "st": {}}))
	flash = 1.0

## the thunder spire on its own (tier III+): a modest bolt at the nearest ram, every few seconds
func auto_zap() -> void:
	var b := B()
	if not b or not b.active: return
	var w := weapon_world()
	var e: Variant = Enemies.find(0, 0, C().outer_r() + CASTLE_REACH, "close", {"detect": true})
	if not e: return
	src.muzzle_x = w.x; src.muzzle_y = w.y; src.muzzle_z = w.z
	KsU.fx(&"bolt", [w.x, w.y + 1.0, w.z, e.x, e.y + float(e.def.get("center", 0.6)), e.z, [1.6, 2.6, 4.2], 0.14, 0.2, 2])
	KsU.combat().chain(src, e, 3, power() * 0.18, 7.0, 0.8, "magic", {}, {}, true)
	if randf() < 0.5: KsU.sfx("zap", {"x": e.x, "z": e.z})

# ------------------------------------------------------------------------------------------------- Z: your own rifle (batch 39/40/50)
## the spear line ends in the Rifled Long Gun and the Clockwork Sniper: from the keep you always fire its gun forms (the Bayonet
## Arquebus at the least), at the power your spear line has earned
func rifle_gun() -> Dictionary:
	var A := KsU.node("Arms")
	var si := maxi(1, int(A.top_idx("spear"))) if A else 1
	var stages: Array = KsData.table("arms_paths").spear.stages
	return {"k": "spear", "si": mini(si, stages.size() - 1), "ST": stages[mini(si, stages.size() - 1)]}

func _form_pow(k: String, si: int) -> float:
	var S: Dictionary = KsData.table("arms_paths")[k].stages[si]
	var K: Array = KsData.table("ranged_k").get(k, [])
	var kk: float = float(K[si]) if si < K.size() else 1.0
	var aoe := 1.0 + 0.6 * (float(S.splash) if S.get("splash") else (float(S.get("burst", 0)) * 0.35 if S.get("spin") else RANGED_BURST.r * RANGED_BURST.frac))
	var pc := 1.0 + 0.24 * minf(8.0, float(S.get("pierce", 1)) - 1.0)
	return float(S.get("dmg", 1)) * kk * float(S.get("rate", 1)) * float(S.get("n", 1)) * aoe * pc * (1.35 if S.get("bleed") or S.get("burn") else 1.0)

## V6.2 Arms.rangedStats(k, ST) for the form si (prestige past level 24 included)
func rifle_stats(k: String, si: int, ST: Dictionary) -> Dictionary:
	var A := KsU.node("Arms")
	var lv: float = A.lv_e(k) if A else 0.0
	var top: int = A.top_idx(k) if A else 0
	var L := minf(lv, 24.0)
	var within := L - top * 5.0
	var x := maxf(0.0, lv - 24.0)
	var PL: Dictionary = KsData.table("arms_plus")
	var g := func(a: Array) -> float: return 1.0 + minf(float(a[1]), float(a[0]) * x)
	var P := {"dmg": pow(ARMS_LV_G, x), "rate": g.call(PL.rate), "range": g.call(PL.range), "splash": g.call(PL.splash), "speed": g.call(PL.speed), "pierce": floorf(x / float(PL.pierceEvery))} if x > 0.0 else {"dmg": 1.0, "rate": 1.0, "range": 1.0, "splash": 1.0, "speed": 1.0, "pierce": 0.0}
	var mul: float = (1.0 + 0.07 * within + 0.04 * L) * float(P.dmg)
	var eq: float = _form_pow(k, top) / _form_pow(k, si) if si != top else 1.0
	var K: Array = KsData.table("ranged_k").get(k, [])
	var kk: float = float(K[si]) if si < K.size() else 1.0
	return {"mul": mul, "dmg": float(ST.dmg) * mul * eq * kk, "rate": float(ST.rate) * (1.0 + 0.03 * within) * P.rate, "range": minf(INF_RANGE, float(ST.get("range", 50)) * P.range),
		"splash": float(ST.splash) * P.splash if ST.get("splash") else 0.0, "speed": float(ST.get("speed", 60)) * P.speed, "pierce": mini(999, int(ST.get("pierce", 1)) + int(P.pierce))}

func toggle_rifle() -> void:
	var A := KsU.node("Arms")
	if not rifle and not (A and A.has("spear")): KsU.sfx("deny"); return   # batch 40: the spear line must be found first
	rifle = not rifle; rifle_cd = 0.25
	var G := rifle_gun()
	var col: String = str(KsData.table("arms_paths").spear.get("col", "#ffd27a"))
	KsU.sfx("breechLoad" if rifle else "select", {"possessed": true})
	var H := KsU.node("Hud")
	if H and H.has_method("note"):
		H.note(("[ico=%s] [b]%s[/b] from the keep · [key]Z[/key] back to the %s" % [G.ST.get("ico", ""), G.ST.name, def().get("name", "keep")]) if rifle else ("%s · [key]Z[/key] your own gun" % def().get("name", "keep")), col)
	if not rifle: _scope_on(false)

func rifle_update(dt: float, pt: Vector3, fire_now := false) -> void:
	var G := rifle_gun(); var ST: Dictionary = G.ST
	var RS := rifle_stats(G.k, G.si, ST)
	rifle_cd -= dt
	charge = clampf(1.0 - rifle_cd * RS.rate, 0.0, 1.0) if rifle_cd > 0.0 else 1.0
	charging = fire_now or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Cam.view_off())
	if charging and rifle_cd <= 0.0:
		rifle_cd = 1.0 / RS.rate
		var ey := eye(); var m := Vector3(ey.x, ey.y - 0.35, ey.z)
		var e: Variant = aim_target
		var tx := pt.x; var ty := pt.y; var tz := pt.z
		if KsU.alive(e):
			var lp: Vector3
			if e.get("path") != null and not e.boss: lp = KsU.combat().lead(e, m.x, m.y, m.z, RS.speed * 1.3)
			else: lp = Vector3(e.x, e.y + float(e.def.get("center", 0.6)) * e.scale, e.z)
			tx = lp.x; ty = lp.y; tz = lp.z
		if ST.get("shell"): ty = KsU.ground_y(tx, tz)
		var cap := KsU.node("Captain")
		var dmg: float = float(cap.dmg_base if cap else 24.0) * RS.dmg * AIM_BONUS * KEEP_RIFLE.k
		var n := int(ST.get("n", 1)); var l := KsU.hyp(tx - m.x, tz - m.z)
		if l == 0.0: l = 1.0
		var csrc: Variant = cap.src if cap else src
		for i in n:
			var sp := (i - (n - 1) / 2.0) * 0.9; var rx := (tz - m.z) / l; var rzz := -(tx - m.x) / l
			KsU.combat().fire({"kind": ST.kind, "scl": ST.get("scl", 1.0), "x": m.x, "y": m.y, "z": m.z, "tx": tx + rx * sp, "ty": ty, "tz": tz + rzz * sp,
				"speed": RS.speed * 1.3, "pierce": RS.pierce, "dmg": dmg, "dtype": ST.get("dtype", "blast" if ST.get("splash") else "pierce"), "src": csrc,
				"range": INF_RANGE, "splash": RS.splash, "manual": true, "shell": bool(ST.get("shell", false)), "arc": ST.get("arc", 1.0),
				"spread": float(ST.get("spread", 0.0)) * 0.4, "trail": "krocket" if ST.get("rocket") else null, "fx": {"rocketBoom": true} if ST.get("rocket") else {},
				"tracer": ([0.5, 2.4, 3.2] if ST.get("cyber") else [3.2, 2.6, 1.6]) if ST.kind == "bullet" else null, "st": {"shred": float(ST.shred)} if ST.get("shred") else {}, "wave": ST.get("wave")})
		KsU.fx(&"muzzle", [m.x, m.y, m.z, (tx - m.x) / l, 0, (tz - m.z) / l, 2.6 if ST.get("scope") else 1.8])
		KsU.sfx(str(ST.get("sfx", "rifle")), {"possessed": true})
		KsU.call_sys("Cam", &"shake", [0.14 if ST.get("scope") else 0.08])
		if e != null and not KsU.alive(e): KsU.call_sys("FootHud", &"hit", [])
	var G2 := KsU.node("Game")
	_scope_on(bool(ST.get("scope", false)) and zoom > 0.6 and not (G2 and G2.get("paused")))

## the scope's black ring and cross hairs (V6.2 .kscope), drawn on the keep's HUD layer
func _scope_on(on: bool) -> void:
	if not on:
		if _scope: _scope.visible = false
		return
	if not _hud: return
	if not _scope or not is_instance_valid(_scope):
		_scope = Control.new(); _scope.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_scope.draw.connect(func():
			var sz := _scope.size; var c := sz * 0.5; var r := minf(sz.x, sz.y) * 0.42
			var blk := Color(0, 0, 0, 0.92)
			_scope.draw_rect(Rect2(0, 0, c.x - r, sz.y), blk); _scope.draw_rect(Rect2(c.x + r, 0, sz.x - c.x - r, sz.y), blk)
			_scope.draw_rect(Rect2(c.x - r, 0, 2 * r, c.y - r), blk); _scope.draw_rect(Rect2(c.x - r, c.y + r, 2 * r, sz.y - c.y - r), blk)
			for q in 4:   # fill the corners between the square and the circle
				var pts := PackedVector2Array()
				var a0 := q * PI / 2.0
				var corner := c + Vector2(cos(a0 + PI / 4.0), sin(a0 + PI / 4.0)) * r * 1.4143
				pts.append(corner)
				for j in 17: var a := a0 + j * (PI / 2.0) / 16.0; pts.append(c + Vector2(cos(a), sin(a)) * r)
				_scope.draw_colored_polygon(pts, blk)
			_scope.draw_arc(c, r, 0, TAU, 96, Color(0, 0, 0, 1), 6.0)
			var lc := Color(0.05, 0.05, 0.05, 0.85)
			_scope.draw_line(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), lc, 1.5); _scope.draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y + r), lc, 1.5)
			_scope.draw_circle(c, 2.5, Color(1, 0.3, 0.2, 0.9))
			KsScope.draw_tag(_scope, c, fov_now))
		_hud.add_child(_scope); _hud.move_child(_scope, 0)
	_scope.visible = true; _scope.queue_redraw()

## the view goes to a tower or the castle (Cam): the crosshair and the scope don't come along
func view_away(k: float) -> void: if _hud: _hud.visible = k < 0.02

# ------------------------------------------------------------------------------------------------- HUD (plain: crosshair, reload, name)
func _build_hud() -> void:
	_destroy_hud()
	if DisplayServer.get_name() == "headless": return
	_hud = CanvasLayer.new(); _hud.layer = 12
	var root := Control.new(); root.theme = Kit.theme; root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(root)
	var ch := Control.new(); ch.set_anchors_and_offsets_preset(Control.PRESET_CENTER)   # the tower view's crosshair
	ch.draw.connect(func():
		var c := Color("#fff4dc")
		ch.draw_arc(Vector2.ZERO, 11, 0, TAU, 28, Color(c, 0.9), 1.8, true)
		for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]: ch.draw_line(d * 15, d * 24, Color(c, 0.9), 1.8, true)
		ch.draw_circle(Vector2.ZERO, 1.8, c))
	root.add_child(ch)
	_hud_bar = ColorRect.new(); _hud_bar.color = Color(def().get("col", "#ffffff"))
	root.add_child(_hud_bar)
	_hud_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER); _hud_bar.position += Vector2(-40, 36); _hud_bar.size = Vector2(80, 5)
	_hud_lbl = Kit.on_world(Kit.label("", 18, Kit.PAPER))
	_hud_lbl.anchor_left = 0.5; _hud_lbl.anchor_right = 0.5; _hud_lbl.anchor_top = 1; _hud_lbl.anchor_bottom = 1
	_hud_lbl.offset_left = -400; _hud_lbl.offset_right = 400; _hud_lbl.offset_top = -70; _hud_lbl.offset_bottom = -36
	_hud_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hud_lbl)
	add_child(_hud)

func _destroy_hud() -> void:
	if _hud: _hud.queue_free()
	_hud = null

func _update_hud() -> void:
	if not _hud: return
	_hud_bar.size.x = 80.0 * charge
	if rifle:
		_hud_lbl.text = "%s  ·  Z back to the %s" % [rifle_gun().ST.name, def().get("name", "keep")]
		return
	var br: Variant = def().get("br")
	var word: String = {"A": "barracks", "B": "shrines", "C": "turrets"}.get(br, "towers")
	_hud_lbl.text = "%s  %s  ·  %s" % [tier_name(), "◆".repeat(tier()) + "◇".repeat(5 - tier()), ("%d %s synced" % [synced.size(), word]) if synced.size() else "No %s yet" % word]
