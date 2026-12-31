"""Straight sleeves and level shoulders for arms that hang down. The cloth was laid over bent arms, as with a rifle. Hanging, the sleeve pinched above
the elbow and bulged below it, so that a straight bone looked winding, and the left shoulder lay up to 2 cm lower and wider than the right one.
The new shape is worked out with the arms down (hang.json: how every bone lies then, from Hold.take with empty hands) and carried back.
Nothing moves further than 3.4 cm. python3 tools/characters/sleeves.py            every character in game/assets (doing it twice changes nothing)
python3 tools/characters/sleeves.py check      how even the sleeves are"""
import json,pathlib,struct,sys
import numpy as np
import limbs
UNIFORM=1; PADS=7; BADGES=9; HANG=json.loads(pathlib.Path(__file__).with_name('hang.json').read_text()); MOST=.022; ALL=.034
WIDTH=((0,.064),(.10,.0635),(.18,.059),(.264,.0545),(.33,.0505),(.39,.045),(.44,.038),(.49,.0315),(.56,.030))   # metres down the arm from the shoulder, half the width of the sleeve
smooth=limbs.smooth
def pose(m): return HANG['reef' if 'reef' in m.path.name else 'ember']
def bones(m): T=np.array([np.array(pose(m)[b]).reshape(3,4) for b in m.bones]); return np.einsum('vb,bij->vij',m.w,T)
def hung(m,M): return np.einsum('vij,vj->vi',M,np.c_[m.pos,np.ones(len(m.pos))])
def joint(m,b): T=np.array(pose(m)[b]).reshape(3,4); return T[:,:3]@m.at[b]+T[:,3]
def along(m,H,k):
    """how far down the arm, and what is left to the side of it"""
    S,E,W=(joint(m,b+k) for b in('upperarm_','lowerarm_','hand_')); L=np.linalg.norm(E-S); u=(E-S)/L; v=(W-E)/np.linalg.norm(W-E); a=(H-S)@u; b=(H-E)@v; low=b>0; t=np.where(low,L+b,a); return t,np.where(low[:,None],H-E-b[:,None]*v,H-S-a[:,None]*u),u
def field(m):
    """for every place of the uniform, how it has to move with the arms down"""
    from scipy.spatial import cKDTree
    M=bones(m); H=hung(m,M); on=np.where(m.part==UNIFORM)[0]; X=H[on]; move=np.zeros_like(X); arm={k:sum(m.w[on][:,m.bones.index(b+k)] for b in('upperarm_','lowerarm_','hand_')) for k in 'lr'}
    # the shoulders: the left one goes to the shape of the right one
    q=cKDTree(X*np.array([-1,1,1])); far,near=q.query(X,k=24); f=np.exp(-(far/.018)**2)+1e-9; other=((X*np.array([-1,1,1]))[near]*f[...,None]).sum(1)/f.sum(1)[:,None]; far,near=cKDTree(X).query(X,k=24); f=np.exp(-(far/.018)**2)+1e-9; own=(X[near]*f[...,None]).sum(1)/f.sum(1)[:,None]
    here=smooth(.135,.185,np.abs(X[:,0]))*smooth(1.20,1.30,X[:,1]); move+=(other-own)*(here*np.where(X[:,0]>0,.80,.20))[:,None]
    # the sleeve: a tube that narrows evenly, folds and all
    for k,s in(('l',1),('r',-1)):
        t,side,u=along(m,X+move,k); r=np.linalg.norm(side,axis=1); a=arm[k]>.5; good=a&(r<.13)&(t>-.02); ax=np.array([s,0.,0.])-u*(u[0]*s); ax/=np.linalg.norm(ax); az=np.cross(u,ax); th=np.arctan2(side@az,side@ax); i=np.where(good)[0]
        dt=(t[i][:,None]-t[i])/.022; da=np.angle(np.exp(1j*(th[i][:,None]-th[i])))/.75; w=np.exp(-dt**2-da**2); mean=(w*r[i]).sum(1)/w.sum(1); goal=np.interp(t[i],*zip(*WIDTH)); fade=smooth(.05,.13,t[i])*(1-smooth(.50,.54,t[i])); new=r[i]*goal/mean; new=r[i]+(new-r[i])*fade
        move[i]+=side[i]/np.maximum(r[i],1e-6)[:,None]*(new-r[i])[:,None]
    far,near=cKDTree(X).query(X,k=8); f=np.exp(-(far/.010)**2)+1e-9; move=(move[near]*f[...,None]).sum(1)/f.sum(1)[:,None]
    n=np.linalg.norm(move,axis=1); return X,move*np.minimum(1,MOST/np.maximum(n,1e-9))[:,None]
def carry(m,X,move):
    """moves every place of a model with the cloth beneath it"""
    from scipy.spatial import cKDTree
    M=bones(m); H=hung(m,M); d,i=cKDTree(X).query(H,k=6); f=np.exp(-(d/.012)**2)+1e-12; go=(move[i]*f[...,None]).sum(1)/f.sum(1)[:,None]*(1-smooth(.02,.045,d[:,0]))[:,None]
    sleeve=np.clip(2.5*sum(m.w[:,m.bones.index(b+k)] for b in('upperarm_','lowerarm_') for k in 'lr'),0,1); go*=(sleeve if m.part is None else np.where(m.part==UNIFORM,1,sleeve))[:,None]   # a pouch of the vest does not follow the arm beside it
    hand=sum(m.w[:,j] for j,b in enumerate(m.bones) if b.split('_')[0] in('hand','index','middle','ring','pinky','thumb','head','neck')); go*=(1-np.clip(hand,0,1))[:,None]
    back=np.einsum('vij,vj->vi',np.linalg.inv(M[:,:,:3]),go)
    for k in 'lr':   # the badge and the elbow pad go as one piece and keep their shape
        for kind in(BADGES,PADS):
            one=np.where((m.part==kind)&(m.w[:,m.bones.index('upperarm_'+k)]+m.w[:,m.bones.index('lowerarm_'+k)]>.5))[0] if m.part is not None else []
            if len(one): back[one]=back[one].mean(0)
    step=m.pos+back-m.first; n=np.linalg.norm(step,axis=1); m.pos=(m.first+step*np.minimum(1,ALL/np.maximum(n,1e-9))[:,None]).astype(np.float32)
def done(m): return m.j['asset'].get('extras',{}).get('sleeves')==1
def save(m):
    m.put(m.a['POSITION'],m.pos); m.j['asset'].setdefault('extras',{})['sleeves']=1; data=bytes(m.raw[m.start:]); t=json.dumps(m.j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4)
    m.path.write_bytes(struct.pack('<III',0x46546C67,2,28+len(t)+len(data))+struct.pack('<II',len(t),0x4E4F534A)+t+struct.pack('<II',len(data),0x004E4942)+data)
def main(args):
    bad=[]
    for far in sorted(limbs.GAME.glob('**/char_*_far.glb')):
        near=limbs.Model(far.with_name(far.name.replace('_far',''))); away=limbs.Model(far); name=str(near.path.relative_to(limbs.GAME))
        if args==['check']: bad+=[] if done(near) and done(away) else [name]; continue
        if done(near): continue
        near.first=near.pos.copy(); away.first=away.pos.copy()
        for turn in range(3):
            X,move=field(near); [carry(m,X,move) for m in(near,away)]
        save(near); save(away); print('EVEN',name)
    if args==['check']: print(('FAIL ' if bad else 'PASS ')+'the sleeves are straight when the arms hang down',*bad); sys.exit(1 if bad else 0)
if __name__=='__main__': main(sys.argv[1:])
