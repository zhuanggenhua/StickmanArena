"""Project 05_03 bones into the review canvas, independent of source annotations."""
import base64
import numpy as np
from web_pose_adapter import Adapter

def skeletons(clip):
    a=Adapter("martial")
    frames=np.frombuffer(base64.b64decode(clip['frames']),dtype='<f4').reshape(-1,a.rig['bones'],3,2).transpose(0,1,3,2)
    target=[]
    for i,m in enumerate(frames):
        face=(m[a.head]@a.face_contact(0,0))[:2]
        radius=float(np.linalg.norm((m[a.head]@(a.face_contact(.8,0)-a.face_contact(0,0)))[:2])/.8)
        target.append({'head':face.tolist(),'radius':radius,'hip':m[a.hip,:,2].tolist(),
          'neck':m[36,:,2].tolist(),
          'arms':{role:[m[upper,:,2].tolist(),m[lower,:,2].tolist(),(m[lower]@[2.24,0,1]).tolist()]
                  for role,(upper,lower,_,_) in zip(('right','left'),a.arms)},
          'legs':{role:[m[upper,:,2].tolist(),m[lower,:,2].tolist(),m[foot,:,2].tolist()]
                  for role,(upper,lower,foot) in zip(('right','left'),a.legs)}})
    return target

