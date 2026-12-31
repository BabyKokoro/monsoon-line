#!/bin/sh
# Runs keys.cjs on a screen of its own with a window manager, so that Chrome gets real keys.
cd "$(dirname "$0")/../../.." && . tools/dev/env.sh
exec xvfb-run -a -s "-screen 0 1280x800x24" sh -c 'openbox >/dev/null 2>&1 & sleep 1; exec node tools/dev/browser/keys.cjs'
