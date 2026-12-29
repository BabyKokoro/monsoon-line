#!/bin/sh
# Runs one of tools/dev/shots in the real engine without a screen. Pictures go to $WORK/shots.
# Usage: sh tools/dev/shoot.sh fighters [what] [1280x720]
cd "$(dirname "$0")/../.." && . tools/dev/env.sh
size=${3:-1280x720}; mkdir -p "$WORK/shots"; cp "tools/dev/shots/$1.gd" game/_shot.gd
ONLY="$2" OUT="$WORK/shots/" timeout 500 xvfb-run -a -s "-screen 0 1920x1200x24" "$GODOT" --path game --fixed-fps 60 --resolution "$size" -s res://_shot.gd 2>&1 | grep -E "SCRIPT|Parse|SHOT|SHADER ERROR"
rm -f game/_shot.gd game/_shot.gd.uid
