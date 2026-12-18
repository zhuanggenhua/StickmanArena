from pathlib import Path
here=Path(__file__).parent
s=(here/'source.html').read_text(encoding='utf8')
base=s[s.index('<script>')+8:s.index('(async()=>')]
base=base.split('const source=')[0]+'const source='+(here/'rig28.json').read_text('utf8')+';'+base.split('const source=')[1].split('\n',1)[1]
from spartan_art import layers
html=(here/'ui.html').read_text(encoding='utf8')
Path('outputs/spartan-28-layers.html').write_text(html+'<script>'+base+layers()+(here/'costume.js').read_text(encoding='utf8')+'</script>',encoding='utf8')

import json, shutil
inputs=json.loads((here/'ninja-inputs.json').read_text('utf8'))
for item,out in zip(inputs,['ninja-ref-head.png','ninja-ref-vest.png']):
    shutil.copyfile(item['referenced_image_paths'][0],Path('outputs')/out)
