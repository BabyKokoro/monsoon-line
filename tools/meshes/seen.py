"""Finds the triangles of a model that nobody can ever see: they lie inside other pieces. Writes one byte for each triangle (1: seen).
From several points of a triangle, lines go out in all directions. If every one of them is stopped by the same moving part, it is hidden.
Arms are tried with bent wrists, elbows and fingers, so nothing goes missing when they move.
Usage: python3 tools/meshes/seen.py <in.glb> <out.bin>"""
import json,struct,sys,numpy as np,bpy   # bpy brings mathutils
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
RAYS=40; SPOTS=np.array([(1/3,1/3,1/3),(.9,.05,.05),(.05,.9,.05),(.05,.05,.9),(.48,.48,.04),(.04,.48,.48),(.48,.04,.48)])
b=open(sys.argv[1],'rb').read(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); D=b[28+L:]
def read(i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]; t=np.dtype({5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]); o=v.get('byteOffset',0)+a.get('byteOffset',0); s=v.get('byteStride',0) or k*t.itemsize
    q=np.lib.stride_tricks.as_strided(np.frombuffer(D,'u1',offset=o,count=s*(a['count']-1)+k*t.itemsize),(a['count'],k*t.itemsize),(s,1)); return np.ascontiguousarray(q).view(t).reshape(a['count'],k)
def turn(ax,deg): a=np.radians(deg); ax=np.asarray(ax,float); ax/=np.linalg.norm(ax); K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]); T=np.eye(4); T[:3,:3]=np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K; return T
def poses(p):
    """the points of a skinned mesh at rest and in bent poses"""
    P=read(p['attributes']['POSITION']); yield P
    if 'JOINTS_0' not in p['attributes']: return
    S=j['skins'][0]; J=S['joints']; I=read(S['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).astype(float); B=np.linalg.inv(I); up={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}; name=[j['nodes'][n]['name'] for n in J]; W=read(p['attributes']['WEIGHTS_0']).astype(float); W/=W.sum(1)[:,None]; G=read(p['attributes']['JOINTS_0']); H=np.c_[P,np.ones(len(P))]
    # bends are given around the bone's own x, y and z
    for hand,elbow,finger in(((45,0,0),0,20),((-45,0,0),40,60),((0,0,40),70,85),((0,0,-40),90,-8),((0,50,0),20,45),((0,-50,0),60,0)):
        M={}
        def made(n):
            if n in M: return M[n]
            i=J.index(n); q=np.eye(4); k=name[i]
            if k.startswith('hand_'): q=turn((1,0,0),hand[0])@turn((0,1,0),hand[1])@turn((0,0,1),hand[2])
            elif k.startswith('lowerarm_'): q=turn((1,0,0),elbow)
            elif k[:-5] in('index','middle','ring','pinky') or k[:-5]=='thumb': q=turn((1,0,0),finger*(.4 if k.startswith('thumb') else 1))
            loc=(np.linalg.inv(B[J.index(up[n])])@B[i] if up.get(n) in J else B[i]); M[n]=(made(up[n]) if up.get(n) in J else np.eye(4))@loc@q; return M[n]
        A=np.array([made(n)@I[i] for i,n in enumerate(J)]); yield np.einsum('nk,nkij,nj->ni',W,A[G],H)[:,:3]
rng=np.random.default_rng(1); R=rng.normal(size=(RAYS,3)); R/=np.linalg.norm(R,axis=1)[:,None]; out=[]
for m in j['meshes']:
    for p in m['primitives']:
        F=read(p['indices']).reshape(-1,3).astype(int); seen=np.zeros(len(F),bool)
        for P in poses(p):
            T=BVHTree.FromPolygons([V(x) for x in P],F.tolist()); A=P[F]; N=np.cross(A[:,1]-A[:,0],A[:,2]-A[:,0]); N/=np.linalg.norm(N,axis=1)[:,None]+1e-20
            for i in np.nonzero(~seen)[0]:
                n=N[i]
                for s in SPOTS:
                    q=V(s@A[i]+n*2e-5)
                    if any(T.ray_cast(q,V(d if d@n>0 else -d))[0] is None for d in R): seen[i]=True; break
        out.append(seen); print(f"  {m['name']}: {len(F)} triangles, {int((~seen).sum())} can never be seen",flush=True)
open(sys.argv[2],'wb').write(np.concatenate(out).astype('u1').tobytes())
