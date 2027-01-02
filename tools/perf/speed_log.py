#!/usr/bin/env python3
"""speed_log.py FILE: the game's own record of real battles (scripts/ui/speed_log.gd), one line a wave, then frame work by number of foes.
On Noah's PC: %APPDATA%\\Godot\\app_userdata\\Clockwork Siege\\speed_log.jsonl"""
import json, sys
rows, broken = [], 0
for l in open(sys.argv[1], encoding="utf-8", errors="replace"):
    try:
        r = json.loads(l); r["work"], r["by_foes"]; rows.append(r)
    except (ValueError, KeyError, TypeError): broken += bool(l.strip())
if broken: print(broken, "damaged lines skipped")
print("when                 map wave x  foes avg/max  work avg/mid/p95/max  >12.5   gap avg/p95   card avg  gfx     clock (slow half seconds)  slowest half second")
bands = {}
for r in rows:
    w, g, s = r["work"], r["gap"], r["worst"]
    print(f'{r["t"]} {r["map"]:>4} {r["wave"]:>4} {r["speed"]} {r["foes"][0]:>6}/{r["foes"][1]:<5} {w["avg"]:>6}/{w["mid"]}/{w["p95"]}/{w["max"]:<6} {w["over12"]:>5}% {g["avg"]:>6}/{g["p95"]:<6} {r["card"][0]:>7}  {r["gfx"]:<7} {"x%s (%s%%)" % tuple(r["clock"]) if "clock" in r else "-":<11}',
          f'{s.get("work")} ms, {s.get("foes")} foes, {s.get("shots")} shots, {s.get("towers")}')
    for k, (n, avg, over) in r["by_foes"].items():
        b = bands.setdefault((int(k), r["speed"]), [0, 0.0, 0.0]); b[0] += n; b[1] += n * avg; b[2] += n * over
print("\nfoes     speed  frames   work a frame   over 12.5 ms")
for (k, sp), (n, t, o) in sorted(bands.items()): print(f"{k:>3}-{k + 99:<4} x{sp} {n:>8} {t / n:>9.1f} ms {o / n:>12.1f}%")
print("\nsingle long frames: wave, seconds in, gap / work ms, foes, new pipelines, what came just before, models read in mid-battle")
for r in rows:
    for j in r.get("jolts", []): print(f'{r["t"]} w{r["wave"]:<3} {j["at"]:>6} s {j["gap"]:>6}/{j["work"]:<6} {j["foes"]:>4} foes {j["pipes"]:>3} pipes {j.get("steps", ""):>2} steps  {" ".join(j["after"])}  {" ".join(j["read"])}')
