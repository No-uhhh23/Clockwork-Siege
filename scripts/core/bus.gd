extends Node
## Autoload `Bus`: the game-wide event bus, same shape as V6.2's `Bus` so ported code maps 1:1:
##   Bus.on("waveStart", func(a, b, c): ...)      Bus.emit("waveStart", wave)
## Event names are V6.2's (waveStart, waveClear, towerBuilt, bossAct, victory, ...). Handlers take up to 3 args
## (unused ones arrive as null, so declare them with defaults: func(a = null, b = null, c = null)).

var _map := {}

func on(ev: String, fn: Callable) -> Callable:
	if not _map.has(ev):
		_map[ev] = []
	_map[ev].append(fn)
	return func(): off(ev, fn)

func off(ev: String, fn: Callable) -> void:
	if _map.has(ev):
		_map[ev].erase(fn)

func emit(ev: String, a: Variant = null, b: Variant = null, c: Variant = null) -> void:
	if not _map.has(ev):
		return
	for fn in _map[ev].duplicate():
		if fn.is_valid():
			fn.call(a, b, c)
