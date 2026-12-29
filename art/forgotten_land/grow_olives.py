"""Generate olives for the shrine and the tree viewer. Run in Blender 5.3, see tools/court/grove/README.md."""
import hashlib
import math
from pathlib import Path
import sys

import bpy
import numpy as np
from mathutils import Vector

# Local Z is up. Each ellipsoid is a region to grow INTO, not a visible mesh.
# Trunk anchors, directional bias, and uneven light pockets shape each habit.
HABITS = [
    ([(0,0,0),(-.21,.03,.55),(-.17,.07,.91)], .02,
     [(-.83,0,2.53,.95,.91,.76),(.86,.08,2.6,1.02,.91,.76),
      (.06,.12,3.26,1.17,.94,.92),(.1,-.53,2.55,.76,.6,.59)]),
    ([(0,0,0),(.08,.04,.63),(.44,.08,1.16)], .32,
     [(-.34,.06,1.96,.65,.6,.5),(.69,0,2.76,1.23,.85,.71),
      (1.81,.08,2.46,.93,.64,.59),(1.09,-.47,2.05,.76,.46,.43)]),
    ([(0,0,0),(-.06,0,.42),(-.09,.01,.79)], -.03,
     [(-1.3,.15,2.4,.88,.72,.76),(-.7,-.22,3.26,.69,.67,1.03),
      (.86,.09,2.59,.87,.87,.92),(1.36,-.21,2.23,.67,.56,.47)]),
    ([(0,0,0),(.06,0,.83),(-.09,.05,1.43)], .0,
     [(-.58,.11,2.81,.61,.64,.82),(.47,.03,3.3,.78,.66,.91),
      (-.23,.1,4.14,.67,.61,.72),(-.05,-.4,3.5,.42,.41,.65)]),
    ([(0,0,0),(-.17,.02,.45),(-.26,0,.84)], -.15,
     [(-1.38,.08,1.87,.83,.75,.61),(-.76,-.23,2.55,.99,.72,.62),
      (.39,.06,2.23,.69,.65,.69),(1.25,.04,1.65,.66,.57,.49)]),
    ([(0,0,0),(.11,0,.74),(.02,-.04,1.45)], .0,
     [(-1.39,.12,2.74,.87,.71,.45),(-.62,-.1,3.02,1.07,.98,.59),
      (.49,.03,3.17,.99,.9,.56),(1.41,.03,2.76,.87,.68,.49)]),
    ([(0,0,0),(-.05,0,.66),(-.32,0,1.06),(-.49,.08,1.39)], -.19,
     [(-1.61,.09,2.24,.81,.61,.62),(-.91,.12,3.12,.89,.66,.74),
      (.38,0,2.51,.56,.58,.51),(-.17,.01,3.49,.57,.46,.63)]),
    ([(0,0,0),(.05,.06,.39),(.02,.04,.69)], .01,
     [(-.73,.07,1.58,.69,.63,.62),(.65,.1,1.49,.74,.64,.63),
      (.08,.1,2.14,.72,.65,.64),(.06,-.48,1.64,.74,.45,.42)])
]
SEEDS = (17, 43, 89)
OUT = Path(__file__).resolve().parents[2] / 'tools/court/grove'


def grow(index, number):
    """Space colonization (Runions et al. 2007), with a short guided trunk."""
    rng = np.random.default_rng(number + 1009 * index)
    anchors, wind, regions = HABITS[index]
    targets = []
    for region in regions:
        center = np.array(region[:3]) + rng.uniform(-.135,.135,3)
        radii = np.array(region[3:]) * rng.uniform(.91,1.09,3)
        n = int(79 * np.prod(radii) ** .5)
        rays = rng.normal(size=(n,3))
        rays /= np.linalg.norm(rays,axis=1)[:,None]
        targets.extend(center + rays*radii*rng.random((n,1))**(1/3))
    attractors = np.array(targets)
    nodes = [np.array(p,dtype=float) for p in anchors]
    parents = list(range(-1,len(nodes)-1))
    # Establish two competing leaders below the crown instead of relying on
    # random splits at the top of a single straight trunk.
    if index == 0:
        nodes.extend(np.array(p) for p in [
            (-.46,.02,1.19),(.04,-.07,1.21),(-.63,.08,1.68),(.32,.02,1.51)])
        parents.extend([2,2,3,4])
        first = 5
    elif index == 2:
        nodes.extend(np.array(p) for p in [
            (-.28,.04,1.21),(.25,-.08,1.065),(-.32,.13,1.47),(.56,-.16,1.26)])
        parents.extend([2,2,3,4])
        first = 5
    else:
        first = len(nodes)-1
    step = .19 if index != 7 else .148
    for _ in range(42):
        # Each live point influences only the nearest growing node.
        delta = attractors[:,None,:]-np.asarray(nodes[first:])
        distances = np.linalg.norm(delta,axis=2)
        nearest = distances.argmin(axis=1)
        gaps = distances[np.arange(len(nearest)),nearest]
        keep = gaps > step*1.43
        active = keep & (gaps < 3.45)
        if not active.any():
            break
        old_count = len(nodes)
        for local in np.unique(nearest[active]):
            k = local+first
            mask = active & (nearest==local)
            direction = (delta[mask,local]/gaps[mask,None]).mean(axis=0)
            heading = nodes[k]-nodes[parents[k]]
            direction += .19*heading/np.linalg.norm(heading)
            direction += np.array([wind*.32,0,.049])+rng.normal(0,.046,3)
            pos = nodes[k]+step*direction/np.linalg.norm(direction)
            if np.min(np.linalg.norm(np.asarray(nodes)-pos,axis=1)) < step*.53:
                continue
            nodes.append(pos)
            parents.append(int(k))
        if len(nodes)==old_count:
            break
        attractors = attractors[keep]
    children = [[] for _ in nodes]
    for i in range(1,len(nodes)):
        children[parents[i]].append(i)
    # Pipe model. Smooth paths after growth, keeping branch junctions connected.
    size = np.zeros(len(nodes))
    for i in reversed(range(len(nodes))):
        size[i] = .017 + sum(size[j]**2.25 for j in children[i])**(1/2.25) if children[i] else .013
    size *= (.215 if index==0 else .17 if index!=7 else .112)/size[0]
    size[0] *= 1.44
    size[1] *= 1.08
    for _ in range(2):
        old = nodes.copy()
        for i in range(first,len(nodes)):
            if children[i]:
                end = max(children[i],key=lambda j:size[j])
                nodes[i] = .56*old[i] + .22*(old[parents[i]]+old[end])
    tips = [i for i,s in enumerate(children) if not s]
    assert len(tips)>12 and all(i>p for i,p in enumerate(parents))
    # Spread the crown of low-forking trees along the light, leaving the
    # main branch junctions exposed. Move the wood and the foliage together.
    if index in (1,2,6):
        for p in nodes:
            t = np.clip((p[2]-.91)/1.06,0.,1.)
            p[2] += (.33 if index==2 else .21)*t*t*(3.-2.*t)*(3.04-p[2])
    return [Vector(p) for p in nodes],parents,size,tips,rng


class Geometry:
    def __init__(self):
        self.vertices, self.colors, self.faces = [], [], []

    def add(self,p,color):
        self.vertices.append(p)
        self.colors.append(color)

    def trunk(self,a,b,r,s,up,phase):
        # Fluted, slightly twisting trunk. Both end rings meet the next
        # segment before it splits into competing branches.
        axis = (b-a).normalized()
        u = (up-axis*up.dot(axis)).normalized()
        v = axis.cross(u)
        n = 24
        base = len(self.vertices)
        for j in range(6):
            t = j/5.
            center = a.lerp(b,t)+axis*(t-.5)*.6*r
            center += (u*math.sin(phase)+v*.69)*math.sin(t*math.pi)*r*.29
            radius = r*(1-t)+s*t
            for i in range(n):
                ang = math.tau*i/n
                theta = ang+.67*center.z+.15*math.sin(center.z*4.+ang)
                normal = u*math.cos(theta)+v*math.sin(theta)
                ridge = .095*math.sin(ang*3.+.6*center.z)+.115*math.cos(ang*7.+center.z)
                gap = max(0.,math.cos(ang*5.-.7*center.z))**5
                light = .48+.19*normal.x+.12*normal.y+1.22*ridge-.25*gap
                self.add(center+normal*radius*(1.+ridge-.17*gap),(.11+.15*light,.06+.11*light,.047+.068*light,1.))
                if j>0:
                    k = base+(j-1)*n
                    self.faces.append((k+i,k+(i+1)%n,k+n+(i+1)%n,k+n+i))
        self.faces.extend([tuple(range(base+n-1,base-1,-1)),tuple(range(base+5*n,base+6*n))])
        return u

    def tube(self,a,b,r,s,up):
        axis = (b-a).normalized()
        u = (up-axis*up.dot(axis)).normalized()
        if u.length < .01:
            u = axis.orthogonal().normalized()
        v = axis.cross(u)
        base = len(self.vertices)
        n = 8 if r>.061 else 5
        for p,width in [(a-axis*r*.38,r),(b+axis*s*.48,s)]:
            for i in range(n):
                angle = math.tau*i/n
                normal = u*math.cos(angle)+v*math.sin(angle)
                t = .52+.28*normal.x+.13*normal.y+.08*math.sin(angle*3)
                self.add(p+normal*width*(1.+.11*math.cos(3*angle)),(.11+.15*t,.06+.11*t,.047+.068*t,1.))
        for i in range(n):
            k = (i+1)%n
            self.faces.append((base+i,base+k,base+k+n,base+i+n))
        self.faces.extend([tuple(range(base+n-1,base-1,-1)),tuple(range(base+n,base+2*n))])
        return u

    def crown(self,ends,rng,small=False):
        # Extract one surface from the density of the whole tree. Adjacent
        # shoots share a sunlit plane while gaps survive between leaders.
        tips = np.asarray(ends)
        scale = .8 if small else 1.
        pitch = .126*scale
        low = tips.min(axis=0)-1.4*scale
        dims = np.ceil((tips.max(axis=0)-low+1.4*scale)/pitch).astype(int)
        x,y,z = np.ogrid[tuple(slice(0,n) for n in dims)]
        density = np.zeros(dims)
        for a,b,c in (tips-low)/pitch:
            # Tilt the outer sprays slightly in the same direction.
            d = ((x-a-.24*(z-c))/2.62)**2+((y-b)/2.11)**2+((z-c)/1.82)**2
            density += np.exp(-d)*rng.uniform(.86,1.17)
        # Separate neighbouring fans along the thin, lower edges. Keep
        # overlapping tips connected and let the fork show below them.
        density -= .682
        inside = density>0
        # Surface nets. Place one vertex per intersected cell at the mean
        # edge crossing and join the four cells around each crossed edge.
        cells = {}
        crossings = []
        for axis in range(3):
            edges = np.argwhere(np.diff(inside,axis=axis))
            u,v = np.roll(np.eye(3,dtype=int),-axis,axis=0)[1:]
            for ijk in edges:
                other = ijk.copy()
                other[axis] += 1
                a,b = density[tuple(ijk)],density[tuple(other)]
                hit = ijk.astype(float)
                hit[axis] += a/(a-b)
                ring = [tuple(p) for p in (ijk,ijk-u,ijk-u-v,ijk-v)]
                for cell in ring:
                    cells.setdefault(cell,[]).append(hit)
                crossings.append(ring if a>0 else ring[::-1])
        lookup = {cell:i for i,cell in enumerate(cells)}
        faces = np.array([[lookup[p] for p in ring] for ring in crossings])
        pos = np.array([np.mean(hits,axis=0) for hits in cells.values()])
        i,j = faces.ravel(),np.roll(faces,-1,axis=1).ravel()
        lengths = np.bincount(i)[:,None]
        for _ in range(3):
            summed = np.zeros_like(pos)
            np.add.at(summed,i,pos[j])
            pos = .4*pos+.6*summed/lengths
        pos = low+pitch*pos
        pos += rng.uniform(-.022,.022,pos.shape)*scale
        quads = pos[faces]
        area = np.cross(quads[:,2]-quads[:,0],quads[:,3]-quads[:,1])
        normals = np.zeros_like(pos)
        np.add.at(normals,i,np.repeat(area,4,axis=0))
        normals /= np.maximum(np.linalg.norm(normals,axis=1)[:,None],1e-8)
        height = (pos[:,2]-pos[:,2].min())/np.ptp(pos[:,2])
        # Sample a wider neighbourhood for leaf cover, independent of the
        # isosurface threshold. Red stores branch exposure for both renderers.
        support = np.zeros(len(pos))
        for tip in tips:
            delta = (pos-tip)/scale
            support += np.exp(-np.sum((delta/[.57,.49,.42])**2,axis=1))
        exposure = np.clip((2.18-support)/1.24,0.,1.)
        tone = .155+.55*height+.145*normals[:,2]+.046*normals[:,0]+.03*normals[:,1]
        def pigment(t,thin):
            x = min(1.,max(.0,t))
            return (.08+.72*thin,.128+.28*x,.117+.072*x,1.)
        for p,t,thin in zip(pos,tone,exposure):
            self.add(Vector(p),pigment(t,thin))
        self.faces.extend(map(tuple,faces.tolist()))
        # Short, overlapping lanceolate leaves follow the surface. Avoid
        # radial spikes and repeating rings around individual branch tips.
        weights = np.bincount(i,np.repeat(np.linalg.norm(area,axis=1),4))*.25
        count = int(np.clip(weights.sum()*23,500,1260))
        for anchor in rng.choice(len(pos),min(count,len(pos)),replace=False,p=weights/weights.sum()):
            angle = rng.uniform(0,math.tau)
            start = self.vertices[anchor]
            n = Vector(normals[anchor])
            side = n.orthogonal().normalized()
            side = side*math.cos(angle)+n.cross(side)*math.sin(angle)
            slope = Vector((.29,.04,.32))+n*.85
            light = tone[anchor]+rng.uniform(-.125,.17)
            for sign in (-1,1):
                direction = (slope+side*sign*.58).normalized()
                # Keep leaf blades out of the tangent plane even on the
                # shaded underside where the upward bend opposes the normal.
                if direction.dot(n)<.59:
                    direction = (direction+n*.43).normalized()
                size = rng.uniform(.078,.174)*scale
                width = direction.cross(n+side*.27).normalized()*(size*.25)
                mid = start+direction*size*.53
                j = len(self.vertices)
                for p in (mid+width,start+direction*size,mid-width):
                    self.add(p,pigment(light+.09,0.))
                self.faces.append((anchor,j,j+1,j+2))

    def emit(self,name):
        m = bpy.data.meshes.new(name)
        m.from_pydata(self.vertices,[],self.faces)
        m.update()
        assert not m.validate() and len(m.polygons)==len(self.faces)
        c = m.color_attributes.new(name="Color",type="BYTE_COLOR",domain="POINT")
        c.data.foreach_set("color",np.asarray(self.colors,dtype=np.float32).ravel())
        obj = bpy.data.objects.new(name,m)
        bpy.context.scene.collection.objects.link(obj)
        obj.select_set(True)
        return len(m.loop_triangles)


def generate(index,number):
    pts,parents,radii,tips,rng = grow(index,number)
    bark, foliage = Geometry(),Geometry()
    frames = [Vector((0,1,0))]
    for i in range(1,len(pts)):
        parent = parents[i]
        width = max(radii[i],.008)
        start = min(radii[parent],width*1.55)
        if i<=2 or (index in (0,2) and i<=6):
            frames.append(bark.trunk(pts[parent],pts[i],start,width,frames[parent],i+index+number))
        else:
            frames.append(bark.tube(pts[parent],pts[i],start,width,frames[parent]))
    root_rng = np.random.default_rng(29*number+index)
    for i in range(6):
        a = i*math.tau/6.+root_rng.uniform(-.27,.27)
        d = Vector((math.cos(a),math.sin(a),0))
        root = radii[0]
        knee = d*root*1.04 + Vector((0,0,.025))
        top = pts[0].lerp(pts[1],root_rng.uniform(.36,.88))
        bark.tube(top,knee,root*.48,root*.29,Vector((0,0,1)))
        bark.tube(knee,d*root*root_rng.uniform(1.36,2.04)+Vector((0,0,-.055)),
                  root*.29,.009,Vector((0,0,1)))
    foliage.crown([pts[i] for i in tips],rng,index==7)
    return bark,foliage


def bake(index,number):
    bark,foliage = generate(index,number)
    name = f"Olive_{index}_{number}_"
    count = bark.emit(name+"wood")+foliage.emit(name+"leaf")
    return count


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    args = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    seeds = tuple(map(int,args)) if args else SEEDS
    if not seeds or len(set(seeds))!=len(seeds) or any(not 0<=s<=999999 for s in seeds):
        raise ValueError('Use unique seeds in 0..999999')
    signatures = set()
    for index in range(len(HABITS)):
        for number in seeds:
            points = grow(index,number)[0]
            digest = hashlib.sha256(np.asarray(points).tobytes()).hexdigest()
            assert digest not in signatures and points==grow(index,number)[0]
            signatures.add(digest)
            count = bake(index,number)
            print("OLIVE",index,number,len(points),count,digest[:12])
    bpy.ops.export_scene.gltf(filepath=str(OUT/'Olives.glb'),use_selection=True,
        export_format='GLB',export_materials='NONE',export_vertex_color='ACTIVE',
        export_animations=False,export_yup=True,export_normals=True)
    print("OLIVES_OK",len(signatures))


if __name__=="__main__":
    main()
