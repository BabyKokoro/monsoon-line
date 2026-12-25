"""Rewrites the generated tables in docs/Economy.md so the document always matches items.json."""
import json,pathlib,re
R=pathlib.Path(__file__).parents[1]; D=json.loads((R/'data/items.json').read_text()); f=lambda n:f'{n:,}'.replace(',','.')
src=dict(start='Dimiliki sejak awal',shop='Shop',title='Title',mode='Mode Bomb'); NOTE={}
def dmg(x): return '-' if 'damage' not in x else str(x['damage']) if x.get('pellets',1)==1 else f"{x['pellets']} x {x['damage']}"
def table(ws): return '| Nama | Jenis | Tingkat | Sumber | Points | Kerusakan | Peluru per menit | Magazen | Ciri |\n|---|---|---|---|---|---|---|---|---|\n'+'\n'.join(f"| {x['name']} | {x['class']} | {x['tier']} | {src[x['source']]} | {f(x['price']) if x['price'] else 'Gratis'} | {dmg(x)} | {x.get('rpm','-')} | {x.get('magazine','-')} | {x['note']} |" for x in ws)
g='| Nama | Slot | Pangkat ke- | Points | Efek | Rilis |\n|---|---|---|---|---|---|\n'+'\n'.join(f"| {x['name']} | {x['slot']} | {x['rank']} | {f(x['price'])} | {x['effect']} | {x['release']} |" for x in D['gear'])
W=D['weapons']; parts=dict(START=table([w for w in W if w['source']=='start']),SHOP=table([w for w in W if w['source']=='shop']),TITLE=table([w for w in W if w['source']=='title']),GEAR=g)
p=R/'docs/Economy.md'; t=p.read_text()
for k,v in parts.items(): t,n=re.subn(f'(<!-- {k} -->\n).*?(\n<!-- /{k} -->)',lambda m:m[1]+v+m[2],t,flags=re.S); assert n==1,k
p.write_text(t)
