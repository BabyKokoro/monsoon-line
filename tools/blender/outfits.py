"""What the two people wear, from the skin outwards. Every function makes one part, so it can be looked at and changed alone.
reef: Reid Hollis, Counter Terrorist. ember: Wei Zhentao, Terrorist.
marlow and luo: the two that everybody owns from the start, one on each side, both in a balaclava."""
from gear import *
import cv2,tempfile,subprocess
ART_=tempfile.mkdtemp()+'/'; subprocess.run([sys.executable,str(HERE/'bands.py'),ART_],check=True)
BADGE=str(HERE.parents[1]/'design'/'badges')+'/'
W=.985   # the waist
def cutout(path,w,h):
    im=cv2.imread(path,-1); a=(im[...,3]>90).astype(np.uint8); d=(cv2.distanceTransform(a,cv2.DIST_L2,5)-cv2.distanceTransform(1-a,cv2.DIST_L2,5))*w/im.shape[1]
    return lambda A,B:d[((.5-B/h)*(im.shape[0]-1)).clip(0,im.shape[0]-1).astype(int),((A/w+.5)*(im.shape[1]-1)).clip(0,im.shape[1]-1).astype(int)]
def made(fn):
    a=set(bpy.data.objects); fn(); return [o for o in bpy.data.objects if o not in a]
def meet(bv,at,way,far=.4):
    """the point where a line from outside meets the surface, and the way out of it"""
    h=bv.ray_cast(V(at),V(L_(way)),far)
    if h[0] is None: raise RuntimeError('nothing to hold on to')
    n=np.array(h[1]); return np.array(h[0]),n if n@L_(way)<0 else -n
class Dress(Outfit):
    def __init__(s,p,team):
        super().__init__(p,SIDE[team]); s.who=team; s.first=team in('marlow','luo'); s.E=s.team=='ember'; s.wide=s.E and not s.first; s.pb={b.name:np.array(b.head) for b in p.arm.pose.bones}; s.rb={b.name:np.array(b.head_local) for b in p.arm.data.bones}; s.ez,s.ey=p.eye['l'][2],p.eye['l'][1]
        s.pal=dict(main=['#552417','#401a11'],legs=['#262422','#1b1917'],gear='#6b5a3e',webc='#574a33',dark='#1a1816',acc='#b9812a') if s.E else dict(main=['#4a5648','#1c3433','#131f20','#6e6d57'],legs=['#4a5648','#1c3433','#131f20','#6e6d57'],gear='#6c6955',webc='#565443',dark='#171b1c',acc='#c9a34a')
        if team=='luo': s.pal=dict(main=['#3b1714','#28100e'],legs=['#202326','#171a1c'],gear='#40362b',webc='#352d24',dark='#141414',acc='#a8741f')
        if team=='marlow': s.pal=dict(main=['#1f4d48','#173a37'],legs=['#25303a','#1b242c'],gear='#87836f',webc='#6b6857',dark='#171b1c',acc='#c9a34a')
    def tri(s,o,n): o['tri']=n; return o
    def on(s,part,o,tri,bone=None,rest=False):
        o['tri']=tri
        if bone: s.p.stiff(o,bone,rest)
        else: s.weights(o)
        s.add(part,o); return o
    def bv(s,*os,keep=None):
        v=[];f=[]
        for o in os:
            k=len(v); q=verts(o); r=attr(o,'rest',vec=True) if o.data.attributes.get('rest') else q; ok=np.ones(len(q),bool) if keep is None else keep(r); v+=[V(x) for x in q]; f+=[tuple(i+k for i in p) for p in polys(o) if all(ok[i] for i in p)]
        return BVHTree.FromPolygons(v,f)
    # ---- clothes ----
    def cuff(s,r,back=.030):
        d=np.full(len(r),9.)
        for k in 'lr': a=s.rb['hand_'+k]-s.rb['lowerarm_'+k]; l=np.linalg.norm(a); a=a/l; q=l-back-(r-s.rb['lowerarm_'+k])@a; d=np.where(r[:,0]*(1 if k=='l' else -1)>.25,np.minimum(d,q),d)
        return d
    def shirt(s):
        low=lambda r:np.where(np.abs(r[:,0])<.235,r[:,2]-(W-.050 if not s.wide else W-.075),9.); neck=lambda r:1.560+.10*r[:,1].clip(-.12,.05)-r[:,2]
        cut=lambda r:np.minimum(np.minimum(s.cuff(r),low(r)),neck(r)); arm=lambda r:smooth01(.19,.24,np.abs(r[:,0]))
        pin=lambda r:np.maximum.reduce([1-smooth01(0,.030,s.cuff(r)),(1-smooth01(0,.045,low(r)))*(0 if s.wide else 1),smooth01(1.47,1.50,r[:,2])*(1-arm(r)),.0*r[:,0]])
        o=s.garment('Shirt',lambda c:(c[2]>W-.16 and abs(c[0])<.235) or (abs(c[0])>=.2 and c[2]>.95),cut,lambda r:(.010 if not s.wide else .016)+(.009 if not s.wide else .013)*arm(r)+.006*smooth01(1.2,1.0,r[:,2]),cloth(tuple(s.pal['main']),pattern=.35 if s.first else 1.),pin=pin,grow=.085 if not s.wide else .10,stiff=6 if not s.wide else 9)
        r=attr(o,'rest',vec=True); x,y,z=r.T; ab=np.abs(x); seam=np.minimum(np.abs(ab-.188-.10*(z-1.30).clip(0,.2))+(z<1.1)*1.,np.abs(y-.005)+(ab<.19)*0.+(z>1.42)*1.)
        for k in 'lr': a=s.rb['lowerarm_'+k]-s.rb['upperarm_'+k]; a/=np.linalg.norm(a); t=(r-s.rb['upperarm_'+k])@a; seam=np.minimum(seam,np.where(x*(1 if k=='l' else -1)>.2,np.abs(t-.33),9.))
        attr(o,'seam',seam); s.sh=o; s.on('Uniform',o,3000); s.torso=lambda r:np.abs(r[:,0])<.215; b=s.bv(o,s.solid,keep=lambda r:np.abs(r[:,0])<.12)
        m=cloth(tuple(s.pal['main']),pattern=.35 if s.first else 1.); s.on('Uniform',ring('Collar',b,(0,-.012,1.560),(0,-.22,1),.052 if s.wide else .044,m,t=.0045,radius=.16,gap=.006,rows=9,tilt=lambda g:-.010*math.cos(g)),220)
        for k in 'lr':
            a=s.pb['hand_'+k]-s.pb['lowerarm_'+k]; l=np.linalg.norm(a); b2=s.bv(o,keep=lambda r,q=(1 if k=='l' else -1):r[:,0]*q>.33); s.on('Uniform',ring('Cuff',b2,s.pb['lowerarm_'+k]+a*(1-.052/l),a,.042,m,t=.004,radius=.12,gap=.001),120)
        bt=s.bv(o,keep=s.torso); fly=ribbon('Placket',bt,[(0,-.16,1.545),(0,-.18,1.40),(0,-.18,1.20),(0,-.17,W-.02)],.034 if s.wide else .016,m if s.wide else polymer(s.pal['dark']),t=.003,cling=.2,steps=70); s.on('Uniform',fly,90)
        for k,sd in(('l',1),('r',-1)): # pockets on the upper arm
            if k=='r': continue
            c,u,up=s.arm_frame(k,.30); s.on('Uniform',lay('Arm_pocket',s.sleeve(k),c,u,up,(.085,.120),m,t=.006,edge=.006,stiff=.006),130)
    def sleeve(s,k): q=1 if k=='l' else -1; return s.bv(s.sh,keep=lambda r:r[:,0]*q>.205)
    def arm_frame(s,k,t,z=0.):
        """a place on the outside of the upper arm: centre, right, up"""
        a,b=s.pb['upperarm_'+k],s.pb['lowerarm_'+k]; d=L_(b-a); out=np.array([1. if k=='l' else -1.,-.15,.25]); out=L_(out-d*(out@d)); return a+(b-a)*t+out*.05,L_(np.cross(-d,out)),-d
    def trousers(s):
        cut=lambda r:np.minimum(r[:,2]-.185,W+.014-r[:,2]); hz=.52
        o=s.garment('Trousers',lambda c:.13<c[2]<W+.08 and abs(c[0])<.36 and not(abs(c[0])>.2 and c[2]>.93),cut,lambda r:.013+.012*smooth01(.62,.50,r[:,2])+.006*smooth01(.95,.8,r[:,2])+.008*smooth01(.30,.20,r[:,2]),cloth(tuple(s.pal['legs']),pattern=.35 if s.first else 1.),pin=lambda r:np.maximum(1-smooth01(.185,.225,r[:,2]),smooth01(W-.05,W-.01,r[:,2])),grow=.095,stiff=8)
        x,y,z=attr(o,'rest',vec=True).T; attr(o,'seam',np.minimum(np.abs(y-.006)+(np.abs(x)<.06)*(z<.80)*0,np.abs(x)+(z<.84)*1.)); s.tr=o; s.on('Trousers',o,2600); m=cloth(tuple(s.pal['legs']),pattern=.35 if s.first else 1.)
        for q in(1,-1):
            b=s.bv(o,keep=lambda r:r[:,0]*q>.0); c=(q*.30,.010,.690); u=(0,q,0); up=(q*.10,0,1); s.on('Trousers',lay('Cargo_pocket',b,c,u,up,(.150,.185),m,t=.020,edge=.012,stiff=.012,bump=lambda A,B,f:-.004*np.exp(-(A/.006)**2)),190); b=s.bv(s.parts['Trousers'][-1],o,keep=lambda r:r[:,0]*q>.0); s.on('Trousers',lay('Cargo_flap',b,(q*.31,.010,.772),u,up,(.158,.058),m,t=.005,edge=.004,stiff=.006),90)
        b=s.bv(o)
        for a in() if s.E else(-2.6,-1.75,-.75,.75,1.75,2.6): y=-math.cos(a); x=math.sin(a); s.on('Trousers',lay('Belt_loop',b,(x*.21,y*.16,W-.018),(-y,x,0),(0,0,1),(.013,.060),m,t=.008,edge=.004,stiff=.01),24)
    def boots(s):
        c1,c2=('#2a211a','#40342a') if s.E else ('#5b5443','#77705a'); le=hide(c1,c2,seams=False); rub=polymer('#121211'); nl=nylon('#26221e' if s.E else '#4c4a3b')
        for k,q in(('l',1),('r',-1)):
            an=s.rb['foot_'+k]; to=np.array(s.p.arm.data.bones['foot_'+k].tail_local); fd=to-an; ang=math.atan2(fd[0],-fd[1]); X_=M.Translation((an[0],an[1],0))@M.Rotation(ang,4,'Z'); bone='foot_'+k; got=[]
            def f(X):
                a=capsule(X,(0,-.128,.046),(0,.030,.052),.041,.043,(1.10,1,1)); a=smin(a,capsule(X,(q*.006,-.158,.044),(q*.006,-.150,.044),.043,.043,(1.16,1.02,.86)),.03); a=smin(a,capsule(X,(0,.046,.046),(0,.050,.075),.040,.036),.02); a=smin(a,capsule(X,(0,-.098,.058),(0,.0,.140),.036,.045),.035); a=smin(a,capsule(X,(0,.010,.110),(0,.016,.260),.049,.061,(1,1.08,1)),.03)
                a=a-.0022*np.exp(-((X[...,2]-.040-.012*smooth01(-.10,-.17,X[...,1]))/.0035)**2)*0; seam=np.abs(X[...,1]+.128+.55*(X[...,2]-.05)); a=a+.0016*np.exp(-(seam/.0022)**2)*(X[...,2]<.105); heel=np.abs(X[...,1]-.030-.10*(X[...,2]-.06)); a=a+.0014*np.exp(-(heel/.002)**2)*(X[...,2]<.13); a=a+.0016*np.exp(-((X[...,2]-.168)/.0020)**2)
                a=a+.0011*np.sin(X[...,1]*230+X[...,2]*160+2*np.sin(X[...,0]*60))*np.exp(-((X[...,1]+.085)/.030)**2)*(X[...,2]>.05)
                return np.maximum(np.maximum(a,X[...,2]-.246),.020-X[...,2])
            o=solid('Boot',f,(-.075,-.225,.012),(.075,.105,.255),le,.0028); got.append((o,560)); bv=tree(o)
            P=[(-.034,.088),(.034,.088),(.040,.050),(.038,-.020),(.049,-.095),(.052,-.150),(.040,-.196),(.012,-.212),(-.016,-.211),(-.042,-.194),(-.050,-.150),(-.047,-.095),(-.037,-.020),(-.040,.050)]; sd=outline(P,.004)
            def so(X):
                a=-sd(X[...,0]*(1 if q>0 else -1),X[...,1]); lug=.0055*(np.sin(X[...,1]*225)>.1)*(np.abs(X[...,0])>.010); arch=.010*np.exp(-((X[...,1]+.022)/.022)**2); return np.maximum(np.maximum(a+.0016*(np.sin(X[...,1]*225)>.1)*(X[...,2]<.024),X[...,2]-.036-.006*smooth01(-.15,-.21,X[...,1])),lug+arch-X[...,2])
            got.append((solid('Sole',so,(-.066,-.226,-.004),(.066,.100,.046),rub,.0028,1),300))
            up=L_((0,.40,.92)); r_=(1,0,0); cc=np.array([0,-.12,.160]); got.append((lay('Tongue',bv,cc,r_,up,(.046,.165),nl,t=.006,edge=.006,stiff=.006,away=.10),60))
            for e in(1,-1): got.append((lay('Eyestay',bv,cc+np.array([e*.030,0,0]),r_,up,(.020,.170),le,t=.0045,edge=.003,stiff=.004,away=.10),50))
            got.append((lay('Toe_cap',bv,(0,-.27,.070),(1,0,0),(0,.25,1),(.110,.075),hide(c1,c2,rough=.5,seams=True),t=.0035,edge=.003,stiff=.004,away=.10,shape=outline([(-.05,-.03),(.05,-.03),(.045,.012),(.02,.022),(-.02,.022),(-.045,.012)],.004)),70)); b2=tree(o,got[2][0],got[3][0],got[4][0]); lace=web('#1c1a17' if s.E else '#3a382c')
            for i in range(8):
                z=.098+i*.0195; y=-.108+.0085*i-.012; h=1 if i%2 else -1; got.append((ribbon('Lace',b2,[(-.030,y-.02,z-.004*h),(0,y-.03,z),(.030,y-.02,z+.004*h)],.0052,lace,t=.0028,gap=.0008,steps=18,even=1.,cling=.09,rows=5),16))
            got.append((ring('Boot_collar',bv,(0,.015,.236),(0,0,1),.026,nl,t=.006,radius=.11,even=3),90)); got.append((lay('Heel_tab',bv,(0,.12,.215),(-1,0,0),(0,0,1),(.022,.050),web(s.pal['webc']),t=.004,edge=.003,stiff=.004,away=.08),18))
            for o,n in got: o.matrix_world=X_; s.on('Boots',o,n,bone,True)
    def gloves(s):
        p=s.p; W_=p.w; hand=[i for i,b in enumerate(p.bones) if b.startswith(('hand_','thumb_','index_','middle_','ring_','pinky_'))]; w=W_[:,hand].sum(1); near=lambda f:max(w[i] for i in f)>.02
        c1,c2=('#241d18','#3a2e24') if s.E else ('#1d2324','#30393a'); fs=[f for f in p.body if near(f)]; back=[]
        o=p.shell('Glove',fs,None,hide(c1,c2,rough=.70,seams=False)); finer(o,2); r=attr(o,'rest',vec=True); clip(o,s.wristline(r)); r=attr(o,'rest',vec=True); v=verts(o); f=polys(o); n=relax(norms(o),f,2); n=unit(n); put(o,relax(v+n*.0024,f,2,.5)); p.skin_to(o); s.gl=o; attr(o,'hem',rim(o)); s.on('Gloves',o,1900); p.skin_to(o)
        for k in 'lr':
            y=L_(s.pb['middle_01_'+k]-s.pb['hand_'+k]); ac=L_(s.pb['index_01_'+k]-s.pb['pinky_01_'+k]); n=np.cross(y,ac) if k=='r' else np.cross(ac,y); n=L_(n); q=1 if k=='l' else -1; bvh=s.bv(o,keep=lambda r:r[:,0]*q>0)
            mid=(s.pb['index_01_'+k]+s.pb['pinky_01_'+k])/2; right=np.cross(y,n); right=L_(right); kn=lambda A,B,f:.0045*np.abs(np.cos(np.pi*A/.0205))**.5*np.exp(-(B/.012)**2)
            s.on('Gloves',lay('Knuckles',bvh,mid+n*.03-y*.004,right,y,(.082,.034),polymer(s.pal['dark']) if not s.E else hide('#3a2a1c','#55402b',seams=False),t=.006,edge=.006,stiff=.004,away=.05,bump=kn,step=.0018),110,'hand_'+k)
            s.on('Gloves',lay('Back_panel',bvh,mid+n*.03-y*.048,right,y,(.062,.044),nylon(s.pal['gear']),t=.003,edge=.003,stiff=.004,away=.05,step=.002),50,'hand_'+k)
            a=s.pb['hand_'+k]-s.pb['lowerarm_'+k]; b3=s.bv(o,s.sh,keep=lambda r:r[:,0]*q>.36); s.on('Gloves',ring('Glove_strap',b3,s.pb['hand_'+k]-L_(a)*.006,a,.026,web(s.pal['webc']),t=.0035,radius=.10,gap=.0005),90)
    def wristline(s,r):
        d=np.full(len(r),-1.)
        for k in 'lr': a=L_(s.rb['hand_'+k]-s.rb['lowerarm_'+k]); d=np.where(r[:,0]*(1 if k=='l' else -1)>0,(r-s.rb['hand_'+k])@a+.034,d)
        return d
    def belt(s):
        b=s.bv(s.tr,s.sh,keep=lambda r:(np.abs(r[:,0])<.215)); we=web(s.pal['webc'],every=.05); o=ring('Belt',b,(0,0,W-.020),(0,0,1),.046,we,t=.006,radius=.32,gap=.004,even=5); s.on('Belt',o,190,'pelvis'); b=s.bv(s.tr,s.sh,o,keep=lambda r:(np.abs(r[:,0])<.30)&(r[:,2]>.7)); st=gunmetal('#33363a')
        s.on('Belt',lay('Buckle',b,(0,-.25,W-.020),(1,0,0),(0,0,1),(.058,.040),st,t=.008,edge=.004,stiff=.03,shape=rounded(.058,.040,.008)),40,'pelvis'); s.on('Belt',lay('Buckle_in',b,(0,-.25,W-.020),(1,0,0),(0,0,1),(.030,.026),polymer('#101112'),t=.011,edge=.003,stiff=.03),24,'pelvis'); ge=nylon(s.pal['gear'])
        def pouch(n,a,w,h,t,z=W-.050,flap=.36,tri=110):
            x,y=math.sin(a),-math.cos(a); u=(-y,x,0); bb=s.bv(s.tr,s.sh,o,keep=lambda r:(np.abs(r[:,0])<.36)&(r[:,2]>.7)); q=lay(n,bb,(x*.26,y*.22,z),u,(0,0,1),(w,h),ge,t=t+.006,edge=.010,stiff=.012,sink=.018,power=3); s.on('Belt',q,tri,'pelvis'); s.on('Belt',lay(n+'_flap',tree(q),(x*.32,y*.28,z+h*(.5-flap/2)+.002),u,(0,0,1),(w*1.04,h*flap),ge,t=.005,edge=.004,stiff=.006),50,'pelvis'); s.on('Belt',lay(n+'_tab',tree(q),(x*.32,y*.28,z+h*(.5-flap)),u,(0,0,1),(w*.30,.040),web(s.pal['webc']),t=.007,edge=.003,stiff=.006),20,'pelvis')
        pouch('Dump_pouch',2.15,.120,.130,.045); pouch('Aid_pouch',-2.45,.130,.120,.055); pouch('Mag_pouch',.95,.070,.110,.036)
        x,y=math.sin(.45),-math.cos(.45); gb=s.bv(s.tr,s.sh,o,keep=lambda r:(np.abs(r[:,0])<.30)&(r[:,2]>.7)); hold_,_=meet(gb,(x*.40,y*.40,W-.052),(-x,-y,0)); at=hold_+np.array([x,y,0])*.0300; g=made(lambda:grenade_r(M.Translation((at[0],at[1],W-.056))@M.Rotation(.45,4,'Z')))
        [apply(z) for z in g]
        for q in g: s.on('Belt',q,max(16,int(260*len(q.data.polygons)/sum(len(z.data.polygons) for z in g))),'pelvis')
        # holster on the right thigh
        tb=s.bv(s.tr,keep=lambda r:r[:,0]<-.02); th=s.rb['thigh_r']; kn=s.rb['calf_r']; ax=kn-th; po=polymer(s.pal['dark']); c=(-.32,-.010,.800); u=(0,-1,0); up=(-.12,0,1); pl=lay('Holster_plate',tb,c,u,up,(.115,.200),po,t=.014,edge=.006,stiff=.03,power=3); s.on('Holster',pl,70,'thigh_r'); s.on('Holster',lay('Holster_shell',tree(pl),(-.36,-.006,.795),u,up,(.078,.165),po,t=.034,edge=.010,stiff=.02,power=3,shape=outline([(-.039,.082),(.039,.082),(.034,-.06),(.018,-.082),(-.014,-.082),(-.030,-.04)],.0),bump=lambda A,B,f:.0015*np.sin(B*420)*(np.abs(A)<.02)),130,'thigh_r')
        for z in(.845,.745): s.on('Holster',ring('Thigh_strap',tb,th+ax*((th[2]-z)/(th[2]-kn[2])),ax,.034,web(s.pal['webc']),t=.004,radius=.20,even=4),110,'thigh_r')
        X=M.Translation((-.232,.000,.880))@M.Rotation(.12,4,'Y')@M.Rotation(math.radians(82),4,'X'); g=made(lambda:tern_r(X)); [apply(z) for z in g]; tot=sum(len(z.data.polygons) for z in g)
        for q in g: s.on('Holster',q,max(8,int(240*len(q.data.polygons)/tot)),'thigh_r')
    def knife(s):
        """a sheath that hangs from a loop on the belt, with the grip standing in it"""
        b=s.bv(s.tr,s.sh,keep=lambda r:(np.abs(r[:,0])<.36)&(r[:,2]>.6)); be=[x for x in s.parts['Belt'] if x.name.startswith('Belt')][0]; le=hide('#2a2018','#43331f'); a=1.62; x,y=math.sin(a),-math.cos(a); u=np.array([-y,x,0]); out=np.array([x,y,0.]); up=np.array([0,0,1.])
        q=lay('Sheath',s.bv(s.tr,s.sh,be,keep=lambda r:(np.abs(r[:,0])<.36)&(r[:,2]>.6)),(x*.26,y*.22,W-.118),u,up,(.044,.190),le,t=.020,edge=.007,stiff=.03,shape=outline([(-.021,.093),(.021,.093),(.020,-.05),(.004,-.093),(-.006,-.093),(-.020,-.05)],.001)); s.on('Belt',q,60,'pelvis')
        v=verts(q); lip=v[v[:,2]>v[:,2].max()-.022]; c=lip.mean(0)+out*.002; top=v[:,2].max()
        s.on('Belt',rod('Knife_grip',(c[0],c[1],top-.016),(c[0]+out[0]*.004,c[1]+out[1]*.004,top+.094),.0120,polymer('#191a18')),44,'pelvis'); s.on('Belt',rod('Knife_guard',tuple(np.array([c[0],c[1],top+.002])-u*.021),tuple(np.array([c[0],c[1],top+.002])+u*.021),.0055,gunmetal('#33363a')),24,'pelvis')
        s.on('Belt',lay('Knife_strap',tree(q),(x*.30,y*.24,W-.072),u,up,(.052,.020),web(s.pal['webc']),t=.005,edge=.002,stiff=.006),20,'pelvis')
    def pads(s):
        for k,q in(('l',1),('r',-1)):
            b=s.bv(s.tr,keep=lambda r:r[:,0]*q>.0); kn=s.rb['calf_'+k]; c=(kn[0]+q*.002,-.25,kn[2]-.006); a=lay('Knee_pad',b,c,(1,0,0),(0,0,1),(.128,.178),nylon(s.pal['gear']) if not s.E else hide('#2c241c','#43372a'),t=.020,edge=.014,stiff=.022,round_=.040); s.on('Knee_pads',a,130,'calf_'+k); rid=lambda A,B,f:.0022*np.sign(np.sin(B*190))*(np.abs(A)<.030)
            s.on('Knee_pads',lay('Knee_shell',tree(a),(c[0],-.30,c[2]+.004),(1,0,0),(0,0,1),(.092,.118),paint('#a29d88' if s.who=='marlow' else '#59594b' if not s.E else '#4a3a26','#6e6a5a' if s.who=='marlow' else '#2a2c26'),t=.014,edge=.016,stiff=.012,round_=.034,bump=rid),110,'calf_'+k)
            for z,w in((.062,.026),(-.070,.026)): s.on('Knee_pads',ring('Knee_strap',b,(kn[0],kn[1]+.03,kn[2]+z),(0,.05,1),w,web(s.pal['webc']),t=.0035,radius=.16,even=4),84,'calf_'+k if z<0 else 'thigh_'+k)
    def band(s):
        """the rank on the right arm, and the badge of the unit on the left"""
        b=s.sleeve('r'); a,e=s.pb['upperarm_r'],s.pb['lowerarm_r']; c,u,up=s.arm_frame('r',.36); out=np.cross(u,up); w=.090; o=ring('Rank_band',b,a+(e-a)*.40,a-e,w,None,t=.0035,radius=.13,start=out,even=5,rows=13); s.on('Rank_band',o,230)
        lo=attr(o,'loc',vec=True); lo[:,0]=np.where(lo[:,0]>lo[:,0].max()/2,lo[:,0]-lo[:,0].max(),lo[:,0]); attr(o,'loc',lo,vec=True); o.data.materials.clear(); o.data.materials.append(picture(ART_+f'band_{s.team}.png',w*4,w)); lo[:,0]+=-.0; 
        # the picture has its marks a quarter from the left, so the seam at the back stays plain
        lo[:,0]-=w; attr(o,'loc',lo,vec=True)
        c,u,up=s.arm_frame('l',.30); q=s.bv(s.sh,*[x for x in s.parts['Uniform'] if x.name.startswith('Arm_pocket')],keep=lambda r:r[:,0]>.19); s.on('Badge',lay('Badge_arm',q,c+L_(np.cross(u,up))*.03,u,up,(.078,.078),picture(BADGE+f'badge_{s.team}.png',.078,.078),t=.0030,edge=.0016,stiff=.008,shape=cutout(BADGE+f'badge_{s.team}.png',.078,.078),step=.0016),150)
    # ---- heads ----
    def scalp(s):
        p=s.p; ids=sorted({i for f in p.body for i in f}); v=p.v[ids]; q=v[(v[:,2]>s.ez+.035)&(np.abs(v[:,0])<.12)]; return np.abs(q[:,0]).max(),q[:,1].min(),q[:,1].max(),q[:,2].max()
    def dome(s,n,edge,ma,grow=.024,flare=None,t=.006,res=(132,70)):
        rx,y0,y1,top=s.scalp(); cy=(y0+y1)/2+.004; ry=(y1-y0)/2+grow; rx+=grow; zc=s.ez+.028; rz=top+grow-zc; A,B=res; a=np.linspace(0,2*np.pi,A,endpoint=False); e=np.linspace(0,np.pi*.80,B)[:,None]; pw=.92; sg=lambda q:np.sign(q)*np.abs(q)**pw
        v=np.stack([rx*sg(np.sin(e))*sg(np.sin(a)),cy-ry*sg(np.sin(e))*sg(np.cos(a)),zc+rz*np.broadcast_to(np.where(np.cos(e)>0,sg(np.cos(e)),np.cos(e)*1.1),(B,A))],-1).reshape(-1,3); o=mesh(n,v,[x[::-1] for x in grid_faces(B,A,True)],ma); attr(o,'rest',v,vec=True)
        if n: bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()
        v=verts(o); f=v[:,2]-edge(v[:,0],v[:,1]); clip(o,f); return o,(cy,rx,ry,zc,rz)
    def helmet_reef(s):
        ez,ey=s.ez,s.ey; co=P_('helmcoat'); r=co.rest(); base='#3b544f' if s.first else '#55614f'; cam=0. if s.first else 1.
        c=co.mix(co.ramp(co.noise(7,3,.5,vec=r,dist=1.),(.55,0.),(.57,cam)),base,'#24403d'); c=co.mix(co.ramp(co.noise(9,3,.5,vec=r,dist=1.3),(.60,0.),(.62,cam)),c,'#1a2a2b'); c=co.mix(co.ramp(co.noise(70,7,.72,vec=r),(.62,0.),(.70,.7)),c,'#8d8a78'); rimm=co.near(co.attr('hem'),.0055); c=co.mix(rimm,c,'#111314'); ma=co.out(c,co.ramp(co.noise(30,6,vec=r),(.3,.62),(.7,.82)),0.,co.bump(co.noise(420,4,.7,vec=r),.42,.0009))
        def edge(x,y): d=y-ey; return ez+.046-.020*smooth01(.02,.055,d)*(1-smooth01(.055,.075,d))*0+.012*smooth01(.035,.075,d)-.088*smooth01(.122,.158,d)
        o,(cy,rx,ry,zc,rz)=s.dome('Helmet_shell',edge,ma,grow=.027); attr(o,'hem',rim(o)); H1=lambda *a,**k:lay(*a,step=.0030,away=.10,**k); b=tree(o); K=lambda q,n:s.on('Helmet',q,n,'head',True); po=polymer('#15181a'); st=gunmetal('#2c3033'); ve=cloth(('#3d463c',),seams=True,thread='#6c6a5a')
        K(o,700); top=zc+rz
        K(H1('Shroud',b,(0,ey-.16,ez+.092),(1,0,0),(0,.42,1),(.050,.058),st,t=.010,edge=.005,stiff=.010,shape=outline([(-.024,-.028),(.024,-.028),(.020,.028),(-.020,.028)],.002),bump=lambda A,B,f:-.006*(np.abs(A)<.011)*(np.abs(B+.004)<.017)),60)
        for e in(1,-1):
            K(H1('Rail',b,(e*.16,ey+.088,ez+.098),(0,e,0),(-e*.30,0,1),(.140,.032),po,t=.010,edge=.004,stiff=.014,shape=outline([(-.068,-.003),(-.052,-.015),(.046,-.015),(.068,.005),(.060,.015),(-.036,.011)] if e>0 else [(.068,-.003),(.052,-.015),(-.046,-.015),(-.068,.005),(-.060,.015),(.036,.011)],.002),bump=lambda A,B,f:-.0035*(np.abs(B)<.0045)),80)
            for y in(.045,.140): K(H1('Bolt',b,(e*.16,ey+y,ez+.128-.012*(y>.1)),(0,e,0),(0,0,1),(.012,.012),st,t=.0035,edge=.003,stiff=.004,round_=.006),14)
            K(H1('Velcro_side',b,(e*.12,ey+.085,ez+.160),(0,e,0),(-e*.7,0,1),(.085,.050),ve,t=.0022,edge=.002,stiff=.006,round_=.008),36)
        K(H1('Velcro_top',b,(0,ey+.10,top+.05),(1,0,0),(0,1,0),(.070,.120),ve,t=.0022,edge=.002,stiff=.006,round_=.010),48)
        K(H1('Counterweight',b,(0,ey+.30,ez+.050),(-1,0,0),(0,0,1),(.082,.066),nylon(s.pal['gear']),t=.022,edge=.010,stiff=.012,sink=.008,round_=.012),80); K(H1('Dial',b,(0,ey+.30,ez-.012),(-1,0,0),(0,0,1),(.040,.026),po,t=.012,edge=.004,stiff=.008,round_=.012,bump=lambda A,B,f:.0012*np.sign(np.sin(A*700))),36)
        for e in(1,-1): K(ribbon('Bungee',b,[(e*.030,ey-.07,ez+.085),(e*.070,ey+.0,ez+.125),(e*.098,ey+.050,ez+.095)],.006,web('#1c1f1f'),t=.004,steps=24,rows=5,cling=.08),30)
        s.helm=tree(*[o]); s.chin()
    def chin(s):
        ez,ey=s.ez,s.ey; b=s.facebv(); we=web('#2a2c28' if not s.E else '#3b3022')
        for e in(1,-1):
            for q in([(e*.092,ey+.066,ez+.050),(e*.084,ey+.066,ez-.030),(e*.066,ey+.050,ez-.082),(e*.030,ey+.010,ez-.124),(-e*.008,ey+.004,ez-.128)],[(e*.092,ey+.118,ez+.020),(e*.082,ey+.108,ez-.045),(e*.066,ey+.052,ez-.082)]): s.on('Helmet',ribbon('Chin_strap',b,q,.015,we,t=.0026,gap=.0015,steps=40,cling=.022,rows=5,hint=None),44,'head',True)
    def facebv(s):
        if not hasattr(s,'_f'):
            p=s.p; o=p.shell('t',p.body,lambda c:c[2]>1.46 and abs(c[0])<.13); put(o,attr(o,'rest',vec=True)); finer(o,1); s._f=tree(o); s._fo=[verts(o),polys(o)]; bpy.data.objects.remove(o)
        return s._f
    def headset(s):
        ez,ey=s.ez,s.ey; b=s.facebv(); g=polymer('#2b3431'); k=polymer('#101213'); K=lambda q,n:s.on('Headset',q,n,'head',True)
        for e in(1,-1):
            c=lay('Cushion',b,(e*.18,ey+.092,ez-.018),(0,e,0),(0,0,1),(.074,.092),k,t=.020,edge=.010,stiff=.035,round_=.034,away=.10); K(c,90); d=lay('Cup',tree(c),(e*.22,ey+.092,ez-.018),(0,e,0),(0,0,1),(.066,.084),g,t=.020,edge=.012,stiff=.03,round_=.028,power=2.6,bump=lambda A,B,f:-.0022*(np.abs(np.abs(B)-.012)<.0016)); K(d,120); K(lay('Cup_plate',tree(d),(e*.25,ey+.092,ez-.018),(0,e,0),(0,0,1),(.034,.042),k,t=.004,edge=.002,stiff=.01,round_=.008),30)
        cup=[x for x in s.parts['Headset'] if x.name.startswith('Cup') and not x.name.startswith('Cup_plate')][-1]; o_,n_=meet(tree(cup),(-.30,ey+.076,ez-.040),(1,0,0)); s.on('Headset',lay('Boom_joint',tree(cup),(-.25,ey+.076,ez-.040),(0,-1,0),(0,0,1),(.022,.022),k,t=.007,edge=.003,stiff=.006,round_=.010),26,'head') if False else None
        K(ribbon('Boom',None,[tuple(o_-n_*.004),tuple(o_+n_*.006+np.array([0,-.012,-.008])),(-.100,ey+.028,ez-.074),(-.072,ey-.016,ez-.092),(-.040,ey-.038,ez-.092)],.0062,k,t=.0062,steps=30,rows=5,hint=(-.7,-.7,0)),56); q=mesh_ball('Mic',(-.036,ey-.039,ez-.0915),(.013,.009,.009),polymer('#0c0d0d')); K(q,40)
    def goggles(s):
        ez,ey=s.ez,s.ey; b=s.facebv(); n=P_('goggle'); h=n.attr('hem'); len_=n.ramp(h,(.0095,0.),(.0105,1.)); col=n.mix(len_,'#0b0c0d','#020303'); ma=n.out(col,n.ramp(h,(.0095,.55),(.0105,.05)),0.,n.bump(n.noise(500,3,vec=n.rest()),.10,.0004))
        w,hh=.166,.080
        def shape(A,B): return np.minimum(rounded(w,hh,.034)(A,B),(np.hypot(A,(B+hh/2+.006)*1.0)-.026))
        pro=lambda A,B,f:np.where(f<.010,.0035*np.sin(np.pi*(f/.010).clip(0,1)),-.0012)
        o=lay('Goggle',b,(0,ey-.10,ez+.004),(1,0,0),(0,0,1),(w,hh),ma,t=.026,edge=.006,shape=shape,stiff=.020,step=.0020,away=.10,bump=pro,power=2.6); s.on('Goggles',o,420,'head',True); k=polymer('#0a0b0b'); hb=s.helm if hasattr(s,'helm') else b; strapm=web('#0f1112')
        for e in(1,-1): s.on('Goggles',lay('Strap_joint',b,(e*.16,ey+.020,ez+.004),(-.45*0,e,0) if False else (e*.35,.9,0) if e>0 else (.35,-.9,0),(0,0,1),(.034,.030),k,t=.016,edge=.005,stiff=.010,away=.10),30,'head',True)
        for e in(1,-1): s.on('Goggles',ribbon('Goggle_strap',hb,[(e*.082,ey+.022,ez+.012),(e*.098,ey+.052,ez+.036),(e*.108,ey+.095,ez+.056)],.022,strapm,t=.003,gap=.001,steps=26,rows=7,cling=.030,even=1.5,hint=(e,-.25,0)),40,'head',True)
        rx,y0,y1,top=s.scalp(); s.on('Goggles',ring('Goggle_strap_back',hb,(0,(y0+y1)/2,ez+.056),(0,-.10,1),.022,strapm,t=.0028,radius=.20,start=(1,0,0),arc=(-.05,math.pi+.05),even=2,steps=60),90,'head',True)
    def goggles_up(s):
        """pushed up on the helmet, so the eyes stay free"""
        ez,ey=s.ez,s.ey; b=s.helm; n=P_('goggle'); h=n.attr('hem'); len_=n.ramp(h,(.0085,0.),(.0095,1.)); ma=n.out(n.mix(len_,'#0b0c0d','#020303'),n.ramp(h,(.0085,.55),(.0095,.05)),0.,n.bump(n.noise(500,3,vec=n.rest()),.10,.0004)); w,hh=.158,.066
        shape=lambda A,B:np.minimum(rounded(w,hh,.028)(A,B),np.hypot(A,B+hh/2+.008)-.022); pro=lambda A,B,f:np.where(f<.009,.0035*np.sin(np.pi*(f/.009).clip(0,1)),-.0012)
        s.on('Goggles',lay('Goggle',b,(0,ey-.12,ez+.094),(1,0,0),(0,.36,1),(w,hh),ma,t=.026,edge=.006,shape=shape,stiff=.016,step=.0020,away=.12,bump=pro,power=2.6),400,'head',True)
        rx,y0,y1,top=s.scalp(); s.on('Goggles',ring('Goggle_strap',b,(0,(y0+y1)/2,ez+.088),(0,.12,1),.022,web('#0f1112'),t=.0032,radius=.20,start=(1,0,0),arc=(-.62,math.pi+.62),even=2,steps=80),110,'head',True)
    def balaclava(s):
        """knitted cloth over the whole head with one opening for the eyes. Everything that comes later lies on it."""
        s.facebv(); fv,ff=s._fo; q_=mesh('t',fv,ff); skin=tree(q_); bpy.data.objects.remove(q_); ez,ey=s.ez,s.ey; o=mesh('Balaclava',fv,ff); attr(o,'rest',fv,vec=True); finer(o,1); v=verts(o); f=polys(o); x,y,z=v.T
        ear=smooth01(.052,.066,np.abs(x))*smooth01(ey+.030,ey+.055,y)*smooth01(ey+.150,ey+.120,y)*smooth01(ez-.075,ez-.050,z); lips=smooth01(ez-.050,ez-.062,z)*smooth01(ez-.125,ez-.105,z)*smooth01(ey+.02,ey-.01,y); soft=np.clip(.35+.65*np.maximum(ear,lips),0,1)
        def out(v,gap):
            w=v.copy()
            for i,q in enumerate(v):
                h=skin.find_nearest(V(q)); n=np.array(h[1]); d=(q-np.array(h[0]))@n
                if d<gap: w[i]=q+n*(gap-d)
            return w
        for k in range(5): v=relax(v,f,16,.5,mask=soft); v=out(v,.0032)
        v=relax(v,f,3,.5); v=out(v,.0026); put(o,v); attr(o,'rest',v,vec=True)
        eye=lambda x,z:rounded(.122,.046,.021)(x,z-ez-.0035-.004*(np.abs(x)/.06)**2); front=lambda y:y<ey+.055
        for _ in range(1): finer(o,1)
        v=verts(o); clip(o,np.minimum(np.where(front(v[:,1]),-eye(v[:,0],v[:,2]),9.),v[:,2]-1.505)); v=verts(o); attr(o,'rest',v,vec=True); h=rim(o); attr(o,'hem',h); lip=.0016*np.exp(-((h-.0045)/.0030)**2)*(v[:,2]>ez-.05); n=norms(o); v=v+n*lip[:,None]; put(o,v); attr(o,'rest',v,vec=True)
        m=P_('knit'); r=m.rest(); nm=m.bump(m.noise(900,2,vec=r),.55,.0007); nm=m.bump(m.noise(26,5,.6,vec=r,dist=.6),.30,.0040,nm); nm,th=stitched(m,nm,at=(.0060,.0085)); c1,c2=('#191615','#0e0c0c') if s.E else ('#16191a','#0c0e0f'); m.out(m.mix(m.math('MULTIPLY',th,.5),m.mix(m.ramp(m.noise(30,6,.7,vec=r),(.35,0.),(.75,1.)),c1,c2),'#3b3733'),.95,0.,nm); o.data.materials.clear(); o.data.materials.append(m.m)
        s._f=tree(o); p=s.p; ids=sorted({i for q in p.body for i in q if p.v[i][2]>1.44}); kd=KDTree(len(ids)); [kd.insert(V(p.v[i]),i) for i in ids]; kd.balance(); W_=np.zeros((len(v),len(p.bones)))   # the neck bends, the rest follows the head
        for a,q in enumerate(v):
            for _,i,d in kd.find_n(V(q),5): W_[a]+=p.w[i]/(d+.004)**2
        for k in 'lr': W_[:,p.bones.index('head')]+=W_[:,p.bones.index('lid_'+k)]; W_[:,p.bones.index('lid_'+k)]=0
        W_/=W_.sum(1,keepdims=True); T=np.stack([p.T[b] for b in p.bones]); put(o,np.einsum('vb,bij,vj->vi',W_,T,np.c_[v,np.ones(len(v))])[:,:3]); p.give(o,W_); o['tri']=820; s.add('Mask',o)
    def elbows(s):
        for k,q in(('l',1),('r',-1)):
            a,e,h=s.pb['upperarm_'+k],s.pb['lowerarm_'+k],s.pb['hand_'+k]; out=L_(L_(e-a)-L_(h-e)); up=L_(L_(a-e)*.5-L_(h-e)*.5); up=L_(up-out*(up@out)); r_=np.cross(up,out); b=s.sleeve(k); p1=lay('Elbow_pad',b,e+out*.10,r_,up,(.092,.120),nylon(s.pal['gear']),t=.016,edge=.012,stiff=.020,round_=.030,away=.16); s.on('Knee_pads',p1,90,'lowerarm_'+k); s.on('Knee_pads',lay('Elbow_shell',tree(p1),e+out*.13,r_,up,(.064,.082),paint('#a29d88','#6e6a5a'),t=.011,edge=.012,stiff=.012,round_=.026,away=.16),70,'lowerarm_'+k)
            d=h-e; s.on('Knee_pads',ring('Elbow_strap',b,e+d*.20,d,.022,web(s.pal['webc']),t=.0032,radius=.13,gap=.001),60,'lowerarm_'+k)
    def helmet_ember(s):
        ez,ey=s.ez,s.ey; co=P_('steel'); r=co.rest(); c=co.mix(co.ramp(co.noise(6,6,.7,vec=r),(.35,0.),(.72,1.)),*(('#34332c','#201f1b') if s.first else ('#4c4a34','#2e2c20'))); ch=co.ramp(co.noise(46,8,.76,vec=r),(.600,0.),(.625,1.)); ed=co.near(co.attr('hem'),.0032); chip=co.math('MAXIMUM',ch,co.math('MULTIPLY',ed,.8)); c=co.mix(chip,c,'#7a7468'); c=co.mix(co.ramp(co.noise(17,8,.75,vec=r),(.60,0.),(.74,.75)),c,'#5b2c17'); nm=co.bump(co.noise(8,3,vec=r),.35,.010); nm=co.bump(chip,-.5 if False else .4,.0008,nm); ma=co.out(c,co.ramp(chip,(0.,.66),(1.,.40)),co.math('MULTIPLY',chip,.75),nm)
        rx,y0,y1,top=s.scalp(); g=.027; cy=(y0+y1)/2+.002; rx+=g; ry=(y1-y0)/2+g+.002; A=144; a=np.linspace(0,2*np.pi,A,endpoint=False); front=np.cos(a)*.5+.5   # 1 in front
        low=ez+(.046-.064*(1-front)**1.2 if s.first else .050-.056*(1-front)**1.4); fl_=.16 if s.first else 1.   # the plain steel helmet has no brim
        zt=top+g+.002; prof=[]; e=np.linspace(0,1,34)
        rows=[]
        for t in e: ph=t*np.pi/2; rows.append((np.sin(ph)**.94,np.cos(ph)**.98,0.,0.))
        for t in np.linspace(.12,1,12): rows.append((1+.018*t*(.5 if s.first else 1.),0.,.024*t**1.5*fl_,-.030*t**.85*(.45 if s.first else 1.)))
        v=[]
        for R,h,fl,dz in rows: rr=R; v.append(np.stack([(rx*rr+fl)*np.sin(a),cy-(ry*rr+fl*(1.+.35*front))*np.cos(a),low+(zt-low)*h+dz*(1-.25*front)],-1))
        v=np.array(v).reshape(-1,3); o=mesh('Helm_pot',v,[x[::-1] for x in grid_faces(len(rows),A,True)],ma); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); attr(o,'rest',verts(o),vec=True); attr(o,'hem',rim(o)); K=lambda q,n:s.on('Helmet',q,n,'head',True); K(o,760); b=tree(o); s.helm=b
        rimv=v[-A:]; q=np.r_[rimv,rimv[:2]]; K(tube_along('Helm_rim',np.r_[rimv,rimv[:1]],.0024,ma),220)
        ac=cloth((s.pal['acc'],'#8a5c18'),seams=True,thread='#5b3d10'); bz=ez+.074; K(ring('Helm_band',b,(0,cy,bz),(0,.02,1),.028,ac,t=.0042,radius=.22,gap=.0015,even=2,steps=110,bump=lambda B,S_:.0011*np.sin(S_*160+B*220)+.0009*np.sin(S_*61)),190)
        K(lay('Band_knot',b,(.24,cy+.050,bz+.002),(0,1,0),(0,0,1),(.034,.036),ac,t=.015,edge=.012,stiff=.006,round_=.012),40)
        img=BADGE+'head_ember.png'; K(lay('Helm_skull',b,(0,ey-.045,ez+.128),(1,0,0),(0,.62,1),(.066,.066),picture(img,.066,.066,rough=.7),t=.0010,edge=.0008,sink=.0002,stiff=.006,step=.0011,shape=cutout(img,.066,.066),away=.10),150)
        for e in(1,-1): K(lay('Helm_rivet',b,(e*.24,cy+.020,bz+.034),(0,e,0),(0,0,1),(.009,.009),gunmetal('#4a4a42'),t=.003,edge=.0025,sink=.0003,round_=.0045,step=.0012),12)
        s.chin()
    def mask(s):
        """a half mask with the teeth of a tiger"""
        s.facebv(); fv,ff=s._fo; ez,ey=s.ez,s.ey; ts=[[(-.0385,-.0610),(-.0300,-.0610),(-.0325,-.0750),(-.0352,-.0925),(-.0385,-.0760)],[(-.0275,-.0620),(-.0220,-.0620),(-.0230,-.0700),(-.0247,-.0745),(-.0268,-.0700)],[(-.0200,-.0630),(-.0145,-.0630),(-.0150,-.0705),(-.0170,-.0745),(-.0192,-.0705)],[(-.0125,-.0635),(-.0075,-.0635),(-.0080,-.0705),(-.0098,-.0740),(-.0118,-.0705)],[(-.0055,-.0637),(-.0008,-.0637),(-.0012,-.0700),(-.0030,-.0735),(-.0050,-.0700)]]; lo=[[(-.0330,-.1085),(-.0255,-.1085),(-.0265,-.0960),(-.0288,-.0830),(-.0318,-.0960)],[(-.0230,-.1075),(-.0178,-.1075),(-.0185,-.1000),(-.0203,-.0955),(-.0223,-.1000)],[(-.0155,-.1070),(-.0105,-.1070),(-.0110,-.1000),(-.0128,-.0965),(-.0148,-.1000)],[(-.0082,-.1068),(-.0020,-.1068),(-.0030,-.1000),(-.0050,-.0968),(-.0072,-.1000)]]; fields=[outline(t,.0002) for t in ts+lo]; stripes=[outline(t,.001) for t in([(-.090,-.030),(-.046,-.045),(-.088,-.042)],[(-.092,-.056),(-.052,-.062),(-.090,-.070)],[(-.086,-.086),(-.054,-.080),(-.080,-.100)],[(-.040,-.026),(-.018,-.044),(-.030,-.024)])]
        o=mesh('Mask',fv,ff); attr(o,'rest',fv,vec=True); finer(o,2); v=verts(o); x,y,z=v.T; top=ez-.020-.004*smooth01(.02,.06,np.abs(x))+.004*(1-smooth01(.0,.018,np.abs(x)))-.0*y; cut=np.minimum(top-z-.012*smooth01(ey+.05,ey+.10,y),np.minimum(z-(ez-.165+.10*(y-ey).clip(0)),ey+.118-y)); clip(o,cut); v=verts(o); f=polys(o); n=unit(relax(unit(norms(o)),f,8)); sm=relax(v,f,14,.5); nose=1-smooth01(.0,.030,np.hypot(v[:,0],v[:,2]-ez+.045)); v=np.where((v[:,1]<ey+.05)[:,None],sm*.75+v*.25,sm*.4+v*.6)+n*(.0042+.0035*(1-smooth01(.0,.03,np.hypot(v[:,0],v[:,2]-ez+.080))))[:,None]; put(o,v); attr(o,'rest',v,vec=True); attr(o,'hem',rim(o)); finer(o,1); v=verts(o); attr(o,'hem',rim(o)); X=-np.abs(v[:,0]); Z=v[:,2]-ez; fr=smooth01(ey+.05,ey+.03,v[:,1]); tooth=np.max([smooth01(-.0004,.0006,q(X,Z)) for q in fields],0)*fr; dark=smooth01(-.112,-.106,Z)*smooth01(-.056,-.060,Z)*smooth01(-.046,-.042,X)*fr; st=np.max([smooth01(-.0005,.0008,q(X,Z)) for q in stripes],0)
        c=np.tile(lin('#17120f'),(len(v),1)); mix=lambda c,to,a:c+(lin(to)-c)*a[:,None]; c=mix(c,'#b4541a',smooth01(-.050,-.092,X)*.55+.25*smooth01(-.05,-.02,Z)); c=mix(c,'#0b0808',st); c=mix(c,'#1c0705',dark); root=np.maximum(smooth01(-.074,-.062,Z),smooth01(-.098,-.107,Z)); bone=lin('#a8946c')+(lin('#5a4022')-lin('#a8946c'))*(root*.85)[:,None]; c=c+(bone-c)*(tooth*.92)[:,None]; colour(o,c); m=P_('mask'); nm=m.bump(m.noise(700,3,vec=m.rest()),.3,.0006); nm,th=stitched(m,nm,at=(.0035,.0055)); m.out(m.mix(m.math('MULTIPLY',th,.6),m.mix(m.ramp(m.noise(40,6,.7,vec=m.rest()),(.5,0.),(.8,.35)),m.paint(),'#0c0a09'),'#8a7a5c'),.78,0.,nm); o.data.materials.append(m.m); s.on('Mask',o,620,'head',True)
    def scarf(s):
        b=s.bv(s.sh,keep=s.torso); ac=cloth((s.pal['acc'],'#8f6118','#5d3a12'),seams=True,thread='#6b4a16',pattern=.22); nz=1.545
        for i,(z,w,t,gp,tl,ph) in enumerate(((1.545,.066,.016,.012,.016,0.),(1.520,.070,.018,.024,.022,1.7),(1.560,.050,.014,.020,-.008,3.1))):
            if s.first and i!=0: continue
            fv=lambda B,S_,ph=ph:.0045*np.sin(S_*62+B*70+ph)+.0050*np.sin(B*150+S_*17+ph)+.003*np.sin(S_*131-B*50)
            s.on('Scarf',ring('Scarf_fold',s.nb(),(0,-.022,z),(.05*math.sin(ph),-.30,1),w,ac,t=t,radius=.20,gap=gp,even=6,steps=120,rows=17,bump=fv,tilt=lambda g,a=tl:-a*math.cos(g)),420,'neck_01' if i==2 else 'spine_03')
        if s.first: return
        sh=outline([(-.115,.075),(.115,.075),(.050,-.035),(.012,-.105),(-.012,-.105),(-.050,-.035)],.006); s.on('Scarf',lay('Scarf_front',b,(0,-.36,1.475),(1,0,0),(0,.32,1),(.25,.22),ac,t=.014,edge=.010,stiff=.018,shape=sh,bump=lambda A,B,f:.0045*np.sin(A*95*(1+1.4*(.08-B)))+.003*np.sin(B*120+A*40)),260,'spine_03')
    def nb(s):
        if not hasattr(s,'_n'): p=s.p; o=p.shell('t',p.body,lambda c:1.40<c[2]<1.66 and abs(c[0])<.13); s._n=tree(o,*[x for x in s.parts['Uniform'] if x.name.startswith('Collar')]); bpy.data.objects.remove(o)
        return s._n
    # ---- chest ----
    def molle(s,n,b,c,u,up,w,rows,part,bone='spine_03',gap=.0385):
        for i in range(rows): s.on(part,lay(n,b,np.asarray(c,float)-np.array([0,0,gap*i]),u,up,(w,.024),web(s.pal['webc'],every=.038),t=.0035,edge=.002,stiff=.01,bump=lambda A,B,f:-.0022*np.exp(-(((A/.038+.5)%1-.5)*.038/.0035)**2),step=.0024),30,bone)
    def mags(s,part,b,xs,z,w,h,t,flap,bone='spine_03',curve=0.):
        ge=nylon(s.pal['gear']); out=[]
        for x in xs:
            c=(x,-.17,z); u=(1,x*1.9,0); q=lay('Mag_pouch',b,c,u,(0,0,1),(w,h),ge,t=t,edge=.009,stiff=.022,power=3.2,shape=rounded(w,h,.010)); s.on(part,q,120,bone); tq=tree(q); out.append(q)
            if flap: s.on(part,lay('Mag_flap',tq,(x,-.20,z+h*.30),u,(0,0,1),(w*1.05,h*.44),ge,t=.005,edge=.004,stiff=.008,shape=rounded(w*1.05,h*.44,.012)),56,bone); s.on(part,lay('Mag_tab',tree(q,s.parts[part][-1]),(x,-.20,z+h*.12),u,(0,0,1),(.020,.050),web(s.pal['webc']),t=.004,edge=.002,stiff=.006),20,bone)
            else:
                s.on(part,lay('Mag_top',tq,(x,-.20,z+h*.50),u,(0,.0,1),(w*.80,.050),gunmetal('#26292b'),t=.004,edge=.004,stiff=.03,lift=-.012),30,bone); s.on(part,ribbon('Mag_cord',tq,[(x-w*.40,-.30,z+h*.36),(x,-.30,z+h*.60),(x+w*.40,-.30,z+h*.36)],.006,web('#1c1f1f'),t=.004,steps=18,rows=5,cling=.2),18,bone)
        return out
    def carrier(s):
        ge=nylon(s.pal['gear']); b=s.bv(s.sh,keep=lambda r:(np.abs(r[:,0])<.19)&(r[:,2]>.95)); sh=outline([(-.135,-.160),(.135,-.160),(.142,-.060),(.138,.040),(.098,.150),(.075,.163),(-.075,.163),(-.098,.150),(-.138,.040),(-.142,-.060)],.008)
        f=lay('Plate_front',b,(0,-.42,1.270),(1,0,0),(0,0,1),(.290,.335),ge,t=.034,edge=.016,stiff=.050,shape=sh,power=2.6); k=lay('Plate_back',b,(0,.42,1.285),(-1,0,0),(0,0,1),(.290,.350),ge,t=.032,edge=.016,stiff=.050,shape=sh,power=2.6); s.on('Vest',f,240,'spine_03'); s.on('Vest',k,220,'spine_03')
        s.on('Vest',ring('Cummerbund',s.bv(s.sh,keep=lambda r:(np.abs(r[:,0])<.19)),(0,.0,1.155),(0,0,1),.128,ge,t=.012,radius=.34,gap=.002,even=5,rows=15),260,'spine_02'); cb=tree(s.parts['Vest'][-1])
        for e in(1,-1):
            for i in range(3): s.on('Vest',lay('Side_molle',cb,(e*.42,.0,1.195-i*.0385),(0,e,0),(0,0,1),(.150,.024),web(s.pal['webc'],every=.038),t=.0035,edge=.002,stiff=.01,bump=lambda A,B,f:-.0022*np.exp(-(((A/.038+.5)%1-.5)*.038/.0035)**2)),28,'spine_02')
        fb,kb=tree(f),tree(k); al=tree(f,k); al=s.join_bv([f,k],s.sh)
        for e in(1,-1):
            s.on('Vest',ribbon('Shoulder_strap',al,[(e*.088,-.21,1.395),(e*.098,-.16,1.470),(e*.105,-.06,1.525),(e*.100,.05,1.520),(e*.088,.17,1.425)],.056,ge,t=.013,gap=.002,steps=50,cling=.10,even=3),120,'spine_03'); s.on('Vest',ribbon('Shoulder_web',al,[(e*.088,-.23,1.375),(e*.098,-.18,1.470),(e*.105,-.06,1.545),(e*.100,.06,1.540),(e*.088,.19,1.405)],.026,web(s.pal['webc'],every=.05),t=.004,gap=.016,steps=50,cling=.10,even=3),64,'spine_03')
        s.molle('Front_molle',fb,(0,-.42,1.362),(1,0,0),(0,0,1),.190,1,'Vest'); s.molle('Back_molle',kb,(0,.42,1.215),(-1,0,0),(0,0,1),.230,3,'Vest')
        m=s.mags('Vest',fb,(-.080,0,.080),1.205,.072,.135,.030,False)
        a=lay('Admin_pouch',fb,(.0,-.42,1.322),(1,0,0),(0,0,1),(.170,.062),ge,t=.012,edge=.006,stiff=.02); s.on('Vest',a,60,'spine_03'); s.on('Badge',lay('Name_tape',fb,(-.0,-.42,1.392),(1,0,0),(0,0,1),(.120,.026),cloth(('#2a2f2b',),seams=True),t=.003,edge=.0015,stiff=.01),24,'spine_03')
        r=lay('Radio_pouch',cb,(.165,-.130,1.225),(.75,.66,0),(0,0,1),(.066,.120),ge,t=.036,edge=.010,stiff=.03,power=3); s.on('Vest',r,90,'spine_03'); q=verts(r); m_=q.mean(0); hi=q[:,2].max(); s.on('Vest',rod('Radio',(m_[0],m_[1],hi-.02),(m_[0],m_[1],hi+.042),.020,polymer('#141617')),60,'spine_03')
        h=lay('Back_pack',kb,(0,.46,1.330),(-1,0,0),(0,0,1),(.180,.200),ge,t=.044,edge=.018,stiff=.03,round_=.030,power=2.6); s.on('Vest',h,120,'spine_03'); s.on('Badge',lay('Badge_back',tree(h),(0,.50,1.335),(-1,0,0),(0,0,1),(.130,.130),picture(BADGE+'badge_reef.png',.130,.130),t=.0035,edge=.002,stiff=.014,shape=cutout(BADGE+'badge_reef.png',.130,.130),step=.0020),150,'spine_03'); tk=tree(k); e1,n1=meet(tk,(-.044,.40,1.404),(0,-1,0)); e2,n2=meet(tk,(.044,.40,1.404),(0,-1,0)); m1,n3=meet(tk,(0,.40,1.418),(0,-1,0)); s.on('Vest',ribbon('Drag_handle',None,[tuple(e1-n1*.004-np.array([0,0,.022])),tuple(e1+n1*.004),tuple(m1+n3*.020+np.array([0,0,.012])),tuple(e2+n2*.004),tuple(e2-n2*.004-np.array([0,0,.022]))],.024,web(s.pal['webc']),t=.006,steps=34,hint=(0,1,.15)),44,'spine_03'); [s.on('Vest',lay('Handle_patch',tk,(e*.044,.40,1.392),(-1,0,0),(0,0,1),(.034,.030),ge,t=.0085,edge=.003,stiff=.012),20,'spine_03') for e in(-1,1)]
    def join_bv(s,os,sh):
        v=[];f=[]
        for o in os+[sh]:
            k=len(v); q=verts(o); r=attr(o,'rest',vec=True); ok=(np.abs(r[:,0])<.18) if o is sh else np.ones(len(q),bool); v+=[V(x) for x in q]; f+=[tuple(i+k for i in p) for p in polys(o) if all(ok[i] for i in p)]
        return BVHTree.FromPolygons(v,f)
    def rig_(s):
        ge=nylon(s.pal['gear']); we=web(s.pal['webc'],every=.05); b=s.bv(s.sh,keep=lambda r:(np.abs(r[:,0])<.19)&(r[:,2]>.90)); o=ring('Rig_band',b,(0,0,1.180),(0,0,1),.120,ge,t=.008,radius=.34,gap=.002,even=5,rows=15); s.on('Vest',o,260,'spine_02'); cb=tree(o); mg=s.mags('Vest',cb,(-.114,-.038,.038,.114),1.170,.070,.165,.036,True,'spine_02')
        al=s.join_bv([o],s.sh)
        for e in(1,-1):
            s.on('Vest',ribbon('Rig_strap',al,[(e*.080,-.21,1.235),(e*.098,-.20,1.34),(e*.108,-.15,1.445),(e*.108,-.05,1.525),(e*.095,.06,1.515),(e*.060,.14,1.42),(e*.018,.17,1.33)],.046,ge,t=.010,gap=.002,steps=70,cling=.10,even=3),150,'spine_03'); s.on('Vest',ribbon('Rig_web',al,[(e*.080,-.22,1.235),(e*.098,-.21,1.34),(e*.108,-.16,1.445),(e*.108,-.05,1.54),(e*.095,.07,1.53),(e*.060,.15,1.42)],.022,we,t=.004,gap=.011,steps=60,cling=.10,even=3),64,'spine_03')
            s.on('Vest',lay('Rig_buckle',tree(s.parts['Vest'][-1]),(e*.103,-.36,1.385),(1,0,0),(0,0,1),(.036,.034),polymer('#121212'),t=.008,edge=.003,stiff=.01),24,'spine_03')
        s.on('Vest',ribbon('Rig_spine',al,[(0,.17,1.345),(0,.17,1.28),(0,.17,1.215)],.046,ge,t=.010,gap=.002,steps=30,cling=.12),50,'spine_03'); pn=lay('Rig_back',s.bv(s.sh,keep=s.torso),(0,.40,1.345),(-1,0,0),(0,0,1),(.158,.166),ge,t=.026,edge=.010,stiff=.060,round_=.022,power=3); s.on('Vest',pn,90,'spine_03')
        r=lay('Radio_pouch',al,(.098,-.18,1.330),(1,.2,0),(0,0,1),(.056,.092),ge,t=.030,edge=.009,stiff=.02,power=3); s.on('Vest',r,80,'spine_03'); s.on('Vest',rod('Radio',(.098,-.222,1.355),(.098,-.218,1.402),.017,polymer('#141617')),50,'spine_03'); s.on('Vest',rod('Antenna',(.106,-.214,1.40),(.124,-.186,1.53),.0034,polymer('#0d0e0e')),24,'spine_03')
        s.on('Badge',lay('Badge_back',tree(pn),(0,.46,1.345),(-1,0,0),(0,0,1),(.128,.128),picture(BADGE+'badge_ember.png',.128,.128),t=.0035,edge=.002,stiff=.020,shape=cutout(BADGE+'badge_ember.png',.128,.128),step=.0020),160,'spine_03')
    def all(s):
        s.shirt(); s.trousers(); s.boots(); s.gloves(); s.belt(); s.knife(); s.pads()
        if s.first: s.balaclava()
        if s.E: s.rig_(); s.scarf(); s.first or s.mask(); s.helmet_ember()
        else: s.carrier(); s.helmet_reef(); s.headset(); s.goggles_up() if s.first else s.goggles(); s.first and s.elbows()
        s.band()
def loose(d,limit=.0025):
    """pieces that hang in the air: they touch nothing, or only other pieces that touch nothing"""
    os=[(q,o) for q,l in d.parts.items() for o in l if q!='Head']; tr=[tree(o) for _,o in os]; ground=tree(d.solid,*[o for o in d.parts['Head'] if o.name.startswith('Head_face')]); fast=set()
    pts=[]
    for _,o in os: v=verts(o); pts.append(v[np.random.default_rng(1).choice(len(v),min(len(v),700),replace=False)])
    box=[(p.min(0)-.01,p.max(0)+.01) for p in pts]; near=lambda p,b:any((lambda h:h[0] is not None and (h[3]<limit or (V(x)-h[0]).dot(h[1])<-.5*h[3]))(b.find_nearest(V(x),.03)) for x in p)   # close enough, or sunk into the other
    for i,(q,o) in enumerate(os):
        if q in('Uniform','Trousers','Gloves') and len(o.data.vertices)>20000 or near(pts[i],ground) or o.name.startswith(('Boot','Sole','Helmet_shell','Helm_pot','Tern_')): fast.add(i)
    grew=True
    while grew:
        grew=False
        for i in range(len(os)):
            if i in fast: continue
            for j in list(fast):
                if (box[i][0]<box[j][1]).all() and (box[j][0]<box[i][1]).all() and (near(pts[i],tr[j]) or near(pts[j],tr[i])): fast.add(i); grew=True; break
    return [(os[i][0],os[i][1].name) for i in range(len(os)) if i not in fast]
def rod(n,a,b,r,ma,seg=14):
    a,b=np.array(a,float),np.array(b,float); d=L_(b-a); u=L_(np.cross(d,(0,.3,1) if abs(d[2])<.9 else (1,0,0))); w=np.cross(d,u); g=np.linspace(0,2*np.pi,seg,endpoint=False); v=[a]; 
    for c,k in((a,.75),(a+d*r*.3,1),(b-d*r*.3,1),(b,.75)): v+=[c+(u*math.cos(x)+w*math.sin(x))*r*k for x in g]
    v.append(b); f=[(0,1+(i+1)%seg,1+i) for i in range(seg)]+[(1+j*seg+i,1+j*seg+(i+1)%seg,1+(j+1)*seg+(i+1)%seg,1+(j+1)*seg+i) for j in range(3) for i in range(seg)]+[(1+4*seg,1+3*seg+i,1+3*seg+(i+1)%seg) for i in range(seg)]; o=mesh(n,v,f,ma); attr(o,'rest',np.array(v),vec=True); return o
def tube_along(n,pts,r,ma,seg=8):
    P=np.array(pts); T=unit(np.gradient(P,axis=0)); up=np.array([0,0,1.]); S_=unit(np.cross(T,up)); N_=np.cross(S_,T); g=np.linspace(0,2*np.pi,seg,endpoint=False); v=(P[:,None]+(S_[:,None]*np.cos(g)[None,:,None]+N_[:,None]*np.sin(g)[None,:,None])*r).reshape(-1,3); o=mesh(n,v,grid_faces(len(P),seg,True),ma); attr(o,'rest',v,vec=True); attr(o,'hem',np.full(len(v),0.)); return o
def mesh_ball(n,c,r,ma): o=ball(n,c,r,ma); return apply(o)
WEAPON=dict(ember=('ironhorn',.27),reef=('swiftlet',.165))
def person(team,dress=True):
    """everything of one character, in the pose the game starts from"""
    L=LOOKS[team]; p=Person(L['race'],L['shape']); w,fore=WEAPON[SIDE[team]]; pre=set(bpy.data.objects); hold(p,w,(-.075,-.315,1.235),(.30,-.93,-.16),fore=fore,hd=(3,0,-4)); gun=[o for o in set(bpy.data.objects)-pre if o.type=='MESH' and not o.hide_render]; p.posed(); d=Dress(p,team); d.gun=gun; hs=head(p,L['look']); clipneck(hs[0]); clipneck(bpy.data.objects[hs[0]['low']]); [d.add('Head',o) for o in hs]
    for o,n in zip(hs,[6200]+[0]*9): o['tri']=n
    if dress: d.all()
    return p,d
def clipneck(o):
    r=attr(o,'rest',vec=True); g=[(v.name,v.index) for v in o.vertex_groups]; W_=np.zeros((len(r),len(g))); 
    for v in o.data.vertices:
        for q in v.groups: W_[v.index,q.group]=q.weight
    for i,(n,_) in enumerate(g): attr(o,'g%d'%i,W_[:,i])
    if not o.data.attributes.get('paint'): colour(o,np.ones((len(r),3)))
    pc=np.empty(len(r)*4); o.data.attributes['paint'].data.foreach_get('color',pc); pc=pc.reshape(-1,4)[:,:3]; [attr(o,'c%d'%i,pc[:,i]) for i in range(3)]; clip(o,r[:,2]-1.475+.9*(np.abs(r[:,0])-.09).clip(0)*-1); colour(o,np.stack([attr(o,'c%d'%i) for i in range(3)],1)); o.vertex_groups.clear()
    for i,(n,_) in enumerate(g):
        a=attr(o,'g%d'%i); q=np.nonzero(a>.005)[0]
        if len(q):
            vg=o.vertex_groups.new(name=n)
            for j in q: vg.add([int(j)],float(a[j]),'REPLACE')
