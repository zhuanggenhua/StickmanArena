"""Bake the project's 05_03 outfit draws to 12-cell texture atlases.
The geometry is planar, with orthographic projection, emission and alpha.
Original rig_player skinning, duel_body.gd and track_jacket.gd accessories.
Hair is intentionally absent from the anonymous prologue figures.
"""
import bpy,base64,json,struct,re,sys,math
from mathutils import Vector as V
from pathlib import Path
folder=Path(__file__).resolve().parent
root=folder.parents[2]
assets=root/'assets/rigs'
def read(p):return json.loads(p.read_text(encoding='utf-8-sig'))
rig=read(assets/'martial/rig.json')
waist=read(assets/'martial/waist.json')
jacket=(root/'games/xubodang/shared/playback/track_jacket.gd').read_text(encoding='utf-8-sig')
def coords(s):return [int(n) for n in re.findall(r'-?\d+',s)]
silhouette=coords(re.search(r'var silhouette := \[(.*?)\]',jacket,re.S)[1])
panels=[coords(s) for s in re.findall(r'_panel\(c,\s*\[(.*?)\]',jacket.split('func upper(')[0],re.S)]
def unit(p):return p.normalized()
def ort(p):return V((p.y,-p.x))
def v(x,y):return V((x,y))
ink='0c0b17'
trim='262c42'
orange='ff7418'
def draw(color,points,ids=None,uv=None):
    global z
    z+=.018
    n=len(M)
    if color not in M:M.append(color)
    j=len(X)
    for p in points:
        x,y=192+p.x*.94,328+p.y*.94
        assert 1<x<479 and 1<y<479,(cel,p)
        X.append((x+480*(cel%4),-y-480*(cel//4),z))
    U.extend(uv if uv else [(0,0)]*len(points))
    ff=[tuple(range(j,j+len(points)))] if ids is None else [tuple(j+idx for idx in ids[k:k+3]) for k in range(0,len(ids),3)]
    F.extend(ff)
    A.extend([M.index(color)]*len(ff))
def circle(p,r,c):
    draw(c,[p+v(math.cos(a*math.tau/18),math.sin(a*math.tau/18))*r for a in range(18)])
def line(p,q,c,r):
    if (p-q).length<.01:return
    d=ort(unit(q-p))*r*.5
    draw(c,[p-d,p+d,q+d,q-d])
def outline(ps,c,r):
    for p,q in zip(ps[:-1],ps[1:]):line(p,q,c,r)
    for p in ps:circle(p,r*.5,c)
def pos(k,x=0,y=0):
    a,b,c,d,e,f=B[k]
    return v(a*x+c*y+e,b*x+d*y+f)
def skin(i):
    part=rig['parts'][i]
    weights=clip.get('cloth_weights',{}).get(str(i),part['weights'])
    pts=[sum((pos(k,x,y)*w for k,x,y,w in influences),v(0,0)) for influences in weights]
    delta=clip.get('cloth_delta',{}).get(str(i))
    if delta:pts=[p+V(offset) for p,offset in zip(pts,delta[frame])]
    return pts
def stock(i):
    p=rig['parts'][i]
    sheet=0 if ninja else p['sheet']
    draw(sheet,skin(i),p['indices'],p['uv'])
def seam(name):
    pp=V(waist[name])
    part=rig['parts'][8];ids=part['indices'];pts=skin(8)
    for i in range(0,len(ids),3):
        ia,ib,ic=ids[i:i+3]
        a,b,c=(V(part['uv'][j])*1024 for j in (ia,ib,ic))
        det=(b-a).cross(c-a)
        if abs(det)<.001:continue
        b1=(pp-a).cross(c-a)/det;b2=(b-a).cross(pp-a)/det
        if min(1-b1-b2,b1,b2)>=-.001:return pts[ia]*(1-b1-b2)+pts[ib]*b1+pts[ic]*b2
    raise ValueError('missing waist bind')
def boot(k,a,idx):
    x,y=unit(pos(idx,1,0)-a),unit(a-pos(idx,0,1))
    up=unit(k-a);side=ort(up)
    top=a+up*min(26 if ninja else 22,(k-a).length*(.53 if ninja else .43))
    leather='20233a' if ninja else '172d75'
    for m in [2.,0.]:
        c=ink if m else leather
        start,end=side*((8.4 if ninja else 5)+m),side*((6.3 if ninja else 5)+m)
        draw(c,[top-start,top+start,a+end,a-end])
        circle(a,end.length,c)
    shoe=[(-6,0),(-5,6),(-3,7.8),(13,7.8),(16,7),(17,5.5),(16,3.5),(13,2),(8,1),(4,-3),(0,-4)] if ninja else [(-6,-2),(5,-2),(8,1),(15,2),(18,5),(18,9),(-5,9),(-6,6)]
    shoe=[a+x*u+y*t for u,t in shoe]
    draw(leather,shoe);line(a-x*5+y*7,a+x*16+y*7,ink if ninja else 'ed4120',2.7)
    outline(shoe+shoe[:1],ink,2.4)
    if ninja:
        line(top.lerp(a,.28)-side*6,top.lerp(a,.28)+side*6,'383e5a',2.6)
        line(a+x*7+y*4,a+x*9+y*1.6,'535777',2.3)
    else:
        tie=a+up*4;line(tie-side*7,tie+side*7,ink,5);line(tie-side*6,tie+side*6,'ffb52b',2.8)
def leg(near):
    idx=134 if near else 135
    k,a=pos(25 if near else 29),pos(idx)
    boot(k,a,idx)
    if ninja:
        up=unit(pos(36)-pos(5));p=pos(5)-ort(up)*(-5 if near else 5)+up*4
    else:
        left,right=seam('left'),seam('right')
        p=left.lerp(right,.5)
    up,down=unit(k-p),unit(a-k);side=ort(up);cross=ort(down)
    cuff=a-down*min(23 if ninja else 19,(k-a).length*(.46 if ninja else .38))
    if ninja or clip.get('folded_gi'):
        tone=(orange if near else 'ed6c16') if ninja else ('ff771b' if near else 'e16a18')
        for m in [2.3,0.]:
            c=ink if m else tone
            r,q=(12+m,9.5+m) if ninja else (14+m,11+m)
            if ninja:circle(p,r,c)
            draw(c,[p-side*r,p+side*r,k+side*q,k-side*q])
            circle(k,q,c)
            edge=cuff+down*m
            draw(c,[k-cross*q,k+cross*q,edge+cross*(8+m),edge-cross*(8+m)])
        draw('c85412',[k+cross*8,cuff+cross*7,cuff-cross*4,cuff+cross*4-down*4])
        draw('d55e12',[k-up*8-side*8,k+side*5,k-side*7])
        if ninja and near and (p-k).length>21:
            at=p.lerp(k,.56)
            line(at-side*11,at+side*11,ink,13)
            line(at-side*10,at+side*10,'e6e9ee',9)
            line(at-side*10-up,at+side*10+up,'818697',2)
        return
    start=p.lerp(left if near else right,.58)
    crotch=pos(23).lerp(pos(27),.5)-unit(pos(5,1)-pos(5))*11
    sg=-1 if near else 1
    out=ort(unit(k-start.lerp(crotch,.5)))*sg
    low=cross*sg;turn=unit(out+low)
    outer=k+turn*8;inner=k-turn*8
    bottom,inside=cuff+low*7.5,cuff-low*7.5
    pts=[start,p,outer+unit(start-outer)*10,crotch,outer.lerp(start.lerp(bottom,.5),.06),inner.lerp(crotch,.14),outer+unit(bottom-outer)*8,inner+unit(inside-inner)*3,bottom,inside]
    draw('ff771b',pts,[0,1,2,1,3,2,2,3,4,3,5,4,4,5,6,5,7,6,6,7,8,7,9,8])
    for tri in [[crotch,pts[5],pts[5].lerp(pts[4],.31)],[pts[7],inside,inside.lerp(bottom,.34)],[pts[4],pts[6],pts[5].lerp(pts[2],.45)],[start,start.lerp(p,.35),start.lerp(pts[5],.55)]]:
        draw('db520f',tri)
    gather=bottom.lerp(pts[6],.27)+low*1.5;fold=inside.lerp(pts[7],.24)-low*1.2
    draw('db520f',[fold,inside,bottom,gather.lerp(bottom,.48),inside.lerp(gather,.5)])
    outline([start,pts[2],pts[4],pts[6],gather,bottom,inside,fold,pts[7],pts[5],crotch],ink,2.8)
def torso():
    n=pos(36);down=(pos(5)-n)/80;across=unit(ort(down))
    def move(u,w):return n+across*u+down*w
    def panel(arr):return [move(arr[k],arr[k+1]) for k in range(0,len(arr),2)]
    shape=panel(silhouette)
    draw(trim,shape)
    for pts,color in zip(panels[:5],[orange,'d15b13','1d2131','d55f15',trim]):draw(color,panel(pts))
    outline(shape+shape[:1],ink,3.2)
    outline(panel([-24,70,-9,73,9,74,23,71]),ink,2.1)
    collar=panel(panels[5]);draw('34394d',collar);outline(collar+collar[:1],ink,2.4)
    outline(panel([10,13,11,33,10,51,12,64,10,74,10,81]),ink,2.6)
    line(move(10,15),move(10,20),'e6e9ee',2.7)
def cap(k):
    p,q=pos(k),pos(k+3)
    tone=trim if k==7 else '202639'
    for r,c in [(11.55,ink),(9.3,tone)]:
        circle(p,r,c);line(p,q,c,2*r);circle(q,r,c)
    if k==7:circle(p,10.3,tone)
    shift=ort(unit(q-p))*5.95
    line(p.lerp(q,.23)-shift,p.lerp(q,.76)-shift,'40465b',2.1)
def sleeve(k):
    p,q=pos(k),pos(k,2.24)
    if (q-p).length<2:return
    tone=trim if k==10 else '202639'
    x=unit(q-p)*(((q-p).length-min(8,(q-p).length*.35))/30)
    y=-ort(unit(x))*.93
    def panel(points):return [p+x*u+y*w for u,w in points]
    sh=panel([(0,-10),(10,-10),(24,-8),(29,-6),(29,6),(24,8),(9,10),(0,10)])
    draw(tone,sh);outline(sh[:4],ink,2.9);outline(sh[4:],ink,2.9)
    draw('1a2031',panel([(4,3),(17,6),(25,5),(25,7),(8,9)]))
    cuff=panel([(24,-8),(31,-7),(31,7),(24,8)])
    draw('42495d',cuff);outline(cuff+cuff[:1],ink,2.3)
    circle(p,8.2,tone)
def draw_pose():
    order=clip['orders'][frame]
    for i in order:
        if ninja:
            if i in (7,12):continue
            if i==8:
                torso()
                if order.index(10)<order.index(8):cap(7)
                continue
        stock(i)
        if i==5:leg(False);leg(True)
        if not ninja:continue
        if i==9:
            h=pos(30,.44,-.55);x=unit(pos(30,1)-pos(30));y=-ort(x)
            draw(2,[h+x*u+y*w for u,w in [(-72,-34),(50,-34),(50,7),(-72,7)]],uv=[(0,0),(1,0),(1,1),(0,1)])
        if i==0:cap(16)
        if i==10 and order.index(10)>order.index(8):cap(7)
        if i in (6,11):sleeve(19 if i==6 else 10)
def material(color):
    m=bpy.data.materials.new(str(color));m.use_nodes=True
    t=m.node_tree;t.nodes.clear()
    em=t.nodes.new('ShaderNodeEmission');out=t.nodes.new('ShaderNodeOutputMaterial')
    if isinstance(color,str):
        em.inputs[0].default_value=tuple(((int(color[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))+(1,)
        t.links.new(em.outputs[0],out.inputs[0])
    else:
        tex=t.nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(assets/('ninja_band.png' if color==2 else f'martial/sheet_{color}.png')))
        uv=t.nodes.new('ShaderNodeTexCoord');t.links.new(uv.outputs['UV'],tex.inputs[0])
        transparent=t.nodes.new('ShaderNodeBsdfTransparent');mix=t.nodes.new('ShaderNodeMixShader')
        for a,b in [(tex.outputs[0],em.inputs[0]),(tex.outputs[1],mix.inputs[0]),(transparent.outputs[0],mix.inputs[1]),(em.outputs[0],mix.inputs[2]),(mix.outputs[0],out.inputs[0])]:t.links.new(a,b)
    return m
def build(name):
    global clip,frame,B,cel,z,X,U,F,A,M,ninja
    X,U,F,A,M=[],[],[],[],[]
    ninja=name.startswith('Ninja')
    src=('ninja' if ninja else 'martial')+('_run.json' if name.endswith('Run') else '_idle.json')
    clip=read(assets/src);length=len(clip['orders'])
    bone=list(struct.iter_unpack('<6f',base64.b64decode(clip['frames'])))
    assert len(bone)==length*rig['bones']
    for cel in range(12):
        z=0;frame=round(length*cel/12)%length
        B=bone[frame*rig['bones']:(frame+1)*rig['bones']]
        draw_pose()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.render.engine='CYCLES';s.cycles.samples=8;s.cycles.use_denoising=False
    s.cycles.transparent_max_bounces=24
    s.render.film_transparent=True;s.view_settings.view_transform='Standard'
    s.render.resolution_x=1920;s.render.resolution_y=1440;s.render.resolution_percentage=100
    s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA'
    s.render.image_settings.compression=80;s.render.filepath=str(folder/(name+'.png'))
    def obj(label,data):
        o=bpy.data.objects.new(label,data);s.collection.objects.link(o);return o
    cam=obj('Cel',bpy.data.cameras.new('Orthographic'))
    cam.data.type='ORTHO';cam.data.ortho_scale=1920;cam.location=(960,-720,90);s.camera=cam
    mesh=bpy.data.meshes.new('Flat ink')
    mesh.from_pydata(X,[],F)
    for c in M:mesh.materials.append(material(c))
    mesh.polygons.foreach_set('material_index',A)
    layer=mesh.uv_layers.new()
    for loop in mesh.loops:
        u,w=U[loop.vertex_index];layer.data[loop.index].uv=(u,1-w)
    obj(name,mesh)
    prefs=bpy.context.preferences.addons['cycles'].preferences
    if any(dev.type=='OPTIX' for dev in prefs.get_devices_for_type('OPTIX')):
        prefs.compute_device_type='OPTIX'
        for dev in prefs.devices:dev.use=dev.type=='OPTIX'
        s.cycles.device='GPU'
    bpy.ops.render.render(write_still=True)
targets=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for name in targets or ['Martial','Ninja','MartialRun','NinjaRun']:
    assert name in ['Martial','Ninja','MartialRun','NinjaRun']
    build(name)
