"""Re-time the shield-and-spear rig and retarget the rear-view chakra reference for web 003."""
from pathlib import Path
import argparse, base64, hashlib, json, math
import numpy as np
from export_charge import rotate
from web_pose_adapter import Adapter, ROOT, joint, aim

Q = ROOT/'tools/animation/work/spartan-28/costume-charge'
R = ROOT/'assets/rigs'
O = ROOT/'tools/animation/outputs'
KEYS = [0, 11, 18, 23, 28, 32, 36, 40, 44, 48, 72, 131, 132, 136, 139, 142, 146, 148, 152, 162, 174, 186]
def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def read(p):
    return json.loads(p.read_text('utf8'))

def encode(x):
    return json.dumps(x, ensure_ascii=False, separators=(',',':')).encode()

def ninja(A, t):
    # Back-view elbows rise on either side of the chest. No finger sign is visible.
    path = [(0,0,0,0,136,101,61,39), (31,0,0,0,136,101,61,39),
            (36,1,3,-1,139,37,45,10), (40,2,7,-2,141,-9,77,-69),
            (48,-3,13,-4,140,-18,80,-68), (132,-3,13,-4,140,-18,80,-68),
            (136,-2,13,-3,139,-9,75,-56), (139,-1,13,-1,139,-3,70,-42),
            (142,1,11,1,134,7,64,-29), (146,3,8,3,128,15,56,-9),
            (152,4,5,5,117,18,50,15), (166,3,4,5,117,18,50,15), (186,0,0,0,136,101,61,39)]
    if t<=31 or t==186:
        return A.base.copy(), [p.tolist() for p in A.palms]
    a,b = next((a,b) for a,b in zip(path,path[1:]) if a[0]<=t<=b[0])
    x = (t-a[0])/(b[0]-a[0])
    q = x*x*(3-2*x)
    dx,dy,lean,*angles = np.array(a[1:])*(1-q)+np.array(b[1:])*q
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
        for bone,group,tip,angle in ((u,(u,cap),A.at(l),angles[j*2]),(l,(l-2,l-1,l),A.palms[j],angles[j*2+1])):
            d=tip-A.at(bone)
            tr=rotate(math.radians(angle)-math.atan2(d[1],d[0]),A.at(bone),pivot)
            for n in group:m[n]=tr@A.base[n]
            pivot=(tr@np.r_[tip,1])[:2]
        palms.append(pivot.tolist())
    return m,palms

def build(name, draft):
    A=Adapter(name)
    src=Q/name
    proof=read(src/'source.json')
    ticks=([0,10,11,12,13,14,15,16,18,19,23,28,32,36,40,44,48,72,131,132,134,136,138,139,140,141,142,143,144,186]
           if name=='spartan' else KEYS) if draft else range(187)
    deps=[src/'source.json',src/'observations.json',Path(__file__).resolve(),R/(name+'_idle.json')]
    sp=name=='spartan'
    data=dict(loop=False,seconds=3.1,orders=[],hands=[],far_hands=[],mouths=[],source=proof['url'],draft=draft,
              source_cels=['seal' if 33<t<132 else 'idle' for t in ticks],source_scale=A.scale)
    if sp:
        deps.append(R/'spartan_charge.json')
        classic=read(deps[-1])
        matrices=np.frombuffer(base64.b64decode(classic['frames']),'<f4').reshape(-1,A.rig['bones'],3,2)
        data.update(shield_inner=[],shield_part=classic['shield_part'])
    target=[]
    frames=[]
    for t in ticks:
        if sp:
            # Keep authored matrices, shield sockets and weapon order together.
            i=int(np.interp(t,[0,10,18,40,132,144,186],[0,0,8,30,51,63,63]))
            m=A.base.copy()
            m[:,:2]=matrices[i].transpose(0,2,1)
            hands=[m[j,:2,2].tolist() for j in (141,142)]
            order=classic['orders'][i]
            # The clip begins with the shield already on the back. Turn it
            # edge-on while moving between the grip and the back socket.
            back=classic['shield_inner'][i]
            if 10<t<19 or 134<t<144:
                grip=t<=14 or t>=139
                amount=np.interp(t,[10,14,19,134,139,144],[0,0,1,1,0,0])
                width=.12+.88*abs(np.interp(t,[10,14,19,134,139,144],[1,0,-1,-1,0,1]))
                m[143,:2,2]=m[141,:2,2]*(1-amount)+m[143,:2,2]*amount
                m[143,0,:2]*=width
                if grip:
                    order=list(order)
                    order.remove(data['shield_part'])
                    order.insert(order.index(10),data['shield_part'])
                    back=False
            data['shield_inner'].append(back)
        else:
            m,hands=ninja(A,t)
            order=A.idle['orders'][0]
        if not sp and t>=132:
            assert hands[1][1] >= m[16,1,2]-3, ('high wrist during release',t)
            if t<=152:
                assert hands[1][0] > m[19,0,2], ('wrist folded over elbow',t)
                assert hands[1][1] >= data['hands'][-1][1]-.15, ('wrist rose during release',t)
        data['orders'].append(order)
        data['hands'].append(hands[1])
        data['far_hands'].append(hands[0])
        data['mouths'].append((m[A.head]@A.mouth_local)[:2].tolist())
        frames.append(m[:,:2].transpose(0,2,1))
        def at(n):return m[n,:2,2].round(2).tolist()
        arms=[[at(u),at(l),hands[j]] for j,(u,l,_,_) in enumerate(A.arms)]
        target.append([arms[1],arms[0],[at(A.head),at(A.hip)],*[[at(v) for v in leg] for leg in A.legs]])
    data.update(frames=base64.b64encode(np.array(frames,'<f4').tobytes()).decode(),
                sources={p.relative_to(ROOT).as_posix():sha(p) for p in deps})
    if not draft:
        images=[]
        for i,(_,digest) in enumerate(proof['samples']):
            p=src/f'{i:02}.png'
            assert sha(p)==digest
            images.append('data:image/png;base64,'+base64.b64encode(p.read_bytes()).decode())
        (O/f'charge-{name}.json').write_bytes(encode(dict(study=read(src/'observations.json'),target=target,
                                                    cels=images,times=[p[0] for p in proof['samples']])))
    return encode(data)

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    group=parser.add_mutually_exclusive_group(required=True)
    group.add_argument('--draft',type=Path)
    group.add_argument('--publish',action='store_true')
    args=parser.parse_args()
    for name in ('spartan','ninja'):
        key=build(name,True)
        digest=hashlib.sha256(key).hexdigest()
        if args.draft:
            (args.draft/(name+'-003.json')).write_bytes(key)
        else:
            assert read(Q/'review.json')[name]['sha256']==digest
            (R/(name+'_charge_web.json')).write_bytes(build(name,False))
        print(name,digest)
