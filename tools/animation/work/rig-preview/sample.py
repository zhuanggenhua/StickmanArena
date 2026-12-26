"""Bake the equipped player's cloth channel and sample it on an isolated desktop."""
from pathlib import Path
import base64
import json
import subprocess
import sys
import numpy as np

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT/'tools/rig'))
from gi_skin import bake_sleeves


def prepare(clip, outfit):
    """Resolve the equipped outfit's channels for both native and reviewed samples."""
    if outfit not in ('ninja', 'martial', 'spartan'):
        raise ValueError('Unknown outfit')
    assets = ROOT/'assets/rigs'
    rig = json.loads((assets/('spartan' if outfit == 'spartan' else 'martial')/'rig.json').read_text('utf8'))
    idle = json.loads((assets/f'{outfit}_idle.json').read_text('utf8'))
    if set(clip) != {'frames', 'orders', 'seconds', 'loop'}:
        raise ValueError('Only pose, order and timing are valid motion inputs')
    frames = np.frombuffer(base64.b64decode(clip['frames']), '<f4').reshape(len(clip['orders']), rig['bones'], 6)
    if outfit == 'spartan':
        shield = next(i for i, part in enumerate(rig['parts']) if part['node'] == 143)
        clip.update(shield_part=shield, shield_inner=[order[0] == shield for order in clip['orders']])
    if outfit == 'martial':
        # The existing 05_03 binding owns the actual influences. Only cloth motion
        # is simulated, via the same source as martial_idle and martial_bo.
        weights = idle['cloth_weights']
        cloth = bake_sleeves(rig, frames, weights, False, idle['cloth_delta'])
        resting = np.all(frames == frames[0], axis=(1, 2))
        for i in np.flatnonzero(resting):
            for slot in weights:
                cloth[slot][i] = idle['cloth_delta'][slot][0]
        # DuelBody already owns both trouser cuts. Its standing inseam crosses the
        # shin when a knee reaches hip height. Use the existing folded cut there,
        # independent of action name, without changing slots, meshes or weights.
        xy = frames.reshape(len(frames), -1, 3, 2)[:, :, 2]
        knees = xy[:, [25, 29]]
        thighs = knees - xy[:, [23, 27]]
        shins = xy[:, [134, 135]] - knees
        raised = thighs[:, :, 1] <= .1 * np.linalg.norm(thighs, axis=2)
        bent = (thighs * shins).sum(axis=2) < 0
        clip.update(cloth_weights=weights, cloth_delta=cloth, folded_gi=(raised | bent).any(axis=1).tolist())
    return clip


def sample(exe, folder, outfit):
    clip = prepare(json.loads((folder/'motion.json').read_text('utf8')), outfit)
    (folder/'clip.json').write_text(json.dumps(clip, separators=(',', ':')), 'utf8')
    desktop = ROOT/'.agents/skills/godot-visual-validation/scripts/desktop.py'
    subprocess.run([sys.executable, '-B', '-X', 'utf8', desktop, '--godot', exe, '--project', ROOT,
                    '--script', HERE/'capture.gd', '--log', folder/'capture.log', '--size', '1280x720',
                    '--timeout', '240', '--', folder, outfit], check=True)


if __name__ == '__main__':
    if sys.argv[1] == '--prepare':
        json.dump(prepare(json.load(sys.stdin), sys.argv[2]), sys.stdout, separators=(',', ':'))
    else:
        sample(Path(sys.argv[1]), Path(sys.argv[2]).resolve(), sys.argv[3])
