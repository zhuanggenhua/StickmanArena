"""Reproject Team Z2 Goku and the uploaded three-pressure hand pose on 05_03."""
from pathlib import Path
import argparse,base64,hashlib,json,math,subprocess
import numpy as np
from export_charge import rotate
from web_pose_adapter import Adapter,aim,joint
from gi_skin import bake_sleeves,fit_sleeves
from bake_solar_motion import blend_pose

ROOT=Path(__file__).resolve().parents[2]
REF=ROOT/'tools/animation/work/spartan-28/project-air'
JUMP=ROOT/'assets/rigs/martial_jump.json'
STUDY=REF/'study.json'
A=Adapter('martial')
study=json.loads(STUDY.read_text('utf8'))
jump=json.loads(JUMP.read_text('utf8'))
jump_m=np.frombuffer(base64.b64decode(jump['frames']),'<f4').reshape(-1,136,3,2).transpose(0,1,3,2)
keys={'132':[0,14,18,24,30,35,54,65,67,104,143,159,170,187,199,203,209],
      '123':[0,8,12,15,20,44,138,144,146,158,239,245,251,266]}
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def digest(d):return hashlib.sha256(json.dumps(d,sort_keys=True,separators=(',',':')).encode()).hexdigest()
def decode():
    d=json.loads(subprocess.check_output(['node',str(REF/'decode.cjs')]))
    for name,track in d['tracks'].items():
        assert [[r['id'],r['ticks']] for r in track]==study['air'][name]
    for key,c in d['sprites'].items():
        assert hashlib.sha256(base64.b64decode(c['src'].split(',')[1])).hexdigest()==study['sourceHashes'][key]
    assert sha(ROOT/study['sourceWeb']/'art/caster-tri.png')==study['sourceHashes']['tri']
    return d

def direction(degrees):
    r=math.radians(degrees)
    return np.array([math.cos(r),math.sin(r)])

def torso(hip,lean):
    transform=rotate(math.radians(lean),A.at(5),np.array(hip,float))
    m=A.base.copy()
    for n in (5,6,15,30,36,37,38):m[n]=transform@A.base[n]
    return m,transform

def arm(m,s,root,goal,hint):
    u,l,_,cap=A.arms[s]
    lengths=np.linalg.norm(A.at(l)-A.at(u)),np.linalg.norm(A.palms[s]-A.at(l))
    elbow,hand=joint(root,np.array(goal,float),*lengths,np.array(hint,float))
    t=aim(A.at(u),A.at(l),root,elbow)
    for n in (u,cap):m[n]=t@A.base[n]
    t=aim(A.at(l),A.palms[s],elbow,hand)
    for n in (l-2,l-1,l):m[n]=t@A.base[n]
    return hand

def leg(m,s,end=None,angles=None):
    u,l,f=A.legs[s]
    root=A.at(u)+m[5,:2,2]-A.at(5)
    a=np.linalg.norm(A.at(l)-A.at(u));b=np.linalg.norm(A.at(f)-A.at(l))
    if end is not None:
        knee,foot=joint(root,np.array(end),a,b,A.at(l))
        assert np.linalg.norm(foot-end)<.01,(end,foot)
        toe=0
    else:
        knee=root+a*direction(angles[0]);foot=knee+b*direction(angles[1])
        toe=math.radians(angles[2])
    m[u]=aim(A.at(u),A.at(l),root,knee)@A.base[u]
    tr=aim(A.at(l),A.at(f),knee,foot)
    for n in (l-1,l):m[n]=tr@A.base[n]
    m[f]=rotate(toe,A.at(f),foot)@A.base[f]

def hands(m):
    return [(m[l]@np.linalg.solve(A.base[l],np.r_[A.palms[s],1.]))[:2]
            for s,(_,l,_,_) in enumerate(A.arms)]

def mix(left,right,u):
    # Rigid shortest-arc FK for airborne transfers, retaining actual start/end soles.
    if u<=0:return left
    if u>=1:return right
    x,p=left;y,q=right
    def rot(a,b):
        r=math.atan2(a[1],a[0]);d=math.atan2(b[1],b[0])-r
        return r+u*math.atan2(math.sin(d),math.cos(d))
    h=x[5,:2,2]*(1-u)+y[5,:2,2]*u
    theta=rot(x[5,:2,0],y[5,:2,0])-math.atan2(A.base[5,1,0],A.base[5,0,0])
    m,_=torso(h,math.degrees(theta))
    for s,(a,b,_,cap) in enumerate(A.arms):
        root=x[a,:2,2]*(1-u)+y[a,:2,2]*u
        for n,group in [(a,[a,cap]),(b,[b-2,b-1,b])]:
            angle=rot(x[n,:2,0],y[n,:2,0])-math.atan2(A.base[n,1,0],A.base[n,0,0])
            tr=rotate(angle,A.at(n),root)
            for j in group:m[j]=tr@A.base[j]
            if n==a:root=(tr@A.base[b])[:2,2]
    for s,(a,b,f) in enumerate(A.legs):
        deg=[math.degrees(rot(x[j,:2,2]-x[i,:2,2],y[j,:2,2]-y[i,:2,2])) for i,j in ((a,b),(b,f))]
        deg.append(math.degrees(rot(x[f,:2,0],y[f,:2,0])-math.atan2(A.base[f,1,0],A.base[f,0,0])))
        leg(m,s,angles=deg)
    return m,hands(m)

def jump_pose(i):
    m=A.base.copy();m[:,:2]=jump_m[i]
    return m,hands(m)

def beam_pose(key):
    # HDBZ order is anatomical. Upper wrist changes as the torso turns.
    k=study['holds'].get(key,key)
    obs=study['keys'][k]
    phase='start' if not key.startswith('2000,') else 'load' if int(key.split(',')[1])<9 else 'push'
    lean={'start':12,'load':-10,'push':12}[phase]
    if k=='2000,8':lean=-5
    if k in ('2000,14','2000,15'):lean=10 if k.endswith('14') else 7
    hip={'start':[-3,-75],'load':[-6,-69],'push':[3,-67]}[phase]
    m,tr=torso(hip,lean)
    palms=[]
    for s,role in enumerate(('right','left')):
        u=A.arms[s][0]
        shoulder=(tr@A.base[u])[:2,2]
        if phase=='start':
            shoulder[0]+=6 if not s else -4
            target=([-27,-128] if k=='230,0' else [5,-119]) if not s else [64,-114]
            hint=[-86,-108] if not s else [75,-100]
        elif phase=='load':
            # Cupped hands flank the charge, upper right arm behind, left forearm across the belt.
            shoulder[0]+=(-14 if s else 12)
            offset=np.array(obs['arms'][role][2])-np.array([54,77] if not s else [64,96])
            target=np.array([-60,-134] if not s else [-51,-112])+offset*.72
            hint=[-95,-153] if not s else [8,-83]
        else:
            shoulder[0]+=27 if not s else -17
            delta=np.array(obs['arms'][role][2])-np.array([238,101] if not s else [242,68])
            target=np.array([85,-123] if not s else [91,-142])+delta*.72
            hint=[30,-80] if not s else [65,-192]
        palms.append(arm(m,s,shoulder,target,hint))
        leg(m,s,end=A.at(A.legs[s][2]))
    return m,palms

def beam(t):
    air=study['air']['beam']
    # Keep AIR order. The uploaded mesh dictates the 144 launch and the beam tail.
    starts=np.cumsum([0]+[n for _,n in air])[:-1]
    slots=[8,12,15,17]+[20+int((i-5)*118/41) for i in starts[4:20]]+[138,144,146,152,158,239,245,251]
    i=max(0,np.searchsorted(slots,t,side='right')-1)
    key=air[i][0]
    pose=beam_pose(key)
    if t<8 or t>254:
        u=t/8 if t<8 else (268-t)/14
        m,p=blend_pose(A,A.base,A.palms,*pose,u)
        for s in range(2):leg(m,s,end=A.at(A.legs[s][2]))
        pose=m,p
    order=A.order() if t<15 or t>=264 else [0,1,2,3,4,5,8,7,10,12,11,6,9]
    if 144<=t<264:order=[0,1,2,3,4,5,7,8,10,12,6,11,9]
    return pose,order,False,key if 8<=t<=254 else '0,0',False

def pressure(t):
    # Use the webpage's actual cast envelope for the three small recoil beats.
    force=float(fx[t]['state']['cast'])
    open_hand=t>=159
    m,tr=torso([-4,-79],10 if open_hand else 14-3*force)
    palms=[]
    for s,(u,l,_,cap) in enumerate(A.arms):
        shoulder=(tr@A.base[u])[:2,2]
        shoulder[0]+=15 if not s else -2
        target=([-34,-153] if not s else [80,-149]) if open_hand else ([39-3*force,-120-4*force] if not s else [66-3*force,-125-4*force])
        palms.append(arm(m,s,shoulder,target,[-50,-70] if not s else [58,-60]))
        # Airborne counterbalance from 2200,7–14. Keep the sightline to the joined hands.
        leg(m,s,angles=([142,69,-35] if not s else [47,68,28]) if not open_hand else
            ([122,89,-37] if not s else [32,116,35]))
    return m,palms

fx=json.loads((ROOT/'assets/presentation/fx/kikoho/source.json').read_text('utf8'))['frames']
jump_ids=[k for k,n in study['air']['jump'] for _ in range(n)]
def kikoho(t):
    # AIR jump start and landing are real exposures. Splice only in midair.
    if t<=26 or t>=179:
        i=max(0,t-8) if t<=26 else min(65,t-149)
        return jump_pose(i),jump['orders'][i],jump['folded_frames'][i],jump_ids[i],False
    if t<35:pose=mix(jump_pose(18),pressure(35),(t-26)/9)
    elif t<159:pose=pressure(t)
    elif t<167:pose=mix(pressure(158),pressure(167),(t-158)/9)
    else:pose=mix(pressure(167),jump_pose(30),(t-167)/12)
    return pose,[0,1,2,3,4,5,7,8,10,12,9,6,11],True,('tri' if t<=158 else '2200,14'),35<=t<=158

def build(id,draft):
    ticks=keys[id] if draft else range(289 if id=='132' else 269)
    poses=[(kikoho if id=='132' else beam)(t) for t in ticks]
    mats=[r[0][0] for r in poses]
    palms=np.array([r[0][1] for r in poses])
    frames=np.asarray([m[:,:2].transpose(0,2,1).reshape(136,6) for m in mats],dtype='<f4')
    refs=[r[3] for r in poses]
    clip={'source':study['source'],'seconds':(len(poses)-1)/60,'rate':60,'loop':False,'source_scale':A.scale,
          'source_kind':'project_air','draft':draft,'frames':base64.b64encode(frames.tobytes()).decode(),
          'orders':[r[1] for r in poses],'folded_frames':[r[2] for r in poses],
          'palms':palms.tolist(),'reference_frames':refs,'source_cels':['anime-tri' if r[4] else r[3] for r in poses],
          'hands':(palms.mean(axis=1) if id=='123' else palms[:,1]).tolist(),'far_hands':palms[:,0].tolist()}
    if id=='132':
        clip['pressure_grip']=[r[4] for r in poses]
        for r,p in zip(poses,palms):
            if r[4]:assert abs(np.linalg.norm(p[0]-p[1])-27.46)<.2,p
    clip['cloth_weights']=fit_sleeves(A.rig,.12)
    rest={slot:[np.zeros((len(rows),2)).tolist()] for slot,rows in clip['cloth_weights'].items()}
    clip['cloth_delta']=bake_sleeves(A.rig,frames,clip['cloth_weights'],False,rest)
    if not draft:
        gate=json.loads((REF/'review.json').read_text('utf8'))[id]
        assert gate['keys']==keys[id] and gate['fingerprint']==digest(build(id,True)) and gate['study']==sha(STUDY)
        sources=[STUDY,REF/'decode.cjs',REF/'review.json',Path(__file__).resolve(),
                 ROOT/'assets/rigs/martial/rig.json',ROOT/'assets/rigs/martial_idle.json']
        if id=='132':sources+=[JUMP,ROOT/study['sourceWeb']/'art/caster-tri.png',ROOT/'assets/presentation/fx/kikoho/source.json']
        clip['sources']={p.relative_to(ROOT).as_posix():sha(p) for p in sources}
    return clip

if __name__=='__main__':
    p=argparse.ArgumentParser()
    group=p.add_mutually_exclusive_group(required=True)
    group.add_argument('--draft',type=Path)
    group.add_argument('--publish',action='store_true')
    args=p.parse_args()
    decode()
    bank={id:build(id,bool(args.draft)) for id in keys}
    for id,b in bank.items():
        name='martial_kame.json' if id=='123' else 'martial_kikoho_web.json'
        file=args.draft/(id+'.json') if args.draft else ROOT/'assets/rigs'/name
        file.write_text(json.dumps(b,separators=(',',':')),'utf8')
        print(id,len(b['orders']),digest(b))
