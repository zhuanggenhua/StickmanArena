"""Adapt existing 120/122/132 source holds to the original 05_03 rig.

No interpolation is invented between the uploaded raster cels. Occluded
landmarks are recorded as estimates; the original body meshes remain live.
"""
import hashlib,json,shutil
from pathlib import Path
import numpy as np
from PIL import Image
from web_pose_adapter import Adapter,ROOT,POINTS,aim,joint,rigid_grip

WEB=ROOT/'tools/animation/vfx-web/outputs'
OUT=ROOT/'assets/presentation/fx/anime-static';OUT.mkdir(parents=True,exist_ok=True)
traces={
 'idle':{'canvas':720,'points':[[395,311],[352,382],[353,491],[268,439],[307,489],[415,455],[479,424],[259,570],[210,666],[461,566],[499,666]]},
 'charge':{'canvas':720,'points':[[460,395],[400,448],[379,574],[304,425],[296,492],[412,542],[312,532],[277,600],[211,678],[508,590],[550,678]]},
 'attack':{'canvas':720,'points':[[426,352],[379,411],[384,535],[485,413],[621,388],[482,451],[621,458],[277,617],[190,680],[544,569],[539,667]]},
 'solar':{'canvas':440,'points':[[231,186],[220,222],[213,297],[154,193],[198,157],[299,186],[263,157],[182,354],[161,418],[255,355],[271,414]]},
 'flight':{'canvas':440,'points':[[231,186],[220,222],[213,297],[177,256],[186,297],[256,244],[279,273],[204,348],[181,408],[272,288],[257,334]]},
 'tri':{'canvas':432,'points':[[229,214],[221.5,261.5],[208,338],[244,292],[286,274],[206,298],[287,287],[175,363],[146,411],[266,357],[251,403]]},
 'recover':{'canvas':720,'points':[[452,355],[426.5,431],[407,551],[465,465],[536,460],[355,472],[438,486],[327,616],[231,674],[551,556],[557,664]]}}
files={name:WEB/f'remaining/{name}.webp' for name in ['idle','charge','attack']}
files.update({'solar':WEB/'remaining/anime-refs/solar-pose.png','flight':WEB/'remaining/anime-refs/flight-pose.png','tri':WEB/'anime-trio/kikoho/art/caster-tri.png'})
digit_box=[280,249,318,297]
Image.open(files['tri']).crop(digit_box).save(OUT/'tri-digits.png')
# These are the actual data.js actors, extracted byte-for-byte by the exporter.
for name in ['idle','charge','recover']:
 p=OUT/f'kikoho-{name}.webp'
 assert p.is_file(),'Run export_anime_static.cjs before baking'
 files['kikoho-'+name]=p
for name,data in traces.items():
 size=data['canvas'];anchor=[size/2,size*718/720]
 data['actorAnchor']=anchor
 POINTS['anime-'+name]=[[192+(x-anchor[0])*384/size,367+(y-anchor[1])*384/size] for x,y in data['points']]
class Static(Adapter):
 def solve(self,name,drink=False):
  matrices,hands=super().solve(name,drink)
  p=np.array(POINTS[name]);hip=matrices[self.hip,:2,2]
  # These raster bodies have different proportions from remaining/art/poses.
  # Preserve the source wrist/ankle locations relative to the torso through IK;
  # copying segment directions independently loses head and two-hand contacts.
  roots=[matrices[arm[0],:2,2].copy() for arm in self.arms]
  lengths=[(np.linalg.norm(self.at(lower)-self.at(upper)),np.linalg.norm(self.palms[j]-self.at(lower))) for j,(upper,lower,_,_) in enumerate(self.arms)]
  targets=[hip+(p[w]-p[2])*self.scale for w in [4,6]]
  if name=='anime-solar':
   face=self.face_contact(0,0)
   horizontal=(self.face_contact(.8,0)-face)/.8
   vertical=(self.face_contact(0,-.6)-face)/-.6
   targets=[(matrices[self.head]@(face+horizontal*x-vertical*.75))[:2] for x in [-1.05,1.05]]
  if name=='anime-tri':
   span=(p[4]-p[6])*self.scale
   near=rigid_grip(targets[1],[roots[1],roots[0]-span],[sum(lengths[1])-.01,sum(lengths[0])-.01])
   targets=[near+span,near]
  hands=[]
  for j,(upper,lower,palm,cap) in enumerate(self.arms):
   hint=hip+(p[3 if j==0 else 5]-p[2])*self.scale
   elbow,wrist=joint(roots[j],targets[j],*lengths[j],hint)
   if name in ['anime-solar','anime-tri']:assert np.linalg.norm(wrist-targets[j])<1e-5,(name,j,'Lost source anatomical contact')
   turn=aim(self.at(upper),self.at(lower),roots[j],elbow)
   for n in [upper,cap]:matrices[n]=turn@self.base[n]
   turn=aim(self.at(lower),self.palms[j],elbow,wrist)
   for n in [lower-2,lower-1,lower]:matrices[n]=turn@self.base[n]
   hands.append(wrist)
  for j,(upper,lower,foot) in enumerate(self.legs):
   k,f=(7,8) if j==0 else (9,10)
   root=self.at(upper)+hip-self.at(self.hip)
   end=hip+(p[f]-p[2])*self.scale
   hint=hip+(p[k]-p[2])*self.scale
   knee,end=joint(root,end,np.linalg.norm(self.at(lower)-self.at(upper)),np.linalg.norm(self.at(foot)-self.at(lower)),hint)
   matrices[upper]=aim(self.at(upper),self.at(lower),root,knee)@self.base[upper]
   turn=aim(self.at(lower),self.at(foot),knee,end)
   for n in [lower-1,lower]:matrices[n]=turn@self.base[n]
   matrices[foot]=self.base[foot].copy();matrices[foot,:2,2]+=end-self.at(foot)
  # Preserve a grounded lowest sole without flattening the hovering raised leg.
  def sole(m):
   return max((sum((m[b]@np.array([x,y,1]))[:2]*w for b,x,y,w in v))[1] for p in self.rig['parts'] for v in p['weights'] if any(b in [134,135] for b,_,_,_ in v))
  dy=sole(self.base)-sole(matrices)
  matrices[:,1,2]+=dy
  for hand in hands:hand[1]+=dy
  return matrices,hands
adapter=Static('ninja')
def ease(x):x=max(0,min(1,x));return x*x*(3-2*x)
families={
 'remaining':['idle','charge','attack']}
for family,cels in families.items():
 adapter.save(ROOT/f'assets/rigs/martial_{family}_web.json',['anime-'+c for c in cels],f'Original uploaded {family} raster cel holds, traced independently; original 05_03 lengths, actual two palms and source cut times')
attach={'bone':adapter.head,'center':adapter.face_contact(0,0)[:2].tolist(),'right':adapter.face_contact(.8,0)[:2].tolist()}
manifest={'trace':traces,'headAttach':attach,'handOrder':'far elbow/palm then near elbow/palm; tri upper hand far, lower hand near; charge upper-left far/lower-right near','adaptation':'Absolute wrists/ankles relative to source hip, original lengths through IK, original elbow/knee hints, lowest actual sole grounded. Solar palms constrained to the actual face temples; tri palms retain their original rigid span.','uncertainty':'Head centers, shoulders, hips and knees follow outlines; solar right fist hidden in hair and tri far elbow under the other arm are estimated. Attack upper arm far/lower arm near follows the two cuffs. Source images have no bone identity labels. Holds remain holds.','sources':{str(p.relative_to(ROOT).as_posix()):hashlib.sha256(p.read_bytes()).hexdigest() for p in files.values()},'sourceCode':{str(p.relative_to(ROOT).as_posix()):hashlib.sha256(p.read_bytes()).hexdigest() for p in [WEB/'remaining/anime.js',WEB/'anime-trio/kikoho/effect.js',WEB/'dragon-vfx/data.js']}}
manifest['triDigits']={'box':digit_box,'sourcePalm':[287,287],'scope':'Only the original two hands and fingertips beyond the wrists; no torso or head pixels.'}
(OUT/'source.json').write_text(json.dumps(manifest,separators=(',',':')),'utf8')
print('ANIME_STATIC_OK legacy holds; 120, 122 and 132 use dedicated motion bakers')
