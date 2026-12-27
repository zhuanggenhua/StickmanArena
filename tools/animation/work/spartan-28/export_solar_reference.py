"""Export original observations and the actual adapted clip as distinct layers."""
import base64
import hashlib
import json
from pathlib import Path
import sys

ROOT=Path(__file__).resolve().parents[4]
sys.path.insert(0,str(ROOT/'tools/rig'))
from martial_reference import skeletons

study_path=ROOT/'tools/rig/solar_study.json'
clip_path=ROOT/'assets/rigs/martial_solar_web.json'
study=json.loads(study_path.read_text('utf8'))
clip=json.loads(clip_path.read_text('utf8'))
assert not clip['review']['draft'] and clip['source_kind']=='original_reference'

target=skeletons(clip)
data={'study':study,'target':target,'duration':4,'rate':60,'native_lead':.2,'last_adopted_source_frame':23,
      'clip_sha256':hashlib.sha256(clip_path.read_bytes()).hexdigest(),
      'study_sha256':hashlib.sha256(study_path.read_bytes()).hexdigest()}
dest=ROOT/'tools/animation/outputs/solar-motion-reference.json'
# Inline only the frames used in the synchronized view. Preserve the original
# WebP bytes and their individual study hashes. The complete clip is opt-in.
def original_frame(i):
    name=f'tools/animation/vfx-web/outputs/remaining/solar-reference/bt3-{i:03}.webp'
    raw=(ROOT/name).read_bytes()
    assert hashlib.sha256(raw).hexdigest()==study['source_files'][name],name
    return base64.b64encode(raw).decode('ascii')

end=data['last_adopted_source_frame']+1
data['original_webp']=[original_frame(i) for i in range(end)]
tail=[original_frame(i) for i in range(end,43)]
dest.with_name('solar-motion-tail.json').write_text(json.dumps(tail,separators=(',',':')),'utf8')
dest.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),'utf8')
print('SOLAR_REFERENCE_EXPORT_OK',len(target),'actual clip samples, 43 original images, 5 independent observed keys')

# Preserve the unmodified image bytes and SFF axes together so the preview
# cannot accidentally show a similarly named trial redraw as an original.
from martial_light import TRACE

def original(file,offset,observation):
    return dict(png=base64.b64encode(file.read_bytes()).decode(),offset=offset,observation=observation)

sprites={}
for directory in ('martial-approach-original','power-charge-original'):
    folder=Path(__file__).parent/directory
    info=json.loads((folder/'source.json').read_text('utf8'))
    assert info['key_pose_gate']['status']=='passed'
    for item in info['original_sprites']:
        file=folder/item['file']
        assert hashlib.sha256(file.read_bytes()).hexdigest()==item['sha256']
        observation=next(o for o in info['observations'] if o['sprite']==item['sprite'])
        offset=[a-b for a,b in zip(info['observation_canvas']['axis'],item['axis'])]
        sprites[file.stem]=original(file,offset,observation)
from gi_dash import trace as DASH_TRACE
for i,pts in enumerate(DASH_TRACE):
    obs=dict(head=pts[0],neck=pts[1],hip=pts[2],arms=dict(right=pts[3:6],left=pts[6:9]),
             legs=dict(right=pts[9:12],left=pts[12:15]))
    sprites[f'100-{i}']=original(dest.parent/f'goku-run-context/ground-dash-v2/reference/pose-0{i}.png',[0,0],obs)
for i,pts in enumerate(TRACE):
    obs=dict(head=pts[0],neck=pts[1],hip=pts[2],arms=dict(right=pts[3:6],left=pts[6:9]),
             legs=dict(right=pts[9:12],left=pts[12:15]))
    sprites[f'200-{69+i}']=original(dest.parent/f'martial-light/pose{69+i}.png',[0,0],obs)
banks={}
for name in ('charge','charge_web','run','retreat','light','light_miss'):
    file=ROOT/f'assets/rigs/martial_{name}.json'
    bank=json.loads(file.read_text('utf8'))
    if name=='run':
        keys=['100-0']*2+['100-1']*(len(bank['orders'])-2)
    elif 'samples' in bank:
        keys=[f'200-{69+i}' for i in bank['samples']]
    else:
        keys=bank['source_cels']
    assert all(key.startswith('project-') or key in sprites for key in keys)
    banks[name]=dict(keys=keys,target=skeletons(bank),sha256=hashlib.sha256(file.read_bytes()).hexdigest())
dest.with_name('martial-motion-reference.json').write_text(json.dumps(dict(sprites=sprites,banks=banks),separators=(',',':')),'utf8')
print('MARTIAL_REFERENCE_EXPORT_OK',len(sprites),'original images',len(banks),'clips')
