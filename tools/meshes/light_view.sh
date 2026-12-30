#!/bin/sh
# Makes the arms and the weapons in the player's hands light. Run it after export_hands.py or export_viewmodels.py. Files that are light already are kept.
# They cover a tenth of the screen but had 30,000 triangles, so each one was only a few pixels large: the slowest thing a graphics card can be given.
# Usage: sh tools/meshes/light_view.sh [names]
set -e
cd "$(dirname "$0")/../.." && . tools/dev/env.sh
for line in hands:6000:2 view_ironhorn:5000:1 view_swiftlet:5600:1 view_bulkhead:4400:1 view_heron:5600:1 view_tern:2600:1 view_grenade:2600:1 view_smoke:2800:1 view_flash:2800:1 view_decoy:2600:1 view_charge:3000:1; do
	n=${line%%:*}; rest=${line#*:}
	[ -z "$*" ] || echo " $* " | grep -q " $n " || continue
	f=game/assets/$n.glb; tmp=$(mktemp)
	if node tools/meshes/lighten.mjs "$f" /dev/null "${rest%:*}" 0 check; then continue; fi
	python3 tools/meshes/seen.py "$f" "$tmp"
	node tools/meshes/lighten.mjs "$f" "$tmp.glb" "${rest%:*}" "${rest#*:}" "$tmp" && mv "$tmp.glb" "$f"; rm -f "$tmp"
done
