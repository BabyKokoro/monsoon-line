"""First-person weapon models for Godot: original weapon, gloved hands and sleeves in one mesh with baked textures.
Usage: python3 export_viewmodels.py [names]"""
from export_game import *
from progress_art import *
EYE=V((-.02,-.02,1.690)); O=V((-.125,-.375,1.505)); AIM=(.035,-1,.015); TEAM='reef'
# name: distance of the left hand along the barrel, height of the sight line
SPEC=dict(ironhorn=.1025,swiftlet=.1130,bulkhead=.0875,heron=.128,tern=.0755,knife=0.,grenade=0.,smoke=0.,flash=0.,decoy=0.)
THROWN=('grenade','smoke','flash','decoy')
from export_viewmodels_bake import bake,bake_shape
LEFT=dict(
 ironhorn=((.058,-.195,-.036),(-.40,-.90,.10),(-.42,.10,.90),(34,54,40),(28,44,34),[('n',-34),('x',8),('x',8)],(.5,.2,-1)),
 swiftlet=((.056,-.160,-.016),(-.40,-.90,.10),(-.42,.10,.90),(34,54,40),(28,44,34),[('n',-34),('x',8),('x',8)],(.5,.2,-1)),
 bulkhead=((.058,-.210,-.026),(-.40,-.90,.10),(-.42,.10,.90),(34,54,40),(28,46,34),[('n',-34),('x',8),('x',8)],(.5,.2,-1)),
 heron=((.056,-.225,-.022),(-.40,-.90,.10),(-.42,.10,.90),(34,54,40),(28,46,34),[('n',-34),('x',8),('x',8)],(.5,.2,-1)),
 tern=((.056,.078,-.050),(-.50,-.85,.12),(-.82,.05,.20),(52,60,34),(48,58,34),[('n',-26),('x',6),('x',8)],(.6,.25,-1)),
 item=((.150,.000,.040),(-.95,-.25,.10),(.05,.25,-1.),(44,60,40),(30,52,34),[('n',-20),('x',12),('x',12)],(1.,.2,-.55)))
# where the right fist is held for the knife and the grenades: origin and direction of an imagined pistol
FIST=dict(knife=((-.150,-.420,1.548),(.40,-.85,.18),32),grenade=((-.165,-.440,1.560),(.45,-.82,.28),0))   # the hand continues the line of the forearm
# trigger finger: three curls and a sideways turn, solved so that the pad lies on each trigger
INDEX=dict(ironhorn=(-14,12,56,7.7),swiftlet=(-15,15,57,-7.1),bulkhead=(-19,30,58,-7.8),heron=(-16,17,57,2.4),tern=(-12,0,58,-8.9))
G_ONE=dict(index=(18,12,8),all=(64,74,46),thumb=[('n',20),('y',-25),('x',-20)])
G_OPEN=dict(index=(34,48,30),all=(42,56,36),thumb=[('n',0),('x',6),('x',10)]); G_FIST=dict(index=(58,78,50),all=(66,82,52),thumb=[('n',20),('y',-25),('x',-20)])
def on_fist(name,X):
    if name=='knife': return X@M.Translation((0,.018,-.038))@M.Rotation(math.radians(-90+42),4,'X')@M.Rotation(math.radians(38),4,'Y')   # the handle lies slanted across the palm
    return X@M.Translation((.016,.014,-.040 if name=='grenade' else -.046))
# which objects move on their own while reloading or cycling
MOVES=dict(ironhorn=dict(mag=('Ironhorn_mag',),bolt=('Ironhorn_chg','Ironhorn_carrier')),swiftlet=dict(mag=('Swiftlet_mag','Swiftlet_mb'),bolt=('Swiftlet_chg',)),bulkhead=dict(mag=('Loose',),bolt=('Bulkhead_pump','Bulkhead_rib')),heron=dict(mag=('Heron_mag',),bolt=('Heron_boltb','Heron_bolth','Heron_boltk')),tern=dict(mag=('Tern_clip',),bolt=('Tern_slide','Tern_ser','Tern_bore','Tern_port','Tern_fs','Tern_rs')),knife=dict(mag=(),bolt=()),**{k:dict(mag=tuple(p+q for p in('Squall_','Fogbank_','Whiteout_','Parrot_') for q in('ring',)),bolt=()) for k in THROWN})
def cut_sides(o):
    """left and right halves of a garment, split before posing"""
    out=[]
    for sg,k in((1,'arm_l'),(-1,'arm_r')):
        c=o.copy(); c.data=o.data.copy(); bpy.context.scene.collection.objects.link(c); bm=bmesh.new(); bm.from_mesh(c.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.x*sg<.20],context='VERTS'); bm.to_mesh(c.data); bm.free(); c['part']=k; out.append(c)
    bpy.data.objects.remove(o); return out
meta={}
want=[a for a in sys.argv[1:] if a not in('-p','-m')]; LOOK='-p' in sys.argv   # -p: only a quick picture from the player's eye
for name,sz in SPEC.items():
    if want and name not in want: continue
    item=name=='knife' or name in THROWN; fist='knife' if name=='knife' else 'grenade'
    rscene(); m=Man(); dress(m,TEAM); g0=O+V((.045,-.22,.025)) if name=='tern' else O; elbow_=(-1.,.2,-.25) if item or name=='tern' else (-.8,.35,-.7); X=aim(*FIST[fist]) if item else aim(g0,AIM); RITEMS[name](on_fist(name,X) if item else X)
    r=X.to_3x3(); L_=lambda p:X@V(p); Dv=lambda p:r@V(p); lw,lf,ln,lc,li,lt,lp=LEFT['item' if item else name]
    if LOOK and (name in('knife','tern')): lw=(.3,.1,-.6)   # the left hand is out of sight most of the time
    rw=(-.026,.094,-.030) if item else (-.0445,.1185,-.022) if name=='tern' else (-.0465,.1185,-.030)   # the web of the hand sits behind the grip
    pose(m.arm,(L_(rw),Dv((.10,-1,-.06)),Dv((1,.15,0)),elbow_),(L_(lw),Dv(lf),Dv(ln),lp),dict(r=(G_FIST if name=='knife' else G_OPEN) if item else dict(G_ONE if name=='tern' else G_R,index=INDEX[name]),l=dict(all=lc,index=li,thumb=lt))); m.settle(); FP=m.arm.pose.bones['index_02_r'].head.copy()
    holster={o for o,b in m.gear if o.name.startswith(('Tern','Squall'))}
    if name=='heron':
        for o in list(bpy.data.objects):
            if o.name.startswith('Heron_gl'): o.data.materials[0]=flat('#123a3e',.08,.5)
    if name=='tern': bx('Tern_clip',(.020,.030,.100),(0,.030,-.050),gunmetal('#3a3d3f'),X,.003,rot=(.33,0,0)); bx('Tern_clipbase',(.028,.046,.010),(0,.044,-.100),polymer('#1f2020'),X,.003,rot=(.33,0,0)); 
    if name=='bulkhead': # a shell in the fingers of the left hand, shown only while loading
        h=m.arm.pose.bones['middle_02_l'].tail; tube('Loose_shell',h+Dv((0,.022,.012)),h+Dv((0,-.030,.012)),.0092,flat('#8c2f1c',.5)); tube('Loose_brass',h+Dv((0,.034,.012)),h+Dv((0,.022,.012)),.0095,flat('#b08a3c',.3,.9))
    if name=='tern':
        for o in bpy.data.objects:
            if o.name.startswith('Tern_clipbase'): o.name='Tern_clip_base'
    pre={'ironhorn':'Ironhorn','swiftlet':'Swiftlet','bulkhead':('Bulkhead','Loose'),'heron':'Heron','tern':'Tern','knife':'Kelp','grenade':'Squall','smoke':'Fogbank','flash':'Whiteout','decoy':'Parrot'}[name]
    wl=(L_(lw)-EYE)
    fp=(L_((0,0,0))-EYE) if item else FP-EYE
    c=lambda p:[round(-p.x,4),round(p.z,4),round(p.y,4)]
    P_={**{k:dict(muzzle=(0,0,0),port=(0,0,0),mag=(.03,.014,.01),bolt=(0,0,0)) for k in('knife',*THROWN)},**dict(ironhorn=dict(muzzle=(0,-.553,.056),port=(-.02,-.070,.060),mag=(0,-.122,-.05),bolt=(-.041,-.107,.060)),swiftlet=dict(muzzle=(0,-.374,.056),port=(-.02,-.056,.076),mag=(0,-.110,-.05),bolt=(.035,-.2765,.098)),bulkhead=dict(muzzle=(0,-.562,.066),port=(-.02,-.055,.062),mag=(0,-.04,.004),bolt=(0,-.29,.030)),heron=dict(muzzle=(0,-.864,.066),port=(-.018,-.055,.072),mag=(0,-.112,-.01),bolt=(-.05,.067,.037)),tern=dict(muzzle=(0,-.154,.056),port=(-.014,-.045,.060),mag=(0,.040,-.09),bolt=(0,-.02,.055)))}[name]
    meta[name]=dict(sight=c(X@V((0,-.06,sz))-EYE),forward=c(r@V((0,-1,0))),up=c(r@V((0,0,1))),wrist_l=c(wl),finger=c(fp),**{k:c(X@V(v)-EYE) for k,v in P_.items()})
    p=GAME+'viewmodels.json'; old=json.load(open(p)) if os.path.exists(p) else {}; old.update(meta); json.dump(old,open(p,'w'),indent=1)
    if '-m' in sys.argv: print('META',name,flush=True); continue
    if LOOK:
        world((.6,.62,.64),.7); light((-1.5,1.0,3.2),(-.1,-.5,1.5),60,.9); light((1.5,-.2,2.4),(-.1,-.5,1.5),26,.9,(1,.8,.6))
        for o in m.arm.children_recursive if False else list(bpy.data.objects):
            if o.type=='MESH' and (o.name.startswith(('Head','Eye','Iris','Pupil','Helmet','Visor','Comms','Legs','Boot','Vest'))): o.hide_render=True
        if not item:
            t=X@V((0,-.03,.0)); cam(X@V((.30,-.22,.05)),t,50); bpy.context.scene.camera.data.clip_start=.02; render(f'/tmp/f_{name}.png',640,480,False,12)
        cam(EYE,EYE+V((0,-1,0)),50); c=bpy.context.scene.camera.data; c.sensor_fit='VERTICAL'; c.angle=math.radians(60); c.clip_start=.02; render(f'/tmp/v_{name}.png',800,450,False,12); print('LOOK',name,flush=True); continue
    objs=[]
    for o in list(bpy.data.objects):
        if o.type!='MESH' or o.hide_render or o in holster: continue
        n=o.name
        if n.startswith(('Hands_glove','Torso_jacket')): objs+=cut_sides(o)
        elif n.startswith('Cuff'): b=dict((id(a),q) for a,q in m.gear).get(id(o)) or next((q for a,q in m.gear if a==o),'lowerarm_l'); o['part']='arm_l' if b.endswith('_l') else 'arm_r'; objs.append(o)
        elif n.startswith(pre): o['part']=next((k for k,v in MOVES[name].items() if v and n.startswith(v)),'body'); objs.append(o)
    for o in objs:
        for q in o.modifiers:
            if q.type=='SUBSURF': q.levels=q.render_levels=1
            elif q.type=='BEVEL': q.segments=1
    bpy.context.view_layer.update()
    PARTS=['body','mag','bolt','arm_l','arm_r','finger']
    for o in objs:
        k=o['part']; fi=[o.vertex_groups[g].index for g in('index_02_r','index_03_r') if g in o.vertex_groups] if k=='arm_r' and not item and o.name.startswith('Hands') else []
        bake_modifiers(o); tip=[v.index for v in o.data.vertices if fi and sum(g.weight for g in v.groups if g.group in fi)>.5]; rest=sorted(set(range(len(o.data.vertices)))-set(tip))
        o.data.transform(o.matrix_world); o.matrix_world=M(); o.vertex_groups.clear(); o.vertex_groups.new(name=k).add(rest,1.,'REPLACE')
        if tip: o.vertex_groups.new(name='finger').add(tip,1.,'REPLACE')
    for x in list(bpy.data.objects):
        if x.type=='MESH' and x not in objs: bpy.data.objects.remove(x)
    for o in objs:
        if o.name.startswith('Torso'):
            bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.y>-.10 or v.co.z<1.05],context='VERTS'); bm.to_mesh(o.data); bm.free()
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=objs[0]; o.name='view_'+name; me=o.data
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    tri=sum(len(p.vertices)-2 for p in me.polygons)
    if tri>20000: d=o.modifiers.new('d','DECIMATE'); d.ratio=20000/tri; bpy.ops.object.modifier_apply(modifier='d')
    me.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.0010); bpy.ops.object.mode_set(mode='OBJECT')
    col=bake(o,'Base Color','',2048,True); ro=bake(o,'Roughness','',1024,False)[...,0]; mt=bake(o,'Metallic','',1024,False)[...,0]
    nm,ao=bake_shape(o,2048); save_img(f'view_{name}_normal.png',nm); save_img(f'view_{name}_colour.png',col); save_img(f'view_{name}_surface.png',np.stack([ao,ro,mt],-1))
    gi={g.index:PARTS.index(g.name) for g in o.vertex_groups}; me.materials.clear(); [me.materials.append(bpy.data.materials.new(k)) for k in PARTS]
    vp=[gi[max(v.groups,key=lambda q:q.weight).group] if v.groups else 0 for v in me.vertices]
    for p in me.polygons: p.material_index=vp[p.vertices[0]]
    me.transform(M.Translation(-EYE))
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.mesh.separate(type='MATERIAL'); got=[]
    for x in bpy.context.scene.objects:
        x.select_set(x.type=='MESH')
        if x.type=='MESH': k=x.data.materials[x.data.polygons[0].material_index].name.split('.')[0]; x.name=k; x.data.name=k; x.vertex_groups.clear(); got.append(k)
    bpy.ops.export_scene.gltf(filepath=GAME+f'view_{name}.glb',use_selection=True,export_format='GLB',export_yup=True)
    print('OK',name,'triangles',tri,'->',sum(len(x.data.loop_triangles) or sum(len(p.vertices)-2 for p in x.data.polygons) for x in bpy.context.scene.objects if x.type=='MESH'),sorted(got),flush=True)
