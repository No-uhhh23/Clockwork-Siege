#!/bin/bash
# coop_menu.sh [dir]: tests/coop_menu_test.gd in two copies of the game on this machine
D=${1:-/tmp/cm}; HERE=$(cd "$(dirname "$0")/../.." && pwd); mkdir -p "$D"; rm -f "$D"/host.* "$D"/join.*
for w in host join; do
  XDG_DATA_HOME=$(mktemp -d) timeout ${LIMIT:-150} godot --headless --path "$HERE" --script tests/${T:-coop_menu_test}.gd -- --real-save --me=$w --dir="$D" $ARGS > "$D/$w.log" 2>&1 &
done; wait
grep -ah 'COOP MENU\|^BAD' "$D"/*.log; grep -ah 'SCRIPT ERROR\|Parse Error' -A3 "$D"/*.log | head -${ERRS:-12}
