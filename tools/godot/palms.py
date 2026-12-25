"""Finds the middle of the left glove in each first-person model. Run after tools/blender/export_viewmodels.py."""
import json, pathlib, struct
import numpy as np
A = pathlib.Path(__file__).resolve().parents[2] / 'game/assets'
meta = json.loads((A / 'viewmodels.json').read_text())
for name, m in meta.items():
    b = (A / f'view_{name}.glb').read_bytes()
    n = struct.unpack('<I', b[12:16])[0]
    j, d = json.loads(b[20:20 + n]), b[28 + n:]
    node = next(x for x in j['nodes'] if x['name'] == 'arm_l')
    a = j['accessors'][j['meshes'][node['mesh']]['primitives'][0]['attributes']['POSITION']]
    view = j['bufferViews'][a['bufferView']]
    v = np.frombuffer(d, '<f4', a['count'] * 3, view.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, 3) * [-1, 1, -1]
    wrist = np.array(m['wrist_l'])
    elbow = v[np.argmax(np.linalg.norm(v - wrist, axis=1))]
    along = (wrist - elbow) / np.linalg.norm(wrist - elbow)
    m['palm_l'] = [round(float(x), 4) for x in v[(v - wrist) @ along > 0.03].mean(0)]
(A / 'viewmodels.json').write_text(json.dumps(meta, indent=1))
print('PALMS OK')
