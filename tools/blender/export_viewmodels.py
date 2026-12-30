"""First-person weapon models for Godot: original weapons with baked textures. The hands come from export_hands.py.
Usage: python3 export_viewmodels.py [-m] [names]"""
from hands import *
# name: height of the sight line
SPEC=dict(ironhorn=.1025,swiftlet=.1130,bulkhead=.0875,heron=.128,tern=.0818,knife=0.,grenade=0.,smoke=0.,flash=0.,decoy=0.,charge=0.)
THROWN=('grenade','smoke','flash','decoy')
from export_viewmodels_bake import bake,bake_shape
# which objects move on their own while reloading or cycling
MOVES=dict(ironhorn=dict(mag=('Ironhorn_mag',),bolt=('Ironhorn_chg','Ironhorn_carrier')),swiftlet=dict(mag=('Swiftlet_mag','Swiftlet_mb'),bolt=('Swiftlet_chg',)),bulkhead=dict(mag=('Loose',),bolt=('Bulkhead_pump','Bulkhead_rib')),heron=dict(mag=('Heron_mag',),bolt=('Heron_bolt')),tern=dict(mag=('Tern_clip',),bolt=('Tern_slide','Tern_ser','Tern_bore','Tern_port','Tern_fs','Tern_rs')),knife=dict(mag=(),bolt=()),charge=dict(mag=(),bolt=()),**{k:dict(mag=tuple(p+q for p in('Squall_','Fogbank_','Whiteout_','Parrot_') for q in('ring',)),bolt=()) for k in THROWN})
meta={}
want=[a for a in sys.argv[1:] if not a.startswith('-')]
for name,sz in SPEC.items():
    if want and name not in want: continue
    rscene(); X,objs=weapon(name); r=X.to_3x3()
    if name=='heron':
        for o in list(bpy.data.objects):
            if o.name.startswith('Heron_gl') and not o.name.startswith('Heron_glr'): o.data.materials[0]=flat('#123a3e',.08,.5)
    c=lambda p:[round(-p.x,4),round(p.z,4),round(p.y,4)]
    P_={**{k:dict(muzzle=(0,0,0),port=(0,0,0),mag=(.03,.014,.01),bolt=(0,0,0)) for k in('knife','charge',*THROWN)},**dict(ironhorn=dict(muzzle=(0,-.553,.056),port=(-.02,-.070,.060),mag=(0,-.122,-.05),bolt=(-.041,-.107,.060)),swiftlet=dict(muzzle=(0,-.374,.056),port=(-.02,-.056,.076),mag=(0,-.110,-.05),bolt=(.035,-.2765,.098)),bulkhead=dict(muzzle=(0,-.562,.066),port=(-.02,-.055,.062),mag=(0,-.04,.004),bolt=(0,-.29,.030)),heron=dict(muzzle=(0,-.864,.066),port=(-.018,-.055,.072),mag=(0,-.112,-.01),bolt=(-.05,.067,.037)),tern=dict(muzzle=(0,-.154,.0605),port=(-.014,-.045,.0665),mag=(0,.031,-.065),bolt=(0,-.02,.058)))}[name]
    meta=dict(sight=c(X@V((0,-.06,sz))-EYE),forward=c(r@V((0,-1,0))),up=c(r@V((0,0,1))),middle=c(X@V((0,0,0))-EYE),axis=c(X@V((0,0,.070))-EYE),**{k:c(X@V(v)-EYE) for k,v in P_.items()},**(dict(lens=c(X@V((0,.0690,.128))-EYE),lens_radius=.0166) if name=='heron' else {}),**(dict(screen=c(X@V((-.045,.030,.0383))-EYE),screen_right=c(r@V((1,0,0))),screen_up=c(r@V((0,1,0)))) if name=='charge' else {}))
    p=GAME+'viewmodels.json'; old=json.load(open(p)) if os.path.exists(p) else {}; old[name]=meta; json.dump(old,open(p,'w'),indent=1)
    if '-m' in sys.argv: print('META',name,flush=True); continue
    PARTS=['body','mag','bolt']
    for o in objs:
        o['part']=next((k for k,v in MOVES[name].items() if v and o.name.startswith(v)),'body')
        k=o['part']; bake_modifiers(o); o.data.transform(o.matrix_world); o.matrix_world=M(); o.vertex_groups.clear(); o.vertex_groups.new(name=k).add(list(range(len(o.data.vertices))),1.,'REPLACE')
    for x in list(bpy.data.objects):
        if x.type=='MESH' and x not in objs: bpy.data.objects.remove(x)
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=objs[0]; o.name='view_'+name; me=o.data
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    tri=sum(len(p.vertices)-2 for p in me.polygons)
    if tri>24000: d=o.modifiers.new('d','DECIMATE'); d.ratio=24000/tri; bpy.ops.object.modifier_apply(modifier='d')
    me.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.0010); bpy.ops.object.mode_set(mode='OBJECT')
    col=bake(o,'Base Color','',2048,True); ro=bake(o,'Roughness','',1024,False)[...,0]; mt=bake(o,'Metallic','',1024,False)[...,0]
    # Parts that slide out must not carry the shadow of the place they rest in, so they stand apart while the shadows are baked.
    gi_={g.index:g.name for g in o.vertex_groups}; part=[gi_[max(v.groups,key=lambda q:q.weight).group] if v.groups else 'body' for v in me.vertices]; apart=V(((.4,0,0)))
    def move(k):
        for v,p_ in zip(me.vertices,part): v.co+=k*{'bolt':1,'mag':2}.get(p_,0)*apart
        me.update()
    move(1); nm,ao=bake_shape(o,2048); move(-1); save_img(f'view_{name}_normal.png',nm); save_img(f'view_{name}_colour.png',col); save_img(f'view_{name}_surface.png',np.stack([ao,ro,mt],-1))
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
