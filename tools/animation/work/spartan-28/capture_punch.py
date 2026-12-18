"""python capture_punch.py pose-full.task (MediaPipe 0.10.35, Pose Landmarker full float16 v1).
Uses original 25 Hz game frames and saves local 2D observations plus hip-relative 3D estimates.
"""
import sys,json,cv2
import mediapipe as mp
from pathlib import Path
from mediapipe.tasks.python import vision
out=Path('outputs/ninja-punch')
results=[]
for sign in (224,228,244,260,284,300,-224,-244,-264,-284,-300):
    side=abs(sign)
    options=vision.PoseLandmarkerOptions(
        base_options=mp.tasks.BaseOptions(model_asset_path=str(Path(sys.argv[1]).resolve())),
        running_mode=vision.RunningMode.IMAGE,min_pose_detection_confidence=.15,
        min_pose_presence_confidence=.15,min_tracking_confidence=.3)
    with vision.PoseLandmarker.create_from_options(options) as detector:
        for i,cx in enumerate([90,94,94,114,139,139,160,174,174,174,174],80):
            x,y=cx-side//2,124-side//2
            a=cv2.imread(str(out/f'{i}.png'))[210+y:210+y+side,450+x:450+x+side]
            # Block the airborne rival and HUD outside the active player.
            a=a.copy()
            a[:47-y]=135
            a[204-y:]=135
            a[:,:cx-x-92]=135
            a[:,cx-x+94:]=135
            a[95-y:,max(208,cx+55)-x:]=135
            if sign<0: a=cv2.flip(a,1)
            src=mp.Image(image_format=mp.ImageFormat.SRGB,data=cv2.cvtColor(cv2.resize(a,(512,512)),cv2.COLOR_BGR2RGB))
            r=detector.detect(src)
            if r.pose_landmarks:
                p=[[x+l.x*side,y+l.y*side,l.visibility] for l in r.pose_landmarks[0]]
                world=[[l.x,l.y,l.z] for l in r.pose_world_landmarks[0]]
                if sign<0:
                    for pt,v in zip(p,world):
                        pt[0]=2*x+side-pt[0]
                        v[0]*=-1
                    for k in [1,2,3,7,9,*range(11,33,2)]:
                        j=k+3 if k<=3 else k+1
                        for arr in (p,world): arr[k],arr[j]=arr[j],arr[k]
                results.append(dict(i=i,side=sign,p=p,world=world))
print([(r['i'],r['side']) for r in results])
(out/'observations.json').write_text(json.dumps(results,separators=(',',':')))
