#!/bin/sh
# Pictures of every character, weapon and place from all sides, in design/assets. Run it again for a new one: sh tools/dev/catalog.sh reid_hollis
# Usage: sh tools/dev/catalog.sh [people|weapons|map|an id]      Needs xvfb and Pillow.
cd "$(dirname "$0")/../.." && . tools/dev/env.sh
rm -f "$WORK"/shots/catalog_*
for what in ${1:-people weapons map}; do sh tools/dev/shoot.sh catalog "$what" "$([ "$what" = map ] && echo 1280x720 || echo 1000x1000)"; done
python3 tools/dev/catalog.py "$WORK/shots"
