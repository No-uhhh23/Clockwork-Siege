class_name KsMapLand
extends RefCounted
## The little picture of the land under the radar and the map: the field's own colours, shaded by its hills, with its rivers, lakes and
## bridges. Painted once per realm (113 x 113 points, a point every 2 m, +-112 m), and shared by both.

const N := 113
const HALF := 113.0        # metres from the middle to the picture's edge (half a point past the last one)
static var _tex: ImageTexture
static var _of := -1
static var dim := Color.WHITE   # snow is drawn darker, so the marks stand out on it

static func pic(W: Node) -> ImageTexture:
	if W == null or not W.built_ok: return null
	if _of != W.map_index: _of = W.map_index; _tex = _paint(W)
	return _tex

static func _paint(W: Node) -> ImageTexture:
	var h: PackedFloat32Array = W.get("_H")
	var by := FileAccess.get_file_as_bytes("res://assets/world/%s/terrain.bin" % W.map.id)
	if h.size() < 225 * 225 or by.size() < 225 * 225 * 8: return null
	var o := 225 * 225 * 4; var ink := PackedByteArray(); ink.resize(N * N * 4)
	var L: Array = W.LAND.get(W.region.base, W.LAND.spring)
	var lo := Color(L[0]); var hi := Color(L[1]).lightened(0.06); var dry := Color(L[2]); var rock := Color(L[3])
	var wc := Color(W.region.water).lerp(Color("#8fd0e0"), 0.25) if not W.region.get("lava", false) else Color("#ff7a24")
	if W.region.get("ice", false): wc = Color("#8fc4e6")
	var wy: float = W.water_y
	var b := 0.92 - 0.42 * smoothstep(0.45, 0.85, hi.get_luminance()); dim = Color(b, b, b)
	for j in N:
		for i in N:
			var k := j * 2 * 225 + i * 2; var y := h[k]
			var sx := h[k + 1 if i < N - 1 else k] - h[k - 1 if i else k]; var sz := h[k + 225 if j < N - 1 else k] - h[k - 225 if j else k]
			var c := lo.lerp(hi, clampf(0.45 + y * 0.05, 0.0, 1.0)).lerp(rock, clampf(absf(sx) * 0.5 + absf(sz) * 0.5 - 0.5, 0.0, 1.0))
			c = c.lerp(dry.lightened(0.12), by[o + k * 4 + 3] / 255.0)   # worn ground: the roads
			var s := clampf(1.0 + (sx + sz) * 0.32, 0.55, 1.5); c = Color(c.r * s, c.g * s, c.b * s)
			if wy > -50.0 and y < wy + 0.35:
				var x := i * 2 - 112.0; var z := j * 2 - 112.0
				if W.water_at(x, z) > -50.0: c = wc.darkened(clampf((wy - y) * 0.12, 0.0, 0.35)) if y < wy - 0.1 else c.lightened(0.18)
				if W.bridge_at(x, z, 0.6): c = Color("#c08a4a")
			var q := (j * N + i) * 4
			ink[q] = clampi(int(c.r * 255.0), 0, 255); ink[q + 1] = clampi(int(c.g * 255.0), 0, 255); ink[q + 2] = clampi(int(c.b * 255.0), 0, 255); ink[q + 3] = 255
	return ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, ink))
