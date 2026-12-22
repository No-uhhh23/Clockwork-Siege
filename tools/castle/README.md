# The HD castle

The castle is still built by V6.2's own code (so every place, size and gameplay number is V6.2's), but the shapes it is built from are ours.

- `open.js` opens the V6.2 page with the kit in it. `SWAP` lists the few text replacements inside V6.2's long functions (each must match an
  exact number of times, or the export stops). `KS_V62LOOK=1` gives V6.2's own shapes, for comparing.
- `kit.js` (`window.CK`): what V6.2's castle kit (KitB) is made of: stones, round tiles, ridges, demon tiles, golden fish, gates; baked AO.
  `CK.piece(name, W, (b, K, ...args) => ...)` replaces one of V6.2's `CB` pieces and makes it a SHARED piece: stored once
  (`assets/castle/kitp`), copied wherever it stands. `CK.fine(b)` = small detail that casts no shadow and is left out on Low graphics.
- `pieces/yard.js` yard and outer wall, `guns.js` cannons and gun ports, `crown.js` phoenix, spires, orrery, jewels, `machines.js` clocks,
  gears, sky lanterns, keep weapons, braziers, rods, the Castle Dragon.

Shapes come from `tools/models/kit.js` (see `tools/models/README.md`). `HD.tol` = how far a round shape may be from round, in metres: raise it
to spend fewer triangles.

    export KS_HTML=/path/to/Clockwork_SiegeV6.2.html
    STAGES=16,17 COSTS=1 node tools/extract/export_castle.js /tmp/x stages works     # COSTS=1 lists what the shared pieces cost
    node tools/extract/export_castle.js /tmp/x perim guns keep boons banners asc     # asc also writes the 50 golden roofs (gold = only those)
    PERIM=0 node tools/extract/export_castle.js /tmp/x0 perim                        # one of the 4 wall radii (they are slow: run 4 side by side)
    xvfb-run -a godot --rendering-driver opengl3 --path . --script scripts/castle/castle_pack.gd -- --src=/tmp/x/castle --only=kitp   # first
    xvfb-run -a godot --rendering-driver opengl3 --path . --script scripts/castle/castle_pack.gd -- --src=/tmp/x/castle --only=stage_16,...

A changed piece gets the same id, so its `kitp` file is simply replaced; pieces that no stage, works or outer wall lists any more must be
deleted by hand (`kitp/w_*.res` belong to the keep weapons and golden roofs: named by content, so a changed one leaves its old file behind).
`CK.near(true)` = rounder, for pieces seen close up (keep weapons, wall guns, braziers, the dragon).
Several exports can run side by side in different folders (3 at once on 4 cores); a full export takes about 20 minutes.

Look at it: `tests/castle_shots.gd` (whole castle, prints triangles drawn), `tests/castle_pieces_shot.gd` (one weapon or part, close).
