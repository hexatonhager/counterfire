#!/bin/bash
GODOT=/mnt/archil/buffy/home/tools/Godot_v4.7.2-stable_linux.x86_64
ROOT=$(pwd)
size="$1"; map="$2"; seed="$3"; ticks="$4"
d=/tmp/ud-rp-$size-$map-$seed
rm -rf "$d"; mkdir -p "$d"
XDG_DATA_HOME="$d" timeout 280 "$GODOT" --headless --path "$ROOT" -s res://tools/cf_repath_count.gd -- "$size" "$map" "$seed" "$ticks" 2>&1 | grep -E "REPATH|SCRIPT ERROR"
