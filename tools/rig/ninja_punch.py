"""Ninja basic melee. Source 25 Hz #80..90. Local pixels from (450,210).
Draft points: head, neck, pelvis, near shoulder/elbow/fist, far S/E/F,
near knee/ankle/toe, far K/A/T. The far hand under the punch is occluded.
"""
from pathlib import Path
from projected_chain import hinge,bind_xy
import json
import numpy as np
ROOT=Path('outputs/ninja-punch')
GROUPS=[[0,1,2],[1,3,4,5],[1,6,7,8],[2,9,10,11],[2,12,13,14]]
DRAW={
80:[[91,69],[94,82],[109,117],[75,80],[61,89],[46,97],[111,80],[136,81],[125,91],[74,144],[48,180],[42,189],[119,148],[134,179],[140,184]],
81:[[74,72],[86,82],[110,115],[73,79],[63,80],[53,82],[102,76],[126,77],[156,81],[75,143],[42,178],[35,185],[116,138],[145,170],[132,181]],
83:[[145,75],[129,88],[105,132],[119,91],[153,94],[192,91],[133,88],[128,109],[149,99],[73,165],[41,177],[46,189],[150,155],[179,184],[190,184]],
89:[[189,42],[173,60],[172,100],[155,62],[151,75],[178,61],[183,56],[203,65],[224,62],[160,142],[125,174],[131,190],[199,133],[220,181],[235,185]]
}
for i,x,y in [(84,30,0),(86,44,0),(87,59,0)]:
    DRAW[i]=(np.array(DRAW[83])+[x,y]).tolist()
for i in [82,85,88,90]: DRAW[i]=DRAW[i-1]

# Hip-relative blocking for 05_03. The raw trace above uses the mobile
# fighter's small head. Roll the near shoulder forward and tuck the return
# arm on the far side so the fist clears the large round head in profile.
# Each chain is shoulder, elbow, fist. The far arm is inferred.
DRIVE = [[34,-68],[73,-65],[117,-69],[12,-76],[8,-45],[35,-61]]

# Preserve source holds. Solve once across repeated exposures, ignoring root travel.
HOLDS=[(80,), (81,82), (83,), (84,85), (86,87,88), (89,90)]
IDS=[(3,4,12,14),(4,5,14,16),(6,7,11,13),(7,8,13,15),(2,9,24,26),(9,10,26,28),(2,12,23,25),(12,13,25,27)]
def norm(a):
    return np.linalg.norm(a)

def solve(row, samples):
    p=np.array(DRAW[row],float)
    out=p.copy()
    accepted={}
    for a,b,j,k in IDS:
        if 83<=row<=88 and b in (7,8): continue
        v=p[b]-p[a]
        found=[]
        for s in samples:
            off=p[a]-np.array(DRAW[s['i']])[a]
            q=np.array(s['p'])[[j,k]]
            vis=min(q[:,2])
            err=max(norm(z) for z in q[:,:2]+off-p[[a,b]])
            u=np.subtract(s['world'][k],s['world'][j])
            if err>24 or vis<.42 or norm(u[:2])<.03: continue
            agreement=u[:2]@v/norm(v)/norm(u[:2])
            if agreement<.80: continue
            # Project the 3D segment into camera space. Constrain length
            # with the observed silhouette to limit depth errors in side views.
            length=np.clip(norm(v)*norm(u[:2])/norm(u),.8*norm(v),norm(v))
            found.append((err+12*(1-vis)+24*(1-agreement),u[:2]/norm(u[:2])*length,s))
        if found:
            _,u,s=min(found,key=lambda x:x[0])
            out[b]=out[a]+.5*(u+v)
            accepted[b]=[s['i'],s['side']]
    return out,accepted

def retarget(row,p,bind):
    # Pose-specific support contacts and projected reach for the 05_03 costume.
    idx=next(i for i,h in enumerate(HOLDS) if row in h)
    x,y,rear,front,pitch,lead=[
        (0,-82,[-55,-11],[35,-10],-6,0),
        (-4,-82,[-55,-11],[41,-23],-6,0),
        (6,-68,[-55,-20],[73,-10],-50,0),
        (11,-68,[-55,-20],[73,-10],-50,0),
        (12,-69,[-55,-20],[73,-10],-50,0),
        (19,-84,[-28,-20],[73,-10],-50,0)][idx]
    lean=np.degrees(np.arctan2(*(p[1]-p[2])*[1,-1]))*.65
    c,s=np.cos(np.radians(lean)),np.sin(np.radians(lean))
    root=np.array([x,y])
    values=[x,y,lean]
    for a,foot in [(9,rear),(12,front)]:
        v=p[a]-(p[2]+p[a+1])*.5
        knee=hinge(root,foot,(root+foot)*.5+v*.82,[(32,47),(35,51)],-1 if a==12 and 83<=row<=88 else None)
        values.extend([*knee,*foot])
    shoulders=[]
    for a,node in [(3,7),(6,16)]:
        shoulder=root+np.array([[c,-s],[s,c]])@(bind[node]-bind[5])
        upper,fore=p[a+1]-p[a],p[a+2]-p[a+1]
        def project(v,lo,hi): return v/norm(v)*np.clip(norm(v)*1.17,lo,hi)
        e=shoulder+project(upper,29,39)
        hand=e+project(fore,34,44)
        if row==80 and a==6:
            # Guard in front of the jacket instead of burying the fist in the sleeve.
            hand=e+project(fore,28,34)
            hand[1]+=9
        if 83<=row<=88:
            shoulder,e,hand=root+np.asarray(DRIVE[a-3:a],float)
        shoulders.extend(shoulder)
        if row==89 and a==3:
            hand=shoulder+[24,4]
            e=shoulder+[-12,28]
        e=hinge(shoulder,hand,e,[(28,40),(30,45)])
        values.extend([*e,*hand])
    # Head and torso are not rigidly parallel through the turn.
    return [*values,[7,10,5,3,3,-4][idx]-lean,pitch,lead,*shoulders]

def export():
    from export_charge import load,OUT,bake
    bind=bind_xy(load("martial"))
    results=json.loads((ROOT/'observations.json').read_text())
    frames={}
    for group in HOLDS:
        p,used=solve(group[0],[s for s in results if s['i'] in group])
        # MediaPipe is diagnostic only. Compare under the same joint limits.
        candidate=retarget(group[0],p,bind)
        pose=retarget(group[0],np.array(DRAW[group[0]],float),bind)
        if 83<=group[0]<=88:
            used={k:v for k,v in used.items() if k>=9}
        for i in group: frames[i]=dict(pose=pose,candidate=candidate,used=used,trace=DRAW[i])
    ids=[80+t*25//60 for t in range(26)]
    keys=[(t,frames[i]['pose']) for t,i in enumerate(ids+[90])]
    dest=OUT/'ninja_punch.json'
    bake('ninja',load('martial'),keys,'i3501ym03vi #80-90 @25 Hz / manual landmarks + constrained 05_03',loop=True,candidate=dest,projected_shoulders=True)
    clip=json.loads(dest.read_text())
    clip['loop']=False
    # The lead foot is seen in reverse during the turned step. Reflect its
    # bind basis, then turn the toe toward the ground with the heel raised.
    import base64
    m=np.frombuffer(base64.b64decode(clip['frames']),'<f4').reshape(26,-1,6).copy()
    theta=np.radians(-33)
    c,s=np.cos(theta),np.sin(theta)
    for t,(frame,i) in enumerate(zip(m,ids)):
        if i==80:
            # Far forearm crosses in front of the zip on the first guard.
            layers=clip['orders'][t]
            layers.remove(6)
            layers.insert(layers.index(11),6)
        if i in (81,82):
            foot=frame[135,:4].reshape(2,2)
            foot[:]=foot@np.array([[-c,-s],[-s,c]])
        if i>=83:
            # Visible rear toe turns under the heel during the lunge.
            c,s=np.cos(np.radians(63)),np.sin(np.radians(63))
            foot=frame[134,:4].reshape(2,2)
            foot[:]=m[0,135,:4].reshape(2,2)@np.array([[c,s],[-s,c]])
    # The same forward fist sample that drives the contact burst sets
    # approach distance. Its reach changes when the shoulder rolls.
    arm=m[10,10]
    clip['contact_reach']=float(arm[4]+2.24*arm[0])
    clip['frames']=base64.b64encode(m.tobytes()).decode()
    dest.write_text(json.dumps(clip,separators=(',',':')))
    (ROOT/'solve.json').write_text(json.dumps(dict(samples=ids,frames=frames,groups=GROUPS,drive=DRIVE)))
if __name__=='__main__': export()
