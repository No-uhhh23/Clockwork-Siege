# How to work on Clockwork Siege (Godot) as a Claude agent

## Where the game lives
- Real project on Noah's Windows PC: `C:\Users\noahm\Downloads\Clockwork\clockwork-siege` (Godot 4.8, Forward+, Jolt physics, GDScript).
- The three.js original and its history: `C:\Users\noahm\Downloads\Clockwork` (`Clockwork_SiegeV6.2.html`, `Clockwork_Siege_HANDOFF_B54.txt`).
- GitHub copy: `No-uhhh23/Clockwork-Siege`, branch **`godot`** (orphan branch: `main` is the three.js version and its
  playable index.html; never merge `godot` into `main`). Cloud agents clone only that branch.
- Read `HANDOFF.md` and `CLAUDE.md` at the project root first.
- Exclude `addons/ziva_agent` (Ziva AI plugin) from snapshots and commits.

## Option A: work on the PC directly (the agent in charge)
1. Open the project in Godot 4.8. Ziva loads from `addons/ziva_agent`; sign in through its dock.
2. Ziva's MCP server (`ziva-godot`) is already registered user-wide in Claude Code.
3. Start Claude Code in the project folder (`cd C:\Users\noahm\Downloads\Clockwork\clockwork-siege` then `claude`), or reach it
   through Remote Control. Test: "Use ziva-godot's get_godot_errors tool to check this project for errors."

## Option B: work in the cloud (delegated chunks)
1. `git clone --branch godot --single-branch --depth 1 https://github.com/No-uhhh23/clockwork-siege` (do not clone `main`:
   it holds every 16 MB HTML build). Work on a branch off `godot` and merge finished work into `godot`.
2. Download the Godot 4.8 Linux build from github.com/godotengine/godot releases (`Godot_v4.8-stable_linux.x86_64.zip`).
3. `godot --headless --path . --import` once.
4. Tests: `godot --headless --path . --script tests/<name>.gd`; shots via `xvfb-run` + `--rendering-driver opengl3`.
5. Run tests one at a time.
