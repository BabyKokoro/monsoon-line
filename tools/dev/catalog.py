"""Second half of catalog.sh: cuts the pictures to one size for each thing, saves them as webp with a clear background, and makes one sheet of each."""
import glob,json,pathlib,sys
from PIL import Image,ImageDraw,ImageFont
R=pathlib.Path(__file__).resolve().parents[2]; A=R/'design'/'assets'; SIDES=['front','front_left','left','back_left','back','back_right','right','front_right','top','bottom']
names={w['id']:w['name'] for w in json.loads((R/'data'/'items.json').read_text())['weapons']}; fonts=sorted(glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf',recursive=True)); font=lambda s:ImageFont.truetype(fonts[0],s) if fonts else ImageFont.load_default()
got={}
for f in pathlib.Path(sys.argv[1]).glob('catalog_*.png'):
    n=f.stem[8:]
    if n.startswith('map_'): (A/'map').mkdir(parents=True,exist_ok=True); Image.open(f).convert('RGB').save(A/'map'/(n[4:]+'.webp'),quality=88); continue
    side=max((s for s in SIDES if n.endswith('_'+s)),key=len); got.setdefault(n[:-len(side)-1],{})[side]=Image.open(f).convert('RGBA')
for n,p in sorted(got.items()):
    person=n.endswith(('_hands','_armed')); i,kind=(n.rsplit('_',1) if person else (n,'')); to=A/('characters' if person else 'weapons')/i/kind; to.mkdir(parents=True,exist_ok=True)
    b=[x.getbbox() for x in p.values()]; assert all(b),n; m=14; box=(max(0,min(x[0] for x in b)-m),max(0,min(x[1] for x in b)-m),max(x[2] for x in b)+m,max(x[3] for x in b)+m)
    p={k:x.crop(box) for k,x in p.items()}; [p[k].save(to/(k+'.webp'),quality=90,method=6) for k in p]; order=[k for k in SIDES if k in p]
    w,h=p[order[0]].size; s=min(1,360/w,520/h); w,h=int(w*s),int(h*s); cols=4 if len(order)==8 else 5; rows=-(-len(order)//cols); W=Image.new('RGB',(cols*(w+16)+16,rows*(h+44)+56),(43,52,56)); d=ImageDraw.Draw(W)
    d.text((16,14),(i.replace('_',' ').title() if person else names.get(i,i)),font=font(24),fill=(242,168,29))
    for k,q in enumerate(order): x,y=16+k%cols*(w+16),56+k//cols*(h+44); t=p[q].resize((w,h),Image.LANCZOS); W.paste(t,(x,y),t); d.text((x+4,y+h+8),q.replace('_',' '),font=font(14),fill=(200,206,204))
    W.save(to/'sheet.webp',quality=88); print('SAVED',to.relative_to(R),len(p))
