"""Manual landmarks on the mirrored 300px follow crop. Hidden joints estimated."""
# head, neck, hip, near and far wrists, near and far knees/ankles/toes
marks=[
(157,48,135,69,93,124,106,111,46,100,127,211,107,270,128,278,80,215,55,162,45,185),
(173,47,149,68,108,126,122,111,58,101,134,211,101,270,122,278,112,205,82,168,69,188),
(184,49,159,72,120,122,136,117,72,107,133,204,84,272,100,293,155,180,113,175,99,200),
(190,52,167,75,132,124,145,118,90,108,124,211,83,259,88,291,167,152,135,206,136,231),
(206,51,178,73,144,119,160,115,99,102,127,207,86,245,81,276,180,144,150,203,161,221),
(214,50,187,71,155,112,171,111,115,99,146,203,100,218,88,238,186,158,188,237,207,243),
(227,44,198,64,166,105,181,107,127,91,175,217,130,185,119,204,188,178,194,255,211,261),
(245,41,210,65,176,105,191,106,135,91,194,211,161,170,153,190,198,178,183,267,202,274),
(248,46,218,69,188,117,206,109,147,91,223,204,183,179,180,201,198,189,168,275,185,281),
(267,49,231,72,201,121,217,112,152,93,241,174,208,181,202,205,183,205,156,264,171,282),
(271,44,238,64,206,113,220,110,162,93,249,150,227,194,242,210,180,190,151,207,152,238),
(278,42,246,63,220,108,235,102,175,90,257,165,263,222,280,231,195,193,167,185,162,205),
(280,37,255,58,230,102,244,100,183,86,257,178,262,245,279,249,206,202,181,161,173,183)]
def points(i):
 h,n,p,a,b,*legs=list(zip(*[iter(marks[i])]*2))
 s=(n[0]+4,n[1]+7)
 def mid(x,y):return tuple((v+w)//2 for v,w in zip(x,y))
 return [h,n,p,s,mid(s,a),a,n,mid(n,b),b,*legs]

if __name__=='__main__':
 from pathlib import Path
 import json,base64,numpy as np,sys
 capture=Path(sys.argv[1])
 out=Path("outputs/ninja-run")
 r=json.loads(Path("E:/zhanggenhua/temp/project/xubodang/assets/rigs/ninja_run.json").read_text())
 poses=[]
 for i,m in enumerate(np.frombuffer(base64.b64decode(r['frames']),'<f4').reshape(26,136,6)):
  def p(k,x=0,y=0):
   a=m[k];return ((a[4:]+x*a[:2]+y*a[2:4])*2.1+[640,646]).round(2).tolist()
  poses.append([p(30,.44,-.55),p(5),p(7),p(10),p(10,2.24),p(16),p(19),p(19,2.24),p(23),p(25),p(134),p(27),p(29),p(135)])
  (out/f'n{i}.png').write_bytes((capture/f'n{i:02}.png').read_bytes())
 (out/'run.json').write_text(json.dumps(dict(trace=[points(i) for i in range(13)],rig=poses)))

 for i in range(13):
  (out/f'r{i}.png').write_bytes((capture/f'r{144+i}.png').read_bytes())
