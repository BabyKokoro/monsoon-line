"""A light copy of a character for the distance. Every vertex of a character is moved by its bones in each frame, so
people far away should not cost as much as those close by. Same skeleton, same pictures.
Usage: python3 far_model.py char_ember char_reef      (then run add_rest.py on the *_far files)
A name may start with a folder, seen from game/assets: ../trial/people/char_reef"""
import bpy,sys,pathlib
A=pathlib.Path(__file__).parents[2]/'game/assets'
for n in [a for a in sys.argv[1:] if pathlib.Path(a).name.startswith('char_')]:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=str(A/f'{n}.glb')); body=next(o for o in bpy.data.objects if o.type=='MESH' and o.name.startswith('char_')); arm=next(o for o in bpy.data.objects if o.type=='ARMATURE')
    for o in list(bpy.data.objects):
        if o not in(body,arm): bpy.data.objects.remove(o)
    me=body.data
    for u in list(me.uv_layers)[1:]: me.uv_layers.remove(u)
    before=sum(len(p.vertices)-2 for p in me.polygons); bpy.context.view_layer.objects.active=body; body.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=.0004); bpy.ops.object.mode_set(mode='OBJECT')
    d=body.modifiers.new('d','DECIMATE'); d.ratio=2600/before; d.use_collapse_triangulate=True
    while body.modifiers[0]!=d: bpy.ops.object.modifier_move_up(modifier='d')
    bpy.ops.object.modifier_apply(modifier='d'); [setattr(p,'use_smooth',True) for p in me.polygons]
    body.name=me.name='far_'+pathlib.Path(n).name; bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=str(A/f'{n}_far.glb'),use_selection=True,export_format='GLB',export_yup=True,export_animations=False,export_materials='PLACEHOLDER'); print('OK',n,before,'->',sum(len(p.vertices)-2 for p in me.polygons),flush=True)
