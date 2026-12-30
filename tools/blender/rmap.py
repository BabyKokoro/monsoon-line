import sys,pathlib; sys.path.insert(0,str(pathlib.Path(__file__).parent)); from real import *
s=rscene(); Q='-q' in sys.argv; A='/tmp/q_' if Q else ART
boards=w_boards(); P=dict(metal=w_rust('#3a4040',.50),dark=flat('#0b0b0b',.9),wood=w_wood(),teal=w_corr('#1f4a4c','X'),deep=w_wood('#1f1914','#3f3024'),yel=w_rust('#9a6a18',.50),teal_paint=w_rust('#23484a',.60),rust=w_rust('#6b2f1a',.44))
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
def holed(n,x0,x1,y0,y1,z0,z1,holes,m):
    """a wall with real openings in one mesh, so that the light runs on without seams"""
    if z0==0: z0=-.045
    H=[h for h in holes if h[0]>=x0-.01 and h[1]<=x1+.01]; X=sorted({x0,x1,*(q for h in H for q in h[:2])}); Z=sorted({z0,z1,*(q for h in H for q in h[2:])})
    full=lambda i,k:0<=i<len(X)-1 and 0<=k<len(Z)-1 and not any(h[0]<=X[i]<h[1] and h[2]<=Z[k]<h[3] for h in H)
    vs=[(x,y,z) for y in(y0,y1) for x in X for z in Z]; w=len(Z); at=lambda s,i,k:s*len(X)*w+i*w+k; fs=[]
    for i in range(len(X)-1):
        for k in range(w-1):
            if not full(i,k): continue
            fs+=[(at(0,i,k),at(0,i+1,k),at(0,i+1,k+1),at(0,i,k+1)),(at(1,i,k),at(1,i,k+1),at(1,i+1,k+1),at(1,i+1,k))]
            if not full(i-1,k): fs.append((at(0,i,k),at(0,i,k+1),at(1,i,k+1),at(1,i,k)))
            if not full(i+1,k): fs.append((at(0,i+1,k),at(1,i+1,k),at(1,i+1,k+1),at(0,i+1,k+1)))
            if not full(i,k-1): fs.append((at(0,i,k),at(1,i,k),at(1,i+1,k),at(0,i+1,k)))
            if not full(i,k+1): fs.append((at(0,i,k+1),at(0,i+1,k+1),at(1,i+1,k+1),at(1,i,k+1)))
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],fs); o=kit._obj(n,me,m); me.polygons.foreach_set('use_smooth',[False]*len(fs)); return o
PANES=[]   # middle, width and height of every pane; the game builds the glass from this list
def window(x0,x1,z0,z1,y,cols,rows,m,edge=.055,bar=.030,deep=.07):
    """a steel frame with bars, and a thin pane in each field"""
    for a,c,lo,hi in((x0,x1,z0,z0+edge),(x0,x1,z1-edge,z1),(x0,x0+edge,z0+edge,z1-edge),(x1-edge,x1,z0+edge,z1-edge)): b('Win_frame',a,c,y-deep/2,y+deep/2,lo,hi,m,bev=0)
    w=(x1-x0-2*edge-(cols-1)*bar)/cols; h=(z1-z0-2*edge-(rows-1)*bar)/rows
    for i in range(1,cols): u=x0+edge+i*w+(i-1)*bar; b('Win_bar',u,u+bar,y-.022,y+.022,z0+edge,z1-edge,m,bev=0)
    for j in range(1,rows): v=z0+edge+j*h+(j-1)*bar; b('Win_barh',x0+edge,x1-edge,y-.020,y+.020,v,v+bar,m,bev=0)
    for i in range(cols):
        for j in range(rows): PANES.append((x0+edge+w/2+i*(w+bar),y,z0+edge+h/2+j*(h+bar),w,h))
def pipe(n,pts,r,m,seg=8):
    pts=[V(p) for p in pts]; vs=[]; fs=[]
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized(); q=d.to_track_quat('Z','Y')
        for k in range(seg): vs.append(p+q@V((r*math.cos(TAU*k/seg),r*math.sin(TAU*k/seg),0)))
    for i in range(len(pts)-1):
        for k in range(seg): j=(k+1)%seg; fs.append((i*seg+k,i*seg+j,(i+1)*seg+j,(i+1)*seg+k))
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],fs); return kit._obj(n,me,m)
def lathe(n,at,pts,m,seg=20):
    """a turned shape: (radius, height) pairs around an upright axis"""
    vs=[V(at)+V((r*math.cos(TAU*k/seg),r*math.sin(TAU*k/seg),z)) for r,z in pts for k in range(seg)]
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],[(i*seg+(k+1)%seg,i*seg+k,(i+1)*seg+k,(i+1)*seg+(k+1)%seg) for i in range(len(pts)-1) for k in range(seg)]); return kit._obj(n,me,m)
TAU=2*math.pi
def door(x,y,face,w,h,paint,turn=0,proud=0.):
    """a boarded door: frame, upright boards, ledges with a brace, strap hinges, pull and padlock. face: how far the wall runs back, turn: degrees around the upright axis"""
    R_=random.Random(int(abs(x*31+y*17)*10)); X=M.Translation((x,y,0))@M.Rotation(math.radians(turn),4,'Z')@M.Translation((0,-proud,0))
    def p(n,x0,x1,y0,y1,z0,z1,m,bev=0,rot=(0,0,0)): return box(('Doorv_' if n=='post' else 'Door_')+n,(x1-x0,y1-y0,z1-z0),((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),m,bev=bev,seg=1,X=X,rot=rot)
    iron=P['dark']; a=w/2
    for s_ in(-1,1): p('post',*sorted((s_*(a-.015),s_*(a+.115))),-.045,.13,0,h+.115,P['deep'])
    p('frame',-a-.115,a+.115,-.055,.13,h-.015,h+.125,P['deep']); p('sill',-a,a,-.02,.16,0,.028,P['metal'])
    n=max(5,round((w-.03)/.175)); q=(w-.03)/n
    for i in range(n): u=-a+.015+i*q; d=R_.uniform(-.004,.004); p('board',u+.003,u+q-.003,.062+d,.10+d,.035,h-.02,paint)
    Z=(.26,h*.50,h-.32)
    for z in Z: p('ledge',-a+.05,a-.05,.026,.062,z-.075,z+.075,paint)
    for z0,z1 in((Z[0]+.075,Z[1]-.075),(Z[1]+.075,Z[2]-.075)):
        dx,dz=w-.36,z1-z0; L=math.hypot(dx,dz)-.05; box('Door_brace',(L,.034,.115),(0,.045,(z0+z1)/2),paint,bev=0,seg=1,X=X,rot=(0,-math.atan2(dz,dx),0))
    for z in(Z[0],Z[2]):
        p('strap',-a+.02,-a+.02+w*.58,.014,.028,z-.022,z+.022,iron,bev=0); pipe('Door_pin',[X@V((-a+.012,.004,z-.07)),X@V((-a+.012,.004,z+.07))],.016,iron,8)
        for k in range(3): p('bolt',-a+.14+k*w*.17,-a+.165+k*w*.17,.004,.016,z-.012,z+.012,P['metal'],bev=0)
    g=a-.16; p('plate',g-.035,g+.035,.050,.062,1.10,1.38,iron,bev=0); pipe('Door_pull',[X@V((g,.05,1.33)),X@V((g,-.005,1.31)),X@V((g,-.012,1.24)),X@V((g,-.005,1.17)),X@V((g,.05,1.15))],.010,iron,8)
    p('hasp',g-.02,a+.05,.040,.054,1.02,1.06,iron,bev=0); p('lock',g+.01,g+.07,.005,.040,.93,1.00,P['yel'],bev=0); pipe('Door_shackle',[X@V((g+.022,.022,.99)),X@V((g+.022,.022,1.03)),X@V((g+.040,.022,1.05)),X@V((g+.058,.022,1.03)),X@V((g+.058,.022,.99))],.006,P['metal'],6)
def slider(x0,x1,h,y,open0,open1):
    """a sliding warehouse door pushed open along the inside of the wall, hanging on wheels from a rail"""
    n=max(6,round((x1-x0)/.22)); q=(x1-x0)/n; st=P['metal']
    for i in range(n): b('Doorv_board',x0+i*q+.004,x0+(i+1)*q-.004,y+.040,y+.075,.05,h,P['wood'],bev=0)
    for a,c,lo,hi in((x0,x1,.04,.14),(x0,x1,h-.10,h),(x0,x1,h*.5-.05,h*.5+.05),(x0,x0+.09,.04,h),(x1-.09,x1,.04,h)): b('Door_steel',a,c,y+.070,y+.092,lo,hi,st,bev=0)
    for lo,hi,sg in((.14,h*.5-.05,1),(h*.5+.05,h-.10,-1)): dx=x1-x0-.18; dz=hi-lo; box('Door_steel',(math.hypot(dx,dz),.018,.075),((x0+x1)/2,y+.079,(lo+hi)/2),st,bev=0,rot=(0,-sg*math.atan2(dz,dx),0))
    b('Door_rail',min(x0,open0)-.1,max(x1,open1)+.1,y+.004,y+.085,h+.13,h+.20,st,bev=0)
    for u in(x0+.35,x1-.35): b('Door_hanger',u-.03,u+.03,y+.080,y+.095,h-.06,h+.20,st,bev=0); pipe('Door_wheel',[(u,y+.086,h+.17),(u,y+.112,h+.17)],.055,P['dark'],14)
    g=x0+.22 if abs(x0-open1)<abs(x1-open0) else x1-.22; pipe('Door_pull',[(g,y+.09,1.35),(g,y+.14,1.33),(g,y+.14,1.05),(g,y+.09,1.03)],.013,P['dark'],8)
def portal(x0,x1,h):
    """steel edges around an open doorway"""
    for a,c in((x0,x0+.05),(x1-.05,x1)): b('Door_guard',a,c,7.64,8.36,0,h,P['metal'],bev=0)
    b('Door_guard',x0,x1,7.64,8.36,h-.06,h,P['metal'],bev=0)
def shade(at,m):
    """an enamel shade, open below, with the bulb inside; at is the middle of the bulb"""
    x,y,z=at; lathe('Lamp_shade',(x,y,z),[(.001,.215),(.040,.215),(.045,.150),(.075,.125),(.200,.010),(.215,-.022),(.205,-.022),(.190,.006),(.068,.112),(.001,.118)],m,14)
    lathe('Lamp',at,[(.001,-.066),(.030,-.055),(.050,-.022),(.050,.012),(.028,.050),(.020,.118)],lampm,12)
def wall_lamp(at,wall,m):
    """a bent arm from a round plate on the wall carries the shade"""
    p=V(at); w=V(wall); out=(V((p.x,p.y,0))-V((w.x,w.y,0))); far=out.length; out.normalize(); top=p.z+.215
    pts=[w,w+out*far*.30+V((0,0,.02))]; mid=max(top+.16,w.z+.06)
    pts+=[w+out*far*.55+V((0,0,mid-w.z-.05)),w+out*far*.80+V((0,0,mid-w.z)),w+out*far*.95+V((0,0,mid-w.z-.04)),V((p.x,p.y,top-.01))]
    pipe('Lamp_arm',pts,.016,m); q=out.to_track_quat('Z','Y'); me=[(w+q@V((.075*math.cos(TAU*k/14),.075*math.sin(TAU*k/14),0))) for k in range(14)]
    pipe('Lamp_plate',[w,w+out*.03],.075,m,14); pipe('Lamp_boss',[w+out*.028,w+out*.05],.034,m,10); shade(at,m)
def pendant(at,m):
    r=s.ray_cast(bpy.context.evaluated_depsgraph_get(),V(at)+V((0,0,.4)),V((0,0,1)),distance=9); top=r[1].z if r[0] else at[2]+2.
    pipe('Lamp_cable',[V(at)+V((0,0,.21)),V((at[0],at[1],top+.02))],.011,P['dark'],6); pipe('Lamp_rose',[V((at[0],at[1],top-.05)),V((at[0],at[1],top+.02))],.055,m,12); shade(at,m)
# the floor runs on under every outer wall, with square edges
b('Floor_warehouse',-30.55,30.55,8,22.55,-.2,0,wet,bev=0); b('Floor_yard',-30.55,30.55,-6.5,8,-.2,0,yard,bev=0); b('Floor_pier',-30.55,30.55,-22.15,-6.5,-.2,0,plank,bev=0)
sea_o=b('Sea',-90,90,-120,-22,-1.6,-1.4,sea)
# outer walls
b('Wall_N',-30,30,22,22.5,0,6,brick); both('Wall_side',-30.5,-30,-8,22.5,0,5,brickY); both('Wall_side_low',-30.5,-30,-22,-8,0,1.1,wall); b('Rail_S',-30,30,-22.1,-21.9,0,.9,P['metal'])
# warehouse / yard divider with two connector doors and one central loft door
WIN_X=(-20.2,-15.4,-10.45,-5.95,3.55,8.05,13.0,17.8); WIN=[(x,x+2.4,3.3,4.4) for x in WIN_X]
for x0,x1 in((-22,-11),(-7.5,-1.6),(1.6,7.5),(11,22)): holed('Wall_wh',x0,x1,7.7,8.3,0,5,WIN,brick)
for x0,x1 in((-11,-7.5),(-1.6,1.6),(7.5,11)): holed('Lintel',x0,x1,7.7,8.3,2.8,5,WIN,brick)
for sx in(-1,1):
    x0,x1=sorted((sx*22,sx*30.5)); b('Lintel_end',x0,x1,7.7,8.3,3.0,5,brick); b('Lintel_beam',x0,x1,7.62,8.38,2.86,3.0,P['deep']); b('Corner_column',*sorted((sx*21.98,sx*22.5)),7.55,8.45,0,5,brick)
b('Cornice',-30.5,30.5,7.62,8.38,5.0,5.42,wall); b('Cornice_N',-30.5,30.5,21.95,22.6,5.4,6.0,brick)
for sx in(-1,1): prof('Gable',[(7.7,4.9),(22.5,4.9),(22.5,5.5),(15.25,7.55),(7.7,5.42)],.5,brickY,M.Translation((sx*30.25,0,0)),.01)
# yard / pier divider: customs sheds with gaps; hollow, so the rooms can be seen through the windows
SHEDS=((-20,-10),(-6,6),(10,20)); SHED_WIN=[(x0+2.6+k*3.3,x0+3.4+k*3.3,1.3,2.2) for x0,x1 in SHEDS for k in range(int((x1-x0)/3.3))]; SHED_DOOR=[(x0+.7+k*3.3,x0+2.2+k*3.3,-.045,2.3) for x0,x1 in SHEDS for k in range(int((x1-x0)/3.3))]
for x0,x1 in SHEDS:
    holed('Shed',x0,x1,-8.6,-8.36,0,3.4,SHED_WIN+SHED_DOOR,wall); b('Shed',x0,x1,-5.84,-5.6,0,3.4,wall,bev=0); b('Shed',x0,x0+.24,-8.36,-5.84,0,3.4,wall,bev=0); b('Shed',x1-.24,x1,-8.36,-5.84,0,3.4,wall,bev=0); b('Shed_roof',x0-.4,x1+.4,-9,-5.2,3.4,3.65,roof)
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
    if sx<0:   # the group in the east is gone since December 2026 (number 20 on the plan)
      for k in range(4): crate('Crate',sx*10.5+k%2*1.1-.6,sx*10.5+k%2*1.1+.4,-3.8*sx+(k//2)*1.1-.5,-3.8*sx+(k//2)*1.1+.5,1.0+.9*(k==0))
b('Scale_house',-2.2,2.2,-1.6,1.8,0,2.9,wall); b('Scale_roof',-2.7,2.7,-2.1,2.3,2.9,3.15,P['teal'])
tube('Crane_mast',(0,-13,0),(0,-13,9),.35,P['yel']); limb('Crane_arm',(0,-13,8.6),(7.5,-19,10.5),.24,.14,P['yel']); tube('Crane_cable',(7.5,-19,10.4),(7.5,-19,4.4),.03,P['dark']); b('Crane_load',6.6,8.4,-19.8,-18.2,3.2,4.4,sack,bev=.25); b('Crane_base',-1.5,1.5,-14.5,-11.5,0,1.4,P['metal'])
crates('Cargo_stack',-15,-13,6.0,7.7,2.7)
crates('Aisle_stack',-20.2,-18.8,8.35,10.6,2.7); crates('Shed_stack',-14,-12.4,-5.7,-3.7,2.7); both('Net_stack',-10.4,-8.6,-13.9,-10.9,0,2.7,P['deep']); b('Winch_house',-1.4,1.4,-21.9,-18.5,0,2.7,wall); b('Winch_roof',-1.7,1.7,-21.95,-18.2,2.7,2.85,roof)
b('Net_rack',-.4,.4,-11.5,-8.6,0,3.0,P['deep'])
# pier cover
for x,y in((-13,-18.5),(13,-14.5),(-6.5,-13.2),(6.5,-18.4)): b('Barrelstack',x-1.3,x+1.3,y-.8,y+.8,0,1.35,P['rust'],bev=.1)
# site B: two rows of low crates, north and west of the place where the C4 is set (numbers 45 and 46 on the plan)
for x0 in(-8.25,-6.97): crate('Site_crate',x0,x0+1.2,-16.7,-15.7,1.2)
for y0 in(-19.6,-18.55): crate('Site_crate',-10.1,-9.1,y0,y0+.97,1.2)
for x in range(-28,29,8): tube('Bollard',(x,-21.4,0),(x,-21.4,.7),.22,P['yel'])
# lamps on bent arms: where the bulb is, and where the arm leaves the wall
FIXED=[((-9.25,7.06,4.46),(-9.25,7.7,4.72)),((9.25,7.06,4.46),(9.25,7.7,4.72)),((0,7.02,3.42),(0,7.7,3.66)),((-15,-4.86,2.86),(-15,-5.6,3.06)),((15,-4.86,2.86),(15,-5.6,3.06)),((-9.42,-7.1,2.82),(-10,-7.1,3.04)),((9.42,-7.1,2.82),(10,-7.1,3.04)),((-19.42,-16,2.92),(-20,-16,2.45)),((19.42,-16,2.92),(20,-16,2.45))]
LAMPS=[a for a,_ in FIXED]; enamel=P['metal']
for a,w in FIXED: wall_lamp(a,w,enamel)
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
    for h in(.03,.30,.58,.85): lathe('Barrel_ring',(x,y,z+h),[(.302,-.012),(.302,.012),(.286,.013)],m,22)
for x,y in((-13,-18.5),(13,-14.5),(-6.5,-13.2),(6.5,-18.4)):
    for i in range(4): barrel(x-.92+i*.61,y-1.12,0,P['teal'] if i%3==1 else None)
for x in(-21.4,-16.6,-11.5,-7.5,-2.1,1.6,7.0,11.0,16.2,21.0): b('Pilaster',x,x+.45,7.55,7.72,0,5.0,brick)
for x in WIN_X: b('Win_sill',x-.1,x+2.5,7.5,7.72,3.18,3.3,wall); b('Win_sill',x-.06,x+2.46,8.28,8.42,3.22,3.3,wall); b('Win_head',x-.12,x+2.52,7.60,7.72,4.4,4.62,wall); window(x,x+2.4,3.3,4.4,7.92,4,2,P['metal'])
for x0,x1 in((-20,-10),(-6,6),(10,20)):
    for k in range(int((x1-x0)/3.3)):
        x=x0+.7+k*3.3; door(x+.75,-8.6,0,1.5,2.3,P['teal_paint']); b('Shed_sill',x+1.84,x+2.76,-8.66,-8.40,1.24,1.30,P['wood'],bev=0); window(x+1.9,x+2.7,1.3,2.2,-8.47,2,2,P['metal'],edge=.045)
    b('Shed_awning',x0+.2,x1-.2,-9.9,-8.6,2.65,2.72,tarp,bev=.02,rot=(.28,0,0)); tube('Pipe',(x0+.25,-8.72,0),(x0+.25,-8.72,3.4),.05,P['metal'])
for sx in(-1,1): door(sx*2.2,.1,0,1.1,2.1,P['teal_paint'],turn=90*sx,proud=.105)   # the scale house
door(0,-18.5,0,1.1,2.1,P['teal_paint'],turn=180,proud=.105)                            # the winch house
for x0,x1 in((-11,-7.5),(-1.6,1.6),(7.5,11)): portal(x0,x1,2.8)
slider(-7.35,-3.95,2.62,8.3,-11,-7.5); slider(3.95,7.35,2.62,8.3,7.5,11); slider(-3.3,-1.68,2.62,8.3,-1.6,0); slider(1.68,3.3,2.62,8.3,0,1.6)
sacks(-18.6,-9.9,0,5,1,3); sacks(11.0,-9.9,0,4,1,3); sacks(-4.6,-9.9,0,4,1,2); sacks(2.1,-9.9,0,4,1,3)
# inside the sheds: a long shelf with sacks, a counter, crates
for x0,x1 in SHEDS:
    for h in(.75,1.45,2.15): b('Shed_in_shelf',x0+.5,x1-.5,-6.35,-5.86,h,h+.05,P['deep'],bev=0)
    for k in range(int((x1-x0-1)/1.5)+1): b('Shed_in_post',x0+.5+k*1.5,x0+.56+k*1.5,-6.37,-6.31,0,2.5,P['deep'],bev=0)
    for h in(.80,1.50,2.20):
        x=x0+.7
        while x<x1-1.3:
            w=random.uniform(.35,.75)
            if random.random()<.72: b('Shed_in_box',x,x+w,-6.32,-5.92,h,h+random.uniform(.22,.46),random.choice((sack,P['wood'],boards,P['yel'],P['teal'])),bev=0)
            x+=w+random.uniform(.06,.4)
    b('Shed_in_table',x0+1.2,x0+3.4,-7.75,-7.05,.78,.84,P['wood'],bev=0); [b('Shed_in_leg',a,a+.07,c,c+.07,0,.78,P['wood'],bev=0) for a in(x0+1.25,x0+3.28) for c in(-7.72,-7.15)]
    b('Shed_in_crate',x1-1.7,x1-.8,-7.7,-6.9,0,.9,boards,bev=0); b('Shed_in_box',x0+1.5,x0+2.0,-7.6,-7.2,.84,1.06,sack,bev=.06)
# piles, tyres and boats are in quay.py
for i in range(6): barrel(-1.74,-21.55+i*.595,0,P['teal'] if i in(1,4) else None)
bpy.ops.wm.save_as_mainfile(filepath=OUT+'map_spice_depot.blend')
if '-m' in sys.argv: sys.exit()   # only the file for the minimap, no pictures
# plan view
world((.75,.8,.82),.9); L=light((-30,-30,60),(0,0,0),26000,14,(1,.95,.88)); cam((0,0,80),(0,0,0),50,64)
render(A+'r_map_plan.png',*((640,480) if Q else (1600,1200)),False,12 if Q else 32)
# dusk view
bpy.data.objects.remove(L); w=s.world; nt=w.node_tree; bg=nt.nodes['Background']; bg.inputs[1].default_value=.55
tc=nt.nodes.new('ShaderNodeTexCoord'); sp=nt.nodes.new('ShaderNodeSeparateXYZ'); cr=nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(tc.outputs['Generated'],sp.inputs[0]); nt.links.new(sp.outputs[2],cr.inputs[0]); nt.links.new(cr.outputs[0],bg.inputs[0])
e=cr.color_ramp.elements; e[0].position=0; e[0].color=(1.0,.36,.09,1); e[1].position=.55; e[1].color=(.02,.07,.11,1); m=e.new(.14); m.color=(.55,.24,.16,1); m=e.new(.28); m.color=(.10,.20,.25,1)
for l in LAMPS:
    d=bpy.data.lights.new('pl','POINT'); d.energy=330; d.color=(1,.66,.28); d.shadow_soft_size=.05; o=bpy.data.objects.new('pl',d); s.collection.objects.link(o); o.location=V(l)-V((0,0,.12))
for y0,y1,r in((8,15.3,.30),(15.1,22.5,-.30)): box('Roof_wh',(61,7.9,.25),(0,(y0+y1)/2,6.4),roof,rot=(r,0,0),bev=.02)
b('Clerestory',-28,28,14.9,15.4,6.2,7.6,lampm if False else brick)
INDOOR=[(-15.8,15.15,4.15),(15.8,15.15,4.15),(-7.6,12.4,4.15),(7.6,12.4,4.15),(0,17.4,5.45)]; SHED_LAMPS=[(-15,-7.1,2.75),(-2.6,-7.1,2.75),(2.6,-7.1,2.75),(15,-7.1,2.75)]
bpy.context.view_layer.update()
for l in INDOOR+SHED_LAMPS: pendant(l,enamel)
def glow(l,power): d=bpy.data.lights.new('pl','POINT'); d.energy=power; d.color=(1,.66,.28); d.shadow_soft_size=.05; o=bpy.data.objects.new('pl',d); s.collection.objects.link(o); o.location=V(l)-V((0,0,.12))
for l in INDOOR: glow(l,360)
for l in SHED_LAMPS: glow(l,70)
light((60,-46,16),(0,-5,1),30000,12,(1,.50,.22)); light((-40,-50,40),(0,-5,0),14000,24,(.45,.70,.85))
w.node_tree.nodes['Background'].inputs[1].default_value=.75
cam((-17.2,-20.3,1.85),(3,-10.6,2.5),24)
render(A+'r_map_dusk.png',*((800,450) if Q else (1920,1080)),False,20 if Q else 64)
