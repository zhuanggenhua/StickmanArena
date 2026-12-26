"""Project poses for the fractured route. Run with Blender 4.4 in background."""
from pathlib import Path
import json,base64,struct,sys
def poses(source,plain,motion):
    rig=json.loads((source/'rig.json').read_text(encoding='utf-8-sig'))
    clip=rig['motions'][motion]
    if motion=='Idle':assert clip['source']==('05_Idle_ANIM' if plain else '28_Idle_ANIM')
    bones=list(struct.iter_unpack('<6f',base64.b64decode(clip['frames'])))
    count=len(clip['orders'])
    assert len(bones)==rig['bones']*count
    frames=20 if motion=='Attack01' else 12
    for cel in range(frames):
        frame=round(count*cel/frames)
        matrices=bones[frame*rig['bones']:(frame+1)*rig['bones']]
        def skin(p):
            for weights in p['weights']:
                x=y=0.
                for k,l,m,w in weights:
                    a,b,c,d,e,f=matrices[k]
                    x+=w*(a*l+c*m+e)
                    y-=w*(b*l+d*m+f)
                yield x,y
        def joint(p,match):
            pairs=[pt for uv,pt in zip(p['uv'],skin(p)) if match(*uv)]
            return tuple((max(axis)+min(axis))*.5 for axis in zip(*pairs))
        if plain and motion=='Run':
            # Unlike the idle, the shoulders swing across the spine when running.
            shoulder=joint(rig['parts'][1],lambda u,v:v*1024<550)
        for z,i in enumerate(clip['orders'][frame]):
            if plain and i in (7,8,12):continue
            p=rig['parts'][i]; points=[]
            if plain and i in (0,10):
                dx,dy=(-16 if i==0 else 15),-5
                if motion=='Run':
                    sx,sy=joint(p,lambda u,v:u*1024>460)
                    dx,dy=shoulder[0]-sx,shoulder[1]-sy
            for (u,v),(x,y) in zip(p['uv'],skin(p)):
                if plain and motion=='Idle' and i==1:
                    # 05_Idle_ANIM lifts head 30 above the stationary spine. With
                    # clothing hidden, let just the neck end follow that lift.
                    lift=bones[30][5]-matrices[30][5]
                    y+=lift*max(0.,min(1.,(580-v*1024)/50))
                if plain and i in (0,10):
                    blend=(u*1024-253)/235
                    x+=dx*blend
                    y+=dy*blend
                points.append((x,y,z*.1))
            yield cel,i,p,points

import bpy
folder=Path(__file__).resolve().parent
rigs=folder.parents[2]/'assets/rigs'
C=480
scale=.94
anchor=(192,328)
def bake(source,plain,name,motion='Idle'):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.render.engine='CYCLES';s.cycles.samples=12;s.cycles.use_denoising=False
    s.cycles.transparent_max_bounces=24
    s.render.film_transparent=True;s.view_settings.view_transform='Standard'
    cols,rows=(5,4) if motion=='Attack01' else (4,3)
    s.render.resolution_x=cols*C;s.render.resolution_y=rows*C;s.render.resolution_percentage=100
    s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA'
    s.render.image_settings.compression=85
    s.render.filepath=str(folder/(name+'.png'))
    def obj(name,data):
        o=bpy.data.objects.new(name,data);s.collection.objects.link(o);return o
    cam=obj('Cel',bpy.data.cameras.new('Orthographic'))
    cam.data.type='ORTHO';cam.data.ortho_scale=cols*C;cam.location=(.5*cols*C,-.5*rows*C,90);s.camera=cam
    materials={}
    def material(sheet):
        if sheet in materials:return materials[sheet]
        m=bpy.data.materials.new('Ink '+str(sheet));m.use_nodes=True
        t=m.node_tree;t.nodes.clear()
        tex=t.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(source/f'sheet_{sheet}.png'))
        uv=t.nodes.new('ShaderNodeTexCoord');t.links.new(uv.outputs['UV'],tex.inputs[0])
        em=t.nodes.new('ShaderNodeEmission');tr=t.nodes.new('ShaderNodeBsdfTransparent')
        mix=t.nodes.new('ShaderNodeMixShader');out=t.nodes.new('ShaderNodeOutputMaterial')
        for i,j in [(tex.outputs[0],em.inputs[0]),(tex.outputs[1],mix.inputs[0]),(tr.outputs[0],mix.inputs[1]),(em.outputs[0],mix.inputs[2]),(mix.outputs[0],out.inputs[0])]:t.links.new(i,j)
        materials[sheet]=m;return m
    for frame,i,p,points in poses(source,plain,motion):
        # The original bare arms and cuffed forearms share UV coordinates on sheet 0.
        mat=material(0 if plain else p['sheet'])
        ids=p['indices'];xy=[(anchor[0]+x*scale,anchor[1]-y*scale,z) for x,y,z in points]
        assert all(1<x<C-1 and 1<y<C-1 for x,y,_ in xy)
        mesh=bpy.data.meshes.new('Part '+str(i))
        mesh.from_pydata([(x,-y,z) for x,y,z in xy],[],[ids[j:j+3] for j in range(0,len(ids),3)])
        mesh.materials.append(mat);uv=mesh.uv_layers.new()
        for loop in mesh.loops:
            u,v=p['uv'][loop.vertex_index]
            uv.data[loop.index].uv=(u,1-v)
        obj(f'{motion} {frame*5:02} part {i}',mesh).location=(C*(frame%cols),-C*(frame//cols),0)
    prefs=bpy.context.preferences.addons['cycles'].preferences
    if any(dev.type=='OPTIX' for dev in prefs.get_devices_for_type('OPTIX')):
        prefs.compute_device_type='OPTIX'
        for dev in prefs.devices:dev.use=dev.type=='OPTIX'
        s.cycles.device='GPU'
    bpy.ops.render.render(write_still=True)
if '--duel' in sys.argv:
    bake(rigs/'martial',True,'Strike','Attack01')
    bake(rigs/'martial',True,'Recoil','Hurt')
    bake(rigs/'spartan',False,'ShieldHit','Hurt')
elif '--run-only' not in sys.argv:
    bake(rigs/'martial',True,'Plain')
    if '--plain-only' not in sys.argv:bake(rigs/'spartan',False,'Spartan')
if '--duel' not in sys.argv:bake(rigs/'martial',True,'Run','Run')
