from PIL import Image,ImageDraw
from pathlib import Path
import os,json
d=Path(os.environ['TEMP'])/'ninja-luna3d/orange'
o=Path('outputs/ninja-guard')
s=Image.new('RGB',(900,620),'#eee8dc')
for j,(i,y,x) in enumerate([(0,0,0),(8,-7,3),(14,-10,6),(21,-6,3),(27,-1,1)]):
 f=Image.open(d/f'{3024+i}.png').crop((390,390,570,700))
 s.paste(f,(j*180,0))
 a=Image.new('RGB',f.size,'#ede8dc');p=ImageDraw.Draw(a)
 hip=(80+x,166+y)
 for line,c in [([hip,(90+x,76+y),(103+x,47+y)],'#262633'),([(76+x,83+y),(47+x,119+y)],'#276aaa'),([(105+x,83+y),(102+x,118+y),(133+x,162+y)],'#cb3520'),([(39,266),(47,254),(60,207+y//2),hip,(129,217+y//2),(128,284),(149,302)],'#222733')]:
  p.line(line,c,3)
  for u,v in line:p.ellipse((u-3,v-3,u+3,v+3),'white',c,2)
 for h in range(0,21,6):p.line((47+x+h,119+y-h//2,50+x+h,118+y-h//2),'#2670aa',2)
 p.ellipse((84+x,24+y,122+x,65+y),outline='#242933',width=2)
 s.paste(a,(180*j,310))
 a.save(o/f'sk{j}.png')
s.save(d.parent/'verify.png')
