"""Adapt the original 05/28 death motion to interrupted 003 and a finishing 000.
Run python -B tools/rig/bake_ground_defeat.py. Model-space bones only.
"""
import base64
import json
import math
import numpy as np
from export_charge import OUT, arc, fit, load, rotate
from gi_skin import bake_sleeves


def smooth(a, b, i):
    t = min(1., max(0., (i-a)/(b-a)))
    return t*t*(3-2*t)


def unpack(track, bones):
    raw = np.frombuffer(base64.b64decode(track["frames"]), "<f4").reshape(-1, bones, 3, 2)
    result = np.tile(np.eye(3), (*raw.shape[:2], 1, 1))
    result[:, :, :2] = raw.transpose(0, 1, 3, 2)
    return result


def bake(name, pose, entry):
    sp = name == "spartan"
    rig = load("spartan" if sp else "martial")
    original = rig["motions"]["Defeat"]
    source = unpack(original, rig["bones"])
    assert len(source) == 38 and original["source"] == ("28" if sp else "05") + "_Death_ANIM"
    start = unpack(pose, rig["bones"])[entry]
    hip, head = (4, 5) if sp else (5, 30)
    legs = [(37,39,138), (42,44,137)] if sp else [(23,25,134), (27,29,135)]
    arms = [(25,28,141), (31,34,142)] if sp else [(7,10,None), (16,19,None)]
    frames = []
    orders = []
    def point(mat, k):
        return mat[k,:2,2]
    def rest(k):
        return point(start,k)
    def angle(v):
        return math.atan2(v[1],v[0])
    def spine(frame):
        return angle(point(frame,head)-point(frame,hip))
    for i, frame in enumerate(source):
        mat = start.copy()
        def move(xf, *ids):
            for k in ids:
                mat[k] = xf @ start[k]
        # Keep the reference pelvis path. The original ground is below our ring.
        # Stop the head at its silhouette, then take the last few keys as a bounce.
        pelvis = rest(hip) + point(frame,hip) - point(source[0],hip)
        pelvis[1] = min(pelvis[1], -17. if sp else -15.)
        # The 05 spine crosses -pi just before impact. Unwrap before
        # comparing against the floor limit, or a positive turn bypasses it.
        theta = math.remainder(spine(frame) - spine(source[0]), math.tau)
        head_centre = rest(head) if sp else (start[head] @ [.44,-.55,1])[:2]
        radius = np.linalg.norm(head_centre-rest(hip))
        clearance = 46 if sp else 39
        limit = -math.pi + math.asin((clearance+pelvis[1])/radius) - angle(head_centre-rest(hip))
        theta = max(theta, limit) + max(0., 1-abs(i-35)/2)*.025
        trunk = rotate(theta, rest(hip), pelvis)
        assert (trunk @ np.append(head_centre,1))[1] <= -clearance + .001
        move(trunk, *([4,5,139,140] if sp else [5,30,36,37,38]))
        # Both arms start on the live charge, then open along the original elbow
        # chain. Projected length and angle interpolate separately to avoid flips.
        release = smooth(4,23,i)
        for j,(upper,lower,hand) in enumerate(arms):
            shoulder = (trunk @ np.append(rest(upper),1))[:2]
            target = point(frame,lower)-point(frame,upper)
            arm = arc(trunk[:2,:2]@(rest(lower)-rest(upper)),target,release)
            elbow = shoulder+arm
            elbow[1] = min(-10.,elbow[1])
            xf = fit(rest(upper),rest(lower),shoulder,elbow)
            move(xf,upper,upper-1)
            if not sp:
                move(xf,14 if j == 0 else 20)
            palm = rest(hand) if sp else (start[lower] @ [2.24,0,1])[:2]
            ref = point(frame,hand) if sp else (frame[lower] @ [2.24,0,1])[:2]
            wrist = elbow + arc(trunk[:2,:2]@(palm-rest(lower)),ref-point(frame,lower),release)
            wrist[1] = min(wrist[1],-10.)
            move(fit(rest(lower),palm,elbow,wrist),lower,*([hand] if sp else []))
        # Stagger the two feet. The rear foot breaks contact first. Preserve the
        # knee bend while the reference kicks up and drops again.
        for j,(upper,lower,ankle) in enumerate(legs):
            root = rest(upper)+pelvis-rest(hip)
            foot = rest(ankle).copy()
            takeoff = smooth(4+4*j,18+3*j,i)
            ref = point(frame,ankle).copy()
            ref[1] = min(ref[1],-10.)
            foot += (ref-foot)*takeoff
            knee = rest(lower)+(point(frame,lower)-rest(lower))*smooth(1,18,i)
            thigh = fit(rest(upper), rest(lower),root,knee)
            shin = fit(rest(lower), rest(ankle),knee,foot)
            move(thigh,upper)
            move(shin, lower,lower-1)
            if sp:
                move(shin,ankle)
            else:
                move(rotate(0.,rest(ankle),foot),ankle)
        if sp:
            # Back shield stays behind the torso; it never switches to the fist.
            centre = (trunk @ np.append(rest(143),1))[:2]
            centre[1] = min(centre[1], -39.)
            move(rotate(theta,rest(143),centre),143)
            # Grip until release; the butt reaches the ground before the point.
            if i <= 4:
                move(trunk,136)
                release_pose = mat[136].copy()
            else:
                progress = min(1., (i-4)/26)
                axis = angle(release_pose[:2,0])*(1.-progress**1.55)
                if i>30:
                    axis = -.055*max(0., 1-((i-33)/3)**2)
                pivot = release_pose[:2,2]+np.array([54*progress,185*progress**2])
                pivot[1] = min(pivot[1], -7.-abs(math.sin(axis))*122.)
                move(rotate(axis-angle(start[136,:2,0]),rest(136),pivot),136)
        order = list(pose["orders"][entry])
        if sp and i>=10:
            order.remove(10)
            order.insert(1,10)
        frames.append(mat[:,:2].transpose(0,2,1))
        orders.append(order)
    data = np.array(frames,dtype="<f4")
    assert np.allclose(data[0],start[:,:2].transpose(0,2,1),atol=1e-4)
    assert np.isfinite(data).all()
    result = dict(source=original["source"], outfit=name, entry=entry, orders=orders,
                  frames=base64.b64encode(data.tobytes()).decode(), loop=False)
    if sp:
        assert pose["shield_inner"][entry]
        result.update(shield_part=pose["shield_part"],shield_inner=[True]*len(data))
    if name == "martial":
        weights = pose["cloth_weights"]
        result["cloth_weights"] = weights
        result["cloth_delta"] = bake_sleeves(rig,data.reshape(len(data),-1,6),weights,True)
    return result


if __name__ == "__main__":
    for outfit, move in [("martial","light"),("ninja","punch"),("spartan","thrust")]:
        charge = json.loads((OUT / (outfit+"_charge.json")).read_text("utf8"))
        strike = json.loads((OUT / (outfit+"_"+move+".json")).read_text("utf8"))
        # A light connects two frames earlier than a straight or a spear.
        tracks = {str(f):bake(outfit,charge,f) for f in (26,28)}
        tracks["clash"] = bake(outfit,strike,len(strike["orders"])-1)
        path = OUT/(outfit+"_ground_defeat.json")
        path.write_text(json.dumps(tracks,separators=(",",":")),"utf8")
        print(outfit,tracks["clash"]["source"],path.stat().st_size)
