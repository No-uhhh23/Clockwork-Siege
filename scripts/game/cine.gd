class_name KsCine
extends CanvasLayer
## V6.2 batch 35 CINEMATICS (game.js Cine + BreachCine): the letterbox bars, and the castle's fall. When the castle's gate breaks
## (Battle.defeat with no `final`), Battle goes to state "breach" and hands over here: the fight runs on in slow motion while the
## camera glides to just outside the breach and pushes in, the nearest foes pour in through the gap, dust and fire roll out; after
## 5.6 s Battle.defeat({final}) shows the results. A captain out of hearts gets a 2.4 s slow-motion moment the same way.
## Bots and the title's attract battle end at once (Battle checks Game.bot / attract). Reached as Game.cine.

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")
@warning_ignore("shadowed_global_identifier") const Nb := preload("res://scripts/meta/nb.gd")

var on := false
var t := 0.0
var dur := 5.6
var mode := "castle"
var why: Variant = null
var list: Array = []
var B: Dictionary = {}
var fx_t := 0.0
var last_hit_a := atan2(2.0, 1.0)
var c0 := Vector3.ZERO
var l0 := Vector3.ZERO
var _bars: Array[ColorRect] = []
var _bars_k := 0.0
var _bars_on := false

func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.anchor_right = 1.0
		if i == 1: r.anchor_top = 1.0; r.anchor_bottom = 1.0
		add_child(r); _bars.append(r)
	_bars_apply()
	Bus.on("castleHit", func(_e = null, _d = null, a = null): if a != null: last_hit_a = float(a))

## the letterbox (V6.2 Cine.bars): the HUD steps aside while it is up
func bars(v: bool) -> void:
	if not v and _hid:   # (also when the picture is cut short: back to the title, a new battle)
		if is_instance_valid(_hid): _hid.visible = true
		_hid = null
	_bars_on = v
	var dev: Variant = get_parent().get("dev")
	if dev and dev.get("chip"): dev.chip.visible = not v   # (no button on the film)
	Nb.do("Hud", "show_hud", [not v and bool(Nb.v("Battle", "active", false)) and not bool(Nb.v("Battle", "attract", false))])

func _bars_apply() -> void:
	var h := 0.11 * _bars_k * float(get_viewport().get_visible_rect().size.y) if is_inside_tree() else 0.0
	_bars[0].offset_bottom = h
	_bars[1].offset_top = -h
	for b in _bars: b.visible = h > 0.5

func start(mode_: String, why_: Variant) -> void:
	on = true; t = 0.0; mode = mode_; why = why_; list = []; fx_t = 0.0
	var G := get_parent()
	if Nb.v("UI", "choice_open", false): Nb.do("UI", "close_choice")
	if Nb.v("UI", "pause_open", false): Nb.do("UI", "close_pause")
	G._leave_controls()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Nb.do("Music", "defeat")
	if mode == "hearts":
		dur = 3.0   # (CapRescue films it: the village comes, too late)
		var Kh := Nb.node("Cam")
		if Kh: Kh.mode = "cine"
		G.slow_mo(2.2, 0.3, true)
		bars(true)
		return
	dur = 5.6
	var Cs: Object = Nb.node("Battle").castle()
	var wr: float = (Cs.wall_r() if Cs.has_method("wall_r") else float(Cs.get("R_WALL") if Cs.get("R_WALL") != null else 9.6)) - 0.6
	var a := last_hit_a
	var bx := cos(a) * wr; var bz := sin(a) * wr
	var by: float = KsU.ground_y(bx * 1.08, bz * 1.08)
	B = {"x": bx, "y": by, "z": bz, "a": a, "wr": wr, "top": by + float(Cs.get("wall_h") if Cs.get("wall_h") != null else 4.0), "ox": cos(a), "oz": sin(a)}
	burst(1.0)
	Nb.do("Sfx", "play", ["gateBreak", {"possessed": true}]); Nb.do("Sfx", "play", ["boomBig", {"x": bx, "z": bz, "possessed": true}])
	get_tree().create_timer(0.65).timeout.connect(func(): if on: Nb.do("Sfx", "play", ["defeatSting"]))
	Nb.do("Cam", "shake", [0.9])
	# the nearest foes pour in through the breach
	var near := []
	for e in Nb.v("Enemies", "list", []):
		if e.alive and not e.kite and not e.boss and Vector2(e.x - bx, e.z - bz).length() < 36.0: near.append(e)
	near.sort_custom(func(p, q): return Vector2(p.x - bx, p.z - bz).length() < Vector2(q.x - bx, q.z - bz).length())
	var tx := -sin(a); var tz := cos(a)
	for i in mini(28, near.size()):
		var e = near[i]
		var lat := (randf() - 0.5) * 3.2; var in_r := wr - 2.5 - randf() * 1.5; var deep := wr * (0.15 + randf() * 0.45); var da := a + (randf() - 0.5) * 1.1
		var pts := [Vector2(e.x, e.z), Vector2(cos(a) * (wr + 2.2) + tx * lat, sin(a) * (wr + 2.2) + tz * lat),
			Vector2(cos(a) * in_r + tx * lat * 0.6, sin(a) * in_r + tz * lat * 0.6), Vector2(cos(da) * deep, sin(da) * deep)]
		var segs := []; var L := 0.0
		for k in pts.size() - 1:
			var l: float = (pts[k + 1] - pts[k]).length(); segs.append(l); L += l
		e.untargetable = true
		list.append({"e": e, "pts": pts, "segs": segs, "L": L, "s": 0.0, "v": clampf(float(e.def.get("speed", 3)) * 1.6, 3.6, 8.5) * (0.85 + randf() * 0.3), "delay": i * 0.09 + randf() * 0.1})
	var K := Nb.node("Cam")
	if K: K.mode = "cine"
	var cam: Camera3D = G.camera
	if cam == null: return
	c0 = cam.global_position
	l0 = cam.global_position - cam.global_transform.basis.z * 20.0
	G.slow_mo(1.8, 0.35, true)
	Nb.do("Hud", "banner", ["", "The walls are breached", "The castle has fallen", "fall"])
	bars(true)

func burst(k: float) -> void:
	if B.is_empty(): return
	var sx: float = B.x * 1.04; var sz: float = B.z * 1.04; var y: float = B.y + 1.2
	for i in roundi(5 * k): KsU.fx(&"smoke", [sx + randf_range(-2, 2), y + randf() * 2, sz + randf_range(-2, 2), 4, 2.6, [0.55, 0.5, 0.45], 0.7, 3.5, 2.2])
	KsU.fx(&"fire", [sx, y, sz, 3 * k, 1.6, 1.2])
	KsU.fx(&"glow", [sx, y + 1, sz, 6 * k, [4, 1.8, 0.6], 0.5])
	Bus.emit("fx", "slam", {"x": sx, "y": y, "z": sz, "r": 3.0 * k, "lv": 1})

## per frame from Game: real seconds and the frame's game seconds (slowed)
func update(real_dt: float, dt: float) -> void:
	_bars_k = move_toward(_bars_k, 1.0 if _bars_on else 0.0, real_dt * 3.0)
	_bars_apply()
	if not on: return
	t += real_dt
	if mode == "castle" and not B.is_empty():
		for q in list:
			var e = q.e
			if not e.alive: continue
			q.delay -= dt
			if q.delay > 0: continue
			q.s = minf(q.L, q.s + q.v * dt)
			var s: float = q.s; var k := 0
			while k < q.segs.size() - 1 and s > q.segs[k]: s -= q.segs[k]; k += 1
			var f: float = minf(1.0, s / q.segs[k]) if q.segs[k] > 0 else 1.0
			var A: Vector2 = q.pts[k]; var Bp: Vector2 = q.pts[k + 1]
			var p := A.lerp(Bp, f)
			if q.s < q.L: e.yaw = KsU.ang_approach(e.yaw, atan2(Bp.x - A.x, Bp.y - A.y), dt * 10)
			e.x = p.x; e.z = p.y; e.y = KsU.ground_y(p.x, p.y); e.pitch = 0.0; e.at_wall = false; e.thrust_t = 0.0; e.v = q.v if q.s < q.L else 0.0
		fx_t -= dt
		if fx_t <= 0: fx_t = 0.35; burst(0.35)
		var e1 := _in_out_cubic(clampf(t / 1.3, 0, 1)); var e2 := smoothstep(1.3, dur, t)
		var ox: float = B.ox; var oz: float = B.oz; var tx := -oz; var tz := ox
		var p1 := Vector3(B.x + ox * 13 + tx * 7, B.top + 5, B.z + oz * 13 + tz * 7)
		var p2 := Vector3(B.x + ox * 7.5 + tx * 3.2, B.top + 2.6, B.z + oz * 7.5 + tz * 3.2)
		p1 = p1.lerp(p2, e2)
		var look := Vector3(B.x - ox * 3, B.y + 1.4, B.z - oz * 3)
		var cam: Camera3D = get_parent().camera
		if cam == null: return
		cam.global_position = c0.lerp(p1, e1)
		var lk := l0.lerp(look, e1)
		if cam.global_position.distance_to(lk) > 0.01: cam.look_at(lk)
		cam.fov = lerpf(cam.fov, 52.0, minf(1.0, real_dt * 3))
		_clear_view(cam, lk)
	if t >= dur:
		on = false
		bars(false)
		var K := Nb.node("Cam")
		if K and K.mode == "cine" and mode != "hearts": K.mode = "strategic"   # (the last heart: the results stand over that picture)
		Nb.do("Battle", "defeat", [{"final": true, "why": why}])

## the breach is what the picture is about: the captain steps out of it while he would stand nearer to the camera than the gap
var _hid: Node3D = null
func _clear_view(cam: Camera3D, lk: Vector3) -> void:
	var rig = Nb.v("Captain", "rig")
	var g = rig.get("root") if rig else null   # (his body's own switch, rig.g, is thrown every frame)
	if not (g is Node3D) or not is_instance_valid(g): return
	var at: Vector3 = rig.g.global_position + Vector3.UP * 1.0; var c := cam.global_position
	var ahead := (at - c).dot((lk - c).normalized())
	var blocks: bool = t > 0.35 and (at.distance_to(c) < 3.0 or (ahead > 0.0 and ahead < lk.distance_to(c) * 0.75))   # (once the camera is swinging away from him)
	if blocks: g.visible = false; _hid = g
	elif _hid: _hid.visible = true; _hid = null

static func _in_out_cubic(x: float) -> float:
	return 4 * x * x * x if x < 0.5 else 1 - pow(-2 * x + 2, 3) / 2
