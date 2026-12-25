#!/bin/sh
# Captures design/ui/*.html into design/preview. Needs Google Chrome.
cd "$(dirname "$0")"; mkdir -p ../preview; for f in ${1:-*.html}; do n=$(basename $f .html); timeout 60 google-chrome --headless --no-sandbox --disable-gpu --allow-file-access-from-files --hide-scrollbars --force-device-scale-factor=1.5 --window-size=1280,720 --virtual-time-budget=4000 --screenshot=$PWD/../preview/$n.png file://$PWD/$f >/dev/null 2>&1; done
