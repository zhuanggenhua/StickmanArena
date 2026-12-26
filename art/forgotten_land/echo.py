group('50  |  Concept • red silk')
# ash splitting around a dagger, its single strand of colour still intact
anchor=tr(2.20,-.12,.02)@rot(0,.218,-.123)@scale(1.11)
reset(anchor)
for p,q in [(0,1),(1,-1)]:
    add([(0,0,-.12),(-.099,0,1.23),(0,-.072*q,1.23),(.099,0,1.23)],[(0,2,1)],E)
    add([(0,0,-.12),(-.099,0,1.23),(0,-.072*q,1.23),(.099,0,1.23)],[(0,3,2)],W)
for a in [-1,1]:
    pole((0,0,-.09),(a*.101,0,1.23),.008,A,.012,6)
    pole((0,0,.52),(a*.031,-.052,1.12),.005,M,.008,5)
pole((0,0,1.18),(0,0,1.363),.133,M,.14,8)
pole((0,0,1.274),(0,0,1.974),.064,E,.056)
for i in range(10):pole((0,0,1.337+i*.055),(0,0,1.357+i*.055),.070,M)
pole((0,0,1.91),(0,0,2.00),.09,M,.074)
for k in [-1,1]:
    pole((0,0,1.30),(k*.4,0,1.22),.062,M,.028,6)
    pole((k*.389,0,1.22),(k*.44,0,1.30),.039,M,.008,6)
orb((0,-.02,1.65),.137,red)
done('01   A name lost',.006)
def streamer(start,span,H,w,mat,seed=0):
    verts=[];faces=[]
    for i in range(101):
        t=i/100
        x=span*t
        z=H*t+.218*sin(2.50*pi*t+seed)*sin(pi*t)**.5-.1*sin(2*pi*t+seed)
        y=.38*sin(3*pi*t+seed)*sin(pi*t)
        twist=.74*sin(t*2.81*pi+seed)+.28*sin(16*t)
        width=w*(.38+.71*(sin(pi*t)**.45))*(1-.84*t**6)
        for j in range(6):
            v=j/2.5-1
            u=x-.21*(1-abs(v))*t**8
            verts.append((u,y+v*width*sin(twist)+.025*cos(4*v+12*t),z+v*width*cos(twist)))
            n=i*6+j
            if i and j:faces.append((n-7,n-1,n,n-6))
    add(verts,faces,mat,tr(*start))
p=anchor@V((0,-.055,1.67))
streamer(p,2.78,1.14,.161,red,0)
streamer(p,2.1,.54,.068,red2,.94)
streamer(p,3.0,1.13,.019,red,1.02)
streamer(p,1.8,.36,.025,red,1.84)
o=done('02   A trace of vermilion',sm=True);o.modifiers.new('Silk','SOLIDIFY').thickness=.006
for j in range(53):
    t=R(0,1)
    chip(2.61+3.65*t,R(-.24,.5),1.85+1.51*t+R(-.54,.59),R(.009,.052),pick([red,red,red2,gold]))
for j in range(37):
    a=R(0,tau)
    chip(2.23+cos(a)*R(.31,.98),sin(a)*.87,R(.03,.48),R(.015,.043),gold)
done('03   Loose threads')
# Single transparent two-dimensional sprite. Align the drawing plane, not the pose.
group('51  |  主角 · 抽象人形 2D')
cel=bpy.data.images.load(str(root/'Protagonist.png'))
cel.pack()
mat=startmat('主角   /   2D ink',(.008,.008,.008))
tex=node('ShaderNodeTexImage',-180,180);tex.image=cel;tex.extension='CLIP'
tex.interpolation='Linear'
N.active=tex
inklight=node('ShaderNodeEmission',130,230)
bind(inklight.inputs[0],tex.outputs['Color']);bind(inklight.inputs[1],1.65)
clear=node('ShaderNodeBsdfTransparent',115,5)
mx=node('ShaderNodeMixShader',460,190)
bind(mx.inputs[0],tex.outputs['Alpha']);bind(mx.inputs[1],clear.outputs[0]);bind(mx.inputs[2],inklight.outputs[0])
bind(out.inputs[0],mx.outputs[0])
# Transparent margin measured against the original 05_Idle_ANIM soles.
unit=1.85/233
add([(x*unit,(y-4)*unit,0) for x,y in [(-64,0),(64,0),(64,256),(-64,256)]],[(0,1,2,3)],mat)
actor=done('抽象人形   /   Protagonist 2D')
actor.location=(-4.18,-.64,.001)
uv=actor.data.uv_layers.new()
for loop,xy in zip(uv.data,[(0,0),(1,0),(1,1),(0,1)]):loop.uv=xy
actor.visible_glossy=False;actor.visible_diffuse=False;actor.visible_transmission=False
actor['source']='05_03 | 05_Idle_ANIM | frame 0 | 2D'
for idx,camera_obj in enumerate((main,detail,route),1):
    actor.rotation_euler=camera_obj.rotation_euler.copy()
    actor.keyframe_insert(data_path='rotation_euler',frame=idx)
S.frame_set(1)
group('60  |  Airborne flecks')
for i in range(310):
    x=R(-17,17);y=R(-4,18);z=R(.12,9)
    size=R(.006,.03)
    chip(x,y,z,size,pick([frost,frost,frost,gold]))
done('Catchlight')

