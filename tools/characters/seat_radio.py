"""Luo's radio hung in the air, 7 cm in front of its pouch. Pushes the radio and its aerial into the pouch, in the finished models of Luo.
The clothes themselves are corrected in tools/blender/outfits.py (rig_), so a new bake has it right. Usage: python3 tools/characters/seat_radio.py file.glb ..."""
import json, struct, sys, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
KIND = {5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}; WIDE = dict(SCALAR=1, VEC2=2, VEC3=3, VEC4=4)
for path in sys.argv[1:]:
    d = bytearray(open(path, 'rb').read()); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20 + n]); base = 28 + n
    def view(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = np.dtype(KIND[a['componentType']]); w = WIDE[a['type']]
        return np.ndarray((a['count'], w), t, d, base + v.get('byteOffset', 0) + a.get('byteOffset', 0), (v.get('byteStride', 0) or t.itemsize * w, t.itemsize)), a
    q = max(j['meshes'], key=lambda m: j['accessors'][m['primitives'][0]['indices']]['count'])['primitives'][0]; P, a = view(q['attributes']['POSITION']); I, _ = view(q['indices']); I = I.ravel()
    key = np.unique(np.round(P.astype(float), 4), axis=0, return_inverse=True)[1].ravel(); T = key[I.reshape(-1, 3)]
    l = connected_components(coo_matrix((np.ones(len(T) * 2), (np.r_[T[:, 0], T[:, 1]], np.r_[T[:, 1], T[:, 2]])), shape=(key.max() + 1,) * 2), False)[1][key]
    loose = []; 
    for c in np.unique(l):
        s = P[l == c]; lo, hi = s.min(0), s.max(0); m = (lo + hi) / 2
        if .085 < m[0] < .13 and m[2] > .19 and 1.34 < m[1] < 1.50 and (hi - lo)[0] < .045: loose.append(c); print(path.split('/')[-1], 'piece of', len(s), 'points at', m.round(3), 'size', (hi - lo).round(3))
    pick = np.isin(l, loose); back = -.058
    for name, i in q['attributes'].items():
        if name in ('TEXCOORD_2', 'TEXCOORD_3'):
            r, _ = view(i)
            for k in range(2):
                if np.abs(r[:, k] - P[:, 2]).max() < .02: print('  rest place in', name, k); r[pick, k] += back
    P[pick, 2] += back; a['max'] = [float(x) for x in P.max(0)]; a['min'] = [float(x) for x in P.min(0)]
    s = json.dumps(j, separators=(',', ':')).encode(); s += b' ' * (-len(s) % 4); body = bytes(d[20 + n:])
    open(path, 'wb').write(d[:8] + struct.pack('<I', 20 + len(s) + len(body)) + struct.pack('<I', len(s)) + d[16:20] + s + body); print('  moved', int(pick.sum()), 'points')
