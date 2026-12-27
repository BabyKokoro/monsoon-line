#!/bin/sh
# Exports the installable web version. Usage: GODOT=/path/to/godot sh tools/web/build.sh [test]
# With "test" it becomes the trial version: its own name, its own saved copy and its own settings.
set -e
cd "$(dirname "$0")/../.."
rm -rf build/web && mkdir -p build/web
"${GODOT:-godot}" --headless --path game --import > /dev/null 2>&1
preset=Web; [ "$1" = test ] && preset="Web Trial"   # the trial has tools and characters that the real game does not contain
"${GODOT:-godot}" --headless --path game --export-release "$preset" ../build/web/index.html
python3 tools/web/patch_engine.py build/web/index.js $1
gzip -9 build/web/index.pck build/web/index.wasm   # unpacked by the start page
cp design/logo/monsoon_line_logo.svg build/web/load_logo.svg
cp game/web/load_picture.jpg build/web/
cp game/ui/fonts/saira-latin-400-normal.woff2 build/web/load_text.woff2
cp game/ui/fonts/saira-latin-600-normal.woff2 build/web/load_strong.woff2
cp game/ui/fonts/saira-extra-condensed-latin-800-normal.woff2 build/web/load_title.woff2
python3 - "$1" <<'P'
import hashlib,json,pathlib,sys
trial=sys.argv[1]=='test'; d=pathlib.Path('build/web'); page=(d/'index.html').read_text(); assert '__TRIAL__' in page; (d/'index.html').write_text(page.replace('__TRIAL__','Trial version' if trial else '').replace('<title>Monsoon Line</title>','<title>Monsoon Line Test</title>' if trial else '<title>Monsoon Line</title>'))
m=json.loads((d/'index.manifest.json').read_text()); m['name']='Monsoon Line Test' if trial else 'Monsoon Line'; (d/'index.manifest.json').write_text(json.dumps(m))
(d/'index.offline.html').unlink(missing_ok=True)
names=sorted(f.name for f in d.iterdir() if f.name!='index.service.worker.js'); h=hashlib.sha256()
for n in names: h.update(n.encode()); h.update((d/n).read_bytes())
t=pathlib.Path('tools/web/service_worker.js').read_text().replace('__VERSION__',h.hexdigest()[:12]).replace('__FILES__',json.dumps(names)).replace('__NAME__','monsoon-line-test' if trial else 'monsoon-line')
(d/'index.service.worker.js').write_text(t)
P
echo "WEB BUILD OK"
