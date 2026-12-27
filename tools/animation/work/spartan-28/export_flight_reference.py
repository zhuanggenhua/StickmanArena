"""Bundle unchanged web reference frames in one fetch, separately from 05_03 bones."""
import base64
import hashlib
import json
from pathlib import Path
import sys

ROOT=Path(__file__).resolve().parents[4]
sys.path.insert(0,str(ROOT/'tools/rig'))
from martial_reference import skeletons

study=json.loads((Path(__file__).parent/'flight-original/source.json').read_text('utf8'))
path=ROOT/'assets/rigs/martial_flight_web.json'
clip=json.loads(path.read_text('utf8'))
assert not clip['review']['draft'] and clip['source_kind']=='original_reference'
data={'clip_sha256':hashlib.sha256(path.read_bytes()).hexdigest(),
      'target':skeletons(clip),'frames':clip['reference_frames'],
      'observations':study['observations'],'start':study['start'],'fps':study['fps'],
      'images':{}}
# Use the two tracked palm centres, including the rig-specific offsets.
for i,pose in enumerate(data['target']):
    pose['arms']['right'][2]=clip['far_hands'][i]
    pose['arms']['left'][2]=clip['hands'][i]
for name,digest in study['files'].items():
    raw=(ROOT/name).read_bytes()
    assert hashlib.sha256(raw).hexdigest()==digest
    data['images'][int(Path(name).stem.split('-')[-1])]=base64.b64encode(raw).decode()
dest=ROOT/'tools/animation/outputs/flight-motion-reference.json'
dest.write_text(json.dumps(data,separators=(',',':')),'utf8')
print(dest,len(data['images']))
