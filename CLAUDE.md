# Clockwork Siege (Godot): rules for Claude

Read `HANDOFF.md` first. It is the shared map of the project and the OPEN WORK list.

## What this is
- Noah's 3D tower-defense game, being converted from a single-file three.js browser game to **Godot 4.8**
  (Forward+, Jolt physics, **GDScript**).
- Project root: `C:\Users\noahm\OneDrive\Documents\clockwork-siege` (this folder).
- The original game is the reference for every system:
  - `C:\Users\noahm\Downloads\Clockwork\Clockwork_SiegeV6.2.html`: the last three.js build (~47k lines of JS; Noah's music is embedded as base64 at the end).
  - `C:\Users\noahm\Downloads\Clockwork\Clockwork_Siege_HANDOFF_B54.txt`: the full design history, batch by batch (1-53), with every tuning number and Noah's rules.
  - Grep these; never read them whole.

## Tools
- **Ziva (MCP server `ziva-godot`)**: the live Godot editor on Noah's PC. Use it to run the game, send input, take screenshots and read
  Godot errors. Godot must be open on this project with Ziva signed in. Start with `get_godot_errors` after any change.
- Headless checks: `godot --headless --path . --script tests/smoke_test.gd`. Screenshots: `tests/shots.gd -- --out=shots`; model gallery: `tests/gallery.gd -- --cat=towers`.
- Asset/data export from V6.2: `tools/extract/` (see HANDOFF.md, Port foundation). Export, don't hand-translate, anything V6.2 builds.

## How Noah works
- Noah talks to the agent in charge (Claude Code in this folder). That agent plans, splits work into chunks from OPEN WORK, and
  delegates chunks to subagents; it checks their results before marking anything done.
- After each finished chunk: update `HANDOFF.md` (the system's own section + OPEN WORK), so a sudden stop is always safe.
- Small, targeted edits. Keep the frame rate high: the game must run on Chromebook-level PCs and look great on his RTX 3060 Ti.
- All in-game text in ENGLISH (Japanese only for small flourishes). Clean UI: icons and pictures, not walls of text.
- Noah dislikes repeated permission prompts: write only inside this project folder.
- Git: repo `No-uhhh23/Clockwork-Siege`, branch `godot` (never `main`, which is the three.js version). Commit and push after each
  finished chunk. If this folder has no `.git` yet, connect it as HANDOFF.md OPEN WORK says.
- `addons/ziva_agent` is installed per machine: never commit it or include it in snapshots.
