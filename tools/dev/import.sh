#!/bin/sh
# Imports new files, sets the rules for the pictures, and imports again. Prints broken scripts only.
cd "$(dirname "$0")/../.." && . tools/dev/env.sh
"$GODOT" --headless --path game --import 2>&1 | grep -E "SCRIPT|Parse" | head -5
python3 tools/godot/set_imports.py
"$GODOT" --headless --path game --import > /dev/null 2>&1
