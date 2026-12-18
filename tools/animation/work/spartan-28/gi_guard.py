from pathlib import Path
import base64,json,sys,shutil,struct
here=Path(__file__).resolve().parent
repo=Path('E:/zhanggenhua/temp/project/xubodang')
sys.path.insert(0,str(repo/'tools/rig'))
from martial_guard import GUARD_KEYS, SHOULDER_SHIFT
out=here.parents[1]/'outputs/gi-guard'
src=repo/'assets/rigs/martial'
rig=json.loads((src/'rig.json').read_text('utf8'))
bind=list(struct.iter_unpack('<6f',base64.b64decode(rig['motions']['Idle']['frames'])[:136*24]))
for n in range(2):shutil.copyfile(src/f'sheet_{n}.png',out/f'sheet_{n}.png')
guard=json.loads((src.parent/'martial_idle.json').read_text('utf8'))
for idx,weights in guard["cloth_weights"].items():
    rig["parts"][int(idx)]["weights"]=weights
data=dict(waist=json.loads((src/"waist.json").read_text()),shoulderShift=SHOULDER_SHIFT,bind=bind,order=guard['orders'][0],parts=rig['parts'],paths=rig['paths'],hair='data:image/svg+xml;base64,'+base64.b64encode((src/'gi_hair.svg').read_bytes()).decode())
# Use the exact same wrap edge and overlap as Godot in the editable view.
fragment=(repo/'games/xubodang/classic/battle/martial_cloth.gdshader').read_text('utf8')
body=fragment.split("vec2 p = UV * 1024.0;")[1].rsplit("}",1)[0]
body="\n".join(line.split("//",1)[0] for line in body.splitlines())
wrap=" ".join(body.replace("TEXTURE_PIXEL_SIZE.x == 1.0/1024.0","hem").replace("texture(TEXTURE,","texture2D(atlas,").replace("COLOR","c").split())
trace=(repo/'tools/rig/guard_trace.json').read_text(encoding='utf-8-sig')
s=(here/'gi_guard.html').read_text('utf8').replace('KEYDATA',json.dumps(GUARD_KEYS)).replace('/*TRACE*/','const trace='+trace+';'+(here/'guard_trace.js').read_text(encoding='utf8')).replace('/*EDITOR*/',(here/'guard_editor.js').read_text('utf8').replace('/*GI_WRAP*/',wrap).replace('RIGDATA',json.dumps(data,separators=(',',':'))))
(out/'index.html').write_text(s,encoding='utf8')
