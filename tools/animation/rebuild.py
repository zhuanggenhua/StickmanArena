"""Capture one action from the imported project on an isolated Windows desktop."""
import argparse, os, shutil, subprocess, sys, tempfile
from pathlib import Path
base = Path(__file__).resolve().parent
project = base.parents[1]
src = base/'work/spartan-28'
sys.path[:0] = [str(src),str(project/'tools/rig')]
import pack_stage

ACTIONS = {'martial-light':('martial',29),'spartan-thrust':('spartan',26),'ninja-punch':('ninja',26),
           'gi-dash':('martial',42),'spartan-run':('spartan',30),'ninja-run':('ninja',26),
           'ninja-substitution':('substitution',68),'kaioken-godot':('kaioken',288),'clone-godot':('clone',162),
           'clone-combat':('clone-combat',0), 'clone-ranged':('clone-ranged',0), 'bo-godot':('bo',0)}

def rebuild(name,exe,d):
    kind,total = ACTIONS[name]
    if kind == 'bo':
        from bake_bo import export as export_bo_motion
        export_bo_motion()
    run = name.endswith(('-dash','-run'))
    out = base/'outputs'/name
    runner = d/'desktop.py'
    adapter = (project/'.agents/skills/godot-visual-validation/scripts/desktop.py').read_text('utf8')
    flag = "'--max-fps', str(a.max_fps)"
    if adapter.count(flag)!=1:
        raise RuntimeError('Review desktop adapter timing')
    fps = '20' if kind in ('clone-combat', 'clone-ranged') else '60'
    runner.write_text(adapter.replace(flag, f"'--fixed-fps', '{fps}'"), 'utf8')
    if kind in ('clone-ranged', 'bo'):
        import pack_clone_ranged
        profile = 'normal' if kind == 'bo' else 'clone'
        for scenario in pack_clone_ranged.scenarios(profile):
            subprocess.run([sys.executable,runner,'--project',project,'--godot',exe,'--size','1280x720',
                '--script',src/'ranged_run.gd','--timeout','1200','--log',d/(scenario['id']+'.log'),
                '--',d,'bo' if kind == 'bo' else 'clone','162','combat',*scenario['args']],check=True)
        pack_clone_ranged.build(d,project,profile)
        return
    if kind == 'clone-combat':
        import pack_clone_combat
        for scenario in pack_clone_combat.scenarios():
            subprocess.run([sys.executable,runner,'--project',project,'--godot',exe,'--size','1280x720',
                '--script',src/scenario['driver'],'--timeout','1200','--log',d/(scenario['capture']+'.log'),
                '--',d,'clone','162','combat',*scenario['args']],check=True)
        pack_clone_combat.build(d,project)
        return
    (out/'stage').mkdir(exist_ok=True,parents=True)
    logs=[]
    for n in ([total,18] if run else [total]):
        for layer in (['','clean'] if run or kind in ('martial','substitution','kaioken','clone') else ['','clean','wake','impact']):
            log=f'{kind}{n}{layer[:1] or "a"}.log'
            logs.append(log)
            args=([] if run else ['thrust'])+([layer] if layer else [])
            subprocess.run([sys.executable,runner,'--project',project,'--godot',exe,'--size','1280x720',
                '--script',src/'stage_run.gd','--timeout','600','--log',d/log,'--',d,kind,str(n),*args],check=True)
    if run:
        for pair in pack_stage.jobs(d,kind):
            pack_stage.pack(pair)
        pack_stage.pages()
    elif kind=='clone':
        import pack_clone
        pack_clone.build(d,project,logs)
    elif kind=='kaioken':
        import pack_kaioken
        pack_kaioken.build(d,project,logs)
    elif kind=='substitution':
        import pack_substitution
        pack_substitution.build(d,project,logs)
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
    visible=['ninja-substitution.html']+[k for k in ACTIONS if (base/'outputs'/k/'stage'/(f'{ACTIONS[k][1]}-000.webp' if k in ('kaioken-godot','clone-godot') else f'{ACTIONS[k][1]}-00.webp')).is_file()]
    if (base/'outputs/bo-godot/ranged.json').is_file(): visible.append('bo-godot')
    if (base/'outputs/sharingan-godot/manifest.json').is_file(): visible.append('sharingan-godot')
    registry = base/'outputs/captures.js'
    # Other packers register their own previews, independently of ACTIONS.
    if registry.is_file():
        registered = json.loads(registry.read_text('utf8').split('=', 1)[1].rstrip(';\n\r '))
        managed = {*ACTIONS, 'bo-godot', 'sharingan-godot', 'ninja-substitution.html'}
        visible.extend(key for key in registered if key not in managed and not key.startswith('native-godot/'))
    for manifest in sorted((base/'outputs/native-godot').glob('[0-9][0-9][0-9].json')):
        visible.append('native-godot/' + manifest.name)
    from preview_server import LOG_DIR, native_files
    for folder in sorted((LOG_DIR/'native-godot').glob('[0-9][0-9][0-9]')):
        if native_files(folder,folder.name):
            visible.append(f'native-godot/{folder.name}/{folder.name}.json')
    registry.write_text('window.localCaptures='+json.dumps(visible)+';\n', 'utf8')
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
