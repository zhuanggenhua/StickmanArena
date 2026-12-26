"""Build a camera-ready prologue from the editable ruins and the project's own cels.
Blender 4.4 --factory-startup -b -P art/forgotten_land/prologue/assemble.py
"""
from pathlib import Path
import bpy
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
base=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(base/'Vista.blend'),load_ui=False)
s=bpy.context.scene
s.name='初始遗迹 • 完整序章'
cam=s.camera
assert cam.data.type=='ORTHO'
W,H=1920,1080
s.render.resolution_x=W;s.render.resolution_y=H;s.render.resolution_percentage=100
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGB'
s.render.filepath='//Preview.png'
bpy.context.preferences.filepaths.save_version=0
s.cycles.transparent_max_bounces=10
s.cycles.samples=6
try:
    prefs=bpy.context.preferences.addons['cycles'].preferences
    if any(dev.type=='OPTIX' for dev in prefs.get_devices_for_type('OPTIX')):
        prefs.compute_device_type='OPTIX'
        for dev in prefs.devices:dev.use=dev.type=='OPTIX'
        s.cycles.device='GPU'
except Exception:
    s.cycles.device='CPU'
bpy.context.view_layer.update()
collection=bpy.data.collections.new('80 | 序章人物与摊位  •  Camera cels')
s.collection.children.link(collection)
unit=cam.data.ortho_scale/W
def project(x,y,z=0,advance=0):
    p=cam.matrix_world@Vector(((x-W/2)*unit,(H/2-y)*unit,0))
    forward=cam.matrix_world.to_3x3()@Vector((0,0,-1))
    return p+forward*((z-p.z)/forward.z-advance)
def surface(name,anchor,size,foot,uv,texture=None,ground=0,advance=1.4,opacity=.56):
    x,y=anchor;w,h=size;fx,fy=foot
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([((u-fx)*w*unit,(fy-v)*h*unit,0) for u,v in [(0,1),(1,1),(1,0),(0,0)]],[],[(0,1,2,3)])
    mesh.update()
    layer=mesh.uv_layers.new()
    U,V=uv
    for i,pair in enumerate([(0,1-V),(U,1-V),(U,1),(0,1)]):layer.data[i].uv=pair
    plane=bpy.data.objects.new(name,mesh);collection.objects.link(plane)
    plane.rotation_euler=cam.rotation_euler.copy()
    plane.location=project(x,y,ground,advance)
    plane.visible_shadow=False;plane.visible_diffuse=False;plane.visible_glossy=False;plane.visible_transmission=False;plane.visible_volume_scatter=False
    plane['Screen anchor']=[x,y]
    plane['Camera pixel width']=abs(w)
    check=world_to_camera_view(s,cam,plane.location)
    assert abs(check.x*W-x)<.03 and abs((1-check.y)*H-y)<.03
    mat=bpy.data.materials.new(name);mat.use_nodes=True;mesh.materials.append(mat)
    if hasattr(mat,'surface_render_method'):mat.surface_render_method='DITHERED'
    t=mat.node_tree;t.nodes.clear()
    def node(name,x,y):
        n=t.nodes.new(name);n.location=(x,y);return n
    link=t.links.new
    coord=node('ShaderNodeTexCoord',-860,110)
    light=node('ShaderNodeEmission',5,-63)
    air=node('ShaderNodeBsdfTransparent',5,206)
    mix=node('ShaderNodeMixShader',240,110)
    output=node('ShaderNodeOutputMaterial',465,105)
    link(air.outputs[0],mix.inputs[1]);link(light.outputs[0],mix.inputs[2]);link(mix.outputs[0],output.inputs['Surface'])
    if texture is not None:
        n=node('ShaderNodeTexImage',-584,112)
        n.image=bpy.data.images.load(str(texture.resolve()),check_existing=True)
        n.extension='CLIP';n.interpolation='Linear'
        if not n.image.packed_file:n.image.pack()
        link(coord.outputs['UV'],n.inputs['Vector']);link(n.outputs['Alpha'],mix.inputs[0])
        # Compensate for the already display-referred whites of the 2D cel under AgX.
        if texture.stem=='Stall':
            link(n.outputs['Color'],light.inputs['Color']);light.inputs['Strength'].default_value=1.32
        else:
            gamma=node('ShaderNodeGamma',-284,16);gamma.inputs[1].default_value=1.38
            link(n.outputs['Color'],gamma.inputs[0]);link(gamma.outputs[0],light.inputs[0]);light.inputs['Strength'].default_value=2.52
    else:
        light.inputs['Color'].default_value=(.01,.011,.018,1)
        distance=node('ShaderNodeVectorMath',-539,194);distance.operation='DISTANCE'
        link(coord.outputs['UV'],distance.inputs[0]);distance.inputs[1].default_value=(.5,.5,0)
        falloff=node('ShaderNodeMapRange',-312,241);falloff.interpolation_type='SMOOTHSTEP'
        link(distance.outputs['Value'],falloff.inputs['Value'])
        for k,v in enumerate([0,.5,opacity,0]):falloff.inputs[k+1].default_value=v
        link(falloff.outputs[0],mix.inputs[0])
    return plane
def figure(label,img,pos,width,flip=False,z=0):
    surface(label+' • 足影',pos,(width*.48,width*.085),(.5,.5),(1,1),ground=z,advance=.46,opacity=.66)
    return surface(label,pos,(-width if flip else width,width),(192/480,324/480),(.25,1/3),img,z,2.50)
surface('摊位 • 接地影',(1277,516),(354,79),(.5,.5),(1,1),ground=0,advance=.67,opacity=.43)
surface('和平主义者 • 摊位',(1280,530),(335,335*596/720),(.5,1),(1,1),base/'Stall.png',advance=3.11)
figure('武道舞装 • 主角',base/'Martial.png',(125,559),266)
figure('旧日败者 • 老兵',base/'Veteran.png',(827,334),235,True,5.21)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        v=area.spaces.active
        v.region_3d.view_perspective='CAMERA';v.overlay.show_overlays=False
        v.shading.type='MATERIAL'
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Preview.blend'),compress=True)
s.render.filepath=str(base/'Preview.png')
bpy.ops.render.render(write_still=True)
