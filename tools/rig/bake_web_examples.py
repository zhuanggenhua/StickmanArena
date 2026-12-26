"""Independent non-rule web demonstrations: rigid upward bow only."""
import json
import numpy as np
from PIL import Image
from web_pose_adapter import Adapter, ROOT, POINTS, aim, joint, rigid_grip

OUT=ROOT/'tools/animation/work/spartan-28/web_example_assets'
OUT.mkdir(exist_ok=True)
ART=ROOT/'tools/animation/vfx-web/outputs/remaining/art'
class DemonstrationRig(Adapter):
    def solve(self,name,drink=False):
        m,palms=super().solve(name,drink)
        if not name.startswith('crossbow'):return m,palms
        # The source shows the upper body in profile, both shoulder centres
        # in the same projection. The default frontal bind separates them.
        p=np.array(POINTS[name])
        ends=[(p[k]-[192,367])*self.scale for k in (4,6)]
        lengths=[(np.linalg.norm(self.at(v)-self.at(u)),np.linalg.norm(self.palms[i]-self.at(v))) for i,(u,v,_,_) in enumerate(self.arms)]
        # Keep both shoulder joints at the near shoulder's projected pivot.
        root=m[self.arms[1][0],:2,2].copy()
        span=ends[0]-ends[1]
        near=rigid_grip(ends[1],[root,root-span],[sum(lengths[1])-.01,sum(lengths[0])-.01])
        for i,(upper,lower,_,cap) in enumerate(self.arms):
            elbow,hand=joint(root,near+span if i==0 else near,*lengths[i],(p[3+2*i]-[192,367])*self.scale)
            turn=aim(self.at(upper),self.at(lower),root,elbow)
            for n in [upper,cap]:m[n]=turn@self.base[n]
            turn=aim(self.at(lower),self.palms[i],elbow,hand)
            for n in [lower-2,lower-1,lower]:m[n]=turn@self.base[n]
            palms[i]=hand
        return m,palms

clip=DemonstrationRig('martial').save(OUT/'common.json',['idle','guard','crossbow-up','crossbow-up-empty'],
                            'remaining/common.js original high shot, both real hand contacts')
# Recover ONLY the authored held prop pixels along the original local paths
# in draw_stickman.py. Warrior down/level variants are separate animations.
y,x=np.indices((384,384))
for i,name in enumerate(clip['source_cels'][2:],2):
    a=np.array(Image.open(ART/(name+'.webp')).convert('RGBA'))
    uv=np.zeros_like(x,bool)
    def stroke(points,half):
        for (u,v),(s,t) in zip(points,points[1:]):
            v-=.30*(u-280)+6
            t-=.30*(s-280)+6
            dx=s-u;dy=t-v
            f=np.clip(((x-u)*dx+(y-v)*dy)/(dx*dx+dy*dy),0,1)
            uv[:]|=np.hypot(x-u-dx*f,y-v-dy*f)<=half
    stroke([(254,220),(281,194)],7)
    stroke([(280,194),(330,194)],7)
    stroke([(309,167),(317,194),(309,224)],4)
    stroke([(309,167),(290,194),(309,224)],1.75)
    if not name.endswith('empty'):stroke([(282,191),(334,191)],2)
    a[~uv]=0
    Image.fromarray(a).save(OUT/(name+'.png'))
    span=(np.array(POINTS[name][4])-POINTS[name][6])*clip['source_scale']
    assert np.linalg.norm(np.array(clip['far_hands'][i])-clip['hands'][i]-span)<1e-5
print('WEB_EXAMPLE_BOW_OK')
