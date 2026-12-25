from real import *
import numpy as np
def load():
    v=[];f=[];grp=None
    for ln in open(D+'3dobjs/base.obj'):
        if ln.startswith('v '): x,y,z=map(float,ln.split()[1:4]); v.append((x*.1,-z*.1,y*.1))
        elif ln.startswith('g '): grp=ln.split()[1]
        elif ln.startswith('f '): f.append((grp,[int(q.split('/')[0])-1 for q in ln.split()[1:]]))
    v=np.array(v)
    def tgt(n,w):
        for ln in gzip.open(D+'targets/macrodetails/'+n+'.target.gz','rt'):
            q=ln.split()
            if len(q)==4 and q[0].isdigit(): v[int(q[0])]+=w*.1*np.array([float(q[1]),-float(q[3]),float(q[2])])
    tgt('asian-male-young',.5); tgt('caucasian-male-young',.5); tgt('universal-male-young-averagemuscle-averageweight',.45); tgt('universal-male-young-maxmuscle-averageweight',.55)
    return v,f
VG=None
def rig(v):
    global VG
    VG=json.load(open(D+'mesh_metadata/basemesh_vertex_groups.json'))
    R=json.load(open(D+'rigs/standard/rig.game_engine.json')); R=R.get('bones',R)
    def idx(n): return [i for a,b in VG[n] for i in range(a,b+1)]
    ar=bpy.data.armatures.new('Rig'); o=bpy.data.objects.new('Rig',ar); bpy.context.scene.collection.objects.link(o); bpy.context.view_layer.objects.active=o; bpy.ops.object.mode_set(mode='EDIT')
    def pos(q):
        if q.get('strategy')=='CUBE': return v[idx(q['cube_name'])].mean(0)
        if q.get('strategy')=='MEAN': return v[q['vertex_indices']].mean(0)
        if q.get('strategy')=='VERTEX': return v[q['vertex_index']]
        return np.array(q['default_position'])
    for n,b in R.items(): e=ar.edit_bones.new(n); e.head=pos(b['head']); e.tail=pos(b['tail']); e.roll=b.get('roll',0)
    for n,b in R.items():
        if b.get('parent'): ar.edit_bones[n].parent=ar.edit_bones[b['parent']]
    bpy.ops.object.mode_set(mode='OBJECT'); W=json.load(open(D+'rigs/standard/weights.game_engine.json')); return o,W.get('weights',W),idx
def part(n,v,faces,W,arm,ma,off=0.,smooth=0,thick=0,sub=1,disp=0.,dsc=.12):
    """garment: copy of selected faces, pushed out along smoothed normals, skinned to the rig"""
    used=sorted({i for f in faces for i in f}); mp={a:b for b,a in enumerate(used)}; me=bpy.data.meshes.new(n); me.from_pydata([tuple(v[i]) for i in used],[],[[mp[i] for i in f] for f in faces]); me.update()
    o=_o(n,me,ma); nr=np.array([x.vector for x in me.vertex_normals]); co=np.array([x.co for x in me.vertices])
    nb=[[] for _ in used]
    for e in me.edges: a,b=e.vertices; nb[a].append(b); nb[b].append(a)
    for _ in range(4): nr=np.array([nr[i]+sum(nr[j] for j in nb[i]) for i in range(len(nb))]); nr/=np.linalg.norm(nr,axis=1)[:,None]+1e-9
    k=np.array([off(c) if callable(off) else off for c in co]); co=co+nr*k[:,None]
    for _ in range(smooth): co=np.array([co[i]*.5+.5*np.mean([co[j] for j in nb[i]],0) if len(nb[i])>2 else co[i] for i in range(len(nb))])
    for x,c in zip(me.vertices,co): x.co=c
    for g,l in W.items():
        vg=None
        for i,w in l:
            if i in mp: vg=vg or o.vertex_groups.new(name=g); vg.add([mp[i]],w,'REPLACE')
    if sub: m=o.modifiers.new('sub','SUBSURF'); m.levels=m.render_levels=sub
    m=o.modifiers.new('arm','ARMATURE'); m.object=arm
    if disp:
        for s,a in((dsc,1.),(dsc*.42,.45)):
            tx=bpy.data.textures.new(n+'f','CLOUDS'); tx.noise_scale=s; tx.noise_depth=2; m=o.modifiers.new('fold','DISPLACE'); m.texture=tx; m.strength=disp*a; m.mid_level=.5
    if thick: m=o.modifiers.new('so','SOLIDIFY'); m.thickness=thick; m.offset=1
    return o
from real import _o
def pose(arm,R,L,fingers,lean=0,hd=(0,0,0)):
    """R/L=(wrist pos, finger dir, palm normal, elbow pole)"""
    pb=arm.pose.bones; up=bpy.context.view_layer.update
    def orient(b,M3): up(); m=M3.to_4x4(); m.translation=pb[b].matrix.translation; pb[b].matrix=m; up()
    def rot(b,ax,a): 
        up(); m=pb[b].matrix.copy(); q=M.Rotation(math.radians(a),3,ax)@m.to_3x3(); orient(b,q)
    rot('spine_02','X',lean); rot('head','X',hd[0]-lean); rot('head','Z',hd[2]); rot('clavicle_r','Z',12); rot('clavicle_l','Z',-14)
    def point(b,d): # rotate bone so its Y axis hits direction d with minimal twist
        up(); m=pb[b].matrix.to_3x3(); y=m.col[1].normalized(); q=y.rotation_difference(V(d).normalized()).to_matrix(); orient(b,q@m)
    for s,(w,fd,pn,pole) in(('r',R),('l',L)):
        up(); S=pb['upperarm_'+s].head.copy(); w=V(w); l1=pb['upperarm_'+s].length; l2=(pb['hand_'+s].head-pb['lowerarm_'+s].head).length; e=elbow(S,w,l1,l2,pole); point('upperarm_'+s,e-S); up(); point('lowerarm_'+s,w-pb['lowerarm_'+s].head)
        # roll the forearm (and half of it on the upper arm) towards the hand, so the wrist does not twist
        up(); fy0=V(fd).normalized(); fn0=V(pn); fn0=(fn0-fy0*fn0.dot(fy0)).normalized()
        y0=(pb['middle_01_'+s].head-pb['hand_'+s].head).normalized(); a0=(pb['index_01_'+s].head-pb['pinky_01_'+s].head).normalized(); n0=a0.cross(y0) if s=='r' else y0.cross(a0)
        axis=(pb['hand_'+s].head-pb['lowerarm_'+s].head).normalized(); pj=lambda q:(q-axis*q.dot(axis)).normalized(); u,w_=pj(n0),pj(fn0); tw=math.atan2(axis.dot(u.cross(w_)),u.dot(w_))
        for bone_,share in(('lowerarm_'+s,.85),): up(); m=pb[bone_].matrix.to_3x3(); orient(bone_,M.Rotation(tw*share,3,axis)@m)
        # hand: align Y with fingers, and the palm normal measured from rest pose
        up(); m=pb['hand_'+s].matrix.to_3x3(); y=(pb['middle_01_'+s].head-pb['hand_'+s].head).normalized(); ac=(pb['index_01_'+s].head-pb['pinky_01_'+s].head).normalized(); n=ac.cross(y) if s=='r' else y.cross(ac); n.normalize(); A=M((ac:=n.cross(y),y,n)).transposed(); fy=V(fd).normalized(); fn=V(pn); fn=(fn-fy*fn.dot(fy)).normalized(); B=M((fn.cross(fy),fy,fn)).transposed(); q=B@A.inverted(); orient('hand_'+s,q@m)
        ax=fn.cross(fy)*-1; c=fingers[s]
        for i,f in enumerate(('index','middle','ring','pinky')):
            cc=c[f] if f in c else c['all']; tot=0
            if len(cc)>3 and cc[3]: b=f'{f}_01_{s}'; up(); m=pb[b].matrix.to_3x3(); orient(b,M.Rotation(math.radians(cc[3]),3,fn)@m)   # sideways, before curling
            for j,a in enumerate(cc[:3]): b=f'{f}_0{j+1}_{s}'; up(); m=pb[b].matrix.to_3x3(); orient(b,M.Rotation(math.radians(a),3,-ax if False else ax)@m)
        for j,(ax2,a) in enumerate(c['thumb']): b=f'thumb_0{j+1}_{s}'; up(); axv={'n':fn,'x':ax,'y':fy}[ax2]; m=pb[b].matrix.to_3x3(); orient(b,M.Rotation(math.radians(a),3,axv)@m)
    up()
SC=1.07
class Man:
    def __init__(s):
        v,s.f=load(); g=json.load(open(D+'mesh_metadata/basemesh_vertex_groups.json')); ib=[i for a,b in g['body'] for i in range(a,b+1)]
        v[:,2]-=v[ib][:,2].min(); v*=SC; s.v=v; s.arm,s.W,s.idx=rig(v); s.gear=[]; s.c={}
        s.body=[q for g,q in s.f if g=='body']; s.t=[q for g,q in s.f if g=='helper-tights']
        s.eye={k:v[s.idx(f'helper-{k}-eye')].mean(0) for k in 'lr'}
    def cen(s,q): return s.v[q].mean(0)
    def sel(s,src,fn): return [q for q in src if fn(*s.cen(q))]
    def rigid(s,bone,fn): # objects made by fn follow one bone
        a=set(bpy.data.objects); fn(); 
        for o in set(bpy.data.objects)-a: s.gear.append((o,bone))
    def settle(s):
        bpy.context.view_layer.update()
        for o,b in s.gear: o.matrix_world=s.arm.pose.bones[b].matrix@s.arm.data.bones[b].matrix_local.inverted()@o.matrix_world
        bpy.context.view_layer.update(); s.arm.hide_render=True
def strap(n,pts,w,ma,th=.004,out=None):
    for i in range(len(pts)-1):
        a,b=V(pts[i]),V(pts[i+1]); d=b-a; nrm=V(out[i]) if out else V((0,-1,0)); y=d.normalized(); z=(nrm-y*nrm.dot(y)).normalized(); x=y.cross(z); X=M.Translation((a+b)/2)@M((x,y,z)).transposed().to_4x4(); box(n,(w,d.length+.006,th),(0,0,0),ma,bev=.0015,seg=1,X=X)
def pouch(n,c,s,fm,wm,flap=True,rz=0,clip=True):
    X=M.Translation(c)@M.Rotation(rz,4,'Z'); w,d,h=s
    box(n,s,(0,0,0),fm,bev=.011,seg=3,top=(1.03,.92),X=X)
    if flap: box(n+'_flap',(w*1.05,d*1.10,h*.34),(0,-.001,h*.36),fm,bev=.008,seg=3,X=X)
    box(n+'_web',(w*.30,.004,h*.80),(0,-d*.55,.0),wm,bev=.001,seg=1,X=X)
    if clip: box(n+'_clip',(w*.34,.008,.014),(0,-d*.57,h*.10),polymer('#17191a'),bev=.002,X=X)
    for s_ in(-1,1): box(n+'_seam',(.0015,d*1.01,h*.9),(s_*w*.40,-.001,-.01),wm,bev=0,X=X)
def dress(m,team,split=False):
    v=m.v; E=team=='ember'; arm,W=m.arm,m.W; hz=v[m.idx('joint-head')].mean(0)[2]; ez=m.eye['l'][2]; ey=m.eye['l'][1]; ex=abs(m.eye['l'][0])
    main=fabric('#6b3423','#3f2219') if E else fabric('#2d5452','#1c3536'); sub=fabric('#2b2a27','#1d1b19') if E else fabric('#1f2f35','#141f24'); gearf=fabric('#6d5f43','#443a28',fold=.35) if E else fabric('#8d8a78','#5c5a4c',fold=.35); wm=webbing('#4b412c') if E else webbing('#56564a'); acc=fabric('#a77a27','#6f4f1b',fold=1.4); pm=polymer('#17191a'); gm=gunmetal(); le=leather('#1f1a16') if E else leather('#191b1c')
    ax=lambda x,y,z: abs(x)>.17 and z<1.50 and z>.95
    # skin around the eyes + balaclava
    eyeband=lambda x,y,z: abs(z-ez)<.019 and abs(x)<.056 and y<ey+.03
    part('Head_skin',v,m.sel(m.body,lambda x,y,z:z>1.50 and abs(x)<.12),W,arm,skin(),sub=2)
    part('Head_balaclava',v,m.sel(m.body,lambda x,y,z:z>1.50 and abs(x)<.12 and not eyeband(x,y,z)),W,arm,fabric('#1b1b1a','#121211',fold=.4),off=.0045,smooth=2,thick=.002,sub=2)
    for k in 'lr':
        c=m.eye[k]; m.rigid('head',lambda c=c:(ball('Eye',c,(.0127,)*3,flat('#c9c2b6',.18)),ball('Iris',V(c)+V((0,-.0085,0)),(.0058,.0052,.0058),flat('#2b1a10',.08)),ball('Pupil',V(c)+V((0,-.0112,0)),(.0026,.0028,.0026),flat('#020202',.05))))
    # trousers and jacket
    waist=.985
    part('Legs_trousers',v,m.sel(m.t,lambda x,y,z:.15<z<waist+.012 and abs(x)<.36 and not ax(x,y,z)),W,arm,sub,off=lambda c:.012+.020*max(0,1-abs(c[2]-.33)/.30)+.004*(c[2]>.6)*(c[2]<.93)-.010*(c[2]>.94),smooth=3,thick=.003,sub=2,disp=.013,dsc=.11)
    for nm,KK in ((('Torso_jacket',lambda x:abs(x)<.215),('Arms_sleeve',lambda x:abs(x)>=.200)) if split else (('Torso_jacket',lambda x:True),)):
        part(nm,v,m.sel(m.t,lambda x,y,z:KK(x) and (z>waist-.030 or ax(x,y,z)) and not(abs(x)>.17 and z<.9)),W,arm,main,off=lambda c:.011+.012*(abs(c[0])>.21)+.014*max(0,1-abs(c[2]-waist)/.10),smooth=3,thick=.003,sub=2,disp=.012,dsc=.10)
    # the glove is every face that moves with the hand or a finger, plus a short piece of the wrist
    hv={}
    for bn,l in W.items():
        fingerlike=bn.startswith(('hand_','thumb_','index_','middle_','ring_','pinky_'))
        for i,w in l:
            if fingerlike: hv[i]=hv.get(i,0)+w
    wrist={k:V(arm.data.bones['hand_'+k].head_local) for k in 'rl'}
    def gloved(q): c=m.cen(q); near=min((V(c)-wrist[k]).length for k in 'rl'); return min(hv.get(i,0) for i in q)>.35 or (near<.055 and max(hv.get(i,0) for i in q)>.02)
    part('Hands_glove',v,[q for q in m.body if gloved(q)],W,arm,leather('#24211d') if E else leather('#20262a'),off=.0028,sub=2,thick=.001)
    for s in(-1,1):
        k='r' if s<0 else 'l'; wr=V(arm.data.bones['hand_'+k].head_local); el=V(arm.data.bones['lowerarm_'+k].head_local); d=(wr-el).normalized()
        m.rigid('lowerarm_'+k,lambda:(tube('Cuff',wr-d*.050,wr-d*.012,.041,wm,r2=.037),tube('CuffStrap',wr-d*.036,wr-d*.022,.0415,pm,r2=.0405)))
        hb=arm.data.bones['middle_01_'+k]; 
        # knee pads and boots
        kn=V(arm.data.bones['calf_'+k].head_local); m.rigid('calf_'+k,lambda:(box('Knee_pad',(.115,.055,.150),kn+V((s*.004,-.074,-.012)),pm if not E else leather('#2a241d'),bev=.026,seg=4,top=(.9,.8)),box('Knee_shell',(.082,.030,.098),kn+V((s*.004,-.098,-.008)),paint('#b7b19b') if not E else paint('#5b5138'),bev=.014,seg=3,top=(.8,.7)),tube('Knee_strapA',kn+V((0,0.004,.045)),kn+V((0,.004,.068)),.081,wm,r2=.083),tube('Knee_strapB',kn+V((0,.012,-.085)),kn+V((0,.012,-.064)),.077,wm,r2=.078)))
        an=V(arm.data.bones['foot_'+k].head_local); to=V(arm.data.bones['foot_'+k].tail_local); fd=(to-an); fd.z=0; fd.normalize(); ang=math.atan2(fd.x,-fd.y)
        def boot():
            X=M.Translation((an.x,an.y,0))@M.Rotation(ang,4,'Z'); sole=polymer('#141312')
            prof('Boot_sole',[(.085,.0),(.088,.030),(-.03,.027),(-.18,.030),(-.205,.036),(-.200,.012),(-.165,.0),(-.045,.002),(-.02,.010),(.02,.010),(.03,.0)],.104,sole,X,.010,seg=3)
            for i in range(9): bx('Boot_lug',(.108,.010,.012),(0,-.175+i*.028,.008),sole,X,.002)
            for i in range(6): t=i/5; y=-.108+.060*t; z=.092+.125*t; tube('Boot_lace',V((-.026,y-.020*(1-t),z)),V((.026,y-.020*(1-t),z)),.0026,wm,X=X)
            box('Boot_cap',(.092,.070,.050),(0,-.163,.052),le,bev=.024,seg=4,top=(.86,.75),X=X)
        m.rigid('foot_'+k,boot)
        part('Boots_leather',v,m.sel(m.t,lambda x,y,z:z<.27 and x*s>0),W,arm,le,off=lambda c:.013+.010*(c[2]>.13)+.004*(c[2]<.1),smooth=4,thick=.004,sub=2,disp=.006,dsc=.05)
    # belt, holster, utility
    def belt():
        z=waist-.012; ring=[]
        for i in range(29): a=2*math.pi*i/28; ring.append(V((.196*math.sin(a),.010-.160*math.cos(a),z)))
        strap('Belt',ring,.046,wm,.007,[V((math.sin(2*math.pi*(i+.5)/28),-math.cos(2*math.pi*(i+.5)/28),0)) for i in range(28)])
        box('Belt_buckle',(.060,.012,.040),(0,-.160,z),gm,bev=.004); pouch('Util_pouchL',(.165,-.098,z-.045),(.070,.050,.105),gearf,wm,rz=.95); pouch('Util_back',(.10,.135,z-.035),(.11,.060,.11),gearf,wm,rz=2.7); pouch('Util_back2',(-.05,.150,z-.035),(.12,.060,.11),gearf,wm,rz=3.2)
        grenade_r(M.Translation((.080,-.182,z-.030))@M.Rotation(.4,4,'Z')); strap('Util_gstrap',[(.080,-.220,z-.055),(.080,-.220,z+.018)],.018,wm)
    m.rigid('pelvis',belt)
    def hol():
        X=M.Translation((-.225,-.012,.835))@M.Rotation(.10,4,'Y'); box('Holster_plate',(.014,.115,.200),(.018,0,0),pm,bev=.006,X=X); box('Holster_body',(.040,.105,.150),(-.006,-.008,-.022),pm,bev=.010,seg=3,top=(1,1.15),X=X); tern_r(X@M.Translation((-.006,.030,.085))@M.Rotation(math.radians(90),4,'X'))
        for z in(.06,-.05): tube('Holster_strap',(-.128,.0,.835+z),(-.128,.0,.858+z),.106,wm)
    m.rigid('thigh_r',hol)
    if E:
        def pot(): # steel helmet with a flared rim, worn over the balaclava, with a cloth band
            top=max(v[i][2] for q in m.body for i in q)+.020; cy=ey+.094; zf=ez+.036; n=36; hp=paint('#4a4a35','#33301f'); vs=[]; fs=[]
            prf=[(0.,1.),(.34,.965),(.62,.85),(.82,.66),(.94,.42),(1.,.16),(1.03,.05),(1.10,-.045),(1.115,-.075)]
            for r_,h in prf:
                for i in range(n): a=2*math.pi*i/n; c=math.cos(a); base=zf-.030*(.5+.5*c); vs.append((r_*.112*math.sin(a),cy+r_*.134*c,base+(top-base)*h))
            for j in range(len(prf)-1): fs+=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for i in range(n)]
            me=bpy.data.meshes.new('pot'); me.from_pydata(vs,[],fs); o=_o('Helm_pot',me,hp); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.0022; q.offset=-1; q=o.modifiers.new('u','SUBSURF'); q.levels=q.render_levels=1
            ring=[]; zb=zf+.022
            for i in range(25): a=2*math.pi*i/24; ring.append(V((.1155*math.sin(a),cy+.1375*math.cos(a),zb-.024*(.5+.5*math.cos(a)))))
            strap('Helm_band',ring,.020,acc,.003,[V((math.sin(2*math.pi*(i+.5)/24),math.cos(2*math.pi*(i+.5)/24),0)) for i in range(24)])
            for s in(-1,1): strap('Helm_strap',[(s*.100,ey+.080,ez+.026),(s*.078,ey+.050,ez-.060),(s*.040,ey+.006,ez-.112),(0,ey-.002,ez-.118)],.013,wm,.004,[(s,0,0),(s,-.5,0),(s*.4,-1,-.4)])
        m.rigid('head',pot)
        part('Head_scarf',v,m.sel(m.body,lambda x,y,z:1.485<z<1.60 and abs(x)<.11 and z<ez-.085),W,arm,acc,off=lambda c:.030+.012*(c[1]<-.03),smooth=3,thick=.006,sub=2,disp=.022,dsc=.055)
        part('Vest_rig',v,m.sel(m.t,lambda x,y,z:1.10<z<1.245 and abs(x)<.21),W,arm,gearf,off=.030,smooth=2,thick=.005,sub=2,disp=.006)
        def rigg():
            for i,x in enumerate((-.105,-.035,.035,.105)): pouch('Vest_mag',(x,-.165+abs(x)*.22,1.165),(.062,.042,.150),gearf,wm,rz=x*2.6)
            strap('Vest_strap',[(-.085,-.160,1.245),(-.100,-.176,1.33),(-.108,-.150,1.43),(-.105,-.055,1.522),(-.095,.030,1.51)],.040,gearf,.009,[(0,-1,0),(0,-1,.2),(0,-.7,.7),(0,-.1,1)]); strap('Vest_strap',[(.085,-.160,1.245),(.100,-.176,1.33),(.108,-.150,1.43),(.105,-.055,1.522),(.095,.030,1.51)],.040,gearf,.009,[(0,-1,0),(0,-1,.2),(0,-.7,.7),(0,-.1,1)])
            pouch('Vest_radio',(.100,-.166,1.335),(.050,.034,.085),pm,wm,flap=False,rz=.2); tube('Vest_ant',(.115,-.160,1.37),(.125,-.150,1.52),.003,pm)
        m.rigid('spine_03',rigg)
        for s,k in((-1,'r'),(1,'l')):
            a=V(arm.data.bones['upperarm_'+k].head_local); b=V(arm.data.bones['lowerarm_'+k].head_local); m.rigid('upperarm_'+k,lambda:tube('Arm_band',a+(b-a)*.52,a+(b-a)*.72,.073,acc,r2=.070)) if s>0 else None
    else:
        hm=paint('#39504c','#59604f')
        part('Head_helmet',v,m.sel(m.body,lambda x,y,z:z>ez+.030+.10*max(0,y-ey-.05)*-.6 and abs(x)<.12),W,arm,hm,off=lambda c:.026,smooth=8,thick=.006,sub=2)
        def head():
            box('Helmet_mount',(.040,.016,.034),(0,ey-.052,ez+.082),gm,bev=.003,rot=(-.35,0,0))
            for s in(-1,1):
                box('Helmet_rail',(.010,.085,.018),(s*.103,ey+.095,ez+.045),pm,bev=.003); tube('Comms_cup',(s*.083,ey+.100,ez-.022),(s*.116,ey+.100,ez-.022),.034,polymer('#23292a')); tube('Comms_cap',(s*.115,ey+.100,ez-.022),(s*.121,ey+.100,ez-.022),.024,hm)
                strap('Helmet_strap',[(s*.084,ey+.075,ez+.010),(s*.074,ey+.045,ez-.060),(s*.040,ey+.004,ez-.112),(0,ey-.004,ez-.118)],.014,wm,.004,[(s,0,0),(s,-.5,0),(s*.4,-1,-.4)])
            pts=[]
            limb('Comms_mic',(-.108,ey+.085,ez-.035),(-.060,ey-.020,ez-.080),.0026,.0026,pm); limb('Comms_micend',(-.060,ey-.020,ez-.080),(-.040,ey-.030,ez-.082),.007,.007,pm)
            # wrap-around ballistic visor
            n=22; vs=[]; 
            for z,rx,yo in((ez+.032,.094,0.),(ez-.012,.096,-.004),(ez-.040,.088,.004)):
                for i in range(n+1): a=math.radians(-78+156*i/n); vs.append((rx*math.sin(a),ey+.052+yo-.094*math.cos(a),z+(.012*(1-math.cos(a*1.0)) if z<ez-.03 else 0)))
            me=bpy.data.meshes.new('visor'); me.from_pydata(vs,[],[(r*(n+1)+i,r*(n+1)+i+1,(r+1)*(n+1)+i+1,(r+1)*(n+1)+i) for r in(0,1) for i in range(n)]); o=_o('Head_visor',me,flat('#0c1214',.06,.35)); q=o.modifiers.new('s','SOLIDIFY'); q.thickness=.0025
            fr=[V(vs[i]) for i in range(n+1)]; strap('Visor_frame',fr,.010,pm,.006,[(p.x,p.y-ey-.052,0) for p in fr[:-1]])
        m.rigid('head',head)
        part('Vest_carrier',v,m.sel(m.t,lambda x,y,z:1.09<z<1.445 and abs(x)<(.150 if z>1.30 else .22)),W,arm,gearf,off=.026,smooth=3,thick=.012,sub=2,disp=.006)
        def vest():
            box('Vest_plate',(.250,.030,.300),(0,-.158,1.285),gearf,bev=.013,seg=3,top=(.80,1),rot=(.04,0,0)); box('Vest_backplate',(.27,.045,.31),(0,.128,1.30),gearf,bev=.016,seg=3,top=(.82,1)); pouch('Vest_hydra',(0,.165,1.31),(.17,.05,.25),gearf,wm)
            for z in(1.305,1.335,1.365,1.395): strap('Vest_molle',[(-.100,-.176,z),(.100,-.176,z)],.013,wm,.004)
            for x in(-.078,0,.078): pouch('Vest_mag',(x,-.196,1.205),(.070,.040,.140),gearf,wm)
            for s in(-1,1): strap('Vest_shoulder',[(s*.092,-.160,1.41),(s*.100,-.120,1.475),(s*.100,-.040,1.515),(s*.092,.060,1.50),(s*.088,.120,1.43)],.052,gearf,.014,[(0,-.8,.5),(0,-.4,1),(0,.1,1),(0,.6,1)])
            pouch('Vest_radio',(-.150,-.150,1.345),(.046,.036,.10),pm,wm,flap=False,rz=-.5); tube('Vest_ant',(-.165,-.145,1.39),(-.185,-.120,1.60),.003,pm); box('Vest_patch',(.075,.004,.028),(.040,-.181,1.422),fabric('#a77a27','#8a641f',fold=0.),bev=.001)
        m.rigid('spine_03',vest)
        for s,k in((-1,'r'),(1,'l')):
            a=V(arm.data.bones['lowerarm_'+k].head_local); b=V(arm.data.bones['hand_'+k].head_local); X=frame(a+(b-a)*.10,(b-a),(s*.2,1,.4)); m.rigid('lowerarm_'+k,lambda:(box('Elbow_pad',(.090,.040,.12),(0,.032,-.005),pm,bev=.020,seg=4,X=X),box('Elbow_shell',(.066,.024,.080),(0,.048,-.005),paint('#b7b19b'),bev=.011,seg=3,X=X)))
G_R=dict(index=(18,12,8),all=(62,72,45),thumb=[('n',0),('x',18),('x',22)]); G_L=dict(all=(38,46,30),thumb=[('n',0),('x',10),('x',10)])
def hold(m,w,O,d,roll=0,fore=.27,**k):
    X=aim(O,d,roll); RITEMS[w](X); r=X.to_3x3(); L=lambda *p:X@V(p); Dv=lambda *p:r@V(p)
    R=(L(-.026,.094,-.030),Dv(.10,-1,-.06),Dv(1,.15,0),(-.8,.35,-.7)); Lh=(L(.050,-fore+.050,-.036 if w=='ironhorn' else -.016),Dv(-.52,-.80,.10),Dv(-.35,0,1),(.55,.25,-1))
    pose(m.arm,R,Lh,dict(r=G_R,l=G_L),**k); m.settle()
def studio(warm=1.):
    world((.30,.35,.38),.42); light((-2.0,-2.6,3.0),(0,0,1.3),150,1.1,(1,.95,.88)); light((2.2,1.8,2.4),(0,0,1.3),260,.7,(.70,.90,1)); light((-2.2,1.6,1.9),(0,0,1.2),200,.6,(1,.66,.36)); light((1.8,-3,1.0),(0,0,1),35,2.)
if __name__=='__main__':
    Q='-q' in sys.argv; ts=[a for a in sys.argv[1:] if a in('ember','reef')] or ['ember','reef']
    for team in ts:
        rscene(); m=Man(); dress(m,team)
        hold(m,'ironhorn' if team=='ember' else 'swiftlet',(-.075,-.315,1.235),(.74,-.58,-.30),fore=.27 if team=='ember' else .165,hd=(4,0,-10))
        studio(); cam((-.55,-4.4,1.25),(.03,-.05,.93),70); render(f'/tmp/q_{team}.png' if Q else ART+f'r_{team}.png',*((700,1050) if Q else (1280,1920)),True,18 if Q else 48)
        cam((-.38,-1.9,1.52),(.02,-.12,1.40),70); render(f'/tmp/q_{team}_bust.png' if Q else ART+f'r_{team}_bust.png',*((700,700) if Q else (1400,1400)),True,18 if Q else 48)
        if not Q: bpy.ops.wm.save_as_mainfile(filepath=OUT+f'char_{team}.blend')
        print('OK',team,flush=True)

def in_hand(m,side,fd,pn,fn):
    """place an item in a closed hand after posing; item -Y goes to the thumb side"""
    b=m.arm.pose.bones['hand_'+side]; fy=V(fd).normalized(); n=V(pn); n=(n-fy*n.dot(fy)).normalized(); w=b.head.copy(); th=n.cross(fy)*(-1 if side=='r' else 1)
    return w,fy,n,th
