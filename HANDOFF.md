# Clockwork Siege (Godot): handoff notes

Notes for whoever (human or AI) picks this project up next. Each part of the game keeps its own section; update yours when
you change it. The three.js original and its batch 1-53 history are one folder up (see CLAUDE.md).

## OPEN WORK

**Phase 0: setup (DONE, Dec 20).** Godot 4.8 project (Forward+, Jolt), placeholder main scene, `tests/smoke_test.gd` and
`tests/shots.gd`, Ziva copied in from The Wall for the live-editor MCP.

**Phase 1: conversion plan (NEXT).** Map the V6.2 systems to Godot scenes/scripts and pick the order. The original's systems (its
`window.__ks` hooks name them): World (terrain, maps, 12 realms), Nav (pathing around obstacles to the center), Enemies + enemy models
+ Crowd (hordes of 300+), Waves + Battle + the siege director, Towers (data, models, vows, MOUNT_TABLE) + Possess (captain inside a
tower, aiming), Captain (sword combat, arms paths, gear/armour looks, hops between towers), Units / Barracks, Castle + Keep (50
stages, relics, upgrades), Bosses / giants / warlords, Loot / gear / cards, HUD + UI + menus + lessons, Audio (Noah's music with
adaptive stems, foley, horns), Save, Settings + adaptive performance.
Suggested order: core loop first (world -> captain on foot -> enemies pathing to the castle -> waves -> one tower + possession),
then the rest system by system, then the art and audio passes.

**GitHub:** `No-uhhh23/Clockwork-Siege`, branch `godot` (see CONNECT_TO_CLOCKWORK.md). FIRST TIME ON THE PC: this folder is not a git
repo yet. Connect it once with `git init -b godot`, `git remote add origin https://github.com/No-uhhh23/clockwork-siege`,
`git fetch origin godot`, `git reset origin/godot`, `git branch -u origin/godot` (the files already match the branch).
After each finished chunk: commit, push, update this file.

**Not set up yet:** export presets / Windows build.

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
