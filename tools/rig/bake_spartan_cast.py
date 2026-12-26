"""Retarget the original web guide clips to the unarmed Spartan rig."""
from pathlib import Path
import argparse,base64,json,math,hashlib,subprocess
import numpy as np
from web_pose_adapter import Adapter,ROOT
from export_charge import rotate
W=ROOT/'tools/animation/work/spartan-28'
STUDY=W/'cast-observations.json'
S=json.loads(STUDY.read_text('utf8'))
A=Adapter('spartan')
assert '/left arm' in A.rig['paths'][25] and '/right arm' in A.rig['paths'][31]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def angle(v):return math.degrees(math.atan2(v[1],v[0]))
def enc(o):return json.dumps(o,separators=(',',':')).encode()
rest=[angle(v) for u,l,p,_ in A.arms for v in (A.at(l)-A.at(u),A.at(p)-A.at(l))]
# Absolute projected upper/forearm directions, left then right. Unobserved
# shoulders and the planted stance follow the costume, never the FX rig.
path={'031':[(0,rest),(9,[58,-54,99,48]),(21,[48,-81,10,-4]),(27,[48,-84,10,-4]),
             (36,[47,-96,5,49]),(60,[52,-86,12,101]),(96,[53,-88,18,123]),(114,[53,-88,18,123]),(144,rest)],
      '033':[(0,rest),(9,[35,-36,131,93]),(19,[9,-10,127,100]),(39,[-12,-19,124,103]),
             (66,[8,-8,127,93]),(82,[11,-6,131,93]),(99,[36,10,135,96]),(120,rest)]}
def pose(id,t):
    (a,start),(b,end)=next((x,y) for x,y in zip(path[id],path[id][1:]) if x[0]<=t<=y[0])
    z=(t-a)/(b-a);z=z*z*(3-2*z)
    degrees=np.array(start)*(1-z)+np.array(end)*z
    m=A.base.copy()
    for i,(u,l,p,cap) in enumerate(A.arms):
        origin=A.at(u)
        for k,j,tip,group in ((0,u,l,[u,cap]),(1,l,p,[l,p])):
            tr=rotate(math.radians(degrees[2*i+k]-rest[2*i+k]),A.at(j),origin)
            for n in group:m[n]=tr@A.base[n]
            origin=(tr@A.base[tip])[:2,2]
    return m
def build(id,draft):
    s=S[id];movie=ROOT/s['source'];assert sha(movie)==s['sha256']
    ticks=[n for n,_ in path[id]] if draft else range(path[id][-1][0]+1)
    mats=[pose(id,t) for t in ticks]
    assert np.allclose(mats[0],A.base) and np.allclose(mats[-1],A.base)
    frames=np.array([m[:,:2].transpose(0,2,1) for m in mats],'<f4')
    return dict(source=s['source'],rate=60,seconds=(len(ticks)-1)/60,draft=draft,loop=False,
        frames=base64.b64encode(frames.tobytes()).decode(),orders=[A.order()]*len(ticks),
        sources={p.relative_to(ROOT).as_posix():sha(p) for p in
                 [movie,STUDY,Path(__file__).resolve(),ROOT/'assets/rigs/spartan_idle.json',ROOT/'assets/rigs/spartan/rig.json']})
def publish(id,bank):
    s=S[id]
    file=ROOT/f'assets/rigs/spartan_{id}_cast.json'
    file.write_bytes(enc(bank))
    target=[]
    for t in range(len(bank['orders'])):
        m=pose(id,t)
        target.append([[m[n,:2,2].tolist() for n in chain] for chain in ((31,34,142),(25,28,141),(5,4),(37,39,138),(42,44,137))])
    cond='+'.join(f'eq(n\\,{i})' for i in s['frames'])
    pngs=subprocess.check_output(['ffmpeg','-v','error','-i',str(ROOT/s['source']),'-vf',f'select={cond},scale=640:360','-fps_mode','passthrough','-f','image2pipe','-vcodec','png','-'])
    magic=b'\x89PNG\r\n\x1a\n'
    frames=pngs.split(magic)[1:]
    assert len(frames)==len(s['frames'])
    data=dict(clip_sha256=sha(file),study=s,target=target,cels={
        n:{'src':'data:image/png;base64,'+base64.b64encode(magic+raw).decode()} for n,raw in zip(s['frames'],frames)})
    (ROOT/f'tools/animation/outputs/cast-{id}.json').write_bytes(enc(data))
if __name__=='__main__':
    parser=argparse.ArgumentParser()
    opts=parser.add_mutually_exclusive_group(required=True)
    opts.add_argument('--draft',type=Path)
    opts.add_argument('--publish',action='store_true')
    args=parser.parse_args()
    for id in path:
        draft=enc(build(id,True))
        if args.draft:(args.draft/(id+'.json')).write_bytes(draft)
        else:
            gate=json.loads((W/'cast-review.json').read_text('utf8'))[id]
            assert gate['digest']==hashlib.sha256(draft).hexdigest()
            publish(id,build(id,False))
