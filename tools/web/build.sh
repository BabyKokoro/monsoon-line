#!/bin/sh
# Exports the installable web version. Usage: GODOT=/path/to/godot sh tools/web/build.sh
set -e
cd "$(dirname "$0")/../.."
rm -rf build/web && mkdir -p build/web
"${GODOT:-godot}" --headless --path game --import > /dev/null 2>&1
"${GODOT:-godot}" --headless --path game --export-release Web ../build/web/index.html
gzip -9 build/web/index.pck build/web/index.wasm   # unpacked by the start page
cp design/logo/monsoon_line_logo.svg build/web/load_logo.svg
cp game/web/load_picture.jpg build/web/
cp game/ui/fonts/saira-latin-400-normal.woff2 build/web/load_text.woff2
cp game/ui/fonts/saira-latin-600-normal.woff2 build/web/load_strong.woff2
cp game/ui/fonts/saira-extra-condensed-latin-800-normal.woff2 build/web/load_title.woff2
python3 - <<'P'
import hashlib,json,pathlib
d=pathlib.Path('build/web'); (d/'index.offline.html').unlink(missing_ok=True)
names=sorted(f.name for f in d.iterdir() if f.name!='index.service.worker.js'); h=hashlib.sha256()
for n in names: h.update(n.encode()); h.update((d/n).read_bytes())
t=pathlib.Path('tools/web/service_worker.js').read_text().replace('__VERSION__',h.hexdigest()[:12]).replace('__FILES__',json.dumps(names))
(d/'index.service.worker.js').write_text(t)
P
echo "WEB BUILD OK"
