"""Turns the detailed people into game models: every part gets a light copy, and all its detail is baked from the full one.
Usage: python3 export_people.py ember|reef|luo|marlow [size] [folder]     (then add_rest.py, far_model.py and add_rest.py again for the far copies)
The rifle in the hands is taken over from the file that is already there."""
from outfits import *
from export_viewmodels_bake import srgb
GAME=str(HERE.parents[1]/'game'/'assets')+'/'
OUT_=sys.argv[3].rstrip('/')+'/' if len(sys.argv)>3 else GAME   # the two first characters have the file names of their side, in a folder of their own
PARTS=['Head','Uniform','Trousers','Boots','Gloves','Belt','Holster','Knee_pads','Vest','Badge','Rank_band','Scarf','Mask','Helmet','Headset','Goggles']   # the place in this list is written into the second texture coordinate
TEXEL=dict(Head=2.9,Mask=1.8,Badge=2.0,Rank_band=1.35,Goggles=1.2,Boots=.85,Trousers=.80,Belt=.9,Holster=.8)
LIMIT=dict(char=15400,helm=1500)   # triangles of the close model and of the helmet
REACH=dict(Head=.0085,Uniform=.009,Trousers=.009,Scarf=.013,Boots=.007,Gloves=.0045,Vest=.007)
CONTACT=dict(Uniform=.20,Trousers=.20,Vest=.20,Belt=.20,Boots=.20,Gloves=.20)   # how much of the shadow of the neighbours stays, because parts can be taken off
def light_copy(o):
    n=int(o['tri']); o=bpy.data.objects[o['low']] if o.get('low') else o; face=o.name.startswith('Head_base'); c=o.copy(); c.hide_render=False; c.data=o.data.copy(); bpy.context.scene.collection.objects.link(c); me=c.data
    for a in [a.name for a in me.attributes if not a.is_internal and a.name not in('position','material_index','sharp_face','sharp_edge') and a.domain in('POINT','CORNER')]: 
        try: me.attributes.remove(me.attributes[a])
        except Exception: pass
    c.data.materials.clear(); bpy.context.view_layer.objects.active=c; tri=sum(len(p.vertices)-2 for p in me.polygons)
    if tri>n: m=c.modifiers.new('d','DECIMATE'); m.ratio=n/tri; m.use_collapse_triangulate=True; (keep_face(c,m) if face else None); apply_mod(c); (c.vertex_groups.remove(c.vertex_groups['keep']) if face else None)
    c.data.polygons.foreach_set('use_smooth',[True]*len(c.data.polygons)); return c
def keep_face(c,m):
    """eyes, nose and mouth keep nearly all their points; the back of the head and the neck give theirs away"""
    v=verts(c); g=c.vertex_groups.new(name='keep'); front=v[:,1].min(); top=v[:,2].max(); w=smooth01(front+.105,front+.055,v[:,1])*smooth01(top-.255,top-.225,v[:,2])*smooth01(top-.055,top-.085,v[:,2]); w=np.maximum(w,.8*smooth01(.068,.076,np.abs(v[:,0]))*smooth01(top-.20,top-.18,v[:,2])*smooth01(top-.09,top-.11,v[:,2]))   # and the ears
    for i,x in enumerate(w): g.add([i],float(.55+.45*(1-x)),'REPLACE')
    m.vertex_group='keep'; m.vertex_group_factor=1.5
def apply_mod(c):
    bpy.ops.object.select_all(action='DESELECT'); c.select_set(True); bpy.context.view_layer.objects.active=c; bpy.ops.object.modifier_apply(modifier=c.modifiers[0].name)
def groups_all(o,bones):
    for b in bones:
        if b not in o.vertex_groups: o.vertex_groups.new(name=b)
def join(os,name):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in os]; bpy.context.view_layer.objects.active=os[0]; bpy.ops.object.join(); os[0].name=os[0].data.name=name; return os[0]
def unwrap(o,ids):
    """islands of one size, then larger ones for what is looked at from close by"""
    me=o.data
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name='UVMap'); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.0,correct_aspect=False); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    n=len(me.loops); uv=me.uv_layers['UVMap'].data; q=np.empty(n*2); uv.foreach_get('uv',q); q=q.reshape(-1,2); lp=np.repeat(ids,[p.loop_total for p in me.polygons]); k=np.array([TEXEL.get(n,1.) for n in PARTS]); q*=k[lp][:,None]; uv.foreach_set('uv',q.ravel())
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True,margin_method='FRACTION',margin=.0012,scale=True); bpy.ops.object.mode_set(mode='OBJECT'); me.uv_layers.new(name='Part'); w=me.uv_layers['Part']; assert len(me.loops)==n; a=np.zeros((n,2)); a[:,0]=(lp+.5)/32; w.data.foreach_set('uv',a.ravel()); me.uv_layers.active=me.uv_layers['UVMap']; me.uv_layers['UVMap'].active_render=True
def rewire(m,kind):
    """lets a material shine with its own colour, or with roughness and metal"""
    t=m.node_tree; b=t.nodes['Principled BSDF']; out=next(n for n in t.nodes if n.type=='OUTPUT_MATERIAL'); e=t.nodes.new('ShaderNodeEmission')
    if kind=='colour': s=b.inputs['Base Color']; (t.links.new(s.links[0].from_socket,e.inputs[0]) if s.is_linked else setattr(e.inputs[0],'default_value',tuple(s.default_value)))
    else:
        c=t.nodes.new('ShaderNodeCombineColor')
        for i,k in((1,'Roughness'),(2,'Metallic')): s=b.inputs[k]; (t.links.new(s.links[0].from_socket,c.inputs[i]) if s.is_linked else setattr(c.inputs[i],'default_value',s.default_value))
        t.links.new(c.outputs[0],e.inputs[0])
    old=out.inputs[0].links[0].from_socket; t.links.new(e.outputs[0],out.inputs[0]); return lambda:(t.links.new(old,out.inputs[0]),t.nodes.remove(e))
def bake_all(low,ids,high,size,every):
    """part after part into the same pictures"""
    s=bpy.context.scene; s.cycles.use_denoising=False; s.render.bake.use_selected_to_active=True; s.render.bake.use_clear=False; s.render.bake.margin=0; s.render.bake.margin_type='EXTEND'; s.world.light_settings.distance=.06; T=bpy.data.materials.new('target'); T.use_nodes=True; low.data.materials.clear(); low.data.materials.append(T); node=T.node_tree.nodes.new('ShaderNodeTexImage'); T.node_tree.nodes.active=node; pics={}
    for k,n,smp in(('colour',size,10),('rm',size//2,4),('NORMAL',size,8),('AO',size//2,40),('all',size//2,40)):
        im=bpy.data.images.new(k,n,n,alpha=True,float_buffer=True); im.colorspace_settings.name='Non-Color'; im.pixels.foreach_set(np.zeros(n*n*4,np.float32)); pics[k]=im
    seen=np.zeros((size//2)**2,bool)
    todo=[i for i in range(len(PARTS)) if (ids==i).any()]
    for i in todo:
        c=low.copy(); c.data=low.data.copy(); s.collection.objects.link(c); c.hide_render=False; bm=bmesh.new(); bm.from_mesh(c.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[f for f in bm.faces if ids[f.index]!=i],context='FACES'); bm.to_mesh(c.data); bm.free(); mine=high[PARTS[i]]; mats={m for o in mine for m in o.data.materials}; s.render.bake.cage_extrusion=REACH.get(PARTS[i],.0055); s.render.bake.max_ray_distance=.0
        for k,smp in(('colour',7),('rm',3),('NORMAL',6),('AO',26),('all',26)):
            if k=='all' and PARTS[i] not in CONTACT: continue
            for o in every: o.hide_render=not(o in mine or k=='all')
            low.hide_render=True; node.image=pics[k]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in mine]; c.select_set(True); bpy.context.view_layer.objects.active=c; s.cycles.samples=smp; undo=[rewire(m,k) for m in mats] if k in('colour','rm') else []
            bpy.ops.object.bake(type='EMIT' if undo else 'AO' if k=='all' else k); [u() for u in undo]
        if PARTS[i] in CONTACT: n=size//2; a,b=(np.empty(n*n*4,np.float32) for _ in 'ab'); pics['AO'].pixels.foreach_get(a); pics['all'].pixels.foreach_get(b); m=np.zeros(len(a)//4,bool)|(b.reshape(-1,4)[:,3]>.5)&~seen; a=a.reshape(-1,4); a[m,:3]*=1-CONTACT[PARTS[i]]*(1-b.reshape(-1,4)[m,:3]); pics['AO'].pixels.foreach_set(a.ravel()); seen=seen|m
        bpy.data.objects.remove(c); print('  baked',PARTS[i],flush=True)
    out={}
    for k,im in pics.items():
        n=im.size[0]; a=np.empty(n*n*4,np.float32); im.pixels.foreach_get(a); a=a.reshape(n,n,4)[::-1]; hole=a[...,3]<.5; ix=distance_transform_edt(hole,return_distances=False,return_indices=True); out[k]=a[...,:3][tuple(ix)]
    return out
def save(name,a):
    cv2.imwrite(OUT_+name,(np.clip(a[...,::-1],0,1)*255+.5).astype(np.uint8))
def eyes(p,team):
    """two balls that the bones eye_l and eye_r turn. The picture of the iris is made by eye.gdshader"""
    v=[];f=[];uv=[];g=[]; r=p.eye_r*.985
    for k in 'lr':
        b=len(v); A,B=20,11
        for i in range(B):
            t=(i/(B-1))**1.15*1.9
            for j in range(A if i else 1): a=2*math.pi*j/A; bul=1+.05*max(0,1-(math.sin(t)/.46)**2)*(t<1); v.append(p.eye[k]+np.array([math.sin(t)*math.cos(a),-math.cos(t),math.sin(t)*math.sin(a)])*r*bul); uv.append((.5+t/1.9*.5*math.cos(a),.5+t/1.9*.5*math.sin(a))); g.append(k)
        f+=[(b,b+1+j,b+1+(j+1)%A) for j in range(A)]+[(b+1+i*A+j,b+1+(i+1)*A+j,b+1+(i+1)*A+(j+1)%A,b+1+i*A+(j+1)%A) for i in range(B-2) for j in range(A)]
    f=[q[::-1] for q in f]; o=mesh('eyes_'+team,v,f,bpy.data.materials.new('eyes')); T=p.T['head']; put(o,np.c_[np.array(v),np.ones(len(v))]@T[:3].T); u=o.data.uv_layers.new(name='UVMap'); [setattr(u.data[l.index],'uv',uv[l.vertex_index]) for l in o.data.loops]
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(o.data); bm.free()
    for k in 'lr': o.vertex_groups.new(name='eye_'+k).add([i for i,q in enumerate(g) if q==k],1.,'REPLACE')
    return o
def old_gun(team):
    a=set(bpy.data.objects); src=GAME+f'char_{team}.glb'; bpy.ops.import_scene.gltf(filepath=src); new=[o for o in bpy.data.objects if o not in a]; g=next(o for o in new if o.name.startswith('gun_')); w=g.matrix_world.copy(); g.parent=None; g.data.transform(w); g.matrix_world=M(); [bpy.data.objects.remove(o) for o in new if o is not g]; return g
def export(team,size):
    rscene(); p,d=person(team); air=loose(d); print('LOOSE',team,air); assert not air,'these pieces hang in the air'; team=SIDE[team]; [bpy.data.objects.remove(o) for o in d.gun]; world((1,1,1),1.)
    for n in [o for o in d.parts.get('Goggles',[]) if o.name.startswith('Goggle_strap')]: d.parts['Goggles'].remove(n); d.parts['Helmet'].append(n)   # they stay on the helmet when it falls
    every=[o for v in d.parts.values() for o in v]; bones=p.bones; ball_=eyes(p,team); arm=p.arm; d.solid.hide_render=True; ball_.hide_render=True
    done=[]
    for name,which,sz in(('char_'+team,[q for q in PARTS if q!='Helmet'],size),('helmet_'+team,['Helmet'],1024)):
        lows=[];ids=[]
        want=sum(o.get('tri',0) for q in which for o in d.parts.get(q,[])); share=min(1.,LIMIT[name[:4]]/want)
        for q in which:
            for o in d.parts.get(q,[]):
                if o.get('tri',0)>0: o['tri']=max(6,int(o['tri']*share))
                if o.get('tri',0)>0: c=light_copy(o); groups_all(c,bones); lows.append(c); ids+=[PARTS.index(q)]*len(c.data.polygons)
        counts={q:0 for q in which}; low=join(lows,name); 
        # joining keeps the order of the pieces, so the numbers still fit; make sure
        ids=np.array(ids); assert len(ids)==len(low.data.polygons); tri=np.array([len(x.vertices)-2 for x in low.data.polygons]); print(team,name,{PARTS[i]:int(tri[ids==i].sum()) for i in sorted(set(ids))},'all',tri.sum(),flush=True); order=ids
        unwrap(low,order); pics=bake_all(low,order,d.parts,sz,every); save(name+'_colour.png',srgb(pics['colour'])); save(name+'_normal.png',pics['NORMAL']); save(name+'_surface.png',np.stack([pics['AO'][...,0],pics['rm'][...,1],pics['rm'][...,2]],-1)); low.data.materials.clear(); low.data.materials.append(bpy.data.materials.new(name)); done.append(low)
    char,helm=done; helm.vertex_groups.clear(); gun=old_gun(team); bpy.context.view_layer.objects.active=arm; arm.hide_set(False); bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); bpy.ops.object.mode_set(mode='POSE'); bpy.ops.pose.armature_apply(); bpy.ops.object.mode_set(mode='OBJECT')
    for o in(char,ball_): o.vertex_groups.active_index=0; q=o.modifiers.new('arm','ARMATURE'); q.object=arm; o.parent=arm; bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL',limit=4); bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL',lock_active=False)
    for x in list(bpy.data.objects):
        if x not in(char,helm,gun,ball_,arm): bpy.data.objects.remove(x)
    for x in(char,helm,gun,ball_,arm): x.hide_render=False
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=OUT_+f'char_{team}.glb',use_selection=True,export_format='GLB',export_yup=True,export_animations=False,export_materials='PLACEHOLDER'); print('OK',team,flush=True)
if __name__=='__main__': export(sys.argv[1],int(sys.argv[2]) if len(sys.argv)>2 else 2048)
