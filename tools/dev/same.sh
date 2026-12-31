#!/bin/sh
# Plays the same fights with this version of the code and with another one, and compares everything that happens.
# Usage: sh tools/dev/same.sh [other version, main if left out] ["seeds"] [seconds]
cd "$(dirname "$0")/../.." && . tools/dev/env.sh
other=${1:-origin/main}; seeds=${2:-1 2 3}; here=$(pwd); a="$WORK/same_a"; b="$WORK/same_b"
rm -rf "$a" "$b"; mkdir -p "$a" "$b"
git archive "$other" | tar -x -C "$a"; git ls-files -co --exclude-standard | while read -r f; do [ -e "$f" ] && printf '%s\n' "$f"; done | tar -c -T - | tar -x -C "$b"
bad=0
for d in "$a" "$b"; do
	cd "$d" && sh tools/dev/import.sh > /dev/null 2>&1; cp "$here/tools/dev/shots/same.gd" game/_shot.gd
	for s in $seeds; do SEED=$s SECONDS_=${3:-60} timeout 900 "$GODOT" --headless --fixed-fps 60 --path game -s res://_shot.gd 2>&1 | grep -E "SHOT|SCRIPT ERROR|Parse"; done > out.txt
done
cat "$b/out.txt"; diff "$a/out.txt" "$b/out.txt" > /dev/null || bad=1
[ -s "$a/out.txt" ] || bad=1
if [ $bad = 0 ]; then echo "SAME: every number agrees with $other"; else echo "DIFFERENT from $other"; exit 1; fi
