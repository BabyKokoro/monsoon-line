"""Paints what a blade leaves behind: long scratches and short cuts, one pair for each kind of surface. No outside images.
Cells of 256, 4 x 2: stone, wood, steel, glass or cloth; the upper row is a cut along X, the lower row a stab.
Usage: python3 tools/textures/build_scratches.py"""
import numpy as np,cv2,pathlib
A=pathlib.Path(__file__).parents[2]/'game/assets'; C=256; K=4; S=C*K
def field(n,slope,seed,lo=1,hi=1e9):
    r=np.random.default_rng(seed); f=np.fft.fft2(r.standard_normal((n,n))); k=np.hypot(*np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n)); k[0,0]=1; g=k**-slope*(k>=lo)*(k<=hi); g[0,0]=0; a=np.real(np.fft.ifft2(f*g)); return ((a-a.mean())/a.std()).astype(np.float32)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def line(r,y0,bend,x0,x1,w,rough=.5):
    """depth of one groove that starts sharp, bites, and runs out"""
    m=np.zeros((S,S),np.float32); n=90; q=np.linspace(0,1,n); x=x0+(x1-x0)*q; y=y0+bend*(q-q*q)*4+np.cumsum(r.normal(0,.0011*rough,n)); press=np.clip(np.interp(q,np.linspace(0,1,14),r.uniform(1-rough,1.15,14)),0,1.2)*np.minimum(1,q/.10)*np.minimum(1,(1-q)/.35)**.8
    for i in range(n-1): cv2.line(m,(int((x[i]*.5+.5)*S),int((y[i]*.5+.5)*S)),(int((x[i+1]*.5+.5)*S),int((y[i+1]*.5+.5)*S)),float(min(1.,press[i])),max(1,int(round(w*press[i]*S*.5))),cv2.LINE_AA)
    return cv2.GaussianBlur(m,(0,0),1.6)
def lit(h,s=1.): return np.clip((np.roll(h,3,0)-np.roll(h,-3,0))*s,-1,1)      # light from above: the lower lip shines
def down(rgb,a): return cv2.resize(np.dstack([rgb,a]).astype(np.float32),(C,C),interpolation=cv2.INTER_AREA)
Y,X=np.mgrid[0:S,0:S]/(S/2)-1; G=lambda *c:np.array(c,np.float32); cells={}
big=lambda f:cv2.resize(f,(S,S),interpolation=cv2.INTER_CUBIC)
def groove(kind,seed,stab):
    r=np.random.default_rng(seed); g=big(field(C,.8,seed)); g2=big(field(C,1.3,seed+1,3,60))
    if not stab:
        main=line(r,.0,-.07,-.88,.90,dict(stone=.016,wood=.022,metal=.012,soft=.020)[kind],.55); side=np.zeros_like(main)
        for _ in range(dict(stone=5,wood=2,metal=4,soft=1)[kind]): a=r.uniform(-.85,.1); side=np.maximum(side,line(r,r.normal(0,.045),-.07,a,a+r.uniform(.4,.9),.005,.8)*r.uniform(.35,.8))
        d=np.maximum(main,side)
    else:
        w=dict(stone=.05,wood=.034,metal=.030,soft=.030)[kind]; L=dict(stone=.24,wood=.34,metal=.26,soft=.32)[kind]; e=np.hypot(X/L,Y/w*(1+.10*g2)); d=ss(1.05,.55,e)*(1-.35*ss(0,L,np.abs(X)))
    l=lit(cv2.GaussianBlur(d,(0,0),3),2.6)[...,None]; core=ss(.35,.9,d)[...,None]
    if kind=='stone':      # white dust and broken grains along the groove
        wide=cv2.GaussianBlur(d,(0,0),13 if not stab else 34); wide/=wide.max(); dust=ss(.12,.75,wide*(1+.42*g2+.30*g)); rgb=G(.60,.57,.52)*(1+.10*g[...,None]+.35*l); rgb=rgb*(1-core)+G(.13,.115,.10)*core; a=np.maximum(dust*(.55 if not stab else .85),ss(.08,.4,d))
    elif kind=='wood':     # pale fresh wood with lifted fibres
        wide=cv2.GaussianBlur(d,(0,0),9 if not stab else 15); wide/=wide.max(); fib=np.zeros((S,S),np.float32)
        for _ in range(30 if stab else 70):
            x=r.uniform(-.85,.85) if not stab else r.normal(0,.16); y=(-.07*(1-x*x) if not stab else 0)+r.normal(0,.018); q=r.uniform(.03,.12); cv2.line(fib,(int((x*.5+.5)*S),int((y*.5+.5)*S)),(int(((x+q)*.5+.5)*S),int(((y+r.normal(0,.014))*.5+.5)*S)),1.,int(r.integers(1,4)),cv2.LINE_AA)
        rgb=G(.74,.55,.35)*(1+.12*g[...,None]+.45*l); rgb=rgb*(1-core)+G(.20,.115,.06)*core; a=np.maximum(np.maximum(ss(.22,.75,wide),ss(.08,.4,d)),fib*.8)
    elif kind=='metal':    # bare bright steel, a burr on one side
        wide=cv2.GaussianBlur(d,(0,0),7 if not stab else 12); wide/=wide.max(); rgb=G(.80,.81,.82)*(1+.10*g[...,None]+.55*l); rgb=rgb*(1-core*(.35 if not stab else .85))+G(.10,.10,.11)*core*(.35 if not stab else .85); a=np.maximum(ss(.06,.35,d),ss(.45,.95,wide)*(.45 if not stab else .8))
    else:                  # cloth: a dark slit with frayed threads
        fib=np.zeros((S,S),np.float32)
        for _ in range(60 if not stab else 26): x=r.uniform(-.8,.8) if not stab else r.uniform(-.28,.28); y=-.07*(1-x*x) if not stab else 0; cv2.line(fib,(int((x*.5+.5)*S),int((y*.5+.5)*S)),(int(((x+r.normal(0,.02))*.5+.5)*S),int(((y+r.choice([-1,1])*r.uniform(.02,.06))*.5+.5)*S)),1.,2,cv2.LINE_AA)
        rgb=G(.52,.42,.28)*np.ones((S,S,1),np.float32)*(1+.3*l); rgb=rgb*(1-core)+G(.035,.028,.02)*core; a=np.maximum(ss(.08,.45,d),fib*.75)
    return down(np.clip(rgb,0,1),np.clip(a*ss(1.,.93,np.maximum(np.abs(X),np.abs(Y))),0,1))
o=np.zeros((C*2,C*4,4),np.float32)
for i,kind in enumerate(('stone','wood','metal','soft')):
    for stab in(0,1): o[C*stab:C*stab+C,C*i:C*i+C]=groove(kind,500+i*10+stab,bool(stab))
rgb=o[...,:3]; w=o[...,3:]; b=cv2.GaussianBlur(rgb*w,(0,0),4)/(cv2.GaussianBlur(w,(0,0),4)[...,None]+1e-3); rgb=np.where(w>.02,rgb,np.clip(b,0,1))
cv2.imwrite(str(A/'scratches.png'),(np.concatenate([rgb[...,::-1],w],-1)*255).clip(0,255).astype(np.uint8)); bg=np.zeros((C*2,C*4,3),np.float32)
for i,c in enumerate(((.40,.37,.33),(.33,.22,.14),(.17,.28,.29),(.42,.34,.22))): bg[:,C*i:C*i+C]=c
cv2.imwrite('/tmp/a.png',((bg*(1-w)+rgb*w)[...,::-1]*255).clip(0,255).astype(np.uint8)); print('scratches painted')
