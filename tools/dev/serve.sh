#!/bin/sh
# Serves the last trial build at the same address as on GitHub Pages: http://localhost:8060/monsoon-line/test/
cd "$(dirname "$0")/../.." && . tools/dev/env.sh
rm -rf "$WORK/site" && mkdir -p "$WORK/site/monsoon-line" && cp -r build/web "$WORK/site/monsoon-line/test"
cd "$WORK/site" && exec python3 -m http.server 8060
