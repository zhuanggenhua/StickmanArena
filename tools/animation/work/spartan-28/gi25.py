from pathlib import Path
import sys,json,cv2,numpy as np,shutil
p=Path(__file__).resolve().parents[2]/'outputs/charge-godot/muse25'
g=Path('E:/zhanggenhua/temp/project/xubodang')
sys.path.insert(0,str(g/'tools/rig'))
import export_charge as e
d=json.loads((p/'manifest.json').read_text())
d.update(prompt='请直接调用 AI 视频模型，仅按本条五张换皮动作图原顺序生成一次连贯的原地蓄力，最后两姿循环。保持角色、姿态和服装动态一致。固定全身镜头，四周留边，纯绿 #00FF00 底，无特效、文字和地面投影。返回模型原始 MP4，命名 gi25.mp4。',source='Local Goku.sff group 200, project labels 500/501 (AIR exposure unverified)',model='Muse / underlying model unknown',fps=24,framesTotal=144)
v=cv2.VideoCapture(str(p/'gi25.mp4'))
sel=[0,34,44,52,72,74,75,76,77,78,80,103]
d['selected']=sel
d['hold_ticks']=np.diff(sel+[144]).tolist()
(p/'manifest.json').write_text(json.dumps(d,indent=2,ensure_ascii=False),'utf8')
for i in range(144):
 ok,bgr=v.read();assert ok
 if i not in sel:continue
 b,green,r=cv2.split(bgr.astype(np.float32))
 a=np.clip((180-green+np.maximum(r,b))/145,0,1)
 rgb=bgr.copy()
 rgb[:,:,1]=np.minimum(green,np.maximum(r,b)+9).astype('uint8')
 rgb[a==0]=0
 cv2.imwrite(str(p/f'f{i}.png'),np.dstack([rgb,np.uint8(a*255)]))
v.release()
rig=e.load('martial')
shutil.copyfile(e.OUT/'martial_idle.json',Path(sys.argv[1])/'martial_idle.json')
e.OUT=Path(sys.argv[1])
lift=[0,-93,0,-17,-53,-14,-10,17,-53,13,-10,-29,-202,14,-242,30,-201,-8,-243]
brace=[0,-62,4,-43,-54,-61,-10,43,-57,59,-10,-49,-111,-60,-80,60,-105,77,-130]
breath=[0,-65,3,-43,-54,-61,-10,43,-57,59,-10,-49,-114,-58,-81,61,-109,77,-135]
keys=[(5,[0,-91,0,-6,-54,-26,-10,26,-55,31,-10,-36,-191,-7,-238,39,-185,8,-232]),(8,lift),
(10,[0,-89,0,-20,-51,-14,-10,20,-51,14,-10,-29,-198,14,-238,30,-197,-8,-239]),
(12,[0,-81,0,-27,-51,-29,-10,27,-51,29,-10,-29,-190,14,-230,30,-189,-8,-231]),
(13,[0,-74,0,-33,-50,-42,-10,33,-50,42,-10,-30,-182,11,-221,31,-182,-8,-223]),
(14,[0,-68,0,-38,-51,-51,-10,38,-51,51,-10,-34,-173,0,-212,35,-173,6,-213]),
(15,[0,-65,2,-41,-52,-57,-10,41,-52,57,-10,-48,-132,-76,-157,52,-128,47,-159]),
(16,[0,-61,4,-43,-54,-61,-10,43,-57,59,-10,-50,-118,-69,-94,60,-108,76,-134]),
(18,brace)]+[(i,breath if n%2==0 else brace) for n,i in enumerate([23,28,33,38,43,48,53])]
e.bake('martial',rig,keys,'gi25 phase study / 05_03, keep project recovery & breath')
shutil.copyfile(e.OUT/'martial_charge.json',p/'candidate.json')
