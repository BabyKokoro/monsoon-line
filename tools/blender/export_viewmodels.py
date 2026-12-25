"""First-person weapon models for Godot: original weapon, gloved hands and sleeves in one mesh with baked textures.
Usage: python3 export_viewmodels.py [names]"""
from export_game import *
from progress_art import bulkhead_r
RITEMS['bulkhead']=bulkhead_r
EYE=V((-.02,-.02,1.690)); O=V((-.125,-.375,1.505)); AIM=(.035,-1,.015)
SPEC=dict(ironhorn=('ember',.27,.127,0.),swiftlet=('reef',.165,.1185,0.),bulkhead=('ember',.29,.0875,0.),heron=('reef',.30,.128,0.),tern=('ember',.03,.0755,0.))
from export_viewmodels_bake import bake,bake_shape
LEFT=dict(
 ironhorn=((.056,-.195,-.014),(-.40,-.90,.10),(-.42,.10,.90),(34,54,40),(28,44,34),[('n',-34),('x',8),('x',8)],(.5,.2,-1)),
 swiftlet=((.034,-.080,-.030),(-.05,-1.,.05),(-1.,.05,.05),(66,76,48),(66,76,48),[('n',-30),('x',4),('x',14)],(.6,.2,-1)),
 bulkhead=((.058,-.210,-.026),(-.40,-.90,.10),(-.42,.10,.90),(34,54,40),(28,46,34),[('n',-34),('x',8),('x',8)],(.5,.2,-1)),
 heron=((.056,-.225,-.022),(-.40,-.90,.10),(-.42,.10,.90),(34,54,40),(28,46,34),[('n',-34),('x',8),('x',8)],(.5,.2,-1)),
 tern=((.056,.078,-.050),(-.50,-.85,.12),(-.82,.05,.20),(52,60,34),(48,58,34),[('n',-26),('x',6),('x',8)],(.6,.25,-1)))
# which objects move on their own while reloading or cycling
MOVES=dict(ironhorn=dict(mag=('Ironhorn_mag',),bolt=('Ironhorn_chg',)),swiftlet=dict(mag=('Swiftlet_mag','Swiftlet_mb','Swiftlet_mr'),bolt=()),bulkhead=dict(mag=('Loose',),bolt=('Bulkhead_pump','Bulkhead_rib')),heron=dict(mag=('Heron_mag',),bolt=('Heron_boltb','Heron_bolth','Heron_boltk')),tern=dict(mag=('Tern_clip',),bolt=('Tern_slide','Tern_ser','Tern_bore','Tern_port','Tern_fs','Tern_rs')))
def cut_sides(o):
    """left and right halves of a garment, split before posing"""
    out=[]
    for sg,k in((1,'arm_l'),(-1,'arm_r')):
        c=o.copy(); c.data=o.data.copy(); bpy.context.scene.collection.objects.link(c); bm=bmesh.new(); bm.from_mesh(c.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.x*sg<.20],context='VERTS'); bm.to_mesh(c.data); bm.free(); c['part']=k; out.append(c)
    bpy.data.objects.remove(o); return out
meta={}
for name,(team,fore,sz,_) in SPEC.items():
    if len(sys.argv)>1 and name not in sys.argv[1:]: continue
    rscene(); m=Man(); dress(m,team); g0=O+V((.03,-.12,.03)) if name=='tern' else O; X=aim(g0,AIM); RITEMS[name](X)
    r=X.to_3x3(); L_=lambda p:X@V(p); Dv=lambda p:r@V(p); lw,lf,ln,lc,li,lt,lp=LEFT[name]; rw=(-.024,.094,-.022) if name=='tern' else (-.026,.094,-.030)
    pose(m.arm,(L_(rw),Dv((.10,-1,-.06)),Dv((1,.15,0)),(-.8,.35,-.7)),(L_(lw),Dv(lf),Dv(ln),lp),dict(r=G_R,l=dict(all=lc,index=li,thumb=lt))); m.settle()
    holster={o for o,b in m.gear if o.name.startswith('Tern')}
    if name=='ironhorn':
        for o in list(bpy.data.objects):
            if o.name.split('.')[0] in('Ironhorn_opt','Ironhorn_glass'): bpy.data.objects.remove(o)
        g=gunmetal()
        for s in(-1,1): bx('Ironhorn_optside',(.004,.074,.040),(s*.0165,-.056,.127),g,X,.001)
        bx('Ironhorn_opttop',(.037,.074,.004),(0,-.056,.148),g,X,.001); bx('Ironhorn_optbase2',(.037,.074,.004),(0,-.056,.107),g,X,.001)
    if name=='heron':
        for o in list(bpy.data.objects):
            if o.name.startswith('Heron_gl'): o.data.materials[0]=flat('#123a3e',.08,.5)
    if name=='tern': bx('Tern_clip',(.020,.030,.100),(0,.030,-.050),gunmetal('#3a3d3f'),X,.003,rot=(.33,0,0)); bx('Tern_clipbase',(.028,.046,.010),(0,.044,-.100),polymer('#1f2020'),X,.003,rot=(.33,0,0)); 
    if name=='bulkhead': # a shell in the fingers of the left hand, shown only while loading
        h=m.arm.pose.bones['middle_02_l'].tail; tube('Loose_shell',h+Dv((0,.022,.012)),h+Dv((0,-.030,.012)),.0092,flat('#8c2f1c',.5)); tube('Loose_brass',h+Dv((0,.034,.012)),h+Dv((0,.022,.012)),.0095,flat('#b08a3c',.3,.9))
    if name=='tern':
        for o in bpy.data.objects:
            if o.name.startswith('Tern_clipbase'): o.name='Tern_clip_base'
    pre={'ironhorn':'Ironhorn','swiftlet':'Swiftlet','bulkhead':('Bulkhead','Loose'),'heron':'Heron','tern':'Tern'}[name]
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
    PARTS=['body','mag','bolt','arm_l','arm_r']
    for o in objs:
        k=o['part']; bake_modifiers(o); o.data.transform(o.matrix_world); o.matrix_world=M(); o.vertex_groups.clear(); o.vertex_groups.new(name=k).add(range(len(o.data.vertices)),1.,'REPLACE')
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
    me.transform(M.Translation(-EYE)); wl=(L_(lw)-EYE)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.mesh.separate(type='MATERIAL'); got=[]
    for x in bpy.context.scene.objects:
        x.select_set(x.type=='MESH')
        if x.type=='MESH': k=x.data.materials[x.data.polygons[0].material_index].name.split('.')[0]; x.name=k; x.data.name=k; x.vertex_groups.clear(); got.append(k)
    bpy.ops.export_scene.gltf(filepath=GAME+f'view_{name}.glb',use_selection=True,export_format='GLB',export_yup=True)
    c=lambda p:[round(-p.x,4),round(p.z,4),round(p.y,4)]
    P_=dict(ironhorn=dict(muzzle=(0,-.615,.056),port=(-.02,-.045,.064),mag=(0,-.108,-.03),bolt=(.036,.012,.066)),swiftlet=dict(muzzle=(0,-.318,.056),port=(-.02,-.045,.062),mag=(0,-.106,-.03),bolt=(.02,-.02,.06)),bulkhead=dict(muzzle=(0,-.562,.066),port=(-.02,-.055,.062),mag=(0,-.04,.004),bolt=(0,-.29,.030)),heron=dict(muzzle=(0,-.864,.066),port=(-.018,-.055,.072),mag=(0,-.112,-.01),bolt=(-.05,.067,.037)),tern=dict(muzzle=(0,-.154,.056),port=(-.014,-.045,.060),mag=(0,.040,-.09),bolt=(0,-.02,.055)))[name]
    meta[name]=dict(sight=c(X@V((0,-.06,sz))-EYE),forward=c(r@V((0,-1,0))),up=c(r@V((0,0,1))),wrist_l=c(wl),**{k:c(X@V(v)-EYE) for k,v in P_.items()}); print('OK',name,'triangles',tri,'->',sum(len(x.data.loop_triangles) or sum(len(p.vertices)-2 for p in x.data.polygons) for x in bpy.context.scene.objects if x.type=='MESH'),sorted(got),flush=True)
p=GAME+'viewmodels.json'; old=json.load(open(p)) if os.path.exists(p) else {}; old.update(meta); json.dump(old,open(p,'w'),indent=1)
