"""Build the battle enclosure from the project's ForgottenLand.blend, without saving the master.
blender --background --factory-startup ForgottenLand.blend -P export_shrine.py -- path/to/Sanctum.glb
"""
from pathlib import Path
from math import cos, sin, tau
import json
import random
import struct
import sys
import bpy
import bmesh
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

R = random.Random(4619)
points, faces, values = [], [], []
stone = (.32,.35,.36)
edge = (.55,.57,.54)
coal = (.105,.138,.169)
dark = (.17,.204,.235)
gold = (.81,.52,.183)
glow = (1.,.51,.06)


def add(verts, polys, color):
    start = len(points)
    points.extend(Vector(v) for v in verts)
    for poly in polys:
        faces.append([start+i for i in poly])
        values.append(color)


def prism(loop, bottom, top, color):
    n = len(loop)
    add([(x,y,h) for h in (bottom,top) for x,y in loop],
        [tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]+[
        (i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],color)


def slab(x,y,w,d,top,h,color,bevel=.025):
    a,b=w*.5,d*.5
    k=min(bevel,a*.44,b*.44)
    prism([(x+u,y+v) for u,v in [(-a+k,-b),(a-k,-b),(a,-b+k),(a,b-k),
        (a-k,b),(-a+k,b),(-a,b-k),(-a,-b+k)]],top-h,top,color)


def light(x,y,z,k):
    n=8
    verts=[(x+r*k*cos(i*tau/n),y+r*k*sin(i*tau/n),z+h*k) for r,h in [(.08,0),(.145,.16),(.057,.32)] for i in range(n)]
    verts.append((x,y,z+k*.55))
    sides=[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]
    add(verts,[tuple(range(7,-1,-1))]+sides+[tuple(v+8 for v in f) for f in sides]+[(16+i,16+(i+1)%8,24) for i in range(8)],glow)


def original(prefix, src=(0,0,0), dst=(0,0,0), scale=1., angle=0., scale_y=1.):
    obj=next(o for o in bpy.context.scene.objects if o.name.startswith(prefix))
    t=Matrix.Translation(dst) @ Matrix.Rotation(angle,4,'Z') @ Matrix.Diagonal(
        (scale,scale*scale_y,scale,1.)) @ Matrix.Translation(-Vector(src)) @ obj.matrix_world
    start=len(points)
    points.extend(t@v.co for v in obj.data.vertices)
    if prefix.startswith('Broken fascia'):
        # On a chipped block two neighbouring vertical cuts are in reverse
        # order. Re-sequence the short return on both lid and sole.
        for edge_pair in obj.data.edges:
            a,b=(points[start+v] for v in edge_pair.vertices)
            if abs(a.x-b.x)<1e-6 and abs(a.z-b.z)<1e-6 and .0119<abs(a.y-b.y)<.0121:
                a.y,b.y=b.y,a.y
    for f in obj.data.polygons:
        if f.area<1e-8: continue
        m=obj.data.materials[f.material_index]
        color=m.diffuse_color[:3]
        if m.name=='Worn electrum': color=gold
        if m.name in ['Dry sedge','White straw']: color=(.58,.46,.245)
        if prefix.startswith('Hero') and f.index==0 and len(f.vertices)==182:
            # The pleated cloak ends directly on its pedestal. Remove the
            # folded underside and bury the rim slightly in the stone.
            for i in f.vertices:
                points[start+i].z=dst[2]-.004
            continue
        faces.append([start+i for i in f.vertices])
        values.append(color)


def ring_point(theta,depth):
    return ((9.45+depth)*sin(theta), (5.23+depth)*cos(theta)-.19)


def course(start,end,inner,outer,z,h,n,palette,seam=.0008):
    for j in range(n):
        a=start+(end-start)*j/n+seam
        b=start+(end-start)*(j+1)/n-seam
        loop=[ring_point(t,r) for t,r in [(a,inner),(b,inner),(b,outer),(a,outer)]]
        prism(loop,z-h,z,R.choice(palette))


def make():
    # A recessed procession route through the terrace. X and Y are Godot X and -Z.
    for i in range(8):
        z=.118*(i+1)
        y=5.04+i*.425
        slab(0,y,4.48,.422,z,.47,R.choice([stone,stone,edge]))
        slab(0,y-.201,4.37,.042,z+.006,.036,edge,.004)
        for s in [-1,1]:
            slab(2.22*s,y,.28,.415,z+.115,.55,dark)
            slab(2.22*s,y,.31,.409,z+.139,.031,edge)
            slab(1.91*s,y,.04,.415,z+.009,.014,gold)
        if i%5==0:
            for s in [-1,1]:
                x=s*2.27
                for w,d,top,h,c in [(.66,.62,.31,.69,coal),(.46,.48,1.03,.76,dark),
                                     (.61,.58,1.1,.09,edge),(.53,.52,1.16,.068,gold),
                                     (.37,.36,1.33,.18,coal)]:
                    slab(x,y,w,d,z+top,h,c)
                light(x,y,z+1.315,.88)
    # Successive rings wrap from the rear steps around the flanks into the near foreground.
    for s in [-1,1]:
        for j in range(5):
            d=.47*j
            top=.088+j*.155
            a=.253-.010*j
            start,end=sorted([s*a,s*(2.42+j*.047)])
            course(start,end,d,d+.466,top,.6,24,[stone,dark,stone,stone])
            course(start,end,d-.013,d+.056,top+.014,.054,48,[edge,stone],.0015)
            if j in [1,4]:
                course(start,end,d+.149,d+.182,top+.007,.009,35,[gold],.0015)
        start,end=sorted([s*.25,s*2.85])
        course(start,end,2.35,4.38,.68,1.95,27,[dark,coal])
        course(start,end,2.47,2.92,1.01,.5,23,[stone,dark])
        course(start,end,2.41,2.97,1.09,.095,23,[edge],.0015)
        # Broken relief blocks, lanterns, and fallen voussoirs on the perimeter.
        for j in range(8):
            x,y=ring_point(s*(.365+j*.29),2.58)
            h=R.uniform(.35,1.32)
            slab(x,y,.96,.85,1.1+h,h+.06,dark,.085)
            slab(x,y,1.03,.94,1.17+h,.08,stone,.06)
            slab(x,y,.62,.52,1.28+h,.13,coal)
            if j%2==0: light(x,y,1.273+h,1.2)
        for i in range(58):
            t=R.uniform(.28,2.53)*s
            off=.3+R.uniform(0.,1.6)
            x,y=ring_point(t,off)
            radius=R.uniform(.035,.18)
            h=.09+radius+.155*int(off/.47)
            slab(x,y,radius*2,radius*1.4,h,.82,R.choice([coal,stone,dark]),radius*.52)
    # Match the original procession's monument pair, bridge and flags to the battle camera.
    slab(0,9.22,4.68,1.99,.943,2.35,dark)
    for i in range(7):
        slab((i-3)*.664,9.26,.655,2.01,.979,.058,stone)
    for x,y,size,angle in [(-5.26,6.44,.292,-.37),(5.30,6.61,.274,-1.22)]:
        for obj in ['Hero 01','Reliquary 01']:
            original(obj,(-11.1,16.6,-1.15),(x,y,1.11),size,angle)
    original('The broken crossing',(0,34,3.),(-2.1,15,-4.4),.72)
    original('Far arcade',(0,23,-2.6),(-3,14,-3.2),.81)
    original('Ashen citadels',(0,55,0),(0,27,-11.1),.70)
    original('Floating masonry',(0,34,7),(0,17,-4.8),.64)
    original('Ascent   /',(7.63,5.73,-.02),(6.05,8.72,.68),.78)
    original('Wind signs',(7.63,5.73,-.02),(6.05,8.72,.68),.78)
    # Edge pieces frame the playable space without placing props in anyone's path.
    for s in [-1,1]:
        for j,(theta,scale) in enumerate([(.90,.8),(1.28,.46),(2.20,.66),(2.51,.51)]):
            x,y=ring_point(s*theta,1.34)
            original('Milestone.004',(11.65,4.08,0),(x,y,.38),scale,-s*.24)
        x,y=ring_point(s*.49,1.47)
        original('Milestone.003',(10.55,4.1,0),(x,y,.49),.91)
    original('Near rocks',(0,-8.44,0),(0,-5.45,.05),.91,0,.82)
    original('Shingle',(0,0,0),(0,0,-.01),.86,0,.96)
    original('Broken fascia    -1',(0,-6.16,0),(0,-5.12,-.024),.85)
    slab(0,0,22.55,10.19,-.015,2.4,coal)
    # A thin, inset circular eclipse behind the stonework. Reserve cyan for its shader.
    for i in range(112):
        a,b=i*tau/112,(i+1)*tau/112
        add([(0,9.46,2.37),(1.166*cos(a),9.46,2.37+1.166*sin(a)),(1.166*cos(b),9.46,2.37+1.166*sin(b))],[(0,1,2)],(.0,.994,1.))
    # Deep backing covers the short gap behind each statue.
    for side in [-1,1]:
        slab(side*6.15,7.81,5.65,3.12,.81,2.13,dark)
        for j in range(4):
            x=side*(4.51+j*1.17)
            slab(x,6.52,1.15,1.5,.914,.23,stone)
    # Broken ceremonial rings frame the entrance. Each wedge has thickness in depth.
    for r,w,depth in [(1.27,.11,.19),(1.45,.022,.082),(1.17,.019,.044)]:
        for i in range(96):
            if r>1.2 and i in (0,1,2,17,18,19,45,46,64,65,86,87): continue
            a=i*tau/96
            b=(i+.966)*tau/96
            verts=[(rad*cos(t),9.21+offset,2.37+rad*sin(t))
                   for offset in [-depth,depth] for rad,t in [(r,a),(r+w,a),(r+w,b),(r,b)]]
            add(verts,[(0,1,2,3),(4,7,6,5),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)],
                glow if r<1.2 else (gold if i%3==0 or w<.1 else dark))
    for s in [-1,1]:
        slab(.971*s,9.2,.6,.9,1.43,.46,dark)
        slab(.971*s,9.2,.67,1.,1.52,.105,gold)


def fit_joints(bm):
    """Seat touching meshes by a few millimetres, keeping each stone rigid.

    The source scene is a kit of disconnected solids. In particular the arcade
    voussoirs, stairs and city spires have coincident end caps at their joints.
    Separate exposed overlays and seat opposing caps just inside the adjoining
    block. Work on the export mesh only, in metres after instance scaling.
    """
    bm.verts.index_update()
    parts = {}
    for root in bm.verts:
        if root in parts:
            continue
        stack, block = [root], []
        while stack:
            v=stack.pop()
            if v in parts:
                continue
            parts[v]=block
            block.append(v)
            stack.extend(e.other_vert(v) for e in v.link_edges)
    bm.faces.ensure_lookup_table()
    bm.faces.index_update()
    bm.normal_update()
    for step in range(24):
        tree=BVHTree.FromBMesh(bm)
        joints={}
        for face in bm.faces:
            n=face.normal
            center=face.calc_center_median()
            block=parts[face.verts[0]]
            samples=[center]+[center.lerp(v.co,.6) for v in face.verts]
            for p in samples:
                for _,_,idx,_ in tree.find_nearest_range(p,.0011):
                    other=bm.faces[idx]
                    dest=parts[other.verts[0]]
                    if block is dest or abs(n.dot(other.normal))<.999:
                        continue
                    # Exclude neighbouring edges that have no common surface.
                    if any((e.link_loop_next.vert.co-e.vert.co).cross(p-e.vert.co).dot(other.normal)<-1e-8
                           for e in other.loops):
                        continue
                    left,right=face,other
                    if (len(block),block[0].index)>(len(dest),dest[0].index):
                        left,right=right,left
                    key=parts[left.verts[0]][0]
                    joint=(key.index,parts[right.verts[0]][0].index,
                           tuple(round(c,2) for c in left.normal))
                    joints[joint]=left,right,key,p
        if not joints:
            return
        shifts={}
        for left,right,key,p in sorted(joints.values(),key=lambda j:-j[2].index):
            n=left.normal
            offset=shifts.setdefault(key,Vector())
            peer=parts[right.verts[0]][0]
            delta=offset-shifts.get(peer,Vector())
            gap=(p-right.verts[0].co).dot(right.normal)*n.dot(right.normal)-(p-left.verts[0].co).dot(n)+delta.dot(n)
            if abs(gap)<.0015:
                # Vary the seat by block and pass to avoid pushing a row of
                # identical neighbours through the same plane on each pass.
                span=.0028+((key.index*7+step*5)%13)*.0003
                offset+=n*((span if gap>=0 or n.dot(right.normal)<0 else -span)-gap)
        print('Fitting',len(joints),'masonry joints')
        for key,offset in shifts.items():
            for v in parts[key]:
                v.co+=offset
    raise ValueError("Unresolved coplanar stonework")


def export(path):
    make()
    src=bpy.data.meshes.new('Shrine')
    src.from_pydata(points,[],faces)
    src.update()
    src.validate()
    assert len(src.polygons)==len(values)
    attr=src.attributes.new('paint','INT','FACE')
    attr.data.foreach_set('value',list(range(len(values))))
    bm=bmesh.new()
    bm.from_mesh(src)
    bmesh.ops.triangulate(bm,faces=bm.faces[:])
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_area()<1e-7],context='FACES')
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context="VERTS")
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    fit_joints(bm)
    tree=BVHTree.FromBMesh(bm)
    bm.to_mesh(src)
    bm.free()
    src.update()
    colors=src.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
    ids=src.attributes['paint'].data
    tones=[]
    key=Vector((.53,1.,1.58)).normalized()
    for p in src.polygons:
        color=values[ids[p.index].value]
        normal=p.normal
        pos=p.center+normal*.018
        # Cone visibility in actual level geometry. Gold emissive tips use a reserved hue.
        horizon=[Vector((cos(a)*.85,sin(a)*.85,.55)) for a in (0,1.57,3.14,4.71)]
        hits=sum(tree.ray_cast(pos,v,1.14)[0] is not None for v in horizon if v.dot(normal)>-.02)
        sun=tree.ray_cast(pos,key,14.)[0] is None
        shade=(.57+.43*sun)*(1.-hits*.115)
        for i in p.vertices:
            rgb=color if color in (glow,(.0,.994,1.)) else tuple(min(1.,ch*shade) for ch in color)
            tones.extend((*rgb,1.))
    colors.data.foreach_set('color',tones)
    src.attributes.remove(src.attributes['paint'])
    mat=bpy.data.materials.new('MemoryStone')
    src.materials.append(mat)
    obj=bpy.data.objects.new('Sanctum',src)
    bpy.context.scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_format='GLB',
        export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=False,
        export_cameras=False,export_lights=False,export_animations=False,export_yup=True)
    with path.open('rb') as f:
        magic,version,size,n,chunk=struct.unpack('<4sIII4s',f.read(20))
        data=json.loads(f.read(n))
    assert len(data['meshes'])==1
    assert 'COLOR_0' in data['meshes'][0]['primitives'][0]['attributes']
    print('SHRINE',len(src.polygons),'triangles',size,'bytes')


if __name__=='__main__':
    path=Path(sys.argv[sys.argv.index('--')+1]).resolve()
    if not bpy.app.background or path.exists() or path.suffix!='.glb':
        raise ValueError('Choose a new .glb output outside the source directory')
    export(path)
