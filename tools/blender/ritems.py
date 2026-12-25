from real import *
import sys
Q='-q' in sys.argv; want=[a for a in sys.argv[1:] if a!='-q']
for n,f in RITEMS.items():
    if want and n not in want: continue
    rscene(); world((.30,.34,.36),.5); f(); bpy.context.view_layer.update()
    pts=[o.matrix_world@V(c) for o in bpy.data.objects if o.type=='MESH' and not o.hide_render for c in o.bound_box]
    lo=V([min(p[i] for p in pts) for i in range(3)]); hi=V([max(p[i] for p in pts) for i in range(3)]); c=(lo+hi)/2; L=max(hi.y-lo.y,(hi.z-lo.z)*2); k=L/.7
    if n=='charge': cam(c+V((.30,-.62,.72)),c,60,.45); k=.6
    elif n=='grenade': cam(c+V((1,-.7,.3)),c,60,.30); k=.4
    else: cam(c+V((1.2 if n!='heron' else -1.2,-.30,.20)),c,60,L*1.08)
    sx=1 if n not in('heron',) else -1
    light(c+V((sx*.9,-.5,1.2))*k,c,26*k*k,.5*k,(1,.94,.86)); light(c+V((-sx*.7,.3,1.0))*k,c,26*k*k,.35*k,(.75,.92,1)); light(c+V((sx*1.1,.9,.05))*k,c,9*k*k,.3*k,(1,.75,.45)); light(c+V((sx*.8,-1.0,-.3))*k,c,5*k*k,1.*k)
    render(('/tmp/q_' if Q else ART)+f'r_{n}.png',*((800,400) if Q else (1600,800)),True,20 if Q else 44)
    if not Q: bpy.ops.wm.save_as_mainfile(filepath=OUT+f'weapon_{n}.blend')
    print('OK',n,flush=True)
