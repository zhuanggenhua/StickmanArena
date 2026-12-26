"""Bake the travelling stages with a true perspective camera. Blender 4.4, no source edits.
blender -b --factory-startup --disable-autoexec -P perspective.py -- full
Without 'full' renders small draft plates in .preview-tmp for checking coverage.
"""
from pathlib import Path
import bpy, bmesh, sys, json
from math import radians,sin,cos,tan
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

base=Path(__file__).resolve().parent
full='full' in sys.argv
folder=base if full else base/'.preview-tmp'
settings={'HotGates':(21,27),'StormGates':(21,27),'Verge':(24.6,26.5),'Courtyard':(22,27),'MistPass':(21,27),'PaperSea':(22,30),'Terminus':(35,27)}
focus=7200
far={'Thunderheads','Sea of hammered gold','Islands beyond the narrows'}
animated={'Eastern fleet','Fleeing ships','White horses','Windblown sparks'}
spec={}
for name,(px,degrees) in settings.items():
    if 'only' in sys.argv and name not in sys.argv: continue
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
    cam=scene.camera
    w=scene.render.resolution_x
    assert abs(cam.data.ortho_scale*px-w)<0.2
    pitch=radians(degrees)
    d=focus/px
    cam.location=(0,-d*cos(pitch),d*sin(pitch))
    cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type='PERSP'
    cam.data.sensor_fit='HORIZONTAL'
    cam.data.lens=focus*cam.data.sensor_width/w
    cam.data.clip_end=2000
    bpy.context.view_layer.update()
    def project(p):
        q=world_to_camera_view(scene,cam,p)
        return [round(q.x*w,3),round((1-q.y)*1080,3)]
    spec[name]={'f':focus,'angle':degrees,'width':w,'px':px,'flags':[],'tests':[]}
    # These are sky/backdrop cards painted for the old gate fit. Extend them
    # along camera rays so the new lens never reveals a rectangle in the sky.
    for obj in meshes:
        if not obj.name.startswith(('Moonrise','Veils •','Sky scroll','Receding karst',
           'City mist','Night shift ·','Terns over a copper horizon','Haze','Sunbreak','Edge of the storm')): continue
        view=cam.matrix_world.inverted()@obj.matrix_world
        inv=view.inverted()
        for vertex in obj.data.vertices:
            v=view@vertex.co
            v.x*=-v.z/d
            v.y*=-v.z/d
            vertex.co=inv@v
        obj.data.update()
    if scene.cycles.device=='GPU':
        scene.cycles.denoiser='OPTIX'
    scene.cycles.use_denoising=True
    for x,y in [(100,610),(w/2,400),(w-240,470),(w*.27,760)]:
        p=Vector(((x-w/2)/px,(540-y)/(px*sin(pitch)),0))
        spec[name]['tests'].append([x,y,*project(p)])
    coast=name in ('HotGates','StormGates')
    print('Baking',name,w,tuple(cam.location),flush=True)
    for obj in meshes:
        if not coast or not obj.name.startswith('Crimson standard'): continue
        mesh=obj.data
        bm=bmesh.new()
        bm.from_mesh(mesh)
        cloth=list(bm.faces)[-(23*7-4):]
        assert len({f.material_index for f in cloth})==2 and all(len(f.verts)==4 for f in cloth)
        top=cloth[0].verts[0]
        spec[name]['flags'].append(project(obj.matrix_world@top.co))
        bmesh.ops.delete(bm,geom=cloth,context='FACES')
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
    for side in (['Land'] if coast else ['Map']):
        if coast:
            for o in meshes: o.hide_render=o.name in animated or o.name in far
        scene.render.film_transparent=coast
        scene.render.image_settings.color_mode='RGBA' if coast else 'RGB'
        scene.cycles.samples=10 if full else 2
        scene.render.resolution_percentage=100 if full else 25
        scene.render.filepath=str(folder/('Lens'+name+'.webp'))
        bpy.ops.render.render(write_still=True)
    if 'only' not in sys.argv:
        (folder/'lens.json').write_text(json.dumps(spec,indent=1)+'\n',encoding='utf8')
