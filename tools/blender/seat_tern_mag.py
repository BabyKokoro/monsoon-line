"""The magazine of the Glock 17 hung a finger's width below the grip and was turned against it. This turns it into line with the grip and pushes it home,
in game/assets/view_tern.glb. Doing it twice changes nothing. Usage: python3 tools/blender/seat_tern_mag.py"""
import json,math,pathlib,struct
import numpy as np
F=pathlib.Path(__file__).resolve().parents[2]/'game'/'assets'/'view_tern.glb'; META=F.with_name('viewmodels.json')
raw=bytearray(F.read_bytes()); n=struct.unpack('<I',raw[12:16])[0]; J=json.loads(raw[20:20+n]); start=28+n
def view(i):
    a=J['accessors'][i]; v=J['bufferViews'][a['bufferView']]; o=start+v.get('byteOffset',0)+a.get('byteOffset',0); s=v.get('byteStride',12); return a,[o+k*s for k in range(a['count'])]
def read(i): a,at=view(i); return np.array([struct.unpack_from('<3f',raw,o) for o in at])
def put(i,v):
    a,at=view(i); [struct.pack_into('<3f',raw,o,*map(float,p)) for o,p in zip(at,v)]
    if 'min' in a: a['min']=[float(x) for x in np.float32(v).min(0)]; a['max']=[float(x) for x in np.float32(v).max(0)]
part={m['name'].split('.')[0]:m['primitives'][0]['attributes'] for m in J['meshes']}; node={x['name']:J['meshes'][x['mesh']]['primitives'][0]['attributes'] for x in J['nodes'] if 'mesh' in x}
if J['asset'].get('extras',{}).get('seated'): print('SEATED before'); raise SystemExit
meta=json.loads(META.read_text()); fwd=np.array(meta['tern']['forward']); fwd/=np.linalg.norm(fwd); up=np.array(meta['tern']['up']); up/=np.linalg.norm(up); side=np.cross(fwd,up)
# the models are kept in the glb turned half round about the upright axis
half=np.array([-1.,1.,-1.]); f,u,s=fwd*half,up*half,side*half
P=read(node['mag']['POSITION']); N=read(node['mag']['NORMAL']); B=read(node['body']['POSITION']); flat=lambda v:np.c_[v@f,v@u]   # ahead, up
b=flat(B); low=b[b[:,1]<b[:,1].min()+.010]; lo=low[np.argsort(low[:,0])]; edge=np.polyfit(*b[(b[:,1]<b[:,1].min()+.0065)].T,1)[0]
p=flat(P); plate=p[:,1]<np.percentile(p[:,1],50); q=p[plate]; c=q.mean(0)
def turned(a): R=np.array([[math.cos(a),-math.sin(a)],[math.sin(a),math.cos(a)]]); return (p-c)@R.T+c
# the turn that makes the plate lie along the foot of the grip: its long axis by the spread of its corners
axis=lambda v:(lambda w:math.atan2(w[1],w[0]))(np.linalg.eigh(np.cov((v-v.mean(0)).T))[1][:,1]); wrap=lambda a:(a+math.pi/2)%math.pi-math.pi/2
goal=math.atan(edge); a=wrap(goal-wrap(axis(q))); t=turned(a); d=np.array([math.cos(goal),math.sin(goal)]); nrm=np.array([-d[1],d[0]]); foot=min(v@nrm for v in b[b[:,1]<b[:,1].min()+.02]); tp=t[plate]
top=np.percentile(tp@nrm,85); push=foot-top+.0012; t=t+nrm*push
print('TURN %.1f degrees, PUSH %.1f mm'%(math.degrees(a),push*1000)); new=P+np.outer(t[:,0]-p[:,0],f)+np.outer(t[:,1]-p[:,1],u); nn=flat(N); ca,sa=math.cos(a),math.sin(a); r=np.c_[nn[:,0]*ca-nn[:,1]*sa,nn[:,0]*sa+nn[:,1]*ca]
put(node['mag']['POSITION'],new); put(node['mag']['NORMAL'],N+np.outer(r[:,0]-nn[:,0],f)+np.outer(r[:,1]-nn[:,1],u))
move=(new[plate].mean(0)-P[plate].mean(0))*half; meta['tern']['mag']=[round(float(x+y),4) for x,y in zip(meta['tern']['mag'],move)]
J['asset'].setdefault('extras',{})['seated']=1; data=bytes(raw[start:]); j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
F.write_bytes(struct.pack('<III',0x46546C67,2,28+len(j)+len(data))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(data),0x004E4942)+data)
text=META.read_text(); print('MAG POINT',meta['tern']['mag'],'moved',np.round(move*1000,1),'mm; indent',text[:20].count(' '))
META.write_text(json.dumps(meta,indent=1 if '\n "' in text[:40] else 2)+('\n' if text.endswith('\n') else ''))
