import sys,pathlib; sys.path.insert(0,str(pathlib.Path(__file__).parent)); from real import *
s=rscene(); Q='-q' in sys.argv; A='/tmp/q_' if Q else ART
boards=w_boards(); P=dict(metal=w_rust('#3a4040',.50),dark=flat('#0b0b0b',.9),wood=w_wood(),teal=w_corr('#1f4a4c','X'),deep=w_wood('#1f1914','#3f3024'),yel=w_rust('#9a6a18',.50),rust=w_rust('#6b2f1a',.44))
brick=w_brick('XZ'); brickY=w_brick('YZ'); wall=w_plaster('XZ'); wet=w_wet('concrete'); yard=w_setts(); plank=w_wet('planks'); sea=w_sea(); tarp=w_cloth('#a06c16','#5f4010'); sack=w_cloth('#8a7048','#5a4729',60.); shelf=w_wood('#2a1a12','#4d3222'); roof=w_corr('#4a4038','X'); lampm=flat('#ffb45a',.4,0.,26.)
def b(n,x0,x1,y0,y1,z0,z1,m,bev=.03,**k):
    if z0==0: z0=-.045   # the rounded lower edge sits inside the floor, so nothing shows through underneath
    return box(n,(x1-x0,y1-y0,z1-z0),((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),m,bev=bev,seg=1,**k)
def crate(n,x0,x1,y0,y1,h,z=0):
    b(n,x0,x1,y0,y1,z,z+h,boards); e=.035; w=.13
    for zz in(z,z+h-w)+((z+h/2-w/2,) if h>1.6 else ()): b(n+'_frame',x0-e,x1+e,y0-e,y1+e,zz,zz+w,P['deep'],bev=.012)
    for x in(x0-e,x1+e-w):
        for y in(y0-e,y1+e-w): b(n+'_post',x-.004,x+w+.004,y-.004,y+w+.004,z,z+h+.004,P['deep'],bev=.012)
def crates(n,x0,x1,y0,y1,h): crate(n+'_W',x0,x1,y0,y1,h); crate(n+'_E',-x1,-x0,y0,y1,h)
def both(n,x0,x1,y0,y1,z0,z1,m,**k): b(n+'_W',x0,x1,y0,y1,z0,z1,m,**k); b(n+'_E',-x1,-x0,y0,y1,z0,z1,m,**k)
# the floor runs on under every outer wall, with square edges
b('Floor_warehouse',-30.55,30.55,8,22.55,-.2,0,wet,bev=0); b('Floor_yard',-30.55,30.55,-6.5,8,-.2,0,yard,bev=0); b('Floor_pier',-30.55,30.55,-22.15,-6.5,-.2,0,plank,bev=0)
sea_o=b('Sea',-90,90,-120,-22,-1.6,-1.4,sea)
# outer walls
b('Wall_N',-30,30,22,22.5,0,6,brick); both('Wall_side',-30.5,-30,-8,22.5,0,5,brickY); both('Wall_side_low',-30.5,-30,-22,-8,0,1.1,wall); b('Rail_S',-30,30,-22.1,-21.9,0,.9,P['metal'])
# warehouse / yard divider with two connector doors and one central loft door
for x0,x1 in((-22,-11),(-7.5,-1.6),(1.6,7.5),(11,22)): b('Wall_wh',x0,x1,7.7,8.3,0,5,brick)
for x0,x1 in((-11,-7.5),(-1.6,1.6),(7.5,11)): b('Lintel',x0,x1,7.7,8.3,2.8,5,brick)
for sx in(-1,1):
    x0,x1=sorted((sx*22,sx*30.5)); b('Lintel_end',x0,x1,7.7,8.3,3.0,5,brick); b('Lintel_beam',x0,x1,7.62,8.38,2.86,3.0,P['deep']); b('Corner_column',*sorted((sx*21.98,sx*22.5)),7.55,8.45,0,5,brick)
b('Cornice',-30.5,30.5,7.62,8.38,5.0,5.42,wall); b('Cornice_N',-30.5,30.5,21.95,22.6,5.4,6.0,brick)
for sx in(-1,1): prof('Gable',[(7.7,4.9),(22.5,4.9),(22.5,5.5),(15.25,7.55),(7.7,5.42)],.5,brickY,M.Translation((sx*30.25,0,0)),.01)
# yard / pier divider: two customs sheds with gaps
for x0,x1 in((-20,-10),(-6,6),(10,20)): b('Shed',x0,x1,-8.6,-5.6,0,3.4,wall); b('Shed_roof',x0-.4,x1+.4,-9,-5.2,3.4,3.65,roof)
# spawn screens (block sight lines from spawn)
both('Screen_yard',-23.2,-22.6,-3.6,5.2,0,3.2,brickY); both('Screen_wh',-22.6,-22,10.8,20.4,0,3.4,brickY); both('Screen_pier',-22.6,-20,-18.8,-11.6,0,2.7,P['teal'])
# warehouse shelves (three aisles)
for x in(-18,-13.5,9.5,14): 
    for y in(11.3,17.6):
        b('Shelf',x,x+3.6,y,y+1.1,0,2.6,shelf); 
        for k in range(3): b('ShelfSack',x+.2+k*1.15,x+1.15+k*1.15,y-.06,y+1.16,1.35,1.95,sack,bev=.15); b('ShelfSack',x+.2+k*1.15,x+1.15+k*1.15,y-.06,y+1.16,.3,.9,sack,bev=.15)
# loft with two entries
b('Loft_deck',-5,5,14,21.9,3.0,3.2,shelf); 
for x in(-4.8,4.5): b('Loft_post',x,x+.3,14.1,14.4,0,3,P['wood'])
b('Loft_rail',-5,-1.5,14,14.1,3.2,4.1,P['wood']); b('Loft_rail',1.5,5,14,14.1,3.2,4.1,P['wood'])
for i in range(10): b('StairW%d'%i,-10+i*.5,-9.5+i*.5,19.8,21.6,0,.32*(i+1),P['wood'],bev=.01); b('StairE%d'%i,9.5-i*.5,10-i*.5,19.8,21.6,0,.32*(i+1),P['wood'],bev=.01)
b('Loft_crates',-2,2,19,20.4,3.2,4.3,sack,bev=.2)
b('Sorting_table',-2.4,2.4,10.6,11.8,0,1.1,P['wood'])
# yard: carts, tarped stacks, crane
def tarped(x,y,w,d,h): b('Tarp',x-w/2,x+w/2,y-d/2,y+d/2,0,h,tarp,bev=.22); 
for sx in(-1,1):
    tarped(sx*15.5,-1.5*sx,4.2,2.6,1.9); tarped(sx*6.2,3.6*sx,3,2.2,1.5)
    for k in range(4): crate('Crate',sx*10.5+k%2*1.1-.6,sx*10.5+k%2*1.1+.4,-3.8*sx+(k//2)*1.1-.5,-3.8*sx+(k//2)*1.1+.5,1.0+.9*(k==0))
b('Scale_house',-2.2,2.2,-1.6,1.8,0,2.9,wall); b('Scale_roof',-2.7,2.7,-2.1,2.3,2.9,3.15,P['teal'])
tube('Crane_mast',(0,-13,0),(0,-13,9),.35,P['yel']); limb('Crane_arm',(0,-13,8.6),(7.5,-19,10.5),.24,.14,P['yel']); tube('Crane_cable',(7.5,-19,10.4),(7.5,-19,4.4),.03,P['dark']); b('Crane_load',6.6,8.4,-19.8,-18.2,3.2,4.4,sack,bev=.25); b('Crane_base',-1.5,1.5,-14.5,-11.5,0,1.4,P['metal'])
crates('Cargo_stack',-15,-13,6.0,7.7,2.7)
crates('Aisle_stack',-20.2,-18.8,8.35,10.6,2.7); crates('Shed_stack',-14,-12.4,-5.7,-3.7,2.7); both('Net_stack',-10.4,-8.6,-13.9,-10.9,0,2.7,P['deep']); b('Winch_house',-1.4,1.4,-21.9,-18.5,0,2.7,wall); b('Winch_roof',-1.7,1.7,-21.95,-18.2,2.7,2.85,roof)
b('Net_rack',-.4,.4,-11.5,-8.6,0,3.0,P['deep'])
# pier cover
for x,y in((-13,-18.5),(13,-14.5),(-6.5,-13.2),(6.5,-18.4)): b('Barrelstack',x-1.3,x+1.3,y-.8,y+.8,0,1.35,P['rust'],bev=.1)
for x in range(-28,29,8): tube('Bollard',(x,-21.4,0),(x,-21.4,.7),.22,P['yel'])
# lanterns
LAMPS=[(-9.2,7.2,3.4),(9.2,7.2,3.4),(0,7.2,3.6),(-15,-5,3.2),(15,-5,3.2),(-8,-9.6,3.0),(8,-9.6,3.0),(-20,-16,3.1),(20,-16,3.1)]
for i,l in enumerate(LAMPS): ball('Lamp%d'%i,l,(.16,.16,.22),lampm)
bpy.context.view_layer.update()
# ---- TEST 1: no line of sight between spawns (eye 1.6 m, incl. jump 2.3 m)
dg=bpy.context.evaluated_depsgraph_get(); W=[(x,y) for x in(-29,-27,-25) for y in range(-21,22,1)]
hit=0;tot=0;bad=[]
for a in W:
    for c in W:
        for z in(1.6,2.3):
            p=V((*a,z)); q=V((-c[0],c[1],z)); d=q-p; r=s.ray_cast(dg,p,d.normalized(),distance=d.length); tot+=1
            if not r[0]: bad.append((a,c,z))
print('SPAWN_LOS pairs',tot,'visible',len(bad),bad[:6])
# ---- TEST 2: walkable connectivity at 0.5 m grid (agent radius .4) and lane travel distance
# ---- TEST 3: no gap at the foot of a wall, and none between walls, through which the sea can be seen from inside
gaps=[]
for ex in range(-29,30,2):
    for ey in range(-21,22,2):
        for ang in range(0,360,3):
            for ez in(1.14,1.69):
                for dip in(-4,-9,-16,-28,-45):
                    d=V((math.cos(math.radians(ang)),math.sin(math.radians(ang)),math.tan(math.radians(dip)))).normalized(); q=V((ex,ey,ez))
                    r=s.ray_cast(dg,q,d,distance=80); t=ez/-d.z; x,y=ex+d.x*t,ey+d.y*t
                    if abs(x)<30.3 and -21.95<y<22.3 and (not r[0] or r[1].z<-.03): gaps.append((ex,ey,ang,dip,round(x,2),round(y,2)))
print('FLOOR gaps',len(gaps),gaps[:6])
import heapq
def free(x,y):
    for dx,dy in((0,0),(.4,0),(-.4,0),(0,.4),(0,-.4)):
        up=s.ray_cast(dg,V((x+dx,y+dy,.3)),V((0,0,1)),distance=50)
        if up[0] and up[2].z>0: return False  # started inside a solid
        if up[0] and up[1].z<1.8: return False
        r=s.ray_cast(dg,V((x+dx,y+dy,2.2)),V((0,0,-1)),distance=1.7)
        if r[0]: return False
        if s.ray_cast(dg,V((x+dx,y+dy,.6)),V((0,0,1)),distance=1.1)[0]: return False
    return True
G={(i,j) for i in range(-59,60) for j in range(-43,44) if free(i/2,j/2)}
def path(a,ok):
    D={a:0};h=[(0,a)]
    while h:
        d,u=heapq.heappop(h)
        if d>D[u]: continue
        for dx in(-1,0,1):
            for dy in(-1,0,1):
                n=(u[0]+dx,u[1]+dy)
                if n in G and ok(n) and d+math.hypot(dx,dy)/2<D.get(n,1e9): D[n]=d+math.hypot(dx,dy)/2; heapq.heappush(h,(D[n],n))
    return D
st=min(G,key=lambda n:abs(n[0]+54)+abs(n[1]-0)); D=path(st,lambda n:True); print('REACH',len(D),'of',len(G),'cut off:',[(n[0]/2,n[1]/2) for n in G if n not in D][:6])
for nm,ok in(('warehouse',lambda n:abs(n[0])>46 or n[1]>17),('yard',lambda n:abs(n[0])>46 or -11<n[1]<15),('pier',lambda n:abs(n[0])>46 or n[1]<-17)):
    for tag,a in(('T',-54),('CT',54)):
        E=path(min(G,key=lambda n:abs(n[0]-a)+abs(n[1])),ok); m=min((v for k,v in E.items() if k[0]==0),default=None); print('LANE',nm,tag,'to centre m',m)
if '-t' in sys.argv: sys.exit()
# dressing (outside the walkable lanes or flush with cover, so the tests above still describe the layout)
random.seed(7)
def sacks(x,y,z,nx,ny,nz):
    for k in range(nz):
        for i in range(nx-k):
            for j in range(ny):
                o=box('Sack',(.78,.46,.27),(x+(i+k*.5)*.74+random.uniform(-.03,.03),y+j*.47,z+.13+k*.23),sack,rot=(0,random.uniform(-.05,.05),random.uniform(-.12,.12)),bev=.12,seg=4)
def barrel(x,y,z=0,m=None):
    m=m or P['rust']; tube('Barrel',(x,y,z),(x,y,z+.88),.29,m)
    for h in(.03,.30,.58,.85): tube('Barrel_ring',(x,y,z+h-.012),(x,y,z+h+.012),.302,m)
for x,y in((-13,-18.5),(13,-14.5),(-6.5,-13.2),(6.5,-18.4)):
    for i in range(4): barrel(x-.92+i*.61,y-1.12,0,P['teal'] if i%3==1 else None)
for x in(-21.4,-16.6,-11.5,-7.5,-2.1,1.6,7.0,11.0,16.2,21.0): b('Pilaster',x,x+.45,7.55,7.72,0,5.0,brick)
for x in(-20.2,-15.4,-10.45,-5.95,3.55,8.05,13.0,17.8): b('Win_sill',x-.1,x+2.5,7.5,7.75,3.2,3.3,wall); [b('Win_bar',x+.55+k*.6,x+.60+k*.6,7.55,7.62,3.3,4.4,P['dark'],bev=0) for k in range(3)]; b('Win_barh',x,x+2.4,7.55,7.62,3.83,3.88,P['dark'],bev=0)
for x0,x1 in((-20,-10),(-6,6),(10,20)):
    for k in range(int((x1-x0)/3.3)):
        x=x0+.7+k*3.3; b('Shed_door',x,x+1.5,-8.68,-8.58,0,2.3,P['wood'],bev=.02); b('Shed_win',x+1.9,x+2.7,-8.66,-8.58,1.3,2.2,flat('#ff9c3e',.4,0.,2.2),bev=0); b('Shed_winb',x+2.27,x+2.33,-8.7,-8.6,1.3,2.2,P['dark'],bev=0); b('Shed_winh',x+1.9,x+2.7,-8.7,-8.6,1.72,1.78,P['dark'],bev=0)
    b('Shed_awning',x0+.2,x1-.2,-9.9,-8.6,2.65,2.72,tarp,bev=.02,rot=(.28,0,0)); tube('Pipe',(x0+.25,-8.72,0),(x0+.25,-8.72,3.4),.05,P['metal'])
sacks(-18.6,-9.6,0,5,1,3); sacks(11.0,-9.6,0,4,1,3); sacks(-4.6,-9.5,0,4,1,2); sacks(2.1,-9.5,0,4,1,3)
for i in range(16): x=-29+i*3.9; tube('Pile',(x,-22.25,-1.6),(x,-22.25,.55+.25*(i%3)),.19,shelf); 
for i in range(9): tube('Tyre',(-26+i*6.5,-22.5,-.35),(-26+i*6.5,-22.28,-.35),.42,flat('#0d0d0d',.9))
for i in range(6): barrel(-16+i*.62,-20.9,0,P['teal'] if i in(1,4) else None)
# moored boat
prof('Boat_hull',[(-3.4,-.2),(3.1,-.3),(3.6,.75),(-4.3,1.0)],2.0,P['teal'],M.Translation((12,-25.2,-1.35))@M.Rotation(math.radians(90),4,'Z'),.12); b('Boat_cabin',12.4,14.4,-25.9,-24.5,-.7,1.0,wall); b('Boat_roof',12.2,14.6,-26.1,-24.3,1.0,1.1,roof); b('Boat_win',12.36,12.42,-25.6,-24.8,.1,.7,flat('#ff9c3e',.4,0.,4.),bev=0); tube('Boat_mast',(11.4,-25.2,-.4),(11.4,-25.2,3.6),.05,P['wood'])
bpy.ops.wm.save_as_mainfile(filepath=OUT+'map_spice_depot.blend')
# plan view
world((.75,.8,.82),.9); L=light((-30,-30,60),(0,0,0),26000,14,(1,.95,.88)); cam((0,0,80),(0,0,0),50,64)
render(A+'r_map_plan.png',*((640,480) if Q else (1600,1200)),False,12 if Q else 32)
# dusk view
bpy.data.objects.remove(L); w=s.world; nt=w.node_tree; bg=nt.nodes['Background']; bg.inputs[1].default_value=.55
tc=nt.nodes.new('ShaderNodeTexCoord'); sp=nt.nodes.new('ShaderNodeSeparateXYZ'); cr=nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(tc.outputs['Generated'],sp.inputs[0]); nt.links.new(sp.outputs[2],cr.inputs[0]); nt.links.new(cr.outputs[0],bg.inputs[0])
e=cr.color_ramp.elements; e[0].position=0; e[0].color=(1.0,.36,.09,1); e[1].position=.55; e[1].color=(.02,.07,.11,1); m=e.new(.14); m.color=(.55,.24,.16,1); m=e.new(.28); m.color=(.10,.20,.25,1)
for l in LAMPS:
    d=bpy.data.lights.new('pl','POINT'); d.energy=330; d.color=(1,.66,.28); d.shadow_soft_size=.25; o=bpy.data.objects.new('pl',d); s.collection.objects.link(o); o.location=V(l)-V((0,.35,.1))
for y0,y1,r in((8,15.3,.30),(15.1,22.5,-.30)): box('Roof_wh',(61,7.9,.25),(0,(y0+y1)/2,6.4),roof,rot=(r,0,0),bev=.02)
b('Clerestory',-28,28,14.9,15.4,6.2,7.6,lampm if False else brick)
for i,x in enumerate((-20.2,-15.4,-10.45,-5.95,3.55,8.05,13.0,17.8)): b('Window%d'%i,x,x+2.4,7.6,7.72,3.3,4.4,flat('#ff9c3e',.4,0.,3.5),bev=0)
light((60,-46,16),(0,-5,1),30000,12,(1,.50,.22)); light((-40,-50,40),(0,-5,0),14000,24,(.45,.70,.85))
w.node_tree.nodes['Background'].inputs[1].default_value=.75
cam((-17.2,-20.3,1.85),(3,-10.6,2.5),24)
render(A+'r_map_dusk.png',*((800,450) if Q else (1920,1080)),False,20 if Q else 64)
