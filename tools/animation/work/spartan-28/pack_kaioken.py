"""Package genuine Godot viewport frames beside the original executable webpage."""
import base64
import hashlib
import json
import shutil
import subprocess
import tempfile
from pathlib import Path
import numpy as np
from PIL import Image


def pack_media(output):
    """Keep exact stills available; stream the same 288 viewport samples."""
    output = Path(output)
    staging = Path(tempfile.mkdtemp(prefix='kaioken-preview-media-'))
    clips = {}
    for suffix in ('', '-clean'):
        frames = [output/'stage'/f'288-{frame:03}{suffix}.webp' for frame in range(288)]
        if not all(frame.is_file() for frame in frames):
            raise RuntimeError('Incomplete Kaioken viewport sequence')
        encoded = staging/f'kaioken{suffix}.mp4'
        subprocess.run(['ffmpeg', '-v', 'error', '-n', '-framerate', '60',
                        '-i', str(output/'stage'/f'288-%03d{suffix}.webp'),
                        '-frames:v', '288', '-an', '-c:v', 'libx264',
                        '-pix_fmt', 'yuv420p', '-crf', '17', '-g', '1',
                        '-movflags', '+faststart', str(encoded)], check=True)
        digest = hashlib.sha256(encoded.read_bytes()).hexdigest()
        name = f'kaioken{suffix}-{digest[:16]}.mp4'
        destination = output/name
        if destination.exists():
            if hashlib.sha256(destination.read_bytes()).hexdigest() != digest:
                raise RuntimeError('Kaioken media digest conflict')
        else:
            shutil.copyfile(encoded, destination)
        clips[suffix] = {'video': name, 'sha256': digest}
    (output/'clips.json').write_text(json.dumps({'count':288, 'fps':60, 'clips':clips}, indent=2), 'utf8')


def build(directory, project, logs):
    source = Path(__file__).resolve().parent
    output = project/'tools/animation/outputs/kaioken-godot'
    (output/'stage').mkdir(parents=True,exist_ok=True)
    for suffix,log in zip(('', '-clean'),logs,strict=True):
        text=(directory/log).read_text('utf8')
        if 'ERROR' in text:
            raise RuntimeError(text)
        for frame in range(288):
            if f'SHOT {frame} ' not in text:
                raise RuntimeError(f'Missing sample {frame}')
            image=Image.open(directory/f'kaioken-288-{frame:02}{suffix}.png')
            if image.size!=(1280,720):
                raise RuntimeError(f'Wrong viewport {image.size}')
            image.save(output/'stage'/f'288-{frame:03}{suffix}.webp',quality=94)
    clip=json.loads((project/'assets/rigs/martial_kaioken.json').read_text('utf8'))
    bones=np.frombuffer(base64.b64decode(clip['frames']),'<f4').reshape(288,136,6)
    points=bones[:,[30,36,5,7,10,16,19,25,134,29,135],4:6].copy()
    points[:,0]=bones[:,30,4:6]+bones[:,30,0:2]*.44-bones[:,30,2:4]*.55
    hands=[]
    for bone in (10,19):
        hands.append(bones[:,bone,4:6]+bones[:,bone,0:2]*2.24)
    points=np.concatenate([points,np.stack(hands,axis=1)],axis=1)
    (output/'poses.json').write_text(json.dumps(points.round(3).tolist()),'utf8')
    pack_media(output)
    for name,target in [('kaioken-godot.html','index.html'),('kaioken-compare.html','compare.html')]:
        (output/target).write_text((source/name).read_text('utf8'),'utf8')
