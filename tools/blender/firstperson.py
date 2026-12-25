"""First-person views of the original weapons, held by the shared character body."""
from human import *
Q='-q' in sys.argv; A='/tmp/q_' if Q else ART
for w,team,fore in(('ironhorn','ember',.27),('swiftlet','reef',.165),('heron','reef',.30)):
    rscene(); m=Man(); dress(m,team)
    hold(m,w,(-.125,-.375,1.505),(.035,-1,.015),fore=fore)
    for o in bpy.data.objects:
        k=o.name.split('.')[0].split('_')[0]
        if k in('Head','Eye','Iris','Pupil','Helmet','Comms','Visor','Vest','Belt','Util','Squall','Holster','Legs','Knee','Boots','Boot'): o.hide_render=True
    world((.55,.48,.45),.7); light((-1.2,.4,2.9),(-.1,-.5,1.5),70,.9,(1,.80,.58)); light((1.4,-1.0,2.2),(0,-.5,1.5),45,.8,(.55,.80,.95)); light((.1,.9,1.75),(-.1,-.5,1.5),7,.8)
    c=cam((-.02,-.02,1.690),(-.02,-1.02,1.675),20); c.data.clip_start=.02
    render(A+f'r_fp_{w}.png',*((800,450) if Q else (1600,900)),True,16 if Q else 48); print('OK',w,flush=True)
