"""Capture one action from the imported project on an isolated Windows desktop."""
import argparse, os, shutil, subprocess, sys, tempfile
from pathlib import Path
base = Path(__file__).resolve().parent
project = base.parents[1]
src = base/'work/spartan-28'
sys.path[:0] = [str(src),str(project/'tools/rig')]
import pack_stage

ACTIONS = {'martial-light':('martial',29),'spartan-thrust':('spartan',26),'ninja-punch':('ninja',26),
           'gi-dash':('martial',42),'spartan-run':('spartan',30),'ninja-run':('ninja',26)}

def rebuild(name,exe,d):
    kind,total = ACTIONS[name]
    run = name.endswith(('-dash','-run'))
    out = base/'outputs'/name
    (out/'stage').mkdir(exist_ok=True)
    runner = d/'desktop.py'
    adapter = (project/'.agents/skills/godot-visual-validation/scripts/desktop.py').read_text('utf8')
    flag = "'--max-fps', str(a.max_fps)"
    if adapter.count(flag)!=1:
        raise RuntimeError('Review desktop adapter timing')
    runner.write_text(adapter.replace(flag,"'--fixed-fps', '60'"),'utf8')
    logs=[]
    for n in ([total,18] if run else [total]):
        for layer in (['','clean'] if run or kind=='martial' else ['','clean','wake','impact']):
            log=f'{kind}{n}{layer[:1] or "a"}.log'
            logs.append(log)
            args=([] if run else ['thrust'])+([layer] if layer else [])
            subprocess.run([sys.executable,runner,'--project',project,'--godot',exe,'--size','1280x720',
                '--script',src/'stage_run.gd','--log',d/log,'--',d,kind,str(n),*args],check=True)
    if run:
        for pair in pack_stage.jobs(d,kind):
            pack_stage.pack(pair)
        pack_stage.pages()
    elif kind=='martial':
        import pack_light
        for pat in ('pose*.png','9019-*.png'):
            for f in out.glob(pat):
                shutil.copyfile(f,d/f.name)
        pack_light.build(d,project,logs)
    elif kind=='ninja':
        import pack_punch
        pack_punch.build(d,project,logs)
    else:
        import pack_thrust
        pack_thrust.build(d,project,*logs)
    import json
    visible=['ninja-substitution.html']+[k for k in ACTIONS if (base/'outputs'/k/'stage'/f'{ACTIONS[k][1]}-00.webp').is_file()]
    (base/'outputs/captures.js').write_text('window.localCaptures='+json.dumps(visible)+';', 'utf8')
    print(out/'index.html')

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('godot',type=Path)
    p.add_argument('action',choices=ACTIONS)
    a=p.parse_args()
    exe=a.godot.resolve(strict=True)
    os.chdir(base)
    with tempfile.TemporaryDirectory(prefix='arena-capture-') as tmp:
        rebuild(a.action,exe,Path(tmp))
