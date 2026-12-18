"""Run from the existing animation workspace. Writes static geometry to a temporary interchange file."""
import base64
import json
import sys
from pathlib import Path
from playwright.sync_api import sync_playwright

tool = Path(__file__).resolve().parent
root = tool.parents[1]
source = Path('work/spartan-28')
stage = root/'assets'/'court'
stage.mkdir(parents=True, exist_ok=True)
with sync_playwright() as pw:
    browser = pw.chromium.launch(channel='msedge', headless=True, args=['--enable-unsafe-swiftshader'])
    page = browser.new_page()
    for file in ['three-bundle.js','arena-break.js','tournament.js']:
        page.add_script_tag(content=(source/file).read_text('utf8'))
    result = page.evaluate("""async ()=>{
      const court=await makeTournament({stoneCourt:true});
      const display=court.view('court',0,0,[[-1.55,0],[1.55,0]],true);
      const meshes=[];
      for(const m of court.scene.children){
        if(!m.visible||!m.isMesh)continue;
        const T=TournamentThree, g=m.geometry, a=g.attributes;
        const mat=m.material;
        const attrs={};
        for(const k of ['position','normal','uv','color'])if(a[k])attrs[k]=Array.from(a[k].array);
        const entry={attrs,indices:g.index?Array.from(g.index.array):[],matrix:m.matrixWorld.elements,
          map:mat.map?mat.map.image.toDataURL():'',instances:[]};
        if(m.isInstancedMesh){
          for(let i=0;i<m.count;i++){
            const transform=m.matrix.clone(),tint=new T.Color();
            m.getMatrixAt(i,transform);m.getColorAt(i,tint);
            entry.instances.push([transform.elements,tint.toArray()]);
          }
        }
        meshes.push(entry);
      }
      return {meshes,image:display.toDataURL()};
    }""")
    browser.close()
tmp = Path(sys.argv[1])
(tmp/'court-source.png').write_bytes(base64.b64decode(result['image'].split(',')[1]))
for i, mesh in enumerate(result['meshes']):
    if mesh['map']:
        file = stage / f'texture_{i}.png'
        file.write_bytes(base64.b64decode(mesh['map'].split(',')[1]))
        mesh['map'] = 'res://'+file.relative_to(root).as_posix()
    print(i, len(mesh['attrs']['position'])//3, len(mesh['instances']), mesh['map'])
(tmp/'court.json').write_text(json.dumps(result['meshes'], separators=(',',':')), 'utf8')

