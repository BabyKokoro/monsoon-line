"""The character library. Every finished character is kept in characters/<id>/ and is never overwritten.
python3 tools/characters/library.py list              what there is
python3 tools/characters/library.py check             every file is there and unchanged
python3 tools/characters/library.py save <id> <team> [folder]  keep the character that is in the game now, under a new id
python3 tools/characters/library.py use <id> [folder]          put a character into the game, in the place of its team
The folder is seen from game/assets: starters holds the two characters that everybody begins with."""
import hashlib,json,pathlib,shutil,struct,sys
ROOT=pathlib.Path(__file__).resolve().parents[2]; BOX=ROOT/'characters'; GAME=ROOT/'game'/'assets'; BOOK=BOX/'characters.json'
def names(team): return [f'char_{team}.glb',f'char_{team}_far.glb']+[f'{k}_{team}_{p}.png' for k in('char','helmet') for p in('colour','normal','surface')]
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()[:16]
def book(): return json.loads(BOOK.read_text()) if BOOK.exists() else {}
def write(b): BOOK.write_text(json.dumps(b,indent=1,ensure_ascii=False)+'\n')
def facts(glb):
    d=glb.read_bytes(); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); a=j['accessors']; m=next(m for m in j['meshes'] if m['name'].startswith('char_')); p=m['primitives'][0]
    return dict(triangles=a[p['indices']]['count']//3,separate_parts='TEXCOORD_1' in p['attributes'],living_eyes=any(m['name'].startswith('eyes_') for m in j['meshes']))
def save(i,team,folder='',extra=(),**about):
    b=book(); assert i not in b,f'{i} exists already. A finished character is never overwritten, choose a new id'
    to=BOX/i; to.mkdir(parents=True); source=GAME/folder; every=names(team)+list(extra)   # extra: the sleeves of the player's own arms
    for f in every: shutil.copyfile(source/f,to/f)
    b[i]=dict(team=team,**about,**facts(to/f'char_{team}.glb'),files={f:sha(to/f) for f in every}); write(b); print('SAVED',i)
def check():
    bad=[f'{i}/{f}' for i,c in book().items() for f,h in c['files'].items() if not (BOX/i/f).exists() or sha(BOX/i/f)!=h]
    print(('FAIL ' if bad else 'PASS ')+f'the library keeps {len(book())} characters unchanged',*bad); return not bad
def use(i,folder=''):
    c=book()[i]
    for f in c['files']: shutil.copyfile(BOX/i/f,GAME/folder/f)
    import limbs,sleeves; limbs.main([]); sleeves.main([])   # boots and pads that go along with the leg, and straight sleeves
    print('IN THE GAME',i,'as',c['team'])
if __name__=='__main__':
    a=sys.argv[1:] or ['list']
    if a[0]=='check': sys.exit(0 if check() else 1)
    elif a[0]=='save': save(*a[1:4])
    elif a[0]=='use': use(*a[1:3])
    else: [print(f"{i:18} {c['team']:6} {c.get('name') or 'no name yet':16} parts {'yes' if c['separate_parts'] else 'no':4} eyes {'yes' if c['living_eyes'] else 'no'}") for i,c in book().items()]
