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
import datetime,hashlib,json,pathlib,sys
trial=sys.argv[1:]==['test']; d=pathlib.Path('build/web'); name='monsoon-line-test' if trial else 'monsoon-line'
# The two big files go out in pieces of 8 MB: far below the 100 MB that GitHub takes for one file, and a broken download goes on where it stopped.
pieces={}
for big in('index.pck','index.wasm'):
    data=(d/(big+'.gz')).read_bytes(); (d/(big+'.gz')).unlink(); pieces[big]=[]
    for i in range(0,len(data),8_000_000):
        part=data[i:i+8_000_000]; f='piece-'+hashlib.sha256(part).hexdigest()[:16]+'.bin'; (d/f).write_bytes(part); pieces[big].append([f,len(part)])
def fill(text,**k):
    for a,b in k.items(): assert '__'+a+'__' in text,a; text=text.replace('__'+a+'__',b)
    return text
page=fill((d/'index.html').read_text(),TRIAL='Trial version' if trial else '',NAME=name,PIECES=json.dumps(pieces))
if trial: page=page.replace('<title>Monsoon Line</title>','<title>Monsoon Line Test</title>')
(d/'index.html').write_text(page)
m=json.loads((d/'index.manifest.json').read_text()); m['name']='Monsoon Line Test' if trial else 'Monsoon Line'; (d/'index.manifest.json').write_text(json.dumps(m))
(d/'index.offline.html').unlink(missing_ok=True)
small=sorted(f.name for f in d.iterdir() if f.name!='index.service.worker.js' and not f.name.startswith('piece-')); h=hashlib.sha256()
for n in small: h.update(n.encode()); h.update((d/n).read_bytes())
version=h.hexdigest()[:12]; now=datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=7)))
(d/'index.html').write_text(fill(page,VERSION=version,BUILT=now.strftime('%-d %b %Y %H.%M')+' WIB'))
(d/'version.txt').write_text(version+'\n')
(d/'index.service.worker.js').write_text(fill(pathlib.Path('tools/web/service_worker.js').read_text(),VERSION=version,FILES=json.dumps(small),NAME=name))
print('version',version,'pieces',sum(map(len,pieces.values())),'largest file',max(f.stat().st_size for f in d.iterdir())//1000,'kB')
P
echo "WEB BUILD OK"
