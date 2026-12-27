"""People, built part by part: a real head, real cloth and gear that lies on the body.
Body shapes and face shapes: MakeHuman (CC0). Everything worn is made here.
MPFB2: the body and its skeleton. MHFACE: makehuman/data of github.com/makehumancommunity/makehuman, for the face shapes."""
from human import *
import bmesh
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
FACE=os.environ.get('MHFACE','/tmp/mh/face/makehuman/data/')+'targets/'
def target(path):
    """how far every vertex moves (19158 x 3), in metres of the body before scaling"""
    d=np.zeros((19158,3)); f=gzip.open(D+'targets/'+path+'.target.gz','rt') if path.startswith('macrodetails') else open(FACE+path+'.target')
    for ln in f:
        q=ln.split()
        if len(q)==4 and q[0].isdigit(): d[int(q[0])]=np.array([float(q[1]),-float(q[3]),float(q[2])])*.1
    return d
def both(n): return target(n.replace('*','l'))+target(n.replace('*','r'))
def amount(d,p=95): a=np.linalg.norm(d,axis=1); q=a[a>1e-6]; return np.clip(a/np.percentile(q,p),0,1)
def smooth01(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
# ---------- meshes ----------
def mesh(n,v,f,ma=None,smooth=True):
    me=bpy.data.meshes.new(n); me.from_pydata([tuple(map(float,q)) for q in v],[],[tuple(map(int,q)) for q in f]); me.update(); o=bpy.data.objects.new(n,me); bpy.context.scene.collection.objects.link(o)
    if ma: me.materials.append(ma)
    if smooth: me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    return o
def verts(o): a=np.empty(len(o.data.vertices)*3); o.data.vertices.foreach_get('co',a); return a.reshape(-1,3)
def put(o,v): o.data.vertices.foreach_set('co',np.asarray(v).ravel()); o.data.update()
def norms(o): a=np.empty(len(o.data.vertices)*3); o.data.vertices.foreach_get('normal',a); return a.reshape(-1,3)
def polys(o): return [tuple(p.vertices) for p in o.data.polygons]
def attr(o,n,a=None,vec=False):
    k=o.data.attributes.get(n)
    if a is None: q=np.empty(len(o.data.vertices)*(3 if vec else 1)); k.data.foreach_get('vector' if vec else 'value',q); return q.reshape(-1,3) if vec else q
    if k is None: k=o.data.attributes.new(n,'FLOAT_VECTOR' if vec else 'FLOAT','POINT')
    k.data.foreach_set('vector' if vec else 'value',np.asarray(a,dtype=np.float32).ravel())
def colour(o,c,n='paint'):
    k=o.data.attributes.get(n) or o.data.attributes.new(n,'FLOAT_COLOR','POINT'); k.data.foreach_set('color',np.c_[c,np.ones(len(c))].astype(np.float32).ravel())
def apply(o):
    dg=bpy.context.evaluated_depsgraph_get(); dg.update(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg); o.modifiers.clear(); old=o.data; o.data=me; return o
def finer(o,k=1,simple=False): m=o.modifiers.new('s','SUBSURF'); m.levels=m.render_levels=k; m.subdivision_type='SIMPLE' if simple else 'CATMULL_CLARK'; return apply(o)
def thick(o,t,offset=-1,rim=True): m=o.modifiers.new('t','SOLIDIFY'); m.thickness=t; m.offset=offset; m.use_rim=rim; m.use_even_offset=False; return apply(o)
def bevel(o,w,seg=2,angle=.6): m=o.modifiers.new('b','BEVEL'); m.width=w; m.segments=seg; m.limit_method='ANGLE'; m.angle_limit=angle; return apply(o)
def tree(*os):
    v=[];f=[]
    for o in os: k=len(v); M_=np.array(o.matrix_world); q=verts(o)@M_[:3,:3].T+M_[:3,3]; v+=[V(x) for x in q]; f+=[tuple(i+k for i in p) for p in polys(o)]
    return BVHTree.FromPolygons(v,f)
def clip(o,field):
    """cuts a mesh along field = 0 and keeps what is above. Edges come out as smooth lines instead of steps."""
    v=verts(o); k=np.asarray(field,float); k=np.where(np.abs(k)<1e-7,1e-7,k); at={a.name:attr(o,a.name,vec=a.data_type=='FLOAT_VECTOR') for a in o.data.attributes if a.domain=='POINT' and a.data_type in('FLOAT','FLOAT_VECTOR') and a.name not in('position',)}
    nv=[];src={};fs=[]
    def keep(i):
        if i not in src: src[i]=len(nv); nv.append((i,i,0.))
        return src[i]
    def cut(i,j):
        e=(min(i,j),max(i,j))
        if e not in src: src[e]=len(nv); a,b=e; nv.append((a,b,k[a]/(k[a]-k[b])))
        return src[e]
    for p in polys(o):
        s=[k[i]>0 for i in p]
        if not any(s): continue
        if all(s): fs.append([keep(i) for i in p]); continue
        q=[]
        for a in range(len(p)):
            i,j=p[a],p[(a+1)%len(p)]
            if s[a]: q.append(keep(i))
            if s[a]!=s[(a+1)%len(p)]: q.append(cut(i,j))
        if len(q)>2: fs.append(q)
    a,b,t=np.array([x[0] for x in nv]),np.array([x[1] for x in nv]),np.array([x[2] for x in nv]); mix=lambda q:q[a]+(q[b]-q[a])*(t if q.ndim==1 else t[:,None])
    me=bpy.data.meshes.new(o.data.name); me.from_pydata([tuple(x) for x in mix(v)],[],fs); me.update(); [me.materials.append(m) for m in o.data.materials]; me.polygons.foreach_set('use_smooth',[True]*len(me.polygons)); o.data=me
    for n,q in at.items(): attr(o,n,mix(q),vec=q.ndim==2)
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.dissolve_degenerate(bm,dist=2e-5,edges=bm.edges); bm.to_mesh(me); bm.free(); return o
def rim(o):
    """distance of every vertex to the nearest open edge"""
    bm=bmesh.new(); bm.from_mesh(o.data); e=[v.index for v in bm.verts if v.is_boundary]; bm.free(); v=verts(o); k=KDTree(max(1,len(e)))
    for i in e: k.insert(V(v[i]),i)
    k.balance(); return np.array([k.find(V(x))[2] for x in v]) if e else np.full(len(v),9.)
def relax(v,f,n=1,w=.5,mask=None):
    e=np.array([(p[i],p[(i+1)%len(p)]) for p in f for i in range(len(p))]); e=np.r_[e,e[:,::-1]]; cnt=np.bincount(e[:,0],minlength=len(v))[:,None].clip(1)
    for _ in range(n):
        s=np.stack([np.bincount(e[:,0],v[e[:,1],k],len(v)) for k in range(3)],1)/cnt; d=(s-v)*w; v=v+(d if mask is None else d*mask[:,None])
    return v
LID=.80   # radians the lid bone turns until the eye is shut; the same number is in game/core/gaze.gd
class Person(Man):
    """a body with its own face, already in the pose that the game uses as its rest pose"""
    def __init__(s,race,shape,scale=1.07):
        v,s.f=load0(); half=[target(f'macrodetails/{q}-male-young') for q in('asian','caucasian')]; mid=(half[0]+half[1])/2; own=target(f'macrodetails/{race}-male-young')-mid; v0=v+mid
        # Both people have the same body, so nobody is easier to hit. Only the head takes the shape of its own family.
        nz=v0[13000:].shape and np.array([v0[i][2] for a,b in json.load(open(D+'mesh_metadata/basemesh_vertex_groups.json'))['joint-neck'] for i in range(a,b+1)]).mean(); ring=(np.abs(v0[:,2]-nz-.02)<.012)&(np.abs(v0[:,0])<.09)&(np.arange(len(v0))<13380); own=own-own[ring].mean(0); v=v0+own*(smooth01(nz-.01,nz+.06,v0[:,2])*(np.abs(v0[:,0])<.14))[:,None]
        v=v+sum(w*(both(n) if '*' in n else target(n)) for n,w in shape); g=json.load(open(D+'mesh_metadata/basemesh_vertex_groups.json')); ib=[i for a,b in g['body'] for i in range(a,b+1)]
        s.sc=scale; v[:,2]-=v[ib][:,2].min(); v*=scale; s.v=v; s.arm,s.W,s.idx=rig(v); s.gear=[]
        s.body=[q for g_,q in s.f if g_=='body']; s.t=[q for g_,q in s.f if g_=='helper-tights']; s.eye={k:v[s.idx(f'helper-{k}-eye')].mean(0) for k in 'lr'}
        s.eye_r=np.mean([np.linalg.norm(v[s.idx(f'helper-{k}-eye')]-s.eye[k],axis=1).mean() for k in 'lr'])
        eb=s.arm.data; bpy.context.view_layer.objects.active=s.arm; bpy.ops.object.mode_set(mode='EDIT')
        for k in 'lr':
            for n in('eye_','lid_'): b=eb.edit_bones.new(n+k); b.head=V(s.eye[k]); b.tail=V(s.eye[k])+V((0,-.03,0)); b.roll=0; b.parent=eb.edit_bones['head']
        bpy.ops.object.mode_set(mode='OBJECT')
        # weights as one table: vertex -> bones
        s.bones=[b.name for b in s.arm.data.bones]; s.w=np.zeros((19158,len(s.bones)))
        for n,l in s.W.items():
            if n in s.bones:
                for i,w in l: s.w[i,s.bones.index(n)]=w
        # The lids turn around the middle of the eye. How much each vertex follows is read from the shape of a closed eye.
        for k,side in(('l','left'),('r','right')):
            d=target(f'expression/units/caucasian/eye-{side}-closure')*scale; e=s.eye[k]; r=v-e; near=(np.linalg.norm(r,axis=1)<.042)&(r[:,1]<.004)&(np.arange(len(v))<13380); ang=lambda q:np.arctan2(q[:,2],-q[:,1]); da=np.where(near,ang(r)-ang(r+d),0.); up_=near&(da>.55*da[near].max()); lo_=near&(da<.45*da[near].min())&(np.linalg.norm(r,axis=1)<s.eye_r*1.25)
            # the lower lid stays where it is, so the upper one goes all the way down to it, along its whole width
            xs=np.sort(r[up_][:,0]); lowline=np.array([ang(r[lo_][np.argsort(np.abs(r[lo_][:,0]-x))[:3]]).max() for x in xs]); need=np.array([(ang(r[up_][np.argsort(np.abs(r[up_][:,0]-x))[:2]]).min()-l)/max(.08,np.median(da[up_][np.argsort(np.abs(r[up_][:,0]-x))[:2]])) for x,l in zip(xs,lowline)]); need=np.convolve(np.pad(need,3,mode='edge'),np.ones(7)/7,'valid').clip(.76,2.4); w=np.clip(da.clip(0)*np.interp(r[:,0],xs,need)/LID,0,1); print('LID',side,'needs %.2f to %.2f, most %.2f'%(need.min(),need.max(),(da[up_]*np.interp(r[up_][:,0],xs,need)).max())); b,h=s.bones.index('lid_'+k),s.bones.index('head'); s.w[:,b]=w*s.w[:,h]; s.w[:,h]*=1-w
        s.w/=s.w.sum(1,keepdims=True).clip(1e-6); s.p=v
    def posed(s):
        bpy.context.view_layer.update(); T=np.stack([np.array(s.arm.pose.bones[b].matrix@s.arm.data.bones[b].matrix_local.inverted()) for b in s.bones]); A=np.einsum('vb,bij->vij',s.w,T); h=np.c_[s.v,np.ones(len(s.v))]; s.p=np.einsum('vij,vj->vi',A,h)[:,:3]; s.T=dict(zip(s.bones,T)); return s.p
    def shell(s,n,src,pick=None,ma=None,**fields):
        """a copy of some faces of the body, posed, with the resting place kept as an attribute"""
        fs=[q for q in src if pick is None or pick(s.v[q].mean(0))]; used=sorted({i for f in fs for i in f}); mp={a:b for b,a in enumerate(used)}; o=mesh(n,s.p[used],[[mp[i] for i in f] for f in fs],ma); attr(o,'rest',s.v[used],vec=True)
        for k,a in fields.items(): attr(o,k,a[used])
        return o
    def skin_to(s,o,src=None,near=6):
        """bone weights from the closest places of the body"""
        ids=sorted({i for f in(src or s.body) for i in f}); kd=KDTree(len(ids)); [kd.insert(V(s.p[i]),i) for i in ids]; kd.balance(); v=verts(o); W=np.zeros((len(v),len(s.bones)))
        for a,x in enumerate(v):
            for _,i,d in kd.find_n(V(x),near): W[a]+=s.w[i]/(d+.004)**2
        s.give(o,W); return o
    def give(s,o,W):
        W=W/W.sum(1,keepdims=True).clip(1e-9); o.vertex_groups.clear()
        for b in range(W.shape[1]):
            q=np.nonzero(W[:,b]>.01)[0]
            if len(q):
                g=o.vertex_groups.new(name=s.bones[b])
                for i in q: g.add([int(i)],float(W[i,b]),'REPLACE')
    def stiff(s,o,bone,rest=True):
        """follows one bone. rest: it was built around the body before posing"""
        if rest: o.matrix_world=M(s.T[bone].tolist())@o.matrix_world
        o.data.transform(o.matrix_world); o.matrix_world=M(); o.vertex_groups.clear(); o.vertex_groups.new(name=bone).add(range(len(o.data.vertices)),1.,'REPLACE'); return o
def load0():
    v=[];f=[];grp=None
    for ln in open(D+'3dobjs/base.obj'):
        if ln.startswith('v '): x,y,z=map(float,ln.split()[1:4]); v.append((x*.1,-z*.1,y*.1))
        elif ln.startswith('g '): grp=ln.split()[1]
        elif ln.startswith('f '): f.append((grp,[int(q.split('/')[0])-1 for q in ln.split()[1:]]))
    return np.array(v),f
# ---------- materials that read what the builder wrote on the vertices ----------
def lin(c): return np.array(rgb(c)[:3])
class P_(N):
    def attr(s,n): x=s.n('Attribute',attribute_name=n); return x.outputs[2]
    def paint(s,n='paint'): x=s.n('Attribute',attribute_name=n); return x.outputs[0]
    def rest(s): x=s.n('Attribute',attribute_name='rest'); return x.outputs[1]
    def near(s,a,w): return s.ramp(s.math('ABSOLUTE',a),(0.,1.),(w,0.))
def skin_mat():
    n=P_('skin'); r=n.rest(); pores=n.n('TexVoronoi'); n.l(r,pores.inputs['Vector']); pores.inputs['Scale'].default_value=760; fine=n.noise(420,4,.6,vec=r); lines=n.noise(95,5,.62,vec=r,stretch=(1,1,1.8)); blot=n.noise(34,5,.6,vec=r)
    c=n.mix(n.ramp(blot,(.30,0.),(.74,.20)),n.paint(),'#8f4a34'); c=n.mix(n.ramp(n.noise(210,3,.6,vec=r),(.44,0.),(.78,.28)),c,'#5d3524')
    nm=n.bump(pores.outputs[0],.30,.00035); nm=n.bump(fine,.28,.0004,nm); nm=n.bump(lines,.22,.0011,nm); nm=n.bump(n.attr('scar'),.6,.0012,nm)
    m=n.out(c,n.math('ADD',n.math('MULTIPLY',fine,.22),n.attr('dull')),0.,nm); n.b.inputs['Subsurface Weight'].default_value=.18; n.b.inputs['Subsurface Radius'].default_value=(.010,.0035,.0018); n.b.inputs['Subsurface Scale'].default_value=1.; return m
def hair_mat(c,c2):
    n=P_('hair'+c); return n.out(n.mix(n.ramp(n.noise(300,2,vec=n.co),(.35,0.),(.65,1.)),c,c2),.55,0.)
def strands(n,roots,ways,ups,length,width,ma,bend=.35,seg=3):
    """thin flat hairs. ways: where each one lies, ups: away from the skin"""
    r=np.random.default_rng(3); v=[];f=[]
    for a,w,u,l in zip(roots,ways,ups,length):
        side=np.cross(w,u); side/=np.linalg.norm(side)+1e-9; k=len(v)
        for i in range(seg+1):
            t=i/seg; q=a+w*l*t+u*l*bend*(t*(1.15-t)); h=width*(1-.85*t)*.5; v+= [q-side*h,q+side*h]
        f+=[(k+2*i,k+2*i+1,k+2*i+3,k+2*i+2) for i in range(seg)]
    return mesh(n,v,f,ma)
def eyeball(p,k,iris,n='Eye_ball'):
    """for pictures made here; the game draws the eye with its own shader"""
    r=p.eye_r*.985; vs=[];fs=[];A,B=48,40; paint=[]; R=np.random.default_rng(5); fibre=np.convolve(np.tile(R.random(180),3),np.ones(3)/3,'same')[180:360]
    for i in range(B+1):
        t=math.pi*(i/B)**1.35
        for j in range(A):
            a=2*math.pi*j/A; d=r*math.sin(t); bulge=1+.055*max(0,1-(d/(r*.46))**2) if t<1 else 1; vs.append((d*math.cos(a)*bulge,-r*math.cos(t)*bulge,d*math.sin(a)*bulge)); q=d/r
            white=np.array([.62,.55,.50]); c=white*(1-.35*smooth01(.6,1.,q)); ir=lin(iris)*(.55+1.1*fibre[int(j/A*180)])*(1.25-.6*smooth01(.2,.45,q)); c=ir+(c-ir)*smooth01(.43,.47,q); c=c*(1-.75*math.exp(-((q-.445)/.03)**2)); c=c*smooth01(.17,.21,q); paint.append(c)
    fs=[(i*A+j,i*A+(j+1)%A,(i+1)*A+(j+1)%A,(i+1)*A+j) for i in range(B) for j in range(A)]
    m=P_('eye'); m.out(m.paint(),.03,0.); o=mesh(n,np.array(vs)+p.eye[k],fs,m.m); colour(o,np.array(paint)); return p.stiff(o,'head')
def head(p,look):
    """the face with its skin, brows, lashes, beard shadow and short hair"""
    v=p.v; ez=p.eye['l'][2]; ey=p.eye['l'][1]; ex=abs(p.eye['l'][0]); A=lambda *n:np.max([amount(both(q) if '*' in q else target(q)) for q in n],0)
    lips=A('mouth/mouth-lowerlip-volume-incr','mouth/mouth-upperlip-volume-incr'); nose=A('nose/nose-point-width-incr','nose/nose-flaring-incr'); cheek=A('cheek/*-cheek-volume-incr'); ear=A('ears/*-ear-scale-incr'); bag=A('eyes/*-eye-bag-incr'); lid=np.clip(p.w[:,p.bones.index('lid_l')]+p.w[:,p.bones.index('lid_r')],0,1)
    q_=p.shell('all',p.body,lambda c:c[2]>1.44*p.sc/1.07 and abs(c[0])<.135); put(q_,attr(q_,'rest',vec=True)); wrap=tree(q_); bpy.data.objects.remove(q_)
    hides=lambda c:abs(c[0])<.045 and ez-.095<c[2]<ez-.045 and c[1]<ey+.075 and (lambda h:h[0] is not None and h[3]<c[1]-(ey-.10)-.0045)(BVHTree.ray_cast(wrap,V((c[0],ey-.10,c[2])),V((0,1,0)),.3))
    body_=[f for f in p.body if not hides(p.v[f].mean(0))]
    o=p.shell('Head_face',body_,lambda c:c[2]>1.44*p.sc/1.07 and abs(c[0])<.135,None,lips=lips,nose=nose,cheek=cheek,ear=ear,bag=bag,lid=lid)
    W=p.w[sorted({i for f in body_ if p.v[f].mean(0)[2]>1.44*p.sc/1.07 and abs(p.v[f].mean(0)[0])<.135 for i in f})]
    for b in np.nonzero(W.sum(0)>1e-4)[0]: attr(o,'w%d'%b,W[:,b])
    put(o,attr(o,'rest',vec=True)); attr(o,'slit',np.zeros(len(o.data.vertices)))
    # close the lips and the nostrils again with a dark skin just behind the edge, so nothing shines through
    bm=bmesh.new(); bm.from_mesh(o.data); lay_=bm.verts.layers.float['slit']; ed=[e for e in bm.edges if e.is_boundary and all(v_.co.z>ez-.11 and v_.co.z<ez-.03 and abs(v_.co.x)<.05 and v_.co.y<ey+.05 for v_ in e.verts)]
    ex=bmesh.ops.extrude_edge_only(bm,edges=ed)['geom']; nv=[q for q in ex if isinstance(q,bmesh.types.BMVert)]
    for q in nv: q.co.y+=.0035; q[lay_]=1.
    bmesh.ops.holes_fill(bm,edges=[q for q in ex if isinstance(q,bmesh.types.BMEdge) and all(w in nv for w in q.verts)],sides=0); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free(); o.data.polygons.foreach_set('use_smooth',[True]*len(o.data.polygons))
    loops=o.copy(); loops.data=o.data.copy(); loops.name='Head_base'; bpy.context.scene.collection.objects.link(loops); n0=len(o.data.vertices)
    finer(o,look.get('fine',3)); put(loops,verts(o)[:n0]); attr(loops,'rest',verts(loops),vec=True)   # the light copy keeps the clean loops around eyes and lips
    r=verts(o); attr(o,'rest',r,vec=True); g=lambda n:np.clip(attr(o,n),0,1)[:,None]; x,y,z=r.T; rg=np.random.default_rng(2)
    big=lambda s,k:sum(np.sin(r@q*s+ph) for q,ph in zip(rg.normal(size=(k,3)),rg.random(k)*6))[:,None]/k**.5
    base=lin(look['skin']); red=lin(look['red']); c=np.tile(base,(len(r),1)); mix=lambda c,to,a:c+(to-c)*np.clip(a,0,1)
    c=mix(c,red,.42*g('nose')+.30*g('cheek')+.55*g('ear')); c=mix(c,base*.62,.45*g('bag')); c=mix(c,red*.8,.35*g('lid')); c=mix(c,lin(look['lips']),.78*smooth01(.25,.75,g('lips')))
    c*=1+.07*big(60,8); c=mix(c,base*.72,.5*smooth01(ez-.105,ez-.16,z)[:,None])   # under the chin and down the neck it is darker
    # beard shadow: jaw, chin and upper lip
    jaw=smooth01(ez-.052,ez-.074,z)*smooth01(ez-.155,ez-.125,z)*smooth01(ey+.095,ey+.060,y); side=smooth01(.050,.062,np.abs(x))*smooth01(ey+.02,ey+.045,y)*smooth01(ey+.090,ey+.078,y)*smooth01(ez-.005,ez-.02,z)*smooth01(ez-.09,ez-.06,z)
    beard=np.clip(jaw+side,0,1)*(1-.95*smooth01(.12,.4,g('lips')[:,0]))*(1-g('nose')[:,0])*look.get('beard',1.); c=mix(c,lin(look['hair'])*1.5+.02,.42*beard[:,None])
    top=max(z); line=ez+.066-.030*np.clip((np.abs(x)-.040)/.035,0,1)-.085*smooth01(ey+.030,ey+.075,y); scalp=smooth01(-.004,.010,z-line-.0014*np.sin(x*310)-.0012*np.sin(x*170+1))*(1-smooth01(.10,.35,g('ear')[:,0])); nape=smooth01(ey+.10,ey+.13,y)*smooth01(ez-.075,ez-.055,z)*(1-smooth01(.10,.35,g('ear')[:,0])); scalp=np.maximum(scalp,nape)*~((np.abs(x)>.060)&(y>ey+.055)&(y<ey+.128)&(z<ez+.022)); c=mix(c,lin(look['hair'])*.9,.93*scalp[:,None]); c=mix(c,lin('#1a0b08'),.93*smooth01(.12,.7,attr(o,'slit'))[:,None])
    scar=np.zeros(len(r))
    for q in look.get('scars',[]):
        q=np.array(q); P2=np.c_[x,z-ez]
        for a_,b_ in zip(q[:-1],q[1:]): d=b_-a_; u=np.clip(((P2-a_)@d)/(d@d),0,1); scar=np.maximum(scar,(1-smooth01(.0004,.0022,np.linalg.norm(P2-a_-u[:,None]*d,axis=1)))*(y<ey+.03))
    c=mix(c,lin('#d9a58c'),.75*scar[:,None]); attr(o,'scar',scar)
    colour(o,c.clip(0,1)); attr(o,'dull',.47-.12*g('lips')[:,0]+.25*scalp-.06*g('nose')[:,0]); o.data.materials.clear(); o.data.materials.append(skin_mat()); Wh=np.stack([attr(o,'w%d'%b) if o.data.attributes.get('w%d'%b) else np.zeros(len(r)) for b in range(len(p.bones))],1)
    # everything below grows out of the finished skin, in the resting place of the head
    f=polys(o); bv=BVHTree.FromPolygons([V(q) for q in r],f); fm=[]; hm=hair_mat(look['hair'],look['hair2']); L=lambda a:a/(np.linalg.norm(a,axis=-1,keepdims=True)+1e-9); hs=[]
    def drop(q,d):
        h=bv.ray_cast(V(q),V(d),.2); return (np.array(h[0]),np.array(h[1])) if h[0] is not None else None
    ra=np.random.default_rng(7); roots=[];ways=[];ups=[];ln=[]
    for s in(-1,1):
        for i in range(look.get('brow',330)*2//3):
            t=ra.random()**.9; w=.0052*(1-.65*t)*(.55+.45*min(1,t*9)); xx=.0135+.0425*t; zz=ez+look.get('brow_z',.0175)+look.get('arch',.0060)*math.sin(min(1,t*1.2)*math.pi*.60)-.0070*smooth01(.70,1,t)+ra.normal()*w*.42; h=drop((s*xx,ey-.09,zz),(0,1,0))
            if h is None: continue
            u=(1-t)**2*1.25+.10+ra.normal()*.14; way=np.array([s*math.cos(u),.25+.5*t,math.sin(u)*(1 if ra.random()<.8 else .2)-.25*t]); way=L(way-h[1]*way.dot(h[1])); roots.append(h[0]); ways.append(way); ups.append(h[1]); ln.append(.0062+.0030*ra.random())
    hs.append(strands('Head_brows',roots,ways,ups,ln,.00095,hm,bend=.10))
    fc=np.array([q.center for q in o.data.polygons]); fi=[]; vf=np.array([q[0] for q in f]); 
    def scatter(mask,n,name,lo,hi,width,way,bend):
        ar=np.empty(len(f)); o.data.polygons.foreach_get('area',ar); pr=mask[vf]*ar; pr/=pr.sum(); ids=ra.choice(len(f),n,p=pr); ro=[];wa=[];up=[];le=[]
        for i in ids:
            q=r[list(f[i])]; k=ra.dirichlet(np.ones(len(q))); a=k@q; nn=np.cross(q[1]-q[0],q[2]-q[0]); nn/=np.linalg.norm(nn)+1e-12; w=way(a)+ra.normal(size=3)*.22; w=w-nn*w.dot(nn); w/=np.linalg.norm(w)+1e-9; ro.append(a); wa.append(L(w+nn*.35)); up.append(nn); le.append(lo+(hi-lo)*ra.random())
        hs.append(strands(name,ro,wa,up,le,width,hm,bend=bend,seg=2))
    crown=np.array([0,ey+.13,top]); fall=lambda a:np.array([a[0]*2.2,(a[1]-crown[1])*1.2-.02,-.55*(1 if a[2]<top-.03 else .1)]); scatter(np.clip(scalp,0,1)**2,look.get('hairs',9000),'Head_hair',*look.get('cut',(.004,.009)),.00075,fall,.30)
    lash_roots=[]
    # lashes: too fine for the picture on the model, so they become the dark line that one sees from a step away
    # single hairs along the strips that the body mesh keeps for them
    for k in 'lr':
        ro=[];wa=[];up=[];le=[]
        for nm,per,long in(('1',5,1.),('2',2,.55)):
            for q in [q for g_,q in p.f if g_==f'helper-{k}-eyelashes-{nm}']:
                c4=v[q]; d=np.linalg.norm(c4-p.eye[k],axis=1); i=np.argsort(d); ab,cd=c4[i[:2]],c4[i[2:]]
                if len(q)<4: continue
                if np.dot(ab[1]-ab[0],cd[1]-cd[0])<0: cd=cd[::-1]
                for _ in range(per): u=ra.random(); s_=ab[0]*(1-u)+ab[1]*u; e_=cd[0]*(1-u)+cd[1]*u; w=e_-s_+ra.normal(size=3)*.0010; l=np.linalg.norm(w)+1e-9; ro.append(s_); wa.append(w/l); up.append(np.array([0,-.3,1. if nm=='1' else -1.])); le.append(min(l,.0085)*long*(.7+.4*ra.random()))
        if ro: lash_roots+=ro
    if lash_roots:
        kd=KDTree(len(lash_roots)); [kd.insert(V(q),i) for i,q in enumerate(lash_roots)]; kd.balance(); near=np.array([kd.find(V(q))[2] if abs(q[2]-ez)<.03 and q[1]<ey+.03 else 9. for q in r]); up_=np.where(z>ez-.001,1.,.42); c=mix(c,lin('#140c08'),(up_*(1-smooth01(.0009,.0026,near)))[:,None])
    dots=ra.random(len(r))**3; c=mix(c,lin(look['hair'])*.8,(beard*dots*.75*look.get('beard',1.))[:,None]); colour(o,c.clip(0,1))
    # into the pose: skin by its weights, the rest with the head
    A_=np.stack([p.T[b] for b in p.bones]); Wn=Wh/Wh.sum(1,keepdims=True).clip(1e-6); put(o,np.einsum('vb,bij,vj->vi',Wn,A_,np.c_[r,np.ones(len(r))])[:,:3]); p.give(o,Wn); o['skin']=1; rb=verts(loops); Wb=np.stack([attr(loops,'w%d'%b) if loops.data.attributes.get('w%d'%b) else np.zeros(len(rb)) for b in range(len(p.bones))],1); Wb/=Wb.sum(1,keepdims=True).clip(1e-6); put(loops,np.einsum('vb,bij,vj->vi',Wb,A_,np.c_[rb,np.ones(len(rb))])[:,:3]); p.give(loops,Wb); loops.hide_render=True; o['low']=loops.name
    for h in hs:
        if h.name.startswith('Head_lash'):
            kd=KDTree(len(r)); [kd.insert(V(q),i) for i,q in enumerate(r)]; kd.balance(); near=[kd.find(V(q))[1] for q in verts(h)[::8].repeat(8,0)][:len(h.data.vertices)]; put(h,np.einsum('ij,vj->vi',p.T['head'],np.c_[verts(h),np.ones(len(near))])[:,:3]); p.give(h,Wn[near])
        else: p.stiff(h,'head')
    return [o]+hs
REID=dict(race='caucasian',shape=[('macrodetails/universal-male-young-averagemuscle-averageweight',.35),('macrodetails/universal-male-young-maxmuscle-averageweight',.65),('head/head-square',.45),('head/head-age-incr',.25),('chin/chin-width-incr',.45),('chin/chin-prominent-incr',.25),('chin/chin-bones-incr',.35),('nose/nose-hump-incr',.35),('nose/nose-scale-depth-incr',.15),('cheek/*-cheek-bones-incr',.35),('cheek/*-cheek-inner-decr',.3),('eyebrows/eyebrows-trans-down',.35),('eyebrows/eyebrows-trans-forward',.3),('expression/units/caucasian/eye-left-slit',.08),('expression/units/caucasian/eye-right-slit',.08),('eyes/*-eye-height2-decr',.20),('mouth/mouth-scale-horiz-incr',.25),('neck/neck-scale-horiz-incr',.35)],
    look=dict(skin='#c08a6c',red='#a85c45',lips='#93503f',hair='#1d1813',hair2='#3b3127',iris='#5c6e70',brow_z=.0160,beard=1.,shave=(.0014,.0034),stubble=9000))
WEI=dict(race='asian',shape=[('macrodetails/universal-male-young-averagemuscle-averageweight',.45),('macrodetails/universal-male-young-maxmuscle-averageweight',.55),('head/head-diamond',.30),('head/head-rectangular',.30),('head/head-age-incr',.55),('mouth/mouth-scale-horiz-incr',.55),('mouth/mouth-upperlip-volume-decr',.5),('mouth/mouth-lowerlip-volume-decr',.4),('eyebrows/eyebrows-trans-forward',.35),('cheek/*-cheek-bones-incr',.60),('cheek/*-cheek-volume-decr',.35),('chin/chin-width-incr',.15),('chin/chin-prominent-incr',.30),('eyebrows/eyebrows-angle-down',.45),('eyebrows/eyebrows-trans-down',.15),('eyes/*-eye-epicanthus-in',.35),('eyes/*-eye-height2-decr',.25),('nose/nose-scale-depth-incr',.20),('mouth/mouth-angles-down',.35)],
    look=dict(skin='#bd8d66',red='#a3573d',lips='#8d5242',hair='#0d0b0a',hair2='#1d1815',iris='#2e180c',beard=.55,shave=(.0008,.0018),stubble=2600,brow=340,arch=.0050,scars=[[(.0195,.030),(.0265,.013)],[(.0300,-.014),(.0345,-.034),(.0330,-.046)]]))
# The two that everybody owns from the start. Both wear a balaclava, so most of the face is only seen when it is taken off.
MARLOW=dict(race='african',shape=[('macrodetails/universal-male-young-averagemuscle-averageweight',.40),('macrodetails/universal-male-young-maxmuscle-averageweight',.60),('head/head-oval',.40),('head/head-age-incr',.20),('chin/chin-width-incr',.30),('chin/chin-prominent-incr',.15),('cheek/*-cheek-bones-incr',.45),('eyebrows/eyebrows-trans-forward',.25),('eyebrows/eyebrows-trans-down',.15),('eyes/*-eye-height2-decr',.15),('mouth/mouth-scale-horiz-incr',.25),('neck/neck-scale-horiz-incr',.25)],
    look=dict(skin='#74492f',red='#6d3526',lips='#6a3a30',hair='#0c0a09',hair2='#171310',iris='#2a1609',brow_z=.0170,beard=.5,brow=330,cut=(.0010,.0024),hairs=7000))
LUO=dict(race='asian',shape=[('macrodetails/universal-male-young-averagemuscle-averageweight',.35),('macrodetails/universal-male-young-maxmuscle-averageweight',.65),('head/head-square',.45),('head/head-age-incr',.75),('chin/chin-width-incr',.45),('cheek/*-cheek-volume-incr',.20),('eyebrows/eyebrows-trans-forward',.45),('eyebrows/eyebrows-angle-down',.25),('eyes/*-eye-epicanthus-in',.30),('eyes/*-eye-height2-decr',.30),('eyes/*-eye-bag-incr',.45),('nose/nose-scale-horiz-incr',.30),('neck/neck-scale-horiz-incr',.40)],
    look=dict(skin='#b07e58',red='#96503a',lips='#85493c',hair='#0f0d0c',hair2='#3a3430',iris='#24140c',beard=.8,brow=420,arch=.0030,cut=(.0010,.0024),hairs=7000,scars=[[(-.0420,.016),(-.0340,.006),(-.0390,-.004)]]))
LOOKS=dict(reef=REID,ember=WEI,marlow=MARLOW,luo=LUO)
SIDE=dict(reef='reef',ember='ember',marlow='reef',luo='ember')

# ---------- cloth ----------
class Outfit:
    """builds on one posed person. Things made here lie on whatever is already worn."""
    def __init__(s,p,team):
        s.p=p; s.team=team; s.parts={}; ids=s.used=sorted({i for f in p.t for i in f}); mp={a:b for b,a in enumerate(ids)}
        s.solid=mesh('solid',p.p[ids],[[mp[i] for i in f] for f in p.t]); s.kd=KDTree(len(ids)); [s.kd.insert(V(p.p[i]),i) for i in ids]; s.kd.balance()
        s.bone=lambda b,tail=False:p.v.dtype and np.array(p.arm.data.bones[b].tail_local if tail else p.arm.data.bones[b].head_local); s.worn=[s.solid]
    def add(s,part,*os):
        for o in os: s.parts.setdefault(part,[]).append(o)
        return os[0]
    def weights(s,o,near=5):
        v=verts(o); W=np.zeros((len(v),len(s.p.bones)))
        for a,x in enumerate(v):
            for _,i,d in s.kd.find_n(V(x),near): W[a]+=s.p.w[i]/(d*d+1e-5)
        s.p.give(o,W); return o
    def garment(s,n,pick,cut,off,ma,fine=2,grow=.08,frames=26,pin=None,smooth=2,stiff=6.,push=.0035,last=1,weight=.25,hem=.0035):
        """a loose copy of the body surface that then hangs and creases by itself"""
        p=s.p; o=p.shell(n,p.t,pick,ma); finer(o,fine); r=attr(o,'rest',vec=True); clip(o,cut(r)); r=attr(o,'rest',vec=True); v=verts(o); f=polys(o); nr=relax(norms(o),f,6,.6); nr/=np.linalg.norm(nr,axis=1)[:,None]+1e-9
        v=v+nr*np.broadcast_to(off(r),(len(r),))[:,None]; v=relax(v,f,smooth); put(o,v); attr(o,'rest',r,vec=True)
        if frames:
            s.solid.hide_render=True; c=next((m for m in s.solid.modifiers if m.type=='COLLISION'),None) or s.solid.modifiers.new('c','COLLISION'); s.solid.collision.thickness_outer=push; s.solid.collision.cloth_friction=12
            g=o.vertex_groups.new(name='pin'); pw=np.clip(pin(r),0,1); [g.add([i],float(w),'REPLACE') for i,w in enumerate(pw) if w>0]
            m=o.modifiers.new('cloth','CLOTH'); q=m.settings; q.quality=7; q.mass=weight; q.tension_stiffness=q.compression_stiffness=stiff*2; q.shear_stiffness=stiff; q.bending_stiffness=.35; q.vertex_group_mass='pin'; q.shrink_min=-grow; q.air_damping=2.; m.collision_settings.collision_quality=3; m.collision_settings.distance_min=.0025; m.collision_settings.use_self_collision=False
            sc=bpy.context.scene; sc.frame_start=1; sc.frame_end=frames; m.point_cache.frame_start=1; m.point_cache.frame_end=frames
            for k in range(1,frames+1): sc.frame_set(k); bpy.context.view_layer.update()
            o.vertex_groups.clear(); apply(o); sc.frame_set(1)
        put(o,relax(verts(o),polys(o),1,.5)); attr(o,'hem',rim(o))
        if last: finer(o,last)
        r=attr(o,'rest',vec=True); s.weights(o); o['thin']=hem; s.worn.append(o); return o
    def finish(s,o,t=None):
        """cloth gets a thickness, so its edges are not paper"""
        return thick(o,t or o.get('thin',.0035),-1)
