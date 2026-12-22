class_name KsU
## Small shared helpers for the Towers / Combat / Possess port (V6.2's math helpers + safe calls into neighbour systems).
## Foes (Enemies thread) are objects or dictionaries with V6.2's field names in snake_case. Fields this side writes that a
## Foe may not declare go through g()/s(), which fall back to metadata so nothing breaks before both sides agree.

@warning_ignore("shadowed_global_identifier") const Foe := preload("res://scripts/enemies/foe.gd")

## a model path: the packed .scn (scripts/render/models_pack.gd) when it is there, else the exported .glb
static func mpath(p: String) -> String:
	if not p.ends_with(".glb"): return p
	if not _mpaths.has(p):
		var scn := p.get_basename() + ".scn"
		_mpaths[p] = scn if ResourceLoader.exists(scn) else p
	return _mpaths[p]
static var _mpaths := {}

## Overloaded steps (a chain of kills) may show their sparks, coins and spilled small foes one to three steps later instead of
## stalling. tools/perf/parity_copy.sh turns it off: every one of them rolls dice, so spreading shifts the random stream.
static var spread := true

static func g(o: Variant, k: StringName, d: Variant = null) -> Variant:
	if o == null: return d
	if o is Dictionary: return o.get(k, d)
	var v: Variant = o.get(k)
	if v == null and o.has_meta(k): v = o.get_meta(k)
	return d if v == null else v

static func s(o: Variant, k: StringName, v: Variant) -> void:
	if o is Dictionary: o[k] = v; return
	if k in o: o.set(k, v)
	else: o.set_meta(k, v)

static func f(o: Variant, k: StringName, d: float = 0.0) -> float:
	var v: Variant = g(o, k, d)
	return float(v) if (v is float or v is int) else d

## e.def.<k> (enemy defs are dictionaries from data/enemy_defs.json)
static func dk(e: Variant, k: String, d: Variant = 0.0) -> Variant:
	if e is Foe: return (e as Foe).def.get(k, d)
	var df: Variant = g(e, &"def")
	return df.get(k, d) if df is Dictionary else (g(df, k, d) if df != null else d)

# (a real Foe answers directly: these run thousands of times a step in a surge; the reflective way is for tests' stand-ins)
static func center(e: Variant) -> float:
	if e is Foe: return float((e as Foe).def.get("center", 0.6)) * (e as Foe).scale
	return float(dk(e, "center", 0.6)) * f(e, &"scale", 1.0)
static func rad(e: Variant) -> float:
	if e is Foe: return float((e as Foe).def.get("rad", 0.8))
	return float(dk(e, "rad", 0.8))
static func size(e: Variant) -> String:
	if e is Foe: return "BOSS" if (e as Foe).boss else str((e as Foe).def.get("size", "M"))
	return "BOSS" if g(e, &"boss", false) else str(dk(e, "size", "M"))
static func alive(e: Variant) -> bool:
	if e is Foe: return (e as Foe).alive
	return e != null and bool(g(e, &"alive", false))

static func hyp(x: float, z: float) -> float: return sqrt(x * x + z * z)
static func hyp3(x: float, y: float, z: float) -> float: return sqrt(x * x + y * y + z * z)
static func damp(a: float, b: float, k: float, dt: float) -> float: return lerpf(a, b, 1.0 - exp(-k * dt))
static func ang_diff(a: float, b: float) -> float: return wrapf(a - b, -PI, PI)
static func ang_approach(a: float, b: float, step: float) -> float:
	var d := wrapf(b - a, -PI, PI)
	return b if absf(d) <= step else a + signf(d) * step
static func ang_lerp(a: float, b: float, t: float) -> float: return a + wrapf(b - a, -PI, PI) * t

## a V6.2 colour '#rrggbb' -> linear rgb floats (V6.2's lin())
static func lin(hex: String) -> Vector3:
	var c := Color(hex).srgb_to_linear()
	return Vector3(c.r, c.g, c.b)

static var _nodes := {}
static func node(name: String) -> Node:
	var c: Variant = _nodes.get(name)   # cached (see FoeMath.sys)
	if c != null and is_instance_valid(c) and c.is_inside_tree(): return c
	var ml := Engine.get_main_loop() as SceneTree
	var nd: Node = ml.root.get_node_or_null(NodePath(name)) if ml else null
	if nd: _nodes[name] = nd
	return nd

## call a neighbour system if it is there (World, FX, Sfx, Cam, Captain, Battle, Meta, Castle, Units, Hud...)
static func call_sys(sys: String, method: StringName, args: Array = []) -> Variant:
	var n := node(sys)
	if n and n.has_method(method): return n.callv(method, args)
	return null

static func ground_y(x: float, z: float) -> float:
	var w := node("World")
	if w:
		if w.has_method(&"ground_y"): return w.ground_y(x, z)
		if w.has_method(&"height"): return w.height(x, z)
	return 0.0

static var _fx_pool := {}   # pool name -> its object, for the FX node _fx_of
static var _fx_of: Node = null
static func fx(method: StringName, args: Array = []) -> void:
	var n := node("FX")
	if n != null and n == _fx_of and _fx_pool.has(method): _fx_pool[method].callv(&"add", args); return
	if n and n.has_method(method): n.callv(method, args)
	elif n and (n.get(method if method != &"spark" else &"spk") is Object) and n.get(method if method != &"spark" else &"spk").has_method(&"add"):
		# V6.2 FX.add.add(...), FX.spk.add(...), FX.chunks.add(...), FX.rib.add(...): a pool by name
		if n != _fx_of: _fx_of = n; _fx_pool.clear()
		_fx_pool[method] = n.get(method if method != &"spark" else &"spk")
		_fx_pool[method].callv(&"add", args)
	elif method in [&"beam", &"bolt", &"streak"]:
		# two callers' orders: port (.., width, col) and V6.2 FX.bolt/streak (.., col, width): take whichever is the colour
		var a6: Variant = args[6] if args.size() > 6 else 0.1
		var a7: Variant = args[7] if args.size() > 7 else [3, 2.6, 1.6]
		if a6 is Array: var sw: Variant = a6; a6 = a7 if not (a7 is Array) else 0.1; a7 = sw
		CombatLines.add(Vector3(args[0], args[1], args[2]), Vector3(args[3], args[4], args[5]), a7, float(a6), 0.12 if method != &"beam" else 0.04)

## V6.2 FX.k (the particle share, 1 = full); 1 when FX isn't there
static func fxk() -> float:
	var n := node("FX")
	return float(n.k) if n and "k" in n else 1.0

## V6.2 FX.spend(n): the frame's effect budget (false when FX isn't there: nothing would draw anyway)
static func spend(n: float) -> bool:
	var F := node("FX")
	return F != null and F.spend(n)

## Ground.<method>(args) if Ground is there (V6.2 Ground.mark / burn / zap / kick / dirt / beam ...)
static func gnd(method: StringName, args: Array = []) -> Variant: return call_sys("Ground", method, args)
## V6.2 Ground.pow(src) (1.0 without Ground), GHOT[k] / GTINT[k] (null without Ground)
static func gpow(src: Variant) -> float:
	var G := node("Ground")
	return float(G.pow_of(src)) if G and G.has_method(&"pow_of") else 1.0
static func ghot(k: String) -> Variant:
	var G := node("Ground")
	return G.GHOT.get(k) if G and G.get("GHOT") is Dictionary else null
static func gtint(k: String) -> Variant:
	var G := node("Ground")
	return G.GTINT.get(k) if G and G.get("GTINT") is Dictionary else null

static func sfx(name: String, o: Dictionary = {}) -> void:
	var n := node("Sfx")
	if n and n.has_method(&"play"): n.play(name, o)

static func shake(k: float, x: float = INF, z: float = 0.0) -> void:
	var n := node("Cam")
	if n == null or n.get_viewport().get_camera_3d() == null or ("camera" in n and n.get("camera") == null): return
	if x == INF:
		if n.has_method(&"shake"): n.shake(k)
	elif n.has_method(&"shake_at"): n.shake_at(k, x, z)

## the autoloads, looked up at run time (class_name scripts can be compiled before autoloads exist, e.g. from test scripts)
static func data() -> Node: return node("KsData")
static func combat() -> Node: return node("Combat")
static func emit(ev: String, a: Variant = null, b: Variant = null, c: Variant = null) -> void:
	var bus := node("Bus")
	if bus: bus.emit(ev, a, b, c)
