"""Blender 4.4 background. Flat UV atlas only, from the project's weighted 2D parts.
Run at repository root:
  blender --background --factory-startup --python art/forgotten_land/prologue/bake_prologue.py
The two guard motions use the dedicated classic rig files and rear shield artwork.
"""
from pathlib import Path
import json, base64, struct, math, sys, re
import bpy
from mathutils import Vector as V
folder=Path(__file__).resolve().parent
assets=folder.parents[2]/'assets/rigs'
side=480
scale=.94
# rig folder, pose or file, samples, columns, rig origin in cell pixels
jobs={
    'GuardStrike':('spartan','spartan_thrust.json',20,5,(192,328)),
    'GuardRun':('spartan','spartan_run.json',12,4,(192,328)),
    'Fallen':('martial','Defeat',12,4,(240,328)),
    'Veteran':('spartan','Idle',12,4,(192,328))
}
def read(fn):
    return json.loads(fn.read_text(encoding='utf-8-sig'))
def sample(name,source,clip,frames):
    rig=read(source/'rig.json')
    motion=read(assets/clip) if clip.endswith('.json') else rig['motions'][clip]
    buf=list(struct.iter_unpack('<6f',base64.b64decode(motion['frames'])))
    cnt=len(motion['orders'])
    assert len(buf)==cnt*rig['bones']
    for cel in range(frames):
        if name=='GuardStrike':
            f=(0,1,2,3,4,6,8,9,10,11,12,13,14,16,17,18,20,22,24,25)[cel]
        elif name=='Fallen':
            f=round((cnt-1)*cel/(frames-1))
        else:
            f=round(cnt*cel/frames)%cnt
        if name=='GuardStrike' and cel==8:assert f==10 # first touch, 902 in the clip study
        mat=buf[f*rig['bones']:(f+1)*rig['bones']]
        for depth,i in enumerate(motion['orders'][f]):
            if name=='Veteran' and i>9 and i!=14:continue  # old guard keeps his original helmet only
            if name=='Fallen' and i in (7,8,12):continue
            p=rig['parts'][i]
            points=[]
            for (u,v),weights in zip(p['uv'],p['weights']):
                x=y=0
                for k,l,m,w in weights:
                    a,b,c,d,e,f0=mat[k]
                    x+=w*(a*l+c*m+e)
                    y+=w*(b*l+d*m+f0)
                if name=='Fallen' and i in (0,10):
                    blend=(u*1024-253)/235
                    x+=(-16 if i==0 else 15)*blend
                    y+=5*blend
                points.append(V((x*scale,y*scale,depth*.1)))
            sheet=0 if name=='Fallen' else p['sheet']
            if i==motion.get('shield_part') and motion['shield_inner'][f]:sheet='reverse'
            uv=p['uv']
            if i==10 and sheet==2:
                # Source has a large empty transparent border. Keep the actual pixel scale
                # but trim unused UVs so the quads never enter a neighbouring atlas cell.
                uv=[(253/896,137/320),(862/896,137/320),(862/896,181/320),(253/896,181/320)]
                def onplane(u,v):
                    return points[0]+(points[1]-points[0])*u+(points[3]-points[0])*v
                tip=onplane(859/896,159/320)
                print(name,'tip offset',cel,f,round(tip.x,1),round(tip.y+4,1),flush=True)
                points=[onplane(u,v) for u,v in uv]
            yield cel,f,i,points,uv,p['indices'],sheet

def build(name,kind,clip,num,cols,anchor):
    source=assets/kind
    rows=num//cols
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.render.engine='CYCLES';s.cycles.samples=8;s.cycles.use_denoising=False
    s.cycles.transparent_max_bounces=24
    s.render.film_transparent=True;s.view_settings.view_transform='Standard'
    s.render.resolution_x=cols*side;s.render.resolution_y=rows*side;s.render.resolution_percentage=100
    s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA'
    s.render.image_settings.compression=80
    s.render.filepath=str(folder/(name+'.png'))
    def obj(label,data):
        o=bpy.data.objects.new(label,data);s.collection.objects.link(o);return o
    cam=obj('Cel',bpy.data.cameras.new('Orthographic'))
    cam.data.type='ORTHO';cam.data.ortho_scale=cols*side;cam.location=(.5*cols*side,-.5*rows*side,90);s.camera=cam
    materials={}
    def material(key):
        if key in materials:return materials[key]
        m=bpy.data.materials.new('Ink '+str(key));m.use_nodes=True
        t=m.node_tree;t.nodes.clear()
        em=t.nodes.new('ShaderNodeEmission');out=t.nodes.new('ShaderNodeOutputMaterial')
        if isinstance(key,int):
            tex=t.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(source/f'sheet_{key}.png'))
            uv=t.nodes.new('ShaderNodeTexCoord');t.links.new(uv.outputs['UV'],tex.inputs[0])
            tr=t.nodes.new('ShaderNodeBsdfTransparent');mix=t.nodes.new('ShaderNodeMixShader')
            for a,b in [(tex.outputs[0],em.inputs[0]),(tex.outputs[1],mix.inputs[0]),(tr.outputs[0],mix.inputs[1]),(em.outputs[0],mix.inputs[2]),(mix.outputs[0],out.inputs[0])]:t.links.new(a,b)
        else:
            def linear(hex):
                return tuple(((int(hex[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))+(1,)
            if key=='edge':
                em.inputs[0].default_value=linear('151213')
            else:
                uv=t.nodes.new('ShaderNodeTexCoord')
                gradient=t.nodes.new('ShaderNodeVectorMath');gradient.operation='DOT_PRODUCT'
                gradient.inputs[1].default_value=(.57 if key=='rim' else .4,.79,0)
                t.links.new(uv.outputs['UV'],gradient.inputs[0])
                ramp=t.nodes.new('ShaderNodeValToRGB')
                start,end=('f1bd6d','9c632d') if key=='rim' else ('351e20','844829')
                ramp.color_ramp.elements[0].color=linear(start)
                ramp.color_ramp.elements[1].color=linear(end)
                if key=='rim':ramp.color_ramp.elements.new(.5).color=linear('de9d4e')
                t.links.new(gradient.outputs['Value'],ramp.inputs[0]);t.links.new(ramp.outputs[0],em.inputs[0])
            t.links.new(em.outputs[0],out.inputs[0])
        materials[key]=m
        return m
    def piece(key,pts,faces,uv,label):
        mesh=bpy.data.meshes.new(label)
        mesh.from_pydata([(anchor[0]+p.x,-anchor[1]-p.y,p.z) for p in pts],[],faces)
        mesh.materials.append(material(key));t=mesh.uv_layers.new()
        for loop in mesh.loops:
            u,v=uv[loop.vertex_index]
            t.data[loop.index].uv=(u,1-v if isinstance(key,int) else v)
        obj(label,mesh).location=(side*(cel%cols),-side*(cel//cols),0)
    def inner(points):
        # The supplied shield_inner.svg uses two closed cubic paths, viewBox -64 -64 128 128.
        svg=(source/'shield_inner.svg').read_text(encoding='utf-8-sig')
        paths=re.findall(r'<path [^>]*?stroke-width="([\d.]+)" d="([^"]+)"',svg)
        assert len(paths)==2
        for group,(width,path) in enumerate(paths):
            nums=[float(i) for i in re.findall(r'-?[0-9.]+',path)]
            border=[];p=V(nums[:2])
            for j in range(2,len(nums),6):
                u,v,w=(V(nums[j+k:j+k+2]) for k in (0,2,4))
                for k in range(10):
                    t=k/10
                    border.append(p*((1-t)**3)+u*(3*t*(1-t)**2)+v*(3*t*t*(1-t))+w*(t**3))
                p=w
            for layer,key in enumerate(('edge',('rim','bowl')[group])):
                vertices=[];texcoords=[]
                for point in [V((0,0))]+border:
                    d=point+point.normalized()*float(width)*(.5-layer)
                    u,v=(d.x+64)/128,(d.y+64)/128
                    vert=points[0]+(points[1]-points[0])*u+(points[3]-points[0])*v
                    vert.z+=.012*(group*2+layer)
                    vertices.append(vert);texcoords.append(((d.x+30)/60,(d.y+38)/76))
                piece(key,vertices,[(0,i+1,1+(i+1)%len(border)) for i in range(len(border))],texcoords,'Shield '+key)
    for cel,f,i,points,uv,ids,sheet in sample(name,source,clip,num):
        if sheet=='reverse':inner(points);continue
        assert all(.5<p.x+anchor[0]<side-.5 and .5<p.y+anchor[1]<side-.5 for p in points),(name,cel,f,i,points)
        piece(sheet,points,[ids[j:j+3] for j in range(0,len(ids),3)],uv,f'{clip} {f:02} part {i}')
    prefs=bpy.context.preferences.addons['cycles'].preferences
    if any(dev.type=='OPTIX' for dev in prefs.get_devices_for_type('OPTIX')):
        prefs.compute_device_type='OPTIX'
        for dev in prefs.devices:dev.use=dev.type=='OPTIX'
        s.cycles.device='GPU'
    bpy.ops.render.render(write_still=True)

targets=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for name in targets or jobs:build(name,*jobs[name])
