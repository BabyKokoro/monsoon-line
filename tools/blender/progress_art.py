from human import *
from real import _o
Q='-q' in sys.argv; A='/tmp/q_' if Q else ART
def bulkhead_r(X=None):
    X=X or M(); g=gunmetal(); w=wood('#33211a','#5b3c28'); s=flat('#77797a',.35,.9); t='Bulkhead_'
    prof(t+'receiver',[(.070,.010),(.074,.062),(.058,.082),(-.135,.082),(-.142,.074),(-.142,.012)],.036,g,X,.004,seg=3); bx(t+'port',(.0375,.066,.020),(0,-.055,.062),flat('#0c0d0e',.6),X,.001); bx(t+'bolt',(.038,.050,.012),(0,-.050,.062),s,X,.002)
    tube(t+'barrel',(0,-.14,.066),(0,-.560,.066),.0118,g,X=X); tube(t+'bore',(0,-.5595,.066),(0,-.5615,.066),.0092,flat('#020202',1.),X=X); tube(t+'tube',(0,-.14,.034),(0,-.500,.034),.0128,g,X=X); tube(t+'cap',(0,-.495,.034),(0,-.520,.034),.0145,g,X=X); bx(t+'clamp',(.016,.016,.052),(0,-.470,.050),g,X,.003)
    prof(t+'pump',[(-.205,.012),(-.205,.050),(-.375,.050),(-.385,.042),(-.385,.018),(-.372,.010)],.042,w,X,.008,seg=3)
    for i in range(9): bx(t+'rib%d'%i,(.0436,.006,.026),(0,-.226-.017*i,.030),w,X,.002)
    prof(t+'stock',[(.066,.012),(.070,.058),(.115,.044),(.320,.040),(.330,-.080),(.235,-.056),(.150,-.030),(.100,-.044),(.070,-.052),(.048,-.040),(.040,.008)],.038,w,X,.010,seg=4); bx(t+'pad',(.035,.014,.122),(0,.333,-.020),flat('#131313',.95),X,.005); guard(t+'guard',X,g,-.064,.004,.010); tube(t+'bead',(0,-.550,.078),(0,-.550,.084),.0025,flat('#c88a1c',.4,.6),X=X); screws(t+'pin',[(.0185,.045,.026),(.0185,-.110,.026)],X,s)
    for i in range(4): tube(t+'shell',(.024,.052-i*.024,.020),(.024,.052-i*.024,.066),.0085,flat('#8c2f1c',.5),X=X); tube(t+'brass',(.024,.052-i*.024,.012),(.024,.052-i*.024,.022),.0088,flat('#b08a3c',.3,.9),X=X)
    bx(t+'carrier',(.010,.100,.022),(.0225,.016,.042),polymer('#1b1d1e'),X,.002)
def can(t,X,body,band,h0=-.060,h1=.050,r=.0290,holes=8):
    """shared shape of the cylindrical grenades: body, rims, fuze, lever, ring"""
    g=gunmetal('#5a5d5e'); tube(t+'body',(0,0,h0),(0,0,h1),r,body,X=X); tube(t+'rimA',(0,0,h0-.004),(0,0,h0+.003),r+.0014,g,X=X); tube(t+'rimB',(0,0,h1-.003),(0,0,h1+.003),r+.0014,g,X=X)
    if band: tube(t+'band',(0,0,h1-.030),(0,0,h1-.018),r+.0005,flat(band,.6),X=X)
    tube(t+'neck',(0,0,h1),(0,0,h1+.022),.0118,g,X=X); tube(t+'cap',(0,0,h1+.020),(0,0,h1+.032),.0100,g,X=X); z=h1+.032; prof(t+'lever',[(.008,z+.002),(-.018,z+.002),(-r-.005,z-.022),(-r-.007,z-.095),(-r-.0045,z-.095),(-r-.0025,z-.023),(-.0165,z-.0015),(.008,z-.0015)],.0125,g,X,.0008); ring_pin(t,X,h1+.026)
    for i in range(holes): a=i*2*math.pi/holes+.2; tube(t+'hole%d'%i,((r-.001)*math.cos(a),(r-.001)*math.sin(a),h0+.016),((r+.0006)*math.cos(a),(r+.0006)*math.sin(a),h0+.016),.0045,flat('#060606',.9),X=X)
def smoke_r(X=None): can('Fogbank_',X or M(),paint('#7d857f','#565d57'),'#2fb5a8')
def flash_r(X=None):
    """M84 layout: open steel cage around a thin charge"""
    X=X or M(); t='Whiteout_'; g=gunmetal('#4a4f52'); can(t,X,flat('#c9ccc8',.45,.2),None,-.055,.042,.0165,0)
    for z in(-.057,-.002,.044): tube(t+'cage%d'%int(z*1000),(0,0,z-.005),(0,0,z+.005),.0245,g,X=X)
    for i in range(6): a=i*math.pi/3; c=(.0215*math.cos(a),.0215*math.sin(a)); tube(t+'bar%d'%i,(*c,-.056),(*c,.044),.0038,g,X=X)
def decoy_r(X=None):
    X=X or M(); t='Parrot_'; can(t,X,paint('#3b3f42','#24282a'),'#c88a1c',-.050,.044,.0275,0)
    for i in range(6): a=i*math.pi/3+.3; bx(t+'slot%d'%i,(.003,.012,.034),(.0268*math.cos(a),.0268*math.sin(a),-.022),flat('#060606',.9),X@M.Rotation(0,4,'Z'),.001,rot=(0,0,a))
RITEMS.update(bulkhead=bulkhead_r,smoke=smoke_r,flash=flash_r,decoy=decoy_r)
def beret(m,col,col2):
    """soft felt cap: leather band, crown falling to the character's right, spiral storm badge over the left eye"""
    e=m.eye['l']; cy=e[1]+.088; z0=e[2]+.052; felt=fabric(col,col2,fold=.55); n=56; vs=[];fs=[]
    prof_=[(1.0,0.,0.),(1.02,.016,0.),(1.10,.034,.10),(1.24,.052,.35),(1.30,.066,.62),(1.18,.080,.85),(.85,.090,1.),(.45,.094,1.),(.02,.095,1.)]
    for r,h,k in prof_:
        for i in range(n):
            a=2*math.pi*i/n; x=.0915*r*math.sin(a); y=-.1125*r*math.cos(a); side=max(0,-x/.10); lift=max(0,x/.10); wr=.004*math.sin(a*5+1)*k*(r>.5)
            vs.append((x-.030*k, cy+y+.010*k, z0+.020*(y/-.10)*0+h*(1+.10*lift)-.052*k*side**1.3+wr))
    for j in range(len(prof_)-1):
        for i in range(n): fs.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    me=bpy.data.meshes.new('beret'); me.from_pydata(vs,[],fs); o=_o('Head_beret',me,felt); s=o.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=2
    ring=[V((.0925*math.sin(2*math.pi*i/40),cy-.1137*math.cos(2*math.pi*i/40),z0+.003)) for i in range(41)]
    strap('Beret_band',ring,.014,leather('#15110f'),.004,[V((math.sin(2*math.pi*(i+.5)/40),-math.cos(2*math.pi*(i+.5)/40),0)) for i in range(40)])
    a=math.radians(27); c=V((.0950*math.sin(a),cy-.1165*math.cos(a),z0+.034)); X=frame(c,(math.sin(a),-math.cos(a),.22),(0,0,1)); gold=flat('#c08a2c',.28,.95)
    tube('Badge_disc',(0,0,-.002),(0,0,.0035),.0165,flat('#14282c',.35,.4),X=X); tube('Badge_eye',(0,0,.003),(0,0,.0065),.0034,gold,X=X)
    for k in range(3):
        pr=None
        for i in range(11): t=i/10; an=k*2*math.pi/3+t*2.3; rr=.0055+.0095*t; q=V((rr*math.cos(an),rr*math.sin(an),.0045)); pr and limb('Badge_arm',pr,q,.0016*(1.1-t*.6),.0016*(1-t*.6),gold,X=X,seg=8); pr=q
def drop(names):
    for o in list(bpy.data.objects):
        if any(o.name.startswith(k) for k in names): bpy.data.objects.remove(o)
if __name__=='__main__':
  for team,col,col2,w in(('ember','#33486b','#1f2d47','ironhorn'),('reef','#1c5f5a','#123c3a','swiftlet')):
      rscene(); m=Man(); dress(m,team); kill=['Head_hood'] if team=='ember' else ['Head_helmet','Helmet_','Comms_','Head_visor','Visor_']
      m.gear=[(o,b) for o,b in m.gear if not any(o.name.startswith(k) for k in kill)]; drop(kill); m.rigid('head',lambda:beret(m,col,col2))
      hold(m,w,(-.075,-.315,1.235),(.74,-.58,-.30),fore=.27 if team=='ember' else .165,hd=(2,0,-14)); studio(); cam((-.30,-1.9,1.60),(.02,-.10,1.50),82); render(A+f'r_beret_{team}.png',*((600,600) if Q else (1400,1400)),True,18 if Q else 48); print('OK beret',team,flush=True)
  for n,f in(('bulkhead',bulkhead_r),('fogbank',fogbank_r)):
      rscene(); world((.30,.34,.36),.5); f(); bpy.context.view_layer.update(); pts=[o.matrix_world@V(c) for o in bpy.data.objects if o.type=='MESH' for c in o.bound_box]; lo=V([min(p[i] for p in pts) for i in range(3)]); hi=V([max(p[i] for p in pts) for i in range(3)]); c=(lo+hi)/2; k=.4 if n=='fogbank' else (hi.y-lo.y)/.7
      if n=='fogbank': cam(c+V((1,-.7,.3)),c,60,.33)
      else: cam(c+V((1.2,-.30,.20)),c,60,(hi.y-lo.y)*1.08)
      light(c+V((.9,-.5,1.2))*k,c,26*k*k,.5*k,(1,.94,.86)); light(c+V((-.7,.3,1.0))*k,c,26*k*k,.35*k,(.75,.92,1)); light(c+V((1.1,.9,.05))*k,c,9*k*k,.3*k,(1,.75,.45)); light(c+V((.8,-1.0,-.3))*k,c,5*k*k,1.*k)
      render(A+f'r_{n}.png',*((800,400) if Q else (1600,800)),True,18 if Q else 48); print('OK',n,flush=True)
