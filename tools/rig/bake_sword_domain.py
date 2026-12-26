"""Trace whiteSwordAtlas and its target holds onto the existing 05_03 mesh.

The source has no rig for these two actors. The weapon and its authored arc
are isolated from each source cel, never the face, silhouette or body.
Fate's own articulated actor is handled by export_sword_domain.cjs.
"""
import base64, hashlib, json, re
from io import BytesIO
import numpy as np
from PIL import Image
from web_pose_adapter import Adapter, ROOT, POINTS, aim, joint

OUT = ROOT/'tools/animation/work/spartan-28/sword_domain_candidate_assets'
REF = ROOT/'tools/animation/vfx-web/outputs/sword-domain-v2/references.js'
atlas = Image.open(BytesIO(base64.b64decode(re.search(r'whiteSwordAtlas="data:image/webp;base64,([^"]+)', REF.read_text('utf8'))[1]))).convert('RGBA')
assert atlas.size == (436*8,384*8)

# Atlas-local head, shoulders, hip, far elbow/palm, near elbow/palm, knees
# and ankles. White pommel and guard bound the near grip. Hidden elbow
# centers are estimated along their cuffs. Interpolation is across atlas
# indices only, never across time holds in the source player.
TRACES = {
 0: [(110,135),(92,182),(82,236),(51,207),(71,231),(104,219),(152,225),(73,300),(26,329),(139,280),(130,329)],
 4: [(106,130),(88,178),(81,232),(47,204),(61,239),(109,214),(159,212),(70,296),(26,329),(137,280),(131,329)],
 8: [(98,123),(85,174),(81,227),(42,195),(50,249),(116,203),(161,182),(65,293),(26,329),(130,278),(132,329)],
 11:[(95,121),(84,170),(81,225),(40,192),(39,245),(120,194),(161,164),(60,293),(26,329),(128,277),(132,329)],
 15:[(95,120),(84,170),(81,225),(40,192),(33,244),(121,194),(158,160),(59,291),(26,329),(128,277),(132,329)],
 16:[(112,125),(91,172),(89,226),(52,192),(37,244),(133,197),(178,181),(62,291),(26,329),(135,277),(132,329)],
 17:[(140,138),(113,181),(97,234),(68,191),(39,237),(148,208),(201,222),(65,291),(26,329),(146,282),(132,329)],
 18:[(147,143),(118,186),(100,235),(69,192),(39,237),(156,214),(202,244),(62,291),(26,329),(151,282),(132,329)],
 20:[(148,144),(120,187),(100,235),(69,192),(39,237),(158,214),(202,244),(62,291),(26,329),(151,282),(132,329)],
 39:[(148,144),(120,187),(100,235),(69,192),(39,237),(158,214),(202,244),(62,291),(26,329),(151,282),(132,329)],
 44:[(138,139),(111,185),(97,233),(68,198),(39,241),(145,220),(186,244),(63,292),(26,329),(149,282),(132,329)],
 48:[(128,130),(102,180),(91,230),(63,201),(39,245),(131,215),(170,244),(61,292),(26,329),(143,281),(132,329)],
 52:[(120,128),(96,178),(90,229),(58,200),(41,247),(123,215),(159,244),(61,292),(26,329),(139,281),(132,329)],
 56:[(121,128),(96,178),(90,229),(58,200),(41,247),(123,215),(159,244),(61,292),(26,329),(139,281),(132,329)]
}
TARGET = [
 [(385,311),(353,377),(348,489),(266,437),(309,492),(413,451),(478,424),(254,575),(207,680),(460,558),(497,680)],
 [(395,371),(355,443),(337,548),(250,483),(252,544),(373,516),(408,542),(228,600),(205,685),(437,603),(462,685)]]
class DomainRig(Adapter):
    def solve(self,name,drink=False):
        mat,_=super().solve(name,drink)
        p=np.array(POINTS[name])
        hip=mat[self.hip,:2,2].copy()
        def goal(i):return hip+(p[i]-p[2])*self.scale
        # This atlas uses a forward lean, while the default rig's head
        # center sits behind its hip. Register the whole upper body first.
        torso=aim(self.at(self.hip),self.at(self.head),hip,goal(0))
        for n in [5,6,15,30,36,37,38]:
            mat[n]=torso@self.base[n]
        hands=[]
        for j,(upper,lower,palm,cap) in enumerate(self.arms):
            root=(torso@self.base[upper])[:2,2]
            elbow,wrist=joint(root,goal(4+2*j),np.linalg.norm(self.at(lower)-self.at(upper)),
                              np.linalg.norm(self.palms[j]-self.at(lower)),goal(3+2*j))
            turn=aim(self.at(upper),self.at(lower),root,elbow)
            for n in [upper,cap]:mat[n]=turn@self.base[n]
            turn=aim(self.at(lower),self.palms[j],elbow,wrist)
            for n in [lower-2,lower-1,lower]:mat[n]=turn@self.base[n]
            hands.append(wrist)
        for j,(upper,lower,foot) in enumerate(self.legs):
            root=self.at(upper)+hip-self.at(self.hip)
            knee,end=joint(root,goal(8+2*j),np.linalg.norm(self.at(lower)-self.at(upper)),
                           np.linalg.norm(self.at(foot)-self.at(lower)),goal(7+2*j))
            mat[upper]=aim(self.at(upper),self.at(lower),root,knee)@self.base[upper]
            turn=aim(self.at(lower),self.at(foot),knee,end)
            for n in [lower-1,lower]:mat[n]=turn@self.base[n]
            mat[foot]=self.base[foot].copy()
            mat[foot,:2,2]+=end-self.at(foot)
        def sole(m):
            return max(sum((m[b]@np.array([x,y,1]))[1]*w for b,x,y,w in v)
                       for part in self.rig['parts'] for v in part['weights']
                       if any(b in (134,135) for b,_,_,_ in v))
        dy=sole(self.base)-sole(mat)
        mat[:,1,2]+=dy
        for hand in hands:hand[1]+=dy
        return mat,hands

rig=DomainRig('martial')
tips={0:(286,150),4:(277,113),8:(222,42),11:(171,13),15:(141,8),16:(218,23),
      17:(337,159),18:(330,328),20:(327,338),39:(327,338),44:(325,316),
      48:(315,290),52:(303,274),56:(303,274)}
def put(name, points, anchor, unit):
    POINTS[name]=(rig.rest[2]+(np.array(points)-anchor)*unit/rig.scale-[0,rig.at(rig.hip)[1]/rig.scale]).tolist()
def save(cels, name, scale):
    dest=OUT/(name+'.json')
    data=rig.save(dest,cels,'sword-domain-v2/references.js + sword-domain/data.js')
    data['model_scale']=scale
    dest.write_text(json.dumps(data,separators=(',',':')),'utf8')
    return data

# Fit source hip and lower leg reach to the actual bind pose. Each leg keeps
# its physical bone lengths. Normalize the sole after IK to avoid foot slip.
unit=77/100
blade=Image.new('RGBA',atlas.size)
ids=[]
traces=[]
y,x=np.indices((384,436))
for i in range(57):
    prev=max(k for k in TRACES if k<=i)
    nxt=min(k for k in TRACES if k>=i)
    t=(i-prev)/max(1,nxt-prev)
    points=np.array(TRACES[prev])*(1-t)+np.array(TRACES[nxt])*t
    name=f'white-{i}'
    ids.append(name)
    traces.append(points.tolist())
    put(name,points,[82,333],unit)
    l=i%8*436;top=i//8*384
    pixels=np.array(atlas.crop((l,top,l+436,top+384)))
    # Silver metal extends outwards from the pommel. The attack arc and
    # ground sparks are part of the original sword overlay in cells 16–25.
    hx,hy=points[6]
    ink=(pixels[:,:,:3].min(axis=2)>85)&(pixels[:,:,3]>0)
    ink&=(x>hx-40)&((x>hx-16)|(y<hy-37)|(y>hy+7))
    ink&=~((x<hx+4)&(y>hy+45))
    axis=np.array(tips[prev])*(1-t)+np.array(tips[nxt])*t-points[6]
    a,b=axis/np.linalg.norm(axis)
    d=(x-hx)*a+(y-hy)*b
    u=np.abs((y-hy)*a-(x-hx)*b)
    ink|=((u<=6)&(d>=-31)&(d<=24))|((u<=20)&(d>=13)&(d<=28))
    assert pixels[(u<4)&(np.abs(d)<5),3].max()>127,i
    assert ink.sum()>500,i
    pixels[~ink]=0
    blade.paste(Image.fromarray(pixels),(l,top))
blade.save(OUT/'hand-blade.png')
data=save(ids,'caster',.345/unit)
for i,p in enumerate(TARGET):put('rival-'+str(i),p,[365,683],77/197)
save(['rival-0','rival-1'],'rival',.155*197/77)
(OUT/'trace.json').write_text(json.dumps({'source':hashlib.sha256(REF.read_bytes()).hexdigest(),'holds':traces,
 'target':TARGET,'uncertainty':'Raster joints, occluded palms and limb centers estimated. Near hand holds the white blade.',
 'pivot':[82,351],'scale':.41},separators=(',',':')),'utf8')
print('SWORD_DOMAIN_RIG_OK',len(ids),len(TARGET),len(data['orders']))
