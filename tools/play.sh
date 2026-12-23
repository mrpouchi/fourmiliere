#!/bin/sh
# Plays the real game by itself in a hidden window and saves pictures. Usage:
#   tools/play.sh /abs/prefix [--mode=play|title|choose|pause|results] [--char=reine] [--seed=7] [--floor=2]
#                 [--room=shop] [--boss=wqueen] [--items=split,pierce] [--at=30,120,300] [--size=1152x648] [--idle] [--god]
# Pictures are prefix-<frame>.png. The player's save file is never touched.
cd "$(dirname "$0")/.." || exit 2
prefix=$1; shift
size=1152x648
for a in "$@"; do case $a in --size=*) size=${a#--size=};; esac; done
log=$(mktemp)
perl -e 'alarm 170; exec @ARGV' godot --path . --windowed --resolution "$size" --position 20000,20000 --audio-driver Dummy -s res://tools/play.gd -- "--prefix=$prefix" "$@" >"$log" 2>&1
grep -vE "RID alloc|leaked|cleanup|finalize|still in use|^Godot Engine|^Metal|^Vulkan|^$|^OpenGL" "$log" | head -60
rm -f "$log"
