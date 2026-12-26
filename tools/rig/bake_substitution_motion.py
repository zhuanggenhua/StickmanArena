"""Original-frame reaction for the web 110 profile, timed to real incoming attacks."""
from pathlib import Path
import argparse,base64,json,math,hashlib
import numpy as np
from web_pose_adapter import Adapter,ROOT,aim,joint
from export_charge import rotate
from martial_reference import skeletons
W=ROOT/'tools/animation/work/spartan-28'
OBS=W/'substitution-observation.json'
study=json.loads(OBS.read_text('utf8'))
A=Adapter('ninja')
KEYS=[0,3,6,9,12,15,18,21,24,28,32,37,44,48]
def sha(f):return hashlib.sha256(f.read_bytes()).hexdigest()

# Reorient the opponent-facing source to +X. Contact, vanish and reappearance
# have independent clocks; there is no reaction at all for an empty lane.
path=[
 (0,0,0,0,0,0,0),
 (6,4,10,15,62,59,-20),
 (14,7,31,27,74,87,-4),
 (18,9,39,34,84,92,3),
 (21,9,39,34,84,92,3),
 (24,5,33,29,118,84,16),
 (32,4,21,18,138,52,26),
 (48,0,0,0,0,0,0)]
def pose(t):
    a,b=next((a,b) for a,b in zip(path,path[1:]) if a[0]<=t<=b[0])
    x=(t-a[0])/(b[0]-a[0]);q=x*x*(3-2*x)
    dx,dy,lean,upper,lower,far=(np.array(a[1:])*(1-q)+np.array(b[1:])*q)
    m=A.base.copy()
    body=rotate(math.radians(lean),A.at(5),A.at(5)+[dx,dy])
    for n in (5,6,15,30,36,37,38):m[n]=body@A.base[n]
    for u,l,f in A.legs:
        root=A.at(u)+[dx,dy]
        side=np.sign(np.linalg.det([A.at(f)-A.at(u),A.at(l)-A.at(u)]))
        normal=side*np.array([root[1]-A.at(f)[1],A.at(f)[0]-root[0]])
        knee,end=joint(root,A.at(f),np.linalg.norm(A.at(l)-A.at(u)),np.linalg.norm(A.at(f)-A.at(l)),root+normal)
        assert np.sign(np.linalg.det([end-root,knee-root]))==side
        assert np.linalg.norm(end-A.at(f))<.01
        m[u]=aim(A.at(u),A.at(l),root,knee)@A.base[u]
        for n in (l-1,l):m[n]=aim(A.at(l),A.at(f),knee,end)@A.base[n]
    palms=[]
    for j,(u,l,_,cap) in enumerate(A.arms):
        pivot=(body@A.base[u])[:2,2]
        for bone,group,tip,angle in ((u,(u,cap),A.at(l),(81+far*.5) if j else upper),(l,(l-2,l-1,l),A.palms[j],(158+far) if j else lower)):
            d=tip-A.at(bone)
            delta=math.radians(angle)-math.atan2(d[1],d[0])
            weight=min(1,dy/16)
            tr=rotate(math.atan2(math.sin(delta),math.cos(delta))*weight,A.at(bone),pivot)
            for n in group:m[n]=tr@A.base[n]
            pivot=(tr@np.r_[tip,1])[:2]
        palms.append(pivot.tolist())
    return m,palms

def build(draft):
    ticks=KEYS if draft else range(49)
    poses=[pose(t) for t in ticks]
    assert np.allclose(poses[0][0],A.base) and np.allclose(poses[-1][0],A.base)
    frames=np.array([m[:,:2].transpose(0,2,1) for m,_ in poses],'<f4')
    refs=[ROOT/study['source']/f'{i:02}.webp' for i in range(34)]
    return dict(source=study['source'],seconds=(len(ticks)-1)/60,loop=False,draft=draft,rate=60,
        frames=base64.b64encode(frames.tobytes()).decode(),orders=[A.idle['orders'][0]]*len(ticks),
        palms=[p for _,p in poses],sources={p.relative_to(ROOT).as_posix():sha(p) for p in
        [OBS,Path(__file__).resolve(),ROOT/'assets/rigs/ninja_idle.json',ROOT/'assets/rigs/martial/rig.json',*refs]})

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
        review=json.loads((W/'substitution-key-review.json').read_text('utf8'))
        assert review['ticks']==KEYS and review['digest']==hashlib.sha256(draft).hexdigest()
        bank=build(False)
        path=ROOT/'assets/rigs/ninja_substitution.json'
        path.write_bytes(encode(bank))
        from martial_reference import skeletons
        target=skeletons(bank)
        for skeleton,p in zip(target,bank['palms']):
            for role,pos in zip(('right','left'),p):skeleton['arms'][role][2]=pos
        data=dict(clip_sha256=sha(path),study=study,target=target)
        (ROOT/'tools/animation/outputs/substitution-motion.json').write_bytes(encode(data))
