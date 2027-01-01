extends Node
## Autoload `World`: the battlefield of one campaign map (V6.2 sections 06 MAP DATA + 07 WORLD, game.js 7535-9642).
## Export, don't translate: tools/extract/export_world.js dumps what V6.2's World.build(MAPS[i]) makes into
## res://assets/world/<map id>/ (meshes, height grids, plots, bridges, water, prop instances). This script loads that,
## draws it (ground grids, far rings, sky, water, props as MultiMesh, lights, fog) and ports the runtime queries
## (heightAt, groundY, bridges, water, rocks, plots, raycastGround) under V6.2's names in snake_case.
##   World.build(map_index, n_posts = 0)    World.height(x, z) / height_at    World.ground_y(x, z)
## Coordinates are V6.2's (metres, Y up, castle at 0,0).

@warning_ignore("shadowed_global_identifier") const KsU := preload("res://scripts/combat/ks.gd")

signal built(map_index: int)
signal plot_added(plot: Dictionary)   # add_post: a tower post bought mid-battle

# ---- V6.2 constants (07 WORLD) ----
const PATH_HW := 2.6
const PLAY := {"r": 70.0, "edge": 86.0, "roam": 160.0}
const CORE := {"x0": -112.0, "z0": -112.0, "step": 1.0, "n": 225}
const CASTLE_PLATEAU := 15.0
const R_WALL := 9.6
const FAR_R := 2600.0
const APPROACH_LEN := 115.0
const SPAWN_HIDE := 45.0
const PAD_TOP_R := 2.82
const FAR_PROP_R := 135.0
const FAR_GRID := {"x0": -640.0, "step": 4.0, "n": 320}   # World.hFarC's cache, exported filled
const RING_INNER := {"terrain": 0.0, "far_0": 112.0, "far_1": 262.0, "far_2": 904.0}   # _buildFarTerrain's Ein per ring; far_1 and far_2 (V6.2: 220, 760) begin two of their steps later: _ring_join fills the gap

const GROUND_SHADER := preload("res://shaders/world/ks_ground.gdshader")
const WATER_SHADER := preload("res://shaders/world/ks_water.gdshader")
const SKY_SHADER := preload("res://shaders/world/ks_sky.gdshader")
const KS_MAT := preload("res://shaders/ks_vertex_pbr.tres")
const Daylight := preload("res://scripts/world/daylight.gd")
const MEADOW := preload("res://scripts/world/meadow.gd")
const FLORA_SHADER := preload("res://shaders/world/ks_flora.gdshader")
const ROCK_SHADER := preload("res://shaders/world/ks_rock.gdshader")
const TOWER_MAT := preload("res://shaders/ks_tower.tres")
## the land's colours by region base (ks_land.gdshaderinc): hollows, swells, dry drifts, bare rock; how much of V6.2's paint gives way; style (ks_ground)
## every realm's weather (shaders/world/ks_sky.gdshader): the clouds overhead: size (smaller = bigger), how much stays clear, softness, wisps above; where in the picture; clouds' lit
## and shaded side; veil over the sun; a colour a third of the way up and how much of it; cloud shadows on the land; the heaped clouds' height, how
## solid, turned how far round; how solid the clouds overhead are
const SKY := {
	"spring": [0.62, 0.30, 0.30, 0.55, Vector2(0.1, 0.3), "#ffffff", "#8fb0de", 0.0, "#5fa2e6", 0.3, 0.30, Vector3(0.80, 1.0, 0.10), 0.95],
	"autumn": [0.55, 0.32, 0.34, 0.6, Vector2(0.55, 0.1), "#ffeccb", "#cbb09c", 0.0, "#a9c3cc", 0.75, 0.22, Vector3(0.62, 0.95, 0.42), 0.92],
	"jungle": [0.50, 0.24, 0.30, 0.45, Vector2(0.7, 0.6), "#fffdf0", "#86aab4", 0.15, "#7fb6b8", 0.4, 0.34, Vector3(1.05, 1.0, 0.75), 0.95],
	"winter": [0.66, 0.36, 0.32, 0.65, Vector2(0.2, 0.8), "#ffffff", "#a9c4e8", 0.0, "#6ea4e0", 0.3, 0.16, Vector3(0.62, 0.9, 0.0), 0.95],
	"ruins": [0.46, 0.06, 0.34, 0.5, Vector2(0.4, 0.45), "#e6e1d4", "#7c8594", 0.75, "#8b949e", 0.5, 0.26, Vector3(0.72, 0.85, 0.6), 0.95],
	"ash": [0.48, 0.14, 0.34, 0.4, Vector2(0.85, 0.2), "#6e5450", "#1c1214", 0.0, "#3a1a1a", 0.6, 0.0, Vector3(0.62, 0.95, 0.3), 0.95],
	"volcano": [0.52, 0.10, 0.34, 0.4, Vector2(0.3, 0.7), "#7a625c", "#1e1615", 0.0, "#43261f", 0.6, 0.0, Vector3(0.75, 0.95, 0.85), 0.95]}
## the mountains: foot, heights, cap, where the cap begins (0..1 of the highest), how ragged, air over everything, more air over the feet
const PEAKS := {
	"spring": ["#3f6a34", "#6d7a78", "#f6faff", 0.52, 0.05, 0.38, 0.35], "autumn": ["#8a4a24", "#8d6a4c", "#e8c08a", 1.3, 0.05, 0.40, 0.35],
	"jungle": ["#2f5a34", "#9a9c8c", "#9ab09a", 1.3, 0.1, 0.45, 0.45], "winter": ["#4c6072", "#3e4a5c", "#f4f9ff", 0.30, 0.14, 0.34, 0.30],
	"ruins": ["#6e6248", "#8c7c62", "#b8ac90", 1.3, 0.1, 0.42, 0.35], "volcano": ["#33262a", "#4e4042", "#6a5c5a", 1.3, 0.1, 0.42, 0.5]}
const LAND := {
	"spring": ["#3a5a2c", "#6c8644", "#9c9054", "#857a6c", 0.74, 0], "autumn": ["#5c5a30", "#8c7446", "#96603e", "#776e64", 0.74, 0],
	"jungle": ["#274a2a", "#4c7038", "#747640", "#596050", 0.78, 0], "ruins": ["#55622f", "#878c4a", "#aa9a60", "#857f72", 0.72, 0],
	"winter": ["#a9bfd8", "#dfe8f2", "#c8d6e6", "#4f5863", 0.6, 1], "ash": ["#27262a", "#454247", "#5c5653", "#303036", 0.85, 2],
}
## what lies on the stones of each realm (moss, fallen leaves, snow, ash) and how thick
## the woods on the hills beyond the field: two kinds of tree, how much of the land they take (ks_ground)
const WOODS := {"spring": ["#1f4426", "#43702e", 0.50], "autumn": ["#74240e", "#b8741a", 0.56], "jungle": ["#123a1e", "#2f6428", 0.66], "winter": ["#1d3438", "#5d7a88", 0.48], "ruins": ["#34421f", "#5f6630", 0.42]}
const COVER := {"spring": ["#5f7a36", 0.75], "autumn": ["#8f7a34", 0.5], "jungle": ["#3f6a2c", 0.95], "ruins": ["#6a7440", 0.7], "winter": ["#f2f7fd", 1.0], "ash": ["#5c524c", 0.6]}
const ROCK_KINDS := ["rock", "stones", "basalt", "ember"]
const FLORA_KINDS := ["pine", "snowpine", "sakura", "maple", "ginkgo", "bamboo", "grass", "shrub", "deadtree", "burnt", "jtree", "palm", "fern", "reed", "lily"]

var map_index := -1
var map: Dictionary = {}          # MAPS[i] (data/maps.json) merged with the exported world.json
var region: Dictionary = {}       # REGIONS[map.region] (data/regions.json)
var region_key := ""
var map_seed := 1
var root: Node3D                  # everything World draws lives under this node
var wx: KsWeather              # rain, snow and ash that come and go
var fell: KsFell               # the trees near the fights, which can be cut and blown down
var built_ok := false
var day: Daylight                 # the hours going by over this realm (scripts/world/daylight.gd)
var day_on := true
var castle_h := 0.0
var water_y := -99.0
var plots: Array = []             # [{i, x, z, y, lvl, open, post, tower, pad, ring, sigil}]
var bridges: Array = []           # [{x, z, ax, az, half, hw, y, river}]
var rivers: Array = []            # [{n, d, a1, f1, p1, a2, f2, p2, w, t0, dt, wl}]
var lakes: Array = []             # [[x, z, r]]
var rock_solids: Array = []       # [[x, z, radius, top]]
var solids: KsSolids                 # what the captain runs into: boulders, trunks, houses, ruins (scripts/world/solids.gd)
var gates: Array = []             # [{x, z, si, gi, a}]
var paths: Array = []             # GamePath per route (built when scripts/enemies/game_path.gd exists; see Nav)
var gate_routes: Array = []       # per gate: route indices
var gate_of := PackedInt32Array() # route index -> gate
var props: Array = []             # [{type, far, mm: MultiMeshInstance3D, pts}]
var sun: DirectionalLight3D
var env: WorldEnvironment
var water_mat: ShaderMaterial
var flora_mat: ShaderMaterial    # shared by every flora MultiMesh (wind + see-through)
var ground_mats: Array[ShaderMaterial] = []
var foot_mat: ShaderMaterial     # the terraces under houses and ruins
var rock_mat: ShaderMaterial     # shared by boulders, basalt and ember stones
var meadow                         # Meadow (scripts/world/meadow.gd): the grass round the view; null on tiers without it
var meadow_tier := "high"

var _H := PackedFloat32Array()    # CORE heights (World.H)
var _HF := PackedFloat32Array()   # far heights, 4 m grid
var _lanes := {}
var _ring: ArrayMesh
var _g_of := {}
var _dir := ""
var _terrain_grid := {}           # the terrain grid's meta (world.json grids[0]), for rebuilding it

# ---------------------------------------------------------------- build

## V6.2 World.build(MAPS[map_index]). n_posts = tower posts bought in the castle (SAVE.castle.posts).
func build(index: int, n_posts := 0, parent: Node = null) -> void:
	dispose()
	var maps: Array = KsData.table("maps")
	var md: Dictionary = maps[index]
	var dir := "res://assets/world/%s/" % md.id
	_dir = dir
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "world.json"))
	map = md.duplicate(true)
	map.merge(meta, true)
	map_index = index
	region_key = md.region
	region = KsData.table("regions")[region_key]
	map_seed = int(md.seed)
	castle_h = meta.castleH
	water_y = meta.waterY
	_H = _read_f32(dir + "h_core.bin")
	_HF = _read_f32(dir + "h_far.bin")
	rivers = meta.rivers
	for rv in rivers:
		rv.wl = PackedFloat32Array(rv.wl)
	lakes = meta.lakes
	rock_solids = meta.rockSolids
	bridges = meta.bridges
	plots = []
	for i in meta.plots.size():
		var p: Dictionary = meta.plots[i]
		plots.append({"i": i, "x": p.x, "z": p.z, "y": p.y, "lvl": int(p.lvl), "open": bool(p.open), "post": false, "tower": null})
	for k in mini(n_posts, meta.posts.size()):
		var q: Array = meta.posts[k]
		plots.append({"i": plots.size(), "x": q[0], "z": q[1], "y": height(q[0], q[1]) + 0.32, "lvl": 1, "open": true, "post": true, "tower": null})
	map.plots = plots.map(func(p): return [p.x, p.z, p.lvl])

	ground_mats.clear()
	root = Node3D.new()
	root.name = "World"
	(parent if parent else _scene_root()).add_child(root)
	_build_env()
	var tgrid := {}
	for g in meta.grids: _rings[g.name] = g
	for g in meta.grids:
		var r := _build_grid(dir, g)
		if g.name == "terrain":
			tgrid = r
			_terrain_grid = g
	_build_glb(dir + "world.glb")
	_build_peaks()
	_build_water()
	_build_plot_markers()
	_build_props()
	_build_works()
	meadow = null
	if not tgrid.is_empty():
		meadow = MEADOW.new()
		meadow.build(self, tgrid, root)
		meadow.tier(meadow_tier)
	var Pf := get_node_or_null("/root/Perf")   # V6.2 batch 33: the quality tier thins grass / far woods as soon as a map is built
	if Pf and Pf.has_method("apply_world"): Pf.apply_world()
	gates = []
	var g_of := {}
	for gi in md.gates.size():
		for si in md.gates[gi].spawns:
			g_of[int(si)] = gi
	for si in md.spawns.size():
		var s: Array = md.spawns[si]
		gates.append({"x": s[0], "z": s[1], "si": si, "gi": g_of.get(si, 0), "a": atan2(s[1], s[0])})
	built_ok = true
	day = Daylight.new(self)
	_g_of = g_of
	_build_nav()
	_dress_shores(); _build_country()   # (these keep off the foes' roads, so the roads come first)
	solids = KsSolids.new(); solids.build(self); fell = KsFell.new(self); root.add_child(fell); wx = KsWeather.new(self); root.add_child(wx)
	root.add_child(KsBirds.far_flock(region.get("base", "spring"), index))
	built.emit(index)

## A tower post bought DURING a battle (V6.2 only added it at the next World.build): the next spot of world.json "posts" becomes
## a plot at once. The ground under it is levelled, its pad, ring and glyph appear, the grass leaves it, and Nav is rebuilt so new
## foes route round it (foes already marching keep their old GamePath). Returns the new plot, or null when all 16 are placed.
## Emits plot_added(plot) and Bus "plotAdded" (plot). A ~1 s hitch: call it while the shop / cards hold time.
func add_post() -> Variant:
	if not built_ok:
		return null
	var have := plots.filter(func(p): return p.post).size()
	if have >= map.posts.size():
		return null
	var q: Array = map.posts[have]
	var pl := {"i": plots.size(), "x": q[0], "z": q[1], "y": height(q[0], q[1]) + 0.32, "lvl": 1, "open": true, "post": true, "tower": null}
	plots.append(pl)
	map.plots = plots.map(func(p): return [p.x, p.z, p.lvl])
	# the ground: rebuild the battlefield grid with every post levelled
	var old := root.get_node_or_null("terrain")
	if old:
		old.free()
	var tgrid := _build_grid(_dir, _terrain_grid)
	_plot_marker(pl)
	# no grass tufts on the pad
	for pr in props:
		if pr.type != "grass":
			continue
		var mm: MultiMesh = pr.mm.multimesh
		for i in pr.pts.size():
			var t: Array = pr.pts[i]
			if Vector2(pl.x - t[0], pl.z - t[2]).length() < 4.0:
				mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(t[0], t[1], t[2])))
	if meadow:
		meadow.mmi.free()
		meadow = MEADOW.new()
		meadow.build(self, tgrid, root)
		meadow.tier(meadow_tier)
	_build_nav()
	plot_added.emit(pl)
	var bus := get_node_or_null("/root/Bus")
	if bus:
		bus.emit("plotAdded", pl)
	return pl

## Nav.build + makePaths + the gate routes (V6.2 does this inside World.build; add_post runs it again)
func _build_nav() -> void:
	# the hidden navigation grid and every camp's routes (V6.2: Nav.build + Nav.makePaths inside World.build)
	Nav.build(self)
	paths = Nav.make_paths(self)
	gate_routes = []
	for _g in map.gates:
		gate_routes.append([])
	gate_of.resize(Nav.routes.size())
	for ri in Nav.routes.size():
		var gi: int = _g_of.get(int(Nav.routes[ri].si), 0)
		gate_of[ri] = gi
		gate_routes[gi].append(ri)
		if ri < paths.size():
			paths[ri].set("gi", gi)
	for gi in gate_routes.size():
		if gate_routes[gi].is_empty():
			gate_routes[gi].append(0)
	_lanes = {}
	for rt in Nav.routes:
		for k in range(0, rt.pts.size(), 2):
			var p: Vector2 = rt.pts[k]
			if Vector2(p.x, p.y).length() < PLAY.r - 2:
				continue
			for dz in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					_lanes[Vector2i(floori(p.x / 6) + dx, floori(p.y / 6) + dz)] = true

func dispose() -> void:
	if root and is_instance_valid(root):
		root.queue_free()
	root = null
	built_ok = false; solids = null; fell = null; wx = null
	_bridge_mi.clear(); _open_b = -1; _open_k = 0.0
	plots = []; paths = []; gates = []; bridges = []; props = []; gate_routes = []
	sun = null; env = null

func _scene_root() -> Node:
	var t := get_tree()
	return t.current_scene if t.current_scene else t.root

static func _read_f32(path: String) -> PackedFloat32Array:
	return FileAccess.get_file_as_bytes(path).to_float32_array()

# ---------------------------------------------------------------- heights

## World.heightAt: the battlefield heightfield (CORE grid, triangle split like the mesh), the far country beyond it.
func height(x: float, z: float) -> float:
	var fx := x - CORE.x0
	var fz := z - CORE.z0
	var n: int = CORE.n
	if fx < 0.0 or fz < 0.0 or fx >= n - 1 or fz >= n - 1 or _H.is_empty():
		return _height_far(x, z)
	var i := int(fx); var j := int(fz)
	var u := fx - i; var v := fz - j
	var a := _H[j * n + i]; var b := _H[j * n + i + 1]; var c := _H[(j + 1) * n + i]; var d := _H[(j + 1) * n + i + 1]
	if u >= v:
		return a + (b - a) * u + (d - b) * v
	return a + (d - c) * u + (c - a) * v

func height_at(x: float, z: float) -> float:
	return height(x, z)

## World.hFarC: the far country (rolling hills to the horizon), bilinear on the 4 m grid; clamped past +-640 m.
func _height_far(x: float, z: float) -> float:
	if _HF.is_empty():
		return 0.0
	var n: int = FAR_GRID.n
	var fx := clampf((x - FAR_GRID.x0) / FAR_GRID.step, 0.0, n - 1.001)
	var fz := clampf((z - FAR_GRID.x0) / FAR_GRID.step, 0.0, n - 1.001)
	var i := int(fx); var j := int(fz); var u := fx - i; var v := fz - j; var k := j * n + i
	var a := _HF[k]; var b := _HF[k + 1]; var d := _HF[k + n]; var e := _HF[k + n + 1]
	return (a + (b - a) * u) * (1.0 - v) + (d + (e - d) * u) * v

## World.groundY: what stands under (x, z): land, the water's surface, or a bridge deck.
func ground_y(x: float, z: float) -> float:
	var g := height(x, z)
	if water_y > -50.0 and g < water_y:
		g = maxf(g, water_at(x, z))
	if not bridges.is_empty():
		var b = bridge_at(x, z, 0.4)
		if b:
			return maxf(g, deck_y(b, x, z))
	return g

## World.floorY: where feet find the bottom (river beds no deeper than `deep`; under a bridge if you are below it).
func floor_y(x: float, z: float, deep: float, y: float = NAN) -> float:
	var g := height(x, z)
	var w := -99.0
	if water_y > -50.0 and g < water_y:
		w = water_at(x, z)
		if w > g:
			g = w if region.get("ice", false) else maxf(g, w - deep)
	var b = bridge_at(x, z, 0.4) if not bridges.is_empty() else null
	if b:
		var d := deck_y(b, x, z)
		if w < -50.0 or is_nan(y) or y > d - 1.2 or g > d - 1.0:
			return maxf(g, d)
	return g

# ---------------------------------------------------------------- water

func river_off(rv: Dictionary, t: float) -> float:
	return rv.d + rv.a1 * sin(rv.f1 * t + rv.p1) + rv.a2 * sin(rv.f2 * t + rv.p2)

func river_dist(rv: Dictionary, x: float, z: float) -> float:
	var nx: float = rv.n[0]; var nz: float = rv.n[1]
	return absf(nx * x + nz * z - river_off(rv, -nz * x + nx * z))

func river_pt(rv: Dictionary, t: float) -> Vector2:
	var o := river_off(rv, t)
	return Vector2(o * rv.n[0] - t * rv.n[1], o * rv.n[1] + t * rv.n[0])

func lake_r(lk: Array, a: float) -> float:
	return lk[2] * (1.0 + 0.1 * sin(a * 3.0 + lk[0]) + 0.06 * sin(a * 5.0 - lk[1]))

func lake_dist(lk: Array, x: float, z: float) -> float:
	var dx: float = x - lk[0]; var dz: float = z - lk[1]
	return sqrt(dx * dx + dz * dz) - lake_r(lk, atan2(dz, dx))

func river_level(rv: Dictionary, t: float) -> float:
	var wl: PackedFloat32Array = rv.wl
	if wl.is_empty():
		return water_y
	var f := clampf((t - rv.t0) / rv.dt, 0.0, wl.size() - 1.001)
	var i := int(f)
	return lerpf(wl[i], wl[i + 1], f - i)

## a river's surface at a point: where the land falls away under its level (hollows far out, up to 25 m deep) it follows the land down,
## it hung over them as a flat sheet. Real beds are 1.4 m deep at most, so they keep their level.
const RIVER_DEEP := 1.6
func _surface(level: float, x: float, z: float) -> float: return minf(level, height(x, z) + RIVER_DEEP)

## the same for the drawn sheet, which is wider than the river (out = 0 in the river, 1 at the sheet's edge): over a hollow it thins out to the sides,
## and its edge always ends in the ground, not in the air
func _sheet(level: float, x: float, z: float, out: float) -> float:
	var h := height(x, z)
	var y := minf(level, h + lerpf(RIVER_DEEP, -0.5, 1.0 if out >= 1.0 else out * KsMath.sstep(RIVER_DEEP, RIVER_DEEP + 8.0, level - h)))
	return lerpf(y, level, KsMath.sstep(606.0, 638.0, maxf(absf(x), absf(z))))   # (height() knows nothing past 640 m)

## World.waterAt: the water surface here, or -99 where there is none.
func water_at(x: float, z: float) -> float:
	for rv in rivers:
		if river_dist(rv, x, z) < rv.w + 1.0:
			return _surface(river_level(rv, -rv.n[1] * x + rv.n[0] * z), x, z)
	for lk in lakes:
		if lake_dist(lk, x, z) < 1.5:
			return water_y
	return -99.0

func wet_at(x: float, z: float, m := 0.0) -> bool:
	for rv in rivers:
		if river_dist(rv, x, z) < rv.w + m:
			return true
	for lk in lakes:
		if lake_dist(lk, x, z) < m:
			return true
	return false

## 0 solid, 1 water, 2 lava, 3 ice (World.wetK)
func wet_k(x: float, z: float) -> int:
	if water_y < -50.0:
		return 0
	var w := water_at(x, z)
	if w > -50.0 and height(x, z) < w - 0.1 and not bridge_at(x, z, 0.4):
		return 2 if region.get("lava", false) else (3 if region.get("ice", false) else 1)
	return 0

func near_water(x: float, z: float) -> float:
	var d := 99.0
	for rv in rivers:
		d = minf(d, river_dist(rv, x, z) - rv.w)
	for lk in lakes:
		d = minf(d, lake_dist(lk, x, z))
	return 1.0 - KsMath.sstep(1.0, 6.0, d)

# ---------------------------------------------------------------- bridges, rocks, plots, lanes

func bridge_at(x: float, z: float, m := 0.0) -> Variant:
	for b in bridges:
		var dx: float = x - b.x; var dz: float = z - b.z
		var u: float = dx * b.ax + dz * b.az
		var v: float = -dx * b.az + dz * b.ax
		if absf(u) <= b.half + m and absf(v) <= b.hw + minf(m, 1.5):
			return b
	return null

func on_bridge(x: float, z: float) -> bool:
	return bridge_at(x, z, 0.6) != null

func deck_y(b: Dictionary, x: float, z: float) -> float:
	var u := clampf(((x - b.x) * b.ax + (z - b.z) * b.az) / (b.half * 2.0) + 0.5, 0.0, 1.0)
	return b.y + sin(u * PI) * 0.55

## World.rockPush: moves o (anything with x/z, e.g. a Dictionary) out of any rock; true if it moved.
func rock_push(o, rad := 0.5) -> bool:
	var moved := false
	for s in rock_solids:
		var dx: float = o.x - s[0]; var dz: float = o.z - s[1]
		var r: float = s[2] + rad
		var d2 := dx * dx + dz * dz
		if d2 >= r * r:
			continue
		var d := maxf(sqrt(d2), 1e-3)
		var k := (r - d) / d
		o.x += dx * k; o.z += dz * k
		moved = true
	return moved

func rock_hit(x: float, y: float, z: float) -> Variant:
	for s in rock_solids:
		var dx: float = x - s[0]; var dz: float = z - s[1]
		if dx * dx + dz * dz > s[2] * s[2] * 0.9:
			continue
		if y < ground_y(s[0], s[1]) + s[3]:
			return s
	return null

func pad_top_at(x: float, z: float) -> float:
	var top := -1e9
	for pl in plots:
		if pl.tower:
			continue
		var dx: float = x - pl.x; var dz: float = z - pl.z
		if dx * dx + dz * dz < PAD_TOP_R * PAD_TOP_R and pl.y > top:
			top = pl.y
	return top

func in_lane(x: float, z: float) -> bool:
	return _lanes.has(Vector2i(floori(x / 6), floori(z / 6)))

## loot lands inside the banner ring, m metres in (V6.2 inField)
func in_field(x: float, z: float, m := 5.0) -> Vector2:
	var r := sqrt(x * x + z * z)
	var l: float = PLAY.edge - m
	return Vector2(x * l / r, z * l / r) if r > l else Vector2(x, z)

## World.updatePlots(t, sel): the build rings pulse on empty, open plots; the gear sigil turns.
func update_plots(t: float, sel = null, dt := 1.0 / 60.0) -> void:
	var gk := 0.4 if region_key == "volcano" else 1.0   # (in the dark of the fire realms the full glow burns the wheel out to white)
	for pl in plots:
		var ring: MeshInstance3D = pl.get("ring")
		if ring == null:
			continue
		var empty: bool = pl.tower == null
		var target := 0.0
		if empty:
			target = (0.75 + 0.25 * sin(t * 3.0 + pl.i)) * gk if pl.open else 0.12
		elif is_same(sel, pl):
			target = 0.5
		var rm: StandardMaterial3D = ring.material_override
		var a := lerpf(rm.albedo_color.a, target, 1.0 - exp(-8.0 * dt))
		if not pl.open and empty:
			a = minf(a, 0.18)
		var c := Color(1.0, 0.824, 0.478) if pl.open else Color(0.533, 0.6, 0.667)
		rm.albedo_color = Color(c, a)
		ring.visible = a > 0.01
		var sig: MeshInstance3D = pl.sigil
		var sm: StandardMaterial3D = sig.material_override
		var sa := (0.45 + 0.2 * sin(t * 2.0 + pl.i)) * gk if (empty and pl.open) else 0.0
		sm.albedo_color = Color(1.0, 0.784, 0.376, sa)
		sig.rotation.y = t * 0.4
		var gr: Node3D = pl.get("gear")
		if gr:   # it turns while a tower may be built here, and is gone under one
			gr.visible = empty
			if pl.open: gr.rotation.y = t * 0.4
		sig.visible = sa > 0.01

## World.raycastGround: march along the ray and bisect; returns the hit point or null.
func raycast_ground(origin: Vector3, dir: Vector3, max_d := 400.0) -> Variant:
	var prev_t := 0.0
	if origin.y - ground_y(origin.x, origin.z) < 0.0:
		return null
	var t := 0.0
	var step := 0.6
	while t < max_d:
		t += step
		var p := origin + dir * t
		if p.y - ground_y(p.x, p.z) < 0.0:
			var a := prev_t; var b := t
			for _k in 18:
				var m := (a + b) * 0.5
				var q := origin + dir * m
				if q.y - ground_y(q.x, q.z) < 0.0:
					b = m
				else:
					a = m
			return origin + dir * b
		prev_t = t
		step = minf(step * 1.04, 4.0)
	return null

# ---------------------------------------------------------------- drawing

func _build_env() -> void:
	var sky: Dictionary = region.sky
	var fog: Dictionary = region.fog
	var L: Dictionary = region.light
	var gr: Dictionary = region.grade
	var e := Environment.new()
	var skm := ShaderMaterial.new()
	skm.shader = SKY_SHADER
	skm.set_shader_parameter("c_top", KsU.lin(sky.zenith))   # (as vectors: a Color handed to a plain vec3 uniform is darkened once more)
	skm.set_shader_parameter("c_hor", KsU.lin(fog.color))
	skm.set_shader_parameter("c_env_hor", KsU.lin(sky.horizon))
	skm.set_shader_parameter("c_sun", KsU.lin(sky.sun))
	skm.set_shader_parameter("c_bot", KsU.lin(sky.get("ground", "#5d7a52")))
	skm.set_shader_parameter("sun_dir", Vector3(sky.sunDir[0], sky.sunDir[1], sky.sunDir[2]).normalized())
	skm.set_shader_parameter("night", 1.0 if region.base == "ash" else 0.0)
	var wx: Array = SKY.get(region_key, SKY.spring)
	skm.set_shader_parameter("weather", Vector4(wx[0], wx[1], wx[2], wx[3])); skm.set_shader_parameter("weather_at", wx[4]); skm.set_shader_parameter("cloud_lit", KsU.lin(wx[5])); skm.set_shader_parameter("cloud_dark", KsU.lin(wx[6]))
	skm.set_shader_parameter("veil", wx[7]); skm.set_shader_parameter("c_mid", KsU.lin(wx[8])); skm.set_shader_parameter("mid_k", wx[9]); skm.set_shader_parameter("clouds", load("res://assets/world/flora/clouds.png")); for q in ["cloud_deck", "cloud_wisps"]: skm.set_shader_parameter(q, load("res://assets/world/flora/%s.png" % q))
	skm.set_shader_parameter("cloud_bank", load("res://assets/world/flora/cloud_bank.png")); skm.set_shader_parameter("bank", wx[11]); skm.set_shader_parameter("high_k", wx[12])
	if region.base == "ash": skm.set_shader_parameter("cloud_glow", Vector3(0.50, 0.085, 0.012)); skm.set_shader_parameter("c_moon", KsU.lin("#ffb089" if region_key == "ash" else "#ffe0c0")); skm.set_shader_parameter("moon_r", 0.062)
	var sk := Sky.new()
	sk.sky_material = skm
	e.background_mode = Environment.BG_SKY
	e.sky = sk
	# V6.2's hemisphere light: sky colour above, ground colour below (ambient from the sky, tinted)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	# V6.2 (three r149, legacy light units: a light of intensity I gives albedo * I * N.L, as Godot's energy does) lights every MAT
	# surface with the sun, a hemisphere light AND its studio env map (R.buildEnv, the sky's cubemap pass): ambient = hemi + env.
	# Godot's ambient is energy * mix(colour, sky, contribution): at 0.5 and energy 2 that is the sky's irradiance + the colour.
	var hs := KsMath.lin(L.hemiSky); var hg := KsMath.lin(L.hemiGround); var hk: float = L.hemiI
	var hc := hg.lerp(hs, 0.75) * hk
	e.ambient_light_color = Color(hc.r, hc.g, hc.b).linear_to_srgb()   # an Environment colour is sRGB
	e.ambient_light_energy = 2.0
	e.ambient_light_sky_contribution = 0.5
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color.html(fog.color)
	e.fog_depth_begin = fog.near
	e.fog_depth_end = fog.far
	e.fog_density = 1.0
	e.fog_sky_affect = 0.0
	KsLook.ambient(region)   # V6.2 hemi + env-map ambient, written by the lit shaders as IRRADIANCE
	KsLook.env(e, region)   # V6.2's composite: ACES + grade baked into a LUT, bloom off (scripts/fx/look.gd)
	e.ssao_enabled = false   # V6.2 had no SSAO (its shade is the cel fill + hemi + env); on it darkened every realm
	env = WorldEnvironment.new()
	env.environment = e
	root.add_child(env)
	var fx := get_node_or_null("/root/FX")
	if fx and fx.get("look"): fx.look.attach(root, e)
	sun = DirectionalLight3D.new()
	sun.light_color = Color.html(L.sun)
	sun.light_energy = L.sunI   # same units as V6.2 (see the ambient note above); the LUT carries its exposure and ACES
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 220.0
	sun.shadow_normal_bias = 1.0
	sun.shadow_blur = 0.5   # half the filter radius: at 1.0 the eight filter samples show as dots along every shadow edge (same cost)
	root.add_child(sun)
	var d := Vector3(sky.sunDir[0], sky.sunDir[1], sky.sunDir[2]).normalized()
	sun.look_at_from_position(d * 160.0, Vector3.ZERO, Vector3.UP if absf(d.y) < 0.99 else Vector3.FORWARD)

## the air between the camera and far land (linear colour, where it begins and ends, the most it may hide)
func air(c: Vector3, near: float, far: float, most := 0.62) -> void:
	for m in ground_mats: m.set_shader_parameter("haze", c); m.set_shader_parameter("haze_k", Vector3(near, far, most))

## hands a material the land's colours (the ground, the meadow)
func land_mat(m: ShaderMaterial) -> void:
	var L: Array = LAND.get(region.base, LAND.spring)
	for i in 4: m.set_shader_parameter(["land_lo", "land_hi", "land_dry", "land_rock"][i], KsU.lin(L[i]))
	m.set_shader_parameter("land_k", L[4]); m.set_shader_parameter("style", L[5])
	m.set_shader_parameter("cloud_sh", SKY.get(region_key, SKY.spring)[10])
	for t in ["land_tex", "land_far"]: m.set_shader_parameter(t, load("res://assets/world/flora/ground.png"))

## a ground grid (World._gridGeometry): one vertex per grid point, smooth normals from the neighbours, colour + mud.
func _build_grid(dir: String, g: Dictionary) -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(dir + g.name + ".bin")
	var n: int = g.nC
	var HH := bytes.slice(0, n * n * 4).to_float32_array()
	var C := bytes.slice(n * n * 4)
	var x0: float = g.x0; var S: float = g.S
	var ein: float = RING_INNER[g.name]
	var terrain: bool = g.name == "terrain"
	if terrain:
		_level_posts(HH, n)
	var nat := KsMath.nat()
	var mh := HH; var mc := C   # what is drawn; the field's own heights (HH) stay exact for the game
	if terrain:
		var j := _seam_join(dir, HH, C, n)
		mh = j[0]; mc = j[1]
	var arr: Array = nat.grid(mh, mc, n, x0, S, ein, FAR_R if g.name == "far_2" else 0.0, g.rough) if nat else _grid_gd(mh, mc, n, x0, S, ein, g)
	if terrain: _seam_normals(arr, n)
	else:
		if g.name == "far_0": _seam_skirt(arr)
		else: _ring_join(arr, dir, g, HH, C)
		if g.name != "far_2": _edge_normals(arr, HH, n, x0, S)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = g.name
	mi.mesh = m
	var mat := ShaderMaterial.new()
	mat.shader = GROUND_SHADER
	mat.set_shader_parameter("detail", 1.0 if g.ground else 0.0)
	land_mat(mat); mat.set_shader_parameter("fine", 0.0 if meadow_tier in ["lite", "low"] else 1.0); ground_mats.append(mat); mat.set_shader_parameter("water_y", water_y)
	var pd := []; for i in 6: pd.append(Vector4(lakes[i][0], lakes[i][1], lakes[i][2], 0) if i < lakes.size() else Vector4.ZERO)
	mat.set_shader_parameter("ponds", PackedVector4Array(pd))
	if WOODS.has(region.base) and not g.ground: var wd: Array = WOODS[region.base]; var wc := KsU.lin(wd[0]); mat.set_shader_parameter("woods", Vector4(wc.x, wc.y, wc.z, wd[2])); mat.set_shader_parameter("wood2", KsU.lin(wd[1]))
	air(KsU.lin(region.fog.color), region.fog.near, region.fog.far)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if not g.shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)
	if not terrain:
		return {}
	var ny: PackedFloat32Array = nat.grid_ny(HH, n, S) if nat else _ny_gd(HH, n, S)
	return {"n": n, "h": HH, "c": C, "ny": ny}

# ---- the seam at +-112 m, where the field (a point every 1 m) meets the first far ring (every 4 m) -------------------------------
# The ring's edge runs straight between its points while the field's follows every metre, up to 0.4 m apart, and their normals differ:
# a faint straight line. In the drawn mesh only, the field's last metres ease onto the ring's edge (heights, colours, normals).
const SEAM_H := 3      # metres over which the heights ease
const SEAM_C := 10     # and the colours and normals
var _seam_n := PackedVector3Array()   # the ring's normal under each point of the field's edge: 4 sides of 225

## grid index of the point d metres in from side s (0 z-, 1 z+, 2 x-, 3 x+), t metres along it
static func _seam_k(s: int, t: int, d: int, n: int) -> int:
	return d * n + t if s == 0 else (n - 1 - d) * n + t if s == 1 else t * n + d if s == 2 else t * n + n - 1 - d

func _seam_join(dir: String, HH: PackedFloat32Array, C: PackedByteArray, n: int) -> Array:
	var bytes := FileAccess.get_file_as_bytes(dir + "far_0.bin")
	var fn := 111   # far_0: 111 x 111 points, 4 m apart from -220, so the field's edges are its lines 27 and 83
	var F := bytes.slice(0, fn * fn * 4).to_float32_array()
	var h := HH.duplicate(); var c := C.duplicate()
	_seam_n = PackedVector3Array(); _seam_n.resize(4 * n)
	for s in 4:
		for t in n:
			var q := mini(t / 4, 55); var u := (t - q * 4) / 4.0
			var a: int = 27 + q; var o: int = 27 if s % 2 == 0 else 83
			var k0 := o * fn + a if s < 2 else a * fn + o
			var k1 := k0 + (1 if s < 2 else fn)
			var n0 := Vector3(F[k0 - 1] - F[k0 + 1], 8.0, F[k0 - fn] - F[k0 + fn]).normalized()
			var n1 := Vector3(F[k1 - 1] - F[k1 + 1], 8.0, F[k1 - fn] - F[k1 + fn]).normalized()
			_seam_n[s * n + t] = n0.lerp(n1, u).normalized()
			var e := _seam_k(s, t, 0, n); var e0 := _seam_k(s, q * 4, 0, n); var e1 := _seam_k(s, q * 4 + 4, 0, n)
			var dh := lerpf(F[k0], F[k1], u) - HH[e]
			var m := mini(t, n - 1 - t)   # each point belongs to its nearest side
			for d in mini(SEAM_H, m + 1):
				var k := _seam_k(s, t, d, n)
				h[k] = HH[k] + dh * (1.0 - float(d) / SEAM_H)
			for b in 4:
				var dc := lerpf(C[e0 * 4 + b], C[e1 * 4 + b], u) - C[e * 4 + b]
				if absf(dc) < 0.5: continue
				for d in mini(SEAM_C, m + 1):
					var k := _seam_k(s, t, d, n) * 4 + b
					c[k] = clampi(roundi(C[k] + dc * (1.0 - float(d) / SEAM_C)), 0, 255)
	return [h, c]

func _seam_normals(arr: Array, n: int) -> void:
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	if N.size() != n * n: return   # a field with holes: its points are not in the plain order below
	for s in 4:
		for t in n:
			for d in mini(SEAM_C, mini(t, n - 1 - t) + 1):
				var k := _seam_k(s, t, d, n); var i := k % n; var j := k / n
				# the order _grid_gd / KsLoad.grid give the points in: the first strip of quads makes rows 0 and 1 together
				var v := k if j > 1 else i + j * 2 if i < 2 else i * 2 + j
				N[v] = _seam_n[s * n + t].lerp(N[v], smoothstep(0.0, 1.0, float(d) / SEAM_C)).normalized()
	arr[Mesh.ARRAY_NORMAL] = N

## the ring laps 4 m under the field: its inner edge goes down out of sight, and still closes any hairline gap
func _seam_skirt(arr: Array) -> void:
	var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in P.size():
		if absf(P[i].x) < 110.0 and absf(P[i].z) < 110.0: P[i].y -= 2.0
	arr[Mesh.ARRAY_VERTEX] = P

# ---- the seams at +-220 m and +-760 m, where each far ring meets the next, coarser one -----------------------------------------------
# V6.2 laid one over the other: up to 5 m apart (19 m at the outer seam), a dark step in the land with a jump in its colour. A strip joins
# them: it starts from the finer ring's own edge points and ends in the coarser ring's, heights, colours and normals going over between.
const JOIN_ROWS := 5
var _rings := {}   # this realm's grids by name

## the normal of a grid's point; at its border from the last slope inside (a clamped neighbour would halve it)
static func _grid_n(H: PackedFloat32Array, n: int, S: float, i: int, j: int) -> Vector3:
	var a := maxi(i - 1, 0); var b := mini(i + 1, n - 1); var c := maxi(j - 1, 0); var d := mini(j + 1, n - 1)
	return Vector3((H[j * n + a] - H[j * n + b]) / (b - a), S, (H[c * n + i] - H[d * n + i]) / (d - c)).normalized()

func _edge_normals(arr: Array, H: PackedFloat32Array, n: int, x0: float, S: float) -> void:
	var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var x1 := x0 + (n - 1) * S
	for v in P.size():
		var p := P[v]
		if p.x <= x0 or p.z <= x0 or p.x >= x1 or p.z >= x1: N[v] = _grid_n(H, n, S, roundi((p.x - x0) / S), roundi((p.z - x0) / S))
	arr[Mesh.ARRAY_NORMAL] = N

func _ring_join(arr: Array, dir: String, g: Dictionary, H: PackedFloat32Array, C: PackedByteArray) -> void:
	var f: Dictionary = _rings["far_0" if g.name == "far_1" else "far_1"]   # the ring inside it
	var bytes := FileAccess.get_file_as_bytes(dir + f.name + ".bin"); var fn: int = f.nC; var fx: float = f.x0; var fs: float = f.S
	var FH := bytes.slice(0, fn * fn * 4).to_float32_array(); var FC := bytes.slice(fn * fn * 4)
	var n: int = g.nC; var S: float = g.S; var x0: float = g.x0; var lim: float = RING_INNER[g.name] - S
	var lo := ceili((-lim - x0) / S); var hi := floori((lim - x0) / S); var m := hi - lo   # the coarse ring's first lines
	var P: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]; var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]; var I: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var tri := func(a: int, b: int, c: int) -> void:   # Godot's faces are clockwise, seen from above
		var u := P[b] - P[a]; var w := P[c] - P[a]
		if u.x * w.z - u.z * w.x > 0.0: I.append(a); I.append(b); I.append(c)
		else: I.append(a); I.append(c); I.append(b)
	for s in 4:   # 0 z-, 1 z+, 2 x-, 3 x+
		var out := P.size()   # the coarse ring's own points along this side
		for k in m + 1:
			var i := lo + k if s < 2 else lo if s == 2 else hi; var j := lo + k if s > 1 else lo if s == 0 else hi; var q := j * n + i
			P.append(Vector3(x0 + i * S, H[q], x0 + j * S)); N.append(_grid_n(H, n, S, i, j)); col.append(Color(C[q * 4] / 255.0, C[q * 4 + 1] / 255.0, C[q * 4 + 2] / 255.0)); uv.append(Vector2(g.rough, 0.0)); uv2.append(Vector2(C[q * 4 + 3] / 255.0, -1.0))
		var first := P.size()
		for k in fn:
			var i := k if s < 2 else 0 if s == 2 else fn - 1; var j := k if s > 1 else 0 if s == 0 else fn - 1; var q := j * fn + i
			var p0 := Vector3(fx + i * fs, FH[q], fx + j * fs); var n0 := _grid_n(FH, fn, fs, i, j); var c0 := Color(FC[q * 4] / 255.0, FC[q * 4 + 1] / 255.0, FC[q * 4 + 2] / 255.0)
			var t := float(k) / (fn - 1) * m; var o := mini(int(t), m - 1); var u := t - o
			var p1 := P[out + o].lerp(P[out + o + 1], u); var n1 := N[out + o].lerp(N[out + o + 1], u); var c1 := col[out + o].lerp(col[out + o + 1], u); var m1 := lerpf(uv2[out + o].x, uv2[out + o + 1].x, u)
			for r in JOIN_ROWS:
				var w := float(r) / JOIN_ROWS; var p := p0.lerp(p1, w); var nn := n0.lerp(n1, w)
				if r > 0 and maxf(absf(p.x), absf(p.z)) < 630.0:   # where the land's real height is known it goes by that, and eases over to the coarse ring's
					var e := smoothstep(0.0, 1.0, w); p.y = lerpf(_height_far(p.x, p.z), p.y, e)
					nn = Vector3(_height_far(p.x - 4.0, p.z) - _height_far(p.x + 4.0, p.z), 8.0, _height_far(p.x, p.z - 4.0) - _height_far(p.x, p.z + 4.0)).normalized().lerp(nn, maxf(e, 1.0 - w * JOIN_ROWS))
				P.append(p); N.append(nn.normalized()); col.append(c0.lerp(c1, w)); uv.append(Vector2(lerpf(f.rough, g.rough, w), 0.0)); uv2.append(Vector2(lerpf(FC[q * 4 + 3] / 255.0, m1, w), -1.0))
		for k in fn - 1:
			for r in JOIN_ROWS - 1:
				var a := first + k * JOIN_ROWS + r; tri.call(a, a + 1, a + JOIN_ROWS + 1); tri.call(a, a + JOIN_ROWS + 1, a + JOIN_ROWS)
		var a := 0; var b := 0   # the last row to the coarse points: whichever line is behind goes on
		while a < fn - 1 or b < m:
			var va := first + a * JOIN_ROWS + JOIN_ROWS - 1
			if b >= m or (a < fn - 1 and float(a + 1) / (fn - 1) <= float(b + 1) / m): tri.call(va, va + JOIN_ROWS, out + b); a += 1
			else: tri.call(va, out + b, out + b + 1); b += 1
	arr[Mesh.ARRAY_VERTEX] = P; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_COLOR] = col; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = I

## the grid's mesh arrays. KsLoad.grid / grid_ny (native/src/ks_load.cpp) do the same: change both, then load_test
func _grid_gd(HH: PackedFloat32Array, C: PackedByteArray, n: int, x0: float, S: float, ein: float, g: Dictionary) -> Array:
	var vid := PackedInt32Array(); vid.resize(n * n); vid.fill(-1)
	var P := PackedVector3Array(); var N := PackedVector3Array(); var col := PackedColorArray(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array()
	var I := PackedInt32Array()
	var h_at := func(i: int, j: int) -> float:
		return HH[clampi(j, 0, n - 1) * n + clampi(i, 0, n - 1)]
	for j in n - 1:
		for i in n - 1:
			# keepQuad: the ring's hole (where the finer ground is) and, for the last ring, the circle of FAR_R
			var x := x0 + i * S; var z := x0 + j * S
			if ein > 0.0 and x >= -ein + S and x + S <= ein - S and z >= -ein + S and z + S <= ein - S:
				continue
			if g.name == "far_2" and Vector2(x + S / 2, z + S / 2).length() > FAR_R:
				continue
			var q := [j * n + i, j * n + i + 1, (j + 1) * n + i, (j + 1) * n + i + 1]
			var ok := true
			for k in q:
				if HH[k] < -1e8:
					ok = false
			if not ok:
				continue
			var ids := []
			for k in q:
				if vid[k] < 0:
					var ii: int = k % n; var jj: int = k / n
					var nx: float = h_at.call(ii - 1, jj) - h_at.call(ii + 1, jj)
					var nz: float = h_at.call(ii, jj - 1) - h_at.call(ii, jj + 1)
					vid[k] = P.size()
					P.append(Vector3(x0 + ii * S, HH[k], x0 + jj * S))
					N.append(Vector3(nx, 2.0 * S, nz).normalized())
					col.append(Color(C[k * 4] / 255.0, C[k * 4 + 1] / 255.0, C[k * 4 + 2] / 255.0, 1.0))
					uv.append(Vector2(g.rough, 0.0))
					uv2.append(Vector2(C[k * 4 + 3] / 255.0, -1.0))
				ids.append(vid[k])
			# diagonal (i,j)-(i+1,j+1), like heightAt; Godot faces are clockwise
			I.append_array([ids[0], ids[1], ids[3], ids[0], ids[3], ids[2]])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = P; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = I
	return arr

## normal.y of every terrain point (where grass can stand)
func _ny_gd(HH: PackedFloat32Array, n: int, S: float) -> PackedFloat32Array:
	var h_at := func(i: int, j: int) -> float:
		return HH[clampi(j, 0, n - 1) * n + clampi(i, 0, n - 1)]
	var ny := PackedFloat32Array(); ny.resize(n * n)
	for k in n * n:
		var ii := k % n; var jj := k / n
		var v := Vector3(h_at.call(ii - 1, jj) - h_at.call(ii + 1, jj), 2.0 * S, h_at.call(ii, jj - 1) - h_at.call(ii, jj + 1))
		ny[k] = v.y / v.length()
	return ny

## bought tower posts: the ground under each is levelled like V6.2's _flatten(H, x, z, 3.2, 6.5, H at the centre)
## (the export holds the field as built with no posts; V6.2 rebuilt it with them)
func _level_posts(HH: PackedFloat32Array, n: int) -> void:
	for pl in plots:
		if not pl.post:
			continue
		var cx: float = pl.x; var cz: float = pl.z
		var th := HH[roundi(cz + 112.0) * n + roundi(cx + 112.0)]
		for j in range(maxi(0, floori(cz - 6.5 + 112.0)), mini(n - 1, ceili(cz + 6.5 + 112.0)) + 1):
			for i in range(maxi(0, floori(cx - 6.5 + 112.0)), mini(n - 1, ceili(cx + 6.5 + 112.0)) + 1):
				var w := 1.0 - KsMath.sstep(3.2, 6.5, Vector2(i - 112.0 - cx, j - 112.0 - cz).length())
				if w > 0.0:
					HH[j * n + i] = lerpf(HH[j * n + i], th, w)
	_H = HH
	for pl in plots:
		if pl.post:
			pl.y = height(pl.x, pl.z) + 0.32

func _build_glb(path: String) -> void:
	var ps := load(path) as PackedScene
	if ps == null:
		push_error("World: no " + path)
		return
	var w := ps.instantiate()
	root.add_child(w)
	for mi in w.find_children("*", "MeshInstance3D", true, false):
		var nm: String = mi.name
		# V6.2's sun shadow covers only the field (a +-95 m box): far scenery (the fire mountain, ridges) casts none, or the
		# volcano's cone would put the whole battlefield in shade
		var wb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		if wb.position.x > 110.0 or wb.end.x < -110.0 or wb.position.z > 110.0 or wb.end.z < -110.0:
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nm.begins_with("ridge_"):
			mi.free()   # (V6.2's paper cut-outs; _build_peaks raises real ones)
		elif nm.begins_with("static") or nm.begins_with("pad_"):
			mi.free()   # (V6.2's bridges, banners, fire mountain and pads: _build_works, _build_peaks and _plot_marker make them)
		elif nm == "water":
			mi.free()   # (V6.2's surface; _build_water makes a finer one)
		elif nm == "sigil":
			mi.visible = false   # the template; _build_plot_markers copies it
		else:
			mi.material_override = KS_MAT   # vertex PBR (also when the import script did not run)

## the mountains round the horizon, and in the fire realms the volcano with its smoke (tools/world/peaks.gd)
func _build_peaks() -> void:
	var reg: String = "volcano" if region.base == "ash" else region.base; var pk: Array = PEAKS.get(reg, PEAKS.spring)
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/world/ks_peaks.gdshader")
	for i in 3: m.set_shader_parameter(["c_low", "c_high", "c_cap"][i], KsU.lin(pk[i]))
	m.set_shader_parameter("cap", Vector3(pk[3], pk[4], 0.42 if reg == "winter" else 0.08)); m.set_shader_parameter("air", Vector2(pk[5], pk[6])); m.set_shader_parameter("haze", KsU.lin(region.fog.color))
	m.set_shader_parameter("sun_col", KsU.lin(region.light.sun) * (0.45 if region.base == "ash" else 1.0)); m.set_shader_parameter("sun_dir", Vector3(region.sky.sunDir[0], region.sky.sunDir[1], region.sky.sunDir[2]).normalized())
	m.set_shader_parameter("land_far", load("res://assets/world/flora/ground.png"))
	if region.base == "ash": m.set_shader_parameter("amb", Vector3(2.6, 0.95, 0.6))
	var add := func(nm: String, me: Mesh, at: Vector3) -> void:
		var mi := MeshInstance3D.new(); mi.name = nm; mi.mesh = me; mi.material_override = m; mi.position = at; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)
	add.call("ridge_0", load("res://assets/world/peaks/%s.res" % reg), Vector3.ZERO)
	if region.base != "ash": return
	var a := -PI / 2 - 0.35; var c := Vector3(cos(a) * 560.0, 0, sin(a) * 560.0); c.y = height(c.x, c.z) - 6.0
	add.call("ridge_volcano", load("res://assets/world/peaks/volcano_cone.res"), c)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = QuadMesh.new(); (mm.mesh as QuadMesh).size = Vector2(2, 2)
	const N := 34; mm.instance_count = N; var r := RandomNumberGenerator.new(); r.seed = 4
	for i in N: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color((i + r.randf() * 0.7) / N, r.randf(), r.randf(), r.randf_range(0.8, 1.25)))
	var pm := ShaderMaterial.new(); pm.shader = preload("res://shaders/world/ks_plume.gdshader"); pm.set_shader_parameter("clouds", load("res://assets/world/flora/clouds.png"))
	var pi := MultiMeshInstance3D.new(); pi.name = "ridge_smoke"; pi.multimesh = mm; pi.material_override = pm; pi.position = c + Vector3(0, 150, 0); pi.custom_aabb = AABB(Vector3(-150, -60, -250), Vector3(500, 560, 400)); pi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(pi)

## the surface of every river and lake: UV = metres along / across the current, UV2.x = how fast it runs. Lava gets a few lights along its banks.
func _build_water() -> void:
	if water_y < -50.0: return
	var P := PackedVector3Array(); var U := PackedVector2Array(); var U2 := PackedVector2Array(); var I := PackedInt32Array(); var lamps := []
	for rv in rivers:
		var t := -2600.0; var n := 0; var b := P.size(); const W := 16
		while t <= 2600.0:
			var c := river_pt(rv, t); var d := (river_pt(rv, t + 0.5) - river_pt(rv, t - 0.5)).normalized(); var at := absf(t)
			var hw: float = rv.w + 6.0 + KsMath.sstep(100.0, 600.0, at) * 30.0; var y := river_level(rv, t)
			for k in W + 1:
				var q := (k / float(W) * 2.0 - 1.0) * hw; var px := c.x - d.y * q; var pz := c.y + d.x * q; P.append(Vector3(px, _sheet(y, px, pz, clampf((absf(q) - rv.w - 1.0) / (hw - rv.w - 1.0), 0.0, 1.0)), pz)); U.append(Vector2(t, q)); U2.append(Vector2(clampf(1.15 - absf(q) / (rv.w + 1.0), 0.25, 1.0), 0))
			if n > 0:
				for k in W: var a := b + (n - 1) * (W + 1) + k; I.append_array([a, a + W + 1, a + 1, a + 1, a + W + 1, a + W + 2])
			if at < 90.0 and n % 13 == 0: lamps.append(Vector3(c.x, y, c.y))
			n += 1; t += 2.0 if at < 300.0 else (4.0 if at < 600.0 else 24.0)
	for lk in lakes:
		var b := P.size(); const S := 56
		for j in 5:
			for i in S + 1:
				var a := i / float(S) * TAU; var r := (lake_r(lk, a) + 4.0) * j / 4.0; var v := Vector3(lk[0] + cos(a) * r, water_y, lk[1] + sin(a) * r)
				P.append(v); U.append(Vector2(v.x - lk[0], v.z - lk[1])); U2.append(Vector2(0, lk[2]))
				if j < 4 and i < S: var q := b + j * (S + 1) + i; I.append_array([q, q + S + 1, q + 1, q + 1, q + S + 1, q + S + 2])
		for i in 5 if lk[2] > 8.0 else 3: var a: float = i * TAU / (5 if lk[2] > 8.0 else 3); lamps.append(Vector3(lk[0] + cos(a) * lk[2] * 0.72, water_y, lk[1] + sin(a) * lk[2] * 0.72))
	var arr := []; arr.resize(Mesh.ARRAY_MAX); var N := PackedVector3Array(); N.resize(P.size()); N.fill(Vector3.UP)
	arr[Mesh.ARRAY_VERTEX] = P; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_TEX_UV2] = U2; arr[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	water_mat = ShaderMaterial.new(); water_mat.shader = WATER_SHADER; water_mat.set_shader_parameter("water_col", KsU.lin(region.water))
	water_mat.set_shader_parameter("mode", 2 if region.get("lava", false) else (1 if region.get("ice", false) else 0)); water_mat.set_shader_parameter("water_tex", load("res://assets/world/flora/water.png"))
	water_mat.set_shader_parameter("bank_col", KsU.lin(LAND.get(region.base, LAND.spring)[0]) * 0.8); water_mat.set_shader_parameter("koi", 1.0 if region.base in ["spring", "autumn", "jungle"] else 0.0)
	var mi := MeshInstance3D.new(); mi.name = "water"; mi.mesh = m; mi.material_override = water_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)
	if region.get("lava", false):
		for p in lamps:
			var l := OmniLight3D.new(); l.name = "lava_light"; l.light_color = Color("#ff6a24"); l.light_energy = 5.0; l.omni_range = 15.0; l.omni_attenuation = 1.3; l.light_specular = 0.2; l.position = p + Vector3(0, 1.3, 0)
			l.distance_fade_enabled = true; l.distance_fade_begin = 90.0; l.distance_fade_length = 30.0; root.add_child(l)

func _build_plot_markers() -> void:
	for pl in plots:
		_plot_marker(pl)

## a plot: its stone pad with a bronze wheel let into it, its build ring, and the glow that turns with the wheel (World.updatePlots)
func _plot_marker(pl: Dictionary) -> void:
	var tmpl: MeshInstance3D = root.find_child("sigil", true, false)
	if _ring == null:
		_ring = _ring_mesh(2.0, 2.45, 48)
	for q in [["pad", 0.0], ["gear", 0.262]]:
		var mi := MeshInstance3D.new(); mi.name = "%s_%d" % [q[0], pl.i]; mi.mesh = load("res://assets/world/props/%s/%s_0.res" % [region_key, q[0]]); mi.material_override = TOWER_MAT
		mi.position = Vector3(pl.x, pl.y - 0.32, pl.z) if q[0] == "pad" else Vector3(0, q[1], 0); (root if q[0] == "pad" else pl.pad).add_child(mi); pl[q[0]] = mi   # (the wheel is the pad's child: hidden with it)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := MeshInstance3D.new()
	ring.mesh = _ring
	ring.material_override = _glow_mat(Color(1.0, 0.824, 0.478, 0.0))
	ring.position = Vector3(pl.x, pl.y + 0.03, pl.z)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	root.add_child(ring)
	pl.ring = ring
	var sig := MeshInstance3D.new()
	if tmpl:
		sig.mesh = tmpl.mesh
	sig.material_override = _glow_mat(Color(1.0, 0.784, 0.376, 0.0))
	sig.position = Vector3(pl.x, pl.y + 0.04, pl.z)
	sig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sig.visible = false
	root.add_child(sig)
	pl.sigil = sig

func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = false
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	m.render_priority = 3
	return m

func _ring_mesh(r0: float, r1: float, seg: int) -> ArrayMesh:
	var P := PackedVector3Array(); var I := PackedInt32Array()
	for k in seg + 1:
		var a := TAU * k / seg
		P.append(Vector3(cos(a) * r0, 0, sin(a) * r0)); P.append(Vector3(cos(a) * r1, 0, sin(a) * r1))
		if k < seg:
			var b := k * 2
			I.append_array([b, b + 1, b + 3, b, b + 3, b + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = P; arr[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## props: one MultiMesh per kind (V6.2 drew one InstancedMesh per kind; '@far' kinds are the light trees, no shadow)
## V6.2 strewed plants evenly, one by one. Nature doesn't: the woods on the hills draw together into groves with open slopes between, ferns and tall
## grass into drifts. Each plant moves part of the way to the heart of its patch, if there is room for it there. (Before KsSolids reads where the trunks are.)
func _gather() -> void:
	var walls := []
	for q in map.props: if q.kind in ["house", "hut", "ruinhouse", "ruinwall"]: for t in q.pts: walls.append(Vector2(t[0], t[2]))
	for q in map.props:
		var tree: bool = q.far and q.kind in FLORA_KINDS and q.kind != "fern"
		if not (tree or q.kind in ["fern", "grass"]): continue
		var S := 34.0 if tree else (15.0 if q.far else 7.5); var pull := 0.62 if tree else (0.78 if q.kind == "fern" else 0.6)
		for t in q.pts:
			var c := Vector2(floorf(t[0] / S), floorf(t[2] / S)); var h := absi(hash(Vector3i(int(c.x), int(c.y), map_seed))); var o := Vector2(t[0], t[2])
			if tree and h % 7 == 0: continue   # here and there a tree still stands alone
			var n := o.lerp((c + Vector2(0.25 + 0.5 * (h % 101) / 100.0, 0.25 + 0.5 * (h / 101 % 101) / 100.0)) * S, pull * (0.7 + 0.3 * fposmod(t[3] * 7.0, 1.0)))
			if n.length() < (134.0 if q.far else 19.0) or (n.length() > 130.0 and not q.far) or wet_at(n.x, n.y, 1.5): continue
			if plots.any(func(p): return Vector2(p.x, p.z).distance_squared_to(n) < 13.0) or (tree and walls.any(func(w): return w.distance_squared_to(n) < 36.0)): continue
			t[1] += height(n.x, n.y) - height(o.x, o.y); t[0] = n.x; t[2] = n.y

func _build_props() -> void:
	props = []; _gather()
	flora_mat = ShaderMaterial.new()
	flora_mat.shader = FLORA_SHADER
	var posts := plots.filter(func(p): return p.post)
	flora_mat.set_shader_parameter("leaves", load("res://assets/world/flora/leaves.png"))
	flora_mat.set_shader_parameter("bark", load("res://assets/fx/tower_detail.png"))
	foot_mat = null; rock_mat = ShaderMaterial.new(); rock_mat.shader = ROCK_SHADER; land_mat(rock_mat)
	var cv: Array = COVER.get(region.base, COVER.spring); var cc := KsU.lin(cv[0])
	rock_mat.set_shader_parameter("rock_col", KsU.lin(LAND.get(region.base, LAND.spring)[3])); rock_mat.set_shader_parameter("cover", Vector4(cc.x, cc.y, cc.z, cv[1]))
	for q in map.props:
		var flora: bool = q.kind in FLORA_KINDS
		var meshes := _prop_meshes(q, flora)
		if meshes.is_empty(): continue
		var all: Array = q.pts; _footings(q.kind, all)
		if q.far and (KsSolids.ROUND.has(q.kind) or KsSolids.BOX.has(q.kind)):   # those he can walk up to come first in the list, and thin() leaves them all: he ran into trunks nobody had drawn
			all = all.filter(_in_reach) + all.filter(func(t): return not _in_reach(t))
		if q.kind == "grass" and posts.size():   # no tufts on a bought post's pad
			all = all.filter(func(t): return posts.all(func(p): return Vector2(p.x - t[0], p.z - t[2]).length() >= 4.0))
		if q.kind in ["grass", "fern"] and not q.far:   # nor growing out of a boulder
			all = all.filter(func(t): return rock_solids.all(func(o): return Vector2(o[0] - t[0], o[1] - t[2]).length() >= o[2] * 0.95))
		if q.far and q.kind.begins_with("ruin"):   # those he can walk up to are whole, only the ones on the hills are simple
			var close := all.filter(func(t): return Vector2(t[0], t[2]).length() < 160.0); all = all.filter(func(t): return Vector2(t[0], t[2]).length() >= 160.0)
			var ms := _prop_meshes({"kind": q.kind, "key": q.kind, "far": false}, false)
			for v in ms.size():
				var pts: Array = range(v, close.size(), ms.size()).map(func(i): return close[i])
				if pts.size(): props.append({"type": q.kind, "far": false, "mm": _scatter("props_%s_close_%d" % [q.kind, v], q.kind, ms[v], pts, true), "pts": pts}); _terraces("terrace_%s_close_%d" % [q.kind, v], q.kind, pts, false, true)
		for v in meshes.size():   # the shapes of a kind share its places out in turn (the places are shuffled, so thin() may cut any of them)
			var pts: Array = all if meshes.size() == 1 else range(v, all.size(), meshes.size()).map(func(i): return all[i])
			if pts.is_empty(): continue
			props.append({"type": q.kind, "far": q.far, "mm": _scatter("props_%s_%d" % [q.key, v], q.kind, meshes[v], pts, q.shadow), "pts": pts}); _terraces("terrace_%s_%d" % [q.key, v], q.kind, pts, q.far and q.kind != "house", true if q.kind == "house" else q.shadow)
	_dress_rocks()

func _scatter(nm: String, kind: String, mesh: Mesh, pts: Array, shadow: bool) -> MultiMeshInstance3D:   # pts = [[x, y, z, turn, scale]]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = pts.size()
	for i in pts.size():
		var t: Array = pts[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3.ONE * t[4]), Vector3(t[0], t[1], t[2])))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.material_override = flora_mat if kind in FLORA_KINDS else (rock_mat if kind in ROCK_KINDS else (TOWER_MAT if mesh is ArrayMesh and mesh.resource_path.ends_with(".res") else KS_MAT))
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shadow and kind == "ember": mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # (low and glowing: a shadow would only cost)
	elif shadow and kind in ["basalt", "house", "hut", "ruinhouse", "ruinwall"]:   # a wall of columns, a house throws the shadow of its simpler self: same outline, a fraction of the triangles
		var fm := load(mesh.resource_path.replace(".res", "@far.res")) as Mesh if mesh.resource_path.ends_with(".res") and not "@far" in mesh.resource_path else null
		if fm:
			var m2 := mm.duplicate() as MultiMesh; m2.mesh = fm; var sh := MultiMeshInstance3D.new(); sh.name = "shade"; sh.multimesh = m2; sh.material_override = mmi.material_override
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mmi.add_child(sh)
	root.add_child(mmi)
	return mmi

## terraces for houses and ruins that tools/world/site_buildings.gd has not cut to the land beforehand
func _footings(kind: String, pts: Array) -> void:
	if not KsFooting.has(kind): return
	for t in pts: if t.size() < 9: KsFooting.fit(kind, t, func(x: float, z: float) -> Vector2: var h := height(x, z); return Vector2(h, h))

## the terraces under pts, houses or ruins that stand as KsFooting.fit left them (same order as theirs, so thin() leaves out both together)
func _terraces(nm: String, kind: String, pts: Array, far: bool, shadow: bool) -> void:
	if not KsFooting.has(kind): return
	if foot_mat == null:
		foot_mat = rock_mat.duplicate(); foot_mat.shader = KsFooting.SHADER
	var mmi: MultiMeshInstance3D
	for shade: bool in ([false, true] if shadow else [false]):   # (its shadow is that of the plain one: the stones along the rim would only cost)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true   # (colours: without them the Compatibility renderer multiplies the custom data into COLOR)
		mm.mesh = load("res://assets/world/props/base/%s%s.res" % [kind, "@far" if far or shade else ""]); mm.instance_count = pts.size()
		for i in pts.size():
			var t: Array = pts[i]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3.ONE * t[4]), Vector3(t[0], t[1], t[2]))); mm.set_instance_color(i, Color.WHITE); mm.set_instance_custom_data(i, Color(t[5], t[6], t[7], t[8]))
		var mi := MultiMeshInstance3D.new(); mi.name = nm; mi.multimesh = mm; mi.material_override = foot_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if shade: mi.name = "shade"; mmi.add_child(mi)
		else: mmi = mi; root.add_child(mi)
	props.append({"type": "terrace", "far": far, "mm": mmi, "pts": pts})

## The captain is down under a bridge: it opens round the middle of the screen, where he is, and closes again once he is out (its shadow stays).
## i = which bridge (-1: none), called every frame by Captain._see_past.
var _bridge_mi: Array[MeshInstance3D] = []
var _open_b := -1
var _open_k := 0.0
var _open_mat: ShaderMaterial
func open_bridge(i: int, real_dt: float) -> void:
	if _open_b < 0 and i < 0: return
	if i >= 0 and i != _open_b:
		if _open_b >= 0: _bridge_mi[_open_b].material_override = TOWER_MAT
		if _open_mat == null: _open_mat = TOWER_MAT.duplicate(); _open_mat.shader = Tower.INSIDE; _open_mat.set_shader_parameter("fade", 0.0)
		_open_b = i; _open_k = 0.0; _bridge_mi[i].material_override = _open_mat
	_open_k = move_toward(_open_k, 1.0 if i >= 0 else 0.0, real_dt * 5.0)
	_open_mat.set_shader_parameter("clear_r", maxf(0.001, _open_k * OPEN_R))
	if _open_k <= 0.0 and i < 0: _bridge_mi[_open_b].material_override = TOWER_MAT; _open_b = -1
const OPEN_R := 0.42   # of the screen's height

## the bridge between the eye and somebody below its deck, or -1
func bridge_over(at: Vector3, eye: Vector3) -> int:
	for i in bridges.size():
		var b: Dictionary = bridges[i]
		if Vector2(at.x - b.x, at.z - b.z).length_squared() > 400.0 or at.y > deck_y(b, at.x, at.z) - 1.2: continue
		for q in 6:
			var p := at.lerp(eye, q / 5.0); var dx: float = p.x - b.x; var dz: float = p.z - b.z
			if absf(dx * b.ax + dz * b.az) <= b.half + 0.6 and absf(-dx * b.az + dz * b.ax) <= b.hw + 0.6: return i
	return -1

## bridges (the mesh is 16 m long, its deck's top is deck_y's curve) and the clans' banners round the field
func _build_works() -> void:
	var dir := "res://assets/world/props/%s/" % region_key
	for b in bridges:
		var mi := MeshInstance3D.new(); mi.name = "bridge"; mi.mesh = load(dir + "bridge_0.res"); mi.material_override = TOWER_MAT
		mi.transform = Transform3D(Basis(Vector3(b.ax, 0, b.az) * (b.half / 8.0), Vector3.UP, Vector3(-b.az, 0, b.ax)), Vector3(b.x, b.y, b.z)); root.add_child(mi); _bridge_mi.append(mi)
	var put := [[], []]
	for i in 32:
		var a := (i + 0.5) / 32.0 * TAU; var p := Vector2(cos(a), sin(a)) * (PLAY.edge + 1.0)
		if wet_at(p.x, p.y, 1.5) or bridge_at(p.x, p.y, 2.0) or map.spawns.any(func(s): return absf(angle_difference(atan2(s[1], s[0]), a)) < 0.07): continue
		put[i % 2].append([p.x, height(p.x, p.y), p.y, atan2(p.x, p.y) + 0.35 + sin(i * 1.7) * 0.25, 1.0 + 0.08 * sin(i * 2.9)])
	for v in 2: _scatter("banners_%d" % v, "banner", load(dir + "banner_%d.res" % v), put[v], true)

## what people left in the country beyond the banners: [kind, how many, beside a house, half its size, looks to the castle]
const COUNTRY := {
	"spring": [["torii", 3, false, 3.0], ["field", 5, true, 4.2], ["well", 3, true, 1.3], ["cart", 4, true, 1.8], ["jizo", 5, false, 1.2], ["wreck", 3, false, 4.6]],
	"autumn": [["torii", 3, false, 3.0], ["hayrack", 9, true, 2.8], ["well", 3, true, 1.3], ["cart", 4, true, 1.8], ["jizo", 5, false, 1.2], ["wreck", 3, false, 4.6]],
	"jungle": [["torii", 4, false, 3.0], ["well", 3, true, 1.3], ["jizo", 7, false, 1.2], ["wreck", 4, false, 4.6]],
	"winter": [["torii", 3, false, 3.0], ["woodpile", 5, true, 2.6], ["well", 2, true, 1.3], ["jizo", 6, false, 1.2], ["wreck", 3, false, 4.6]],
	"ruins": [["ruinhouse", 5, true, 3.3], ["ruinwall", 5, true, 3.2], ["torii", 4, false, 3.0], ["cart", 6, true, 1.8], ["well", 4, true, 1.3], ["jizo", 6, false, 1.2], ["wreck", 5, false, 4.6]],
	"ash": [["torii", 4, false, 3.0], ["wreck", 8, false, 4.6]], "volcano": [["torii", 4, false, 3.0], ["wreck", 8, false, 4.6]]}
var country := []   # [{kind, pts}] as map.props has them (KsSolids reads both)

func _build_country() -> void:
	country = []; var r := RandomNumberGenerator.new(); r.seed = map_seed * 31 + 9; var homes := []; var full := []   # [x, z, radius] of what stands already
	for p in map.props:
		var rad: float = {"house": 3.4, "hut": 2.8, "ruinhouse": 3.2, "ruinwall": 3.2, "lantern": 0.8}.get(p.kind, 0.0 if p.kind in ["grass", "fern", "shrub"] else 1.6); if rad == 0.0: continue
		for t in p.pts:
			var d := Vector2(t[0], t[2]).length(); if d < 80.0 or d > 200.0: continue
			full.append([t[0], t[2], rad * t[4]]); if p.kind in ["house", "hut", "ruinhouse"]: homes.append(t)
	for s in rock_solids: full.append([s[0], s[1], s[2]])
	for q in COUNTRY.get(region_key, []):
		var pts := []; var R: float = q[3]
		for k in q[1]:
			for tr in 60:
				var x: float; var z: float
				if q[2] and homes.size() and tr < 40: var h: Array = homes[r.randi() % homes.size()]; var a := r.randf() * TAU; var d := r.randf_range(4.5, 9.0) + R; x = h[0] + cos(a) * d; z = h[2] + sin(a) * d
				else: var a := r.randf() * TAU; var d := r.randf_range(PLAY.edge + 5.0 + R, 150.0); x = cos(a) * d; z = sin(a) * d
				if Vector2(x, z).length() < PLAY.edge + 3.0 + R or wet_at(x, z, R + 1.0) or in_lane(x, z) or in_lane(x + R, z) or in_lane(x - R, z) or in_lane(x, z + R) or in_lane(x, z - R): continue
				var y := height(x, z); var lo := y; var hi := y
				for i in 6: var a := i / 6.0 * TAU; var g := height(x + cos(a) * R, z + sin(a) * R); lo = minf(lo, g); hi = maxf(hi, g)
				if hi - lo > 0.32 * R + 0.15 or full.any(func(o): return Vector2(o[0] - x, o[1] - z).length() < o[2] + R + 0.4) or map.spawns.any(func(s): return Vector2(s[0] - x, s[1] - z).length() < 9.0): continue
				full.append([x, z, R]); pts.append([x, lerpf(lo, y, 0.6), z, (atan2(x, z) + PI + r.randf_range(-0.3, 0.3)) if q[0] in ["torii", "jizo"] else r.randf() * TAU, r.randf_range(0.94, 1.1)]); break
		_footings(q[0], pts)
		if pts.size(): _terraces("terrace_country_" + q[0], q[0], pts, false, true)
		if pts.size(): country.append({"kind": q[0], "pts": pts}); _scatter("country_" + q[0], q[0], load("res://assets/world/props/%s/%s_0.res" % [region_key, q[0]]), pts, true)

## what grows and lies along the water: reeds in the shallows, lilies on still lakes, stones on the banks
func _dress_shores() -> void:
	if water_y < -50.0: return
	var r := RandomNumberGenerator.new(); r.seed = map_seed * 97 + 5; var put := {"reed": [], "lily": [], "stones": [], "grass": []}; var lava: bool = region.get("lava", false); var ice: bool = region.get("ice", false)
	var place := func(kind: String, x: float, z: float, y: float, s: float) -> void:
		if bridge_at(x, z, 2.5) or in_lane(x, z) or plots.any(func(p): return Vector2(p.x - x, p.z - z).length() < 3.8): return
		put[kind].append([x, y, z, r.randf() * TAU, s])
	# walk along every shore: spot(u, out) = the point u along it, out metres from its edge toward the land
	var walk := func(n: int, spot: Callable, lake: bool) -> void:
		var clump := 0.0
		for i in n:
			var u := (i + r.randf()) / n; clump = clampf(clump + r.randf_range(-0.5, 0.45), 0.0, 1.0); var side := -1.0 if r.randf() < 0.5 else 1.0
			var a: Vector2 = spot.call(u, side, r.randf_range(-0.5, 0.35)); var g := height(a.x, a.y); var w := water_at(a.x, a.y)
			if clump > 0.45 and not lava and w > -50.0 and g > w - 0.55 and g < w + 0.25: place.call("reed", a.x, a.y, g + 0.25, r.randf_range(0.75, 1.2))
			elif g > w - 0.12 and r.randf() < (0.5 if not lava else 0.8): place.call("stones", a.x, a.y, g - 0.04, r.randf_range(1.3, 3.4))
			if not lava and r.randf() < 0.75 * clump:   # tall grass leans over the edge, in drifts, so the turf doesn't end in a line
				var o: Vector2 = spot.call(u, side, r.randf_range(0.25, 1.1)); place.call("grass", o.x, o.y, height(o.x, o.y), r.randf_range(0.6, 1.0))
			if lake and not lava and not ice and r.randf() < 0.22:
				var b: Vector2 = spot.call(u, side, r.randf_range(-3.2, -1.3)); if height(b.x, b.y) < water_y - 0.2: place.call("lily", b.x, b.y, water_y + 0.01, r.randf_range(0.8, 1.3))
	for rv in rivers: walk.call(170, func(u: float, side: float, out: float) -> Vector2:
		var t := lerpf(-115.0, 115.0, u); var c := river_pt(rv, t); var d := (river_pt(rv, t + 0.5) - river_pt(rv, t - 0.5)).normalized().orthogonal() * side; var y := river_level(rv, t); var e: float = rv.w * 0.6
		while e < rv.w + 5.0 and height(c.x + d.x * e, c.y + d.y * e) < y: e += 0.2   # (out to where the bank meets the water)
		return c + d * (e + out), false)
	for lk in lakes: walk.call(int(lk[2] * 8.0), func(u: float, _s: float, out: float) -> Vector2: var a := u * TAU; return Vector2(lk[0], lk[1]) + Vector2(cos(a), sin(a)) * (lake_r(lk, a) + out), true)
	_put_dress("shore", put, ["reed"])

func _put_dress(nm: String, put: Dictionary, casts: Array) -> void:
	for k in put:
		var ms := _prop_meshes({"kind": k, "key": k, "far": false}, true)
		for v in ms.size():
			var pts := range(v, put[k].size(), ms.size()).map(func(i): return put[k][i])
			if pts.size(): _scatter("%s_%s_%d" % [nm, k, v], k, ms[v], pts, k in casts)

## what gathers round a boulder: small stones, tall grass, a bush or ferns (looks only: nothing here is solid)
func _dress_rocks() -> void:
	var r := RandomNumberGenerator.new(); r.seed = map_seed * 53 + 11
	var bush := "fern" if region.base == "jungle" else ("shrub" if region.base in ["spring", "autumn", "ruins"] else "")
	var put := {"stones": [], "grass": []}
	if bush != "": put[bush] = []
	for s in rock_solids:
		var big: bool = s[2] > 1.4
		for k in (9 if big else 4):
			var kind: String = "stones" if k % 3 == 0 else (bush if k == 1 and big and bush != "" else "grass"); var a := r.randf() * TAU
			var d: float = s[2] * r.randf_range(0.98, 1.15) + (0.35 if kind == bush else 0.05); var x: float = s[0] + cos(a) * d; var z: float = s[1] + sin(a) * d
			if wet_at(x, z, 0.5) or plots.any(func(p): return Vector2(p.x - x, p.z - z).length() < 3.6) or rock_solids.any(func(o): return Vector2(o[0] - x, o[1] - z).length() < o[2] * 0.92): continue
			put[kind].append([x, height(x, z) - 0.05, z, r.randf() * TAU, r.randf_range(0.7, 1.25) * (0.75 if kind == bush else 1.0)])
	_put_dress("dress", put, [bush])

static func _in_reach(t: Array) -> bool: return Vector2(t[0], t[2]).length() <= KsSolids.REACH

## the shapes of one kind of prop: <kind>_0, _1.. (grown by tools/world/flora.gd), or V6.2's single model
func _prop_meshes(q: Dictionary, flora: bool) -> Array:
	var dir := "res://assets/world/props/%s/" % region_key; var out := []; var end := "@far" if q.far and not q.kind in ["house", "hut", "lantern"] else ""   # (a realm has a handful of those, and he can walk up to them)
	while ResourceLoader.exists("%s%s_%d%s.res" % [dir, q.kind, out.size(), end]): out.append(load("%s%s_%d%s.res" % [dir, q.kind, out.size(), end]))
	if flora or out.size(): return out
	var ps := load(dir + q.key + ".glb") as PackedScene
	if ps == null: return out
	var inst := ps.instantiate(); var src := inst.find_children("*", "MeshInstance3D", true, false)
	if src.size(): out.append((src[0] as MeshInstance3D).mesh)
	inst.free()
	return out

## per frame: the meadow tile follows the view; foliage thins between the camera and what it looks at
func _process(dt: float) -> void:
	view_moved()
	if wx and built_ok and root: wx.step(dt, get_node_or_null("/root/Battle"))
	if day and built_ok and root and day_on: day.step(dt, get_node_or_null("/root/Battle"))

func view_moved() -> void:   # (Cam calls it too: a tower's menu moves the view while time stands still)
	if not built_ok or root == null:
		return
	var cam := get_viewport().get_camera_3d()
	var part := Vector3.ZERO
	var cap := get_node_or_null("/root/Captain")
	if cap and "x" in cap and "z" in cap:
		part = Vector3(cap.x, cap.z, 0.0 if cap.get("air") else 1.0)
	if meadow and cam:
		meadow.frame(self, cam, part)
	if flora_mat:
		var eye := Vector3(0, -9999, 0)
		var C := get_node_or_null("/root/Cam")
		if C and C.show != null and C.show.get("t") != null:   # a close-up: clear the leaves in front of its subject
			eye = Vector3(C.show.t.x, height(C.show.t.x, C.show.t.z) + 1.0, C.show.t.z)
		elif cap and part.z > 0.0:
			eye = Vector3(part.x, ground_y(part.x, part.y) + 1.0, part.y)
		elif C and C.mode in ["strategic", "castle"]:
			eye = Vector3(C.tx, height(C.tx, C.tz) + 1.0, C.tz)
		flora_mat.set_shader_parameter("flora_eye", eye)

func _ready() -> void:
	var bus := get_node_or_null("/root/Bus")
	if bus == null: return
	bus.on("perfTier", func(k = null, _b = null, _c = null): set_tier(str(k)))
	bus.on("perfLook", func(L = null, _b = null, _c = null): if built_ok and L != null: on_look(L))

## quality tier key (lite / low / medium / high / ultra): what can only switch (Bus "perfTier"); on_look has the rest
func set_tier(key: String) -> void:
	meadow_tier = key
	KsBirds.show_all(get_tree(), key not in ["lite", "low"])

## the same between two tiers, bit by bit (Bus "perfLook", Perf.look)
func on_look(L: Dictionary) -> void:
	for m in ground_mats: m.set_shader_parameter("fine", L.fine)
	if meadow: meadow.grow(int(L.meadow))
	thin(L.flora, L.far)

## quality tiers: draw only a share of the grass and the far woods (V6.2 Perf.applyWorld: flora / far per tier); where the
## meadow grows, only 0.3 of the old grass tufts (batch 46). Houses and huts always stay (a realm has a handful, and their terraces were left standing empty). The exported points are already in V6.2's shuffled order.
var _thin_k := Vector2(1, 1)
func thin(flora_k: float, far_k: float) -> void:
	_thin_k = Vector2(flora_k, far_k)
	var tuft := lerpf(1.0, 0.3, clampf(meadow.n_on / 7000.0, 0.0, 1.0)) if meadow else 1.0   # (7000: the medium tier's meadow)
	for p in props:
		var mm: MultiMesh = p.mm.multimesh
		var k := 1.0 if p.type in ["house", "hut"] else far_k if p.far else (flora_k * (tuft if p.type == "grass" else 1.0) if p.type in ["grass", "fern"] else 1.0)
		var n := maxi(1, int(round(mm.instance_count * k))) if k < 1.0 else -1
		if n > 0 and p.far and p.type not in ["grass", "fern"]:
			if not p.has("near"): p.near = p.pts.filter(_in_reach).size() if KsSolids.ROUND.has(p.type) or KsSolids.BOX.has(p.type) or p.type == "terrace" else 0
			n = maxi(n, p.near)
		if mm.visible_instance_count != n: mm.visible_instance_count = n
