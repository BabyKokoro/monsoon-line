"""Game-ready versions for Godot: light characters with a skeleton, tiling textures, and the map with baked light.
Usage: python3 export_game.py chars|textures|map"""
from human import *
import bmesh, numpy as np
GAME=str(HERE.parents[1]/'game'/'assets')+'/'; os.makedirs(GAME,exist_ok=True)
def save_img(name,a):  # a: h,w,3 floats 0..1, row 0 = top
    h,w=a.shape[:2]; im=bpy.data.images.new(name,w,h,alpha=False); px=np.ones((h,w,4),np.float32); px[...,:3]=a[::-1]; im.colorspace_settings.name='Non-Color'; im.pixels.foreach_set(px.ravel()); im.filepath_raw=GAME+name; im.file_format='PNG'; im.save(); return im
def srgb(x): x=np.clip(x,0,1); return np.where(x<=.0031308,x*12.92,1.055*x**(1/2.4)-.055)
def matcolour(m):
    """average base colour of a look-dev material, read from its node defaults and ramps"""
    b=m.node_tree.nodes.get('Principled BSDF'); s=b.inputs['Base Color']
    def walk(sock,d=0):
        if not sock.is_linked or d>6: return np.array(sock.default_value[:3])
        n=sock.links[0].from_node
        if n.type=='MIX': 
            f=n.inputs[0]; k=.18 if f.is_linked else f.default_value; return walk(n.inputs[6],d+1)*(1-k)+walk(n.inputs[7],d+1)*k
        if n.type=='VALTORGB': return np.mean([e.color[:3] for e in n.color_ramp.elements],0)
        return np.array(sock.default_value[:3])
    return walk(s),b.inputs['Metallic'].default_value,(b.inputs['Roughness'].default_value if not b.inputs['Roughness'].is_linked else .6)
def bake_modifiers(o):
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=me
def palette_join(objs,name,target):
    """one mesh, one material: each source material becomes a cell of a small palette texture"""
    mats=[]; 
    for o in objs:
        for m in o.data.materials:
            if m not in mats: mats.append(m)
    n=8; pal=np.zeros((n,n,3)); mr=np.zeros((n,n,3))
    for i,m in enumerate(mats): c,me_,ro=matcolour(m); pal[i//n,i%n]=srgb(c); mr[i//n,i%n]=(0,ro,me_)
    for o in objs:
        me=o.data; uv=me.uv_layers.new(name='UV') if not me.uv_layers else me.uv_layers[0]
        for p in me.polygons:
            i=mats.index(me.materials[p.material_index]); u,v=(i%n+.5)/n,1-(i//n+.5)/n
            for l in p.loop_indices: uv.data[l].uv=(u,v)
        uv.name='UV'
    img=save_img(name+'_colour.png',np.kron(pal,np.ones((16,16,1)))); im2=save_img(name+'_surface.png',np.kron(mr,np.ones((16,16,1))))
    M_=bpy.data.materials.new(name); M_.use_nodes=True; t=M_.node_tree; b=t.nodes['Principled BSDF']; a=t.nodes.new('ShaderNodeTexImage'); a.image=img; img.colorspace_settings.name='sRGB'; t.links.new(a.outputs[0],b.inputs['Base Color']); q=t.nodes.new('ShaderNodeTexImage'); q.image=im2; s=t.nodes.new('ShaderNodeSeparateColor'); t.links.new(q.outputs[0],s.inputs[0]); t.links.new(s.outputs[1],b.inputs['Roughness']); t.links.new(s.outputs[2],b.inputs['Metallic'])
    for o in objs: o.data.materials.clear(); o.data.materials.append(M_); [setattr(p,'material_index',0) for p in o.data.polygons]
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=objs[0]; o.name=name; tri=sum(len(p.vertices)-2 for p in o.data.polygons)
    if tri>target:
        d=o.modifiers.new('d','DECIMATE'); d.ratio=target/tri; d.use_collapse_triangulate=True
        while o.modifiers[0]!=d: bpy.ops.object.modifier_move_up(modifier='d')
        bpy.ops.object.modifier_apply(modifier='d')
    print(name,'triangles',tri,'->',sum(len(p.vertices)-2 for p in o.data.polygons),'materials',len(mats)); return o
def chars():
    from export_viewmodels_bake import bake,bake_shape
    for team,w in(('ember','ironhorn'),('reef','swiftlet')):
        s=rscene(); m=Man(); dress(m,team); bone={o:b for o,b in m.gear}
        pre=set(bpy.data.objects); hold(m,w,(-.075,-.315,1.235),(.30,-.93,-.16),fore=.27 if team=='ember' else .165,hd=(3,0,-4)); gun=[o for o in set(bpy.data.objects)-pre if o.type=='MESH' and not o.hide_render]
        arm=m.arm; meshes=[o for o in bpy.data.objects if o.type=='MESH' and not o.hide_render]
        for o in meshes:
            for q in list(o.modifiers):
                if q.type=='SUBSURF': q.levels=q.render_levels=0
                elif q.type in('SOLIDIFY','DISPLACE'): o.modifiers.remove(q)
                elif q.type=='BEVEL': q.segments=1
        bpy.context.view_layer.update(); keep=[]; guns=[]; helm=[]
        for o in meshes:
            if o.name.startswith('Pupil'): bpy.data.objects.remove(o); continue
            skinned=any(q.type=='ARMATURE' for q in o.modifiers); bake_modifiers(o); o.data.transform(o.matrix_world); o.matrix_world=M()
            if o.name.startswith(('Head_helmet','Helmet_','Helm_')): o.vertex_groups.clear(); helm.append(o); continue
            if o in gun: o.vertex_groups.clear(); guns.append(o); continue
            if not skinned: o.vertex_groups.clear(); g=o.vertex_groups.new(name=bone[o]); g.add(range(len(o.data.vertices)),1.,'REPLACE')
            keep.append(o)
        bpy.context.view_layer.objects.active=arm; arm.hide_set(False); bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); bpy.ops.object.mode_set(mode='POSE'); bpy.ops.pose.armature_apply(); bpy.ops.object.mode_set(mode='OBJECT')
        done=[]
        for objs,name,target,size in((keep,'char_'+team,11000,2048),(guns,'gun_'+w,3500,1024),(helm,'helmet_'+team,1400,512)):
            bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=objs[0]; o.name=name; me=o.data; me.name=name
            while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
            tri=sum(len(p.vertices)-2 for p in me.polygons)
            if tri>target:
                d=o.modifiers.new('d','DECIMATE'); d.ratio=target/tri; d.use_collapse_triangulate=True
                while o.modifiers[0]!=d: bpy.ops.object.modifier_move_up(modifier='d')
                bpy.ops.object.modifier_apply(modifier='d')
            me.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.0012); bpy.ops.object.mode_set(mode='OBJECT')
            arm.hide_render=True; save_img(name+'_colour.png',bake(o,'Base Color','',size,True)); ro=bake(o,'Roughness','',size//2,False)[...,0]; mt=bake(o,'Metallic','',size//2,False)[...,0]; nm,ao=bake_shape(o,size); save_img(name+'_normal.png',nm); save_img(name+'_surface.png',np.stack([ao,ro,mt],-1))
            me.materials.clear(); me.materials.append(bpy.data.materials.new(name)); [setattr(p,'material_index',0) for p in me.polygons]; done.append(o); print(name,'triangles',tri,'->',sum(len(p.vertices)-2 for p in me.polygons),flush=True)
        o,gn,hl=done; q=o.modifiers.new('arm','ARMATURE'); q.object=arm; o.parent=arm; arm.hide_render=False
        for x in list(bpy.data.objects):
            if x not in(o,arm,gn,hl): bpy.data.objects.remove(x)
        bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=GAME+f'char_{team}.glb',use_selection=True,export_format='GLB',export_yup=True,export_animations=False); print('OK',team,flush=True)
if 'chars' in sys.argv: chars()

# ---------- tiling textures from the look-dev materials ----------
def TEX(): return dict(brick=(w_brick('XZ'),3.84,'XZ'),plaster=(w_plaster('XZ'),4.,'XZ'),concrete=(w_wet('concrete'),8.,'XY'),cobble=(w_setts(),6.,'XY'),planks=(w_wet('planks'),6.4,'XY'),wood=(w_boards(),3.,'XZ'),rust_teal=(w_rust('#23484a',.5),4.,'XZ'),rust_red=(w_rust('#6b2f1a',.44),4.,'XZ'),rust_yellow=(w_rust('#9a6a18',.50),4.,'XZ'),metal=(w_rust('#3a4040',.50),4.,'XZ'),roof=(w_corr('#4a4038','X'),4.,'XY'),tarp=(w_cloth('#a06c16','#5f4010'),4.,'XY'),sack=(w_cloth('#8a7048','#5a4729',60.),3.,'XZ'))
def emit_shot(m,what,path,size):
    t=m.node_tree; b=t.nodes['Principled BSDF']; out=next(n for n in t.nodes if n.type=='OUTPUT_MATERIAL'); e=t.nodes.new('ShaderNodeEmission'); s=b.inputs[what]
    if what=='Normal':
        a=t.nodes.new('ShaderNodeVectorMath'); a.operation='MULTIPLY_ADD'; a.inputs[1].default_value=(.5,.5,.5); a.inputs[2].default_value=(.5,.5,.5); t.links.new(s.links[0].from_socket,a.inputs[0]); t.links.new(a.outputs[0],e.inputs[0])
    elif s.is_linked: t.links.new(s.links[0].from_socket,e.inputs[0])
    else: v=s.default_value; e.inputs[0].default_value=tuple(v) if hasattr(v,'__len__') else (v,v,v,1)
    old=out.inputs[0].links[0].from_socket; t.links.new(e.outputs[0],out.inputs[0]); S_=bpy.context.scene; S_.view_settings.view_transform='Raw' ; S_.view_settings.look='None'; S_.cycles.use_denoising=False; S_.render.image_settings.color_depth='16'; render(path,size,size,False,6); S_.render.image_settings.color_depth='8'; t.links.new(old,out.inputs[0])
    im=bpy.data.images.load(path); im.colorspace_settings.name='Non-Color'; px=np.empty(size*size*4,np.float32); im.pixels.foreach_get(px); bpy.data.images.remove(im); return px.reshape(size,size,4)[::-1,:,:3]
def seamless(a,n):
    k=a.shape[0]-n; f=np.linspace(0,1,k)[None,:,None]; a=np.concatenate([a[:,n:n+k]*(1-f)+a[:,:k]*f,a[:,k:n]],1); f=np.linspace(0,1,k)[:,None,None]; b=a[::-1]; b=np.concatenate([b[n:n+k]*(1-f)+b[:k]*f,b[k:n]],0); return b[::-1]
def textures():
    for name in list(TEX_NAMES):
        s=rscene(); m,L,ax=TEX()[name]; z0=9.6 if ax=='XZ' else 0.; W=L*1.25; n=2048 if name in FINE else 1024; big=n*5//4
        me=bpy.data.meshes.new('p'); me.from_pydata([(0,0,z0),(W,0,z0),(W,0,z0+W),(0,0,z0+W)] if ax=='XZ' else [(0,0,0),(W,0,0),(W,W,0),(0,W,0)],[],[(0,1,2,3)]); o=bpy.data.objects.new('p',me); s.collection.objects.link(o); me.materials.append(m)
        c=cam((W/2,-5,z0+W/2),(W/2,0,z0+W/2),50,W) if ax=='XZ' else cam((W/2,W/2,5),(W/2,W/2,0),50,W)
        if ax=='XY': c.rotation_euler=(0,0,0)
        col=seamless(emit_shot(m,'Base Color','/tmp/_t.png',big),n); nr=seamless(emit_shot(m,'Normal','/tmp/_t.png',big),n); ro=seamless(emit_shot(m,'Roughness','/tmp/_t.png',big),n)
        v=nr*2-1; tn=np.stack([v[...,0],v[...,2],-v[...,1]],-1) if ax=='XZ' else v; tn/=np.linalg.norm(tn,axis=-1,keepdims=True)+1e-6
        out=np.stack([tn[...,0]*.5+.5,tn[...,1]*.5+.5,ro[...,0]],-1); save_img(f'tex_{name}_colour.png',srgb(col)); save_img(f'tex_{name}_detail.png',out); print('OK tex',name,'mean',np.round(srgb(col).mean((0,1)),2),'rough',round(float(ro.mean()),2),flush=True)
FINE={'brick','plaster','concrete','cobble','planks','wood'}
TEX_NAMES='brick plaster concrete cobble planks wood rust_teal rust_red rust_yellow metal roof sack'.split()
if 'textures' in sys.argv: textures()
# ---------- the map: joined, two UV sets, baked light ----------
def classify(m):
    n=m.name.split('.')[0]
    for k,v in(('brick','brick'),('plaster','plaster'),('wetconcrete','concrete'),('wetcobble','cobble'),('wetplanks','planks'),('wwood','wood'),('wboards','wood'),('wrust#23484a','rust_teal'),('wrust#6b2f1a','rust_red'),('wrust#9a6a18','rust_yellow'),('wrust','metal'),('corr#1f4a4c','rust_teal'),('corr','roof'),('wcloth#a0','tarp'),('wcloth','sack'),('sea','sea')):
        if n.startswith(k): return v
    b=m.node_tree.nodes['Principled BSDF']; e=b.inputs['Emission Strength'].default_value; return 'lamp' if e>10 else 'window' if e>0 else 'dark'
SIZE=dict(brick=3.84,plaster=4.,concrete=8.,cobble=6.,planks=6.4,wood=3.,rust_teal=4.,rust_red=4.,rust_yellow=4.,metal=4.,roof=4.,tarp=4.,sack=3.)
def lamps_alone(s,me,g):
    """what each lamp adds to the baked light, so that the game can take it away when the lamp is shot. Three lamps share one picture."""
    import cv2
    N_=1024; im=bpy.data.images.new('one',N_,N_,alpha=False,float_buffer=True); bulbs=g['LAMPS']+g['INDOOR']+g['SHED_LAMPS']; lights=[o for o in s.objects if o.type=='LIGHT']
    for m in me.materials:
        n=m.node_tree.nodes; n.active.image=im
        for q in n:
            if q.type=='BSDF_PRINCIPLED': q.inputs['Emission Strength'].default_value=0.
    for n in s.world.node_tree.nodes:
        if n.type=='BACKGROUND':
            for l in list(n.inputs['Strength'].links)+list(n.inputs['Color'].links): s.world.node_tree.links.remove(l)
            n.inputs['Strength'].default_value=0.
    s.cycles.samples=24; s.render.bake.margin=4; out=np.zeros((18,N_,N_),np.float32); tint=[]
    for i,b_ in enumerate(bulbs):
        mine=[o for o in lights if (o.location-(V(b_)-V((0,0,.12)))).length<.01]; assert len(mine)==1,(i,b_)
        for o in lights: o.hide_render=o is not mine[0]
        bpy.ops.object.bake(type='DIFFUSE'); px=np.empty(N_*N_*4,np.float32); im.pixels.foreach_get(px); a=px.reshape(N_,N_,4)[::-1,:,:3]; k=a.max(-1); tint.append([round(float(a[...,c].sum()/max(k.sum(),1e-6)),3) for c in range(3)]); out[i]=cv2.medianBlur(np.sqrt(np.clip(k/6.,0,1)).astype(np.float32),3); print('lamp',i,round(float(k.max()),2),tint[-1],flush=True)
    out[out<.012]=0
    for i in range(6): save_img(f'lamp_light_{i}.png',np.stack([out[i*3+c] for c in range(3)],-1))
    json.dump(tint,open(GAME+'lamp_tint.json','w')); print('OK lamps',flush=True)
def without_lamps(s,me,g):
    """the light that stays when every lamp is broken: evening sky and sun"""
    import cv2
    N_=1024; im=bpy.data.images.new('rest',N_,N_,alpha=False,float_buffer=True); bulbs=[V(b)-V((0,0,.12)) for b in g['LAMPS']+g['INDOOR']+g['SHED_LAMPS']]
    for m in me.materials:
        m.node_tree.nodes.active.image=im
        for q in m.node_tree.nodes:
            if q.type=='BSDF_PRINCIPLED': q.inputs['Emission Strength'].default_value=0.
    gone=[o for o in s.objects if o.type=='LIGHT' and any((o.location-b).length<.01 for b in bulbs)]; assert len(gone)==18
    for o in gone: o.hide_render=True
    s.cycles.samples=16; s.render.bake.margin=4; bpy.ops.object.bake(type='DIFFUSE'); px=np.empty(N_*N_*4,np.float32); im.pixels.foreach_get(px); a=px.reshape(N_,N_,4)[::-1,:,:3]; e=cv2.medianBlur(np.sqrt(np.clip(a/6.,0,1)).astype(np.float32),3); save_img('map_light_rest.png',np.clip(cv2.bilateralFilter(e,5,.06,1.6),0,1)); print('OK rest',flush=True)
def map_():
    src=(HERE/'rmap.py').read_text(); src=src.replace("render(A+","(lambda *a,**k:None)(A+"); src='\n'.join(l for l in src.split('\n') if 'save_as_mainfile' not in l and not l.startswith('bpy.data.objects.remove(L)') or 'objects.remove(L)' in l); g={'__file__':str(HERE/'rmap.py'),'__name__':'m'}; i=src.index("# ---- TEST 1"); j=src.index("if '-t' in sys.argv"); exec(compile(src[:i]+src[j:],'rmap','exec'),g); s=bpy.context.scene
    sea=[o for o in s.objects if o.name=='Sea']; objs=[o for o in s.objects if o.type=='MESH' and o not in sea]
    for o in sea: o.hide_render=False
    for o in objs:
        for q in list(o.modifiers):
            if q.type=='BEVEL':
                if q.width<.021: o.modifiers.remove(q)
                else: q.segments=2 if o.name.startswith(('Sack','ShelfSack','Tarp','Loft_crates','Crane_load')) else 1
    bpy.context.view_layer.update()
    for o in objs: bake_modifiers(o); o.data.transform(o.matrix_world); o.matrix_world=M()
    mats={}
    for o in objs:
        a_=o.data.attributes.new('turned','BOOLEAN','FACE'); a_.data.foreach_set('value',[o.name.startswith('Doorv_')]*len(o.data.polygons))   # boards that stand upright
        k=classify(o.data.materials[0]); o['k']=k; mats.setdefault(k,o.data.materials[0]); o.data.materials[0]=mats[k]
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=objs[0]; o.name='Map'; me=o.data
    # faces nobody can see: undersides on the ground
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_center_median().z<-.05],context='FACES'); bm.to_mesh(me); bm.free()
    names={i:classify(m) for i,m in enumerate(me.materials)}
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    u1=me.uv_layers.new(name='UVMap'); u2=me.uv_layers.new(name='Light')
    turned=me.attributes['turned'].data
    for p in me.polygons:
        k=SIZE.get(names[p.material_index],4.); n=p.normal; a=max(range(3),key=lambda i:abs(n[i]))
        for l in p.loop_indices:
            c=me.vertices[me.loops[l].vertex_index].co; u1.data[l].uv=((c.x,c.y) if a==2 else (c.x if n.y<0 else -c.x,c.z) if a==1 else (c.y if n.x>0 else -c.y,c.z)); u1.data[l].uv/=k
            if turned[p.index].value: u1.data[l].uv=(u1.data[l].uv[1],u1.data[l].uv[0])
    me.uv_layers.active=u2; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60),island_margin=.0008,area_weight=0.); bpy.ops.object.mode_set(mode='OBJECT')
    print('MAP triangles',sum(len(p.vertices)-2 for p in me.polygons),'materials',list(names.values()),flush=True)
    N_=2048; im=bpy.data.images.new('light',N_,N_,alpha=False,float_buffer=True)
    for m in me.materials: t=m.node_tree; q=t.nodes.new('ShaderNodeTexImage'); q.image=im; uvn=t.nodes.new('ShaderNodeUVMap'); uvn.uv_map='Light'; t.links.new(uvn.outputs[0],q.inputs[0]); t.nodes.active=q
    s.render.bake.use_pass_direct=True; s.render.bake.use_pass_indirect=True; s.render.bake.use_pass_color=False; s.render.bake.margin=6; s.cycles.samples=20 if '-q' in sys.argv else 40; s.cycles.max_bounces=3; s.cycles.use_denoising=False
    for x in s.objects: x.select_set(x is o)
    bpy.context.view_layer.objects.active=o; reuse='-r' in sys.argv   # only materials or texture directions changed: keep the light of the last bake
    if not reuse: bpy.ops.object.bake(type='DIFFUSE'); px=np.empty(N_*N_*4,np.float32); im.pixels.foreach_get(px); np.save('/tmp/light.npy',px.reshape(N_,N_,4)[::-1,:,:3].copy())
    if '-l' in sys.argv: return lamps_alone(s,me,g)
    if '-b' in sys.argv: return without_lamps(s,me,g)
    a=np.load('/tmp/light.npy'); print('LIGHT mean',a.mean(),'p99',np.percentile(a,99),flush=True)
    import cv2
    e=np.sqrt(np.clip(a/6.,0,1)).astype(np.float32); e=cv2.medianBlur(e,3); e=cv2.bilateralFilter(e,7,.06,2.2); save_img('map_light.png',np.clip(e,0,1))
    # plain named materials for export
    for i,k in names.items(): x=bpy.data.materials.new(k); me.materials[i]=x
    for x in s.objects: x.select_set(x is o)
    bpy.ops.export_scene.gltf(filepath=GAME+'map_spice_depot.glb',use_selection=True,export_format='GLB',export_yup=True,export_materials='EXPORT'); json.dump([[l[0],l[2],-l[1]] for l in g['LAMPS']],open(GAME+'lamps.json','w')); json.dump([[l[0],l[2],-l[1]] for l in g['LAMPS']+g['INDOOR']+g['SHED_LAMPS']],open(GAME+'bulbs.json','w')); json.dump([[round(v,4) for v in(x,z,-y,w,h)] for x,y,z,w,h in g['PANES']],open(GAME+'panes.json','w')); print('OK map',flush=True)
if 'map' in sys.argv: map_()
