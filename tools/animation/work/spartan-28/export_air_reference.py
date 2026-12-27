"""Pack the original project cels, their observations and the runtime skeleton separately."""
import base64,hashlib,json,sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[4]
sys.path.insert(0,str(ROOT/'tools/rig'))
from bake_pressure_beam import decode,study,sha,REF
from martial_reference import skeletons
from PIL import Image
raw=decode()
web=ROOT/'tools/animation/vfx-web/outputs'
def image(file):
    w,h=Image.open(file).size
    return {'w':w,'h':h,'src':'data:image/png;base64,'+base64.b64encode(file.read_bytes()).decode()}

def main(id,bank):
    clip_path=ROOT/'assets/rigs'/bank
    clip=json.loads(clip_path.read_text('utf8'))
    assert not clip['draft'] and clip['source_kind']=='project_air'
    target=skeletons(clip)
    for p,palms in zip(target,clip['palms']):
        for role,pos in zip(('right','left'),palms):p['arms'][role][2]=pos
    data={'clip_sha256':sha(clip_path),'target':target,'frames':clip['reference_frames'],
          'duration':4.8 if id=='132' else 4.5,'rate':60,'cels':{},'guide':[]}
    for key in sorted(set(clip['reference_frames'])):
        if key=='tri':
            sprite=image(ROOT/study['sourceWeb']/'art/caster-tri.png')
            sprite.update(x=0,y=0)
        else:sprite=raw['sprites'][key].copy()
        anchor=study['holds'].get(key,key)
        pose=study['keys'].get(anchor)
        if pose is None:
            mark=next(m for m in raw['marks'] if m['id']==key)
            def points(name):
                return [None if f'{name}.{i}' in mark['hidden'] else p for i,p in enumerate(mark[name])]
            pose=dict(head=mark['trunk'][0],neck=mark['trunk'][1],hip=mark['trunk'][2],
                      arms=dict(right=points('right'),left=points('left')),
                      legs=dict(right=points('legR'),left=points('legL')))
            grid=[60,140,1]
        else:grid=[0,0,1] if key=='tri' else [122,198,2]
        sprite.update(pose=pose,anchor=anchor,grid=grid)
        data['cels'][key]=sprite
    if id=='132':
        files=['release-f002','release-f004','release-f007','cell-f017','cell-f018',
               'cell-f028','cell-f060','cell-f100','aftermath-f000']
        times=[.5,.95,1.1,1.15,1.16,1.38,1.85,2.50,2.65]
        for name,t in zip(files,times):
            file=ROOT/study['sourceWeb']/'reference'/(name+'.png')
            data['guide'].append(dict(t=t,name=name,sha256=sha(file),**image(file)))
    dest=ROOT/f'tools/animation/outputs/air-{id}.json'
    dest.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),'utf8')
    print(id,len(data['cels']),dest.stat().st_size)

if __name__=='__main__':
    main('132','martial_kikoho_web.json')
    main('123','martial_kame.json')
