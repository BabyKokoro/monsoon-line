"""Prints the camouflage of the Reef uniform on the sleeves that the player sees. The pattern lies in space, so it runs on over the seams.
Usage: python3 tools/textures/sleeve_camo.py        (once, right after tools/blender/export_hands.py)"""
import cv2,json,struct,pathlib,numpy as np
from scipy.ndimage import map_coordinates,gaussian_filter
A=pathlib.Path(__file__).parents[2]/'game/assets'; b=(A/'hands.glb').read_bytes(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L])
def acc(i): a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; n={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']]; t={5126:np.float32,5123:np.uint16,5125:np.uint32}[a['componentType']]; return np.frombuffer(b,t,a['count']*n,28+L+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
s=j['meshes'][0]['primitives'][0]; P,U,I=acc(s['attributes']['POSITION']),acc(s['attributes']['TEXCOORD_0']),acc(s['indices']).reshape(-1,3)
im=cv2.imread(str(A/'hands_colour.png')).astype(np.float32); N=im.shape[0]; h=im[...,0]-im[...,2]; cloth=gaussian_filter(((h>14)&(im[...,1]-im[...,2]>18)).astype(np.float32),1.2)
if cloth.mean()<.1: raise SystemExit('The sleeves are printed already')
at=np.zeros((N,N,3),np.float32)
for t in I:
    q=U[t]*N; lo=np.floor(q.min(0)).astype(int).clip(0,N-1); hi=np.ceil(q.max(0)).astype(int).clip(0,N-1); x,y=np.meshgrid(np.arange(lo[0],hi[0]+1),np.arange(lo[1],hi[1]+1)); d=(q[1,0]-q[0,0])*(q[2,1]-q[0,1])-(q[2,0]-q[0,0])*(q[1,1]-q[0,1])
    if abs(d)<1e-9: continue
    u=((x-q[0,0])*(q[2,1]-q[0,1])-(q[2,0]-q[0,0])*(y-q[0,1]))/d; v=((q[1,0]-q[0,0])*(y-q[0,1])-(x-q[0,0])*(q[1,1]-q[0,1]))/d; m=(u>-.12)&(v>-.12)&(u+v<1.12); at[y[m],x[m]]=(P[t[0]]+u[...,None]*(P[t[1]]-P[t[0]])+v[...,None]*(P[t[2]]-P[t[0]]))[m]
r=np.random.default_rng(11)
def noise(f,k): g=r.random((48,48,48)); q=at.reshape(-1,3)*f+k; return sum(w*map_coordinates(g,(q*o).T%47,order=1) for o,w in((1,.62),(2.1,.26),(4.3,.12))).reshape(N,N)
tone=lambda c:np.array([int(c[i:i+2],16) for i in(5,3,1)],np.float32); c=np.tile(tone('#3b4536'),(N,N,1))
for col,f,lim in(('#1b3230',15,.60),('#16211f',19,.655),('#5d5c49',17,.68)): a=cv2.GaussianBlur((noise(f,f)>lim).astype(np.float32),(0,0),1.1)[...,None]; c=c*(1-a)+tone(col)*a
g=im@np.array([.11,.59,.30],np.float32); g/=np.median(g[cloth>.9]); c*=np.clip(g,.55,1.6)[...,None]; k=cloth[...,None]; cv2.imwrite(str(A/'hands_colour.png'),(im*(1-k)+c*k).clip(0,255).astype(np.uint8)); print('SLEEVES PRINTED')
