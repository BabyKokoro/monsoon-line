"""First-person weapon models for Godot: original weapon, gloved hands and sleeves in one mesh with baked textures.
Usage: python3 export_viewmodels.py [names]"""
from export_game import *
from progress_art import bulkhead_r
RITEMS['bulkhead']=bulkhead_r
EYE=V((-.02,-.02,1.690)); O=V((-.125,-.375,1.505)); AIM=(.035,-1,.015)
SPEC=dict(ironhorn=('ember',.27,.127,0.),swiftlet=('reef',.165,.1185,0.),bulkhead=('ember',.29,.0875,0.),heron=('reef',.30,.128,0.),tern=('ember',.03,.0755,0.))
def bake(o,what,path,size,srgb_):
    im=bpy.data.images.new('b',size,size,alpha=False,float_buffer=True); undo=[]
    for m in o.data.materials:
        t=m.node_tree; b=t.nodes['Principled BSDF']; out=next(n for n in t.nodes if n.type=='OUTPUT_MATERIAL'); e=t.nodes.new('ShaderNodeEmission'); s=b.inputs[what]
        if s.is_linked: t.links.new(s.links[0].from_socket,e.inputs[0])
        else: v=s.default_value; e.inputs[0].default_value=tuple(v) if hasattr(v,'__len__') else (v,v,v,1)
        undo.append((t,out,out.inputs[0].links[0].from_socket)); t.links.new(e.outputs[0],out.inputs[0]); q=t.nodes.new('ShaderNodeTexImage'); q.image=im; t.nodes.active=q
    s=bpy.context.scene; s.cycles.samples=12; s.cycles.use_denoising=False; s.render.bake.margin=4
    for x in s.objects: x.select_set(x is o)
    bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='EMIT')
    for t,out,k in undo: t.links.new(k,out.inputs[0])
    px=np.empty(size*size*4,np.float32); im.pixels.foreach_get(px); a=px.reshape(size,size,4)[::-1,:,:3].copy(); return srgb(a) if srgb_ else a
meta={}
for name,(team,fore,sz,_) in SPEC.items():
    if len(sys.argv)>1 and name not in sys.argv[1:]: continue
    rscene(); m=Man(); dress(m,team)
    if name=='tern':
        X=aim(O+V((.03,-.12,.03)),AIM); RITEMS[name](X); r=X.to_3x3(); L_=lambda *p:X@V(p); Dv=lambda *p:r@V(p)
        pose(m.arm,(L_(-.024,.094,-.022),Dv(.10,-1,-.06),Dv(1,.15,0),(-.8,.35,-.7)),(L_(.060,.070,-.055),Dv(-.55,-.80,.12),Dv(-.80,-.1,.25),(.6,.25,-1)),dict(r=G_R,l=dict(all=(52,60,34),thumb=[('n',0),('x',10),('x',10)]))); m.settle(); g0=O+V((.03,-.12,.03))
    else: hold(m,name,tuple(O),AIM,fore=fore); g0=O
    X=aim(g0,AIM)
    if name=='ironhorn': # open the optic so the player can look through it
        for o in list(bpy.data.objects):
            if o.name.split('.')[0] in('Ironhorn_opt','Ironhorn_glass'): bpy.data.objects.remove(o)
        g=gunmetal(); 
        for s in(-1,1): bx('Ironhorn_optside',(.004,.074,.040),(s*.0165,-.056,.127),g,X,.001)
        bx('Ironhorn_opttop',(.037,.074,.004),(0,-.056,.148),g,X,.001); bx('Ironhorn_optbase2',(.037,.074,.004),(0,-.056,.107),g,X,.001)
    if name=='heron':
        for o in list(bpy.data.objects):
            if o.name.startswith('Heron_gl'): o.data.materials[0]=flat('#123a3e',.08,.5)
    keepers=('Hands_','Cuff','Torso_jacket','Ironhorn','Swiftlet','Bulkhead','Heron')+(('Tern',) if name=='tern' else ())
    holster=[o for o,b in m.gear if o.name.startswith('Tern')]
    objs=[o for o in bpy.data.objects if o.type=='MESH' and not o.hide_render and o.name.startswith(keepers) and o not in holster]
    for o in objs:
        for q in o.modifiers:
            if q.type=='SUBSURF': q.levels=q.render_levels=1
            elif q.type=='BEVEL': q.segments=1
    bpy.context.view_layer.update()
    for o in objs: bake_modifiers(o); o.data.transform(o.matrix_world); o.matrix_world=M(); o.vertex_groups.clear()
    for x in list(bpy.data.objects):
        if x.type=='MESH' and x not in objs: bpy.data.objects.remove(x)
    # from the jacket only the forearms can be seen
    for o in objs:
        if o.name.startswith('Torso'):
            bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.co.y>-.10 or v.co.z<1.05],context='VERTS'); bm.to_mesh(o.data); bm.free()
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=objs[0]; o.name='view_'+name; me=o.data
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    tri=sum(len(p.vertices)-2 for p in me.polygons)
    if tri>16000: d=o.modifiers.new('d','DECIMATE'); d.ratio=16000/tri; bpy.ops.object.modifier_apply(modifier='d')
    me.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.0015); bpy.ops.object.mode_set(mode='OBJECT')
    col=bake(o,'Base Color','',1024,True); ro=bake(o,'Roughness','',1024,False)[...,0]; mt=bake(o,'Metallic','',1024,False)[...,0]
    save_img(f'view_{name}_colour.png',col); save_img(f'view_{name}_surface.png',np.stack([np.ones_like(ro),ro,mt],-1))
    me.materials.clear(); me.materials.append(bpy.data.materials.new('view')); [setattr(p,'material_index',0) for p in me.polygons]
    me.transform(M.Translation(-EYE)); 
    for x in bpy.context.scene.objects: x.select_set(x is o)
    bpy.ops.export_scene.gltf(filepath=GAME+f'view_{name}.glb',use_selection=True,export_format='GLB',export_yup=True)
    c=lambda p:[round(-p.x,4),round(p.z,4),round(p.y,4)]   # Blender (camera looks -Y) to Godot camera space (looks -Z)
    muz=dict(ironhorn=(0,-.615,.056),swiftlet=(0,-.318,.056),bulkhead=(0,-.562,.066),heron=(0,-.864,.066),tern=(0,-.154,.056))[name]
    meta[name]=dict(sight=c(X@V((0,-.06,sz))-EYE),forward=c(X.to_3x3()@V((0,-1,0))),muzzle=c(X@V(muz)-EYE)); print('OK',name,'triangles',tri,'->',sum(len(p.vertices)-2 for p in me.polygons),flush=True)
p=GAME+'viewmodels.json'; old=json.load(open(p)) if os.path.exists(p) else {}; old.update(meta); json.dump(old,open(p,'w'),indent=1)
