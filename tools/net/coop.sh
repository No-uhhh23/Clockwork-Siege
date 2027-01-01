#!/bin/bash
# [T=another_test] coop.sh <dir> [test options...]: two copies of the game on this machine, one battle. Each gets its own save folder. DRAW=1 draws them (xvfb, Vulkan)
D=$1; shift; HERE=$(cd "$(dirname "$0")/../.." && pwd); [ -e "$D/project.godot" ] || [ -e "$D/.git" ] && { echo "$D is a copy of the game: name an empty folder for the output"; exit 2; }; rm -rf "$D"; mkdir -p "$D/h" "$D/g"
if [ -n "$DRAW" ]; then R="xvfb-run -a -s '-screen 0 1280x720x24' godot --rendering-driver vulkan --audio-driver Dummy --resolution ${SIZE:-1280x720}"; else R="godot --headless"; fi
for w in h g; do
  [ $w = h ] && C=host || C=join
  (XDG_DATA_HOME="$D/$w" eval timeout ${LIMIT:-280} $R $GODOT_ARGS --path "$HERE" --script tests/${T:-coop_test}.gd -- --coop=$C --dir="$D" "$@" > "$D/$w.out" 2>&1) &
done
while [ -n "$(jobs -r)" ]; do sleep 1   # a copy that broke early must not leave the other waiting
  if grep -aqs 'Parse Error\|Compile Error\|_test.gd:' "$D"/?.out; then pkill -f -- "--dir=$D"; fi
done
grep -ah 'COOP\|live after' "$D"/?.out; grep -ah 'SCRIPT ERROR' -A2 "$D"/?.out | sort | uniq -c | sort -rn | head -${ERRS:-20}
[ -z "$T" ] && python3 "$HERE/tools/net/coop_compare.py" "$D"
