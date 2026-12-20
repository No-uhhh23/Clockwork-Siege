# Clockwork Siege (Godot): handoff notes

Notes for whoever (human or AI) picks this project up next. Each part of the game keeps its own section; update yours when
you change it. The three.js original and its batch 1-53 history are one folder up (see CLAUDE.md).

## OPEN WORK

**Phase 0: setup (DONE, Dec 20).** Godot 4.8 project (Forward+, Jolt), smoke + screenshot tests, Ziva for the live editor.

**Phase 1: foundation (DONE, Dec 20).** The port's rule: *export, don't translate*. Everything V6.2 *builds* (models, data
tables, music) was dumped from the running original by `tools/extract/` (headless Chromium + `window.__ks`), so it matches
V6.2 exactly and cost no hand-porting. Only runtime logic gets rewritten in GDScript. See "Port foundation" below.

**Phase 2: runtime port (NEXT), in parallel threads.** Each thread owns the folders of its systems, works on its own branch off
`godot`, merges back into `godot` when its chunk is green, and updates its own section here. Order inside each: get it
running on the shared contracts below first (stubs where a neighbour isn't done), then fill in V6.2's detail.
1. **World + Nav + Camera** (V6.2 sections 06, 07 Nav, 07 World, 08): **chunk 1 DONE (Dec 20)**, see "World, Nav, Cam" below.
   Chunk 2 DONE (Dec 20): the Meadow grass tile, flora wind + see-through, ground levelled under bought posts.
   Still open: matching V6.2's look more closely (pads read too dark, snow too blue: needs the FX thread's cel ramp / hemi
   light), the meadow's scorch (burnt grass, FX), the Perf thread calling World.set_tier(key) / World.thin(flora, far).
2. **Enemies + Waves + Battle** (09-10, 18-19): pooled enemies as MultiMesh per id (shader instance data, see below),
   movement on the flow field, damage/splitting, crowd; budgeted waves, prep windows, hearts, victory/defeat.
3. **Towers + Combat + Possession** (12, 15-16, 22): plots, build/upgrade/vows, targeting, projectiles/zones/chains/rays,
   possession (aim from inside a tower).
4. **Captain + Arms** (28a, 28b, 28, batch 17/28/32/34 arms): captain rig (assets/models/captain), keyframed moves
   (data/moves.json, data/cp.json), movement, sword combat, leaps between towers, ranged arms, FPV/TPA.
5. **UI + HUD + Meta + Save + Settings** (23-25, 26 Gear, 27 Loot): title, campaign, pause, settings, codex, results; HUD;
   save format (V6.2 SAVE shape); adaptive performance.
6. **Audio** (03): music director (the H/O stems: out = H + d(O-H), see assets/music/*.json cue data), SFX + foley (bake V6.2's
   procedural sounds to files with the pipeline: `__ks.audio.Bake`/`BAKE_LIST` + OfflineAudioContext), horns, drums.
Later wave (needs 2 and 3): **Castle + Keep** (20, 20c), **Bosses + Giants + Titans** (21, batch 41), **Units + Villagers**
(17, 29), **FX + fracture** (11, batch 47), cinematics/lessons/dev world (30).

**Not set up yet:** export presets / Windows build.

## Port foundation (Phase 1)

**Where V6.2 lives for porters.** Cloud: `git clone --depth 1 --branch main https://github.com/No-uhhh23/Clockwork-Siege` (~100 MB, latest commit only) gets
the latest `Clockwork_SiegeV6.2.html` (do not fetch main's history). The game script is lines 1369-48453; extract
it with `sed -n '1369,48453p' Clockwork_SiegeV6.2.html > /tmp/game.js` and grep it. Section banners (`// 10 · ENEMIES`) and
`batch NN` comments mark every system; the batch history is in HANDOFF_B54 on Noah's PC.

**tools/extract/** (Node + Playwright; ignored by Godot via tools/.gdignore). Needs `npm i playwright` (cloud: preinstalled)
and the V6.2 html path in `lib.js`.
- `export_data.js <out>`: every ALL-CAPS table reachable from `window.__ks` -> `data/<name>.json`.
- `export_models.js <out> [towers vows enemies bosses units captain relics]` -> `assets/models/<cat>/<id>.glb` + `<id>.json`
  (builder metadata: muzzles, eye, gunY, keyPos, part pivots...). Add a category = add a JOBS entry (a list expression + a
  build function returning `{ obj, meta }`); `KX.conv` converts any three.js Object3D tree, `KX.fromGeo` a bare geometry.
- `render_realm.js <id> <out>` (after `dump_music_src.js`): renders a realm score with V6.2's own music engine in Node.

**Models** (`assets/models/`): towers (48 forms), vows (102, built on their form), enemies (50), bosses, units (93 troop
looks), captain (stages 1-10, no gear), relics (88). Node names = the builder's keys (towers: `headG`, `gunG`; captain bones:
`hips`, `spine`, `armR.up`, `armR.fore`, `armR.hand`, `legL.shin`...). Vertex layout (all of a model's look, no textures):
COLOR = albedo (sRGB), UV = (roughness, metalness), UV2 = (emissive, part), CUSTOM0 = spinC, CUSTOM1 = spinA. The import
script `scripts/render/ks_post_import.gd` (project importer default) puts `shaders/ks_vertex_pbr.tres` on every surface.
**Shader** `shaders/ks_vertex_pbr.gdshader`: V6.2's vertex PBR + every spin/gait/writhe mode + hidden parts + spine bend.
Per-instance data via MultiMesh INSTANCE_CUSTOM (set `use_instance_custom`) or the `ks_inst` instance uniform:
x = distance walked, y = phase + floor(walk*64)*512, z = hidden-part bits + blow (fraction), w = spine bend.
Not ported yet (FX thread): V6.2's cel ramp, rim light, detail noise, mud/blood tints, fracture (FRAC).
Check by eye: `xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/gallery.gd -- --cat=vows --cols=8`.

**Data** (`data/*.json`, 148 tables, via autoload `KsData.table("towers")`, `KsData.entry("towers", "heisha")`,
`KsData.model("towers", id)`, `KsData.model_meta(...)`). Function-valued entries are `{"__fn": "<js source>"}`. Don't hand-edit
the JSON; put Godot-side overrides in code so a re-export stays safe.

**Music** (`assets/music/`): `gears_of_the_shogun_O.mp3` / `_H.mp3` (Noah's record and its drum-less stem, untouched), and
`<realm>_O.ogg` / `<realm>_H.ogg` + `<realm>.json` (cue meta) for the 12 realm scores, rendered by V6.2's engine. Play O and
H sample-locked (AudioStreamSynchronized) and crossfade: out = (1-d)H + dO.

**Shared contracts** (every thread codes against these names; change one only by updating this list):
- Autoloads: `KsData` (data + models), `Bus` (V6.2's event bus: `Bus.on(ev, fn)`, `Bus.emit(ev, a, b, c)`, V6.2 event
  names). Each system adds ONE autoload named like V6.2's module (`World`, `Nav`, `Enemies`, `Waves`, `Battle`, `Towers`,
  `Combat`, `Possess`, `Captain`, `Hud`, `UI`, `Save`, `Music`, `Sfx`...), keeping V6.2's method names where it can, so
  cross-system calls port 1:1.
- Coordinates: three.js and Godot are both Y-up, right-handed, metres; V6.2 positions/angles carry over unchanged.
- Folders: `scripts/<system>/`, `scenes/<system>/`, `assets/<kind>/`. Tests: `tests/<system>_test.gd` (headless, prints PASS/FAIL).
- `project.godot`: only add your autoload line / input actions; merge conflicts there are expected and trivial.

## World, Nav, Cam (thread "Port world, navigation and camera")

Autoloads `World` (scripts/world/world.gd), `Nav` (scripts/world/nav.gd), `Cam` (scripts/world/cam.gd); helpers `KsMath`
(scripts/world/ks_math.gd: V6.2's mulberry32 / makeNoise2D / fbm2, bit-exact). Test: `godot --headless --path . --script
tests/world_test.gd` (all 12 maps; WORLD PASS), screenshots with `-- --shots=<dir>` under xvfb; live: scenes/world/world_test.tscn
(keys 1-9, 0, -, = pick the map; arrows / right-drag / middle-drag / Z X / PageUp PageDown / wheel drive the camera).

**Export, not translation.** `tools/extract/export_world.js <godotRoot> [mapIndex...]` runs V6.2's own World.build(MAPS[i]) and
writes `assets/world/<map id>/`: `world.glb` (plot pads `pad_N`, the plot glyph `sigil`, bridges / banners / volcano `static_N`,
horizon ridges `ridge_N` unlit, `water`), `terrain.bin` + `far_0..2.bin` (the ground as grids: float32 heights then RGBA8 sRGB
colour with mud in alpha; Godot rebuilds the mesh like World._gridGeometry), `h_core.bin` (World.H, 225x225 from -112, 1 m),
`h_far.bin` (hFar on a 4 m grid, 320x320 from -640), `world.json` (plots after plotLayout, the 16 post spots in buy order,
bridges, rivers with their level curves, lakes, rocks + rockSolids, gates, prop instances [x,y,z,rotY,scale], and V6.2's own
Nav routes for checking), and `assets/world/props/<region>/<kind>[@far].glb` (one geometry per prop kind, drawn as MultiMesh).
Re-export after changing V6.2's world code; nothing here is hand-edited.

**World** (V6.2 names in snake_case): `build(map_index, n_posts = 0, parent = null)`, `height(x, z)` (= `height_at`, the
CORE grid with the mesh's triangle split, then the far grid), `ground_y`, `floor_y`, `water_at`, `wet_at`, `wet_k`, `near_water`,
`bridge_at`, `on_bridge`, `deck_y`, `river_dist`, `lake_dist`, `rock_push`, `rock_hit`, `pad_top_at`, `in_lane`, `in_field`,
`update_plots(t, sel)`, `raycast_ground(origin, dir)`, `thin(flora_k, far_k)`; data `plots` ([{i, x, z, y, lvl, open, post, tower,
pad, ring, sigil}]), `bridges`, `rivers`, `lakes`, `rock_solids`, `gates`, `paths`, `gate_routes`, `gate_of`, `castle_h`,
`water_y`, `region` (data/regions.json entry), `map` (MAPS entry + world.json), `root` (the node everything is drawn under),
`sun`, `env`; signal `built(map_index)`. Constants PLAY, R_WALL, CASTLE_PLATEAU, PATH_HW, APPROACH_LEN, SPAWN_HIDE, PAD_TOP_R.
Meadow (scripts/world/meadow.gd + shaders/world/ks_meadow.gdshader): V6.2's grass tile round the view, one MultiMesh (16k
clumps, 10k drawn on "high"; `World.set_tier(key)`: lite/low none, medium 5k, ultra 16k), planted on the height texture, thinned
by a density texture built at load like Meadow.build, gusts, parts round `/root/Captain` (reads its x, z, air if that autoload
exists). Flora props (trees, shrubs, tufts) use shaders/world/ks_flora.gdshader: wind sway + screen-door see-through near the
camera and between the camera and `flora_eye` (World sets it to the captain, else the strategic camera's target).
Bought posts: `World.build(i, n_posts)` adds the first n of world.json "posts", levels the ground under each (V6.2 _flatten
3.2-6.5 m), drops grass tufts off them, and Nav blocks them (so routes then differ from the export, as in V6.2).
Look: sky = shaders/world/ks_sky.gdshader (V6.2's dome shader, ported), ground = ks_ground.gdshader (UV2.x is mud, not glow),
water = ks_water.gdshader (mode 0 water, 1 ice, 2 lava), fog = depth fog at the region's near/far, grade from region.grade.

**Nav** is V6.2's Nav hand-ported (it is runtime logic) and checked against the export: on all 12 maps the GDScript routes
equal V6.2's to 1 mm. `Nav.routes` = [{si, pts: PackedVector2Array, ext_n}] (approach march + traced route), `Nav.dist` /
`Nav.fields[0..2]` (the Dijkstra fields = the flow field), `Nav.flow(x, z)` (unit downhill direction), `is_blocked`, `clear_at`.
~450 ms a map in GDScript (V6.2: 32 ms in JS); fine at load, move to C++/threads only if it matters. `Nav.make_paths(World)`
builds `World.paths` with the Enemies thread's `GamePath` (scripts/enemies/game_path.gd, `GamePath.new(pts, idx)`), filling
spawn, ext_s, ground, lift, cap, y, gi exactly like V6.2's makePaths; until that file exists World.paths is empty.

**Cam** = V6.2's Cam: `attach(camera = null)`, `reset(x, z)`, `mode` (strategic / fly / external), `focus`, `fwd`, `right`,
`glide_from`, `fly_to`, `show_tower`, `show_spot`, `end_show`, `hold_on`, `shake(a)`, `shake_at(a, x, z)`, `push(dx, dy, dz, a)`,
`ground_at(sx, sy)`, `to_screen(x, y, z)`; `shake_setting` / `edge_pan` are SAVE.settings (Save thread sets them). Cam runs
itself in _process (V6.2 Game.frame order) unless `manual = true`; set `allow_input = false` while the captain or a tower drives.

## Design rules carried over from the three.js version (Noah's, still in force)
- Japanese castle-siege setting. Enemies are clockwork siege armaments; "rams" are living battering-ram creatures that get bigger,
  brighter and scarier as they toughen. Don't call every enemy a ram.
- Castle in the map center; no roads; 10-15 fixed spawn points near the outer edges; enemies path around obstacles; no spawn portals;
  bosses from different sides. Expansive fields with hills, valleys and a visible horizon, but a defined area.
- The captain is the player: hops into towers within leap range to control them (no remote control, no cooldowns), otherwise jumps
  out and runs; he can be attacked. Starts a scrawny peasant, ends an oni-masked shogun. Very smooth movement matters most.
- Difficulty mostly from enemy volume; hard but always beatable. Keep the fine-tuned difficulty of V6.2 when numbers change.
  No slowing effects (they make it drag). ~50 waves per map. 3 hearts per map.
- Music is make-or-break: Noah's track "Gears of the Shogun", adaptive to the battle's pace, never cutting out at any game speed.
- Performance: zero lag on basic PCs by default (auto quality), top graphics on a gaming PC.
- UI: clean, obvious, icons over text, English only (Japanese for small flourishes).

## Testing
- Headless: `godot --headless --path . --script tests/smoke_test.gd` (prints SMOKE PASS / FAIL).
- Screenshot: `godot --path . --script tests/shots.gd -- --out=shots` (cloud: `xvfb-run ... --rendering-driver opengl3`).
- Live (Noah's PC): Ziva's MCP tools run the game, send input, screenshot it and read errors.
- Run tests one at a time.
