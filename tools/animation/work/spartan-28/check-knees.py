"""Alpha coverage regression for the web rig. Run check-stance.cjs --pixels."""
import base64
import json
from pathlib import Path
import sys

import cv2
import numpy as np

page = (Path(__file__).parents[2] / 'outputs/ninja-amaterasu.html').read_text('utf8')
src = json.JSONDecoder().raw_decode(page.split('</script><script>')[-1].split('const source=')[1])[0]
parts = {str(p['node']): src['meshes'][p['mesh']] for p in src['rig']['draw']}
data = json.load(sys.stdin)
frames = data['frames']
scale = 5
grids = np.indices((120, 120), dtype=np.float32)[::-1].reshape(2, -1).T / scale - 12
caps = {}
for node in ['39', '40', '41', '42']:
    m = parts[node]
    buf = base64.b64decode(src['textures'][m['texture']]['url'].split(',')[1])
    tex = cv2.imdecode(np.frombuffer(buf, np.uint8), cv2.IMREAD_UNCHANGED)
    x, y, w, h = m['rect']
    alpha = tex[::-1][y:y+h, x:x+w, 3].copy()
    uv = np.float32(data['topology'][node]['uv'])
    ids = np.array(data['topology'][node]['indices']).reshape(-1, 3)
    # Ignore ankle triangles, which are subdivided at runtime far below the knee.
    if node in ('41','42'):
        ids = ids[uv[ids,1].max(axis=1)>130]
    else:
        ids = ids[uv[ids,1].min(axis=1)<80]
    caps[node] = alpha, uv, ids

def mask(node, vertices, origin, region=None):
    alpha, uv, ids = caps[node]
    if region is not None:
        faces = np.array(data['topology'][node]['indices']).reshape(-1,3)
        ids = faces[faces.max(axis=1)<31] if region=='shin' else faces[faces.min(axis=1)>=31]
    xy = np.float32(vertices) - origin
    coords = np.full_like(grids, -1)
    for tri in ids:
        a, b, c = xy[tri]
        basis = np.stack((b-a, c-a))
        if abs(np.linalg.det(basis)) < 1e-7:
            continue
        st = (grids-a) @ np.linalg.inv(basis)
        inside = (st[:,0]>=-1e-5)&(st[:,1]>=-1e-5)&(st.sum(axis=1)<=1.00001)
        coords[inside] = uv[tri[0]] + st[inside] @ (uv[tri[1:]]-uv[tri[0]])
    return cv2.remap(alpha, coords.reshape(120,120,2)-.5, None, cv2.INTER_LINEAR) >= 128

seen = set()
minimum = [float('inf')]*2
ankle_min = [float('inf')]*2
for i, frame in enumerate(frames):
    key = np.round(np.array(sum(frame.values(), [])), 5).tobytes()
    if key in seen:
        continue
    seen.add(key)
    for side, (a,b) in enumerate([('39','42'),('40','41')]):
        origin = np.float32(frame[b][11]) + [0,4]
        top, bottom = [mask(n, frame[n], origin) for n in (a,b)]
        overlap = np.count_nonzero(top & bottom)/scale**2
        minimum[side] = min(minimum[side], overlap)
        # Require a continuous shared core, not just two touching edges.
        radius = cv2.distanceTransform((top & bottom).astype('uint8'), cv2.DIST_L2, 5).max()/scale
        if radius < 3.2:
            raise ValueError(f'frame {i}, side {side}: knee overlap radius {radius}')
        ankle = np.mean(frame[b][29:31],axis=0)
        shin, shoe = [mask(b,frame[b],ankle,region) for region in ('shin','shoe')]
        shared = np.count_nonzero(shin & shoe)/scale**2
        ankle_min[side]=min(ankle_min[side],shared)
        if shared<22:
            raise ValueError(f'frame {i}, side {side}: ankle overlap area {shared}')
print('samples',len(frames),'unique leg poses',len(seen),'min shared area (px²): knee',minimum,'ankle',ankle_min)
