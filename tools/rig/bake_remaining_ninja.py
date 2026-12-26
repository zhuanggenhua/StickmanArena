"""Keep the current remaining smoke atlas and original rigid log pixels."""
import hashlib,json,re,shutil
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[2]
WEB=ROOT/'tools/animation/vfx-web/outputs/remaining'
OUT=ROOT/'assets/presentation/fx/remaining-ninja';OUT.mkdir(parents=True,exist_ok=True)
old=ROOT/'tools/animation/outputs/ninja-substitution.html'
text=old.read_text('utf8');snippet=text[text.index('// Replacement smoke.'):text.index('  const clamp =')]
smoke=(WEB/'substitution.js').read_text('utf8')
assert re.sub(r'\s','',snippet)==re.sub(r'\s','',smoke),'Existing smoke atlas no longer comes from the same source renderer'
for name in ['fx-smoke.webp','fx-hit.webp']:
 shutil.copyfile(WEB/'warrior-refs'/name,OUT/name)
Image.open(WEB/'art/sub-log.webp').save(OUT/'wood.png')
sources=[WEB/'anime.js',WEB/'substitution.js',WEB/'warrior-refs/fx-smoke.webp',WEB/'warrior-refs/fx-hit.webp',WEB/'art/sub-log.webp',old,ROOT/'assets/presentation/fx/substitution/back.png',ROOT/'assets/presentation/fx/substitution/front.png']
(OUT/'source.json').write_text(json.dumps({'sources':{p.relative_to(ROOT).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in sources},'smoke':'Existing 44x60Hz density-shaded two-depth atlas; current substitution.js is identical after whitespace normalization. 133 uses its independent current 39-cell smoke.','110':{'release':.52,'vanishBeforeContact':.04,'reappearAfterVanish':.267,'settleAfterReappear':.4,'logWidth':110,'logFade':False},'133':{'charge':[.24,.75],'birthSmoke':[.58,1.26],'spread':[.6,1.06],'offsets':[-71,76],'attack':[1.38,1.91],'lossSmokeBeforeContact':.01,'lossSmokeDuration':.63},'scope':'Original webpage sources adapted to actual rule contacts. No demonstration projectile or clone death is invented without its corresponding real event.'},separators=(',',':')),'utf8')
print('REMAINING_NINJA_SOURCE_OK identical smoke renderer, original independent clone smoke, original persistent log pixels')
