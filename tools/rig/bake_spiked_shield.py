"""Record the existing 020 source; its guard pose is identical to 013."""
import hashlib,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/presentation/fx/spiked-shield-web';OUT.mkdir(parents=True,exist_ok=True)
paths=['tools/animation/vfx-web/outputs/remaining/warrior.js','tools/animation/vfx-web/outputs/remaining/art/poses.json','tools/animation/vfx-web/outputs/remaining/art/shield.webp','tools/animation/vfx-web/outputs/remaining/warrior-refs/fx-ward.webp']
(OUT/'source.json').write_text(json.dumps({'id':'020','duration':4,'sources':{p:hashlib.sha256((ROOT/p).read_bytes()).hexdigest() for p in paths},'poseIdentity':'020 and 013 share idle until t>.42, then guard in the original warrior.js','poseReferences':['assets/rigs/spartan_guard.json','assets/rigs/ninja_guard.json'],'spikes':{'count':3,'width':56,'rowStep':.23,'fill':'#c1e5e8','outline':'#39495a','stroke':1.8},'scope':'Original three metal triangles, held shield and ward; equipment modifier never adds rule shields or fake opponent attacks'}),'utf8')
print('SPIKED_SHIELD_SOURCE_OK original three triangles and shared guard pose')
