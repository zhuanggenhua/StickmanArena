"""Original BT3 Goku observations -> calibrated 05_03, without a dash/punch.

Draft mode emits only the observed key poses for the dressed-pose gate. The
runtime sequence is written only by an explicit --publish after that review.
"""
import argparse
import base64
import hashlib
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image
from export_charge import rotate
from gi_skin import bake_sleeves, _areas
from web_pose_adapter import Adapter, aim, joint

ROOT = Path(__file__).resolve().parents[2]
STUDY = ROOT/'tools/rig/solar_study.json'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def pose_fingerprint(clip,indices=None):
    """Identify reviewed joints, skin bindings and depth, before motion review.

    Secondary cloth dynamics depend on the complete trajectory. They are
    validated by bake_sleeves and the subsequent continuous dressed review.
    """
    count=len(clip['orders'])
    ids=list(range(count)) if indices is None else indices
    matrices=np.frombuffer(base64.b64decode(clip['frames']),'<f4').reshape(count,-1,6)
    def rounded(value):return np.round(np.asarray(value,dtype=np.float64),4).tolist()
    payload={'matrices':rounded(matrices[ids]),
             **{k:rounded([clip[k][i] for i in ids]) for k in ('hands','far_hands')},
             **{k:[clip[k][i] for i in ids] for k in ('orders','torso_facing')},
             'cloth_bindings':clip['cloth_weights'],
             'tips':[{**{k:tip[k] for k in ('part','faces')},'active':[tip['active'][i] for i in ids]} for tip in clip['temple_contacts']]}
    return hashlib.sha256(json.dumps(payload,sort_keys=True,separators=(',',':')).encode()).hexdigest()


def build(draft=False):
    study = json.loads(STUDY.read_text('utf8'))
    for path, sha in study['source_files'].items():
        assert digest(ROOT/path) == sha, ('Original reference changed', path)
    assert len(study['source_files']) == 43
    observations = study['observations']
    assert all(k['torso_facing'] == 'front' for k in observations)
    assert all(k['arms']['right'][0][0] < k['arms']['left'][0][0] for k in observations)
    a = Adapter('martial')
    assert a.arms[0][:2] == (7, 10) and a.arms[1][:2] == (16, 19)
    assert a.at(7)[0] < a.at(16)[0], 'Calibrated right/left shoulder identity changed'
    ref = observations[0]
    face = a.face_contact(0, 0)
    face_x = (a.face_contact(.8, 0)-face)/.8
    face_y = (a.face_contact(0, .6)-face)/.6
    calibration=study['project_adaptation']['temple_calibration']
    for path,sha in calibration['assets'].items():
        assert digest(ROOT/path)==sha, ('Target head changed; recalibrate its visible temples',path)
    evidence=ROOT/'tools/animation/work/spartan-28/solar-head-study'
    for path,sha in calibration['evidence'].items():
        assert digest(evidence/path)==sha, ('Target contact evidence changed',path)
    pixels=np.array(Image.open(evidence/'head.png').convert('RGB'))
    samples={(x,y):(u,v) for x,y,u,v in json.loads((evidence/'grid.json').read_text('utf8'))}
    for role,points in calibration['points'].items():
        for x,y in points:
            assert x*(-1 if role=='right' else 1)>0, 'Calibrated temple changed anatomical side'
            u,v=map(round,samples[(x,y)])
            assert pixels[v-1:v+2,u-1:u+2].min()>230, 'Temple is hidden by the actual head/hair'
    for name,value in [('center',face),('x',face_x),('y',face_y)]:
        assert np.allclose(value[:2],calibration['face_axes'][name]), 'Target face coordinates changed'
    face_radius = np.linalg.norm((a.base[a.head]@face_x)[:2])
    source_radius = 43.0
    face_scale = face_radius/source_radius
    scale = abs(a.at(a.hip)[1])/(405-ref['hip'][1])
    reference_torso = np.subtract(ref['neck'], ref['hip'])
    projected = []
    adaptations = []

    def solve(raw, contact=False, neutral=False):
        if neutral:
            return a.base.copy(), [p.copy() for p in a.palms]
        m = a.base.copy()
        hip = a.at(a.hip)+(np.array(raw['hip'])-ref['hip'])*scale
        direction = np.subtract(raw['neck'], raw['hip'])
        observed_angle = math.atan2(reference_torso[0]*direction[1]-reference_torso[1]*direction[0], np.dot(reference_torso, direction))
        # Frontal foreshortening is not a roll in the image plane. Preserve
        # the observed frontal shoulder line rather than inventing a tilt.
        angle = observed_angle
        view_rotation = np.eye(2)
        torso = rotate(angle, a.at(a.hip), hip)
        for node in (5, 6, 15, 30, 36, 37, 38):
            m[node] = torso@a.base[node]
        head = (m[a.head]@face)[:2]
        palms = []
        for side, role in enumerate(('right', 'left')):
            upper, lower, _, sleeve = a.arms[side]
            shoulder = (torso@a.base[upper])[:2, 2]
            p = raw['arms'][role]
            length_a = np.linalg.norm(a.at(lower)-a.at(upper))
            length_b = np.linalg.norm(a.palms[side]-a.at(lower))
            source_upper = view_rotation@np.subtract(p[1],p[0]);source_lower = view_rotation@np.subtract(p[3],p[1])
            hint = shoulder+source_upper/np.linalg.norm(source_upper)*length_a
            wanted = hint+source_lower/np.linalg.norm(source_lower)*length_b
            observed_target = wanted.copy()
            if contact:
                # The approved blank head is proportionally larger and its
                # arms shorter than Goku's. Find the nearest reachable point
                # on the same temple, instead of stretching an arm or moving
                # a shoulder to force an imported anatomical proportion.
                observed_target = head+view_rotation@(np.array(p[3])-raw['head'])*face_scale
                candidates = [
                    (m[a.head]@(face+face_x*x+face_y*y))[:2]
                    for x,y in calibration['points'][role]]
                reachable = [q for q in candidates if abs(length_a-length_b)+.01 < np.linalg.norm(q-shoulder) < length_a+length_b-.01]
                assert reachable, ('No reachable temple on the approved head', role)
                outward=(-1 if side==0 else 1)*(m[a.head]@face_x)[:2]
                outward/=np.linalg.norm(outward)
                open_elbows=[]
                for q in reachable:
                    bend,_=joint(shoulder,q,length_a,length_b,hint)
                    if np.dot(bend-head,outward)>=face_radius*1.2:
                        open_elbows.append(q)
                assert open_elbows,('Temple contact folds elbow into the head',role)
                wanted = min(open_elbows,key=lambda q: np.linalg.norm(q-observed_target))
            elbow, palm = joint(shoulder, wanted, length_a, length_b, hint)
            adaptations.append(float(np.linalg.norm(wanted-observed_target)))
            projected.append(float(np.linalg.norm(palm-wanted)))
            if contact:
                assert np.linalg.norm(palm-wanted) < .001, ('Lost temple contact', role,shoulder,wanted,length_a,length_b,palm)
            turn = aim(a.at(upper), a.at(lower), shoulder, elbow)
            for node in (upper, sleeve):
                m[node] = turn@a.base[node]
            turn = aim(a.at(lower), a.palms[side], elbow, palm)
            for node in (lower-2, lower-1, lower):
                m[node] = turn@a.base[node]
            assert np.allclose(m[upper, :2, 2], (torso@a.base[upper])[:2, 2])
            assert np.allclose((m[lower]@np.linalg.solve(a.base[lower], [*a.palms[side], 1]))[:2], palm)
            palms.append(palm)
        for side, role in enumerate(('right', 'left')):
            upper, lower, foot = a.legs[side]
            root = a.at(upper)+hip-a.at(a.hip)
            # The source keeps floor support; its perspective depth is not
            # authored as extra in-plane sliding of the target shoes.
            end = a.at(foot)
            hint = a.at(lower)+(np.array(raw['legs'][role][0])-ref['legs'][role][0])*scale
            knee, actual = joint(root, end, np.linalg.norm(a.at(lower)-a.at(upper)), np.linalg.norm(a.at(foot)-a.at(lower)), hint)
            assert np.linalg.norm(actual-end) < .001, 'Planted foot became unreachable'
            m[upper] = aim(a.at(upper), a.at(lower), root, knee)@a.base[upper]
            turn = aim(a.at(lower), a.at(foot), knee, end)
            for node in (lower-1, lower):
                m[node] = turn@a.base[node]
            m[foot] = a.base[foot].copy()
        return m, palms

    key_poses = [solve(k, k['frame'] >= 12) for k in observations]
    base, base_palms = solve(ref, neutral=True)
    native = []
    for key, (mat, palms) in zip(observations, key_poses):
        native.append((.2+key['frame']/30, mat, palms, key['frame']))
    samples = [(t, mat, palms, frame) for t, mat, palms, frame in native] if draft else []
    if not draft:
        # Interpolate joint targets, never independently interpolate shoulders
        # or absolute bone matrices. The observed 011->012 snap stays one
        # source exposure long. Only the project idle bridges are eased.
        for tick in range(241):
            t = tick/60
            if t < native[0][0]-1e-7:
                amount = max(0, min(1, (t-.2)/(native[0][0]-.2)))
                amount = amount*amount*(3-2*amount)
                target, palms = key_poses[0]
                # Refit all limbs after blending the body/limb targets.
                mat, palms = blend_pose(a, base, base_palms, target, palms, amount)
                frame = -1
            elif t < native[-1][0]-1e-7:
                i = next(i for i in range(1, len(native)) if native[i][0] >= t-1e-7)
                u = np.clip((t-native[i-1][0])/(native[i][0]-native[i-1][0]),0,1)
                left, right = observations[i-1], observations[i]
                raw = {name: (np.array(left[name])*(1-u)+np.array(right[name])*u).tolist() for name in ('head', 'neck', 'hip')}
                for name in ('arms', 'legs'):
                    raw[name] = {role: (np.array(left[name][role])*(1-u)+np.array(right[name][role])*u).tolist() for role in ('left', 'right')}
                if right['frame'] == 12:
                    # Land on the reviewed temple contact at frame 12, not
                    # one sample later after a free-arm/contact switch.
                    mat, palms = blend_pose(a, *key_poses[i-1], *key_poses[i], u)
                else:
                    mat, palms = solve(raw, left['frame'] >= 12)
                frame = int(round((t-.2)*30))
            elif t <= 1.6:
                mat, palms = key_poses[-1]
                frame = min(23,int(round((t-.2)*30))) if t<=.2+23/30+1e-7 else -3
            else:
                amount = max(0, min(1, (t-1.6)/.4));amount = amount*amount*(3-2*amount)
                mat, palms = blend_pose(a, key_poses[-1][0], key_poses[-1][1], base, base_palms, amount)
                frame = -2
            samples.append((t, mat, palms, frame))
    frames = np.asarray([m[:,:2].transpose(0,2,1).reshape(a.rig['bones'],6) for _,m,_,_ in samples], dtype='<f4')
    order = a.order()
    arm_groups=[[a.parts[n] for n in chain['nodes']] for chain in study['project_adaptation']['occlusion']['arm_groups']]
    moving={a.parts[35],a.parts[30],*(slot for group in arm_groups for slot in group)}
    frontal_order=[slot for slot in order if slot not in moving]+[a.parts[35]]+[slot for group in arm_groups for slot in group]+[a.parts[30]]
    def opened(mat):
        axis=(mat[a.head]@face_x)[:2]
        axis/=np.linalg.norm(axis)
        return all(np.dot(mat[lower,:2,2]-mat[upper,:2,2],axis*(-1 if i==0 else 1))>0
                   for i,(upper,lower,_,_) in enumerate(a.arms))
    assert all(opened(m) for m,_ in key_poses), 'Reviewed source key lost its open shoulders'
    orders=[frontal_order if opened(mat) else order for _,mat,_,_ in samples]
    tips=[]
    for side,node in enumerate((46,45)):
        part=a.rig['parts'][a.parts[node]]
        x=np.array([row[0][1] for row in part['weights']])
        faces=np.array(part['indices']).reshape(-1,3)
        # Original rounded palm and blue wrist cuff, the distal 31% of the
        # mesh. The forearm shaft stays below the head and sleeve root.
        cap=faces[np.min(x[faces],axis=1)>=x.max()-.74].flatten().tolist()
        assert len(cap)==21, ('Recheck original palm/cuff boundary',node,cap)
        active=[]
        for _,mat,palms,_ in samples:
            p=np.linalg.solve(mat[a.head],np.r_[palms[side],1])-face
            xy=np.linalg.lstsq(np.array([face_x[:2],face_y[:2]]).T,p[:2],rcond=None)[0]
            active.append(bool(opened(mat) and .6<=abs(xy[0])<=1.15 and -.7<=xy[1]<=.25))
        tips.append({'part':a.parts[node],'faces':cap,'active':active,'region':'original palm and wrist cuff; forearm shaft excluded'})
    clip = {'source':'Original BT3 adult Goku Solar Flare, observed frames 004/008/011/012/018; project idle entry/recovery. No post-flash attack borrowing.',
            'source_kind':'original_reference','seconds':4.0,'loop':False,'source_scale':a.scale,
            'orders':orders,'temple_contacts':tips,
            'frames':base64.b64encode(frames.tobytes()).decode(),
            'hands':[p[1].tolist() for _,_,p,_ in samples],
            'far_hands':[p[0].tolist() for _,_,p,_ in samples],
            'source_cels':[('source-'+str(frame).zfill(3)) if frame>=0 else {-1:'project-entry',-2:'project-recovery',-3:'project-hold'}[frame] for _,_,_,frame in samples],
            'reference_frames':[frame for _,_,_,frame in samples],
            'torso_facing':['front']*len(samples),
            'provenance':{'study':'tools/rig/solar_study.json','study_sha256':digest(STUDY),
                          'sources':study['source_files'],'rig_sha256':digest(ROOT/'assets/rigs/martial/rig.json'),
                          'idle_sha256':digest(ROOT/'assets/rigs/martial_idle.json')},
            'review':{'draft':draft,'times':[t for t,_,_,_ in samples], 'max_reach_projection':max(projected),
                      'max_reference_contact_adaptation':max(adaptations),
                      'viewpoint_adaptation':'Observed frontal image-plane angle only. Depth foreshortening is not replaced by a sideways roll; project hold and stationary recovery omit the visible source turn/continuation.',
                      'occlusion':'Complete arm groups above torso, each sleeve covers its forearm root, head/hair above forearms. Only original rounded palm caps can overlap temples. Idle grouping changes on actual elbow opening, not reference-frame sign.'}}
    # The guard-specific cap fit folds inside out when both arms are raised.
    # Inspect the original authored sleeve bindings at the dressed-pose gate;
    # never suppress the non-inverted-mesh check to publish a collapsed cap.
    clip['cloth_weights'] = {str(i):p['weights'] for i,p in enumerate(a.rig['parts']) if p['node'] in (14,20)}
    sleeve_rest = {slot:[np.zeros((len(rows),2)).tolist()] for slot,rows in clip['cloth_weights'].items()}
    clip['cloth_delta'] = bake_sleeves(a.rig, frames, clip['cloth_weights'], False, sleeve_rest)
    # The raised-arm binding is different from the approved idle fitting.
    # Bridge actual skinned vertex shapes during the project entry/recovery,
    # keeping the reviewed raised poses and all cloth inversion checks.
    def skin(rows,mat):
        return np.array([sum((mat[b]@np.array([x,y,1]))[:2]*w for b,x,y,w in row) for row in rows])
    for slot,rows in clip['cloth_weights'].items():
        part=a.rig['parts'][int(slot)];cap=part['node']
        idle_rows=a.idle['cloth_weights'][slot]
        idle_delta=np.array(a.idle['cloth_delta'][slot][0])
        source=_areas(np.array(part['uv'])*1024,np.array(part['indices']).reshape(-1,3))
        changed=[]
        for i,(t,mat,_,_) in enumerate(samples):
            if t<.2:amount=1.0
            elif t<native[0][0]:
                u=(t-.2)/(native[0][0]-.2);amount=1-u*u*(3-2*u)
            else:
                u=np.clip((t-1.6)/.4,0,1);amount=u*u*(3-2*u)
            goal=skin(rows,mat)
            idle_offset=idle_delta@np.linalg.inv(a.base[cap,:2,:2]).T@mat[cap,:2,:2].T
            shape=skin(idle_rows,mat)+idle_offset-goal
            delta=np.array(clip['cloth_delta'][slot][i])*(1-amount)+shape*amount
            delta=np.round(delta,4)
            assert np.all(_areas(goal+delta,np.array(part['indices']).reshape(-1,3))/source>1e-5),('Idle/sleeve shape bridge inverted',slot,t)
            changed.append(delta.tolist())
        clip['cloth_delta'][slot]=changed
    clip['review']['cloth_bridge']='Actual approved idle skin vertices at entry/after recovery; reviewed raised-arm binding retained. Dynamic cloth and shape bridge both checked for inverted faces.'
    clip['review']['sleeve_binding'] = 'Original source sleeve joint, unchanged UVs; guard-specific seam fit fails at raised-arm angles. Dressed-pose review required.'
    determinant = np.linalg.det(frames.reshape(-1,a.rig['bones'],3,2)[:,:,:2].transpose(0,1,3,2))
    assert np.allclose(determinant, determinant[0], atol=.001, rtol=.0001), 'Bone scaling changed during the action'
    if not draft:
        for bone in (7,10,16,19):
            step=np.linalg.norm(np.diff(frames[96:121,bone,4:6],axis=0),axis=1)
            assert max(step)<8, ('Recovery elbow branch jump',bone,float(max(step)))
    assert max(projected) < .001, ('Actual calibrated contact is unreachable',max(projected))
    if not draft:
        gate=study['project_adaptation']['key_pose_gate']
        assert gate['status']=='passed' and pose_fingerprint(clip,[20,28,34,36,48])==gate['pose_sha256'], 'Dressed poses changed after independent review; repeat the key-pose gate'
        for path,sha in gate['evidence'].items():
            assert digest(ROOT/path)==sha, ('Reviewed dressed-pose evidence changed',path)
    return clip, study


def blend_pose(a, left, left_palms, right, right_palms, u):
    """Project-only idle bridges with continuous original-length limb angles."""
    m = a.base.copy()
    hip = left[a.hip,:2,2]*(1-u)+right[a.hip,:2,2]*u
    la = math.atan2(left[5,1,0], left[5,0,0]);ra = math.atan2(right[5,1,0],right[5,0,0])
    original = math.atan2(a.base[5,1,0],a.base[5,0,0])
    torso = rotate((la*(1-u)+ra*u)-original, a.at(a.hip), hip)
    for node in (5,6,15,30,36,37,38):m[node]=torso@a.base[node]
    palms = []
    for i,(upper,lower,_,cap) in enumerate(a.arms):
        shoulder=(torso@a.base[upper])[:2,2]
        # A straight palm path can pass through the shoulder and force IK
        # to switch elbow branches. Interpolate the actual limb angles and
        # use forward kinematics for the project entry/recovery instead.
        def direction(v,w):
            la=math.atan2(v[1],v[0]);ra=math.atan2(w[1],w[0])
            angle=la+math.atan2(math.sin(ra-la),math.cos(ra-la))*u
            return np.array([math.cos(angle),math.sin(angle)])
        arm=direction(left[lower,:2,2]-left[upper,:2,2],right[lower,:2,2]-right[upper,:2,2])
        forearm=direction(left_palms[i]-left[lower,:2,2],right_palms[i]-right[lower,:2,2])
        elbow=shoulder+arm*np.linalg.norm(a.at(lower)-a.at(upper))
        palm=elbow+forearm*np.linalg.norm(a.palms[i]-a.at(lower))
        turn=aim(a.at(upper),a.at(lower),shoulder,elbow)
        for node in (upper,cap):m[node]=turn@a.base[node]
        turn=aim(a.at(lower),a.palms[i],elbow,palm)
        for node in (lower-2,lower-1,lower):m[node]=turn@a.base[node]
        palms.append(palm)
    for upper,lower,foot in a.legs:
        root=a.at(upper)+hip-a.at(a.hip);end=a.at(foot)
        hint=left[lower,:2,2]*(1-u)+right[lower,:2,2]*u
        knee,_=joint(root,end,np.linalg.norm(a.at(lower)-a.at(upper)),np.linalg.norm(a.at(foot)-a.at(lower)),hint)
        m[upper]=aim(a.at(upper),a.at(lower),root,knee)@a.base[upper]
        turn=aim(a.at(lower),a.at(foot),knee,end)
        for node in (lower-1,lower):m[node]=turn@a.base[node]
    return m,palms


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--draft',type=Path)
    parser.add_argument('--publish',action='store_true')
    args=parser.parse_args()
    assert bool(args.draft) != args.publish, 'Choose the observed key-pose gate or the reviewed runtime bake'
    clip,study=build(draft=bool(args.draft))
    destination=args.draft if args.draft else ROOT/'assets/rigs/martial_solar_web.json'
    destination.parent.mkdir(parents=True,exist_ok=True)
    destination.write_text(json.dumps(clip,separators=(',',':')),'utf8')
    print('SOLAR_REFERENCE_DRAFT_OK' if args.draft else 'SOLAR_REFERENCE_BAKE_OK',len(clip['orders']),clip['review']['max_reach_projection'])
