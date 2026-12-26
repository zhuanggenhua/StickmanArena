"""Bake the visible frontal reach inside Bijuu. No hand emitter, seal or attack motion."""
import argparse,base64,hashlib,json,math,subprocess
from pathlib import Path
import numpy as np
from web_pose_adapter import Adapter,ROOT,aim,joint
from export_charge import rotate

W=ROOT/'tools/animation/work/spartan-28'
STUDY=W/'bijuu-observation.json'
S=json.loads(STUDY.read_text('utf8'))
VIDEO=ROOT/S['source']
A=Adapter('ninja')
KEYS=[0,8,15,20,24,34,90,127,133,139,145,151,156]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def smooth(x):
    x=np.clip(x,0,1)
    return x*x*(3-2*x)
def direction(v):
    return math.atan2(v[1],v[0])

def pose(t):
    # The source silhouette is obscured after frame 9. Never infer a seal from it.
    q=smooth(t/24)*(1-smooth((t-128)/28))
    m=A.base.copy()
    axis=np.subtract(S['visible']['neck'],S['visible']['hip'])
    lean=direction(axis)+math.pi/2
    body=rotate(lean*q,A.at(5),A.at(5)+[q*2,q*2])
    for n in (5,6,15,30,36,37,38):m[n]=body@A.base[n]
    for u,l,f in A.legs:
        hip=A.at(u)+m[5,:2,2]-A.at(5)
        a,b=np.linalg.norm(A.at(l)-A.at(u)),np.linalg.norm(A.at(f)-A.at(l))
        knee,end=joint(hip,A.at(f),a,b,A.at(l))
        assert np.linalg.norm(end-A.at(f))<.01
        m[u]=aim(A.at(u),A.at(l),hip,knee)@A.base[u]
        tr=aim(A.at(l),A.at(f),knee,end)
        for n in (l-1,l):m[n]=tr@A.base[n]
    palms=[]
    for j,(u,l,_,cap) in enumerate(A.arms):
        # Anterior overlap is visible, individual hands are not identifiable.
        # Project the two arm chains separately to preserve the visible forearm.
        shoulder=(body@A.base[u])[:2,2]+[q*(-4 if j==0 else -19),q*(5 if j==0 else -6)]
        angles=S['projectionDegrees'][j]
        pivot=shoulder
        for b,group,tip,degrees in ((u,(u,cap),A.at(l),angles[0]),(l,(l-2,l-1,l),A.palms[j],angles[1])):
            delta=math.radians(degrees)-direction(tip-A.at(b))
            transform=rotate(q*math.atan2(math.sin(delta),math.cos(delta)),A.at(b),pivot)
            for n in group:m[n]=transform@A.base[n]
            pivot=(transform@np.r_[tip,1])[:2]
        palms.append(pivot.tolist())
    return m,palms

def build(draft):
    assert sha(VIDEO)==S['sha256']
    ticks=KEYS if draft else range(157)
    poses=[pose(t) for t in ticks]
    assert np.allclose(poses[0][0],A.base) and np.allclose(poses[-1][0],A.base)
    frames=np.array([m[:,:2].transpose(0,2,1) for m,_ in poses],'<f4')
    return dict(source=S['source'],rate=60,seconds=(len(ticks)-1)/60,loop=False,draft=draft,
                frames=base64.b64encode(frames.tobytes()).decode(),orders=[A.idle['orders'][0]]*len(ticks),
                palms=[p for _,p in poses],sources={f.relative_to(ROOT).as_posix():sha(f) for f in (
                    VIDEO,STUDY,Path(__file__).resolve(),ROOT/'assets/rigs/ninja_idle.json',ROOT/'assets/rigs/martial/rig.json')})

def encode(d):return json.dumps(d,separators=(',',':')).encode()
if __name__=='__main__':
    parser=argparse.ArgumentParser()
    mode=parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--draft',type=Path)
    mode.add_argument('--publish',action='store_true')
    args=parser.parse_args()
    draft=encode(build(True))
    if args.draft:
        args.draft.write_bytes(draft)
    else:
        review=json.loads((W/'bijuu-key-review.json').read_text('utf8'))
        assert review['ticks']==KEYS and review['digest']==hashlib.sha256(draft).hexdigest()
        bank=build(False)
        path=ROOT/'assets/rigs/ninja_bijuu.json'
        path.write_bytes(encode(bank))
        from martial_reference import skeletons
        target=skeletons(bank)
        for skeleton,p in zip(target,bank['palms']):
            for role,pos in zip(('right','left'),p):skeleton['arms'][role][2]=pos
        cels={}
        for i in range(8,24):
            frame=subprocess.check_output(['ffmpeg','-v','error','-i',str(VIDEO),'-vf',f'select=eq(n\\,{i})','-frames:v','1','-f','image2pipe','-vcodec','png','-'])
            assert frame.startswith(b'\x89PNG')
            cels[i]={'src':'data:image/png;base64,'+base64.b64encode(frame).decode()}
        data=dict(clip_sha256=sha(path),study=S,target=target,duration=5.85,cels=cels,guide=[])
        (ROOT/'tools/animation/outputs/bijuu-motion.json').write_bytes(encode(data))
