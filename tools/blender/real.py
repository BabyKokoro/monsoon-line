"""Realistic look-dev kit for Monsoon Line. Original designs; human base mesh: MakeHuman (CC0)."""
import sys,pathlib; sys.path.insert(0,str(pathlib.Path(__file__).parent))
import json,gzip,random
from kit import *
import kit
D=os.environ.get('MPFB2','/tmp/mpfb2')+'/src/mpfb/data/'  # CC0 data from github.com/makehumancommunity/mpfb2
def rgb(c): return tuple(((int(c[i:i+2],16)/255)**2.2) for i in(1,3,5))+(1,)
class N:
    def __init__(s,n):
        s.m=bpy.data.materials.new(n); s.m.use_nodes=True; s.t=s.m.node_tree; s.b=s.t.nodes['Principled BSDF']
        s.co=s.t.nodes.new('ShaderNodeTexCoord').outputs['Object']
    def n(s,k,**a):
        x=s.t.nodes.new('ShaderNode'+k)
        for p,v in a.items(): setattr(x,p,v)
        return x
    def l(s,a,b): s.t.links.new(a,b); return b
    def noise(s,sc,det=4,ro=.5,vec=None,dist=0,stretch=None):
        x=s.n('TexNoise'); v=vec or s.co
        if stretch: mp=s.n('Mapping'); mp.inputs['Scale'].default_value=stretch; s.l(v,mp.inputs[0]); v=mp.outputs[0]
        s.l(v,x.inputs['Vector']); x.inputs['Scale'].default_value=sc; x.inputs['Detail'].default_value=det; x.inputs['Roughness'].default_value=ro; x.inputs['Distortion'].default_value=dist; return x.outputs[0]
    def ramp(s,f,*st):
        r=s.n('ValToRGB'); s.l(f,r.inputs[0]); e=r.color_ramp.elements
        for i,(p,c) in enumerate(st):
            c=rgb(c) if isinstance(c,str) else (c,c,c,1); q=e[i] if i<2 else e.new(p); q.position=p; q.color=c
        return r.outputs[0]
    def mix(s,f,a,b):
        x=s.n('Mix',data_type='RGBA'); 
        (s.l(f,x.inputs[0]) if not isinstance(f,float) else setattr(x.inputs[0],'default_value',f))
        for v,i in((a,6),(b,7)): (setattr(x.inputs[i],'default_value',rgb(v)) if isinstance(v,str) else s.l(v,x.inputs[i]))
        return x.outputs[2]
    def math(s,o,a,b=0.):
        x=s.n('Math',operation=o)
        for v,i in((a,0),(b,1)): (setattr(x.inputs[i],'default_value',v) if isinstance(v,(int,float)) else s.l(v,x.inputs[i]))
        return x.outputs[0]
    def bump(s,h,st,d=.001,nrm=None):
        x=s.n('Bump'); x.inputs['Strength'].default_value=st; x.inputs['Distance'].default_value=d; s.l(h,x.inputs['Height'])
        if nrm: s.l(nrm,x.inputs['Normal'])
        return x.outputs[0]
    def edge(s,r=.0025):
        bv=s.n('Bevel',samples=4); bv.inputs[0].default_value=r; g=s.n('NewGeometry'); d=s.n('VectorMath',operation='DOT_PRODUCT'); s.l(bv.outputs[0],d.inputs[0]); s.l(g.outputs['Normal'],d.inputs[1]); return s.math('SUBTRACT',1.,d.outputs['Value'])
    def out(s,col=None,rough=None,metal=None,nrm=None,**k):
        for v,i in((col,'Base Color'),(rough,'Roughness'),(metal,'Metallic'),(nrm,'Normal')):
            if v is None: continue
            if isinstance(v,(int,float)): s.b.inputs[i].default_value=v
            elif isinstance(v,str): s.b.inputs[i].default_value=rgb(v)
            else: s.l(v,s.b.inputs[i])
        for a,v in k.items(): s.b.inputs[a].default_value=v
        return s.m
C={}
def cached(f):
    def g(*a,**k):
        q=(f.__name__,)+a+tuple(k.items())
        if q not in C: C[q]=f(*a,**k)
        return C[q]
    return g
@cached
def gunmetal(c='#26292b',wear=1.):
    n=N('gunmetal'); e=n.edge(); sc=n.noise(160,6,.7); w=n.ramp(n.math('MULTIPLY',e,n.math('ADD',sc,.25)),(.05,0.),(.16,wear)); big=n.noise(18,5,.6)
    col=n.mix(w,n.mix(n.ramp(big,(.35,0.),(.7,1.)),c,'#34383a'),'#8d8f8e'); r=n.ramp(n.noise(60,8,.7),(.3,.30),(.75,.52))
    return n.out(col,r,.85,n.bump(n.noise(900,2),.12,.0004))
@cached
def polymer(c='#1b1d1e'):
    n=N('polymer'); e=n.ramp(n.edge(.002),(.05,0.),(.2,.6)); col=n.mix(e,n.mix(n.noise(25,5),c,c),'#6a6a66'); return n.out(col,n.ramp(n.noise(40,6),(.3,.48),(.7,.68)),0.,n.bump(n.noise(1100,2),.35,.0006))
@cached
def wood(c1='#3a2115',c2='#6d4327'):
    n=N('wood'); g=n.noise(9,8,.65,stretch=(9,1,9),dist=1.2); e=n.ramp(n.edge(.003),(.06,0.),(.25,.5)); return n.out(n.mix(e,n.mix(n.ramp(g,(.3,0.),(.7,1.)),c1,c2),'#a98055'),n.ramp(g,(.3,.38),(.7,.58)),0.,n.bump(g,.25,.0008))
@cached
def fabric(c,c2=None,sc=1400.,fold=1.,rough=.92,wet=0.):
    n=N('fabric'); c2=c2 or c; a=n.n('TexWave',bands_direction='X'); b=n.n('TexWave',bands_direction='Z')
    for w in(a,b): n.l(n.co,w.inputs['Vector']); w.inputs['Scale'].default_value=sc/6; w.inputs['Distortion'].default_value=1.
    weave=n.math('MAXIMUM',a.outputs[1],b.outputs[1]); f1=n.noise(7,3,.45,stretch=(1,1,1.9),dist=1.6); f2=n.noise(19,3,.5,dist=1.2,stretch=(1,1,2.4)); dirt=n.noise(5,8,.7)
    nm=n.bump(f1,.30*fold,.04); nm=n.bump(f2,.16*fold,.014,nm); nm=n.bump(weave,.35,.0006,nm)
    col=n.mix(n.ramp(dirt,(.35,0.),(.72,1.)),c,c2); m=n.out(col,rough-wet,0.,nm); n.b.inputs['Sheen Weight'].default_value=.12; return m
@cached
def webbing(c): 
    n=N('webbing'); w=n.n('TexWave',bands_direction='DIAGONAL'); n.l(n.co,w.inputs['Vector']); w.inputs['Scale'].default_value=160; return n.out(n.mix(n.noise(9,6),c,'#1c1a17'),.88,0.,n.bump(w.outputs[1],.5,.0008))
@cached
def leather(c='#1d1916'):
    n=N('leather'); v=n.n('TexVoronoi'); n.l(n.co,v.inputs['Vector']); v.inputs['Scale'].default_value=420; e=n.ramp(n.edge(.004),(.05,0.),(.25,.7)); return n.out(n.mix(e,n.mix(n.noise(12,6),c,'#2b2622'),'#332a22'),n.ramp(n.noise(14,6),(.3,.55),(.7,.82)),0.,n.bump(v.outputs[0],.25,.0008))
@cached
def skin():
    n=N('skin'); m=n.out(n.mix(n.ramp(n.noise(28,6),(.3,0.),(.7,1.)),'#8a5a40','#a8745a'),n.ramp(n.noise(90,4),(.3,.40),(.7,.56)),0.,n.bump(n.noise(520,4),.22,.0008)); n.b.inputs['Subsurface Weight'].default_value=.12; n.b.inputs['Subsurface Radius'].default_value=(.012,.005,.003); return m
@cached
def paint(c,c2='#6f6a5c',metal=0.): # chipped paint
    n=N('paint'); e=n.ramp(n.math('MULTIPLY',n.edge(.005),n.math('ADD',n.noise(70,6,.7),.3)),(.04,0.),(.12,1.)); return n.out(n.mix(e,n.mix(n.ramp(n.noise(9,8,.7),(.4,0.),(.75,.55)),c,c2),'#8a8578'),n.ramp(n.noise(22,7),(.3,.42),(.7,.72)),metal,n.bump(n.noise(260,5),.2,.0006))
@cached
def flat(c,r=.5,m=0.,e=0.):
    n=N('flat'); n.out(c,r,m); 
    if e: n.b.inputs['Emission Color'].default_value=rgb(c); n.b.inputs['Emission Strength'].default_value=e
    return n.m
# ---------- hard-surface helpers ----------
def prof(n,pts,w,ma,X=None,bev=.0012,x=0.,seg=2):
    """extrude a (y,z) outline to width w"""
    k=len(pts); a=sum(pts[i][0]*pts[(i+1)%k][1]-pts[(i+1)%k][0]*pts[i][1] for i in range(k))
    if a<0: pts=pts[::-1]
    vs=[(x+s*w/2,y,z) for s in(-1,1) for y,z in pts]
    me=bpy.data.meshes.new(n); me.from_pydata(vs,[],[tuple(range(k-1,-1,-1)),tuple(range(k,2*k))]+[(i,(i+1)%k,(i+1)%k+k,i+k) for i in range(k)])
    o=_o(n,me,ma); o.matrix_world=X.copy() if X else M()
    b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=seg; b.limit_method='ANGLE'; b.angle_limit=.5; b.harden_normals=False; o.modifiers.new('w','WEIGHTED_NORMAL'); return o
_o=kit._obj
def bx(n,s,l,ma,X=None,bev=.0012,rot=(0,0,0)): return box(n,s,l,ma,rot=rot,bev=bev,seg=2,X=X)
def cut(o,cutters):
    for c in cutters:
        m=o.modifiers.new('c','BOOLEAN'); m.object=c; m.operation='DIFFERENCE'; m.solver='EXACT'; c.hide_render=True; c.hide_viewport=True
        while o.modifiers[0]!=m and o.modifiers.find('c')>0: 
            with bpy.context.temp_override(object=o): bpy.ops.object.modifier_move_up(modifier=m.name)
            if o.modifiers[0].name==m.name: break
def rail(n,y0,y1,z,ma,X,w=.021):
    bx(n+'_base',(w*.72,y1-y0,.006),(0,(y0+y1)/2,z+.003),ma,X,.0006); k=int((y1-y0)/.010)
    for i in range(k): prof(n+'_t%d'%i,[(y0+i*.010+.002,z+.005),(y0+i*.010+.0072,z+.005),(y0+i*.010+.0072,z+.0105),(y0+i*.010+.002,z+.0105)],w,ma,X,.0006,seg=1)
def screws(n,ps,X,ma,r=.0032,hw=.0):
    for i,(x,y,z) in enumerate(ps):
        for s in(-1,1): tube(n+'%d%d'%(i,s),(s*(x-.001),y,z),(s*(x+.0012),y,z),r,ma,X=X); 
def grip(n,X,ma,z=0.,tilt=.33,short=0.):
    """short: the share of its length below the trigger that is left out"""
    p=[(-.018,.012+z),(.020,.012+z),(.026,-.004+z),(.024,-.02+z),(.038,-.072+z),(.046,-.098+z),(.004,-.108+z),(-.002,-.092+z),(-.008,-.066+z),(-.013,-.050+z),(-.012,-.036+z),(-.018,-.020+z)]
    if short: p=[(y+(h-z)*short*.33,z+(h-z)*(1-short)) if h-z<-.03 else (y,h) for y,h in p]
    o=prof(n,p,.028,ma,X,.008,seg=4)
    for i in range(6 if not short else 4): bx(n+'_rib%d'%i,(.0290,.018,.0022),(0,.010+i*.0036,-.036-i*.0100+z),ma,X,.0006,rot=(.33,0,0))
def guard(n,X,ma,y0=-.07,y1=-.012,z=.004,up=.006):
    """trigger guard: one bent strip that meets the receiver at both ends, and a curved trigger"""
    prof(n+'_a',[(y0-.003,z+up),(y0+.001,z+up),(y0+.003,z-.018),(y0+.010,z-.0245),(y1-.006,z-.0245),(y1+.001,z-.018),(y1+.002,z+up),(y1+.006,z+up),(y1+.005,z-.020),(y1-.003,z-.0285),(y0+.008,z-.0285),(y0-.001,z-.021)],.012,ma,X,.0012)
    m=(y0*.45+y1*.55); prof(n+'_t',[(m-.004,z+up),(m+.004,z+up),(m+.001,z-.006),(m-.001,z-.014),(m-.006,z-.021),(m-.009,z-.020),(m-.006,z-.010)],.007,ma,X,.0012)
def arc_mag(n,X,ma,top,length,depth,bend,w,tilt=0.,ribs=0,bev=.003):
    """curved box magazine: top=(y,z) of its centre line, bending forward as it goes down"""
    k=14; pts=[]; y,z=top
    for i in range(k+1): a=tilt+bend*i/k; pts.append((y,z,a)); y-=math.sin(a)*length/k; z-=math.cos(a)*length/k
    F=[(y-math.cos(a)*depth/2,z+math.sin(a)*depth/2) for y,z,a in pts]; B_=[(y+math.cos(a)*depth/2,z-math.sin(a)*depth/2) for y,z,a in pts]
    prof(n,F+B_[::-1],w,ma,X,bev,seg=2)
    for r in range(ribs):
        f=(r+.5)/ribs*2-1; s=.62*depth/2*f*1.25; q=[(y+math.cos(a)*s,z-math.sin(a)*s) for y,z,a in pts[2:]]
        prof(n+'_rib%d'%r,[(y-.0016,z) for y,z in q]+[(y+.0016,z) for y,z in q[::-1]],w+.0022,ma,X,.0004,seg=1)
    return pts[-1]
def akm_r(X=None):
    """AKM layout: stamped receiver, curved steel magazine, gas tube over the barrel, wooden furniture. Finish and markings are ours."""
    X=X or M(); g=gunmetal('#25282a'); gd=gunmetal('#1a1c1d',.7); w=wood('#4a2413','#8a4a22'); s=flat('#83868a',.32,.9); k=flat('#070707',.8); t='Ironhorn_'
    # receiver with its raised dust cover
    prof(t+'recv',[(.078,.006),(.078,.052),(-.175,.052),(-.188,.046),(-.188,.012),(-.140,.004),(-.060,.004),(.030,.002)],.031,g,X,.0022); prof(t+'cover',[(.078,.050),(.074,.070),(.062,.080),(-.120,.081),(-.128,.074),(-.128,.050)],.027,g,X,.0070,seg=4)
    for i in range(3): prof(t+'crib%d'%i,[(-.02-i*.034,.066),(-.012-i*.034,.066),(-.012-i*.034,.0835),(-.02-i*.034,.0835)],.0262,g,X,.002)
    bx(t+'port',(.0315,.070,.013),(0,-.070,.058),k,X,.001); bx(t+'carrier',(.0325,.055,.010),(0,-.062,.058),s,X,.002); tube(t+'chg',(-.010,-.105,.058),(-.040,-.107,.060),.0042,s,X=X); ball(t+'chgk',(-.041,-.107,.060),(.0058,.0062,.0058),s,X=X)
    prof(t+'dimple',[(-.090,.018),(-.120,.018),(-.120,.030),(-.090,.030)],.0335,gd,X,.003); prof(t+'sel',[(.040,.030),(.036,.038),(-.052,.028),(-.058,.020),(-.052,.016),(.034,.026)],.0375,g,X,.0012)
    screws(t+'rivet',[(.0156,.060,.018),(.0156,.050,.040),(.0156,-.150,.034),(.0156,-.168,.018),(.0156,.004,.012),(.0156,-.040,.012)],X,s,r=.0030)
    # magazine: ribbed steel, bends forward
    y,z,a=arc_mag(t+'mag',X,gunmetal('#2b2d2c'),(-.104,.008),.188,.060,.58,.0245,.10,ribs=3); bx(t+'magbase',(.029,.070,.0075),(0,y,z),flat('#b87a17',.55,.3),X,.002,rot=(-a,0,0)); prof(t+'rel',[(-.060,.004),(-.070,.004),(-.072,-.018),(-.064,-.020)],.012,g,X,.001)
    # pistol grip in dark bakelite, trigger group
    grip(t+'grip',X,polymer('#2a1610'),-.004); guard(t+'guard',X,g,-.066,-.012,.000)
    # rear sight block, gas tube, upper and lower handguard
    prof(t+'rsb',[(-.150,.052),(-.150,.082),(-.160,.088),(-.196,.084),(-.202,.060),(-.202,.014),(-.184,.012),(-.184,.050)],.026,g,X,.002); prof(t+'rsleaf',[(-.150,.0865),(-.152,.0925),(-.158,.0945),(-.196,.0875),(-.196,.0850)],.014,gd,X,.0008); prof(t+'notchL',[(-.1495,.090),(-.1555,.090),(-.1555,.1015),(-.1495,.1015)],.0045,gd,X,.0004,x=-.0048); prof(t+'notchR',[(-.1495,.090),(-.1555,.090),(-.1555,.1015),(-.1495,.1015)],.0045,gd,X,.0004,x=.0048)
    prof(t+'lowguard',[(-.198,.014),(-.198,.054),(-.345,.054),(-.352,.050),(-.352,.026),(-.340,.018),(-.262,.008),(-.230,.008)],.043,w,X,.010,seg=4); prof(t+'upguard',[(-.200,.060),(-.200,.084),(-.206,.090),(-.312,.088),(-.318,.082),(-.318,.060)],.034,w,X,.010,seg=4)
    for i in range(2): bx(t+'vent%d'%i,(.0445,.030,.0065),(0,-.262-.044*i,.042),k,X,.003)
    prof(t+'ferrule',[(-.350,.020),(-.366,.022),(-.366,.056),(-.350,.056)],.036,g,X,.004,seg=3); tube(t+'gas',(0,-.314,.074),(0,-.385,.074),.0088,g,X=X); prof(t+'gasblock',[(-.378,.050),(-.378,.084),(-.392,.084),(-.408,.064),(-.408,.050)],.021,g,X,.003)
    tube(t+'barrel',(0,-.19,.056),(0,-.520,.056),.0082,g,X=X); tube(t+'rod',(0,-.355,.036),(0,-.498,.041),.0026,s,X=X)
    # front sight: hooded post on an A-shaped base
    prof(t+'fsb',[(-.452,.046),(-.452,.066),(-.462,.092),(-.474,.092),(-.484,.066),(-.484,.046)],.020,g,X,.0025); tube(t+'fpost',(0,-.468,.090),(0,-.468,.1035),.0013,s,X=X)
    for q in(-1,1): prof(t+'fear%d'%q,[(-.462,.090),(-.474,.090),(-.472,.110),(-.464,.110)],.0026,g,X,.0006,x=q*.0088)
    prof(t+'muz',[(-.516,.045),(-.540,.045),(-.552,.052),(-.528,.0675),(-.516,.0675)],.0225,gd,X,.004,seg=3)
    # stock
    prof(t+'stock',[(.076,.046),(.076,.008),(.112,.000),(.160,-.014),(.300,-.074),(.312,-.070),(.322,.034),(.312,.040),(.130,.052),(.100,.052)],.036,w,X,.011,seg=4); prof(t+'pad',[(.310,-.076),(.317,-.076),(.328,.036),(.320,.040)],.037,g,X,.002)
    bx(t+'sling',(.006,.018,.012),(.019,.20,.006),s,X,.002); prof(t+'mark',[(-.026,.0405),(.012,.0405),(.012,.0445),(-.026,.0445)],.0318,flat('#c88a1c',.6),X,.0004)
def mp5_r(X=None):
    """MP5 layout: tube receiver, cocking tube above the barrel, slim handguard, curved magazine, sliding stock. Finish and markings are ours."""
    X=X or M(); g=gunmetal('#23272a'); p=polymer('#1b2020'); c=paint('#1f3f40','#152b2d'); s=flat('#83868a',.32,.9); k=flat('#060606',.8); t='Swiftlet_'
    prof(t+'recv',[(.088,.046),(.088,.082),(.080,.092),(-.176,.092),(-.182,.084),(-.182,.046)],.0335,g,X,.0105,seg=5); 
    for y0,y1 in((.070,.020),(-.095,-.165)): prof(t+'press%d'%int(y0*1000),[(y0,.066),(y1,.066),(y1,.076),(y0,.076)],.0348,g,X,.003)
    bx(t+'port',(.0345,.052,.018),(0,-.056,.076),k,X,.002); bx(t+'bolt',(.0352,.036,.012),(0,-.052,.076),s,X,.003)
    # trigger housing and magazine well in the team colour
    prof(t+'lower',[(.080,.048),(.078,.020),(.040,.004),(-.012,.008),(-.070,.012),(-.076,.048)],.0305,c,X,.004,seg=3); prof(t+'well',[(-.074,.048),(-.076,.004),(-.082,-.012),(-.124,-.008),(-.128,.004),(-.134,.048)],.0305,g,X,.003,seg=3)
    prof(t+'rel',[(-.066,.010),(-.074,.010),(-.076,-.016),(-.069,-.018)],.013,g,X,.001); tube(t+'relb',(-.0175,-.096,.022),(.0175,-.096,.022),.0055,s,X=X)
    y,z,a=arc_mag(t+'mag',X,gunmetal('#2a2d2e'),(-.103,-.004),.176,.036,.42,.0205,.08,ribs=2); bx(t+'mb',(.0245,.043,.0075),(0,y,z),p,X,.002,rot=(-a,0,0))
    grip(t+'grip',X,c,.004,); guard(t+'guard',X,c,-.066,-.006,.010); bx(t+'sel',(.0335,.006,.020),(0,.036,.034),flat('#c88a1c',.55),X,.001,rot=(.7,0,0))
    # handguard with finger ridges, cocking tube, folding handle
    prof(t+'hguard',[(-.176,.034),(-.174,.076),(-.302,.076),(-.310,.070),(-.310,.040),(-.300,.032),(-.200,.028)],.040,p,X,.012,seg=5)
    for i in range(7): prof(t+'hr%d'%i,[(-.206-i*.0135,.034),(-.211-i*.0135,.034),(-.211-i*.0135,.062),(-.206-i*.0135,.062)],.0415,p,X,.002)
    tube(t+'ctube',(0,-.170,.090),(0,-.326,.090),.0088,g,X=X); tube(t+'ccap',(0,-.322,.090),(0,-.332,.090),.0096,g,X=X); tube(t+'chg',(.004,-.268,.090),(.034,-.276,.098),.0036,s,X=X); ball(t+'chgk',(.035,-.2765,.098),(.0052,)*3,p,X=X)
    tube(t+'barrel',(0,-.300,.056),(0,-.372,.056),.0078,g,X=X); 
    for i in range(3): tube(t+'lug%d'%i,(0,-.334-.009*i,.056),(0,-.338-.009*i,.056),.0098,g,X=X)
    tube(t+'bore',(0,-.3715,.056),(0,-.3728,.056),.0046,k,X=X); prof(t+'fsbase',[(-.306,.050),(-.306,.100),(-.312,.106),(-.324,.106),(-.328,.098),(-.328,.050)],.016,g,X,.003)
    # ring front sight, drum rear sight
    R_=.0125; zc=.1165
    for i in range(20):
        a0,a1=2*math.pi*i/20,2*math.pi*(i+1)/20; limb(t+'ring%d'%i,(R_*math.cos(a0),-.317,zc+R_*math.sin(a0)),(R_*math.cos(a1),-.317,zc+R_*math.sin(a1)),.0018,.0018,g,X=X,seg=8)
    tube(t+'fpost',(0,-.317,.104),(0,-.317,.1165),.0011,s,X=X)
    prof(t+'rsbase',[(.020,.090),(.022,.100),(.058,.100),(.062,.090)],.018,g,X,.002)
    for q in(-1,1): tube(t+'drum%d'%q,(q*.0042,.040,.1085),(q*.0108,.040,.1085),.0125,g,X=X)
    prof(t+'drumb',[(.030,.100),(.050,.100),(.050,.1125),(.030,.1125)],.010,g,X,.001)
    # sliding stock
    for q in(-1,1): bx(t+'rod%d'%q,(.0045,.215,.0105),(q*.0185,.150,.066),g,X,.001)
    prof(t+'cap',[(.084,.040),(.084,.094),(.100,.094),(.104,.086),(.104,.048),(.098,.040)],.039,p,X,.005,seg=3); prof(t+'butt',[(.246,.090),(.258,.092),(.272,-.030),(.262,-.036),(.250,-.020),(.248,.020)],.042,p,X,.005,seg=3)
    screws(t+'pin',[(.0157,.062,.034),(.0157,-.012,.030),(.0172,.074,.060),(.0157,-.128,.034)],X,s,r=.0034); bx(t+'mark',(.0312,.030,.0035),(0,.010,.036),flat('#c88a1c',.6),X,.0004)
def heron_r(X=None):
    X=X or M(); g=gunmetal('#222628'); w=wood(); s=flat('#8a8c8c',.28,.95); t='Heron_'
    prof(t+'stock',[(-.42,.030),(-.42,.052),(-.10,.056),(.045,.056),(.075,.040),(.110,.050),(.330,.044),(.338,-.078),(.250,-.058),(.150,-.026),(.095,-.034),(.062,-.050),(.040,-.046),(.026,-.012),(.0,.004),(-.18,.010),(-.40,.020)],.040,w,X,.010,seg=4); bx(t+'pad',(.036,.014,.122),(0,.342,-.017),flat('#131313',.95),X,.005)
    prof(t+'receiver',[(.050,.050),(.050,.074),(.038,.084),(-.155,.084),(-.165,.076),(-.165,.050)],.031,g,X,.005,seg=3); tube(t+'barrel',(0,-.16,.066),(0,-.80,.066),.0098,g,X=X,r2=.0080); tube(t+'brake',(0,-.79,.066),(0,-.862,.066),.0135,g,X=X)
    for i in range(3): bx(t+'bs%d'%i,(.03,.009,.007),(0,-.808-.018*i,.066),flat('#050505',.8),X,.002)
    bx(t+'port',(.033,.055,.014),(0,-.055,.072),flat('#0c0d0e',.6),X,.001); tube(t+'boltb',(0,-.085,.070),(0,.082,.070),.0088,s,X=X); tube(t+'boltc',(0,.080,.070),(0,.100,.070),.0102,g,X=X); tube(t+'boltd',(0,.099,.070),(0,.104,.070),.0045,s,X=X); tube(t+'bolth',(-.006,.058,.068),(-.046,.066,.040),.0048,s,X=X); ball(t+'boltk',(-.050,.067,.037),(.0095,)*3,g,X=X)
    tube(t+'scope',(0,.045,.128),(0,-.190,.128),.0150,g,X=X); tube(t+'obj',(0,-.185,.128),(0,-.215,.128),.0150,g,X=X,r2=.0245); tube(t+'obj2',(0,-.215,.128),(0,-.270,.128),.0245,g,X=X); tube(t+'gl',(0,-.2698,.128),(0,-.2706,.128),.0215,flat('#0e3f44',.04,.7),X=X); eye=tube(t+'eye',(0,.045,.128),(0,.092,.128),.0195,g,X=X); cut(eye,[tube(t+'eyecut',(0,.066,.128),(0,.110,.128),.0168,g,X=X)]); cut(tube(t+'cup',(0,.074,.128),(0,.080,.128),.0205,flat('#111212',.95),X=X),[tube(t+'cupcut',(0,.070,.128),(0,.084,.128),.0168,g,X=X)]); tube(t+'cone',(0,.030,.128),(0,.046,.128),.0150,g,X=X,r2=.0195); tube(t+'glr',(0,.0655,.128),(0,.0675,.128),.0166,flat('#0b1a20',.06,.6),X=X)
    for i in range(20): a=2*math.pi*i/20; bx(t+'knurl%d'%i,(.0016,.012,.0016),(.0196*math.cos(a),.058,.128+.0196*math.sin(a)),g,X,.0003)
    tube(t+'tu',(0,-.075,.140),(0,-.075,.160),.0105,g,X=X); tube(t+'tr',(-.012,-.075,.128),(-.032,-.075,.128),.0105,g,X=X)
    for y in(-.005,-.145): bx(t+'ring',(.024,.016,.050),(0,y,.104),g,X,.003); tube(t+'rr',(0,y-.008,.128),(0,y+.008,.128),.0185,g,X=X)
    prof(t+'mag',[(-.080,.012),(-.145,.012),(-.148,-.034),(-.084,-.040)],.026,g,X,.003); guard(t+'guard',X,g,-.070,-.004,.004,.008)
    prof(t+'sw',[(-.30,.022),(-.316,.022),(-.312,.006),(-.304,.006)],.008,g,X)
def tern_r(X=None):
    X=X or M(); g=gunmetal('#2b2e30'); p=polymer('#1f2020'); t='Tern_'
    prof(t+'slide',[(.030,.040),(.032,.068),(.027,.0745),(-.144,.0745),(-.152,.066),(-.150,.040)],.0262,g,X,.0035,seg=3); bx(t+'slide_step',(.0268,.150,.0016),(0,-.062,.0445),flat('#0b0c0d',.6),X,.0003)
    for i in range(8): bx(t+'ser%d'%i,(.0270,.0016,.023),(0,.020-.0042*i,.0575),flat('#0b0c0d',.6),X,.0003)
    prof(t+'frame',[(.030,.040),(-.148,.040),(-.146,.024),(-.060,.019),(.020,.018)],.0240,p,X,.002); grip(t+'grip',X,p,.012,short=.26); guard(t+'guard',X,p,-.064,-.016,.020); tube(t+'bore',(0,-.1508,.0605),(0,-.1535,.0605),.0066,flat('#030303',.9),X=X); bx(t+'port',(.0270,.034,.013),(0,-.045,.0665),flat('#6d6f70',.3,.9),X,.001); prof(t+'fs',[(-.138,.0735),(-.130,.0735),(-.131,.0805),(-.136,.0805)],.004,g,X,.0004); prof(t+'rs',[(.012,.0735),(.024,.0735),(.022,.0815),(.015,.0815)],.016,g,X,.0005); bx(t+'mk',(.0246,.016,.003),(0,-.10,.032),flat('#c88a1c',.6),X,.0004)
def knife_r(X=None):
    X=X or M(); t='Kelp_'; prof(t+'handle',[(.062,-.012),(.066,.008),(.055,.016),(-.050,.015),(-.052,-.013),(-.03,-.010),(-.01,-.015),(.012,-.011),(.035,-.016)],.021,polymer('#1d1e1c'),X,.007,seg=4)
    for i in range(9): bx(t+'g%d'%i,(.0218,.004,.024),(0,.045-.0105*i,.001),polymer('#1d1e1c'),X,.001)
    prof(t+'guard',[(-.050,-.027),(-.058,-.028),(-.058,.024),(-.050,.022)],.022,gunmetal(),X,.002); b=prof(t+'blade',[(-.056,-.016),(-.056,.016),(-.150,.017),(-.200,.006),(-.226,-.008),(-.205,-.018),(-.165,-.022),(-.110,-.019)],.0044,flat('#7d8183',.27,.95),X,.0004); prof(t+'edge',[(-.070,-.0165),(-.070,-.009),(-.160,-.012),(-.214,-.009),(-.226,-.0082),(-.205,-.0184),(-.165,-.0224),(-.110,-.0194)],.0048,flat('#b5b8b9',.16,1.),X,.0003); prof(t+'full',[(-.080,.004),(-.150,.005),(-.150,.009),(-.080,.0085)],.0050,flat('#4c5052',.4,.9),X,.0004)
def ring_pin(t,X,z,c=.030):
    q=[V((c+.013*math.cos(a),0,z+.013*math.sin(a))) for a in [2*math.pi*i/16 for i in range(17)]]
    for i in range(16): limb(t+'ring%d'%i,q[i],q[i+1],.0014,.0014,flat('#a9abac',.3,.95),X=X,seg=8)
    tube(t+'ringpin',(-.012,0,z),(c-.012,0,z),.0014,flat('#a9abac',.3,.95),X=X)
def grenade_r(X=None):
    """M67 layout: smooth round body, tall fuze, long safety lever"""
    X=X or M(); t='Squall_'; b=paint('#35412f','#262d22'); g=gunmetal('#5a5d58'); ball(t+'body',(0,0,-.004),(.0325,.0325,.0335),b,X=X); tube(t+'seam',(0,0,-.0055),(0,0,-.0030),.0331,b,X=X); tube(t+'band',(0,0,.015),(0,0,.020),.0288,flat('#c88a1c',.6),X=X)
    tube(t+'neck',(0,0,.024),(0,0,.044),.0118,g,X=X); tube(t+'cap',(0,0,.042),(0,0,.058),.0098,g,X=X); prof(t+'lever',[(.008,.060),(-.018,.060),(-.034,.038),(-.0365,.006),(-.0335,-.022),(-.0310,-.022),(-.0338,.006),(-.0315,.036),(-.0165,.0565),(.008,.0565)],.0125,g,X,.0008); ring_pin(t,X,.050)
def charge_r(X=None):
    X=X or M(); t='C4_'; case=polymer('#23251f'); g=gunmetal(); bx(t+'case',(.25,.17,.058),(0,0,0),paint('#3a3b2c','#26261e'),X,.009); bx(t+'seam',(.2515,.1715,.0025),(0,0,.012),flat('#0b0b0a',.9),X,.0005); bx(t+'panel',(.20,.125,.008),(0,0,.031),case,X,.003)
    bx(t+'scr',(.082,.034,.004),(-.045,.030,.0355),flat('#0a0706',.12),X,.001)
    seg={'0':'abcdef','4':'bcfg','5':'acdfg','-':'g'}; pos=dict(a=(0,.0095,1),b=(.0052,.005,0),c=(.0052,-.005,0),d=(0,-.0095,1),e=(-.0052,-.005,0),f=(-.0052,.005,0),g=(0,0,1))
    for i,ch in enumerate('----'):   # no countdown yet
        for q in seg[ch]: a,b_,h=pos[q]; bx(t+'seg',(.0085,.0018,.001) if h else (.0018,.0085,.001),(-.073+.0185*i+a,.030+b_,.0378),flat('#ff5a14',.4,0.,6.),X,0)
    for i in range(3):
        for j in range(4): bx(t+'key',(.0135,.0115,.005),(.030+i*.0185,-.036+j*.0170,.0365),flat('#8f8a78',.7),X,.0015)
    for i in range(3): tube(t+'led',(-.075+i*.018,-.002,.034),(-.075+i*.018,-.002,.0375),.003,flat(['#ff5a14','#3a2a10','#3a2a10'][i],.3,0.,[5.,0.,0.][i]),X=X)
    for x in(-.108,.108): bx(t+'strap',(.025,.1745,.0625),(x*.93,0,0),webbing('#5a5138'),X,.006); bx(t+'buck',(.031,.020,.006),(x*.93,-.040,.034),g,X,.002)
    for k,cx in enumerate((-.03,-.055)): 
        pr=None
        for i in range(13): a=i/12; q=V((cx-.03*a,-.018-.045*a+.006*math.sin(a*6+k),.036+.017*math.sin(a*math.pi))); pr and limb(t+'wire',pr,q,.0017,.0017,flat(['#a53a1e','#1f2a2b'][k],.5),X=X,seg=8); pr=q
RITEMS=dict(ironhorn=akm_r,swiftlet=mp5_r,heron=heron_r,tern=tern_r,knife=knife_r,grenade=grenade_r,charge=charge_r)
def rscene(): 
    s=reset(); C.clear(); s.view_settings.look='AgX - Medium High Contrast'; return s

# ---------- world materials (metres) ----------
def _uv(n,ax): # wall-plane coordinates from world position
    g=n.n('NewGeometry'); s=n.n('SeparateXYZ'); n.l(g.outputs['Position'],s.inputs[0]); c=n.n('CombineXYZ'); n.l(s.outputs['XYZ'.index(ax[0])],c.inputs[0]); n.l(s.outputs['XYZ'.index(ax[1])],c.inputs[1]); return c.outputs[0],s.outputs,g.outputs['Position']
@cached
def w_brick(ax='XZ'):
    n=N('brick'+ax); uv,s,P=_uv(n,ax); b=n.n('TexBrick'); n.l(uv,b.inputs['Vector']); b.inputs['Scale'].default_value=1.; b.inputs['Brick Width'].default_value=.24; b.inputs['Row Height'].default_value=.08; b.inputs['Mortar Size'].default_value=.007; b.inputs['Mortar Smooth'].default_value=.3; b.inputs['Bias'].default_value=-.1
    for i,c in(('Color1','#6e3a29'),('Color2','#4b261c'),('Mortar','#6b6257')): b.inputs[i].default_value=rgb(c)
    st=n.ramp(n.noise(.7,8,.65,vec=P,stretch=(1,1,.35)),(.42,0.),(.66,1.)); damp=n.ramp(n.math('ADD',s[2],n.math('MULTIPLY',n.noise(1.2,5,.6,vec=P),1.6)),(.5,1.),(1.0,0.)); col=n.mix(st,b.outputs[0],'#8f8472' if False else '#2d211c'); col=n.mix(n.math('MULTIPLY',damp,.75),col,'#15110f'); pl=n.ramp(n.noise(.35,9,.7,vec=P),(.60,0.),(.63,1.)); col=n.mix(pl,col,n.mix(n.noise(3,6,vec=P),'#8d8069','#6a604f'))
    h=n.math('ADD',n.math('MULTIPLY',b.outputs[1],-.7),n.math('MULTIPLY',n.noise(26,6,.7,vec=P),.55)); h=n.math('ADD',h,n.math('MULTIPLY',pl,.9)); return n.out(col,n.ramp(damp,(0.,.88),(1.,.38)),0.,n.bump(h,.8,.014))
@cached
def w_plaster(ax='XZ',c='#7d7260'):
    n=N('plaster'+c); uv,s,P=_uv(n,ax); a=n.noise(.9,9,.7,vec=P,stretch=(1,1,.4)); damp=n.ramp(n.math('ADD',s[2],n.noise(1.1,5,.6,vec=P)),(.5,1.),(1.,0.)); col=n.mix(n.ramp(a,(.40,0.),(.70,1.)),c,'#4a4236'); col=n.mix(n.math('MULTIPLY',damp,.8),col,'#1f1b17'); return n.out(col,.86,0.,n.bump(n.noise(14,8,.7,vec=P),.5,.012))
@cached
def w_wet(kind='concrete'):
    n=N('wet'+kind); uv,s,P=_uv(n,'XY'); pud=n.ramp(n.noise(.32,5,.55,vec=P),(.53,0.),(.61,1.)); g=n.noise(5,9,.72,vec=P)
    if kind=='planks':
        b=n.n('TexBrick'); n.l(uv,b.inputs['Vector']); b.inputs['Brick Width'].default_value=3.2; b.inputs['Row Height'].default_value=.20; b.inputs['Mortar Size'].default_value=.007; b.inputs['Scale'].default_value=1.
        for i,c in(('Color1','#5a4433'),('Color2','#33261d'),('Mortar','#050403')): b.inputs[i].default_value=rgb(c)
        gr=n.noise(4,8,.7,vec=P,stretch=(.8,14,1),dist=.6); col=n.mix(n.ramp(gr,(.3,0.),(.75,.8)),b.outputs[0],'#1d1511'); h=n.math('ADD',n.math('MULTIPLY',b.outputs[1],-1.2),n.math('MULTIPLY',gr,.5)); st=.8
    elif kind=='cobble':
        v=n.n('TexVoronoi',feature='DISTANCE_TO_EDGE'); n.l(P,v.inputs['Vector']); v.inputs['Scale'].default_value=5.5; v2=n.n('TexVoronoi'); n.l(P,v2.inputs['Vector']); v2.inputs['Scale'].default_value=5.5; e=n.ramp(v.outputs[0],(.0,0.),(.12,1.)); sv=n.n('SeparateColor'); n.l(v2.outputs[1],sv.inputs[0]); col=n.mix(e,'#120f0d',n.mix(sv.outputs[0],'#4a463f','#2c2a28')); h=n.math('ADD',e,n.math('MULTIPLY',g,.3)); st=.8
    else: col=n.mix(n.ramp(g,(.3,0.),(.72,1.)),'#4b4943','#2b2a27'); h=g; st=.35
    dry=n.bump(h,st,.02); col=n.mix(n.math('MULTIPLY',pud,.72),col,'#0a0b0b'); wetb=n.n('Mix',data_type='VECTOR'); n.l(pud,wetb.inputs[0]); n.l(dry,wetb.inputs[4]); geo=n.n('NewGeometry'); n.l(n.bump(n.noise(9,2,vec=P),.04,.01),wetb.inputs[5]); return n.out(col,n.ramp(pud,(0.,.46),(1.,.035)),0.,wetb.outputs[1])
@cached
def w_boards(c1='#5d432c',c2='#33241a'): # planked timber for crates and sheds
    n=N('wboards'); uv,s,P=_uv(n,'XZ'); b=n.n('TexBrick'); n.l(uv,b.inputs['Vector']); b.inputs['Brick Width'].default_value=1.5; b.inputs['Row Height'].default_value=.15; b.inputs['Mortar Size'].default_value=.0045; b.inputs['Mortar Smooth'].default_value=.2; b.inputs['Scale'].default_value=1.
    for i,c in(('Color1',c1),('Color2',c2),('Mortar','#070504')): b.inputs[i].default_value=rgb(c)
    gr=n.noise(3.2,10,.72,vec=P,stretch=(.55,1,15),dist=.7); fine=n.noise(11,6,.7,vec=P,stretch=(.35,1,13)); col=n.mix(n.ramp(gr,(.30,0.),(.74,.85)),b.outputs[0],'#1d130c'); col=n.mix(n.ramp(fine,(.45,0.),(.75,.5)),col,'#8a6b49'); wet=n.ramp(n.noise(.9,6,.6,vec=P),(.45,0.),(.70,.6)); col=n.mix(wet,col,'#140e0a')
    h=n.math('ADD',n.math('MULTIPLY',b.outputs[1],-1.3),n.math('MULTIPLY',gr,.6)); h=n.math('ADD',h,n.math('MULTIPLY',fine,.25)); return n.out(col,n.ramp(gr,(.3,.50),(.7,.78)),0.,n.bump(h,.8,.010))
@cached
def w_setts(): # rectangular harbour paving, worn round, water standing in the joints
    n=N('wetcobble'); uv,s,P=_uv(n,'XY'); wob=n.n('VectorMath',operation='MULTIPLY_ADD'); q=n.n('TexNoise'); n.l(P,q.inputs['Vector']); q.inputs['Scale'].default_value=7.; n.l(q.outputs['Color'],wob.inputs[0]); wob.inputs[1].default_value=(.030,.030,0); n.l(uv,wob.inputs[2])
    b=n.n('TexBrick'); n.l(wob.outputs[0],b.inputs['Vector']); b.inputs['Brick Width'].default_value=.20; b.inputs['Row Height'].default_value=.125; b.inputs['Mortar Size'].default_value=.013; b.inputs['Mortar Smooth'].default_value=1.; b.inputs['Scale'].default_value=1.; b.inputs['Bias'].default_value=-.15
    for i,c in(('Color1','#6c665d'),('Color2','#3a3936'),('Mortar','#14120f')): b.inputs[i].default_value=rgb(c)
    g=n.noise(9,9,.74,vec=P); big=n.noise(.55,5,.6,vec=P); col=n.mix(n.ramp(g,(.32,0.),(.72,.75)),b.outputs[0],'#2a2723'); col=n.mix(n.ramp(big,(.40,0.),(.68,.55)),col,'#1b1a19'); pud=n.ramp(n.noise(.34,4,.5,vec=P),(.55,0.),(.70,1.)); low=n.math('MULTIPLY',b.outputs[1],n.math('ADD',n.math('MULTIPLY',pud,.6),.45)); wet=n.math('MINIMUM',n.math('ADD',n.math('MULTIPLY',pud,.72),n.math('MULTIPLY',low,.55)),1.); col=n.mix(n.math('MULTIPLY',pud,.45),col,'#0d0d0d')
    h=n.math('ADD',n.math('MULTIPLY',b.outputs[1],-1.5),n.math('MULTIPLY',g,.45)); return n.out(col,n.ramp(wet,(0.,.62),(1.,.07)),0.,n.bump(h,.85,.016))
@cached
def w_wood(c1='#2f2018',c2='#5a4030'):
    n=N('wwood'); g=n.noise(5,9,.7,stretch=(6,6,1),dist=.8); return n.out(n.mix(n.ramp(g,(.3,0.),(.72,1.)),c1,c2),n.ramp(g,(.3,.55),(.7,.8)),0.,n.bump(g,.6,.008))
@cached
def w_rust(c='#23484a',amt=.52):
    n=N('wrust'+c); P=n.n('NewGeometry').outputs['Position']; a=n.noise(1.6,10,.72,vec=P,stretch=(1,1,.45)); f=n.ramp(a,(amt,0.),(amt+.05,1.)); ru=n.mix(n.noise(18,6,vec=P),'#5a2c14','#2c160d'); col=n.mix(f,n.mix(n.noise(.8,6,vec=P),c,c),ru); return n.out(col,n.ramp(f,(0.,.34),(1.,.85)),0.,n.bump(n.math('ADD',f,n.math('MULTIPLY',n.noise(40,5,vec=P),.3)),.4,.006))
@cached
def w_corr(c='#4f4a42',ax='X'):
    n=N('corr'+c+ax); P=n.n('NewGeometry').outputs['Position']; w=n.n('TexWave',bands_direction=ax); n.l(P,w.inputs['Vector']); w.inputs['Scale'].default_value=2.1; a=n.noise(.7,10,.72,vec=P); f=n.ramp(a,(.48,0.),(.58,1.)); col=n.mix(f,c,n.mix(n.noise(9,6,vec=P),'#5e2f17','#2b150c')); return n.out(col,n.ramp(f,(0.,.42),(1.,.85)),.25,n.bump(w.outputs[1],1.,.03))
@cached
def w_cloth(c,c2,g=22.):
    n=N('wcloth'+c); P=n.n('NewGeometry').outputs['Position']; f=n.noise(1.7,5,.55,vec=P,dist=1.4); wv=n.n('TexWave',bands_direction='DIAGONAL'); n.l(P,wv.inputs['Vector']); wv.inputs['Scale'].default_value=g; nm=n.bump(f,.9,.10); nm=n.bump(wv.outputs[1],.25,.004,nm); return n.out(n.mix(n.ramp(n.noise(1.4,8,.7,vec=P),(.35,0.),(.7,1.)),c,c2),.62,0.,nm)
@cached
def w_sea():
    n=N('sea'); P=n.n('NewGeometry').outputs['Position']; return n.out('#04110f',.06,0.,n.bump(n.noise(.55,7,.62,vec=P,stretch=(.6,1.4,1)),.55,.22),**{'IOR':1.33})
