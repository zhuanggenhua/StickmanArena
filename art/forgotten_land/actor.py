"""Bake a single transparent, orthographic 2D cel using the project's Idle bone matrices."""
from pathlib import Path
import json,base64,struct,bpy
base=Path(__file__).resolve().parent
source=base.parents[1]/'assets/rigs/martial'
rig=json.loads((source/'rig.json').read_text(encoding='utf-8-sig'))
clip=rig['motions']['Idle']
assert clip['source']=='05_Idle_ANIM'
bones=list(struct.iter_unpack('<6f',base64.b64decode(clip['frames'])))[:rig['bones']]
def position(weights):
    x=y=0.
    for i,u,v,w in weights:
        a,b,c,d,e,f=bones[i]
        x+=w*(a*u+c*v+e);y+=w*(b*u+d*v+f)
    return x,-y
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
s.render.engine='CYCLES';s.cycles.samples=8;s.cycles.use_denoising=False
s.render.film_transparent=True;s.view_settings.view_transform='Standard'
s.render.resolution_x=512;s.render.resolution_y=1024;s.render.resolution_percentage=100
s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA'
s.render.filepath=str(base/'Protagonist.png')
def obj(name,data):
    o=bpy.data.objects.new(name,data); s.collection.objects.link(o);return o
cam=obj("Cel",bpy.data.cameras.new('Orthographic'))
cam.data.type='ORTHO';cam.data.ortho_scale=256;cam.location=(0,128,90);s.camera=cam
material=bpy.data.materials.new('Original ink')
material.use_nodes=True;t=material.node_tree;t.nodes.clear()
tex=t.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(source/'sheet_0.png'))
uv=t.nodes.new('ShaderNodeTexCoord');t.links.new(uv.outputs['UV'],tex.inputs[0])
em=t.nodes.new('ShaderNodeEmission');tr=t.nodes.new('ShaderNodeBsdfTransparent')
mix=t.nodes.new('ShaderNodeMixShader');out=t.nodes.new('ShaderNodeOutputMaterial')
for i,j in [(tex.outputs[0],em.inputs[0]),(tex.outputs[1],mix.inputs[0]),(tr.outputs[0],mix.inputs[1]),(em.outputs[0],mix.inputs[2]),(mix.outputs[0],out.inputs[0])]:t.links.new(i,j)
for z,i in enumerate(clip['orders'][0]):
    if i in (7,8,12):continue # remove sleeves and costume
    p=rig['parts'][i];verts=[]
    coords=p['uv']
    for (u,v),weights in zip(coords,p['weights']):
        x,y=position(weights)
        # The sleeve normally spans shoulder to spine. Pin the exposed upper arm to the torso.
        if i in (0,10):
            blend=(u*1024-253)/235
            x+=(-16 if i==0 else 15)*blend
            y-=5*blend
        verts.append((x,y,z*.1))
    ids=p['indices']
    mesh=bpy.data.meshes.new('Part '+str(i))
    mesh.from_pydata(verts,[],[ids[j:j+3] for j in range(0,len(ids),3)])
    mesh.materials.append(material)
    layer=mesh.uv_layers.new()
    for loop in mesh.loops:
        u,v=coords[loop.vertex_index]
        # The two bare forearm strokes share UV bounds with the cuffed parts.
        layer.data[loop.index].uv=(u,1-v)
    obj('Part '+str(i),mesh)
bpy.ops.render.render(write_still=True)

