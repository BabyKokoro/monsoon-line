"""Mends the arms of a finished character file. Pictures and everything else stay as they are, so nothing has to be baked again.
1. The end of the sleeve lies close to the wrist. It was a ring of 5 cm around a wrist of 2.6 cm and looked hollow.
2. The sleeve narrows evenly from the elbow to the wrist and lies around the bone. The cloth was laid over a bent arm, so it was 13 cm wide in
   the middle of the forearm, wider than the elbow, and hung to one side: a straight arm looked as if it wound.
3. The upper arm follows its own bone all around. Its inner side hung on the chest by 40 percent, 13 cm below the shoulder, because the arms
   lay against the vest while the cloth was tied to the bones. A lowered arm swelled, and the rank band was torn or drawn out.
4. No point of one arm hangs on a bone of the other. The strap of the left glove was tied to the right index finger, because both
   hands are close together on the rifle in the resting pose. With the arms apart it was drawn out into a long black splinter.
Usage: python3 mend_arms.py starters/char_reef char_ember      (names seen from game/assets; run it once, after export_people.py and add_rest.py,
and after far_model.py for the far copies, where only the fourth mending is needed)"""
import json,struct,sys,pathlib,numpy as np,scipy.sparse as sp
A=pathlib.Path(__file__).parents[2]/'game/assets'; UNIFORM,GLOVES,PADS,BADGES,BAND=1,4,7,9,10; WRIST=.0275; EDGE=.0045   # radius that the inside of the cuff gets, and of the thickness
BAND_OFF=.0065   # metres that the rank band stands off the sleeve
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
        tied=0; cloth_=np.isin(part,(UNIFORM,)); one=np.unique(np.round(P,5),axis=0,return_inverse=True)[1].ravel(); n1=one.max()+1; F=one[view(mesh['primitives'][0]['indices']).reshape(-1,3).astype(int)]; F=F[cloth_[view(mesh['primitives'][0]['indices']).reshape(-1,3)[:,0]]]
        E=np.r_[F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]; A_=sp.coo_matrix((np.ones(len(E)*2),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),shape=(n1,n1)).tocsr(); A_.data[:]=1.
        for k in 'lr':
            up,lo=names.index('upperarm_'+k),names.index('lowerarm_'+k); a=home('upperarm_'+k); d=home('lowerarm_'+k)-a; far=np.linalg.norm(d); d/=far; t=(P-a)@d; r=np.linalg.norm(P-a-t[:,None]*d,axis=1); share=(((G==up)|(G==lo))*W).sum(1)
            # Which cloth is sleeve and which is chest is told by the way it hangs together, not by how near it is: from what is surely arm
            # and what is surely chest, the answer spreads along the threads.
            x=np.full(n1,.5); arm_=cloth_&(share>.8)&(t>.03); trunk=cloth_&(share<.02)&((r>.14)|(t<-.02)); x[one[trunk]]=0.; x[one[arm_]]=1.; fixed=np.zeros(n1,bool); fixed[one[arm_|trunk]]=True; deg=np.maximum(np.asarray(A_.sum(1)).ravel(),1.)
            for _ in range(1500): y=(A_@x)/deg; x=np.where(fixed,x,y)
            cloth=cloth_&(t>.0)&(r<.16); mine_=smooth(.12,.62,x[one]); worn=(part==BAND)&(k=='r')|(part==BADGES)&(share>.3)
            free=np.where(worn,1.,np.where(cloth,smooth(.005,.060,t)*mine_,0.))
            for i in np.nonzero(free>0)[0]:   # what hung on the chest hangs on the upper arm now; a band and a badge do not even bend with the elbow
                on={}
                for g,x_ in zip(G[i].tolist(),W[i].tolist()): on[g]=on.get(g,0.)+x_
                low=0. if worn[i] else on.pop(lo,0.); on.pop(lo,None); own=on.pop(up,0.); others=sum(on.values()); tied+=others*free[i]>.01
                new=[(up,own+others*free[i]),(lo,low)]+[(g,x_*(1-free[i])) for g,x_ in on.items()]; new=sorted((q for q in new if q[1]>1e-4),key=lambda q:-q[1])[:4] or [(up,1.)]; new+=[(0,0.)]*(4-len(new))
                G[i]=[q[0] for q in new]; W[i]=np.array([q[1] for q in new])/sum(q[1] for q in new)
        print(tied,'points tied to the arm',end=', ')
        # Loose folds that hung far down from the raised arm would stand out like wings on a lowered one.
        folds=0
        for k in 'lr':
            a=home('upperarm_'+k); d=home('lowerarm_'+k)-a; far=np.linalg.norm(d); d/=far; q=P-a; t=q@d; flat=q-t[:,None]*d; r=np.linalg.norm(flat,axis=1); own=((G==names.index('upperarm_'+k))*W).sum(1); top=1.22*np.interp(t,(.0,.05,.10,.18,.263),(.105,.075,.066,.058,.052)); far_=(part==UNIFORM)&(own>.3)&(t>.02)&(t<far+.01)&(r>top)
            P[far_]=(P-flat+flat*((top+(r-top)*.12)/np.maximum(r,1e-6))[:,None])[far_].astype('<f4'); folds+=int(far_.sum())
        print(folds,'points of loose folds drawn in',end=', ')
        # The rank band is a cloth of its own: an even loop around the arm that stands off the sleeve, not a stripe that follows its folds.
        a=home('upperarm_r'); d=home('lowerarm_r')-a; d/=np.linalg.norm(d); q=P-a; t=q@d; flat=q-t[:,None]*d; r=np.linalg.norm(flat,axis=1); own=((G==names.index('upperarm_r'))*W).sum(1); u=np.cross(d,(0.,0.,1.)); u/=np.linalg.norm(u); w=np.cross(d,u); turn_=np.arctan2(flat@w,flat@u); b=part==BAND; u_band,w_band=u,w
        if b.any():
            c=(part==UNIFORM)&(own>.9)&(t>t[b].min()-.01)&(t<t[b].max()+.01)&(r<.10); f_=lambda h:np.c_[np.ones(len(h)),np.cos(h),np.sin(h),.5*np.cos(2*h),.5*np.sin(2*h)]; bins=np.linspace(-np.pi,np.pi,19); hs=[];rs=[]
            for x0,x1 in zip(bins,bins[1:]):
                z=c&(turn_>=x0)&(turn_<x1)
                if z.sum()>1: hs.append((x0+x1)/2); rs.append(min(np.percentile(r[z],70),.080))
            fit=np.linalg.lstsq(np.r_[f_(np.array(hs)),np.diag((0,0,0,.6,.6))],np.r_[rs,np.zeros(5)],rcond=None)[0]; loop=np.clip(f_(turn_[b])@fit,.058,.082)+BAND_OFF; out_=(N[b]*flat[b]).sum(1)/r[b]; same=np.unique(np.round(P[b],5),axis=0,return_inverse=True)[1].ravel(); big=np.full(same.max()+1,-9.); np.maximum.at(big,same,out_); big=big[same]; loop=np.where(big>.3,loop,np.where(big<-.3,loop-.0045,loop-.002));   # points that lie on each other stay together
            way=flat[b]/r[b][:,None]
            P[b]=(P[b]-flat[b]+way*loop[:,None]).astype('<f4'); m=np.where((out_>.3)[:,None],way,np.where((out_<-.3)[:,None],-way,N[b])); N[b]=(m/np.linalg.norm(m,axis=1)[:,None]).astype('<f4'); print('the band is a loop of %.0f to %.0f mm'%(loop.min()*1000,loop.max()*1000),end=', ')
        under=0   # no fold of the sleeve comes through the band or the badge
        for k,what in(('r',BAND),('l',BADGES)):
            a=home('upperarm_'+k); d=home('lowerarm_'+k)-a; far=np.linalg.norm(d); d/=far; q=P-a; t=q@d; flat=q-t[:,None]*d; r=np.linalg.norm(flat,axis=1); own=((G==names.index('upperarm_'+k))*W).sum(1); u=np.cross(d,(0.,0.,1.)); u/=np.linalg.norm(u); w=np.cross(d,u); turn_=np.arctan2(flat@w,flat@u)
            b=np.nonzero((part==what)&(r<.13)&(t>-.02)&(t<far))[0]
            if not len(b): continue
            lo,hi=t[b].min(),t[b].max()
            for i in np.nonzero((part==UNIFORM)&(own>.10)&(r<.13)&(t>lo-.035)&(t<hi+.035))[0]:
                side_=np.abs((turn_[b]-turn_[i]+np.pi)%(2*np.pi)-np.pi); near=b[side_<.45]
                if not len(near): continue
                z=np.exp(-(((t[near]-t[i])/.03)**2+(side_[side_<.45]/.22)**2)); hem=np.minimum((r[near]*z).sum()/z.sum(),np.percentile(r[near],35)); out_=max(0.,lo-t[i],t[i]-hi); top=hem-(.0075 if what==BAND else .006)+out_*.7
                if r[i]>top: P[i]=(P[i]-flat[i]+flat[i]*(top/r[i])).astype('<f4'); under+=1
        print(under,'points put under the band and the badge',end=', ')
        if (part==BAND).any():   # and no face between two points either
            idx=view(mesh['primitives'][0]['indices']).reshape(-1,3).astype(int); idx=idx[part[idx[:,0]]==UNIFORM]; a=home('upperarm_r'); d=home('lowerarm_r')-a; d/=np.linalg.norm(d); b=part==BAND; tb=(P[b]-a)@d; lo,hi=tb.min()-.004,tb.max()+.004; own=((G==names.index('upperarm_r'))*W).sum(1); idx=idx[own[idx].min(1)>.45]; put=0; weld=np.unique(np.round(P,5),axis=0,return_inverse=True)[1].ravel(); at_=np.argsort(weld,kind='stable'); first=np.searchsorted(weld[at_],np.arange(weld.max()+2))   # points on the same spot move together, or the cloth tears
            for _ in range(12):
                hit=set()
                for bc in((1/3,1/3,1/3),(.6,.2,.2),(.2,.6,.2),(.2,.2,.6),(.5,.5,0),(0,.5,.5),(.5,0,.5)):
                    c=np.einsum('k,nkj->nj',np.array(bc),P[idx]); q=c-a; t=q@d; flat=q-t[:,None]*d; r=np.linalg.norm(flat,axis=1); lim=np.clip(f_(np.arctan2(flat@w_band,flat@u_band))@fit,.058,.082)+BAND_OFF-.0085
                    for i in np.nonzero((t>lo)&(t<hi)&(r>lim)&(r<.13))[0]:
                        for v_ in idx[i]: hit.add((int(v_),float(lim[i]/r[i])))
                if not hit: break
                best={}
                for v_,x_ in hit: best[v_]=min(best.get(v_,1.),x_)
                spot={}
                for v_,x_ in best.items(): spot[weld[v_]]=min(spot.get(weld[v_],1.),x_)
                for g_,x_ in spot.items():
                    x_=max(.80,x_); vs=at_[first[g_]:first[g_+1]]
                    for v in vs: q=P[v]-a; t_=q@d; fl=q-t_*d; P[v]=(a+t_*d+fl*x_).astype('<f4'); put+=1
            print(put,'more by their faces',end=', ')
        if 'TEXCOORD_2' in at: view(at['TEXCOORD_2'])[:]=P[:,:2]; view(at['TEXCOORD_3'])[:,0]=P[:,2]
        a=j['accessors'][at['POSITION']]; a['min'],a['max']=[[float(x) for x in f(0)] for f in(P.min,P.max)]; print('sleeves of',moved,'points close to the wrist',end='')
    t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4); p.write_bytes(struct.pack('<III',0x46546C67,2,28+len(t)+len(D))+struct.pack('<II',len(t),0x4E4F534A)+t+struct.pack('<II',len(D),0x004E4942)+D); print()
