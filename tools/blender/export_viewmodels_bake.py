"""Bakes one channel of a mesh with look-dev materials into an image."""
import bpy, numpy as np
def srgb(x): x=np.clip(x,0,1); return np.where(x<=.0031308,x*12.92,1.055*x**(1/2.4)-.055)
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
def bake_shape(o,size):
    """small relief of the materials as a normal map, and soft contact shadows"""
    s=bpy.context.scene; got=[]
    for x in s.objects: x.select_set(x is o)
    bpy.context.view_layer.objects.active=o
    if not s.world: s.world=bpy.data.worlds.new('w')
    s.world.light_settings.distance=.05
    for kind,n,samples in(('NORMAL',size,8),('AO',size//2,48)):
        im=bpy.data.images.new('s',n,n,alpha=False,float_buffer=True); im.colorspace_settings.name='Non-Color'
        for m in o.data.materials: q=m.node_tree.nodes.new('ShaderNodeTexImage'); q.image=im; m.node_tree.nodes.active=q
        s.cycles.samples=samples; s.render.bake.margin=4; s.render.bake.normal_space='TANGENT'; bpy.ops.object.bake(type=kind)
        px=np.empty(n*n*4,np.float32); im.pixels.foreach_get(px); got.append(px.reshape(n,n,4)[::-1,:,:3].copy())
    return got[0],got[1][...,0]
