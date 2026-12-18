"""pack_light.py <external capture directory with poses and 9019> <project> <FX log> <clean log>"""
import json,sys,base64,shutil
from pathlib import Path
import numpy as np
from pack_stage import pack,pages

def build(d,g,logs):
    sys.path.insert(0,str(g/'tools/rig'))
    from martial_light import TRACE,GROUPS
    root=Path('outputs/martial-light')
    (root/'stage').mkdir(exist_ok=True,parents=True)
    clip=json.loads((g/'assets/rigs/martial_light.json').read_text())
    m=np.frombuffer(base64.b64decode(clip['frames']),'<f4').reshape(29,136,6)
    def joint(idx,xy=(0,0)):
        return np.einsum('i,fij->fj',[*xy,1],m[:,idx].reshape(-1,3,2))
    points=np.stack([joint(30,(.44,-.55)),(joint(7)+joint(16))*.5,joint(5),
        joint(7),joint(10),joint(10,(2.24,0)),joint(16),joint(19),joint(19,(2.24,0)),
        joint(25),joint(134),joint(134,(.62,-.25)),joint(29),joint(135),joint(135,(.62,-.25))],axis=1)
    assert np.allclose(points[8:17],points[8])
    assert abs(points[8,8,0]-clip['contact_reach'])<.01
    data=dict(trace=TRACE,groups=GROUPS,samples=clip['samples'],rig=(points*1.5+[432,440]).round(2).tolist())
    (root/'light.json').write_text(json.dumps(data))
    for name in [f'pose{i}.png' for i in range(69,75)]+[f'9019-{i}.png' for i in range(3)]:
        shutil.copyfile(d/name,root/name)
    for suffix,log in zip(['','-clean'],logs,strict=True):
        report=(d/log).read_text()
        assert 'ERROR:' not in report
        for i in range(29):
            assert f'SHOT {i} MartialLight {i} ' in report
            pack((d/f'martial-29-{i+1:02}{suffix}.png',root/'stage'/f'29-{i:02}{suffix}.webp'))
            if not suffix:
                name=f'body-{i:02}.png'
                shutil.copyfile(d/('martial-'+name),root/name)
    shutil.copyfile(d/'martial-29-09.png',root/'contact.png')
    pages()

if __name__=='__main__':
    build(Path(sys.argv[1]),Path(sys.argv[2]),sys.argv[3:])
