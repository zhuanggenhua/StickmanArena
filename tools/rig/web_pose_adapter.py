"""Retarget uploaded authored joint points to the original costume meshes.

No body images are converted into new animation textures. Source holds remain
holds; optional prop contacts constrain the same original two-bone chains.
"""
import base64,json,math
from pathlib import Path
import numpy as np
from PIL import Image
from export_charge import rotate

ROOT=Path(__file__).resolve().parents[2]
POINTS=json.loads((ROOT/'tools/animation/vfx-web/outputs/remaining/art/poses.json').read_text('utf8'))['posePoints']

def aim(a,b,c,d):
    u,v=b-a,d-c
    return rotate(math.atan2(u[0]*v[1]-u[1]*v[0],np.dot(u,v)),a,c)

def joint(root,end,a,b,hint):
    delta=end-root;span=np.linalg.norm(delta)
    if span>=a+b:
        end=root+delta/span*(a+b-.01);delta=end-root;span=np.linalg.norm(delta)
    assert abs(a-b)<span<a+b,('unreachable chain',span,a,b)
    along=(a*a-b*b+span*span)/(2*span);h=math.sqrt(max(0,a*a-along*along));axis=delta/span
    side=np.array([-axis[1],axis[0]])
    return min([root+axis*along+side*h,root+axis*along-side*h],key=lambda q:np.linalg.norm(q-hint)),end

def rigid_grip(point,centers,radii):
    """Nearest rigid prop location reachable by both original arm chains."""
    a,b=centers;ra,rb=radii
    inside=lambda p:np.linalg.norm(p-a)<=ra+1e-7 and np.linalg.norm(p-b)<=rb+1e-7
    candidates=[point] if inside(point) else []
    for center,radius in zip(centers,radii):
        delta=point-center
        if np.linalg.norm(delta)>1e-8:
            p=center+delta/np.linalg.norm(delta)*radius
            if inside(p):candidates.append(p)
    delta=b-a;distance=np.linalg.norm(delta)
    assert distance<ra+rb,'Uploaded grip span cannot fit target arms'
    if distance>abs(ra-rb) and distance>1e-8:
        axis=delta/distance;side=np.array([-axis[1],axis[0]])
        along=(ra*ra-rb*rb+distance*distance)/(2*distance)
        height=math.sqrt(max(0,ra*ra-along*along))
        candidates.extend([a+axis*along+side*height,a+axis*along-side*height])
    assert candidates,'No reachable two-hand location'
    return min(candidates,key=lambda p:np.linalg.norm(p-point))

class Adapter:
    def rigid_prop(self,name):
        return name.startswith('crossbow') or name in ('dig','dig-recover')

    def __init__(self,outfit='spartan'):
        self.sp=outfit=='spartan'
        self.rig=json.loads((ROOT/f'assets/rigs/{"spartan" if self.sp else "martial"}/rig.json').read_text('utf8'))
        self.idle=json.loads((ROOT/f'assets/rigs/{outfit}_idle.json').read_text('utf8'))
        self.base=np.tile(np.eye(3),(self.rig['bones'],1,1))
        self.base[:,:2]=np.frombuffer(base64.b64decode(self.idle['frames']),'<f4').reshape(-1,self.rig['bones'],3,2)[0].transpose(0,2,1)
        self.hip=4 if self.sp else 5;self.head=5 if self.sp else 30
        self.rest=np.array(POINTS['idle'],float)
        self.scale=abs(self.at(self.hip)[1])/(355-self.rest[2,1])
        if self.sp:
            self.arms=[(25,28,141,24),(31,34,142,30)]
            self.legs=[(37,39,138),(42,44,137)]
            self.palms=[self.at(141),self.at(142)]
        else:
            self.arms=[(7,10,None,14),(16,19,None,20)]
            self.legs=[(23,25,134),(27,29,135)]
            self.palms=[]
            for node,elbow in [(46,10),(45,19)]:
                hand=next(p for p in self.rig['parts'] if p['node']==node)
                vertices=[sum((self.base[bone]@np.array([x,y,1]))[:2]*weight for bone,x,y,weight in vertex) for vertex in hand['weights']]
                # These source parts contain the entire forearm. Its centroid
                # is not the hand; take the distal rounded cap at the wrist.
                distal=sorted(vertices,key=lambda p:np.linalg.norm(p-self.at(elbow)))[-4:]
                self.palms.append(np.mean(distal,axis=0))
        self.parts={p['node']:i for i,p in enumerate(self.rig['parts'])}
        self.mouth_local=self.face_contact()

    def at(self,n):return self.base[n,:2,2].copy()

    def face_contact(self,horizontal=.8,vertical=.6):
        part=next(p for p in self.rig['parts'] if p['node']==self.head)
        folder='spartan' if self.sp else 'martial'
        image=np.array(Image.open(ROOT/f'assets/rigs/{folder}/sheet_{part["sheet"]}.png').convert('RGBA'))
        uv=np.array(part['uv']);height,width=image.shape[:2]
        lo=np.floor(uv.min(0)*[width,height]).astype(int);hi=np.ceil(uv.max(0)*[width,height]).astype(int)
        crop=image[lo[1]:hi[1],lo[0]:hi[0]]
        y,x=np.where((crop[:,:,:3]>240).all(2)&(crop[:,:,3]>200))
        assert len(x)>20,'Actual head has no readable white-face landmark'
        point=(lo+[(x.min()+x.max())/2+horizontal*(x.max()-x.min())/2,(y.min()+y.max())/2+vertical*(y.max()-y.min())/2])/[width,height]
        for i in range(0,len(part['indices']),3):
            ids=part['indices'][i:i+3];basis=np.vstack([uv[ids].T,np.ones(3)])
            if abs(np.linalg.det(basis))<1e-12:continue
            weights=np.linalg.solve(basis,np.r_[point,1])
            if weights.min()<-.0001:continue
            local=[]
            for v in ids:
                assert len(part['weights'][v])==1 and part['weights'][v][0][0]==self.head
                _,a,b,_=part['weights'][v][0];local.append([a,b])
            return np.r_[weights@np.array(local),1]
        raise AssertionError('Mouth landmark is outside the original head mesh')

    def solve(self,name,drink=False,*,pose=None,grip=None):
        p=np.array(POINTS[name] if pose is None else pose,float);m=self.base.copy()
        hip=self.at(self.hip)+(p[2]-self.rest[2])*self.scale
        u,v=self.rest[1]-self.rest[2],p[1]-p[2]
        angle=math.atan2(u[0]*v[1]-u[1]*v[0],np.dot(u,v))
        torso=rotate(angle,self.at(self.hip),hip)
        for n in ([4,5,139,140] if self.sp else [5,6,15,30,36,37,38]):m[n]=torso@self.base[n]
        hands=[]
        for j,(upper,lower,palm,cap) in enumerate(self.arms):
            e,w=(3,4) if j==0 else (5,6)
            shoulder=(torso@self.base[upper])[:2,2]
            a=np.linalg.norm(self.at(lower)-self.at(upper));b=np.linalg.norm(self.palms[j]-self.at(lower))
            axis=p[e]-p[1];tail=p[w]-p[e]
            elbow=shoulder+axis/np.linalg.norm(axis)*a
            wrist=elbow+tail/np.linalg.norm(tail)*b
            if drink and j==0:
                # Original bottle neck meets the actual target costume face.
                t=-2.11;neck=np.array([239+22*math.sin(t),153-22*math.cos(t)])
                offset=(neck-p[4])*self.scale
                wrist=(m[self.head]@self.mouth_local)[:2]-offset
                elbow,wrist=joint(shoulder,wrist,a,b,elbow)
            turn=aim(self.at(upper),self.at(lower),shoulder,elbow)
            for n in (upper,cap):m[n]=turn@self.base[n]
            turn=aim(self.at(lower),self.palms[j],elbow,wrist)
            for n in ([lower,palm] if self.sp else [lower-2,lower-1,lower]):m[n]=turn@self.base[n]
            hands.append(wrist)
            assert abs(np.linalg.norm(elbow-shoulder)-a)<1e-6
            assert abs(np.linalg.norm(wrist-elbow)-b)<1e-6
        if self.rigid_prop(name):
            # Preserve the source weapon and both contacts as one rigid shape.
            # A shorter costume arm must not stretch or leave the grip floating.
            span=(p[4]-p[6])*self.scale
            roots=[(torso@self.base[arm[0]])[:2,2] for arm in self.arms]
            lengths=[(np.linalg.norm(self.at(arm[1])-self.at(arm[0])),np.linalg.norm(self.palms[j]-self.at(arm[1]))) for j,arm in enumerate(self.arms)]
            preferred=hands[1] if grip is None else grip
            near=rigid_grip(preferred,[roots[1],roots[0]-span],[sum(lengths[1])-.01,sum(lengths[0])-.01])
            targets=[near+span,near]
            for j,(upper,lower,palm,cap) in enumerate(self.arms):
                hint=m[lower,:2,2]
                if grip is not None:
                    # Stay on the same side of the shoulder–wrist axis when
                    # a hand passes behind the shoulder during the upswing.
                    dx,dy=targets[j]-roots[j]
                    hint=roots[j]+np.array([-dy,dx])
                elbow,wrist=joint(roots[j],targets[j],*lengths[j],hint)
                assert np.linalg.norm(wrist-targets[j])<1e-5
                turn=aim(self.at(upper),self.at(lower),roots[j],elbow)
                for n in (upper,cap):m[n]=turn@self.base[n]
                turn=aim(self.at(lower),self.palms[j],elbow,wrist)
                for n in ([lower,palm] if self.sp else [lower-2,lower-1,lower]):m[n]=turn@self.base[n]
            hands=targets
        for j,(upper,lower,foot) in enumerate(self.legs):
            k,f=(7,8) if j==0 else (9,10)
            root=self.at(upper)+hip-self.at(self.hip)
            end=self.at(foot)+(p[f]-self.rest[f])*self.scale
            a=np.linalg.norm(self.at(lower)-self.at(upper));b=np.linalg.norm(self.at(foot)-self.at(lower))
            hint=self.at(lower)+(p[k]-self.rest[k])*self.scale
            knee,end=joint(root,end,a,b,hint)
            m[upper]=aim(self.at(upper),self.at(lower),root,knee)@self.base[upper]
            turn=aim(self.at(lower),self.at(foot),knee,end)
            for n in (lower-1,lower):m[n]=turn@self.base[n]
            m[foot]=rotate(0,self.at(foot),end)@self.base[foot]
        return m,hands

    def order(self,hide_shield=True):
        order=list(self.idle['orders'][0])
        if self.sp:
            for n in [136]+([143] if hide_shield else []):order.remove(self.parts[n])
        return order

    def save(self,path,cels,source,contacts=None):
        frames=[];hands=[];far=[];mouths=[]
        for cel in cels:
            drink=cel in ['potion-sip','potion-sip-low']
            mat,palms=self.solve(cel,drink)
            if drink:
                p=np.array(POINTS[cel]);neck=np.array([239+22*math.sin(-2.11),153-22*math.cos(-2.11)])
                mouth=(mat[self.head]@self.mouth_local)[:2]
                assert np.linalg.norm(palms[0]+(neck-p[4])*self.scale-mouth)<1e-5,'Bottle neck missed the actual face'
            frames.append(mat[:,:2].transpose(0,2,1).reshape(self.rig['bones'],6))
            hands.append(palms[1].tolist());far.append(palms[0].tolist());mouths.append((mat[self.head]@self.mouth_local)[:2].tolist())
        data={'source':source,'seconds':(len(cels)-1)/60,'loop':False,'orders':[self.order()]*len(cels),'frames':base64.b64encode(np.array(frames,dtype='<f4').tobytes()).decode(),'hands':hands,'far_hands':far,'mouths':mouths,'source_cels':cels,'source_scale':self.scale}
        path.write_text(json.dumps(data,separators=(',',':')),'utf8')
        return data
