"""Paints the dusk panorama, the sea's wave map, and the bullet, glass and blood marks. No outside images.
Usage: python3 tools/textures/build_sky_and_effects.py"""
import numpy as np,cv2,pathlib,math
A=pathlib.Path(__file__).parents[2]/'game/assets'; R=np.random.default_rng(11)
def field(n,slope,seed,lo=1,hi=1e9):
    r=np.random.default_rng(seed); f=np.fft.fft2(r.standard_normal((n,n))); k=np.hypot(*np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n)); k[0,0]=1; g=k**-slope*(k>=lo)*(k<=hi); g[0,0]=0; a=np.real(np.fft.ifft2(f*g)); return ((a-a.mean())/a.std()).astype(np.float32)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def hexc(c): return np.array([int(c[i:i+2],16)/255 for i in(1,3,5)],np.float32)**2.2
def out(n,a,q=93): cv2.imwrite(str(A/n),(np.clip(a,0,1)[...,::-1]*255+R.uniform(-.5,.5,a.shape)).clip(0,255).astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,q])
# ---------- panorama: u = compass angle, v = 0 at the zenith, 1 at the horizon, stretched towards the horizon
W,H,POW=4096,1024,.62
u=(np.arange(W)+.5)/W*2*np.pi; el=(1-(np.arange(H)+.5)/H)**(1/POW)*np.pi/2; U,E=np.meshgrid(u,el); U=U.astype(np.float32);E=E.astype(np.float32)
SUN=np.radians(142.); SE=np.radians(3.2)   # angle from -Z towards +X, matches the baked light
dx,dy,dz=np.sin(U)*np.cos(E),np.sin(E),-np.cos(U)*np.cos(E); sd=np.array([np.sin(SUN)*np.cos(SE),np.sin(SE),-np.cos(SUN)*np.cos(SE)]); cs=dx*sd[0]+dy*sd[1]+dz*sd[2]
near=ss(-.35,1.,cs)[...,None]; e=np.degrees(E)[...,None]
def grad(st): 
    o=np.zeros((H,W,3),np.float32)+st[0][1]
    for (a,ca),(b,cb) in zip(st,st[1:]): o=np.where(e>=a,ca+(cb-ca)*ss(a,b,e),o)
    return o
warm=grad([(0,hexc('#ff9a3c')),(4,hexc('#f57a35')),(12,hexc('#c65a43')),(26,hexc('#6c4f63')),(48,hexc('#2c3d57')),(90,hexc('#121f33'))]); cool=grad([(0,hexc('#a7615a')),(5,hexc('#80586a')),(14,hexc('#475a76')),(32,hexc('#22384f')),(90,hexc('#0f1c2e'))]); sky=cool+(warm-cool)*near
sky+=hexc('#ffb35c')*(np.clip(cs,0,1)**42*.9+np.clip(cs,0,1)**420*2.2)[...,None]; disc=ss(.99988,.99994,cs)[...,None]; sky=sky*(1-disc)+np.array([3.4,2.2,1.05],np.float32)*disc
def sheet(h,scale,seed,cover,soft,slope=1.55,stretch=1.,drift=0.):
    n=2048; f=field(n,slope,seed,2); d=1/np.maximum(np.sin(E)+.055,.02)*h; px=(dx*d*scale*stretch+drift)*n; py=(dz*d*scale)*n
    s=lambda ox,oy:cv2.remap(f,((px+ox)%n).astype(np.float32),((py+oy)%n).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)
    a=s(0,0); dens=ss(cover,cover+soft,a); lit=np.clip(.5+(a-s(sd[0]*26,sd[2]*26))*1.15,0,1); return dens,lit,a
for h,sc,seed,cov,soft,sl,st,op in((1.,.035,3,.35,1.7,1.35,2.4,.55),(.55,.055,8,.30,1.25,1.6,1.3,.94)):
    d,l,a=sheet(h,sc,seed,cov,soft,sl,st); fade=ss(.4,5,np.degrees(E))*.92+.08; shade=(hexc('#3a3f55')*(1-near)+hexc('#4a3a48')*near)*.85; glow=(hexc('#c98d86')*(1-near)+hexc('#ffae62')*near)*(1.05+.7*near); rim=(np.clip(1-np.abs(d-.35)*2.6,0,1)*np.clip(cs,0,1)**5)[...,None]
    c=shade+(glow-shade)*(l[...,None]**1.5)+rim*hexc('#ffc27a')*1.1; o=(d*fade*op)[...,None]; sky=sky*(1-o)+c*o
haze=(np.exp(-np.degrees(E)/2.6)*.55)[...,None]; sky=sky*(1-haze)+(hexc('#8a5a58')*(1-near)+hexc('#ff9d4f')*near)*haze
# islands, trees and a small harbour town, back to front
deg=np.degrees(U[0]); row=lambda x:(1-(np.clip(x,0,90)/90)**POW)*H
def ridge(seed,lo,hi): f=field(W,1.35,seed,lo,hi)[5]; return (f-f.min())/(f.max()-f.min())
yy=np.arange(H)[:,None]
def layer(h,colour,mixh):
    global sky; m=np.clip(yy-row(h)[None],0,1)[...,None]; base=np.median(sky[H-6:H],0,keepdims=True); c=colour*(1-mixh)+base*mixh; low=(np.clip((yy-H+70)/70,0,1)*.35)[...,None]; sky=sky*(1-m)+(c*(1-low)+base*low)*m
def band(c,w): d=np.abs((deg-c+180)%360-180); return ss(w,w*.35,d)**2.2
r1=ridge(21,3,120); layer((.6+4.6*r1**1.6)*(band(40,70)+band(255,85)+band(330,40)).clip(0,1),hexc('#3a4660'),.52)
r2=ridge(22,4,260); layer((.3+3.2*r2**1.5)*(band(70,42)+band(215,38)+band(300,60)).clip(0,1),hexc('#263347'),.26)
tr=ridge(23,60,1500)*.5+ridge(24,8,60)*.5; land=(band(300,58)+band(20,46)).clip(0,1); layer((.25+1.5*tr)*land,hexc('#141c28'),.07)
town=np.zeros(W); lamps=[]; r=np.random.default_rng(5)
for c0,w0,n in((305,34,70),(18,26,46)):
    for _ in range(n):
        c=c0+r.normal(0,w0*.45); w=r.uniform(.25,.9); h=r.uniform(.45,1.25)+.9*(r.random()<.08); i0,i1=int((c-w)/360*W)%W,int((c+w)/360*W)%W
        if i0<i1: town[i0:i1]=np.maximum(town[i0:i1],h); 
        for _ in range(r.integers(1,5)): lamps.append((c+r.uniform(-w,w)*.8,r.uniform(.12,h*.85),r.choice([0,0,1])))
layer(town,hexc('#0f1722'),.05); sky=sky.copy()
def line(x0,e0,x1,e1,t=1): cv2.line(sky,(int(x0/360*W)%W,int(row(e0))),(int(x1/360*W)%W,int(row(e1))),tuple(map(float,hexc('#0f1722')*1.2)),t,cv2.LINE_AA)
for c in(292,297,303,12): line(c,0,c,2.5,2); line(c-1.5,2.3,c+3.4,2.65,2); line(c,3.2,c+3.3,2.65); line(c,3.2,c-1.4,2.3); line(c,2.5,c,3.2,2)
def shape(pts,col): cv2.fillPoly(sky,[np.array([(int(round((q/360*W)%W*16)),int(round(float(row(z))*16))) for q,z in pts],np.int32)],tuple(map(float,col)),cv2.LINE_AA,4)
for c,s in((118,1.),(163,.55),(196,.75)): # ships on the horizon: hull, cargo, bridge at the stern, funnel, mast
    x=lambda q:c+q*s; dark=hexc('#33262b')*1.3; mid=hexc('#3a2f38')*1.5
    shape([(x(-2.1),.42*s),(x(1.9),.40*s),(x(2.3),.52*s),(x(1.95),0),(x(-1.95),0)],dark)
    for i,h in enumerate((.72,.80,.64,.78,.70,.58)): shape([(x(-.75+i*.42),h*s),(x(-.38+i*.42),h*s),(x(-.38+i*.42),.4*s),(x(-.75+i*.42),.4*s)],(mid,dark,hexc('#5a3a34')*1.4)[i%3])
    shape([(x(-1.75),1.10*s),(x(-1.05),1.10*s),(x(-1.0),.4*s),(x(-1.8),.4*s)],mid); shape([(x(-1.6),1.32*s),(x(-1.35),1.32*s),(x(-1.35),1.1*s),(x(-1.6),1.1*s)],dark); lamps+=[(x(-1.2),1.0*s,0),(x(-1.5),1.0*s,0)]
glow=np.zeros((H,W,3),np.float32)
for c,h,k in lamps: cv2.circle(glow,(int(c/360*W)%W,int(row(h))),1,tuple(map(float,(hexc('#ffc36b') if k==0 else hexc('#ffe9c4'))*1.6)),-1)
sky=np.maximum(sky,glow)+cv2.GaussianBlur(glow,(0,0),4)*1.6
out('sky.jpg',(sky/(1+sky*.10))**(1/2.2)*1.02,94)
# ---------- sea: slope map that tiles, plus foam
n=1024; k=np.hypot(*np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n)); kx,ky=np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n); k[0,0]=1; sp=np.exp(-(9/k)**2)*k**-2.05*(np.abs(kx*.8+ky*.6)/k+.25)*(k<300); sp[0,0]=0; h=np.real(np.fft.ifft2(np.fft.fft2(np.random.default_rng(2).standard_normal((n,n)))*sp)); h/=h.std(); h=h+.22*h*np.abs(h); gx=np.roll(h,-1,1)-np.roll(h,1,1); gy=np.roll(h,-1,0)-np.roll(h,1,0); s=2.7*gx.std(); f=field(n,1.1,9,6); foam=ss(.4,1.9,f+.5*h)
cv2.imwrite(str(A/'sea_waves.png'),(np.stack([foam,np.clip(gy/s*.5+.5,0,1),np.clip(gx/s*.5+.5,0,1)],-1)*255).astype(np.uint8))
# ---------- marks: 4 x 4 cells of 256
C=256; atlas=np.zeros((C*4,C*4,4),np.float32); y,x=np.mgrid[0:C,0:C]; X,Y=(x-C/2+.5)/(C/2),(y-C/2+.5)/(C/2); rr=np.hypot(X,Y); th=np.arctan2(Y,X)
def ring(seed,j=.3,lo=2,hi=24): f=field(C*2,1.2,seed,lo,hi)[7]; f=np.concatenate([f,f[:1]]); return np.interp((th/(2*np.pi)+.5)*(C*2),np.arange(C*2+1),f)*j
def put(i,rgb,a): atlas[(i//4)*C:(i//4+1)*C,(i%4)*C:(i%4+1)*C]=np.concatenate([np.clip(rgb,0,1),np.clip(a*ss(1.,.93,rr),0,1)[...,None]],-1)
def cracks(seed,count,length,width,branch=.5):
    r=np.random.default_rng(seed); m=np.zeros((C*4,C*4),np.float32)
    def go(p,a,l,w,d):
        while l>0:
            s=r.uniform(14,34); a+=r.normal(0,.34); q=p+s*np.array([np.cos(a),np.sin(a)]); cv2.line(m,tuple(int(v) for v in p),tuple(int(v) for v in q),1.,max(1,int(round(w))),cv2.LINE_AA)
            if d>0 and r.random()<branch: go(q,a+r.choice([-1,1])*r.uniform(.5,1.1),l*r.uniform(.3,.6),w*.6,d-1)
            p=q; l-=s; w=max(1.,w*.88)
    b=r.uniform(0,6.28)
    for i in range(count): go(np.array([C*2.,C*2.]),b+i*2*np.pi/count+r.normal(0,.25),length*C*2*r.uniform(.6,1.1),width*4,2)
    return cv2.resize(m,(C,C),interpolation=cv2.INTER_AREA)
grain=lambda s:field(C,.7,s)*.05
def crater(i,seed,r0,r1,chip,deep,cr):
    e1=r1*(1+ring(seed)); e0=r0*(1+ring(seed+50,.18)); inner=ss(e0,e0*.55,rr); outer=ss(e1,e1*.86,rr); light=(-X*.5-Y*.85)/(rr+.05); rgb=chip*(1+light[...,None]*-.38*ss(e0*.8,e1,rr)[...,None]+grain(seed)[...,None]*2.2); rgb=rgb*(1-inner[...,None])+deep*inner[...,None]; k=cracks(seed,*cr); a=np.maximum(outer,k*.85*ss(.98,.4,rr)); rgb=np.where((k*(1-outer))[...,None]>.05,np.array([.05,.045,.04]),rgb); put(i,rgb,a)
G=lambda c:np.array(c,np.float32)
crater(0,31,.13,.36,G([.50,.47,.42]),G([.05,.045,.04]),(5,.55,.55)); crater(1,37,.12,.31,G([.54,.50,.45]),G([.05,.045,.04]),(4,.70,.5)); crater(2,43,.13,.38,G([.46,.24,.17]),G([.05,.03,.025]),(5,.6,.5)); crater(3,47,.14,.5,G([.50,.47,.42]),G([.05,.045,.04]),(9,.95,.75))
def splinter(i,seed):
    r=np.random.default_rng(seed); s=np.zeros((C,C),np.float32); 
    for _ in range(26): xx=int(C/2+r.normal(0,13)); l=int(abs(r.normal(0,42))+10); o=int(r.normal(0,8)); cv2.line(s,(xx,C//2-l+o),(xx+int(r.normal(0,3)),C//2+l+o),1.,int(r.integers(1,4)),cv2.LINE_AA)
    hole=ss(.17,.10,np.hypot(X*1.15,Y*.8)*(1+ring(seed,.2))); rgb=G([.62,.44,.27])*(1+field(C,.6,seed)[...,None]*.12); rgb=rgb*(1-hole[...,None])+G([.05,.03,.02])*hole[...,None]; put(i,rgb,np.maximum(s*.92,hole))
splinter(4,51); splinter(5,57)
def dent(i,seed):
    e=.24*(1+ring(seed,.10)); hole=ss(e*.62,e*.45,rr); lip=np.exp(-((rr-e*.8)/.045)**2); scr=ss(e*2.6,e*1.,rr)*(.35+.65*(field(C,1.,seed)>.3)); light=(-X*.5-Y*.85)/(rr+.05); rgb=G([.46,.46,.45])*(1+light*.75*lip+.10*field(C,.5,seed))[...,None]; rgb=rgb*(1-hole[...,None])+G([.015,.015,.017])*hole[...,None]; put(i,rgb,np.maximum(np.maximum(hole,lip),scr*.8))
dent(6,61); dent(7,67)
g1=cracks(71,13,.95,.55,.35); rg=np.zeros((C,C),np.float32)
for q in(.22,.40,.62): rg=np.maximum(rg,np.exp(-((rr-q*(1+ring(int(q*100),.10)))/.010)**2)*(ring(int(q*100)+5,1.)>-.3))
hole=ss(.11,.07,rr*(1+ring(73,.2))); put(8,np.ones((C,C,3))*np.where(hole>.5,.03,.96)[...,None],np.maximum(np.maximum(g1,rg*.8)*.95,np.maximum(hole,ss(.5,0,rr)*.22))); soft=ss(.42,.05,rr*(1+ring(77,.25)))*(.6+.4*(field(C,1.1,78)>-.2)); put(9,np.ones((C,C,3))*G([.12,.10,.085]),soft*.75)
# blood is painted as thickness: thin film is bright and clear, thick film is almost black
K=4
def stain(i,h):
    h=cv2.resize(h,(C,C),interpolation=cv2.INTER_AREA); n=field(C*2,1.4,300+i,4)[:C,:C]*.5; h=np.clip(h,0,1.6); d=np.clip(h*(1+n*.18),0,1.6)[...,None]
    thin,mid,deep=np.array([.40,.030,.022]),np.array([.245,.010,.010]),np.array([.085,.004,.005]); q=ss(.05,.55,d); w=ss(.5,1.25,d); put(i,(thin*(1-q)+mid*q)*(1-w)+deep*w,(ss(.03,.42,h)*.97))
def drops(r,n,where,smin,smax,power=2.4):
    """droplets with many small ones and few large ones; where(r) gives place, direction and stretch"""
    m=np.zeros((C*K,C*K),np.float32)
    for _ in range(n):
        x,y,th,st=where(r); s=smin*(1-r.random()*(1-(smin/smax)**power))**(-1/power); L=s*st; c=(int((x*.5+.5)*C*K*16),int((y*.5+.5)*C*K*16)); q=np.zeros_like(m) if s>.03 else None
        ax=(max(1,int(L*C*K*.5*16)),max(1,int(s*C*K*.5*16)))
        cv2.ellipse(m,c,ax,np.degrees(th),0,360,float(min(1.3,.35+s*22)),-1,cv2.LINE_AA,4)
        if st>1.7 and s>.008: # a tail with a small bead: the drop hit at a slant
            e=(x+math.cos(th)*(L*.8+s*1.3),y+math.sin(th)*(L*.8+s*1.3)); cv2.circle(m,(int((e[0]*.5+.5)*C*K*16),int((e[1]*.5+.5)*C*K*16)),max(1,int(s*.22*C*K*.5*16)),.5,-1,cv2.LINE_AA,4)
    return m
def blot(seed,r0,rough,fine=.16,slope=1.75):
    yy_,xx_=np.mgrid[0:C*K,0:C*K]; X_,Y_=xx_/(C*K/2)-1,yy_/(C*K/2)-1; f=cv2.resize(field(C,slope,seed,2,40),(C*K,C*K),interpolation=cv2.INTER_CUBIC); g=cv2.resize(field(C,1.0,seed+1,8,90),(C*K,C*K),interpolation=cv2.INTER_CUBIC); d=r0-np.hypot(X_,Y_)+f*rough+g*rough*fine; return d
def spatter(i,seed,core):
    r=np.random.default_rng(seed)
    def ring_(r): a=r.random()*2*np.pi; q=min(.93,.10+abs(r.normal(0,.34))); return q*np.cos(a),q*np.sin(a),a+r.normal(0,.08),1+q*2.6*r.random()
    m=drops(r,900,ring_,.0045,.060); d=blot(seed,core,.075); m=np.maximum(m,ss(0,.05,d)*(.55+ss(.03,.20,d)*.8)); stain(i,m)
def spray(i,seed):
    r=np.random.default_rng(seed)
    def cone(r): q=r.random()**.7*1.82; a=r.normal(0,.20+.10*(1-q/1.8)); return -.93+q*np.cos(a),q*np.sin(a),a+r.normal(0,.03),1.4+q*2.4*r.random()
    stain(i,drops(r,1100,cone,.0045,.050))
def runs(i,seed):
    r=np.random.default_rng(seed); m=np.zeros((C*K,C*K),np.float32); S_=C*K
    for _ in range(9):
        x=r.normal(0,.26); y=-.86+r.random()*.16; w=r.uniform(.010,.026); L=r.uniform(.35,1.65)*(1-abs(x)); 
        for k in range(int(L*220)): x+=r.normal(0,.0009); q=k/(L*220); cv2.circle(m,(int((x*.5+.5)*S_*16),int(((y+L*q)*.5+.5)*S_*16)),int(w*(1-.45*q)*S_*.5*16),float(.42+.25*q),-1,cv2.LINE_AA,4)
        cv2.ellipse(m,(int((x*.5+.5)*S_*16),int(((y+L)*.5+.5)*S_*16)),(int(w*1.05*S_*.5*16),int(w*1.9*S_*.5*16)),0,0,360,1.15,-1,cv2.LINE_AA,4)
    d=blot(seed,.0,.05); yy_=np.linspace(-1,1,S_)[:,None]; xx_=np.linspace(-1,1,S_)[None]; top=.30-np.hypot(xx_*.9,(yy_+.80)*2.4)+(d+np.hypot(*np.meshgrid(np.linspace(-1,1,S_),np.linspace(-1,1,S_))))*.8; stain(i,np.maximum(m,ss(0,.06,top)*(.5+ss(.03,.2,top)*.6)))
def puddle(i,seed): d=blot(seed,.68,.105,.012,2.3); r=np.random.default_rng(seed); few=drops(r,26,lambda r:((lambda a,q:(q*np.cos(a),q*np.sin(a),a,1.1))(r.random()*2*np.pi,r.uniform(.72,.93))),.006,.030); stain(i,np.maximum(few,ss(0,.035,d)*(.75+ss(.02,.16,d)*.7)))
spray(10,201); runs(11,203); spatter(12,211,.20); spatter(13,217,.13); puddle(14,223); puddle(15,229)
rgb=atlas[...,:3]; w=atlas[...,3:]; b=cv2.GaussianBlur(rgb*w,(0,0),4)/(cv2.GaussianBlur(w,(0,0),4)[...,None]+1e-3); rgb=np.where(w>.02,rgb,np.clip(b,0,1))
cv2.imwrite(str(A/'marks.png'),(np.concatenate([rgb[...,::-1],w],-1)*255).clip(0,255).astype(np.uint8)); bg=np.full((C*4,C*4,3),.42,np.float32); pv=(bg*(1-w)+rgb*w); cv2.imwrite('/tmp/marks.png',(pv[...,::-1]*255).clip(0,255).astype(np.uint8))
# round soft puff for dust, mist and flashes
q=field(256,1.5,95); p=np.clip(1-rr*(1+.18*q),0,1); puff=ss(0,.9,p)*(.72+.28*np.clip(q*.5+.5,0,1)); cv2.imwrite(str(A/'puff.png'),(np.dstack([np.ones((C,C,3)),puff*ss(1.,.6,rr)])*255).astype(np.uint8)); print('painted')
