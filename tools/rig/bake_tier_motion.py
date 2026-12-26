"""Bake only moving bones for the battle edition. Never overwrite source clips."""
import base64
import json
import argparse
import numpy as np
from check_action_sources import check
from web_pose_adapter import Adapter, POINTS, ROOT

# Frame, hip XY, shoulder XY, weapon XY in the authored pose coordinate system.
# Both wrists move as one on rigid props. 010 binds 002 and has no bake.
MOTIONS = {"011":"DigWeb", "012":"CrossbowWeb"}
BOW_SCALE = 1.5
# Sparse authoring keys, at 60 Hz. Hip translation, spine lean from vertical,
# grip XY, shaft angle. Bow adds moving support hand XY, string travel and bolt.
# All lengths below are relative to the equipped rig's authored scale.
DIG = [
    (0,0,0,7, 12,-116, 28),
    (6,-4,5,14, 6,-122, 25),
    (13,-9,1,9, 0,-146, 11),
    (19,-12,-3,5,-10,-151, 6),
    (23,-10,6,16,-13,-151, 29),
    (29,-16,21,43,-3,-116, 52),
    (32,-16,25,48,-5,-110, 54),
    (35,-10,22,38, 3,-114, 47),
    (40,3,4,17, 20,-141, 15),
    (44,4,0,10, 23,-151, 6),
    (49,0,17,19, 9,-125, 35),
    (59,-6,27,31, 6,-111, 61),
    (66,-4,29,42, 5,-115, 65),
    (88,-7,25,37, 3,-112, 36),
    (107,-6,25,17, 24,-100,-9),
    (116,-2,14,9, 27,-120,-22),
    (124,2,0,1, 26,-139,-37),
    (129,3,4,5, 29,-133,-34),
    (134,4,21,14, 32,-108,-28),
    (138,3,19,13, 30,-108,-26),
    (149,0,2,6, 23,-116,-19),
    (157,0,0,7, 21,-117,-16),
    (165,0,0,7, 21,-117,-16)]
BOW = [
    (0,0,0,7, 33,-125, 19, 28,-3, 0,0),
    (8,-3,4,14, 39,-132, 6, 30,-3, 0,0),
    (14,-8,9,15, 56,-120,-20, 45,-15, 0,0),
    (18,-8,10,16, 56,-121,-24, 43,-16, .05,0),
    (25,-13,11,17, 53,-120,-27, 7,-16, 1,0),
    (29,-10,12,16, 54,-118,-24, 4,-21, 1,0),
    (35,-7,10,12, 54,-118,-19, 0,-37, 1,0),
    (39,-5,8,11, 55,-122,-16, 3,-40, 1,1),
    (45,-3,7,13, 51,-127,-14, 14,-31, 1,1),
    (49,-2,6,14, 44,-132,-15, 17,-17, 1,1),
    (54,-2,6,15, 46,-135,-12, 35,-6, 1,1),
    (58,0,4,17, 53,-143,-8, 27,-3, 1,1),
    (65,0,0,12, 81,-176,-2, 27,-3, 1,1),
    (69,-2,-1,10, 83,-173,0, 27,-3, 1,1),
    (71,-2,-1,10, 83,-173,0, 27,-3, 1,1),
    (72,-2,-1,10, 83,-173,0, 27,-3, 0,0),
    (75,-5,1,6, 74,-176,-4, 27,-3, 0,0),
    (80,-4,0,9, 79,-172,1, 27,-3, 0,0),
    (90,-2,0,12, 82,-172,0, 27,-3, 0,0),
    (102,-6,5,15, 66,-149,12, 27,-3, 0,0),
    (118,-4,3,10, 37,-132,21, 27,-3, 0,0),
    (130,0,0,7, 29,-117,24, 27,-3, 0,0),
    (139,0,0,7, 29,-117,24, 27,-3, 0,0)]
CURVES = {"DigWeb":("dig",DIG),"CrossbowWeb":("crossbow",BOW)}


def sample(curve,tick):
    for a,b in zip(curve,curve[1:]):
        if tick<=b[0]:
            u=(tick-a[0])/(b[0]-a[0])
            return np.array(a[1:])+np.subtract(b[1:],a[1:])*u*u*(3-2*u)
    raise ValueError(tick)


def bake(outfit, key, name, curve):
    solver = Adapter(outfit)
    clip = json.loads((ROOT / f"assets/rigs/{outfit}_{name}.json").read_text("utf8"))
    original = np.frombuffer(base64.b64decode(clip["frames"]), "<f4").reshape(241, -1, 6)
    changes,props = [],[]
    bow=name=="crossbow"
    scale=solver.scale
    for tick in range(curve[-1][0]+1):
        values=sample(curve,tick)
        dx,dy,tilt,x,y,angle=values[:6]
        if bow:
            ax,ay,string,bolt=values[6:]
            # Author contacts in weapon space. Keep the rail near shoulder
            # height and let the two-chain solve set the actual rear grip.
            ax*=BOW_SCALE
            ay*=BOW_SCALE
            lock=max(0,min(1,(tick-58)/7,(96-tick)/16))
            if outfit=="ninja":
                x-=25*lock
                y+=18
            if 69<=tick<=72:
                x,y=np.array(clip["hands"][72])/scale
                tilt=np.rad2deg(np.arctan2(15,82))
            x-=(9+11*lock)*(BOW_SCALE-1)
            y+=17*(BOW_SCALE-1)
        else:
            ax,ay,string,bolt=57,0,0,0
            if outfit=="ninja":y+=10
        rad=np.deg2rad(angle)
        rotation=np.array([[np.cos(rad),-np.sin(rad)],[np.sin(rad),np.cos(rad)]])
        span=rotation@np.array([ax,ay])
        p=solver.rest.copy()
        if not bow and 108<tick<132:
            tuck=np.sin(np.pi*(tick-108)/24)**2
            p[8]+=[25*tuck,-34*tuck]
            p[10]+=[-12*tuck,-15*tuck]
        p[2]+=[dx,dy]
        lean=np.deg2rad(tilt)
        p[1]=p[2]+82*np.array([np.sin(lean),-np.cos(lean)])
        p[4]=p[6]+span
        matrix,hands=solver.solve(name,pose=p,grip=np.array([x,y])*scale)
        assert np.linalg.norm(hands[0]-hands[1]-span*scale)<1e-5
        if bow and 70<=tick<=72:
            assert np.allclose(hands,changes[-1][2]),(outfit,tick,"unstable release")
        if not bow and tick==30:
            tip=hands[1]/scale+rotation@np.array([150,0])
            print(outfit,'shovel tip at cut',tip)
            assert -10<tip[1]<20,tip
        if not bow and tick>=116:
            # From breach through landing the legs absorb the drop. The blade
            # must stay above the rear wrist, clear of the cutting plane.
            tip=hands[1]/scale+rotation@np.array([150,0])
            if tip[1]>hands[1][1]/scale or tip[1]>-85 or tilt>18:
                raise ValueError((outfit,tick,"second dig on recovery",tip,tilt))
        frame=matrix[:,:2].transpose(0,2,1).reshape(-1,6).astype("<f4")
        for _,elbow,_,_ in solver.arms:
            if changes:
                step=np.linalg.norm(frame[elbow,4:]-changes[-1][1][elbow,4:])/scale
                assert step<32,(outfit,name,tick,elbow,"elbow jumped",step)
        props.append([round(rad,6),round(string,4),round(bolt,4),round(ax,3),round(ay,3)])
        changes.append((tick,frame,np.array(hands).tolist()))
    bones=np.flatnonzero(np.any([m!=original[t] for t,m,_ in changes],axis=(0,2)))
    print(outfit,key,len(changes),"samples",len(bones),"bones")
    return {**({"prop_scale":BOW_SCALE} if bow else {}),
            "bones":bones.tolist(),"ticks":[t for t,_,_ in changes],"props":props,
            "wrists":np.round([h for _,_,h in changes],5).tolist(),
            "frames":base64.b64encode(np.array([m[bones] for _,m,_ in changes]).tobytes()).decode()}


if __name__ == "__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("ids",nargs="*",default=list(MOTIONS))
    ids=parser.parse_args().ids
    check(ids,new_motion=True)
    path=ROOT/"assets/rigs/tier_one_motion.json"
    data=json.loads(path.read_text("utf8")) if path.exists() else {}
    for outfit in ("spartan","ninja"):
        for skill in ids:
            key=MOTIONS[skill]
            data.setdefault(outfit,{})[key]=bake(outfit,key,*CURVES[key])
    path.write_text(json.dumps(data,separators=(",",":")),"utf8")
