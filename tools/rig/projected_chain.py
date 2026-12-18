"""Bound the projection of an existing two-segment chain. No new rig nodes."""
import base64
import numpy as np


def bind_xy(rig):
    raw = np.frombuffer(base64.b64decode(rig['motions']['Idle']['frames']),'<f4')
    return raw.reshape(-1, rig['bones'], 6)[0, :, 4:].astype(float)


def hinge(root, end, guide, limits, side=None):
    """Two-circle IK. Retain the traced bend side and limit foreshortening.
    limits are (shortest, longest) visible lengths for the two segments.
    """
    root, end, guide = map(np.asarray, (root, end, guide))
    span = end-root
    distance = np.linalg.norm(span)
    axis = span/distance
    normal = np.array([-axis[1],axis[0]])
    if side is None:
        side = 1 if (guide-root)@normal >= 0 else -1
    length = np.array([np.linalg.norm(guide-root), np.linalg.norm(guide-end)])
    lo,hi = np.array(limits, dtype=float).T
    length = np.clip(length,lo,hi)
    if length.sum() < distance:
        room = hi-length
        if hi.sum()+1e-5 < distance:
            raise ValueError(f'Unreachable target: {distance:.2f} > {hi.sum()}')
        length += (distance-length.sum())*room/room.sum()
    a,b = length
    if abs(a-b)>distance:
        raise ValueError('Incompatible foreshortening at fold')
    along = (a*a-b*b+distance*distance)/(2*distance)
    height = np.sqrt(max(0.,a*a-along*along))
    return root+axis*along+normal*side*height

