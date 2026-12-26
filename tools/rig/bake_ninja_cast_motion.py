"""Project 05_03. Keep the executable web stances and redraw the visible arm beats against original footage."""
import argparse, base64, hashlib, io, json, math
from pathlib import Path
import numpy as np
from PIL import Image
from web_pose_adapter import Adapter, ROOT
from export_charge import rotate

W=ROOT/'tools/animation/work/spartan-28'
P=W/'ninja-cast'
V=W.parents[1]/'vfx-web/outputs'
O=W.parents[1]/'outputs'
A=Adapter('ninja')
# 05_03 front-facing calibration, not the asset's screen-based path names.
assert [arm[:2] for arm in A.arms]==[(7,10),(16,19)]
assert A.at(7)[0]<A.at(16)[0] and A.parts[45]==6 and A.parts[46]==11
TAGS={'111':'amaterasu','131':'rashomon'}
KEYS={'111':[0,14,16,18,20,23,32,47,67,73,75,77,79,81,84,88],
      '131':[0,2,3,4,5,6,9,11,13,17,22,24,25,27,29,31]}
def sha(p): return hashlib.sha256(p.read_bytes()).hexdigest()
def dump(x): return json.dumps(x,ensure_ascii=False,separators=(',',':')).encode()
def read(p): return json.loads(p.read_text('utf8'))
def remap(m,bone,group,tip,angle,pivot):
    delta=math.radians(angle)-math.atan2(*(tip-m[bone,:2,2])[::-1])
    r=rotate(delta,m[bone,:2,2],pivot)
    for j in group:m[j]=r@m[j]
    return (r@np.r_[tip,1])[:2]

def references(id):
    if id=='131':
        f=V/'rashomon-v8.html'
        shots,_=json.JSONDecoder().raw_decode(f.read_text('utf8').split('const selected = ')[1])
        assert [s['frame'] for s in shots[:15]]==list(range(36,51))
        return f,[[s['local'],s['frame'],s['image']] for s in shots[:15]]
    f=V/'amaterasu/reference/cast.gif'
    result=[]
    with Image.open(f) as im:
        assert im.n_frames==61
        ms=0
        for i in range(im.n_frames):
            im.seek(i)
            buf=io.BytesIO()
            im.convert('RGB').save(buf,format='PNG')
            result.append([ms/1000,i,'data:image/png;base64,'+base64.b64encode(buf.getvalue()).decode()])
            ms+=im.info['duration']
    return f,result

def build(id,draft):
    tag=TAGS[id]
    base=P/(tag+'.json')
    guide=W/(tag+'-study.json')
    raw=read(base)
    video,shots=references(id)
    n=len(raw['orders'])
    source=np.frombuffer(base64.b64decode(raw['frames']),'<f4').reshape(n,136,3,2).transpose(0,1,3,2)
    keys=KEYS[id] if draft else range(n)
    targets=[];frames=[]
    ends=[np.linalg.solve(A.base[l],np.r_[A.palms[j],1]) for j,(_,l,_,_) in enumerate(A.arms)]
    for t in keys:
        m=np.tile(np.eye(3),(136,1,1))
        m[:,:2]=source[t]
        if id=='131' and t<=6:
            # Full frame 36 already holds a raised open hand. Project the
            # screen-left arm onto the anatomical right (7/10/46).
            q=[0,0,0,.08,.32,.72,1][t]
            shoulder=m[7,:2,2].copy()
            palm=m[10,:2]@ends[0]
            d=m[10,:2,2]-shoulder
            a=math.degrees(math.atan2(*d[::-1]))
            b=math.degrees(math.atan2(*(palm-m[10,:2,2])[::-1]))
            elbow=remap(m,7,(7,14),m[10,:2,2].copy(),98+(a-98)*q,shoulder)
            remap(m,10,(8,9,10),palm,246+(b-246)*q,elbow)
            if t<6:
                palm=m[19,:2]@ends[1]
                b=math.degrees(math.atan2(*(palm-m[19,:2,2])[::-1]))
                remap(m,19,(17,18,19),palm,167+(b-167)*q,m[19,:2,2].copy())
        if id=='111' and 14<t<85:
            # Original 0.260 neutral / .330 palm to eye / 1.320 wrist by hip.
            # Retain the V7 head, shoulder movement, foot pins and idle cycle.
            s=np.interp(t,[14,16,18,20,23,32,67,73,76,79,81,84,85],
                           [14,15,18,23,26,32,67,71,74,78,79,83,85])
            lo=int(s);hi=math.ceil(s)
            local=np.tile(np.eye(3),(136,1,1))
            local[:,:2]=source[lo]*(1-(s-lo))+source[hi]*(s-lo)
            root=m[16,:2,2].copy()
            shift=root-local[16,:2,2]
            for j in (16,17,18,19,20):
                m[j]=local[j]
                m[j,:2,2]+=shift
            if 77<=t<=84:
                palm=m[19,:2]@ends[1]
                angle=np.interp(t,[77,78,79,80,81,82,84],[188,153,116,100,96,94,91])
                remap(m,19,(17,18,19),palm,angle,m[19,:2,2].copy())
        def pt(b):return m[b,:2,2].round(2).tolist()
        arms=[[pt(u),pt(l),(m[l,:2]@ends[j]).round(2).tolist()] for j,(u,l,_,_) in enumerate(A.arms)]
        targets.append([arms[1],arms[0],[pt(30),pt(5)],*[list(map(pt,leg)) for leg in A.legs]])
        frames.append(m[:,:2].transpose(0,2,1))
    raw['orders']=[raw['orders'][i] for i in keys]
    if id=='131':
        for t,order in zip(keys,raw['orders']):
            # The crossed forearm is between the tunic and the raised anatomical right arm.
            if t<=4:
                order.remove(6)
                order.insert(order.index(11),6)
    raw['frames']=base64.b64encode(np.array(frames,'<f4').tobytes()).decode()
    raw['draft']=draft
    raw['motion_inputs']={p.relative_to(ROOT).as_posix():sha(p) for p in [video,base,guide,Path(__file__).resolve()]}
    return dump(raw),dict(shots=shots,guide=read(guide),target=targets)

if __name__=='__main__':
    cli=argparse.ArgumentParser()
    opt=cli.add_mutually_exclusive_group(required=True)
    opt.add_argument('--draft',type=Path)
    opt.add_argument('--publish',action='store_true')
    args=cli.parse_args()
    for id,tag in TAGS.items():
        key,_=build(id,True)
        h=hashlib.sha256(key).hexdigest()
        if args.draft:
            (args.draft/(id+'.json')).write_bytes(key)
        else:
            assert read(P/'review.json')[id]['sha256']==h
            bank,doc=build(id,False)
            doc['clip_sha256']=hashlib.sha256(bank).hexdigest()
            (ROOT/'assets/rigs'/('ninja_'+tag+'.json')).write_bytes(bank)
            (O/f'ninja-motion-{id}.json').write_bytes(dump(doc))
        print(id,h)
