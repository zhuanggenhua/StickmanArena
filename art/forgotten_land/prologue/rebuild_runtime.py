"""Build only the missing map textures from the checked-in Blender sources.
Run with Blender 4.4 in background mode. This does not capture game frames.
"""
from pathlib import Path
import bpy
import runpy
import sys

base = Path(__file__).resolve().parent
tasks = [('PassStall','PassShop'), ('CourtStall','CourtShop'), ('MistStall','MistShop'),
         ('SeaStall','SeaShop'), ('RailStall','RailShop'), ('Overture','Overture'),
         ('../fracture/Arena','../fracture/Arena'), ('HotGates','HotGates'), ('StormGates','StormGates')]
for source, target in tasks:
    dest = base / (target+'.png')
    if dest.is_file():
        continue
    bpy.ops.wm.open_mainfile(filepath=str((base/(source+'.blend')).resolve()),load_ui=False)
    scene = bpy.context.scene
    # Prefer the GPU when available, including on machines other than the authoring PC.
    prefs = bpy.context.preferences.addons['cycles'].preferences
    if any(d.type == 'OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
        prefs.compute_device_type = 'OPTIX'
        for dev in prefs.devices:
            dev.use = dev.type == 'OPTIX'
        scene.cycles.device = 'GPU'
    else:
        scene.cycles.device = 'CPU'
    scene.render.image_settings.file_format = 'PNG'
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(dest.resolve())
    bpy.ops.render.render(write_still=True)
    assert dest.is_file(), dest

missing = [name for name in ['HotGates','StormGates','Courtyard','Terminus','PaperSea','MistPass','Verge']
           if not (base/('Lens'+name+'.webp')).is_file()]
if missing:
    sys.argv = ['perspective.py','--','full','only',*missing]
    runpy.run_path(str(base/'perspective.py'),run_name='__main__')
print('MAP_TEXTURES_READY')
