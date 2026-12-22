class_name KsMath
## V6.2's core helpers (game.js section 01) where the port must match the original bit for bit:
## mulberry32, makeNoise2D (seeded value noise), fbm2, smoothstep, colour mixing. Static only.

## the C++ half of a map's load (native/src/ks_load.cpp, KsLoad), or null: then the GDScript next to each call does the same
## work, slower. native_on = false forces the GDScript (tests/load_test.gd compares the two).
static var native_on := true
static var _nat: Object = null
static func nat() -> Object:
	if not native_on: return null
	if _nat == null and ClassDB.class_exists(&"KsLoad"): _nat = ClassDB.instantiate(&"KsLoad")
	return _nat

## mulberry32(seed): returns a Callable that yields floats in [0, 1), the same sequence as V6.2.
static func mulberry32(seed: int) -> Callable:
	var st := [seed & 0xffffffff]
	return func() -> float:
		st[0] = (st[0] + 0x6d2b79f5) & 0xffffffff
		var t: int = st[0]
		t = _imul(t ^ (t >> 15), t | 1)
		t ^= (t + _imul(t ^ (t >> 7), t | 61)) & 0xffffffff
		return float((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0

static func _imul(a: int, b: int) -> int:
	return (a * b) & 0xffffffff

## makeNoise2D(seed) as an object: call .at(x, y). Values are float32 like V6.2's Float32Array.
class Noise2D:
	var perm := PackedInt32Array()
	var val := PackedFloat32Array()
	func _init(seed: int) -> void:
		var r := KsMath.mulberry32(seed)
		perm.resize(512); val.resize(256)
		for i in 256:
			perm[i] = i; val[i] = r.call()
		for i in range(255, 0, -1):
			var j := int(r.call() * (i + 1))
			var t := perm[i]; perm[i] = perm[j]; perm[j] = t
		for i in 256:
			perm[256 + i] = perm[i]
	func _h(x: int, y: int) -> float:
		return val[perm[(perm[x & 255] + y) & 255]]
	func at(x: float, y: float) -> float:
		var xi := floori(x); var yi := floori(y)
		var xf := x - xi; var yf := y - yi
		var u := xf * xf * (3.0 - 2.0 * xf); var v := yf * yf * (3.0 - 2.0 * yf)
		var a := _h(xi, yi); var b := _h(xi + 1, yi); var c := _h(xi, yi + 1); var d := _h(xi + 1, yi + 1)
		return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)

static func fbm2(n: Noise2D, x: float, y: float, oct := 4) -> float:
	var s := 0.0; var amp := 0.5; var f := 1.0; var norm := 0.0
	for i in oct:
		s += n.at(x * f + i * 17.3, y * f - i * 9.1) * amp
		norm += amp; amp *= 0.5; f *= 2.03
	return s / norm

static func sstep(a: float, b: float, v: float) -> float:
	var t := clampf((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## V6.2's mixHex on sRGB bytes, returned as a Godot (sRGB) Color.
static func mix_hex(a: String, b: String, t: float) -> Color:
	return Color.html(a).lerp(Color.html(b), t)

## three.js `lin(hex)`: a linear-space colour (for shader uniforms that V6.2 fed linear values).
static func lin(h: String) -> Color:
	return Color.html(h).srgb_to_linear()
