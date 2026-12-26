"""Projection common to the two reclaimed stages. Blender 4.4."""
import json
from bpy_extras.object_utils import world_to_camera_view

def setup(title, angle, units):
    global W,H,pitch,k,cam,legs,paths
    S.name=title
    S.render.image_settings.color_mode='RGB'
    layout=json.loads((here/'passage_path.json').read_text('utf8'))
    W,H=S.render.resolution_x,S.render.resolution_y=layout['width'],layout['height']
    pitch=radians(angle)
    k=units
    cam=camera(title,(0,-211,211*tan(pitch)),(0,0,0),42)
    cam.data.type='ORTHO'
    cam.data.ortho_scale=W/k
    S.camera=cam
    legs={q['key']:q['points'] for q in layout['legs']}
    paths=[[[-58,588],*legs['outpost'],*legs['veteran'][1:5]],
           legs['veteran'][4:], legs['supplies'][4:],
           [*legs['pass'],*legs['shop'][1:],*legs['arrows'][1:4]],
           legs['arrows'][3:], legs['cave'][3:],
           [*legs['last'],*legs['summit'][1:],[6890,460]]]
    bpy.context.view_layer.update()
    for path in paths:
        for x,y in path:
            u,v,_=world_to_camera_view(S,cam,P(x,y))
            assert abs(u*W-x)+abs((1-v)*H-y)<.03,(x,y,u*W,(1-v)*H)
    for path in (paths[1], paths[2], paths[4], paths[5]):
        assert all(b[0]>a[0] for a,b in zip(path,path[1:]))

def XY(x,y,z=0):
    return (x-W/2)/k,((H/2-y)/k-z*cos(pitch))/sin(pitch)

def P(x,y,z=0):
    return V((*XY(x,y,z),z))

def offset(p,h):
    return p+V((0,0,h))

def y_at(path,x):
    for (l,a),(r,b) in zip(path,path[1:]):
        if l<=x<=r:return a+(b-a)*(x-l)/(r-l)
    return path[0 if x<path[0][0] else -1][1]

def finish_stage(name,samples):
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            area.spaces.active.region_3d.view_perspective='CAMERA'
            area.spaces.active.overlay.show_overlays=False
            area.spaces.active.shading.color_type='MATERIAL'
    prefs=bpy.context.preferences.addons['cycles'].preferences
    if any(d.type=='OPTIX' for d in prefs.get_devices_for_type('OPTIX')):
        prefs.compute_device_type='OPTIX'
        for device in prefs.devices:device.use=device.type=='OPTIX'
        S.cycles.device='GPU'
    draft='draft' in sys.argv
    S.cycles.samples=4 if draft else samples
    S.render.resolution_percentage=28 if draft else 100
    S.render.filepath='//'+name+'.png'
    bpy.context.preferences.filepaths.save_version=0
    if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(here/(name+'.blend')),compress=True)
    target=here/'.preview-tmp'/'portal_maps' if draft else here
    target.mkdir(exist_ok=True,parents=True)
    S.render.filepath=str(target/(name+'.png'))
    bpy.ops.render.render(write_still=True)
