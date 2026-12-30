#!/bin/sh
# Puts everything that builds, bakes and photographs the game into $WORK (default /tmp/ml). Safe to run again: what is there is kept.
# Usage: sh tools/dev/setup.sh [godot] [characters] [browser] [models] [voices]        without a word: all of them
set -e
WORK=${WORK:-/tmp/ml}; mkdir -p "$WORK"; HERE=$(cd "$(dirname "$0")" && pwd)
want() { [ -z "$LIST" ] || echo " $LIST " | grep -q " $1 "; }
LIST="$*"
if want godot && [ ! -x "$WORK/godot" ]; then
	base=https://github.com/godotengine/godot/releases/download/4.8-stable
	curl -sSL -o "$WORK/godot.zip" $base/Godot_v4.8-stable_linux.x86_64.zip
	unzip -q -o "$WORK/godot.zip" -d "$WORK" && mv "$WORK/Godot_v4.8-stable_linux.x86_64" "$WORK/godot"
fi
if want godot && [ ! -f ~/.local/share/godot/export_templates/4.8.stable/web_nothreads_release.zip ]; then
	curl -sSL -o "$WORK/templates.tpz" https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz
	mkdir -p ~/.local/share/godot/export_templates/4.8.stable
	unzip -q -o -j "$WORK/templates.tpz" templates/version.txt templates/web_nothreads_release.zip templates/web_nothreads_debug.zip -d ~/.local/share/godot/export_templates/4.8.stable
fi
if want characters; then
	python3 -c 'import bpy' 2>/dev/null || pip install -q --break-system-packages bpy==5.3.1
	python3 -c 'import cv2, scipy, PIL, numpy' 2>/dev/null || pip install -q --break-system-packages numpy scipy pillow opencv-python-headless
	# The body and its bones, and the shapes of the face. Both CC0, at the versions the characters were made with.
	fetch() { [ -d "$3/.git" ] || git clone -q --filter=blob:none --no-checkout "$1" "$3"; git -C "$3" sparse-checkout set --no-cone $4; git -C "$3" checkout -q "$2"; }
	fetch https://github.com/makehumancommunity/mpfb2 30c159e4632ce72a6c0c6ec9650987cf432608cc "$WORK/mpfb2" "/src/mpfb/data/"
	fetch https://github.com/makehumancommunity/makehuman a8bc2d54ff0ac92e78ff71431b1023eda42bf482 "$WORK/makehuman" "/makehuman/data/targets/ /makehuman/data/3dobjs/ /makehuman/data/eyes/"
fi
if want browser; then
	command -v google-chrome > /dev/null || echo "Chrome is missing: the scripts in tools/dev/browser need it"
	[ -d "$WORK/node_modules/puppeteer-core" ] || (cd "$WORK" && npm init -y > /dev/null && npm install --silent puppeteer-core@26 > /dev/null)
fi
if want models; then   # takes triangles out of models, for tools/meshes
	[ -d "$WORK/node_modules/meshoptimizer" ] || (cd "$WORK" && { [ -f package.json ] || npm init -y > /dev/null; } && npm install --silent meshoptimizer@1.3.0 @gltf-transform/core@4.5.1 > /dev/null)
fi
echo "READY. Before anything else in a new shell:  . tools/dev/env.sh"
if want voices; then   # speaks the lines of the commentator and the radio, for tools/audio/build_voices.py
	python3 -c 'import kokoro_onnx, soundfile, scipy' 2>/dev/null || pip install -q --break-system-packages kokoro-onnx soundfile scipy
	mkdir -p "$WORK/voices"
	from=https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0
	[ -s "$WORK/voices/model.onnx" ] || curl -sSL -o "$WORK/voices/model.onnx" $from/kokoro-v1.0.onnx
	[ -s "$WORK/voices/voices.bin" ] || curl -sSL -o "$WORK/voices/voices.bin" $from/voices-v1.0.bin
fi
