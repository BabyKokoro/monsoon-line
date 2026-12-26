import os,pathlib
HERE=pathlib.Path(__file__).parent; OUT=str(HERE)+'/'; ART=str(HERE.parents[1]/'design'/'art')+'/'
import bpy, math
from mathutils import Vector as V, Matrix as M
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'
    s.cycles.samples=40; s.cycles.use_denoising=True; s.cycles.max_bounces=4
    s.view_settings.view_transform='AgX'; s.view_settings.look='AgX - Medium High Contrast'
    _m.clear(); return s
_m={}
def mat(n,c,r=.6,m=0,e=0):
    if n in _m: return _m[n]
    x=bpy.data.materials.new(n); x.use_nodes=True; b=x.node_tree.nodes['Principled BSDF']
    c=tuple(((int(c[i:i+2],16)/255)**2.2) for i in(1,3,5))+(1,)
    b.inputs['Base Color'].default_value=c; b.inputs['Roughness'].default_value=r; b.inputs['Metallic'].default_value=m
    if e: b.inputs['Emission Color'].default_value=c; b.inputs['Emission Strength'].default_value=e
    x.diffuse_color=c; _m[n]=x; return x
def pal():
    return dict(skin=mat('skin','#A8714C',.55),rust=mat('rust','#8E3B22',.75),char=mat('char','#2A2B2C',.7),
     sand=mat('sand','#A08A66',.85),dark=mat('dark','#171C1F',.6),metal=mat('metal','#4A5256',.35,.8),
     teal=mat('teal','#1E6B69',.6),deep=mat('deep','#15363D',.7),cream=mat('cream','#D9D2BE',.55),
     yel=mat('yel','#E79C16',.5),visor=mat('visor','#0B2A30',.12,.3),glow=mat('glow','#2FE0CB',.4,0,3),
     red=mat('redglow','#FF7A1A',.4,0,4),glove=mat('glove','#22282B',.8),wood=mat('wood','#6B4226',.6),cloth=mat('cloth','#C9A24A',.9))
def _obj(n,me,ma,col=None):
    o=bpy.data.objects.new(n,me); (col or bpy.context.scene.collection).objects.link(o); me.materials.append(ma)
    for p in me.polygons: p.use_smooth=True
    return o
def box(n,size,loc,ma,rot=(0,0,0),bev=.012,top=(1,1),seg=3,X=None):
    """box with rounded edges; top=(x,y) scale of upper face"""
    x,y,z=[a/2 for a in size]; vs=[]
    for k,(sx,sy) in((-1,(1,1)),(1,top)):
        for a,b in((-1,-1),(1,-1),(1,1),(-1,1)): vs.append((a*x*sx,b*y*sy,k*z))
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
    o=_obj(n,me,ma); mt=M.Translation(loc)@M.Rotation(rot[2],4,'Z')@M.Rotation(rot[1],4,'Y')@M.Rotation(rot[0],4,'X')
    o.matrix_world=(X@mt) if X else mt
    if bev:
        b=o.modifiers.new('b','BEVEL'); b.width=min(bev,min(size)*.45); b.segments=seg; b.limit_method='ANGLE'
        w=o.modifiers.new('w','WEIGHTED_NORMAL')
    return o
def limb(n,a,b,ra,rb,ma,flat=1,X=None,seg=20):
    """tapered capsule from a to b"""
    a,b=V(a),V(b)
    if X: a,b=X@a,X@b
    d=b-a; L=d.length; q=d.to_track_quat('Z','Y').to_matrix().to_4x4(); vs=[];fs=[];rings=[]
    for i in range(5): t=math.pi/2*(1-i/4); rings.append((-ra*math.sin(t),ra*math.cos(t)))
    rings+= [(L*.5,(ra+rb)/2*1.03)]
    for i in range(5): t=math.pi/2*i/4; rings.append((L+rb*math.sin(t),rb*math.cos(t)))
    for z,r in rings:
        for k in range(seg): u=2*math.pi*k/seg; vs.append((max(r,1e-4)*math.cos(u),max(r,1e-4)*flat*math.sin(u),z))
    for i in range(len(rings)-1):
        for k in range(seg): k2=(k+1)%seg; fs.append((i*seg+k,i*seg+k2,(i+1)*seg+k2,(i+1)*seg+k))
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],fs); o=_obj(n,me,ma); o.matrix_world=M.Translation(a)@q; return o
def tube(n,a,b,r,ma,X=None,r2=None):
    a,b=V(a),V(b)
    if X:a,b=X@a,X@b
    d=b-a; vs=[];fs=[];s=24 if r<.012 else 44; r2=r2 or r
    for z,rr in((0,r),(d.length,r2)):
        for k in range(s):u=2*math.pi*k/s; vs.append((rr*math.cos(u),rr*math.sin(u),z))
    for k in range(s): fs.append((k,(k+1)%s,s+(k+1)%s,s+k))
    fs+= [tuple(range(s-1,-1,-1)),tuple(range(s,2*s))]
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],fs); o=_obj(n,me,ma); o.matrix_world=M.Translation(a)@d.to_track_quat('Z','Y').to_matrix().to_4x4()
    b=o.modifiers.new('b','BEVEL'); b.width=min(r*.2,.004); b.segments=2; b.limit_method='ANGLE'; o.modifiers.new('w','WEIGHTED_NORMAL'); return o
def ball(n,c,s,ma,X=None,sub=0):
    vs=[];fs=[];A,B=28,16
    for i in range(B+1):
        t=math.pi*i/B
        for k in range(A):u=2*math.pi*k/A; vs.append((s[0]*max(math.sin(t),1e-4)*math.cos(u),s[1]*max(math.sin(t),1e-4)*math.sin(u),-s[2]*math.cos(t)))
    for i in range(B):
        for k in range(A): fs.append((i*A+k,i*A+(k+1)%A,(i+1)*A+(k+1)%A,(i+1)*A+k))
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],fs); o=_obj(n,me,ma); o.matrix_world=(X or M())@M.Translation(c); return o
def light(loc,to,e,size,c=(1,1,1)):
    l=bpy.data.lights.new('L','AREA'); l.energy=e; l.size=size; l.color=c; o=bpy.data.objects.new('L',l); bpy.context.scene.collection.objects.link(o)
    o.location=loc; o.rotation_euler=(V(to)-V(loc)).to_track_quat('-Z','Y').to_euler(); return o
def world(c,s):
    w=bpy.data.worlds.new('w'); bpy.context.scene.world=w; w.use_nodes=True; b=w.node_tree.nodes['Background']; b.inputs[0].default_value=(*c,1); b.inputs[1].default_value=s
def cam(loc,to,lens=50,ortho=None):
    c=bpy.data.cameras.new('c'); o=bpy.data.objects.new('c',c); bpy.context.scene.collection.objects.link(o); bpy.context.scene.camera=o
    c.lens=lens; c.clip_end=500
    if ortho: c.type='ORTHO'; c.ortho_scale=ortho
    o.location=loc; o.rotation_euler=(V(to)-V(loc)).to_track_quat('-Z','Y').to_euler(); return o
def render(path,w,h,alpha=True,samples=40):
    s=bpy.context.scene; s.render.resolution_x=w; s.render.resolution_y=h; s.render.film_transparent=alpha; s.cycles.samples=samples
    s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA' if alpha else 'RGB'; s.render.filepath=path; bpy.ops.render.render(write_still=True)

# ---------- items. local frame: forward = -Y, up = Z, origin at the grip ----------
def ironhorn(X,P):
    t='Weapon_Ironhorn_'
    box(t+'receiver',(.046,.27,.075),(0,-.05,.055),P['metal'],X=X); box(t+'top',(.036,.30,.022),(0,-.08,.103),P['dark'],X=X)
    box(t+'grip',(.034,.045,.11),(0,.012,-.03),P['dark'],rot=(math.radians(18),0,0),X=X)
    box(t+'guard',(.052,.21,.062),(0,-.29,.058),P['rust'],bev=.016,X=X)
    for i in range(3): box(t+'vent%d'%i,(.055,.03,.012),(0,-.23-.055*i,.066),P['dark'],bev=.004,X=X)
    tube(t+'barrel',(0,-.39,.062),(0,-.56,.062),.0105,P['metal'],X=X); tube(t+'muzzle',(0,-.55,.062),(0,-.62,.062),.017,P['dark'],X=X)
    for i in range(4): box(t+'mag%d'%i,(.030,.062-.002*i,.045),(0,-.105-.006*i*i*.9,-.005-.037*i),P['yel'] if i==3 else P['dark'],rot=(math.radians(-5*i),0,0),bev=.006,X=X)
    box(t+'stockbar',(.026,.15,.03),(0,.15,.066),P['metal'],X=X); box(t+'stock',(.042,.07,.125),(0,.25,.03),P['rust'],bev=.014,X=X)
    box(t+'sight',(.034,.075,.04),(0,-.07,.135),P['dark'],X=X); box(t+'lens',(.022,.004,.024),(0,-.109,.138),P['glow'],bev=.002,X=X)
    box(t+'trig',(.012,.055,.006),(0,-.045,-.012),P['metal'],bev=.002,X=X)
def swiftlet(X,P):
    t='Weapon_Swiftlet_'
    box(t+'receiver',(.05,.30,.08),(0,-.09,.05),P['teal'],bev=.02,X=X); box(t+'rail',(.028,.24,.014),(0,-.09,.096),P['dark'],X=X)
    box(t+'grip',(.034,.045,.10),(0,.012,-.035),P['dark'],rot=(math.radians(14),0,0),X=X)
    box(t+'mag',(.026,.042,.19),(0,-.165,-.075),P['dark'],rot=(math.radians(-8),0,0),X=X)
    tube(t+'barrel',(0,-.23,.055),(0,-.31,.055),.02,P['dark'],X=X)
    for s in(-1,1): tube(t+'wire%d'%s,(s*.016,.05,.065),(s*.016,.23,.05),.005,P['metal'],X=X)
    box(t+'butt',(.045,.014,.095),(0,.235,.025),P['metal'],X=X); box(t+'band',(.054,.02,.084),(0,-.015,.05),P['cream'],bev=.02,X=X)
    box(t+'sight',(.02,.02,.03),(0,-.19,.112),P['metal'],bev=.004,X=X); box(t+'sight2',(.026,.02,.026),(0,.0,.112),P['metal'],bev=.004,X=X)
def heron(X,P):
    t='Weapon_Heron_'
    box(t+'body',(.045,.36,.055),(0,-.10,.045),P['deep'],bev=.016,X=X); box(t+'fore',(.04,.26,.036),(0,-.39,.045),P['wood'],bev=.014,X=X)
    box(t+'grip',(.034,.045,.11),(0,.012,-.03),P['wood'],rot=(math.radians(22),0,0),X=X)
    tube(t+'barrel',(0,-.40,.062),(0,-.86,.062),.0095,P['metal'],X=X); box(t+'brake',(.028,.07,.028),(0,-.88,.062),P['dark'],X=X)
    tube(t+'scope',(0,.02,.125),(0,-.24,.125),.018,P['dark'],X=X); tube(t+'bell',(0,-.22,.125),(0,-.30,.125),.02,P['dark'],X=X,r2=.03); tube(t+'glass',(0,-.299,.125),(0,-.303,.125),.026,P['glow'],X=X)
    for y in(-.03,-.17): box(t+'ring',(.03,.02,.05),(0,y,.093),P['metal'],bev=.004,X=X)
    box(t+'mag',(.03,.07,.06),(0,-.13,-.0),P['dark'],X=X); box(t+'stock',(.04,.27,.05),(0,.20,.035),P['wood'],bev=.014,X=X); box(t+'butt',(.044,.05,.13),(0,.33,.01),P['deep'],bev=.014,X=X); box(t+'cheek',(.034,.12,.03),(0,.2,.078),P['wood'],X=X)
    tube(t+'bolt',(-.02,.0,.055),(-.075,.02,.035),.006,P['metal'],X=X); ball(t+'knob',(-.08,.022,.033),(.012,)*3,P['metal'],X=X)
def tern(X,P):
    t='Weapon_Tern_'
    box(t+'slide',(.03,.19,.035),(0,-.055,.055),P['metal'],X=X); box(t+'frame',(.027,.16,.022),(0,-.05,.03),P['dark'],X=X); box(t+'grip',(.03,.045,.105),(0,.012,-.03),P['rust'],rot=(math.radians(14),0,0),X=X)
    box(t+'guard',(.01,.055,.006),(0,-.045,-.012),P['dark'],bev=.002,X=X); tube(t+'bar',(0,-.14,.055),(0,-.158,.055),.009,P['dark'],X=X)
def knife(X,P):
    t='Knife_Kelp_'
    box(t+'handle',(.024,.115,.032),(0,.0,0),P['dark'],bev=.01,X=X); box(t+'guard',(.03,.012,.055),(0,-.062,0),P['yel'],bev=.004,X=X)
    pr=[(-.066,-.016),(-.066,.016),(-.17,.018),(-.235,-.004),(-.20,-.017),(-.12,-.021)]  # curved working blade
    vs=[(s*.0028,y,z) for s in(-1,1) for y,z in pr]; n=len(pr)
    me=bpy.data.meshes.new(t+'blade'); me.from_pydata(vs,[],[tuple(range(n)),tuple(range(2*n-1,n-1,-1))]+[(k,k+n,(k+1)%n+n,(k+1)%n) for k in range(n)])
    o=_obj(t+'blade',me,P['metal']); o.matrix_world=X.copy()
    for q in me.polygons: q.use_smooth=False
def grenade(X,P):
    t='Grenade_Squall_'
    limb(t+'body',(0,0,-.018),(0,0,.022),.034,.032,P['deep'],X=X); tube(t+'band',(0,0,-.006),(0,0,.010),.0355,P['yel'],X=X); tube(t+'neck',(0,0,.05),(0,0,.072),.014,P['metal'],X=X); box(t+'lever',(.014,.008,.075),(.028,0,.045),P['metal'],rot=(0,math.radians(-22),0),bev=.003,X=X)
def charge(X,P):
    t='Charge_C4_'
    box(t+'case',(.26,.17,.075),(0,0,0),P['dark'],bev=.018,X=X); box(t+'lid',(.20,.12,.02),(0,0,.042),P['sand'],bev=.008,X=X)
    box(t+'screen',(.085,.032,.008),(-.04,.022,.054),P['red'],bev=.003,X=X)
    for i in range(3):
        for j in range(3): box(t+'key',(.015,.015,.01),(.035+i*.022,-.026+j*.022,.054),P['cream'],bev=.003,X=X)
    for x in(-.115,.115): box(t+'strap',(.018,.178,.083),(x,0,0),P['yel'],bev=.014,X=X)
ITEMS=dict(ironhorn=ironhorn,swiftlet=swiftlet,heron=heron,tern=tern,knife=knife,grenade=grenade,charge=charge)

# ---------- hand: wrist at origin of frame H; +Z = towards fingers, +Y = palm side, thumb on side*X ----------
def hand(H,side,P,curl=.9,sleeve=True,n='Hand'):
    n+='_L' if side>0 else '_R'
    box(n+'_palm',(.082,.034,.092),(0,0,.052),P['glove'],bev=.015,X=H); box(n+'_plate',(.06,.012,.05),(0,-.019,.055),P['metal'],bev=.005,X=H)
    for i in range(4):
        x=(-.030+.020*i); L=[.036,.041,.038,.030][i if side<0 else 3-i]; p=V((x,0,.096)); a=0
        for j,l in enumerate((L,L*.75,L*.6)):
            a+=curl*(.75,1.0,.8)[j]; q=p+V((0,math.sin(a)*l,math.cos(a)*l)); limb(f'{n}_finger{i}{j}',p,q,.0112-.001*j,.0105-.001*j,P['glove'] if j<2 else P['skin'],X=H,seg=12); p=q
    p=V((side*.038,.006,.03)); 
    for j,(dx,dy,dz) in enumerate(((side*.024,.018,.026),(-side*.002,.022*min(1,curl+.2),.028))): q=p+V((dx,dy,dz)); limb(f'{n}_thumb{j}',p,q,.0135-.002*j,.0115-.002*j,P['glove'],X=H,seg=12); p=q
    if sleeve: tube(n+'_cuff',(0,0,-.03),(0,0,.012),.036,P['yel'],X=H)
def frame(o,z,y):
    z=V(z).normalized(); y=V(y); y=(y-z*y.dot(z)).normalized(); x=y.cross(z); return M.Translation(o)@M((x,y,z)).transposed().to_4x4()
def elbow(s,w,l1,l2,pole):
    d=w-s; L=min(d.length,(l1+l2)*.999); d=d.normalized(); a=(l1*l1-l2*l2+L*L)/(2*L); h=math.sqrt(max(l1*l1-a*a,0)); p=V(pole); p=(p-d*p.dot(d)).normalized(); return s+d*a+p*h

# ---------- characters: one shared body, one outfit kit per team ----------
def body(team,P,off=lambda part:V((0,0,0)),arms=None):
    """arms: dict R/L -> (wrist, finger dir, palm dir, curl, pole). off: offset per part for the exploded sheet"""
    E=team=='ember'; T=lambda k:M.Translation(off(k))
    main,sub,acc=(P['rust'],P['char'],P['cloth']) if E else (P['teal'],P['deep'],P['cream'])
    # HEAD
    X=T('head'); ball('Head_skull',(0,0,1.665),(.082,.098,.118),P['skin'],X=X); box('Head_jaw',(.105,.10,.07),(0,-.022,1.592),P['skin'],bev=.03,top=(1.15,1.1),X=X); tube('Head_neck',(0,.012,1.47),(0,.008,1.60),.055,P['skin'],X=X)
    box('Head_nose',(.024,.03,.04),(0,-.102,1.655),P['skin'],bev=.01,X=X)
    for s in(-1,1):
        ball('Head_eye',(s*.034,-.083,1.682),(.014,.012,.009),P['cream'],X=X); ball('Head_pupil',(s*.034,-.0935,1.682),(.006,.004,.007),P['dark'],X=X); box('Head_brow',(.038,.012,.009),(s*.035,-.094,1.703),P['char'],rot=(0,s*math.radians(-10),0),bev=.003,X=X); ball('Head_ear',(s*.083,.008,1.66),(.012,.022,.032),P['skin'],X=X)
    if E: # rain hood pulled over a neck wrap
        ball('Head_hood',(0,.030,1.692),(.108,.106,.122),main,X=X); limb('Head_brim',(-.078,-.052,1.752),(.078,-.052,1.752),.022,.022,main,X=X)
        for s in(-1,1): limb('Head_hoodside',(s*.088,-.042,1.735),(s*.082,-.022,1.56),.022,.028,main,X=X)
        box('Head_wrap',(.150,.150,.078),(0,-.032,1.598),acc,bev=.035,top=(1.08,1.02),X=X); limb('Head_scarf',(-.085,-.03,1.515),(.085,-.03,1.515),.05,.05,acc,X=X)
        limb('Head_tail',(.06,-.09,1.50),(.10,-.135,1.36),.028,.016,acc,flat=.5,X=X)
    else: # storm helmet with wide brim and half visor
        ball('Head_helmet',(0,.012,1.715),(.112,.128,.108),main,X=X); tube('Head_rim',(0,.012,1.705),(0,.010,1.722),.133,P['cream'],X=X,r2=.122)
        box('Head_visor',(.168,.035,.052),(0,-.100,1.680),P['visor'],bev=.016,X=X); box('Head_crest',(.026,.20,.022),(0,.01,1.822),P['yel'],bev=.01,X=X)
        for s in(-1,1): box('Head_comms',(.03,.055,.07),(s*.100,.01,1.655),P['dark'],bev=.012,X=X); limb('Head_strap',(s*.085,-.02,1.65),(s*.03,-.07,1.565),.008,.008,P['dark'],X=X)
        limb('Head_mic',(-.10,-.01,1.635),(-.04,-.112,1.60),.006,.008,P['dark'],X=X)
    if not E: tube('Head_collar',(0,.008,1.455),(0,.006,1.535),.082,sub,X=X,r2=.074)
    # TORSO
    X=T('torso'); box('Torso_chest',(.335,.215,.30),(0,0,1.315),main,bev=.07,top=(1.12,.92),X=X); box('Torso_waist',(.285,.19,.20),(0,0,1.095),sub,bev=.06,top=(1.08,1.05),X=X); 
    for s in(-1,1): ball('Torso_shoulder',(s*.19,0,1.42),(.078,.082,.078),main,X=X)
    # VEST / GEAR
    X=T('vest')
    if E:
        box('Vest_rig',(.30,.06,.125),(0,-.115,1.225),P['sand'],bev=.018,X=X)
        for i in(-1,0,1): box('Vest_pouch',(.082,.05,.115),(i*.094,-.150,1.215),P['sand'],bev=.012,top=(1.05,.8),X=X); box('Vest_flap',(.086,.056,.032),(i*.094,-.151,1.27),P['char'],bev=.01,X=X)
        limb('Vest_strapA',(-.13,-.105,1.44),(.05,-.125,1.26),.014,.014,P['char'],X=X); limb('Vest_strapB',(.13,-.105,1.44),(-.05,-.125,1.26),.014,.014,P['char'],X=X)
        limb('Vest_rope',(-.17,.11,1.40),(.17,.11,1.12),.022,.022,acc,X=X)
    else:
        box('Vest_plate',(.29,.07,.30),(0,-.115,1.29),P['cream'],bev=.028,top=(.86,.85),X=X); box('Vest_stripe',(.05,.074,.302),(.072,-.117,1.29),P['yel'],bev=.02,top=(.8,.86),X=X)
        for i in(-1,1): box('Vest_pouch',(.092,.052,.10),(i*.085,-.150,1.16),sub,bev=.014,X=X)
        box('Vest_radio',(.045,.035,.085),(-.10,-.152,1.35),P['dark'],bev=.01,X=X); box('Vest_back',(.27,.09,.32),(0,.13,1.28),sub,bev=.03,X=X)
        for s in(-1,1): box('Vest_pauldron',(.13,.17,.085),(s*.215,0,1.462),P['cream'],rot=(0,s*math.radians(24),0),bev=.035,X=X)
    # BELT + UTILITY
    X=T('belt'); tube('Belt_band',(0,0,.985),(0,0,1.03),.158,P['dark'],X=X); box('Belt_buckle',(.06,.03,.045),(0,-.155,1.008),acc if E else P['yel'],bev=.008,X=X); box('Belt_pouch',(.05,.09,.11),(.165,.02,.965),P['sand'] if E else sub,bev=.014,X=X)
    grenade(X@M.Translation((.115,-.145,.96))@M.Scale(.85,4),P); box('Belt_holster',(.04,.085,.15),(-.178,-.01,.90),P['dark'],bev=.014,X=X); box('Belt_pistolgrip',(.03,.045,.06),(-.18,.018,.995),P['rust'],bev=.01,X=X)
    # LEGS + BOOTS
    X=T('legs'); box('Legs_hips',(.30,.20,.15),(0,0,.945),sub,bev=.06,X=X)
    for s in(-1,1):
        k=V((s*.118,-.028 if s<0 else -.05,.52)); a=V((s*.135,.03 if s<0 else -.03,.13)); limb('Legs_thigh',(s*.085,0,.90),k,.092,.070,sub,X=X); limb('Legs_shin',k,a,.068,.052,sub,X=X)
        box('Legs_knee',(.10,.05,.12),k+V((0,-.055,0)),P['sand'] if E else P['cream'],bev=.022,X=X)
        if E: box('Legs_pocket',(.045,.12,.14),k+V((s*.075,.03,.19)),P['char'],bev=.014,X=X)
        else: box('Legs_plate',(.085,.035,.21),(k+a)/2+V((0,-.058,.0)),main,bev=.016,X=X)
        B=T('boots'); box('Boots_shaft',(.105,.125,.17),a+V((0,0,-.0)),P['dark'],bev=.03,X=B); box('Boots_foot',(.105,.27,.085),a+V((0,-.062,-.083)),P['dark'],bev=.034,X=B); box('Boots_sole',(.112,.28,.028),a+V((0,-.062,-.116)),acc if E else P['yel'],bev=.01,X=B)
    # ARMS + HANDS
    for side,key in((-1,'R'),(1,'L')):
        w,fd,pd,cu,pole=arms[key]; S=V((side*.205,0,1.415)); w=V(w); X=T('arm'+key); L1,L2=.285,.255
        d=w-S
        if d.length>L1+L2: w=S+d.normalized()*(L1+L2)*.995
        e=elbow(S,w,L1,L2,pole); limb('Arm_%s_upper'%key,S,e,.066,.050,main,X=X); limb('Arm_%s_fore'%key,e,w,.052,.037,main if E else sub,X=X)
        if not E: m=(e+w)/2; q=frame(m,w-e,V(pole)); box('Arm_%s_guard'%key,(.075,.03,.15),(0,.040,0),P['cream'],bev=.014,X=X@q)
        else: limb('Arm_%s_band'%key,S+(e-S)*.55,S+(e-S)*.68,.066,.064,acc,X=X)
        hand(T('hand'+key)@frame(w,fd,pd),side,P,cu)
def aim(o,d,roll=0): # weapon frame: -Y -> d
    d=V(d).normalized(); y=-d; z=V((0,0,1)); z=(z-y*z.dot(y)).normalized(); x=y.cross(z); return M.Translation(o)@M((x,y,z)).transposed().to_4x4()@M.Rotation(math.radians(roll),4,'Y')
FORE=dict(ironhorn=.30,swiftlet=.20,heron=.34)
def carry(w,team,P,o=(-.10,-.285,1.19),d=(.74,-.55,-.10)):
    X=aim(o,d); ITEMS[w](X,P); D=V(d).normalized(); up=X.to_3x3()@V((0,0,1)); rt=X.to_3x3()@V((1,0,0))
    # right hand: palm wraps the grip, fingers point across and forward; left hand supports from below
    g=X@V((0,.02,-.03)); wr=g-D*.085-rt*.035-up*.0; f=X@V((0,-FORE[w],.02)); wl=f-up*.055-D*.045-rt*.02
    return dict(R=(wr,D+rt*.12-up*.18,rt,1.15,(-.75,.15,-.75)),L=(wl,D*.75-rt*.25+up*.25,up,.85,(.75,.1,-.8)))
