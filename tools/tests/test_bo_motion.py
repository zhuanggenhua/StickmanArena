"""Keep the reference study, runtime pose and published preview on one bake."""
import contextlib
import io
import json
import base64
import numpy as np
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / 'tools/rig'), str(ROOT / 'tools/animation/work/spartan-28')]
import bake_bo
import pack_clone_ranged


class BoMotion(unittest.TestCase):
    def test_original_swapped_shoulder_input_is_rejected_before_baking(self):
        wrong = json.loads((ROOT / 'tools/tests/fixtures/bo-swapped-shoulders.json').read_text('utf8'))
        with self.assertRaisesRegex(AssertionError, 'Independent shoulders'):
            bake_bo.validate_study(wrong)

    def test_asset_names_cannot_reverse_the_calibrated_anatomical_sides(self):
        study = json.loads(bake_bo.STUDY.read_text('utf8'))
        arms = study['rig_arms']
        arms['left'], arms['right'] = arms['right'], arms['left']
        with tempfile.TemporaryDirectory(prefix='bo-wrong-arm-') as directory:
            altered = Path(directory) / 'study.json'
            altered.write_text(json.dumps(study, ensure_ascii=False), 'utf8')
            with patch.object(bake_bo, 'STUDY', altered):
                with self.assertRaisesRegex(AssertionError, 'calibrated front-facing screen-left chain'):
                    bake_bo.export(publish=False)

    def test_shoulders_inherit_torso_and_emitter_stays_on_the_calibrated_arm(self):
        with contextlib.redirect_stdout(io.StringIO()):
            clip, study = bake_bo.export(publish=False)
        rig = json.loads((ROOT / 'assets/rigs/martial/rig.json').read_text('utf8'))
        idle = json.loads((ROOT / 'assets/rigs/martial_idle.json').read_text('utf8'))
        count = rig['bones']
        def matrices(raw):
            packed = np.frombuffer(base64.b64decode(raw), '<f4').reshape(-1, count, 3, 2)
            result = np.tile(np.eye(3), (len(packed), count, 1, 1))
            result[:, :, :2] = packed.transpose(0, 1, 3, 2)
            return result
        rest = matrices(idle['frames'])[0]
        frames = matrices(clip['frames'])
        right, left = study['rig_arms']['right'], study['rig_arms']['left']
        self.assertLess(rest[right['upper'], 0, 2], rest[left['upper'], 0, 2], 'Front-facing right arm must be on screen left')
        self.assertEqual(clip['emitter']['hand_part'], right['hand_part'])
        hand = next(p for p in rig['parts'] if p['node'] == right['hand_part'])
        self.assertEqual({w[0] for row in hand['weights'] for w in row}, {right['lower']})
        for tick, frame in enumerate(frames):
            for side, arm in enumerate((left, right)):
                local = np.linalg.solve(rest[5], [*rest[arm['upper'], :2, 2], 1])
                inherited = (frame[5] @ local)[:2]
                np.testing.assert_allclose(frame[arm['upper'], :2, 2], inherited, atol=.001)
                np.testing.assert_allclose(study['joints'][tick]['shoulders'][side], inherited, atol=.001)
            vertices = [sum((frame[bone] @ [x, y, 1])[:2] * weight for bone, x, y, weight in row) for row in hand['weights']]
            joint = study['joints'][tick]
            direction = np.subtract(joint['wrists'][1], joint['elbows'][1])
            palm = max(vertices, key=lambda p: np.dot(p-joint['elbows'][1], direction))
            np.testing.assert_allclose(clip['hands'][tick], palm, atol=.001)
            self.assertEqual(joint['torso_facing'], clip['torso_facing'][tick])
        self.assertEqual(clip['torso_facing'][15:17], ['front', 'back'])
        self.assertEqual(clip['torso_facing'][27:29], ['back', 'front'])

    def test_key_pose_arm_directions_come_from_the_original_trace(self):
        with contextlib.redirect_stdout(io.StringIO()):
            _, study = bake_bo.export(publish=False)
        def direction(a, b):
            delta = np.subtract(b, a)
            return delta / np.linalg.norm(delta)
        for key in study['keys']:
            if key['frame'] == 1173:
                continue
            joints = study['joints'][key['tick']]
            for side, role in enumerate(('left', 'right')):
                if key['target']['arms'][role] != 'source':
                    continue
                source = [key['points'][study['point_names'].index(f'{role}_{name}')] for name in ('shoulder', 'elbow', 'wrist')]
                np.testing.assert_allclose(direction(joints['shoulders'][side], joints['elbows'][side]), direction(source[0], source[1]), atol=.00001)
                np.testing.assert_allclose(direction(joints['elbows'][side], joints['wrists'][side]), direction(source[1], source[2]), atol=.00001)

    def test_pack_reads_the_complete_bake_without_rewriting_runtime(self):
        paths = [ROOT / 'assets/rigs/martial_bo.json', ROOT / 'assets/presentation/fx/bo/source.json']
        before = [p.read_bytes() for p in paths]
        with contextlib.redirect_stdout(io.StringIO()):
            clip, study = bake_bo.export(publish=False)
        self.assertEqual([p.read_bytes() for p in paths], before)
        self.assertEqual(clip['release'], study['release_tick'] / study['rate'])
        self.assertEqual(len(study['joints']), len(clip['orders']))
        self.assertEqual(len(study['joints']), 49)
        self.assertEqual(len(study['runtime_keys']), len(study['keys']))
        self.assertEqual(study['joints'][0], study['joints'][-1])
        for key in study['runtime_keys']:
            self.assertEqual(key['joints'], study['joints'][key['tick']])
        self.assertEqual(pack_clone_ranged.validate_source(ROOT)['pose_sha256'], bake_bo.digest(paths[0]))

    def test_stale_study_is_rejected_without_overwriting_runtime(self):
        pose = ROOT / 'assets/rigs/martial_bo.json'
        before = pose.read_bytes()
        study = json.loads(bake_bo.STUDY.read_text('utf8'))
        study['keys'][0]['phase'] += ' (changed source)'
        with tempfile.TemporaryDirectory(prefix='bo-stale-study-') as directory:
            altered = Path(directory) / 'study.json'
            altered.write_text(json.dumps(study, ensure_ascii=False), 'utf8')
            with patch.object(bake_bo, 'STUDY', altered):
                with self.assertRaisesRegex(AssertionError, 'bake and recapture'):
                    bake_bo.export(publish=False)
        self.assertEqual(pose.read_bytes(), before)


if __name__ == '__main__':
    unittest.main()
