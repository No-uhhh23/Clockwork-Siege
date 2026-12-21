class_name Nb
## Neighbour access for systems that may not be ported yet (Battle, Castle, Captain, Towers...): every call is safe when the
## autoload is missing, so UI / HUD / Meta run (and test) on their own. Nb.v("Battle", "wave", 0), Nb.call("Game", "toTitle").

static var _nodes := {}
static func node(n: String) -> Node:
	var c: Variant = _nodes.get(n)   # cached (see FoeMath.sys)
	if c != null and is_instance_valid(c) and c.is_inside_tree(): return c
	var ml := Engine.get_main_loop() as SceneTree
	var nd: Node = ml.root.get_node_or_null(n) if ml else null
	if nd: _nodes[n] = nd
	return nd

static var _snake := {}
## V6.2's camelCase name in the GDScript ports' snake_case (gateMax -> gate_max, callWave -> call_wave)
static func snake(s: String) -> String:
	if not _snake.has(s):
		_snake[s] = RegEx.create_from_string("([a-z0-9])([A-Z])").sub(s, "$1_$2", true).to_lower()
	return _snake[s]

## a property of any object or dictionary, by V6.2's name or its snake_case port
static func gv(o: Variant, prop: String, fb: Variant = null) -> Variant:
	if o == null or not (o is Object or o is Dictionary):
		return fb
	var x: Variant = o.get(prop)
	if x == null:
		x = o.get(snake(prop))
	return fb if x == null else x

static func v(n: String, prop: String, fb: Variant = null) -> Variant:
	return gv(node(n), prop, fb)

static func do(n: String, m: String, args: Array = [], fb: Variant = null) -> Variant:
	var o := node(n)
	if o == null:
		return fb
	if o.has_method(m):
		return o.callv(m, args)
	if o.has_method(snake(m)):
		return o.callv(snake(m), args)
	return fb

static func sfx(id: String) -> void:
	do("Sfx", "play", [id])

## a method on any object (a tower, a foe...) by V6.2's name or its snake_case port
static func do_on(o: Variant, m: String, args: Array = [], fb: Variant = null) -> Variant:
	if not (o is Object) or not is_instance_valid(o): return fb
	if o.has_method(m): return o.callv(m, args)
	if o.has_method(snake(m)): return o.callv(snake(m), args)
	return fb
