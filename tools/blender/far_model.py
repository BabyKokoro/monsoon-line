"""A light copy of a character for the distance. Every vertex of a character is moved by its bones in each frame, so
people far away should not cost as much as those close by. Same skeleton, same pictures.
What lies under a mask, a vest or a scarf is taken out first. Otherwise the coarse skin comes through the coarse cloth: a face with a balaclava had
patches all over. The head and the collar keep more of their points than the rest.
Usage: python3 far_model.py char_ember char_reef      (then run add_rest.py on the *_far files)
A name may start with a folder, seen from game/assets: starters/char_reef"""
import bpy,sys,pathlib,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
A=pathlib.Path(__file__).parents[2]/'game/assets'; COUNT=2900; SKIN=0   # the first of the parts in export_people.py
COVER=.045                # metres within which something has to lie over a face that nobody can see
def hidden(P,F,part):
    """faces that have another thing of the outfit close over them, whichever way one looks. Skin goes earlier than cloth: also where only a slit shows it"""
    n=40; i=np.arange(n)+.5; z=1-i/n; a=np.pi*(1+5**.5)*i; r=np.sqrt(1-z*z); R=np.c_[r*np.cos(a),r*np.sin(a),z][z>.15]
    tree=BVHTree.FromPolygons(P.tolist(),F.tolist()); T=P[F]; N=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); long=np.linalg.norm(N,axis=1); N/=np.maximum(long,1e-12)[:,None]; own=part[F[:,0]]; out=long<1e-12
    for f in np.nonzero(~out)[0]:
        u=np.cross(N[f],(1.,0,0) if abs(N[f][0])<.8 else (0,1.,0)); u/=np.linalg.norm(u); D=R[:,:1]*u+R[:,1:2]*np.cross(N[f],u)+R[:,2:]*N[f]; c=T[f].mean(0); free=0; may=len(D)*4*(.30 if own[f]==SKIN else .015)
        for p in (c,*(T[f]*.9+c*.1)):
            for d,z in zip(D,R[:,2]):
                q=Vector(p+N[f]*.0004); way=Vector(d); left=COVER/max(z,.3)
                while left>0:
                    at,_,k,far=tree.ray_cast(q,way,left)
                    if at is None: free+=1; break
                    if own[k]!=own[f]: break
                    q=at+way*.0004; left-=far+.0004
                else: free+=1
            if free>may: break
        out[f]=free<=may
    return out
for n in [a for a in sys.argv[1:] if pathlib.Path(a).name.startswith('char_')]:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=str(A/f'{n}.glb')); body=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('char_')); arm=next(o for o in bpy.data.objects if o.type=='ARMATURE')
    for o in list(bpy.data.objects):
        if o not in(body,arm): bpy.data.objects.remove(o)
    me=body.data; P=np.array([v.co for v in me.vertices]); F=np.array([p.vertices for p in me.polygons]); part=np.zeros(len(P),int); uv=me.uv_layers[1].data
    for l in me.loops: part[l.vertex_index]=int(uv[l.index].uv.x*32)
    gone=hidden(P,F,part)
    for u in list(me.uv_layers)[1:]: me.uv_layers.remove(u)
    bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active=body; body.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.select_all(action='DESELECT'); bpy.ops.object.mode_set(mode='OBJECT'); me.polygons.foreach_set('select',gone)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.delete(type='FACE'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0004); bpy.ops.object.mode_set(mode='OBJECT')
    g=body.vertex_groups.new(name='give'); top=max(v.co.z for v in me.vertices)
    for v in me.vertices: g.add([v.index],float(.6+.4*np.clip((top-v.co.z-.30)/.08,0,1)),'REPLACE')
    d=body.modifiers.new('d','DECIMATE'); d.ratio=COUNT/len(me.polygons); d.use_collapse_triangulate=True; d.vertex_group='give'; d.vertex_group_factor=1.
    while body.modifiers[0]!=d: bpy.ops.object.modifier_move_up(modifier='d')
    bpy.ops.object.modifier_apply(modifier='d'); body.vertex_groups.remove(body.vertex_groups['give']); [setattr(p,'use_smooth',True) for p in me.polygons]
    body.name=me.name='far_'+pathlib.Path(n).name; bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=str(A/f'{n}_far.glb'),use_selection=True,export_format='GLB',export_yup=True,export_animations=False,export_materials='PLACEHOLDER'); print('OK',n,len(F),'faces,',gone.sum(),'of them covered ->',sum(len(p.vertices)-2 for p in me.polygons),flush=True)
