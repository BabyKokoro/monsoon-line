"""The player's own arms: one mesh with a skeleton, baked textures. The poses come from hands.py.
Usage: python3 export_hands.py [-p]"""
from hands import *
from export_viewmodels_bake import bake,bake_shape
TEAM='reef'
def knuckles(m):
    """hard guards on the glove, so the hand reads as gear and not as a bare shape"""
    pm=polymer('#15181a'); st=webbing('#4a4d44'); B=m.arm.data.bones
    for s,k in((-1,'r'),(1,'l')):
        y=(B['middle_01_'+k].head_local-B['hand_'+k].head_local).normalized(); ac=(B['index_01_'+k].head_local-B['pinky_01_'+k].head_local).normalized(); n=ac.cross(y) if k=='r' else y.cross(ac); n.normalize(); up=-n
        for f,w in(('index',.0165),('middle',.0170),('ring',.0160),('pinky',.0140)):
            p=B[f'{f}_01_{k}'].head_local.copy(); d=(B[f'{f}_01_{k}'].tail_local-p).normalized(); X=frame3(d,up); X.translation=p+up*.0112-d*.004
            m.rigid('hand_'+k,lambda X=X,w=w:box('Hands_guard',(w,.024,.0085),(0,0,0),pm,bev=.0034,seg=3,top=(.80,.74),X=X))
            q=B[f'{f}_02_{k}']; p2=q.head_local.lerp(q.tail_local,.42); d2=(q.tail_local-q.head_local).normalized(); X2=frame3(d2,up); X2.translation=p2+up*(.0088 if f!='pinky' else .0078); m.rigid(f'{f}_02_{k}',lambda X=X2,w=w:box('Hands_pad',(w*.70,.0135,.0045),(0,0,0),pm,bev=.0018,seg=2,top=(.85,.8),X=X))
        c=(B['hand_'+k].head_local*.45+B['middle_01_'+k].head_local*.55); X=frame3(y,up); X.translation=c+up*.0165; m.rigid('hand_'+k,lambda X=X:box('Hands_plate',(.044,.040,.005),(0,0,0),st,bev=.0022,seg=2,top=(.86,.9),X=X))
rscene(); m=Man(); dress(m,TEAM); knuckles(m); bone_of={o.name:b for o,b in m.gear}; objs=[]
tan=leather('#3f443a')
for o in list(bpy.data.objects):
    if o.type!='MESH': continue
    if o.name.startswith('Hands_glove'): o.data.materials[0]=tan   # stands out from dark guns
    n=o.name; b=bone_of.get(n,'')
    if n.startswith(('Hands','Torso_jacket')) and not b: objs.append(o)
    elif n.startswith(('Cuff','Elbow','Hands')) : objs.append(o); [o.vertex_groups.remove(g) for g in list(o.vertex_groups)]; o.vertex_groups.new(name=b).add(list(range(len(o.data.vertices))),1.,'REPLACE')
    else: bpy.data.objects.remove(o)
for o in objs:
    for q in list(o.modifiers):
        if q.type=='SUBSURF': q.levels=q.render_levels=2 if o.name.startswith('Hands_glove') else 1
        elif q.type=='ARMATURE': o.modifiers.remove(q)
    bpy.context.view_layer.update(); bake_modifiers(o); o.data.transform(o.matrix_world); o.matrix_world=M()
    if o.name.startswith('Torso'):
        bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[v for v in bm.verts if abs(v.co.x)<.185],context='VERTS'); bm.to_mesh(o.data); bm.free()
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=objs[0]; o.name='hands'; me=o.data
keep=['Root']+[b.name for b in m.arm.data.bones if b.name.split('_')[0] in FING+('thumb','hand','lowerarm','upperarm')]
for s,sg in(('l',1),('r',-1)): # everything above the shoulder follows the upper arm
    u=o.vertex_groups.get('upperarm_'+s) or o.vertex_groups.new(name='upperarm_'+s)
    for v in me.vertices:
        if v.co.x*sg>0:
            lost=sum(g.weight for g in v.groups if o.vertex_groups[g.group].name not in keep)
            if lost>0: u.add([v.index],lost,'ADD')
for g in list(o.vertex_groups):
    if g.name not in keep: o.vertex_groups.remove(g)
bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL',limit=4); bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL',lock_active=False)
tri=sum(len(p.vertices)-2 for p in me.polygons)
if tri>17000: d=o.modifiers.new('d','DECIMATE'); d.ratio=17000/tri; bpy.ops.object.modifier_apply(modifier='d')
while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
me.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.0012); bpy.ops.object.mode_set(mode='OBJECT')
col=bake(o,'Base Color','',2048,True); ro=bake(o,'Roughness','',1024,False)[...,0]; mt=bake(o,'Metallic','',1024,False)[...,0]; nm,ao=bake_shape(o,2048)
save_img('hands_colour.png',col); save_img('hands_normal.png',nm); save_img('hands_surface.png',np.stack([ao,ro,mt],-1))
me.materials.clear(); me.materials.append(bpy.data.materials.new('hands'))
a=m.arm; a.hide_viewport=False; bpy.ops.object.select_all(action='DESELECT'); a.select_set(True); bpy.context.view_layer.objects.active=a; bpy.ops.object.mode_set(mode='EDIT')
for b in list(a.data.edit_bones):
    if b.name in keep: b.use_connect=False
for s in 'lr': a.data.edit_bones['upperarm_'+s].parent=a.data.edit_bones['Root']
for b in list(a.data.edit_bones):
    if b.name not in keep: a.data.edit_bones.remove(b)
bpy.ops.object.mode_set(mode='OBJECT'); q=o.modifiers.new('arm','ARMATURE'); q.object=a; o.parent=a; a.name='arms'
for b in a.pose.bones: b.matrix_basis=M()
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); a.select_set(True); bpy.context.view_layer.objects.active=a
bpy.ops.export_scene.gltf(filepath=GAME+'hands.glb',use_selection=True,export_format='GLB',export_yup=True,export_animations=False,export_skins=True)
print('OK hands',tri,'->',sum(len(p.vertices)-2 for p in me.polygons),len(keep),'bones')
