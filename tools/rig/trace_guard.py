"""Transfer traced 94x133 arm projections to the two 05_03 shoulder anchors."""
from export_charge import load,rotate,SHOULDER_SHIFT
from pathlib import Path
import numpy as np,json,base64
root=Path(__file__).parent
data=json.loads((root/'martial_guard.json').read_text())
trace=json.loads((root/'guard_trace.json').read_text(encoding='utf-8-sig'))
f=np.frombuffer(base64.b64decode(load('martial')['motions']['Idle']['frames']),'<f4').reshape(-1,136,6)[0]
def pt(i):return f[i,4:].astype(float)
# Single scale from the first low shoulder to ground, independent of limb.
scale=153/(129-41)
for (t,p),i in zip(data['keys'],trace['exposures'],strict=True):
 pose=trace['poses'][i]
 torso=rotate(np.radians(p[2]),pt(5),np.array(p[:2]))
 for joint,side,j in [(7,'low',11),(16,'high',15)]:
  anchor=(torso@[*pt(joint),1])[:2]
  anchor += SHOULDER_SHIFT[int(joint == 16)]
  shoulder,elbow,wrist,hand=np.asarray(pose[side])
  p[j:j+4]=np.round(np.r_[anchor+(elbow-shoulder)*scale,anchor+(hand-shoulder)*scale],6).tolist()
(root/'martial_guard.json').write_text(json.dumps(data,separators=(',',':')).replace('],[','],\n[')+'\n')
