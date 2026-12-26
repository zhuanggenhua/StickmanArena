"""The Forgotten Land / stage 01. Blender 4.4 background build."""
import bpy, random, math, os, sys
from math import *
from mathutils import Vector,Matrix,Euler
from pathlib import Path
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root))
from sculpt import sculpt
def include(file): exec(compile((root/(file+'.py')).read_text(encoding='utf-8-sig'), file,'exec'),globals())
random.seed(1415)
R=random.uniform
pick=random.choice
V=Vector
def tr(x=0,y=0,z=0):return Matrix.Translation((x,y,z))
def rot(x=0,y=0,z=0):return Euler((x,y,z)).to_matrix().to_4x4()
def scale(s):return Matrix.Diagonal((s,s,s,1.))
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene; S.name='遗忘之地  /  序幕'
S.render.engine='CYCLES'; S.cycles.samples=16
S.cycles.max_bounces=3; S.cycles.diffuse_bounces=2; S.cycles.glossy_bounces=1
S.cycles.use_denoising=True; S.cycles.sample_clamp_indirect=2.5
S.render.resolution_x=1920; S.render.resolution_y=1080; S.render.resolution_percentage=100
S.render.image_settings.file_format='PNG'
S.view_settings.view_transform='AgX'
S.view_settings.look='AgX - Medium High Contrast'
S.view_settings.exposure=0.22
S.render.film_transparent=False
S.world=bpy.data.worlds.new('Overcast'); S.world.use_nodes=True
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.218,.307,.42,1)
def group(name):
    global G
    G=bpy.data.collections.new(name); S.collection.children.link(G)
    return G
def obj(name,data):
    o=bpy.data.objects.new(name,data); G.objects.link(o);return o
group('00  |  Light & lenses')
def sun(loc,en,ang,col):
    d=bpy.data.lights.new('Sun',type='SUN')
    d.energy=en; d.angle=ang;d.color=col
    o=obj('Pearl light',d);o.location=loc;o.rotation_euler=(-V(loc)).to_track_quat('-Z','Y').to_euler()
sun((11,6,8),7.14,.083,(1,.848,.623))
def camera(name,p,t,lens):
    d=bpy.data.cameras.new(name);d.lens=lens;d.clip_end=900;d.passepartout_alpha=1
    o=obj(name,d);o.location=p;o.rotation_euler=(V(t)-V(p)).to_track_quat('-Z','Y').to_euler()
    return o
main=camera('01   Arrival  |  序幕',(0,-26,5.36),(0,0,2.60),43)
S.camera=main
detail=camera('02   Contact  |  初见',(-6.8,-7.68,1.50),(-1.26,.24,1.26),33)
route=camera('03   Fork  |  岔路',(1,-24,18),(10.05,-.62,.12),32)
detail.data.dof.use_dof=True
detail.data.dof.focus_distance=10.3
detail.data.dof.aperture_fstop=1.7
def startmat(name,col):
    global N,L,out
    m=bpy.data.materials.new(name); m.use_nodes=True; m.diffuse_color=(*col,1)
    N=m.node_tree.nodes;N.clear();L=m.node_tree.links
    out=node('ShaderNodeOutputMaterial',1180,180)
    return m
def node(t,x,y):
    n=N.new(t);n.location=(x,y);return n
def bind(sock,source):
    if isinstance(source,bpy.types.NodeSocket): L.new(source,sock)
    else:sock.default_value=source
def mathn(op,a,b,x,y):
    n=node('ShaderNodeMath',x,y);n.operation=op;bind(n.inputs[0],a);bind(n.inputs[1],b);return n.outputs[0]
def mapn(a,mi,ma,v,w,x,y):
    n=node('ShaderNodeMapRange',x,y)
    for i,z in enumerate([a,mi,ma,v,w]):bind(n.inputs[i],z)
    n.clamp=True
    return n.outputs[0]
def mix(f,a,b,x,y,typ='MIX'):
    n=node('ShaderNodeMixRGB',x,y);n.blend_type=typ
    for i,v in enumerate([f,a,b]):bind(n.inputs[i],v)
    return n.outputs[0]
def noise(v,s,d,r,x,y):
    n=node('ShaderNodeTexNoise',x,y);bind(n.inputs[0],v)
    n.inputs['Scale'].default_value=s;n.inputs['Detail'].default_value=d;n.inputs['Roughness'].default_value=r
    return n.outputs[0]
def air(m,sf,pos):
    xyz=node('ShaderNodeSeparateXYZ',-990,-550);bind(xyz.inputs[0],pos)
    X,Y,Z=xyz.outputs[:]
    a=mapn(Y,6,89,0,1,-730,-530)
    f=mathn('POWER',a,1.14,-520,-570)
    b=mapn(Z,-1,-14,0,.72,-720,-810)
    c=mapn(Y,6,26,0,1,-460,-910)
    k=mathn('MULTIPLY',b,c,-235,-694)
    ff=mathn('ADD',f,k,0,-602)
    deep=mapn(Z,-3,-17,0,.998,-216,-1602)
    ff=mathn('MAXIMUM',ff,deep,46,-1610)
    ff=mathn('MINIMUM',ff,.994,180,-600)
    cam= node('ShaderNodeLightPath',200,-945)
    ff=mathn('MULTIPLY',ff,cam.outputs[0],415,-650)
    lit=mapn(X,-20,21,0,1,-10,-370)
    color=mix(lit,(.34,.57,.73,1),(1.47,1.39,1.23,1),258,-355)
    # Warm reflected horizon behind the player
    halo=mathn('SUBTRACT',X,5,-109,-1280)
    halo=mathn('ABSOLUTE',halo,0,140,-1260)
    halo=mapn(halo,0,13,.71,0,375,-1280)
    color=mix(halo,color,(2.32,1.95,1.39,1),638,-910)
    em=node('ShaderNodeEmission',572,-210);bind(em.inputs[0],color)
    mx=node('ShaderNodeMixShader',945,90);bind(mx.inputs[0],ff);bind(mx.inputs[1],sf);bind(mx.inputs[2],em.outputs[0])
    bind(out.inputs[0],mx.outputs[0])
def stone(name,col,rough=.75,metal=0,fog=True,grain=1):
    m=startmat(name,col);pos=node('ShaderNodeNewGeometry',-1400,120).outputs[0]
    sh=node('ShaderNodeBsdfPrincipled',535,395);sh.inputs['Metallic'].default_value=metal;sh.inputs['Roughness'].default_value=rough
    if grain:
        a=noise(pos,.82,5,.68,-1100,455);b=noise(pos,12.6,3,.76,-1100,140)
        n=mathn('MULTIPLY_ADD',a,1.55,-827,410)
        n.node.inputs[2].default_value=-.60
        n=mathn('ADD',n,b,-588,412)
        u=mapn(n,.25,1.08,0,1,-384,436)
        bind(sh.inputs[0],mix(u,(*(z*.53 for z in col),1),(*(z*1.22 for z in col),1),85,428))
        bump=node('ShaderNodeBump',118,125);bump.inputs['Strength'].default_value=.45*grain;bump.inputs['Distance'].default_value=.031; bind(bump.inputs['Height'],b);bind(sh.inputs['Normal'],bump.outputs[0])
    else: bind(sh.inputs[0],(*col,1))
    if fog:air(m,sh.outputs[0],pos)
    else:bind(out.inputs[0],sh.outputs[0])
    return m
def glow(name,col,strength=1):
    m=startmat(name,col);n=node('ShaderNodeEmission',820,250);bind(n.inputs[0],(*col,1));bind(n.inputs[1],strength);bind(out.inputs[0],n.outputs[0]);return m
def shade(c,mul):return tuple(x*mul for x in c)
basalt=(.137,.178,.201)
granite=(.365,.399,.4)
ivory=(.60,.61,.562)
D=stone('Whale slate',basalt)
B=stone('Cornice',shade(basalt,1.46))
C=stone('Salt marble',granite)
W=stone('Old shell',ivory)
A=stone('Clouded alabaster',(.735,.713,.639))
E=stone('Shadow joints',(.042,.054,.067))
M=stone('Worn electrum',(.43,.305,.15),.38,.58)
F=stone('Distant ash',(.198,.236,.257),grain=0)
tile=[stone('Paving %02d'%i,shade((.293,.313,.315),.76+i*.074),.49,fog=False) for i in range(6)]
red=stone('Cinnabar',(1.0,.009,.014),.62,0,False,.22)
red2=stone('Oxblood',(.31,.004,.013),.63,0,False,.15)
gold=glow('Sun motes',(1,.746,.35),4)
frost=glow('Salt motes',(.99,1,.99),2.45)
# All primitives batch locally within named edit groups.
frame=Matrix.Identity(4)
def reset(matx=None):
    global frame,vs,fs,ids,ms
    vs=[];fs=[];ids=[];ms=[];frame=matx if matx is not None else Matrix.Identity(4)
reset()
def add(v,f,m,tf=None):
    if m not in ms:ms.append(m)
    idx=ms.index(m);a=len(vs)
    t=frame if tf is None else frame@tf
    vs.extend(tuple(t@V(p)) for p in v)
    fs.extend(tuple(i+a for i in face) for face in f); ids.extend([idx]*len(f))
def done(name,bevel=0,sm=False):
    if not fs:reset();return
    me=bpy.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update()
    for m in ms:me.materials.append(m)
    me.polygons.foreach_set("material_index",ids)
    if sm:me.polygons.foreach_set("use_smooth",[True]*len(fs))
    o=obj(name,me)
    if bevel:
        q=o.modifiers.new('Honed edges','BEVEL');q.width=bevel;q.segments=2;q.limit_method='ANGLE';q.angle_limit=.48;q.harden_normals=True
    reset();return o
def prism(r,z0,z1,m,tf=None):
    n=len(r)
    add([(x,y,z) for z in (z0,z1) for x,y in r],[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],m,tf)
def box(x,y,z,a,b,h,m,tf=None):
    prism([(x-a/2,y-b/2),(x+a/2,y-b/2),(x+a/2,y+b/2),(x-a/2,y+b/2)],z-h/2,z+h/2,m,tf)
def pole(p,q,r,m,s=None,n=10):
    if s is None:s=r
    a=V(p);v=V(q)-a
    t=tr(*a)@v.to_track_quat('Z','Y').to_matrix().to_4x4()
    verts=[(w*cos(i*tau/n),w*sin(i*tau/n),z) for z,w in ((0,r),(v.length,s)) for i in range(n)]
    add(verts,[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],m,t)
def orb(p,r,m,zs=1,n=16):
    b=n//2
    v=[(r*sin(pi*j/b)*cos(i*tau/n),r*sin(pi*j/b)*sin(i*tau/n),zs*r*cos(pi*j/b)) for j in range(b+1) for i in range(n)]
    f=[(a,a+n,a+n+1 if i<n-1 else a+1,a+1 if i<n-1 else a-n+1) for j in range(b) for i in range(n) for a in [j*n+i]]
    add(v,f,m,tr(*p))
def chip(x,y,z,w,m,k=.63):
    a=R(.48,.89);n=5
    vv=[(w*t*cos(i*tau/n),w*t*k*sin(i*tau/n),w*h) for t,h in ((1,-.3),(a,.37)) for i in range(n)]
    ff=[tuple(range(4,-1,-1)),tuple(range(5,10))]+[(i,(i+1)%5,(i+1)%5+5,i+5) for i in range(n)]
    add(vv,ff,m,tr(x,y,z)@rot(R(-1.5,1.5),R(-1.4,1.4),R(-3,3)))
include('world')
include('walk')
include('finish')

