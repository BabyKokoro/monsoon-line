"""Backdrop for the recoil range: an original training pier at dusk. Camera at eye height looks along -Y, 84 degrees wide."""
from real import *
Q='-q' in sys.argv; s=rscene(); random.seed(4)
def b(n,x0,x1,y0,y1,z0,z1,m,bev=.03,**k): return box(n,(x1-x0,y1-y0,z1-z0),((x0+x1)/2,(y0+y1)/2,(z0+z1)/2),m,bev=bev,seg=1,**k)
plank=w_wet('planks'); brick=w_brick('YZ'); brickX=w_brick('XZ'); roof=w_corr('#4a4038','Y'); rust=w_rust('#6b2f1a',.44); teal=w_rust('#23484a',.5); wd=w_wood(); lamp=flat('#ffb45a',.4,0.,26.); sack=w_cloth('#8a7048','#5a4729',60.); yel=w_rust('#9a6a18',.5)
b('Floor',-7,7,-58,6,-.2,0,plank); b('Sea',-300,300,-400,-58.2,-1.7,-1.5,w_sea()); b('SeaR',7.2,300,-400,40,-1.7,-1.5,w_sea())
b('Wall',-7.4,-7,-50,6,0,4.6,brick); b('Eave',-7.6,-5.4,-50,6,4.5,4.65,roof,rot=(0,.16,0))
for i in range(9):
    y=1-i*6.; b('Pilaster',-7.05,-6.75,y-.25,y+.25,0,4.5,brick); b('Win',-7.02,-6.96,y-3.9,y-2.2,1.7,3.0,flat('#ff9c3e',.4,0.,3.),bev=0); b('Bar',-6.97,-6.92,y-3.08,y-3.02,1.7,3.0,flat('#0b0b0b',.9),bev=0); b('BarH',-6.97,-6.92,y-3.9,y-2.2,2.32,2.38,flat('#0b0b0b',.9),bev=0); ball('Lamp',(-6.3,y,3.7),(.13,.13,.18),lamp)
    d=bpy.data.lights.new('p','POINT'); d.energy=150; d.color=(1,.66,.28); d.shadow_soft_size=.2; o=bpy.data.objects.new('p',d); s.collection.objects.link(o); o.location=(-5.9,y,3.5)
for i in range(18): y=5-i*3.6; tube('Post',(6.7,y,-1.5),(6.7,y,1.05),.09,wd)
for z in(.55,1.0): b('Rail',6.64,6.76,-58,6,z-.04,z+.04,wd,bev=.01)
for d in(8,25,45): b('Line',-6.9,6.5,-d-.06,-d+.06,.001,.008,yel,bev=0)
def barrel(x,y,m): tube('Barrel',(x,y,0),(x,y,.88),.29,m); [tube('Ring',(x,y,h-.012),(x,y,h+.012),.302,m) for h in(.03,.30,.58,.85)]
for x,y,m in((-5.9,-5.2,rust),(-5.3,-5.0,teal),(5.6,-11.5,rust),(5.9,-12.2,rust),(-5.8,-17,teal),(5.5,-30,rust),(-5.6,-38,rust)): barrel(x,y,m)
for x,y in((-5.2,-11),(5.0,-19),(-5,-29)):
    for k in range(3):
        for i in range(3-k): box('Sack',(.78,.46,.27),(x+(i+k*.5)*.74-.7,y,.13+k*.23),sack,rot=(0,0,random.uniform(-.1,.1)),bev=.12,seg=4)
for x0 in(-4.5,.3): b('Butt',x0,x0+4.2,-55.6,-54.4,0,2.8,wd)
b('ButtMid',-6.9,6.5,-57,-56,0,3.4,brickX)
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; nt=w.node_tree; bg=nt.nodes['Background']; bg.inputs[1].default_value=.85
tc=nt.nodes.new('ShaderNodeTexCoord'); sp=nt.nodes.new('ShaderNodeSeparateXYZ'); cr=nt.nodes.new('ShaderNodeValToRGB'); nt.links.new(tc.outputs['Generated'],sp.inputs[0]); nt.links.new(sp.outputs[2],cr.inputs[0]); nt.links.new(cr.outputs[0],bg.inputs[0])
e=cr.color_ramp.elements; e[0].position=0; e[0].color=(1.0,.36,.09,1); e[1].position=.55; e[1].color=(.02,.07,.11,1); m=e.new(.14); m.color=(.55,.24,.16,1); m=e.new(.28); m.color=(.10,.20,.25,1)
light((60,-70,18),(0,-20,0),26000,12,(1,.50,.22)); light((0,8,6),(0,-15,0),900,5,(.6,.78,.9))
c=cam((0,0,1.69),(0,-10,1.69),20); c.data.sensor_width=36; c.data.lens=18/math.tan(math.radians(42))
render('/tmp/q_range.png' if Q else ART+'r_range.png',*((960,540) if Q else (2560,1440)),False,16 if Q else 40); print('OK range')
