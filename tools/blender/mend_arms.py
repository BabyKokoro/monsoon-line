"""Mends the arms of a finished character file. Pictures and everything else stay as they are, so nothing has to be baked again.
1. The end of the sleeve lies close to the wrist. It was a ring of 5 cm around a wrist of 2.6 cm and looked hollow.
2. No point of one arm hangs on a bone of the other. The strap of the left glove was tied to the right index finger, because both
   hands are close together on the rifle in the resting pose. With the arms apart it was drawn out into a long black splinter.
Usage: python3 mend_arms.py starters/char_reef char_ember      (names seen from game/assets; run it once, after export_people.py and add_rest.py,
and after far_model.py for the far copies, where only the second mending is needed)"""
import json,struct,sys,pathlib,numpy as np
A=pathlib.Path(__file__).parents[2]/'game/assets'; UNIFORM=1; WRIST=.0275; EDGE=.0045   # radius that the inside of the cuff gets, and of the thickness
ARM=('hand','lowerarm','upperarm','index','middle','ring','pinky','thumb'); KIND={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}; WIDE=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
smooth=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
for n in sys.argv[1:]:
    p=A/f'{n}.glb'; b=p.read_bytes(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); D=bytearray(b[28+L:])
    def view(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; t=np.dtype(KIND[a['componentType']]); k=WIDE[a['type']]; assert v.get('byteStride',k*t.itemsize)==k*t.itemsize
        return np.frombuffer(D,t,count=a['count']*k,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],k)
    mesh=next(m for m in j['meshes'] if m['name'].startswith(('char_','far_'))); node=next(q for q in j['nodes'] if q.get('mesh')==j['meshes'].index(mesh)); at=mesh['primitives'][0]['attributes']
    skin=j['skins'][node['skin']]; names=[j['nodes'][i]['name'] for i in skin['joints']]; bind=np.linalg.inv(view(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float)); home=lambda k:bind[names.index(k)][:3,3]
    P=view(at['POSITION']); N=view(at['NORMAL']); G=view(at['JOINTS_0']); W=view(at['WEIGHTS_0']); assert W.dtype.kind=='f'
    side=np.array([(1 if q.endswith('_l') else -1) if q.split('_')[0] in ARM else 0 for q in names]); s=side[G]; mine=np.sign((s*W).sum(1)); wrong=(s*mine[:,None]<0)&(W>0)
    W[wrong]=0; W/=W.sum(1)[:,None]; print(n,int(wrong.any(1).sum()),'points let go of the other hand',end=', ')
    if 'TEXCOORD_1' in at:
        part=(view(at['TEXCOORD_1'])[:,0]*32).astype(int); moved=0
        for k,q in(('l',1),('r',-1)):
            a,h=home('lowerarm_'+k),home('hand_'+k); d=h-a; far=np.linalg.norm(d); d/=far; t=(P-a)@d-far; flat=(P-a)-((P-a)@d)[:,None]*d; r=np.linalg.norm(flat,axis=1)
            low=((G==names.index('lowerarm_'+k))*W).sum(1)+((G==names.index('hand_'+k))*W).sum(1); on=(part==UNIFORM)&(low>.5)&(t>-.15)&(t<.02)&(r<.09)
            inner=np.percentile(r[on&(t>-.045)],4)
            if inner<WRIST+.006: print('sleeve',k,'is close already',end=', '); continue
            # The inside goes to the wrist, the thickness of the cloth stays; further up the forearm the change fades out.
            f=smooth(-.150,-.050,t)
            goal=WRIST+np.clip((r-inner)*(EDGE/.010),0,.009); goal=r+(goal-r)*f; new=P.copy(); new[on]=(P-flat+flat*(goal/np.maximum(r,1e-6))[:,None])[on]
            # the way the surface looks turns with it: up the arm the sleeve now widens
            e=.002; tilt=((WRIST-inner)*(smooth(-.150,-.050,t+e)-smooth(-.150,-.050,t-e))/(2*e)); m=N-tilt[:,None]*(N*flat/np.maximum(r,1e-6)[:,None]).sum(1)[:,None]*d; N[on]=(m/np.linalg.norm(m,axis=1)[:,None])[on].astype('<f4'); P[on]=new[on]; moved+=int(on.sum())
        if 'TEXCOORD_2' in at: view(at['TEXCOORD_2'])[:]=P[:,:2]; view(at['TEXCOORD_3'])[:,0]=P[:,2]
        a=j['accessors'][at['POSITION']]; a['min'],a['max']=[[float(x) for x in f(0)] for f in(P.min,P.max)]; print('sleeves of',moved,'points close to the wrist',end='')
    t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4); p.write_bytes(struct.pack('<III',0x46546C67,2,28+len(t)+len(D))+struct.pack('<II',len(t),0x4E4F534A)+t+struct.pack('<II',len(D),0x004E4942)+D); print()
