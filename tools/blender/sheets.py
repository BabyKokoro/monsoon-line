from human import *
Q='-q' in sys.argv; A='/tmp/q_' if Q else ART
GR=dict(Head=(0,0,.20),Eye=(0,0,.20),Iris=(0,0,.20),Pupil=(0,0,.20),Helmet=(0,0,.20),Comms=(0,0,.20),Visor=(0,0,.20),Torso=(0,0,0),Arms=(.17,0,.03),Arm=(.17,0,.03),Elbow=(.17,0,.03),Hands=(.30,0,-.07),Cuff=(.30,0,-.07),CuffStrap=(.30,0,-.07),Legs=(0,0,-.12),Knee=(0,0,-.12),Boots=(0,0,-.30),Boot=(0,0,-.30))
def key(n): return n.split('.')[0].split('_')[0]
if 'parts' in sys.argv or len([a for a in sys.argv[1:] if a!='-q'])==0:
  for team in('ember','reef'):
    rscene(); m=Man(); dress(m,team,split=True); m.settle(); bpy.context.view_layer.update()
    for o in list(bpy.data.objects):
        if o.type!='MESH': continue
        k=key(o.name)
        if k in('Vest',): d=V((1.28,0,.16))
        elif k in('Belt','Util','Squall'): d=V((1.28,0,-.16))
        elif k in('Holster','Tern'): d=V((1.50,0,-.42))
        else:
            c=GR.get(k,(0,0,0)); 
            if k in('Arms','Arm','Elbow','Hands','Cuff','CuffStrap'):
                bb=sum((o.matrix_world@V(q) for q in o.bound_box),V())/8
                if abs(bb.x)<.05: # both sides in one mesh: split into left and right
                    o2=o.copy(); o2.data=o.data.copy(); bpy.context.scene.collection.objects.link(o2)
                    import bmesh
                    for ob,sg in((o,1),(o2,-1)):
                        bm=bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.x*sg<0],context='VERTS'); bm.to_mesh(ob.data); bm.free(); ob.matrix_world=M.Translation((c[0]*sg,0,c[2]))@ob.matrix_world
                    continue
                d=V((c[0]*(1 if bb.x>0 else -1),0,c[2]))
            else: d=V(c)
        o.matrix_world=M.Translation(d)@o.matrix_world
    for o in bpy.data.objects:  # armature modifiers are at rest here, drop them so offsets apply cleanly
        for md in list(o.modifiers) if o.type=='MESH' else []:
            if md.type=='ARMATURE': o.modifiers.remove(md)
    studio(); light((3,-3,2.6),(1.3,0,1.1),120,1.5); cam((.42,-9,.86),(.42,0,.86),60,2.72); render(A+f'r_parts_{team}.png',*((600,600) if Q else (1800,1800)),True,14 if Q else 40); print('OK parts',team,flush=True)
FIST=dict(all=(68,78,50),thumb=[('n',10),('x',30),('x',30)]); BALL=dict(all=(42,52,34),thumb=[('n',0),('x',26),('x',20)]); FLAT=dict(all=(22,26,18),thumb=[('n',0),('x',14),('x',12)])
REL=(( .30,-.12,.95),(0,0,-1),(-1,0,0),(.4,.6,-.3))
for g in('rifle','knife','grenade','charge'):
    if len([a for a in sys.argv[1:] if a!='-q']) and g not in sys.argv: continue
    team='ember' if g in('rifle','grenade') else 'reef'; rscene(); m=Man(); dress(m,team)
    if g=='rifle': hold(m,'ironhorn',(-.075,-.315,1.235),(.74,-.58,-.30),fore=.27,hd=(4,0,-10)); c=((-.02,-1.25,1.40),(.03,-.32,1.19),56)
    elif g in('knife','grenade'):
        fd=(.30,-.95,.12) if g=='knife' else (.25,-.70,.66); pn=(1,.30,.05) if g=='knife' else (.75,.62,.25); W=(-.19,-.33,1.26) if g=='knife' else (-.20,-.30,1.36)
        pose(m.arm,(W,fd,pn,(-.7,.4,-.8)),REL,dict(r=FIST if g=='knife' else BALL,l=FLAT),hd=(4,0,0)); m.settle(); w,fy,n,th=in_hand(m,'r',fd,pn,None)
        if g=='knife':
            c0=w+fy*.092+n*.030; y=-(th+fy*.25).normalized(); z=-(fy-y*fy.dot(y)).normalized(); x=y.cross(z); knife_r(M.Translation(c0-y*.0)@M((x,y,z)).transposed().to_4x4())
        else:
            c0=w+fy*.095+n*.048; z=(th+V((0,0,.6))).normalized(); y=(n-z*n.dot(z)).normalized(); x=y.cross(z); grenade_r(M.Translation(c0)@M((x,y,z)).transposed().to_4x4())
        c=((.50,-1.15,1.55),(-.13,-.40,1.32),62)
    else:
        X=M.Translation((0,-.40,1.17))@M.Rotation(math.radians(38),4,'X'); charge_r(X); r=X.to_3x3()
        def H(s): return (X@V((s*.172,.080,-.050)),r@V((-s*.50,-.85,.05)),r@V((-s*.75,.35,.70)),(s*.9,.2,-.6))
        pose(m.arm,H(-1),H(1),dict(r=FLAT,l=FLAT),hd=(16,0,0)); m.settle(); c=((.32,-1.25,1.62),(0,-.36,1.20),60)
    studio(); cam(*c); render(A+f'r_grip_{g}.png',*((480,360) if Q else (1440,1080)),True,16 if Q else 44); print('OK grip',g,flush=True)
