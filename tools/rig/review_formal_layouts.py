"""Build a paired, full-resolution review of the two stone court alternatives."""
if __name__ == '__main__':
    import os
    if os.name == 'nt' and os.path.isfile('D:/codex-home/tools/artifact_entry.py'):
        import runpy
        runpy.run_path('D:/codex-home/tools/artifact_entry.py')['launch'](__file__)

import argparse
import shutil
from pathlib import Path

import numpy as np
from PIL import Image


def build(cloud, grid, out):
    out.mkdir(parents=True, exist_ok=True)
    light = []
    for name, src in [('cloud', cloud), ('grid', grid)]:
        log = (src/'game.log').read_text('utf8')
        if f'{name.upper()}_REVIEW_OK' not in log or 'ERROR' in log:
            raise ValueError(f'采集未通过 {src}')
        dest = out/name
        dest.mkdir()
        shutil.copyfile(src/'menu.png', dest/'menu.png')
        for n in (6, 9, 10, 12, 16, 25, 40):
            phases = ['base', 'party', 'ninja', 'spartan', 'martial']
            if name == 'grid' and n == 40:
                phases = ['base', 'blocked']
            for phase in phases:
                frame = src/f'{phase}{n}.png'
                with Image.open(frame) as im:
                    if im.size != (1280, 720):
                        raise ValueError(frame)
                    rgb = np.asarray(im.convert('RGB'))
                    bands = np.array([rgb[y:y+90, 190:1190].mean() for y in (96, 242, 370)])
                if phase == 'party':
                    base = bands
                if phase in ('ninja', 'spartan', 'martial'):
                    ratio = bands/base
                    if ratio.min() < .97:
                        raise ValueError(f'选敌变暗 {frame} {ratio}')
                    light.append(ratio.min())
                shutil.copyfile(frame, dest/frame.name)
    shutil.copyfile(Path(__file__).with_suffix('.html'), out/'index.html')
    print('LAYOUT_PAGE_OK', out, len(light), min(light))


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    for arg in ('cloud', 'grid', 'out'):
        parser.add_argument(arg, type=Path)
    args = parser.parse_args()
    build(args.cloud, args.grid, args.out)
