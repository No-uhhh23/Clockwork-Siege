extends Node
## Autoload `Cam`: the camera rig (V6.2 section 08 CAMERA, game.js 9643-9884), ported 1:1.
## Modes: "strategic" (the map view: arrows / edge-pan / right-drag pan, middle-drag or Z/X turn, PageUp/Down tilt, wheel zoom),
## "fly" (a cinematic arc between two poses), "external" (someone else drives the camera: the captain, a tower, a cine).
## On top of any mode: glide_from (seamless mode changes), show_tower / show_spot (the slow close-up circle behind the upgrade
## cards), shake (with fatigue and distance falloff) and push (a directional knock that springs back).
## Each frame call Cam.frame(dt, allow_input) (V6.2 Game.frame order: unshake, fly/strategic, glide, show, shake); by default
## Cam runs itself in _process unless `manual` is set.

const DEG := PI / 180.0
const SHAKE := {"cap": 1.0, "far": 60.0, "load": 5.0}

var camera: Camera3D
var manual := false                # true: the game loop calls frame() itself
var allow_input := true
var shake_setting: float:          # SAVE.settings.shake, read live
	get: return float(Save.settings().get("shake", 1.0))
var edge_pan: bool:                # SAVE.settings.edgePan, read live
	get: return bool(Save.settings().get("edgePan", false))
var mode := "strategic"            # strategic | external | fly
var tx := 0.0; var tz := 0.0; var dist := 84.0; var pitch := 52.0 * DEG; var yaw := 0.0; var gpitch := 52.0 * DEG
var gtx := 0.0; var gtz := 0.0; var gdist := 84.0; var gyaw := 0.0
var min_dist := 24.0; var max_dist := 135.0; var min_pitch := 16.0 * DEG; var max_pitch := 74.0 * DEG
var fov := 42.0
var shake_amp := 0.0; var shake_t := 0.0; var shake_load := 0.0
var fly = null
var glide = null
var show = null
var pu := {"x": 0.0, "y": 0.0, "z": 0.0, "vx": 0.0, "vy": 0.0, "vz": 0.0}
var _shk := Vector3.ZERO
var _wheel := 0.0
var _mdrag := Vector2.ZERO
var _btn := {}
var _drag_dist := 0.0

## The camera Cam drives; made (and added to the current scene) on first use unless you hand one over.
func attach(cam: Camera3D = null) -> Camera3D:
	if cam == null:
		cam = Camera3D.new()
		cam.name = "Cam"
		var t := get_tree()
		(t.current_scene if t.current_scene else t.root).add_child(cam)
	camera = cam
	camera.fov = fov
	camera.near = 0.1
	camera.far = 6000.0
	camera.current = true
	return cam

## Cam runs in two parts round whoever else drives the view (the captain, a tower, the keep, a cinematic; all in their own
## _process): first the map view, then, after them, the glide, the close-up circle and the shake on top of what they set
## (V6.2's order). In one part the captain wrote over the close-ups, which then circled half-way between him and the foe.
class _Late extends Node:
	var cam: Node
	func _process(dt: float) -> void:
		if get_tree().paused: cam._late_paused(dt)
		else: cam._late(dt)

func _ready() -> void:
	var l := _Late.new(); l.name = "CamLate"; l.cam = self
	l.process_priority = 150   # after the keep's view (100)
	l.process_mode = Node.PROCESS_MODE_ALWAYS   # (a tower's menu stops time, and the view must still go to the tower)
	add_child(l)

func _live() -> bool: return not manual and camera != null and is_instance_valid(camera)

func _process(dt: float) -> void:
	if _live():
		unshake()
		if mode == "fly": update_fly(dt)
		elif mode == "strategic": update_strategic(dt, allow_input)
		elif mode == "castle": update_castle(dt)
	_wheel = 0.0; _mdrag = Vector2.ZERO

func _late(dt: float) -> void:
	if not _live(): return
	update_glide(dt)
	_base = camera.transform; _base_fov = camera.fov
	update_show(dt)
	if film.is_valid(): film.call(camera); Captain.view_away(1.0); Keep.view_away(1.0)
	apply_shake(dt)

## a titan's entrance (TitanFilm): the whole view is its own, from the first frame to the last
var film := Callable()
var photo := false                 # the photo mode has the view (KsPhoto)

## A tower's menu or cards are up and time stands still: nobody else moves the camera, so the close-up runs on alone, over the view it
## left from (else the lerp would start from its own last frame). Any other close-up waits with the world, as before.
var _base := Transform3D(); var _base_fov := 42.0
func _late_paused(dt: float) -> void:
	if photo or not _live() or show == null or not show.get("menu", false) or mode == "fly": return
	_shk = Vector3.ZERO
	camera.transform = _base; camera.fov = _base_fov
	update_show(minf(dt / maxf(0.01, Engine.time_scale), 0.05))   # (the clock of the menu, not of the game's speed)
	World.view_moved()

func _physics_process(_dt: float) -> void:
	if _live(): unshake()   # a step's shots go where you aim, not where the last frame's shake pointed

func frame(dt: float, input_ok := true) -> void:
	unshake()
	if mode == "fly":
		update_fly(dt)
	elif mode == "strategic":
		update_strategic(dt, input_ok)
	elif mode == "castle":
		update_castle(dt)
	update_glide(dt)
	update_show(dt)
	apply_shake(dt)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed: _wheel -= 120.0
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed: _wheel += 120.0
		else:
			_btn[e.button_index] = e.pressed
			if e.pressed: _drag_dist = 0.0
	elif e is InputEventMouseMotion:
		_mdrag += e.relative
		_drag_dist += e.relative.length()

func reset(x := 0.0, z := 2.0) -> void:
	tx = x; gtx = x; tz = z; gtz = z
	dist = 84.0; gdist = 84.0; yaw = 0.0; gyaw = 0.0; pitch = 52.0 * DEG; gpitch = pitch
	mode = "strategic"

## camera-relative ground axes
func fwd() -> Vector2: return Vector2(-sin(yaw), -cos(yaw))
func right() -> Vector2: return Vector2(cos(yaw), -sin(yaw))
func focus(x: float, z: float, d := 0.0) -> void:
	gtx = x; gtz = z
	if d: gdist = clampf(d, min_dist, max_dist)

static func _damp(a: float, b: float, rate: float, dt: float) -> float:
	return lerpf(a, b, 1.0 - exp(-rate * dt))

func update_strategic(dt: float, input_ok: bool) -> void:
	if input_ok:
		var sp := 26.0 * (dist / 70.0) * dt
		var mx := 0.0; var mz := 0.0
		# WASD belongs to the captain; the arrow keys (and right-drag, the minimap) move the view
		if Input.is_physical_key_pressed(KEY_UP): mz += 1
		if Input.is_physical_key_pressed(KEY_DOWN): mz -= 1
		if Input.is_physical_key_pressed(KEY_LEFT): mx -= 1
		if Input.is_physical_key_pressed(KEY_RIGHT): mx += 1
		var vp := camera.get_viewport()
		var vs := vp.get_visible_rect().size
		if edge_pan and DisplayServer.window_is_focused():
			var mp := vp.get_mouse_position()
			if mp.x < 6: mx -= 1
			elif mp.x > vs.x - 6: mx += 1
			if mp.y < 6: mz += 1
			elif mp.y > vs.y - 6: mz -= 1
		var f := fwd(); var r := right()
		gtx += (f.x * mz + r.x * mx) * sp; gtz += (f.y * mz + r.y * mx) * sp
		if _btn.get(MOUSE_BUTTON_RIGHT, false) and _mdrag != Vector2.ZERO and _drag_dist > 6:
			var k := dist / vs.y * 1.25
			gtx -= r.x * _mdrag.x * k; gtz -= r.y * _mdrag.x * k
			gtx += f.x * _mdrag.y * k / sin(pitch); gtz += f.y * _mdrag.y * k / sin(pitch)
		if _btn.get(MOUSE_BUTTON_MIDDLE, false):
			gyaw -= _mdrag.x * 0.006
			gpitch = clampf(gpitch + _mdrag.y * 0.004, min_pitch, max_pitch)
		if Input.is_physical_key_pressed(KEY_PAGEUP): gpitch = clampf(gpitch - dt * 0.9, min_pitch, max_pitch)
		if Input.is_physical_key_pressed(KEY_PAGEDOWN): gpitch = clampf(gpitch + dt * 0.9, min_pitch, max_pitch)
		if Input.is_physical_key_pressed(KEY_Z): gyaw += dt * 1.6
		if Input.is_physical_key_pressed(KEY_X): gyaw -= dt * 1.6
		if _wheel != 0.0:
			gdist = clampf(gdist * pow(1.0012, _wheel), min_dist, max_dist)
	# keep the target over the battlefield (looser when zoomed in)
	var zf := clampf(inverse_lerp(max_dist, min_dist, gdist), 0.0, 1.0)
	var lim := 36.0 + zf * 34.0
	var gr := Vector2(gtx, gtz).length()
	if gr > lim:
		gtx *= lim / gr; gtz *= lim / gr
	tx = _damp(tx, gtx, 10, dt); tz = _damp(tz, gtz, 10, dt)
	dist = _damp(dist, gdist, 9, dt)
	yaw = _damp(yaw, gyaw, 10, dt)
	pitch = _damp(pitch, gpitch, 10, dt)
	var ty: float = World.height(tx, tz) * 0.5 if World.built_ok else 0.0
	var p := maxf(min_pitch, lerpf(pitch, pitch - 8.0 * DEG, zf))
	camera.position = Vector3(tx + sin(yaw) * cos(p) * dist, ty + sin(p) * dist, tz + cos(yaw) * cos(p) * dist)
	camera.look_at(Vector3(tx, ty, tz), Vector3.UP)
	set_fov(fov)

## THE CASTLE MENU's view: the castle from the side he came in on, left of the panel, turning very slowly; with a tower picked in the
## tower bar the view goes to that tower. Nothing to steer: it is a menu, not a map.
var _cv := {}
func castle_view(from_a: float) -> void:
	mode = "castle"; fly = null
	_cv = {"a": from_a, "tg": null, "p": null}

func update_castle(dt: float) -> void:
	if _cv.is_empty(): castle_view(0.0)
	var s: Variant = Hud.sel
	var tg: Object = s if s is Object and s.get("form") else null
	if not is_same(tg, _cv.tg):   # another subject: ease over to it
		_cv.tg = tg
		if tg != null: _cv.ta = atan2(tg.x, tg.z)
		glide_from(camera.global_position, camera.global_position - camera.global_basis.z * 10.0, 0.45)
	_cv.a += dt * 0.025
	var c: Vector3; var r: float; var h: float; var a: float; var lift: float
	if tg != null:
		h = float(tg.model.get("topY", 8.0)) if tg.get("model") is Dictionary and not tg.model.is_empty() else 8.0
		c = Vector3(tg.x, tg.y + h * 0.5, tg.z); r = 15.0 + h * 1.1; a = _cv.ta; lift = 0.5   # from outside, the castle behind it
	else:
		h = maxf(8.0, float(Castle.top)); c = Vector3(0, float(Castle.y) + h * 0.42, 0)
		r = maxf(Castle.wall_r() * 2.5, h * 1.55) + 6.0; a = _cv.a; lift = 0.42
	var eye := c + Vector3(sin(a) * cos(lift), sin(lift), cos(a) * cos(lift)) * r
	if World.built_ok: eye.y = maxf(eye.y, World.height(eye.x, eye.z) + 3.0)
	var right_ := Vector3(cos(a), 0, -sin(a))
	camera.position = eye
	camera.look_at(c + right_ * r * 0.13, Vector3.UP)   # the subject sits left of the middle, clear of the panel
	set_fov(46.0)
	tx = c.x; tz = c.z; yaw = a; gyaw = a   # (the minimap and the ears follow)

func set_fov(f: float) -> void:
	if absf(camera.fov - f) > 0.01:
		camera.fov = f

## GLIDE: control is yours at once; the camera eases from where it was into whatever the new mode wants (out-cubic).
func glide_from(from_pos: Vector3, from_look: Vector3, dur := 0.5, arc := 0.0) -> void:
	var b := Basis.looking_at(from_look - from_pos, Vector3.UP)
	glide = {"a": from_pos, "qa": b.get_rotation_quaternion(), "t": 0.0, "dur": maxf(0.15, dur), "arc": arc, "fov": camera.fov}
	fly = null

func update_glide(dt: float) -> void:
	var g = glide
	if g == null: return
	g.t += minf(dt, 0.05)
	var k := clampf(g.t / g.dur, 0.0, 1.0)
	if k >= 1.0 or show != null:
		glide = null; return
	var e := 1.0 - pow(1.0 - k, 3.0)
	var P := camera.position; var Q := camera.quaternion
	camera.position = _over_land((g.a as Vector3).lerp(P, e) + Vector3(0, sin(k * PI) * g.arc, 0))
	camera.quaternion = (g.qa as Quaternion).slerp(Q, e)
	camera.fov = lerpf(g.fov, camera.fov, e)

## neither a glide's straight way nor a hard knock takes the eye under a hill
func _over_land(p: Vector3) -> Vector3:
	if World.built_ok: p.y = maxf(p.y, World.height(p.x, p.z) + 0.4)
	return p

func fly_to(from_pos: Vector3, from_look: Vector3, to_pos: Vector3, to_look: Vector3, dur: float, on_done := Callable(), arc := 6.0) -> void:
	fly = {"a": from_pos, "al": from_look, "b": to_pos, "bl": to_look, "t": 0.0, "dur": dur, "on_done": on_done, "arc": arc, "fov_a": camera.fov, "fov_b": null}
	mode = "fly"

func update_fly(dt: float) -> void:
	var f = fly
	if f == null: return
	f.t += dt
	var u := clampf(f.t / f.dur, 0.0, 1.0)
	var k := _in_out_cubic(u)
	camera.position = (f.a as Vector3).lerp(f.b, k) + Vector3(0, sin(k * PI) * f.arc, 0)
	var u2 := 2.0 * u * u if u < 0.5 else 1.0 - pow(-2.0 * u + 2.0, 2.0) / 2.0
	camera.look_at((f.al as Vector3).lerp(f.bl, u2), Vector3.UP)
	if f.fov_b != null: set_fov(lerpf(f.fov_a, f.fov_b, k))
	if f.t >= f.dur:
		fly = null
		if f.on_done.is_valid(): f.on_done.call()

static func _in_out_cubic(t: float) -> float:
	return 4.0 * t * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 3.0) / 2.0

## the slow close-up circle round a tower t (anything with x, y, z; optional `top`, the model's height) while time stands still
func show_tower(t) -> void:
	var top: float = t.get("top", t.y + 6.0) if t is Dictionary else t.y + 6.0
	var h := maxf(4.0, top - t.y)
	var c := camera.position
	var same: bool = show != null and is_same(show.t, t)   # (a spot's t is a Dictionary, a tower an Object: == between them is a script error)
	show = {"t": t, "k": show.k if show != null else 0.0, "dir": 1, "a": show.a if same else atan2(c.x - t.x, c.z - t.z),
		"r": 10.0 + h * 1.6, "cy": t.y + h * 1.15 + 3.0, "ly": t.y + h * 0.5, "fov": 46.0, "spin": 0.42, "form": true}

## the same close-up behind a tower's own menu: quicker, on a side nothing stands in front of, swaying instead of circling, and with the
## tower in the middle of what the menu leaves free. free(): the share of the screen's width left of the menu
const THE_CASTLE := {"castle": true, "x": 0.0, "y": 0.0, "z": 0.0}   # (the castle as something show_menu can show)
func show_menu(t, free: Callable) -> void:
	var was: bool = show != null and is_same(show.t, t) and show.get("menu", false)
	if was: show.dir = 1; show.hold = 0.0; show.free = free; return
	show_tower(t)
	var f := _frame_of(t)
	show.merge({"menu": true, "free": free, "r": f.x, "cy": f.y, "ly": f.z, "in_s": 0.6, "spin": 0.0, "sway": 0.0, "ox": 0.0, "side": 1.0}, true)
	show.a = _clear_side(t, show.a, f.x, f.y, f.z); show.a0 = show.a
	Castle._clear_view()   # (what steps aside for the captain on the castle's wall stands again)

func menu_shown() -> bool: return show != null and show.get("menu", false) and show.dir > 0
func end_menu() -> void: if menu_shown(): show.dir = -1; show.hold = 0.0

## how far off, how high and at what height to look, so the whole tower is in view: x = distance, y = the eye's height, z = the point looked at
func _frame_of(t) -> Vector3:
	if t is Dictionary:
		var ch := maxf(8.0, float(Castle.top)); var cy := float(Castle.y)
		var cr := maxf(Castle.outer_r() * 3.7, ch * 1.6) + 6.0
		return Vector3(cr, cy + ch * 0.45 + cr * 0.42, cy + ch * 0.42)
	var h := clampf(t.tall(), 5.0, 26.0) if t is Tower else 8.0
	return Vector3(9.0 + h * 1.35, t.y + h * 0.75 + 3.0, t.y + h * 0.5)

## the angle nearest to a from which nothing hides the tower: not the castle, another tower or a hill
func _clear_side(t, a: float, r: float, cy: float, ly: float) -> float:
	var best := a; var least := INF
	for i in 24:
		var b := a + (i + 1) / 2 * (1 if i % 2 else -1) * TAU / 24.0
		var bad := 0.0
		for sw in [-0.3, 0.0, 0.3]: bad += _hidden(t, b + sw, r, cy, ly)
		if bad <= 0.0: return b
		if bad < least: least = bad; best = b
	return best

func _hidden(t, a: float, r: float, cy: float, ly: float) -> float:
	var p := Vector2(t.x, t.z); var d := Vector2(sin(a), cos(a)); var bad := 0.0
	var gap := func(c: Vector2) -> float: return (p + d * clampf((c - p).dot(d), 0.0, r)).distance_to(c)
	if t is Dictionary: pass   # (nothing but a hill hides the castle)
	elif gap.call(Vector2.ZERO) < Castle.outer_r() + 1.0 and p.length() > Castle.outer_r() + 1.0: bad += 2.0
	if not t is Dictionary: for o in Towers.list: if not is_same(o, t) and gap.call(Vector2(o.x, o.z)) < 4.5: bad += 1.0
	if World.built_ok:
		for i in range(1, 6):
			var q := p + d * r * i / 5.0
			if World.height(q.x, q.y) > lerpf(ly, cy, i / 5.0) - 0.5: bad += 1.0; break
	return bad

## the same glide-in-and-circle on any spot: o = {x, y, z, r, cy, ly, fov, spin, center, in_s; secs = how long it circles, off = an angle it stays
## off (somebody stands there)}. With secs the circle starts and turns so that the castle, a tower, a hill, a boulder or a house never gets in between
func show_spot(o: Dictionary) -> void:
	var c := camera.position
	var a: float = o.get("a", atan2(c.x - o.x, c.z - o.z)); var spin: float = o.get("spin", 0.24); var cy: float = o.cy
	var yard: bool = o.has("secs") and o.has("off") and Vector2(o.x, o.z).length() < Castle.wall_r()
	if yard:
		# a find in the castle's courtyard: no circle fits between keep and wall. The eye goes close and looks down past his shoulder, on the side where
		# there is more room; what still stands in between dissolves (SeePast)
		o = o.duplicate(); o.r = 4.2; cy = o.ly + 3.0; a = o.off + 0.75; spin = 0.12
		var room := func(b: float) -> float: return absf(Vector2(o.x + sin(b) * o.r, o.z + cos(b) * o.r).length() - Castle.wall_r() * 0.72)
		if room.call(o.off - 0.75) < room.call(a): a = o.off - 0.75; spin = -spin
	elif o.has("secs"):
		var f := _clear_arc(o, a, spin); a = f[0]; spin = f[1]; cy = f[2]
	show = {"t": {"x": o.x, "y": o.y, "z": o.z}, "k": show.k if show != null else 0.0, "dir": 1, "a": a, "spot": o.has("secs") and not (yard and Vector2(c.x - o.x, c.z - o.z).length() < 12.0),   # (within the courtyard he may glide)
		"r": o.r, "cy": cy, "ly": o.ly, "fov": o.get("fov", 42.0), "spin": spin, "center": o.get("center", false), "in_s": o.get("in_s", 0.9), "form": true}
	if show.spot:
		for f: float in [0.0, 0.5, 1.0]:   # (it circles while the eye is on its way)
			var b: float = a + spin * show.in_s * f
			if _through(c, Vector3(o.x + sin(b) * o.r, cy, o.z + cos(b) * o.r)): show.k = 1.0; break   # (a cut: a glide would go through the castle)

## the start nearest to a, the turn and the eye's height that keep the view on o free for all of o.secs: [a, spin, cy]
func _clear_arc(o: Dictionary, a: float, spin: float) -> Array:
	const N := 72   # the circle is looked at every 5 degrees: at a few angles only, the eye went through what stood between them
	var best := [a, spin, o.cy]; var least := INF; var seen := {}
	for k: float in [1.0, 0.5, 0.2]:
		var J := maxi(1, ceili(absf(spin) * k * o.secs * N / TAU))
		for i in 24:
			var n0 := (i + 1) / 2 * (1 if i % 2 else -1) * N / 24
			for sg: int in [1, -1]:
				var bad := 0.0; var up: float = o.cy
				for j in J + 1:
					var n := posmod(n0 + j * sg * (1 if spin >= 0.0 else -1), N)
					if not seen.has(n): seen[n] = _spot_hidden(o, a + n * TAU / N)
					var h: Vector2 = seen[n]
					bad += h.x / J; up = maxf(up, h.y)
					if bad >= least: break
				if bad < least: least = bad; best = [a + n0 * TAU / N, spin * sg * k, up]
				if bad <= 0.0: return best
	return best

## x = how much stands between the spot and an eye at this angle, y = how high that eye must be to look over the castle's outer ring
func _spot_hidden(o: Dictionary, a: float) -> Vector2:
	var p := Vector2(o.x, o.z); var d := Vector2(sin(a), cos(a)); var r: float = o.r; var bad := 0.0; var up: float = o.cy
	if o.has("off") and absf(angle_difference(a, o.off)) < 0.7: bad += 3.0
	var R: float = Castle.outer_r(); var l := p.length()
	var near := clampf(-p.dot(d), 0.0, r)   # (where the line of sight comes nearest to the castle's middle)
	if (p + d * near).length() < minf(R + 1.0, l - 0.3): bad += 4.0
	elif (Castle.asc("gun") > 0 or Castle.asc("turret") > 0) and (p + d * near).length() < minf(R + 4.0, l - 0.3): bad += 2.0   # (the wall's guns reach out that far)
	if l < R + 0.6:   # he stands between the wall and the ring: over it
		var pd := p.dot(d); var out := -pd + sqrt(maxf(0.0, pd * pd - l * l + (R + 0.6) * (R + 0.6)))
		if out < r: up = clampf(o.ly + (float(Castle.y) + 3.4 - o.ly) * r / maxf(0.5, out), up, maxf(up, o.ly + r * 1.2))
	for t in Towers.list:
		var q := Vector2(t.x, t.z); var g := clampf((q - p).dot(d), 0.0, r)
		if g > 1.5 and (p + d * g).distance_to(q) < 3.6 and lerpf(o.ly, up, g / r) < t.y + 7.0: bad += 2.0
	if World.built_ok:
		for i in range(1, 6):
			var q := p + d * r * i / 5.0
			if World.height(q.x, q.y) > lerpf(o.ly, up, i / 5.0) - 0.3: bad += 1.0; break
		if World.get("solids") != null:
			var q := p + d * r; var eye: float = maxf(up, World.height(q.x, q.y) + 2.5)   # (_show_step keeps it this high over the land)
			if World.solids.cam_back(p.x, o.ly, p.y, d.x, d.y, r, (eye - o.ly) / r) < r: bad += 1.0
			if World.solids.deep(q.x, q.y, 0.3, eye) > 0.0: bad += 3.0   # (something before the foe is bad, to look from inside a house is worse)
	return Vector2(bad, up)

## does the straight way from a to b lead through the castle, a tower, a house or a boulder? (a glide would show them from inside)
func _through(a: Vector3, b: Vector3) -> bool:
	var p := Vector2(a.x, a.z); var d := Vector2(b.x, b.z) - p; var l := d.length()
	if l < 0.5: return false
	var k := clampf(-p.dot(d) / (l * l), 0.0, 1.0)
	if (p + d * k).length() < Castle.wall_r() + 0.5 and lerpf(a.y, b.y, k) < float(Castle.y) + float(Castle.top): return true
	for t in Towers.list:
		var q := Vector2(t.x, t.z); var g := clampf((q - p).dot(d) / (l * l), 0.0, 1.0)
		if (p + d * g).distance_to(q) < 2.6 and lerpf(a.y, b.y, g) < t.y + 7.0: return true
	return World.get("solids") != null and World.solids.cam_back(a.x, a.y, a.z, d.x / l, d.y / l, l, (b.y - a.y) / l) < l - 0.01

func end_show() -> void:
	if show != null: show.dir = -1

func hold_on(t, sec: float) -> bool:
	if show == null or not is_same(show.t, t): return false
	show.dir = 1; show.hold = sec
	return true

## the view is away from whoever plays, on its way there or back, for a menu or a tower that rebuilds itself: nobody shoots meanwhile. (A foe's
## close-up is not meant: the fight goes on behind it)
func view_off() -> bool: return show != null and not (show.t is Dictionary and not show.t.has("castle"))

func update_show(dt: float) -> void:
	if show == null: return
	_show_step(dt)
	var k: float = show.k if show != null else 0.0
	Captain.view_away(k); Keep.view_away(k)   # (his hands and gun hang on the camera, the keep's sights on the screen: they stay behind)

func _show_step(dt: float) -> void:
	var s = show
	if s.get("hold", 0.0) > 0.0 and s.dir > 0:
		s.hold -= dt
		s.held = s.get("held", 0.0) + dt
		if s.t is Dictionary and s.t.has("castle") and s.held > 1.0 and (Input.is_anything_pressed()): s.hold = 0.0   # (he wants to go on)
		if s.hold <= 0.0: s.dir = -1
	s.k = clampf(s.k + dt * s.dir / (s.get("in_s", 0.9) if s.dir > 0 else 0.55), 0.0, 1.0)
	if s.get("menu", false) and s.t is Tower: s.t.show_whole(s.dir > 0 or s.k > 0.5)
	if s.dir < 0 and s.get("spot", false) and s.k > 0.0 and _through(camera.position, Vector3(s.t.x + sin(s.a) * s.r, s.cy, s.t.z + cos(s.a) * s.r)): s.k = 0.0   # (and a cut back)
	if s.dir < 0 and s.k <= 0.0:
		show = null; return
	s.a += dt * s.get("spin", 0.42)
	if s.get("menu", false):
		if s.k >= 1.0: s.sway += dt
		s.a = s.a0 + sin(s.sway * 0.35) * 0.3
		var f := _frame_of(s.t)   # (it may have grown a new form meanwhile)
		s.r = _damp(s.r, f.x, 4.0, dt); s.cy = _damp(s.cy, f.y, 4.0, dt); s.ly = _damp(s.ly, f.z, 4.0, dt)
	var t = s.t
	var px: float = t.x + sin(s.a) * s.r; var pz: float = t.z + cos(s.a) * s.r
	var o := Transform3D(Basis(), Vector3(px, maxf(s.cy, (World.height(px, pz) if World.built_ok else 0.0) + 2.5), pz))
	o = o.looking_at(Vector3(t.x, s.ly, t.z), Vector3.UP)
	# look a little below the tower so it sits in the upper half, clear of the cards
	if s.get("menu", false):   # beside the menu; in the middle of the screen again while it rebuilds itself, once the menu is gone
		var open: bool = s.dir > 0 and s.get("hold", 0.0) <= 0.0
		if open: s.ox = 1.0 - clampf(float(s.free.call()), 0.2, 1.0)
		if s.dir > 0: s.side = move_toward(s.side, 1.0 if open else 0.0, dt / 0.35)
		var v := camera.get_viewport().get_visible_rect().size
		o.basis = o.basis * Basis(Vector3.UP, -atan(s.ox * smoothstep(0.0, 1.0, s.side) * tan(s.fov * DEG / 2.0) * v.x / maxf(1.0, v.y)))
	elif not s.get("center", false):
		o.basis = o.basis * Basis(Vector3.RIGHT, -atan(0.3 * tan(s.fov * DEG / 2.0)))
	var e := _in_out_cubic(s.k)
	camera.position = camera.position.lerp(o.origin, e)
	camera.quaternion = camera.quaternion.slerp(o.basis.get_rotation_quaternion(), e)
	set_fov(lerpf(camera.fov, s.fov, e))

## a shake of amplitude a (fatigue: the more it has shaken lately, the less a new jolt adds; capped)
func shake(a: float) -> void:
	a *= shake_setting / (1.0 + shake_load * SHAKE.load)
	shake_amp = minf(SHAKE.cap, maxf(shake_amp, a))

## a shake from a place: falls off with distance from the view, gone by SHAKE.far
func shake_at(a: float, x: float, z: float) -> void:
	var p := camera.position
	var k := clampf(1.0 - Vector2(p.x - x, p.z - z).length() / SHAKE.far, 0.0, 1.0)
	if k > 0.02: shake(a * k * k)

## a PUSH: knocked about a metres the way (dx, dy, dz) goes, springing back
func push(dx: float, dy: float, dz: float, a: float) -> void:
	var l := Vector3(dx, dy, dz).length()
	if not (l > 0.0) or not (a > 0.0): return
	var k := a * 30.0 * shake_setting / l
	pu.vx += dx * k; pu.vy += dy * k; pu.vz += dz * k
	var v := Vector3(pu.vx, pu.vy, pu.vz).length()
	if v > 11.0:
		pu.vx *= 11.0 / v; pu.vy *= 11.0 / v; pu.vz *= 11.0 / v

func apply_shake(dt: float) -> void:
	var o := Vector3.ZERO
	if pu.vx or pu.vy or pu.vz or pu.x or pu.y or pu.z:
		var t := minf(dt, 0.1)
		while t > 1e-5:
			var h := minf(t, 0.008); t -= h
			for a in ["x", "y", "z"]:
				pu["v" + a] += (-260.0 * pu[a] - 24.0 * pu["v" + a]) * h
				pu[a] += pu["v" + a] * h
		if Vector3(pu.x, pu.y, pu.z).length() < 4e-4 and Vector3(pu.vx, pu.vy, pu.vz).length() < 0.01:
			for a in pu: pu[a] = 0.0
		o = Vector3(pu.x, pu.y, pu.z)
	shake_load = shake_load * exp(-dt / 5.0) + shake_amp * dt
	if not is_finite(shake_amp): shake_amp = 0.0
	if shake_amp > 0.001:
		shake_t += dt * 38.0
		var a := shake_amp * shake_amp
		o.x += (sin(shake_t * 1.3) + sin(shake_t * 2.9) * 0.5) * a * 0.35
		o.y += (sin(shake_t * 1.7 + 1.0) + sin(shake_t * 3.3) * 0.5) * a * 0.3
		o.z += sin(shake_t * 2.1 + 2.0) * a * 0.25
		shake_amp = maxf(0.0, shake_amp - dt * 2.4)
	if o != Vector3.ZERO:
		o = _over_land(camera.position + o) - camera.position
		camera.position += o
		_shk = o

## the shake offset is only for the frame it was drawn in
func unshake() -> void:
	if _shk != Vector3.ZERO:
		camera.position -= _shk
		_shk = Vector3.ZERO

## screen (viewport px) -> the ground point under it, or null
func ground_at(sx: float, sy: float) -> Variant:
	var o := camera.project_ray_origin(Vector2(sx, sy))
	return World.raycast_ground(o, camera.project_ray_normal(Vector2(sx, sy)), 500.0)

## world -> screen px; null if behind the camera
func to_screen(x: float, y: float, z: float) -> Variant:
	var p := Vector3(x, y, z)
	if camera.is_position_behind(p): return null
	return camera.unproject_position(p)
