"""113: DBFZ first Ki Blast, full cels using the approved Goku identity."""
from pathlib import Path
import json
import argparse
import tempfile
import math
from PIL import Image
from sokidan_actor import HERE,IDLE,draw,blend

OUT=HERE/'art/ki-blast'
POSES={
 'idle':IDLE,
 'ready':[(345,393),(350,480),(386,325),(444,438),(462,403),(280,440),(269,386),(247,598),(210,665),(470,584),(500,665)],
 'coil':[(341,410),(346,495),(382,343),(441,450),(461,415),(274,459),(267,404),(240,612),(210,665),(477,587),(500,665)],
 'drive':[(374,397),(362,488),(415,325),(425,435),(450,407),(299,431),(283,388),(252,614),(210,665),(496,587),(500,665)],
 'passing':[(408,396),(377,488),(449,324),(341,444),(315,474),(443,372),(482,368),(260,608),(210,665),(508,587),(500,665)],
 'fire':[(429,398),(384,493),(470,326),(320,455),(305,491),(521,392),(589,380),(263,609),(210,665),(512,590),(500,665)],
 'follow':[(437,405),(390,502),(477,333),(331,464),(314,495),(529,400),(600,388),(268,613),(210,665),(517,600),(500,665)],
 'retract':[(410,396),(375,487),(451,324),(325,441),(319,477),(490,420),(544,384),(256,601),(210,665),(495,584),(500,665)],
 'fold':[(378,390),(362,474),(418,320),(309,431),(314,470),(465,437),(501,403),(251,591),(210,665),(477,578),(500,665)],
 'guard':[(359,385),(355,466),(398,316),(280,436),(310,481),(419,445),(480,420),(250,587),(210,665),(465,578),(500,665)]
}
BASE=dict(farShoulder=[317,386],nearShoulder=[405,408],chestWidth=1.,hipWidth=1.,hipLean=.6,back=0.,open=0.,rearPitch=0.,frontPitch=0.)
VIEWS={
 'idle':BASE,
 'ready':dict(BASE,farShoulder=[405,397],nearShoulder=[326,415],chestWidth=.92,hipWidth=.96,open=.8),
 'coil':dict(BASE,farShoulder=[402,408],nearShoulder=[321,424],chestWidth=.97,hipWidth=.98,open=1.),
 'drive':dict(BASE,farShoulder=[374,402],nearShoulder=[365,408],chestWidth=.56,hipWidth=.85,back=.20,open=1.,rearPitch=-.12),
 'passing':dict(BASE,farShoulder=[374,418],nearShoulder=[420,401],chestWidth=.70,hipWidth=.9,back=.65,open=1.,rearPitch=-.30),
 'fire':dict(BASE,farShoulder=[365,419],nearShoulder=[460,402],chestWidth=.92,hipWidth=.95,back=.95,open=1.,rearPitch=-.40),
 'follow':dict(BASE,farShoulder=[377,426],nearShoulder=[470,409],chestWidth=.92,hipWidth=.95,back=.93,open=1.,rearPitch=-.40),
 'retract':dict(BASE,farShoulder=[364,415],nearShoulder=[440,403],chestWidth=.8,hipWidth=.92,back=.65,open=1.,rearPitch=-.25),
 'fold':dict(BASE,farShoulder=[350,404],nearShoulder=[416,411],chestWidth=.87,hipWidth=.96,back=.2,open=.25,rearPitch=-.08),
 'guard':dict(BASE,farShoulder=[327,399],nearShoulder=[411,424])
}
# Fixed-side adaptation: keep the source 1135 weight-transfer phase before
# the 1136 release. Its fast turn is expanded so the hand path is readable.
KEYS=[(0,'idle'),(4/30,'ready'),(7/30,'coil'),(9/30,'drive'),(11/30,'passing'),(13/30,'fire'),(15/30,'follow'),(17/30,'follow'),(21/30,'retract'),(25/30,'fold'),(28/30,'guard'),(31/30,'idle')]

def blend_view(a,b,u):
 u=max(0,min(1,u));u=u*u*(3-2*u)
 return {k:([x+(y-x)*u for x,y in zip(a[k],b[k])] if isinstance(a[k],list) else a[k]+(b[k]-a[k])*u)for k in BASE}

def planted_feet(p,view):
 p=list(p)
 for side,index in [(0,8),(1,10)]:
  toe=(170,718) if side==0 else (556,718);a=view['rearPitch' if side==0 else 'frontPitch']
  dx,dy=IDLE[index][0]-toe[0],IDLE[index][1]-toe[1]
  p[index]=(toe[0]+dx*math.cos(a)-dy*math.sin(a),toe[1]+dx*math.sin(a)+dy*math.cos(a))
 return p

def pose_at(t):
 for j in range(1,len(KEYS)):
  if t<=KEYS[j][0]+1e-8:
   a,an=KEYS[j-1];b,bn=KEYS[j];u=(t-a)/(b-a);v=blend_view(VIEWS[an],VIEWS[bn],u)
   return planted_feet(blend(POSES[an],POSES[bn],u),v),bn,v
 return IDLE,'idle',BASE

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--studies',action='store_true');args=ap.parse_args()
 if args.studies:
  dest=Path(tempfile.gettempdir())/'ki-blast-review/studies';dest.mkdir(parents=True,exist_ok=True)
  for name,n in [('coil',1134),('drive',1135),('fire',1136),('retract',1170),('guard',1174)]:
   source=Image.open(HERE/f'ki-blast-reference/dbfz/frames/source-{n}.webp').convert('RGBA')
   pair=Image.new('RGBA',(2000,720),'#687b85');pair.alpha_composite(source,(0,0));pair.alpha_composite(draw(planted_feet(POSES[name],VIEWS[name]),'blast-'+name,True,VIEWS[name]),(1280,0));pair.convert('RGB').save(dest/f'action-v5-{name}.jpg')
  print(dest);return
 OUT.mkdir(exist_ok=True)
 frames=[]
 for i in range(32):
  t=i/30;p,name,v=pose_at(t)
  draw(p,'blast-'+name,view=v).save(OUT/f'cast-{i:02}.webp',lossless=True,exact=True)
  frames.append(dict(time=t,wrist=p[6],view=v,pose=name))
 for i in range(13):
  u=i/12
  hurt=[(338,396),(354,475),(373,329),(299,416),(281,385),(411,438),(450,413),(258,592),(213,665),(473,582),(509,661)]
  p=blend(IDLE,hurt,u) if u<.5 else blend(hurt,IDLE,(u-.5)*2)
  if u<.5:p=blend(IDLE,hurt,u*2)
  draw(p,'blast-hurt').save(OUT/f'hurt-{i:02}.webp',lossless=True,exact=True)
 (OUT/'motion.json').write_text(json.dumps(dict(canvas=[720,720],anchor=[360,718],source='BV1SC4114711 · source 1130–1138 and 1167–1175; turn expanded for fixed-side single-shot motion',release=13/30,recovery=31/30,muzzle=[(589-360+25)*.21,(380-718)*.21],frames=frames,poses=POSES),indent=2),encoding='utf-8')

if __name__=='__main__':main()
