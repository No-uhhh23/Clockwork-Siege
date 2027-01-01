class_name CapMove
extends RefCounted
## The captain's body against the world (V6.2 Captain.physics, 42594-42678, and more): what stops him, what he slides along, what he
## vaults, and what he stands on. Owned by Captain (Captain.move); Captain.physics calls step() once the frame's own movement is in x, z.
##  - Solid: towers (a grown one is a square building), empty plots' pads (a step up, else a ledge), boulders, tree trunks, houses, ruins,
##    the castle wall (Captain._wall_solid), foes and bosses. Fast moves (dashes, long frames) are walked through in short pieces, so nothing is
##    skipped. Only the push into a surface is lost: along it he keeps his speed.
##  - The castle's outer ring is vaulted; past World.PLAY.roam the country ends, and he slows into it instead of meeting a wall.
##  - He walks river beds, bridges, pads and boulders (floor_at), stays on the ground downhill, and falls off a ledge.

const PIECE := 0.35       # m: the longest move tested at once
const DASHES := ["iaiDash", "dodge", "hamLeap", "hamKick", "cut", "plunge"]
const TOWER_R := 3.0
const TOWER_HALF := {"A": 2.15, "B": 2.05, "C": 2.08}   # V6.2 TART.half: half the width of a grown body's foot
const PAD_R := 2.82
const STEP_UP := 0.65     # the ledge he walks up without a jump
const SOFT_EDGE := 14.0   # m before the end of the country over which it slows him
const MOST_OUT := 0.5     # m: a piece cannot take him further into a thing than this, so no more than this out of it (a dodge wedged among columns threw an automaton 5 to 8 m)
const STEEP := 0.6        # the steepest bank a long step follows, up or down (rise over run)
const SHOVE := 11.0       # m/s: how fast something he is deep inside of moves him out

var C
var on_pad := false
var _p := Vector2.ZERO    # where the last step left him
var _p_t := -1.0          # and when
var _out := false
var _hx := 0.0; var _hz := 0.0   # where height() last had him
var _soft := false       # he starts this step inside of something

var _held := 0.0; var _anchor := Vector2.ZERO   # how long he has pushed without getting away from there (s)
var _vault := {}         # on his way out of a pocket: {from, to, t, T}

func _init(cap) -> void: C = cap

func rad() -> float: return 1.25 if C.pilot != null else 0.45

func step(dt: float) -> void:
	var to := Vector2(C.x, C.z)
	var from := _p if _p_t >= 0.0 and C.sim_t - _p_t < dt * 1.5 + 1e-4 else to
	var d := to - from
	var most := 14.0 if C.act != null and C.act.kind in DASHES else 3.0
	if d.length() > most: from = to; d = Vector2.ZERO   # put there by something else
	if not _vault.is_empty():
		_vault.t += dt; var u := minf(1.0, _vault.t / _vault.T)
		if d == Vector2.ZERO and to.distance_to(_p) > 3.0 or C.mode != "idle" and C.mode != "move": _vault = {}   # (put somewhere else)
		else:
			var v: Vector2 = (_vault.from as Vector2).lerp(_vault.to, u)
			C.x = v.x; C.z = v.y; _p = v; _p_t = C.sim_t
			if u >= 1.0: _vault = {}
			return
	_edge(from, to, d)
	to = Vector2(C.x, C.z); d = _climb(from, to)
	var n := clampi(ceili(d.length() / PIECE), 1, 24)
	C.x = from.x; C.z = from.y
	_soft = false
	_towers(dt); _world(dt)
	_soft = Vector2(C.x, C.z).distance_to(from) > 0.3
	C.x = from.x; C.z = from.y
	for i in n:
		C.x += d.x / n; C.z += d.y / n
		var a := Vector2(C.x, C.z)
		_foes(dt / n)
		_towers(dt / n)
		_world(dt / n)
		# what he ran in by comes out at once; deeper (he came down inside) over a few frames, and never on top of his own run out
		var c := Vector2(C.x, C.z).normalized()
		var most_out := maxf(0.0, (SHOVE * dt - d.dot(c) * _side()) / n)
		_ring(d, most_out)
		_slide(Vector2(C.x, C.z) - a)
		C._wall_solid(maxf(0.0, (SHOVE * dt - d.dot(c)) / n))   # (slides him by itself)
	_p = Vector2(C.x, C.z); _p_t = C.sim_t
	if (C.inp.move == Vector2.ZERO and C.mode != "move") or C.air or _p.distance_to(_anchor) > 0.25: _anchor = _p; _held = minf(_held + dt, 0.0)
	elif C.act == null: _held += dt
	_wedge = _wedge + dt if _stone_in() > 0.25 else 0.0
	if _wedge > WEDGED and (C.act == null or C.act.kind != "iaiDash"): _wedge = -0.5; _free_him(true)   # (a charge between two columns closer than he is wide)
	if _held > HELD: _held = -1.5; _free_him()   # (and not asked again for a while: he may just be leaning on a house)

# trees, boulders and houses here and there stand in a ring with no way through (31 such pockets in 12 realms), and a dash or a blow can put him inside
const HELD := 0.6        # s of pushing in vain before he looks whether there is a way out at all
const WEDGED := 0.2      # s this deep between things that push him into each other
const POCKET := 110       # cells of 0.3 m: a free place smaller than this (10 m2) with no way out is a pocket

var _wedge := 0.0
func _stone_in() -> float:
	var W: Node = C._n("World"); var S = W.get("solids") if W else null
	return S.deep(C.x, C.z, rad(), C.y) if S != null else 0.0

func _open(p: Vector2, foot: float) -> bool:
	var W: Node = C._n("World"); var S = W.get("solids") if W else null
	if S != null and S.deep(p.x, p.y, rad(), foot) > 0.02: return false
	for t in _tw:
		if p.distance_to(t) < TOWER_R + (0.6 if C.pilot != null else 0.0): return false
	return true
var _tw: Array[Vector2] = []   # the towers about him

## the free cells round p he can walk to, or {} if there are more than POCKET of them
func _pocket(p: Vector2, foot: float) -> Dictionary:
	var seen := {Vector2i.ZERO: true}; var q: Array[Vector2i] = [Vector2i.ZERO]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for k: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var n := c + k
			if seen.has(n) or not _open(p + Vector2(n) * 0.3, foot): continue
			seen[n] = true; q.append(n)
			if seen.size() > POCKET: return {}
	return seen

## he is shut in (or wedged fast): he vaults out, the way he is pushing if there is a place, else the nearest
func _free_him(wedged := false) -> void:
	var p := Vector2(C.x, C.z); var foot: float = C.y
	_tw.clear()
	for t in C.towers():
		var at := Vector2(float(C.ev(t, "x")), float(C.ev(t, "z")))
		if C.ev(t, "form", true) and at.distance_to(p) < 24.0: _tw.append(at)
	if p.length() < 14.0 or not wedged and _pocket(p, foot).is_empty(): return
	var wish: float = C.cam_yaw + atan2(C.inp.move.x, C.inp.move.y) if C.inp.move != Vector2.ZERO else C.yaw
	for i in 34:
		var r := 1.2 + i * 0.3
		for k in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8]:
			if absi(k) > 2 + i: continue   # (his own way first)
			var a: float = wish + k * TAU / 16.0; var to := p + Vector2(sin(a), cos(a)) * r
			var g := floor_at(to.x, to.y, foot)
			if absf(g - foot) > 2.0 or not _open(to, g) or not _pocket(to, g).is_empty(): continue
			var T := clampf(r / 6.0, 0.5, 0.9)
			_vault = {"from": p, "to": to, "t": 0.0, "T": T}
			C.vy = 12.0 * T + maxf(0.0, g - foot) / T; C.air = true; C.hop2 = false; C.act = null; C.mvx = 0.0; C.mvz = 0.0
			C.snd("capJump" if C.pilot == null else "jump", { possessed = true })
			return

## a long step (a dash, an automaton's charge) up a very steep bank gets less far: he climbs it, he does not shoot up it
func _climb(from: Vector2, to: Vector2) -> Vector2:
	var d := to - from; var l := d.length()
	if l < 0.5: return d
	var up := _land_at(to.x, to.y)
	up = minf(up - _land_at(from.x, from.y), up - C.y + 0.3)   # (one he jumps over does not slow him)
	return d * maxf(0.3, STEEP * l / up) if up > STEEP * l else d

## the same for what his act moved him by after step() in this frame
func settle(dt: float) -> void:
	if dt > 0.0 and _p_t == C.sim_t and (C.mode == "idle" or C.mode == "move") and Vector2(C.x, C.z).distance_squared_to(_p) > 1e-8:
		step(dt)
		if not C.air:   # and up the bank with him in the same frame
			var gy := floor_at(C.x, C.z, C.y)
			if gy > C.y: C.y = maxf(C.y, minf(gy, _land()) - 0.3)
		else:   # a dash into a bank in mid-air: along it, not into the hill
			C.y = maxf(C.y, minf(floor_at(C.x, C.z, C.y), _land()) - 0.1)

## a surface pushed him by v: the part of his run that goes into it is lost, the rest carries him along it
func _slide(v: Vector2) -> void:
	var l := v.length()
	if l < 1e-4: return
	var u := v / l
	var k: float = C.mvx * u.x + C.mvz * u.y
	if k < 0.0: C.mvx -= u.x * k; C.mvz -= u.y * k
	k = C.kbx * u.x + C.kbz * u.y
	if k < 0.0: C.kbx -= u.x * k; C.kbz -= u.y * k

## out by v; if he starts deep inside of something (it was built on him) it moves him out over a few frames, not in one
func _push(v: Vector2, dt: float) -> void:
	var l := v.length()
	if l < 1e-5: return
	if _soft and l > SHOVE * dt: v *= SHOVE * dt / l
	elif l > MOST_OUT: v *= MOST_OUT / l
	C.x += v.x; C.z += v.y

## how often he went beyond the banners in this battle: twice he is told, then he knows
func _outs() -> int:
	var B: Node = C._n("Battle")
	if B == null: return 0
	B.stats["outs"] = int(B.stats.get("outs", 0)) + 1
	return B.stats.outs

func _edge(from: Vector2, to: Vector2, d: Vector2) -> void:
	var W: Node = C._n("World")
	if W == null or not ("PLAY" in W): return
	var lim: float = W.PLAY.roam
	var r := to.length()
	var out: bool = r > float(W.PLAY.edge) + 1.0
	if out and not _out and C.ctl and C._battle_on() and _outs() <= 2: C.note("[b]Beyond the banners[/b] · the arrow points to the fortress")
	_out = out
	if r < lim - SOFT_EDGE: return
	var r0 := from.length()
	if r > r0 and r0 > 0.1:
		var gain := (r - r0) * (1.0 - clampf((lim - r0) / SOFT_EDGE, 0.0, 1.0))   # less and less of the way out
		to *= (r - gain) / r
		C.mvx -= d.x * gain / maxf(1e-4, d.length()) * 0.5; C.mvz -= d.y * gain / maxf(1e-4, d.length()) * 0.5
	if to.length() > lim: to = to.normalized() * lim
	C.x = to.x; C.z = to.y

## rams are heavy: he shoulders past them (the iai passes straight through, and a leap clears a low one)
func _foes(dt: float) -> void:
	if C.act != null and C.act.kind == "iaiDash": return
	var p := Vector2(C.x, C.z); var v := Vector2.ZERO
	var S := [v]
	C.for_foes(C.x, C.z, 3.0, func(e):
		if C.ev(e, "kite", false): return
		var def = C.ev(e, "def"); var sc := float(C.ev(e, "scale", 1.0))
		if C.air and C.y > float(C.ev(e, "y", C.y)) + maxf(0.6, float(C.ev(def, "center", 0.6)) * 2.0 * sc): return
		var rr := float(C.ev(def, "rad", 1.0)) * 0.55 * sc + 0.35
		var q: Vector2 = p + S[0] - Vector2(e.x, e.z)
		var l := q.length()
		if l < rr and l > 0.01: S[0] += q / l * (rr - l))
	v = S[0]
	var l2 := v.length()
	if l2 > 0.0:
		if l2 > SHOVE * dt: v *= SHOVE * dt / l2
		C.x += v.x; C.z += v.y

func _towers(dt: float) -> void:
	var big := 0.6 if C.pilot != null else 0.0
	var W: Node = C._n("World")
	for t in C.towers():
		if not C.ev(t, "form", true): continue
		var tx := float(C.ev(t, "x")); var tz := float(C.ev(t, "z"))
		var d := Vector2(C.x - tx, C.z - tz)
		if absf(d.x) > 6.5 or absf(d.y) > 6.5: continue
		var l := d.length()
		var m = C.ev(t, "model"); var br := str(C.ev(t, "branch", ""))
		var wide: float = big + (float(m.get("foot", 0.0)) if m is Dictionary else 0.0)   # a base broader than its kind keeps him further out
		if int(C.ev(t, "level", 1)) >= 3 and TOWER_HALF.has(br) and m is Dictionary:   # a square building: he goes round its walls
			var a: float = float(C.ev(t, "face_yaw", 0.0)) if br == "A" else 0.0
			var c := cos(a); var s := sin(a); var h: float = TOWER_HALF[br] * float(m.get("tsc", 1.32)) + 0.3 + wide
			var q := Vector2(d.x * c - d.y * s, d.x * s + d.y * c)
			var round_r: float = float(m.get("foot_r", 99.0)) + big   # a round base: no wall of air at the square's corners
			if absf(q.x) >= h or absf(q.y) >= h or l >= round_r: continue
			if round_r - l < h - maxf(absf(q.x), absf(q.y)):
				_push(d / l * (round_r - l), dt); continue
			var o := q
			if absf(q.x) > absf(q.y): o.x = h if q.x >= 0.0 else -h
			else: o.y = h if q.y >= 0.0 else -h
			o -= q
			_hop_off(W, h - maxf(absf(q.x), absf(q.y)))
			_push(Vector2(o.x * c + o.y * s, -o.x * s + o.y * c), dt)
		elif l < TOWER_R + wide:
			_hop_off(W, TOWER_R + wide - l)
			_push((d / l if l > 0.01 else Vector2(1, 0)) * (TOWER_R + wide - l), dt)
	if W == null or not ("plots" in W): return
	for pl in W.plots:   # an empty plot's pad: a step up he walks onto, or a ledge he must jump to
		if pl.tower != null: continue
		var d := Vector2(C.x - pl.x, C.z - pl.z)
		var r := PAD_R + (0.4 if C.pilot != null else 0.15)
		var l := d.length()
		if l < r and l > 0.01 and C.y < pl.y - STEP_UP: _push(d / l * (r - l), dt)

## a tower raised under him: he hops off its foot
func _hop_off(W: Node, deep: float) -> void:
	if deep > 0.8 and not C.air and W != null and C.y > W.ground_y(C.x, C.z) + 0.12: C.vy = maxf(C.vy, 6.5); C.air = true

func _world(dt: float) -> void:
	var W: Node = C._n("World")
	var S = W.get("solids") if W else null
	if S == null: return
	var v: Vector2 = S.push(C.x, C.z, rad(), C.y)
	if v != Vector2.ZERO: _push(v, dt)

## which side of the castle's outer ring he is on: 1 outside, -1 inside
func _side() -> float:
	var Ca: Node = C._n("Castle")
	return -1.0 if Ca != null and Ca.has_method("outer_r") and Vector2(C.x, C.z).length() <= Ca.outer_r() else 1.0

## the castle's outer ring: running at a standing section he vaults it; until he is up he is held at its face
func _ring(d: Vector2, most_out: float) -> void:
	var Ca: Node = C._n("Castle")
	if Ca == null or not C._battle_on() or not (Ca.get("sec") is Array) or Ca.sec.is_empty() or not Ca.has_method("sec_idx"): return
	var r := Vector2(C.x, C.z).length()
	var R: float = Ca.outer_r()
	var th := 0.35 + rad()
	if absf(r - R) >= th or r < 0.1: return
	var sc = Ca.sec[Ca.sec_idx(atan2(C.z, C.x))]
	if not sc or not KsU.g(sc, &"on", false) or KsU.g(sc, &"broken", false): return
	var m: float = Ca.wall_mat() if Ca.has_method("wall_mat") else 0.0
	var top: float = float(Ca.get("y")) + (2.75 + 0.2 * m if m else 2.6)
	if C.y > top - 0.75: return
	var side := 1.0 if r > R else -1.0
	var u := Vector2(C.x, C.z) / r
	if not C.air and d.dot(u) * side < -0.2 * d.length() and d.length() > 1e-3:
		C.vy = sqrt(48.0 * maxf(1.2, top - 0.2 - C.y)); C.air = true; C.hop2 = false
		C.snd("capJump" if C.pilot == null else "jump", { possessed = true })
	var k := (r + side * minf(th - absf(r - R), most_out)) / r
	C.x *= k; C.z *= k   # (his run is kept: once he is up it carries him over)

# ------------------------------------------------------------------------------------------------- what he stands on
## the ground under a point for feet at height y: the bed of a river (no deeper than he can wade), a bridge's deck, a pad, a boulder's top
func floor_at(px: float, pz: float, y: float) -> float:
	var W: Node = C._n("World")
	if W == null or not W.has_method("floor_y"): return C.ground_y(px, pz)
	var deep := 2.0 if C.pilot != null else 1.3
	var g: float = W.floor_y(px, pz, deep, y)
	var b: Variant = W.bridge_at(px, pz, 0.4) if g > y + 0.6 and not W.bridges.is_empty() else null
	if b != null and (g > y + 1.1 or absf((px - b.x) * b.ax + (pz - b.z) * b.az) < b.half - 2.0):   # under a bridge, not at its end: no popping up through the deck
		g = W.height(px, pz)
		var w: float = W.water_at(px, pz) if W.water_y > -50.0 and g < W.water_y else -99.0
		if w > g: g = maxf(g, w - deep)
	var pt: float = W.pad_top_at(px, pz)
	on_pad = pt > g and y >= pt - STEP_UP
	if on_pad: g = pt
	var S = W.get("solids")
	if S != null: g = maxf(g, S.top_at(px, pz, y))
	return g

## the bare land under him (ledges, decks and boulders are climbed in a few frames; the land itself he never sinks into)
func _land() -> float: return _land_at(C.x, C.z)
func _land_at(px: float, pz: float) -> float:
	var W: Node = C._n("World")
	return W.height(px, pz) if W and W.has_method("height") else -1e9

## his height for this step. Returns how fast he came down when he lands, else 0
func height(dt: float) -> float:
	var gy := floor_at(C.x, C.z, C.y)
	var run := Vector2(C.x - _hx, C.z - _hz).length()   # the ground covered: a dash up a slope too, not only his run
	var put := run > 3.0   # somewhere else
	if put: run = 0.0
	var was := _land_at(_hx, _hz) if run > 0.5 else INF
	_hx = C.x; _hz = C.z
	if not C.air:
		if C.y - gy <= maxf(0.45, minf(minf(run * STEEP, 1.0), was - _land() + 0.2)):   # up a step or down a slope: his feet stay on it (a dash off a ledge or a very steep bank falls: it dropped him 2 m in one step)
			C.y = move_toward(C.y, gy, maxf(6.0 * dt, run * 1.1)) if not put else gy   # (a ledge is climbed in a few frames, not in one, however high)
			C.y = maxf(C.y, minf(gy, _land()) - 0.3)   # on the steepest banks never deeper than his ankles
			C.vy = 0.0
			return 0.0
		C.air = true; C.vy = minf(C.vy, 0.0); C.hop2 = false   # off a ledge
	var v: float = C.vy
	C.y += v * dt - 12.0 * dt * dt; C.vy -= 24.0 * dt   # exact under gravity: the same jump at any refresh rate
	if v > 0.0 and C.y < gy and gy - C.y < STEP_UP: C.y = maxf(C.y, minf(gy, _land()) - 0.1)   # jumping up a bank: along it, not through it
	if C.y > gy or (v > 0.0 and C.y > gy - STEP_UP): return 0.0   # (rising past a ledge's edge is not landing on it)
	var was_y: float = C.y - v * dt + 12.0 * dt * dt
	C.y = gy if was_y > gy - 0.3 else maxf(move_toward(was_y, gy, 6.0 * dt), minf(gy, _land()) - 0.1)   # (he came in over a boulder's edge below its top: he climbs the rest in the next frames)
	C.vy = 0.0
	return maxf(0.01, -v)
