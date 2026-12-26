"""Open Overture and place first-idle 2D cels on its authored perspective camera.
Run in Blender 4.4 background. No panels, labels or game interface.
"""
from pathlib import Path
import bpy
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
base=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(base/'Overture.blend'),load_ui=False)
s=bpy.context.scene
s.name='序幕 · 三人同台'
cam=s.camera
assert cam.data.type=='PERSP'
W,H=1920,1080
assert (s.render.resolution_x,s.render.resolution_y,s.render.resolution_percentage)==(W,H,100)
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGB'
s.render.filepath='//Cast.png'
bpy.context.preferences.filepaths.save_version=0
s.cycles.transparent_max_bounces=24
s.cycles.samples=16
try:
    prefs=bpy.context.preferences.addons['cycles'].preferences
    if any(dev.type=='OPTIX' for dev in prefs.get_devices_for_type('OPTIX')):
        prefs.compute_device_type='OPTIX'
        for dev in prefs.devices:dev.use=dev.type=='OPTIX'
        s.cycles.device='GPU'
except Exception:
    s.cycles.device='CPU'
bpy.context.view_layer.update()
collection=bpy.data.collections.new('80 | 初演者 · Two-dimensional cels')
s.collection.children.link(collection)
D=-(cam.matrix_world.inverted()@Vector((0,0,0))).z
F=cam.data.lens*W/cam.data.sensor_width
assert abs(F-2340)<.5
def unproject(sx,sy,d):
    return cam.matrix_world@Vector(((sx-W/2)*d/F,(H/2-sy)*d/F,-d))
def project(p):
    v=world_to_camera_view(s,cam,p)
    return Vector((v.x*W,(1-v.y)*H))
def material(label,image,opacity):
    mat=bpy.data.materials.new(label)
    mat.use_nodes=True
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
    if image:
        n=node('ShaderNodeTexImage',-584,112)
        n.image=bpy.data.images.load(str(image.resolve()),check_existing=True)
        assert tuple(n.image.size)==(1920,1440)
        n.extension='CLIP';n.interpolation='Linear'
        if not n.image.packed_file:n.image.pack()
        link(coord.outputs['UV'],n.inputs['Vector']);link(n.outputs['Alpha'],mix.inputs[0])
        gamma=node('ShaderNodeGamma',-284,16);gamma.inputs[1].default_value=1.38
        link(n.outputs['Color'],gamma.inputs[0]);link(gamma.outputs[0],light.inputs[0]);light.inputs['Strength'].default_value=3.25
    else:
        light.inputs['Color'].default_value=(.009,.011,.017,1)
        d=node('ShaderNodeVectorMath',-539,194);d.operation='DISTANCE'
        link(coord.outputs['UV'],d.inputs[0]);d.inputs[1].default_value=(.5,.5,0)
        fall=node('ShaderNodeMapRange',-312,241);fall.interpolation_type='SMOOTHSTEP'
        link(d.outputs['Value'],fall.inputs['Value'])
        for k,v in enumerate([0,.5,opacity,0]):fall.inputs[k+1].default_value=v
        link(fall.outputs[0],mix.inputs[0])
    return mat
def plane(label,ref,anchor,size,origin,depth,image=None,flip=False,opacity=.5):
    x,y=anchor;w,h=size;fx,fy=origin
    # Preserve a physical pivot on the floor. A small camera-space offset keeps
    # the boot outline visible in the bottom 4 px of the cell.
    mesh=bpy.data.meshes.new(label)
    coords=[(0,1),(1,1),(1,0),(0,0)]
    pts=[]
    for u,v in coords:
        sx=x+(u-(1-fx if flip else fx))*w
        sy=y+(v-fy)*h
        pts.append(unproject(sx,sy,depth)-ref.location)
    mesh.from_pydata(pts,[],[(0,1,2,3)]);mesh.update()
    uv=mesh.uv_layers.new()
    for i,(u,v) in enumerate(coords):
        uv.data[i].uv=(((1-u if flip else u)/4,1-v/3) if image else (u,1-v))
    obj=bpy.data.objects.new(label,mesh);collection.objects.link(obj);obj.parent=ref
    obj.visible_shadow=False;obj.visible_diffuse=False;obj.visible_glossy=False
    obj.visible_transmission=False;obj.visible_volume_scatter=False
    mesh.materials.append(material(label,image,opacity))
    return obj
def figure(name,image,x,size,contacts,flip=False):
    origin=(x,690)
    ref=bpy.data.objects.new(name,None);collection.objects.link(ref)
    ref.empty_display_size=.11
    ref.location=unproject(x,690,D)
    assert abs(ref.location.z)<.001 and abs(ref.location.y)<.001
    assert (project(ref.location)-Vector(origin)).length<.03
    ref['Camera anchor px']=origin;ref['Cell width px']=size
    ref['Cell pivot px']=(192,324);ref['Mirrored']=flip
    plane(name+' · 散影',ref,(x-5,691),(size*.53,40),(.5,.5),D-1.5,opacity=.51)
    for j,(u,v,width,op) in enumerate(contacts):
        center=(x+(u-192)*size/480*(-1 if flip else 1),690+(v-324)*size/480)
        plane(name+' · 足影 '+str(j+1),ref,center,(width,13),(.5,.5),D-1.55,opacity=op)
    plane(name+' · 第 0 格',ref,origin,(size,size),(192/480,324/480),D-1.65,image,flip)
    print(name,tuple(ref.location),tuple(project(ref.location)),flush=True)
figure('左 · 斯巴达',base.parent/'fracture/Spartan.png',490,616,[(150,324,65,.32),(227,323,62,.65)])
figure('中 · 武道服',base/'Martial.png',960,638,[(123,327,74,.68),(259,327,74,.68)])
figure('右 · 忍者',base/'Ninja.png',1430,638,[(122,327,70,.65),(266,327,70,.65)],True)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        v=area.spaces.active;v.region_3d.view_perspective='CAMERA'
        v.overlay.show_overlays=False;v.shading.type='MATERIAL'
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Cast.blend'),compress=True)
s.render.filepath=str(base/'Cast.png')
bpy.ops.render.render(write_still=True)
