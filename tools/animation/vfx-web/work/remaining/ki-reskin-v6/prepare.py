"""Register complete generated cels. No drawing, posing, warping or body-part edits.

Each source is uniformly scaled by canvas width, then translated using the
front foot's sole/toe. An extended hand must never affect registration.
"""
from pathlib import Path
import argparse,json,hashlib
import numpy as np
from PIL import Image

HERE=Path(__file__).resolve().parent
MASTER=HERE.parent.parent/'goku-v4/delivery/assets/goku_ssj_v4/body/normal-idle.png'
SELECTED={
 'ready':('ready-v2.png',[1131]),'coil':('coil-v2.png',[1134]),
 'drive':('drive.png',[1135]),'cross':('cross.png',[1135,1136]),'passing':('passing.png',[1135,1136]),
 'fire':('fire-v2.png',[1136]),'retract':('retract.png',[1172]),
 'fold':('fold.png',[1172,1190]),
}

def sha(path):return hashlib.sha256(path.read_bytes()).hexdigest()

def prepare(partial=False):
 (HERE/'cels').mkdir(exist_ok=True)
 records=[]
 for name,(raw,frames)in SELECTED.items():
  source=HERE/'raw'/raw
  if not source.exists():
   if partial:continue
   raise FileNotFoundError(source)
  im=Image.open(source).convert('RGBA');alpha=np.asarray(im.getchannel('A'))
  if alpha.min()!=0 or alpha.max()!=255:raise ValueError(f'Check transparency: {source}')
  mask=alpha>128;ys,_=np.nonzero(mask);ground=int(ys.max())
  band=mask[max(0,ground-round(im.width*.055)):ground+1]
  front_toe=int(np.nonzero(band)[1].max())
  scale=720/im.width;offset=[round(556-front_toe*scale),round(718-ground*scale)]
  cel=Image.new('RGBA',(720,720))
  cel.alpha_composite(im.resize((720,round(im.height*scale)),Image.Resampling.LANCZOS),tuple(offset))
  target=HERE/'cels'/f'{name}.png';cel.save(target)
  records.append(dict(name=name,raw='raw/'+raw,rawSize=list(im.size),rawSha256=sha(source),cel='cels/'+name+'.png',celSha256=sha(target),sourceFrames=frames,scale=scale,translation=offset,sole=[front_toe,ground],authoredTransition=name in ['cross','passing','fold']))
 result=dict(master=str(MASTER.relative_to(HERE.parent.parent.parent)),masterSha256=sha(MASTER),method='image_gen image edits with fixed master and actual source frames; whole-frame uniform scale and translation only',canvas=[720,720],anchor=[360,718],frontToe=[556,718],cels=records)
 (HERE/'prepared.json').write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf8')
 print('Prepared',len(records),'complete cels')

if __name__=='__main__':
 ap=argparse.ArgumentParser();ap.add_argument('--partial',action='store_true');args=ap.parse_args();prepare(args.partial)
