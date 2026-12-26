"""Writes the resting place of every vertex into a character file, as two extra texture coordinates.
The game needs it to keep a cut or a bullet wound on the same spot of the body while the body moves.
Usage: python3 add_rest.py char_ember char_reef      (run after the export of a character)"""
import json,struct,sys,pathlib,numpy as np
A=pathlib.Path(__file__).parents[2]/'game/assets'
for n in sys.argv[1:]:
    p=A/f'{n}.glb'; b=p.read_bytes(); L=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+L]); q=20+L; M=struct.unpack('<I',b[q:q+4])[0]; data=bytearray(b[q+8:q+8+M]); done=0
    for m in j['meshes']:
        for s in m['primitives']:
            at=s['attributes']
            if 'JOINTS_0' not in at or 'TEXCOORD_2' in at: continue
            c=j['accessors'][at['POSITION']]; v=j['bufferViews'][c['bufferView']]; o=v.get('byteOffset',0)+c.get('byteOffset',0); step=v.get('byteStride',12); k=c['count']
            P=np.array([struct.unpack_from('<3f',data,o+i*step) for i in range(k)],np.float32)
            for name,part in(('TEXCOORD_2',P[:,:2]),('TEXCOORD_3',np.c_[P[:,2],np.ones(k,np.float32)])):
                while len(data)%4: data.append(0)
                j['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=k*8,target=34962)); raw=part.astype('<f4').tobytes(); data+=raw
                j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1,componentType=5126,count=k,type='VEC2')); at[name]=len(j['accessors'])-1; done=k
    j['buffers'][0]['byteLength']=len(data); t=json.dumps(j,separators=(',',':')).encode(); t+=b' '*(-len(t)%4); data+=b'\0'*(-len(data)%4)
    p.write_bytes(struct.pack('<III',0x46546C67,2,28+len(t)+len(data))+struct.pack('<II',len(t),0x4E4F534A)+t+struct.pack('<II',len(data),0x004E4942)+data); print(n,done,'vertices')
