"""Extract the existing 141 gold-hair pixels and original effect strip."""
import hashlib,json,shutil
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from web_pose_adapter import Adapter,POINTS
ROOT=Path(__file__).resolve().parents[2]
WEB=ROOT/'tools/animation/vfx-web/outputs/remaining'
OUT=ROOT/'assets/presentation/fx/saiyan-web';OUT.mkdir(parents=True,exist_ok=True)
images={}
for pose in ['idle','charge']:
 source=WEB/f'gold-{pose}.webp';image=Image.open(source).convert('RGBA')
 values=np.asarray(image).astype(float);red,green,blue,alpha=values.transpose(2,0,1)
 gold=(alpha>32)&(red>70)&(green>60)&(red>blue*1.1)&(green>blue*1.1)&(red<green*1.65)
 limit=355 if pose=='idle' else 375
 gold[limit:]=False
 mask=Image.fromarray((gold*255).astype('uint8')).filter(ImageFilter.MaxFilter(5))
 seed_y,seed_x=np.argwhere(np.asarray(mask)>0)[0]
 ImageDraw.floodfill(mask,(int(seed_x),int(seed_y)),64)
 mask=Image.fromarray(((np.asarray(mask)==64)*255).astype('uint8'))
 # Retain the source black outlines and enclosed ink between gold facets.
 flood=mask.copy();ImageDraw.floodfill(flood,(0,0),128)
 filled=np.asarray(flood)!=128
 selected=np.minimum(np.asarray(image.getchannel('A')),filled.astype('uint8')*255)
 image.putalpha(Image.fromarray(selected));box=image.getbbox();assert box and box[3]<=limit+3
 image.crop(box).save(OUT/f'hair-{pose}.png')
 images[pose]={'box':list(box),'source':source.relative_to(ROOT).as_posix(),'sha256':hashlib.sha256(source.read_bytes()).hexdigest()}
for src,name in [(WEB/'anime-refs/141-strip.png','aura.png'),(WEB/'warrior-refs/fx-hit.webp','hit.webp')]:shutil.copyfile(src,OUT/name)
sources=[WEB/'anime.js',WEB/'player.js',WEB/'idle.webp',WEB/'charge.webp',WEB/'gold-idle.webp',WEB/'gold-charge.webp',WEB/'anime-refs/141-strip.png',WEB/'warrior-refs/fx-hit.webp']
traces={
 'idle':[[395,311],[352,382],[353,491],[268,439],[307,489],[415,455],[479,424],[259,570],[210,666],[461,566],[499,666]],
 'charge':[[460,395],[400,448],[379,574],[304,425],[296,492],[412,542],[312,532],[277,600],[211,678],[508,590],[550,678]],
 'gold-charge':[[381,338],[338,397],[334,506],[285,445],[343,455],[414,443],[384,455],[254,571],[207,669],[420,572],[465,668]],
 'gold-idle':[[394,325],[347,392],[347,500],[266,447],[303,495],[402,462],[461,430],[258,571],[209,669],[445,572],[483,667]]}
for name,points in traces.items():POINTS['saiyan-'+name]=[[192+(x-360)*384/720,367+(y-718)*384/720] for x,y in points]
class Grounded(Adapter):
 def solve(self,name,drink=False):
  matrices,hands=super().solve(name,drink)
  def sole(m):
   return max((sum((m[bone]@np.array([x,y,1]))[:2]*weight for bone,x,y,weight in vertex))[1] for part in self.rig['parts'] for vertex in part['weights'] if any(bone in [134,135] for bone,_,_,_ in vertex))
  offset=sole(self.base)-sole(matrices)
  matrices[:,1,2]+=offset
  for hand in hands:hand[1]+=offset
  return matrices,hands
cels=['saiyan-'+('idle' if i/60<=.36 else 'charge' if i/60<1.19 else 'gold-charge' if i/60<1.71 else 'gold-idle') for i in range(241)]
adapter=Grounded('ninja')
adapter.save(ROOT/'assets/rigs/martial_saiyan.json',cels,'remaining/anime.js 141; four original static raster poses, independently traced, target original lengths and floor contact')
attach={'bone':adapter.head,'center':adapter.face_contact(0,0)[:2].tolist(),'left':adapter.face_contact(-1,0)[:2].tolist(),'right':adapter.face_contact(1,0)[:2].tolist(),'sourceFaceWidth':72}
images['idle']['head']=traces['gold-idle'][0];images['charge']['head']=traces['gold-charge'][0]
(OUT/'source.json').write_text(json.dumps({'id':'141','duration':4,'images':images,'headAttach':attach,'trace':{'canvas':[720,720],'actorAnchor':[360,718],'points':traces,'handOrder':'far then near; normal charge upper-left fist far, lower-right fist near','uncertainty':'Head/shoulder/hip/knees estimated from source outline. Normal-charge near elbow and gold-charge shoulders partly occluded; left-screen leg far/right near inferred from the existing rig convention.'},'sources':{p.relative_to(ROOT).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in sources},'goldTime':1.19,'scope':'Original gold hair only, from existing full image pixels. Body remains the target original rig; four held source poses are adapted independently, with original two palm/cuff identities. Original 9-cell aura and hit strip retained.'}),'utf8')
print('SAIYAN_SOURCE_OK original two gold-hair layers and actual 9-cell aura')
