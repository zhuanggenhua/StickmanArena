"""Package genuine Godot viewport frames beside the original executable webpage."""
import base64
import json
from pathlib import Path
import numpy as np
from PIL import Image


def build(directory, project, logs):
    source = Path(__file__).resolve().parent
    output = project/'tools/animation/outputs/clone-godot'
    (output/'stage').mkdir(parents=True,exist_ok=True)
    for suffix,log in zip(('', '-clean'),logs,strict=True):
        text=(directory/log).read_text('utf8')
        if 'ERROR' in text:
            raise RuntimeError(text)
        if 'CLONE_CONTINUATION_OK' not in text:
            raise RuntimeError('Missing clone follow-up and loss coverage')
        for frame in range(162):
            if f'SHOT {frame} ' not in text:
                raise RuntimeError(f'Missing sample {frame}')
            image=Image.open(directory/f'clone-162-{frame:02}{suffix}.png')
            if image.size!=(1280,720):
                raise RuntimeError(f'Wrong viewport {image.size}')
            image.save(output/'stage'/f'162-{frame:03}{suffix}.webp',quality=94)
    clip=json.loads((project/'assets/rigs/ninja_clone.json').read_text('utf8'))
    bones=np.frombuffer(base64.b64decode(clip['frames']),'<f4').reshape(162,136,6)
    points=bones[:,[30,36,5,7,10,16,19,25,134,29,135],4:6].copy()
    points[:,0]=bones[:,30,4:6]+bones[:,30,0:2]*.44-bones[:,30,2:4]*.55
    hands=[]
    for bone in (10,19):
        hands.append(bones[:,bone,4:6]+bones[:,bone,0:2]*2.24)
    points=np.concatenate([points,np.stack(hands,axis=1)],axis=1)
    (output/'poses.json').write_text(json.dumps(points.round(3).tolist()),'utf8')
    for name,target in [('clone-godot.html','index.html'),('clone-compare.html','compare.html')]:
        (output/target).write_text((source/name).read_text('utf8'),'utf8')
