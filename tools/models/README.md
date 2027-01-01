# HD mob models: how to make or improve one

The foes are built by V6.2's own page (its mob kit, traits and wind-up key), with smooth shapes swapped in by `kit.js`. A mob with a
file in `mobs/<model>.js` uses that redesigned builder; one without keeps V6.2's shape, only smoothed. **One file per mob**, so several
people can work at once. `<model>` is the `model` field in `data/enemy_defs.json` (id `kohitsuji` -> model `minitread`).

## The loop
```
curl -sLo ~/v62.html https://raw.githubusercontent.com/No-uhhh23/Clockwork-Siege/main/Clockwork_SiegeV6.2.html   # once
KS_HTML=~/v62.html node tools/models/build.js /tmp/hd <ids or models, comma separated> [--stats]
xvfb-run -a godot --rendering-driver vulkan --path . --script tests/mob_shot.gd -- --ids=<ids> --from=/tmp/hd --out=/tmp/shots --name=new
```
Look at the picture, edit the builder, repeat (building takes seconds). `mob_shot` without `--from` shows the model now in the game: take
that "before" picture first. `--lod=1|2` shows the distance meshes, `--walk` another moment of the walk, `--menace=0..1` calm to angry.
In the cloud: `sudo apt-get install -y mesa-vulkan-drivers` once; Playwright and Chromium come with the container.

When it looks right, put it in the game (only your ids):
```
cp /tmp/hd/<id>.glb /tmp/hd/<id>.json assets/models/enemies/
godot --headless --path . --import
godot --headless --path . --script scripts/render/models_pack.gd -- --cats=enemies       # GLB -> .scn, bakes the distance meshes, deletes the GLB
godot --headless --path . --script scripts/render/frac_bake.gd -- --ids=<ids>            # the break-apart pieces
```
Then run `tests/smoke_test.gd` and `tests/battle_test.gd`, and check `git status` for a stray `.glb` or `.import`.

## Rules
- The mob must stay recognisable: same idea, silhouette, size and colours as the "before" picture. Better, not different.
- Keep the animation: spinning, swinging and stepping parts are baked per vertex (`B.spin...`, `swingD/swingT/swingW`). Copy how the V6.2
  builder of the same mob does it (`MOBS.<model>` in the V6.2 page) and keep its speeds and phases, or feet slide and wheels turn wrong.
- Return `{ key, ks, center, box }` close to V6.2's: `key` is the wind-up key's place, `center` the height shots aim at. Compare the new
  `<id>.json` with the old one; `center` and `rad` are gameplay numbers and must stay the same.
- Triangles: small and medium foes 12-22k, L up to about 30k, XL and XXL up to about 45k (the train is 57k). Distance meshes follow at
  about 28% and 13%. `--stats` lists what each shape costs. `HD.tol` already scales roundness with the foe's size.
- No new nodes, materials or scripts per foe: everything is one mesh drawn by the horde MultiMesh.
- `kit.js` and the shaders are shared by every mob. Add to them only small new functions; never change what an existing one makes.

## The builder
`(B, K, HD) => { ... return { key, ks, center, box }; }`. `u = K.u` is the foe's unit size, +Z is forward, +Y up, ground at 0.
`B` is the mesh builder (`B.mat(K.iron)`, `B.push().t(x,y,z).rx(a)...pop()`), `K` the mob kit. Read `mobs/minitread.js` (belts, hull, horns),
`mobs/scuttler.js` (bug legs, shell) and `mobs/hound.js` (walking legs, sculpted body, jaws) first.

| Use | For |
|---|---|
| `B.sculpt(parts, { cell, base: true })` | bodies: ellipsoids `b`, limbs `s`, rounded blocks `q` melted together; `cut` carves, `mir` mirrors, `m` paints a part. Without `base: true`, once one part has `m`, parts without one take the nearest painted part's colour |
| `B.shell(c, r, az0, az1, el0, el1, t, o)` | bent armour plates lying on an ellipsoid, with a lip and rivets |
| `B.wrap(rad, a0, a1, y0, y1, t, o)` | the same plates on a turned body (bell, barrel, pot): `rad(y)` gives its radius |
| `B.sweep(points, radius, o)` | pipes, tails, necks, tusks, bent bars (`o.flat` for straps and mudguards; with `caps: 'none'` add `flat: [-1, 1]` or it faces inward) |
| `B.thorn(r, h)`, `K.horn(p, dir, len, r, hook)`, `K.spikes(...)` | thorns, curved horns, a bed of raked spikes |
| `B.revolve(profile, n, o)`, `HD.fillet(profile, r)` | anything turned on a lathe, with rounded corners |
| `B.sheet(nu, nv, f)`, `K.banner(...)` | cloth, wings, fins |
| `K.flame(p, dir, len, r, outer, core)`, `K.strip(x, y, z, w, L, cloth, { out, ry })` | curling fire, hanging torn cloth |
| `K.stump`, `K.tortoise`, `K.petal`, `K.tuck` | armoured beasts: stout clawed leg, shell of scutes, scale or back plate, a head that pulls in when struck |
| `HD.at(c, r, az, el, h)`, `HD.out(r, az, el)` | placing horns, ribs and rivets on a `B.shell` ellipsoid |
| `K.leg`, `K.bugLeg`, `K.spiderLeg` (slender), `K.tread`, `K.gear`, `K.chain`, `K.spring`, `K.stack`, `K.mace`, `K.lens`, `K.grille` | whole machine parts, animated where V6.2's were |

Traps: `B.shell` needs az0 < az1 and el0 < el1 (swap them for the mirrored side, or the plate turns inside out); an open `revolve` needs its
profile running from -y to +y; `K.lens` with `lid: -0.45` looks angry, a positive lid looks sleepy.

What makes a mob look good: one big smooth main body instead of stacked balls; armour as separate bent plates that overlap, with a gap or a
glow between; limbs that go into the body; a few large details and small ones only near the head; dark iron and rust with a little brass;
eyes and fire as the only bright things.

## The look
`shaders/ks_mob_iron.gdshaderinc` adds the fine wear (scratches, pitting, rust) from `assets/fx/mob_detail.png` (made by `detail_tex.py`), so
do not model dents or scratches. Vertex layout: COLOR = sRGB colour, alpha = baked occlusion; UV = roughness, metal; UV2 = glow, part.

## Bosses and giants
`node tools/models/build.js /tmp/hd bosses` (or ids: kikkosha, gasha, ...) builds a body plus the parts that turn on their own pivots (head,
arms, drums...). A redesign is `mobs/<boss id>.js`: `(MB, kitFor, HD, X) => { const B = new MB(), K = kitFor(B); ... return { body: B, parts: { name:
[builder, [pivot x, y, z]] } }; }`. Keep V6.2's part names and pivots exactly: `scripts/bosses/bosses.gd` poses them. `X` holds V6.2's helpers
(swingD, swingT, gCrv, the boss palettes). Sizes are metres, roughness of shape `--tol=0.012`. In the game: copy to `assets/models/bosses/`, import,
`models_pack.gd -- --cats=bosses`, `frac_bake.gd -- --ids=<ids>`, then `tests/bosses_test.gd` and `tests/frac_boss_shot.gd`. Budget about 60k triangles for a kind that comes in numbers, up to 125k for a titan boss (one or two at a time, with LODs).

# Towers and their guns

A tower is put together from pieces, so 150 towers stay small on disk (41 MB) and one better piece improves every tower that wears it:

| Piece | File | Worn by |
|---|---|---|
| body, tier 1 | `towers/body_A|B|C.js`, meshes `body_A1`, `B1`, `C1` | heisha, onmyo, yagura |
| base, tier 2 and 3 | `towers/bases_2|A|B|C.js` (shapes: `_base.js`), meshes `base_<form>` | that form and its three vows (`hd.body`, `hd.sy`) (DONE) |
| head + gun | `towers/<form>.js` | the form, and its three vows (`meta.hd.form`: the game takes the form's meshes) |
| what a vow adds | `towers/<vow>.js`; without one V6.2's `VOW_VIS` + `VOW_PLUS`, smoothed | that vow |
| the parts vows are made of | `towers/VP_<name>.js`, `GART_<name>.js`, `TP_<name>.js`: `(TW, B, M, o) => {...}`, V6.2's own arguments after TW | every vow that uses `VP.<name>` (V6.2 line 18261 on). 50 `VP_*` and 3 `TP_*` are DONE; `B.det` is set on the base, as in V6.2, so a part can tell that it rings a square body |
| mount | `towers/mount.js` | yoke, turret ring, spirit claws, as V6.2 solved them for each tower (DONE) |
| decorations, TITAN crown | `towers/dress.js` | reinforcements (`scripts/towers/tower_dress.gd` places them) (DONE) |

```
node tools/models/towers.js /tmp/hd nagae,tetsugaki,benkei,kushizashi --stats --clear     # ~/v62.html as above; a form AND its vows together
xvfb-run -a godot --rendering-driver vulkan --path . --script tests/tower_shot.gd -- --ids=nagae,benkei --from=/tmp/hd --out=/tmp/shots --name=new
      # --from takes what is in that folder and the game's own piece for the rest. No --from = the game's own ("before").
node tools/models/towers.js /tmp/hd base_nagae,base_raijin      # bases only (`bases`: all 45); then copy, import and pack as below
      # --part=head closer; --dress=24, --god: decorations; --cost --dist=60: triangles and draws at about play distance
cp /tmp/hd/towers/<form>.* assets/models/towers/; cp /tmp/hd/vows/<its vows>.* assets/models/vows/
godot --headless --path . --import; godot --headless --path . --script scripts/render/models_pack.gd -- --cats=towers,vows
```
Then `tests/towers_test.gd -- --vows` (84/84) and `tests/towers_battle_test.gd`; `git status` must show no `.glb`.

**A form file**: `(c, TW) => {...}` with `c = { M, head, gun, out, S }`; see `towers/tane.js`, `ozutsu.js` (guns), `onmyo.js` (a floating core), `heisha.js`.
`head` turns with the tower, `gun` also pitches (its origin = the trunnion). Copy V6.2's `HEADS_T.<form>` numbers for `out` exactly: gunY, muzzles, eye,
float, recoil, drum / drumY / armMesh. Those are gameplay; the builder prints MUZZLES MOVED if they differ. Do not build the yoke or the turret
ring: mount.js adds them. `--clear` tells whether the swinging gun cuts its head; keep the head low (under gunY - 0.4) near the middle.
A vow file or VP part must keep its place and reach; V6.2 built vows onto the form's old head, so look at all three vows of a form you redesign.

**No faces, eyes, skulls or crystals on towers** (Noah, Dec 30, 2026; HANDOFF "No faces, no crystals, live fire"). Menace comes from `W = TW.files._war(TW, B, K)` (`_war.js`): `W.blade`,
`W.talons`, `W.lames`, `W.crest`, `W.pipe`, `W.piston`, `W.thorns`, `W.chain`, `W.iris` ... Fire is always live: `TW.flame(B, root, dir, len, r, mats)` or `T.fire`, never a modelled flame.
Look at every new top from 40 m: two round things over a row of points are a face. The beast parts below (`U.eyes`, `U.teeth`, `S.mask`) are left for foes only.

Beasts and guns for any top: `U = TW.files._guns(TW)` (`_guns.js`): `U.eyes` (a negative `lid` scowls), `U.teeth`, `U.lock`, `U.scale`, `U.feather`, `U.gear`, `U.hoop`, `U.tube`, `U.meteor`, `U.bow`, `U.spear`.

Weapons and rope for any top: `A = TW.files.lib_arms(B, TW)`: `A.spear`, `A.head`, `A.katana` (bare or sheathed), `A.tuft` (tassel), `A.rope` (straw rope with paper
strips), `A.tomoe`, and `A.lash` / `A.band`, a third of the triangles of `T.lash` / a small torus. Use those two wherever there are many.

The barracks' tier-3 tops share `towers/barracks_kit.js` (`const Q = TW.files.barracks_kit(TW, B, M)`): banner, sandbag ring, deck, the magi's stone circle and orb
rings, throwing star, caltrop, wound coil, crane hook, seated iron hound. A vow whose extras no longer fit the new top has its own file (`iga`, `nio`, `tetsugen`, `jirai`,
`okuriinu`, `tsuchigumo`): it runs V6.2's `VOW_VIS` / `VOW_PLUS` for the body with a throw-away head, then builds the head's part anew.

**Colours**: use the kit's (`K = window.__ks.B16.towerKit(B, M)`: K.iron, dark, rust, plate, brass, steel, spike, fire, ember, eye, wood, cloth; `M.lac, metal, glow,
cloth, wood...`). They are names, not colours: the game paints them for each vow. `TW.like(K.brass, { k: 0.7, e: 0.2, cls: 'stone' })` = the same, darker /
glowing / another surface. Never `mixHex(M.x[0], ...)`, that bakes one palette in. A colour of its own: `TW.own('#hex', rough, metal, glow, surface)`.
Surfaces (`ks_tower.gdshader` adds the grain, chisel marks, moss, wear): plain, metal, wood (grain runs along the piece by itself), stone, tile, straw,
plaster, cloth. `TW.H` = the humble tier-1 materials.

**Shapes** `T = TW.shapes(B)`: slab / box / beam (bevelled, 44 triangles; use these, not `B.box` with 300), log, lash, stone, ishigaki, ringStones, boulder, roof,
gable, boards, window, lantern, cloth, barrel, turntable, cheek, fire; plus everything in the mob table above (sculpt, sweep, shell, revolve...).
Budget: head + gun about 12-20k triangles, a vow's extras up to 12k. Rows of `B.surf` that come out inside out: reverse them.

## Troops
```
V62=~/v62.html node tools/models/build_troops.js /tmp/hd sword,acap_bow@1,pilot/bow@3 [--stats]      # or: warriors | acap | pilot (all of them: ~5 min, run them side by side)
xvfb-run -a godot --rendering-driver vulkan --path . --script tests/troop_shot.gd -- --ids=sword --from=/tmp/hd --out=/tmp/shots --name=new [--lod=1|2|3] [--stride=1 --walk=0.4 --strike=0.3]
```
- `troops/looks.js` = every line's colours; `troops/parts.js` = the armour kit (`T.cuirass`, `T.sode`, `T.kabuto`, `T.lames` = lapped laced plates...);
  `troops/arms.js` = the weapons (`T.arm.*`, grip at the origin, +Y along the haft); `troops/warriors.js` = the 15 armoured lines (one table `LOOK`);
  `troops/beasts.js` = ninja, construct, colossus, hound, spider; `troops/automaton.js` = the automaton by line and grade.
- A change in parts, arms or looks reaches warriors and automatons alike. Check a weapon held in both hands on `acap_*` and with `tests/pilot_shot.gd`.
- In the game: copy the GLBs to `assets/models/units/` and `assets/models/pilot/` (only the .glb: the .json there are right), `--import`, then
  `models_pack.gd -- --cats=units` and `--cats=pilot` (delete `pilot/parts/` first when all pilots are rebuilt), then the tests in HANDOFF "HD troops".

## The opening story's cast
```
V62=~/v62.html node tools/models/build_story.js /tmp/st lamb,suzu,mother,granny,farmer,boy     # ~15 s each, run them side by side
```
- `story/lamb.js` = Mochi (bones body, head, ears, legs, tail, key, bell; his eyes are put on by scripts/game/story_set.gd so they can change), `story/people.js` = the
  villagers, one table `WHO`. Faces move by scaling small bones (`eyes`, `mouthA` smile, `mouthB` sad, `browL/R`). Copy to `assets/models/story/`, `--import`, `models_pack.gd -- --cats=story`.
- `finish({ao: (p, v) => v})` corrects baked shade where a part will move away (his bell, eyes that close).
