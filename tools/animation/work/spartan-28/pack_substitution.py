"""Package the formal battle capture beside the uploaded original webpage."""
import json
from pathlib import Path
from PIL import Image


def build(directory, project, logs):
    source = Path(__file__).resolve().parent
    output = project / 'tools/animation/outputs/ninja-substitution'
    (output / 'stage').mkdir(parents=True, exist_ok=True)
    poses = []
    for name in logs:
        text = (directory / name).read_text('utf8')
        if 'ERROR' in text:
            raise RuntimeError(text)
        poses.extend(json.loads(line[5:]) for line in text.splitlines() if line.startswith('POSE '))
    if len(poses) != 68:
        raise RuntimeError(f'Expected 68 poses, got {len(poses)}')
    for suffix in ('', '-clean'):
        for frame in range(68):
            image = Image.open(directory / f'substitution-{frame:02d}{suffix}.png')
            if image.size != (1280, 720):
                raise RuntimeError(f'Unexpected viewport {image.size}')
            image.save(output / 'stage' / f'68-{frame:02d}{suffix}.webp', quality=94)
    (output / 'poses.json').write_text(json.dumps(poses), 'utf8')
    page = (source / 'ninja-substitution.html').read_text('utf8')
    player = (source / 'run-stage.js').read_text('utf8')
    page = page.replace('<script src="../run-stage.js"></script>', '<script>' + player + '</script>')
    (output / 'index.html').write_text(page, 'utf8')
    (output / 'compare.html').write_text((source / 'substitution-compare.html').read_text('utf8'), 'utf8')
