"""141 hair and effect metadata only. Edit martial:saiyan in AnimationPlayer."""
import hashlib,json
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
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
 hair=image.crop(box)
 target=OUT/f'hair-{pose}.png'
 if not target.exists() or Image.open(target).convert('RGBA').tobytes()!=hair.tobytes():
  hair.save(target)
 images[pose]={'box':list(box),'source':source.relative_to(ROOT).as_posix(),'sha256':hashlib.sha256(source.read_bytes()).hexdigest()}

# Two existing hair attachments are production assets only.
sources = [WEB/'gold-idle.webp', WEB/'gold-charge.webp']

# The body and bind positions are owned by the shared rig. No trace-based
# solver may overwrite the artist's native AnimationLibrary or pose cache.
images['idle']['head'] = [394,325]
images['charge']['head'] = [381,338]
metadata = {
    'id':'141','duration':4,'images':images,
    'headAttach': {'bone':30, 'center':[.435,-.54], 'left':[-.575,-.54],
                   'right':[1.445,-.54], 'sourceFaceWidth':72},
    'goldTime':1.19,
    'actionReference':{'game':'Sparking! ZERO','video':'BV1K12pYeEJs','range':[17,25],
                       'use':'body only: arm cross, drive, compression, release and stance'},
    'effectReference':{'video':'BV1K12pYeEJs','frame':711,'fps':30,'motionFrames':[695,744],
                       'sha256':'21ebfe7cb4258f1868a5075ce646f5fbb431c3e2fcda9009315fa93aededaddf',
                       'use':'User-approved golden flame for burst and hold. Adjacent frames inform motion only.'},
    'rejectedComparisons':[
        {'game':'Kakarot','video':'BV1sM4y1c79K','range':[13.667,15.7],'use':'comparison only: horizontal sweep obscures both fists'},
        {'game':'Xenoverse 2','video':'BV1PZ4y1w7hC','range':[0,5.2],'use':'comparison only: ground wave and debris compete with foot markers'}],
    'sources':{p.relative_to(ROOT).as_posix():hashlib.sha256(p.read_bytes()).hexdigest() for p in sources},
    'scope':'Gameplay clips for visual analysis. AnimationPlayer martial:saiyan drives the body. The arena clock drives the shader and hair.'
}
(OUT/'source.json').write_text(json.dumps(metadata,indent=2)+'\n','utf8')
print('SAIYAN_SOURCE_OK three gameplay references, native rig untouched')
