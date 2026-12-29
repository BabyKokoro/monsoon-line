"""Mends the arms of a finished character file. Pictures and everything else stay as they are, so nothing has to be baked again.
1. The end of the sleeve lies close to the wrist. It was a ring of 5 cm around a wrist of 2.6 cm and looked hollow.
2. The sleeve narrows evenly from the elbow to the wrist and lies around the bone. The cloth was laid over a bent arm, so it was 13 cm wide in
   the middle of the forearm, wider than the elbow, and hung to one side: a straight arm looked as if it wound.
3. No point of one arm hangs on a bone of the other. The strap of the left glove was tied to the right index finger, because both
   hands are close together on the rifle in the resting pose. With the arms apart it was drawn out into a long black splinter.
Usage: python3 mend_arms.py starters/char_reef char_ember      (names seen from game/assets; run it once, after export_people.py and add_rest.py,
and after far_model.py for the far copies, where only the third mending is needed)"""
import json,struct,sys,pathlib,numpy as np
A=pathlib.Path(__file__).parents[2]/'game/assets'; UNIFORM,GLOVES,PADS=1,4,7; WRIST=.0275; EDGE=.0045   # radius that the inside of the cuff gets, and of the thickness
ARM=('hand','lowerarm','upperarm','index','middle','ring','pinky','thumb'); KIND={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}; WIDE=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
SHAPE=dict(lowerarm=((-.05,.053),(.0,.052),(.06,.050),(.12,.044),(.17,.037),(.22,.031)),upperarm=((.10,.066),(.18,.058),(.263,.052),(.31,.051)))   # metres along the bone, half the width of the sleeve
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
        for k in 'lr':   # the strap below the right elbow had caught the vest and stood out by 7 cm
            a=home('lowerarm_'+k); d=home('hand_'+k)-a; d/=np.linalg.norm(d); q=P-a; t=q@d; flat=q-t[:,None]*d; r=np.linalg.norm(flat,axis=1); on=(part==PADS)&(((G==names.index('lowerarm_'+k))*W).sum(1)>.9)&(t>.03)&(r>.082); P[on]=(P-flat+flat*((.082+(r-.082)*.04)/np.maximum(r,1e-6))[:,None])[on].astype('<f4')
        slim=0
        for k in 'lr':
            shift=np.zeros_like(P); turn=np.zeros_like(P)
            for bone,after in(('upperarm','lowerarm'),('lowerarm','hand')):
                a=home(bone+'_'+k); d=home(after+'_'+k)-a; far=np.linalg.norm(d); d/=far; own=((G==names.index(bone+'_'+k))*W).sum(1); q=P-a; t=q@d; flat=q-t[:,None]*d; cloth=(part==UNIFORM)&(own>.35)
                u=np.cross(d,(0.,0.,1.)); u/=np.linalg.norm(u); w=np.cross(d,u); T=np.linspace(SHAPE[bone][0][0],SHAPE[bone][-1][0],25); C=[];H=[]
                for x in T:
                    near=cloth&(abs(t-np.clip(x,.0,far-.01))<.024); e=flat[near]@np.c_[u,w]; lo,hi=np.percentile(e,3,axis=0),np.percentile(e,97,axis=0); C.append((lo+hi)/2); H.append((hi-lo).mean()/2)
                blur=lambda f:np.array([np.average(f,axis=0,weights=np.exp(-((T-x)/.022)**2)) for x in T]); C=blur(np.array(C)); H=blur(np.array(H)); goal=np.interp(T,*zip(*SHAPE[bone]))
                fade=smooth(.10,.19,T) if bone=='upperarm' else 1-smooth(.19,.23,T); size=1+(np.minimum(1,goal/H)-1)*fade; C=C*fade[:,None]
                f=np.interp(t,T,size); g=(np.interp(t+.002,T,size)-np.interp(t-.002,T,size))/.004; mid=np.interp(t,T,C[:,0])[:,None]*u+np.interp(t,T,C[:,1])[:,None]*w
                on=((part!=GLOVES)&(own>.02)&(np.linalg.norm(flat,axis=1)<.13)&(t>T[0]-.03)).astype(float)*own
                shift+=on[:,None]*((flat-mid)*f[:,None]-flat); np_=N-(N@d)[:,None]*d; turn+=on[:,None]*(np_/f[:,None]+((N@d)-g*(flat*np_).sum(1)/f)[:,None]*d-N); slim+=int((on>.3).sum())
            P[:]=(P+shift).astype('<f4'); m=N+turn; N[:]=(m/np.linalg.norm(m,axis=1)[:,None]).astype('<f4')
        print(slim,'points of the arms drawn in',end=', ')
        if 'TEXCOORD_2' in at: view(at['TEXCOORD_2'])[:]=P[:,:2]; view(at['TEXCOORD_3'])[:,0]=P[:,2]
        a=j['accessors'][at['POSITION']]; a['min'],a['max']=[[float(x) for x in f(0)] for f in(P.min,P.max)]; print('sleeves of',moved,'points close to the wrist',end='')
    t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4); p.write_bytes(struct.pack('<III',0x46546C67,2,28+len(t)+len(D))+struct.pack('<II',len(t),0x4E4F534A)+t+struct.pack('<II',len(D),0x004E4942)+D); print()
