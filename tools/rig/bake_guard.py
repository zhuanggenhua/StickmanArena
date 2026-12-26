"""013 original held guard poses, with no fabricated demonstration attack."""
import hashlib,json,math
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/guard-web'
OUT.mkdir(parents=True,exist_ok=True)
cels=['guard' if i/60>.42 else 'idle' for i in range(241)]
for outfit in ['spartan','ninja']:
    Adapter(outfit).save(ROOT/f'assets/rigs/{outfit}_guard.json',cels,'remaining/warrior.js 013 original idle/guard held cels')
paths=['tools/animation/vfx-web/outputs/remaining/warrior.js','tools/animation/vfx-web/outputs/remaining/art/poses.json','assets/presentation/fx/potion/shield.webp','assets/presentation/fx/potion/ward.webp']
edge=270+34+28*math.sqrt(1-((-71+53)/(56*156/128/2))**2)
intercept=.94+(680-57-edge)/1800
(OUT/'source.json').write_text(json.dumps({'id':'013','duration':4,'rate':60,'posePoints':{k:POINTS[k] for k in ['idle','guard']},'sources':{p:hashlib.sha256((ROOT/p).read_bytes()).hexdigest() for p in paths},'shieldCenter':[34,-53],'shieldWidth':56,'sourceEvents':{'release':.94,'intercept':intercept,'contact':intercept+(680-15-edge)/1800},'scope':'Original guard/ward; incoming and reflection only from actual attack events'}),'utf8')
print('GUARD_SOURCE_OK both topologies, 241 held poses each')
