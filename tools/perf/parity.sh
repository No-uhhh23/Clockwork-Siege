#!/bin/bash
# parity.sh <steps> <copy dir>... : run each parity_copy.sh copy through the same battle; damage, HP, places, shots, kills and the
# random stream must match (same checksum). EXTRA="--realm=8 --seed=23" picks another battle.
S=$1; shift
for t in "$@"; do (cd "$t" && timeout 200 godot --headless --fixed-fps 60 --path . --script tests/surge_fx_profile.gd -- --steps=$S $EXTRA > "$t.log" 2>&1) & done; wait
for t in "$@"; do echo "$t  $(grep -a PAR "$t.log" | md5sum | cut -c1-8)"; grep -a PAR "$t.log" | tail -2; grep -a 'SCRIPT ERROR' -A2 "$t.log" | head -4; done
