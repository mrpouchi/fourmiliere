#!/bin/sh
# Renders a studio scene to a PNG without stealing focus. Usage:
#   tools/shot.sh res://tools/shots/hero.gd /abs/out.png [--size=1152x648 --frames=20 --every=6 --count=9]
# Prints Godot's script errors, if any. Exit 0 when the picture exists.
cd "$(dirname "$0")/.." || exit 2
scene=$1; out=$2; shift 2
rm -f "$out"
log=$(mktemp)
perl -e 'alarm 120; exec @ARGV' godot --path . --windowed --resolution 64x64 --position 20000,20000 --audio-driver Dummy -s res://tools/studio.gd -- "--scene=$scene" "--out=$out" "$@" >"$log" 2>&1
grep -E "SCRIPT ERROR|ERROR:|Parse Error|at: |SHADER|error\(|saved " "$log" | grep -v "RID alloc\|leaked\|cleanup\|finalize\|still in use" | head -40
rm -f "$log"
[ -f "$out" ]
