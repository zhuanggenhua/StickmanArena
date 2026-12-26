"""Regression for dropped capture frames being packaged as an apparently valid video."""
import importlib.util
from pathlib import Path
import unittest

SOURCE = Path(__file__).resolve().parents[1] / 'animation/work/spartan-28/pack_clone_combat.py'
spec = importlib.util.spec_from_file_location('clone_pack', SOURCE)
pack = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pack)


class CaptureTiming(unittest.TestCase):
    def capture(self, times):
        return {'frames': [{'time': time, 'actors': [[0, 0, 'Idle', 0, 1]]} for time in times]}

    def test_exact_twenty_hz(self):
        self.assertEqual(pack.validate_timing(self.capture([0, .05, .1, .15])), 20)

    def test_missing_frame_cannot_be_replaced_by_average_fps(self):
        with self.assertRaisesRegex(AssertionError, 'Nonuniform capture'):
            pack.validate_timing(self.capture([0, .05, .19, .27]))

    def test_first_frame_cannot_start_after_movement(self):
        with self.assertRaisesRegex(AssertionError, 'zero frame'):
            pack.validate_timing(self.capture([.1275877, .26, .39]))

    def test_zero_pose_must_be_idle(self):
        capture = self.capture([0, .05])
        capture['frames'][0]['actors'][0][2] = 'Run'
        with self.assertRaisesRegex(AssertionError, 'idle pose'):
            pack.validate_timing(capture)


if __name__ == '__main__':
    unittest.main()
