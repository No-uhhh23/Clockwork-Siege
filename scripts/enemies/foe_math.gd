class_name FoeMath
extends RefCounted
## Small V6.2 helpers (game.js 01 CORE) used by Enemies / Waves / Battle, plus `sys()`: the autoload of a neighbouring system,
## or null while that system isn't ported (every cross-system call goes through it, so this module runs on its own).

const TAU_ := PI * 2.0

static var _tree: SceneTree

static var _sys := {}
static func sys(name: String) -> Node:
	var c: Variant = _sys.get(name)   # cached: a NodePath lookup per call was ~0.3 us, and the foe loop makes thousands
	if c != null and is_instance_valid(c) and c.is_inside_tree(): return c
	if _tree == null:
		_tree = Engine.get_main_loop() as SceneTree
	var nd: Node = _tree.root.get_node_or_null(NodePath(name)) if _tree else null
	if nd: _sys[name] = nd
	return nd

## Ground height (World.height_at once World is ported; flat 0 until then).
static var _world: Object
## The World autoload (cached; null while it isn't there). Hot paths (the foe loop, GamePath.at) call through this.
static func world() -> Object:
	if _world != null and is_instance_valid(_world): return _world
	if OS.get_thread_caller_id() != OS.get_main_thread_id(): return null   # never look up nodes off the main thread
	var w := sys("World")
	_world = w if w and w.has_method("height") and w.has_method("ground_y") else null
	return _world

static func height(x: float, z: float) -> float:
	var w := world()
	return w.height(x, z) if w else 0.0

static func ground_y(x: float, z: float) -> float:
	var w := world()
	return w.ground_y(x, z) if w else 0.0

static func damp(a: float, b: float, k: float, dt: float) -> float:
	return b + (a - b) * exp(-k * dt)

static func smooth(e0: float, e1: float, x: float) -> float:
	var t := clampf((x - e0) / (e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

static func ang_diff(a: float, b: float) -> float:
	return wrapf(b - a, -PI, PI)

static func ang_approach(a: float, b: float, step: float) -> float:
	var d := ang_diff(a, b)
	return b if absf(d) <= step else a + signf(d) * step

static func out_back(t: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3) + c1 * pow(t - 1.0, 2)

## V6.2 mulberry32: a seeded generator returning a Callable -> float in [0, 1).
static func mulberry32(seed: int) -> Callable:
	var st := [seed & 0xFFFFFFFF]
	return func() -> float:
		st[0] = (st[0] + 0x6D2B79F5) & 0xFFFFFFFF
		var t: int = st[0]
		t = _imul(t ^ (t >> 15), t | 1)
		t ^= (t + _imul(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF
		t &= 0xFFFFFFFF
		return float((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296.0

static func _imul(a: int, b: int) -> int:
	return (a * b) & 0xFFFFFFFF
