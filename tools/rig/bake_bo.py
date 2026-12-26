"""113: hand-authored source studies -> pose-only transforms on the existing rig."""
import base64
import hashlib
import json
import math
from pathlib import Path

import numpy as np
from export_charge import rotate
from gi_skin import bake_sleeves, fit_sleeves
from martial_guard import GUARD_KEYS

ROOT = Path(__file__).resolve().parents[2]
STUDY = Path(__file__).with_name('bo_study.json')


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def read_study():
    data = json.loads(STUDY.read_text('utf8'))
    validate_study(data)
    assert data['rig'] == '05_03_PF' and data['rate'] == 60
    assert [k['tick'] for k in data['keys']] == sorted({k['tick'] for k in data['keys']})
    assert next(k for k in data['keys'] if k['tick'] == data['release_tick'])['frame'] == 1136
    for key in data['keys']:
        assert len(key['points']) == 15
        source = ROOT / data['source_folder'] / 'frames' / f'source-{key["frame"]}.webp'
        assert source.is_file(), source
        key['source_sha256'] = digest(source)
    data['study_sha256'] = digest(STUDY)
    return data


def validate_study(data):
    assert data.get('version') == 2, 'Independent shoulders are forbidden; use calibrated arms and torso facing'
    assert data['emitter'] == 'right'
    assert set(data['rig_arms']) == {'left', 'right'}
    for key in data['keys']:
        target = key['target']
        assert isinstance(target, dict) and set(target) == {
            'hip', 'torso_angle', 'knees', 'ankles', 'arms', 'head_angle', 'feet_angle'
        }, 'Independent shoulders are forbidden in pose input'
        assert key['torso_facing'] in ('front', 'back')
        assert set(target['arms']) == {'left', 'right'}
        assert all(arm in ('source', 'guard') for arm in target['arms'].values()), 'Use source directions or the approved guard, never detached joint coordinates'
        left, right = (np.array(key['points'][i]) for i in (3, 6))
        assert (right[0] > left[0]) == (key['torso_facing'] == 'back'), 'Source arm labels disagree with the traced torso facing'


def body_transform(hip, angle, facing, pivot):
    reflection = np.eye(3)
    if facing == 'back':
        reflection[0, 0] = -1.0
        reflection[0, 2] = 2 * pivot[0]
    return rotate(math.radians(angle), pivot, hip) @ reflection


def pose_vector(key, pivot, base, study):
    target, facing = key['target'], key['torso_facing']
    result = [*target['hip'], target['torso_angle']]
    for knee, ankle in zip(target['knees'], target['ankles']):
        result.extend([*knee, *ankle])
    for role in ('left', 'right'):
        arm = study['rig_arms'][role]
        at = lambda node: base[node, :2, 2]
        slot = 11 + 4 * arm['guard_index']
        rest_elbow = np.array(GUARD_KEYS[0][1][slot:slot+2])
        rest_palm = np.array(GUARD_KEYS[0][1][slot+2:slot+4])
        torso = body_transform(target['hip'], target['torso_angle'], facing, pivot)
        if target['arms'][role] == 'source':
            points = [np.array(key['points'][study['point_names'].index(f'{role}_{name}')]) for name in ('shoulder', 'elbow', 'wrist')]
            upper_direction, lower_direction = points[1]-points[0], points[2]-points[1]
            shoulder = (torso @ [*at(arm['upper']), 1])[:2]
            elbow = shoulder + upper_direction / np.linalg.norm(upper_direction) * np.linalg.norm(at(arm['lower'])-at(arm['upper']))
            palm = elbow + lower_direction / np.linalg.norm(lower_direction) * np.linalg.norm(rest_palm-rest_elbow)
        else:
            elbow = (torso @ [*rest_elbow, 1])[:2]
            palm = (torso @ [*rest_palm, 1])[:2]
        # Interpolate in the body's coordinate frame. Screen-space interpolation
        # across a front/back cut would pull an arm through the other shoulder.
        inverse = np.linalg.inv(torso)
        for point in (elbow, palm):
            result.extend((inverse @ [*point, 1])[:2])
    return [*result, target['head_angle'], *target['feet_angle']]


def export(publish=True):
    study = read_study()
    rig = json.loads((ROOT / 'assets/rigs/martial/rig.json').read_text('utf8'))
    idle_path = ROOT / 'assets/rigs/martial_idle.json'
    idle = json.loads(idle_path.read_text('utf8'))
    base = np.tile(np.eye(3), (rig['bones'], 1, 1))
    base[:, :2] = np.frombuffer(base64.b64decode(idle['frames']), '<f4').reshape(-1, rig['bones'], 3, 2)[0].transpose(0, 2, 1)
    at = lambda node: base[node, :2, 2].copy()
    assert at(study['rig_arms']['right']['upper'])[0] < at(study['rig_arms']['left']['upper'])[0], 'Anatomical right must match the calibrated front-facing screen-left chain'
    guard = GUARD_KEYS[0][1]
    neutral = [*guard[:11]]
    neutral[2] = 0.0
    for role in ('left', 'right'):
        arm = study['rig_arms'][role]
        assert rig['paths'][arm['upper']] == arm['path'], 'Calibrated rig chain changed'
        slot = 11 + 4 * arm['guard_index']
        neutral.extend(guard[slot:slot+4])
    neutral.extend(guard[19:22])
    end = round(study['seconds'] * study['rate'])
    keys = [(0, neutral), *[(k['tick'], neutral if k['frame'] == 1173 else pose_vector(k, at(5), base, study)) for k in study['keys']], (end, neutral)]
    frames, orders, hands, joints, errors, facings = [], [], [], [], [], []
    nodes = {part['node']: i for i, part in enumerate(rig['parts'])}
    for tick in range(end + 1):
        i = next(n for n in range(1, len(keys)) if keys[n][0] >= tick)
        start, a = keys[i - 1]
        stop, b = keys[i]
        u = (tick - start) / (stop - start)
        u = u*u*(3-2*u)
        pose = np.array(a)*(1-u) + np.array(b)*u
        mat = base.copy()

        def move(transform, *indices):
            for node in indices:
                mat[node] = transform @ base[node]

        def aim(origin, original_end, target_origin, target_end):
            old, new = original_end-origin, target_end-target_origin
            turn = math.atan2(old[0]*new[1]-old[1]*new[0], np.dot(old, new))
            return rotate(turn, origin, target_origin)

        facing = next((k['torso_facing'] for k in reversed(study['keys']) if k['tick'] <= tick), 'front')
        facings.append(facing)
        torso = body_transform(pose[:2], pose[2], facing, at(5))
        move(torso, 5, 6, 15, 30, 36, 37, 38)
        head = (mat[30] @ [.44, -.55, 1])[:2]
        mat[30] = rotate(math.radians(pose[19]), head, head) @ mat[30]
        actual = dict(hip=pose[:2].tolist(), shoulders=[], elbows=[], wrists=[], knees=[], ankles=[], toes=[], torso_facing=facing)
        for side, (upper, lower, ankle) in enumerate([(23, 25, 134), (27, 29, 135)]):
            root = at(upper) + pose[:2] - at(5)
            knee = pose[3+4*side:5+4*side]
            foot = pose[5+4*side:7+4*side]
            # Existing segment lengths remain fixed. The study selects the IK bend.
            length_a, length_b = np.linalg.norm(at(lower)-at(upper)), np.linalg.norm(at(ankle)-at(lower))
            delta = foot-root
            distance = np.linalg.norm(delta)
            assert abs(length_a-length_b) < distance < length_a+length_b, (tick, side, distance)
            along = (length_a**2-length_b**2+distance**2)/(2*distance)
            height = math.sqrt(max(0, length_a**2-along**2))
            axis = delta/distance
            normal = np.array([-axis[1], axis[0]])
            candidates = [root+axis*along+sign*normal*height for sign in (-1, 1)]
            solved = min(candidates, key=lambda p: np.linalg.norm(p-knee))
            move(aim(at(upper), at(lower), root, solved), upper)
            move(aim(at(lower), at(ankle), solved, foot), lower-1, lower)
            move(rotate(math.radians(pose[20+side]), at(ankle), foot), ankle)
            actual['knees'].append(solved.tolist())
            actual['ankles'].append(foot.tolist())
            toe = np.array([-15.0 if side == 0 else 15.0, 1.0])
            toe = np.array([[math.cos(math.radians(pose[20+side])), -math.sin(math.radians(pose[20+side]))],
                            [math.sin(math.radians(pose[20+side])), math.cos(math.radians(pose[20+side]))]]) @ toe
            actual['toes'].append((foot+toe).tolist())
        for side, role in enumerate(('left', 'right')):
            arm = study['rig_arms'][role]
            upper, lower, sleeve = (arm[name] for name in ('upper', 'lower', 'sleeve'))
            shoulder = (torso @ [*at(upper), 1])[:2]
            traced_elbow = (torso @ [*pose[11+4*side:13+4*side], 1])[:2]
            traced_wrist = (torso @ [*pose[13+4*side:15+4*side], 1])[:2]
            # The original arm has a short, fixed upper segment. The outer
            # hand end includes an intentional palm offset from that pivot.
            # Project traced screen joints onto these two existing rig lengths.
            upper_length = np.linalg.norm(at(lower)-at(upper))
            shoulder_delta = traced_elbow-shoulder
            shoulder_delta /= np.linalg.norm(shoulder_delta)
            elbow = shoulder + shoulder_delta*upper_length
            slot = 11 + 4 * arm['guard_index']
            palm_rest = np.array(guard[slot+2:slot+4])
            palm_length = np.linalg.norm(palm_rest-np.array(guard[slot:slot+2]))
            hand_delta = traced_wrist-elbow
            hand_delta /= np.linalg.norm(hand_delta)
            wrist = elbow + hand_delta*palm_length
            old_wrist = palm_rest
            rest_elbow = (torso @ [*at(lower), 1])[:2]
            upper_turn = aim(shoulder, rest_elbow, shoulder, elbow) @ torso
            move(upper_turn, upper, sleeve)
            solved_elbow = (upper_turn @ [*at(lower), 1])[:2]
            posed_wrist = (upper_turn @ [*old_wrist, 1])[:2]
            forearm = aim(solved_elbow, posed_wrist, solved_elbow, wrist) @ upper_turn
            move(forearm, lower-2, lower-1, lower)
            solved_wrist = (forearm @ [*old_wrist, 1])[:2]
            actual['shoulders'].append(shoulder.tolist())
            actual['elbows'].append(solved_elbow.tolist())
            actual['wrists'].append(solved_wrist.tolist())
            errors.append(float(np.linalg.norm(solved_wrist-wrist)))
            actual['elbows'][-1] = solved_elbow.tolist()
            actual['wrists'][-1] = solved_wrist.tolist()
        order = idle['orders'][0].copy()
        # The calibrated emitting arm stays the same through the body turn.
        if facing == 'back':
            for node in (20, 45, 43):
                order.remove(nodes[node]); order.insert(0, nodes[node])
            for node in (14, 44, 46):
                order.remove(nodes[node]); order.append(nodes[node])
        # Use the actual right-forearm skin extremity, including its original palm.
        emitter = study['rig_arms'][study['emitter']]
        skin = rig['parts'][nodes[emitter['hand_part']]]
        assert {w[0] for row in skin['weights'] for w in row} == {emitter['lower']}, 'Emitter hand belongs to a different chain'
        vertices = [sum((mat[bone] @ [x,y,1])[:2]*weight for bone,x,y,weight in row) for row in skin['weights']]
        direction = np.subtract(actual['wrists'][1], actual['elbows'][1])
        tip = max(vertices, key=lambda p: np.dot(p-actual['elbows'][1], direction))
        hands.append(tip.tolist())
        actual['neck'] = mat[36, :2, 2].tolist()
        actual['head'] = (mat[30] @ [.44, -.55, 1])[:2].tolist()
        frames.append(mat[:, :2].transpose(0,2,1).reshape(-1,6))
        orders.append(order)
        joints.append(actual)
    matrices = np.asarray(frames, dtype='<f4')
    # A wrong refit must fail before overwriting runtime data: no animated scaling.
    determinants = np.linalg.det(matrices.reshape(-1,rig['bones'],3,2)[:,:,:2].transpose(0,1,3,2))
    assert np.allclose(abs(determinants), abs(determinants[0]), rtol=1e-4, atol=.001)
    for tick, sample in enumerate(matrices):
        absolute = np.tile(np.eye(3), (rig['bones'], 1, 1))
        absolute[:, :2] = sample.reshape(-1, 3, 2).transpose(0, 2, 1)
        for role, arm in study['rig_arms'].items():
            local = np.linalg.solve(base[5], [*at(arm['upper']), 1])
            inherited = (absolute[5] @ local)[:2]
            assert np.allclose(absolute[arm['upper'], :2, 2], inherited, atol=.001), ('Detached shoulder', tick, role)
    assert np.allclose(matrices[0], matrices[-1])
    assert max(errors) < .01, max(errors)
    provenance = dict(study='tools/rig/bo_study.json', study_sha256=study['study_sha256'],
                      idle_sha256=digest(idle_path), rig_sha256=digest(ROOT / 'assets/rigs/martial/rig.json'))
    clip = dict(source='DBFZ BV1SC4114711 #1128-1138; right-arm recovery study #1140; single-shot adaptation',
                seconds=study['seconds'], release=study['release_tick']/60, loop=False,
                orders=orders, hands=hands, provenance=provenance, torso_facing=facings,
                emitter=dict(role=study['emitter'], **study['rig_arms'][study['emitter']]),
                frames=base64.b64encode(matrices.tobytes()).decode())
    # Preserve the approved costume's existing skin and bind data verbatim.
    clip['cloth_weights'] = fit_sleeves(rig, rig.get('seam_pin', .39))
    clip['cloth_delta'] = bake_sleeves(rig, matrices, clip['cloth_weights'], False, idle['cloth_delta'],
                                      orientation=np.array([1 if facing == 'front' else -1 for facing in facings]))
    dest = ROOT / 'assets/rigs/martial_bo.json'
    encoded = json.dumps(clip, separators=(',', ':'))
    if publish:
        dest.write_text(encoded, 'utf8')
    else:
        assert dest.read_text('utf8') == encoded, 'Bo runtime pose is stale; bake and recapture before packaging'
    source_manifest_path = ROOT / 'assets/presentation/fx/bo/source.json'
    if publish and source_manifest_path.is_file():
        manifest = json.loads(source_manifest_path.read_text('utf8'))
        manifest['pose_sha256'] = digest(dest)
        manifest['sources'].pop('tools/animation/outputs/ninja-sharingan.html', None)
        manifest['sources']['tools/rig/bo_study.json'] = study['study_sha256']
        manifest['sources']['assets/rigs/martial/rig.json'] = provenance['rig_sha256']
        manifest['sources']['assets/rigs/martial_idle.json'] = provenance['idle_sha256']
        manifest['action'] = dict(pose='assets/rigs/martial_bo.json', study='tools/rig/bo_study.json',
                                  pose_sha256=manifest['pose_sha256'], study_sha256=study['study_sha256'],
                                  rig_sha256=provenance['rig_sha256'], idle_sha256=provenance['idle_sha256'],
                                  rate=60, samples=len(frames), release_tick=study['release_tick'])
        source_manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, separators=(',', ':')), 'utf8')
    study['neutral'] = neutral
    study['joints'] = joints
    study['runtime_provenance'] = provenance
    study['runtime_keys'] = [dict(tick=k['tick'], frame=k['frame'], phase=k['phase'], support=k['support'], joints=joints[k['tick']]) for k in study['keys']]
    print('BO_MOTION_OK', len(frames), 'max_wrist_projection_error', round(max(errors), 3))
    return clip, study


if __name__ == '__main__':
    export()
