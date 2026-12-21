#!/bin/bash
# functions.sh <top N> [surge_fx_profile args]: cost of every GDScript function in a surge (self / total / worst frame / calls),
# read through Godot's remote debugger (godot --profiling only samples one frame a second). REPO= another copy of the game.
R=${REPO:-$(cd "$(dirname "$0")/../.." && pwd)}; export PORT=$((6100 + RANDOM % 800)) TOP=$1; shift
timeout 170 godot --headless --path "$(dirname "$0")/profiler" --script res://srv.gd 2>&1 | grep -v '^$' &
sleep 1.5
timeout 165 godot --headless --remote-debug tcp://127.0.0.1:$PORT --path "$R" --script tests/surge_fx_profile.gd -- "$@" >/tmp/ks_functions.log 2>&1 </dev/null
wait
