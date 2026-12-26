"""Render the two coastal stage plates from the fixed, approved Blender cameras.
Usage: blender -b --factory-startup --disable-autoexec -P coast_layers.py
Only alters in-memory copies. The poles stay in the front pass; the wind cloth,
mobile fleet and foam are animated by the preview. No source .blend is written.
"""
from pathlib import Path
import bpy, bmesh
from bpy_extras.object_utils import world_to_camera_view

base=Path(__file__).resolve().parent
far={'Thunderheads','Sea of hammered gold','Islands beyond the narrows'}
animated={'Eastern fleet','Fleeing ships','White horses','Windblown sparks'}
for name in ('HotGates','StormGates'):
    bpy.ops.wm.open_mainfile(filepath=str(base/(name+'.blend')),load_ui=False)
    scene=bpy.context.scene
    prefs=bpy.context.preferences.addons['cycles'].preferences
    gpu=prefs.get_devices_for_type('OPTIX')
    if any(d.type=='OPTIX' for d in gpu):
        prefs.compute_device_type='OPTIX'
        for dev in prefs.devices: dev.use=dev.type=='OPTIX'
        scene.cycles.device='GPU'
    else: scene.cycles.device='CPU'
    scene.cycles.use_auto_tile=True
    scene.cycles.tile_size=1024
    scene.render.image_settings.file_format='WEBP'
    scene.render.image_settings.quality=95
    scene.render.resolution_percentage=100
    meshes=[o for o in scene.objects if o.type=='MESH' and not o.hide_render]
    for obj in meshes:
        if not obj.name.startswith('Crimson standard'): continue
        mesh=obj.data
        bm=bmesh.new()
        bm.from_mesh(mesh)
        cloth=list(bm.faces)[-(23*7-4):]
        assert len({f.material_index for f in cloth})==2 and all(len(f.verts)==4 for f in cloth)
        top=cloth[0].verts[0]
        q=world_to_camera_view(scene,scene.camera,obj.matrix_world@top.co)
        print('FLAG',obj.name,round(q.x*6720),round((1-q.y)*1080),sorted({mesh.materials[f.material_index].name for f in cloth}),flush=True)
        bmesh.ops.delete(bm,geom=cloth,context='FACES')
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
    for side in ['Sky','Land']:
        for o in meshes: o.hide_render=o.name in animated or ((o.name in far)!=(side=='Sky'))
        scene.render.film_transparent=side=='Land'
        scene.render.image_settings.color_mode='RGBA' if side=='Land' else 'RGB'
        scene.cycles.samples=12 if side=='Land' else 4
        scene.render.filepath=str(base/(name+side+'.webp'))
        bpy.ops.render.render(write_still=True)
