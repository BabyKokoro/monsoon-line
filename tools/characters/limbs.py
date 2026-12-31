"""Boots and knee pads that go along with the leg. Both used to hang on one bone each: the shaft of a boot stood apart from a bent leg, and a pad
stood off a bent knee. This changes only the weights in the files that are in the game; the finished characters in characters/ stay as they are.
python3 tools/characters/limbs.py            mends every character in game/assets (doing it twice changes nothing)
python3 tools/characters/limbs.py check      says whether every one is mended"""
import json,pathlib,struct,sys
import numpy as np
GAME=pathlib.Path(__file__).resolve().parents[2]/'game'/'assets'; KIND={5121:np.uint8,5123:np.uint16,5126:np.float32}; WIDE={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
smooth=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
class Model:
    def __init__(s,path):
        s.path=path; s.raw=bytearray(path.read_bytes()); n=struct.unpack('<I',s.raw[12:16])[0]; s.j=json.loads(s.raw[20:20+n]); s.start=28+n
        s.bones=[s.j['nodes'][i]['name'] for i in s.j['skins'][0]['joints']]; bind=s.read(s.j['skins'][0]['inverseBindMatrices']); s.at={b:np.linalg.inv(m.reshape(4,4).T)[:3,3] for b,m in zip(s.bones,bind)}
        s.a=next(m for m in s.j['meshes'] if 'char_' in m['name'])['primitives'][0]['attributes']; s.pos=s.read(s.a['POSITION']); s.joint=s.read(s.a['JOINTS_0']); w=s.read(s.a['WEIGHTS_0']); s.w=np.zeros((len(w),len(s.bones)),np.float32)
        for k in range(4): np.add.at(s.w,(np.arange(len(w)),s.joint[:,k]),w[:,k])
        s.part=np.round(s.read(s.a['TEXCOORD_1'])[:,0]*32-.5).astype(int) if 'TEXCOORD_1' in s.a else None
    def view(s,i): a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; t=KIND[a['componentType']]; k=WIDE[a['type']]; assert v.get('byteStride') in(None,k*np.dtype(t).itemsize); return s.start+v.get('byteOffset',0)+a.get('byteOffset',0),a['count'],k,t
    def read(s,i): o,n,k,t=s.view(i); return np.frombuffer(bytes(s.raw[o:o+n*k*np.dtype(t).itemsize]),t).reshape(n,k).copy()
    def put(s,i,v): o,n,k,t=s.view(i); d=v.astype(t).tobytes(); s.raw[o:o+len(d)]=d
    def save(s):
        top=np.argsort(-s.w,1)[:,:4]; w=np.take_along_axis(s.w,top,1); w=np.where(w<1e-4,0,w); top=np.where(w==0,0,top); s.put(s.a['JOINTS_0'],top); s.put(s.a['WEIGHTS_0'],w/w.sum(1,keepdims=True)); s.path.write_bytes(s.raw)
def rigid(m,k): return m.w[:,m.bones.index('foot_'+k)]>.99
def mended(m): return all(m.w[:,m.bones.index('ball_'+k)].max()>.5 for k in 'lr')
def mend(m,cloth):
    """cloth: the detailed model of the same character, whose trousers the pads follow"""
    from scipy.spatial import cKDTree
    trousers=cloth.part==2; pool=cKDTree(cloth.pos[trousers]); there=cloth.w[trousers]
    for k in 'lr':
        foot,calf,thigh,ball=(m.bones.index(b+k) for b in('foot_','calf_','thigh_','ball_')); y=m.pos[:,1]; z=m.pos[:,2]; boot=rigid(m,k); knee=m.at['calf_'+k][1]
        up=m.w[:,foot]*smooth(.085,.165,y); m.w[:,calf]+=up; m.w[:,foot]-=up                              # the shaft belongs to the leg
        toe=np.where(boot,smooth(m.at['ball_'+k][2]-.022,m.at['ball_'+k][2]+.022,z),0)*m.w[:,foot]; m.w[:,ball]+=toe; m.w[:,foot]-=toe   # and the toes bend
        side=np.abs(y-knee)<.13; pad=np.where(side&((m.w[:,calf]>.99)|(m.w[:,thigh]>.99))&(m.part!=2 if m.part is not None else True))[0]
        far,near=pool.query(m.pos[pad],k=48); f=np.exp(-((far-far[:,:1])/.022)**2)   # evenly, or the pad would crumple with every fold of the cloth
        m.w[pad]=(there[near]*f[...,None]).sum(1)/f.sum(1)[:,None]
def main(args):
    bad=[]
    for far in sorted(GAME.glob('**/char_*_far.glb')):
        near=far.with_name(far.name.replace('_far','')); pair=[Model(near),Model(far)]
        if args==['check']: bad+=[str(m.path.relative_to(GAME)) for m in pair if not mended(m)]; continue
        cloth=Model(near)
        for m in pair:
            if not mended(m): mend(m,cloth); m.save(); print('MENDED',m.path.relative_to(GAME))
    if args==['check']: print(('FAIL ' if bad else 'PASS ')+'boots and knee pads go along with the leg',*bad); sys.exit(1 if bad else 0)
if __name__=='__main__': main(sys.argv[1:])
