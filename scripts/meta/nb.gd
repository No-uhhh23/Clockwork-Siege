class_name Nb
## Neighbour access for systems that may not be ported yet (Battle, Castle, Captain, Towers...): every call is safe when the
## autoload is missing, so UI / HUD / Meta run (and test) on their own. Nb.v("Battle", "wave", 0), Nb.call("Game", "toTitle").

static func node(n: String) -> Node:
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null(n) if ml else null

static func v(n: String, prop: String, fb: Variant = null) -> Variant:
	var o := node(n)
	if o == null:
		return fb
	var x: Variant = o.get(prop)
	return fb if x == null else x

static func do(n: String, m: String, args: Array = [], fb: Variant = null) -> Variant:
	var o := node(n)
	if o == null or not o.has_method(m):
		return fb
	return o.callv(m, args)

static func sfx(id: String) -> void:
	do("Sfx", "play", [id])
