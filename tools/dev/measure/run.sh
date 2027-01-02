#!/bin/sh
# Plays matches without a picture and writes down what the scripts beside this one count. Two at a time, each with settings of its own.
# Usage: sh tools/dev/measure/run.sh match|eyes|why|duel <root of a copy of the repository> <file for the results> <minutes> level [level ...]
#        SEEDS="1 2 3" JOBS=2. To compare two versions: the same seeds for both, each in its own copy.
# The sums afterwards: python3 tools/dev/measure/matchsum.py <file>, eyesum.py <file>, whysum.py <file>
here=$(cd "$(dirname "$0")" && pwd); cd "$here/../../.." && . tools/dev/env.sh
what=$1; root=$2; out=$3; min=$4; shift 4
case $what in match) from=$here/../shots/match.gd;; *) from=$here/${what}_measure.gd;; esac
name=_m_${what}_$$; cp "$from" "$root/game/$name.gd"; : > "$out"
for l in "$@"; do for s in ${SEEDS:-1 2 3}; do
	(d=$(mktemp -d); LEVEL=$l SEED=$s MUCH=$min XDG_DATA_HOME=$d timeout ${MOST:-3400} "$GODOT" --headless --path "$root/game" --fixed-fps 60 -s "res://$name.gd" > "$d/log" 2>&1 & run=$!
	# A script error stops the script but not the engine: then there is nothing to wait for.
	while kill -0 $run 2> /dev/null; do sleep 2; grep -q "at: go (res" "$d/log" && kill $run 2> /dev/null; done
	grep -E "SHOT|SCRIPT|Parse|at: res|at: [a-z_]* \(res" "$d/log" | head -80 >> "$out"; rm -rf "$d") &
	while [ "$(ps -o ppid= -C sh | grep -c "^ *$$\$")" -gt "${JOBS:-2}" ]; do sleep 1; done
done; done
wait; rm -f "$root/game/$name.gd" "$root/game/$name.gd.uid"; echo done >> "$out"
