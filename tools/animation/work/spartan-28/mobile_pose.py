# Manual screen-space landmarks in the original viewport, relative to (330,228).
# Head, shoulders midpoint, pelvis, rear elbow/hand, front elbow/hand, knees.
marks=[
(0,110,42,90,54,84,106,59,69,55,94,118,80,143,99,70,128,128,127),
(3,107,39,87,51,81,102,56,68,50,94,115,78,138,97,68,125,126,124),
(5,103,36,85,49,78,100,53,65,48,91,111,76,135,94,66,123,123,122),
(9,102,35,84,48,77,99,52,64,48,89,111,75,135,93,65,122,122,121),
(13,100,43,82,56,76,107,51,71,46,93,109,81,134,98,65,130,121,128),
(18,102,35,84,48,77,99,52,66,48,89,111,75,135,93,65,122,122,121),
(21,104,35,86,48,79,99,54,64,49,89,113,75,137,93,67,122,124,121),
(24,107,38,88,51,81,102,56,67,51,92,115,78,139,96,68,125,126,124),
(27,110,41,90,53,84,105,59,68,55,93,118,79,143,98,70,127,128,126)]
def points(t):
 _,hx,hy,x,y,u,v,a,b,c,d,e,f,g,h,i,j,k,l=next(m for m in reversed(marks) if m[0]<=t)
 return [(hx,hy),(x,y),(u,v),(x-16,y+3),(a,b),(c,d),(x+16,y+4),(e,f),(g,h),(i+4,j),(38,164),(31,174),(k,l),(134,160),(150,169)]
if __name__=='__main__':
 from pathlib import Path
 import json,base64,numpy as np,sys
 capture=Path(sys.argv[1])
 out=Path("outputs/ninja-guard/mobile")
 root=Path(__file__).resolve().parents[3]
 r=json.loads((root/"assets/rigs/ninja_idle.json").read_text())
 poses=[]
 for i,m in enumerate(np.frombuffer(base64.b64decode(r['frames']),'<f4').reshape(30,136,6)):
  def p(k,x=0,y=0):
   a=m[k];return ((a[4:]+x*a[:2]+y*a[2:4])*2.1+[640,646]).round(2).tolist()
  poses.append([p(30,.44,-.55),p(5),p(7),p(10),p(10,2.24),p(16),p(19),p(19,2.24),p(23),p(25),p(134),p(27),p(29),p(135)])
  (out/f'n{i}.png').write_bytes((capture/f'n{i:02}.png').read_bytes())
 (out/'guard.json').write_text(json.dumps(dict(trace=[points(i) for i in range(30)],rig=poses)))
