"""The badges of the two units, sculpted and rendered: own work, nothing is copied.
Usage: python3 badges.py ember|reef [-q]      -> design/badges/badge_*.png (with its shield) and head_*.png (alone)"""
from gear import *
OUT_=HERE.parents[1]/'design'/'badges'; OUT_.mkdir(parents=True,exist_ok=True); Q='-q' in sys.argv; STEP=.013 if Q else .0075
def ell(X,c,r): q=(X-np.array(c))/np.array(r); k=np.linalg.norm(q,axis=-1); return (k-1)*k/(np.linalg.norm(q/np.array(r),axis=-1)+1e-6)
def chain(X,pts,k=.0):
    out=None
    for (a,ra),(b,rb) in zip(pts[:-1],pts[1:]): f=capsule(X,a,b,ra,rb); out=f if out is None else np.minimum(out,f)
    return out
def carve(a,b,k): return -smin(-a,b,k)
def part_(n,f,lo,hi,ma,step=None,relaxed=2): return solid(n,lambda X:f(X.astype(np.float32)),lo,hi,ma,step or STEP,relaxed)
def fang(n,pts,ma): # a smooth tooth through points with their radii
    from scipy.interpolate import PchipInterpolator
    P=np.array([p for p,_ in pts],float); r=np.array([q for _,q in pts]); k=np.linspace(0,1,len(P)); t=np.linspace(0,1,26); c=PchipInterpolator(k,P)(t); rr=PchipInterpolator(k,r)(t); T=unit(np.gradient(c,axis=0)); u=unit(np.cross(T,[.3,.9,.2])); w=np.cross(T,u); g=np.linspace(0,2*np.pi,20,endpoint=False); v=(c[:,None]+(u[:,None]*np.cos(g)[None,:,None]+w[:,None]*np.sin(g)[None,:,None])*rr[:,None,None]).reshape(-1,3); v=np.r_[v,[c[-1]+T[-1]*rr[-1]*.6]]; f=[x[::-1] for x in grid_faces(26,20,True)]+[(25*20+(i+1)%20,25*20+i,26*20) for i in range(20)]; o=mesh(n,v,f,ma); attr(o,'up',np.r_[np.repeat(t,20),[1.]]); return o
def bone_mat():
    n=P_('bone'); r=n.co; pt=n.n('NewGeometry').outputs['Pointiness']; ao=n.n('AmbientOcclusion',samples=8); ao.inputs['Distance'].default_value=.22; c=n.mix(n.ramp(n.noise(3.2,8,.7,vec=r),(.32,0.),(.72,1.)),'#bfa678','#7d5f3a'); c=n.mix(n.ramp(n.noise(14,8,.75,vec=r),(.52,0.),(.74,.7)),c,'#5a3f24'); c=n.mix(n.ramp(ao.outputs[1],(.30,1.),(.92,0.)),c,'#1d100a'); c=n.mix(n.ramp(pt,(.52,0.),(.60,.6)),c,'#efe2c2')
    v=n.n('TexVoronoi',feature='DISTANCE_TO_EDGE'); d=n.n('VectorMath',operation='ADD'); nz=n.n('TexNoise'); n.l(r,nz.inputs[0]); nz.inputs['Scale'].default_value=5.; n.l(r,d.inputs[0]); n.l(nz.outputs['Color'],d.inputs[1]); n.l(d.outputs[0],v.inputs['Vector']); v.inputs['Scale'].default_value=2.6; crack=n.math('MULTIPLY',n.ramp(v.outputs[0],(0.,1.),(.007,0.)),n.ramp(n.noise(2.4,3,vec=r),(.50,0.),(.60,1.))); c=n.mix(crack,c,'#120a06')
    nm=n.bump(n.noise(9,8,.72,vec=r),.45,.05); nm=n.bump(n.noise(60,6,.7,vec=r),.35,.012,nm); nm=n.bump(n.math('MULTIPLY',crack,-1.),1.,.03,nm); m=n.out(c,n.ramp(n.noise(20,5,vec=r),(.3,.42),(.7,.68)),0.,nm); n.b.inputs['Subsurface Weight'].default_value=.08; n.b.inputs['Subsurface Radius'].default_value=(.05,.03,.015); return m
def tooth_mat(root='#5b3a1c',tip='#efe3c6'):
    n=P_('tooth'); c=n.ramp(n.attr('up'),(0.,root),(.38,'#c9ae7c'),(.8,tip)); c=n.mix(n.ramp(n.noise(11,6,.7,vec=n.co,stretch=(4,4,1)),(.5,0.),(.8,.5)),c,'#7c5c33'); return n.out(c,.24,0.,n.bump(n.noise(26,5,.6,vec=n.co,stretch=(5,5,.8)),.18,.01))
def border():
    P=[(0,1.12),(.36,1.02),(.62,.99),(.98,1.06),(1.02,.62),(.98,.10),(.82,-.44),(.50,-.86),(.0,-1.20)]; out=P+[(-x,y) for x,y in P[1:-1][::-1]]
    for _ in range(3): out=[q for a,b in zip(out,out[1:]+out[:1]) for q in((a[0]*.82+b[0]*.18,a[1]*.82+b[1]*.18),(a[0]*.18+b[0]*.82,a[1]*.18+b[1]*.82))]
    return outline(out,.02)
RIM=.135   # nothing may come closer to the outer edge than this: the raised rim stays free
def front(root,obs,s,at):
    """what stands in front of the plate, seen from the front"""
    R=np.array(root.rotation_euler.to_matrix()); v=np.concatenate([verts(o)@np.array(o.matrix_basis)[:3,:3].T+np.array(o.matrix_basis)[:3,3] for o in obs])@R.T*s+np.array(at); f=v[:,1]<.87-.16*(1-(v[:,0]/1.05).clip(-1,1)**2)+.02; return v[f][:,[0,2]]
def fit(root,obs):
    """the largest size at which the whole animal stays inside the rim"""
    from scipy.spatial import ConvexHull
    sd=border(); y=root.location[1]; best=None
    for s in np.arange(1.30,.40,-.02):
        p=front(root,obs,s,(0,y,0)); h=p[ConvexHull(p).vertices]; mid=(h.max(0)+h.min(0))/2
        for dx in np.arange(-.3,.31,.04):
            for dz in np.arange(-.5,.51,.04):
                q=h-mid+(dx,dz); k=sd(q[:,0],q[:,1]).min()
                if k>RIM and (best is None or k-.25*abs(dx)>best[0]): best=(k-.25*abs(dx),s,dx-mid[0],dz-mid[1])
        if best: break
    _,s,x,z=best; root.scale=(s,)*3; root.location=(x,y,z); p=front(root,obs,s,(x,y,z)); left=sd(p[:,0],p[:,1]).min(); print('FIT scale %.2f, nearest to the edge %.3f'%(s,left)); assert left>RIM-.02
def plate(face,rimc,rim_metal=1.):
    """a shield of forged metal with a raised rim and rivets"""
    sd=border(); N_=360 if Q else 620; a=np.linspace(-1.12,1.12,N_); B,A=np.meshgrid(np.linspace(-1.3,1.2,N_),a,indexing='ij'); f=sd(A,B); hz=.16*(1-(A/1.05)**2)*1.0; h=hz+.075*smooth01(0,.03,f)*(1-smooth01(.095,.12,f))-.0+.02*np.sin((f.clip(0,.1)/.1)*np.pi)*(f<.1)
    v=np.stack([A,.62-h,B],-1).reshape(-1,3); o=mesh('Shield',v,grid_faces(N_,N_),None); attr(o,'hem',f.ravel()); clip(o,f.ravel()); thick(o,.05,-1)
    n=P_('forged'); r=n.co; e=n.ramp(n.attr('hem'),(.112,0.),(.118,1.)); pt=n.n('NewGeometry').outputs['Pointiness']; base=n.mix(n.ramp(n.noise(5,8,.72,vec=r),(.35,0.),(.7,1.)),face[0],face[1]); rc=n.mix(n.ramp(n.noise(9,8,.7,vec=r),(.4,0.),(.72,1.)),rimc[0],rimc[1]); c=n.mix(e,rc,base); wear=n.ramp(pt,(.53,0.),(.60,.8)); c=n.mix(wear,c,'#c9bfa8'); scr=n.ramp(n.noise(3,2,.4,vec=r,stretch=(1,1,26),dist=2.),(.71,0.),(.73,.5)); c=n.mix(scr,c,'#8d8578'); m=n.out(c,n.ramp(n.noise(18,7,.7,vec=r),(.3,.28),(.75,.62)),n.mix(e,'#d0d0d0','#a0a0a0'),n.bump(n.noise(16,5,.6,vec=r),.35,.02,n.bump(n.noise(3.4,4,vec=r),.25,.06))); o.data.materials.append(m); riv=P_('rivet').out(rimc[0],.35,1.)
    for i,(x,y) in enumerate([(0,1.03),(.60,.92),(.92,.98),(.955,.36),(.86,-.22),(.60,-.68),(.0,-1.10)]):
        for s in((1,-1) if x else (1,)): q=ball('Rivet',(s*x,.62-.16*(1-(x/1.05)**2)-.080,y),(.026,.02,.026),riv)
    return o
def tiger():
    S_=lambda X:np.concatenate([np.abs(X[...,:1]),X[...,1:]],-1); bo=bone_mat()
    def skull(X):
        X=S_(X); a=ell(X,(0,.38,.17),(.31,.46,.20)); a=smin(a,ell(X,(0,-.04,.20),(.285,.34,.185)),.09); a=smin(a,capsule(X,(.03,-.20,.285),(.27,-.20,.245),.050,.055),.06); a=smin(a,ell(X,(0,-.40,-.06),(.185,.42,.215)),.12); a=smin(a,ell(X,(.105,-.62,-.17),(.115,.17,.13)),.06); a=smin(a,capsule(X,(.0,.02,.375),(0,.66,.32),.016,.040),.07)
        z=chain(X,[((.20,-.36,-.06),.095),((.36,-.24,-.11),.092),((.50,-.08,-.10),.085),((.585,.12,-.03),.070),((.54,.34,.05),.060),((.36,.46,.08),.06)]); a=smin(a,z,.05); a=smin(a,chain(X,[((.20,-.20,.27),.062),((.34,-.16,.225),.050),((.455,-.10,.130),.030)]),.05); a=smin(a,chain(X,[((.44,-.15,-.06),.055),((.475,-.10,.075),.034)]),.04)
        eye=ell(X,(.270,-.26,.070),(.128,.27,.105)); eye=np.maximum(eye,(X[...,2]-.125-.32*(X[...,0]-.25))); a=carve(a,eye,.022); a=carve(a,ell(X,(.30,.06,.02),(.13,.20,.16)),.05)   # sockets that look angry, open towards the temples
        nose=np.minimum(ell(X,(.052,-.80,.005),(.062,.20,.105)),ell(X,(.0,-.84,-.045),(.075,.14,.05))); a=carve(a,nose,.018); a=carve(a,ell(X,(.185,-.44,-.045),(.022,.05,.018)),.01); a=np.maximum(a,-(X[...,2]+.36-.10*np.abs(X[...,1]+.4))); mouth=ell(X,(0,-.30,-.42),(.15,.44,.13)); return carve(a,mouth,.03)
    def jaw(X):
        X=S_(X); a=chain(X,[((.055,-.60,-.80),.095),((.15,-.46,-.79),.085),((.27,-.16,-.70),.080),((.36,.12,-.52),.080),((.42,.22,-.22),.055)]); a=smin(a,ell(X,(0,-.62,-.82),(.13,.085,.10)),.05); a=smin(a,ell(X,(.105,-.64,-.72),(.075,.08,.08)),.03); return a
    part_('Skull',skull,(-.64,-.86,-.44),(.64,.84,.68),bo); part_('Jaw',jaw,(-.52,-.75,-.95),(.52,.33,-.12),bo); t=tooth_mat()
    for s in(1,-1):
        fang('Fang',[((s*.135,-.66,-.18),.070),((s*.158,-.735,-.33),.068),((s*.165,-.745,-.50),.046),((s*.150,-.70,-.665),.008)],t); fang('Fang2',[((s*.100,-.64,-.70),.056),((s*.112,-.700,-.60),.054),((s*.118,-.715,-.47),.036),((s*.108,-.685,-.345),.007)],t)
        for i,(x,l) in enumerate(((.022,.075),(.060,.080),(.094,.095))): fang('Cut',[((s*x,-.755+.35*x,-.26),.021),((s*x,-.785+.35*x,-.31),.021),((s*x,-.775+.35*x,-.28-l),.008)],t); fang('Cut2',[((s*x*.78,-.685+.3*x,-.73),.017),((s*x*.78,-.705+.3*x,-.70),.017),((s*x*.78,-.70+.3*x,-.645),.007)],t)
        for y,h,r in((-.46,.12,.042),(-.33,.16,.055),(-.17,.15,.058)): fang('Molar',[((s*(.165+.16*(y+.5)),y,-.20),r),((s*(.175+.16*(y+.5)),y,-.30),r*.95),((s*(.175+.16*(y+.5)),y,-.24-h),.010)],t); fang('Molar2',[((s*(.150+.24*(y+.5)),y,-.76),r*.9),((s*(.150+.24*(y+.5)),y,-.68),r*.85),((s*(.150+.24*(y+.5)),y,-.76+h),.010)],t)
        n=P_('coal'); hot=n.ramp(n.noise(7,6,.7,vec=n.co),(.40,'#1a0502'),(.55,'#d42a04'),(.72,'#ff8a1c')); n.out('#120503',.9,0.); n.l(hot,n.b.inputs['Emission Color']); n.b.inputs['Emission Strength'].default_value=2.6; o=ball('Coal',(s*.262,-.155,.060),(.062,.05,.050),n.m); l=bpy.data.lights.new('glow','POINT'); l.energy=1.5; l.color=(1,.30,.06); l.shadow_soft_size=.05; q=bpy.data.objects.new('glow',l); bpy.context.scene.collection.objects.link(q); q.location=(s*.262,-.25,.065)
    return [o for o in bpy.data.objects if o.type=='MESH']
def reptile():
    n=P_('scales'); r=n.co; big=n.n('TexVoronoi',feature='DISTANCE_TO_EDGE'); w=n.n('VectorMath',operation='ADD'); q=n.n('TexNoise'); n.l(r,q.inputs[0]); q.inputs['Scale'].default_value=3.; sc=n.n('VectorMath',operation='SCALE'); n.l(q.outputs['Color'],sc.inputs[0]); sc.inputs['Scale'].default_value=.10; n.l(r,w.inputs[0]); n.l(sc.outputs[0],w.inputs[1]); n.l(w.outputs[0],big.inputs['Vector']); big.inputs['Scale'].default_value=15.; cell=n.ramp(big.outputs[0],(0.,0.),(.035,.72),(.14,1.)); col=n.n('TexVoronoi'); n.l(w.outputs[0],col.inputs['Vector']); col.inputs['Scale'].default_value=15.; bw=n.n('SeparateColor'); n.l(col.outputs[1],bw.inputs[0]); small=n.n('TexVoronoi',feature='DISTANCE_TO_EDGE'); n.l(r,small.inputs['Vector']); small.inputs['Scale'].default_value=36.
    c=n.mix(bw.outputs[0],'#3b4428','#6a693f'); c=n.mix(n.ramp(n.noise(4,7,.7,vec=r),(.42,0.),(.64,.85)),c,'#1f2a1e'); c=n.mix(n.ramp(cell,(0.,.25),(.75,1.)),'#10140c',c); ao=n.n('AmbientOcclusion',samples=6); ao.inputs['Distance'].default_value=.15; c=n.mix(n.ramp(ao.outputs[1],(.2,.9),(.8,0.)),c,'#080a07'); belly=n.attr('pale'); c=n.mix(belly,c,n.mix(n.noise(9,5,vec=r),'#b89a62','#8a7547')); fl=n.attr('flesh'); c=n.mix(fl,c,n.mix(n.ramp(n.noise(6,6,.7,vec=r),(.35,0.),(.7,1.)),'#c98a72','#8f4a3c'))
    nm=n.bump(cell,.75,.020); nm=n.bump(n.ramp(small.outputs[0],(0.,0.),(.10,1.)),.35,.007,nm); nm=n.bump(n.noise(40,5,.7,vec=r),.25,.008,nm); sm=n.bump(n.noise(16,5,.6,vec=r),.30,.02); mixn=n.n('Mix',data_type='VECTOR'); n.l(fl,mixn.inputs[0]); n.l(nm,mixn.inputs[4]); n.l(sm,mixn.inputs[5]); m=n.out(c,n.ramp(n.noise(14,6,vec=r),(.3,.22),(.75,.50)),0.,mixn.outputs[1]); n.b.inputs['Coat Weight'].default_value=.45; n.b.inputs['Coat Roughness'].default_value=.12; return m
def crocodile():
    """snout towards -x; the jaws turn on a hinge at the back of the head"""
    from scipy.interpolate import PchipInterpolator as Pc
    ma=reptile(); hinge=np.array([.52,0,.02]); U=math.radians(25); D_=math.radians(-17); xs=[-1.02,-.96,-.86,-.74,-.60,-.42,-.20,.05,.30,.52,.80]; wu=Pc(xs,[.03,.115,.150,.135,.165,.205,.235,.300,.365,.380,.36]); hu=Pc(xs,[.03,.085,.120,.105,.110,.125,.150,.200,.250,.250,.24]); wl=Pc(xs,[.02,.095,.125,.115,.140,.180,.215,.280,.345,.365,.34]); hl=Pc(xs,[.02,.060,.085,.085,.090,.105,.130,.165,.200,.220,.22])
    def half(X,w,h,sgn):
        x=X[...,0].clip(-1.02,.8); a,b=w(x),h(x); y=X[...,1]; z=X[...,2]*sgn; k=(np.abs(y/a)**2.4+np.abs(z/b)**2.4)**(1/2.4); f=(k-1)*np.minimum(a,b); f=np.maximum(f,-z-.012); return np.maximum(f,np.maximum(-1.0-X[...,0],X[...,0]-.70))
    S_=lambda X:np.stack([X[...,0],np.abs(X[...,1]),X[...,2]],-1)
    def upper(X):
        X=S_(X); a=half(X,wu,hu,1); a=smin(a,ell(X,(-.86,.045,.115),(.085,.055,.055)),.04); a=carve(a,ell(X,(-.875,.045,.165),(.028,.017,.030)),.012); a=smin(a,ell(X,(.17,.200,.225),(.165,.095,.115)),.05); a=smin(a,capsule(X,(.03,.150,.285),(.36,.235,.330),.030,.045),.04); a=carve(a,ell(X,(.135,.300,.245),(.088,.062,.052)),.012); a=smin(a,ell(X,(.40,.10,.25),(.24,.20,.07)),.05); a=smin(a,capsule(X,(-.62,.03,.115),(.02,.085,.215),.018,.026),.05)
        for i in range(5): a=smin(a,ell(X,(-.52+.13*i,.165+.022*i,.070+.018*i),(.040,.028,.040)),.035)
        return a-.010*np.cos(X[...,0]*42)*np.exp(-((X[...,2]-.01)/.05)**2)*(X[...,1]>.08)
    def lower(X):
        X=S_(X); a=half(X,wl,hl,-1); a=smin(a,ell(X,(.30,.27,-.09),(.24,.10,.12)),.06); return a-.008*np.cos(X[...,0]*42+2)*np.exp(-((X[...,2]+.01)/.05)**2)*(X[...,1]>.08)
    path=[((.50,0,.03),.325),((.74,.06,.02),.335),((.96,.34,-.02),.340),((1.16,.80,-.06),.350),((1.36,1.30,-.10),.350)]   # it turns away and comes out of the shield
    def neck(X):
        a=None
        for (p,r),(q,s_) in zip(path[:-1],path[1:]): f=capsule(X,p,q,r,s_); a=f if a is None else smin(a,f,.08)
        return a
    def turn(o,a,h=hinge): v=verts(o); R=np.array([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]]); put(o,(v-h)@R.T+h); return o
    up=part_('Upper',upper,(-1.06,-.46,-.05),(.74,.46,.40),ma); v=verts(up); n=norms(up); attr(up,'flesh',smooth01(-.55,-.85,n[:,2])*smooth01(.012,-.006,v[:,2])); attr(up,'pale',.55*smooth01(.07,.0,v[:,2])*smooth01(-.6,-.2,n[:,2])); turn(up,U)
    lw=part_('Lower',lower,(-1.06,-.46,-.32),(.74,.46,.05),ma); v=verts(lw); n=norms(lw); attr(lw,'flesh',smooth01(.55,.85,n[:,2])*smooth01(-.012,.006,v[:,2])); attr(lw,'pale',smooth01(-.02,-.10,v[:,2])*.85); turn(lw,D_)
    nk=part_('Neck',neck,(.14,-.42,-.50),(1.75,1.68,.42),ma,STEP*1.3); v=verts(nk); attr(nk,'flesh',np.zeros(len(v))); attr(nk,'pale',smooth01(-.12,-.34,v[:,2])*.85)
    fl=P_('throat'); fl.out(fl.mix(fl.noise(7,6,vec=fl.co),'#8f3f33','#5a1d18'),.20,0.,fl.bump(fl.noise(12,5,vec=fl.co),.4,.03)); part_('Throat',lambda X:ell(X,(.47,0,.0),(.13,.26,.24)),(.30,-.3,-.3),(.64,.3,.3),fl.m,STEP*1.6); tg=part_('Tongue',lambda X:np.maximum(ell(X,(.02,0,.0),(.46,.135,.045)),-X[...,2]-.03),(-.5,-.2,-.05),(.5,.2,.08),fl.m,STEP*1.4); turn(tg,D_)
    # plates on the neck
    pp=Pc([0,1,2,3,4],np.array([p for p,_ in path])); 
    for i in range(9):
        u_=.42+.30*i; c0=pp(u_); T_=L_(pp(u_+.05)-pp(u_-.05)); S2=L_(np.cross([0,0,1],T_)); U2=np.cross(T_,S2); rr=.328+.006*u_
        for a in(-.78,-.27,.27,.78):
            o=part_('Scute',lambda X:smin(ell(X,(0,0,0),(.075,.062,.040)),capsule(X,(-.045,0,.020),(.055,0,.075),.012,.007),.03),(-.09,-.08,-.05),(.09,.08,.10),ma,STEP*.8); attr(o,'flesh',np.zeros(len(o.data.vertices))); attr(o,'pale',np.zeros(len(o.data.vertices))); v=verts(o); out=U2*math.cos(a)+S2*math.sin(a); side=S2*math.cos(a)-U2*math.sin(a); put(o,c0+out*rr*.985+v[:,:1]*T_+v[:,1:2]*side+v[:,2:]*out)
    t=tooth_mat('#7a5a34','#f0e8d2'); rg=random.Random(6); lens=[.10,.075,.16,.17,.085,.075,.10,.13,.18,.12,.09,.08,.075,.07,.06]
    for s in(1,-1):
        for i,l in enumerate(lens):
            x=-.955+i*.092; y=float(wu(x))*.90 if x>-1 else .05; l*=.95+.2*rg.random(); turn(fang('Tooth',[((x,s*y,.03),l*.24),((x-.004,s*(y+.010),-.03),l*.23),((x+.004,s*(y+.016),-.03-l*.55),l*.14),((x+.018,s*(y+.008),-.03-l),l*.018)],t),U)
        for i,l in enumerate([.12,.075,.09,.17,.10,.075,.08,.09,.10,.13,.11,.085,.07,.065]):
            x=-.925+i*.092; y=float(wl(x))*.86; l*=.95+.2*rg.random(); turn(fang('Tooth',[((x,s*y,-.03),l*.24),((x-.004,s*(y+.004),.02),l*.23),((x+.002,s*(y+.004),.02+l*.55),l*.14),((x+.014,s*(y-.004),.02+l),l*.018)],t),D_)
        c=np.array([.135,s*.232,.246]); rr=.082; vs=[];cs=[]
        for i in range(41):
            for j in range(64):
                a,b=math.pi*i/40,2*math.pi*j/64; d=np.array([math.sin(a)*math.cos(b),s*math.cos(a),math.sin(a)*math.sin(b)]); vs.append(c+d*rr); p,q=d[0]*.9+.05,d[2]; ra=math.hypot(p,q); slit=abs(p)<.075*(1-(q/.62)**2 if abs(q)<.62 else 0); col=lin('#d9a520')*(1.15-.6*ra)+lin('#7a3d08')*(.4*(.5+.5*math.sin(math.atan2(q,p)*34))); cs.append(np.array([.002]*3) if slit else col*(1-.8*smooth01(.62,.80,ra)))
        m=P_('eye'); m.out(m.paint(),.03,0.); o=mesh('Eye',np.array(vs),[x[::-1] if s>0 else x for x in grid_faces(41,64,True)],m.m); colour(o,np.array(cs)); turn(o,U)
    return [o for o in bpy.data.objects if o.type=='MESH']
def shot(name,w,h,sm): s=bpy.context.scene; s.cycles.samples=sm; s.view_settings.look='AgX - High Contrast'; render(str(OUT_/name),w,h,True,sm)
def badge(team):
    rscene(); obs=tiger() if team=='ember' else crocodile(); root=bpy.data.objects.new('root',None); bpy.context.scene.collection.objects.link(root)
    for o in list(bpy.data.objects):
        if o is not root and o.parent is None: o.parent=root
    if team=='ember': root.rotation_euler=(math.radians(9),0,math.radians(-7)); root.scale=(1.16,)*3; root.location=(.0,-.15,.17)
    else: root.rotation_euler=(math.radians(12),math.radians(-5),math.radians(47)); root.scale=(1.12,)*3; root.location=(.02,-.30,.06)
    fit(root,[o for o in bpy.data.objects if o.type=='MESH'])
    world((.30,.36,.42),.25); W1=(1,.62,.35) if team=='ember' else (1,.90,.72); W2=(1,.30,.10) if team=='ember' else (.30,.85,.80); light((-2.4,-3.0,3.2),(0,0,0),330,1.0,(1,.92,.82)); light((2.8,-1.4,.6),(0,0,0),130,.8,W2); light((-2.6,-.4,-1.2),(0,0,0),70,.8,W2); light((.4,-1.2,3.4),(0,0,.2),160,.5,W1)
    cam((0,-9,0),(0,0,-.03),1,ortho=2.52); n=420 if Q else 1024; k=32 if Q else 72
    if not Q: shot(f'head_{team}.png',n,n,k)
    sh=plate(('#1a1210','#3a221a'),('#6a5a4c','#2e2622')) if team=='ember' else plate(('#0e2426','#1d3f3e'),('#a5803c','#5a4320')); sh.location=(0,.25,0); [setattr(o,'location',(0,.25,0)) for o in bpy.data.objects if o.name.startswith('Rivet')]
    shot(f'badge_{team}.png',n,n,k); print('BADGE',team,flush=True)
if __name__=='__main__':
    for t in sys.argv[1:]:
        if t in('ember','reef'): badge(t)
