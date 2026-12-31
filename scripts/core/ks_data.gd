extends Node
## Autoload `KsData`: the V6.2 data tables, exported verbatim from the three.js game into res://data/*.json
## (tools/extract/export_data.js). Table names are the original constants in lower case: TOWERS -> "towers",
## ENEMY_DEFS -> "enemy_defs", MAPS -> "maps". Entries that were functions in V6.2 are {"__fn": "<js source>"}:
## port that behaviour by hand where it is used (the source tells you exactly what it did).
## Never edit the JSON to tune the game: tuning overrides belong in the system that reads them, so a re-export stays safe.

var _cache := {}
var _models := {}   # path -> PackedScene, kept for the session: a freed scene is read from disk again on its next use, mid-battle
var _metas := {}

func table(name: String) -> Variant:
	if not _cache.has(name):
		var path := "res://data/%s.json" % name
		if not FileAccess.file_exists(path):
			push_error("KsData: no table " + path)
			return null
		_cache[name] = JSON.parse_string(FileAccess.get_file_as_string(path))
	return _cache[name]

## One entry of a table keyed by id (works for dict tables and for arrays of {id: ...}).
func entry(name: String, id: String) -> Variant:
	var t: Variant = table(name)
	if t is Dictionary:
		return t.get(id)
	if t is Array:
		for e in t:
			if e is Dictionary and e.get("id") == id:
				return e
	return null

## Model scene for an exported V6.2 model: category is towers, vows, enemies, bosses, units, captain, relics.
## models nobody had asked for ahead of time: the frame that wanted them read them from disk (the speed log names them beside a long frame)
var late: Array = []

func model(category: String, id: String) -> PackedScene:
	var path := KsU.mpath("res://assets/models/%s/%s.glb" % [category, id])
	if not _models.has(path):
		var ps := load(path) as PackedScene
		if ps == null: return null
		_models[path] = ps
		late.append(category + "/" + id)
		if late.size() > 40: late = late.slice(20)
	return _models[path]

func put_model(path: String, ps: Variant) -> void:
	if ps is PackedScene and not _models.has(path): _models[path] = ps

## Builder metadata saved next to a model (muzzles, eye, gunY, keyPos, part pivots...), or {}.
func model_meta(category: String, id: String) -> Dictionary:
	var path := "res://assets/models/%s/%s.json" % [category, id]
	if not _metas.has(path):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		_metas[path] = d if d is Dictionary else {}
	return _metas[path].duplicate(true)   # callers may write into theirs
