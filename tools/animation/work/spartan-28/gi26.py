from pathlib import Path
import sys,json,cv2,numpy as np,shutil
p=Path(__file__).resolve().parents[2]/'outputs/charge-godot/muse26'
g=Path('E:/zhanggenhua/temp/project/xubodang')
sys.path.insert(0,str(g/'tools/rig'))

d=json.loads((p/'manifest.json').read_text())
d.update(prompt='请直接调用 AI 视频模型，仅按本条五张换皮动作图原顺序生成一次连贯的原地蓄力，最后两姿循环。保持角色、姿态和服装动态一致。固定全身镜头，四周留边，纯绿 #00FF00 底，无特效、文字和地面投影。返回模型原始 MP4，命名 gi26.mp4。',source='Local Goku.sff group 200, project labels 500/501 (AIR exposure unverified)',model='Muse / underlying model unknown',fps=24,framesTotal=144)
d["phase_map"]=[[0,0],[6,28],[7,34],[8,40],[10,48],[14,85],[15,86],[16,87],[17,88],[21,104],[34,120],[53,143]]
v=cv2.VideoCapture(str(p/'gi26.mp4'))
sel=[0,28,34,40,48,85,86,87,88,104,120,143]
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


