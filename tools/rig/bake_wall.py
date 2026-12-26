"""Split source 041 construction and later true upgraded 012 release."""
import hashlib,json
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/wall-web';OUT.mkdir(parents=True,exist_ok=True)
for outfit in ['spartan','ninja']:
 for build in [True,False]:
  cels=[('dig' if .42<i/60<1.15 else 'crossbow-down' if 1.15<=i/60<1.2 else 'idle') if build else ('crossbow-down' if .3<i/60<1.88 else 'crossbow-down-empty' if 1.88<=i/60<2.8 else 'idle') for i in range(241)]
  path=ROOT/f'assets/rigs/{outfit}_{"wall_build" if build else "wallbow"}.json'
  data=Adapter(outfit).save(path,cels,'remaining/warrior.js 041 construction / real later upgraded 012; no extra attack during buff')
  if not build:
   scale=data['source_scale']
   data['muzzles']=[[hand[0]+(334-POINTS[name][6][0])*scale,hand[1]+(209.8-POINTS[name][6][1])*scale] for name,hand in zip(cels,data['hands'])]
   path.write_text(json.dumps(data,separators=(',',':')),'utf8')
files=['tools/animation/vfx-web/outputs/remaining/warrior.js','tools/animation/vfx-web/outputs/remaining/art/poses.json','assets/presentation/fx/crossbow-web/palisade.webp','assets/presentation/fx/crossbow-web/fx-dust.webp']
(OUT/'source.json').write_text(json.dumps({'id':'041','duration':4,'sources':{p:hashlib.sha256((ROOT/p).read_bytes()).hexdigest() for p in files},'build':{'start':.42,'end':1.15,'width':146,'centerX':41},'rise':[.67,1.2],'upgradedBow':{'id':'012','release':1.88,'speed':1900},'scope':'Original construction and persistent ground wall; shot in the original combined demo is only rendered by a later real upgraded 012 event. Elevation uses the actual game location.'}),'utf8')
print('WALL_SOURCE_OK construction and upgraded held down-shot on both original rigs')
