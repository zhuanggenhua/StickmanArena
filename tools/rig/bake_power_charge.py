"""Original Mikel8888 AIR 500/501 observations; no generated motion inputs.

First export --draft to inspect all five dressed source poses. Only --publish
accepts a reviewed key-pose fingerprint and writes the actual action banks.
"""
import argparse,base64,hashlib,json,math
from pathlib import Path
import numpy as np
from export_charge import rotate
from web_pose_adapter import Adapter,aim,joint
from bake_solar_motion import blend_pose
from gi_skin import bake_sleeves,fit_sleeves,_areas

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'tools/animation/work/spartan-28/power-charge-original/source.json'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()

def bridge_pose(a,left,left_palms,right,right_palms,u):
    m,p=blend_pose(a,left,left_palms,right,right_palms,u)
    m[a.head,:2,2]=left[a.head,:2,2]*(1-u)+right[a.head,:2,2]*u
    for upper,lower,foot in a.legs:
        root=a.at(upper)+m[a.hip,:2,2]-a.at(a.hip)
        end=left[foot,:2,2]*(1-u)+right[foot,:2,2]*u
        hint=left[lower,:2,2]*(1-u)+right[lower,:2,2]*u
        knee,reachable=joint(root,end,np.linalg.norm(a.at(lower)-a.at(upper)),np.linalg.norm(a.at(foot)-a.at(lower)),hint)
        assert np.linalg.norm(reachable-end)<.001,'Idle foot bridge is unreachable'
        m[upper]=aim(a.at(upper),a.at(lower),root,knee)@a.base[upper]
        turn=aim(a.at(lower),a.at(foot),knee,end)
        for node in (lower-1,lower):m[node]=turn@a.base[node]
        m[foot,:2,2]=end
    return m,p
def build(draft=False,web=True):
    source=json.loads(SOURCE.read_text('utf8'))
    for name,digest in source['files'].items():assert sha(SOURCE.parent/name)==digest,('Original changed',name)
    if not draft:
        gate=source.get('key_pose_gate',{})
        assert gate.get('status')=='passed' and gate.get('fingerprint')==key_fingerprint(build(True)),'Dressed source poses need independent review before continuous baking'
        assert len(gate.get('evidence',{}))>=5,'Missing actual dressed-pose evidence'
        for path,digest in gate['evidence'].items():assert sha(ROOT/path)==digest,('Reviewed evidence changed',path)
    a=Adapter('martial');poses={};palms={}
    assert a.arms[0][:2]==(7,10) and a.arms[1][:2]==(16,19),'Original anatomical arm bindings changed'
    for observed in source['observations']:
        key=observed['sprite'][1];m=a.base.copy()
        lift={2:-12.,0:-21.,1:-20.,3:0.,4:2.}[key]
        hip=a.at(a.hip)+np.array([0,lift])
        vector=np.subtract(observed['neck'],observed['hip'])
        angle=math.atan2(vector[0],-vector[1])*.35
        torso=rotate(angle,a.at(a.hip),hip)
        for node in (5,6,15,30,36,37,38):m[node]=torso@a.base[node]
        # The source dips its head under the raised wrists. Project that
        # neck flexion onto the front-facing rig without scaling the head.
        if key in (2,0,1):m[a.head,1,2]+=4 if key==2 else 8
        hands=[]
        for side,role in enumerate(('right','left')):
            upper,lower,_,cap=a.arms[side]
            shoulder=(torso@a.base[upper])[:2,2]
            p=np.array(observed['arms'][role],float)
            u=p[1]-p[0];v=p[2]-p[1]
            elbow=shoulder+u/np.linalg.norm(u)*np.linalg.norm(a.at(lower)-a.at(upper))
            hand=elbow+v/np.linalg.norm(v)*np.linalg.norm(a.palms[side]-a.at(lower))
            if key==2:
                wanted=(m[a.head]@a.face_contact(-.55 if side==0 else .60,.04))[:2]
                elbow,hand=joint(shoulder,wanted,np.linalg.norm(a.at(lower)-a.at(upper)),np.linalg.norm(a.palms[side]-a.at(lower)),shoulder+[-80 if side==0 else 80,0])
            elif key in (0,1):
                face=(m[a.head]@a.face_contact(0,0))[:2]
                wanted=face+np.array([11 if side==0 else -11,-8.])
                elbow,hand=joint(shoulder,wanted,np.linalg.norm(a.at(lower)-a.at(upper)),np.linalg.norm(a.palms[side]-a.at(lower)),shoulder+[-80 if side==0 else 80,0])
                assert (hand[0]-face[0])*(1 if side==0 else -1)>0,'Crossed wrists changed identity'
            elif key in (3,4):
                # Preserve the source shoulder-to-fist result. Normalizing
                # the two segment directions separately reverses its small
                # downward component on this short-armed character.
                net=p[2]-p[0]
                reach=np.linalg.norm(hand-shoulder)
                wanted=shoulder+net/np.linalg.norm(net)*reach
                elbow,hand=joint(shoulder,wanted,np.linalg.norm(a.at(lower)-a.at(upper)),np.linalg.norm(a.palms[side]-a.at(lower)),shoulder+u*5)
                assert elbow[1]>hand[1],('Charge forearm must bend up',key,role)
                assert hand[1]>shoulder[1],('Charge fist must finish below shoulder',key,side)
            turn=aim(a.at(upper),a.at(lower),shoulder,elbow)
            for node in (upper,cap):m[node]=turn@a.base[node]
            turn=aim(a.at(lower),a.palms[side],elbow,hand)
            for node in (lower-2,lower-1,lower):m[node]=turn@a.base[node]
            hands.append(hand)
        for side,role in enumerate(('right','left')):
            upper,lower,foot=a.legs[side];p=np.array(observed['legs'][role],float)
            root=a.at(upper)+hip-a.at(a.hip)
            end=np.array([(p[2,0]-111)*1.55,-10.])
            hint=root+(p[1]-p[0])*1.55
            # Reject the inward IK branch: it crosses the two knees even
            # though neither original leg crosses the other in these cels.
            hint[0]=min(root[0],end[0])-100 if side==0 else max(root[0],end[0])+100
            knee,reachable=joint(root,end,np.linalg.norm(a.at(lower)-a.at(upper)),np.linalg.norm(a.at(foot)-a.at(lower)),hint)
            assert np.linalg.norm(reachable-end)<.001,('Source foot unreachable',key,role)
            m[upper]=aim(a.at(upper),a.at(lower),root,knee)@a.base[upper]
            turn=aim(a.at(lower),a.at(foot),knee,end)
            for node in (lower-1,lower):m[node]=turn@a.base[node]
            m[foot][:2,2]=end
        poses[key]=m;palms[key]=hands
        assert m[134,0,2]<m[135,0,2] and m[25,0,2]<m[29,0,2],'Charge legs crossed'
    if draft:
        samples=[(i/60,poses[k],palms[k],k,0.) for i,k in enumerate((2,0,1,3,4))]
    else:
        samples=[]
        # Register the source downbeat on the gain cue of each battle profile.
        gain,release,last=(40,132,186) if web else (16,40,63)
        start=gain-10
        enter=max(0,start-12)
        for tick in range(last+1):
            t=tick/60
            if tick<start:
                u=max(0,tick-enter)/(start-enter);u=u*u*(3-2*u)
                m,p=bridge_pose(a,a.base,a.palms,poses[2],palms[2],u);key=-1;bridge=1-u
            elif tick<release:
                age=tick-start
                key=2 if age<2 else 0 if age<5 else 1 if age<10 else (3 if (age-10)%10<5 else 4)
                m,p=poses[key],palms[key];bridge=0.
            elif tick<release+12:
                key=3 if tick<release+2 else 4;m,p=poses[key],palms[key];bridge=0.
            else:
                u=min(1,(tick-release-11)/min(15,last-release-11));u=u*u*(3-2*u)
                m,p=bridge_pose(a,poses[4],palms[4],a.base,a.palms,u);key=-2;bridge=u
            if bridge==1:m,p=a.base,a.palms
            samples.append((t,m,p,key,bridge))
    frames=np.asarray([m[:,:2].transpose(0,2,1).reshape(a.rig['bones'],6) for _,m,_,_,_ in samples],dtype='<f4')
    # Only the raised pose brings the forearm and its cuff in front.
    order=a.order();parts=a.parts
    groups=[[parts[n] for n in (44,46,14)],[parts[n] for n in (43,45,20)]]
    moving={parts[35],parts[30],*(n for g in groups for n in g)}
    frontal=[n for n in order if n not in moving]+[parts[35]]+groups[0]+groups[1]+[parts[30]]
    orders=[frontal if k in (2,0,1) or (k==-1 and bridge<.6) else a.order()
            for _,_,_,k,bridge in samples]
    clip={'source':'Mikel8888 Goku AIR 500 / 501; original 200,2/0/1/3/4; exact 60Hz source exposures with project idle bridges',
      'source_kind':'original_reference','seconds':(len(samples)-int(web))/60,'loop':False,'source_scale':a.scale,
      'frames':base64.b64encode(frames.tobytes()).decode(),'orders':orders,
      'hands':[p[1].tolist() for _,_,p,_,_ in samples],'far_hands':[p[0].tolist() for _,_,p,_,_ in samples],
      'source_cels':['200-'+str(k) if k>=0 else 'project-entry' if k==-1 else 'project-recovery' for _,_,_,k,_ in samples],
      'effect_reference_cel':'seal','reference_frames':[k for _,_,_,k,_ in samples],
      'provenance':{'study':SOURCE.relative_to(ROOT).as_posix(),'study_sha256':sha(SOURCE),
        'rig_sha256':sha(ROOT/'assets/rigs/martial/rig.json'),'idle_sha256':sha(ROOT/'assets/rigs/martial_idle.json')},
      'review':{'draft':draft,'fixed_bone_lengths':True,'source_exposure':'500: 2,3,5 then 5/5 loop; 501:2,10','profile':'draft' if draft else ('web' if web else 'classic')}}
    tips=[]
    for node in (44,14,43,20,46,45):
        part=a.rig['parts'][parts[node]]
        tips.append({'part':parts[node],'faces':part['indices'],'active':[k in (0,1) or (node in (46,45) and (k==2 or (k==-1 and u<.35))) for _,_,_,k,u in samples]})
    clip['temple_contacts']=tips
    clip['review']['proportion_adaptation']='Original crown-height crossing lowered to nearest reachable upper-face crossing on fixed short arms and the approved large head. Raised forearms and palms overlap the face; the flexed arms move in front only during the crossed pose.'
    # Use the same gi shoulder seam as idle. The full idle pin folds the
    # far cap inside out on the raised cross, so keep its maximum at .28.
    clip['cloth_weights']=fit_sleeves(a.rig,seam_pin=.28)
    rest={slot:[np.zeros((len(rows),2)).tolist()] for slot,rows in clip['cloth_weights'].items()}
    clip['cloth_delta']=bake_sleeves(a.rig,frames,clip['cloth_weights'],False,rest)
    def skin(rows,m):return np.array([sum((m[b]@np.array([x,y,1]))[:2]*w for b,x,y,w in row) for row in rows])
    for slot,rows in clip['cloth_weights'].items():
        part=a.rig['parts'][int(slot)];cap=part['node'];idle_rows=a.idle['cloth_weights'][slot]
        idle_delta=np.array(a.idle['cloth_delta'][slot][0]);faces=np.array(part['indices']).reshape(-1,3)
        source_area=_areas(np.array(part['uv'])*1024,faces)
        for i,(_,m,_,_,u) in enumerate(samples):
            base=skin(rows,m);offset=idle_delta@np.linalg.inv(a.base[cap,:2,:2]).T@m[cap,:2,:2].T
            delta=np.array(clip['cloth_delta'][slot][i])*(1-u)+(skin(idle_rows,m)+offset-base)*u
            assert np.all(_areas(base+delta,faces)/source_area>1e-5),('Inverted sleeve',slot,i)
            clip['cloth_delta'][slot][i]=np.round(delta,4).tolist()
    return clip

def key_fingerprint(clip):
    return hashlib.sha256(json.dumps({k:clip[k] for k in ('frames','orders','hands','far_hands','cloth_weights','temple_contacts')},sort_keys=True).encode()).hexdigest()

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--draft',type=Path);p.add_argument('--publish',action='store_true');args=p.parse_args()
    assert bool(args.draft)!=args.publish
    clip=build(bool(args.draft))
    if args.draft:destinations=[args.draft]
    else:
        classic=build(web=False)
        (ROOT/'assets/rigs/martial_charge.json').write_text(json.dumps(classic,separators=(',',':')),'utf8')
        destinations=[ROOT/'assets/rigs/martial_charge_web.json']
    for dest in destinations:dest.write_text(json.dumps(clip,separators=(',',':')),'utf8')
    print('POWER_CHARGE_DRAFT_OK' if args.draft else 'POWER_CHARGE_BAKE_OK',len(clip['orders']),key_fingerprint(clip))
