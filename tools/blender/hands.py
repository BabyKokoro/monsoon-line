"""Grips: closes a real hand around each weapon part until the glove touches it, and writes the result for the game.
Usage: python3 hands.py [-p] [names] [+keys]      -p: pictures of each grip in /tmp/h      +bolt: only this grip, the others and those of the body stay"""
from export_game import *
from progress_art import *
from mathutils.bvhtree import BVHTree
from scipy.optimize import minimize
EYE=V((-.02,-.02,1.690)); O=V((-.125,-.375,1.505)); AIM=(.035,-1,.015)
FING=('index','middle','ring','pinky'); GLOVE=.0034
CAP=dict(index=(80,95,62),middle=(82,98,65),ring=(82,98,65),pinky=(80,95,62))   # joints bend no further
def frame3(b,z): # columns x,y,z of a weapon frame whose -Y points along b and whose Z leans to z
    y=-V(b).normalized(); z=V(z); z=(z-y*z.dot(y)).normalized(); return M((y.cross(z),y,z)).transposed().to_4x4()
def place(n):
    if n=='tern': return aim(O+V((.030,-.150,.010)),(.030,-1,.030))
    if n=='knife': return M.Translation((-.150,-.430,1.515))@frame3((.34,-.66,.68),(-.30,.66,-.62))
    if n in('grenade','smoke','flash','decoy'): return M.Translation((-.150,-.430,1.545))@M.Rotation(math.radians(-14),4,'Y')@M.Rotation(math.radians(8),4,'X')
    if n=='charge': return M.Translation((-.020,-.440,1.475))@M.Rotation(math.radians(-34),4,'X')@M.Rotation(math.pi,4,'Z')   # the panel faces whoever carries it
    return aim(O,AIM)
# wrist, finger direction, palm direction in the frame of the weapon; which parts are held; which are only in the way
def G(side,w,f,n,on,**k): return dict(side=side,w=w,f=f,n=n,on=on,**k)
PG=dict(ironhorn=-.030,swiftlet=-.022,tern=-.024)
def pistol(name,z,**k): return G('r',(-.046,.127,z+.040),(.12,-.94,-.30),(1,.12,0),('_grip','_guard_a','_recv','_lower','_frame'),avoid=('_cover','_sel','_stock'),trigger=True,**k)
def under(y,on,f=(-.85,-.50,.08),**k): return G('l',(.080,y+.062,-.03),f,(-.20,.05,.97),on,cap={f:(46,98,65) for f in FING},rest={f:(16,42,30) for f in FING},**k)
def stockgrip(z=.030,p=-.55): return G('r',(-.052,.122,z),(.18,-.80,p),(1,.10,.12),('_stock','_guard_a','_receiver'),trigger=True)
MAGG=lambda w,on,**k:G('l',w,(-.22,-.95,-.12),(-1,.20,.05),on,**k)
SIDE=lambda s,k:G(s,(.150*k,-.090,-.022),(-.10*k,.97,-.10),(-k,-.06,.16),('_case','_strap','_buck'),thumb0=(30,-10,20,20),rest={f:(38,62,38) for f in FING})   # both short sides of the C4 in the hands, the thumbs on top
RING=lambda z:G('l',(.165,-.022,z-.026),(-1,.10,.06),(.05,1,.05),(),fixed=dict(index=(28,78,58),middle=(78,92,58),ring=(80,94,60),pinky=(78,92,58)),thumb0=(18,-10,25,30),through=(.030,0,z))
# The thin ring round the M67 is left out: its edge looked like an inside, and the palm was pushed 6 cm away from the grenade.
def body(names): return G('r',(-.050,.075,-.012),(.22,-.95,.10),(1,.15,.02),names)
HALF=dict(index=(45,60,30),middle=(50,65,35),ring=(56,68,38),pinky=(60,70,40))   # a hand half closed: the knob of a bolt between the index finger and the thumb, the back of the hand up
GRIPS=dict(
 ironhorn=dict(hold=pistol('ironhorn',-.030),fore=under(-.295,('_lowguard','_upguard','_ferrule')),mag=MAGG((.045,-.055,-.088),('_mag',),avoid=('_guard','_grip','_recv')),
   handle=G('r',(-.082,.030,.044),(.22,-.95,.10),(.96,.22,-.08),('_chg',),fixed=dict(index=(12,82,48),middle=(14,84,50),ring=(26,88,54),pinky=(34,86,52)),hook=(('index',2),('middle',2)),thumb0=(35,0,25,35),avoid=('_recv','_cover','_port'))),
 swiftlet=dict(hold=pistol('swiftlet',-.022,firm=dict(pinky=(.02,(-6,34,32)))),fore=under(-.250,('_hguard','_ctube','_barrel')),mag=MAGG((.042,-.050,-.092),('_mag','_mb'),avoid=('_well','_guard','_lower')),
   handle=G('l',(.078,-.140,.084),(-.22,-.95,.10),(-.96,.22,-.08),('_chg',),fixed=dict(index=(12,82,48),middle=(14,84,50),ring=(26,88,54),pinky=(34,86,52)),hook=(('index',2),('middle',2)),thumb0=(35,0,25,35),avoid=('_ctube','_hguard','_recv'))),
 bulkhead=dict(hold=stockgrip(.012,-.34),fore=under(-.295,('_pump','_rib','_tube','_barrel')),shell=G('l',(.052,.106,-.058),(-.25,-.95,.12),(-.55,0,.83),('Loose',),thumb_to=(.010,-.036,-.006),avoid=('_receiver','_guard_a','shell'),stay=True,rest={f:(8,20,12) if f in('index','middle') else (45,60,40) for f in FING})),
 heron=dict(hold=stockgrip(),fore=under(-.310,('_stock','_barrel'),f=(-.95,-.30,.06),firm=dict(index=(.01,(-6,34,30)))),mag=MAGG((.045,-.050,-.034),('_mag',),avoid=('_stock','_guard')),
   bolt=G('r',(-.096,.195,.042),(.26,-.96,-.04),(.94,.28,-.20),('_boltk','_bolth'),fixed=dict(index=(12,82,48),middle=(14,84,50),ring=(26,88,54),pinky=(34,86,52)),hook=(('index',2),('middle',2)),thumb0=(35,0,25,35),avoid=('_stock','_receiver','_boltb','_scope','_eye')),   # while loading
   knob=G('r',(-.1337,.1344,.0370),(.50,-.85,.10),(.70,.25,-.65),('_boltk','_bolth'),fixed=HALF,hook=(('index',2),),pad=True,thumb0=(20,0,20,25),thumb_to=(-.0555,.0764,.0359),thumb_along=(.66,-.50,-.25),avoid=('_stock','_receiver','_boltb','_scope','_eye'))),   # after a shot
 tern=dict(hold=G('r',(-.018,.110,-.037),(-.34,-.94,.30),(.94,-.34,0),('_grip','_guard_a','_frame'),avoid=('_slide',),trigger=True,thumb_to=(.014,-.018,.016),pad=True,thumb_along=(-.15,-1,-.14),thumb0=(0,0,8,8)),mag=G('l',(.052,.085,-.102),(-.25,-.95,.10),(-.97,.24,.05),('_clip',),avoid=('_grip',)),
   fore=G('l',(.066,.098,-.088),(-.62,-.78,.06),(-.30,.10,.95),('_clip',),avoid=('_grip','_guard_a'),over='hold',press=.0085,thumb_to=(.0165,-.004,-.020),pad=True,thumb_along=(-.1,-.8,.6),thumb0=(0,0,8,8),rest={f:(34,56,32) for f in FING}),slide=G('l',(.090,.030,.104),(-.97,-.22,-.02),(-.06,.05,-1),('_slide','_ser'),avoid=('_frame',))),
 charge=dict(hold=SIDE('r',1),fore=SIDE('l',-1),press=G('r',(.10,-.18,.13),(-.52,.82,-.24),(-.20,-.26,-.93),(),fixed=dict(index=(30,20,12),middle=(66,88,54),ring=(78,92,58),pinky=(80,90,58)),thumb0=(8,-6,30,44),through=(.058,-.024,.060))),
 knife=dict(hold=G('r',(-.028,.012,.078),(.06,-.10,-1),(1,.05,.04),('_handle','_g'))),
 **{k:dict(hold=body(('_body','_lever','_rim','_cage','_bar','_band')+(() if k=='grenade' else ('_seam',))),ring=RING(z)) for k,z in(('grenade',.050),('smoke',.076),('flash',.068),('decoy',.070))})
class Hands:
    def __init__(s):
        s.m=Man(); s.arm=s.m.arm; s.pb=s.arm.pose.bones; B=s.arm.data.bones; s.rest={b.name:np.array(b.matrix_local) for b in B}; v=s.m.v; s.pts={}
        best={}
        for g,l in s.m.W.items():
            for i,w in l:
                if w>best.get(i,(0,))[0]: best[i]=(w,g)
        body_={i for q in s.m.body for i in q}
        for i,(w,g) in best.items():
            if i in body_ and g.split('_')[0] in FING+('thumb','hand'): s.pts.setdefault(g,[]).append(i)
        # the glove is a little thicker than the skin: push the points out from the bone
        nr=np.zeros_like(v); 
        for q in s.m.body:
            a=v[q]; n=np.cross(a[2]-a[0],a[-1]-a[1]); nr[q]+=n
        nr/=np.linalg.norm(nr,axis=1)[:,None]+1e-12
        for g,i in s.pts.items(): p=v[i]+nr[i]*GLOVE; s.pts[g]=np.c_[p,np.ones(len(p))]@np.linalg.inv(s.rest[g]).T
    def flat(s,side,w,f,n):
        """the open hand: every bone as a matrix"""
        for b in s.pb: b.matrix_basis=M()
        far=((-.45,-.35,1.2),(0,-1,0),(1,0,0),(-.8,.35,-.7)); me=(tuple(w),tuple(f),tuple(n),(-.8,.35,-.7) if side=='r' else (.5,.2,-1)); other=((.45,-.35,1.2),(0,-1,0),(-1,0,0),(.5,.2,-1))
        z=dict(all=(0,0,0),thumb=[('n',0),('n',0),('n',0)]); pose(s.arm,me if side=='r' else far,me if side=='l' else other,dict(r=z,l=z)); bpy.context.view_layer.update()
        return {b.name:np.array(b.matrix) for b in s.pb if b.name.endswith('_'+side)}
def rotm(ax,deg,c):
    a=math.radians(deg); ax=np.asarray(ax)/np.linalg.norm(ax); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); R=np.eye(3)+math.sin(a)*K+(1-math.cos(a))*K@K; T=np.eye(4); T[:3,:3]=R; T[:3,3]=c-R@c; return T
class Solid:
    """signed distance to a set of closed parts"""
    def __init__(s,objs):
        dg=bpy.context.evaluated_depsgraph_get(); s.t=[]
        for o in objs:
            me=o.evaluated_get(dg).to_mesh(); vs=[o.matrix_world@x.co for x in me.vertices]; lo=np.min(vs,0); hi=np.max(vs,0); s.t.append((BVHTree.FromPolygons(vs,[tuple(p.vertices) for p in me.polygons]),lo,hi))
    def __call__(s,P,far=.05):
        out=np.full(len(P),far)
        for t,lo,hi in s.t:
            gap=np.linalg.norm(np.maximum(0,np.maximum(lo-P,P-hi)),axis=1)
            for i in np.nonzero(gap<out)[0]:
                loc,n,_,d=t.find_nearest(V(P[i]),far)
                if loc is not None:
                    if (V(P[i])-loc).dot(n)<0: d=-d
                    if d<out[i]: out[i]=d
        return out
def tf(A,p): return (p@A.T)[:,:3]
class Glove:
    """the other hand as something in the way: its points, a little thicker than they are apart"""
    def __init__(s,H,out):
        from scipy.spatial import cKDTree
        s.k=cKDTree(np.vstack([tf(out[b],H.pts[b]) for b in out if b in H.pts]))
    def __call__(s,P,far=.05): return np.minimum(far,s.k.query(P)[0]-.0042)
class Both:
    def __init__(s,*q): s.q=[a for a in q if a]
    def __call__(s,P,far=.05): return np.min([a(P,far) for a in s.q],0)
def solve(H,X,g,objs,name,other=None):
    side=g['side']; r=np.array(X.to_3x3()); f=V(r@np.array(g['f'])).normalized(); n=V(r@np.array(g['n'])); n=(n-f*n.dot(f)).normalized(); w=X@V(g['w'])
    mine=[o for o in objs if any(k in o.name for k in g['on'])]; way=mine+[o for o in objs if any(k in o.name for k in g.get('avoid',()))]
    A=H.flat(side,w,f,n); hand='hand_'+side; ax=np.array(n.cross(f))*-1; nn=np.array(n); ff=np.array(f); S=Solid(way) if way else None; T=Solid(mine) if mine else None
    if other: gl=(Firm if g.get('firm_hand') else Glove)(H,other); S=Both(S,gl); T=Both(T,gl)
    slid=0.
    if S and 'hook' not in g and not g.get('stay'):   # press the palm against the part
        P=tf(A[hand],H.pts[hand]); lo,hi=-.06,.05
        def deep(t): return np.min(S(P+nn*t))
        slid=g.get('slide',0.)
        for q in np.arange(lo,hi,.0015):
            if deep(q)<-g.get('press',.0015): slid=q; break
    slid=max(-.06,min(g.get('most',.05),slid)); mv=np.eye(4); mv[:3,3]=nn*slid; A={k:mv@a for k,a in A.items()}
    def chain(fi,ang,turn=0.):
        """matrices of one finger for three curls and a turn sideways"""
        C=np.eye(4); L=[]
        for j in range(3):
            b=f'{fi}_0{j+1}_{side}'; c=(C@A[b])[:3,3]; q=rotm(ax,ang[j],c)
            if j==0 and turn: q=q@rotm(nn,turn,c)
            C=q@C; L.append((b,C@A[b]))
        return L
    def gap(L,j,F): b,m_=L[j]; return np.min(F(tf(m_,H.pts[b]))) if F else 1.
    note={}
    if 'through' in g:   # the index finger goes through the ring
        L=dict(chain('index',g['fixed']['index'])); c=np.array(X@V(g['through'])); a_=L[f'index_02_{side}']; mv=np.eye(4); mv[:3,3]=c-(a_[:3,3]*.25+.75*L[f'index_03_{side}'][:3,3]); A={k:mv@a for k,a in A.items()}
    if 'hook' in g:
        hk=[f'{f_}_0{k}_{side}' for f_,k in g['hook']]; base={f_:chain(f_,g['fixed'][f_]) for f_ in FING}; al={hand:A[hand]}; [al.update(L) for L in base.values()]
        def cost(x):
            m_=np.eye(4); m_[:3,3]=x; c=0
            for b_,q in al.items(): d=S(tf(m_@q,H.pts[b_][::3])); c+=np.sum(np.minimum(d+.0008,0)**2)*2e5
            for b_ in hk: c+=3e4*max(0,np.min(T(tf(m_@al[b_],H.pts[b_])))+.0008)**2
            return c+40*float(x@x)
        x=minimize(cost,np.zeros(3),method='Nelder-Mead',options=dict(maxiter=300,xatol=1e-4,fatol=1e-6,initial_simplex=np.vstack([np.zeros(3),np.eye(3)*.012]))).x; mv=np.eye(4); mv[:3,3]=x; A={k:mv@a for k,a in A.items()}; note['hook moved mm']=[round(1000*float(q)) for q in x]
    out={hand:A[hand]}
    for fi in FING:
        cap=g.get('cap',CAP)[fi] if isinstance(g.get('cap',CAP),dict) else CAP[fi]; turn=g.get('turn',{}).get(fi,0.)
        if fi in g.get('fixed',{}): a=list(g['fixed'][fi])
        else:
            q0=np.array(g.get('rest',{}).get(fi,(30,45,30)),float); firm,q0=g.get('firm',{}).get(fi,(.0005,q0)); q0=np.array(q0,float);   # firm: this finger keeps close to a given bend
            names=[f'{fi}_0{k}_{side}' for k in(1,2,3)]; pads=[]
            for k,b in enumerate(names): q=H.pts[b]; d=(H.rest[b][:3,:3].T@H.rest[names[0]][:3,:3]) ; loc=tf(A[b],q); s_=(loc-loc.mean(0))@nn; pads.append(q[s_>np.percentile(s_,55)])
            wgt=(.25,.8,1.)
            def cost(x,full=False):
                L=chain(fi,x[:3],x[3]); c=0
                for k,(b,m_) in enumerate(L):
                    d=S(tf(m_,H.pts[b][::2])); c+=1.6e5*g.get('hard',1)*np.sum(np.minimum(d+.0010,0)**2)/len(d)*20
                    if T is not None: u=np.clip(T(tf(m_,pads[k][::2])),0,.035); c+=wgt[k]*1.5e4*(np.min(u)**2+.5*np.mean(u)**2)
                c+=firm*np.sum((x[:3]-q0)**2)+.006*x[3]**2+(.8*max(0,abs(x[3])-g['spread'])**2 if 'spread' in g else 0)+.8*sum(max(0,-14-x[k])**2+max(0,x[k]-cap[k])**2 for k in range(3))+.004*max(0,x[2]-x[1]*.95-8)**2
                return c
            best=min((minimize(cost,np.array(s0,float),method='Nelder-Mead',options=dict(maxiter=230,xatol=.4,fatol=1e-3,initial_simplex=np.array([s0]+[[s0[u]+(14 if u==w_ else 0)*(1 if u<3 else .4) for u in range(4)] for w_ in range(4)],float))) for s0 in((0,20,15,0),(25,50,30,0),(15,85,58,0),(60,75,45,0))),key=lambda q:q.fun); a=list(best.x[:3]); turn=best.x[3]
        if fi=='index' and g.get('trigger'):
            t=next(o for o in objs if o.name.endswith('_guard_t')); c=[t.matrix_world@v.co for v in t.data.vertices]; inv=X.inverted(); q=[inv@p for p in c]; y0=min(p.y for p in q); zs=[p.z for p in q]; goal=np.array(X@V((-.001,y0-.0005,min(zs)*.55+max(zs)*.45))); up=np.array(X.to_3x3()@V((0,0,1))); fw=np.array(X.to_3x3()@V((0,-1,0)))
            b3=f'index_03_{side}'; pad=H.pts[b3]; near=Solid([o for o in objs if any(k in o.name for k in('_guard_a','_recv','_lower','_frame','_receiver','_grip','_stock'))])
            L0=chain('index',(0,0,0)); m0=dict(L0)[b3]; loc=tf(m0,pad); k=np.argsort(-(loc@nn)+3*abs((loc-loc.mean(0))@ff))[:6]
            def cost(x):
                L=dict(chain('index',x[:3],x[3])); p=tf(L[b3],pad[k]).mean(0); d=p-goal; pen=0
                for b in L: q=near(tf(L[b],H.pts[b][::2])); pen+=np.sum(np.minimum(q+.001,0)**2)
                return 4e4*(d@d)+2e5*pen+.0006*((x[0]-10)**2+(x[1]-35)**2+(x[2]-28)**2)*.2+.002*x[3]**2+10*sum(max(0,-12-x[i])**2+max(0,x[i]-85)**2 for i in range(3))
            best=min((minimize(cost,s0,method='Nelder-Mead',options=dict(maxiter=260,xatol=.2,fatol=1e-4)) for s0 in((5,25,30,0),(-5,45,40,6),(15,15,15,-6))),key=lambda q:q.fun); a=list(best.x[:3]); turn=best.x[3]; L=dict(chain('index',a,turn)); note['trigger mm']=round(1000*float(np.linalg.norm(tf(L[b3],pad[k]).mean(0)-goal)),1)
        L=chain(fi,a,turn); out.update(L); note[fi]=[round(x) for x in a]+([round(1000*min(gap(L,j,T) for j in range(3)),1)] if T else [])
    # thumb: turned across the palm, then closed until its pad meets the part
    ts=[f'thumb_0{j}_{side}' for j in(1,2,3)]; d1=A[ts[0]][:3,1]; d2=A[ts[1]][:3,1]; d3=A[ts[2]][:3,1]; fx=np.cross(d1,nn); fx/=np.linalg.norm(fx); sg=1 if side=='r' else -1; up_=sg*np.cross(ff,nn); tn=ff if False else nn
    def hinge(j):   # the thumb bends towards its own pad: the thin way of the bone, on the side of the fingers
        q=H.pts[ts[j]]; D=A[ts[j]][:3,1]; Q=tf(A[ts[j]],q); Q=Q-Q.mean(0); Q=Q-np.outer(Q@D,D); w_,v_=np.linalg.eigh(Q.T@Q); pad=v_[:,1]; pad=pad*(-1 if pad@(sg*np.cross(ff,nn))>0 else 1); h=np.cross(D,pad); return h/np.linalg.norm(h)
    hx=[None,hinge(1),hinge(2)] if g.get('pad') else [None,fx,fx]
    def thumb(x):
        C=np.eye(4); L=[]
        for j in range(3):
            b=ts[j]; c=(C@A[b])[:3,3]
            q=(rotm(up_,sg*x[5],c) if len(x)>4 else np.eye(4))@rotm(ff,sg*x[0],c)@rotm(nn,sg*x[1],c)@rotm(d1,sg*(x[4] if len(x)>4 else 0.),c) if j==0 else rotm(C[:3,:3]@hx[j],x[j+1],c)
            C=q@C; L.append((b,C@A[b]))
        return L
    x0=np.array(g.get('thumb0',(20.,10.,15.,20.)),float); along=np.array(X.to_3x3()@V(g['thumb_along'])) if 'thumb_along' in g else None
    if along is not None: along/=np.linalg.norm(along); x0=np.r_[x0,0.,0.]   # the thumb may also roll a little, so that it lies flat along the frame
    if T and 'thumb_fixed' not in g:
        others=np.vstack([tf(out[b],H.pts[b])[::3] for b in out if b.startswith(('index','middle'))]); to=np.array(X@V(g['thumb_to'])) if 'thumb_to' in g else None
        def cost(x):
            L=dict(thumb(x)); pen=0
            for b in L: q=S(tf(L[b],H.pts[b][::2])); pen+=g.get('hard',1)*np.sum(np.minimum(q+.0008,0)**2)
            p3=tf(L[ts[2]],H.pts[ts[2]]); d=max(0,np.min(T(p3)))
            if to is not None: d=np.min(np.linalg.norm(p3-to,axis=1))
            cr=np.min(np.linalg.norm(p3[:,None]-others[None],axis=2)); lim=sum(max(0,-15-v)**2+max(0,v-c)**2 for v,c in zip(x,(75,50,60,70)))
            c=3e4*d*d+1.5e5*pen+2e4*max(0,.004-cr)**2+.0004*np.sum((x-x0)**2)+.5*lim
            if along is not None:
                a=L[ts[1]][:3,3]; b=L[ts[2]][:3,3]; tip=p3[np.argmax((p3-b)@(b-a))]; t=tip-b; c+=25*(1-t@along/np.linalg.norm(t))+.5*max(0,abs(x[4])-30)**2+.5*max(0,abs(x[5])-40)**2+.5*max(0,-x[2])**2+.5*max(0,-x[3])**2
            return c
        best=min((minimize(cost,s0,method='Nelder-Mead',options=dict(maxiter=240,xatol=.3,fatol=1e-4) if along is None else dict(maxiter=900,xatol=.3,fatol=1e-4,initial_simplex=np.vstack([s0,s0+np.eye(6)*16]))) for s0 in(x0,*(np.r_[q,np.zeros(len(x0)-4)] for q in((45,0,10,15),(10,-10,30,30),(60,20,20,10))),*([] if along is None else [np.array(q,float) for q in((-12,-10,35,20,-25,22),(-10,5,15,30,0,30),(0,-10,45,10,15,-10))]))),key=lambda q:q.fun); x0=best.x
        if to is not None: note['thumb to mm']=round(1000*float(np.min(np.linalg.norm(tf(dict(thumb(x0))[ts[2]],H.pts[ts[2]])-to,axis=1))),1)
        note['thumb gap']=round(1000*float(np.min(T(tf(dict(thumb(x0))[ts[2]],H.pts[ts[2]])))),1)
    out.update(thumb(x0)); note['thumb']=[round(v) for v in x0]
    g['told']=note
    if g.get('quiet') is None: print(name,side,'slid %.0f mm'%(slid*1000),note,flush=True)
    return out
def loose(X): # the shell that the left hand brings, just under the loading port
    red=flat('#8c2f1c',.5); br=flat('#b08a3c',.3,.9); tube('Loose_shell',(0,-.104,-.012),(0,-.052,-.012),.0098,red,X=X); tube('Loose_brass',(0,-.052,-.012),(0,-.038,-.012),.0101,br,X=X); tube('Loose_rim',(0,-.0385,-.012),(0,-.0365,-.012),.0110,br,X=X)
def clip(X):
    bx('Tern_clip',(.0195,.026,.074),(0,.0081,-.0352),gunmetal('#3a3d3f'),X,.003,rot=(.33,0,0)); bx('Tern_clip_base',(.0275,.046,.010),(0,.0187,-.0755),polymer('#1f2020'),X,.003,rot=(.33,0,0))
def weapon(name):
    X=place(name); a=set(bpy.data.objects); RITEMS[name](X)
    if name=='bulkhead': loose(X)
    if name=='tern': clip(X)
    bpy.context.view_layer.update(); return X,[o for o in bpy.data.objects if o not in a and o.type=='MESH' and not o.hide_render]
C=np.array([[1,0,0,0],[0,0,1,0],[0,-1,0,0],[0,0,0,1.]])
def quat(R): q=M(R.tolist()).to_quaternion(); return [round(c,5) for c in(q.x,q.y,q.z,q.w)]
def export(H,out,side):
    """hand in the space of the file; fingers relative to the bone before them"""
    E=np.eye(4); E[:3,3]=-np.array(EYE); h=C@E@out['hand_'+side]; R=dict(at=[round(float(x),5) for x in h[:3,3]],turn=quat(h[:3,:3]),fingers={})
    for f in FING+('thumb',):
        prev=out['hand_'+side]
        for j in(1,2,3): m_=out[f'{f}_0{j}_{side}']; R['fingers'][f'{f}_0{j}']=quat((np.linalg.inv(prev)@m_)[:3,:3]); prev=m_
    return R
if __name__=='__main__':
    want=[a for a in sys.argv[1:] if not a.startswith(('-','+'))]; keys=[a[1:] for a in sys.argv[1:] if a[0]=='+']; LOOK='-p' in sys.argv; only=want; p=GAME+'grips.json'; data=json.load(open(p)) if os.path.exists(p) else {}
    for name,gs in GRIPS.items():
        if want and name not in want: continue
        rscene(); H=Hands(); X,objs=weapon(name); data[name]=data.get(name,{}) if keys else {}
        sol={}; gs={k:g for k,g in gs.items() if not keys or k in keys}
        for k,g in gs.items(): sol[k]=solve(H,X,g,objs,name+'.'+k,sol[g['over']] if 'over' in g else None); data[name][k]=dict(side=g['side'],**export(H,sol[k],g['side']))
        data={**(json.load(open(p)) if os.path.exists(p) else {}),name:data[name]}; json.dump(data,open(p,'w'),indent=0)
        if name=='ironhorn' and not keys:   # how the arms hang from the shoulders, for the game to bend them
            arms={}
            for side,k in(('r','hold'),('l','fore')):
                g=gs[k]; A=H.flat(side,X@V(g['w']),X.to_3x3()@V(g['f']),X.to_3x3()@V(g['n'])); E=np.eye(4); E[:3,3]=-np.array(EYE); q={b:C@E@A[b+'_'+side] for b in('upperarm','lowerarm','hand')}; at=lambda b:[round(float(x),5) for x in q[b][:3,3]]
                arms[side]=dict(shoulder=at('upperarm'),elbow=at('lowerarm'),wrist=at('hand'),upper=quat(q['upperarm'][:3,:3]),lower=quat(q['lowerarm'][:3,:3]),hand=quat(q['hand'][:3,:3]))
            data={**json.load(open(p)),'arms':arms}; json.dump(data,open(p,'w'),indent=0)
        if LOOK:
            dress(H.m,'reef'); H.m.settle()
            for o in list(bpy.data.objects):
                if o.type=='MESH' and o not in objs and not o.name.startswith(('Hands','Cuff')): o.hide_render=True
            for k,g in gs.items():
                side=g['side']; H.flat(side,X@V(g['w']),X.to_3x3()@V(g['f']),X.to_3x3()@V(g['n']))
                for k_,sd in ((g.get('over'),'r'),(k,side)):
                    for b in ['hand_'+sd]+[f'{f}_0{j}_{sd}' for f in FING+('thumb',) for j in(1,2,3)] if k_ else []:
                        H.pb[b].matrix=M(sol[k_][b].tolist()); bpy.context.view_layer.update()
                world((.6,.62,.64),.8); t=V(sol[k]['middle_01_'+side][:3,3]); s=-1 if side=='r' else 1
                if not any(o.type=='LIGHT' for o in bpy.data.objects): light((-1.5,1.0,3.2),(-.1,-.5,1.5),40,.6); light((1.5,-1.2,2.4),(-.1,-.5,1.5),26,.6,(1,.8,.6))
                for q,d in enumerate(((s*.34,.02,.10),(-s*.34,-.10,.06),(0,.32,.16))): cam(t+X.to_3x3()@V(d) if name!='knife' else t+V(d),t,42); bpy.context.scene.camera.data.clip_start=.02; render(f'/tmp/h/{name}_{k}_{q}.png',420,320,False,8)
                cam(EYE,EYE+V((0,-1,0)),50); c_=bpy.context.scene.camera.data; c_.sensor_fit='VERTICAL'; c_.angle=math.radians(60); c_.clip_start=.02; render(f'/tmp/h/{name}_{k}_eye.png',640,360,False,8)
