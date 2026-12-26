"""Detect the previously shipped frontal white face during the rear-facing cast.

Reads actual full-viewport captures and the renderer's projected head landmarks.
This is a regression for that visible defect, not a substitute for motion review.
"""
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image


def face_fraction(image, landmarks):
    center, right, down = np.asarray(landmarks, dtype=float)
    basis = np.column_stack((right-center, down-center))
    pixels = np.asarray(Image.open(image).convert('RGB'))
    yy, xx = np.mgrid[:pixels.shape[0], :pixels.shape[1]]
    local = np.linalg.solve(basis, np.stack((xx-center[0], yy-center[1])).reshape(2, -1))
    interior = np.sum(local*local, axis=0).reshape(xx.shape) < .75**2
    white = np.min(pixels, axis=2) > 210
    return float(np.mean(white[interior]))


def check(folder, old_folder=None):
    capture = json.loads((folder / 'ranged-single-0.json').read_text('utf8'))
    results = []
    for index in (3, 6, 7):
        frame = capture['frames'][index]
        appearance = frame['appearance'][0]
        fraction = face_fraction(folder / frame['image'], appearance['head'])
        back = appearance['facing'] == 'back'
        assert fraction < .15 if back else fraction > .55, (frame['time'], appearance['facing'], fraction)
        result = dict(time=frame['time'], facing=appearance['facing'], white_face_fraction=round(fraction, 4))
        if old_folder is not None and back:
            old = face_fraction(old_folder / frame['image'], appearance['head'])
            assert old > .55, ('The original frontal-face defect was not reproduced', old)
            result['old_white_face_fraction'] = round(old, 4)
        results.append(result)
    return results


if __name__ == '__main__':
    print(json.dumps(check(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else None), ensure_ascii=False, indent=2))
