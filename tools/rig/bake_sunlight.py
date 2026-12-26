"""Adapt the uploaded two held sword cels to the existing Spartan rig.

The source switches cels. Its holds and cuts are retained; no invented tween.
The weapon uses the original cel pixels, sampled only inside its authored paths.
"""
import base64,hashlib,json,math,shutil
from pathlib import Path
import numpy as np
from export_charge import rotate

ROOT=Path(__file__).resolve().parents[2]
ART=ROOT/'tools/animation/vfx-web/outputs/remaining/art'
OUT=ROOT/'assets/presentation/fx/sunlight'
rig=json.loads((ROOT/'assets/rigs/spartan/rig.json').read_text('utf8'))
idle=json.loads((ROOT/'assets/rigs/spartan_idle.json').read_text('utf8'))
points=json.loads((ART/'poses.json').read_text('utf8'))['posePoints']
base=np.tile(np.eye(3),(rig['bones'],1,1))
base[:,:2]=np.frombuffer(base64.b64decode(idle['frames']),'<f4').reshape(-1,rig['bones'],3,2)[0].transpose(0,2,1)
at=lambda n:base[n,:2,2].copy()
part={p['node']:i for i,p in enumerate(rig['parts'])}
rest=np.array(points['idle'],float)
factor=abs(at(4)[1])/(355-rest[2,1])

def aim(a,b,c,d):
    u,v=b-a,d-c
    return rotate(math.atan2(u[0]*v[1]-u[1]*v[0],np.dot(u,v)),a,c)

def solve(name):
    p=np.array(points[name],float);m=base.copy()
    hip=at(4)+(p[2]-rest[2])*factor
    old=rest[1]-rest[2];new=p[1]-p[2]
    angle=math.atan2(old[0]*new[1]-old[1]*new[0],np.dot(old,new))
    torso=rotate(angle,at(4),hip)
    for n in (4,5,139,140):m[n]=torso@base[n]
    for upper,lower,palm,e,w in [(25,28,141,3,4),(31,34,142,5,6)]:
        shoulder=(torso@base[upper])[:2,2]
        a=p[e]-p[1];b=p[w]-p[e]
        elbow=shoulder+a/np.linalg.norm(a)*np.linalg.norm(at(lower)-at(upper))
        wrist=elbow+b/np.linalg.norm(b)*np.linalg.norm(at(palm)-at(lower))
        for n in (upper-1,upper):m[n]=aim(at(upper),at(lower),shoulder,elbow)@base[n]
        t=aim(at(lower),at(palm),elbow,wrist)
        for n in (lower,palm):m[n]=t@base[n]
    for upper,lower,foot,k,f in [(37,39,138,7,8),(42,44,137,9,10)]:
        root=at(upper)+hip-at(4)
        end=at(foot)+(p[f]-rest[f])*factor
        a=np.linalg.norm(at(lower)-at(upper));b=np.linalg.norm(at(foot)-at(lower))
        delta=end-root;span=np.linalg.norm(delta)
        assert abs(a-b)<span<a+b,('unreachable source stance',name,span,a,b)
        along=(a*a-b*b+span*span)/(2*span);h=math.sqrt(max(0,a*a-along*along))
        axis=delta/span;side=np.array([-axis[1],axis[0]])
        hint=at(lower)+(p[k]-rest[k])*factor
        knee=min([root+axis*along+side*h,root+axis*along-side*h],key=lambda q:np.linalg.norm(q-hint))
        m[upper]=aim(at(upper),at(lower),root,knee)@base[upper]
        t=aim(at(lower),at(foot),knee,end)
        for n in (lower-1,lower):m[n]=t@base[n]
        m[foot]=rotate(0,at(foot),end)@base[foot]
    # Keep the costume shield behind the torso while the selected prop is a sword.
    m[143]=torso@rotate(0,at(143),at(4)+[-8,-46])@base[143]
    return m

poses={name:solve(name) for name in ['idle','sword-ready','sword-strike']}
frames=[];orders=[];hands=[];weapons=[];study=[]
for tick in range(217):
    name='sword-ready' if 18<tick<79.2 else 'sword-strike' if 79.2<=tick<148.8 else 'idle'
    m=poses[name].copy()
    order=list(idle['orders'][0]);order.remove(part[136]);order.remove(part[143]);order.insert(0,part[143])
    frames.append(m[:,:2].transpose(0,2,1).reshape(rig['bones'],6))
    orders.append(order);hands.append(m[142,:2,2].tolist());weapons.append(name)
    study.append({'time':tick/60,'cel':name,'sourcePoints':points[name],'grip':m[142,:2,2].tolist()})
data=np.array(frames,dtype='<f4')
for name,m in poses.items():
    for upper,lower,palm in [(25,28,141),(31,34,142)]:
        for a,b in [(upper,lower),(lower,palm)]:assert abs(np.linalg.norm(m[a,:2,2]-m[b,:2,2])-np.linalg.norm(at(a)-at(b)))<1e-6
clip={'source':'uploaded remaining/warrior.js 040 held cels and art/poses.json','seconds':3.6,'loop':False,'orders':orders,'frames':base64.b64encode(data.tobytes()).decode(),'hands':hands,'sword_cels':weapons,'sword_scale':factor}
(ROOT/'assets/rigs/spartan_sunlight.json').write_text(json.dumps(clip,separators=(',',':')),'utf8')
(OUT/'pose-study.json').write_text(json.dumps({'sourceSha256':hashlib.sha256((ART/'poses.json').read_bytes()).hexdigest(),'nearArm':[31,34,142],'frames':study},separators=(',',':')),'utf8')
for name in ['sword-ready','sword-strike']:shutil.copyfile(ART/(name+'.webp'),OUT/(name+'.webp'))
print('SUNLIGHT_POSE_OK 217 samples; original held cuts; authored near arm -> rig 31/34/142; original bone lengths; original sword pixels')

# Sharingan copies the effect while keeping the selected Ninja costume. Bake
# the same uploaded holds for its 05_03 topology rather than loading 28 bones.
def bake_copy():
    from martial_guard import GUARD_KEYS
    r=json.loads((ROOT/'assets/rigs/martial/rig.json').read_text('utf8'))
    guard=json.loads((ROOT/'assets/rigs/ninja_idle.json').read_text('utf8'))
    b=np.tile(np.eye(3),(r['bones'],1,1))
    b[:,:2]=np.frombuffer(base64.b64decode(guard['frames']),'<f4').reshape(-1,r['bones'],3,2)[0].transpose(0,2,1)
    pos=lambda n:b[n,:2,2].copy()
    scale=abs(pos(5)[1])/(355-rest[2,1])
    palms=[np.array(GUARD_KEYS[0][1][13:15]),np.array(GUARD_KEYS[0][1][17:19])]
    frames=[];hands=[]
    for cel in weapons:
        m=b.copy();p=np.array(points[cel],float)
        if True:
            hip=pos(5)+(p[2]-rest[2])*scale
            a,c=rest[1]-rest[2],p[1]-p[2]
            theta=math.atan2(a[0]*c[1]-a[1]*c[0],np.dot(a,c))
            torso=rotate(theta,pos(5),hip)
            for n in (5,6,15,30,36,37,38):m[n]=torso@b[n]
            for j,(upper,lower,sleeve,e,w) in enumerate([(7,10,14,3,4),(16,19,20,5,6)]):
                shoulder=(torso@b[upper])[:2,2]
                a=p[e]-p[1];c=p[w]-p[e]
                elbow=shoulder+a/np.linalg.norm(a)*np.linalg.norm(pos(lower)-pos(upper))
                wrist=elbow+c/np.linalg.norm(c)*np.linalg.norm(palms[j]-pos(lower))
                t=aim(pos(upper),pos(lower),shoulder,elbow)
                for n in (upper,sleeve):m[n]=t@b[n]
                t=aim(pos(lower),palms[j],elbow,wrist)
                for n in (lower-2,lower-1,lower):m[n]=t@b[n]
            for upper,lower,foot,k,f in [(23,25,134,7,8),(27,29,135,9,10)]:
                root=pos(upper)+hip-pos(5);end=pos(foot)+(p[f]-rest[f])*scale
                a=np.linalg.norm(pos(lower)-pos(upper));c=np.linalg.norm(pos(foot)-pos(lower))
                delta=end-root;span=np.linalg.norm(delta)
                # Shorter 05_03 legs constrain the authored step to their reachable
                # radius; preserve the intended foot direction and bone lengths.
                if span>=a+c:
                    end=root+delta/span*(a+c-.1);delta=end-root;span=np.linalg.norm(delta)
                assert abs(a-c)<span<a+c,(cel,span,a+c,upper)
                along=(a*a-c*c+span*span)/(2*span);h=math.sqrt(max(0,a*a-along*along));axis=delta/span
                side=np.array([-axis[1],axis[0]]);hint=pos(lower)+(p[k]-rest[k])*scale
                knee=min([root+axis*along+side*h,root+axis*along-side*h],key=lambda q:np.linalg.norm(q-hint))
                m[upper]=aim(pos(upper),pos(lower),root,knee)@b[upper]
                t=aim(pos(lower),pos(foot),knee,end)
                for n in (lower-1,lower):m[n]=t@b[n]
                m[foot]=rotate(0,pos(foot),end)@b[foot]
        hand_part=next(part for part in r['parts'] if part['node']==45)
        vertices=[sum((m[bone]@np.array([x,y,1]))[:2]*weight for bone,x,y,weight in vertex) for vertex in hand_part['weights']]
        axis=m[19,:2,2]-m[16,:2,2]
        hands.append(max(vertices,key=lambda v:np.dot(v-m[19,:2,2],axis)).tolist())
        frames.append(m[:,:2].transpose(0,2,1).reshape(r['bones'],6))
    clip={**json.loads((ROOT/'assets/rigs/spartan_sunlight.json').read_text('utf8')),'frames':base64.b64encode(np.array(frames,dtype='<f4').tobytes()).decode(),'orders':[guard['orders'][0]]*217,'hands':hands,'sword_scale':scale}
    (ROOT/'assets/rigs/ninja_sunlight.json').write_text(json.dumps(clip,separators=(',',':')),'utf8')
    print('SUNLIGHT_COPY_POSE_OK same source holds on Ninja 05_03 topology; actual near hand weights45/bone19')

bake_copy()
