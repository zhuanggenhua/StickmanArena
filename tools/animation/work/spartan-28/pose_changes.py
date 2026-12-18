"""Suggest pose holds from a local actor crop. Review occlusions and FX manually."""
from pathlib import Path
import argparse
import cv2
import numpy as np

def groups(folder, first, last, roi, threshold):
    x,y,w,h=roi
    result=[]
    for i in range(first,last+1):
        raw=cv2.imdecode(np.fromfile(folder/f'{i}.png',np.uint8),0)
        crop=raw[y:y+h,x:x+w]
        if crop.shape!=(h,w): raise ValueError('ROI outside frame')
        edge=cv2.Canny(cv2.GaussianBlur(crop,(5,5),1),35,85)
        wide=cv2.dilate(edge,np.ones((5,5),np.uint8))
        if result:
            # Register translation before comparing the silhouettes, not the background.
            pad=36
            patch=base[pad:-pad,pad:-pad]
            _,_,_,(dx,dy)=cv2.minMaxLoc(cv2.matchTemplate(edge,patch,cv2.TM_CCORR_NORMED))
            a=np.float32([[1,0,pad-dx],[0,1,pad-dy]])
            edge0,wide0=edge,wide
            edge,wide=(cv2.warpAffine(v,a,(w,h)) for v in (edge,wide))
            changed=((edge>0)&(base_wide==0)).sum()+((base>0)&(wide==0)).sum()
            score=changed/max(1,np.count_nonzero(edge)+np.count_nonzero(base))
            edge,wide=edge0,wide0
            if score<threshold:
                result[-1][1]=i
                continue
        result.append([i,i,round(float(score),3) if result else None])
        base,base_wide=edge,wide
    return result

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('folder',type=Path)
    p.add_argument('first',type=int)
    p.add_argument('last',type=int)
    p.add_argument('--roi',nargs=4,type=int,required=True)
    p.add_argument('--threshold',type=float,default=.08)
    print(groups(**vars(p.parse_args())))


