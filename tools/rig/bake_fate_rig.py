"""Original Fate joint curves on the project's actual 05_03 skinned figure.

The source's original blades and ribbons attach to the two real adapted
palms. Source feet remain planted; no full-body sprite is used.
"""
import base64,json,hashlib
import numpy as np
from web_pose_adapter import Adapter,ROOT,aim,joint,rigid_grip
OUT=ROOT/'tools/animation/work/spartan-28/sword_domain_candidate_assets'
source=json.loads((OUT/'fate-pose-source.json').read_text('utf8'))
rig=Adapter('martial');model_scale=.39;unit=1/model_scale
frames=[];hands=[];far=[];orders=[];table=[]
for sample in source['samples']:
 p=np.array(sample['points'],float)*unit
 m=rig.base.copy()
 lengths=[(np.linalg.norm(rig.at(lower)-rig.at(upper)),np.linalg.norm(rig.at(foot)-rig.at(lower))) for upper,lower,foot in rig.legs]
 offsets=[rig.at(upper)-rig.at(rig.hip) for upper,_,_ in rig.legs]
 feet=[p[8],p[10]]
 hip=rigid_grip(p[2],[feet[j]-offsets[j] for j in range(2)],[sum(v)-.01 for v in lengths])
 torso=aim(rig.at(rig.hip),rig.at(rig.head),hip,hip+p[0]-p[2])
 for n in [5,6,15,30,36,37,38]:m[n]=torso@rig.base[n]
 palms=[]
 for j,(upper,lower,palm,cap) in enumerate(rig.arms):
  root=(torso@rig.base[upper])[:2,2]
  a=np.linalg.norm(rig.at(lower)-rig.at(upper));b=np.linalg.norm(rig.palms[j]-rig.at(lower))
  goal=p[4+2*j]+hip-p[2];hint=p[3+2*j]+hip-p[2]
  delta=goal-root;span=np.linalg.norm(delta)
  if span<abs(a-b)+.01:
   assert span>1e-7,'Authored folded grip lost its elbow side'
   goal=root+delta/span*(abs(a-b)+.01)
  elbow,wrist=joint(root,goal,a,b,hint)
  turn=aim(rig.at(upper),rig.at(lower),root,elbow)
  for n in [upper,cap]:m[n]=turn@rig.base[n]
  turn=aim(rig.at(lower),rig.palms[j],elbow,wrist)
  for n in [lower-2,lower-1,lower]:m[n]=turn@rig.base[n]
  palms.append(wrist)
 for j,(upper,lower,foot) in enumerate(rig.legs):
  root=hip+offsets[j]
  knee,end=joint(root,feet[j],*lengths[j],p[7+2*j])
  assert np.linalg.norm(end-feet[j])<1e-5,'Original source foot plant lost'
  m[upper]=aim(rig.at(upper),rig.at(lower),root,knee)@rig.base[upper]
  turn=aim(rig.at(lower),rig.at(foot),knee,end)
  for n in [lower-1,lower]:m[n]=turn@rig.base[n]
  m[foot]=rig.base[foot].copy();m[foot,:2,2]+=end-rig.at(foot)
 def sole():
  return max(sum((m[b]@np.array([x,y,1]))[1]*w for b,x,y,w in v) for part in rig.rig['parts'] for v in part['weights'] if any(b in [134,135] for b,_,_,_ in v))
 dy=-sole();m[:,1,2]+=dy
 for hand in palms:hand[1]+=dy
 order=[v for v in rig.order() if v not in [6,7,11,12]]
 if not sample['chestGuard']:order[order.index(8):order.index(8)]=[11,12]
 else:order.extend([11,12])
 order.extend([6,7])
 assert len(set(order))==len(order)==len(rig.order())
 frames.append(m[:,:2].transpose(0,2,1).reshape(rig.rig['bones'],6));far.append(palms[0].tolist());hands.append(palms[1].tolist());orders.append(order)
 table.append([(v*model_scale).tolist() for v in palms])
locals=[]
for j,(_,lower,_,_) in enumerate(rig.arms):locals.append({'bone':lower,'point':(np.linalg.inv(rig.base[lower])@np.r_[rig.palms[j],1])[:2].tolist()})
data={'source':source['source'],'source_sha256':source['sha256'],'source_rig':'05_03 original 136 bones and original meshes','fps':1000,'seconds':1.64,'loop':False,'orders':orders,'frames':base64.b64encode(np.array(frames,dtype='<f4').tobytes()).decode(),'hands':hands,'far_hands':far,'palmLocal':locals,'model_scale':model_scale,'scope':'Original continuous two hands, elbow reversals, foot plants and chest-guard layering. Original skeleton proportions preserved; no source actor silhouette or face texture is used.'}
(OUT/'fate-caster.json').write_text(json.dumps(data,separators=(',',':')),'utf8')
(OUT/'fate-hands.json').write_text(json.dumps({'fps':1000,'hands':table,'source':source['sha256'],'maxFootPlantError':1e-5,'scope':'Far then near actual target palms in original stage pixels; source blade angles and ribbon clock retained.'},separators=(',',':')),'utf8')
print('FATE_RIG_OK',len(frames),'poses, true original bones and two actual palms; fixed source foot contacts')
