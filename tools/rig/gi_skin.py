"""Fit the two 05_03 gi sleeves in bind space, without touching the shared atlas."""
import base64
import numpy as np


AXES = {14: ([96,203],[54,320]), 20: ([42,54],[125,146])}

def fit_sleeves(rig, seam_pin=.39):
    raw = np.frombuffer(base64.b64decode(rig["motions"]["Idle"]["frames"]),
                        "<f4").reshape(-1, rig["bones"], 3, 2)[0]
    bind = np.tile(np.eye(3), (rig["bones"], 1, 1))
    bind[:, :2] = raw.transpose(0, 2, 1)
    result = {}
    for index, part in enumerate(rig["parts"]):
        sleeve = part["node"]
        if sleeve not in (14, 20):
            continue
        arm = 7 if sleeve == 14 else 16
        shoulder = bind[arm, :2, 2]
        axis = bind[arm + 3, :2, 2] - shoulder
        normal = np.array([-axis[1], axis[0]]) / np.linalg.norm(axis)
        # Atlas seam and cuff centres define the cloth axes, independent of pose.
        cap, cuff = AXES[sleeve]
        uv_axis = np.subtract(cuff, cap)
        along, across = uv_axis / np.linalg.norm(uv_axis)
        weights = []
        for uv in part["uv"]:
            du, dv = np.multiply(uv, 1024) - cap
            t = (along*du + across*dv)/np.linalg.norm(uv_axis)
            side = (along*dv - across*du)*.286
            # Only the cap follows the shoulder seam. Leave the cuff fully free.
            blend = float(np.clip((.58-t)/.58, 0, 1))
            pin = seam_pin*blend*blend*(3-2*blend)
            # 05_03 near sleeve has an open medial edge. Cover the armhole
            # above the armpit, tapering to the unchanged cuff.
            if sleeve == 14:
                side -= 6.4 * np.clip((du+6)/18,0,1)*np.clip((.94-t)/.45,0,1)
            point = shoulder + axis*(1.01*t-.35+(.18*max(0,1-t) if sleeve==14 else 0)) + normal*side
            seam = shoulder + [(10 if arm == 7 else -10), -16] + axis*.65*t + normal*side
            row = []
            for bone, target, weight in [(sleeve,point,1-pin),(5,seam,pin)]:
                if weight:
                    x,y,_ = np.linalg.solve(bind[bone], [*target,1])
                    row.append([bone,x,y,weight])
            weights.append(row)
        result[str(index)] = weights
    assert len(result) == 2
    return result



def _areas(vertices, triangles):
    tri = vertices[..., triangles, :]
    return np.linalg.det(tri[..., 1:, :] - tri[..., :1, :])


def simulate(target, triangles, free, loop):
    # Position-based dynamics in projected model units. The rest lengths
    # follow foreshortening, so cloth tension never straightens a bent arm.
    edges = np.stack((triangles, np.roll(triangles, 1, axis=1)), -1)
    a,b = np.unique(np.sort(edges.reshape(-1,2)), axis=0).T
    mass = free[:, None]
    share = mass / np.maximum(1, np.bincount(np.r_[a,b])[:,None])
    dt = (.66 / len(target)) if loop else 1/60
    pos = target[0].copy()
    velocity = np.zeros_like(pos)
    delta = np.zeros_like(target)
    # Settle over repeated cycles before recording. Charge blends into the
    # exact same cloth state as guard on both sides of the transition.
    for step in range(len(target)*(4 if loop else 1)):
        i = step % len(target)
        goal = target[i]
        prev = target[i-1] if loop or i else goal
        rest = np.linalg.norm(goal[b]-goal[a], axis=1, keepdims=True)
        predicted = pos + .82*velocity + [0., 1850*dt*dt]
        x = goal + mass*.84*(predicted-goal)
        for _ in range(7):
            diff = x[b]-x[a]
            correction = diff*(1-rest/np.maximum(np.linalg.norm(diff,axis=1,keepdims=True),1e-8))
            shift = np.zeros_like(x)
            np.add.at(shift,a,correction)
            np.add.at(shift,b,-correction)
            x += .73*share*shift
            dist = np.linalg.norm(x-goal,axis=1,keepdims=True)
            x = goal+(x-goal)*np.minimum(1, mass*3.4/np.maximum(dist,1e-8))
        # Limit compression of thin triangles during a direction reversal.
        ratio = _areas(x, triangles)/_areas(goal, triangles)
        while np.min(ratio)<.45:
            x = (goal+x)*.5
            ratio = _areas(x, triangles)/_areas(goal, triangles)
        velocity = (x-pos)*.65 + (goal-prev)*.35
        pos = x
        delta[i] = x-goal
    return delta


def bake_sleeves(rig, frames, fitted, loop, idle=None, orientation=None):
    matrices = frames.reshape(len(frames), rig["bones"], 3, 2)
    result = {}
    parity = np.ones((len(frames), 1)) if orientation is None else np.asarray(orientation).reshape(-1, 1)
    if parity.shape != (len(frames), 1) or not np.isin(parity, [-1, 1]).all():
        raise ValueError('Expected one front/back parity per frame')
    for slot, rows in fitted.items():
        part = rig["parts"][int(slot)]
        tris = np.array(part["indices"]).reshape(-1, 3)
        positions = []
        for row in rows:
            if not np.isclose(sum(w for _, _, _, w in row), 1):
                raise ValueError(f"Non-unit sleeve weights in part {slot}")
            positions.append(sum(np.array([x,y,1]) @ matrices[:,bone] * w
                                 for bone,x,y,w in row))
        goal = np.stack(positions,axis=1)
        uv = np.array(part["uv"])*1024
        source = _areas(uv,tris)
        if not np.all(_areas(goal,tris)/source * parity > 1e-5):
            raise ValueError(f"Collapsed base mesh in sleeve {slot}")
        cap,cuff = AXES[part["node"]]
        axis = np.subtract(cuff,cap)
        t = (uv-cap)@axis / (axis@axis)
        free = np.clip((t-.34)/.55,0,1)
        delta = simulate(goal,tris,free,loop)
        if not loop:
            for j in range(4):
                for idx in (j,-1-j):
                    delta[idx] = (j/4)*delta[idx]+(1-j/4)*np.array(idle[slot][0])
        delta = np.round(delta,4)
        if not np.all(_areas(goal+delta,tris)/source * parity > 1e-5) or np.any(delta[:,free==0]):
            raise ValueError(f"Invalid simulated sleeve {slot}")
        result[slot] = delta.tolist()
    return result
