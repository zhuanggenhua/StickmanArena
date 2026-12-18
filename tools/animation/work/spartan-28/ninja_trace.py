from PIL import Image, ImageDraw,ImageSequence
from pathlib import Path
import os,json
d=Path("outputs/ninja-guard");d.mkdir(exist_ok=True)
a=Image.open(Path(os.environ['TEMP'])/'ninref.webp')
sheet=Image.new('RGB',(1000,400),'#eee8db')
trace=[]
for i,f in enumerate(ImageSequence.Iterator(a)):
 # screen coordinates on original canvas
 dy=[0,-2,0,2,4][i]
 dx=[0,0,0,2,2][i]
 hip=(60+dx,84+dy)
 shoulder=(61+dx,61+dy)
 neck=(65+dx,60+dy)
 lines=[[hip,neck,(70+dx,55+dy)],[(34+dx,72+dy),(43+dx,73+dy),(52+dx,76+dy)], [shoulder,(38+dx,65+dy),(43+dx,73+dy)],[(65+dx,65+dy),(69+dx,78+dy),(81+dx,83+dy)],[(36,118),(43,113), (50,98+dy),hip,(80,94+dy),(82,111),(92,116)]]
 c=Image.new('RGBA',(480,480));p=ImageDraw.Draw(c)
 p.ellipse(((57+dx)*4,(41+dy)*4,(80+dx)*4,(64+dy)*4),outline='#20212c',width=3)
 for l,color in zip(lines,['#20212c','#7c7571','#ba3922','#1773aa','#212331']):
  for j,(x,y) in enumerate(l):
   if j:p.line((l[j-1][0]*4,l[j-1][1]*4,x*4,y*4),fill=color,width=4)
   p.ellipse((x*4-5,y*4-5,x*4+5,y*4+5),fill='white',outline=color,width=2)
 p.polygon([(x*4,y*4) for x,y in [(17+dx,69+dy),(35+dx,69+dy),(34+dx,78+dy)]],outline='#544533',width=3)
 c.save(d/f'trace{i}.png');f.save(d/f'ref{i}.png')
 for j,z in enumerate((f.resize((480,480),0),c)):
  z=z.crop((60,80,460,480)).resize((200,200));sheet.paste(z,(i*200,j*200),z)
 trace.append([f.info['duration'],lines])
(d/'trace.json').write_text(json.dumps(trace))
sheet.save(Path(os.environ['TEMP'])/'nintrace.png')
