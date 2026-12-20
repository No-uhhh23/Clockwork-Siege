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
1. **World + Nav + Camera** (V6.2 sections 06, 07 Nav, 07 World, 08): terrain/water/props per map (export World.group per map
   with the pipeline where it helps; trees/grass as MultiMesh), the 1 m nav grid + flow field to the castle, the camera rig.
2. **Enemies + Waves + Battle** (09-10, 18-19): pooled enemies as MultiMesh per id (shader instance data, see below),
   movement on the flow field, damage/splitting, crowd; budgeted waves, prep windows, hearts, victory/defeat.
3. **Towers + Combat + Possession** (12, 15-16, 22): plots, build/upgrade/vows, targeting, projectiles/zones/chains/rays,
   possession (aim from inside a tower).
4. **Captain + Arms** (28a, 28b, 28, batch 17/28/32/34 arms): **chunk 1 DONE (Dec 20)**, see "Captain + Arms" below. Next:
   the hammer/axe arts, TPA worked ranged animations, FPV skinned first-person arms, throwables, cloth/skirt/cape swing, pilot (PA).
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

## Captain + Arms (Phase 2, thread 4)

Autoload `Captain` (`scripts/captain/captain.gd`), V6.2 section 28 ported. Files: `cap_pose.gd` (CapPose: V6.2 capPose/capQuat/lerp),
`cap_moves.gd` (CapMoves: CP/MOVES/SPECIAL loaded from data/cp, moves, special.json; capSample; the katana flurry), `cap_rig.gd`
(CapRig: the model, applyRig, CapIK two-bone arms onto the grip, CapKO keep-out so arms never pass through the body), `cap_arms.gd`
(CapArms = V6.2 `Arms`, reached as `Captain.arms`), `cap_trail.gd` (sword ribbon). Test ground: `scenes/captain/captain_test.tscn`
(playable: WASD, Shift, Space x2 flip, V dodge, LMB cut / hold = iai, RMB guard / aim, F leap / hop out, Z next arms line).
- **Rig export fix.** The foundation's captain GLBs lost the skin weights (capSkin's SkinnedMesh exported as a plain mesh, so the body
  could not bend). `tools/extract/conv.js` now keeps a SkinnedMesh's skeleton (JOINTS_0/WEIGHTS_0) and writes the hero AO bake into
  COLOR.a; the shader reads `AO = COLOR.a` (1 on every other model). In Godot each captain look is `g` (scaled) > `Skeleton3D`
  (bones `hips`, `spine`, `neck`, `armR.up/fore/hand`, `legL.thigh/shin/foot`, `sodes.N`, `skirt.0.piv`, `hangs.scab`) + `weapon`.
- **Weapons** (`assets/models/weapons/`, new export category `weapons`): `w0..w12` (katana-line looks by gear tier), `evo1..4`
  (+`evo4t`), `hammer0..4`, `axe0..4`, `r_<bow|sling|spear>_<form>` (ranged in hand; bows/slings are TPA's rig as built). Sidecar
  `.json` `w` = grip points / blade base+tip / kind / pole / heavy / twin. `CapRig.set_weapon(id)`; twins get a left copy.
- **Contracts used** (stub them if absent; the test scene adds stubs under /root): `World.height(x,z)`/`groundY`, `Enemies.forRadius`
  + `Enemies.damage(e, amt, 'melee', src, opts)`, `Towers.list` (x, y, z, form, topY or model.topY), `Combat.fire(shot)` (V6.2 fields),
  `Possess.enter(t, opts)`, `Cam.shake(k)`. Bus: captainControl, captainCut, captainLeap, captainTower, captainHurt, captainDown/Up,
  captainKill, armsMain, sfx (name, opts) for the Audio thread. Tests can drive him: `Captain.player_input = false`, fill `Captain.inp`,
  call `Captain.step(dt, real_dt)`.
- Ported: smooth exact-integrated running/sprint/turns, coyote + buffered jump, front/back/side flips, dodge, landing dip, idle life,
  smoothBody, the katana flurry + Kabuto-wari, four-cut chains of the other sets, iai hold/dash/zan, plunge + quake, blade sweeps with
  segSegDist, leaps between towers in leap range (arc leap; seamless entry when Possess exists), hop out, hurt / down / respawn, the
  third-person camera (collision with towers, look-up tilt, exact lag), ranged arms (rates, RANGED_K, drop, aim ray without aim assist),
  first-person aim with the weapon in view (V6.2's VM_POSE).
- Not yet (next chunks): hammer charge/leap/kick/slam and axe fury/whirl/throw (MOVES.hammer/axe/twin run as plain cuts for now), katana
  echo waves (KWAVE), TPA worked third-person ranged anims (the musket's left hand), FPV skinned first-person arms, throwables (R),
  spear stab, minigun spin + twin fire, scope overlay, cloth/skirt/cape/banner swing, CapShadow, gear looks from armour tiers (export
  more `buildCaptainModel(stage, {tiers})` looks), XP/levels/onCut, pilot automaton (PA), village walk, castle leap, blocking AI.
- Tests: `godot --headless --path . --script tests/captain_test.gd` (CAPTAIN PASS: run, flurry + finisher, hits, iai, flip, leap in/out,
  shots). Shots: `xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/captain_shots.gd -- --out=shots/captain`.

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
