"""Additional common 002 webpage shield candidate, separate from bare guarding."""
import hashlib,json,shutil
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/common-guard-web';OUT.mkdir(parents=True,exist_ok=True)
cels=['guard' if .62<i/60<2.31 else 'idle' for i in range(241)]
for outfit in ['spartan','ninja']:
 Adapter(outfit).save(ROOT/f'assets/rigs/{outfit}_common_guard.json',cels,'remaining/common.js 002 held idle/guard; existing bare forearm guard is a different presentation')
paths=['tools/animation/vfx-web/outputs/remaining/common.js','tools/animation/vfx-web/outputs/remaining/art/poses.json','assets/presentation/fx/potion/shield.webp','assets/presentation/fx/shield-melee-web/fx-hit.webp']
(OUT/'source.json').write_text(json.dumps({'id':'002','duration':4,'sources':{p:hashlib.sha256((ROOT/p).read_bytes()).hexdigest() for p in paths},'posePoints':{k:POINTS[k] for k in ['idle','guard']},'shield':{'center':[31,-51],'width':55,'start':.55,'end':2.4},'scope':'Additional original webpage held shield; classic forearm guard remains. Incoming arrows are rendered only for real attack events; no fabricated high-shot miss.'}),'utf8')
print('COMMON_GUARD_SOURCE_OK two original rigs and original independent shield, actual incoming events only')
