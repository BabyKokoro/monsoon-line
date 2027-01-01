#!/bin/sh
# Runs one of tools/dev/shots that only measures: no picture, as fast as the processor can.
# Usage: sh tools/dev/measure.sh trigger [survive|hold|eye] [turns or seconds]
cd "$(dirname "$0")/../.." && . tools/dev/env.sh
cp "tools/dev/shots/$1.gd" game/_measure.gd
ONLY="$2" MUCH="$3" timeout 3000 "$GODOT" --headless --path game --fixed-fps 60 -s res://_measure.gd 2>&1 | grep -E "SCRIPT|Parse|SHOT"
rm -f game/_measure.gd game/_measure.gd.uid
