"""122. Reproject the uploaded flight sequence onto 05_03, without baking camera motion."""
import argparse,base64,hashlib,json,math
from pathlib import Path
import numpy as np
from export_charge import rotate
from web_pose_adapter import Adapter,aim,joint
from bake_solar_motion import blend_pose
from gi_skin import bake_sleeves

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'tools/animation/work/spartan-28/flight-original/source.json'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()

def direction(deg):
    r=math.radians(deg)
    return np.array([math.cos(r),math.sin(r)])

def angle(v):
    return math.degrees(math.atan2(v[1],v[0]))

def pose(a,v,ground):
    m=a.base.copy()
    hip=a.at(a.hip)+[0,v[0]]
    torso=rotate(math.radians(v[1]),a.at(a.hip),hip)
    for node in (5,6,15,30,36,37,38):m[node]=torso@a.base[node]
    palms=[]
    for side,(upper,lower,_,cap) in enumerate(a.arms):
        shoulder=(torso@a.base[upper])[:2,2]
        elbow=shoulder+direction(v[2+2*side])*np.linalg.norm(a.at(lower)-a.at(upper))
        palm=elbow+direction(v[3+2*side])*np.linalg.norm(a.palms[side]-a.at(lower))
        turn=aim(a.at(upper),a.at(lower),shoulder,elbow)
        for node in (upper,cap):m[node]=turn@a.base[node]
        turn=aim(a.at(lower),a.palms[side],elbow,palm)
        for node in (lower-2,lower-1,lower):m[node]=turn@a.base[node]
        palms.append(palm)
    for side,(upper,lower,foot) in enumerate(a.legs):
        root=a.at(upper)+hip-a.at(a.hip)
        l1=np.linalg.norm(a.at(lower)-a.at(upper))
        l2=np.linalg.norm(a.at(foot)-a.at(lower))
        if ground:
            knee,end=joint(root,a.at(foot),l1,l2,a.at(lower))
            assert np.linalg.norm(end-a.at(foot))<.001
        else:
            knee=root+direction(v[6+2*side])*l1
            end=knee+direction(v[7+2*side])*l2
        m[upper]=aim(a.at(upper),a.at(lower),root,knee)@a.base[upper]
        turn=aim(a.at(lower),a.at(foot),knee,end)
        for node in (lower-1,lower):m[node]=turn@a.base[node]
        toe=math.radians(180-v[10] if side==0 else v[11])-angle_rad(a.base[foot]) if not ground else 0.
        m[foot]=rotate(toe,a.at(foot),end)@a.base[foot]
    return m,palms

def angle_rad(m):return math.atan2(m[1,0],m[0,0])

def fingerprint(clip):
    keys=('frames','orders','hands','far_hands','cloth_weights','cloth_delta','folded_frames','reference_frames')
    return hashlib.sha256(json.dumps({k:clip[k] for k in keys},sort_keys=True).encode()).hexdigest()

def build(draft):
    s=json.loads(SOURCE.read_text('utf8'))
    for path,digest in s['files'].items():assert sha(ROOT/path)==digest,path
    if not draft:
        gate=s['key_pose_gate']
        assert gate['status']=='passed' and gate['fingerprint']==fingerprint(build(True))
        assert len(gate['evidence'])==len(s['observations'])
        # Reviewed images are temporary. Keep their digests and bind approval
        # to regenerated matrices, sleeve motion, hands and drawing order.
        assert set(gate['evidence'])=={f"frame-{k['frame']:03}.png" for k in s['observations']}
        assert all(len(bytes.fromhex(v))==32 for v in gate['evidence'].values())
    a=Adapter('martial')
    assert a.arms[0][:2]==(7,10) and a.legs[0]==(23,25,134)
    keys=s['observations']
    ticks=[k['tick'] for k in keys]
    refs=[k['frame'] for k in keys]
    values=np.array([s['projection'][str(i)] for i in refs],float)
    # At lift-off transfer the support IK angles to the flight FK chains.
    last_ground=ticks.index(32)
    v=values[last_ground]
    m,_=pose(a,v,True)
    for side,(u,l,f) in enumerate(a.legs):
        v[6+2*side:8+2*side]=[angle(m[l,:2,2]-m[u,:2,2]),angle(m[f,:2,2]-m[l,:2,2])]
        v[10+side]=0.
    heights=json.loads((ROOT/'assets/presentation/fx/flight/source.json').read_text('utf8'))['frames']
    samples=[]
    for t in (ticks if draft else range(241)):
        v=[np.interp(t,ticks,column) for column in values.T]
        m,p=pose(a,v,t<=32)
        # The web root eases up only after 0.52 s. Clear both boot soles
        # during take-off before allowing the trailing leg to straighten.
        if 32<t<53:
            bottom=max(m[f,1,2]+18*abs(m[f,1,0])/np.linalg.norm(m[f,:2,0])+9 for f in (134,135))
            v[0]-=max(0,bottom-heights[t]['height']*.95+1)
            m,p=pose(a,v,False)
        if t<ticks[0]:
            u=t/ticks[0]
            m,p=blend_pose(a,a.base,a.palms,m,p,u*u*(3-2*u))
        samples.append((m,p,round(np.interp(t,ticks,refs)),t))
    frames=np.asarray([m[:,:2].transpose(0,2,1).reshape(a.rig['bones'],6) for m,*_ in samples],dtype='<f4')
    order=a.order()
    near=[a.parts[n] for n in (46,14,44)]
    front=[i for i in order if i not in near+[a.parts[30]]]+near+[a.parts[30]]
    clip={'source':s['source'],'source_kind':'original_reference','seconds':4.,'loop':False,'source_scale':a.scale,
          'frames':base64.b64encode(frames.tobytes()).decode(),
          'orders':[front if t>=6 else order for *_,t in samples],
          'folded_frames':[t>32 for *_,t in samples],
          'hands':[p[1].tolist() for _,p,_,_ in samples],'far_hands':[p[0].tolist() for _,p,_,_ in samples],
          'source_cels':[f'zero-{i:03}' for _,_,i,t in samples],'reference_frames':[i for _,_,i,t in samples],
          'review':{'draft':draft,'limits':s['limits']},
          'provenance':{p.relative_to(ROOT).as_posix():sha(p) for p in [SOURCE,Path(__file__).resolve(),ROOT/'assets/rigs/martial/rig.json',ROOT/'assets/rigs/martial_idle.json']}}
    clip['cloth_weights']={str(i):part['weights'] for i,part in enumerate(a.rig['parts']) if part['node'] in (14,20)}
    rest={slot:[np.zeros((len(rows),2)).tolist()] for slot,rows in clip['cloth_weights'].items()}
    clip['cloth_delta']=bake_sleeves(a.rig,frames,clip['cloth_weights'],False,rest)
    return clip

if __name__=='__main__':
    p=argparse.ArgumentParser()
    mode=p.add_mutually_exclusive_group(required=True)
    mode.add_argument('--draft',type=Path)
    mode.add_argument('--publish',action='store_true')
    args=p.parse_args()
    clip=build(bool(args.draft))
    dest=args.draft or ROOT/'assets/rigs/martial_flight_web.json'
    dest.write_text(json.dumps(clip,separators=(',',':')),'utf8')
    print('FLIGHT_OK',len(clip['orders']),fingerprint(clip))
