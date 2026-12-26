"""Current webpage 001 held poses, source parabola and original two dust layers."""
import hashlib,json,shutil
from web_pose_adapter import Adapter,ROOT,POINTS
OUT=ROOT/'assets/presentation/fx/common-jump-web';OUT.mkdir(parents=True,exist_ok=True)
def height(t):
 p=max(0,min(1,(t-.78)/1.06));return 112*4*p*(1-p)
def cel(t):return ('jump' if height(t)/112>.08 else 'dodge') if .64<t<2 else 'idle'
cels=[cel(i/60) for i in range(241)]
for outfit in ['spartan','ninja']:
 Adapter(outfit).save(ROOT/f'assets/rigs/{outfit}_common_jump.json',cels,'remaining/common.js 001; original idle/dodge/jump holds, original 112px parabola and two dust events')
source=ROOT/'tools/animation/vfx-web/outputs/remaining/warrior-refs/fx-dust.webp';shutil.copyfile(source,OUT/source.name)
paths=[source,ROOT/'tools/animation/vfx-web/outputs/remaining/common.js',ROOT/'tools/animation/vfx-web/outputs/remaining/art/poses.json']+[ROOT/f'tools/animation/vfx-web/outputs/remaining/art/{n}.webp' for n in ['idle','dodge','jump']]
(OUT/'source.json').write_text(json.dumps({'id':'001','duration':4,'rate':60,'sourceCels':cels,'heights':[height(i/60) for i in range(241)],'posePoints':{n:POINTS[n] for n in ['idle','dodge','jump']},'dust':[{'start':.78,'duration':.3,'width':90},{'start':1.84,'duration':.45,'width':132}],'sources':{p.relative_to(ROOT).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in paths},'scope':'Additional current common.js ground-jump candidate. Existing approved class-specific jump and shared gameplay arc remain selected by default; real incoming projectile events are not fabricated.'},separators=(',',':')),'utf8')
print('COMMON_JUMP_SOURCE_OK original three holds, 241 source heights and independent two dust events')
