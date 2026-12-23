"""Publish the editable collision study into the unified preview."""
import hashlib
import shutil
from pathlib import Path

root = Path(__file__).resolve().parent
out = root.parents[1] / 'outputs'
target = out / 'planet-collision'
target.mkdir(exist_ok=True)
for folder in ('assets', 'reference'):
    shutil.copytree(root / folder, target / folder, dirs_exist_ok=True)
for name in ('effect.js', 'meteor.js', 'player.js'):
    shutil.copy2(root / name, target / name)
page = (root / 'preview.html').read_text(encoding='utf8')
dependencies = (
    'dragon-vfx/data.js', 'dragon-vfx/kame-source-meshes.js',
    'dragon-vfx/kame-volume.js', 'dragon-vfx/arena-stage.js',
    'planet-collision/effect.js', 'planet-collision/meteor.js', 'planet-collision/player.js',
)
for name in dependencies:
    dependency = out / name
    if not dependency.is_file():
        raise FileNotFoundError(f'Missing shared asset {name}; run work/dragon-vfx-rebuild/build.py')
    stamp = hashlib.sha256(dependency.read_bytes()).hexdigest()[:12]
    page = page.replace(f'src="{name}"', f'src="{name}?rev={stamp}"')
(out / 'planet-collision.html').write_text(page, encoding='utf8')
