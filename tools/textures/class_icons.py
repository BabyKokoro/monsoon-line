"""Signs for the four kinds of main weapon, shown over a friend who has just come back: game/assets/icons/class_*.png. They stand for the kind, not for one
weapon, so they show its ammunition: white, the metal in the colour of the kind, on a dark disc with a ring in that colour. A large copy goes to
design/assets/classes. Usage: python3 class_icons.py"""
import math,pathlib
from PIL import Image,ImageChops,ImageDraw,ImageFilter
ROOT=pathlib.Path(__file__).resolve().parents[2]; OUT=ROOT/'game'/'assets'/'icons'; ART=ROOT/'design'/'assets'/'classes'; N=128; K=8
RING=dict(rifle=(255,157,46),smg=(84,224,122),shotgun=(255,220,61),sniper=(177,140,255))   # none is the red of an enemy or the blue of a friend's name
DARK=(13,24,28,255); WHITE=(255,255,255,255); SHADE=(196,203,206,255)
def sheet(): im=Image.new('RGBA',(N*K,N*K),(0,0,0,0)); return im,ImageDraw.Draw(im)
def box(d,x0,y0,x1,y1,c,r=0): d.rounded_rectangle([x0*K,y0*K,x1*K,y1*K],r*K,fill=c)
def cut(d,x0,x1,y,w=1.8): d.line([(x0*K,y*K),(x1*K,y*K)],fill=DARK,width=int(w*K))
def dim(c): return tuple(int(v*.72) for v in c)+(255,)
def turned(im,a): return im.rotate(a,Image.BICUBIC,center=(64*K,64*K))
def over(a,b,gap=2.6):
    """b in front of a, with a dark line round it"""
    m=b.getchannel('A').resize((512,512)).filter(ImageFilter.MaxFilter(int(gap*4)*2+1)).resize(a.size,Image.LANCZOS); a=a.copy(); a.putalpha(ImageChops.subtract(a.getchannel('A'),m)); return Image.alpha_composite(a,b)
def metal(d,l,r,top,b,c):
    """the metal case with its rim, lit from the left"""
    w=r-l; box(d,l,top,r,b-3,c+(255,),1); box(d,r-w*.26,top,r,b-3,dim(c),1); box(d,l-w*.07,b-5,r+w*.07,b,c+(255,),1.4); cut(d,l,r,b-6,1.5)
def cartridge(x,top,w,case,tip,blunt,c):
    im,d=sheet(); l,r=x-w/2,x+w/2; b=top+tip+case
    def nose(l,r,ink):
        m=(l+r)/2; h=(r-l)/2; d.polygon([((m-h*math.cos(math.pi*i/32)*(.94 if blunt else 1))*K,(top+tip-tip*math.sin(math.pi*i/32)**(1. if blunt else .72))*K) for i in range(33)]+[(r*K,(top+tip+2)*K),(l*K,(top+tip+2)*K)],fill=ink)
    nose(l,r,WHITE); half=im.copy(); nose(l,r,SHADE); im.paste(half.crop((0,0,int((r-w*.26)*K),N*K)),(0,0)); d=ImageDraw.Draw(im); metal(d,l,r,top+tip,b,c); cut(d,l,r,top+tip,2.); return im
def shell(c):
    im,d=sheet(); w=25; l,r=64-w/2,64+w/2; top,b=24,104; head=b-20
    box(d,l,top,r,head+4,WHITE,4); box(d,r-w*.24,top+3,r,head,SHADE,2.5); cut(d,l+1,r-1,top+7.5,1.7); box(d,l-.7,head,r+.7,b-3,c+(255,),1.2); box(d,r-w*.22,head,r+.7,b-3,dim(c),1.2); cut(d,l-1,r+1,head,2.); box(d,l-3.2,b-5,r+3.2,b,c+(255,),1.6); cut(d,l-.7,r+.7,b-6,1.5); return im
def row(parts):
    im=sheet()[0]
    for p in parts: im=Image.alpha_composite(im,p)
    return im
def rifle(c): return row(cartridge(x,25+abs(x-64)*.16,17,44,31,False,c) for x in(42,64,86))
def smg(c): return row(cartridge(x,y,15,25,16,True,c) for x,y in((37,49),(55,37),(73,49),(91,37)))
def shotgun(c): return over(turned(shell(c),38),turned(shell(c),-38))
def sniper(c):
    im,d=sheet(); m=64
    def disc(r,v): d.ellipse([(m-r)*K,(m-r)*K,(m+r)*K,(m+r)*K],fill=v)
    disc(31,WHITE); disc(24.5,DARK)
    for a in range(4):
        x,y=[(1,0),(0,1),(-1,0),(0,-1)][a]; p=[m+x*12-abs(y)*3,m+y*12-abs(x)*3,m+x*42+abs(y)*3,m+y*42+abs(x)*3]; q=(min(p[0],p[2]),min(p[1],p[3]),max(p[0],p[2]),max(p[1],p[3])); box(d,q[0]-1.6*abs(y),q[1]-1.6*abs(x),q[2]+1.6*abs(y),q[3]+1.6*abs(x),DARK); box(d,*q,c+(255,))
    disc(4.8,WHITE); return im
if __name__=='__main__':
    ART.mkdir(parents=True,exist_ok=True)
    for name,draw in dict(rifle=rifle,smg=smg,shotgun=shotgun,sniper=sniper).items():
        big,d=sheet(); c=N/2
        for r,ink in((62.5,(0,0,0,235)),(60.5,RING[name]+(255,)),(53.5,DARK[:3]+(235,))): d.ellipse([(c-r)*K,(c-r)*K,(c+r)*K,(c+r)*K],fill=ink)
        big=Image.alpha_composite(big,draw(RING[name])); big.resize((N,N),Image.LANCZOS).save(OUT/f'class_{name}.png',optimize=True); big.resize((512,512),Image.LANCZOS).save(ART/f'{name}.webp',quality=92); print('ICON',name)
