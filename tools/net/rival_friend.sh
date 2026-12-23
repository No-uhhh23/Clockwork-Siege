#!/bin/bash
# rival_friend.sh [dir]: tests/rival_friend_test.gd in two copies of the game on this machine
D=${1:-/tmp/rf}; HERE=$(cd "$(dirname "$0")/../.." && pwd); mkdir -p "$D"; rm -f "$D"/host.* "$D"/join.*
for w in host join; do
  XDG_DATA_HOME=$(mktemp -d) timeout ${LIMIT:-150} godot --headless --path "$HERE" --script tests/rival_friend_test.gd -- --me=$w --dir="$D" > "$D/$w.log" 2>&1 &
done; wait
grep -ah 'RIVAL FRIEND\|^BAD' "$D"/*.log; grep -ah 'SCRIPT ERROR\|Parse Error' -A3 "$D"/*.log | head -${ERRS:-12}
