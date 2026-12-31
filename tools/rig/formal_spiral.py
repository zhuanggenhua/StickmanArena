"""Bake the formal ninja's palm drive on the existing 05_03 costume, at 60 Hz."""
if __name__ == '__main__':
    import os as _artifact_os
    if _artifact_os.name == 'nt' and _artifact_os.path.isfile('D:/codex-home/tools/artifact_entry.py'):
        import runpy as _artifact_runpy
        _artifact_runpy.run_path('D:/codex-home/tools/artifact_entry.py')['launch'](__file__)
import base64
import hashlib
import json
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.request import urlopen

import numpy as np
from check_action_sources import check
from export_charge import OUT, bake, load

SKILL = "formal.ninja.1"
SOLO_CLIP = OUT / "ninja_spiral_solo.json"
TEAM_CLIP = OUT / "ninja_spiral_team.json"
REF = Path(__file__).parent / "references/.formal-spiral"
MEDIA = {
    "solo": ("https://video.kts.g.mi.com/ktv_1214995289_blM5NkVGazBYZ0FTU3hSTFVCaVBldz09_1604672379532.gif",
             "b4af4eb3bfa77f74568e6ea2595f40a23b3657537fde016e8b8f0fb5e3e4801e"),
    "paired": ("https://i.17173cdn.com/2fhnvk/YWxqaGBf/cms3/AOMCKPbkABkrBij.gif",
               "fc940d5cf9cbdd6dbf9c911c19da0c3129f80879c8027b56cde839f9758cf2dc"),
}


def reference(name):
    url, digest = MEDIA[name]
    path = REF / (name + ".gif")
    if not path.exists():
        with urlopen(url, timeout=30) as response:
            data = response.read()
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError("Reference changed: " + name)
        path.write_bytes(data)
    if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
        raise ValueError("Unexpected reference: " + name)


# Authoring phase -> presentation frame at 60 Hz. Keep the lunge sharp
# between a long draw and a sustained push. Bake every intervening pose.
BEATS = {0:0, 3:18, 7:42, 9:54, 10:61, 14:65, 19:70, 25:76,
         33:90, 41:99, 46:104, 55:132, 64:147, 69:152, 74:157,
         79:162, 86:169, 112:195, 132:215, 137:220, 140:223, 157:248}


def pacing():
    assert BEATS[9] >= 3*(BEATS[25]-BEATS[10])
    assert BEATS[69]-BEATS[41] >= 48
    assert BEATS[33]-BEATS[25] >= 12
    return np.interp(range(BEATS[157]+1),list(BEATS.values()),list(BEATS))


# Hip x/y and torso pitch, near elbow and palm, far elbow and palm,
# head angle in world space, near and far shoulder. Feet stay in stage space.
# Game frames 0, 1–2, 3–5, 6–12, 13–15 and 16–27. The near arm
# stays loaded behind the shoulder collision until the second impulse.
UPPER = {
    0: [0,-84,13, -34,-130,-41,-96, 49,-117,54,-92, 0, -1,-161,27,-155],
    3: [-4,-72,24, -35,-110,6,-84, 63,-105,60,-70, 13, 7,-142,36,-130],
    5: [-12,-62,16, -50,-94,-26,-77, 62,-102,81,-86, 7, -10,-131,19,-128],
    7: [-15,-66,-4, -79,-106,-93,-121, 47,-116,66,-105, -6, -34,-135,-1,-137],
    9: [-9,-73,5, -53,-129,-86,-145, 45,-115,36,-82, -3, -22,-147,12,-146],
    14:[-3,-60,42, -10,-131,-53,-126, 81,-95,86,-51, 8, 27,-121,56,-104],
    19:[0,-62,56, 8,-128,-34,-119, 90,-75,112,-41, 10, 46,-115,68,-91],
    25:[10,-54,39, 0,-114,-53,-126, 94,-110,137,-106, 5, 37,-122,65,-102],
    33:[10,-54,39, 0,-114,-53,-126, 94,-110,137,-106, 5, 37,-122,65,-102],
    36:[10,-55,41, 17,-92,35,-72, 92,-101,108,-73, 8, 43,-119,66,-105],
    39:[11,-57,35, 58,-92,113,-101, 30,-90,1,-86, 6, 53,-117,42,-122],
    41:[18,-65,51, 111,-87,153,-100, 9,-133,-32,-154, 14, 81,-105,52,-118],
    46:[11,-59,39, 91,-84,134,-107, -6,-117,-42,-130, 5, 60,-115,33,-127],
    49:[6,-56,30, 82,-81,128,-105, -8,-118,-48,-115, 2, 49,-115,21,-126],
    54:[22,-71,56, 117,-86,158,-98, 12,-140,-30,-156, 16, 86,-104,61,-119],
    58:[18,-61,46, 103,-81,146,-101, 6,-124,-33,-142, 8, 79,-103,47,-119],
    62:[21,-73,60, 121,-84,163,-95, 13,-140,-21,-169, 18, 90,-101,62,-117],
    69:[23,-74,62, 123,-83,166,-93, 15,-140,-22,-165, 20, 92,-99,65,-116],
    74:[7,-62,22, 78,-110,122,-119, -14,-116,-47,-107, 0, 46,-124,19,-136],
    80:[-13,-65,-9, 28,-127,63,-118, -66,-114,-103,-124, -7, -8,-139,-38,-136],
    86:[-6,-66,2, 27,-120,60,-111, -41,-115,-72,-95, -3, 12,-140,-19,-139],
    96:[-2,-72,9, 21,-106,57,-107, -37,-129,-61,-99, 0, 22,-143,-9,-148],
    103:[0,-76,10, -8,-106,15,-119, 36,-122,62,-92, 0, 1,-151,28,-146],
    113:[0,-84,13, -34,-130,-41,-96, 49,-117,54,-92, 0, -1,-161,27,-155],
    140:[0,-84,13, -34,-130,-41,-96, 49,-117,54,-92, 0, -1,-161,27,-155],
}

LOWER = {
    0: [-13,-54,-68,-10, 61,-56,73,-10, 0,0],
    5: [-52,-44,-68,-10, 54,-49,73,-10, 0,0],
    9: [-39,-47,-68,-10, 45,-55,73,-10, 0,0],
    14:[-41,-38,-79,-21, 39,-58,9,-32, 48,26],
    19:[-37,-33,-76,-16, 34,-64,20,-33, 39,2],
    25:[-34,-33,-77,-16, 60,-45,79,-10, 32,0],
    33:[-34,-33,-77,-16, 60,-45,79,-10, 32,0],
    37:[-29,-30,-68,-22, 58,-49,79,-10, 53,0],
    41:[-25,-32,-63,-21, 63,-45,79,-10, 50,0],
    46:[-28,-32,-65,-20, 60,-46,79,-10, 48,0],
    49:[-28,-29,-67,-19, 59,-43,79,-10, 45,0],
    54:[-25,-55,-66,-38, 68,-52,79,-10, 35,0],
    58:[-26,-43,-66,-26, 64,-46,79,-10, 48,0],
    62:[-28,-65,-73,-58, 69,-54,79,-10, 24,0],
    69:[-27,-68,-73,-64, 70,-54,79,-10, 17,0],
    80:[-54,-45,-77,-10, 45,-49,79,-10, 0,0],
    87:[-48,-43,-77,-10, 51,-52,79,-10, 0,0],
    103:[-27,-49,-68,-10, 54,-57,73,-10, 0,0],
    113:[-13,-54,-68,-10, 61,-56,73,-10, 0,0],
    140:[-13,-54,-68,-10, 61,-56,73,-10, 0,0],
}


def sample(keys, frame):
    stamps = list(keys)
    i = next(k for k in range(1,len(stamps)) if frame <= stamps[k])
    left, right = stamps[i-1:i+1]
    t = (frame-left)/(right-left)
    a,b,c,d = [np.array(keys[stamps[j]]) for j in
               (max(0,i-2),i-1,i,min(len(stamps)-1,i+1))]
    # Flatten at extrema, so planted joints and the four-frame hit hold don't drift.
    def slope(x,y):
        return np.where(x*y>0, np.sign(x)*np.minimum(abs(x),abs(y)), 0)
    return (b + (c-b)*t*t*(3-2*t) + slope(b-a,c-b)*t*(1-t)**2
            - slope(c-b,d-c)*t*t*(1-t))


def compression(clip):
    # Head, collar, pelvis, both knees and feet, elbows and hands, lower ribs.
    # The incoming hand pins the ribs. Pelvis leads, neck and feet trail.
    # The last key is the airborne pose that the landing sheet starts from.
    keys = {
        25: [43,172,25,132,3,74, 3,42,35,9, -20,52,-28,6, 46,94,20,72, -9,116,-44,110, 13,102],
        30: [67,164,38,128,6,75, 2,43,35,8, -22,52,-29,7, 59,94,30,74, -1,114,-31,130, 23,99],
        35: [61,167,35,130,7,75, 2,43,30,6, -24,54,-32,9, 49,94,17,77, -4,118,-39,128, 18,102],
        40: [44,159,8,134,13,78, -14,50,10,20, -26,67,-41,29, 28,100,-4,80, -29,130,-57,152, 4,104],
        42: [32,155,1,126,34,85, -6,67,-8,27, -10,86,-41,57, 12,89,-23,75, -31,109,-67,120, 5,98],
        46: [9,162,4,119,29,77, -12,72,-30,38, -3,46,22,14, 32,94,8,66, -32,102,-64,119, 7,94],
        49: [3,161,10,119,15,66, -20,55,-31,17, -2,32,33,10, 42,98,29,65, -22,97,-57,106, 5,92],
        54: [28,161,5,123,35,81, -7,73,-34,43, -5,94,-40,75, 39,100,44,65, -21,96,-55,82, 6,96],
        58: [12,164,14,121,25,70, -14,57,-27,19, -6,44,28,21, 46,100,34,65, -20,101,-56,99, 10,94],
        62: [33,158,4,126,43,89, 2,75,-33,52, 5,109,-35,100, 39,107,65,82, -19,98,-53,86, 12,101],
        66: [8,161,4,118,41,80, -1,70,-34,45, 4,104,-36,100, 42,114,71,91, -27,95,-58,75, 12,93],
        69: [5,157,9,114,42,79, 0,69,-33,48, 7,105,-30,116, 47,120,78,100, -24,96,-53,73, 12,89],
        73: [56,163,27,131,22,72, -9,44,15,10, -15,92,-46,68, 64,146,101,145, -9,115,-42,131, 18,102],
        80: [62,164,38,128,3,74, 3,42,35,9, -20,52,-28,6, 58,94,26,77, 0,117,-31,124, 20,101],
    }
    first,last = min(keys),max(keys)
    assert last-first+1 == 56
    heads = sheet(keys,8,7,'Compression', (2,11,1,0))
    clip.update(compression=first,pressure_heads=heads)


def landing(clip):
    # Facing left, local to the planted root. Units are the existing 480px
    # Plain/Recoil cel pixels. Head, shoulder, hip, two knees and ankles,
    # then both elbows and wrists. The near palm plants before the feet.
    keys = {
        122: [93,69,49,72,-12,74, -43,84,-90,73, -40,60,-51,6, 25,101,16,135, 26,36,-3,55],
        128: [94,56,50,55,-11,51, -52,59,-96,48, -52,44,-79,9, 19,89,-14,99, 32,21,-2,21],
        132: [93,37,51,23,-12,12, -55,28,-98,7, -53,17,-93,5, 18,43,-22,54, 20,6,-18,5],
        135: [91,44,50,26,-12,12, -50,38,-94,10, -53,20,-93,5, 20,50,-16,63, 19,6,-18,5],
        138: [91,38,49,24,-13,12, -48,41,-84,5, -52,25,-91,5, 16,45,-22,59, 17,6,-19,5],
        142: [63,78,37,46,-13,13, -47,48,-74,5, -54,35,-87,5, 2,66,-32,70, 64,32,89,5],
        146: [8,119,9,75,-10,18, -45,52,-61,5, -37,55,-13,5, -22,92,-56,80, 51,52,64,5],
        149: [-30,123,-9,82,14,28, -32,51,-55,5, -15,63,13,5, -36,65,-68,48, 23,56,42,5],
        152: [-22,148,-6,108,15,53, -31,51,-48,5, 24,47,42,5, -31,82,-53,60, 26,83,38,49],
        155: [-6,175,-1,134,4,73, -24,47,-30,5, 7,44,40,8, -23,106,-46,87, 32,102,31,68],
        157: [2,180,1,140,0,78, -20,48,-20,5, 4,46,37,12, -21,108,-45,88, 33,110,29,73],
    }
    first,last = min(keys),max(keys)
    assert last-first+1==36
    clip.update(landing=first,heads=sheet(keys,6,6,'Recovery',(2,1,0)))


def sheet(keys,cols,rows,name,spine):
    first,last = min(keys),max(keys)
    assert last-first+1 == cols*rows
    art=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{480*cols}" height="{480*rows}" fill="none" stroke="#08090c" stroke-width="9" stroke-linecap="round" stroke-linejoin="round">']
    heads=[]
    for i,f in enumerate(range(first,last+1)):
        points=sample(keys,f).reshape(-1,2)
        if 132<=f<=138:
            assert 37<=points[0,1]<=44 and points[2,1]==12
        assert points[:,1].min()>=4 and np.max(abs(points[:,0]))<140
        # Sprite3D flips the atlas for an enemy. Bake unflipped coordinates.
        cel=np.array([192,323])-points
        heads.append(cel[0].round(1).tolist())
        art.append(f'<g transform="translate({480*(i%cols)} {480*(i//cols)})">')
        for part in [(4,3,2,5,6),(8,7,1,9,10),spine]:
            line=' '.join(f'{cel[j,0]:.1f},{cel[j,1]:.1f}' for j in part)
            art.append(f'<polyline points="{line}"/>')
        x,y=heads[-1]
        art.append(f'<circle cx="{x}" cy="{y}" r="34" stroke-width="6" fill="white"/></g>')
    path=OUT.parent/f'court/forgotten/cast/{name}.svg'
    path.write_text('\n'.join(art+['</svg>','']),encoding='utf8')
    return heads


def foreground(mat, phases):
    # Increase cross section towards the eye without moving either end
    # of a bone. The near sleeve follows the upper arm, not the wrist.
    depth = np.interp(phases[:len(mat)],[0,19,25,33,37,41,48],[0,0,1,1,.52,.22,0])
    for bone, gain in [(6,.42),(7,.42),(14,.42),(10,1.15)]:
        axis = mat[:,bone,:2]
        axis = axis/np.linalg.norm(axis,axis=1)[:,None]
        normal = axis[:,::-1]*[-1,1]
        cross = mat[:,bone,2:4]
        cross += normal*(np.sum(cross*normal,axis=1)*depth*gain)[:,None]
    assert np.linalg.norm(mat[BEATS[25],10,2:4])>1.65*np.linalg.norm(mat[BEATS[19],10,2:4])


# One palm carries the entire attack. The other fighter works around
# that palm, lets go, then stays behind (game frames 6–12).
TEAM_UPPER = {
    **UPPER,
    3: [-6,-64,-9, -53,-109,-67,-84, 44,-107,8,-91, -9, -35,-128,-6,-137],
    5: [-8,-62,-13,-55,-108,-69,-82, 35,-107,-7,-96, -14,-38,-126,-9,-136],
    7: [-10,-66,-9,-56,-111,-68,-86, 42,-110,6,-104, -8,-36,-134,-6,-140],
    9: [-9,-67,3, -55,-108,-65,-88, 48,-102,66,-73, 2,-26,-139,6,-137],
    10:[-6,-66,11, -46,-109,-34,-99, 57,-105,90,-80, 5,-11,-138,19,-131],
    14:[-4,-58,30, -19,-95,20,-88, 30,-116,-18,-126, 8,14,-123,40,-113],
    19:[2,-61,48, 83,-80,124,-105, 7,-133,-37,-139, 11,66,-100,40,-116],
    25:[10,-57,45, 94,-90,139,-105, 2,-127,-39,-139, 10,62,-101,36,-119],
    33:[10,-57,45, 94,-90,139,-105, 2,-127,-39,-139, 10,62,-101,36,-119],
    36:[8,-55,41, 88,-89,130,-105, -6,-121,-46,-132, 8,57,-101,31,-120],
    39:[14,-61,47, 101,-88,143,-102, 2,-127,-40,-143, 11,71,-102,44,-117],
}
TEAM_LOWER = {
    **LOWER,
    5:[-54,-42,-68,-10, 40,-53,73,-10, 0,0],
    9:[-43,-38,-68,-10, 52,-52,73,-10, 0,0],
    14:[-50,-42,-85,-35, 43,-39,19,-13, 34,11],
    19:[-47,-46,-86,-40, 52,-40,43,-12, 32,3],
}


def helper_pose(frame):
    # The two wrists chase opposite arcs. Send the elbows round after
    # them so the fingers sweep the sphere rather than waving at it.
    theta = (frame-18)*.41
    x,y = 110+18*np.cos(theta), -101+16*np.sin(theta)
    load = 3*np.sin(theta-.86)
    reach = np.array([9,-77+load,21, 77,-92+load,x,y,
                      81,-128-load,220-x,-202-y, 9, 50,-134,20,-145])
    ready = np.array(UPPER[0])
    flinch = np.array([-7,-66,-3, 34,-103,78,-95, 43,-125,68,-147,
                       -7,3,-135,-27,-134])
    def ease(a,b):
        t = np.clip((frame-a)/(b-a),0.,1.)
        return t*t*(3.-2.*t)
    t = ease(9,20)*(1-ease(53,64))
    upper = ready+(reach-ready)*t+(flinch-ready)*ease(53,64)*(1-ease(66,83))
    leg = sample(LOWER,np.interp(frame,[0,18,53,64,83],[0,5,5,9,0]))
    return upper,leg


def pose(top,leg):
    return [*top[:3], *leg[:8], *top[3:11], top[11]-top[2], *leg[8:], *top[12:]]


def bake_helper(scratch, name):
    path = Path(scratch) / 'assist.json'
    keys = [(i,pose(*helper_pose(i))) for i in range(85)]
    bake("ninja",load("martial"),keys,name+" / assist / 05_03 / 60 Hz",
         loop=True,running=True,projected_shoulders=True,candidate=path)
    helper = json.loads(path.read_text("utf8"))
    helper["loop"] = False
    return helper


def export(team=False):
    skill = SKILL+".team" if team else SKILL
    check([skill],new_motion=True)
    dest = TEAM_CLIP if team else SOLO_CLIP
    upper,lower = (TEAM_UPPER,TEAM_LOWER) if team else (UPPER,LOWER)
    keys = []
    phases = pacing()
    for frame,f in enumerate(phases[:BEATS[140]+1]):
        top, leg = sample(upper,f), sample(lower,f)
        keys.append((frame,pose(top,leg)))
    # Never replace the playable clip with an unverified looping bake.
    with tempfile.TemporaryDirectory() as scratch:
        candidate = Path(scratch) / dest.name
        name = skill if team else skill+" solo"
        bake("ninja",load("martial"),keys,name+" / 05_03 / 60 Hz",
             loop=True, running=True, projected_shoulders=True, candidate=candidate)
        clip = json.loads(candidate.read_text("utf8"))
        if team: clip["helper"] = bake_helper(scratch, name)
    clip.update(loop=False, contact=BEATS[25], launch=BEATS[10], thrust=BEATS[41],
                release=BEATS[69], phases=phases.tolist())
    mat = np.frombuffer(base64.b64decode(clip["frames"]),"<f4").reshape(BEATS[140],-1,6).copy()
    if not team: foreground(mat,phases)
    clip["frames"] = base64.b64encode(mat).decode('ascii')
    palm = mat[:,10,4:] + 2.24*mat[:,10,:2]
    assert np.max(np.linalg.norm(np.diff(palm,axis=0),axis=1)) < 42
    if team:
        assert np.all(palm[BEATS[3]:BEATS[9],0]<-60)
        assert palm[BEATS[25],0]>130 and palm[BEATS[41],0]>palm[BEATS[25],0]
        hands = np.frombuffer(base64.b64decode(clip["helper"]["frames"]),"<f4").reshape(-1,mat.shape[1],6)
        window = slice(20,54)
        shared = palm[window]+[-7.7,-15.2]
        for j in (10,19):
            tip = hands[window,j,4:]+2.24*hands[window,j,:2]
            radius = np.linalg.norm(tip+[-186,0]-shared,axis=1)
            assert 9<radius.min() and radius.max()<25, (j,radius.min(),radius.max())
    else:
        assert np.all(palm[BEATS[9]:BEATS[33]+1,0] < 0)
        assert np.all(np.diff(palm[BEATS[33]:BEATS[41]+1,0]) > 0)
    assert np.allclose(mat[BEATS[25]:BEATS[33]+1],mat[BEATS[25]])
    # The driving forearm has to stay visible below the chin throughout
    # compression, including interpolated frames between force peaks.
    head = mat[:,30,4:] + .442*mat[:,30,:2] - .546*mat[:,30,2:4]
    drive = slice(BEATS[41],BEATS[69]+1)
    forearm = mat[:,10,4:]*.65+palm*.35
    assert (forearm[drive,1]-head[drive,1]).min() > 39
    assert np.allclose(mat[BEATS[25]:BEATS[79]+1,135,4:], [79,-10])
    # Solo hits shoulder first. The pair puts the charged palm forward.
    clip["reach"] = float(mat[BEATS[25],19,4] + 2.24*mat[BEATS[25],19,0])
    if team: clip["reach"] = float(palm[BEATS[25],0])+24
    compression(clip)
    landing(clip)
    dest.write_text(json.dumps(clip,separators=(",",":")),encoding="utf8")


if __name__ == "__main__":
    if sys.argv[1:] == ["--references"]:
        REF.mkdir(exist_ok=True,parents=True)
        with ThreadPoolExecutor(2) as executor:
            list(executor.map(reference,MEDIA))
        check([SKILL,SKILL+".team"],new_motion=True)
    else:
        export(team=sys.argv[1:]==["--team"])
