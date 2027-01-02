# The captain's models

`node tools/models/build_captain.js <outDir> [ids] [--rays=24] [--err=] [--naked]` builds, in V6.2's page (needs `tools/extract` set up, `KS_HTML` or
the path in lib.js, and `npm i --no-save meshoptimizer` in tools/extract):
- `t0`..`t12`: his thirteen armour looks -> assets/models/looks
  Each holds four meshes, `body`, `head`, `legs`, `banner`, one per gear slot, so that a helmet of one tier sits on the armour of another (`S.tag(slot)` after each part in `H.dress`; what a new
  part belongs to must be tagged). Look at mixtures too: `tests/captain_look.gd -- --looks=t3-1-2-0` (armour-helmet-boots-banner).
  V6.2's first five looks are replaced at the top of `build.js`. `--head` builds the head alone (20 s) for work on the face.
- `w3`..`w12`: the katanas that go with them -> assets/models/weapons (stick, wooden swords and guns are still V6.2's)
- `evo1`..`evo4`, `evo4t` (the nodachi's twin): the evolved blades; `hammer0`..`4`, `axe0`..`4` -> assets/models/weapons (sizes and grip points come from the .json already there)
- `arms0,2,4,5,7,9,10,11,12`: his arms in first person -> assets/models/fpv (which tier wears which pair: `CapFPV.ARMS`)

Then `godot --headless --path . --import` and `scripts/render/models_pack.gd -- --cats=looks,weapons,fpv`.
Look at them before that with `tests/captain_look.gd -- --from=<outDir> --looks=t5 --views=front,face` (or `--pieces=weapons/w7,fpv/arms9`).

V6.2's own builder still gives the skeleton, pivots, proportions and the look table (`capLookSets`), so every pose and attack fits as before.

| file | what |
|---|---|
| engine.js | `H.Field` (a distance field of blended shapes, meshed with clean cut edges), `H.Skin` (all parts on one skinned mesh; `finish()` bakes shade, drops what is hidden, simplifies), `H.mat` (materials) |
| face.js | head solid, skin tones of the face, eyes, brows, beard |
| body.js | body, hands; muscle grows with `M` (0 farmer .. 1 demon shogun) |
| wear.js | clothes and armour: jackets, trousers, sash, cuirass, laced plates, sleeves, tassets, greaves, sandals |
| head.js | hair, headband, straw hat, helmets with crests, masks |
| drape.js | cape and war coat (joints `cape.<row>.<col>`, moved by scripts/captain/cap_cape.gd), banner |
| swords.js, melee.js, fpv.js | OLD katanas, hammers and axes (replaced Jan 2, 2027 by tools/models/blades.gd and hafts.gd: don't put these back); first-person arms |

Surfaces: `shaders/ks_captain.gdshader` (`HERO.K` kinds: skin, hair, cloth, silk, leather, iron, lacquer, gold, steel, stone; `wheel` = steel that turns about x, hub and speed in CUSTOM0). COLOR.a = baked shade, UV = rough/metal,
UV2 = glow/kind, CUSTOM0 = rest-pose point (grain stays on him) + ripple in the wind. A model whose .json says `"hd"` gets this material at import.

Gotchas: `surf` puts no caps on its ends (add a row of one repeated point, see `block` in melee.js); open `revolve` rows go bottom to top or the shell is inside out; anything mirrored needs `mirror: true` in `S.kit`; clothes must be cut from the
real body (`H.solid`), or he pokes through; the triangle limits of mobs don't apply here, but file size does (see `snap` in engine.js and `_slim` in models_pack.gd).
