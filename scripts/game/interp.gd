class_name KsInterp extends RefCounted
## V6.2 Interp (batch 43, game.js ~46261): the world steps at a fixed rate (Perf.sim_hz: 60, 40 on Low, 30 on Lite) and foes,
## troops and shots are DRAWN between their last two steps, so a 144 Hz screen gets smooth motion without simulating 144 times a
## second. Game calls capture() at the start of every step, apply(alpha) before anything draws (a node with the lowest process
## priority) and restore() after every system's _process (one with the highest). Anything that moves an object between apply and
## restore keeps its own value (V6.2's _rx/_rz check). Captured state lives here, keyed by object, so Foe/Unit/Proj need no fields.

var on := false
var _cap := {}      # Object -> PackedFloat64Array [x, y, z, yaw, dist] before the last step
var _saved := {}    # Object -> PackedFloat64Array [x, y, z, yaw, dist, rx, rz] the sim's own values while drawn

func capture(foes: Array, units: Array, projs: Array) -> void:
	_cap.clear()
	for e in foes:
		if e.alive: _cap[e] = PackedFloat64Array([e.x, e.y, e.z, e.yaw, e.dist])
	for u in units:
		_cap[u] = PackedFloat64Array([u.x, u.y, u.z, u.yaw, 0.0])
	for p in projs:
		if p.alive: _cap[p] = PackedFloat64Array([p.x, p.y, p.z, 0.0, 0.0])

func apply(a: float) -> void:
	_saved.clear()
	on = a < 0.999 and not _cap.is_empty()
	if not on: return
	for o in _cap:
		if not o.alive: continue
		var c: PackedFloat64Array = _cap[o]
		var foe := o is Foe; var unit := o is Unit
		var s := PackedFloat64Array([o.x, o.y, o.z, o.yaw if foe or unit else 0.0, o.dist if foe else 0.0, 0.0, 0.0])
		o.x = c[0] + (s[0] - c[0]) * a; o.y = c[1] + (s[1] - c[1]) * a; o.z = c[2] + (s[2] - c[2]) * a
		if foe or unit: o.yaw = c[3] + wrapf(s[3] - c[3], -PI, PI) * a
		if foe: o.dist = c[4] + (s[4] - c[4]) * a
		s[5] = o.x; s[6] = o.z
		_saved[o] = s

func restore() -> void:
	if not on: return
	on = false
	for o in _saved:
		var s: PackedFloat64Array = _saved[o]
		if o.x != s[5] or o.z != s[6]: continue   # moved by someone else after apply: keep it
		o.x = s[0]; o.y = s[1]; o.z = s[2]
		if o is Foe or o is Unit: o.yaw = s[3]
		if o is Foe: o.dist = s[4]
	_saved.clear()

## Drop everything (a battle ends / starts: the captured objects are gone).
func clear() -> void:
	_cap.clear(); _saved.clear(); on = false
