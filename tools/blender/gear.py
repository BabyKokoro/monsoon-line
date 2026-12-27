"""Pieces that lie on a dressed body: pockets, pouches, plates, straps, bands and helmets.
Every piece feels for the surface under it, so nothing floats and nothing is a plain block."""
from people import *
from scipy.ndimage import gaussian_filter,distance_transform_edt
L_=lambda a:np.asarray(a,float)/(np.linalg.norm(a)+1e-12)
def unit(a): return a/(np.linalg.norm(a,axis=-1,keepdims=True)+1e-12)
def rounded(w,h,r): # signed distance to a rounded rectangle, positive inside
    def f(a,b): x,y=np.abs(a)-w/2+r,np.abs(b)-h/2+r; return r-np.hypot(x.clip(0),y.clip(0))-np.minimum(np.maximum(x,y),0)
    return f
def outline(pts,r=0.): # any closed outline, positive inside; r rounds the corners
    P=np.array(pts,float)
    def f(a,b):
        q=np.stack([a,b],-1); d=np.full(a.shape,9.); s=np.zeros(a.shape,int)
        for i in range(len(P)):
            u,w=P[i],P[(i+1)%len(P)]; e=w-u; t=((q-u)@e/(e@e)).clip(0,1); d=np.minimum(d,np.linalg.norm(q-u-t[...,None]*e,axis=-1)); c=((u[1]>q[...,1])!=(w[1]>q[...,1])); xx=u[0]+(q[...,1]-u[1])/(e[1] if abs(e[1])>1e-12 else 1e-12)*e[0]; s+=c&(q[...,0]<xx)
        return np.where(s%2==1,d,-d)+r
    return f
def grid_faces(n,m,wrap=False):
    i=np.arange(n-1)[:,None]*m+np.arange(m if wrap else m-1)[None]; j=(np.arange(m if wrap else m-1)+1)%m; k=np.arange(n-1)[:,None]*m+j[None]; return np.stack([i,k,k+m,i+m],-1).reshape(-1,4).tolist()
def cast(bv,P,D,far=.7):
    """distance along D from every point of P to the surface, holes filled from the sides"""
    out=np.full(P.shape[:2],np.nan)
    for i in np.ndindex(out.shape):
        h=bv.ray_cast(V(P[i]),V(D if np.ndim(D)==1 else D[i]),far)
        if h[0] is not None: out[i]=h[3]
    bad=np.isnan(out)
    if bad.all(): raise RuntimeError('nothing below')
    if bad.any(): ix=distance_transform_edt(bad,return_distances=False,return_indices=True); out=out[tuple(ix)]
    return out
def lay(n,bv,c,right,up,size,ma,t=.004,edge=None,shape=None,step=.0030,stiff=.0,sink=.0015,bump=None,lift=0.,away=.30,round_=.006,power=2.,paint=None):
    """a piece of size w x h on the surface seen from c. t: thickness, edge: width of the rounded rim, stiff: metres over which the ground is evened out"""
    u,w=L_(right),np.asarray(up,float); w=L_(w-u*(w@u)); d=np.cross(u,w); W_,H_=size; edge=edge or min(t*1.2,min(size)*.45); nx,ny=max(6,int(W_/step)+1),max(6,int(H_/step)+1); a=np.linspace(-W_/2-.002,W_/2+.002,nx); b=np.linspace(-H_/2-.002,H_/2+.002,ny); B,A=np.meshgrid(b,a,indexing='ij'); c=np.asarray(c,float)
    # d points away from the body when right x up looks out of it
    P=c+d*away+A[...,None]*u+B[...,None]*w; z=away-cast(bv,P,-d,away+.4)
    z=np.maximum(z,np.median(z)-.06)
    if stiff: s=stiff/step; z=np.maximum(gaussian_filter(z,s,mode='nearest'),z-.012)
    z=gaussian_filter(z,.8,mode='nearest'); Q=c+A[...,None]*u+B[...,None]*w+d*z[...,None]; gu=np.gradient(Q,axis=1); gw=np.gradient(Q,axis=0); nn=unit(gaussian_filter(np.cross(gu,gw),(1.5,1.5,0),mode='nearest'))
    f=(shape or rounded(W_,H_,round_))(A,B); x=(f/edge).clip(0,1); h=t*(1-(1-x)**power)**(1/power)-sink+lift
    if bump is not None: h=h+bump(A,B,f)*smooth01(0,1,x)
    v=Q+nn*h[...,None]; o=mesh(n,v.reshape(-1,3),grid_faces(ny,nx),ma); attr(o,'hem',f.ravel()); attr(o,'loc',np.stack([A,B,0*A],-1).reshape(-1,3),vec=True); attr(o,'rest',v.reshape(-1,3),vec=True)
    if paint: colour(o,paint(A.ravel(),B.ravel()))
    return clip(o,f.ravel())
def ring(n,bv,c,axis,width,ma,t=.003,radius=.25,start=(0,-1,0),gap=0.,steps=72,rows=9,even=2.,tilt=None,squash=.8,arc=None,bump=None,hug=1.):
    """a band all the way round (or along an arc) a limb, a neck or the hips"""
    ax=L_(axis); s=np.asarray(start,float); s=L_(s-ax*(s@ax)); q=np.cross(ax,s); full=arc is None; ang=np.linspace(0,2*np.pi,steps,endpoint=False) if full else np.linspace(arc[0],arc[1],steps); b=np.linspace(-width/2,width/2,rows); D=np.cos(ang)[:,None]*s+np.sin(ang)[:,None]*q; c=np.asarray(c,float)
    off=np.array([tilt(g) if tilt else 0. for g in ang]); C=c+ax*(b[:,None,None])+ax*off[None,:,None]; P=C+D[None]*radius; r=radius-cast(bv,P,np.broadcast_to(-D[None],P.shape),radius)
    if even: mo=('nearest','wrap' if full else 'nearest'); g=gaussian_filter(r,(rows*.35*hug,even),mode=mo); r=gaussian_filter(np.maximum(g,r),(rows*.12,even*.4),mode=mo)+.0006
    e=(np.abs(b)/(width/2)); h=t*(1-e**6)**.5; prof=[]
    O=C+D[None]*(r+gap+h[:,None]+(bump(b[:,None],ang[None]*np.median(r)) if bump else 0))[...,None]; I=C+D[None]*(r+gap-.001)[...,None]; Q=np.concatenate([O,I[::-1]],0); m=len(ang); f=grid_faces(2*rows,m,full); 
    if not full: f=grid_faces(2*rows,m,False)
    o=mesh(n,Q.reshape(-1,3),f,ma); lo=np.stack([np.broadcast_to(ang*np.median(r),(rows,m)),np.broadcast_to(b[:,None],(rows,m)),np.zeros((rows,m))],-1); attr(o,'loc',np.concatenate([lo,lo[::-1]],0).reshape(-1,3),vec=True); hm=np.broadcast_to((width/2-np.abs(b))[:,None],(rows,m)); attr(o,'hem',np.concatenate([hm,hm[::-1]],0).ravel()); attr(o,'rest',Q.reshape(-1,3),vec=True); return o
def ribbon(n,bv,pts,width,ma,t=.004,gap=0.,steps=60,even=2.,hint=None,cling=.05,rows=7,ends=True,bump=None):
    """a strap through some points; between them it follows the surface when that is closer than cling"""
    P=np.array(pts,float); k=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; s=np.linspace(0,k[-1],steps)
    from scipy.interpolate import PchipInterpolator
    q=PchipInterpolator(k,P)(s); N_=np.zeros_like(q); 
    if bv is not None:
        for i,x in enumerate(q):
            h=bv.find_nearest(V(x))
            nr=L_(np.array(h[1])); hit=np.array(h[0]); side=(x-hit)@nr
            N_[i]=nr
            if h[3]<cling: q[i]=hit+nr*max(gap,0)
        N_=unit(gaussian_filter(N_,(even*1.5,0),mode='nearest'))
    else: N_[:]=L_(hint)
    if hint is not None and bv is not None: N_=np.where((N_@L_(hint))[:,None]<-.2,-N_,N_)
    q=gaussian_filter(q,(even,0),mode='nearest'); T=unit(np.gradient(q,axis=0)); S=unit(np.cross(T,N_)); N_=np.cross(S,T); b=np.linspace(-width/2,width/2,rows); e=np.abs(b)/(width/2); h=t*(1-e**6)**.5
    top=q[None]+S[None]*b[:,None,None]+N_[None]*(h[:,None]+(bump(b[:,None],s[None]) if bump else 0))[...,None]; low=q[None]+S[None]*b[:,None,None]-N_[None]*.001; Q=np.concatenate([top,low[::-1]],0); m=steps; f=grid_faces(2*rows,m)
    f=[x[::-1] for x in f]; o=mesh(n,Q.reshape(-1,3),f,ma); lo=np.stack([np.broadcast_to(s,(rows,m)),np.broadcast_to(b[:,None],(rows,m)),np.zeros((rows,m))],-1); attr(o,'loc',np.concatenate([lo,lo[::-1]],0).reshape(-1,3),vec=True); hm=np.broadcast_to((width/2-np.abs(b))[:,None],(rows,m)); attr(o,'hem',np.concatenate([hm,hm[::-1]],0).ravel()); attr(o,'rest',Q.reshape(-1,3),vec=True); return o
def solid(n,field,lo,hi,ma,step=.0025,relaxed=2):
    """a body from a distance field (negative inside), for boots and other soft shapes"""
    from skimage.measure import marching_cubes
    a=[np.arange(l,h+step,step) for l,h in zip(lo,hi)]; X=np.stack(np.meshgrid(*a,indexing='ij'),-1); f=field(X); v,fc,_,_=marching_cubes(f,0,spacing=(step,)*3); v+=np.array(lo); v=relax(v,fc.tolist(),relaxed,.5); o=mesh(n,v,fc[:,::-1] if False else fc,ma); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); attr(o,'rest',v,vec=True); return o
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def capsule(X,a,b,ra,rb=None,squash=(1,1,1)):
    q=np.array(squash,float); X=X/q; a,b=np.array(a)/q,np.array(b)/q; rb=ra if rb is None else rb; d=b-a; t=((X-a)@d/(d@d)).clip(0,1); return np.linalg.norm(X-a-t[...,None]*d,axis=-1)-(ra+(rb-ra)*t)
# ---------- cloth and gear materials ----------
def stitched(n,nm,hem=True,at=(.004,.0075),deep=.5):
    """two rows of thread along every edge, and a small groove between them"""
    if not hem: return nm,None
    h=n.attr('hem'); lines=None
    for q in at:
        x=n.near(n.math('SUBTRACT',h,q),.0007); lines=x if lines is None else n.math('MAXIMUM',lines,x)
    w=n.n('TexWave',bands_direction='DIAGONAL'); n.l(n.rest(),w.inputs['Vector']); w.inputs['Scale'].default_value=210; dash=n.ramp(w.outputs[1],(.30,0.),(.45,1.)); th=n.math('MULTIPLY',lines,dash); g=n.near(n.math('SUBTRACT',h,(at[0]+at[-1])/2),.0022)
    nm=n.bump(n.math('MULTIPLY',g,-1.),deep,.0012,nm); return n.bump(th,.8,.0006,nm),th
@cached
def cloth(tones,pattern=1.,seams=True,thread='#8d8a78',weave=1.,rough=.9,dirt='#2a251e',scale=1.):
    n=P_('cloth'); r=n.rest(); base=tones[0]; c=None
    if len(tones)>1:
        c=n.mix(0.,base,base)
        for i,q in enumerate(tones[1:]):
            f=n.noise((5.2+2.7*i)*scale,3,.45,vec=r,dist=1.1,stretch=(1,1,(1.9,1.4,2.3)[i%3])); f2=n.ramp(f,((.54,.57,.63)[i%3],0.),((.56,.585,.645)[i%3],pattern)); c=n.mix(f2,c,q)
    else: c=n.mix(n.ramp(n.noise(4,6,.7,vec=r),(.3,0.),(.75,.45)),base,'#%02x%02x%02x'%tuple(int(int(base[i:i+2],16)*.72) for i in(1,3,5)))
    c=n.mix(n.ramp(n.noise(11,7,.72,vec=r),(.46,0.),(.80,.42)),c,dirt); c=n.mix(n.ramp(n.noise(900,2,vec=r),(.3,0.),(.8,.10)),c,'#c8c2b0')
    a=n.n('TexWave',bands_direction='X'); b=n.n('TexWave',bands_direction='Z')
    for w in(a,b): n.l(r,w.inputs['Vector']); w.inputs['Scale'].default_value=170; w.inputs['Distortion'].default_value=.6
    nm=n.bump(n.noise(24,5,.6,vec=r,dist=.8),.16,.006); nm=n.bump(n.math('MAXIMUM',a.outputs[1],b.outputs[1]),.30*weave,.0005,nm)
    if seams:
        nm,th=stitched(n,nm); c=n.mix(n.math('MULTIPLY',th,.34),c,thread); worn=n.ramp(n.attr('hem'),(0.,.22),(.0030,0.)); c=n.mix(worn,c,'#8f8873'); s=n.near(n.attr('seam'),.0016); nm=n.bump(n.math('MULTIPLY',s,-1.),.7,.0016,nm); c=n.mix(n.math('MULTIPLY',s,.45),c,'#0b0b0a')
    m=n.out(c,rough,0.,nm); n.b.inputs['Sheen Weight'].default_value=.10; return m
@cached
def nylon(c,c2=None,thread='#a09a82',seams=True,cell=0.):
    """coated gear cloth with a square weave"""
    n=P_('nylon'); r=n.rest(); a=n.n('TexWave',bands_direction='X'); b=n.n('TexWave',bands_direction='Z')
    for w in(a,b): n.l(r,w.inputs['Vector']); w.inputs['Scale'].default_value=230
    col=n.mix(n.ramp(n.noise(9,7,.7,vec=r),(.36,0.),(.74,.75)),c,c2 or '#%02x%02x%02x'%tuple(int(int(c[i:i+2],16)*.66) for i in(1,3,5))); col=n.mix(n.ramp(n.noise(60,5,.7,vec=r),(.60,0.),(.80,.30)),col,'#c9c1aa')
    nm=n.bump(n.noise(30,4,.6,vec=r),.14,.004); nm=n.bump(n.math('MULTIPLY',a.outputs[1],b.outputs[1]),.34,.0005,nm)
    if seams: nm,th=stitched(n,nm,at=(.0035,.0060)); col=n.mix(n.math('MULTIPLY',th,.38),col,thread); col=n.mix(n.ramp(n.attr('hem'),(0.,.30),(.0026,0.)),col,'#a59d86')
    return n.out(col,.82,0.,nm)
@cached
def web(c,thread='#a09a82',every=0.):
    """woven strap: ribs along its length, and sewn boxes every so often"""
    n=P_('web'); s=n.n('SeparateXYZ'); q=n.n('Attribute',attribute_name='loc'); n.l(q.outputs[1],s.inputs[0]); rib=n.math('SINE',n.math('MULTIPLY',s.outputs[1],3000.)); cross=n.math('SINE',n.math('MULTIPLY',s.outputs[0],2600.)); col=n.mix(n.ramp(n.noise(22,6,.7,vec=n.rest()),(.35,0.),(.75,.8)),c,'#%02x%02x%02x'%tuple(int(int(c[i:i+2],16)*.6) for i in(1,3,5))); nm=n.bump(rib,.30,.0005); nm=n.bump(cross,.22,.0004,nm); col=n.mix(n.ramp(n.attr('hem'),(0.,.40),(.0022,0.)),col,'#c4bca4')
    if every: x=n.math('ABSOLUTE',n.math('SUBTRACT',n.math('FRACT',n.math('DIVIDE',s.outputs[0],every)),.5)); tack=n.ramp(x,(.455,0.),(.47,1.)); col=n.mix(n.math('MULTIPLY',tack,.5),col,thread); nm=n.bump(n.math('MULTIPLY',tack,-1.),.8,.002,nm)
    return n.out(col,.86,0.,nm)
@cached
def hide(c,c2,rough=.58,seams=True,grain=1.):
    """leather and suede"""
    n=P_('hide'); r=n.rest(); v=n.n('TexVoronoi'); n.l(r,v.inputs['Vector']); v.inputs['Scale'].default_value=520; col=n.mix(n.ramp(n.noise(16,7,.7,vec=r),(.35,0.),(.72,1.)),c,c2); col=n.mix(n.ramp(n.noise(48,6,.75,vec=r),(.62,0.),(.78,.45)),col,'#8d7a62'); nm=n.bump(n.noise(40,5,.65,vec=r,dist=1.),.25,.003); nm=n.bump(v.outputs[0],.26*grain,.0007,nm)
    if seams: nm,th=stitched(n,nm,at=(.0032,.0056)); col=n.mix(n.math('MULTIPLY',th,.32),col,'#9a8b6d')
    return n.out(col,n.ramp(n.noise(20,6,vec=r),(.3,rough),(.7,min(1,rough+.22))),0.,nm)
@cached
def picture(path,w,h,rough=.85,dark=1.):
    """an embroidered badge or a printed cloth: the picture lies on loc"""
    n=P_('picture'); q=n.n('Attribute',attribute_name='loc'); mp=n.n('Mapping'); mp.inputs['Scale'].default_value=(1/w,1/h,1); mp.inputs['Location'].default_value=(.5,.5,0); n.l(q.outputs[1],mp.inputs[0]); im=n.n('TexImage',extension='EXTEND'); im.image=bpy.data.images.load(path,check_existing=True); n.l(mp.outputs[0],im.inputs[0]); a=n.n('TexWave',bands_direction='DIAGONAL'); n.l(q.outputs[1],a.inputs['Vector']); a.inputs['Scale'].default_value=330; g=n.n('RGBToBW'); n.l(im.outputs[0],g.inputs[0]); nm=n.bump(a.outputs[1],.35,.0006); nm=n.bump(g.outputs[0],.5,.0009,nm); return n.out(n.mix(n.ramp(n.noise(40,6,.7,vec=n.rest()),(.5,0.),(.8,.3)),im.outputs[0],'#1c1814'),rough,0.,nm)
