class_name KsInterp extends RefCounted
## V6.2 Interp (batch 43, game.js ~46261): the world steps at a fixed rate (Perf.sim_hz: 60, 40 on Low, 30 on Lite) and foes,
## troops and shots are DRAWN between their last two steps, so a 144 Hz screen gets smooth motion without simulating 144 times a
## second. Game calls capture() at the start of every step, apply(alpha) before anything draws (a node with the lowest process
## priority) and restore() after every system's _process (one with the highest). Anything that moves an object between apply and
## restore keeps its own value (V6.2's _rx/_rz check). Captured state lives here, in flat arrays, so Foe/Unit/Proj need no fields.

var on := false
var native_on := true               # the three loops in C++ (KsInterpN); tests compare. Mirror any change
var _nat: Object = ClassDB.instantiate(&"KsInterpN") if ClassDB.class_exists(&"KsInterpN") else null
var _by_nat := false                # who captured the last step
# Captured state in flat arrays, one slot per object (no per-object allocation each frame: the old Dictionary of packed
# arrays cost ~0.8 ms a frame with a 400-foe horde). kind: 0 foe, 1 unit, 2 shot.
var _objs: Array = []
var _kind := PackedByteArray()
var _cap := PackedFloat64Array()    # 5 a slot: x, y, z, yaw, dist before the last step
var _saved := PackedFloat64Array()  # 7 a slot: the sim's own x, y, z, yaw, dist while drawn, and the drawn x, z
var _live := PackedByteArray()      # 1 = applied this frame (restore only those)
var _n := 0

func _put(o: Object, k: int, yaw: float, dist: float) -> void:
	if _n >= _objs.size():
		var c := maxi(64, _objs.size() * 2)
		_objs.resize(c); _kind.resize(c); _cap.resize(c * 5); _saved.resize(c * 7); _live.resize(c)
	var j := _n * 5
	_objs[_n] = o; _kind[_n] = k
	_cap[j] = o.x; _cap[j + 1] = o.y; _cap[j + 2] = o.z; _cap[j + 3] = yaw; _cap[j + 4] = dist
	_n += 1

func capture(foes: Array, units: Array, projs: Array) -> void:
	_by_nat = native_on and _nat != null
	if _by_nat: _n = _nat.capture(foes, units, projs); return
	_n = 0
	for e in foes:
		if e.alive: _put(e, 0, e.yaw, e.dist)
	for u in units:
		_put(u, 1, u.yaw, 0.0)
	for p in projs:
		if p.alive: _put(p, 2, 0.0, 0.0)
	for i in range(_n, _objs.size()):
		if _objs[i] == null: break
		_objs[i] = null   # don't keep dead objects alive

func apply(a: float) -> void:
	on = a < 0.999 and _n > 0
	if not on: return
	if _by_nat: _nat.apply(a); return
	for i in _n:
		var o: Object = _objs[i]
		_live[i] = 0
		if not o.alive: continue
		var k := _kind[i]
		var j := i * 5; var q := i * 7
		var sx: float = o.x; var sy: float = o.y; var sz: float = o.z
		_saved[q] = sx; _saved[q + 1] = sy; _saved[q + 2] = sz
		o.x = _cap[j] + (sx - _cap[j]) * a; o.y = _cap[j + 1] + (sy - _cap[j + 1]) * a; o.z = _cap[j + 2] + (sz - _cap[j + 2]) * a
		if k < 2:
			var sw: float = o.yaw
			_saved[q + 3] = sw
			o.yaw = _cap[j + 3] + wrapf(sw - _cap[j + 3], -PI, PI) * a
		if k == 0:
			var sd: float = o.dist
			_saved[q + 4] = sd
			o.dist = _cap[j + 4] + (sd - _cap[j + 4]) * a
		_saved[q + 5] = o.x; _saved[q + 6] = o.z
		_live[i] = 1

func restore() -> void:
	if not on: return
	on = false
	if _by_nat: _nat.restore(); return
	for i in _n:
		if _live[i] == 0: continue
		var o: Object = _objs[i]
		var q := i * 7
		if o.x != _saved[q + 5] or o.z != _saved[q + 6]: continue   # moved by someone else after apply: keep it
		o.x = _saved[q]; o.y = _saved[q + 1]; o.z = _saved[q + 2]
		var k := _kind[i]
		if k < 2: o.yaw = _saved[q + 3]
		if k == 0: o.dist = _saved[q + 4]

## Drop everything (a battle ends / starts: the captured objects are gone).
func clear() -> void:
	_objs.clear(); _n = 0; on = false
	if _nat: _nat.clear()
