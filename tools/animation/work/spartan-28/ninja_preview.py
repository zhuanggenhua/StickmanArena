import numpy as np,base64,json,os
from pathlib import Path
from PIL import Image
out=Path("outputs/ninja-guard")
import sys
alt='--storm' in sys.argv
prefix='b' if alt else 'n'
root=Path(__file__).resolve().parents[3]
r=json.load(open(out/'storm.json' if alt else root/'assets/rigs/ninja_idle.json'))
f=np.frombuffer(base64.b64decode(r['frames']),'<f4').reshape(-1,136,6)
pose=[]
for i,m in enumerate(f):
 def p(k,x=0,y=0):
  a=m[k];return ((a[4:]+x*a[:2]+y*a[2:4])*2.1+[640,646]).round(2).tolist()
 pose.append([p(30,.44,-.55),p(5),p(7),p(10),p(10,2.24),p(16),p(19),p(19,2.24),p(23),p(25),p(134),p(27),p(29),p(135)])
 (out/f'{prefix}{i}.png').write_bytes((Path(os.environ['TEMP'])/'nin-idle-1217'/f'{prefix}{i:02}.png').read_bytes())
(out/('pose3.json' if alt else 'pose.json')).write_text(json.dumps(pose))
