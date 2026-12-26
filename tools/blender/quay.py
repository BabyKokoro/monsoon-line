"""Everything between the pier and the sea: the quay wall, piles, tyres, and two boats that move with the waves.
Baked on its own, with the same evening light as the map. Usage: python3 quay.py [-p]   (-p: only a picture)"""
from export_game import *
from export_viewmodels_bake import srgb
LOOK='-p' in sys.argv; s=rscene(); random.seed(4)
DECK=-22.15; SEA=-1.45
boards=wood('#3a2c20','#6a5037'); dark=wood('#1d1712','#3a2d20'); wall=w_plaster('XZ','#6a665c'); rust=w_rust('#6b2f1a',.5); teal=paint('#1f5a5a','#2f3f3a'); red=paint('#6a2418','#3a1a12'); white=paint('#b9b19c','#7a705c'); amber=paint('#a8741c','#5a4010'); rope=fabric('#8a7a58','#5a4c34',fold=0.); black=flat('#101010',.9); glow=flat('#ff9c3e',.4,0.,2.6); metal=gunmetal('#4a4c4a')
made={}
def group(n,fn):
    a=set(bpy.data.objects); fn(); made[n]=[o for o in set(bpy.data.objects)-a if o.type=='MESH']
def line(n,pts,r,m):
    for a,b in zip(pts,pts[1:]): limb(n,a,b,r,r,m,seg=6)
def quay():
    # wall under the deck on the three open sides, with a timber beam along its top
    box('Wall_S',(61.1,.30,2.2),(0,DECK+.12,-1.12),wall,bev=.02,seg=1); 
    for sx in(-1,1): box('Wall_side',(.30,44.6,2.2),(sx*30.42,0,-1.12),wall,bev=.02,seg=1)
    box('Beam_S',(61.3,.16,.26),(0,DECK-.09,-.16),dark,bev=.02,seg=1); box('Beam_S2',(61.3,.12,.18),(0,DECK-.08,-.95),dark,bev=.02,seg=1)
    for i in range(16):
        x=-29+i*3.9; h=.10+.16*(i%3); tube('Pile',(x,DECK-.30,-2.0),(x,DECK-.30,h),.17,dark); tube('Cap',(x,DECK-.30,h-.005),(x,DECK-.30,h+.03),.185,metal)
        for z in(-.30,-.95): tube('Band',(x,DECK-.30,z-.03),(x,DECK-.30,z+.03),.178,rust)
    for i in range(9):
        x=-27.1+i*6.7; n=20; c=V((x,DECK-.24,-.62))
        for k in range(n):
            a,b=2*math.pi*k/n,2*math.pi*(k+1)/n; limb('Tyre',c+V((.30*math.cos(a),0,.30*math.sin(a))),c+V((.30*math.cos(b),0,.30*math.sin(b))),.095,.095,black,seg=8)
        for q in(-1,1): line('Tyrerope',[c+V((q*.12,-.02,.27)),V((x+q*.20,DECK-.10,.02))],.014,rope)
    for x in(-14,16.5):
        for q in(-.24,.24): tube('Ladder',(x+q,DECK-.20,-2.0),(x+q,DECK-.20,.25),.028,rust)
        for k in range(8): tube('Rung',(x-.24,DECK-.20,-1.7+k*.24),(x+.24,DECK-.20,-1.7+k*.24),.018,rust)
def hull(n,L,B,D,sheer,m1,m2,deck,strakes=9,stern=.78):
    """lapstrake hull along x, bow at +x, keel at 0"""
    st=26; rows=[]
    def pt(t,u):
        w=B*((1-max(0,t)**2.5) if t>0 else (1-(1-stern)*(-t)**2)); keel=D*.52*max(0,t-.35)**2/.42; top=D+sheer*(.25*(-min(0,t))**2+max(0,t)**2); x=L/2*t+(.42*u*L/7*max(0,t)**3)
        return x,w*min(1,u**.52*(1.02-.02*u)),keel+(top-keel)*u**1.45
    for k in range(strakes):
        u0,u1=k/strakes,(k+1)/strakes; vs=[];fs=[]
        for sg in(-1,1):
            o=len(vs)
            for i in range(st+1):
                t=-1+2*i/st; a=pt(t,u0); b=pt(t,u1); lap=.016*(1 if 0<abs(t)<.97 else .3); vs+= [(a[0],sg*(a[1]+lap),a[2]-.012),(b[0],sg*b[1],b[2])]
            for i in range(st): q=(o+2*i,o+2*i+2,o+2*i+3,o+2*i+1); fs.append(q if sg<0 else q[::-1])
        if k==0: pass
        me=bpy.data.meshes.new(n); me.from_pydata(vs,[],fs); ob=kit._obj(n,me,m2 if u1*D<.42*D else (white if k==strakes-2 else m1)); ob.data.polygons.foreach_set('use_smooth',[False]*len(fs)); q=ob.modifiers.new('s','SOLIDIFY'); q.thickness=.022
    # transom, deck, rails
    a=[pt(-1,k/strakes) for k in range(strakes+1)]; vs=[(x,-y,z) for x,y,z in a]+[(x,y,z) for x,y,z in a[::-1]]; me=bpy.data.meshes.new(n+'t'); me.from_pydata(vs,[],[tuple(range(len(vs)))]); ob=kit._obj(n+'_transom',me,m1); q=ob.modifiers.new('s','SOLIDIFY'); q.thickness=.04
    vs=[];fs=[]
    for i in range(st+1):
        t=-1+2*i/st*.985; x,y,z=pt(t,.80); vs+= [(x,-y*.985,deck),(x,y*.985,deck)]
        if i: fs.append((2*i-2,2*i,2*i+1,2*i-1))   # faces up
    me=bpy.data.meshes.new(n+'d'); me.from_pydata(vs,[],fs); kit._obj(n+'_deck',me,boards)
    for sg in(-1,1): line(n+'_rail',[V((x,sg*y,z+.015)) for x,y,z in (pt(-1+2*i/st,1) for i in range(st+1))],.040,dark)
    return pt
def trawler():
    p=hull('Hull',7.6,1.28,1.45,.75,teal,red,1.02); C=1.02
    # wheelhouse with real window openings, lit inside
    for sx,w in((-1.0,None),(.75,None)): pass
    x0,x1,y0,y1,z0,z1=-1.75,.10,-.78,.78,C,C+1.95
    for y in(y0,y1): box('Cab',(x1-x0,.05,.85),((x0+x1)/2,y,z0+.42),white,bev=.008); box('Cab',(x1-x0,.05,.22),((x0+x1)/2,y,z1-.11),white,bev=.008); [box('Cab',(.12,.05,.90),(x,y,z0+1.29),white,bev=.008) for x in(x0+.06,(x0+x1)/2,x1-.06)]
    for x in(x0,x1): box('Cab',(.05,y1-y0,.85),(x,0,z0+.42),white,bev=.008); box('Cab',(.05,y1-y0,.22),(x,0,z1-.11),white,bev=.008); [box('Cab',(.05,.12,.90),(x,y,z0+1.29),white,bev=.008) for y in(y0+.06,0,y1-.06)]
    box('Cabin_inside',(1.72,1.44,1.80),((x0+x1)/2,0,z0+.92),flat('#2a1608',.9),bev=0); 
    for y in(y0+.022,y1-.022): box('Pane',(1.66,.008,.88),((x0+x1)/2,y,z0+1.28),glow,bev=0)
    box('Pane',(.008,1.40,.88),(x1-.022,0,z0+1.28),glow,bev=0); box('Roof',(2.25,1.95,.08),((x0+x1)/2+.05,0,z1+.03),red,bev=.03); box('Roof2',(2.05,1.75,.05),((x0+x1)/2+.05,0,z1+.09),amber,bev=.02)
    tube('Funnel',(-1.45,.42,z1),(-1.45,.42,z1+.62),.085,metal); tube('Fcap',(-1.45,.42,z1+.60),(-1.45,.42,z1+.66),.10,black)
    tube('Mast',(.62,0,C),(.62,0,C+4.3),.060,dark,r2=.038); limb('Boom',(.66,0,C+.9),(2.75,0,C+2.7),.042,.030,dark,seg=10); line('Stay',[V((.62,0,C+4.2)),V((3.75,0,C+1.05))],.010,rope); line('Stay',[V((.62,0,C+4.2)),V((-3.55,0,C+.55))],.010,rope); line('Stay',[V((.62,0,C+3.6)),V((2.7,0,C+2.68))],.009,rope)
    for q in(-1,1): line('Shroud',[V((.62,0,C+3.7)),V((.4,q*1.18,C+.45))],.009,rope)
    for i in range(7): t=(i+1)/8; a=V((.62,0,C+4.2)).lerp(V((-3.55,0,C+.55)),t); ball('Lamp',a-V((0,0,.09)),(.05,.05,.065),glow)
    for x,y,h in((1.35,-.45,.34),(1.35,.10,.34),(1.80,-.20,.34),(-2.35,.30,.30)): 
        box('Crate',(.46,.40,h),(x,y,C+h/2),boards,bev=.012); [box('Slat',(.48,.42,.03),(x,y,C+.08+.16*k),dark,bev=.004) for k in(0,1)]
    for k in range(5): t=k/5; ball('Net',(-2.9+.12*k,-.35+.10*(k%2),C+.10+.05*(k%2)),(.36,.30,.16),fabric('#3f5a4a','#26382e',fold=2.))
    for x,y in((2.6,.40),(-3.2,.55),(-3.2,-.6)): tube('Bitt',(x,y,C),(x,y,C+.42),.045,metal)
    for i in range(5):
        n=16; c=V((-2.6+i*1.25,-1.30+.02*(i%2),C+.10))
        for k in range(n): a,b=2*math.pi*k/n,2*math.pi*(k+1)/n; limb('Fender',c+V((.19*math.cos(a),0,.19*math.sin(a))),c+V((.19*math.cos(b),0,.19*math.sin(b))),.06,.06,black,seg=6)
def dinghy():
    hull('Row',3.3,.62,.52,.26,amber,dark,.16,strakes=6,stern=.72)
    for x,w in((-.95,.86),(0,.98),(.80,.72)): box('Bench',(.24,w,.03),(x,0,.36),boards,bev=.006)
    for q in(-1,1): limb('Oar',(-1.15,q*.10,.405),(.75,q*.16,.405),.018,.018,boards,seg=8); box('Blade',(.40,.11,.02),(.86,q*.165,.405),boards,bev=.006)
    ball('Coil',(1.12,0,.24),(.16,.16,.05),rope)
group('quay',quay); group('boat',trawler); group('dinghy',dinghy)
PLACE=dict(quay=M(),boat=M.Translation((11.8,-24.35,SEA-.42)),dinghy=M.Translation((-7.6,-23.45,SEA-.16))@M.Rotation(.10,4,'Z'))
if __name__=='__main__':
    for n,l in made.items():
        for o in l: o.matrix_world=PLACE[n]@o.matrix_world
    wd=s.world or bpy.data.worlds.new('w'); s.world=wd; world((.62,.50,.46),.75); light((60,-46,16),(0,-22,0),30000,12,(1,.50,.22)); light((-40,-50,40),(0,-22,0),14000,24,(.45,.70,.85))
    if LOOK:
        box('Seaplane',(120,60,.02),(0,-52,SEA),flat('#0c2a2c',.15),bev=0); box('Deckplane',(61,44,.1),(0,0,-.05),boards,bev=0)
        cam((5.5,-19.5,1.7),(11.5,-24.5,-.1),24); render('/tmp/quay1.png',1100,620,False,24); cam((20.,-31.,1.2),(10.5,-23.6,.4),30); render('/tmp/quay2.png',1100,620,False,24); cam((-3.5,-28,.6),(-8,-22.5,-.6),30); render('/tmp/quay3.png',1100,620,False,24); sys.exit()
    out=[]
    for n,target,size in(('quay',9000,2048),('boat',12000,1024),('dinghy',2500,512)):
        objs=made[n]
        for o in objs:
            for q in list(o.modifiers):
                if q.type=='BEVEL': q.segments=1
        bpy.context.view_layer.update()
        for o in objs: bake_modifiers(o); o.data.transform(o.matrix_world); o.matrix_world=M()
        bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=objs[0]; o.name=n; me=o.data; me.name=n
        while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
        tri=sum(len(p.vertices)-2 for p in me.polygons)
        if tri>target: d=o.modifiers.new('d','DECIMATE'); d.ratio=target/tri; bpy.ops.object.modifier_apply(modifier='d')
        me.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(62),island_margin=.0015); bpy.ops.object.mode_set(mode='OBJECT')
        out.append((o,n,size)); print(n,'triangles',tri,'->',sum(len(p.vertices)-2 for p in me.polygons),flush=True)
    for o,n,size in out:
        im=bpy.data.images.new(n,size,size,alpha=False,float_buffer=True)
        for m in o.data.materials: q=m.node_tree.nodes.new('ShaderNodeTexImage'); q.image=im; m.node_tree.nodes.active=q
        for x in s.objects: x.select_set(x is o)
        bpy.context.view_layer.objects.active=o; s.cycles.samples=64; s.cycles.use_denoising=False; s.render.bake.margin=4; s.render.bake.use_pass_direct=s.render.bake.use_pass_indirect=s.render.bake.use_pass_color=True; bpy.ops.object.bake(type='COMBINED',pass_filter={'EMIT','DIRECT','INDIRECT','COLOR','DIFFUSE'})
        px=np.empty(size*size*4,np.float32); im.pixels.foreach_get(px); a=px.reshape(size,size,4)[::-1,:,:3].copy(); print(n,'mean',a.mean(),'p99',np.percentile(a,99)); a=a*1.15; a=a/(1+np.clip(a-.8,0,None)*.5); save_img(n+'_colour.png',srgb(a))
        P=PLACE[n].copy(); o.data.transform(P.inverted()); o.matrix_world=P; o.data.materials.clear(); o.data.materials.append(bpy.data.materials.new(n)); [setattr(p,'material_index',0) for p in o.data.polygons]
    for x in s.objects: x.select_set(x in [q[0] for q in out])
    bpy.ops.export_scene.gltf(filepath=GAME+'quay.glb',use_selection=True,export_format='GLB',export_yup=True); print('OK quay',flush=True)
