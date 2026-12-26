"""Mikel8888 original AIR20/21 grounded approach, distinct from AIR100 flight."""
import argparse,base64,hashlib,json,math
from pathlib import Path
import numpy as np
from export_charge import rotate
from web_pose_adapter import Adapter,aim,joint
from gi_skin import bake_sleeves,fit_sleeves

ROOT=Path(__file__).resolve().parents[2]
STUDY=ROOT/'tools/animation/work/spartan-28/martial-approach-original/source.json'
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def fingerprint(clip):return hashlib.sha256(json.dumps({k:clip[k] for k in ('frames','orders','hands','far_hands','cloth_weights')},sort_keys=True).encode()).hexdigest()
def build(draft=False,back=False):
    study=json.loads(STUDY.read_text('utf8'));a=Adapter('martial');keys=[];hands=[]
    for file,digest in study['files'].items():assert sha(STUDY.parent/file)==digest,('Original approach changed',file)
    if not draft:
        gate=study.get('key_pose_gate',{})
        assert gate.get('status')=='passed' and gate.get('fingerprint')==fingerprint(build(True)),'Original approach dressed poses need independent review before continuous baking'
        assert len(gate.get('evidence',{}))>=6,'Missing actual dressed approach evidence'
        for path,digest in gate['evidence'].items():assert sha(ROOT/path)==digest,('Approach evidence changed',path)
    for pose in study['observations']:
        m=a.base.copy();hip=a.at(a.hip)+(np.array(pose['hip'])-[111,111])*1.4
        v=np.subtract(pose['neck'],pose['hip']);angle=math.atan2(v[0],-v[1])*.35
        torso=rotate(angle,a.at(a.hip),hip)
        for node in (5,6,15,30,36,37,38):m[node]=torso@a.base[node]
        palms=[]
        for side,role in enumerate(('right','left')):
            upper,lower,_,cap=a.arms[side];p=np.array(pose['arms'][role])
            shoulder=(torso@a.base[upper])[:2,2]
            la=np.linalg.norm(a.at(lower)-a.at(upper));lb=np.linalg.norm(a.palms[side]-a.at(lower))
            u=p[1]-p[0];v=p[2]-p[1]
            elbow=shoulder+u/np.linalg.norm(u)*la
            palm=elbow+v/np.linalg.norm(v)*lb
            actual_u=elbow-shoulder;actual_v=palm-elbow
            assert abs(np.dot(actual_u,actual_v)/(la*lb)-np.dot(u,v)/(np.linalg.norm(u)*np.linalg.norm(v)))<1e-7,'Original guarded elbow angle changed'
            turn=aim(a.at(upper),a.at(lower),shoulder,elbow)
            for node in (upper,cap):m[node]=turn@a.base[node]
            turn=aim(a.at(lower),a.palms[side],elbow,palm)
            for node in (lower-2,lower-1,lower):m[node]=turn@a.base[node]
            palms.append(palm)
        for side,role in enumerate(('right','left')):
            upper,lower,foot=a.legs[side];p=np.array(pose['legs'][role]);root=a.at(upper)+hip-a.at(a.hip)
            end=(p[2]-[110,155])*[1.55,1.];end[1]-=10
            hint=root+(p[1]-p[0])*1.55
            hint[0]=min(root[0],end[0])-100 if side==0 else max(root[0],end[0])+100
            knee,actual=joint(root,end,np.linalg.norm(a.at(lower)-a.at(upper)),np.linalg.norm(a.at(foot)-a.at(lower)),hint)
            assert np.linalg.norm(actual-end)<.001,('Approach source contact unreachable',pose['sprite'],role)
            m[upper]=aim(a.at(upper),a.at(lower),root,knee)@a.base[upper]
            turn=aim(a.at(lower),a.at(foot),knee,end)
            for node in (lower-1,lower):m[node]=turn@a.base[node]
            m[foot,:2,2]=end
        assert m[25,0,2]<m[29,0,2] and m[134,0,2]<m[135,0,2],'Approach legs crossed'
        keys.append(m);hands.append(palms)
    ids=list(range(6)) if draft else np.repeat(study['back' if back else 'forward'],4).tolist()
    frames=np.asarray([keys[i][:,:2].transpose(0,2,1).reshape(a.rig['bones'],6) for i in ids],dtype='<f4')
    clip={'source':'Mikel8888 adult normal Goku original AIR '+('21' if back else '20')+'; ground S/S, original 4-tick exposures; no AIR100 reuse',
          'source_kind':'original_reference','seconds':len(ids)/60,'loop':not draft,'frames':base64.b64encode(frames.tobytes()).decode(),
          'orders':[a.order() for _ in ids],'hands':[hands[i][1].tolist() for i in ids],'far_hands':[hands[i][0].tolist() for i in ids],
          'source_cels':['20-'+str(i) for i in ids],'reference_frames':ids,'source_scale':a.scale,
          'provenance':{'study':STUDY.relative_to(ROOT).as_posix(),'study_sha256':sha(STUDY),'rig_sha256':sha(ROOT/'assets/rigs/martial/rig.json')},
          'review':{'draft':draft,'fixed_bone_lengths':True,'ground_speed_source':2,'source_reference_pixel_height':111}}
    # The open guard exposes the armhole. Bind the sleeve cap to the coat
    # while the cuff follows the arm, including on the reverse cycle.
    clip['cloth_weights']=fit_sleeves(a.rig)
    for rows in clip['cloth_weights'].values():
        assert any(b==5 and w>.3 for row in rows for b,x,y,w in row), 'Unbound shoulder seam'
    rest={slot:[np.zeros((len(rows),2)).tolist()] for slot,rows in clip['cloth_weights'].items()}
    clip['cloth_delta']=bake_sleeves(a.rig,frames,clip['cloth_weights'],not draft,rest)
    return clip
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--draft',type=Path);p.add_argument('--publish',action='store_true');args=p.parse_args();assert bool(args.draft)!=args.publish
    if args.draft:
        clip=build(True);args.draft.write_text(json.dumps(clip,separators=(',',':')),'utf8');print('MARTIAL_APPROACH_DRAFT_OK',fingerprint(clip))
    else:
        for back,name in [(False,'martial_approach'),(True,'martial_retreat')]:
            clip=build(back=back);(ROOT/f'assets/rigs/{name}.json').write_text(json.dumps(clip,separators=(',',':')),'utf8')
        print('MARTIAL_APPROACH_BAKE_OK')
