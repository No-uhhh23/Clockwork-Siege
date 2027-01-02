# Clockwork Siege (Godot): handoff notes

Notes for whoever (human or AI) picks this project up next. Each part of the game keeps its own section; update yours when
you change it. The three.js original and its batch 1-53 history are one folder up (see CLAUDE.md).

## OPEN WORK

**The port is complete (checked Dec 23, 2026 against V6.2, name by name: functions, texts, events, gear powers, castle works).** The last things
found missing are back, see "The last gaps". What is left needs Noah, or his machines:
- Noah's ears on the new score, and his eyes on a surge on the RTX 3060 Ti (the captain and the new towers were only measured in the cloud).
- A Lite check on a real low-end PC.
- His choice, only if he wants it: extra ornaments for the 21 magi and ranged barracks vows.
- Performance ideas, not needed now: a C++ copy of the captain's hand_sweep; a blow that kills 25 foes at once is still one long frame.

**Noah's choices, leave them as they are**: big kill chains land in one step, surges keep their foes, battle steps at 3x keep their length, wrecked
automatons stay out until the next wave.

Not missing, dropped in V6.2 itself or on purpose here: War Drums, Volley and the Spear Corps (off the cards since batch 35), guards hired for the wall, the
on-foot Picker (only its attract bot used it), the Tab overview.

## The last gaps (thread "Finish what the port still misses", Dec 23, 2026)
Found by comparing names, not by playing: every `power("x")`, `work("x")`, `flag_n("x")`, Bus event and text of V6.2 looked up in the port; port functions nobody
calls; names given to `has_method` / `Nb.v` that exist nowhere. The usual cause: a camelCase name asked of a snake_case port, which fails in silence.
- **Bonuses that did nothing, now work** (`tests/bonus_test.gd` measures each): gear: banner aura on towers + Wide Banner, Quick Step, Wind Step's dodge, armour regeneration,
  overdrive filling and length; castle: Quartermaster, Barracks Drills' health, Watchtowers on towers that stand, Resonance Bell; Tengu charm; charms from giants' chests; Muramasa's
  thirst; mastery stars; faster healing at home; lifetime counts.
- **Overdrives are limited again** as in V6.2 batch 37b: 1 a wave, one more every 5 waves, 5 at most (`Battle.take_overcharge`). With none left the gauge is kept.
- **A tower rebuilds before your eyes**: the battle waits up to 1.1 s and eases back in (`Game.freeze_for`, `up_hold`). A test that evolves a tower must wait for `up_hold` to end.
- **HUD**: boss bars stay (titans and dread too; armour strip, seal blows, "Exposed"), a bar for the foe he is striking (`Hud.cap_struck`), life bars on any hurt foe (nearest 40),
  banners for the horde's charge, the last stand and an evolved weapon; toasts for the siege level, breaches, relics carried home, the keep, auto-skip. A 400-foe surge costs the same as before.
- Events: `siegeLevel` is the siege growing or thinning; `hordeLevel` is only Perf's.

## How the port was done, brief by brief (all finished; kept for its technical notes)

**New score: DONE (Dec 22)**: 12 realm pieces in heat-driven layers, 3 boss pieces, new stingers. See "Score". Open: Noah's ears on it.

**HD mob models: DONE (Dec 21).** All 50 foes and all 15 bosses / giants are redesigned by hand in smooth high quality. See "HD mob models". **Troops: DONE (Dec 22)**, see "HD troops".

**Captain's motion: DONE (Dec 22)**: planted feet, bending knees, a real stride, hips behind his blows (`scripts/captain/cap_body.gd`). See "Captain's motion".
**Mechanics polish: DONE (Dec 23)**: a solid world, no lost clicks, a glitch-hunting bot over all 12 realms. See "Mechanics polish".
**HD captain: DONE (Dec 22)**: every armour look, katanas, evolved blades, hammers, axes, first-person arms, cape. See "HD captain". Open: his real cost on the RTX 3060 Ti.

**HD towers: DONE (Dec 22).** All bodies, tops, vow ornaments and vows rebuilt and in the game; not measured on the RTX 3060 Ti. Undecided by Noah: extra ornaments for the 21 magi and ranged barracks vows. See "HD towers".

**Phase 0: setup (DONE, Dec 20).** Godot 4.8 project (Forward+, Jolt), smoke + screenshot tests, Ziva for the live editor.

**Phase 1: foundation (DONE, Dec 20).** The port's rule: *export, don't translate*. Everything V6.2 *builds* (models, data
tables, music) was dumped from the running original by `tools/extract/` (headless Chromium + `window.__ks`), so it matches
V6.2 exactly and cost no hand-porting. Only runtime logic gets rewritten in GDScript. See "Port foundation" below.

**Phase 2: runtime port (DONE), in parallel threads.** Each thread owns the folders of its systems, works on its own branch off
`godot`, merges back into `godot` when its chunk is green, and updates its own section here. Order inside each: get it
running on the shared contracts below first (stubs where a neighbour isn't done), then fill in V6.2's detail.
1. **World + Nav + Camera** (V6.2 sections 06, 07 Nav, 07 World, 08): **chunk 1 DONE (Dec 20)**, see "World, Nav, Cam" below.
   Chunk 2 DONE (Dec 20): the Meadow grass tile, flora wind + see-through, ground levelled under bought posts.
   Look gaps (pads too dark, snow too blue) and the meadow's scorch: fixed by FX chunks 2 + 4 (see "FX, fracture, render look").
   Perf now calls World.set_tier(key) / World.thin(flora, far) (Dec 21, `Perf.apply_world`, V6.2 applyWorld: on every tier change and
   after each World.build; grass tufts x0.3 where the meadow grows). Nothing open for brief 1.
2. **Enemies + Waves + Battle** (09-10, 18-19): **chunk 1 DONE (Dec 20)**, see "Enemies, Waves, Battle" below.
   Spill and HeartBoss landed with the Bosses thread (autoloads Spill / HeartBoss); tower-side bits of Battle live with Towers
   (use Battle.use_right()). Nothing open for brief 2.
3. **Towers + Combat + Possession** (12, 15-16, 22): **chunks 1-2 DONE (Dec 21)**, see "Towers, Combat, Possession" below.
   Chunk 3 DONE (Dec 21): trap lane seeding, the .50's waveStep, path-run Spirit Charge / Night Parade.
   Chunk 4 DONE (Dec 21): reinforcement dressing (V6.2 buildModules). Brief 3 has nothing left; FX visuals ride on the FX thread.
   Brief 13 DONE (Dec 21): FX + sound parity, call site by call site over V6.2 sections 15, 16, 22 (see the Towers section's last item).
4. **Captain + Arms** (28a, 28b, 28, batch 17/28/32/34 arms): **chunks 1-19 DONE (Dec 21)**, see "Captain + Arms" below. Chunk 19 = brief 12 (sound, FX, foes' blows, capDmg); chunk 20 = edgeMul, iai flying slash, Tengu Hop gate, fire wave, GearFX hooks.
5. **UI + HUD + Meta + Save + Settings** (23-25, 26 Gear, 27 Loot): chunks 1-7 DONE (Dec 20-21; 4 = field loot, 5 = Weapons menu + Arms save, 6 = Castle Upgrades O,
   7 = WeaponFind cinematic + mid-battle posts, then loot on the maps + edge arrows), see "UI, HUD, Meta, Save".
   (StoryCine and BreachCine are the integration thread's, done in scripts/game.) TITAN button in the
   tower panel DONE (Dec 21: TowerUI._god_row, bar -> "Ascend to TITAN" with sure? -> TITAN row; Towers.ascend_god). Still open: the on-foot Picker (V6.2 used it only for the bot/attract).
   **Brief 15 DONE (Dec 21)**: range rings, Move rally tile, minimap marks, castle panel + buff chips, HUD event listeners, UI sound
   parity (see "Brief 15" in the UI section). (The keep "Switch build" button works: Castle.offer_switch / switch_cost are ported.) Tower ids used as icons (ASC rows: kaen, raiden...) have no picture in V6.2 either: its ICO(id) draws an orb, so
   Kit.tex / Kit.markup now fall back to assets/ui/icons/orb.svg (export_ui.js writes it) instead of yagura (Dec 21).
6. **Audio** (03): **chunk 1 DONE (Dec 20)**, see "Audio" below. Left: hook the other ports to it (they call `Sfx.play` /
   `Music.*` with V6.2's names and keep `Music.feed` current), then tune by ear on Noah's PC.
7. **Castle + Keep** (20, 20c, batch 47 cards): **chunks 1-4 DONE (Dec 21: castle, walls, keep, cards + boons, sky artillery,
   ascension parts, banners, breach gap + rubble)**, see "Castle, Walls, Keep" below. **Brief 14 DONE (Dec 21)**: every V6.2 FX/sound
   call site in castle, keep, boons, walls, sky artillery, units, villagers, guards, loot (see "Brief 14" below); card stat readout,
   RoyalMark, GearFX, KS_CASTLE surfaces + cel light on the castle shader, ash colours (shader swap, no re-export), Frac.clear owed.
   Captain.warCall (B, sets Units.royal) and the flame-wave gear hooks are done (Captain chunks 19-20); Loot's old `glow` / FxPool.add error no longer reproduces (15-wave castle_test, loot_test clean).
7. **Bosses + Giants + Titans + Spill** (21, batch 41/46/52, HeartBoss): **chunk 1 DONE (Dec 20)**, see "Bosses, Giants, Spill,
   Heart wardens" below. Chunk 2 DONE (Dec 20): the heart close-up (through Hud's FoeIntro) + the counting "+gold" tag.
   Handoffs to other threads, all done: `Frac.boss(b)` landed with the FX thread (82ac914) along with Frac.on / fall / lie.
   - ~~Captain thread: route blade / slam blows through `Bosses.cap_dmg`~~ DONE (Captain chunk 19).
10. **FX + fracture + render look** (11, batch 47, MAT, 04 RENDER): **chunks 1-5c DONE (Dec 21)**, see "FX, fracture, render look".
   5a: `Frac.boss(b)` (a dead boss breaks open, pieces cut on a worker when it spawns), no SSAO, far scenery casts no sun shadow.
   5b: the grade LUT was sampled half a texel off (Godot reads a colour-correction 3D LUT at the raw colour, texel i at (i+0.5)/N),
   which crushed every dark tone; fixed and now 65^3. This was the volcano's black field (V6.2's ash grade, contrast 1.16, turns
   anything slightly too dark to black). Ground shader = V6.2's KS_GROUND colour + gBump bump (shaders/world/ks_ground.gdshader).
   Tower/castle/keep FX parity: briefs 13/14. KS_CASTLE surfaces: brief 14 (e04317e).
   5c: ambient = V6.2's hemi light + its studio env map's diffuse (R.buildEnv; its horizon is sky.horizon, not the fog colour).
   Godot's own sky ambient read ~0.3x of that, so KsLook.ambient(region) bakes the env into L2 SH globals (ks_sh0..8, ks_hemi_*)
   and every lit shader ends fragment() with KS_AMBIENT (IRRADIANCE, alpha ks_amb_on). A new lit shader must do the same.
   Checked with look_shot `--neutral --nosun` vs V6.2 with the sun off: map 0 and 10 match within a few levels, full look too.
   Sun highlight rechecked after 5b/5c (look_shot --neutral --sunonly, which now also zeroes ks_amb_on): ground specular and
   sun-only totals are within ~5% of V6.2 on map 10; the earlier 0.7x was the LUT offset. Nothing open for brief 10.
   Compatibility renderer (cloud `--rendering-driver opengl3` shots; Windows ships D3D12 Forward+, which matches V6.2): Godot
   feeds the grade LUT the LINEAR colour there, so KsLook.lut indexes it linearly when range_() is 1 (before, realm 4's field
   and the volcano went black in GL shots). GL stays approximate: its shadowed sun is drawn in an additive pass summed in sRGB
   space, which lifts darks and washes colour (volcano field ~118,78,51 in GL vs V6.2 46,1,1; spring/realm 4 close in brightness,
   less saturated). Judge the look only from Vulkan shots (look_shot under `--rendering-driver vulkan`).
   Realm 4's "very dark ground" from the Windows build test does not reproduce in Forward+ here (map 3/4 match V6.2): rebuild.
Later wave (needs 2 and 3): **Units + Villagers**
(17, 29), **FX + fracture** (11, batch 47), cinematics/lessons/dev world (30).
- **Units + Crowd + Villagers + Guards** (17, batch 30-32, 29, batch 7): **chunk 1 DONE (Dec 20)**, see "Units, Crowd, Villagers,
  Guards" below. Chunk 2 DONE (Dec 20): the captain leads a barracks squad on foot (Units.command / end_command). The follow-ups are
  done elsewhere: pilot automaton PA (Captain), CMD_DMG / strike_src while leading (Captain), Units.royal (Captain's War Call;
  Castle ticks it, Units.reset clears it), the Move rally tile (brief 15), tower rally saved and restored in SAVE.run tower recs.

**Wave 3, 16. Whole-game QA, balance parity, smoothness:** DONE (Dec 21), see "QA: balance, campaign, smoothness, perf" below.
**Surge lag:** chunks 1-3 DONE (Dec 21), shots in C++ DONE (Dec 22), see "Surge performance" and "Native extension". **x1, x2, x3:** see "Smooth at x1, x2 and x3". Wave-start spikes: see "Wave-start stutters".
Battle effects (tower fire, particles, sounds, coins, minimap) DONE, see "Surge effects".
Open: a Lite check on a real low-end PC.
Fixed: tower shots did no damage to armoured (plated) foes (Enemies), V6.2's Interp ported (Game), HUD ready ring after Continue,
Black Sun spark; then (Dec 21) the castle's sniper nests' shots never landed (late-realm wave pace now matches V6.2). Open: the foe step's CPU cost (~38 us a foe), a GPU-side frame check on real low-end hardware.

**Wave 2, 11. Game loop + integration + Windows build:** chunks 1-4 DONE (Dec 20-21), see "Game loop, integration, builds" below.
The game now boots as one game (title -> campaign -> battle -> results -> next realm) and exports for Windows.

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
**Packed, not GLB (Dec 21):** the repo holds each model as `<id>.scn` (Godot's imported scene, compressed vertices + LODs +
shadow meshes, zstd), not the `.glb`: run `godot --headless --path . --import`, then `godot --headless --path . --script
scripts/render/models_pack.gd [-- --cats=vows]` after any export (it packs every `.glb` it finds and deletes the `.glb`). LOAD MODELS
THROUGH `KsU.mpath("res://assets/models/<cat>/<id>.glb")` or `KsData.model(cat, id)`: they take the `.scn` when it is there, the
fresh `.glb` otherwise. Code that lists a model folder must accept `.scn` as well as `.glb`.
**Shader** `shaders/ks_vertex_pbr.gdshader`: V6.2's vertex PBR + every spin/gait/writhe mode + hidden parts + spine bend.
Per-instance data via MultiMesh INSTANCE_CUSTOM (set `use_instance_custom`) or the `ks_inst` instance uniform:
x = distance walked, y = phase + floor(walk*64)*512, z = hidden-part bits + blow (fraction), w = spine bend.
Cel ramp, rim light and fracture: ported by the FX thread (see "FX, fracture, render look").
Check by eye: `xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/gallery.gd -- --cat=vows --cols=8`.

**Data** (`data/*.json`, 148 tables, via autoload `KsData.table("towers")`, `KsData.entry("towers", "heisha")`,
`KsData.model("towers", id)`, `KsData.model_meta(...)`). Function-valued entries are `{"__fn": "<js source>"}`. Don't hand-edit
the JSON; put Godot-side overrides in code so a re-export stays safe.

**Music** (`assets/music/`): `gears_of_the_shogun_O.mp3` / `_H.mp3` (Noah's record and its drum-less stem, untouched), and the
layered score in `score/` + the stingers in `stings/` (see "Score"). V6.2's 12 synth realm scores are gone since Dec 22.

**Shared contracts** (every thread codes against these names; change one only by updating this list):
- Autoloads: `KsData` (data + models), `Bus` (V6.2's event bus: `Bus.on(ev, fn)`, `Bus.emit(ev, a, b, c)`, V6.2 event
  names). Each system adds ONE autoload named like V6.2's module (`World`, `Nav`, `Enemies`, `Waves`, `Battle`, `Towers`,
  `Combat`, `Possess`, `Captain`, `Hud`, `UI`, `Save`, `Music`, `Sfx`...), keeping V6.2's method names where it can, so
  cross-system calls port 1:1.
- Coordinates: three.js and Godot are both Y-up, right-handed, metres; V6.2 positions/angles carry over unchanged.
- Folders: `scripts/<system>/`, `scenes/<system>/`, `assets/<kind>/`. Tests: `tests/<system>_test.gd` (headless, prints PASS/FAIL).
- `project.godot`: only add your autoload line / input actions; merge conflicts there are expected and trivial.

## Castle, Walls, Keep (thread "Port the castle and keep")

**Looks are exported, not rebuilt.** `tools/extract/export_castle.js <tmpOut> [stages works perim guns] [--ash]` runs V6.2's own
`__ks.castleStage(s)` / `Castle.addWorks` / `rebuildPerim` / `ensureCannonMeshes` and writes GLBs (~770 MB, NOT in the repo);
`xvfb-run -a godot --rendering-driver opengl3 --path . --script scripts/castle/castle_pack.gd -- --src=<tmpOut>/castle --only=kitp`, then
the same with `--only=stage_1,...` (and the rest), packs them into `assets/castle/*.scn` (Godot-compressed vertices + zstd). Pack under xvfb, NOT --headless: the headless dummy RenderingServer drops MultiMesh instance transforms.
**HD castle (Dec 22, thread "Make the castle look amazing"):** every shape of the 50 stages, works, outer walls, keep weapons, guns,
ascension parts and the Castle Dragon is rebuilt round and detailed in `tools/castle/` (how-to: its README); V6.2's code still decides
where everything stands, and all 50 stage jsons are identical to before. `assets/castle` is 56 MB (40 before): works and outer walls list
shared pieces too (`works_<s>.protos.json` / `perim_*.protos.json` in the export, read only by the packer), the outer wall has 4 radius
buckets instead of 7, and the keep weapons' turntables + the golden sun crest are stored once (`kitp/w_<hash>.res`). Loose surfaces use
`shaders/ks_castle_piece.tres` (`own_space`: the grain follows the piece). Cost, 400 foes + castle in view (`draw_profile.gd --view=siege
--stage=N`): stage 30 picture 1,648k -> 1,727k triangles, shadows 2,150k -> 2,198k; stage 50 1,779k -> 1,995k, shadows 2,337k -> 2,740k;
on Low, stage 50 picture 1,247k -> 1,178k, shadows 1,282k -> 1,318k. Outer-wall plaster now darkens on ash maps like the rest of the castle.
**Spike ring (Dec 31, thread "Make the wall spikes look awesome"):** Noah: the old stakes were flat black arrows with their bases sunk in the stones; "The spikes should look
SOOOO AWESOME". Now one carpenter's bay per grade (`assets/castle/spikes.scn`, meshes g0..g4: hewn oak | forged spearheads | + a low row of fangs | barbed, chained |
ward-steel in gold), built by `tools/castle/spikes.js` with the towers' kit, packed by `tools/castle/spikes_pack.gd` with three hand-built distance shapes (Godot's own
reducer tears thin blades). `CastleView._build_spikes` stands 5-6 bays in each eighth as one MultiMesh per section, on the ground, 1.12 m outside the wall's middle, clear of the
stones; section on / off as before (`spike_on`). Damage and its strip are unchanged. `perim_*.scn` hold the wall only (2.8 MB less). Material `shaders/ks_spikes.tres` = the tower
shader + KS_SPIKES (dissolves before the eye, driven by SeePast; KsWarm draws it once). Cost beside the wall: picture +1 to 2%, shadows +1 to 3%, 6 draws more.
The near shape has 20+ sided rings and round barbs (critic: no angular iron up close); picture +1.1 to 2.4%, shadows +1.2 to 4.1% triangles against the old spikes.
The spirit ward (CastleAsc._ward: spires, channel, strands) stood in the spikes on the same circle; since Jan 1 it runs at `Castle.WARD_OUT` = 3.65 m outside the outer wall
(points of the spikes end at 2.9), its strands follow the circle, and a spire steps aside from a gun of the outer wall (long barrels reach over the low wooden one). Its burn
reaches at least to the circle that is seen (+0.9, +0.55, +0.2 m at levels 1-3, unchanged from 4 on). `tests/ring_clash_test.gd` samples every mesh near the ring against the bays and the spires.
Look: `tests/spikes_shot.gd`; test: `tests/spikes_test.gd` (needs a renderer, see its head).
**Shared kit pieces (Dec 21):** V6.2's KitB.proto pieces (the keep, turrets, gatehouses, dobei...) are cut out of each stage kit and stored
once in `assets/castle/kitp/<id>.res` (+ `<id>_det.res`, 281 pieces, 20 MB since the HD castle); each stage_<s>.json lists `protos` {id: [3x3 rows, t]}
and the stage .scn draws them as MultiMeshInstance3D `kitp_<id>` / `kit_det_p_<id>` (stages 79 MB -> 17.5 MB). Pack kitp first. CastleView
treats them like `kit` / `kit_det` (GeometryInstance3D). Files: `stage_<1..50>.scn` (nodes `body`, `kit`, `kit_det` = the castle
kit's fine relief, hidden on lite/low / past 150 m / horde governor) + `stage_<s>.json` (wallH, top, weaponAt, shrine, gates in
radians, keepSpec, cannon slots, sniper windows, vents, pillars), `works_<s>.scn` at 16 stages (pieces `<work>_<n>_body/kit/kit_det`;
CastleView shows the ones the castle has), `perim_<b>_<m>.scn` (sector 0 of the outer wall `wall_0_*`, 4 radius
buckets x material 0..4; CastleView turns 7 copies and scales to the stage's radius), `gun_farm_<1..3>` / `gun_epic` (works cannons).
Ash-region colours are not exported: `ks_castle_holes.gdshader` swaps FIN.plaster -> #3a3330 and FIN.tile -> #1d1c1f at any shade
when uniform `ash` is 1 (CastleView.build sets it from World.region.base), as V6.2 castleStage did. `castle_shots.gd --map=10` shows it.

**Castle surfaces (Dec 31, thread "Make the castle textures higher quality")**: plaster, stone, timber, tile and gold come from one painted map,
`assets/fx/castle_surf.webp` (Texture2DArray, 5 layers of 1024 px: slope in RG, tone in B, hollows in A), made by `tools/world/castle_surf.py`
and read twice in `ks_castle_holes.gdshader` (its own size + a far larger look, so no repeat shows). It replaced per-pixel noise. The white: not
pure white any more (it burnt out in the sun), warm shade under eaves and at feet amplified from the shade already in the vertex colours, rain
marks gather there, broad patches grow with distance. Straight walls of the castle body get shallow plastered pillars every 1.12 m with bays of
slightly different white (drawn in the shader; not on round or turned walls, nor the outer wall). Roof tiles are silvery smoked slate, 1.75 x lighter;
golden and green tiles keep their colour (`slate`). Judge from the castle menu's distance too: fine relief vanishes there. Speckle on turrets was the texture plane flipping at 45 degrees. Banners are left
out by their faint glow (e > 0.05). In the castle body (not `own_space`) the timber grain is weak, because beams lie as often as they stand.
Cost, whole frame in the cloud: +11% with the compressed map, but +1-2% (noise) with the same map uncompressed: software decodes BC7 slowly,
graphics cards do it in hardware. Not timed on a real card.

**Autoloads**: `Castle` (`scripts/castle/castle.gd`), `Walls` (`walls.gd`). V6.2 names in snake_case, every number kept.
- Profile = `Save.data.castle` (V6.2 SAVE.castle; `sim_p` overrides it for previews/sims: `castle_stage(s, works, tree)`,
  `expected_castle(mi, showcase)`). `stage()`, `level` (tier 1-6), `keep_tier()`, `work(id)`, `asc(k)`, `boon(k)`, `shop(k)`,
  `bonus/mul(track)` (CBUFF), `flag_n`, `max_hp()` (castleHpOf + Meta.gate_bonus), `batter_k` (V6.2 batterK), `auto_k`,
  `auto_mul(e)` (Enemies scales damage from `Castle.src` by it), `tower_dmg(t)` / `tower_rate(t)` (branch buffs + keep sync),
  `shop_val`, `vet_k`, `quarter_k`, `drill_hp_k`, `purse`, `gate_arm_k`.
- Battle hooks: `reset`, `batter` (outer section first, then the wall segment / keep inside a breach; gate spikes, iron bastion,
  fangs; Boons.rise if present), `stop_off` (outer wall / breaches), `outer_r`, `gain_upgrades`, `repair_perim`, `walls_save/restore`,
  `on_wave_clear(battle)` (new: Walls.wave_end, a relic every castle_every waves when the realm's are overdue, ascension every 3
  waves), `update(dt)` (Game.step_sim calls it, SIM_SYS: works cannons, wall guards + arrow loops, spike ring, mending shrine, the battery of
  gap cannons with V6.2's muzzle cone, sniper nests, wall turrets, beacon fires + spirit ward, thunder rods).
- Growth: `enshrine(relic)` (stage up, rise animation, works cards via `UI.choice`, keep tree card), `choose_work`, `regrow`,
  `ascend` / `asc_raise` / `asc_choices` (cards fall back to these until CastleCards exists), `buy_shop` (workshop; posts and
  the Shrine Offering wait for Loot's field half / World posts), `set_tree`. Headless or Bot: cards are picked automatically.
- `Walls`: 8 segments, `hit`, `open` (breach), `close`, `rebuild_all`, `wave_end`, mending by engineers, `keep_off`, save/restore.
- **Ascension parts** (`castle_asc.gd`, CastleView.asc): exported by `export_castle.js <out> asc` in their own frame (`asc.scn`: gun
  rows / ports / nests / keep windows by farm level or epic gunL, turret, braziers, rods, iron plates, 24 ward spires, the sky
  engines) + `gold_<stage>.scn` (golden roofs in the castle's frame; gold_4 = one gate's lanterns, turned to each gate). Placed at
  `asc_slot()`; outer-wall parts hide with a broken section, castle-wall parts sink into a breach, the sun crest hides while the
  keep is manned, new ones pop. The ward's channel + strands are built in Godot. **Banners**: `banners.scn` (4 colours), Castle
  `banner_n/banner_at`, CastleView `sync_banners`. **Breach**: `shaders/ks_castle_holes.gdshader` (V6.2 KS_HOLES, a copy of the
  vertex-PBR shader with the sector cut-away) on the stage meshes, driven by `Walls.push()`; `Walls.rubble()` ports V6.2's heap.
  FX calls go through KsU.fx / Bus "fx" and show once the FX thread lands.
- `SkyMissiles` (`sky_missiles.gd`, workshop "missiles"): trebuchets (1-9), mortars (10-19), sky missiles (20+) on four pads; racks
  from asc.scn, shots drawn as MultiMeshes of the boulder / mbomb / krocket projectile models. Stepped by Castle.update.
- Towers call `Castle.tower_dmg / tower_rate / shop_val("lookout") / vet_k` (Dec 21); tower_dmg includes branch A's `Units.royal.mul`.
- `Keep` (`scripts/castle/keep.gd`, V6.2 section 20c): the manned keep weapon. Models exported by `export_castle.js <out> keep`
  (`assets/castle/keep_<tree>_<stage>_<a|b>.scn` for stages 6/16/20/26/36/46, hierarchy weapon > base, head > cradle kept, + `keep.json`
  with muzzleLen/orbY/tubes/len). `enter()` (E on the castle / in the village), `exit("foot"|"map"|true)`, `fire(power, point)` for
  gun (rockets), tesla (chain + strikes) and throne (piercing spears), `auto_zap()` (Thunder Spire III+ on its own), tier picks
  (`offer_picks`, `set_pick`), synced towers (Q) volley with it. Plain HUD (crosshair, charge bar). Z = your own rifle from the keep (Dec 21, V6.2 batch 39/40/50: `toggle_rifle`, `rifle_update`,
  `rifle_gun` = the spear line's top gun form, at least the Bayonet Arquebus, `rifle_stats` = V6.2 Arms.rangedStats with prestige and
  the carried-form power ratio; x1.25 aimed x1.5 perch, range 400; RMB zoom uses the form's own zoom; a drawn scope for scope forms;
  needs the spear line found). castle_test covers it.
- `CastleCards` (`castle_cards.gd`): V6.2 pool/odds/deal/founding/offer with pity (P.luck), Loaded Dice, paid re-deal; `take(card, quiet)`.
  The screen is `UI.choice` (rarity shown in the tag line). `Battle.harvest` added for the Harvest Moon card (Loot already reads it).
- `Boons` (`boons.gd`): dragon (model exported by `export_castle.js <out> boons` -> `assets/castle/dragon.scn` + `dragon.json`,
  flies a centripetal Catmull-Rom over the busiest road), storm, comet (a stand-in emissive sphere), oil, volley, bell, kami,
  starfall, phoenix `rise()`. Stepped by Castle.update, reset by Castle.reset. Their FX are KsU.fx calls (bolt/ring/explosion/fire).
- **Brief 14 (Dec 21, FX + sound parity)**: each ported function makes V6.2's own FX/sound calls (KsU.fx / KsU.sfx, V6.2 names):
  batter / breach chunks + dust, enshrine / regrow dust, shop + ascension pops, `asc_show` (V6.2 ascShow: flares, slow-mo, banner,
  godMode for big cards), `stat_snap` / `stat_show` (batch 53 card readout, CastleCards.take), `ambient_fx` (vents, pillars, braziers,
  ward, rods), battery / aura / rod FX, keep muzzles + back-blast + `draw_links` ribbons + breechLoad, sky artillery launch / flight /
  booms, every boon's particles (oil pour, bell dust ring, kami gusts, starfall crater, phoenix wings), walls open/close.
  **Keep build switch** (V6.2 batch 5, for the Hud's "Switch build" button): `Castle.switch_free()`, `switch_cost()` (100 x keep
  tier, free in prep), `offer_switch()` (the card screen; false when gold is short or no keep yet), `switch_build(id)` (same id = ask
  its tier cards again); emits Bus "keepSwitch".
  `royal_mark.gd` (RoyalMark, V6.2 ~28494) shows Units.royal; Castle.update ticks Units.royal. Castle shader: KS_CASTLE surfaces
  (stone / plaster / wood / tile / thatch weathering + bump, fades 45-150 m, `detail` uniform from Perf tier in kit_lod) and the
  cel `light()`. Banner sway needs nothing: banners.scn keeps V6.2's swingT spin data (CUSTOM0) and ks_vertex_pbr sways it.
  Units (autoDead smoke, steam cone, exec glow, slash ribbons, flame / shot cones, chain, rail), villagers, guards, loot gems.
  `GearFX` autoload (`scripts/meta/gear_fx.gd`, V6.2 GearFX 35383-35574): gear specials, hooked from captain.gd (update/land/hurt/
  hit/kill/swing/dodge, dmg_mul). Shots: `xvfb-run -a godot --rendering-driver vulkan --path . --script tests/castle_fx_shot.gd`
  (breach, keep fire, asc_show, boons, phoenix). Under llvmpipe set `FX.manual = true` and step `FX.update(1/30)` per frame, or the
  particles age out between slow frames.
- Tests: `godot --headless --path . --script tests/castle_test.gd -- [--map=0] [--waves=15]` (looks load, logic checks, then a
  seeded battle vs CastleStub; also loads each keep tree's model at stages 6/30/50 and checks a manned shot hurts foes; deals 40 card hands; one wave with every boon at level 3 (3430 damage) and the phoenix; sky artillery at levels 1/12/25; 149 ascension parts + 56 banners at stage 40. `castle_shots.gd -- --asc=0.6 --breach` shows the parts, banners and two breaches. Dec 21 map 0, 15 waves: both held, real castle 3837 kills vs stub 2102; CASTLE PASS).
  `xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/castle_shots.gd` -> shots/castle/castle_stages.png.

## UI, HUD, Meta, Save (thread 5)

**Autoloads** (all safe without the battle systems: neighbours are reached through `Nb`, `scripts/meta/nb.gd`:
`Nb.v("Battle", "wave", 0)`, `Nb.do("Game", "toTitle")`; a missing node or method just returns the fallback).
- `Save` (`scripts/meta/save.gd`): V6.2's SAVE, same shape and rules (`sanitize` = sanitizeSave, `convert_gear`, New Game+).
  `Save.data` is the object; `Save.settings()`; `persist()` writes `user://karakuri.save.v1.json` (atomic). `export_code()` /
  `import_code()` use V6.2's `KRKR1:` format, so Noah's browser save imports as is. Bus `saveSwapped` after reset/import/NG+.
  One deliberate fix: gear upgrade levels are clamped to GEAR_MAX (300) on load, not 60 (V6.2 lost NG+ levels past +60).
- `Meta` (`scripts/meta/meta.gd`): rank, charms (`RELICS` in data/relics.json), mastery, `tower_mul(t)`, the charm hooks
  (`gate_bonus`, `leak_mul`, `start_kills`, `weak_mul`...), Raijin's Drum in `update(dt)` (call it from the battle tick).
- `Armory` (`scripts/meta/armory.gd`): gear slots, rarity unlocks, tokens, realm find allowance, temper, `power(key)`.
  GEAR_LINE's stat() functions are ported in `line_stat`. GearFX (what the abilities do) belongs to the Captain port.
- Castle Upgrades (chunk 6): `UI.openCastle()` (O; U gear, I weapons): four rows of SHOP lines with "?" chains (SHOP_CHAIN 3),
  Shift-click buys 10, breach rebuild strip (Walls.holes/cost/rebuild_all), Shrine Offering (UI.make_offering: relic of the
  realm via Loot.roll_relic or a blessing, V6.2 prices) and Tower Posts (UI.buy_post). **For Castle/World**: Castle.buy_shop
  still refuses posts/offering; UI uses Castle.make_offering()/buy_post() if they appear. Without buy_post a bought post is
  placed at once through World.add_post() (+1 build right in sword-start battles), as V6.2.
  The missiles card says "sky engines · level n" until SkyMissiles is ported. Shot `--only=castle`.
- Upgrades & Gear (U, `UI.openInventory()`, V6.2 invBody): captain portrait (Preview "looks", see HD captain), level, Health /
  Armour / Weapon / Leap with gear's share, the five gear cards + Forge; I / O hop to Weapons / Castle. U opens it when no
  tower answers U (TowerMenu target or Game.u_tower()). The pause menu's Upgrades button opens it too.
- Loot on the HUD: minimap/radar draw relics (gold dots) and upgrade pickups (rarity plus; on the radar's rim when off it);
  Hud._loot_arrows puts screen-edge arrows on off-screen relics / gear, and on the castle while a relic is carried.
- WeaponFind (chunk 7, in `scripts/hud/foe_intro.gd`): Arms.check() marks a find due after a held wave; at the break FoeIntro
  plays it (start_find / _find_step / _find_done: the weapon rises from cracked ground, shines, flies to his hand; 3.4 s, holds
  like a close-up, skippable), then the corner tip card. Settings intros off = granted at once with the tip. Without a HUD
  (sims) Arms grants at once. What rises is the real thing (Dec 30, `FoeIntro.find_model`): a weapon line's
  first form from `weapons/` or `tpa/` (what he then holds), a throwable from `finds/`. Before, the axe and the hammer rose as a ninja star.
  Test: `tests/find_models_test.gd` (every find; pictures with `-- --out=dir` under xvfb). Shot `--only=find`.
- `Arms` (`scripts/meta/arms.gd`, chunk 5): V6.2 Arms' SAVE half (Save.data.arms, V6.2-compatible): Weapon Upgrade tokens,
  line levels (ARMS_LVK scale), forms (top_idx / stage_idx / pick_form), finds (ARMS_FIND: check() on waveClear, realm_won()
  on victory), throwables (own / tlv / thr, unlock, equip_throw, up_throw), set_main / cycle. sync() pushes it into the
  captain's runtime CapArms (main, si, lv on the old scale) and CapThrow (thr, tlv) at battleStart and on every change;
  CapArms.cycle (Z) delegates to Arms.cycle when the autoload exists. Menu: `UI.openWeapons()` (I; U = gear, I/Esc = back),
  shot `--only=weapons`, checks in ui_test.
- `Loot` (`scripts/meta/loot.gd`): the purse (gold, popAmt, add_gold/addGold, spend, gold_mul, reset) AND the field (chunk 4):
  on_kill drops (coins, gems, relic schedule via RELIC_POOL, gear rolls, upgrade tokens, owed upgrades, treasure: gem pile /
  battle charm / builder's scroll), coin physics + magnets (captain, his tower, engineer towers), sweep (half value home at
  wave start), bank_all, lay_owed, nearest_item. Coins and gems are MultiMeshes; gear/relics single scenes; upgrade pickups
  wear V6.2's inverted-hull outline (built in GDScript from the mesh). Models: `assets/models/loot/*.glb`
  (`export_models.js <out> loot`); tables charms / gem_glow / eng_loot_r (export_ui.js). FX calls go through `KsU.fx`
  (glow, ring, sparks, text, imm_add): they light up once the FX port exists. Test: `tests/loot_test.gd`; shot `--only=loot`.
  **For the Captain port**: Loot does the captain's walk-over pickups (gear within 2.6, relic carry, enshrine inside
  Castle.wall_r()+0.9, drop on captainDown) until Captain grows `pick_relic()` + `carrying`; then Loot steps aside
  (`Loot.carried()` reads either). **For Castle**: Loot calls Castle.enshrine(id, quiet), else appends to
  Save.data.castle.relics; also Castle.flagN("gem"), gain_upgrades(n, "scroll"), recalc, wall_r, y.
- `Perf` (`scripts/ui/perf.gd`): auto quality. Tiers lite..ultra (data/quality.json = V6.2's R.QUALITY), GPU-class guess,
  the batch 35/44 governor (lag drops a tier only when it lasts, probes up after 6 s of headroom, remembers "home" per GPU
  in settings.perfAuto), dynamic 3D resolution, the batch 51 horde governor. Applies MSAA, shadow atlas and 3D scale
  itself; every other knob is read by its system: `Perf.q("flora")`, `q("casters")`, `q("lights")`, `q("fx")`,
  `q("lodD")`, `sim_hz(speed)`, `horde_lod()`, `lean_k()`, `aud` + Bus `perfTier`, `hordeLevel`, `perfAud`. No Pace.
- `UI` (`scripts/ui/ui.gd`, layer 20): title (with a turntable model until an attract battle exists), campaign (4 acts),
  pause, controls, confirm, settings (every V6.2 setting; volume sliders call `Sfx.apply_volumes()` / `Music.apply_volumes()`; every change
  emits Bus `settings`(key, value)), save codes, `choice(title, sub, cards, on_pick)` (big picture cards, keys 1-2-3, time
  stops) and `vows(tower)`, codex (4 tabs, model pictures), armory (gear / charms / relics), `victory(info)`, `defeat(info)`.
  Starting a battle calls `Game.startBattle(i, run)` or emits Bus `uiStartBattle`(i, run); quitting `Game.toTitle()` or
  Bus `uiToTitle`. `UI.preview.get_tex(cat, id, cb)` renders any exported model to a texture (cached, one per frame).
- `Hud` (`scripts/hud/hud.gd` + `minimap.gd`, layer 10): top strip (castle stage/integrity/ascension pips, wave, gold +pop),
  pause/speed/menu, the war drum (ring on the break's clock, gold while early-call pays) + auto-skip, goal line, toasts,
  banners, corner notes, gear cards, key hints, captain card, exit hint, tower bar, selection panel, boss bars, HP bars over
  hurt foes, the minimap (hordes merged with counts, big foes as marks, red edge glow by direction, click = Cam.focus,
  right-click = Captain.moveTo). `Hud.build()` when a battle starts; it updates itself while `Battle.active`.
  What it reads from each system is listed at the top of hud.gd: Battle/Towers/Enemies threads, expose those names.
**Look**: `Kit` (`scripts/ui/kit.gd`) holds the one Theme and the builders (icon, label, rich with `[key]Q[/key]` and
`[ico=id]`, btn with variants BtnRed/BtnGold/BtnSpirit, chip, pbar, panel). Colours are V6.2's CSS variables; the font is
V6.2's embedded "Clockwork Serif" (Palatino metrics); Japanese falls back to the system Mincho / Noto CJK.
**Exported for this** (`tools/extract/export_ui.js`, no hand-copying): 216 V6.2 icons as white SVG (`assets/ui/icons`, tint
with modulate), the fonts (`assets/ui/fonts`), and the closure-only tables (relics, rank_titles, mastery_t, charm_ico,
region_ui, default_settings, horde_load, quality, castle_lv, rarity, gear_*, branch, palette...). It injects a probe into
V6.2's closure, so any other thread can add names to its NAMES list to export a table that isn't on `window.__ks`.
**Chunk 2** (Hud children, built by `Hud.build()`):
- The Forge (`scripts/ui/forge.gd`, `UI.forge(slot, name, refresh)`): the gear-upgrade anvil mini-game (3 strikes, temper,
  Masterwork, Quick temper, new armour look reveal). The armory's gear cards open it.
- Vitals (`scripts/hud/vitals.gd`): hearts + You/Automaton, Tower, Castle bars with a trailing ghost, hit shake, damage
  vignette. On the field (Hud.field) the minimap, captain card and selection panel step aside, as in V6.2; of the toasts only what is told (`Hud.tell`) shows.
- FootHud (`scripts/hud/foot_hud.gd`): crosshair + art gauge (axe fury / hammer charge, read from Captain.art), hit marker
  (`Hud.foot_hit(head)` or Bus `captainHit`(head)), the radar (minimap.gd with `radar = true`: centred on the captain,
  turned with `Captain.cam_yaw`, home arrow past the banners), level badge (`Armory.armor_set_name()`), the F prompt from
  `Captain.interact_target()`, the weapon in hand. Shown while `Captain.ctl` and not in a tower; Hud.field follows it.
- FoeIntro (`scripts/hud/foe_intro.gd`, `Hud.intro`): Bus `foeSpawn` -> cards at the right / one close-up at a time
  (`Cam.show_spot`, letterbox, HUD fades). While it holds, Battle/Enemies/Captain/Towers stop processing unless a `Game`
  autoload exists (then Game should skip its sim step while `Hud.intro.hold`, as V6.2 did).
- Guide + Lessons (`scripts/hud/guide.gd`, `Hud.guide`): all 18 GUIDE_TIPS and the 7 "First steps" lessons, gold marker over
  the world spot (edge arrow off screen) or a ring round the HUD button (`Hud.ui_el("enh")` finds panel buttons by V6.2's
  data-a names). Flags come from V6.2's Bus events: towerBuilt, possess(t), enhance, repaired, towerUpgraded, relicPicked,
  castleUp, gearFound, keepEnter, guardHired, villageIn; Lessons also count Bus `thrown`. Tips for systems not ported yet
  never fit, so they simply wait. Tower reads: `form`, `dur`, `durMax`, `branch`, `canUpgrade()`, `enhanceCost()` (snake ok).
**Chunk 3, the tower UI** (`scripts/ui/tower_ui.gd`, `UI.tw`): V6.2 Choice.build / upgrade / vows / reset as big cards
(`UI.tw.build(plot)`, `upgrade_choice(t)`, `vows(t)`, `reset_choice(t)`; queued while another is open; Esc / Not now snoozes a
tower 20 s), the evolve watcher (a tower that can evolve raises its cards), Battle's tower actions that no port had
(`UI.tw.raise_tower(plot, id)`, `reset_tower(t, id)`, `upgrade(t, id)`, `buy_repair(t)`: Battle's own are used if it grows
raiseTower / resetTower / upgrade), the tower panel (`render_panel`, used by Hud's selection panel and by TowerMenu), and
TowerMenu (U inside a tower: next form if ready, else the panel over a stopped game). The possession HUD is
`scripts/hud/poss_hud.gd` (`Hud.poss`: crosshair, hit marker via Bus possessHit, overdrive bar + charges, durability,
Evolve U / Upgrade G strip, spin-up, castle alert, streak, radar centred on the tower). Clicking plots / towers in the 3D
view (Input + raycast) is still Game's job: it should call `UI.tw.build(plot)` and `Hud.select(tower)`.
- Every tower card (raise, reset, evolve, vow) shows one flat symbol of what the choice does, never the model (Noah, Dec 22).
  Paths: `BRANCH_ICO` -> `assets/ui/icons/s_barracks|s_magic|s_arsenal.svg` (hand-made). The other 147 are `s_<form or vow id>.svg`,
  drawn by `python3 tools/icons/tower_symbols.py` (one line per symbol; then `--import`; keep mipmaps/generate=true in the
  .import). White, 512 px, tinted by the card's colour. New form or vow = add its line there; ui_test fails if one is missing.
  The codex and the tower panel's small picture still show the real model.
- Noticed for other threads: Battle.start calls `Captain.spawn()` with no args (captain.gd wants a parent); Armory.changed()
  calls `Captain.refreshStats()`, which doesn't add gear power yet (`Armory.power("dmg")` etc.).
**Without Game yet**: `UI.start_battle(i, run)` resets Loot, calls `Battle.start(i, run)`, `Perf.on_battle()` and `Hud.build()`
(the HUD then runs on the real Battle; the 3D view needs Game/World wiring: section 30 GAME is not owned by any thread yet).
Perf's governor is off under `--headless` (no frames to measure; sims in one frame would trip it).
**Brief 15** (Dec 21, HUD + UI leftovers):
- RangeRing (`scripts/hud/range_ring.gd`, `Hud.ring`, a Node3D child of the Hud autoload): the selected tower's reach in the map
  view, or the reach of the tower you are in; band + fill depth-tested, a 0.1 ghost drawn through towers/hills (batch 42), dashed
  inner band for minR, barracks use Units.area_center/area_r. `RangeRing.in_reach(t, pt)` now drives Possess.far (the crosshair
  turns red with "OUT OF RANGE", V6.2 batch 40/44).
- Move tile (barracks) -> `Hud.rally_mode`; Game's left click sends the ground point to `Units.set_rally` (deny if refused).
  The engineer tile (keep this tower without one / call one back: Villagers.unassign / assign) is in the panel too.
- Minimap: V6.2 Radar.glyph marks by threat (dots, triangles, diamonds, crowns), gold hunt rings once `Game.threat.hunting`,
  smoke-veiled foes greyed and left out of the edge glow, brutes/heart wardens/scale count in the glow (mapEdgeGlow/mapFoes).
- Castle panel (`Hud.castle_panel`, V6.2 renderCastlePanel): integrity, auto-skip, **Upgrade all / Catch up**
  (`Towers.bulk(which)` / `bulk_up(which)`, new in towers.gd), Castle upgrades (affordable count), Rebuild the wall, progress to the
  next tier, the keep row (Man it / Choose the keep's weapon), ascension + boon levels, the CBUFF buff chips (`Hud.b_chip(k, v)`),
  villagers, works. `Kit.markup` takes `[ico=id col=#hex]` for coloured icons.
- `scripts/hud/hud_events.gd` (HudEvents.wire): V6.2's ~27 HUD Bus listeners (godReady, castleUps chips toast, keepTier/keepTree,
  outerBreach, plotsOpen, treasure, relicPicked, blessing, gearAbility, scout pings, dread/warband/giant/titan/boss/warlord banners,
  bossSeal, bossDown, bossPhase, vow sworn, towerReset, star) + `relic_desc` (data/relic_flags.json = V6.2 RELIC_FLAGS).
  Wave banners carry the kanji wave number (`Kit.jp_num`, V6.2 jpNum) and the horde multiplier; plotEarned flares every free plot.
- Sound parity: `Kit.btn` runs its action, then clicks "ui" only if the action played nothing (`Sfx.n_played`), so refused buttons
  play only "deny" and no button doubles its click. UI.choice plays vowOpen and the dealt cards' rarity sounds (batch 47);
  TowerMenu's U/Esc close clicks; minimap right-click rings the spot. The Bus-driven calls (waveGo/waveCall/giantCall...) are Sfx's.
- `assets/ui/icons/c_spring.svg` (V6.2's spiral, generated with its own formula).
- Tests: ui_test `_brief15`; ui_shots `--only=towers` adds tower_panel with the ring and castle_panel.
**Tests**: `tests/meta_test.gd` (META PASS), `tests/ui_test.gd` (builds every screen + HUD, UI PASS), screenshots (also forge, foot, intro, `--only=towers` for build_cards / tower_panel / possess):
`xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/ui_shots.gd -- --out=shots/ui [--only=title,hud,battle]`
(`tests/hud_fake.gd` fakes Battle/Enemies/Towers/Captain/Loot for the HUD shot).

### Tutorial: the castle chapter (thread "Enlarge key prompts and teach upgrading", Dec 22)
- `Hud.guide` now has two parts: `first_steps` (the 5 First Steps, realm 1) and `castle_steps` (enter the castle, press Upgrade all, leap back
  out). The chapter plays once (`Save.data.story.castleLesson`), in any realm, in the first break between waves with two towers standing and
  the gold to upgrade them all in hand (`c_want()`). It replaces the old tips "castle" and "upall". Replay tips brings both parts back.
- `Bus "upgradedAll"` fires when the Upgrade all button worked. The ring round a HUD button has z_index 1, or the panel hides it.
- The map-view tip and every "click it on the map" text are gone; the keys are the new ones (E for everything you enter, R for the keep).
- Inside the castle, letting go of a picked tower brings the castle's menu back (`Hud._update_panel`).
- Test: `tests/guide_test.gd` (headless, `--fixed-fps 60`, ~20 s) plays the chapter with real key events.

### What the game explains, and what it leaves to find (thread "Enlarge key prompts and teach upgrading", Dec 22)
- Rule for any new text: the key and what it is for, one short line, the first time it matters. Left to find: parries, charged blows, plunges,
  combos, landmark levels, relic warden hearts, calling a wave early, which tower beats which foe. One voice at a time: the goal line is silent while a lesson or tip is up.
- First Steps is drum, sword, build, climb, fire (~40 s). It used to stay on "Climb into your tower" for good (it waited for Bus "possess",
  nobody sends that; now "possessEnter"), which also held back every tip and the castle chapter. Check a Bus name has a sender before listening.
- Tips added: throw (4 foes within 13 m), block (under 65% health; during First Steps the sword card says it), arms (a Weapon Upgrade in
  hand). The castle's shop tip waits for the castle chapter (or wave 8) and a break. The first fall explains hearts once (`Hud.keys("hearts")`).
- A foe trait's meaning is said once, on the first foe that has it (`FoeIntro.MEANS`, saved as `tutorial.trait_<id>`).
- Pickup notes name the key only until he has used it (`Hud.guide.key_hint(tip, key)`).
- `tests/new_player.gd` logs all a new player is told, with times. `tests/guide_test.gd` also covers First Steps from the climb on.

### Key prompts (thread "Enlarge key prompts and teach upgrading", Dec 22)
- `[key]F[/key]` in any `Kit.markup` text draws a key cap picture, `KEY_K` (1.75) times as tall as the text; LMB / RMB / Wheel / Mouse draw a
  mouse with that button lit. `[key]WASD[/key]` or `[key]G T[/key]` draw several. Pictures: `assets/ui/keys/<id>.svg`, 53 of them, made by
  `tools/icons/key_caps.py` (import them with mipmaps on). An unknown key falls back to the old text box.
- A button whose text ends in a key (`Kit.btn("Weapons  [I]", ...)`) gets the cap by itself; `Kit.key_on(button, "J")` for others,
  `Kit.key_cap("T", 28)` for a cap alone. Never print a key as plain text.
- Sizes: the prompt under the crosshair and the leap tag are 26 px text (46 px caps) at 1080p, everything doubles at 4K; the goal line 22,
  guide cards, exit line and tower strip 20, the drum 19.
- Pictures of all of them in a real battle: `tests/prompt_shots.gd -- --out=... [--size=3840x2160] [--only=tower,leap]` (~70 s).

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
Posts bought mid-battle: `World.add_post()` places the next post at once (levelled ground, pad + ring + glyph, grass cleared,
Nav + World.paths + gate_routes rebuilt; foes already marching keep their old GamePath), returns the plot (null when all 16 are
out), emits `World.plot_added(plot)` and Bus "plotAdded". About 1 s of work: call it while the shop holds time.
Bought posts at load: `World.build(i, n_posts)` adds the first n of world.json "posts", levels the ground under each (V6.2 _flatten
3.2-6.5 m), drops grass tufts off them, and Nav blocks them (so routes then differ from the export, as in V6.2).
Seam at +-112 m (Dec 22): the field grid (1 m) and far_0 (4 m) now join. `World._seam_join / _seam_normals / _seam_skirt` ease the drawn
field onto the ring's edge over its last metres (heights 3 m, colours and normals 10 m); the game's own heights (`h`) stay exact. The
meadow thins out over the last 16 m instead of ending in a line. Cost: ~10-17 ms once per map build, nothing per frame.
Shader noise (Dec 22): ground, castle walls and break-apart pieces take their noise from shaders/ks_noise.gdshaderinc, a whole-number
hash. V6.2's sin hash made hard-edged squares on Noah's RTX 3060 Ti (its compiler rounds "cell + 1" differently from the next cell); the
cloud's software renderer never shows that. Never use a sin hash for noise that blends between cells.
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

## Enemies, Waves, Battle (thread "Port enemies, waves and battle")

V6.2 sections 10, 18, 19 ported to GDScript with V6.2's names in snake_case and every tuning number kept (tables from
data/*.json; constants V6.2 never put on `__ks` are at the top of each script). Autoloads `Enemies`, `Waves`, `Battle`.
- **scripts/enemies/**: `GamePath` (V6.2 GamePath; World/Nav build them, `at(s, lane, GamePath.Out)`), `Foe` (one foe, every
  V6.2 field declared: statuses Combat writes, blocker, castle state, gait), `FoeMath` (helpers + `FoeMath.sys("Name")`, the
  optional-neighbour lookup every cross-system call goes through), `enemies.gd` (spawn, update, damage/plates/shells/boss
  pacing, kill + split pop, grid queries `in_radius` / `for_radius` / `find` / `nearest_n` / `key_world`, `render()`).
- **Rendering**: one `KsHordeMesh` per foe kind (scripts/render/horde_mesh.gd, made on first spawn; Units uses it too), see "Drawing
  a horde" below. Each body is 20 floats: 12 transform + 4 colour (white) + 4 custom (x dist, y phase, z hide + tuck, w spine
  bend), written in one call per list. Colours must stay on: without them the Compatibility renderer reads the custom data as COLOR.
  Bosses draw themselves (`Bosses.render()`).
- **Foe material** `shaders/ks_mob.gdshader` (V6.2 MAT 'mob' + KS_INST): menace paint (`Enemies.set_menace(mi, w)`, Battle sets
  it per wave), battle-worn iron detail (`Enemies.set_detail(false)` on low tiers), worn edges, status rims (hit flash, burning,
  slowed, marked; full-menace flag for warlords/brutes/wardens). Custom y packs floor(phase*64) + 1024 * fx bits (see the
  shader header). The animation code both shaders share now lives in `shaders/ks_vertex_pbr.gdshaderinc` (`ks_deform`); edit
  it there, not in ks_vertex_pbr.gdshader.
- **Far meshes** (V5.2 pillar 2c): up to two per kind, from the importer's own LODs (same vertices, so legs still walk). First
  switch = `Enemies.lod_d` (the tier's lodD, at most 40) x `Perf.horde_lod()` x 70/fov x clamp(length*scale/2, 0.6, 3), 8%
  hysteresis; the second at `k2` x that, where its error looks no larger on screen.
- **scripts/waves/**: `waves.gd` (class FoeWaves: make / compose / opener, FOE_INTRO, size windows, warlords, brutes, giants,
  titans, heart wardens, spider cap), `siege_director.gd` (`Waves.siege`, V6.2 Siege), `dread_keeper.gd` (`Waves.dread`).
- **scripts/battle/**: `battle.gd` (session; steps Battle + siege + Enemies at the physics rate, `Enemies.render()` per frame;
  `manual = true` for tests), `castle_stub.gd` (stage-1 castle used until a `Castle` autoload with batter/outer_r/stop_off/
  max_hp exists). Kill points: `Waves.siege.kill_swell()` (V6.2 killSwell). Hearts: Captain calls `Battle.lose_heart()`; heart wardens `Battle.regain_heart()`. Autosave: SAVE.run v4 via
  `Save.data.run` + `Save.persist()` when Save exists, and Bus `snapshot`. Optional hooks it calls if present: Towers.list /
  tower_recs / restore_recs / siege_tick / on_foe_killed, Loot.on_kill / add_gold / owe / lay_owed / bank_all, Castle.reset /
  gain_upgrades / repair_perim / shop_val, Captain.spawn / despawn, Meta.add_cxp / detect_all / ngp_k, Perf.lean_k.
- **Tests**: `godot --headless --path . --script tests/battle_test.gd -- --map=0 --waves=10` (stand-in turrets on the plots;
  seeded; prints each wave; BATTLE PASS). The siege director swells the horde until a fixed defence breaks, so against the
  stand-in turrets a defeat after wave 5+ also passes. Dec 20, map 0: 8-10 waves, ~1,400 kills, peak 400-530 foes, 2-3 ms a
  30 Hz step in the cloud (Battle + siege + Enemies).
  `xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/horde_shot.gd` -> shots/horde.png (320 foes).
  Later maps lose with the stub castle and turrets; that's expected until Castle and Towers land.

## Towers, Combat, Possession (thread "Port towers, combat and possession")

V6.2 sections 12, 15, 16, 22 plus batch 44 MOUNT/aim, ported with V6.2's names in snake_case and every tuning number kept
(data/towers.json, data/vows.json, other tables via KsData). Autoloads `Combat`, `Towers`, `Possess`.
- **scripts/combat/**: `combat.gd` (`Combat.fire(o)` with V6.2's option keys in snake_case: straight, grav, shell, top_attack;
  `lead()` uses `GamePath.at`; hit logic, crits, head hits, knock, statuses burn/slow/mark/stun/zap/afflict/doom/bloom,
  splash/detonate, `chain`, `ray`, ground `zone`s, hooks, big-foe hulls; projectiles drawn as one MultiMesh per kind from
  assets/models/projectiles, exported by `tools/extract/export_models.js projectiles`). `ks.gd` (class KsU: helpers that also
  work from class_name scripts compiled in --script tests: `KsU.data()`, `KsU.combat()`, `KsU.emit()`, `KsU.fx/sfx/shake`
  call FX/Sfx/Cam only if present). `combat_lines.gd`: additive line stand-in for FX beams/bolts until the FX thread lands.
- **scripts/towers/**: `tower.gd` (class Tower: one tower; forms by kills, `options()` / `choose(id)`, vows, `branch` is a
  property (Meta.tower_mul reads it), stats + mods, mount aim (aim_sol/bore/gate/bank, muzzles from the model sidecars),
  firing kinds bolt/pellets/shell/salvo/chain/snipe/zone/ray/sky/hook, orbits, auras, void, streams, traps, volleys,
  damage/repair, possession). `towers.gd` (`Towers.build(plot, path, vow)`, list, kill_pts/kill_credit (Waves.siege.kill_swell),
  siege_tick/tower_recs/restore_recs/on_foe_killed for Battle, TowerUp rebuild animation).
  Damage source contract: `src.credit(dealt, e, dot)`, `src.on_kill(e)`.
  Chunk 2 (Dec 21): **TITAN form** (batch 9/12: `Tower.god` eligible at GOD_AT 25 upgrades, `god_on`, `god_cost()`, `god_name()`;
  `Towers.ascend_god(t)` is the tower panel's "godyes"; Bus godReady / godForm; halo at out.godY; god_update fires the branch
  power every GOD_EVERY s), **castle buffs** (Castle.tower_dmg / tower_rate / lookout / vet_k, Meta.xp_mul, batch 6/14 xp damping),
  **save records** (`tower_recs` / `restore_recs` / `snapshot`, V6.2 keys), `chain_saw.gd` (class KsChainSaw, V6.2 ChainSaw:
  the reaper's chain loop round the bar's sprockets and flung round foes, MultiMesh links per vow look; Possess LMB lash /
  RMB Chain Fury), `black_sun.gd` (class KsBlackSun + shaders/towers/black_sun_*.gdshader: the sun over a Black Sun tower,
  hurled at crowds, drags foes along their paths; `Towers.black_sun.drop(o)` is open to Units' unitSun), hunter beams of the
  3-beam vow, Thunder Beast, Void Mirror reflect, Blood Moon lance. V6.2's gust/tornado ("cone" kind) is dead code there: no
  tower uses it, so it isn't ported.
  **FX thread**: towers call `KsU.fx(name, args)` with V6.2's FX argument order for glow, ring, beam, bolt, sparks, smoke,
  light, spark, add, fire, ink_splat, streak, explosion, hit_spark, tracer; and `Ground.mark(kind, x, z, r, opts)` (void / crack / crater / slash).
- **scripts/possess/possess.gd**: enter/exit, camera rig, aim by camera ray (World.raycast_ground or flat), per-kind manual
  fire (x1.6 dmg x1.3 rate), overdrives charge/meteor/storm/parade/barrage/arrows/volley/senjin. `Possess.fake_input` for tests.
  Bus: possessEnter/Exit/Hit/Kill, overdrive, possessCommand. The possession HUD belongs to the UI thread.
- **Tests**: `godot --headless --path . --script tests/towers_test.gd -- --vows` (stub Enemies `tests/towers_stub_enemies.gd`;
  DPS of every non-units form and vow vs V6.2's numbers, 0.8-1.2 band, crits off, 60 Hz frame quantisation modelled; checks
  possession x2.08 and TITAN power per branch; hook towers vs V6.2's ChainSaw tick maths; ~8 s; TOWERS PASS 84/84 on Dec 21). `tests/towers_battle_test.gd` (real Battle on map 0, towers on every
  plot, a bot evolves them; TOWERS BATTLE PASS, ~2.2 ms a step; with no captain the bot's towers lose around wave 8, like
  battle_test). `xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/towers_shot.gd` -> shots/towers_firing.png;
  `-- --set=specials` -> shots/towers_specials.png (reaper chain, black sun, hunter beams, void mirror, thunder beast, TITAN).
  The battle test also round-trips the towers through tower_recs / restore_recs.
- **V6.2 parity quirks (not bugs)**: kokuen's mount can't reach (pitch -0.2..0.3) and shouten's top-attack rockets overshoot a
  standing target; both are excluded from the strict DPS check.
  Chunk 3 (Dec 21): traps seed the foes' lanes when idle (`Tower.nearest_path_point`), `Combat.wave_step` (batch 50: a shot with
  `wave` {r, core, k, fl, max, hr}, the captain's .50, tears foes beside its line: Captain.art.home_run / Enemies.fling),
  Spirit Charge and Night Parade run along World.paths like V6.2. towers_battle_test checks both overdrives.
  Chunk 4 (Dec 21): `tower_dress.gd` (class KsDress): V6.2 buildModules, what a tower wears per reinforcement / star (vpw, max 24):
  banners, torches / braziers, standard, palisade (barracks, traps, auras), orbiting blades + spires + halo (shrines), drums /
  mantlet / vents or rope + bolt boxes (guns). Since Dec 22 its pieces are HD meshes (`dress.js`). `Tower.build_modules()` runs on
  rebuild, enhance, stars, TITAN, restore. The batch-39 rotor was retired by V6.2 batch 41 (no extra barrels), so none.
  `tests/towers_shot.gd -- --set=dress` -> shots/towers_dress.png.
- **Brief 13, FX + sound parity (Dec 21)**: a call-site pass over V6.2 sections 15, 16, 22 (TowerUp included). Combat: projectile glow +
  trails (fire/smoke/rockets/spirit/paper/void/blood/zap), rock hits, head hits (weakHit + Bus headshot), per-kind hit sparks, zap bolts,
  bloom/cluster/rocketBoom/quake/end blasts, chain crackle (delayed bolts via FX.after + Ground.zap), ray beams + rings + Ground.ray,
  every zone's visual (`Combat._zone_fx`), pillar/lava marks. Tower: muzzle flash/smoke per fire kind (`muzzle_fx`), `flair()` after
  a shot, V6.2 `ascend_fx(k)` (old TITAN burst is now `god_fx()`), enhance/repair/broken/jam FX, `buy_repair()`, snipe streaks
  (`snipe_miss/snipe_through`), sky strike, beam rewrite (`beam_fx`: prism split, strip plates, ring train, Ground.beam) for beams,
  hunters and possession's free beam, orbit wisps, aura motes/rings, drum pulse (`update_aura_pulse`), `vow_aura`, collapse, `chain_ground`.
  Towers: TowerUp land/start FX (`_up_land`, towerUpgraded hook). BlackSun / ChainSaw full FX. Possess: enter/exit FX, look damping
  (FX.look possess/over), shell sight, weak-shot FX, link threads (FX.rib), overdrive/charge/storm/parade/overclock FX. Sfx: V6.2's
  tower `_sfx` path (Music.fire, Bus towerFire, rip feed, pwLayer). Helpers in KsU: `spend(n)`, `gnd(method,args)`, `gpow`, `ghot`, `gtint`.
  Fixed: BlackSun called `KsU.fx(&"spark")` with 8 args (86 errors a run). Gotchas: an Sfx "size" that reaches foley_key must be a size
  string (a number errors and hangs --script runs; thunder/cannonBig keep "r"); class_name scripts must use KsU.data(), not KsData.
  Shots before/after: project files port/towers/towers_{firing,specials}_ba.jpg. Not ported (dead in V6.2): gust/tornado cone, rotor.
- **Still open**: nothing in brief 3 or 13. Visual polish waits on the FX thread (it draws what KsU.fx sends). Owned elsewhere: possession HUD (UI), barracks automaton (Captain), `units` kind
  (Units), real FX/Ground calls (FX).

## Captain's motion (Dec 22, Noah: "the captain is stiff ... knees bend when he is attacking and when he runs around it looks realistic")

`scripts/captain/cap_body.gd` (CapBody = `Captain.body`) finishes his pose just before `CapRig.apply`: it places both ankles and
`CapRig._leg` bends the knees to them (`rig.feet`, good for one apply; without it the pose's leg angles are used, as in the story and menus).
- RUN: the feet follow a path tied to his real speed, so a planted foot doesn't slide; chest against hips, elbows bent, a lone sword trails
  behind him. Sideways and backwards too. STAND: feet stay put in the world and step after him. FREE: air, dodge, whirlwind.
- Blows: the hips go back and up in the wind-up, forward and down in the strike, on a spring. The chest and head are sprung as well.
- It never touches `sample_pose` / `blade_at`: hits, damage and timing are the same as before (measured on 7 weapons, same seed).
- The automatons he pilots move the same way (Dec 22), heavier (`CapBody.mech` = 1: slower springs, a flat wide stride, a sway, a sink at each
  footfall via `thud()`); V6.2's leg code is gone. Their cadence is `(6.5 + 0.42 x speed) x 0.8 x sqrt(2.3 / S)`; ~0.05 ms a frame.
- Film it: `tests/captain_motion.gd` (parts run, strafe, cuts, hammer, axe, bow, or an automaton: odachi@2). captain_test checks the slide and the knees.

## The axes' blows (Dec 30, Noah: "make it feel badass ... god of war")

- `scripts/captain/cap_axe.gd` (CapAxe) replaced the random axe flurry of `cap_dual.gd` (which keeps only the twin katanas). Each blow is a row of
  keys [seconds, hand, blade, body, (left hand, left blade)], run through by a smooth curve and baked once into a CapMoves move. The rule for every
  blow: coil and hold, ~0.1 s of strike, then a follow-through that is the next blow's coil. The body runs `LEAD` ahead of the hands.
- Chains of four, one of two at random: hew, rip, reaper (a full turn), fell / hook, riser, hew, fell; twins: onetwo, scissor, cyclone, doom /
  tandem, back, scissor, doom. fell and doom leap (bdUp) and bury the axe: `Captain.quake` (it skips whom the axe itself hit) + `CapArt.axe_buried`.
  A click out of a sprint, first of a chain, is that leap from further off (fellR, doomR).
- Weight: `FEEL.axe/axeH.bite` = seconds the blade sticks in the first foe of a swing (only his own swing slows, so it works in co-op too), on top of
  the short hit pause; `CapArt.axe_spray` throws sparks and splinters the way the blow goes. `CapTrail.rich` = the broad smear, one for each hand,
  redder as the fury fills. Thrown: hurl, reach, catch (pose acts with an `M`). New ready stance `CapAxe.guard()`.
- An edge without a key looks the way the head travels: give a coil that swings back before the blow its own edge (fell, doom), or the axe flips
  over at the top. The smear swells and fades with the blow (`push`'s `k`); an axe's quake has one small faint ring, so the buried axe stays in sight.
- Damage a second matches the old flurry (tests/arms_power.gd --lines=axe; one foe / crowd): lv 0 26/167 -> 25/143, lv 20 88/610 -> 100/546,
  lv 30 177/929 -> 187/911, lv 48 509/2635 -> 490/2274. After changing a time or a dmg, measure again.
- Tests: `tests/axe_test.gd` (every blow, then a random fight), `tests/axe_film.gd` (test ground), `tests/axe_battle_film.gd` (a real battle).
  The stub foes there are dictionaries, so one blow counts several hits on them; real foes take one. Clip: port/captain/axe/axe_before_after.mp4.

## Raijin's Twin Axes: lightning, and the storm he calls with C (Jan 2, 2027, Noah: "way cooler ... an insane special ability. Think Thor's axes")

- The axes' last form (was "Twin War Axes"; still `axe4`, stage 5 of `data/arms_paths.json`, dmg 1.5 -> 1.65). Model: `thunder()` in `tools/models/hafts.gd` (rebuild: `godot --headless --path . --script
  tools/models/hafts.gd -- axe4`): a crescent held off the cheek by gold claws with lightning standing in the gap, a thunder drum for a poll. Its own material `shaders/ks_arms_storm.tres` = ks_dragon.gdshader with
  `storm` > 0 (light runs up it); `CapStorm` raises `storm` as the charge grows.
- `scripts/captain/cap_storm.gd` (CapStorm, `Captain.art.storm`) is all of it. **Ordinary blows**: blue smears (`CapArt.axe_trail`), a chain of lightning from a bite at most every `ZAP.every` s, a stroke from the sky on the
  leap that buries them, a live arc between the two thrown axes (`CapArt._net`: whoever it sweeps over is struck once a throw).
- **The charge**: 0..100, by bites and kills, never faster than `GAIN.rate` a second (about 35 s of steady fighting). Blue ring outside the red one at the crosshair (foot_hud), prompt "[C] Call the storm" when full.
- **The storm** (act `storm`, phases `ph`): call (crossed axes, the great stroke) -> fly (6.4 m up, WASD, axes wheel under him and grind, the sky strikes round the spot he looks at; 3.9 s or a click) -> gather -> dive -> land (the
  thunderclap rolls out at `CLAP.v` and throws foes back; Blood Rage full). Untouchable throughout (iframe_t). Anything that takes him out of it (tower, fall, another weapon, a scene) ends it in `watch()`.
- A friend in co-op sees all of it: see "What a friend sees of the last weapons" below. Arcs along the ground are laid one a frame (`_ground`): twelve at once were a 19 ms frame.
- Speed: at most `KILLS` foes fall to it in a frame, the rest in the next ones. All lightning is one draw call: `StormBolts` (scripts/fx/storm_bolts.gd): `strike()` = a stroke that cools by itself, `hold(slot, ..)` = an arc for this
  frame. The shader bends, forks and flickers it. Clouds: `shaders/fx/storm_cloud.gdshader`; darkness: the titans' `titan_dread.gdshader` at priority -98 (after the grass, -99; not on lite/low graphics). Warmed in `KsWarm._draw_slash`.
- Comfort: only the two great strokes light the whole land, the quick ones light their own spot; "Reduce flashes" takes the second flicker out and softens the rest.
- Sounds: `capStorm*` in `tools/sfx/build_weapons.py` (real sparks and thunder, CC0; no hiss, nothing that rings).
- Tests: `tests/storm_test.gd` (rules, 25 storms cut short), `tests/storm_film.gd` (the real game: pictures, kills, ms a frame). arms_power lv 48 without the storm: one foe / crowd 490 / 2274 -> 532 / 2746.

## What a friend sees of the last weapons (co-op, Jan 2, 2027)
- The storm (call, strokes, landing, darkness), lightning in the blows, the hammer's jets, trails and slams, the Siegebreaker's round and whom it tears apart. `scripts/net/mate_show.gd` (KsMateShow, `KsMate.show`) draws them
  with the SAME code as for his own captain: a stand-in `Body` with the mate's rig is given to a `CapArt` / `CapStorm` of its own (`storm.own = false`). So looks are written once: keep what a move LOOKS like (`*_look` functions:
  bolt, stroke, land, leap, zap, slam) apart from whom it HITS, and call `C.tell(KsShow.X, [numbers])` beside it.
- Messages: `KsShow` (scripts/net/show.gd): kind + a few numbers, sent with the pose, at most 48 a message, checked on arrival. About 0.4 kB a second in a storm, whatever the crowd. The engines' throttle and "he is striking with the storm
  axes" ride in spare bits of the pose's flags. An event waits `LATE` like the pose, so stroke and arm come together.
- Torn apart: the way of the blow goes with the death (`died`, a fourth entry), and from the guest just before his blows (`rips`). The round drawn for a friend has dmg 0 and hurts nobody.
- **PROTO stays 11**: an older game lets these messages pass (tried against 263b7d0, each as host): they play together, the older one just does not see them, nor does the newer one see what the older does not send.
- The darkness is whole within 45 m of the storm and gone at 95; two storms at once share one. Not shown: a friend's other guns and bows (never were).
- Tests: `T=coop_show_test tools/net/coop.sh DIR` (`--crowd=400`, `--lag=120 --loss=5`, `--old`); pictures: `--rec=FILE`, then `tests/coop_show_film.gd` plays that recording into one drawn game.

## The blades' lines of light (Jan 1, Noah: "thinner (they are foggy and thick) ... no abrupt endings, only trail off to fine points ... soooo amazing")
- One line = one `CapBlade` (scripts/captain/cap_blade.gd, shaders/fx/cap_blade.gdshader): 32 points, a white-hot razor edge in a rim of the form's colour (`CapSlash.LOOKS`), four
  hairlines that leave it and come back. Everything about its shape is done in the shader, so a laid line costs a few uniforms a frame. Both ends always close to a needle
  (`open` = from, to, and how long each end takes to close, in m along the path as it was laid: never past `len`, or the end is cut off blunt).
- `CapTipLine` (the swing): one stroke a cut, only the strike itself; where the blade turns back a new stroke starts; stretches under 1.6 m are not drawn, and short ones carry no hairs (they looked like feathers). It hangs whole, then drains into its tip.
- `CapWaves` (the cuts that fly out): the swing's longest clean sweep (`CapBlade.sweep_of`) flies out over the lie of the land, in one even fan (narrower the steeper the cut), and closes from both ends. `CapBlade.unhook` drops
  what bends tighter than 0.8 m: a small hook flew out as a great "7". What is drawn is what cuts (`CapArt.update_waves`).
- **Every** cut of the Storm Cleaver and the Heaven Splitters flies now. Before, a click that came before the strike's end + 0.03 s started the next cut and the slashes were never thrown.
  `WAVE_FORM` weakens them for it: arms_power (one foe / crowd of 20) lv 30 188 / 872 -> 198 / 950, lv 40 379 / 1619 -> 375 / 1784.
- The dash's four lines of speed are strokes too (`Captain.speed_lines`), no longer dashes; the cut through each foe he dashed past ends in points.
- Lines lie at least 0.3 m over the ground and are drawn 0.9 m nearer for the depth test only: grass chopped them into dashes.
- Film: `tests/blade_film.gd` (`--dash` = the held dash). Test: `tests/blade_lines_test.gd` (`-- 4` = one form). In both, set the sword's level in Save and `Arms.sync()`, or the form falls back.

## The hammer's blows and its rocket engines (Jan 1, Noah: "4 mini rocket engines ... whenever it swings", "make the swing to kick animation cooler")

- `scripts/captain/cap_ham.gd` (CapHam): key poses baked by `CapAxe.make(.., "hammer")`, a chain of three: sweep, gyre (a full turn that ends with the hammer
  overhead), fall (a leaping slam), then the vault (`hamKick`, `CapHam.vault`): a front somersault over the planted hammer, both boots into the foe, and the
  hammer torn out behind him straight into `sweepR`. `KV` = the body's keys; BOOTS, TEAR, VAULT = its times. The old hsweep/hback/hfall in moves.json are
  only the reach and the line's identity now. While the head is planted (`P.bdW`) the rig's keep-out push leaves the hammer alone.
- `gr` in CapPose = the right hand slid up the haft. A full turn (`turn`) keeps his first way of travel (`A.way`).
- `scripts/captain/ham_jets.gd` (HamJets): the four engines of the Great Warhammer (`hammer4`, the only one with nozzles), blue since Jan 2 (Noah: "blue ... powerful and
  high def", "keep the trails they look awesome"). Two layers: short hard jets on the hammer itself, a hull each, whose shader follows the eye's ray through the gas
  (`shaders/fx/ham_jet.gdshader`, glow `ham_glow`); and the long trails, gas laid in the world between frames so four plumes sweep behind the head (`ham_trail.gdshader`:
  tubes bent on the graphics card, never flat strips, which fold into sharp sheets where a trail turns to the eye; 0.2 ms a frame on a cloud CPU). `CapArt._throttle` says how hard they burn in each act. The rings,
  the slam's sparks and the nozzles' glow (`tools/models/hafts.gd`) are blue too. A co-op friend does not see the flames yet.
- Warm draws the engines once behind the load, going along with the camera (left standing in the world they were out of sight before they were drawn): `tests/ham_pipe_test.gd`.
- Engine sounds, from CC0 rocket recordings (`build_weapons.py`, SOURCES_WEAPONS.md): `capJet` (a swing), `capJetHold` (four engines catch one by one as he winds up),
  `capJetGo` (the charged leap), `capJetSlam` (over `capSlamN`). Torn and crackling, 4-7 % above 2.5 kHz, so no hiss.
- A film with the game's own sound: `--write-movie x.avi` with tests/ham_film.gd or ham_battle_film.gd and `--every=1`.
- The big dust cloud of the slam hid the kick: now `_dust_out`, low and outward. Rings of hammer4 are blue.
- Damage a second against the old chain (arms_power --lines=hammer; one / crowd): lv 0 27/163 -> 25/173, lv 20 87/596 -> 84/612, lv 30 134/1107 -> 137/1106,
  lv 48 324/3328 -> 352/3002. `plain_hit` in cap_arms.gd must equal the sweep's dmg.
- Checks: `tests/ham_test.gd`; films `tests/ham_film.gd` (test ground), `tests/ham_battle_film.gd` (real battle, vulkan).

## The dash slash (Dec 30, Noah: "looks outdated ... a lot higher quality looking and wider")
- **Flat (Jan 1, 2027, Noah: "curved and flat against the ground, not up and curved like a rainbow. It should glide across the ground").** The crescent lies half a metre over
  the field, bow forward, horns swept back (`SAG` 0.82 of half its width), its sheet deep (up to ~6 m) so it reads from the low play camera; 9 x 4 points of the field's height bend
  it over hills, and a third part of the mesh lights the grass under it. Heaven Splitters' two cross by `skew` (one horn ahead), not by tilting; `front_of` cuts by whichever is ahead.
  Never stand it up again. `slash_film.gd -- --hill=up|down|side` films it on slopes.
- Hold and let go with the Wind Edge or later: `CapArms.swing_slash` throws a `CapSlash` (scripts/captain/cap_slash.gd, shaders/fx/cap_slash.gdshader), no longer
  a Combat shot with the flat white model. It flies, cuts and is drawn in one place, so what is seen is what is hit. Jade, gold, blue, crimson by form; Heaven Splitters throw two, crossed.
- Tip to tip 8.4 m at level 10, 13.2 m at 40 (was 3.4 and 8.9; foes more than ~1.5 m off its middle were never even looked for). Same damage a foe and same reach;
  it cuts 10 / 18 / 25 / 60 foes (was 7 / 12 / 17 / no limit) and then breaks up. Slower: 24 + level/4 m/s instead of 30 + 0.3 x level.
- arms_power --hold, crowd of 20 (old -> new): lv 10 242 -> 261, lv 20 176 -> 244, lv 30 342 -> 423, lv 40 829 -> 926. One foe: unchanged.
- At most AT_ONCE (10) foes are dealt with a frame, the rest in the next ones (a hundred deaths at once were a 10 ms frame).
- It steps at the top of `Captain.step`, so it flies on when he hops into a tower. Its shader is drawn once behind the load (`KsWarm._draw_slash`).
- The thin white line of the blade's tip (`CapTipLine`) was a zigzag in a dash: all of a frame's points stood where he ended up. Now they lie along his way (`Captain._from`),
  and the line is soft-edged and runs out to a point.
- On a slope that line (and every blade's trail) was still a stair, jumps up to 0.46 m uphill: the ground lifts him between two steps of a move. Each step's points now
  start at the height the last ones were laid at (`Captain._tr_y`). `slash_test` dashes up and down realm 12's steepest hills at 144, 60 and 30 steps a second.
- Known, left alone (not compared with V6.2): the held dash is only readied out of a normal cut. A press that begins with a plunge or a finisher does not go on into it, however long it is held.
- Tests: `tests/slash_test.gd`; film: `tests/slash_film.gd -- --form=1..4`. Clip: port/captain/dash-slash/.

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
- **Contracts used** (stub them if absent; the test scene stands its own in via `Captain.overrides`): `World.height(x,z)`/`groundY`, `Enemies.for_radius` (or forRadius)
  + `Enemies.damage(e, amt, 'melee', src, opts)`, `Towers.list` (x, y, z, form, topY or model.topY), `Combat.fire(shot)` (V6.2 fields),
  `Possess.enter(t, opts)`, `Cam.shake(k)`. Bus: captainControl, captainCut, captainLeap, captainTower, captainHurt, captainDown/Up,
  captainKill, armsMain, sfx (name, opts) for the Audio thread. Tests can drive him: `Captain.player_input = false`, fill `Captain.inp`,
  call `Captain.step(dt, real_dt)`.
- Ported: smooth exact-integrated running/sprint/turns, coyote + buffered jump, front/back/side flips, dodge, landing dip, idle life,
  smoothBody, the katana flurry + Kabuto-wari, four-cut chains of the other sets, iai hold/dash/zan, plunge + quake, blade sweeps with
  segSegDist, leaps between towers in leap range (arc leap; seamless entry when Possess exists), hop out, hurt / down / respawn, the
  third-person camera (collision with towers, look-up tilt, exact lag), ranged arms (rates, RANGED_K, drop, aim ray without aim assist),
  first-person aim with the weapon in view (V6.2's VM_POSE).
- Chunk 2 (`cap_art.gd` CapArt = Captain.art, `cap_waves.gd`): katana echo waves (KWAVE), the hammer (sweeps fling foes, home runs,
  3-level hold charge -> leap slam, lv3 fissure, overhead blow -> vaulting kick -> hrip, falling slam + bounce while Space held, aoe ring),
  the axes (fury gauge + Blood Rage, execute, hold = whirlwind, RMB = throw, they wheel back and are caught -> riposte), M.turn/hopUp/
  multi/fling/slam/kick, spdMul. New contract: `Enemies.fling(e, dx, dz, dist, h, opts{kill,dmg,src}) -> bool` (no fling if absent).
  Visual extras go out as `Bus "fx"(kind, {x,y,z,r,lv})`: ring, slam, spike (FX thread draws them). Bus captainRage(on).
  BUG FIXED: CapMoves had `static func ease()`, which inside the class resolved to Godot's global ease(), so every keyed move
  (Kabuto, iai, hammer/axe sets) snapped between keys in chunk 1; renamed `ease_k`. Never name a function after a GDScript builtin.
- Chunk 3 (`cap_dual.gd` CapDual; the axes' part replaced by CapAxe, Dec 30): the double flurry (one axe, twin axes: every click writes a fresh cut on the spot: one,
  weave, cross, hack, spin, low, rise) and the twin katanas' TwinCuts (cross / chase / guard, both down for Kabuto-wari). The twin
  katana look is weapon `evo4t` (Arms has no twin-katana form yet: `Captain.rig.set_weapon("evo4t")`). Fixed: swapping to a twin
  copied the old weapon into the left hand (children now leave the tree before the copy). Checked: the musket's left hand hangs free
  in V6.2 too (its fore-end grip at gl 0.42 is out of CapIK reach from the left shoulder), so that is faithful, not a bug.
- Chunk 4 (`cap_fpv.gd` CapFPV = Captain.arms.vm, under the camera while aiming): V6.2's first-person arms for every ranged weapon
  (bow/yumi draw and nock, long guns rammed, javelin, sling whirl + thrust, slingshot, chistera, mortar fire-pot, mini1, the twin
  minis/rockets). Assets by `tools/extract/export_fpv.js` -> assets/models/fpv (arms.glb: fingers/thumbs are real skinned meshes on
  bones hroot/f<i>_<j>/t0/t1, curled per frame; w_<key>.glb weapons with parts named after FPV's W.p; thr_<id>.glb throwables).
  Shots: `tests/captain_fpv_shots.gd`. (Belts: chunk 4b/CapTPA._lay; throw while aiming: chunk 5; view guard + depth pass: chunk 18.)
- Chunk 5 (`cap_throw.gd` CapThrow = Captain.throws): the throwables on R (shuriken seek, kunai pin, horoku fire field, chakram out and
  back, thunder pot chain via shot.onBurst, fuma guard circling him), the pouch (POUCH.max, refilled on Bus waveStart), perks/levels
  (tlv), the third-person ninja throw (THROW_KEYS on the free hand, the held model on a BoneAttachment3D) and the first-person throw
  (CapFPV.throw_hand, the weapon dips away). Shots go to Combat.fire (+ Combat.stun / Combat.knock if present). Castle racks (+3 pouch
  a level) not wired yet.
- Chunk 6 (`cap_tpa.gd` CapTPA = Captain.tpa): V6.2 TPA, the ranged weapon worked in third person. Props exported by
  `tools/extract/export_tpa.js` -> `assets/models/tpa/<key>.glb` (+ .json meta: bow limb tips, bh, AL; slingshot band tips); its `tpa`
  node goes under rig.g, its `hips`/`spine` children on BoneAttachment3Ds. update() builds tp/cy (Captain blends them by ready_k), post()
  lays strings, arrows, cords, pouch, bands, ramrod, pot, rocket and the rail50 harness on the solved hands and sets the muzzle
  (tpa.mz_w, used by Arms.muzzle out of first person). Shots out of first person wait for the release (Arms._pend, TPA.shotDelay).
  Twin guns (gunL) and AmmoBelts are not there yet: the mini packs' bare belt meshes are hidden.
- Chunk 7 (cap_arms.gd): the spear line out of first person: a tap stabs (Arms.stab / stab_foes / _stab_hit, a lane in front, 3 foes,
  knock + stagger), a hold cocks it back (sp_ready, throw_charge up to +45% dmg) and letting go hurls it on the whip; the bayonet guns
  stab what is close instead of shooting. TPA reads stab_t0 / sp_ready / throw_charge.
- Chunk 8: the pairs. CapRig.gun_l (the "gunL" part of r_bow_3 / r_sling_4) is laid in the left hand when extras.gunOn; Arms.twin(),
  side_n alternates the launchers, the twin miniguns fire both muzzles (TWIN_MINI rate x1.3, dmg /2.6). Muzzles and feeds come from
  assets/models/fpv/w_<key>.json (gun space, onGun as V6.2); the belts are a MultiMesh of the exported link (CapTPA._lay = AmmoBelt.lay).
- The miniguns' empty cases (Noah, Dec 30: "fix those shells to look a bit more realistic"): `CapGunFx.case_mesh()` turns a real bottleneck case on a
  lathe (struck primer, rim, groove, shoulder, heat-stained neck, sooty hollow) in the captain's metal shader, belt-round size (x1.6 out of first
  person). They leave the gun's own port (`eject` in w_mini*.json; CapFPV.port_world, CapTPA.ej_w / ej_wl) sideways and low, carry his speed,
  tumble, bounce, roll over along the slope and lie there (5 s, 96 at most, no work while at rest); in water they are gone. Never near the
  crosshair or at his eye: `tests/brass_shot.gd` checks it (and takes the pictures). None on the lite tier. KsWarm draws one ahead.
  Their rows go to the MultiMesh as one buffer a step (a call per case cost 4x as much): 0.25 ms with 60 in the air, in the cloud.
  Aimed (Dec 30): CapArms.muzzle(C, left) hands `left` on to CapFPV.muzzle_world, and each gun that fires kicks; before, every aimed shot left the right gun. captain_test 13b, pictures: tests/twin_aim_shot.gd.
- Chunk 9 (`cap_gunfx.gd` CapGunFx = Captain.gunfx): the sniper / .50 scope (CanvasLayer drawn like V6.2 .kscope, cyber variant,
  kicks), stage `zoom` narrows the camera, Brass (MultiMesh cases, skipped on Perf tier lite as V6.2), Hornets (the launchers'
  nest: targets, salvo, corkscrew homing, splash via Enemies.damage "blast"; FX as Bus "fx" muzzle/sparks/hornetBoom). The nest's
  cell spots weren't exported (V6.2 packP.cells): they launch from four spots on the pack.
- Chunk 10 (`cap_cloth.gd` CapCloth = Captain.cloth): V6.2 clothStep / sodeStep / hangStep / skirtStep. The cape is a MeshInstance3D
  "capeM" on the spine's BoneAttachment3D (turned about meta.capeHinge); sodes, hangs.scab / hangs.ban and skirt.N.piv are bones.
  CapRig.load_look swaps the model under the same rig object: key per-look caches on rig.root, not on the rig.
- Chunk 11 (pilot): `export_models.js pilot` -> assets/models/pilot/<arms>@<grade>.glb (68 rigs, V6.2 buildAutomatonRig with a
  one-triangle skin bound to the joints so Godot imports a Skeleton3D). Captain.cmd / Captain.pilot are declared; Bus "squadCommand"
  (Units.command / end_command) calls _pilot_for(t) -> set_pilot(arms, auto_grade(t)), which swaps rig for a CapRig of the automaton
  (the captain's rig is kept hidden). Its own HP (AUTO_HP x, kept on t.autoHp), wreck_auto, the ram dash, MOVES.pilot<Set>, S() from
  meta.S, CMD_DMG / CMD_ARMOR (armor_mul, dmg_mul), strike_src (the barracks while leading), guard off while leading, Arms is melee.
- Chunk 12: pilot specials (R = Iron Stomp, 6 s cooldown; hold = Steam Whirl; MOVES.pilotSpecial via start_pilot_move) and the
  ranged automata (`cap_pa.gd` CapPA = Captain.pa, V6.2 PA: data/auto_arms.json + data/pa_pose.json; fire at the barracks' rate_mul,
  aimK, spin, every special: Volley, sniper stun, rail beam via Combat.ray, minigun storm, rocket Salvo, arrow rain, giant star,
  spirit burst, meteor, storm bolts, void).
- Chunk 13: PA.pose / PA.post ported whole: V6.2 kick, musket ram (ramrod PX.rod), sniper bolt, rail cell, minigun shake + spinning
  barrels, rocket feed (left hand fetches PX.rocketL from over the shoulder; PX.loaded shows the round in the tube), bow re-nock
  (hand to the quiver, nock, draw; live string PX.strA/strB + PX.arrow follow the drawing hand), star thrower keys (PX.held),
  caster hand swaps + PX.glow pulses, the special's flourish; PA zoom (RMB narrows fov by auto_arms zoom, default 14). The pilot
  export writes meta.px (bow tips LU/LL/bh, arrowL). Hand props are reparented to g and placed from the solved hand bone each
  frame (their BoneAttachment3D lagged the IK pose).
- Chunk 14: CapShadow (`cap_shadow.gd`, Captain.shadow): a Decal blob under him (x1.9 piloting, grows with stride, fades by 2.5 m up,
  on the ground's slope, flat on a pad); shows only while Battle.active unless `shadow.always` (the captain test scene sets it).
  Castle Throwing Racks: CapThrow.pouch_max() = POUCH.max + 3 x Castle.shop("racks") (<= 15), and Bus castleShop "racks" adds 3 at once.
- Chunk 15: armour looks + stats + level. `export_models.js <out> looks` -> assets/models/looks/t0..t12 (capLookSets with all five
  slots at tier N; meta.tiers). Captain.gear_look() (since Dec 30 slot by slot, see HD captain) from Armory.shown_tier
  (V6.2 builds every mix; this is the nearest uniform set). `look_from_gear` (on; the captain test scene turns it off) and
  refresh_stats(rebuild) swaps the look when it changes (Armory.changed passes true; "force" from on_castle_up). refresh_stats is
  V6.2's whole: Armory.power (hp, hpPct, armor, dmg, speed, windStep, magnet, leap, reach), forge, Castle flag_n capHp/magnet/leap,
  boons edge/e_blade, charm blade, mul blade, Meta.rank_dmg, level steps. New: wind_step, magnet_r (Loot reads it). Level: lv(),
  cap_level(xp), look_stage() (castle floor + 1 per 3 levels, up to 3 past it), on_cut XP (boss 60 / warlord 25 / brute 12 / CAP_XP
  by size x horde.xp / lk x Waves.siege.reward("xp")) into Save.data.capXp + Battle.stats.capXp, Bus captainLevel / captainPromoted.
  spawn() with tier 0 (Battle.start) takes Castle.level. on_castle_up() for Game's castleUp.
- Chunk 16: the castle and the village. interact_target() still returns a tower (or null) and sets `it_castle` when the castle
  wall is nearer: F leaps him over it into the courtyard (leap_castle, seamless + FX.streak; Hud.select(Castle), Cam.focus,
  Bus villageIn), R there with the keep ready and no foe upon him goes straight into Keep.enter() (else R throws; `r_keep`). Mode "keep" idles him (Keep hides
  him through Captain.g, now a property). In the village (map view) WASD walks him (village_walk, Cam.yaw-relative; the keys
  carry across the view change) and past village_out hands him back in control (villageOut). Tab/C (take_control) from inside the
  wall = pop_out: just outside on the side he came in from (castle_from), clear of towers. Q in the village: pop_out / leap_out
  (a leap over the wall toward the nearest foe, land_out). The wall is solid on foot in battle, with V6.2 batch 53 breaches
  (Walls.holes(): in through a hole, solid from inside except at a hole, the keep solid). Esc in the village (`esc_village`)
  and enshrining a carried relic at the wall (Loot.enshrine_carried) are done.
- Chunk 17: orders when he isn't driven (V6.2 moveTo / goHome / fetch / requestTower / setChase / updateAI): `move_to(x, z, kind,
  target)`, `go_home()`, `fetch(item)` (drops the order when Loot.relics/gears no longer hold it), `request_tower(t, {player})` (leap
  if in hop range, else run for it; player = chase: the view follows him, leap in at 7 m), and out past 8.6 m from the castle he
  turns and cuts at a ram already on him. take_control clears order/chase. For the integration thread: V6.2's strategic
  right-click on the ground = Captain.moveTo (Nb maps it to move_to); picking a far tower = requestTower(t, {player: true}).
- Chunk 18: FPV view guard (CapFPV.guard: ~48 probes a mesh, thin rods skipped; the rig eases off the crosshair) and V6.2's FPV
  depth pass as the shader's `ks_fpv` instance flag (shaders/ks_vertex_pbr.gdshader: POSITION.z squeezed into the nearest tenth,
  reversed Z; CapFPV._fpv_mark sets it on every rig mesh), so the arms never clip into a wall (shot `wall_close` in
  tests/captain_fpv_shots.gd). Seamless player leaps in battle (batch 34/37): a barracks with a live automaton = Possess.enter at
  once, any other tower = FX.streak + straight into the seat; a wrecked automaton is denied. interact_target skips the barracks he
  leads, so F there reaches the next tower.
  Units: V6.2 rallies on RMB only when the automaton is NOT ranged (RMB aims it then); Units._update_command still rallies on inp.aim.
- Esc in the village pops him out (UI's ui_cancel asks Captain.esc_village() before opening the pause menu). The carried relic is
  enshrined by Loot (fine as is); V6.2's Castle.hideFoot was never set (dead code). Left: the guard's probes ignore finger skinning,
  tuning everything by hand on Noah's PC.
- Chunk 19 (brief 12, Dec 21): sound, FX and blows at V6.2 parity. Before it the captain was silent in the real game (his
  `Bus.emit("sfx")` / `"toast"` had no listener), foes never struck him (no `Captain.block`), hearts were never lost, Enemies'
  `cap.flung_land` was missing, and every captain shot / throw failed in Combat.fire (his src was a Dictionary; Proj.src is an
  Object): now `Captain.src` is a `CapSrc` (scripts/captain/cap_src.gd, kind "captain", credit/on_kill), Bosses._is_cap_blow
  reads it with KsU.g. Helpers on Captain: `snd/toast/note/fx/fxa/fx_after/fx_spend/cam_shake(_at)/cam_push/cut_snd/_foot_hit`
  call Sfx / Hud / FX (V6.2 names, snake_case) directly. Blade and slam blows go through `cap_dmg` -> `Bosses.cap_dmg` (opts.dtype
  melee/blast; others to Enemies.damage with fx_dir/at converted). New: `CapBlock` (cap_block.gd: V6.2's blocker contract, the
  foes' telegraphed blows with feints, grind triples, parry/riposte, perfect dodge), `CapRocks` (cap_rocks.gd: slam rocks +
  cracks), `CapTipLine` (cap_tipline.gd: the katana tip trail and katanaEcho crescents), full FEEL table, hurt (sev 0-2, iron will,
  god mode), knock_out/respawn/hearts, war call (B), quake, iai pop, wading/lava, landings, footsteps, pilot steps, ram charge,
  hammer/axe arts FX, ranged muzzle/smoke/rocket/.50 blast50, MiniRoar (`Sfx.mini_drive` cap + auto), ReloadSfx (RELOAD_SFX on
  the FPV shot clock or TPA's cyR/cyQ/cySpan), stab sparks, throwables' beam/sparks/ribbons, hornet trails and bursts, PA FX.
  Captain sets `Sfx.set_listener` while on foot. Unplayed ids: iaiCut, capDown, tele now play; breechLoad is only Keep/castle in V6.2.
  Clip: `tests/captain_combo.gd` (Movie Maker, command in the file; render in project files port/captain/captain_combo.mp4).
- **Trailer** (Dec 21): `tests/trailer.gd -- --shot=1..7` renders one cinematic shot of real play on Crimson Bridges (scripted camera rails,
  HUD hidden, 4x MSAA + 1.5x supersampling + soft glow) under Movie Maker (command in the file; Forward+ on llvmpipe ~2-4 s a frame).
  Prints TRAILER_START/END frame numbers to trim setup frames. The 20 s cut (music: Gears of the Shogun 140.63-160.63 s, cuts on its
  bars) is in project files port/trailer/.
  MK.twin's left-hand share in cut_hit: ported Dec 21 (the left axe keeps its own hit set A.hitsL, cuts at x MK.twin, no second
  weapon side for the pilot automaton), as V6.2 cutTest / cutHit.
- (Dec 22: the edge, ranged power and slashes below were retuned, see "Levelling and weapon power".)
- Chunk 20 (Dec 21): the katana's edge `CapArms.edge_mul()` (V6.2 Arms.edgeMul: SWORD_BEAT x the best ranged line's single-target
  pow0 at the same level / HP_BAR.capDps, x prestige; on V6.2's current tables x2.71 at level 0, x29.6 at 24: V6.2's own "x2.1 / x12"
  comment is stale) on every cut of his own, the katana waves and art_dmg; the charged iai throws `swing_slash` (V6.2 swingSlash,
  the "slash" projectile hugging the ground). The double jump needs the gear's Tengu Hop (or the automaton), as V6.2. Fire Wave
  gear (twinWave / dragonBreath) in `_fire_wave` on every 2nd swing. GearFX (autoload by brief 14) now also gets kill() from cuts and
  arts (`Captain.art_kill`) and dmg_mul in art_dmg; GearFX.update / kill now use the captain's own clock (C.sim_t: last_hurt_t and
  combat_t are on it; Game.sim_t is not). The run-smoothness flake: the stance walk speed (0.8) snapped when guard_k crossed 0.6
  (a 2 m/s step in the stride, faithful to V6.2 but felt); `stance_mk` now eases it, so the check reads 0.99 every run.
- Tests: `godot --headless --path . --script tests/captain_test.gd` (CAPTAIN PASS: run, flurry + finisher, hits, iai, flip, leap in/out,
  shots, waves, hammer charge/leap/fling + kick chain, axe fury/whirl/throw+catch, twins, throws, third-person bow/sling/musket, spear stab + held throw, twin guns, scope/brass/hornets, cloth, pilot). On a real map with a horde: `tests/captain_battle_shot.gd`. Shots: `xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/captain_shots.gd -- --out=shots/captain`.

### HD captain (Dec 22): his models are ours now, not V6.2's
- **What he buys is what he wears (Dec 30, Noah: three maps of armour upgrades and nothing to see).** Each look is four meshes on one skeleton:
  `body` (skin, clothes, chest and shoulder armour, cape), `head` (face, hair, helmet), `legs` (trousers, shin guards, shoes), `banner`. `Captain.gear_look()`
  gives `t3` or `t<armour>-<helmet>-<boots>-<banner>`; `CapRig.load_look` takes the armour's look and swaps in the other slots' pieces (`_swap_piece`, joints
  found by name). `Armory.shown_tier(slot)`: the first piece shows at once, each step's look comes with its FIRST upgrade (1, 6, 11...), the title
  (`armor_set_name`) is the armour's. The blade keeps `look_tier`. V6.2's looks 0-4 are overridden in tools/models/captain/build.js: farmer, leather, leather + steel,
  steel, blue steel. He is seen from behind, mostly in shade: judge new armour with the `back` and `game` views and in play. A piece hides and shades
  only itself (`Skin.tag`, `finish({slots})`), so any mixture holds. Co-op PROTO 5 (his joints changed). Test: tests/gear_look_test.gd.
- Built by `node tools/models/build_captain.js` from `tools/models/captain/*.js` (how-to, file by file: its README.md): 13 armour looks (`assets/models/looks`
  t0..t12, 89-250k triangles with LODs), ten pairs of first-person arms (`fpv/arms<N>`, `CapFPV.ARMS`); every weapon has its own sculpt since Jan 2, see "Every blade, hammer and axe". **Don't export `looks`,
  `captain`, w3..w12, evo, hammer, axe or the arms from V6.2 again**: it would put the old ones back. Skeleton, proportions and poses are still V6.2's.
- `t10`'s tengu mask has a hooked hawk's bill since Dec 31, not the long straight nose.
- `assets/models/captain` (the ten stage looks) is gone: with no gear to go by, `CapRig.STAGE_LOOK` picks the nearest armour look.
- **His face follows Noah's picture (Jan 2, 2027)**: a weathered ronin with a lean face, strong jaw, heavy straight brows low over narrow dark eyes, a broad straight nose, moustache
  and short rough beard, black hair swept up and tied with strands loose over brow and temples. The same man in all 13 looks (`tools/models/captain/face.js`; hair and loose strands in
  head.js). Still stylised: clean planes and painted tones, no pores. Replaces the young clean face of Dec 30. Masked looks (6+) have the face but no beard tufts. Hair shine is
  toned down in ks_captain.gdshader so black stays black in the sun. Quick look: `build_captain.js <out> t1 --head --rays=12`, then `captain_look.gd -- --from=<out> --looks=t1 --views=face0,face,faceL,face1,nose`.
- First-person hands (Noah, Dec 23): every finger bone is its own rounded solid on a ball joint, so fingers never melt together; wraps are closed solids (`wound` in fpv.js), so skin
  never cuts through them. The bow is held low right with its top leaning out, sling and rifle reloads further right (`CapFPV.animate`): nothing near the crosshair. Check: `captain_fpv_shots.gd`.
- Surfaces: `shaders/ks_captain.gdshader`; ks_post_import gives it to every model in looks / weapons / fpv whose .json says "hd".
- The cape and war coat are cloth (`scripts/captain/cap_cape.gd`, `CapCape`, 0.12 ms a frame in the cloud): 30 joints that slide over his back, hips, legs and arms.
- The gear screen's portrait is him in his guard with his weapon (`UI.preview.get_tex("looks", "t5:w7")`). `KsWarm.captain()` reads his next look and next weapon form ahead.
- Look at him: `tests/captain_look.gd` (looks and views in a realm's light, or `--pieces=`), `captain_shots.gd` (every move), `captain_fpv_shots.gd --tier=9`.
- Size: looks 51 MB, arms 7 MB, all weapons 42 MB. Not measured on the RTX 3060 Ti yet.

## Audio (thread "Port the game audio", Dec 20)

**Rule kept: export, don't translate.** `tools/extract/bake_audio.js <root> [synth foley koto stings loops amb]` runs V6.2's own
audio code in the headless page (a copy of V6.2 that exposes its audio module on `window.__ksA`) on OfflineAudioContexts, through
V6.2's own hall reverb, and writes files (~8 min, needs ffmpeg):
- `assets/sfx/<key>.<take>.ogg` + `assets/sfx/sfx.json` (per key: takes, peak level `g`, possessed boost `pk`, voice limit `lim`,
  music duck, `center`/`nofall` flags). 115 foley keys (KSFoley: guns, blades, steps, voices, horns...), every synth sound the foley
  doesn't cover (with variants where an option changes the sound: `thunder|big`, `clockTick|k3t`, `pwLayer|embers`...), extras
  (`ripIn`, `casings`, `miniCasings`, `kcTaiko`), ambience events `amb_<region>_ev|rare`. The hall is baked in (no reverb bus).
- `assets/sfx/koto/<midi>.ogg` (the engine's koto string, midi 30-100), `assets/sfx/loops/` (minigun loops; Rip roars per kind
  on a ladder of fire rates), `assets/music/stings/<track>_<name>.ogg` + `stings.json` (every STING_SEQ slice, cut from each of
  the 13 tracks, plus `_victory` / `_defeat`).
Key-tied synth sounds (ray, lock, chimes) are baked in the record's key; stinger arpeggios and the kill ladder play the koto
live in the playing track's key.

**Godot side** (`scripts/audio/`): `au.gd` (KsAu: buses + audio clock), autoloads `Sfx` and `Music`.
- Buses (made at startup): Score (low-pass, level x ducks) + Stingers -> MusicMix (own limiter) -> Master; Sfx_p<pan>_a<air> (7 pan
  steps x 4 distance low-passes) -> Sfx, Amb -> SfxMix (V6.2's bus compressor + limiter) -> Master. Music never meets the SFX
  compressor. All timing is on the real clock (`KsAu.now()`), so game speed and pause never touch the music.
- `Sfx.play(name, o)` with V6.2's names and options (`x`, `z`, `size`, `possessed`, `heavy`, `k`, `fam`, `gainK`...). Queued and
  flushed once a frame like V6.2: duplicate merge, falloff `(ref/d)^1.55` to silence at 125 m, pan + air bus, class priority, token
  rates from data/sfx_rate.json (tier from data/aud.json), density trim, per-sound voice limits, pool of 64 players. Also
  `Sfx.kill(x, z, size, boss)`, `duck(sec, depth)`, `set_listener(pos, right, ref)` (the captain / camera thread calls it every
  frame; default = the active Camera3D), `ambience(region)`, `rip_feed(src, name, o)` (towers: true = the roar covers this shot),
  `mini_drive(key, spin, firing, dt, heavy)` (captain's rotary gun), wave clock, Storm. STING_SEQ names go to `Music.sting`.
  Bus events with a V6.2 sound are wired in Sfx (`BUS_SOUNDS`, `waveStart` with its horn call: emit `waveStart(w, wave_data)`).
- `Music`: see "Score" below. V6.2's director survives only for "Gears of the Shogun" (title, and the Settings choice for battles).
- **Director inputs:** `Music.feed`. While `Music.feed_auto` (default) it is read each frame from the `Battle` and `Enemies` ports
  (V6.2 field names), and Music follows Bus `battleStart` / `victory` / `defeat`. Still missing: `castle_hit` (Castle port) and
  `pause_open` (UI port). Fields (`active, attract, state, kills, threat` (sum
  of Music.MUS_W[size] of foes inside the banner line), `wall, warlord, castle_hit, gate_low, between_t` (REAL seconds to the next
  wave), `next_big, sword_start, prep_started, pause_open, boss_frac` (null, or the boss's health fraction)). That is all the
  director and the wave clock read.
- Tests: `tests/audio_test.gd` (headless: all 166 V6.2 sound names have sounds, every take exists, Bus events sound, rate limits,
  stingers, score layers, director). `tests/audio_mix.tscn` renders a 60 s battle mix under Movie Maker (command in the file);
  the last render is `port/audio/audio_mix_60s.ogg` in the project files.

### New sound effects (thread "Fine-tune the sound effects", Dec 22)
Every sound outside the captain's own weapons is new: 165 sounds, ~570 takes, designed for a TV (V6.2's spanned 45 dB and half had 90 % of their
energy under 120 Hz, so clicks, coins, repairs and spells could hardly be heard).
- **Sound lists**: `sfx.json` (V6.2's bake, never edit) < `sfx_world.json` (this chunk) < `sfx_weapons.json` (the captain's weapons). A later list
  replaces a key; an entry may carry `dir` (subfolder) and `lv` (voice limits). `KsWarm._sounds()` reads the same folders.
- **Pipeline** `tools/sfx/`: `fetch.py` (CC0 recordings, `sources.json`), `dsp.py` + `parts.py` (toolkit), `sounds*.py` (one short recipe a sound),
  `build.py [prefix...]` (renders, levels by loudness above 120 Hz), then `rip.py` (rapid-fire loops) and `horde.py`; finish with `godot --headless
  --import`. Sources and authors: `assets/sfx/CREDITS.md`. V6.2 takes that were replaced are gone from assets; `tools/sfx/v62` keeps the few reused.
- **Fixed**: loops (rapid fire, minigun) repeated only their first 0.2 s, because the import packs samples and the loop end was counted in
  bytes (`Sfx._loop`); `Sfx.listener()` was missing, so `Towers.hears` picked the four towers nearest the map's CENTRE and the map view heard from
  the camera instead of the ground it looks at (V6.2: 26 m full-volume radius round the view's middle).
- **New in Sfx**: "<name>+" plays the physical work under a music sting (upgrade, vow, enhance, castleUp, ascend, godMode, gear, possessIn, overdrive,
  rally); `_horde_step` (two loops, feet and iron, that follow how many moving foes are near; counted 4 times a second over at most 90 foes);
  nature per realm by `World.region_key` (jungle and ruins have their own), each call from a random side (buses Amb_l / Amb_r).
- **The combined mix (Dec 22, effects + weapons + score)**: `tests/mix_pass.tscn` renders one scene (calm, light, surge, map, boss, menu) and writes every
  bus to its own wav. Four paths meet at Master: MusicMix, SfxMix (the battle), SfxOwn (his weapons), and **SfxCall** (horns, roars, a tower or gate
  falling: `Sfx.CALLS`), which skips the battle's compressor while the battle steps back to `CALL_BED` for 1.4 s. In a 400-foe surge (LUFS short-term):
  score -18 to -21, battle -22, weapons -14 to -20, calls -17 to -19 (they were -27 to -31, buried 10-15 dB); whole mix -13 to -17, 0.3 % of 10 ms blocks
  touch the limiter. gateHit was 72 % of the battle's energy and pushed its compressor 17 dB deep: now 5 dB lower, and the density trim starts at 8 sounds
  a second. The title's battle blows no horns. SfxMix trim 1.15.
- **Never call `AudioServer.get_time_since_last_mix()` (or `get_time_to_next_mix`) each frame**: it waits for the audio thread; the score's drift
  check did, and cost 2 ms a frame, 27 ms at worst, in a surge. Now 0.22 / 1.6 ms.
- **Noah's taste**: no hiss, wind bed, ringing bells, crowd shouting or whine; dry iron, wood, drums, war horns.
- **Measure**: `tests/sfx_battle.tscn` renders the real game's battle sound (build, wave, 300-foe surge, boss, clear) in ~15 s. Surge: SFX about -21 LUFS
  short-term (was -28), peaks -6 dB; music sits at -20 (hottest) to -26. Sfx cost at 400 foes 0.36 -> 0.43 ms mean, worst frame unchanged.
- Known gaps: d > 1 (bosses: "drums pushed") is O x d, not H + d(O - H) (no inverted stems in Godot; a P = O - H stem per track
  would fix it, ~2 MB each). Sounds start on the frame, not on the sim sub-step (V6.2's jitter buffer). Rip roars crossfade baked
  rate rungs instead of a live LFO. Untuned by ear: check on Noah's PC.

### The battle from afar (thread "Make swarms and distant towers audible", Dec 30, 2026)
Noah: "currently, enemy swarms are silent. you should be able to hear the enemies and the towers all firing in the distance, though sound should be proportional to distance".
Why it was silent: inside a tower only that tower sounded and elsewhere the 4 nearest (V6.2 batch 37), and `Sfx.space` falls so fast that 120 foes at 60-130 m were 14-30 dB under the music.
- `scripts/audio/field.gd` (KsField, `Sfx.field`): one count of the field every 0.25 s over at most 90 foes, and from it
  **packs** (a 10 s loop per family of beasts, `assets/sfx/crowd`, the 4 families that weigh most, each where its foes are), the **tread** (horde_feet / horde_iron) and **single
  calls and footfalls** of real foes, nearer ones oftener. Fewer than 5-16 foes are no pack: they are heard one by one.
- **Law**: `KsField.gain`: full to 12 m, then (12 / d)^0.8, gone at 190-280 m. `Sfx._carry` gives it to tower shots, blasts (`FAR_TOO`) and foes' calls; it never makes anything softer than
  `space` does, and has no jump (tested metre by metre). Beyond 14 m a shot is of class "far": its own allowance (`FAR_RATE`) and voice count, so it never costs a near sound its place.
- **Buses**: Far_p*_a* -> Far (the effects' volume) -> FarMix (its own compressor, +2.5 dB; steps back under horns like SfxMix) -> Master.
- `Tower._sfx`: every tower sounds; `Towers.hears` now only says which get their full sound (added layers). `Sfx.far_room()` is asked before a far shot is queued.
- Measured (dB K-weighted over 120 Hz, in a tower, host of 120; before -> now): 90 m -52 -> -30, 60 m -44 -> -26; music -21. Towers alone with foes at 60 m: -41 -> -31.
- Cost: about +0.2 ms a frame of Sfx with 400 foes in the cloud (1.2 -> 1.4), longest frames the same. **Never start an Ogg loop at an offset**: the seek takes 4 ms, a start 0.6.
- Make the loops: `tools/sfx/crowd.py` (from the v_* takes; the snakes are a dry scale rattle, because their takes were breathy and Noah wants no hiss). Tests: `tests/far_sound_test.gd` (FAR PASS); levels: `tests/far_sound.tscn` + `tools/sfx/far_levels.py`.
  Knobs: `PACK_G`, `TREAD_G`, `TOWER_G`, `BLAST_G`, `FALL`. Not judged by ear yet.

### Weapon feel and weapon sounds (thread "Make every weapon satisfying to use", Dec 22)
Every weapon the captain holds has its own swing, hit, shot, reload and arts sounds (89 keys, 317 takes) and its own kick.
- **Which sound**: `scripts/captain/cap_snd.gd` (CapSnd). `voice(C)` = Stick, Bok, Kat, Evo, Axe, Ham or Auto (his automaton); `swing / hit / kill / shot`
  pick the key. The first foe of a swing gets the whole hit, the ones behind it 55 %. Plates and wood add the old `cutHit` under it.
  Swings start `SWING_LEAD` 0.07 s before the blade lands, because they swell for 0.1 s.
- **Kick**: `Captain.view_kick(up, left, roll, fov)` = a sprung turn of the view on top of Cam's shake / push. It never moves his aim (`aim_point` uses
  `aim_dir`, the view without it), shrinks through a scope, follows the Screen shake setting and is off with reduced motion. Numbers per shot:
  `CapSnd.RECOIL`; per blow: `Captain.FEEL` (stop, shake, push). Felling something large holds the frame 35 ms longer.
- **Sounds**: `tools/sfx/build_weapons.py` -> `assets/sfx/weapons` + `sfx_weapons.json`, sources in `tools/sfx/SOURCES_WEAPONS.md` (all CC0).
  A new key needs `lv` in its entry (that is what lets `Sfx.play("<key>")` find it).
- **Own bus**: possessed weapon sounds go through `SfxOwn`, not SfxMix, whose compressor flattened a musket to the level of a knife. Measured in the real
  mix: blows and shots now sit 6-9 dB over the music (they were 0-3 dB), peak 0.82, no clipping.
- **Fixed**: his arrows, bullets and throwables landed without sound or hit marker (Combat looked for `Arms.src`, which never existed); firing the bow
  without a pause skipped the nock and draw sounds.
- **Warm-up**: only the weapon in his hands gets decoders ahead (`CapSnd.watch` -> `Sfx.warm_keys`, one take a frame).
- **Test**: `tests/weapon_feel.gd` uses all 31 weapons, forms and throwables on real foes and checks each one's sounds, hit markers and kick (split it with
  `-- --only=a,b`); with `--audio` under Movie Maker it renders the real mix quickly, `--log` prints when each sound plays.
  It counts real frame time, so it is right with or without `--fixed-fps 60` (it used to need the flag: held blows ended too early without it).
- **Rare crash, cause found and worked round (Dec 22)**: Godot 4.8's sound mixer (its issue 124217; servers/audio/audio_server.cpp `_mix_step`). Changing `volume_db` or
  `bus` on a player that is sounding frees the old values about a frame later, even if the sound thread is just then copying them; when that thread is held up there, the heap is
  corrupted (signal 11, "corrupted double-linked list", "malloc(): unsorted double linked list corrupted"). The music, the horde's tread and the gun roars did that every frame.
  **Rule: on a player that may be sounding, only `KsAu.set_vol` / `KsAu.set_bus`, and `KsAu.fading(create_tween())` for a volume tween.** After a change the sound
  thread's lock is taken once, by a small thread of its own (`KsAu.settle_ask` at both ends of a frame, `settle_wait` at the end of the next, before Godot frees
  anything): taken on the main thread it made frames of 10-25 ms with sixty sounds playing (Dec 23). Proof: Godot built with
  AddressSanitizer and a pause put into that spot of the mixer: the captain's walk to a plot fails every time with the old code, never with the new. The pause is
  artificial. A likelier cause of the crashes that were seen: "The render thread and pictures", below.
- Not judged by ear on Noah's TV: if something is too loud or soft, change its target in build_weapons.py's `@R(key, takes, loudness)`.

## The render thread and pictures: the rare crash (thread "Fix the rare crash in battles", Dec 23)

Surges need the separate render thread (`thread_model=2`), and with it Godot 4.8 crashes now and then ("Index p_index = 0 is out of bounds (size() = 0)", "_copy_on_write()",
"mem is null", glibc heap errors). Three things in our game set it off, all fixed; stock Godot does it too with nothing but text in new sizes.
- **Letters.** A text that needs a letter Godot hasn't drawn at that size makes the main thread change the font's picture, while the render thread may be copying it.
  `scripts/ui/ks_glyphs.gd` (KsGlyphs) draws every letter of every size over the first frames, while the render thread is held between two commands, and pins the window's text
  scale to one whose letters are complete. **New UI: text made with Kit is safe at any size; add a new size to `KsGlyphs.SIZES` / `TITLES`. Sizes set another way
  (`add_theme_font_size_override`, `[font_size=]`, `draw_string`, Label3D), new outlines, new symbols and new kanji must be in its lists.** The rules stand at its top.
- **Our own pictures.** Never change an Image after `ImageTexture.create_from_image` / `update`: make a new Image for every update (Frac, Ground).
- **`await RenderingServer.frame_post_draw`** goes on *on the render thread*, and the code after it then changes the scene from there. Never use it in the game (UI.preview did, for
  each card picture). To read a picture back: `UI.preview._read_back`.
- Check: `tests/glyph_test.gd` (in a window: xvfb-run, opengl3) walks the menus and a battle and fails on any letter, size or symbol that isn't drawn ahead. Run it after any UI work.
- Proof (stock Godot, opengl3, Separate, the first 14 s of `glyph_test --menus`): the code before crashed in 6 of 24 starts, this one in 0 of 24. On 49f4bc30: 32 runs of the exported Linux build (tower built and climbed) and 12 `play_input` runs, all clean.
- **Crash while closing (Windows, 0xc0000005 in libksnative or ntdll, after a battle)**: MinGW runs the destructor of a `thread_local` C++ object after its memory is gone; both
  crash addresses lie in that routine (`__cxa_thread_atexit`'s list). **In native/ never use a `thread_local` or a function's `static` with a destructor (vector, String, Array...):
  keep a pointer that is never freed** (`static const String &X = *new String("x")`). Check: no object file of ours may name `__cxa_thread_atexit` (`nm`). `tests/quit_test.gd`
  fights and quits; only Windows can show the crash itself.
  Proof on Noah's PC (Dec 23, no window, 45 s of a realm 3 battle, then quit, the two versions in turn): 4 of 10 runs crashed on 12c9cd72 (twice ntdll.dll 0x2730d, twice
  libksnative debug DLL 0x115cd3), 0 of 10 on 9175b90c. Every run gave exit code 0, the crashed ones too: **on Windows count these crashes in the Windows event log, not by exit code.**
  Only the debug DLL was run there; the release DLL has the same source but hasn't been tried.
- The C++ library ran clean under AddressSanitizer on 49f4bc30 (native, shots, units, units_draw, battle, hand_fire, loot, game, captain, physics, interp, bosses). Its flags must
  be put into a copy of native/SConstruct: on the scons command line they are silently ignored.

## Score (thread "Make the music follow the fight", Dec 22)

Noah: "much more epic and in tune with the moment, so it heats up and cools off as fights get more or less intense".
- **What plays:** each realm has its own 48-bar loop (83-140 s: A A' B B' C D) in four sample-locked layers, `score/<realm>_calm|drive|
  war|epic.ogg`; a boss has 32 bars in three, `score/<oni|ryu|shogun>_b0|b1|b2.ogg` (realms 1-4 / 5-8 / 9-12). Part C of every realm
  quotes the main theme (score.py THEME; the last realm's own tune is the whole theme). `score.json` = tempo, bars, root, scale.
- **How it follows the fight** (`scripts/audio/music.gd`): `Music.heat` 0..1 from `Music.feed` (threat, foes at the wall, towers
  firing, kills, castle hit, warlord, possession, surge). `LAYERS` holds each layer's on / off heat: drive 0.13, war 0.38, epic 0.55.
  A layer comes in on the next bar line (epic and the boss with a `_lift` blow), stays at least 6 s and leaves in 3.5-5 s. Between waves
  only the calm layer is left, and the drums stir 9 s before the next wave (16 s before a boss). Boss: own piece on the next bar;
  b1 under half its health, b2 under a quarter; the realm's piece returns when it falls. `Music.hold(true/false)` = silence for a cinematic.
- **Levels** at default sliders (LUFS): calm -27, light -26, full -23, surge -19 (-21 in a real 300-foe surge, where the explosions duck it), boss -21 to -18, victory -21. Effects aim at -17 in a
  surge (agreed with the sound-effects thread). The title record is turned down to match (`REC_LV`).
- **Cost:** 4 layers = 0.9 % of one core on the audio thread (cloud vCPU), director 0.03 ms a frame. assets/music 86 -> 74 MB.
- **Stingers:** one set in D (`stings/<name>.ogg`), pitched to the playing key; the koto runs are still played live.
- **Change it:** `tools/music/`: `sh fetch.sh ~/ks_samples` (instruments, licences in SOURCES.md), edit `score.py` (melodies and chords are
  text) or `cues.py`, `python3 bake.py <out> [ids]` (~5 min for all), `python3 cues.py <out>`, `python3 pack.py <out> .`, then
  `godot --headless --import`. Do not run bake_audio.js's `stings` step: it would write the old per-track stingers.
- **Tests:** `tests/audio_test.gd` (files, loops, the director's rise and fall), `tests/music_heat.gd` (how hot real bot-played waves get),
  `tests/audio_mix.tscn` (renders a whole fight's audio; for speed put a temporary override.cfg with a 64x36 viewport in the project).

## Bosses, Giants, Spill, Heart wardens (thread "Port bosses, giants and titans")

V6.2 section 21 (game.js 30336-31217) + batch 46 SPILL + batch 37b HeartBoss, V6.2 names in snake_case, every tuning number kept.
Autoloads `Bosses` (scripts/bosses/bosses.gd), `Spill` (spill.gd), `HeartBoss` (heart_boss.gd); `BossMarks` (boss_marks.gd).
- **Hooks filled** (Enemies/Battle already called them): `Bosses.on_spawn / update_boss / modify_damage / clear / render`,
  `Spill.update(dt)` / `Spill.on_death(e)`, `HeartBoss.init(e, n)`. HeartBoss drops on Bus `foeDeath` (V6.2 Loot.onKill did it).
  `Bosses.clear()` also clears Spill + HeartBoss. Bosses steps its shots / pools / sim timers in `_physics_process` while Battle
  is active and not manual; in the game, Game.step_sim calls `Bosses.update(dt)` (added to SIM_SYS, V6.2's 'giants'). Tests: `Bosses.manual = true`, call `g_tick(dt)` + `render()`. It renders itself every frame. HeartBoss.drop runs once (Loot.on_kill and Bus foeDeath both call it).
- **The four engines**: kikkosha (withdraw x0.12, brood), mannendokei (bell slows towers, haste aura, rewinds at 75/50/25%),
  kunikuzushi (2 s aim beam -> province shot, smoke cloak), tekkosen (3 phases, bombs, escorts, fire wake).
  **THE SEAL** (batch 8): only the captain's blows count (`Bosses.cap_dmg(e, a, dtype, src, opts)` = V6.2 capDmg; also any
  melee/blast blow whose src is `{kind: "captain"}`, which is what Captain.src is). **BOSS_MENACE** (batch 52): trample, the
  red-ringed shockwave at its feet, rage under 50%.
- **Giants**: kagebo (kage_*: mallets, wall double-slam) and the ten GIANT_NEW (g_*: slam2/sweep/stomp/cleave/roll/breath/bolt/
  feathers/venom/throw, wall styles, venom pools, boulders/feathers/venom globs as meshes). Poses are `g_pose()` (V6.2's per-def
  pose functions, ported by id); the JSON's `g.pose` `__fn` entries are ignored. Rotations use EULER_ORDER_XYZ on part nodes.
  Note `KsU.ang_diff(a, b) = a - b` but V6.2 `angDiff(a, b) = b - a`: swap the arguments when porting.
- **Drawing**: each boss = Node3D (position/yaw/pitch/scale/lean) + body as a one-instance MultiMesh on `Enemies._mat` (custom data
  like Enemies: dist, fx bits with the boss flag 1024 and own-glow 2048, hide) + part pivots from the GLB, placed from the sidecar
  (the GLB pivots carry no translation; the parts' vertices are local to the pivot). Joints (kagebo forearms, gasha fore/jaw,
  ozaru rock) are reparented at spawn. (Ordinary foes blown up to titans are gone since Jan 1, 2027: see "Titans' entrances".)
- **Their storm sky** (Jan 2, 2027; Noah: "the sky for bosses looks pixely"): `titan_dread.gdshader` had its own noise with a sin() hash, blended between cells, and his card broke it into hard rectangles (see "shader noise": same
  fault as the ground once; the cloud never shows it, but working out the next cell's corner with +1e-5 recreates it exactly). The storm is now `cloud_deck.png` in two layers, fixed in the world, lit from beyond the ridge. Never blend a sin hash between cells.
- **Telegraphs**: every V6.2 FX.ring goes through `Bosses._ring()`: FX.ring if an FX autoload has it, else BossMarks (flat
  additive rings, ~free). FX calls use V6.2 names/arg order (`sparks, glow, smoke, steam, explosion, beam, muzzle, fire, crackle,
  disc, chunks, light, dir_sparks`); line FX (`bolt, tracer, streak`) go through `_line()` in V6.2 order (col before width)
  and fall back to CombatLines. FX thread: note Combat calls `bolt` with (width, col) and Bosses with (col, width) like V6.2.
- **Castle thread**: wall blows set `e.bat_k` (meta, read with `KsU.f(e, &"bat_k", 1.0)`) before `Castle.batter(e)`; V6.2:
  `gate_max * BOSS_MENACE.wall(0.065) * batK * (rage ? 1.25 : 1)`. The stub ignores it.
- **Death**: `Frac.boss(b)` if a Frac autoload exists (b = {e, id, root, parts, x, y, z, col}); else the body kneels, topples and
  sinks (4.4 s) with fire bursts. Spill.on_death uses `Frac.fall/lie` if present, else bursts at once (V6.2 without Frac).
- **Heart close-up**: HeartBoss.drop sets `Hud.intro.cur = {id: "heart", heart: D, t, dur}` and calls `_hold(true)` (FoeIntro times
  and ends it; the sim holds via Game._running), Cam.show_spot circles the heart, the card is FoeIntro's `big`. A skip (cur no
  longer D) pays out at once. The "+gold" / "+1" tag is a Label on Hud.root that tracks the heart on screen and counts up.
- **Handoffs**: (FX) `Frac.boss(b) -> bool`: b = {e, uid, id, root (Node3D with the body MultiMesh + part pivots, in its death
  pose), parts, x, y, z, col}; return true to take the body (Bosses then frees the root), V6.2 Frac.boss + fallFx (knees, over,
  crack open, gears and keys fly, fire bursts along the fallen body). Spill.on_death calls `Frac.fall(e) -> [?, delay]` and
  `Frac.lie(e) -> {x, z}` when `Frac.on`. (Captain) `Bosses.cap_dmg` as above; until then modify_damage counts melee/blast blows
  whose src is `{kind: "captain"}` (Captain.src), which already makes the seal work.
- **Tests**: `godot --headless --path . --script tests/bosses_test.gd [-- --only=gasha,nio --secs=60]` (all 15 bosses on map 0
  with towers on every plot: acts, seal up + broken by captain blows, spill, telegraphs, tower/wall hits, death + topple, both heart
  warden payouts; BOSSES PASS in ~10 s). Shots: `xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/bosses_shot.gd`
  -> shots/bosses_engines.png, bosses_giants.png, bosses_giants_close.png.
## Units, Crowd, Villagers, Guards (thread "Port units, crowds and villagers", Dec 20)

V6.2 section 17 UNITS, batch 30-32 Crowd, section 29 VILLAGERS and batch 7 Guards, ported with V6.2's names in snake_case and its
tuning numbers. Autoloads `Units`, `Villagers`, `Guards`; `Crowd` is a class owned by Units (`Units.crowd`). Files: scripts/units/.
- **`Unit`** (unit.gd): one warrior / automaton / hound / guard, every V6.2 field. It is the foe's `blocker` (Enemies.update calls
  alive / holds / hurt / knock / release). **Tower** got the fields V6.2 keeps on it: `units`, `cap_unit`, `rally`, `lead_mul`,
  `auto_dead`, `no_eng` (tower.gd), and traps towers with st.units (the spider vow) now tick Units too. **Foe** got `cdx`/`cdz`.
- **`Units`** (units.gd): sync_tower / sync_cap / remove_tower (Tower calls them), the squad led by its automaton (`acap_<arms>[@grade]`,
  AUTO_ARMS / FORM_ARMS / autoGrade), assign (free warriors take the unclaimed foe nearest the castle), blocking (Foe.blocker,
  U.block, 2 for the automaton), steering with own pace, free roaming patrols, fan-out round a target, places along big foes'
  hulls, shooters holding at range, strike (single / line / AoE / lunge / execute / dual / bleed / web / pack...), unit_shoot (bolts,
  arrows, orbs, fireballs, rockets, rails, chains, cones, flame), the automaton's own arms, vows unitMeteor / unitSun (calls
  `BlackSun.drop` if present), roamers (ninja sprint, hound / spider pounce, prowl), separate, unstick (lava/water rescue),
  solid_push (towers, rocks, groves, castle wall, vaulting the outer wall: uses `Castle.wall_r / outer_r / sec / sec_idx /
  wall_mat` once Castle exists), no_warp, trap_mesh (caltrops), set_rally, layout_posts, follow_spot (needs `Captain.cmd`).
  Drawing: one KsHordeMesh per type (like Enemies), shaders/ks_vertex_pbr with V6.2's GPU gait (custom
  x = stride, y = phase + walk weight, z = blow) and the batch-28 strike/twist, vow tint in the instance colour.
  Ticking: Tower.update -> Units.update_tower; `Units.update(dt)` = separate + unstick + Crowd + Guards, in Game.step_sim's SIM_SYS
  right after Towers (Game turns Units.auto_tick off); without Game, Units._process runs `step(dt)` (= update + Villagers) while
  Battle.active. `Units.render()` every frame.
- **Fixed Dec 22**: hiryu's magi never breathed fire (`fx.unitFlame`, an angle, was compared with `false`: a script error on every shot). Test data fields by truthiness, never `!= false`.
- **`Crowd`** (crowd.gd): foes as capsules, swept along x, soft contact, mass-weighted pushes applied together and smoothed, shove
  = path progress + corridor-clamped `sep` (the batch-32 vibration fix), car-following (`follow_v`, `herd_v`), the press
  (`press_t`), troops stepping aside, the captain never pinned (Captain.x/z/act/mode; `pilot` if it appears). ~0.3-0.6 ms a step.
- **`Villagers`**: invisible crews (batch 53) auto-assigned to the tower that needs one most; repairs (ENG_REPAIR), the +12% rate /
  +8% range Tower.compute_stats already reads, scouting (Bus "scout"). Reads Castle.level / work("hall") / flag_n("villager").
- **`Guards`**: V6.2 batch 15 set max to 0 (no hiring), kept for saves: `set_count(n)`, ring patrol, pinning. `max_n()` = V6.2 max().
- **Tests**: `godot --headless --path . --script tests/units_test.gd -- --waves=8` (seeded; turrets vs turrets + barracks on map 0:
  through the waves both played, 8.3% of foes reached the wall without barracks vs 0% with them; the stub castle falls in wave 1
  without barracks, at wave 8 with them; crowd overlap 0.046 m vs 0.110 m off; villagers man towers; UNITS PASS, ~100 s).
  Shot: `xvfb-run -a godot --rendering-driver opengl3 --path . --script tests/units_shot.gd -- --out=shots` (units_scrum.png,
  units_close.png; last ones in the project files under port/units/).
- **The captain leads a squad** (chunk 2): Possess.enter on a branch-A tower (not remote) emits Bus `possessCommand`; Units.command
  takes it: the captain stands where the automaton stood (mode idle, take_control), `Captain.cmd = t` and `Possess.captain_unit = u`
  (metadata via KsU.s until those ports declare the vars; read them with KsU.g), his body is hidden and the automaton is drawn where
  he walks (plays a lunge on each new Captain.act). The squad follows him (follow_spot, lead_mul 1.25); Captain.inp.aim (RMB) or an
  overdrive sets `Possess.rally_override` on him. Bus `possessExit` -> end_command (automaton back where he stands). Possess.update
  skips its turret camera for a commanded barracks. Bus `squadCommand`(t, on). Test: `tests/units_cmd_test.gd` (UNITS CMD PASS).
- **V6.2 parity notes**: assign re-picks every 0.15 s and only warriors already holding a foe keep it, so targets churn as foes
  overtake each other (V6.2 does the same). Troops spawned inside their barracks' solid circle walk out under no_warp's clamp.

## Game loop, integration, builds (thread "Tie the game together and build for Windows")

Autoload `Game` (`scripts/game/game.gd`, V6.2 section 30 GAME) + `KsBot` (`scripts/game/bot.gd`). `scenes/main.tscn` (main.gd) is only
the 3D root + the shared Camera3D; it calls `Game.boot(root, cam)`, which hands the camera to `Cam.attach`, takes over the sim, and
goes to the title. No placeholder scene is left.
- **Loop**: `to_title(to_campaign)` starts an attract battle (random realm you've reached, random evolved/vowed towers on every plot,
  camera orbiting, restarts every 150 s or at its end) under UI.title / UI.campaign. `start_battle(i, run)` (= V6.2 startBattle;
  UI's Campaign/Continue/Restart/Next call it) resets Loot, runs Battle.start (resume from SAVE.run when given), builds the HUD,
  puts the captain on foot outside the gate facing the first wave (`sector_point`, Castle.outer_r()+2.5) and gives him control,
  starts the realm's music and ambience. Bus victory/defeat -> after 1.6 s / 1.4 s: control released, UI.victory / UI.defeat.
  `resume_control()` after Keep going (endless). Watchdog: an external view nobody drives falls back to the map view.
- **Fixed step** (V6.2 batch 43): Game owns the sim. `Battle.manual`, `Towers.auto_tick`, `Combat.auto_tick` are switched off and
  `step_sim(dt)` runs Battle.step (Battle + Waves.siege + Enemies), then Towers, Combat, Castle, Loot, Villagers, Meta `.update(dt)`
  if present, then the Bot, on Godot's physics tick at `Perf.sim_hz(speed)`. Speed x1/x2/x3 (`Game.speed`, Hud's button, F) =
  Engine.time_scale with physics ticks = speed x sim_hz, so a step is always the same game time (1/60 s; 0.04 s at x2/x3).
  Music/Sfx are on the real clock, so speed never touches the music. `hit_stop(t)`, `slow_mo(t, k)` scale the step like V6.2.
  Interp (V6.2 batch 43) is ported: `KsInterp` (scripts/game/interp.gd, `Game.interp`), see the QA section.
- **Towers (V6.2 Battle bits nobody owned)**: `raise_tower(pl, branch)` (spends a build right via Battle.use_right, Meta start
  xp/kills, Bus towerBuilt), `upgrade(t, id)` (Bus towerUpgraded), `repair(t)` (= buyRepair), `enhance(t)`, `cycle_target(t)`.
  Cards: `offer_build(pl)` and `offer_upgrade(t)` (UI.tw's cards; a UI.choice fallback without it).
- **Input routing** (Game._unhandled_input, actions g_* added at run time): anywhere in battle Enter/N call the wave, J auto-skip,
  U = UI.tw's TowerMenu. On foot: Tab/C back to the map view, 1-0 leap to that plot's tower if in reach,
  G enhance the faced tower, F on an empty plot = build cards (Captain calls `Game.foot_interact()` when no tower is in reach).
  Map view: Space pause, F speed, Tab/C back on foot (out of a tower too), Q leap into the selected tower, T/G/R on it, 1-0 select
  a plot (double tap = leap in), left click picks a plot/tower via Cam.ground_at (an empty plot opens the build cards).
  Possessed / keep: their own keys. Esc = UI's pause.
- **Sims**: `Game.simulate({map, plan, seed, waves, max_time, wall, free, possess, force})` = V6.2 simulate(): attract battle, Bot
  plays, fixed 1/30 s steps, returns state/wave/kills/leaks/peak foes/ms per step. Bot skips barracks while `Units` is missing.
- **Tests**: `tests/game_test.gd` (the real main scene through title -> battle -> build -> evolve -> speed -> wave -> autosave ->
  victory screen -> title -> Continue; GAME PASS). `tests/sim_test.gd -- [--map=0] [--plan=random] [--waves=N] [--possess]`
  (SIM PASS). Dec 20, map 0, stub castle, no captain: defeat at wave 10/50, 268 kills, 0.61 ms a step (worst 5.6 ms).
  `-- --realm=N` on the command line (editor or exported game) jumps straight into realm N.
- **Builds**: `export_presets.cfg`: "Windows Desktop" (x86_64, separate .pck, console wrapper, no rcedit so no custom icon yet)
  and "Linux (check build)" (to run the exported game in the cloud). Includes *.json / *.bin (world grids) explicitly; excludes
  tests/, tools/, shots/. Cloud: export templates 4.8.stable into ~/.local/share/godot/export_templates/4.8.stable, then
  `godot --headless --path . --export-release "Windows Desktop" build/windows/ClockworkSiege.exe` (~10 s; exe 105 MB + pck 219 MB;
  build/ is git-ignored). Dec 20 build: project files port/build/ClockworkSiege-Windows.zip; the same pck on Linux under xvfb boots
  to the title (attract battle) and into realm 1 with no script errors (shots port/build/build_title.png, build_battle.png).
- **Hooks waiting in other systems** (TODO for their threads; Game calls them only if present):
  - Towers: in sims, towers on 30 m plots don't shoot foes battering the wall at ~10 m (Combat.find returns them through
    CASTLE_COVER, then aim_track's pitch limits drop them). Real castle guns + the captain cover this in play; check V6.2 parity.
    Checked Dec 21: acquire / Enemies.find(aim) / can_aim / aim_sol / aim_track match V6.2 line for line (V6.2 has the same
    pitch limits), and full-realm sims now match V6.2's wave pace, so this is V6.2 behaviour, not a port gap.
  - Castle: real castle wired (Game steps `Castle.update`, reads `outer_r()` / `wall_r()`; Bus castleUp -> `Captain.on_castle_up`).
    Sims and the title borrow V6.2's stand-in: `Battle.sim_castle` (Game.simulate: o.castle / o.stage / `expected_castle(map, false)`),
    else `expected_castle(map, true)` or the player's own when bigger. A `Castle.sim_p` that a caller already set is kept (tests).
  - UI: icon `c_spring.svg` missing (campaign). O calls `UI.openCastle` once it exists; until then O toggles the castle panel
    (`Hud.select("castle")`). I calls `UI.openWeapons` once it exists. Tower cards / panel / TowerMenu are UI.tw's.
  - Captain (chunk 4): strategic right-click = V6.2 orders (tower -> `request_tower`, loot -> `fetch`, near the castle -> `go_home`,
    else `move_to` + a ring); H = `go_home`; Q / double-click / double-tap digit / on-foot digit = `request_tower(t, {player})`.
    Castle entry (E) and the keep (R) are the Captain's own keys.
  - Minimap: `Game.threat.hunt` holds the last HUNT_AT foes of a wave (`{e, d, big}`); V6.2 batch 39 rings them gold on the
    minimap (and pips on its rim when off the map). Not drawn yet (scripts/hud/minimap.gd is UI's).
  - Sims: one run of eight lost the castle in wave 2 with no leaks (couldn't reproduce); watch for it.
  - captain_test's twin-axes check failed once in three runs (flaky, unrelated to Game).
  - UI/FoeIntro: while `Hud.intro.hold`, Game skips its sim step (V6.2); the captain still runs his own frame (V6.2 gave him dt 0).
- **Chunk 2 (Dec 20)**: `KsDevMode` (`scripts/game/dev_mode.gd`, `Game.dev`, V6.2 batch 49): "Developer's World" on the title
  (one line added to UI.title) -> a sandbox battle on any realm; the save is deep-copied on entry, Save.dev_on blocks writes, the
  copy goes back on exit. Battle.dev (no waves on their own), endless gold, unbreakable castle/captain, 9 build rights. Panel on
  ` (or the DEV chip): Towers (any form / vow on the nearest plot, +10 reinforce, +1 star, remove, clear, fill every plot, drive
  it), Foes (x1/5/20, normal / brute, every foe and great engine 22 m in front of you, freeze, kill all, send a wave),
  Captain (looks 1-10, can't fall, next arms line), Castle (stage buttons call `Castle.stage()` / `Castle.set_stage(n)` once the
  Castle port has them), World (switch realm in place, pause / 1-3x, rules, wave +/-5). Buttons go through `dev.act(k, args)`.
  `KsCine` (`scripts/game/cine.gd`, `Game.cine`, V6.2 Cine + BreachCine): letterbox bars (HUD hidden), and the castle's fall:
  Battle.defeat (no `final`) now sets state "breach" and calls `Game.cine.start` unless attract / Bot; 5.6 s of slow motion,
  the camera glides to the breach (angle from the last Bus castleHit, `Castle.wall_r()` / `wall_h` if present) and pushes in,
  the nearest 28 foes run in through the gap, then `Battle.defeat({final, why})` and the defeat screen at once. Out of hearts:
  2.4 s slow-mo + bars. Music.defeat() now ignores a second call. O / I call UI.openCastle / openWeapons when those exist.
  Tests: `tests/dev_test.gd` (DEV PASS), game_test now covers the breach. Shots: `tests/game_shots.gd -- --out=shots/game`.
- **Opening story (Dec 22, replaces Chunk 3's slideshow)**: `KsStory` (`scripts/game/story.gd`, `Game.story`) plays once at realm 1's first
  battle, on the battlefield itself, ~93 s: you wind Mochi, the clockwork lamb your little sister Suzu loves; forty-one lanterns light in the
  valley; the Iron Shogun steals the Heart, the key turns backwards and Mochi walks off red-eyed; the valley falls to nine lanterns; "She asks
  when he is coming home." / "This morning, he did."; you raise your lantern, the others light theirs, title, control.
  * One verb, HOLD (left mouse / E / Space / pad A): winds him, does nothing once the key has turned, lights the last lantern. Every hold
    goes on by itself after 2.4 s. **Skip**: hold Esc / pad B, or hold the click on "Skip". Settings > "Replay the opening".
  * `SHOTS` = the nine shots and their lengths; `_in_<id>()` sets one up, `_s_<id>(t, dt)` poses and films it, stepped by `update(real_dt)`
    while Game holds its sim. `SAVE.story.intro` = `KsStory.VER` (2) once seen; an old save's 1 (V6.2's slideshow) plays it again.
  * `scripts/game/story_set.gd` (`KsStorySet`) = the stage: `MOODS` (hours of light: sky, sun, ambient SH, fog, saturation, ink range), lanterns,
    puppets and their faces, houses, the lord's castle (stage_30). `restore()` puts the realm's own light back (game_test checks it).
  * Models `assets/models/story` (7, 6 MB) by `tools/models/build_story.js`; sounds and score `assets/sfx/story` by `tools/audio/story_sound.py`
    (numpy only). The score comes in five cues because the holds vary in length; the game's theme, one note per click of the key.
  * Loading: nothing before it starts. Its models are read by the loader's threads during the first black second and a half.
  * Looking at it: `tests/story_shot.gd` (stills, numbered frames, or a film with sound).
  * Your hut's fence opens toward +Z while the story needs a gate (`_gate()`: the walls' own holes material; `Walls.push()` shuts it again),
    the ground's puddles are dry (`KsStorySet._puddles`), and `_fill()` puts one warm light on whoever a picture is about.
  * Stray white discs in blurred pictures: a sliver of the castle at a silhouette read absurd colours from outside its triangle;
    ks_castle_holes now clamps what it reads.
  * The valley's farmhouses are the story's own (`assets/models/story/house`, `tools/models/story/house.js`); their paper windows
    (`KsStorySet.WINDOWS`) go dark with their lanterns. `_air()` lays one bed of place sound at a time: dawn, crickets, hush.
  * Faces: `face()`, `hope(P, k)` (hope falling into tears), `cry(P, k)` (open mouth), `tear(P, k)`. The burst door is `_door_bits()`.
  * Ending, in seconds after your lantern is lit: `CUT_O` Suzu steps out past you, `CUT_A` she rings and his eyes turn gold (the last piece of
    the score starts), `CUT_F` her face, `CUT_M` the red takes him back, `CUT_D` her face again, `CUT_B` the title on the highest note. Move one
    and the score's start follows `CUT_B`. `STAND` places the eight neighbours, `SHE` / `HE` where Suzu and Mochi stand.
  * `WARM`: one picture of every kind is drawn under the opening black, silent (`_hush`), so nothing compiles or loads mid-story; add a line for
    any new shot. With every shader built from scratch (cloud, software renderer) the worst frame fell from 7.6 to 1.2 s in the valley,
    7.1 to 1.5 s in the fall and 5.5 to 2.4 s in "home" (a plain frame there takes about 1 s). Not yet measured on the RTX 3060 Ti.
  * Pictures are read back one frame late now that rendering has its own thread: `story_shot.gd` waits for two `frame_post_draw`.
  * Critics (fresh eyes each time, film with sound timing), ending 6.5, 6.5, 7.5, 7.5, 7; last round: pull 8, clarity 8, visuals 7.5, framing 7,
    characters 7, sound 8. Fixed after it, not scored: bleached faces, her sad face, quiet before the first lantern. Left: a stiff line-up in
    the last stand, someone's own loss shown up close in the fall.
  * Found on the way, fixed for the whole game: stray black dots on roof edges (vertex colours read below zero at antialiased edges, and a
    normalize of nothing in ks_castle_holes); never raise an interpolated colour to a power without `max(c, 0)`.
- **Chunk 4 (Dec 21)**: `KsThreat` (`scripts/game/threat.gd`, `Game.threat`, V6.2 Threat): 28 sectors round the screen's edge
  glow red (embers drifting in) toward off-screen hordes, faster when they batter the wall; bosses / warlords / brutes glow gold
  off screen and get a gold pip on screen past 14 m. Settings "threat" = false turns it off; redrawn at 30 Hz. Battle fixes found
  by comparing sims with V6.2's own `simulate()` on realm 1 (V6.2: waves 19-29+; the port fell at 5-25, now 7 of 8 runs win):
  build rights open plots like V6.2 (`Battle.sync_plots`: a real battle starts with every plot shut, any right opens every empty
  plot), warlords / great engines open the next ring for bots and the title (`Battle.raise_plot_tier`), sims get the realm's
  castle (above), `KsU.fx` line fallback takes bolt colour/width in either order (a units bolt was throwing mid Towers.update).
  Windows exe icon: `icon.svg` (castle before a gear on a red sun) -> `icon.ico` (16-256), embedded by Godot's own PE editing
  (`application/modify_resources=true`, no rcedit needed), version 0.4.0.0. Zip: project files port/build/.
- **Next chunks**: Game.sysErr/recover guards, the minimap hunt rings if UI
  doesn't, a GPU look at realm 4's very dark ground (xvfb shot), a Windows build per finished wave.

## FX, fracture, render look (thread "Port effects, fracture and render look", Dec 20-21)
V6.2 section 11 FX (game.js 12985-14509), batch 47 BREAKING APART (Frac), MAT's lighting (6698-7400) and 04 RENDER's composite.
Autoloads `FX`, `Ground`, `Frac` (scripts/fx/). Everything runs on the GPU in closed form: the CPU writes one row per particle /
mark / death when it is born and nothing per frame (Chromebook first).
- **API = V6.2's names in snake_case**, V6.2 arg order (`FX.sparks / glow / smoke / fire / ring / explosion / beam / bolt / streak /
  muzzle / hit_spark / dir_sparks / impact / ram_death / text / light / after / spend / with_pri ...`, `Ground.mark / burn / blast /
  zap / miss / ray / beam / kick / dirt / splash / ripple`, `Frac.add / fall / lie / ready_now / want`). Callers use `KsU.fx(&"name",
  args)` or Bus "fx"(kind, {x,y,z,r,lv}) (ring, slam, spike, beam, sparks). V6.2 `Ground.pow` is `Ground.pow_of` (builtin name).
  `bolt` / `streak` take (width, col) or (col, width) (Combat vs Bosses order). Combat's tracer now calls `FX.tracer`.
- **Pools** (scripts/fx/fx_pool.gd etc.): one MultiMesh each; data packed in the 12 transform floats (fp32 in every renderer),
  decoded by shaders/fx/fx_rows.gdshaderinc. Billboards (add/star/burst/spark/alpha/petal/flat/flame/imm/ink), ribbons (beams, bolts,
  lightning, tracers), debris (chunks, gears, keys, plates from assets/fx/geo.json), 8 pooled OmniLights (Perf "lights"),
  Label3D float text. Textures + debris geometry + consts exported by `tools/extract/export_fx.js` (assets/fx, data/fx_consts.json).
- **Ground**: decals on the heightfield (global shader uniform `ks_height`), the burn map (global `ks_scorch`, 448^2, heals over
  time; ks_ground chars/embers, ks_meadow shrivels), water ripples.
- **Frac**: each kind's own model cut into pieces at runtime (FracGen = V6.2 fracGen on a WorkerThreadPool task; Bus "waveStart"
  queues the wave's kinds; ~40-80 ms a kind), one MultiMesh per kind with shaders/fx/ks_frac.gdshader, one 8-texel row per death
  in a float texture. Bursts, clean cuts (Captain blow.cut), giants' falls (topple/flat/tuck/curl/splay/slump/over/side) with
  fall_fx. Enemies.die: a split giant falls first, spills after (`Frac.owed`; Battle waits for it, 6 s cap). Not done: Frac.boss.
- **Render look** (scripts/fx/look.gd, `FX.look`): World._build_env calls `KsLook.env(e, region)`: LINEAR tonemap at exposure 1/12
  + a 33^3 colour-correction LUT that holds V6.2's whole composite (exposure, ACES Narkowicz, sat, vibrance, split tone, contrast,
  tint, lift); bloom off (Noah, batch 47). Ink outlines (shaders/fx/ink.gdshader, depth 2nd difference, medium+ tiers, setting
  `outlines`), screen overlays (shaders/fx/screen.gdshader: vignette, grain; `FX.look.possess / over / hurt / flash / fade / desat`
  like V6.2's R.uni; `flash` and `hurt` are raised by an event and fade by themselves in KsLook._process, in real time, also on
  pause: until Dec 23 nothing lowered them, so one overdrive washed the picture out for good; `tests/flash_test.gd`). Lights: V6.2 used three r149 LEGACY units, so sun energy = sunI and ambient = hemi + env exactly (the old
  sunI*0.55 / hemiI*0.9 fudge is gone); the sky's cubemap pass is V6.2's studio env (R.buildEnv) for reflections + sky light.
  Every lit V6.2 shader has `light()` from shaders/ks_cel.gdshaderinc (cel ramp, cool fill, rolled-off GGX, warm rim); the captain
  uses `hero` (CapRig sets a hero material: softer ramp, warm terminator band, stronger rim, heroGrade).
- **Compatibility renderer**: its 8-bit buffer can't carry the /12 LUT range, so there the LUT spans 0..1 (KsLook.range_()).
  Look checks belong in Forward+: in the cloud `sudo apt-get install -y mesa-vulkan-drivers` then
  `xvfb-run -a godot --rendering-driver vulkan ...` renders Forward+ on llvmpipe (~30 s a shot).
- **Tests / shots**: `tests/fx_shot.gd`, `tests/frac_shot.gd` (shots/fx), `tests/look_shot.gd -- --out=... --map=N --cam=cx,cy,cz,lx,ly,lz`
  vs `node tools/extract/shot_v62.js out.png N cx,cy,cz,lx,ly,lz` (V6.2 at the same camera, quality high). Results in project
  files port/fx/.

- Gotcha: never read Mesh.surface_get_arrays (or anything that touches the RenderingServer) on a WorkerThreadPool task while the
  main thread waits on it: it deadlocks. Frac reads boss/foe meshes on the main thread and only cuts on workers.
- tests/look_shot.gd takes `--nograss` (hides the meadow) for look comparisons. castle_test's stub-vs-real castle check is random
  (rerun before blaming).

## How foes go down (thread "Make enemy deaths look natural", Jan 1, 2027)

Noah: "I dont like the animation where things crunch in half ... They should just fall to the ground (their legs give out underneath them), and do the
breakapart animation ... no falling over 90* unless you are tall and not wide ... make sure that they cant fall through the ground of the map."
- V6.2's falls (STY: topple, tuck, curl, splay, slump ...; small foes' "last moments") squashed the lower third of the body, folded snakes double and
  tipped spiders on their side. All gone; their numbers in data/fx_consts.json (STY, pool, styleOf, styleT, curl, vars, varW, flat, giant) are unused.
- **Now** `Frac.plan(e, dx, dz)` settles each death once: 1 "sink" (legs slide out from their own hips, the body drops on its belly; small side wheels
  break off their axles and lie flat), 2 "over" (knees buckle or it kneels, then it tips like a tree, pushed by the blow, exactly as far as the ground
  under it; never over a bridge's rail or a cliff: `_holds` tries the other ways, else it sinks), 3 flyers lose their lift. Then the old break-apart where it lies. A blast still bursts about a third of its small victims at once; the
  captain's blades still cut small foes through.
- Who may fall over is a list, OVER in `scripts/render/frac_fall.gd`: uma, tinder, stalker, kirin, marauder, golem, ushi (the bell), and the bosses
  kagebo, kagutsu, karasu, mukuro, raijin, mannendokei, tekkosen, wanyudo (on its side). Everyone else sinks. That script measures each kind
  (hips, belly, edges) from its baked pieces into `data/frac_fall.json`: **run it after frac_bake.gd** or for a new kind.
- The pose is `frPose` in shaders/fx/ks_frac.gdshader (10 texels a death now): the body is solid; any limb whose end would go into the ground turns up
  at its own joint. Every corner of a body still whole is kept above World.H (`ks_height`; water and bridge decks as a height from the CPU), and pieces
  land on the ground where they are, not on a guessed slope.
- Look: `tests/death_film.gd -- --ids=ne,golem,nio [--spot=steep|bridge|water] [--way=0|1|2]`, a row per kind, a column per moment.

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

## QA: balance, campaign, smoothness, perf (thread "Test balance and smoothness across all realms", brief 16, Dec 21)

- **Balance vs V6.2 itself.** `tools/extract/sim_v62.js --maps=0,...,11 --seeds=1,...` runs V6.2's own `simulate()` (its Bot) in
  headless Chromium (~5-40 s a realm); `tests/sim_test.gd -- --map=N --seed=S --max_time=1800` is the same in Godot (2-10 min a
  realm). Same plan ("random"), same 1800 s of game time, attract castle `expected_castle(map)`. Neither side is seed-exact.
  V6.2, 6 seeds x 12 realms: waves 26-31 at 1800 s, castles mostly 85-100%; 6 of 72 runs lost early (waves 6-12, realms
  1, 2, 3, 5, 6). Godot before this pass: 6 of 20 runs lost (realms 4, 5, 7, 8, 10 at waves 6-12, to the "dread" brutes) and
  realms 7-12 reached only waves 17-23. Cause: **plated foes took no damage from tower shots** until their plates broke some
  other way (Combat passes `shred: 0` when a shot has none; Enemies multiplied the plate damage by it; V6.2 skipped a 0). After
  the fix, 2 seeds x 12 realms: 2 of 24 lost early (realm 4 wave 6, realm 2 wave 12), the same rate as V6.2. Waves reached
  (Godot seeds 1/2 vs V6.2 median of 6): 1: 29/29 vs 29, 2: 30/12 vs 27, 3: 27/28 vs 27.5, 4: 6/26 vs 27, 5: 26/27 vs 26.5,
  6: 27/27 vs 26, 7: 28/28 vs 29, 8: 27/26 vs 29, 9: 26/26 vs 27.5, 10: 25/25 vs 27, 11: 27/25 vs 27.5, 12: 24/29 vs 27.5.
  Realms 8-12 then trailed V6.2 by ~1.5 waves with full castles: **FIXED (Dec 21, thread "Close late-realm wave gap")**. The
  castle's sniper nests (Castle.update, batch 18; they exist once the castle has a third gun row, i.e. late realms) fired
  bullets without V6.2's `range: outerR + CASTLE_REACH*4 + 12`, so Combat gave them the default 30 m life (~50 m of flight)
  and they expired before reaching foes they aim at up to ~4x the castle reach away. In realm 8 wave 1 the castle (which does
  nearly all the damage before towers evolve) dealt 56% of V6.2's damage/s; now within a few %, and over a whole realm-11 run
  castle blast/pierce damage is 362k/154k vs V6.2 361k/158k. After the fix (Godot seeds vs V6.2 median and range of 10 runs):
  realm 8: 27/28 vs 28.5 (27-30), 9: 27/27 vs 27.5 (25-28), 10: 26/28 vs 27.5 (26-31), 11: 26/26/30/28 vs 28 (26-30),
  12: 28/28 vs 27.5 (26-30); wave start times track V6.2's within its seed spread. Raw: /mnt/project-files/port/qa/
  (godot_sims_sniper_fix.txt, v62_sims_realms8-12_wavelogs.jsonl = V6.2 per-wave start times, seeds 1-4).
  Method that found it: wrap Enemies.damage (by source + dtype) and Combat.fire (by source + kind: shots and their dmg) on
  both sides over the same seed's first wave. Same shot counts with 0 damage dealt = shots that never land (range/life,
  targeting), different counts = rate/targeting. The castle profile (expected_castle) and Waves.make matched exactly.
  Method notes: the wave-6 losses are the first DREAD wave (V6.2 Dread, `Waves.dread`): 5-6 brutes whose strength is 45 s of an
  average tower's fire; compare `Waves.dread.hp_of` / tower god_dps / damage dealt by source before blaming the waves.
- **Campaign + save/resume.** `tests/campaign_test.gd -- [--realms=1-12] [--resume=5,15,30] [--endless=4] [--ngp] [--hold=0]`:
  real (non-attract) battles through the main scene with the Bot, Continue from SAVE.run at the given waves (wave, castle HP,
  gold and every tower's plot/form/vow/stars must come back), victory unlocks the next realm, then endless and NG+. Realm 1: won
  at wave 50 with three exact restores (waves 5, 15, 30), endless ran on (CAMPAIGN PASS, ~21 min wall). `--hold` (default)
  keeps the castle above half: the Bot plays no captain, and in real battles foes that reach the wall are left to the castle
  and the troops. Not run for all 12 realms here (~20 min a realm); run it on a long-lived machine.
  Battle fix: `sword_start` is off when the Bot plays (V6.2 `!Bot.on`).
- **Smoothness (V6.2 Interp).** Game's sim runs on the physics tick at Perf.sim_hz (60/40/30). `KsInterp` (scripts/game/interp.gd)
  = V6.2 Interp: `capture()` at the start of every step (foes x/y/z/yaw/dist, troops, shots), `apply(alpha)` before anything
  draws (a Game child node at process_priority -100000, alpha = Engine.get_physics_interpolation_fraction()), `restore()` after
  every _process (priority +100000); anything moved in between keeps its own value. Shots are redrawn in the frame
  (Combat.render). Off inside `simulate()`. `tests/interp_test.gd`: 144 fps, 30 Hz sim, title battle: foes stood still in 79%
  of frames without it, 1% with it (INTERP PASS). `Game.interp_on` turns it off. Godot's own physics interpolation isn't used
  (nothing is moved as a Node in _physics_process; everything is MultiMesh buffers written by script).
- **Perf tiers.** `tests/perf_tiers_test.gd -- [--n=400] [--w] [--h] [--secs]`: the real battle with a 400-foe horde on each tier
  and Auto. Headless (no drawing) in this 4-vCPU cloud box: 34-40 fps on every tier; the sim, not drawing, is the cost:
  **Enemies.update takes ~38 us a foe (15 ms a step at 400 foes)**; Units 3.5 ms, Combat 1.7 ms; everything else < 0.3 ms.
  No single hot spot (path.at 2.4 us, Castle.stop_off 2.6 us; the rest is GDScript per-line cost). Lite's 30 Hz sim halves
  it. Compatibility renderer on llvmpipe (software GL, the only "low-end GPU" here) at 854x480: ~1 fps on every tier with most
  of the frame inside _process (also ~0.3 s with no foes): software GL stalls, not a usable Chromebook figure. Auto detects
  class 0 and settles on Lite. Next: profile Enemies.update (move the foe step to C#/GDExtension, or split it over
  WorkerThreadPool by lane), and measure on a real low-end GPU (Noah's PC with Perf forced to Lite, or a Chromebook).
  Update Dec 21: see "Surge performance" (Enemies 30 -> 19.5 us a foe; threads tried and rejected; horde governor now acts).
- **Other bugs fixed**: Hud's ready ring drew on the new HUD from the old one's draw signal after a rebuild (Continue) ->
  "Drawing is only allowed inside _draw()" errors; Black Sun's spark used a short FX.spk.add argument list (error every few steps,
  cut the rest of BlackSun.update short).

## Surge performance (thread "Remove lag during huge enemy surges", Dec 21)

- `tests/surge_profile.gd -- [--n=400] [--steps=240] [--realm=1] [--hz=60]`: the real battle with an N-foe horde; holds Game's step and
  runs the same step itself, timing every SIM_SYS system and every node's `_process` (ms a step / a frame, largest first).
  `tests/sim_test.gd -- --prof` adds per-system ms a step + worst step (Game.prof_on / prof / prof_worst, timed in `_guard`).
- Cloud vCPU, 400 foes, 60 Hz: sim step 16.7 -> 12.3 ms (Enemies.update 12.2 -> 7.8 ms, 30 -> 19.5 us a foe); frame-side 4.5 -> 4.3 ms.
- **Horde governor fixed (V6.2 parity)**: Game only re-read `Perf.sim_hz` on a speed change, so the batch 51 governor (45/40/30 Hz
  floors at horde loads 110/180/260) and mid-battle tier changes never reached the physics tick. Game._process now re-applies it
  when it differs (V6.2 reads Perf.simH every frame). In a real 400-foe surge the sim now runs 30 Hz: half the sim CPU.
  (Perf's governor is still off under --headless, so sims and tests are unaffected.)
- **Enemies.update in three passes** (same per-foe logic): 1 serial statuses/DoT/bosses/speed/blockers/sounds/wall, 2 pure maths
  (lane, road position, heading, pose, attack moves, long-body ground lift) against a captain/kite-target snapshot `_ctx` taken once
  a step, 3 serial fling/siege_tick/grid. The grid is now rebuilt in pass 3, so pass 1's mechanic/charm queries see last step's
  full grid (before: a half-built one). Per-def values cached on the Foe (`_cache_def`: `_tr _rad _center _crad _spd _shell _fam
  _regen _mech _burst _hopper _charger _atk_style _under _under_len`; refreshed when `e.def` changes). The ground lift re-reads its
  slice heights only after 0.2 m / 0.04 rad of movement (`_lg`). `prof_us` = usec per pass.
- **Threads don't pay in GDScript**: pass 2 on WorkerThreadPool (4 threads) ran ~2x SLOWER; a micro-test showed any property access
  on shared or even distinct objects from several threads is ~4x slower than serial (atomic refcount contention). Pure locals scale.
- Cached node lookups: `FoeMath.sys`, `KsU.node`, `Nb.node` keep the node (dropped when freed / out of tree); `FoeMath.world()`
  (never looks nodes up off the main thread). Castle.stop_off computes the facing section once. KsInterp keeps flat packed arrays
  instead of a Dictionary of per-object arrays. Enemies.render looks the kind up once per run of one kind; Crowd.body reads the cache.
- Late realms (sim_test --prof, realm 9): Towers 2.6 + Combat 2.6 ms a step avg, steps of 66-70 ms. Cause: FX.explosion's
  smoke de-pile list `_smk` is pruned by FX.now, which never advances inside simulate() (FX.update isn't a SIM_SYS), so it grew
  forever (~1 ms an explosion by mid-game). Capped at 48: Combat 2.6 -> 0.33, Towers 2.6 -> 1.2 ms a step. Mostly a sim-only cost
  (in play FX.now advances), so late-realm sims were over-reporting lag. One unexplained 59 ms "battle" step at wave 10 (1 foe on
  the field) did not reproduce in a second run; new foe kinds cost only 1-3 ms on first spawn.
- Balance: realm 1 sims to wave 12, 6 seeds each: 2 early losses (first dread wave, waves 5-6) with these changes vs 1 without;
  same failure mode both ways, within the known variance (HANDOFF QA: Godot and V6.2 both lose some seeds there).

### Native extension (C++ GDExtension `ksnative`, Dec 21)

- Noah's choice: the hottest surge loops in C++. `native/src/`: **KsCrowd.step_foes** (Crowd's foe half: bodies, sort, pair push,
  follow, shove; troops and the captain stay in GDScript) and **KsFoeStep.pass1 / pass2** (Enemies.update passes 1 and 2, line by line;
  pass 1 calls back into GDScript for damage, FX, sounds, bosses, blockers, castle.batter; pass 2 has its own World height grid and
  Path.at), plus **KsFoeStep.render** (Enemies.render's per-foe loop into the KsHordeMesh slots; begin/flush stay in GDScript;
  `Enemies.native_draw`). Castle.stop_off runs natively from `Castle.stop_snap()` (re-read after every batter). Loaded via `ksnative.gdextension`,
  binaries in `bin/` (Linux .so + Windows .dll, debug + release; Godot exports the right one by itself).
- **GDScript stays the reference**: `Crowd.native_on`, `Enemies.native_on` / `native_p1`; (since Dec 23 the extension
  itself is required, see the end of this section). Any change to `Enemies._pass1/_pass2`, `Crowd._foes/body`,
  `Castle.stop_off` or Foe fields they use MUST be mirrored in native/src and rebuilt, then checked with
  `godot --headless --path . --script tests/native_test.gd` (same state + same RNG seed through both, every written field compared;
  PASS = max diff <= 1e-4). Same RNG call order, so sims/balance are unchanged.
  The test rewinds every state pass 1 touches between the two runs (foe fields, castle sections, wall segments, gate, the siege
  director's batter bucket/stand/relief); a rare wall_t mismatch on Noah's PC was the bucket not being rewound (test-only).
  It also turns `KsU.spread` off for pass 1: postponed sparks/splits made the second run roll fewer dice (wall_t, voice_t mismatch).
- Gains (cloud vCPU, 400 foes): crowd 5.5 -> 1.8 ms, pass 2 7.4-9.5 -> 2.3-2.6 ms, pass 1 6.1-6.9 -> 4.1-4.6 ms a step (pass 1 is
  bound by Object get/set on GDScript fields, ~60 ns each, and callbacks); Enemies.render 1.8 -> 1.1 ms a frame. Not worth it
  (same get/set bound): Interp capture/apply/restore. Frame costs that grow with the horde and belong to the effects thread: Sfx,
  Music, Hud, Threat (~0.4-0.7 ms each at 400 foes); Combat.update ~2.2 ms a step (shots moved to C++ Dec 22, see below).
- Pass 1 speed-ups (Dec 21, later): a native per-foe cache (`FoeC`, keyed by instance id, refreshed when `e.def` changes) of
  everything fixed at spawn or by `_cache_def` (traits, rad, speed, size, fam, kite/boss/brute/train, gait surge/hz/acc), and field
  reads through `Variant::get_named` on the current foe (~28 vs ~39 ns). If a port ever changes a foe's size, scale, gait, boss,
  kite, brute or train after spawn, drop it from FoeC. Surge (cloud): pass 1 2.65 -> 1.67 ms, pass 2 2.5 -> 2.1, sim step 8.6 -> 7.3.
- **Frame pacing (Dec 21)**: in play Game cuts each sim step in two (`Game.split_on`): Battle/Waves/Enemies + Towers on the physics
  tick (`_step_a`), the rest of SIM_SYS at the start of the next frame (`SimHalfB` hook, before InterpApply). Same order and dt, so
  the same battle; at the governor's 30 Hz on a 60 Hz screen each frame carries half a step. `step_sim` (sims, tests) still runs
  both halves at once. Catch-up: `max_physics_steps_per_frame = ceil(hz / 20) + 1` (3 at 30 Hz, 4 at 60), not 8: real time is
  kept down to 20 fps, below that the battle slows for a moment instead of a hitch feeding the next. `tests/surge_frames.gd`
  measures real-loop frames (CPU per frame, frames over 16.7 ms) with `--split=0/1`.
- Combat.step: the big-foe loop rejects bigs farther than reach + `big_r` before hull() (1,569 hull calls a frame): 4.4 -> 2.2 ms.
- **Foe grid + queries in C++** (`Enemies.native_grid`, `_gnat`): pass 3 hands its foes to `KsFoeStep.grid_build` (same cells, same
  insert order), and `Enemies.in_radius` / `find` run natively (`nearest_n` stays GDScript). native_test compares 2,400 random
  queries of each with every option: identical. ~58 -> ~16 us a query; surge Towers 2.0 -> 1.4, Combat 4.1 -> 2.6 ms.
  With the native grid, pass 3 sends only flung or sieging foes (`Foe._siege`, set in `_cache_def`) through GDScript.
- **Shots in C++ (Dec 22, Noah: "Do the move into C++")**: `KsShots` (native/src/ks_shots.cpp) runs Combat.step for every shot
  and Combat.track_bigs (`Combat.native_on`; GDScript `step()` / `track_bigs()` stay the reference and the fallback, also when
  Enemies has no native grid). The rarer parts call back into Combat GDScript: `_home` (homing onto anything but a plain live foe),
  `_rock_step`, `_trail`, `_tracer`, `wave_step`, `detonate`, `end_blast`, `hit_enemy`, `_big_try` (a big foe already within
  reach + big_r), `in_ground`, `_hull_foe`. Any change to Combat.step, those helpers' call sites, or the Proj fields step reads MUST be
  mirrored in ks_shots.cpp and checked with `tests/shots_test.gd [--map=N]` (tests/shots_rec.gd stubs the callbacks to a call log;
  same shots, same seed both ways; every call and every Proj field must match exactly: 130k shot steps on maps 0, 1, 9 identical).
  World ground heights for both C++ steps are now `native/src/ks_world.h` (bridge decks natively too; only below the water line
  does it ask World.water_at). Surge (cloud, paired old/new runs, 400 foes + 10 towers): Combat.update 2.6 -> 1.8 ms a step.
  What is left in Combat is mostly the hits themselves (damage, kills, blooms: ~0.4 ms), trails/FX and render.
  towers_battle_test's "charge dealt" check is luck (the spirit charge only hurts foes it meets); it fails now and then, before too.
- **Troops in C++ (Dec 22, thread "Remove lag from barracks in surges")**: ten reinforced barracks field ~98 troops, and each cost ~110 us a step in
  GDScript (Towers.update 12-14 ms, Units.update 6-7 ms). `KsTroops` (native/src/ks_troops.cpp): `separate`, `push` (solid_push up to the outer
  wall's ring) and `think` (Units._think: timers, holding foes, intercept, steering, facing for a living warrior or automaton nobody
  leads; roamers, led / royal / rallied squads and the dead stay in GDScript). `KsCrowd.step_troops` = Crowd's troop half,
  `KsFoeStep.firsts` = a squad's targets in one search. Units: `_see_world` once a step, `_squad` once a squad, `_act` = shooting and
  striking (GDScript for all). GDScript stays reference and fallback (`Units.native_on`): mirror any change to `_think`, `steer`, `separate`,
  `solid_push` or Crowd's troop loop in C++, then compare `surge_fx_profile --barracks=9` with and without `--troops=gd` in a parity copy.
- **Coins, effects, shots and hits in C++ (Dec 22, same thread, round two)**: ten barracks of one ranged kind (kikanju, renka, namari...) were still
  110-160 ms a frame on Noah's PC. `KsCoin` / `KsProj` are native objects with the same field names (GDScript reads `p.vx` as before; keep such
  variables untyped with an explicit `: float` on what is read, `:=` can't infer). GDScript stays the reference and the fallback everywhere.
  - `KsCoins` = Loot's coin step and drawing (coins lie on the field all wave, up to 1400: that was what slowed long surges).
  - `KsFx` = FxPool / FxRibbons queues, lights, `muzzle`, `lick`, `trail`, `Ground.mark`'s slot. The pool order is FX.init's order.
  - `KsShots` = Combat.step, `fire`, `draw`, a warrior's whole ranged shot (`shoot` = Units.unit_shoot) and `strike` = `Combat.hit_enemy` +
    `Enemies.damage` + `Tower.credit` for a tower's plain shot on a common foe. The captain, a possessed tower, bosses, brutes, wards, shell-backs and shots that
    bounce, chain, lodge or pin go to the GDScript. **Edit those functions and their C++ copy together.** `Combat.native_hits = false` turns strike off.
  - Gems have no limit on the field (V6.2's rule), and each one at rest glints every frame: with 1100 lying about, drawing them took 2.9-8.7 ms a frame.
    `KsCoins.draw` now does the gems and their glints too (0.3-1.1 ms, same picture). In a real surge the effect budget
    is mostly spent, so most gems don't glint and the gain is smaller (Loot was 0.6-0.9 ms a frame). Long surges: `tests/surge_frames.gd -- --barracks=10 --frames=5400 --win=900`
    reports each stretch on its own; `--hide=units|fx|loot|foes` leaves one thing undrawn, to see what drawing it costs on a real card.
  - Once a frame takes longer than a sim step (33 ms at the horde governor's 30 Hz) some frames run two steps, so p95 jumps.
  - **Outside the sim step (Dec 22)**: `KsFoeStep.render_units` = Units.render's loop, `KsInterpN` = KsInterp's capture / apply / restore. Real loop, ten vowed
    barracks, 380 foes, cloud: everything outside the step 6.3 -> 5.0 ms a frame. Check edits with `tests/units_draw_test.gd` (both ways, every row exact).
    Left there: foes' drawing 0.9, FX 0.7, captain 0.5, sounds 0.5, HUD 0.4, threat markers 0.35; broken pieces under 0.1. Inside the step
    nothing single is worth 1 ms any more: Enemies.update ~4 and Towers.update ~5.5 ms are hundreds of small reads of GDScript fields (only a
    rewrite that keeps foes and warriors in C++ would cut those).
  - **Shots born inside Combat.update are kept (Dec 22, its own commit, changes battles on purpose)**: the port dropped every shot fired while the shots
    were being stepped (V6.2's loop re-reads the list's length). Back: the Bomb Mortar's bomblets (+41% damage at 40 foes, +59% at 150), Iron Rain's
    ricochets (+7%, +57%), Rebirth's kill sparks (+4%, +42%), Crimson Tide's lances (about +4%, within noise).
  - `KsTroops.think` also decides whether a common warrior shoots or strikes (Units._act; bit 4 = `_melee` only).
  - `Combat.projs`, `Combat.pool` and `Loot.coins` are shared with C++: never assign a new array to them, use `assign` / `clear`.
  - Measure: `surge_fx_profile --barracks=10 --line=<form or vow>` puts one kind on every barracks and prints what piles up each 100 steps.
    Cloud, scripts per step + frame: kikanju 33.6 -> 18.8 ms, renka 35.9 -> 23.8; kyuba 12.9 now for scale. Parity now also covers gold, coins, tower XP and resonance.
  - Checked: same battles as before in realms 2, 3, 4, 5, 7, 10, with the release library, without the extension, and with `--troops=gd`.
    Vowed runs rarely (about 1 in 10) differ from themselves, on the old code too: repeat a mismatch on both sides.
  Cloud, 380 foes + 10 barracks, same thread setting, step + frame: plain ~35 -> ~23 ms, vowed ~33 -> ~21 (Towers 12.5 -> 5.3, Units 6 -> 1.6).
  What is left is mostly their hits, kills and effects. Equally near targets now go to the first in the foe list (V6.2's stable sort); the old
  sort picked arbitrarily, so give the old copy that rule before comparing checksums. Vowed battles rarely flip between two
  checksums, on the old code too (cause not found): repeat a mismatch on both sides before blaming a change.
  **Timing headless since the separate render thread**: it adds ~4-6 ms a step there (Combat, FX, Loot); compare with `--render-thread safe`.
- **Clean edges (Dec 22)**: jagged grass / fence edges came from ink.gdshader (the depth picture has no anti-aliasing, so its lines were dotted
  steps drawn over the smoothed picture). It now adds four soft line directions and skips shapes a pixel or two wide. White sparkles on
  shaded silhouettes: ks_cel's highlight divided by a view angle near 0, now floored at 0.12. Dotted shadow edges: `sun.shadow_blur` 0.5
  (Godot's eight filter samples were spread too wide). FXAA / SMAA were tried on top: little gain over this, so neither is on.
  Cloud draw cost: unchanged within run-to-run noise (about 5%); not measured on the RTX 3060 Ti.
- **3D pixel budget (Dec 22)**: V6.2's R.resize caps the 3D view at the tier's `budget` pixels (Lite 0.52 MP ... High 3.7 MP,
  Ultra 8.4 MP); the port had missed it, so a 4K screen drew 3D at full 4K on High (141 ms GPU on Noah's 3060 Ti). Now
  `Perf.res_scale()` = min(1, sqrt(budget / window pixels)) x the dynamic scale (Auto / Lite), at least 35%, applied on every tier
  change and window resize (`Perf.apply_res`), upscaled with FSR 1 below 100%; the HUD stays at full size. 4K High = 67%.
  `tests/surge_frames.gd` in a window also prints whole-frame wall time and the renderer's CPU time.
- **Vulkan + separate render thread (Dec 22, merged after a 45 min check on Noah's PC: 13-14 ms median with 380 foes at 1080p
  and 4K, against 28-29 on D3D12; pictures right, D3D12 fallback works)**. TO GO BACK if Noah sees crashes, hangs or wrong
  pictures: in project.godot delete `driver/threads/thread_model=2` (default = Safe, one thread); for D3D12 set
  `rendering_device/driver.windows="d3d12"`. Windows driver Vulkan (D3D12 as
  fallback, `rendering_device/fallback_to_d3d12`) and `rendering/driver/threads/thread_model=2` (separate render thread, which
  Godot calls experimental). PC surge_frames (400 foes, High 1080p): D3D12 normal 23-26 ms median, D3D12 separate 17, Vulkan
  normal 19-21, Vulkan separate 16.4 (p95 23-24). Godot's D3D12 "mailbox" vsync is plain vsync (sync interval 1). With a separate
  render thread never read renderer timings or RenderingDevice per frame (each read makes it sync): Perf and Preview check
  `RenderingServer.is_on_render_thread()`. Cloud check: tests/thread_cycle.gd, ui_test pass; one "finalize" error at exit (engine).
- **What the slowest 5% of frames are (Dec 22, tests/surge_frames.gd now prints a "median band" vs "slowest 5%" line: sim systems
  that ran in those frames, kills and sim steps a frame).** Cloud, 400 foes: median frames 16 ms = sim 7.9 + rest 8.1 with 1.1
  kills and 0.5 steps; slowest 5% 47 ms = sim 31 (battle 9.6, Combat 7.8, Loot 5.7, Towers 4.6) + rest 15.7 with 8.7 kills and
  1.4 steps. So they are kill bursts (each kill costs foe death FX, loot drops, more drawing; bleed "bloom" chains are most of the
  kill cost: 494 of 622 ms of kill() time in one run) landing in frames that also run a whole step or a catch-up step.
  Fixes that keep battle results the same: spread death FX / loot visuals of a burst over frames; port bloom's neighbour loop.
  Done Dec 22: FX's queue of held-back sparks/smoke (FX._run_late) never emptied in a long surge (1.3 ms a frame, 12 ms worst);
  past BIRTHS it now works only LATE_US (1 ms) a frame and drops what waited LATE_AGE (4) frames. FX.update in a chain surge:
  p95 5.3 -> 2.3 ms, worst 9.8 -> 2.5. Each kill's first burst, sounds and hits are unchanged.
  GOTCHA: the remote-debugger function profiler (tools/perf/functions.sh) makes native calls look ~50x dearer: RenderingServer /
  MultiMesh per-instance sets really cost ~0.1 us each (measured in a window), not 4-8 us. Don't batch them into set_buffer for
  speed (a whole-buffer send was slower). Judge native-call costs with Time.get_ticks_usec around the real loop.
- **"Lambda capture at index 0 was freed" (gdscript_lambda_callable.cpp:242 on the PC):** the card-flip sound timers in
  UI.choice captured the choice panel; picking or "Deal again" within 0.8 s freed it (castle ascension cards come every few
  waves, hence only in long multi-wave runs). The panel is held by a WeakRef now. Lambdas that a timer, tween or Bus calls later
  must not capture a Node that can be freed (Foe and Tower are RefCounted, so they are safe): hold it with weakref().
- **Several cores: not done, on purpose.** What is left of the foe/crowd C++ is mostly Object get/set on GDScript foes, which must
  stay on the main thread (refcounts on shared paths/defs contend, and GDScript instances are not thread-safe); the pure maths is
  a small share. Moving foe state into native arrays would change that, but it is a rewrite of every system that touches foes. Measured Dec 22: reading 50 and writing 10 fields on each of 400 real GDScript foes from C++ takes 0.77 ms on one
  thread and 1.3 / 2.2 / 2.6 ms on 2 / 3 / 4 WorkerThreadPool threads (each read ~32 ns; something in GDScript instance access
  is contended), so splitting the native passes over cores makes them slower. Bigger sim gains need the foes' hot fields
  stored natively (a rewrite of how every system reads foes), not more C++ loops.
- Real loop (tests/surge_frames.gd, cloud vCPU, 400 foes, 10 towers, 30 Hz, 60 fps cap): frames over 16.7 ms 439 -> 141 of 900
  with the split; step+frame work 19.6 -> ~16 ms. The cloud vCPU can't hold 60 fps here, so judge on Noah's PC.
- Last round (Dec 21, latest godot with the towers/loot/captain/sound passes and 65 HD mobs): surge_fx_profile step+frame 14.8 ms
  (Enemies 4.5, Combat 2.4, Units 1.4, Towers 1.2, rest < 1 each); surge_profile sim step 6.1 ms (16.7 at the start of the day).
  Tried and dropped: Interp in C++ (0.82 vs 0.80 ms: GDScript's typed property access is already as fast as Object::get from C++).
  Caution: tools/perf/functions.sh inflates GDScript self times a lot (Interp read 1.9 ms there, 0.8 ms really); size wins with
  surge_fx_profile / native_test timings. Left: each remaining piece < ~0.5 ms (Combat's per-shot step moved to C++ Dec 22)
  except bloom/kill cascades (worst ~12 ms steps).
- Build: `git clone --depth 1 https://github.com/godotengine/godot-cpp.git native/godot-cpp` (master = 4.8 API) or set `GODOT_CPP`;
  `cd native && scons platform=linux target=template_debug api_version=4.8` (and `template_release`; Windows: `platform=windows
  use_mingw=yes`, needs g++-mingw-w64-x86-64). Use a SEPARATE godot-cpp copy for each platform (its objects are not per platform;
  two builds sharing one corrupt each other). Noah's editor must be restarted once to load a new DLL (reloadable = false).
  Never run two builds of this folder side by side (Linux + Windows, debug + release): they share `.sconsign.dblite`, and one can keep an old object
  and still say it is up to date (happened Dec 22). If in doubt: `rm -rf native/obj`, build one after the other, compare md5 (DLLs differ in 6 timestamp bytes).

- **Foes' and warriors' own fields in C++ (Dec 23, thread "Make every game speed smooth")**: `Foe` extends `KsFoe`, `Unit` extends `KsUnit`
  (native/src/ks_rec.h: the fields any C++ step reads, with their starting values). GDScript uses them as before (a read ~45 ns instead of ~18), the
  C++ steps through `KsKey` + `ks_f / ks_b / ks_set` straight from memory (~1 ns instead of ~35). A battle step in a 400-foe surge: 3.6 -> 2.2 ms (cloud).
  **The game now needs the extension**: without bin/ the scripts don't load. The GDScript passes stay as the reference (`native_on = false`), not as a
  fallback. A new field C++ reads goes into ks_rec.h, one only GDScript uses into the .gd. `:=` can't infer from a Variant field (`path`): name the type.
  Checked: parity copies old/new identical on realms 2, 3, 5, 7, 10 with 0-9 barracks, native_test, shots_test and all other tests.
  Old scripts and new bin/ (or the other way round) don't go together: update a folder's scripts/ and bin/ at once, editor and game closed.

### Smooth at x1, x2 and x3 (same thread)
- **The pace** (`Game._pace_look`, header comment there): since Jan 1, 2027 the battle's clock ALWAYS runs at the chosen speed; see "Full speed in big fights" below.
- **Sound**: `KsAu.settle` waited on the main thread for the sound thread's lock (10-25 ms with sixty sounds): a small thread does it now, see the rare crash above.
- **Tower blows in C++**: `Enemies.damage` first asks `KsShots.hurt` (= `land`, also the end of a plain shot): any blow of a tower nobody possesses on a common foe
  without shell, ward or mantlet. **Edit `Enemies.damage`, `Tower.credit` and `KsShots.land` together.** `Combat.ray` searches with `KsShots.ray_hits` (copy: `_ray_hits`,
  `native_rays = false`). Parity copies identical (realms 3, 4, 8, 9, up to 10 barracks).
- **Hud**: `toast` / `note` build one card a frame (a boss's hoard told of twenty things in one step); the tower bar rebuilds only the slots that changed;
  an open tower panel moves its kill count and progress in place (`tower_ui.live`) and is redrawn for prices in steps of 4%, health in steps of 5%.
- **Menus' first opening**: `KsWarm._menus` reads every icon and key cap and draws the usual letter sizes once behind the load; `Kit.svg` keeps pictures
  (a text that named an icon read it from disk each time it was built), `Kit.markup` compiles its patterns once.
- **`tests/smooth_play.gd`**: the real loop through realms, waves and speeds, then the menus and hops, every node timed; prints median / p95 / p99 / worst
  and what filled the longest frames. `--scenes=panels` = the upgrade menus, `--horde=400 --barracks=10` = the worst surge. Run it in a copy made by
  `tools/perf/trace_copy.py <dir> <script.gd>...` and it names the functions inside each long frame. Use with `--headless --render-thread safe` and `--warm` (sounds and pictures read early, as in play).
  `tests/surge_frames.gd --speed=3 [--pace=0]` = one big surge.

## Drawing a horde (thread "Speed up drawing huge hordes", Dec 21)

- `scripts/render/horde_mesh.gd` (KsHordeMesh) owns a kind's MultiMeshes: 3 distance meshes for the picture, and separate
  shadows-only MultiMeshes (one per distance, a mesh step lower). `Enemies.render` / `Units.render` write each body once, into
  `slots[distance * 2 + (0 in view, 1 out of view)]`; `flush()` joins the lists for the shadows. Bodies out of view are left out of
  the picture, and past `SHADOW_PAD` (24 m off screen) are not written at all. The shadow lists have true bounds (computed by the
  renderer from the buffer, spare rows filled with copies), so each of the sun's 4 cascades draws only the lists it touches; before,
  an 800 m box put every foe's full mesh in all four.
- **When**: `KsHordeMesh.LateDraw` (process_priority 90000: after Captain / Possess / Keep moved the camera, before Interp's restore).
  Battle._process no longer renders. While paused or after a battle it draws again only if the camera moved. Anything that moves
  the camera later than 90000 would see foes missing at the screen's edge.
- Hidden parts fold into one point in the vertex stage (ks_mob, ks_vertex_pbr): no `discard`, so the depth and shadow passes run no
  fragment shader. ks_mob works out its rust and oil-run noise only where they show (same picture).
- Tier knobs that were never wired now are (V6.2 Q.casters / detail / lodD): Low = only big foes and automatons cast shadows, Lite =
  no foe or troop shadows and no iron detail. Medium and up keep every shadow (V6.2's governor dropped them at 180+ foes; we don't).
- `tests/draw_profile.gd -- [--n=400] [--realm] [--tier] [--view=field|high|foot|all] [--frames] [--out]`: triangles, draws, GPU time
  with the sim held, with / without the foes and their shadows, plus a picture for before / after. 400 foes, High, foes only
  (picture / shadow triangles): field 600k / 2.20M -> 300k / 1.03M, high 744k / 2.78M -> 457k / 0.86M, foot 516k / 1.92M ->
  200k / 0.74M. Enemies.render on the cloud vCPU (headless): 1.4 -> 1.1 ms field and foot, 1.3 -> 1.3 ms high (all in view).
  What is left there is the per-foe GDScript loop (~3 us a foe; flush is 0.04 ms): a candidate for the C++ extension.
- RTX 3060 Ti, 1080p, sim held, 400 foes, GPU ms before -> after (two runs each): High field 3.6/4.1 -> 3.1/3.6, high 3.8/3.5 ->
  3.0/3.1, foot 2.5/2.5 -> 2.0/2.0; Lite field 2.9/2.8 -> 2.1/2.1. Clocks swung between runs: trust the triangle counts more. The
  earlier 14-17.5 ms GPU figures in a live surge were inflated: the card was 18-35% busy and clocked down, waiting on the CPU.

## HD mob models (thread "Make the mob models smooth and detailed", Dec 21)

Noah: the mobs "still look very angular"; the move to Godot was for curves and high-quality models at full speed. **How to make one:
`tools/models/README.md`.** One builder file per mob (`tools/models/mobs/<model>.js`), so threads can work side by side.

- **Done**: all 50 foes rebuilt with smooth shapes, rounded edges, baked occlusion and the new worn-iron look, each redesigned by hand
  (kohitsuji = minitread, ne = scuttler, inu = hound came first).
  Rams and treads (own thread): hitsuji (treadram), ohitsuji (impactram), oinoshishi (ramblade), komainu (grinder), ironmace (ironmace), tora (treadbeast),
  tessotrain (tessotrain): 22-56k triangles, all seven done. Armour that chips off is modelled by the mob itself (`setPart(0..3)`, return
  `plates: true`) as bent plates over glowing seams. `K.bigLeg` = a heavy leg whose hoof swings with it (V6.2 left the boots standing).
- **Done, shell-backs**: kamekozo (pondturtle), snapper, genbu, ankylet, kenryu (stego), maruroller (roller), senzanko (pangolin), 13-46k triangles;
  heads still tuck. Kit parts for any stout beast: `K.stump` (leg), `K.tortoise` (shell of scutes), `K.petal` (scale / back plate), `K.tuck`.
  Rams and treads (own thread): hitsuji (treadram), ohitsuji (impactram), oinoshishi (ramblade), komainu (grinder), ironmace (ironmace).
- **Done, serpents and sea beasts**: ne_kage (centipedlet), hebi (scythe), uwabami (centipede), ryu (snake), tatsu (carp), octo, gianocto,
  11-46k triangles. ryu carries its own chip-off plates (`plates: 1`, parts 0-3). New kit parts: `B.bent` (a thick plate over any curved
  patch), `K.tergite` (lapped back plate), `K.wheels` (V6.2's trainWheels), `K.tentacle`, `K.regen` (the green spring gear, light).
  Keep glowing triangles (glow > 0.25) under a quarter of the coarsest distance mesh, or `_keep_glow` drops the eyes and the key's heart there.
- **Done, bugs and spiders**: scrapbeetle, saru (crawler), inoshishi (siegebeetle), tsukiusagi (dollspider), hihi (jorogumo), kuroushi
  (spikedcrawler), scuttlegrinder, gyuki (scorpion): S/M 19-24k triangles, L 30k, XL/XXL 42-44k. The three plated ones carry their own
  chip-off plates (`plates: 1`, `B.setPart(0..3)`). gyuki's tail is held high over its back now (V6.2 curled it into itself, hiding the
  mace). New kit parts: `K.spiderLeg`, `HD.at` / `HD.out` (a point on an ellipsoid and its outward direction, in `B.shell`'s degrees).
- **Done, walkers and hulks**: usagi (umbrella), uma (faceless), tinder, byakko (ape), stalker, marauder, golem, kirin (pendulum), ushi (bellram),
  16-45k triangles. Boots now swing with the legs; plates of the plated ones (`plates: 1`, parts 0-3) follow the body. New kit part `B.wrap`:
  riveted plates on a turned body (bell, boiler). An open `B.sweep` (`caps: 'none'`) needs `flat: [-1, 1]` or it faces inward.
- **Done, flyers and lanterns**: tori, scrapkite, aerosentinel, lantern, menlantern, tengudako (13-22k triangles),
  bellglider (25k), skybreaker (38k), wyrm (33k). A plated foe can shape its own plates: `B.setPart(0..3)` and return `plates: true`. New kit parts for anything
  that flies: `K.batWing`, `K.prop` (rotor), `K.leaf` (feather / blade), `K.talon`, `K.lanternSkin`. In `B.sculpt`, once one part has a
  material `m`, give every part one: the parts without it take the nearest painted part's colour.
- **Far meshes lost whole heads and bodies** on foes made of separate pieces, and so did their shadows (the coarsest mesh casts them).
  `KsHordeMesh._keep_parts` now gives a big lost piece the finer mesh's triangles back when `models_pack.gd` bakes. All 50 foes are baked with it. Check with `mob_shot --lod=2`. Cost: 0-1,600 triangles more on the
  far mesh of those nine; the frame cost was not measured.
- **Done, bosses and giants**: all 15 redesigned by hand (`mobs/<boss id>.js`), 55-94k triangles (one or two on screen at a time), V6.2's pivots, so
  every attack pose still fits. Their turning parts wear the body's own iron (`Bosses._part_mat`). Their break-apart cut starts from a
  distance mesh (16,000 triangles). `B.sculpt(..., { base: true })`: only parts with an `m` change colour. `K.flame`, `K.strip` = fire, torn cloth.
- **Shadow shapes**: `models_pack.gd` also bakes a light shape for each foe's shadow alone (mesh meta `shadow`, `KsHordeMesh.bake_shadow`:
  welds the vertices that move together, then thins until 72% of the surface is left). See one with `mob_shot --lod=3`. `models_pack.gd --
  --cats=enemies --again` bakes it anew into models that are already packed.
- **File sizes** (all identical data, loads faster): `models_pack.gd` drops the importer's position-only shadow copy of every mesh (Godot uses it
  only for shaders that don't move vertices; ours all do), models 172 -> 118 MB; break-apart files store shared corners once
  (`FracGen.weld`), 30 -> 23 MB. Mobs + bosses + pieces are 78 MB now.
- Not measured on Noah's RTX 3060 Ti yet. `tests/bosses_shot.gd` frames no bosses in two of its three pictures (it did before
  this work too); use `mob_shot.gd --ids=<boss>`. `bosses_test` failed once on "kagutsu: acted", then passed every run since (chance).
- **Colour bug fixed** (`tools/extract/conv.js`): single-mesh models were converted twice on export, which washed their colours out and
  dropped metal and glow: every foe, boss, troop, projectile, relic, loot and find looked chalky with dead eyes. All re-exported.
- `ks_mob.gdshader` / `ks_frac.gdshader` share `ks_mob_iron.gdshaderinc` (scratches, pitting, rust from `assets/fx/mob_detail.png`,
  triplanar in model space). The old carved-in seam lattice is gone. The material must get its texture through `Enemies.setup_mat(m)`.
- Distance meshes are baked into the packed model (mesh meta `far`, by `models_pack.gd`) and keep eyes, fire and the key's heart
  (`KsHordeMesh._keep_glow`). Shadows of HD foes use the coarsest mesh. Lite and Low start on the first distance mesh (`KsHordeMesh.light`).
  The break-apart cut starts from a distance mesh too (4,500 / 9,000 triangles).
- Cost, 400 foes, High (`draw_profile`, field view, foes and field), V6.2 shapes -> all redesigned: picture 767k -> 1,394k triangles, shadows
  1,578k -> 1,640k (they were 3,231k before the shadow shapes). **Not measured on the RTX 3060 Ti** (no runs on Noah's PC); there 400 foes
  took 2-4 ms before. No per-foe script work was added. Low and Lite draw the first distance mesh even up close.
- `tests/mob_shot.gd` takes close-up sheets. `frac_bake.gd -- --ids=a,b` bakes only those foes.

## HD troops (thread "Make the barracks warriors and automatons look amazing", Dec 22)

All 20 barracks warriors, the 17 automatons at 4 grades (68) and the 68 rigs the captain pilots are redesigned. **How: `tools/models/README.md`, "Troops".**
- **Same game**: sizes, pivots, gaits, blows, muzzles and hands are V6.2's. `build_troops.js` writes `acap_bake_check.json`: it must equal
  `data/acap_bake.json` and the muzzles in the units' sidecars (it does, all 68). Unit and pilot sidecars (.json) were not touched.
- **One automaton, two uses**: `troops/automaton.js` dresses V6.2's skeleton; the squad's `acap_*` is baked from it by V6.2's `acapBake`, `pilot/*` is the rig itself.
- **Material** `shaders/ks_troop.gdshader` (`Units._mat`; pilots use `ks_troop.tres`, set by `ks_post_import.gd`): the foes' fine wear, baked occlusion, mirror
  of the sky. Low and Lite drop the wear (`Units._on_tier`).
- **Packing** (`models_pack.gd`): distance + shadow meshes like the foes'; troops are many small plates, so the coarsest mesh keeps parts down to 0.4% of the
  surface (`bake_far(mesh, 0.004)`), or arms vanish. `acap_*` keep half their triangles (`_lighter`); the pilots' meshes are saved once each in
  `assets/models/pilot/parts/<hash>.res` (`_share`). Units 41 MB, pilots 19 MB (were 6 and 6). `--again` can't undo the lighter mesh: rebuild the GLB instead.
  Sharing one body per grade was looked at (Dec 22) and left: each squad automaton is posed onto its own weapon and wears its line's colours, one mesh = one draw;
  splitting it means 2-3x the draws. Pilot parts have 381 shapes in 954 files (colours differ): at most 4.5 MB to gain, and the rigs would have to be
  painted at load. Dropping the warriors' unused LODs would save about 2 MB: do it the next time they are repacked, not on its own (git keeps the old files too).
- **Cost**: warriors 13-33k triangles close, 4-7k far; squad automatons 10-16k. 60 troops in a horde of 400 foes, High, field view: +168k picture and
  +194k shadow triangles over V6.2's shapes (+12% / +11% of the frame), GPU time within noise on llvmpipe. Not measured on the RTX 3060 Ti.
- Tests: units, units_cmd, captain, battle, towers, game, smoke, shots pass. `tests/troop_shot.gd` (close sheets, `--lod`, `--strike`), `tests/pilot_shot.gd`
  (stand, run, strike), `draw_profile.gd --troops=60`. Pictures: project files port/troops/.

## HD towers (thread "Make the towers and their guns look amazing", Dec 22)

Noah: towers and guns as amazing as the redesigned mobs. **How to make one: `tools/models/README.md`, "Towers and their guns".**
- **A base of its own for every tower (Dec 30, thread "Make every tower's base unique")**: Noah: the lower halves inside a type looked alike; each should match its
  firepower without copying the gun (long range = sniper tower, electric = tesla coils). All 45 tier-2/3 forms now have `base_<form>.scn`, worn by their three vows too
  (stretched a little in height, sidecar `hd.sy`); tier 1 keeps `body_A1/B1/C1`, the shared `body_*2-4` are gone. Broad bases also set `hd.foot`: how much further out their wall stops the captain, and `hd.foot_r`, the round limit that cuts its corners (`cap_move.gd _towers`). Tops, muzzles and heights are the same, so play is
  unchanged. Builders: `tools/models/towers/bases_2.js` (tier 2), `bases_A.js`, `bases_B.js`, `bases_C.js`, shared shapes `_base.js`. On 21 towers at 60 m a tower
  draws on average 8.5k picture + 8.8k shadow triangles (18.3k + 15.6k before), the same number of draws; 16 towers among 400 foes (`draw_profile`, realm 9): 208k picture + 67k shadow (458k + 116k before). Pictures: project files port/towers/bases/.
- **Pieces**: `Tower.load_model` puts a tower together: the form's base (`hd.body`: `body_A1` or `base_<form>`), the form's head + gun, a vow's own extras,
  all in one material `shaders/ks_tower.tres`. One mesh serves every palette: vertices carry a colour *name* (UV2.y = 100 + surface * 64 + slot), the
  sidecar's `hd.paint` holds the colours. So never instance a tower's .scn on its own: go through `Tower.load_model`.
- **Done**: all 12 bodies, the mount, all decorations + the TITAN crown (`dress.js`, one MultiMesh per kind), tops of heisha, onmyo, yagura, tane, ozutsu, oyumi.
  All 150 towers are rebuilt on it; tops without their own file keep V6.2's shape, smoothed.
- **Barracks tops, part 1 DONE (Dec 22, thread "Redesign the first barracks towers")**: yari, bushi, mahou, kyuba, kobo, nagae, teppo, jindaiko, odachi, iai,
  with their 15 vows rebuilt on the new ornaments. 13-28k triangles a top (over the 20k guide: iai, teppo, bushi, yari, kyuba), 9-19k picture / 8-18k shadow a whole
  tower at 60 m. Shared weapons (spears, katanas, tassels, straw rope, tomoe, cheap lashings) are in `towers/lib_arms.js`; `gunzei.js` gives the War Host a real conch.
- **Fixed on the way**: the Rotary Gun, War Drums and Caltrop Engine families (12 models) had lost their sidecar's `out` (muzzles, aim) in the export; they have it
  again, and their moving parts move: rotary barrels spin (`spin_up`), the war drum beats, the caltrop arm throws.
- **Cost**: at about play distance a tower is 11-36k triangles in the picture and 2-19k for shadows (V6.2's shapes: 7-20k and 14-45k at close range, all in all much
  the same total). Shadows come from light stand-ins (`KsTowerMesh.bake_shadow`, by models_pack), LOD bias 0.55. 2-4 meshes a tower. Not measured on the RTX.
- Tests: towers_test 84/84, towers_battle, smoke, ui. Pictures: project files port/towers/hd/.
- **Final rebuild (Dec 22)**: all 163 files built with the same kit (51 MB). Surge check, 400 foes, High, high view, every plot holding a vow at +8
  (`draw_profile.gd -- --towers=40 --realm=N --view=high`): 8 towers (realm 1) add 174k picture and 68k shadow triangles, 16 towers (realm 9) 357k and 109k, 47 draws:
  19% of the picture. Towers cost about 22k picture triangles each there. If savings are ever needed: kraken, shinigami, ryusoku, boukoku, karyu carry the most extras.
- **Barracks tops, part 2 (thread "Redesign the other barracks towers", Dec 22)**: shinobi, okarakuri, tetsubishi, inugami, enjutsu, raijutsu, anjutsu, kikanju, hiyatai,
  sogeki, denjiho done (12-23k triangles; 31-38k with the body at play distance). Shared shapes: `barracks_kit.js`. Vow extras that floated or hid the new tops are
  rebuilt for iga, nio, tetsugen, jirai, okuriinu, tsuchigumo. The 21 vows of the magi and ranged schools (only colours in V6.2)
  now wear an ornament of their own each, one file per vow (gouen ... choden, 2-11k triangles; measured on all 21 at 60 m: +1 picture draw, +1-2 shadow draws, +1.5-4.4k picture / +1.5-3.1k shadow triangles; Noah chose this, Dec 22).
- **Done, shrine tops**: kaen, raiden, shiki, kagutsuchi, kitsunebi, hoo, raijin, fujin, ikazuchi, ofuda, tokiyomi, kagami (head + gun 13-23k triangles). Shared
  parts in `towers/spirit.js` (`S = TW.files.spirit(TW, B, K)`): `mask` (oni, raijin, fujin, hannya, kitsune), `tongue` / `blaze` (fire; keep its glow near 1, brighter
  burns to flat yellow), `crystal`, `zigzag`, `horn`, `lotus`, `onto` / `line` (paint a line on a sculpted face). Five vows have their own file because V6.2's
  pieces would cover the new faces: kazan, tamamo, yomeiri, kitsunetsuki, kaijin. Never ship files built with `--clear`: it leaves the mount as a mesh of its own.
- **Done, gun tops** (thread "Redesign the gun towers"): rensha (tiger), odeppo (crow tengu), sanpatsu (lion-dog), kunikuzushi (dragon), tetsuhau (war toad), bohiya (oni),
  renki (mantis), oishiyumi (hawk), kusarigama (chain engine), and 24 of their 27 vows with their own file (sange, tametomo, hikishio use only ornaments). Shared parts in
  `towers/_guns.js` (`U = TW.files._guns(TW)`: eyes, teeth, lock, scale, feather, gear, collar, hoop, tube, meteor, bow, spear). Head + gun 18-26k triangles, 30-33k picture /
  12-19k shadow a whole tower at 60 m. Vow extras 7-18k; over the 12k guide: kraken 18k, shinigami, ryusoku 16k, boukoku 14k, karyu 13k. At full upward pitch the tiger, lion-dog, hawk
  and chain engine still brush their mounts slightly (V6.2's did too).
- **Open**: nothing but a frame-rate reading on the RTX 3060 Ti.

### No faces, no crystals, live fire (thread "Make towers menacing without faces", Dec 30)
Noah: "get rid of all faces on towers ... make them look AMAZING AND MENACING without any faces ... some of them have fire but it is still. make it real fire", and "i dont like the
look of crystals in the game. try something else". This replaces every mask, beast and jewel described above.
- **Rules**: no animal or human face, eye, skull or mask on any tower, base, vow, ornament or card symbol, and no crystals anywhere. Never two lights side by side over a row of points,
  two windows over a round gate, a jewel between horns, spirals on a cloud, or a ring with marks in it on a banner: all of those read as a face from afar. No hooked four-armed star
  on a banner (it reads as a swastika); banners carry three claw slashes.
- **Shared look**: `tools/models/towers/_war.js` (`W = TW.files._war(TW, B, K)`): blade, talons, lames (lapped plates with fire in the gaps), crest, pipe, piston, belt, magazine, thorns,
  pedestal, chain, core, iris. `VP_mask`, `VP_eye`, `VP_teeth`, `VP_shards`, `VP_shardOrbit`, `VP_statue`, `VP_horns` keep their V6.2 names and places but draw war crests, caged fire, hooks and swords.
  `MB.gem` in the tower builder makes an iron thorn, so V6.2's own code can't bring a crystal back.
- **Live fire**: `TW.flame(B, root, dir, len, r, mats)` draws nothing into the model; it writes a row into the JSON's `fires`. `scripts/towers/tower_fire.gd` hangs one MultiMesh of flames
  on each burning part (shader `shaders/towers/tower_fire.gdshader`, the shared fire look is `shaders/fx/ks_flame.gdshaderinc`). Commit the JSON files with the models.
- **Living lava, light and smoke** (Dec 31): what glows or smokes on a tower moves. In `shaders/ks_tower.gdshaderinc`, lava (recognised by its own oranges at glow 0.8..1.05: `C.lava`
  in `_base.js` and its like) creeps downhill under a dark crust (`ks_lava`), and every other part with a glow of 0.25 or more has light drifting through it; both are off with `detail`
  (low graphics). Smoke and thunderclouds are never sculpted: `TW.smoke(B, middle, r, colour, { k, rise, storm })` writes a row into the JSON's `smokes`; `TowerFire.smoke` draws the rows of
  one part as one MultiMesh of soft cards (`shaders/towers/tower_smoke.gdshader`; storm = lightning flickering inside, rise = it climbs and thins out). They hide with the fires while he aims
  from inside. `VP_cloud`, `VP_smokeRing`, the Thunder Drums' base and Kokuen's exhausts use it. Cloud's software renderer, tower filling a 640x360 picture: +7 ms on 23 for a smoking
  tower, nothing for lava; not timed on a real card.
  `VP_spikeRing` low on a base draws clutches of hooked fangs breaking out of the ground. The yard's pines and cherry trees get needles and ragged edges in `ks_castle_holes.gdshader`
  (known by their colours; off on lite graphics).
- **Reinforcement pieces of shrines** (`dress.js`, `tower_dress.gd`): a blade in orbit, and spires round the foot by school: `spire_fire`, `spire_storm`, `spire_void`.
- **Castle's ward**: `assets/castle/ward.scn` (blade in an iron claw, four heights) from `tools/models/build_boss_shots.js <out> ward` + `tools/models/pack_ward.gd`; asc.scn's old ward pieces are not used.
- **The former Shard Spire** throws steel: names "Blade Storm", "White Steel", "Black Steel", "Star Blades"; "Abyssal Eye" is "Abyssal Ray" (data/towers.json, vows.json edited by hand: keep them when exporting again).
  Blades: `build_boss_shots.js <out> blades`. The ids and shot kinds (`shard`, `shardFrost`, ...) stay as in V6.2.
- Two round muzzles side by side also read as eyes: Otomo's second barrel rides over the first. The clockwork workshop holds a forge press, no figure. A flame can't follow a part that
  `B.spin` turns: let it hang still. `tests/first_fire_test.gd` (vulkan): first burning towers mid-wave compile nothing; ward pictures at 1/4/7/10.
- **Card symbols**: `tools/ui/faceless_icons.py` draws the 27 that showed a face, eye, skull or crystal.
- **Kept**: loot gems (treasure), the heart boss's pieces, tiny jewels on the golden castle's roof; beasts and warriors that are troops, not towers.

### The view from inside a tower (thread "Clear the view from inside towers", Dec 23)
Noah's picture: crystals and the tower's body over the crosshair. Two causes. While he aims (right button) the tower must dissolve, as V6.2's `uFade` did: the port set `fade`, but no
shader read it. And the reinforcements' gems orbited across the crosshair.
- **`Tower.see_through(on)`** (called by `set_possessed` and `build_modules`): the tower he sits in wears `ks_tower_inside.gdshader` (= `ks_tower.gdshaderinc` with `KS_INSIDE`): `fade` 0..1 dissolves it,
  `clear_r` keeps the middle of the screen free, its shadow stays. Only that one tower: `discard` in every tower's shader would cost all of them. Its orbiting gems and halo are hidden. Warmed in `KsWarm._draw_tower`.
- (Until Dec 30; crystals are gone now) **Crystals** are polished, no flat faces: `TW.gem(B, profile, {mats})` in `tower_kit.js`, used by `dress.js`, `S.crystal`, `VP_shards`, `VP_shardOrbit`. Keep their glow under 0.25 after `gi`: above it the
  shader stops lighting them and they turn into one flat colour.
- **Test**: `tests/tower_view.gd` (`--zoom=1` while aiming, `--old` = before): every shrine and gun tower and vow, +0 and +24, 32 directions. Before: up to 62% of the middle covered, 100% while aiming. Now 0 in all 160, both ways.

### Photo mode (scripts/game/photo.gd, `Game.photo`, Jan 1, 2027)
Pause menu, "Photo" beside Resume. The battle stands still (the tree stays paused) and the eye flies free: WASD, Q / E down and up, Shift fast, mouse looks, wheel zooms, left and right arrow turn
the hour of the day (`World.day.show`), F colours (Natural, Golden, Old film, Ink: `shaders/fx/photo.gdshader`), B blurs what is not looked at, Z / C tilt (X level), H hides the bar. A click or Enter
saves a PNG to the player's own Pictures folder, in "Clockwork Siege" (else `user://pictures`). Escape: back to the pause menu, view, hour and HUD as they were. `UI.mode` is "photo", `Cam.photo` true
(nothing dissolves for the captain then). It takes every key itself. Not offered in a match against a friend; in co-op the friend waits as for any menu. Tests: `photo_test.gd`,
`T=coop_photo_test tools/net/coop_menu.sh DIR`; pictures: `photo_shot.gd -- --map=`. Sound "shutter". Not checked: a real card, the sound by ear, the Pictures folder on Windows.
- Opened while he looks through his own eyes (sights, scope, automaton, sniper tower, castle): `_stand_back` leaves his hands, the scope and the see-through tower behind and
  stands his body there with the weapon; close() puts them back. The eye starts a few steps behind him, and the lens widens to 45 degrees. Check and pictures: `tests/photo_eyes.gd` (`-- --out=DIR --only=scope`).

### Weather (scripts/world/weather.gd, `World.wx`)
Twice in a realm's 50 waves a front rolls in over 16 s and stays four waves (`KsWeather.of_wave`, the same for everyone, so co-op needs no message): rain with far thunder in spring, autumn, jungle and
ruins, a blizzard in the winter realms, ashfall in the fire realms. Never in waves 24, 25, 37, 38, 49, 50 (their bosses keep a clear sky), nor in battles that are not 50 waves long. For eye and ear
only: no rule of the battle hangs on it. The drops are one MultiMesh round the camera, moved by `ks_rain.gdshader` on the battle's clock (it stands still in a pause); fewer by quality (`SHARE`).
The sky and light are still all `daylight.gd`: `gloom` 0..1 closes the cloud deck (`ks_sky` uniform `closed`), greys the palette, thickens the air; `spark` is the lightning (none with Reduce flashes).
Foes get a faint wet edge from the global `ks_storm` (`WET` in daylight.gd, used in ks_mob): without it they sank into the dark land. Sounds: `thunderFar` (4 takes, tools/sfx/sounds_fest.py), the
first drops of rain (tools/sfx/rain_bed.py, on the Amb bus): single drops only, while a front closes in, then silence, for Noah wants no hiss and no steady noise under a battle. The shader is warmed behind the load (`warm.gd`). Tests: `weather_test.gd`; `weather_sight.gd -- --maps=2` measures how far foes stand out from
the land, clear against storm; films: `rain_film.gd -- --map= --storm= --flash=1`. Not checked: a real graphics card, the sounds by ear.

### Trees are real (scripts/world/felling.gd, `World.fell`)
Every tree within 96 m of the castle can come down: cut by his blades (`Captain._cut_tree`, two strokes at level 1, one later), blown over by shells, slams and whirls (`Ground.blast`,
`CapArt`), taken by a flying slash (`CapSlash`) or trampled by a titan (`Bosses._footfall`). It falls away from the blow, lands on the slope with dust and leaves, crushes the foes under it
(2.2 x his base damage by its height, 1.1 s of stun, bosses not stunned), lies 11 s, sinks, leaves a stump, and grows back 3 waves later. At most ten lie at once. Kinds and how much wood
they have: `WOOD`. `take()` in KsSolids frees his way. Foes walk round no trees, so nothing of their road changes; towers alone felled 3 to 7 trees in four waves and crushed nobody
(`tests/fell_cost.gd`), so it is his tool, not a balance change. Ten falling trees add about 15 draw calls. Together: message "tree", the other copy shows the same fall, only the copy
where it was felled hurts foes; versions without the message let it pass, so PROTO stays. Tests: `fell_test.gd`, `T=coop_trees_test tools/net/coop_menu.sh DIR`; film: `fell_film.gd`
(`--view=own --how=blade|blow|all --map= --kind=`). New sounds treeCrack, treeFall (tools/sfx/sounds_fest.py). Not checked: a real card, the sounds by ear.
An automaton he drives pushes trees over by walking into them (`KsFell.lean`, called by Captain.physics): the trunk bends, creaks and goes the way he is going; let go early, it springs back. `LEAN` and his
speed set how long it takes. Film: `lean_film.gd`.
A crown gives way with one soft bounce as it lands (`GIVE`). Its dark core (ks_flora, what 3) is not drawn on a tree that lies, nor where its leaves are cleared away: both left bare black balls.

### A won realm is celebrated (Jan 1, 2027)
After the last boss the screen used to go straight to numbers. Now a dozen seconds belong to him first (`scripts/game/triumph.gd`, `Game.triumph`): against the last light the people of
the castle and the clockwork lamb run to him with lanterns, night falls (`World.day`), he raises his weapon, and fireworks open over the castle. The results come over it at 12.5 s, or at
once with a key or click: never in the first 2.5 s, and until 7 s only after 0.6 s without any key (he is still fighting as the boss falls); it goes on behind them until he moves on.
- Only a picture: battle, save and rewards were settled at `Battle.victory()`. It stops by itself as soon as the battle is another, or is no longer won. His soldiers step aside for the
  picture (`_troops`; time stands still) and stand at their posts again after it. `Captain.staged` is the hook: while it is valid, the captain does nothing but that.
- `stand()` finds the place: near the last boss's gate, no tower, ruin or water near him, the eye, or the line between (0.4 to 9 ms, once). In co-op the host sends it with "victory", the
  guest stands 1.15 m beside him; both see the same picture.
- `scripts/fx/hanabi.gd` + `shaders/fx/hanabi.gdshader`: 12 shells at most, 190 stars each in one mesh, worked out on the graphics card. In Vulkan `PROJECTION_MATRIX[1][1]` is NEGATIVE: abs() it for
  sizes in pixels. Drawn once before the last wave (`KsWarm._draw_fest`). Sounds hanabiUp / hanabiBoom: `tools/sfx/sounds_fest.py`, all synthesis.
- Tests: `tests/triumph_test.gd` (--fixed-fps 60), `tests/coop_towers_test.gd`; film `tests/triumph_film.gd -- --map=0 --stage=20 --weapon=axe --only=heisha`, sheet `tests/hanabi_shot.gd`.
  A test that waits for the results after a victory: `Game.triumph.finish()`. Open: never timed on a real card; nobody has heard the sounds.

### The day goes by (Jan 1, 2027)
Every wave of a realm was fought in the same light. Now a battle is a day: morning at wave 1, the realm's own light (data/regions.json, unchanged to the last digit) from
wave 13 to 29, gold towards 41, and a blood-red dusk at wave 50, the sun standing low behind the very gate the last boss comes through (`Waves.boss_gate`). Waves past the
last go on into a moonlit night (57 to 92) and a new morning (101 = 1). The fire realms have no day: their sky reddens and the moon turns to blood.
- `scripts/world/daylight.gd` (`World.day`, one for each realm built): HOURS / FIRE are the tables, each colour "towards this, this far" from the realm's own, so every realm
  keeps its palette. It sets the sky shader, sun, fog, ambient (the same sums as `KsLook.ambient`, in closed form), ridges, the castle's lamps (`CastleView.lamp`) and smoke.
- The sun moves only in the breaks (2 to 3 s), never while he fights, so shadows do not crawl. 0.15 ms a frame while it moves, 0.001 ms otherwise. Shadow triangles measured with
  120 foes at hours 20 / 50 / 57: realm 7 1943k / 1836k / 2322k, realm 4 2455k / 1959k / 2458k. Not timed on a real card.
- The LIGHT never comes flatter than sine 0.44 though the sun in the sky sinks lower: flatter, and the field lies in the dark. Under the realm's own height `far_0` casts no shadow: its
  4 m steps showed as black teeth on the hills.
- Once the last boss is down night falls by itself (hour 57, about 6 s); a lost battle keeps its light. The hour is set at once only in a battle's first second (`Battle.nth`) or
  over 12.5 hours away (a friend who joins late); everything else glides, under 0.05 h a frame.
- Trials (6 waves) and Boss Run (10) are a whole day too (a Trial's waves lie ten hours apart: the sun goes faster there, and is in place before the 8 s break ends), Rival 24 waves (`Battle.day_waves`).
- Leaves keep their own green against a blue sky by day; `dusk` in the flora shader (= the castle's lamps) lets the red or moonlit sky in and pales them. Behind the title nothing moves. The opening story holds the light (`held`) and gives it back.
- Tests: `tests/day_test.gd`; pictures `tests/day_shot.gd -- --maps=0,3 --hours=1,20,41,50,57 --views=fight --foes=120` (vulkan).
- The heavy blows' stones: browner, three times as different in size, a third of them thrown over flat (the critic's wish).

### Automatons worth driving (Jan 1, 2027)
- **Power**: until now an automaton hit as hard at weapon level 40 as at level 0 (V6.2's fixed numbers): his own sword did about 15 times as much, and the
  machines with blades gained nothing from their barracks' upgrades (the finest Great Pike did LESS than a plain one: its blade began 5 m away and passed over
  small foes' heads). Now `Captain.auto_power` = his best weapon line's growth (`CapArms.best_mul`) x (1 + `AUTO_BUILT` ln(the barracks' rate)), never less than
  that rate alone; `AUTO_K` evens the kinds out. Ranged machines divide by the rate, because they already shoot that much faster.
  Damage a second / dmg_base, one foe / crowd of 20, a fresh one at weapon level 40 -> vowed and +6: War Spear 187/874 (+6 253/1125), Great Pike 188/1247 ->
  316/2250, Nodachi 170/1539 -> 365/2673, bow 216/541 (+6 305/834), stars 246/703 -> 362/1153, fire 229/625 -> 320/1040, storm 172/747 -> 265/1090, void 369/526
  -> 531/873, minigun 302/365 -> 440/367, rockets 164/1116 -> 232/1569, rail 176/939 -> 255/852. (His own at 40: sword 404/1547, hammer 235/2386, bow 165/700.)
- **Reach**: `Captain._reach_down` dips a machine's blade to the foe it is meant for while it strikes; its shaft bowls over who got past the point (`blade_at`).
- **Looks** (`CapPA.line / vent / landed`): the edge leaves a CapTipLine (swords gold, spears ice-blue) instead of a pale fan; steam jets from the two valves on
  its back; where it comes down the earth splits red-hot and stone stands up in a ring, instead of a flat white ring. Heavy swings bowl small foes over and send
  up to 8 a swing flying out of the field (`IRON_SENT`). `CapRocks`: the stones are worn slabs (they read as steel spikes), cracks have a hot core between dark lips;
  the hammer uses both too.
- Tests: `tests/arms_power.gd -- --autos[=nagae,...] --lv=0,40` (fails on a harmless machine or one that gains nothing), film `tests/auto_film.gd`.

### Aiming as an automaton (same thread, Dec 23)
Noah: "when i aim and zoom in as an automaton, i cant see what I am aiming at because I am in the way. it should be like aiming as the captain." V6.2's first-person automaton aim (batch 39/48) had never been ported.
- **`CapPA.sight()`** = where the eye sits while he aims, per weapon family (`EYE`: over the barrel, beside the rocket tube, left of the bow; for hands-only weapons before the face). It follows the body, not each kick.
  `Captain.update_camera` slides there with `pa.aimK` and shrinks the automaton's neck bone so its head never shows. The chase view is V6.2's again too: higher and over the right shoulder.
- Aimed, the barrel lies along the view, kicks less, the musket dips to be rammed and the rocket's feeding hand stays on the tube. The crosshair turns red on a foe and shows the reload, as for his own guns (`FootHud._gun`).
- Fixed on the way: every shot of the storm automaton was a script error (`Combat.chain` got null), so it never hurt anything.
- **Tests**: `tests/pilot_view.gd` (all 44 ranged automatons, looking down / level / up, firing and reloading: 0% of the middle covered), `tests/pilot_aim_test.gd` (in a real battle each of the 11 kinds aims, has the foe under the
  crosshair and hurts it). A new ranged automaton needs both, and the next one.
- **Holding the trigger** (Jan 1, 2027, Noah: "for the minigun automaton, it is a bit in the way when firing"): `FX.muzzle` at full size 22 times a second, its smoke living 0.6 s, stood before the eye as
  one white ball: 3% of the target came through (musket 35%). Aimed bullet guns now use **`KsMuzzle.sighted`**: fire that stays at the mouth, smoke thrown to the sides, 9 puffs a second at most. The
  rotary gun's eye sits higher (`EYE.mini`), so the barrels lie lower. From the hip its flash is 1.0, was 1.6. **Test**: `tests/pilot_fire_view.gd` (a board behind the fire, black then white: how much
  comes through; `--storm`, `--hip`, `--pitch=`): all 11 kinds 95-100% at the crosshair now.

## Surge effects (thread "Speed up effects in big battles", Dec 21)

What a surge sets off, made cheaper with the same look, sound and damage. 400 foes + 10 maxed towers on the cloud vCPU (scripts only, a
sim step in every frame): 32.6 -> 21.7 ms a frame; Combat 13.3 -> 4.4, Sfx 1.5 -> 0.9, FX 0.8 -> 0.3, Loot 1.05 -> 0.8.

- Tools: `tests/surge_fx_profile.gd -- [--n] [--steps] [--realm] [--seed] [--tier] [--enh]` (a tower on every plot, every system timed).
  `tools/perf/functions.sh 45` = cost of every GDScript function, worst frame included. `tools/perf/parity_copy.sh <ref|WORK> <dir>` +
  `tools/perf/parity.sh 200 <dirA> <dirB>` = two versions through one battle, damage / HP / places / shots / kills / random stream must
  give the same checksum. **Run parity after any speed change to Combat, Enemies, Towers or Loot.**
- **Combat**: `hull(e)` is cached on the Foe (valid while def, scale and boss are unchanged); a shot tests hulls only of foes near its
  path; Enemies.find asks a tower's `can_aim` last, only for a foe that would win. Foes are read as typed `Foe`, not through KsU.g.
- **KsTake** (audio/ks_take.gd, get one with `KsAu.take(path)`): Godot builds a new Ogg decoder (~0.5 ms) on every play(); a KsTake hands
  finished ones out again (~0.05 ms). KsWarm reads the files, `KsAu.warm_step()` gives the battle takes a decoder, one a frame. Never do
  that in a GDScript WorkerThreadPool task: it crashed (SIGSEGV / corrupted heap, mostly seen when the game was closed early).
- **FX pools / ribbons / debris**: a birth writes only its own MultiMesh row (RenderingServer.multimesh_instance_set_*), never the buffer.
- **Loot** coins are a typed `Coin`; `gold_mul()` is worked out once a step. **Minimap**: one transform a draw, 30 draws a second
  (V6.2: 12). **Threat**: stops counting foes at HUNT_AT.
- **Per-frame scripts** (thread "Remove stutters when waves start", Dec 21). 400 foes + 10 maxed towers, cloud vCPU, old and new run in turn,
  3 runs each, mean / worst ms: Sfx 0.49 / 3.6 -> 0.37 / 1.9, Captain 0.80 / 2.8 -> 0.63 / 1.7, Loot 1.07 / 4.2 -> 0.87 / 2.4. Hud.update did not
  get faster (0.6). Minimap / radar draw (function profiler, one run each): worst 5.2 -> 3.6.
  - Sfx starts at most `STARTS` (3) sounds a frame, or a third of what waits; the rest follow within two frames. "keep" and "own" never wait.
    A take whose decoders are all busy gives way to another take of the same sound; `KsAu.spare_step()` builds spares in frames without sounds.
  - Minimap: `_scan()` reads the horde once for cells, big foes and the rim glow. CapRig: the elbow search skips angles that cannot win
    (same elbow as before on 20,000 random arms).
  - Pass `--warm` to surge_fx_profile for sound timings: headless otherwise reads each sound from disk at its first play (false 5 ms spikes).
  - Checked with parity.sh (300 steps, 3 runs each side, same checksum); the minimap and radar were compared pixel by pixel.
  - Left: a realm track starting mid-song costs ~6 ms once (two Ogg seeks on the main thread).
- `towers_battle_test` fails now and then on "charge dealt 0" (its battle is random; the code before this work does it too): run it again.
- **Chain kills** (one blast or Blood Altar bloom killing 15-30 foes in one step): ~610 -> ~330 us a kill on the cloud vCPU. Damage, deaths
  and tower credit still happen at once. In an overloaded step only (`KsU.spread`): sparks, smoke, glows and rings past FX.BIRTHS, drops past
  Loot.KILLS and the small foes out of the 3rd+ split follow over the next one to three steps; sweep() / bank_all() lay all waiting drops
  first, and a wave waits for waiting splits. Measure: `surge_fx_profile -- --chain=30 --every=5` ("~chain"). parity_copy.sh turns
  `spread` off (it shifts the dice), starts on a fixed frame and reseeds every step, so chain runs repeat; pass EXTRA="--chain=30 --every=5".
- `perf_tiers_test` in the headless cloud can fail on "medium is slower than high" (no GPU; the code before this work does it too).
- Open: a 25-kill chain is still ~8 ms in that step on the cloud vCPU (measure on the PC before doing more); a music sting starting
  costs up to ~10 ms once.
- Towers.update (Dec 21): aim check without a dictionary (`Tower._lays`, keep it alike with `aim_sol`), `Combat.lead` / `at_castle` / `can_see`
  read a real Foe directly, branch and castle factors cached. About 0.1 ms a step on top of the C++ queries (400 foes, 10 towers, cloud:
  1.6 -> 1.45 ms, near the noise); the C++ queries gave the big cut (2.0 -> 1.4 in the lead's profile). What is left is spread thin
  (credit() is the largest single piece).
- Parity runs: surge_fx_profile now seeds before start_battle. The first wave used to be drawn unseeded and gave 1 of 4 checksums at random.

## 500 foes and the heavy towers (thread "Run 500 enemies above 80 fps", Dec 31, 2026)
Noah: "the game lags when too many enemies are out currently, and when certain towers are present like the cannon tower that shoots a bunch of seeking missiles."
- **What it was.** (1) Every rocket drew a whole explosion (about 50 particles, 22 of them big soft smoke) and a puff every step: ten Hornet Nests set off ~200 a second,
  filled the smoke pool and covered the screen many times over. (2) A cannon whose foes are all under its barrel asked `can_aim` of every foe on the field, up to 20 ms
  a search. (3) A late frame owed 2-3 battle steps, which made the next one later still.
- **Blasts: `KsFx.blast`** (native/src/ks_fx.cpp; `FX.explosion` is its reference and still draws frost). The first ones of a second (FULL 14 a second, 8 saved up)
  are drawn whole, the next (MID 36) with a third of the particles, each larger, the rest as one burst of fire and one puff. His own (`FX.pri`) are always whole, great
  ones (r >= 3) whole or middling, never small. So one cannon, or a few, look exactly as before. `FX.blast_lv` (2 / 1 / 0) tells `Ground.blast` how much to leave on the ground.
- **Trails: `KsFx.trail_gap`**: with more than 40 shots in the air the far rockets and smoking shells puff every 2nd-3rd step, larger, with a short streak of fire
  between (no gaps). His own shots have other trail kinds and never change.
- **Aim: `KsFoeStep.lays`** is `Tower._lays` in C++, from the numbers `Tower._lay()` gives the search (find opts.lay). Edit the three together. `tests/aim_search_test.gd`.
- **Also in C++**: `Enemies.nearest_n`, a splash that only hurts (`KsShots.splash_hurt`), wards / mantlets / shells in `KsShots.hurt`, the big foes looked up once a step.
- **The screen and the score** (`KsHud`, native/src/ks_hud.cpp): the radar's scan and its dots, which foes get a life bar, and the horde's weight for the music went over every
  foe in GDScript; the same answers now cost a third to a tenth. `minimap.gd _scan` and `music.gd _auto_feed` keep the GDScript for lists with stand-ins; edit both.
  `tests/hud_loops_test.gd` compares them. `KsFoeStep.render` looks a kind's mesh up once a frame, and `ks_rec` knows a foe by its type instead of a dynamic_cast.
- **Salvo**: rockets whose foe has died share one new search for 0.15 s (`Tower._re_t`).
- **Catching up** (`Game._pace_look`): as many steps a frame as the frame rate needs, and one more; see "Full speed in big fights" below.
- The minimap draws 15 times a second instead of 30 with more than 160 foes.
- **Battles are the same**: `tools/perf/parity.sh`, 300 steps, every step equal, with blasts, trails and the salvo's shared search switched off in both copies
  (effects and battle share one stream of random numbers; the shared search is the one thing that can change a battle).
- **Measured** (cloud, one busy machine, old and new side by side, 500 foes, ten towers, `tests/surge_frames.gd --hp=10 --towers=...`; p95 in ms): ten Hornet Nests 125 -> 44,
  all four rocket towers 29 -> 22, great cannons 54 -> 25, fire and time 41 -> 34, a mixed field 31 -> 29, a mixed field of 600 66 -> 38. Never timed on a real card.
- **With everything in** (34dcf03: stronger towers, bigger swarms; cloud, alone, one run each, CPU only, nothing drawn; median / p95 ms, share of frames over 12.5 ms): 500 mixed 11.0 / 23.4, 33%;
  600 mixed 11.9 / 22.3, 39%; ten Hornet Nests 14.5 / 24.7, 76%; great cannons 10.8 / 18.0, 24%. So 80 fps on average, not in every frame, and not with ten Hornet Nests.
- Tools: `tests/blast_look.gd` (the same battle in pictures), `surge_frames.gd --towers=a,b --hp=10`.

### Second round, from the captain's own play (45 waves, realm 4, Dec 31, 2026)
- The record: 7-8 ms of work a frame on average, but 10-22% of frames over 12.5 ms with 200-500 foes; worst were the waves with w % 5 == 4 (the big swarm, `Swarm.EVERY`)
  and the ones with 75-135 shots in the air (the Rocket Troopers' overcharge is an arrow storm). `tests/smooth_play.gd` rebuilds that field:
  `--towers=ippatsu,kokuu,ryuga,... --enh=23 --line=sling --drive=2 --waves=49 --realms=4 --warm` (`--drive=N`: he sits in the tower on plot N, overcharging).
  Cloud, old and new side by side, wave 49 driving the Rocket Troopers: p95 17.6 -> 12.8 ms, frames over 12.5 ms 335 -> 87 of 1500. Runs differ a lot: a second pair gave 13.7 -> 13.4 and 160 -> 126,
  the critic's two (a lighter field) 9.7 / 7.9 -> 7.4 / 6.4. At x3 no clear gain. Not yet timed on his PC.
- **Every squad thinks in C++, however it is led** (`KsTroops.think`): leading a squad, rallying it, an overcharge in ANY barracks tower or a royal order used to
  send all 85 troops of the field back to GDScript (3-10 ms a frame). `Units._squad_nat` now passes whom the squad follows. `_think` stays the reference;
  `tests/troops_lead_test.gd` compares every field of every warrior, five ways of being led. A magus, railgunner or automaton with no foe in reach no longer goes through GDScript either.
- **Chain lightning strikes when the arc arrives** (`Combat._hops`, 0.03 s a foe, as it was always drawn): six kills in one step were 5 ms. `KsU.spread` off = all at once.
- **Sound**: a frame that changes a volume or bus may wait for one whole mix (9-20 ms in the cloud). `KsAu.set_vol` / `set_bus` let small changes through once every 50 ms.
- **Single hitches**: an evolving barracks read its new automaton (`acap_*`) from disk on the main thread; the castle its next wall, cannon, banners, gold. `KsWarm._auto` / `castle` fetch them ahead.
  Check: strace the main thread for `openat` after the battle is ready. `KsData.late` lists models read too late.
- The rest of that evening (realm 5): single frames of 147, 165 and 186 ms in waves 10, 15 and 16, all work inside one frame while towers were evolving; that fits the automatons read
  from disk, not proven. Wave 22 had half a second at 34 ms a frame (204 foes, 72 shots); a cloud rebuild of that field does not show it.
- Not explained: one gap of 586 ms (wave 18), 87 ms (wave 42), mostly outside the scripts. The speed log now writes `jolts` (frames over 30 ms, the worst 6 of a wave, one a second at most, each with its shots and steps: what had just happened,
  shader pipelines made, models read late), so the next long play can tell.

### Speed log: how fast real battles run (Dec 31, 2026)
- `scripts/ui/speed_log.gd` (a child of Game) writes one line of JSON a wave to `user://speed_log.jsonl`; on Noah's PC that is
  `%APPDATA%\Godot\app_userdata\Clockwork Siege\speed_log.jsonl`. It never leaves the computer and stays under about 200 KB (the older half goes). So Noah's own play
  gives the numbers and nobody opens test windows on his screen. Not recorded: the title's battle, menus, pauses, another window in front, headless runs.
- A line: wave, speed, foes (average, most), `work` (the main thread's own ms a frame, not hidden by vsync), `gap` (frame to frame, what he sees), render thread and
  card, share of frames over 12.5 ms, the same by number of foes, the slowest half second with the towers standing then, graphics level, scale, window, GPU.
  A new wave or speed or graphics level starts a new line; under 120 frames none is written.
- The card's time is read every tenth frame, and an idling card reads high. `any_over12` counts a frame if work, render thread or card was over 12.5 ms.
- Cost: 2 us a frame, 0.3 ms when a line is written. Test: `tests/speed_log_test.gd`. Table: `tools/perf/speed_log.py FILE`.


### Full speed in big fights (Jan 1, 2027)
- Noah: "everything slows down when a lot is going on ... i dont want this to happen". Two causes, both gone:
  1. The pace slowed the clock when steps and frames didn't fit: x1 fell to exactly half speed, x2 / x3 to x1.2. Now `_pace_long` makes the steps longer
     instead (30 a game second at x1, what the horde governor does from 260 foes on anyway; drawing between steps hides it). x2 / x3 run at 25 a game second already and
     run them all, until a frame would take more than `PACE_FLOOR` (30 ms): past that each late frame would owe the next one more steps, down to 14 frames a second. There the steps go to 20 a game second first. So in the very
     biggest crowds on a slow machine x2 / x3 ease off; x1 never does. Cloud, `surge_frames.gd --pace=1 --hp=8`, 400-600 foes: x3 keeps x3.0 at 12-16 ms a frame; a machine half as fast about x2.1.
  2. Hit-stops and slow moments (cuts, parries, dodges, slams) ran together in a crowd. With `Game.CROWD` (30) foes or more none of them touches the clock, and in smaller
     fights slow moments come at least `SLOW_GAP` (4 s) apart. `slow_mo(t, k, true)` = part of a scene (his fall, the breach, the castle's rise, a tower's evolution, the wave's last foe): always.
- **Second round, x3 in the biggest crowds** (Jan 1, later). Each step cheaper, and at x3 one step a frame:
  - x3 takes 75 steps a second at 25 a game second, so one frame in four held two. Where two no longer fit in `Game.PACE_EVEN` (16 ms) the steps go to 20 a game second = 60 a second.
  - Burning, venom, bleeding and rot (`KsFoeStep.pass1`) go straight to `KsShots.hurt` (`set_dots`, only without co-op); what that leaves alone goes to `Enemies.damage` as before. Their
    dice (`FX.bleed_mote`, `rot_mote`, `burn_lick`) are thrown in C++ and only a hit calls `bleed_drop` / `rot_drop` / `burn_tongue`. **Edit both sides together.**
  - `FX.sparks`, `smoke`, `dir_sparks` fill the particles in C++ (`KsFx`), same dice in the same order. `fx_fl`, `fx_t`, `siege_t`, `_siege` are KsFoe fields now (no metas).
  - `Enemies` pass 3 asks `KsFoeStep.siege_due` who besieges now; the others' clocks run down in C++. `Spill.update` keeps a list of the great ones instead of reading every foe.
  - A kill costs a quarter less: `Frac.plan` only for a body that is drawn (with `KsU.spread`), `Loot._kill_env` shared by eight steps, gems rolled from a table.
  - Same battles: `tools/perf/parity.sh` equal in realms 3, 8 and 4 (1,500 steps). Cloud, old and new at the same time, x3, `--pace=1 --hp=8`: 500 foes median 12.6 -> 11.6, 600 foes 13.9 -> 12.6 ms;
    the longest 5% of frames 22-24 -> 17-21 ms. On a busy machine 500 / 600 foes held x2.95 / x3.00 against x2.83 / x2.87.
  - **The gain is small, and x3 does NOT hold with 500 tough foes on a slow machine.** The critic's (two windows each, old and new): 500 foes x2.29 / x1.99 -> x2.59 / x2.13, a second run
    x2.18 / x2.11 -> x2.22 / x2.17; 600 foes x1.94 / x1.98 -> x2.18 / x2.08, mean frame 22.7 -> 21 ms. So 2-13%. The Windows DLLs load under Wine (entry point found); not yet run on real Windows.
  - Left: nothing single is worth 1 ms any more (trace: foes' C++ passes ~1.7, the crowd 0.65, all else under 0.4 a step). More needs the foes' fields in flat arrays, or fewer foes thinking each step.
- **Third round, a late castle in Twin Roads** (Jan 2; waves 79-88 fell to 10 fps on Noah's PC). Not the foes and not the new weapon models: twelve towers with 28 enhancements, 29 stars and a vow each fire nearly every step,
  so one step held ~80 leaps of lightning and ~30 piercing rounds of up to 25 foes each: 20-40 ms. A frame that long owes two or three steps, which makes the next longer still.
  - `FX.bolt`, `FX.beam`, `FxRibbons.add` fill their rows in C++ (`KsFx.bolt / beam / line`), same dice. An arc's leaps: `KsShots.leap` (Combat._hop_on, _hop are the reference). A piercing round's blows: `KsShots.blows`, in
    `Combat.ray`, when the round only hurts (any `fx`, chill, poison, melee, an automaton or co-op keeps the old loop); every foe flashes while at most two such rounds fly a step; in a crowded step only the first `LOOKS` (4) once `FX.BIRTHS` is reached (the effects' budget counts as ever). **Edit both sides together.**
  - `Game._pace_slow` at x1: steps go to 20 a second once 30 of them would fill 45% of the clock (`PACE_SHARE`), back at 30% (`PACE_BACK`). In the heaviest seconds (`PACE_LAST`: 20 steps would fill 55%) they go to 15: no frame then owes two steps, the slide never starts. `frame_steps` is in the speed log.
  - `Tower._step_share`: a tower fires at most once a step, so at 20-25 steps a second a fast one lost up to a third of its shots. Each now hits harder by what it misses. That was so at x2 and x3 before, too: **late towers there now hit as hard as at x1.**
  - Past `MANY` (12) piercing rounds in one step the next ones draw the bright core alone, no halo and no mark where they end.
  - `Castle.asc_update` lays out where every gun stands once a step. `KsWarm._arm`: every weapon he owns is read before the battle.
  - Cloud, his own castle, old and new at once, x1, he fires the Dragon Launchers: wave 84 p95 31.5 -> 20.8, p99 68 -> 23, worst 108 -> 25 ms; wave 88 p99 60 -> 20, worst 95 -> 27 ms; the median gains 1 ms. His PC is not timed yet.
    A longer look (75 s, the heaviest part) before and after the 15 steps: p99 51 -> 32-35, worst 132 -> 44 ms (two runs). At 15 to 60 steps the same towers take as much life (`step_length_test`, `step_power_test`).
  - Tests: `lines_native_test` (rows alike, under xvfb with `--rendering-driver opengl3`; arcs, piercing rounds and dice headless), `step_power_test` (towers' power at 20 / 30 / 60 steps), `arms_ahead_test`. `smooth_play.gd --save=FILE` goes on with the battle kept in a save
    (personal saves stay out of the repo). The plain towers without vows do NOT show this: rebuild a late field from a save.
- `tests/full_speed_test.gd`: burns time in every frame and measures game seconds a real second at each speed. `tests/step_length_test.gd`: the same field at 60, 30, 25 and 20 steps a second (98-112 of 220 killed, 134-149 lives taken, same walls). The speed log has `clock` (speed reached, % of half seconds under 0.9 of it).

## Wave-start stutters (thread "Remove stutters when waves start", Dec 21)

- `tests/hitch_test.gd -- [--realm] [--waves=1,5,10] [--secs] [--ms=4] [--draw=N] [--warm]`: one-off spikes (surge_profile = steady cost). Plays the
  break, start, spawns, deaths of chosen waves and lists every single call over `--ms`. Under xvfb + vulkan (`--draw=4 --hz=10`, a fresh
  XDG_DATA_HOME = cold shader cache) it also says in which frame pipelines were compiled.
- **Frac pieces are baked**: `assets/fx/frac/` (115 files, 20 MB) by `scripts/render/frac_bake.gd`. Cutting a kind at wave start cost 15-53 ms
  of main thread each (vertex loops + a GPU read-back). **Re-run the bake after re-exporting an enemy / boss model or changing FRAC.pieces /
  loK / gutsAt**; a missing file is cut live as before. A dead boss's pieces are merged on a worker; Frac frees the boss's root a few frames later.
- **KsWarm** (`scripts/game/warm.gd`, Game.warm): behind the battle's load it builds the realm's foe kinds, shots and pickups and draws one tiny It also has the cards' picture room (`UI.preview`, a viewport of its own) draw one foe, or the first NEW FOE card compiled two shaders in the fight.
  copy per shader + vertex format (`_draw_new`), so shaders compile there: before, 12 pipelines compiled on the wave-start and
  first-foe frames (the 1.8 s freeze on Noah's RTX 3060 Ti fits this; not yet re-measured there). Then on loader threads: all sounds, a tower's next forms / vows, the next castle
  stage, the next wave's kinds. A new MultiMesh system: add its node to `DRAW_FROM`.
  `_draw_msaa`: on Auto, the battle's first frames are drawn once with each MSAA setting Auto may pick (`Perf.msaa_reach`): a mid-battle step up
  to High compiled 17 draw pipelines on one frame, now 3 (cloud Vulkan, cold). `_draw_tower`: the tower shader before the first tower.
  Noah's PC (coordinator, 1caf675 vs 3d9d771): first-foe frame 36.7 ms -> under 20 cold. The one-off 1.8 s freeze never came back on either
  version, so its cause is unproven. The first frame after the load got longer (65 -> 81 ms there, before `_draw_msaa`, which adds more).
- Caches: KsData.model / model_meta, KsU.mpath and KsAu.stream keep what they loaded (freed scenes and sounds were re-read from disk mid-battle).
- Save.persist writes on a worker (newest text wins; flushed on exit). Preview reads its picture back asynchronously. Hud lays out the
  next wave's banner 1 s into the break (kanji shaping: 3-9 ms).
- Worst script call at a wave start, realms 1 / 9 / 12, cloud CPU: 36 ms -> ~7 ms. Left: Music starting a track mid-song (ogg seek, ~7 ms), a heart
  warden's banner (~5 ms).

## Whole-game polish (thread "Find and fix what's still wrong", Dec 22)
Played as a new player with rendered pictures; what changed and the rules that came out of it:
- **Realm bosses (Dec 22)**: the last wave's own great engine now has at least `Waves.BOSS_SHARE` of the wave's hit points. V6.2 gave only the
  giants that rule, so his strength ignored how far the siege had grown. Realm 3, late towers (bot captain): 20k -> 2.1M hit points; he is hit
  for 20-34 s after a 50-68 s march and falls 38-51 m out; the castle stayed at 100% through wave 50 (2 runs). Realms 6 and 12 were won once each,
  he fell in 34 s and 22 s. These runs used `--hold` (castle propped at half): realm 3 touched the prop once, in wave 14, well before the boss. Mid-realm bosses (wave 25) and endless are unchanged.
- Difficulty, realms 2-12, waves 1-20 (`captain_campaign.gd`, one run each, player levels estimated): no realm is a jump. Its captain used to
  ignore flying foes; realm 11 then fell at wave 18 in 2 of 3 runs, and held in 2 of 2 once he hits them.
- `KsLook._grade` has a twin in C++ (`KsLoad.lut`), and the game uses the C++ one: change both, rebuild `bin/`, run load_test.
- Colours handed to a plain `vec3` shader uniform (no `: source_color`) must be vectors (`KsU.lin`), never a linear `Color`: Godot
  darkens a `Color` once more. This had made the sky and water of every realm far too dark until Dec 22 (blood red in autumn).
- **Settings are read live** from `Save.settings()` where they are used (Captain / Possess: sens, invertY, fov; Cam: shake, edgePan). Before,
  most did nothing. The saved fullscreen choice holds from the start (not for `--script` tools or the editor's Game tab).
- **Keys V6.2 had and the port missed**: on foot T repairs, E enters the castle; in a tower F / E leaps to the tower or castle under the
  crosshair, H to the castle, 1-0 to that tower (`Possess.hop_to / hop_castle / aim_tower`), with V6.2's "F Leap here" tag (poss_hud `_hop_tag`).
- **Cam runs in two parts**: `_process` before the captain and towers, `_Late` (process_priority 150) after them for glide, close-ups and shake.
  Close-ups used to be overwritten half-way by the captain's camera; shake is now at V6.2's full strength.
- **UI text**: `Kit.fs()` lifts small sizes (14 px floor), `Kit.on_world(c)` outlines any text over the 3D view. To recolour a panel's frame use
  `Kit.sbox(p)`: `get_theme_stylebox` before the panel is in the tree returns Godot's grey box (weapon and gear cards had lost their frames).
- **Card pictures** of towers and vows go through `Tower.load_model` (their own files hold only loose pieces since the HD towers), cut to the model.
- **First Steps**: drum, sword, build, climb, fire, throw, gold; the first wave waits for the drum (`Battle.hold_first`); the card sits on the left.
- Victory leads with "Next realm".
- **Darks**: V6.2's grade pushed everything dark below zero (pure black). `KsLook._toe` rolls it off softly in every realm, and the volcano realms
  get `DARK_FILL` in their ambient: the captain and the castle used to vanish in the castle's shadow there.
- **Camera and the castle**: `Captain.cam_eye` keeps the eye outside the castle wall (and the outer ring); from stage ~10 every battle used to open
  inside the walls. Manning the keep cuts everything of the castle above the weapon (`cut_y` in ks_castle_holes), which stood in the sights.
## Shooting (thread "Perfect the shooting mechanics", Dec 22-23)
Noah: "Make sure shooting mechanics are pristine." Rule: what the crosshair is on is what the shot hits, at x1, x2 and x3.
- **Bodies** (`data/foe_bodies.json`, made by `scripts/render/foe_bodies.gd`; run it again when a foe's model changes shape): each foe's box, head sphere and
  wind-up key. His own shots (captain's and hand-fired towers, `p.manual`) are tested against the DRAWN body in `Combat.hand_sweep`, before the common C++ step; towers'
  own shots are unchanged. `Combat.sight(o, d, from, to)` = the first body on the crosshair's line; `CapArms.aim_point`, `Possess.aim` and the hand-fired snipers use it.
- **Fixed**: shots carried his running speed (V6.2 did too) and missed while he strafed; a foe between the camera and his back took the aim; tall, long and flying foes were struck
  only near the middle; headshots (x2) never counted, `Enemies.head_pos` was missing; rockets aimed at the ground behind the foe.
- **Rate**: fast guns fired once a frame at most and dropped the remainder (twin miniguns 83% of their rate at x1, a single one 62% at x3, repeating crossbow 71% / 50%).
  The remainder is carried now, up to 4 shots a frame: 98-102% at every speed. A new gun must do the same (`fireT` may go below 0).
- **Click**: one made up to 0.3 s before the gun is loaded fires as soon as it is.
- **Kick**: turns the view, never the aim; the crosshair is drawn at the aim (`FootHud.aim_at`). Rapid fire shares one kick per 0.15 s (`CapSnd.KICK_GAP`), else the view climbed 1 deg at x1, 3 at x3.
- **Crosshair**: red over a foe in reach, ring = the reload, gold marks = hit, red = head or weak point, larger red cross = kill (`Kit.hit_mark`). No HEADSHOT word (Noah, batch 39).
- **Power** (`tests/arms_power.gd`; it set no `aim_dir`, so ranged figures measured after recoil came in were wrong: fixed). One foe / crowd of 20, before -> now:
  minigun lv 20 77/191 -> 97/225; twin miniguns lv 30 113/489 -> 133/526, lv 40 165/714 -> 222/813, lv 48 -> 309/1199 (set value 310/1280); long gun lv 20 67/364 -> 74/530;
  sniper lv 30 111/958 -> 105-134/1590-1720; .50 lv 40 220/1635 -> 180-247/2250-2740, lv 48 -> 290-390/2835-3100 (set value 293/3534). Bows, slings, javelins within the usual spread.
  To keep them there: `RANGED_POWER` bow form 3 4.3 -> 4.0, form 4 3.2 -> 2.5; the .50's torn air (`wave.k`) 0.6 -> 0.3. Repeating crossbow by hand: x1.4 at x1, x2 at x3 (its stated rate).
- **Cost** at 400 foes (cloud): frames as before with 2-4x the shots in the air. Keep `sight` on the grid (`near`) and `bigs`; a loop over every foe took 1.1 ms a call.
- **Test**: `tests/aim_test.gd -- --speed=1|2|3 [--part=captain|towers|bodies] [--only=bow3,rensha]` (real mouse, xvfb-run, xdotool): 14 captain weapons in both views, standing and strafing, 26 tower types
  near and far, click delay, rate, body points, heads. ~2-3 min a part; run 4 side by side.
- Open: a C++ copy of `hand_sweep` / `sight` would free ~1 ms in the worst surges. Not tried by hand on the PC.

### Weapons follow the crosshair up and down (thread "Track height when aiming in third person", Dec 31, 2026)
Noah: "for all weapons, they should have height aiming when in 3rd person. currently, x tracks but y does not." The shots always went to the crosshair; what was drawn did not: the long guns,
the musket, the mortar and the javelin were held level whatever he looked at, the rest tilted by part of the view's pitch. And the eye hangs above and behind him, so even the whole pitch points over the crosshair.
- **`scripts/captain/cap_track.gd`** (one in `CapTPA`, one in `CapPA`): the point the crosshair is on (`CapArms.aim_point`, looked up every third frame, its distance glides) in his body's space; `from(p)` = the way
  from a hand to it, `lay` = a weapon laid along it, `round_` = a point of the pose carried round his shoulders. Every barrel, arrow, javelin, tube and shoulder gun lies on that line; the mortar's lies where its shell leaves (`lob_pitch`).
  Chest and head lean with it. To the side the arms follow 0.6 rad; the body turns the rest when he fires, or stands still in a fight (`CapArms.face_aim`).
  When he whirls round, the arms come after the body (`_k` and `yaw` move at a limited rate): else the barrel swept 40 deg in a frame.
- **Ready**: a gun, bow or javelin now stays up and on the crosshair while he stands, walks or runs; only a sprint lowers it (`Captain.gun_up`). Before, it dropped to a carry pose with the muzzle up 3 s after a shot.
  The sling and the chistera have nothing to point and still hang until he fights. The old muzzle-loaders still go muzzle-up while they are rammed.
- Muzzle flash, shock ring and brake blasts leave along the barrel. First person is as it was.
- A pair's hands must not move with the aim (only tip): `CapQuad.follow` on a friend's screen reads "ready" from where the hand is.
- **Test**: `tests/aim_track_test.gd` (headless, ~45 s; `--out=` for pictures): 33 weapons, six heights, firing on the move: worst 6.3 deg at 3 m, under 3 far out; before, up to 113.

## Tower shots: muzzles, marks, stuck arrows (thread "Test and polish every tower's shots", Dec 23, 2026)
- **`scripts/fx/muzzle_fx.gd` (KsMuzzle)** is the one place for what leaves the muzzle, by shot kind (LOOK: look, size). Give a new shot kind a row there, as in KsHitFx.KIND
  for the landing. `Tower.muzzle_fx(kind)` calls it; call it BEFORE `next_muzzle()`, or the flash sits beside the wrong barrel. Full effect within 75 m and within
  FX.spend's budget, else the flash alone; his own shots always show whole, with thinner smoke.
- **`FX.muzzle` / `burst.png`** (troops, captain, every hit) was a flat ten-pointed star: redrawn in `tools/fx/fx_tex.py burst`.
- **Launch sounds** skyCall (lightning hammer) and wispGo (fox-fire), which were silent at the tower: `tools/sfx/sounds_hits.py`.
- **Marks**: `Ground.leave` = the mark by shot kind; `Ground.struck` = the shot that hit a foe marks the ground behind it. Other towers' hits share 7 marks a second (STRUCK),
  so craters are not pushed out of the ring.
- Blood has three drawings and frost two in the atlas (Ground.ALT, picked at random, stretched a little), so a row of them never looks stamped: `tools/fx/fx_tex.py atlas`.
- **Stuck shafts**: `Ground.stick`: arrows, bolts, spears that miss stand 9 s, then sink; 40 a kind (STUCK), one draw a kind, none on Lite.
- **Round shots** (orb, fireball, shell, pellet, bomb, great shell, boulder) are smooth bodies from `tools/models/smooth_shots.gd` (they were 20- and 80-sided dice). Rerun it if the
  V6.2 export is ever run again.
- **Vow of Rebirth**: its kill sparks bred without end (1,300 fireballs in a 400-foe surge). All such towers now share about 80 at a time (Tower.SPARKS); fewer sparks carry the lost ones'
  strength. See `tests/smooth_play.gd -- --tower=tensei`.
- **Chains of bursts** (blood blooms: Crimson Tide, Blood Moon; Ash's explosions): every burst set off by a kill goes through `Combat.chain_burst`: 5 a step at once, 30 more wait their
  turn, so a chain rolls through the crowd instead of taking 200 ms in one step. The moon lance fires at most twice a second. Send any new "on kill, burst" effect through it.
- Tests: `tests/muzzle_test.gd` (every shooting form and vow, by itself and by hand: heard, seen at the muzzle, does damage, marks the ground; `--part=0/4`; pictures with `--shots`),
  `tests/shafts_test.gd` (caps and fading), `tests/troop_shots_test.gd` (the 38 kinds of barracks men who shoot; `--part=0/2`).
- **Barracks men**: a gun without `proj` in the data (teppo's line) and ninja stars played the magic "cast"; now the rifle and capStar. The lightning men's first stroke marks the ground.
  In data/towers.json teppo's `parent` (bushi) is not the form that offers it (yari does): walk `next`, not Possess.form_path, to reach a barracks form in a test.

## Beams and their rings (thread "Keep rings centered around beams", Dec 26, 2026)
- Noah: rings stay centred round ANY beam wherever it goes, move toward the enemy, undulate; few, slow, of varying size: they show its power.
- **`scripts/fx/fx_beams.gd` (FX.beams)**. A beam that keeps burning calls `hold(key, a, b, layers, ring colour, power, {ttl, gun})` every step; it is drawn once a frame where the
  gun points THEN, and its rings are metres along it, so nothing can trail. Never draw a burning beam with `FX.beam(..., life 0.03)` every step again: old copies fan out behind
  it. A beam that is one flash (ray, rail) keeps `FX.beam` and calls `ring_train`: rings that stand on it and go out with it. At most 5 rings a held beam (a tower with three beams: 3 on its own, 2 on each hunter), 9-13 m/s.
- `shaders/fx/fx_beam_ring.gdshader`: one instance a ring. 12 beams cost 1.1 ms a frame headless, 37 before. `beam_ring` (a coil in the world) is now only for the .50's torn air.
- Users: update_beam, hunter_beams, possession's free beam, Combat.ray (`hold` in aim = a line beam), Void Mirror, Divine Judgment, chain pots, rail automatons, Kunikuzushi's aim.
- Test: `tests/beam_test.gd` (each ring on its beam while he swings round, at 60/30/20 steps a second and in the running game; pictures with `--shots`).

## Shots close to a point (thread "Taper shot trails to a point", Dec 30, 2026)
- Noah: a trail may stay where the shot happened, but its end by the shooter must close to a fine point and evaporate, never stand there flat when he has stepped aside.
- `fx_ribbon.gdshader` does it from CUSTOM.xz of a ribbon without jitter: z > 0 = a flash (`FX.beam(..., fade, fin, tip = 1.0)`, `rib.add(..., tip)`): the point starts at the mouth, runs a
  little after the shot and wears through; z < 0 = one step of a flying round (`rib.trail(a, b, width, col, life, old, out, delay)`): each end has its own age, so the steps make ONE tail.
  Any NEW shot line must use one of the two; `FxRibbons.open_at` is the shader's curve in GDScript (rings), keep them equal.
- Held beams come out of a point and close from the mouth when they go out (0.11 s). Lightning swells out of a point (`mouth`). Sniper smoke and big rockets' smoke start as a fine point too.
- Rockets and smoking shells he fires himself from a tower use the trail kinds `own_rocket` / `own_smoke` (Combat.fire renames them, Combat._trail draws them). What towers and
  troops fire by themselves keeps the plain kinds, drawn in C++ (KsFx.trail).
- Test: `tests/trail_tip_test.gd` (also at x2 and x3 steps a frame; pictures from a stride aside with `--shots`).

## Cannon shells (thread "Make cannon shells look cooler", Dec 30, 2026)
- Noah, inside a Province-Breaker: "shells shot out of cannons could look cooler". They were bare black drums and balls, seen from behind, with nothing in the air after them.
- **Models** `tools/models/smooth_shots.gd` (rerun it for all; commit only what you changed): `bigshell` = blued steel, gold lines, brass studs that show it turning, a base with six burning
  vents round a hot heart (his side of it); `shell` = red-hot iron under broken scale; `bomb` = a glazed pot in a rope net whose fuse burns.
- **Fire on the shell** = the mesh's SECOND surface (`shaders/fx/shell_fire.gdshader` on the shared `ks_flame.gdshaderinc`): a tail along the flight, and from behind flames round the rim.
  No script, no draw list: whatever draws the projectile draws it. KsWarm draws both surfaces ahead.
- **Behind it**: `Combat.fire` gives a cannon round without a trail of its own `hot_shell` / `hot_bigshell` / `hot_bomb` (SHELL_TRAIL), `Combat._shell_trail` draws it: smoke lit where it is born, embers,
  a fine point at the mouth. Not his own: 2 puffs a turn within 40 m, 1 beyond, none past 90 m, on FX.spend (about 28 us a call in the cloud).
- **Muzzle**: `KsMuzzle._cannon` is a fireball rolling open with a few short tongues. The two even side jets and the long forward tongue were a flat cross over the view from the seat.
- Vow of Heaven's Fall throws its "one colossal bomb" 1.9 x as large now (looks only).
- Test: `tests/shell_look.gd` (each gun form and vows: fire on it, smoke behind it, smoke gone again; pictures with `--shots`, seat = zoomed view from the tower).

## Hits and misses, heard and seen (thread "Add missing hit sounds and effects", Dec 23, 2026)
- **Before**: only blades, arrows from the captain, shells, rockets and thunder sounded where they landed. A tower's bolts, bullets, orbs, void, blood, shards, rays, lightning and
  snipers were silent there, and a shot into the field or out of reach just vanished.
- **`scripts/fx/hit_fx.gd` (KsHitFx)** is the one place for a shot's landing: `foe` / `earth` / `rock` / `fizzle` by shot kind (KIND: look, size, sound, level). Give a new
  shot kind a row there. It draws on FX.spend's budget and each sound at most every 45 ms, so surges cost the same (10 battles against the old code: frame scripts +3%, kills and tower
  damage within chance). What he fires himself always shows, and its sound falls off more gently with distance.
- `FX.impact` calls it for shots (opts has `dir`), also those KsShots lands in C++. `src` there may be a man without `fx`: check before reading.
- **Bullets (Noah, Dec 30: "it should look like i shot them and then there shouldn't really be any burning aftereffects")**: every minigun round (`burst` in arms_paths) went through
  `Combat.splash` without `fx.quiet` and drew a whole fireball, flames, smoke and a glowing scorch: about 390 fireballs in 4 s for the twin miniguns. Now quiet: the splinters hurt the
  same, `KsHitFx._lead` alone draws the hit (white glint, needle sparks back along the shot, chips, a wisp of dust, all under 0.6 s). Give any new gun shot with a splash
  `fx.quiet`. Still fire on purpose: Fire / Exploding Arrows, fire-pots, rockets, fire towers. Test: `tests/gun_hit_test.gd` (no fireball, no flame, no burning foe; `--shots`).
- **Nine landing sounds**: `tools/sfx/sounds_hits.py` (hitBolt, hitSpirit, hitVoid, hitBlood, hitIce, hitZap, hitBurn, hitEarth, hitEarthBig; CC0 sources, 50 takes).
- **Sniper trail**: `scripts/fx/fx_wisps.gd` + `shaders/fx/fx_wisp.gdshader`: ONE bending strip a shot that thins, drifts and fades, thin near the eye and the target. The old one was a row
  of pieces with tapered ends (saw teeth). `FX.tracer` tapers by default; pass `taper = false` when pieces are laid end to end (Combat's tracers had the same fault).
- Big foes' hits were drawn at the wrong place (`at` is a Vector3, impact only took Arrays): fixed.
- **Test: `tests/hit_fx_test.gd`** (`-- --part=0/4`, four side by side = 20 s): every shooting tower and vow, by itself, by hand and at the bare field, must be heard and seen where it lands.
  `--shots=dir --only=odeppo` takes pictures. shouten's rockets fly over a foe who stands still (as in V6.2) and count by their bursts.

## Levelling and weapon power (thread "Fine-tune levelling and weapon power", Dec 22)
Noah: V6.2's exact balance may change where a measurement says so; the early sword throws no white slashes. **Don't re-export** arms_paths,
throws or throw_perks from V6.2: they hold tuned values now. V6.2's `ranged_k` is only read by the keep's rifle.
- **Measuring**: `tests/arms_power.gd` (his real moves and shots against pinned foes: damage a second / dmg_base, one foe and a crowd of 20;
  `--hold`, `--throws`, `--gear=N`), `tests/progress_sim.gd` (what a realm pays: Weapon Upgrades, gear, XP on offer). Runs vary ~10-15%.
- **White slashes** follow the sword line's CARRIED form (`CapArt.katana_k`, `SLASHES`): Katana none (no white tip line either), Wind Edge
  (level 10) tip line + the charged dash's slash, Gale Nodachi (20) + the finisher, Storm Cleaver (30) every cut, Heaven Splitters (40) more.
  Before: from the first minute, because `blade_tier` was never set from the gear and stayed at the test scene's 3.
- **Blade in hand** (`Armory.sword_look`, `CapArms.first_blade`): the farmer's Staff until his first sword is found (or sword upgrade 5), then a
  Plain Sword, the Katana from sword upgrade 10, finer every 5. Weapon card, weapons menu and First Steps name what he really holds. (V6.2 had a
  wooden sword between the plain sword and the katana, a step back; its model w2 is unused.)
- **Arrows** (Dec 23, Noah: "fire explosion arrows should be something you work up to"): `CapArms.BOW_STEPS`: plain arrows through three foes, Fire
  Arrows from bow level 4 (burn, flame trail), Exploding Arrows from 7 (3 m blast at the full hit, one foe). Before, `RANGED_BURST` blew up every arrow
  from level 0 (1.6 m, half damage). Weapon card, menu and a banner name each step (`CapArms.first_bow`). Damage a second, one foe / crowd of 20, at
  levels 0, 4, 7: 24 / 63, 29 / 77, 33 / 105 (before 24 / 31, 28 / 33, 32 / 40); the musket at 10: 39 / 176. Realm 1 with towers to wave 14, bow in
  hand: castle held 7 of 10 before, 7 of 10 with these arrows (4 of 10 when they went through two); the sword 10 of 10. About one upgrade every
  two waves goes to a line, so fire comes near wave 10 and the blast near wave 16. Musket balls, sling stones and javelins keep their thinning
  splash but no longer draw a fireball (`fx.quiet` in `Combat.splash`).
- **His kills count for every weapon** (`Captain.credit_kill`, once a foe): `CapSrc.on_kill` was empty in the port, so bow, gun, sling and
  throwable kills gave no captain XP (V6.2 Arms.src gave it). Bow in realm 1: level 1 at wave 14 before, 11-12 now; the sword 12-14.
- **Early crowds** (`CapArms.SWEEP_WIDE`): a cut of the first three forms catches foes 0.75 / 0.6 / 0.35 m beyond the blade. Without it, losing the
  slashes cost the early captain a third of his XP (890-950 against 1440-1480 in realm 1 by wave 30).
- **One growth curve** for all six lines (`CapArms.growth`): x2.71 at level 0 to x29.6 at 48 (V6.2's own ends), about +4% a level and +12% at
  each new form. Before, the sword's edge came from the bow / sling / spear tables: level 10 was weaker than 9, 30 weaker than 29, 20 a jump
  of 34%. Lines and forms differ only by `RANGED_POWER`, `STAB_POWER`, `BLADE_POWER`, `TWIN_KAT` and the hammer's / axes' "m" tables.
  Roles: sword = best on one foe, hammer and axes = crowds, bow = steady ~60% of the sword, sling = splash, spear = lines and bosses.
- Damage a second / dmg_base, one foe / crowd of 20 (sword upgrade 15), old -> new at levels 0, 20, 40, 48:

  | line | 0 | 20 | 40 | 48 |
  |---|---|---|---|---|
  | blade | 26/110 -> 26/107 | 102/390 -> 90/434 | 324/1257 -> 404/1547 | 396/1671 -> 524/1837 |
  | hammer | 26/169 -> 26/169 | 105/797 -> 81/609 | 243/2407 -> 235/2386 | 324/3205 -> 324/3248 |
  | axe | 21/158 -> 24/170 | 109/583 -> 88/600 | 440/2749 -> 392/2031 | 529/3435 -> 510/2771 |
  | bow | 12/20 -> 19/35 | 50/128 -> 77/198 | 87/379 -> 165/700 | 158/617 -> 310/1280 |
  | sling | 10/17 -> 18/27 | 22/212 -> 42/304 | 39/371 -> 150/1461 | 60/506 -> 225/1931 |
  | spear | 18/153 -> 17/128 | 45/248 -> 56/378 | 156/1548 -> 198/1978 | 290/1402 -> 293/3534 |
- **Fire-Pot Mortar's wider blast** (Dec 31, Noah: "more splash damage / a wider area of effect"): `splash` 3.6 -> 5.4 m (x2.25 the ground) in
  `arms_paths.json`; half the damage still reaches the edge, base damage unchanged. Fireball, dust ring and burn mark follow the same number.
  Damage a second / dmg_base (`arms_power`), one foe / crowd of 20: level 30 70 / 506 -> 71 / 806, level 39 97 / 700 -> 99 / 1101; the Dragon
  Launchers at 40 (5.6 m, 145 / 1153) stay the step up. Test: `tests/firepot_test.gd` (who is hurt = the blast drawn; `--shots`, `--splash=3.6` = before).
- **Past level 48** ranged lines grow too (V6.2 `prestige`; the port had left it out, so a level-96 bow did 157 where the sword did 6200).
  An older form carried after a newer one is won keeps the newest one's power, melee and ranged (V6.2's formPow rule, also missing).
- **Dash, plunge and quake** of his own scale with the weapon (`own_edge`): the charged dash did the same 4.5 at every level; now 10.5 -> 114.
- **Twin values**: Heaven Splitters 1.25 a blade (V6.2 1.9 tripled the damage in one level), Twin Hatchets 1.75 -> 1.45, Twin War Axes 1.9 -> 1.5
  (they beat the sword on single foes).
- **Finds arrive useful** (`Arms.CATCH_UP`): a found weapon or throwable starts at 80% of your best one's level (was 0), and a line behind that
  costs 1 upgrade a level (`line_cost`, `throw_cost_of`). Old saves: found, never levelled weapons are raised once (`arms.cu`); nothing is
  ever lowered.
- **Throwables**: every throw on foot left from ~3x too far out and missed (`CapThrow.hand_pos` applied his transform twice): fixed. Then
  shuriken 0.6 -> 0.8, kunai 3.2 -> 4.4 (Venom Tip 0.5 -> 0.2: level 10 was x7 of level 5), horoku field 0.5 -> 0.35 and Inferno x2 -> x1.5 (outdid every
  other pot), chakram 1.5 -> 2, thunder 1.4 -> 3 (weakest by far).
- **GearFX.kill** once per kill (Soul Reap, Mending and Wrath counted a blade kill twice).
- **Captain levels**: the curve (10 + 6 a level, +3% of base damage, +5 health, +0.5 armor) is kept: changing it would lower old saves. Measured with
  `tests/captain_campaign.gd` (Bot towers + a plain scripted captain, weaker than a player): level 12 after 10 min, 20 at wave 31 and 25 at wave
  46 of realm 1 (a level every ~50 s at first, every 3 min later); realm 6 from level 100: one every ~3.5 min. No dead or runaway stretch, but by
  level 100 a level is only +0.75% damage, so **every 10th level is a landmark** (`Captain.CAP_MARKS`): all damage x1.05 and in turn Quick Feet
  (+4% speed), Deep Pouch (+2 throwables), Long Arm (+0.2 m reach), Iron Body (+10% health); banner when won, the next one shown in Upgrades & Gear.
- **Battles before (d8e7f49) and after**, scripted captain, castle can fall; "held" = still standing at the end of the run (wave 23-31, 1800-2100 s):
  realm 1: 5 of 6 held before, 4 of 6 after (lost at waves 14 / 21, 25); realm 6 (level 40): 2 of 2 before (waves 24-25), 1 of 1 after (wave 25),
  realm 11 (level 65): 5 of 6 before, 3 of 4 after (each lost one at wave 18). Too few runs to see a small difference. An earlier build of this work,
  without SWEEP_WIDE and the landmarks, held 2 of 2 in realms 1 and 6 and 0 of 2 in realm 11 (both lost at wave 21).
- **First waves** with no tower at all (`--solo --waves=3`, realm 1): the castle's lowest point in wave 3, mean of the runs, and how often it fell:
  before (d8e7f49) 58%, 4 of 24; with the staff 35%, 9 of 24; with `Castle.open_ease` 59%, 2 of 16. Before, he really held the full katana and
  its white slashes (8 m of reach) from the first second. More damage (every early foe already dies in one hit), quicker cuts, a wider sweep or 20%
  fewer foes did not make up for that reach; blows on the castle now count x0.55 in waves 1-5 of realm 1, rising to x1 at wave 10. One run varies by
  30 points: use 12 or more. The scripted captain used to push at foes through the castle wall (fixed Dec 22), so the realm runs above, made
  before that fix, are pessimistic for both sides.
- **Other progression**, looked at in the same runs, unchanged: towers reach forms at waves ~10 and ~20, vows from wave ~26, all 8 vowed by wave 41 in realm 1,
  then stars (71 by wave 46); castle +3 stages in realm 1, +2 to 5 in half of realm 6 / 11; gold is spent as it comes (rarely over 1000 in hand); Weapon
  Upgrades 18-20 by wave 30 in realm 1, 5-9 by wave 25 later on. Not simulated: a whole campaign in one save, NG+, the forge's tempering.
- Not play-tested by hand.

## Loading times (thread "Shorten the loading times", Dec 22)

- Measure with `godot --headless --path . --script tests/load_test.gd -- --times` (the processor's share; add xvfb + vulkan for the renderer's).
  Cloud CPU, before -> after: start to title 8.1 -> 4.6 s from the editor, 5.3 -> 2.7 s exported;
  title to battle 2.2 -> 0.3 s (realm 5: 3.0 -> 0.3), the same realm again 2.2 -> 0.2 s, back to the title 1.7 -> 0.2 s.
- **A map's load is C++**: `KsLoad` (native/src/ks_load.cpp): nav grid + distance fields, ground mesh, grass field and scatter, the
  realm's colour-grade LUT. The GDScript next to each call is the reference and the fallback (`KsMath.nat()` is null without the extension;
  `KsMath.native_on = false` forces it). Change both sides together, rebuild, then `load_test.gd -- --parity`: every byte must match on all 12 realms.
  The grass clumps' MultiMesh is the same on every map, so it is built once (`Meadow._clumps`). A tower post bought mid-battle (`World.add_post`) froze the game for 2.3 s, now 0.18 s (cloud CPU).
- **CompileFirst** (`scripts/core/compile_first.gd`, first autoload): names every class and autoload, so Godot parses each script once
  instead of again for each script that uses it (a quarter off the compile). Generated: after adding, renaming or removing a class_name or an
  autoload run `load_test.gd -- --names`. A stale list still runs (a removed name prints a parse error and only the gain is lost); load_test reports it.
- **`const KsU := preload(...)` at the top of a script** (KsU, Nb, Kit, Foe, ...): each time a script names a global class or an autoload, Godot
  opens and reads that class's file and looks for its .import. Naming a const of the same name instead costs nothing. 13,500 file opens a start -> 5,600.
  Noah's PC takes ~0.33 ms a read, so scripts took 6.1 s there against 3.8 in the cloud (Dec 22, before this). A script that names a class more
  than a handful of times should get the line too. Only starts from the project folder pay this; the exported game reads one pack.
- `tests/boot_marks.gd` (a window, ~15 s) prints each boot stage, the pipelines the driver built and the cost of a file read. Noah's PC, D3D12, Dec 22 before
  the consts: 8.5 s = engine 0.9, scripts 6.1, autoloads 0.4, title 0.8. The first start after an update: 18 s, the title 8.2 of it (~133 pipelines).
- **Loading screen** (`scripts/game/loading.gd`, KsLoading, made by Game.boot): the boot picture (`assets/ui/boot_splash.png`, also Godot's own
  boot_splash) with a bar, over everything until the title is in view. The first start after an update has the driver compile ~130 pipelines (~8 s on
  Noah's PC, on Vulkan 4.4 s of it in one frame), so `reveal()` lets the 3D view in by steps: empty field, sky, then a few looks (material + vertex layout) a
  frame, fewer after a slow frame. Cold in the cloud the longest frame fell from 60 to 22 s; a warm start pays ~0.3-0.5 s for it (estimate).
  The first battle of a session starts behind it too (Game._cover, once per start): its own looks, plus every look again for each MSAA setting Auto may
  pick (KsWarm), froze its first second after an update (PC: 0.9 s). Sim and story stand still until it fades (`_loading_up()`); KsWarm waits (`hold`) and
  the realm's name card is shown again once in view. Cloud, cold: longest frame 19 -> 6 s, none over the usual after it fades. Measure: `boot_marks.gd -- --loading --battle`.
  Test and shot scripts don't get it (they own the main loop) unless run with `-- --loading`; `boot_marks.gd -- --loading` prints the slow frames.
- After the consts above, Noah's PC (D3D12): start to title 8.2 -> 6.0 s, scripts 6.1 -> 3.9 s. What is left is compiling; the exported game is faster.
- The title's battle has no captain (`Battle.start(.., title)` -> `Captain.stay_home`: his numbers and picture only); KsWarm reads his models behind the menus.
- **Don't start loader threads before the scripts compile, or fill every loader thread**: a loader waits for the main thread to take its mesh, the
  main thread waits for a free loader, and the game hangs at boot (seen with 28 files at once on 4 cores). KsWarm keeps 1-2 in flight.
- Not worth it: Godot's export shader baker (a cold Godot shader cache cost no measurable time next to the driver's own pipeline compile).
  What is left at start-up is compiling ~40k lines of GDScript, then the first drawn frame (the graphics driver; only measurable on a real card).
- Extension build: godot-cpp's `build_profile=<json>` with only the classes used (Object, RefCounted, Mesh, Engine, FileAccess, Image, OS,
  SceneTree, WorkerThreadPool, XMLParser, ClassDB) builds all four libraries in about a minute instead of an hour.

## Controls: castle, towers, barracks (thread "Make castle and tower entry seamless", Dec 22)
Noah's first play: he could not enter the castle, shots from inside a tower did not show, the view stuck after a tower, no overview wanted.
This section wins over older text in this file about Tab / C, the map view, village walk and F.
- **Two views only**: third person (on foot, in a tower, on the keep) and the castle menu. No map view: `Cam.mode` "strategic" is left for
  results screens and tests. `Cam.castle_view(a)` = mode "castle" (the castle left of the panel; a tower picked in the tower bar or by number is
  framed instead, so Move, targets, repair, Reset live there). `Captain.in_castle()` is the one test for it; `Hud.sel` is "castle" or a Tower.
- **E** does everything (`Captain.interact_what()` says what, and the prompt reads the same): build on a plot, climb in, lead a barracks, enter
  the castle, hop from tower to tower / castle under the crosshair, else hop out; in the castle menu back out, or on to the picked tower. F still works.
  Q = out, Esc = out of the castle / pause. **U** = the menu of a tower within 8.5 m, else Upgrades & Gear. **R** = the keep (at the wall
  or in the castle menu). **P** = game speed. Tab, C and H on foot do nothing.
- **Reach (Noah, Dec 30)**: on foot, alone or leading a squad, he must stand next to a tower to get in: `Captain.foot_reach()` = 6.5 m from its centre
  (~3 m from its wall), for E and its number key. U (8.5 m), G and T (facing it, leap range) reach as before: `interact_target(r)`. Only from inside a tower or the castle does `hop_range` (32 m + gear) count.
  `Captain.enter_reach()` picks the right one. "Climb in" on a far tower's menu still makes him run there first. The radar's blue ring = the leap
  range, drawn only inside a tower. Checked with real keys in play_input (30, 20, 12 and 8 m off).
- **Hops**: `Possess.exit("hop")` keeps mouse and music and hands a squad back; `Captain.glide()` eases the view (0.3 s, control is his at
  once); he lands ahead-right of a tower, still looking the way he looked. `Game._keep_mouse` takes the mouse back whenever someone drives and no
  menu is up, so a stuck view can't last. The wall only stops the push into it (it used to slow him to 2 m/s along it).
- GDScript trap that hid the shots: `bool(null)` and `bool(object)` are runtime errors.
- **Freeze on hopping into a tower (Dec 23, fixed)**: `Sfx.rip_feed` compared a String key with a Tower (`==` between String/int/... and Object is a
  script error, not false). Played from the editor, its debugger halts the game on ANY script error; the picture is still redrawn, so only shader
  motion (keys, gears) goes on. Keys of one table must be one type. `tests/tower_hop_test.gd` (~2.5 min) hops through every form and vow in a
  fight at real speed and fails on any script error (a `Logger` added with `OS.add_logger`; reuse it in other tests).
  Same kind, same day: `Cam.show_tower` / `hold_on` compared a spot (Dictionary) with a tower (upgrade cards opened as a close-up ended: now
  `is_same`), and a linked tower's overdrive volley called get() on a Vector3 aim point (`fire_core`), so linked guns never fired; they do now.
  Rule: `==` between unlike types is a script error (null, int/float and String/StringName excepted): check the type first or use `is_same`.
- **Tests**: `tests/play_input.gd` (xdotool, real keys and mouse; `--only=castle,towers,barracks,menus,late`), `tests/hand_fire_test.gd` (all 80
  towers fired by hand). Change keys only together with play_input: function-call tests passed while all of this was broken.
## The 100-item visual refurbish: the land (thread "Bring the visuals to AAA level", Dec 23, 2026)
Noah asked for a list of 100 tacky things and then "refurbish all of them ... emphasis on creativity and high quality". The list, ticked as items land:
https://claude.ai/artifact/9ahBz4qYBiyBnY8ocY2Vuh. Everything V6.2 grew or built in the land is being replaced by things made here:
- **Plants**: `tools/world/flora.gd` (headless; ~10 s) grows 13 kinds x 2-3 shapes into `assets/world/props/<region>/<kind>_<n>[@far].res`; drawn by
  `shaders/world/ks_flora.gdshader`: leaf cards (`assets/world/flora/leaves.png`, made by `tools/world/leaf_tex.py`) that turn to the camera but take the light of the
  round crown they belong to, let sun through, flutter, and shrink away one by one near the camera. ~1.0-1.8k triangles near, 80-450 far.
- **Ground**: `shaders/world/ks_ground.gdshader` reads one drawn texture (`ground.png`, `tools/world/ground_tex.py`: r turf, g earth, b stones, a clouds). Colours per
  realm: `World.LAND`; `ks_land()` (ks_land.gdshaderinc) gives ground, meadow and the foot of every rock the same colour. style 0 turf, 1 snow, 2 burnt.
- **Meadow**: drawn AFTER the ink outlines (render priority -99, ALPHA = 1): outlined blades looked like wire. Flowers are a second, smaller MultiMesh.
- **Stones**: `tools/world/scenery.gd` + `kit.gd` (solids, roofs, baked shade) cut boulders, basalt, ember stones; `ks_rock.gdshader` lays moss / leaves / snow / ash on
  them (`World.COVER`). `World._dress_rocks` puts stones, tall grass and a bush round each. Boulders, basalt and ember stones are as solid as their mesh (scripts/world/rock_shape.gd reads it); the sizes of all else follow scripts/world/solids.gd: change both together.
- **Pictures**: `tests/visual_tour.gd` (see its header; `--cost` = what a view costs, part by part). In the cloud set compress/mode=0 in the .import files of
  assets/world/flora first, in a COPY of the project: llvmpipe unpacks BC7 in software and is 5x slower with it (cost figures too).
- Cost (cloud, realm 1 walking view, high): 667k triangles against 446k before, picture time x1.6 in software. Not yet measured on the RTX 3060 Ti.
- **Water, ice, lava** (items 44-56): `World._build_water()` makes the surface (UV = metres along / across the current, UV2.x = its speed); `ks_water.gdshader` reads
  depth for shallows, foam and bottom; `water.png` from tools/world/water_tex.py. `World._dress_shores()` adds reeds, lilies, stones. Lava banks get small lights.
- **Sky** (57-62): `World.SKY` holds each realm's weather. `cloud_bank.png` (tools/world/cloud_bank_tex.py) stores the surface direction of heaped clouds, so every
  realm's sun lights them; `clouds.png` (cloud_tex.py) is the thin high layer, the moon's seas and the smoke. The cubemap pass (reflections) is untouched.
- **Mountains, volcano** (63-66): `tools/world/peaks.gd` -> assets/world/peaks; `World._build_peaks()` + `World.PEAKS`; nodes are still called `ridge_*` (the story finds
  them by that name). Far land uses its own fog (`World.air()`, `haze_k.z` = the most it hides), so hills no longer turn into flat paper. Smoke: ks_plume.
- **Cloud shadows** (67): `ks_cloud()` in ks_land.gdshaderinc, once a corner, on ground and grass. Last number but two in `World.SKY`.
- Basalt throws the shadow of its `@far` mesh. Cost against the old build (cloud, high): realm 1 looking out 656 / 650 ms, realm 12 at the lava 518 / 547 ms.
- The opening story sets sky, clouds, mountains and far fog itself (`story_set.gd`): check `tests/story_shot.gd` after changing any of them.

- **Buildings and works** (68-79): all in `tools/world/scenery.gd` (PAL = what each realm builds with), drawn by the towers' material. Houses, huts, ruins, lanterns
  stand where V6.2 put them (raised so no wall is buried on a slope). `World._build_works()` places bridges (16 m mesh, stretched; its deck is `deck_y`'s curve) and the
  banners; `_plot_marker` the stone pads with their bronze wheel (`plot.gear`, a child of `plot.pad`, turns when the plot is open); `_build_country()` + `COUNTRY` put shrine
  gates, fields, wells, carts, wrecked war machines beyond the banners, off roads and water. They are solid through `World.country` (KsSolids).
- Far versions (`@far`) have no bevels (Kit.plain) and are also what throws a house's or ruin's shadow. `tests/scenery_shot.gd` shows pieces side by side.
- V6.2's glbs for props are gone; `export_world.js` must not write assets/world/props again. world.glb still holds V6.2's bridges, banners and pads: World frees them.

## The 100-item visual refurbish: castle court, battle effects, loot (items 80-92, Dec 23, 2026)
- **Castle court**: `ks_ground.gdshader` draws raked gravel to r = 16 and a kerb of set stones round it (was a brown mud disc). Fire realms: `ks_castle_holes`
  turns all footing stone to basalt and timber to charred wood when `ash` is on; open plots glow 0.4x there (`World.update_plots`).
- **Breach camera** (`game/cine.gd` `_clear_view`): the captain's rig root is hidden while he stands nearer to the camera than the gap. (`rig.g` moves and is shown every frame; `rig.root` stays at the origin.)
- **Sprites** come from `tools/fx/fx_tex.py` (python3 + numpy), not V6.2 any more: don't re-run export_fx.js for flame, puff, ring, ground_atlas, ink, petal.
  `flame.png` = 16 frames of a small fluid simulation; `puff.png` = 4 billows with normals (RG), noise (B), body (A).
- **Shaders**: `fx_smoke` (lit from the sun, soft against the ground, born brighter than 1 it is a fireball that cools to its second colour), `fx_fire` (covers what is behind
  it, so it stays orange in daylight; a tint bluer than red burns in that colour), `fx_billboard_add` is premultiplied with `cover` (plain addition vanished over sunlit grass),
  `fx_ribbon` is 2.8x as wide as asked with a heart, a body and a glow; lightning is a 16-32 piece fractal (`FX._jag`), beam rings are coils.
- `FX.explosion`: `_fireball` + dust skirt / frost mist. New pool `FX.drop` for water. `Ground.spray` = white water. Depth softness is off on Lite.
- **Loot**: `tools/models/loot.gd` builds coin and gems; `ks_gem.gdshader` (light bouncing inside, opaque, no probe), `ks_coin.gdshader` + relief `assets/fx/coin.png`.
- Pictures: `tests/fx_shot.gd -- --close`, `tests/loot_shot.gd`. Cost in the cloud (llvmpipe, a frozen barrage of 36 explosions, 1280x720): within noise of the old effects
  (180-184 ms against 164-180 ms). NOT measured on the RTX 3060 Ti.

## The 100-item visual refurbish: screens (items 93-100, Dec 23, 2026). All 100 are done
- **Campaign** = a map: `scripts/ui/campaign.gd` (KsCampaign, made by `UI.campaign()`), laid out on a 1920 x 1080 board that is scaled to the window. The land is
  `assets/ui/map/land.webp`, painted by `tools/ui/campaign_map.py`; its SPOTS and KsCampaign.SPOTS must match. `realm_0..11.webp` are pictures of each realm's castle
  (`tests/visual_tour.gd -- --views=castle`): shoot them again if a realm or castle changes much.
- **Title**: `assets/ui/logo.webp` from `tools/ui/logo.py`. The status card shows only rows that have something in them; a new player sees no card.
- **Realm name** (`Hud.title_card`): on the left over a soft shadow, clear of the captain. **Radar and map** (`hud/minimap.gd`): bronze wheel (`_bezel`, its own item, drawn once),
  N E S W turning with the view, and the real land under the marks: `hud/map_land.gd` paints 113 x 113 points once per realm on `World.built` (~20 ms in the cloud, while loading).
- **Settings** 1640 wide in three columns, no scrolling at 1080p; **Codex** cards 390 wide; text 17-22 (was 12-15).
- **Leaving a menu** (Dec 30): Esc does what a menu's Back button does, in every menu off the title: `UI.esc_to`, set after `overlay()` (which clears it), most simply by `UI._back(to)`,
  the Back button itself. A menu that scrolls keeps Back and its tabs in view: pass them as `overlay(..., head)` (codex, armory). In the pause menu Esc still goes straight back to the fight.
  `tests/menu_back_test.gd` (`--real` = real mouse and keys).
- Upgrade menus (item 100) were done by the menu redesign; looked at again in all nine pictures of `tests/upgrade_shots.gd`.

## Stones are as solid as they are drawn (Jan 1, 2027; Noah's picture: the captain half inside a boulder)
- Why: every boulder was one plain round of 0.9 of the map's radius, but the drawn ones are long and made of several stones: up to 1 m of stone lay outside it, and there was
  air on the other sides. Basalt stood as a round of 1.0, drawn 1.2 to 1.75 wide.
- Now `KsRockShape` (scripts/world/rock_shape.gd) reads each mesh once: how high its stone is over every point, and the convex outline of what stands 12 cm or more over the land where it
  lies. `KsSolids._stone` adds it to the record (11th to 13th entry); `push`, `top_at`, `cam_back` use it. A rebuilt rock needs no numbers. About 0.1 s of a realm's loading in the cloud.
- `KsSolids.push` solves a nook between two things (each used to push him a little into the other) and `deep()` says honestly if there is room (push is ~0 where two push against
  each other): CapMove._open and Loot._past_solids ask it. Closed places: realm 12 has 8 instead of 15, and he vaults out of all.
- `CapMove.height`: coming in over a boulder's edge below its top he climbs the rest in a few frames (up to 0.7 m in one before).
- Wedged: an automaton charging between columns closer than it is wide was held 1.5 m inside them for up to 3 s (push was ~0 there). `CapMove` now measures deep() after each step: over 0.25 m for
  0.2 s and he vaults out (`_free_him(true)`). And no piece of a step is pushed out further than `MOST_OUT` (0.5 m): a dodge from such a place threw the automaton 5 to 8 m in one frame.
  Random keys among the stones (`rock_attack.gd` in the project files, port/gate): held inside 2 times in 480 runs, before 20 in 320.
- Not changed: shots, grass, foes and troops still use the plain round `World.rock_solids`.
- Test: `tests/rock_shape_test.gd` (all 391 stones, 32 sides, on foot and as wide as an automaton; `--realms=`, `--places` names bad ones). Before: 0.45 m of stone in him (half his width), 1.14 m in an
  automaton; now 0.06 m at most.

## Foes at sharp bends (Jan 1, 2027)
- A foe beside the middle of its road swung round a sharp bend up to 5 m for a metre of road (a boar in realm 12: 1.8 m in one step); 24 of 205 roads in realms 2, 4, 5, 8, 10, 12 had such a bend.
  `GamePath._ease` spreads the turn of the direction over about 6 m; the road's middle, its length and both ends stay. Worst now 2.4. Test: `tests/road_bend_test.gd`.

## Mechanics polish: his body against the world (thread "Bring the mechanics to AAA level", Dec 23)
Found by comparing V6.2's updateControl with the port and by driving him at everything in all 12 realms (`tests/physics_test.gd`): he ran through rocks,
trees, houses and the pads of bridges, dashed into towers and the castle wall, ran on river beds under bridges and 400 m off the map.
- **`scripts/world/solids.gd`** (KsSolids, `World.solids`): a 6 m grid of what is solid, built from `World.map.props` and the rocks after `_build_props()`. Sizes are
  a table by prop kind (`SIZE`): **a new or resized prop needs a line there**. Rocks are domes he can jump on; trunks are thin; lanterns and houses are solid.
- **`scripts/captain/cap_move.gd`** (CapMove, `Captain.move`): all his movement on foot. `step(dt)` sweeps it in 0.35 m pieces against towers, pads, solids, the
  castle wall, the outer ring (jump it) and foes, sliding along; `settle(dt)` after the arts, so no blow ends inside something; `height(dt)`: sticks to the ground
  downhill, steps up to 0.65 m, falls off ledges; `floor_at()`: bridge decks, pads, boulder tops. Never write `C.x/z` past these; after a teleport set `move._p_t = -1`.
- Soft limit at the edge of the land (V6.2's 160 m, easing over 14 m) and V6.2's "Beyond the banners" note past 87 m. The camera eye stops at big solids.
- No foe road passes within 1 m of a solid, so foes and troops do not need them.
- **`tests/glitch_hunt.gd`**: a messy bot player (dodges, jumps, throws, swaps weapons, hops into towers) in a real battle, with every body, relic and coin watched
  for what must never happen (lost numbers, under the ground, inside things, jumping, stuck). `-- --realm=6 --wave=20 --lv=30 --seed=6 --secs=70`, ~15 s each.
  Run it over several realms after any change to movement, troops, foes or loot. It found and we fixed: a script error when a weapon was swapped mid-burst
  (`Arms._pend`), foes popping up to 2 m aside when a dash ended in them (`Crowd.CAP_OUT`), warriors and the captain coming back inside the barracks / the castle,
  relics and gear dropped in a breach lying where nobody can reach them (`Loot._in_field`).
- `glitch_hunt.gd`'s "captain held fast" counts only when no way out works: he first tries seven other directions, half a second each. At realm 9 (9.5, -47.3) an automaton (radius 1.25 m) pushed into the nook between two boulders; six of eight directions and the jump lead out, so it was no glitch.
- `tests/play_input.gd -- --only=fight --realm=N`: a real fight through real keys and mouse (Enter, W, clicks, V, Space, R, Z), with pictures (`--shots=`). For many runs at
  once in the cloud add `--render-thread safe` (the rare text / picture crash shows often there otherwise).
- A wrecked automaton is out until the next wave and keeps its wounds between rides (`Tower.auto_dead`, `auto_hp`; the port wrote to misspelt names, so it came back whole
  at once). He may change weapon while driving: the automaton keeps its gun. The camera stays under a bridge with him. Flung rabbits end their hop, so they land on the ground.
- Cost: his movement 0.13 ms a frame with 400 foes round him. First waves alone (captain_campaign --solo, 8 seeds): held 5 of 8, before 4 of 8, so no harder.
- A cut clicked during a dodge comes out after it (`buf_dodge`), one clicked while the axes fly comes as they are caught (`CapArt.fly_buf`), as in V6.2.
- **Second round (Dec 23, after the overnight stress hunts)**. He jumped 1-1.8 m in one step near the castle for two reasons: the outer ring put him clear of its stone at once
  when he came down inside it (`CapMove._ring`: now at `SHOVE` m/s, like `_push`), and `Crowd.update` ran the troops' `solid_push` on him whenever a foe touched him, which knows whole
  groves as one circle (up to 5.9 m). **Only CapMove moves him out of things.** The castle wall also stops him while he leads a squad. A dash into a bank in mid-air follows it (`settle`).
- Foes: the little ones of a foe that splits inside a breach stay inside (`spill_kids` hands on `in_hole`, `past_outer`, `hole_k`; they used to hop back out through the wall). A foe bends
  toward a breach over half a second (`Castle.HOLE_EASE`, the same number in `ks_foe_step.cpp ease_hole`): at once, it skipped 2 m sideways. A piloted automaton
  passes between tree trunks (`KsSolids.SLIM`, `SLIM_BODY`).
- An automaton's charge off a ledge or down a very steep bank falls (`CapMove.height` follows the land to 0.6 of the step; it set him down 2 m at once). Little ones start inside the foe they split from.
- A breach that mends while he stands in it eases him out of the wall (`Captain._in_t`); being more than 2 m deep used to put him outside at once.
- **Third round (Dec 24)**. A long step (dash, automaton's charge) follows a bank only to `CapMove.STEEP` (rise 0.6 of the run): up a steeper one it gets less far (`_climb`), down it he falls. Every
  higher floor is climbed over a few frames (over 2 m it was one). Where the land falls
  away under a river's level far out (up to 25 m, realms 2, 5, 8, 10, 12, more than 100 m from the castle) the water follows it down: `World._surface` (at most `RIVER_DEEP` 1.6 m over the land; real
  beds are 1.4 m at most and keep their level) for `water_at`, `World._sheet` for the drawn sheet, whose edges always end in the ground. Before, a flat sheet with a cut edge hung there. Test: `rivers`.
- **The seams of the far land (Dec 24)**: V6.2's rings (4, 14 and 48 m steps) only overlapped at +-220 and +-760 m, up to 5 and 19 m apart, with a jump in colour and dark ink lines along the step.
  `World._ring_join` now joins them with a strip that shares both rings' own points (`JOIN_ROWS`), going by the land's real height up to 630 m; far_1 and far_2 begin two of their steps later
  (`RING_INNER`). Never hard-code a ring's roughness: realms differ. Test: `land`. The thin dark line along near crests is the ink outline (`shaders/fx/ink.gdshader`), on purpose.
- `CapArt.fling` folds the crowd's push (`e.sep`) into the foe's own lane: held in a narrow pass by a push of 8 m, it was put back 2 to 4 m at once when the hammer changed its lane (it had nothing to do
  with little ones popping out). A great foe that falls over first hands `in_hole` on through its stand-in body (`Enemies` split code), so what comes out in a breach stays in.
- The "tsukiusagi 6 m in the air" was the hunt's own fault: it hopped on a bridge and was measured from the river bed. The hunt now measures from the deck, and lets a full iai cover 3.9 m a step.
- Seen by the hunt and right: "held fast" where he runs straight into a nook between big ruins or rocks. Open: a spear man 31.7 m away within 10 steps, once (realm 9 wave 38, seed 74), maybe a respawn.
- **Coins beside solid things (Dec 24)**: nothing kept them out (6 to 20% of those dropped beside one came to rest inside it). `Loot._past_solids` works out where a throw ends (`_slide_t`: the coin's
  step in `KsCoins.tick` / `_coins_step` solved ahead; change the gravity or bounce there and it must follow) and aims it at the nearest free place. No random number more or less. Test: `coins`.
- Known and older: native_test's own `diff()` sometimes prints a script error.
- Check: `godot --headless --fixed-fps 60 --path . --script tests/physics_test.gd -- --realm=N --only=rocks,groves,dash,bridge,pads,towers,wall,edge,ground,jump,knock,foes,crowd,boss,fling,ring,clicks,thrown,breach,ledge,mended,aside`.

## Streaks, waves held, what comes next (thread "Find ways to make the game more fun", Dec 23, 2026)
Noah asked for rounds of improvements that make the first hour more fun, each checked by a critic. Round 1:
- **What comes next** (`scripts/hud/next_wave.gd`, `Hud.ahead`): in the break, up to five kinds of the coming wave stand over the drum, great ones first (red edge), flyers with
  a blue mark, with counts; a kind he has not met (`Save.data.codex.enemies`, filled by `FoeIntro.met` as a foe spawns; until Dec 24 nothing filled it) is a dark shape. Red arrowheads on the minimap's rim show the sides they come from
  (`minimap.gd _ahead`). Pictures come from one atlas (`tools/ui/foe_atlas.gd`, run it again when a foe's model changes): nothing loads in a break.
- **Early call**: "now: +58 gold" on the drum, only after he has found out by himself that calling early pays (`tutorial.earlyCall`; the first time a note says it). `Battle.early_gold()`.
- **Streak** (`scripts/game/feats.gd`, `Game.feats`): his own kills, on foot and in a tower's seat, no more than 1.5 s of battle time apart. At 10, 25, 50, 100 (then every
  doubling) a taiko, a small ring, the coins within 26 m fly to him; from 25 on he mends 5-8%. Measured with a scripted captain: waves 1-2 give 5-14, wave 3's surge
  25-50, wave 40 50-115. The tower's own streak (more damage, 2.2 s) is as it was. 12 solo runs each way: held through wave 5 in 4 with it, 5 without (no difference shown).
- **Wave held**: the last foe of a wave falls in half a second of slow motion if it was his (not while dodging, down or under a menu), and a banner says how many he broke;
  a wave in which nothing hit the castle pays 8% of that wave's gold more, at least 10 (`HELD_MIN`; wave 1 paid a single coin before). A weapon found waits 2.4 s for it.
- Nothing of this is saved except `tutorial.earlyCall`. Tests: `tests/feats_test.gd` (headless, ~15 s), pictures `tests/feats_shots.gd` (`--map`, not `--realm`: that is the
  game's own switch), `tests/captain_campaign.gd` prints streaks and takes `--wave`, `--siege`, `--nofeats`.
- The drum says the pay and the countdown on one line; its text changes once a second at most (`_c.ready_ms`). "Wave held" is left out when auto-skip would cut it off (x3).
- **Crests** (round 2): three a realm: won, the captain never fell, the castle never below half (`Battle.CRESTS`, `crests()`, `crests_of(rec)`; one bit each in
  `Save.data.maps[id].crests`, added up over all wins; a realm won before has the first). `stats.falls` / `stats.low` keep track and travel with SAVE.run; a run saved
  by an older game can only earn the first. Shown on the campaign map (diamonds on the wheel, a list on the card) and the victory screen. Test: `tests/crest_test.gd`.
  **Each pays one Weapon Upgrade, once and for good** (round 4, not Noah's own choice: easy to take out, its own commit): `Arms.pay_crests`, paid bits in `SAVE.arms.crests`, so a save code, New Game+
  or a friend's battle never pays again; crests from before are paid as the next battle begins, with a note. What it does to a weapon: 28 upgrades in one line are level 20, with 3 more 21 (+4% power);
  60 are level 32, with 11 more 35 (+12%); at level 48 the curve is flat.
- **A lost realm from its last 10th wave** (Noah chose it, Dec 23): as waves 10, 20, 30, 40 begin, that wave's snapshot is also kept in `SAVE.checks[map id]`. After a defeat the
  defeat screen, the realm's card and its wheel start from it (`UI.start_check`, `Battle.check_run`): the towers and gold of then, all hearts, castle and walls whole; "Start over" is the
  second button. Rank XP already paid is taken off the next pay (`stats.cxpPaid`), the falls and the fallen castle still count for the crests. Winning drops the copy; endless keeps none.
  Known: the gold comes back while what was bought for the castle stays, so after a loss that gold can be spent on lasting things again (Save & Quit and Continue already allow it). Test: `tests/check_test.gd`.
- **Dares** (round 3; `scripts/game/dares.gd` = `Game.dares`, `scripts/hud/dare_hud.gd` under the top strip): from wave 4 on, every second wave, one small thing that changes how
  he fights: foes from inside a tower, from 3 different towers, with a jump attack, 3 parries, or (never twice running) help bring down a giant when one comes (a quarter of its life by his own hand, or the last blow). Only what he can do
  with his weapon and towers. Told in the break, pays 20% of the last wave's gold (20 at least), no penalty, not saved. `possessKill` now also carries the foe.
  One voice at a time: hidden while First Steps, a tip or the goal line speaks. Add one: a line in DARES, ORDER, `can()`, `_offer`'s need and `_broke`. Test: `tests/dares_test.gd` (`--out=` takes pictures in a window).
  Co-op: one dare and one purse. The host picks it, counts what either captain does and pays once; the friend's copy shows it (`dares.show`) and asks for each step (`step_of`: right dare,
  right wave, wave still running). "Castle untouched" is judged and paid by the host too (`feats.host_paid`). With two captains the dare stays open 1.5 s after the wave (`LATE`), so a friend's blow that ends it still counts. Neither runs in
  Rival Castles. Test: `T=coop_dares_test tools/net/coop_menu.sh DIR`.
- **The golden ram** (round 4; `scripts/game/gold_ram.gd` = `Game.gold_ram`): waves 5, 9, 13 ... let one gilded Mini-Tread out on a random road, 8 s in. Changed Jan 1, 2027 (Noah: "easy to kill", "it should be
  fast and have a lot of health and eventually drive away. but it should carry a ton of wealth"); all numbers are constants at its top:
  - It drives at 12 m/s (before 5; he runs 10, sprints 15), up and down the last 55-80 m before the walls for 46 s, then makes off the way it came: about 58 s on the field. `_drive` moves it along its road, both ways
    (the foes' own step only knows the way to the castle, so `spd_mul` stands on speed 0 and `step` turns it round).
  - Life: 12 s of his best line's fire on a foe that stands still (`edge()`: from tests/arms_power.gd, x2 every 11 weapon levels), lost at a set pace like a boss's: 10% in one blow, all of it in 15 s at the quickest
    (`Enemies.damage`). Towers nobody sits in do a quarter of their harm to it. Before, its life was 14 bare blows: gone within a second or two of the first hit with every weapon.
  - It carries 2x the gold of the last wave (before 0.4x; 160 at least). At 3/4, 1/2 and 1/4 of its life a spill of 15% flies off it, it reels for 1.1 s and bolts at 16.5 m/s; the rest is the heap, a third of it gems.
  - Measured with `tests/ram_chase.gd` (a bot that does nothing else, all six lines at weapon level 0, 20, 40): broken after 18-38 s, before 4-9 s. 8 towers alone leave it 95-100% of its life.
  Nothing waits for it (`Enemies.none_left`), it harms nothing, he can't be pinned by it, and towers let it be (`Enemies.find` / `firsts` pass it by): it is his, on foot or from a tower's seat. A coin on the radar.
  Its light: `scripts/fx/ram_shine.gd` + `shaders/fx/ram_shine.gdshader` (one MultiMesh, warmed behind the loading picture): a shaft over it that steps back when he is near, glitter hanging 2.8 s over its road
  and thrown by the burst; white heart, burnt-gold rim, looked at on realms 1, 2, 4 and 12 at 38, 16 and 7 m (Vulkan). The heap goes up through `Loot.fountain`: a second in the air before any magnet has it.
  Its own kind `golden` (`def.as` = whose model) with its own material (`gold` in ks_mob), only in `Enemies.defs`: not in the codex, waves or the intro cards. Co-op: the host lets it out and says
  when it slips away; a friend's blows count, the host says when it breaks (co-op version 10). Not in Rival Castles. Gold with the old pay over 20 waves of realm 2 with every ram broken: 14542 and 12028, without 15661 and 10728 (`captain_campaign.gd --ram=off|all`): within the noise.
  Tests: `tests/ram_test.gd`, `tests/ram_seats_test.gd` (each kind of tower from its seat, `-- --part=0/3`), `tests/ram_hard_test.gd` (400 foes, a tower's seat, a lost battle; all `--fixed-fps 60`), the end of `T=coop_dares_test`.

## Vows that did nothing (Dec 24, 2026)
A sweep for words in `data/*.json` that no script reads, and for calls to systems that aren't there, found two vows without their main power. `tests/vow_words_test.gd` checks both and prints the damage of each vow beside its sisters.
- Vow of the Black Sun (weavers, `kokuu`): Units called a system named BlackSun, which is `Towers.black_sun` here, so no sun ever fell (V6.2 did it right). Damage on a crowd of 24: 1394 a second before, 1999 with it.
- Vow of Hellfire (`gouka`): `burnSpread` was never written, not even in V6.2. `Tower._spread_fire`: every 0.6 s up to 10 foes beside a burning one catch fire (12% of the tower's blow a second, 2 s): 406 before, 736 with it.
- Old forms no player can build (`iai`, `okarakuri`; see `forms_live.json`) still have such gaps (`dashLine`, `twinGuard`); left alone.
## The swarm and the hunt (thread "Make enemy swarms feel overwhelming", Dec 30, 2026)
Noah: "I played for almost an hour and never felt like I was really in danger ... it doesn't mean the castle needs to be broken in more ... swarms that almost overwhelm you
and make you pull out the best tower's overcharge". Measured before: in whole waves 22-24 and 32-34 the captain lost 0-2% of his health, because foes walk past him.
- `scripts/game/swarm.gd` (`Game.swarm`, stepped by `Battle.step`: `pre()` before the foes, `step()` after). All numbers are constants at its top.
- **Bigger since Dec 31** (Noah: "it feels like enemies don't swarm in as big of numbers as they could"): 150 in wave 9 rising to 450 from wave 40 (`N`; a realm counts as 12 waves), about 500 on the field
  (`MOST`), from two sides once he has seen the first. His power sets their life (`hp_k`), never their number, and each is worth `AS` of what it was (gold, XP, blows at the wall, by `lk`), so the
  danger stays as measured below. Lean hordes (weak machines) still halve the number.
- **On the stronger magic and cannon towers** (Dec 31): `power()` multiplies each tower's paper strength by `crowd()`: more for blast, chain, field and orbit (they hit many at once), `ALONE` 0.25
  for better towers that hit one foe a shot (overkill). Seated in the best tower, no overdrive, a swarm costs: mixed castles 20-45%, castles of arrow and gun towers 36-53%; with overdrive 0-21% and 19-29%.
  One hard case: realm 3 wave 34 with only guns, where the wave itself also reaches the wall, leaves 5-22% of the castle (54-71% without the swarm). Try `danger_play.gd -- --kinds=pierce,melee`.
- **The swarm**: waves 9, 14, 22, 29, 34, 39, 44, 49 of realm 1, from wave 4 in later realms (`at()`; never with a boss, mid-boss, Dread, giant). Mid-wave horn, then quick
  beasts in 5 s. Size = what he really kills a second (`power()`: best 6 s without overdrive, or his towers' dps) x HOLD x `k`. If the first front melts far out, up to two more come.
  `k` learns from each one (`_broken`) and is saved with the run (`run.swarm`). First swarms (`_green()`: realm 1 below wave 20, others below 10) are half as strong.
- **Fair**: the strongest tower's overdrive is filled to 70 and the wave has a use of it; that tower glows and pings. `spare()`: past 25% of the castle (15% for the first ones), and once it is below 60%, their blows weaken,
  so one swarm alone does not end a run. Half of what they broke is mended, and it pays 25% of the last wave's gold. The siege director leaves their harm and depth out of its count.
- **The hunt**: some foes leave the road for him, on foot or in the tower he sits in (which they claw), in swarms and, 1-3 leaders, in ordinary waves (6+ in realm 1, 3+ later; not in surges). Leaders rear
  for half a second, then ram: 22% of his health, answerable by dodge, guard or parry. Off the road a foe stands at `em_x/em_z` with `em_t` 0 and `em_d` 1e6 (a split child's burst place), which
  the C++ passes honour, so `native/` is untouched. `_back()` puts it on the nearest road place. A leader is tough by `dmg_taken_mul`, not `hp_mul` (blows grow with life), and tires at the wall or after 28 s (`TIRE`).
  Most guns can't point at a foe close under them: after 7-11 s of clawing it runs on to the castle for good (`CLAW_T`), and no hunt outlasts 42 s, so every wave ends (`danger_play.gd --ends=150`).
- **The ring** (second round, Dec 30): a leader first runs round him (`_circle`, `RING`): the first between him and the castle, the next to either side; then they rear and rush one after another,
  0.35 s apart, so each can be dodged. One that rears behind his back says "Behind you!" (Bus "behind", at most every 9 s). A crowd that holds him strikes softer the bigger it is.
  A gunner who backs away and rolls (`danger_play.gd --line=minigun --out=25 --dodge`): felled in 4 of 18 swarms in realms 3 and 6 (not measured the same way before the ring); most of the others end nearly unhurt.
- First swarms: one overdrive breaks them for good (`OD_SOFT_1`, `_soften`, `spare`): realm 1 wave 9 costs 42% of the castle without, 9-23% with it.
- Co-op: a friend's overdrive counts too (ask "od", `od_friend`).
- Not in Rival Castles, Trials, the title. Co-op: the host sends swarms and tells the guest; no hunt there yet.
- **Overdrive breaks it**: while one runs, the swarm takes 2.5 times the harm from everything (`OD_SOFT`, `_soften`). **It tires**: once 40 s old each takes ever more harm (`TIRE_ALL`), so no siege of minutes.
- Measured with `tests/danger_play.gd` (a player with human turning speed and sway; `--perfect` without) after towers learned to hit foes off their road (off_road_test; HOLD went 18 -> 65 for it).
  Castle lost to the swarm, realm 3 waves 22, 34 and realm 6 wave 29, three seeds each: seated without overdrive 48% on average (16-62), with it 25% (6-49), on foot 37% (20-48). Longest wave 113 s.
  Single seeds vary a lot; `k` evens it out over a run. Shots lead a running hunter (`drift()`, Combat.lead). Troops' archers (C++ lead) still miss foes off the road.
- Tests: `tests/swarm_test.gd` (SWARM PASS; `--out=DIR` pictures).

## Omens: removed (Dec 31, 2026, Noah: "i dont like the bad omen decisions. get rid of those")
The two cards in the break before waves 7, 17, 27 ... and all they did are gone (Dec 24 to 31; last on godot at f315da8a). Don't bring back choices between waves that make the next ones worse.
- An old save with `run.omen` still loads: the key is ignored and the wave is an ordinary one. Test: `tests/old_omen_save_test.gd`.
- What was `KsOmenNow` is now `KsTrialNow` (`scripts/net/trial_now.gd`): only a Trial's rule uses it (tower rate, gold, blows on the castle).
- Co-op version (`KsCoop.PROTO`) is 6: both PCs need the same build.
- `ask` on Game.feats, dares and gold_ram lets them run in a battle the bot builds; captain_campaign sets it (before Dec 24, 09:30 its runs held none of them).

## The second 100: battle screen (items 1-17, thread "Fix 100 more tacky things", Dec 23, 2026)
List: https://claude.ai/artifact/EYnnkgxtLLQFd1wuKcYuQr (ticked when in godot). Pictures: project files port/world2/battle/.
- scripts/ui/paint.gd draws the HUD's plates, framed bars, ribbons and gems from coloured quads (no textures). `Kit.on_world(c)` puts a soft dark
  plate under text on the 3D view; no outlines any more (they hollowed the thin letters). `on_world(c, false)`: it already lies on a plate or panel.
- One castle bar: the strip at the top, jade, red only under 35%. The vitals keep a hidden castle row, only for its hit pulse.
- Boss bars: scripts/hud/boss_bar.gd. Who has one is looked up every sixth frame. A giant is named by its coming banner, then by its bar.
- **No bar on foes that die in one hit** (Noah, Dec 31): `Hud.one_hit` compares a foe's full life and armour with `CapArms.plain_hit`, one ordinary hit of the weapon in his
  hand (weakest cut of the chain, one arrow, one minigun round, a blast at its rim; no luck, no aim bonus). Bosses, titans, warlords, brutes, hunters and mantlets keep
  theirs. It is always his own weapon: while he leads an automaton `is_melee()`, `twin()` and `melee_line()` speak of the automaton's, so `plain_hit` must not ask them (that froze the game).
  A new weapon or a changed chain: `tests/one_hit_test.gd` checks with real blows, every line and form, that whatever has no bar dies of the first one.
- Foe bars are one picture (assets/ui/hud/foe_bar.png), hearts and switches SVGs: all from tools/ui/hud_art.py. Load them with load(), not preload:
  an autoload that preloads a picture not yet imported doesn't compile on the first start.
- The three fonts got their own long vowels (tools/ui/font_macrons.py). The tower bar's numbers are the plots' keys (they were the order of building: wrong keys).
- Measured with 400 hurt foes, headless: HUD step + foe bars 1.69 ms a frame, 1.86 before.
- Pictures: tests/hud_shots.gd (vulkan; --size=3840x2160, --only=foot,wave,fight,giant,break,tower,castle,menu,pause).
- Known, older than this work: tests/glitch_hunt.gd --realm=12 --wave=48 --lv=80 --seed=6 finds the captain jumping 1-1.7 m in one step (6 of 6 runs
  on godot a2686ab), and --realm=8 --wave=35 now and then a dodge under a steep slope.

## The second 100: castle, buildings, birds (items 39, 80-98, same thread, Dec 23, 2026)
Pictures: project files port/world2/castle/.
- **Castle light**: shaders/ks_castle_holes.gdshader finds the panes by colour (#120d0b, rough 0.9) and lights them like oiled paper with lamps behind (`lamp`,
  per realm in castle_view.gd LAMP): rooms differ, the light breathes, now and then a shape walks past. The stage files are untouched.
- **Life round the castle**: castle_view.gd `_liven`: smoke over the forge (ks_hearth.gdshader) and pigeons that leave the roof and come back. scripts/world/birds.gd
  (KsBirds, one MultiMesh a flock, moved in the shader) also flies a far flock over every realm. Off on Low and Lite (World.set_tier).
- **Buildings** (tools/world/scenery.gd): thatch in courses, round tiles laid down the slope (`rolls`), shoji with lower boards and lamps, mud walls that crumble in heaps
  with laths showing, singed ropes in the fire realms. Homes in the Fallen City stand in the same streets as their ruins (COUNTRY in world.gd).
- **Towers**: round roof ends and lanterns with a glowing belly (tower_kit.js); no moss on plots in the fire realms (`v_wet` in ks_tower.gdshaderinc).

## The second 100: menus and campaign map (items 18-31, same thread, Dec 23, 2026)
Pictures: project files port/world2/menus/.
- **scripts/ui/frame.gd** (`Kit.Frame`) draws every button and big menu frame sharp at any size: `Frame.button(top, foot, edge, glow, sunk, fittings)` and
  `Frame.menu(edge, gem)`. It is a StyleBox: use it with add_theme_stylebox_override. Small cards inside a menu still use Kit._box / Up.box.
- **scripts/ui/results.gd**: Victory and Defeat over the whole screen: `head`, `crests`, `numbers` (count up), `growth`, `buttons`; UI.victory / UI.defeat decide the facts.
- **The end of the country** (`World.PLAY.roam`, 160 m: the captain can go no farther): foes beyond it are not pinned by him (`CapBlock.update`), a
  knock does nothing within 2 m of it (`Combat.knock`) and a fling comes down inside it (`CapArt.fling`; one already beyond is not flung at all and walks on in), so they stay within his reach. Before, an
  armoured ushi stood behind the edge for minutes and took about a quarter of his blows. `tests/edge_fight_test.gd`.
- **Nothing hides the captain** (`scripts/render/see_past.gd`, a child of Captain; `shaders/ks_see_past.gdshaderinc`): great engines and giants (`ks_mob_big` = `ks_mob.gdshaderinc` + `KS_SEE_PAST`; the horde keeps `ks_mob`, without `discard`), the pieces they fall into (`ks_frac`; a piece the eye is inside of is not drawn) and, while he is near it, the castle (`ks_castle_holes`: walls, fence, braziers, banners, roofs; never what he stands on) dissolve in a cone from the eye to him. Shadows stay. While he fights inside the walls (a breach) the eye stands among the houses, so all of the castle nearer to it than he is dissolves (`clear_in`; pictures: `tests/breach_view_shots.gd`). Not in a close-up, a tower, the keep or the castle's own view. `Warm` draws the giants' shader early. Pictures and check: `tests/see_giant_shots.gd`.
- **A giant he aims at stands whole** (Dec 30): when aiming, the eye is his own and his chest lies below it, so `ks_see_past` counted all that rose above the eye as standing between them: 58-94% of a boss was gone in the aim view, in every mode and down an automaton's sights, and parts of the castle too. What lies on the far side of the eye from him is now always drawn. `tests/aim_giant_test.gd` (`--part=run`: the ten engines in Boss Run; `--part=field`: giants, automaton, castle) counts the missing pixels.
- **Up again after a fall:** `Captain.respawn` uses `out_spot` (as `pop_out` does): 9 m out from the wall, clear of towers; right at the wall the eye had to stand over his hat. Towers that can ascend to TITAN form within 15 s of the first share one line (`hud_events`, `godReady`). Test: `tests/up_again_test.gd`.
- **The red edge tells how hard a blow was** (`vitals.gd`, `force`): a scratch a fifth, a tenth of his life within half a second the whole, at least 0.7 when he is low. It was always the whole, so in a late crowd the screen was red at 99% health. The castle's orange edge follows the same rule. Test: `tests/red_edge_test.gd`.
- **Save & Quit in a break** (or closing the window) keeps the wave just won: `Battle.keep_break` saves the run with that wave, the towers built since, coins at half as the villagers bring them, upgrades taken, relics still out (`run.relics`, laid before the gate again) and owed upgrades (`run.owed`) and an open castle question (`run.ask`, `UI.asking`, asked again). A battle only ever saves into the save it began with (`Battle._save`: import and reset in the pause menu replace it). Before, he went back to the save made as the won wave began, and the castle upgrades of that wave could be won twice. Leaving in a wave still goes back to its start. Test: `tests/break_save_test.gd`.
- **No red after a close-up** (`Hud`, the "cine" loop): bringing the HUD back after a new foe's close-up also faded in the hit flash (`vitals.flash`), so the screen went fully red as if he had been hit. It is left out of that loop now; anything else under `Hud.root` that keeps its own alpha must be too. Test: `tests/after_closeup_test.gd`.
- **What a card changed**: the note after a castle card gives the castle panel's own percents before and after ("Gold +34% → +37%" for a card that says 3%; it used to say +2%, the rise relative to all you had). `Castle.stat_rows`, `pct_step`. The panel's Gold line now holds the tithe and gold cards too. A card's tag is left out when it equals its text. Tests: `tests/card_says_test.gd`, `tests/work_cards_test.gd`.
- **Motes** (`FX.add`, assets/fx/mote.png, Dec 24): one near the eye was a flat pale diamond a hand wide. The picture now has a bright heart and thin points, and the shader keeps a mote under 0.12 of
  its distance (`most` in fx_billboard.gdshaderinc; the other pools have no such limit). The new picture is hand-made: tools/extract/export_fx.js would write V6.2's back. Pictures: tests/mote_shots.gd.
- **"Upgrade all" with too little gold** (Dec 24): the button and G upgrade as many towers as the gold reaches, the weakest first ("Upgrade 6 of 9"; `Towers.bulk("reach")`). Before, G said
  "Needs 8,940 gold" with 8,000 in hand, four waves in a row. Test: tests/reach_test.gd.
- **Why a battle was lost** (`UI._res_why`, Dec 24): one row on the defeat screen, only what is true: up to three foes that did the harm (`Battle.hurt_by` from Castle.batter and
  Captain.hurt, `Battle.worst`: an older wave counts 0.4 of the next, a foe needs 30% of the worst one's harm; not saved), gold that would have bought a castle upgrade, gear upgrades the
  Forge would take (`Armory.to_forge`), Weapon Upgrades that reach for a weapon he has (`Arms.can_buy`). A co-op guest sees no foes (the host counts). Test: tests/lost_test.gd (`-- --out=DIR` pictures).
- What a player doesn't have yet is shown as a dark shape (codex, weapons, throwables, charms, relics, gear), never as a padlock with a sentence.
- **The Forge** stands on pictures photographed from meshes: tools/ui/forge_pic.gd (needs vulkan) makes assets/ui/forge/smithy.webp and hammer.webp.
- **Map**: tools/ui/campaign_map.py paints mountains (`massif`), rivers (`river`) and the fire mountain. The road winds by one sum that is written twice:
  there and in KsCampaign._wind. Change both.
- Pictures of every menu: tests/ui_shots.gd (--size=WxH, --only=victory,defeat,pause,codex,charms,weapons,forge,campaign,...).
- Entering a realm shows its own picture over the whole screen (KsLoading.realm, Game.loading_card) while it is built, then lifts it away.
  Test, in a window: `tests/realm_card_test.gd -- --loading` (REALM CARD PASS).

## The second 100: land, water, plants, sky
- **The jungle's horizon**: low hills (half the ring's points) with 20 families of limestone towers standing in them (`peaks.gd _karst`: pale cliffs, woods painted
  on crowns and ledges as low land). `peaks.gd -- --only=<region>` rebuilds one ring.
- **Open: the thin dark line along the foot of the hills** (the ink of a hill's own crest). It goes away when `ks_ground` marks its pixels (`stencil_mode write, compare_always, 1;`,
  `render_priority` 1) and `ink.gdshader` skips them (`stencil_mode read, compare_not_equal, 1;`): commit 93557ae. Left out: 8% dearer in software Vulkan (645 to 700 ms) and never
  timed on a real card, where a stencil write is normally close to free. Time it on one, then put it in.
- **Compatibility renderer**: a MultiMesh with custom data but no `use_colors` gets the custom data multiplied into `COLOR`. This made the meadow black and
  white there. The meadow keeps its blade data in UV2, the birds send white; a new instanced shader that reads `COLOR` must do one or the other.
- **Boulders** (`tools/world/scenery.gd _rock`): four builds (split, bedded, leaning slab, shelf) about the same round as before, solid as drawn (see "Stones are as solid as they are drawn"); beds, cracks, lichen are `ks_rock`'s.
- **Water** (`ks_water`): ponds know their radius (UV2.y) and carry five carp drawn in the shader (spring, autumn, jungle), mirror dark banks low down (`bank_col`),
  no white rim. Lava = two sizes of crust plates with fire in the gaps. Ice = few cracks of very different width.
- **Ground** (`ks_ground`): earth frays into turf, puddles with soaked margins, shingle only round `ponds[6]`, furrows in the raked court, ash drifts in the fire realms,
  uneven beds on cliffs, `woods`/`wood2` = the forests on the far grids (`World.WOODS`). `World._gather()` draws far trees, ferns and tall grass together into groves
  and drifts BEFORE KsSolids reads them.
- **Plants** (`tools/world/flora.gd`, `leaf_tex.py`): the leaf atlas is now 4 x 3 cells (1024 x 768; a cell is 1/4 x 1/3; `meadow.gd` and both shaders know it). `_flower` = one per realm.
  Plants lower than his knee no longer thin out into dots (`see`).
- **Sky** (`ks_sky`): the high layer lies on a lower dome (nothing rushes out of one point) and curves; the heaped clouds take their light from a blurred copy; fire realms light their smoke from below.
- **Clouds redone** (Jan 1, 2027; Noah: "these need work", the high layer was one 1024 px tile magnified ~15 times at 4K, so it blurred into blotches). Both kinds of cloud are now pictures of
  real blocks of cloud, grown from billows, lit from several sides and looked at once, offline: `cloud_bank.png` (round the horizon, `tools/world/cloud_bank_tex.py`) and `cloud_deck.png` (overhead, seen
  from below, `cloud_deck_tex.py`), both under a minute each. RG = how much brighter with the sun to the right / high (bank) or right / down in the picture (deck), B = light from any side, A = cloud; the shader adds the realm's
  sun to that. `cloud_wisps.png` (`cloud_wisps_tex.py`) is ice drawn out by the wind, above both. `clouds.png` is now only noise (edges, weather, moon, stars, chimney smoke).
  These three are imported **VRAM uncompressed** (mode 3): BC7 showed as 4x4 blocks on the clouds at 4K, and lossless took 200 ms to unpack at a battle's start (now ~14 ms). 50 MB of video memory.
  Per realm: `World.SKY` (size, how much stays clear, softness, wisps). Distance mixes in the bare sky (`far`), never what lies behind, or the clouds overhead show through those on the horizon.
  Look at every sky in a minute: `tests/sky_shot.gd -- --maps=0,1,2,3,4,10 --views=up,ahead,over,sun` (`--cost` times it). Cost: fewer texture reads a pixel than before; 1/4 of the old time in the cloud's software renderer (which
  reads BC7 slowly, so less on a real card). Not timed on the RTX 3060 Ti.
- **Ruined walls** (`scenery.gd wall`): random bites, crumbling edges, clay core and bamboo lattice above the plaster.
- **CapShadow**: a faint pool plus a dark spot under each foot that fades as it lifts.
- **Realm pictures**: `realm_N.webp` 960 wide (cards), `view_N.webp` 1920 wide (loading card, lossy import). Reshoot after land or sky changes: `visual_tour.gd -- --views=castle --size=1920x1080`.
- Rivers: `ks_water` lets spits of mud through where the bed is shallow, small stones are round below (`stone()`'s `low`), tall grass leans over the edge (`_dress_shores`). The court's kerb stones differ in width, some sunk.
- **A tower rises** (`Towers._up_pose`): the old body sinks whole, the new one is screwed up out of the plot, stops at `UP_STOP` and shivers; nothing is stretched. The gold number runs up to the purse, 20 times a second.
- **If it ever feels slow at 4K, trim the plants near the camera first** (`_grass()` in `flora.gd`: plumes and stalks per clump). Not measured on the RTX 3060 Ti.
  400 foes, 16 towers, realm 9: 2631k triangles (before 2622k), shadows 3744k (3691k).
- Snow on the firs: atlas cell SNOW (9), a soft pillow per bough. Snowy boulders shade blue toward their sides.
- Cost, software Vulkan 640x360, realm 1: field 678 ms (before 677), pond 761 (855); picture +41k triangles of 920k.

## Testing
- `tests/sfx_size_test.gd`: a sound's `size` may be a class ("XL") or a number. With the relic Raijin's Drum the number raised a script error every 15 s of a wave (Dec 24).
- Headless: `godot --headless --path . --script tests/smoke_test.gd` (prints SMOKE PASS / FAIL).
- Screenshot: `godot --path . --script tests/shots.gd -- --out=shots` (cloud: `xvfb-run ... --rendering-driver opengl3`, or Forward+
  with `--rendering-driver vulkan` after `sudo apt-get install -y mesa-vulkan-drivers`: the real look, see FX section).
- Live (Noah's PC): Ziva's MCP tools run the game, send input, screenshot it and read errors.
- Run tests one at a time.

## Upgrade menus redesigned (Dec 22-23, 2026)
Noah: "the menus for upgrades are very well thought through/pretty". Every menu where something is upgraded now answers the same four questions in the
same places: what it is (tinted symbol, left), what changes (now > after, gold; red when worse), what it costs (button, right: gold if payable, dark with
"40 more" and a filling line if not), what comes next (a dim line or bar).
- **`scripts/ui/up.gd`** (preload as `Up`): the shared pieces: `box`, `emblem`, `diff`, `buy`, `act`, `next_bar`, `purse`, `title`, `merge` (two shop lines into
  "+15% > +20% castle health"). Use them for any new upgrade menu. Never name a static func `wrap` (a builtin wins): the wrapping label is `para`.
- **Tower panel / U menu** (`tower_ui.gd render_panel`): next form, one upgrade with real numbers (`up_lines`), repair when hurt, TITAN, aim, orders, "Change its path".
  `form_vals` / `compare` give the numbers on the form and vow cards; ui_test checks that every promise comes true. Numbers are the tower's own, without the
  captain's bonus inside it. In the U menu G, R, T and O work now (before, the key caps were drawn but did nothing).
- **Cards** (`UI.choice`): `stats` and `then` (symbols of what it grows into) are optional; the castle's ascension cards use the same card.
- **Castle menu** (`Hud.castle_panel`): Upgrade all first (meta a = "upall", the castle lesson needs it) and **G** does it, so E, G, E is in, all up, out. The panel stands on
  the minimap and grows up. Auto-skip is only by the drum (J). It is redrawn when a price becomes payable, at most 4 times a second, never under a pressed mouse button.
- **Castle Upgrades (O)**: only the next hidden line of a column shows, with what opens it. Redraws keep the scroll, do not fade, and keep the bought line focused (Space buys again).
- **Gear (U), Forge, Weapons (I)**: gear is a row a piece (level, numbers, next ability, Forge); the forge says what strikes are for.
- `UI.overlay` draws a menu smaller when it would not fit (Interface size up to 1.6); `still` = redraw without the fade.
- Pictures of all of them: `tests/upgrade_shots.gd` (`--size=3840x2160`, `--only=...`).
- Dec 23: while any menu is open the selection panel and the minimap are clear (`Hud.menu_over`, called by `UI.overlay`/`UI.clear`); before, they showed through a menu while it faded in.

## Cards never say a thing twice (Dec 30, 2026, thread "Fix repeated text on upgrade cards")
- A choice card has two lines: the tag gives the numbers, the line under it says something the tag does not (how it works, what a higher level adds).
- Castle cards take the second line from `CastleCards.MORE` (V6.2's tips in data/ repeat the tag; they stay for the castle panel and the banners, where they
  stand alone). Works: `Castle.WORKS[id].tag` / `.desc`. Tower cards: `CARD_SAYS` in tower_ui.gd says what a form is good at.
- `tests/card_text_test.gd` reads every card at every level and fails on repeats (`-- --list` prints them all). A new card needs both lines.

## What is being upgraded is seen first (thread "Show what I'm upgrading first", Dec 30, 2026)
Noah: "make sure the camera pans over to the tower before I decide on the upgrade, not after", and the same for the castle.
- The cause: a menu pauses the tree, and `Cam` was paused with it, so `show_tower` only moved the view once the card was picked. `Cam`'s late part now runs in a
  pause too (`_late_paused`), but only for a `show_menu` close-up: it starts each frame from `_base` (the view as the captain or the tower left it).
- **`Cam.show_menu(t, free)`**: 0.6 s to a side from which neither the castle, another tower nor a hill hides it (`_clear_side`), then a slow sway. `t` is a Tower or `Cam.THE_CASTLE`.
  Distance from `Tower.tall()` (the real mesh height: guns stand far above topY). `Cam.end_menu()` / `end_show()` turn back; any other `UI.overlay` does it by itself.
- **Menus stand beside it**: `UI.overlay(..., beside, wait)` puts the panel on the right (at most `BESIDE` of the width) and darkens only that side. Tower menu (U), form cards,
  vows, reset: `tower_ui._focus(t)`. Castle Upgrades (O, now 2 x 2 columns), ascension cards, works, keep weapon, keep tiers, switch: `tower_ui.castle_first()`.
  Pass what they return as `UI.choice`'s `extra`. Cards fade in, and can be picked, only once the view is there (0.45 s; at once if it is there already).
- After a castle choice the view stays 2 s while the part rises (`castle_done`; any key after 1 s cuts it), but only in a break; with foes on the field he has it back at once.
  A tower's rebuild is held as before, now in the middle of the screen, and it stands whole (`Tower.show_whole`: no see-through hole when he is inside it).
- **Shooting when the cards open** (Noah, Dec 30: hands and twin miniguns stayed before the tower). His first-person hands hang on the camera, so `Cam.update_show` tells
  `Captain.view_away(k)` and `Keep.view_away(k)` how far the view is gone, in a pause too: hands and gun sink away, his body stands there, an automaton gets its head back,
  the keep's crosshair and scope go. Also in a foe's close-up. `Hud.menu_over` hides the threat arrows. Anything new that hangs on the camera or marks where he looks must do the same.
- `Cam.view_off()`: true from the opening until the view is home (not in a foe's close-up). Meanwhile nothing shoots (`Captain._hush`, Possess, Keep): the trigger counts as let go,
  a drawn spear is lowered, a half-made salvo lock forgotten. Aim stays held. If the button is still down when the view is home, he fires on; else he is still.
  Test: `tests/fire_menu_test.gd -- --part=foot|auto|tower|keep|nest` (nest: shoulder rockets due after his body was swapped in a pause; any SCRIPT ERROR is a fail; real mouse button events, every ranged weapon, automaton and kind of tower; `--only=`, `--out=`).
- GDScript trap: after `if a: if b: x` on one line, an `elif`/`else` below belongs to the INNER if.
- Tests: `tests/tower_first_test.gd -- --part=towers|castle|late` (headless, 20 s; pictures with `--out=`, `--ui=1.6`); play_input waits 0.6 s before it picks a card.

## A choice that comes up by itself waits before it can be picked (Noah, Jan 2, 2027: "sometimes i click without seeing what i am clicking")
- `UI.READ` = 0.65 s, real time at any game speed, from the moment the cards start to show (after the view's way to the tower). Until then the cards are darker and a clear
  layer (`UI._hold_off`) takes every click; number keys and the focused card wait too. Then they light up. A press begun before never picks. Esc ("decide later") works at once.
- Pass `"pop": true` in `UI.choice`'s `extra` for anything that comes up in a fight without being asked for: tower cards and vows from `tower_ui._process`, ascension cards, works,
  keep weapon, keep tiers, Boss Run cards. What he opens himself (U, E, Deal again, Switch build) is not slowed down. `Results.buttons` has the same wait: its buttons could be pressed unseen.
- Test: `tests/pop_wait_test.gd` (headless, 25 s; `-- --speed=3`; `-- --real` with xdotool). Before: picked 18 ms after the cards showed. Tests that pick a castle card wait 1.4 s.

## Rival Castles and two players (thread "Try out multiplayer and new modes", Dec 23, 2026)
Noah chose: Rival Castles first (title-screen button, then a menu to play a friend), then co-op. The button plays the computer (`KsNet.play_rival`).
"Play a friend" (`lobby.gd`) hosts or joins; a port opens only then. In a friend match nothing stops the time (`KsNet.shared()`), both clocks are kept together, and `PROTO` must be raised when messages or match numbers change. Test: `tools/net/rival_friend.sh`. `KsNet.co` and `KsNet.rival` are null everywhere else.
- **The campaign's save** is laid aside for a match (`KsRival.begin` / `leave`, reached through `Game.to_title`); only settings changed in the pause menu come back with him.
  `tests/rival_title_test.gd` proves it on a real save file; give it a HOME of its own.
- What a new player sees: the rules stand over the choice of rival (`KsRival.RULES`), the first match gives two hints (`KsRivalHud._hint`), a match opens with the two castles face to face (`face_off`), a pack on its way counts down on its own card, the end uses the campaign's result screen with the course of both castles. The one thing a match writes into his own save is `Save.data.rival` = {n: matches, best: {rival: seconds}} (`KsRival._keep`).
- Co-op: the ally's life is a row in `vitals.gd`, his place a green dot on the radar; the friend's result screen leaves out the crests and the castle, which are the host's.
- **Same steps on both machines (lockstep) is ruled out**: two runs with one seed drift apart within 5-10 s, even on one machine with equal steps
  (`tests/net_step_test.gd`). So one copy decides and the other follows, or each plays its own field.
- **Rival Castles** (`scripts/net/rival*.gd`): each player has a field of their own; gold buys tower strength or a pack of foes for the rival, and every pack raises
  the sender's pay; first castle to fall loses. `-- --rival=alone [--skill=0.75|1|1.2]` (the computer, `KsRivalBot`, plays on paper), `--rival=host`,
  `--rival=join:ADDRESS`. X, C, N send. All numbers are in `rival_rules.gd`. The campaign's save is laid aside as in Developer Mode.
  Balance (on the merged game of Dec 23, 17:00): against the even computer mixed won 2 of 6, only packs 3 of 6, only towers 1 of 4; easy lost 6 of 6, hard won 6 of 6. Changes to towers or waves shift it: play it again; the field is held near 400 foes. `tests/rival_match.gd` (whole matches without a picture, 1-2 min each), `tools/net/rival_pair.sh` (two copies), pictures `tests/rival_shots.gd`.
- **Co-op, "Fight Together"** (`coop.gd`, `mate.gd`): two captains, one castle. `-- --coop=host`, `-- --coop=join:ADDRESS`. The host decides who is born, dies and where; the guest runs the
  same steps in between and is pulled right 15 times a second. 415 foes: about 0.4 Mbit/s, foes 0.25 m from their true place (median). `tools/net/coop.sh DIR`.
  From the title: the host plays the campaign on and the friend drops in at any time, follows into the next battle, or waits while the host is at the title (`KsLobby`, `KsNet.play_coop`).
  A tower or the keep the friend is in: his copy fires and sends the hits, the host's own one fires for show (`Tower.guest_in`). Boss blows (`Bosses.g_swing`, `kage_swing`, the quake) start by the
  host's dice on both sides (`KsCoop.boss_move`); the four engine bosses' moves and every seal go through `Bosses._act` (`KsCoop.boss_act`), towers named by plot: add a move in `Bosses.act`, never roll dice there. A menu that stops the time stops it for both. The guest plays on a copy of his save; `EARNED` goes back
  into his own, his campaign does not change. Raise `KsCoop.PROTO` when messages change. Tests: `T=coop_towers_test tools/net/coop_menu.sh DIR` (every kind of tower, won and lost together), `tools/net/coop_menu.sh` (`ARGS="--lag=120 --loss=10"`), `T=coop_bosses_test` (engine moves, seals, joining late, earnings on the disk: `KsCoop._bank_tick`, every 5 s), `tools/net/coop.sh DIR`.
  Never played between two real machines.
- Line: ENet through Godot's own multiplayer (`net_link.gd`), port 27531, one file to swap for Steam's peer. `--lag`, `--loss` make a bad line for tests.
- Software Vulkan draws every frame even with `render_loop_enabled = false`; `root.disable_3d = true` between pictures is what makes picture tests quick (10 min to 80 s).

## Promises the game did not keep (Dec 24, 2026, thread "Find ways to make the game more fun")
- Every gear ability, relic, castle card, castle work, shop row, keep tier, weapon stage, throwable and vow was read against the code that runs it. Broken, and mended:
  - Lost in the port: the Great Cannon's tier III "Rockets burst into bomblets" (`Keep.fire`: `cluster`); thrown stars and rings, and the ninja automaton's, did not
    spin (`Combat.fire` reads `spin_v`, they passed `spinV`; `end_blast` likewise). Keys of a shot are snake_case: a wrong one is dropped without a word.
  - Never written, not even in V6.2: the Vow of One Shot's sure criticals. Now on any foe below half its health (`Tower.snipe_hit`).
  - Wrong words, changed to what happens (data/gear_abil.json, gear_line.json, vows.json): Flame Wave, Twin Waves, Dragon's Breath (Noah had the fireballs taken out in V6.2),
    vows boukoku (1.6x the radius, not twice), shouten (there are no shields), haritsuke (nothing is carried along). `tools/extract` would bring the old words back.
- `tests/promises_test.gd` checks the first three. `tests/gear_words_test.gd` plays the same 20 s with and without every gear ability and prints what changed (noisy).
- The black sun's shaders are drawn once while its vow is offered (`KsWarm._draw_sun`), not as the first sun falls.
## The automaton's specials (R), checked against V6.2 (Dec 24)
- The special's name shows again when he uses it. Arrow Rain's splash is 0.6 of the hit, not all of it. The Thunderstorm takes the strongest and the
  nearest foe in turn, not the strongest every time.
- `tests/pilot_special_test.gd` plays the special of all nine live ranged automatons at nine foes: each must say its name and strike.
- The musket's Volley ("your gunners fire with you") has no listener; no form in play carries the musket, so nobody meets it.
## Messages nobody saw (Dec 24)
- Out in the field every toast was hidden (V6.2 showed them on its overview map, which this game does not have). So a refused key gave only a sound: not
  enough gold, too far to leap, locked plot, no overdrive left, an art still cooling; and "cut the iron seal with your blade" was never read.
- `Hud.tell(txt, cls)` shows everywhere, in the field one at a time. `Hud.toast` stays for remarks and is left out in the field. Tell: why a key did
  nothing, a danger, a loss, a level. Everything through `Captain.toast` is told. Longer messages stay longer.
- "The map starts over" was no longer true since a lost realm can go on from its last 10th wave. The hearts' tooltip and the last fall now say which wave
  (`Battle.last_heart_words`), and wave 10, 20, 30... says once that he can start again from there (`checkKept`).
## Sounds without a name (Dec 24)
- Rival Castles ended in silence: `Sfx.play("victory")` names no sound. A match now ends with the campaign's own music (`Music.victory / defeat`).
- `tests/sound_names_test.gd` finds every sound played by a fixed name that is not in the list; run it after adding sounds.

## Save files (Dec 24, 2026, thread "Add multiple save files")
Noah: "add multiple save files", and "make one on my save that is 2/3 way through the game".
- **Six files**, `Save.play / create / copy / rename / erase / look(n)`. File 1 keeps the old name (`karakuri.save.v1.json`), so the save from before is simply file 1 and older
  builds go on with it; 2 to 6 are `karakuri.save.v1.slotN.json`. `karakuri.slot.json` holds the one played last; if it is missing or its file is gone, the first file there is.
- `Save.slot` changes only in `Save._go`: write, flush, then swap, so the worker never writes one campaign into another's file. Nothing changes files while `dev_on` (Developer's World, matches, a friend's battle).
- **Settings belong to the player**: on a change of file the present ones come along. Everything else is the file's own (campaign, captain, gear, story, records of Boss Run and Trials). A new per-player value goes into `settings`.
- The screen: `scripts/ui/saves.gd`, from the button at the title's top right. The file being played can't be erased (Reset progress does that); an erased one stays beside it on the disk as `.erased`.
- **A file that can't be read is never written over** (`load_save`): a whole `.tmp` beside it is used, else a new game goes into an empty place and the title says so (`Save.trouble`); one only held by another program is tried again for a second, and at the next start.
  `sanitize` drops a battle whose map or wave is no number. Names hold plain letters only (KsGlyphs).
- **The title at large interface sizes**: above about 1.1 its menu ran out of the top of the screen and hid Continue. It is now laid out on 1080 lines and drawn smaller where there are fewer.
- **An early call pays once**: `run.begun` is the last wave begun. A run taken up again at the start of a wave it had begun has no early gold or tower XP left; before, Save & Quit in the wave paid it each time.
- **The save two thirds through**: `tools/saves/make_two_thirds.gd` (realm 9 open, captain 80, castle stage 30, sword 46). Upgrades and gear follow what `progress_sim` measures a realm to pay (about 30 Weapon Upgrades,
  4 to 5 upgrades a piece of gear); the castle is `Castle.expected_castle(8)` plus shop levels, which are a guess.
- Tests: `tests/save_files_test.gd` (real files: a HOME of its own), pictures `tests/save_files_shots.gd`.

## One battle kept for every realm (Dec 31, 2026, thread "Return to campaign maps where I left off")
Noah: leave a level after beating it, move on to the next map, come back and continue where it was left (if the castle never fell), or restart it, keeping every castle upgrade.
- **Where**: `SAVE.run` is still the battle played last; `SAVE.runs[map id]` holds the others, laid aside, in the same shape (v4). A realm is never in both. Only `Battle.take_up / _put_run / _drop_run` move them
  (`Game.start_battle` calls `take_up`); read with `Battle.run_of(i)`, the title's Continue with `Battle.last_run()` (the last battle, else the newest one in a realm not yet won). Unfinished realms are kept the same way.
- **A won realm**: `victory()` keeps the battle as its endless waves would begin (`won_run`: `free`), and leaving the victory screen saves it once more with the coins that were still flying (`keep_break`). A defeat drops it; the last-10th-wave rule is as it was.
- **Restart** = `start_battle(i, null)` after a question (`UI.restart_ask`). The old battle goes only as wave 1 begins, so leaving before that loses nothing.
- **The castle belongs to all realms**: a battle taken up again has today's castle, as whole in per cent as it was left (`run.gateMax`). A relic that lay in a kept battle and was found elsewhere since is not laid out again.
- The second between his last heart and the defeat (`Battle.hearts_out`): nothing is saved then, so what was kept before stays (it used to give all three hearts back). Won in that second: he stands
  on one heart and can still lose the endless waves.
- Old saves: nothing to convert; realms won before this have no battle to go back to ("Play again"). New Game+, a save without a castle, Boss Run and a co-op guest's copy start with none.
- Screens: green mark on a realm's wheel, Continue + Restart side by side on its card (a taller card would lie over realm 2), one line on the victory screen. The campaign map also ran off the screen at larger interface sizes (its size stayed 0); fixed.
- Twelve full battles are about 30 kB of save, 1.1 ms to write in the cloud. Known: rank XP of an endless siege is paid when the castle falls, so a restart gives it up (as before). That pay counts the realm's 50 waves again, though the victory paid them
  (realm 1: 880, then 800 for falling in wave 51), the same after Keep going as after coming back, and as in V6.2: `cxpBanked` is written but never read; `cxpPaid` is what `compute_cxp` takes off. Left as it was.
- **A timer belongs to its battle** (`Battle.nth`): the last heart's 1.6 s and the pause before the victory / defeat screen ran on into whatever battle he had opened since, and the first of them could lose a kept
  battle of another realm. Anything new that waits and then ends, wins or shows a battle must compare `nth`.
  Holds for Trials, Boss Run, Rival Castles and co-op as well, going in and coming out (`port/gate/mode_end.gd`; a joining friend: `tests/coop_end_test.gd`, two copies).
- A dread wave's foes were counted once more every time the battle was taken up before it (5, 6, 7, 8 of them): the run now says which wave was counted (`dread.k`).
- Tests: `tests/realm_keep_test.gd` (rules, headless), `tests/realm_keep_shots.gd` (real clicks and pictures, `--scale=1.6`).
- Attacked on real files, Dec 31: `port/gate/kept_attack.gd` (random steps over six files from the two-thirds save; after each one nothing else may have changed) and `endless_attack.gd` (a realm won, left, taken up
  again, then up to wave 203, closed and opened every third wave), both with `-- --real-save --sandbox-home --two=JSON` and a HOME of their own.

## Titans' entrances (Jan 1, 2027, thread "Make titan bosses cinematic and terrifying")
Noah, Dec 31: "each titan level boss needs a different intro. currently they just appear. They should roar in their own individual way and then climb up over a hill ...
cinimatic and horrifying ... bigger, more detailed, scarier, and difficult to defeat." Jan 1, on the list of all: "They are good for now. Do the work that I specified for each of them".
- **The film** (`scripts/bosses/titan_film.gd`, child of FoeIntro, 9.6 s; "Click to skip" shows from 2 s on: before that a click or Space does nothing, a press within 0.5 s of another neither (he may be swinging his sword); Esc always): 2.5 s of an empty ridge with its roar and far steps, 3.6 s of climbing (each has its own
  heaves, tilt and breath in table `T`), a cut to its face for the roar and its name. The fight holds still; the crowd and other bosses are hidden meanwhile. Every real boss
  gets it each time; two at once come one after the other. It needs Settings' close-ups on (so the Developer's World and co-op play without; there the roar sounds at once).
- **The ridge** is looked for in slices of 1.5 ms a frame before it starts (`scouted`): near the boss's road, land that hides it, open sky behind, no tree, house or banner in the
  way. At the end the boss walks on from that ridge. Camera: `Cam.film`, called last in `Cam._late`. Storm: `shaders/fx/titan_dread.gdshader` (things that burn keep their light), warmed by KsWarm.
- **Roars**: `tools/sfx/sounds_foes.py` builds `roar_<id>` for all 15, plus `titanDread` and `titanStep`. Used at the entrance, at each phase, in rage.
- **Roar and picture together**: `cry` in `T` = seconds from the start of a roar to its full force; the roar starts that much before the cut, so it peaks as the mouth opens (`HIT`).
  The music is held at 0.14 meanwhile (`Music.duck`, `Music.unduck` in `finish()`). `rear` in `T`: engines that cannot open a throat lift their front and slam it down with the roar.
- Effects run on while an entrance plays (`FX._filmed`, on real time); before Jan 1, 14:00 UTC they stood frozen in the air like the rest of the held battle.
- **Looks** (all 15, `tools/models/mobs/<id>.js`): new faces (maws with fire behind crooked teeth, heavy brows, tusks, glowing wounds) and trophies of old battles (skulls, stuck spears, torn banners,
  cages, chains) from new helpers in `tools/models/kit.js`: `skullet, stuck, gash, gibbet`. 75k to 125k triangles, with 3 to 9 LODs; the numbers the game reads (`<id>.json`) did not change. In the close-up
  a lamp (`lamp` in `T`: dark iron much, pale bone little; on its own light layer, so it shines on the titan alone) and an outline in the storm's colour (`edge` in the shader) show its shape;
  `side`, `low`, `near` in table `T` place the eye (try others with `titan_film_shots.gd -- --side= --low= --near=`).
- **No merged boss mesh any more**: `Enemies._kind` of a boss is empty (Bosses draws them); KsWarm draws the boss of the next wave once, tiny (`Bosses.tiny`), which took a 22 to 46 ms frame out of the break before it.
- **Real titans on waves 13, 28 and 43** (`Waves.titans_of`, `titan_scale`) in place of ordinary foes blown up; never the realm's own boss of a near wave.
- **Size and strength** (`data/giant.json`): full 1.0 (was 0.8), engines x1.15 to 1.3, `tough` by realm (damage they take x0.9 to 0.56; toughness, not life, because blows grow
  with life), shares and `hpK` up. At rage its roar stops towers within 16 m for 2.5 s. A giant below `full` is a shade: no seal. Measured with danger_play (realm 6 wave 43: fought 27 to 52 s instead of 8).
- Tests: `tests/titan_film_test.gd` (`--part=0..3` side by side), pictures `tests/titan_film_shots.gd`.
- Co-op version 11 (waves and sizes differ). `coop_bosses_test` used to say "young ones twice or missing": the test counted after the host went on and a fallen giant had poured out its young; fixed in the test, the game was right.

## Bosses' own shots (Dec 30, 2026, thread "Give every boss its own projectile")
Noah: "all bosses shoot the same projectile. Make sure each bosses projectile is specialized to them and they have some kind of animation of sending it off so it makes sense and they aren't just
sending it out of their middle." It was Boss Run's far shell: one orange streak from `center` for all ten.
- **scripts/bosses/boss_shots.gd** (`Bosses.Shots`): `FAR` = per boss the kind, how many, the pose, wind / strike / rest, when in the strike it leaves (`rel`), arc, sounds; `FROM` = the point of the moving part it
  leaves from; `LOOK` size and spin; `charge / off / trail / land` = its effects. A boss that shoots something new needs a row in FROM, FAR and LOOK and a `match` line in each effect.
- Crow King iron feathers off both wings, Burning Wheel a small burning wheel shed off its rim, Bull-Demon venom from the mouth, Scorpion the very rock out of its bucket, Raijin a storm orb between his drumsticks,
  Starving Bones a screaming skull in corpse fire from its jaw, Furnace Titan a gob of melt through its door, Hollow Shogun a crescent off his blade, Ankylosaur a volley of its back spikes, Walking Keep a
  demon-faced shell from the gun on its crown (turns, kicks back). In the campaign too: feathers, venom, boulder, lightning (first leaps up from the sticks), the Keep's bombs and the Tesso-Breaker's cannon (a caged white-hot ball).
- `Bosses.throw_shot` = one shot in flight (g_shots, drawn between steps); `Bosses.hurl(e, T, r, aim, hit)` = wind-up + shot for somebody far off, only Boss Run uses it. A stun breaks the wind-up. Rhythm, ring time, reach and
  damage are the old ones (every 2.6 s, 1 s ring, 3.6 m, 34%): a captain who keeps away without dodging was hit by 296 of 448, before 309 of 482. Bosses that only strike close in the campaign (the Long Shadow, Rokurokubi, Kanehebi, Hour Bell...) still throw nothing there.
- Models: tools/models/build_boss_shots.js -> assets/models/boss_shots (1 MB); warmed with their boss (KsWarm._shot). They are MultiMeshes of one, so they use the towers' shots' shader.
- Test and pictures: tests/boss_shots_test.gd (`-- --out=DIR` under vulkan: a row a boss).

## Balls of fire and lightning (Dec 30, 2026, thread "Make automatons throw real fire and lightning")
- Noah: a thrown fire ball "should be a ball of real looking fire", an electric one "a raging ball of thunder bolts" (they were smooth, shiny balls).
- `KsBall` (scripts/fx/fx_ball.gd) + `shaders/fx/fx_ball.gdshader(inc)`: fireball, orb (spirit fire), zapball (lightning), void, blood. Combat draws them as before, one MultiMesh a kind
  (`Combat._mesh_for`), but the mesh is a quad and the shader makes the ball from its transform alone: place, size, +Z = flight (the tail). No model, no glow sprite, no C++ change.
  The colours of fire are the shared `ks_flame.gdshaderinc` (the towers' flames use it too): change the look of fire there, once.
- Lightning is a `look` on an orb: the Vow of Ball Lightning (`Units.unit_shoot`, "zapball"). A new kind of ball: a row in `KsBall.OF` and a school in the shader.
- In the hands: the pilot's two (`CapPA.PX`, the modelled flame is hidden; they shrink while he aims, or they hide the foe: tests/pilot_view.gd) and the squads'
  (`KsHordeMesh.hands`: one extra draw a kind, fed the very rows the near bodies are drawn with, so no man is looped over). Where they sit: data/hand_balls.json, made by
  `tools/models/hand_balls.gd`: run it again after re-exporting any mage or spell automaton. Far bodies keep the modelled flame.
- Scraps of flame thrown off a flying ball stream back along its way (fx_billboard.gdshaderinc, FX_FIRE); they used to stand upright like a row of candles.
- `assets/fx/flow.png` (tools/fx/fx_tex.py flow) repeats; the shader's clock wraps at 64 s, so scrolling speeds must be whole multiples of 1/64.
- Test: tests/balls_test.gd (`--cost` under vulkan: 40 near balls add about 15% to a frame of the software renderer; not timed on the RTX 3060 Ti).

## Boss Run (Dec 24, 2026, thread "Find ways to make the game more fun")
A short solo mode on the title screen (`scripts/net/boss_run.gd` = `KsBossRun`, `scripts/hud/boss_run_hud.gd`): the ten great engines one after another on realm 1's field, 5 to 8 minutes.
- It extends `KsRival` and stands in `KsNet.rival`, so what holds for a match holds for it: the campaign's save is laid aside, no feats, dares, ram, build rights or endless. His own level, weapons
  and gear, a castle of stage 1, no keep to sit in. No gold, loot or experience, because nothing could be kept: only `SAVE.bossrun` {n, reach, time, clean} comes back.
- An engine's life = `SECS[i]` x what his arm does in a second as the run begins (`power()`: dmg_base x a table of weapon levels; redo `LINES` after rebalancing weapons with `tests/arms_power.gd`).
  Engines' blows are shares of his health already, and armour under 150 is made up for: a new captain, a middling one and a very strong one take about the same time.
- Between engines: 25% health, then one of three cards (`CARDS`; powers lent through `Armory.boons`, which sit on top of the gear's). Health back is offered when he lacks 10%. The clock rests.
- Farther than 11 m from an engine he is shelled (`SHELL`, `_far`): a ring where he is going, a second to get aside. Without it a bow went through untouched. The castle has 5 x its life (`WALL`, `Castle.max_hp`):
  with 160 two runs in four ended at the gate without a fall.
- Three falls or a fallen castle end it. An engine beaten without a fall earns its heart (`clean`, a bit each, all runs together). Again starts at once.
- It opens when the first realm is won (`KsBossRun.open`; it stays open through New Game+). Engines he never met, in the campaign or in a run, stand as question marks (`met`). As an engine comes, one line says how it strikes
  and the way out (`TELLS`), until he has broken it once in a run. The cards have pictures of their own (`assets/ui/icons/br_*.svg`).
- Simulated (`tests/boss_run_test.gd -- --case=new|mid|high --main=.. --dodge=0..1 --seed=`): never dodging loses at the second; dodging 6 blows in 10 gets to the 3rd, 9th and through; 9 in 10 wins in
  5:20 to 11:00 (a timid sword is the slowest). Pictures: `tests/boss_run_shots.gd`. Nobody has played it by hand yet.

## Trials (Dec 24, 2026, thread "Find ways to make the game more fun")
- Every realm he has won keeps one short battle with a rule of its own (`KsTrial.TRIALS` in scripts/net/trial.gd): six waves, a warlord in the last, a lent weapon,
  about 4 to 6 minutes. Opened from the realm's card on the campaign map (`KsCampaign._trial`); a first win pays a Weapon Upgrade (`PAY`, three for the last realm).
- It extends KsRival like Boss Run: the campaign's save is laid aside, only `SAVE.trials[id] {won, time}` and the pay come back. Everybody brings captain level 15, the
  same castle and a weapon of the same strength (`ARM`), so a trial never gets easy with his level. No loot, no castle growth, no finds in it. `KsTrialNow` holds its towers' rate, gold and wall.
- `hard` in a rule is the life of all its foes: it is what makes the twelve fair. After changes to towers, waves or weapons replay them:
  `godot --headless --fixed-fps 60 --path . --script tests/trial_test.gd -- --trial=1..12 --seed=1 [--check]` (`--check` also proves record, pay and save).
  The test captain is a middling one: he wins 1, 2, 3, 5, 6, 7, 8, 11 and about every second time 4, 9, 10, 12. Pictures: tests/trial_shots.gd.

## Played with keys and mouse: waves 1 to 20 (Dec 24, 2026)
- A relic he carries is home as soon as he goes into the castle with E; before, only walking up to the wall counted (`Loot._captain_pickups`).
- Wall sections that fall within 20 s share one "The wall is breached" title (`Walls.open`, `s_told`).
- `Hud._make_room`: a title stands under the boss bars, the goal line and a told message, never on them; the small key hint stands over the drum's button.
- Test with pictures: `tests/relic_home_test.gd` (`-- --out=DIR`).
- Space at the anvil opened another Forge on top of the first: the button he had clicked still held the keys. The Forge now takes the focus away (`Forge._start`).
- Closing the Forge with Esc or Space was a script error (it asked its viewport after it had left the tree), which stops a game started from the editor. Mark a key as handled
  before anything that may take the node away. `tests/forge_keys_test.gd`.
- The Forge keeps one speed at x1, x2 and x3 (Dec 30): its spark, sparks and hammer run on real time (`delta / Engine.time_scale`, tweens with
  `set_ignore_time_scale`); the battle's speed is untouched. Any other timed mini-game must do the same. `tests/forge_speed_test.gd`.
- Trebuchets, mortars and turrets on the castle wall stood between the eye and the captain beside the castle: `Castle._clear_view` leaves only their shadow while they are in the way. New tall pieces on the wall need `set_meta("tall", true)` (`tests/wall_view_test.gd`).
- **Close-ups looked from inside houses, and a found weapon rose inside boulders**: "weapon found" put the find 2.2 m before him whatever stood there. `FoeIntro.find_way` takes the nearest way with free
  ground (stones, houses, towers, the castle's wall and ring) and he turns to it. `Cam._clear_arc` now looks every 5 degrees round the circle (six angles let houses slip through), counts an eye inside
  a house as worse than something in between, and a close-up cuts instead of gliding through a tower, house or boulder (`_through`). Not out of water or lava either.
  While he is in the castle a find waits (`FoeIntro._in_castle`) and rises when he steps out; if the next wave is called before the scene could play, it is his at once without it.
  Deep among tall stones (realm 12's basalt fields), where no eye can see it, it waits too until he steps out (`FoeIntro._in_sight`).
  Test: `tests/find_place_test.gd` (finds, the castle, and foes behind houses).
- **The fallen warden's heart was circled through the castle, towers and boulders** (21 of 48 tries partly hidden): `HeartBoss._closeup` now gives `show_spot` its `secs`, so `_clear_arc` picks a free circle. Test: `tests/heart_view_test.gd`. Its heart is a domed, glossy ruby with its own lamp in the shader (`shaders/ks_heart.gdshader`, unshaded), so it is round against the light in realm 12 too. Its shaders (and its shards') are compiled as the battle loads (`warm.gd` `_draw_new`), not at its first sight.
- **A new battle starts clean**: `FX.clear` left out `Frac`, so broken foes of the last battle lay on in the next one for some seconds and its first wave could wait for its giants. The captain too: full pouch, war call and last stand ready (`Captain.spawn`). Test: `tests/battle_fresh_test.gd`.
- **The bar at the top slid away under fire**: every blow on the castle started a new shake from where the last one had just put the bar, so a hard siege walked it up to 550 px
  right, under the buttons, gold and wave hidden. `Hud._shake` moves the offsets about the pinned place, one shake at a time (`tests/hud_shake_test.gd`).
- Two charges of the horde within 10 s of battle are one title (`hud_events.gd`, `tests/charge_title_test.gd`).
- Burnt ground was a black hole in the lawn, worst from wave 14 on when fire troops come in: `ground_mark.gdshader` (char tint only) and `ks_ground.gdshader` now draw char
  with pale ash, patches of earth and a straw rim taken from the ground's own brightness, so it holds in snow and on the ember slopes too.
- Gear upgrades he holds and can use stand beside his level ("3 gear upgrades [U]") until they are spent (`foot_hud.gd _to_spend`); `tests/gear_hint_test.gd`.
- Down under a bridge its posts and planks hid the captain in most views. The bridge now opens round the middle of the screen while he is below its deck with it between the eye and him, and closes
  again (`World.bridge_over`, `World.open_bridge`, called by `Captain._see_past`; only that bridge gets the shader with `discard`). A tip left early (he climbs out of the tower) counts as read
  once it was up twice, `Guide.READ` seconds the last time: "Leap between towers" came back every second wave. `tests/under_bridge_test.gd`.
  "BLOOD RAGE · faster, harder" is told three times a save (`tutorial.rage`), not at every rage (47 times in waves 30 to 47); the red gauge, the glow and the roar stay.
- Leading a squad from an upgraded barracks showed its roof and lanterns instead of the captain. A tower between the eye and him now dissolves and comes back
  (`Captain._see_past`, `Tower.ghost`, `Tower.reach`; the same shader as inside a tower). Leading a squad, the eye keeps its distance instead of being pushed up to his back.
  On foot too. `tests/see_past_test.gd` (every barracks form). The Iron Colossus dissolves too, by his own shader (`ks_troop_big.gdshader`, `Units._see_captain`): other squads share `ks_troop` and pay nothing for it. It is compiled behind the battle's load (`KsWarm._draw_new`, `tests/warm_colossus_test.gd`).
- R at the castle wall throws while foes are within 9 m and he has something to throw; else it mans the keep. The prompt follows the same rule (`Captain.r_keep`, `tests/r_wall_test.gd`).
- Castle ranks and levels go on past XIII (`Castle.roman`, `tests/roman_test.gd`); the rank had stood still from wave 42 on.
- Weapon upgrades that come together share one card that counts on (`Hud.weapon_ups`).
- One gear upgrade picked up gives one note (`Hud.gear_card`); one over the realm's allowance says it was melted or swapped (`Hud.tell`), no longer "Upgrade +1" (`Loot.take_gear`).

## When the captain falls (Dec 30, 2026, thread "Make dying a dramatic rescue")
Noah: death music, a heart that disappears, someone from the village who drags the body back to base to heal.
- `scripts/captain/cap_rescue.gd` (Captain.rescue) fills the 7 s he was out anyway (`CAP_RESPAWN`; the times inside scale with it): he sinks on his
  sword, a large heart cracks and falls out of its frame, two of the village (KsStorySet's people; who comes changes with each fall) run in with
  firecrackers that shove the foes, drag him, dark, laid down before the castle, healed, up. The battle goes on, at x1 while the scene is up
  (`Game._sp`). The last heart: they kneel, the lantern goes out, the defeat stands over that picture. Nobody watching (bots, ctl off): no scene.
- The eye goes through `Captain.cam_eye`, so walls stop it and it ends exactly where the game's camera is. For those seconds the horde's material
  wears ks_mob_big (`see_past._part_horde`): foes in the way, and those within 3-4.6 m of him (clear_at.w over 1), dissolve. Never leave that on:
  `discard` slows a horde.
- Music: assets/music/stings/fallen1..3, fallen_last (tools/music/fallen.py; the heart breaks at its BREAK, 1.45 s, keep both equal); Music.fallen ducks the score.
- KsWarm draws the villagers once behind the load (`_draw_crew`). Co-op: a friend's copy sees one villager drag him (KsMate flag 8, no PROTO change).
- Tests: tests/rescue_test.gd (rules, and falls in all realms), tests/rescue_shots.gd (pictures at given seconds), T=coop_rescue_test tools/net/coop.sh DIR.
- Not checked: loudness by ear, a real graphics card.

## The tower he is in: its card (Dec 30, 2026, thread "Show tower stats while inside")
- `scripts/hud/tower_card.gd` (`Hud.tcard`), bottom right while `Possess.active` is a tower, squads he leads on foot too (there it stands above his weapon): symbol, name, tier,
  "Level +n", vow stars; kills in all and this wave; how far the next form, vow or star is; soldiers, damage, speed, range from `UI.tw.up_lines`, so the card and the U menu always agree
  (the tower's own numbers, without the captain's bonus). The kill count moves at once, the rest 4 times a second (about 0.05 ms a look).
- `Tower.wave_kills` now starts at nothing with every wave (`Towers`, Bus waveStart); it was never set back. In co-op the host's kill counts reach the friend's copy (`Coop._send_towers`,
  steps of 5; an older copy without them still works).
- Restart (Noah: a small key, out of the way, that asks): Backspace while the card is up, `UI.tw.restart_ask(t)`. It says what is lost and what comes back; yes is Y or a click (Backspace
  again, Enter, Space and numbers do nothing), Esc is no; then the path cards of "Change its path" (`reset_choice`), where Esc still loses nothing. `reset_tower` now works from inside a tower
  or at the head of a squad: he steps out, the new tower rises, he is back in it. Before, "Change its path" in the U menu was refused from inside. Co-op: refused while the ally is in it;
  the friend steps out first, the host rebuilds, and he is taken back in (`Coop.back_in`). Tests: `play_input.gd --only=restart` (real keys), `T=coop_restart_test tools/net/coop_menu.sh DIR`.
- Test: `tests/tower_card_test.gd` (every form and vow; `-- --out=DIR [--size=1280x720 --ui=1.6]` under xvfb for pictures).

## Play-testing everything (Dec 30, 2026, thread "Play-test everything and fix bugs")
- `tests/key_monkey.gd`: presses any key and any button with real events over the title, menus, modes and battles (`-- --from=title|dev|1..12 --wave= --lv= --seed= --secs=`),
  every engine error and every place nobody can leave is printed with the last things pressed. `tests/play_campaign.gd -- --realm=9 --wave=14 --lv=45 --waves=3` (`--speed=3`: at 3x; `--fill`: a grown tower on every plot; `--forms=bohiya,tetsuhau`: these kinds on every plot; `--line=bow`: he fights as a gunner with that line's last form) starts the key-and-mouse player in a later realm.
- **Close-ups** (`Cam.show_spot` with `secs`): the eye went into the castle for about one moment in seven when a new foe or a found weapon stood near it. `_clear_arc` picks the start and the turn that stay clear of
  the castle, towers, hills, boulders and houses for the whole circle, looks over the outer ring, and where a glide would cross the castle it cuts. `tests/closeup_view_test.gd`.
- **A weapon found in the courtyard** (he is inside the walls when the wave ends): the close-up's circle went through wall, beams and garden trees. `Cam.show_spot` now glides close, past his shoulder, and
  `SeePast` stays on for it, round the find. Test: the last lines of `closeup_view_test`; pictures `port/gate/find_look.gd`.
- **A wave that does not end** (seen once, realm 12 wave 39, castle stage 50): he sat in the keep's weapon and did nothing; some dozen foes stood at the breach for 14 minutes, too weak for a castle that mends itself, too tough for
  towers that hardly reach them there. It ended a second after he came out. A stalemate of an idle player, not a freeze; left as it is. If a player ever reports it: let foes tire late in a wave, as the swarm's do (`TIRE_ALL`).
- Realms 10, 11 and 12 played whole, in parts, with the swarms in (`play_campaign`, real keys): all won, no script error. Realm 10 lost wave 50 once, realm 11 wave 49 once (begun again there with a smaller castle).
  Inside the walls in realm 11 it is almost black with opengl3 (all play pictures), dim but readable with Forward+: look with vulkan before calling it a fault.
- **Shut in**: rings of trees and boulders (31 in 12 realms) have no way out; a dash or a blow put him inside and there he stayed. `CapMove._free_him`: 0.6 s of pushing in vain, a small flood fill (`_pocket`), and he
  vaults out, his own way first. A nook he can walk out of does nothing. Test: `physics_test --only=pocket`.
- **A breach's cheek**: running sideways in the passage took him into the stone, which then shoved him out through the wall ("captain inside the castle" in the hunts). It stops him now (`_wall_solid`, `_gap_a`). Test: `cheek`.
- **His back to a house or a ruin**: the camera's shortest distance (1.2 m) put the eye inside the wall behind him. `Solids.cam_back` now goes down to 0.12 m and
  the eye rises over his hat instead (captain.gd, the eye's `up`).
- **A bomb or rocket fired while aiming** covered half the view just after the shot: `Combat.leave_small`, about as wide as the barrel's mouth at first, its own size
  6 m from the eye (looks only, set in `render`). Pictures: `rocket_look.gd` in the project files' port/gate.
- **At the wall of a big castle** the eye stood among the outer wall's guns and a gun's bed hid the field: guns, roofs and stakes within 4 to 6.5 m of the eye dissolve while
  he stands before the outer wall (`see_past.gd` `near`, `clear_near` in ks_castle_holes.gdshader; not while aiming). Close-ups keep out of the guns too (`_spot_hidden`).
  Pictures: port/gate/wall_guns_look.gd (`-- OUT 43`), ruin_look.gd.
- **Empty hands**: axes thrown just before he stepped into an automaton were "caught" by the automaton, and his own weapon stayed invisible until the next throw.
  `cap_art._fly_rig` and `cap_tpa._hid_rig` remember whose weapon was hidden. `tests/weapon_hands_test.gd`.
- **Holes in the smoke of his own rockets**: puffs are laid all along the way since the last turn (`Combat._since_puff`) and are not thinned out for speed (`FX.pri`). Pictures:
  port/gate/smoke_line_look.gd.
- **A freeze in the chain sickle tower**: with him in the seat and the chain thrown at bare ground, the first bite compared a foe with the
  ground point (a Dictionary) by `==`, a script error (chain_saw.gd). Use `is_same` where a target can be such a point; `lash` makes the only one.
  `tests/chain_ground_test.gd`.
- **Odd aiming**: `tests/odd_aim_test.gd` holds the trigger of all 80 towers and vows at foes at the tower's foot, near, at the edge, at bare ground, the
  castle, the sky and another tower, with both triggers, the overcharge, foes that vanish, an upgrade, leaving and selling in mid-shot. A foe right under a
  high gun can't be hit; the crosshair says so (`Possess.far`), and wherever it says he can be hit, he is.
- **A friend's automaton** (co-op, Dec 31): on the other screen he was a plain man, with the squad's own automaton standing beside him. `KsMate.look_of` now names the automaton he drives
  (`pilot:storm@3|`), `_px` gives it its burning hands and bowstring (an automaton's own moving parts are CapPA's, on his copy only), and `Units.ally` takes the squad's own one off the
  field while he leads it. A pose is taken only if its length fits the body (automatons have more joints). Not sent: barrels turning, the arrow on the string, the casters' sleeves drawn back.
  A wrecked automaton is out until the next wave on both sides (message "wreck"; Bus "autoWrecked"). Both pressing E on one barracks or tower at once: the host has it, the guest steps out (`_his_post`).
  **Co-op version 9**: both PCs need the same build. Test: `T=coop_autos_test tools/net/coop.sh DIR`; picture: port/gate/mate_look.gd.
- **A friend's thrown axes** (co-op) stayed in his hands on the other screen: `KsMate.pack` now sends where they fly. `tests/coop_axes_test.gd`.
- **Troops' shots at a foe off its road** (thrown, hunting, clawing) or held by the wall: `KsShots::lead` (C++) aimed at the road, about 3.7 m beside it. Off the
  road it now asks `Combat.lead`, at the wall it aims at the foe itself. All four libraries in bin/ rebuilt (godot-cpp 7d69bf2, api 4.8). `tests/troop_aim_test.gd`.
- **The dash far out**: 6,960 full and part dashes in 12 realms gave 3 hops of 0.55 to 0.71 m, all in realm 2 over a crest of the land, where his feet follow the
  ground. The 1.47 m once seen in a hunt did not come back; no cause found, left as it is.
- `tests/auto_walkup_test.gd`: leading as an automaton he gets up to and into all 48 forms from two sides, and out again.
- Not faults: `ks_captain.tres` "Parse Error" in the smoke test comes after its PASS (it quits while models still load); native_test's "float constructor" was the test
  comparing an empty field.
- **The eye under the land when he fell at the country's edge**: a glide's straight way (out of a leap) led through a hill. `Cam._over_land` keeps glides and shakes over it.
  `tests/rescue_edge_test.gd`.
- **Shots at the road instead of the foe**: `Combat.lead` gave the place on the road for a foe's `s`. A foe off its road (`em_t < em_d`: thrown, burst out of another, hunting) was never
  hit by 11 of 26 towers, and a slow shell at a foe held by the wall landed inside the castle (Ozutsu 52 damage in 12 s, now 704). Now it aims at the foe itself then.
  `tests/off_road_test.gd`, port/gate/wall_hit.gd. Still open: the troops' own copy in C++ (`KsShots::lead`, ks_shots.cpp).
- A save code pasted in several lines loads; a wrong one no longer logs an engine error. "1 more foe".
- Not a fault: "Cannot set a buffer on a Multimesh" (World._scatter, `duplicate()`) is only printed with `--headless`, whose MultiMeshes have no buffer; with a real renderer the copy is right.

## Magic and cannon towers made strong (Dec 31, 2026, thread "Boost magic and cannon towers")
Noah: "magic towers need a huge boost, and cannon towers need a massive boost". Every form and vow of branch B and of the Great Cannon's line; the guns, bows and Barracks are as before.
- **Measured with `tests/tower_power.gd`** (four of a kind among a real wave's foes, topped up as they fall; runs vary by 20% and more, use two seeds). Before, cannons were overkill: a Province-Breaker shell
  did 348 to rams with 15-56 life, one at a time, every 3 s. More damage alone changed little, so they fire faster, burst wider and choose better. Medians against before: cannons x2 in a crowd, x4 against
  huge foes (Province-Breaker x3.8 / x3.9, Bomb Mortar x1.8 / x5.2); magic x1.9 in a crowd, x2.7 against huge foes. Weakest gain: vows that were already far ahead (Rebirth, Void Mirror, White and Black Steel, x1.2-1.4 in a crowd).
- Damage: `Tower.POWER` (`Tower.form_k(form)` is a form's whole factor; the cards use it too). Rate, blast, chain, number of shots: `data/towers.json`, `data/vows.json` (hand-tuned now: `tools/extract` would bring V6.2's back).
- **Bugs behind it**: the Vow of Black Powder's barrel only tips -0.2..0.3, so as a lobbing mortar it could aim at a third of its reach; it fires flat now (`arc` 1). Shells were led by 1.25 x distance / speed whatever their
  real flight (`Tower.shell_lead` uses the real one). The fire and smoke a shell leaves (`fireField`, `smokeField`) never grew with the tower; they do now.
- **`Tower.thickest`**: a cannon picks, of the front foe and up to 7 others in reach, the one whose neighbourhood loses the most life, and keeps it until it has fired. Not when the player chose its targets.
- Divine Judgment: 4% of a foe's life a bolt instead of 8%, because bolts fall 2.3 times as often. Rockets: more damage rather than more rockets (they cost the most to draw).
- **Swarms** (`danger_play.gd`, seated, no overdrive, three seeds): realm 1 wave 9 costs about the same (41% before, 43% now), realm 3 wave 22 53% before, 29% now, realm 6 wave 34 59% before, 1% now with `k` 1; with `k` 1.7, where easy swarms
  push it, 17%. All towers there are magic or arsenal, so it is the strongest case. `god_dps()` does not see blast size, bomblets, chain length, wisps, or more than 4 shots at once: a swarm sized by it comes out small for cannons, Thunder Drums, Fox-Fire, Blade Storm.
- Battle step with 400 foes (`tower_cost.gd`): mean of all towers 11.3 -> 11.7 ms, the dearest 17.6 -> 18.3. `KsCoop.PROTO` 7, `KsRival.PROTO` 2: both PCs need the same version. Tests: `tests/cannon_test.gd` (CANNON PASS).

## The wheel zooms the sniper rifles (Dec 31, 2026, thread "Add scroll zoom to sniper rifles")
Noah: "the sniper rifles need scroll to zoom in and out". Holding RMB, one notch = x1.25 in or out; not aiming, or with any other weapon, the wheel does what it did before.
- **`scripts/captain/ks_scope.gd` (`KsScope`)** holds it for all of them: each rifle starts at its own old zoom and keeps the one he left it at until the game closes. Limits, in x of a 75 degree view: his
  Clockwork Sniper and .50, also on the keep, 2.5-16 (`SCOPE`; further out his hand comes into the lens), sniper towers 1.5-16 (`TOWER`), the Rifled Long Gun and the automaton's Long Rifle 1.5-6 (`SIGHTS`, the barrel stays in view).
- Who asks: `Captain.scope_of()` (on foot and as an automaton), `Possess.scoped()` / `snipe_fov`, `Keep.update`. A new scoped weapon needs `zoom` (its fov) and `scope` in its data, no more. On the keep, not aiming, the wheel still zooms the view.
- The turn of the mouse and the kick slow with the zoom beyond a 10 degree view (`KsScope.slow`). Foes' and troops' level of detail follows the view down to 5 degrees (it stopped at 8).
- Fixed on the way: an automaton's Long Rifle did not zoom at all while the captain's own weapon was a zooming rifle.
- The zoom and, for the first notches, the wheel's picture stand left of the crosshair (`KsScope.draw_tag`).
- **Test** (real mouse): `tests/scope_test.gd -- --only=long,sniper,fifty,auto,tower,keep,bow [--shots=DIR]`, about a minute; the parts run side by side.

## The Siegebreaker's round (Dec 31, 2026, thread "Stop Siegebreaker bullets from bouncing")
Noah: "bullets from the siegebreaker bounce. dont let this happen"; "everything within about a meter of the bullet in any direction get effected ... tear apart anything until it hits the ground"; "a mark on the ground
that is indicative of its power".
- **Why it bounced**: shots with pierce >= 50 are levelled out by the foe they strike and skim over the ground (`Combat.step` / `KsShots.step`, V6.2 batch 37, meant for the towers' great bolts, which keep it).
- **Now**: his rifles' rounds (manual, kind bullet, through everything: the .50 and the Clockwork Sniper, also on the keep) carry `Combat.THROUGH` = 49, which never runs down, so neither rule touches them and no C++ changed.
  They keep their line and end in the ground. Don't give another gun exactly 49 unless it should do that.
- **Width**: a shot with `wave` flies with radius `wave.core` (1 m): `hand_sweep` strikes every drawn body that near its line, over, under or beside it, for the whole damage. Beyond that, to 2.6 m, the torn air
  as before; both end where the round meets the ground. Headshots still need the head itself (`head_hit`); marks and sparks sit on the body (`_graze`).
- **Power**: damage 15 -> 27, no more 1.6 m splash a hit, torn air at most 80 foes (was 40). `arms_power` one foe / crowd of 20: lv 40 199/2504 -> 302/4084, lv 48 258/3442 -> 533/5492 (runs vary 10-15%).
- **Mark**: `Ground.rail(x, z, v)`: crater, wide cracks that glow cyan for 3-4 s, a furrow along the flight (longer the flatter the shot), grass gone, spout of dust and clods; about 25 s. Water gets a tall splash, lava a burst of sparks. Never thinned out on the lowest graphics (`"sure"`). A friend in co-op does not see it.
  Mark sizes lie far apart on purpose: `mark()` renews marks of like size on one spot.
- **Cost**: worst step of a round through 400 packed foes 5.9 ms (was 3.5), 8.1 when all die (was 6.4), cloud; one round in two seconds.
- **Ripping (Jan 2)**: Noah: "2-4x more powerful and rip enemies apart ... throw the parts of enemies in all directions, just cause mayhem anywhere it fires". Damage 27 -> 81, plates
  x2.5 (`shred`). `arms_power` one foe / crowd: lv 40 about 400/4000 -> 800/13300, lv 48 370-530/4900-5500 -> 1220/16400 (crits make one-foe figures jump).
  Blows of a shot with `wave` carry `opts.rip` (a direction): `FX.ram_death` -> `FX.rip`: no fall, the body's own Frac pieces burst out at 2-3x the usual force, whatever its size (titans, warlords and brutes too; bosses,
  heart wardens and the golden ram keep their own ends), with iron, gears, plates, the key and oil (`rip_step`: three bodies a frame). Who survives loses iron (`rip_hit`).
  The torn air reaches 3.2 m and really throws survivors aside now (it asked `Enemies.fling`, which never existed: `CapArt.fling`). Where it meets ground or rock it bursts (`Combat.rail_burst`: 4 m, half damage, thrown outward).
  The first kill of a shot is felt at any distance (`_ripped`): crash at his ear, a jolt, 0.05 s of stillness (not in co-op, not in a crowd: Game.hit_stop). A pale wake hangs along its path for 1.5 s.
  At most `BLOWS` (8) foes a step take a blow: the torn air's, the burst's and the round's own hits past the eighth wait in `Combat._gusts` (cleared with the
  battle), as hard as before. Firing into 400 packed foes at x3, worst frames (cloud): 13-15 ms when they live and 20-27 when they die, against 42-44 and 49-107 all at once;
  the same kills (1321 and 1386 over six equal runs). Counting kills: lower max_hp too, healers give back a share of it.
  Pictures: `tests/rip_shot.gd`. In co-op the other player sees usual deaths.
- **Test**: `tests/rail_round_test.gd` (headless, both shot steps, x1 and x3 steps, from 2, 9 and 30 m up; the old code fails it), pictures with `--shots=DIR`.

## Four Storms, the last of the minigun line (Dec 31, 2026, thread "Add a four-minigun final weapon")
Noah: "add a 5th, that will go last. this one will have 2 more miniguns that go over your shoulders. You should feel like you are melting enemies with this."
Read as four guns in all: the pair in his hands and two on steel arms over his shoulders. Won at bow line level 40; the older forms can still be picked.
- **Numbers** (`data/arms_paths.json` bow stage 5, `CapArms.RANGED_POWER.bow[4]` 4.1): 28.6 rounds a second a gun (all four 114), pierce 5, 78 m, spin-up in
  about 0.3 s (`wind` 3.4), each round strips plate three times as fast (`shred`). `arms_power.gd`, one foe / crowd: level 39 pair 199 / 761, level 40 437 / 2945,
  level 48 611 / 4390 (at 40 the blade 335 / 1809, spear 130 / 2085). Boss Run evens it out (`boss_run.gd` FOUR), so he does not walk through it.
- **Firing**: `_go` fires right hand + left shoulder, then left hand + right shoulder (`side_n`), all at one aim point, so the four streams meet on the crosshair.
  `quad()` = this form; `twin()` means "two in the hands" and holds for the pair AND the four: never read it as "the last stage" (that broke the pair once).
- **The shoulder guns** (`scripts/captain/cap_quad.gd`, his body and a friend's copy; `cap_tpa.gd` / `cap_fpv.gd` `_shoulders()`): at rest they stand up over his
  back, a trigger swings them down; kick, spin, glowing barrels, steam after a long burst. In first person they sit in the upper corners, clear of the crosshair.
  Model `r_bow_4.scn` from `tools/models/miniguns.gd` (blued steel, silver clouds, Raijin's drums); its PIVOT must equal the one in cap_quad.gd.
- **Sound**: `Sfx.mini_drive(..., four)` lays a second, lower loop under the pair's; `CapSnd` "storm" recoil. Not judged by ear yet.
- **Cost** (`tests/quad_horde.gd`, 500 foes, cloud, x1): median 15.6 ms against 14.3 for the pair, p95 27.0 against 21.2, with four times the foes felled; x3 no dearer.
- `Warm.captain` now loads the next form of a ranged line ahead too (before, only blades), so growing into it does not stutter.
- Co-op version (`KsCoop.PROTO`) was 8 with this, 9 since the friend's automatons (below).
- Tests: `quad_shot.gd` (pictures), `quad_horde.gd` (cost, kills), `quad_save_test.gd` (saves, unlock, swaps, friend, Weapons screen), captain_test 13c (every gun fires,
  hip and aimed), aim_test bow4 (real mouse, x1/x2/x3: all hits, 98-101% of the rate).

## The Dragon Launchers, sculpted and engraved (Jan 1, 2027, thread "Make the Dragon Launchers look incredible")
Noah: "i love the way these look currently ... put shiny dragon skin in place of the black (keep it super metalic and high detailed) ... tiny engravings on the metal, just go all out".
- Same outline, sizes, muzzles and animation as V6.2's; everything else is new: real overlapping scales (blued steel turning crimson and gold at the edges), three dragon heads as the
  muzzle's jaws, swept spines in gold sockets, a gold frame with a key fret, gold clouds in the red lacquer, a scaled rocket drum, silk-wrapped grip, a turbine in the bell.
- Built by `tools/models/dragon_launchers.gd` (4 s): writes `weapons/dragon_{body,drum,rocket}.res` and hangs them in `fpv/w_rocket.scn` and `weapons/r_sling_4.scn`. The left gun is the
  right one mirrored. Never re-export those two scenes from V6.2. Body 128k triangles with lighter stages for afar.
- Look: `shaders/ks_dragon.gdshader` (its own vertex layout, see its head) + `assets/fx/dragon_engrave.png` (`tools/models/dragon_tex.py`: eight bands that tile along u). Scales mirror a
  hard bright window of their own (`glint`), gold a workshop (`studio`); cuts finer than a pixel lie flat, or they sparkle. Judge colours in the real game: the test scene is far darker.
- `Warm._draw_dragon` compiles the shader when the launchers are his or his next form. Pictures, cost, compile count: `tests/dragon_shot.gd`. Cloud cost at 960x540, software drawing: the
  guns are 8% of the picture (2.5% before); not timed on the RTX 3060 Ti. 
- **The hornets' nest on his back** is built by the same script (`pack()`, `weapons/dragon_pack.res`, hung in `tpa/rocket.scn`): scaled pods with claws and seven tubes each, a furnace with
  a turbine in a red and gold shell, silk straps laid clear of his shirt. 60k triangles with lighter stages. His little missiles now leave the tubes' mouths (`CapGunFx._cell`; they used to
  start inside the shell). Third-person picture with and without weapon and nest: no difference beyond noise (`dragon_shot.gd --only=cost3`, cloud).

## Every ranged weapon, sculpted and engraved (Jan 2, 2027, thread "Detail every weapon like the Dragon Launchers")
Noah: "See how much detail you put into the rocket launcher there? could you put that much detail and thought into each of the weapons at every stage?"
- All 14 other forms of the bow, spear and sling lines have new models: in his hands, on his body, in menus and pickups, and what he wears with them (packs, harness, quiver,
  javelin case, sling pouch, pot bag, belts). Node names, pivots, lengths, grips, muzzles and .json metas are V6.2's, so aim, hits and animation are untouched.
- Each has an idea of its own: bow bamboo and red lacquer with rattan windings; muskets carved stocks and chased locks; miniguns iron and gears / red lacquer, gold clouds and plum /
  blued steel, silver clouds and Raijin's drums; javelins; Siegebreaker with light in its cuts; mortar a bronze dragon; sniper clockwork in windows.
- **Built by** `tools/models/long_guns.gd`, `light_arms.gd`, `miniguns.gd`, `heavy_arms.gd` (each `godot --headless --path . --script ...`, under a minute), all on `weapon_kit.gd` (`Mk`:
  lathe, loft, tube, plate, sheet, sweep, gear, screw, blossom; materials at its top). They write `assets/models/weapons/*.res` and hang them in `fpv/w_*.scn`, `weapons/r_*.scn`,
  `tpa/*.scn`. Never re-export those scenes from V6.2.
- **Look**: `ks_dragon.gdshader` with `ks_arms.tres` (`assets/fx/arms_engrave.png`, 24 bands, `tools/models/weapon_tex.py`; kinds 10-14 in the shader's head). From afar a fine pattern
  fades into a tint, or it flecks. Minigun barrels heat from a cool root over cherry red to an orange muzzle (`heat`). `Warm` compiles the shader for every ranged form.
- **Cost**: 5k-145k triangles a weapon (a Dragon Launcher 287k) with lighter stages for afar; scene triangles +1-4% in third person, up to +20% in first person with Four Storms; same draw
  calls; frame time within noise (cloud, software). Not timed on a real card.
- Fixed on the way: `CapTPA.rod()` scaled in the parent's frame, so bowstrings, sling cords, ramrod and harness rod missed their ends; the mortar was held upside down in third person.
- Traps: a scene's mesh origin is its pivot; light materials blow out in the game's sun, so keep them darker than looks right alone; judge in the real game with Vulkan only.
- `aim_track_test` fails on bow@1 as an automaton when all cases run together; it did before this work too and passes alone.

## Every blade, hammer and axe, sculpted and engraved (Jan 2, 2027, same thread)
- All 17 blades (w0..w12, evo1..4, evo4t), 5 hammers and 5 axes have new models; outline, grip, length and .json metas as before, so hits, poses, trails and the hammer's flames are untouched.
- Each blade has its own guard, temper line (bands HAMON), flat (damask, blossoms, storm, circuit, dragon), silk over ray skin, charm and tassel: the table `looks()` in
  `tools/models/blades.gd`. Hammers and axes: `tools/models/hafts.gd` (straw rope and a painted sun, a demon mask, turning gears over a furnace; gold relief on the axes' cheeks: pine bough,
  vine, clouds and blossom, waves, dragon). `godot --headless --path . --script tools/models/blades.gd [-- w5 evo3]`, same for hafts.gd.
- They now use `ks_arms.tres` (kinds 15 ground blade, 16 wheel turning about x, 17 dark with light in its cuts), so `"hd"` is gone from their .json. **Don't rebuild them with
  `tools/models/captain/swords.js` / melee.js** and don't export them from V6.2: that would bring the old ones back.
- Steel mirrors the dark ground when seen from above: its normal's height is folded up for the reflection (`k == 15` in ks_dragon), or every blade turns black in his hand.
- Critic 9/10. Cost: 17-79k triangles each (before 2-46k) with lighter stages, scene triangles +1-3%, same draw calls, frame time in software no slower. Not timed on a real card.
- `tests/axe_test.gd` used to fail by chance when its random fight ended with the bow in hand; it takes up the axe before the last check now.

## The relic he carries (Dec 30, 2026, thread "Stop carried relics from flashing")
- **Why it flashed**: `FX.imm_add` glows live for one drawn frame, and Loot added them in the battle's step. At the horde governor's 30 Hz under a 60 Hz picture the relic's
  light was missing on 45 of 90 frames; the relic itself moved only in steps, and aiming in first person left it out of the view, above and behind his eyes.
- **Rule**: whatever calls `FX.imm_add` must do it on every drawn frame (`_process`), never in `update()` (the step). Loot's coins, gems, gear and relics now do (`Loot._draw_field`).
  Still called from a step, not looked at: possess.gd 638 / 667, towers.gd 254, tower.gd 1334, sky_missiles.gd 279.
- `scripts/meta/relic_carry.gd` (`KsRelicCarry`) places it after the camera has settled (priority 160): right above his head (Noah, Dec 31: "doesnt hover above head directly"), just clear of his hat and of the
  banner on his back whatever he wears (`_top` measures the look), and rising a little when it would touch the crosshair; one turn in 8 s, turning with his view; aiming or looking up, at the upper left of the view, drawn in front of the world as his hands are (`ks_fpv`), the same size at every zoom. Inside a tower it is put away.
- Its light: `shaders/fx/relic_light.gdshader` (also on relics lying on the field), warmed in `KsWarm._draw_new`.
- `tests/relic_carry_test.gd` (`-- --map=1..12 --id=<relic> --out=DIR` for pictures): every drawn frame on foot, turning, running, aiming twin miniguns, as an automaton, in and out of a tower.

## Auto graphics climb back, and glide (Dec 31, 2026, thread "Raise graphics back up automatically")
- Why Auto never came back up: `Perf` took `Performance.TIME_PROCESS` as the processor's work. That is the worst frame of the last second and holds the wait for
  the screen (RenderingServer.sync), ~16 ms at 60 Hz, so "under 9 ms" never came true; every lag also counted as the processor's fault, so tiers fell where a little
  less resolution would have done. Now `Perf.gauge` times the main thread itself (first physics step to last _process), and the render thread reads its own and the
  card's time (`call_on_render_thread`, no sync). Decisions stop while another window has the focus.
- Climbing: 3 s steady = a tenth more resolution, 6 s = a tier (10 s when the card's reading doesn't say yes: an idling card clocks down and reads high). Past the
  best tier this card is known for (Ultra) only when its reading says it fits. A climb that lags turns back at once and waits 20, 40, 80 s .. 5 min, unless the horde
  of that moment is mostly gone (`blocked`). A new tier starts with the pixels of the old one, then resolution climbs by itself.
- The glide: `Perf.look` (numbers) moves over 2.4 s up, 0.7 s down; Bus "perfLook" hands it to World.on_look (grass, far woods, meadow, ground), Enemies / Units
  (`detail` is a float in ks_mob, ks_troop, ks_ground now), FxLook (`ink_k`), CastleView. Resolution in steps of 4.5% at most. MSAA, shadow size and casters can only
  switch: one at a time (`_cuts`). Settings and a battle's start still apply at once (`apply_tier`). A level picked by hand never moves.
- KsWarm draws what Low leaves out (ink, meadow, birds) with each MSAA setting behind the load, so a climb compiles nothing.
- `tests/perf_climb_test.gd -- [--v]`: a made-up machine (seconds, headless). Never timed on a real card: what one new buffer size costs on an RTX 3060 Ti is a guess.
- `tests/perf_glide_test.gd` (`--fixed-fps 60`): after a glide everything must stand exactly as after a hard `apply_tier`. A new part of a tier: put it in `look_of`,
  let its system listen to "perfLook", and add it to that test's `snap` (the first version left the whole world behind: World did not listen).
- Sound detail (Auto) still only steps down.

## Hands: which is left, which is right (Dec 31, 2026, thread "Fix the Tempest automaton's hands")
Noah, driving a Tempest: "the thumbs are on the wrong side of the hands". Both hands of every automaton (driven and in the squads) were swapped, some warriors' too, and the captain's
right fist was a second left one.
- **Rule** (hand space: fingers -Y, palm +Z): a left hand has its thumb at +X, a right hand at -X. `T.fist(sd)` / `T.cupHand(sd)` in `tools/models/troops/parts.js`: sd = -1 left, +1 right.
  The IK lays +X up the haft for both hands, so a right fist on a weapon is the left one turned over in z (`T.flipZ`; the captain: `zs` in body.js and wear.js), thumb still toward the blade.
- `tests/hands_side_test.gd` reads thumb and palm off every automaton and look of the captain. Run it after any rebuild of them.
- **Casters** (Tempest, fire, spirit, void) have their own open hand, `T.cupHand`: jointed fingers with bent plates, a domed back, a round cuff, cupped about the ball. `CapPA._cup` turns both, one the
  mirror of the other: palms up at rest, palm forward in the throw; aimed they stay low, or they hide the foe (`tests/pilot_view.gd`). The ball's place, `CapPA.BALL`, must equal `T.BALL`.
  After rebuilding the squads' casters rerun `tools/models/hand_balls.gd`.
  Their wide sleeves (driven ones only) are meshes of their own, `PX_sleeve_0/1`, over a plated forearm: `CapPA.post` draws them back to the elbow while he aims, or they hide the hands.

## Terraces under houses and ruins (Noah, Dec 31, 2026: "make sure these abandoned buildings have foundations that make sense")
- They stood on one box of fixed depth: on a slope about 400 of 975 hung in the air. Now each stands on a dry-stone terrace cut to its own hill: `scripts/world/footing.gd`
  (KsFooting: sizes, `fit`, `block`), one mesh a kind (`tools/world/scenery.gd _bases` -> assets/world/props/base), `shaders/world/ks_footing.gdshader` pulls the four corners down
  to the land by the instance's custom data and draws the stones. The house meshes keep only their floor.
- `World.thin` (fewer far woods on the lower graphics levels) never leaves out a house or a hut: it used to, and their terraces and walls stayed. Trees, lanterns, basalt and ruins he can walk up to (KsSolids.REACH) stay too: they come first in their lists (`tests/houses_stand_test.gd`).
- A placed building in world.json is `[x, y, z, turn, scale, d0..d3]` (d = depth of the terrace's corners). `tools/world/site_buildings.gd` writes them: it turns a building's long
  side along the hill, moves it a few metres where that helps (never nearer to a road, water, plot or rock, off the trees that grew through its walls) and leaves out the 47 of 975 that no terrace under 2.3 m could carry or that stood
  in each other. It measures the land as DRAWN (beyond 220 m that is coarser than `height()`). Run it from the V6.2 places (git history) if the land changes. `COUNTRY` ruins are fitted at load.
- Solid with their terraces (KsSolids). Shadows come from the plain 18-triangle mesh. Test: `tests/footing_test.gd` (all realms, ~15 s).
