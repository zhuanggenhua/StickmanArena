"""Bake costume-specific charge on exported model-space rig transforms.
Run from the animation workspace after export.py. No image frames generated.
"""
import base64
import json
import math
from pathlib import Path
from shutil import copyfile

import numpy as np
from spartan_guard import EXPOSURES, target
from martial_guard import GUARD_KEYS, SHOULDER_SHIFT
from playwright.sync_api import sync_playwright

OUT = Path(__file__).resolve().parents[2] / "assets/rigs"
WEB = Path("outputs")


def load(name):
    return json.loads((OUT / name / "rig.json").read_text("utf8"))


def save(name, rig, frames, orders, source, loop=False, candidate=None):
    assert len(orders) == len(frames)
    data = np.asarray(frames, dtype="<f4")
    assert data.shape == (len(orders), rig["bones"], 6) and np.isfinite(data).all()
    clip = dict(source=source, loop=loop, orders=orders,
                frames=base64.b64encode(data.tobytes()).decode())
    if name == "spartan":
        shield = next(i for i, part in enumerate(rig["parts"]) if part["node"] == 143)
        # The back socket and the inward face switch on the same sample.
        clip["shield_part"] = shield
        clip["shield_inner"] = [order[0] == shield for order in orders]
    if name == "martial":
        from gi_skin import fit_sleeves, bake_sleeves
        clip["cloth_weights"] = fit_sleeves(rig,rig.get("seam_pin",.39))
        idle = None if loop else json.loads((OUT / "martial_idle.json").read_text())["cloth_delta"]
        clip["cloth_delta"] = bake_sleeves(rig, data, clip["cloth_weights"], loop, idle)
    if loop:
        clip["seconds"] = {"spartan":1., "martial":.660, "ninja":1.20}[name]
    if candidate is not None:
        clip["seconds"] = len(orders)/60.
    dest = candidate or (OUT / (name + ("_idle.json" if loop else "_charge.json")))
    dest.write_text(json.dumps(clip, separators=(",", ":")), "utf8")


def ninja(rig):
    # Import the actual 05_03 seal pose, including cloth and ankle transforms.
    html = (WEB / "ninja-clone.html").read_text("utf8")
    src = html[html.index("const radians"):html.index("async function prepareOpponent")]
    src += html[html.index("const geometry="):].splitlines()[0]
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="msedge", headless=True)
        page = browser.new_page()
        result = page.evaluate("""() => {
        """ + src + """
        return {paths:rig.nodes.map(n=>n.path), sequence:Array.from({length:123},(_,k)=>{
          const f=drawables(rig,clonePose(k/60),geometry);
          return [f.world.map(([a,b,c,d,x,y])=>[a,-b,c,-d,x,-y].map(v=>v*viewScale)),
            f.pieces.map(o=>o.part.node)];
        })};
        }""")
        browser.close()
    assert rig['paths'] == result['paths']
    ids = {p['node']:i for i,p in enumerate(rig['parts'])}
    frames, parts = zip(*result['sequence'])
    orders = [[ids[n] for n in row if n in ids] for row in parts]
    assert all(len(o) == 13 for o in orders)
    save_ninja_charge(rig, frames, orders)


def save_ninja_charge(rig, frames, orders):
    idle=json.loads((OUT/"ninja_idle.json").read_text())
    rest=np.frombuffer(base64.b64decode(idle["frames"]),"<f4").reshape(-1,rig["bones"],6)[0]
    data=np.array(frames,dtype=float)
    # Retain the planted guard stance while signing. Blend only the lead-in
    # and recovery, never interpolate between mirrored ankle transforms.
    legs=[23,24,25,27,28,29,134,135]
    for t,m in enumerate(data):
        m[legs]=rest[legs]
        u=min(1., t/17., (len(data)-1-t)/16.)
        if u==0:
            m[:]=rest
            orders[t]=idle["orders"][0]
        elif u<1:
            u=u*u*(3-2*u)
            m[:]=rest*(1-u)+m*u
    save("ninja",rig,data,orders,"05_03 clonePose 79.192-80.442 s / ninja guard transitions")
    copyfile(WEB / 'ninja-band.png', OUT / 'ninja_band.png')


def chain(a, b):
    vec = np.subtract(b, a)
    x,y = vec / np.linalg.norm(vec)
    return np.array([[vec[0],-y,a[0]], [vec[1],x,a[1]], [0,0,1]])


def fit(a,b,c,d):
    return chain(c,d) @ np.linalg.inv(chain(a,b))


def rotate(angle, anchor, target):
    x,y = math.cos(angle),math.sin(angle)
    mat = np.array([[x,-y,0.],[y,x,0.],[0.,0.,1.]])
    mat[:2,2] = target - mat[:2,:2] @ anchor
    return mat


def arc(a, b, u, sweep_left=False):
    """Interpolate projected bone vectors; avoid collapsing opposing poses."""
    turn = math.atan2(a[0]*b[1]-a[1]*b[0], np.dot(a,b))
    if sweep_left and turn > 0:
        turn -= math.tau
    theta = math.atan2(a[1], a[0]) + turn*u
    span = (1-u)*np.linalg.norm(a) + u*np.linalg.norm(b)
    return np.array([math.cos(theta),math.sin(theta)]) * span


def bake(name, rig, keys, source, loop=False, candidate=None, rear_view=False, running=False, thrust=False, projected_shoulders=False):
    sp = name == "spartan"
    stock05 = name in ("martial", "ninja")
    idle = rig["motions"]["Idle"]
    parts = {p["node"]: i for i,p in enumerate(rig["parts"])}
    default = idle["orders"][0]
    raw = np.frombuffer(base64.b64decode(idle["frames"]), "<f4").reshape(-1,rig["bones"],3,2)[0]
    bind = np.tile(np.eye(3), (rig["bones"],1,1))
    bind[:,:2,:] = raw.transpose(0,2,1)
    def pt(i):
        return bind[i,:2,2]
    hip = pt(4 if sp else 5)
    arms = [(25,28,pt(141)),(31,34,pt(142))] if sp else [(7,10,[-31,-83]),(16,19,[49,-98])]
    legs = [(37,39,138),(42,44,137)] if sp else [(23,25,134),(27,29,135)]
    rest = [*hip,0]
    for upper,lower,ankle in legs:
        rest.extend([*pt(lower), *pt(ankle)])
    for upper,lower,palm in arms:
        rest.extend([*pt(lower), *palm])
    if sp:
        shaft_bind = math.atan2(bind[136,1,0],bind[136,0,0])
        rest = target(EXPOSURES[0])
    if not loop:
        if name == "martial":
            rest = GUARD_KEYS[0][1]
        keys = [(0,rest),*keys]
        keys.append((keys[-1][0]+(12 if sp else 10),rest))
    if name == "martial":
        keys = [(t,[*p,*([0.]*(22-len(p)))]) for t,p in keys]
    frames, orders = [], []
    for tick in range(keys[-1][0]+int(not loop)):
        i=next(n for n in range(1,len(keys)) if keys[n][0]>=tick)
        start,a=keys[i-1]
        stop,b=keys[i]
        u=(tick-start)/(stop-start)
        u=u*u*(3-2*u)
        pose=np.array(a)*(1-u)+np.array(b)*u
        if loop and (sp or (name=="martial" and running) or (name=="ninja" and not rear_view and not running)):
            # Source sprite cycles. Preserve holds, including the wrap.
            pose=np.array(b if tick==stop else a)
        guarding=sp and not running and (loop or tick in (0,keys[-1][0]))
        mat=bind.copy()
        def move(t,*ids):
            for idx in ids:
                mat[idx]=t@bind[idx]
        torso=rotate(math.radians(pose[2]),hip,pose[:2])
        move(torso,*([4,5,139,140] if sp else [5,30,36,37,38]))
        if thrust:
            # Keep the helmet facing the target while the spine pitches forward.
            pivot=mat[5,:2,2].copy()
            turn=rotate(math.radians(-pose[2]*.83),pivot,pivot)
            for node in (5,140):
                mat[node]=turn@mat[node]
        if stock05:
            center = (mat[30] @ [.44,-.55,1.])[:2]
            mat[30] = rotate(math.radians(pose[19]),center,center) @ mat[30]
        for j,(upper,lower,ankle) in enumerate(legs):
            knee,foot=pose[3+4*j:5+4*j],pose[5+4*j:7+4*j]
            root=pt(upper)+pose[:2]-hip
            # Stock thigh cap extends past its pivot, especially in deep flexion.
            end = root + (knee-root)*.895 if rear_view or (name == "ninja" and loop and j == 1) or (sp and running) else knee
            move(fit(pt(upper),pt(lower),root,end),upper)
            shin=fit(pt(lower),pt(ankle),knee,foot)
            if stock05 and j == 0 and not running:
                # Both edges of the ankle seam need the same winding as the foot.
                shin = chain(knee,foot) @ np.diag([1,-1,1]) @ np.linalg.inv(chain(pt(lower),pt(ankle)))
            move(shin,lower,lower-1)
            if sp:
                move(shin,ankle)
            else:
                move(rotate(0,pt(ankle),foot),ankle)
                if stock05:
                    # Plant both stock feet, turning the rear toe out from the ankle.
                    mat[ankle,:2,:2] = np.diag([(-1 if j == 0 and not running else 1),1]) @ bind[135,:2,:2]
                    mat[ankle] = rotate(math.radians(pose[20+j]),foot,foot) @ mat[ankle]
        order=default.copy()
        for j,(upper,lower,palm) in enumerate(arms):
            elbow,hand=pose[11+4*j:13+4*j],pose[13+4*j:15+4*j]
            shoulder=(torso@bind[upper])[:2,2]
            if projected_shoulders:
                # Optional per-pose projection of the two original shoulder
                # pivots during a torso turn, shared by the skin and sleeve.
                shoulder=pose[22+2*j:24+2*j]
            # Constrain the sliding contacts to the projected shaft between keys.
            if sp and not guarding:
                direction=np.array([math.cos(math.radians(pose[21])),math.sin(math.radians(pose[21]))])
                attach=min(tick/8,1,(keys[-1][0]-tick)/12) if not j and not running else 1
                v=hand-pose[19:21]
                hand=hand+attach*(direction*np.dot(direction,v)-v)
            # Pose keys are projected joints. Keep the transverse bind width.
            if name == "martial":
                # The near seam follows the outside of the collar when the
                # shoulder opens out of the crossed pose. Keep elbow/wrist keys.
                def shoulder_offset(t):
                    if running or rig.get("open_shoulders",False):
                        return np.array([(-6.,0.), (5.,7.)][j])
                    if loop or t in (0,keys[-1][0]):
                        return np.array(SHOULDER_SHIFT[j])
                    return np.array([-8.,0.] if j == 0 and t >= 16 else [0.,0.])
                shoulder += (1-u)*shoulder_offset(start) + u*shoulder_offset(stop)
                if not loop and 0 < u < 1:
                    # Preserve the projected lengths of both end poses while
                    # swinging into and out of the crossed guard.
                    def vectors(key, t):
                        root = rotate(math.radians(key[2]), hip, key[:2]) @ bind[upper]
                        base = root[:2,2]
                        base += shoulder_offset(t)
                        pivot, end = np.array(key[11+4*j:15+4*j]).reshape(2,2)
                        return pivot-base, end-pivot
                    first, last = vectors(a,start), vectors(b,stop)
                    elbow = shoulder + arc(first[0], last[0], u)
                    hand = elbow + arc(first[1], last[1], u, j == 0 and start == 13)
            arm=fit(pt(upper),pt(lower),shoulder,elbow)
            move(arm,upper,upper-1)
            if not sp:
                move(arm,[14,20][j])
            move(fit(pt(lower),palm,elbow,hand),lower)
            if sp:
                move(fit(pt(lower),palm,elbow,hand),[141,142][j])
        if sp:
            center=pose[19:21]
            move(rotate(math.radians(pose[21])-shaft_bind,pt(136),center),136)
            mat[136,:2,0]*=pose[22]
            # #1395 already shows the shield on the back. Swap sockets on
            # the pose cut, never interpolate between hand and spine.
            if guarding:
                move(rotate(0,pt(143),pose[13:15]),143)
                # Far shield, near spear, then the gripping forearm and cuff.
                for node in (143,136,53,142):
                    order.remove(parts[node])
                    order.append(parts[node])
            else:
                offset = [-34,-54] if running else [-8,-46]
                move(torso @ rotate(0,pt(143),hip+offset),143)
                order.remove(parts[143])
                order.insert(0,parts[143])
        if not sp:
            # Mirror 05_03: near sleeve on top of the open side of the coat,
            # far sleeve under the intact side. Both shoulders sit below the head.
            for node in (46,14):
                order.remove(parts[node])
                order.insert(order.index(parts[30]),parts[node])
        if rear_view:
            for node in (14,46,44):
                order.remove(parts[node])
                order.insert(0,parts[node])
            for node in (43,20,45):
                order.remove(parts[node])
                order.insert(order.index(parts[30]),parts[node])
        if not loop and 1<tick<keys[-1][0]-1:
            # Keep both upper arms and their sleeves in the same plane
            # as the forearms when crossing in front of the head.
            if not sp and 4 <= tick <= 14:
                for node in (43,20,44,14):
                    order.remove(parts[node])
                    order.append(parts[node])
            for node in ([53,54,141,142,136] if sp else [45,46]):
                order.remove(parts[node])
                order.append(parts[node])
            if sp:
                for node in (51,52):
                    order.remove(parts[node])
                    order.insert(order.index(parts[53]),parts[node])
        if sp and not guarding:
            # Right forearm closes over the shaft. Both arms stay in front of the back shield.
            for node in (136,53,142,54,141):
                order.remove(parts[node])
                order.append(parts[node])
        frames.append(mat[:,:2,:].transpose(0,2,1).reshape(-1,6))
        orders.append(order)
    save(name,rig,frames,orders,source,loop,candidate)

# Screen coordinates relative to ground. Keys: hips and lean, two knees and
# ankles, two elbows and wrists. Spartan also has a projected prop transform.
def ninja_storm_guard(candidate):
    # Rutube 7965d9a9f5201297ea3d60221b37dc67, 3024..3055 at 30 fps.
    # Rear 3/4 camera. The hidden forearm folds in behind the jacket.
    keys=[]
    for t,y,x in [(0,0,0),(16,-6,3),(28,-9,5),(42,-5,3),(54,-1,1),(64,0,0)]:
        keys.append((t,[
            -6+x,-87+y,10+x*.45,
            -23+x*.5,-53+y*.5,-35,-29, 34+x*.5,-53+y*.5,33,-10,
            -32+x,-123+y,-13+x,-133+y, 25+x,-119+y,55+x,-96+y,
            -5,-23,8]))
    bake("ninja",load("martial"),keys,"7965d9a9f5201297ea3d60221b37dc67 / 100.800s / 32 frames at 30 Hz",True,candidate,rear_view=True)


def ninja_guard():
    # Mobile battle idle. Fixed contact points, exposure starts in 25 Hz ticks.
    keys = []
    for t,x,y,lean in [(0,0,0,11),(3,-4,-5,11),(5,-8,-9,10),(9,-10,-11,10),
                       (13,-12,1,10),(18,-10,-11,10),(21,-8,-9,10),
                       (24,-4,-7,11),(27,0,-1,11),(30,0,0,11)]:
        keys.append((t,[
            x,-84+y,lean,
            -13+x,-54+y,-68,-10, 61+x,-56+y,73,-10,
            -34+x,-130+y,-41+x,-96+y, 49+x,-117+y,83+x,-90+y,
            -6,0,0]))
    bake("ninja",load("martial"),keys,"https://v.qq.com/x/page/i3501ym03vi.html / 528..557 @ 25 Hz",loop=True)


def martial():
    gi=load("martial")
    bake("martial",gi,GUARD_KEYS,"Extreme Butoden stance GIF 00..05, 110 ms each",loop=True)
    martial_power_charge(gi)


def martial_power_charge(gi):
    # Projected joints for the stock 05_03 skin. Muse gi26, 24 fps, is
    # a pose study of group 200 (2/0/1/3/4), not the combat clock.
    # hip, torso degrees, knees/ankles, elbows/hands, relative head turn.
    # The obscured forearm at #86 follows the sweep between #85 and #87.
    lift = [-3,-88,5, -25,-49,-50,-10, 40,-55,36,-10,
            -32,-202,-17,-249, 62,-201,39,-246,-4]
    cross = [-2,-94,4, -21,-54,-36,-10, 26,-52,32,-10,
             -31,-190,27,-233, 55,-191,35,-235,-3]
    high = [0,-96,2, -18,-54,-29,-10, 21,-54,28,-10,
             -29,-191,29,-236, 54,-195,36,-239,-3]
    settle = [-5,-65,15, -51,-51,-66,-10, 49,-56,65,-10,
              -38,-120,-60,-86, 72,-109,72,-151,0]
    brace = [-9,-56,23, -54,-49,-70,-10, 53,-52,70,-10,
             -33,-111,-52,-80, 76,-98,103,-122,2]
    breath = [-8,-60,21, -53,-51,-70,-10, 52,-53,70,-10,
              -34,-116,-55,-83, 76,-101,102,-124,1]
    bake("martial",gi,[
        (5,lift),(7,[-3,-91,5,-23,-52,-42,-10,33,-54,34,-10,
                      -28,-198,12,-240,63,-197,41,-245,-4]),
        (9,cross),(12,high),
        (13,[-1,-90,5,-26,-51,-37,-10,29,-53,36,-10,
             -25,-189,16,-234,60,-191,47,-230,-2]),
        (14,[-2,-81,9,-36,-50,-49,-10,38,-54,48,-10,
             -39,-167,-52,-206,66,-161,61,-201,-1]),
        (15,[-4,-73,12,-44,-50,-59,-10,43,-55,57,-10,
             -42,-143,-77,-130,70,-130,68,-173,-1]),
        (16,settle),(18,brace),(25,breath),(34,brace),(43,breath),(51,brace),(53,breath)
    ],"05_03 martial / Power Charge group 200 / gi26 pose study 0,28,34,40,48,85-88,104,120,143 / project guard blend")


def spartan_charge():
    rig=load("spartan")
    cycle=[(r[0],target(r)) for r in EXPOSURES]
    bake("spartan",rig,cycle+[(24,cycle[0][1])],"1016_role 0000-0023 @24Hz; 28 shield and spear",loop=True)
    plant=[0,-68,0,-28,-44,-32,-10,30,-46,35,-10,46,-153,12,-126,-30,-106,12,-86,12,-99,-90,1]
    bake("spartan",load("spartan"),[
        (8,[-4,-58,15,-39,-37,-48,-11,32,-54,34,-10,41,-84,17,-70,-34,-111,-29,-74,17,-70,5,.69]),
        (18,[-4,-78,0,-34,-52,-47,-10,21,-44,32,-10,36,-189,14,-242,-37,-182,-20,-229,14,-242,-21,.57]),
        (24,[-3,-76,0,-23,-41,-21,-10,18,-40,19,-10,40,-186,16,-230,-34,-173,12,-208,16,-230,-80,.50]),
        (30,plant),(51,plant),
    ],"Sons of Sparta 1395/1400/1403/1406 (back shield), no blast, hold to 1419")


if __name__ == "__main__":
    martial()
    ninja_guard()
    ninja(load("martial"))
    spartan_charge()
