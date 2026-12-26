"""Retarget the supplied full throw to the game's grounded martial fighter."""
import argparse,base64,math,subprocess
from pathlib import Path
from functools import lru_cache
from bake_pressure_beam import (A,ROOT,sha,np,json,torso,arm,leg,mix,hands,fit_sleeves,bake_sleeves)
from martial_reference import skeletons
W=ROOT/'tools/animation/work/spartan-28'
STUDY=W/'spirit-observation.json'
SOURCE=json.loads(STUDY.read_text('utf8'))
MOVIE=ROOT/SOURCE['source']
KEYS=[0,5,10,16,24,48,86,103,104,106,108,110,112,114,138,150,163,177]
# Grounded two-bone adaptation of frames 2, 62, 90 and 92. Widen the overhead
# silhouette for the costume's larger head. Preserve the authored release window.
SHAPES={
 'open':([0,-78],1,[[-80,-180],[96,-182]],[[-79,-128],[98,-137]]),
 'lift':([0,-79],0,[[-72,-190],[75,-189]],[[-53,-133],[78,-124]]),
 'above':([0,-79],0,[[-76,-220],[71,-226]],[[-59,-142],[69,-142]]),
 'arch':([1,-78],-11,[[-97,-216],[57,-230]],[[-72,-141],[60,-153]]),
 'over':([2,-75],13,[[59,-213],[107,-191]],[[2,-221],[93,-198]]),
 'throw':([1,-71],29,[[103,-102],[132,-138]],[[81,-97],[120,-136]]),
 'press':([0,-67],36,[[45,-60],[95,-72]],[[32,-96],[102,-95]])}
@lru_cache(None)
def key(name):
    if name=='idle':return A.base,A.palms
    hip,lean,goals,hints=SHAPES[name]
    m,tr=torso(hip,lean)
    palms=[]
    for i in range(2):
        root=(tr@A.base[A.arms[i][0]])[:2,2]
        if name in ('above','arch','lift'):
            root[0]+=-9 if i else 7
            root[1]+=1
        if name in ('throw','press','over'):
            root[0]+=-14 if i else 13
            root[1]+=12 if not i else 3
        palms.append(arm(m,i,root,goals[i],hints[i]))
        leg(m,i,end=A.at(A.legs[i][2]))
    return m,palms

PATH=[(0,'idle'),(8,'open'),(15,'lift'),(25,'above'),(65,'above'),(89,'arch'),(103,'arch'),
      (106,'over'),(109,'throw'),(113,'press'),(139,'press'),(177,'idle'),(394,'idle')]
def pose(t):
    (lo,a),(hi,b)=next((p,q) for p,q in zip(PATH,PATH[1:]) if p[0]<=t<=q[0])
    u=(t-lo)/(hi-lo)
    if a==b:return key(a)
    m,p=mix(key(a),key(b),u*u*(3-2*u) if hi-lo>5 else u)
    m=m.copy()
    for i in range(2):leg(m,i,end=A.at(A.legs[i][2]))
    return m,p

def build(draft):
    assert sha(MOVIE)==SOURCE['sha256']
    ticks=KEYS if draft else range(395)
    poses=[pose(t) for t in ticks]
    palms=np.asarray([p for _,p in poses])
    frames=np.asarray([m[:,:2].transpose(0,2,1).reshape(136,6) for m,_ in poses],'<f4')
    orders=[]
    for t in ticks:
        order=A.order()
        if 105<=t<=110:order=[0,1,2,3,4,5,7,6,8,9,10,12,11]
        orders.append(order)
    weights=fit_sleeves(A.rig,.12)
    rest={slot:[np.zeros((len(rows),2)).tolist()] for slot,rows in weights.items()}
    return dict(source=SOURCE['source'],seconds=(len(ticks)-1)/60,rate=60,draft=draft,loop=False,
        frames=base64.b64encode(frames.tobytes()).decode(),orders=orders,palms=palms.tolist(),hands=palms.mean(axis=1).tolist(),
        cloth_weights=weights,cloth_delta=bake_sleeves(A.rig,frames,weights,False,rest),
        sources={f.relative_to(ROOT).as_posix():sha(f) for f in (STUDY,MOVIE,Path(__file__).resolve(),
            ROOT/'tools/rig/bake_pressure_beam.py',ROOT/'assets/rigs/martial/rig.json',ROOT/'assets/rigs/martial_idle.json',
            W/'spirit-study.js',W/'spirit-pose.js',W/'spirit-player.js')})
def encoded(b):return json.dumps(b,separators=(',',':')).encode()
if __name__=='__main__':
    parser=argparse.ArgumentParser()
    flags=parser.add_mutually_exclusive_group(required=True)
    flags.add_argument('--draft',type=Path)
    flags.add_argument('--publish',action='store_true')
    args=parser.parse_args()
    if args.draft:args.draft.write_bytes(encoded(build(True)))
    else:
        import hashlib
        gate=json.loads((W/'spirit-key-review.json').read_text('utf8'))
        assert gate['ticks']==KEYS and gate['digest']==hashlib.sha256(encoded(build(True))).hexdigest()
        bank=build(False)
        path=ROOT/'assets/rigs/martial_spirit.json'
        path.write_bytes(encoded(bank))
        target=skeletons(bank)
        for s,p in zip(target,bank['palms']):
            for role,pt in zip(('right','left'),p):s['arms'][role][2]=pt
        cels={}
        for n in [2,8,20,31,34,45,54,59,62,69,78,87,88,89,90,91,92,93,94,96]:
            frame=subprocess.check_output(['ffmpeg','-v','error','-i',str(MOVIE),'-vf',f'select=eq(n\\,{n})','-frames:v','1','-f','image2pipe','-vcodec','png','-'])
            assert frame.startswith(b'\x89PNG')
            cels[n]={'src':'data:image/png;base64,'+base64.b64encode(frame).decode()}
        data=dict(clip_sha256=sha(path),study=SOURCE,target=target,cels=cels)
        (ROOT/'tools/animation/outputs/spirit-motion.json').write_bytes(encoded(data))
