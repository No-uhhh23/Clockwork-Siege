#!/bin/bash
# rival_pair.sh <planA> <planB> <seed> [options]: one match of Rival Castles between two real copies of the game, as fast as they run
A=$1; B=$2; S=$3; shift 3; HERE=$(cd "$(dirname "$0")/../.." && pwd); D=/tmp/rival/$A-$B-$S; rm -rf $D; mkdir -p $D
for w in a b; do P=$A; [ $w = b ] && P=$B
  timeout ${LIMIT:-240} godot --headless --path "$HERE" --script tests/rival_match.gd -- --rival=test --pair=$D --me=$w --plan=$P --seed=$S --v "$@" > $D.$w.log 2>&1 &
done; wait
echo "$A-$B $S: $(grep -ah 'RIVAL END' $D.a.log $D.b.log | tr '\n' ' ' | sed 's/RIVAL END//g' | cut -c1-520)"; grep -ah 'SCRIPT ERROR' -A2 $D.?.log | head -4
