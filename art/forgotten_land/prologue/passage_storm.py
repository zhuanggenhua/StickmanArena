"""Thermopylae after a storm. Run with Blender 4.4, in background.
Shares the base scene builder and projection, and only exports StormGates files.
"""
from pathlib import Path

# Reuse the complete land build (including seeded RNG calls) but none of its output code.
_passage=Path(__file__).with_name('passage.py')
_build,_marker,_export=_passage.read_text(encoding='utf8').partition("S.render.filepath='//HotGates.png'")
assert _marker and 'save_as_mainfile(' not in _build and 'render(write_still' not in _build
exec(compile(_build,str(_passage),'exec'),globals())
S.name='温泉关 • 风暴余波'
random.seed(712)
group('08 · The storm recedes')

def replace_material(obj_name,m):
    obj=bpy.data.objects[obj_name]
    obj.data.materials[0]=m

def replace_glow(name,color):
    m=bpy.data.materials[name]
    next(n for n in m.node_tree.nodes if n.type=='EMISSION').inputs[0].default_value=(*color,1)

# The sun has gone behind the front. A little raking light still grazes the road.
skey.data.energy=4.96
skey.data.color=(.77,.877,1)
skey.data.angle=.39
skey.rotation_euler=(-V((-1.8,3.5,6.1))).to_track_quat('-Z','Y').to_euler()
next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.201,.306,.379,1)
sun((8.8,3,2.6),2.91,.126,(1,.689,.389))
for light in S.objects:
    if light.type=='LIGHT' and light.data.type=='POINT':
        light.data.energy=1260
        light.data.shadow_soft_size=.88
S.view_settings.exposure=.028
def stone_finish(m,roughness,coefficient):
    shader=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
    shader.inputs['Roughness'].default_value=roughness
    base_color=shader.inputs['Base Color'].links[0].from_node
    for j in (1,2):
        c=base_color.inputs[j].default_value
        for i in range(3):c[i]*=coefficient[i]

for m in (iron,flint,brown,oxide):
    stone_finish(m,.45,(.59,.81,.96))
for m in (brim,road,sand):
    stone_finish(m,.52,(.88,1.04,1.33))
stone_finish(ruby,.66,(.815,.88,1))
replace_glow('Fading mountains',(.209,.318,.353))
replace_glow('Rain bank',(.059,.118,.16))

# Dark squall with a ragged silver horizon and separate scudding low clouds.
clouds=startmat('Thunder shelf',(.107,.164,.212))
v,xx,yy=screen()
a=noise(times(v,(10.2,3.5,0),-2130,-176),1.78,7,.666,-1850,-179)
b=noise(times(v,(21.6,9.1,0),-2170,-360),1.27,6,.615,-1750,-360)
h=mapn(yy,.715,1.021,.302,-.235,-1750,546)
q=mathn('ADD',mathn('MULTIPLY',a,.83,-1230,-58),mathn('MULTIPLY',b,.17,-1230,-360),-1000,51)
k=mathn('ADD',q,h,-880,201)
emit(mixall(k,[(.319,(.009,.015,.027,1)),(.454,(.031,.057,.079,1)),(.56,(.09,.148,.201,1)),(.599,(.235,.364,.438,1)),(.683,(.764,1.152,1.205,1)),(.756,(2.19,2.91,3.15,1)),(.848,(3.95,4.23,3.91,1))]))
replace_material('Thunderheads',clouds)

# Short dark waves below the wind and long strips of silvery spindrift.
surf=startmat('Aegean white water',(.049,.188,.223))
v,xx,yy=screen()
tide=noise(times(v,(33,51,0),-2080,10),1.13,5,.619,-1830,0)
rip=noise(times(v,(129,303,0),-2110,-340),1.67,5,.693,-1820,-347)
haze=mapn(yy,.48,.74,-.182,.037,-1940,580)
glint=noise(times(v,(15.1,2,0),-2200,970),2.18,4,.5,-1960,975)
a=mathn('ADD',haze,mapn(glint,.27,.75,-.049,.052,-1620,879),-1430,570)
b=mathn('ADD',mathn('MULTIPLY',tide,.64,-1560,100),mathn('MULTIPLY',rip,.36,-1560,-188),-1360,130)
emit(mixall(mathn('ADD',a,b,-1030,400),[(.228,(.008,.027,.038,1)),(.375,(.014,.057,.079,1)),(.474,(.029,.113,.139,1)),(.551,(.111,.25,.278,1)),(.597,(.429,.67,.709,1)),(.641,(1.841,2.08,2.09,1)),(.723,(4,4.34,4.2,1))]))
replace_material('Sea of hammered gold',surf)
fog=startmat('Cold sea mist',(.354,.491,.564))
v,xx,yy=screen()
w=noise(times(v,(11,4,0),-1940,200),2.51,6,.63,-1750,160)
b=mapn(yy,.32,.71,0,.288,-1490,590)
a=mathn('MULTIPLY',b,mapn(w,.23,.762,.0,.97,-1200,120),-680,192)
veil((.552,.745,.76,1),a)
replace_material('Haze',fog)
replace_glow('Foil on the horizon',(2.38,2.296,1.738))

# Leave an opening in the broken fleet. Reuse the original design at the horizon.
bpy.data.objects['Eastern fleet'].hide_render=True
bpy.data.objects['Eastern fleet'].hide_set(True)
bpy.data.objects['Windblown sparks'].hide_render=True
bpy.data.objects['Windblown sparks'].hide_set(True)
wake=glow('Froth',(.901,1.202,1.347))
hull=glow('Distant cedar',(.024,.034,.042))
sails=[glow('Faded sail '+str(i),col) for i,col in enumerate([(.089,.106,.117),(.062,.054,.049),(.18,.052,.021)])]
for x,y,w in [(622,354,74),(1297,342,54),(1465,307,26),(2964,366,91),(3765,334,69),(5024,337,37),(5126,396,113),(5989,331,53)]:
    trireme(x,y,w)
for lead in (609,879,1388,3120,3710,5108,5317,5970):
    for i in range(4):trireme(lead+R(-139,139),R(287,330),R(17,45))
unlit(done('Fleeing ships'))

# Broken ships are hand-modelled in the same relief planes as the main fleet.
# The screen space silhouette is clipped at the waterline at each heel angle.
bay=glow('Soaked pine',(.018,.025,.027))
edgewood=glow('Split timbers',(.135,.091,.056))
canvas=glow('Russet sail',(.199,.036,.022))
backcloth=glow('Salt-bleached sail',(.478,.448,.358))
rope=glow('Rigging',(.078,.056,.047))
seaShade=glow('Wave shadow',(.014,.047,.05))
foam=glow('Surf',(.694,1.095,1.24))
spray=glow('Spray',(2.024,2.244,2.197))
def beam(x1,y1,x2,y2,w,m,z):
    r=atan2(y2-y1,x2-x1)
    dx,dy=w*.5*sin(r),w*.5*cos(r)
    silhouette([(x1+dx,y1-dy),(x2+dx,y2-dy),(x2-dx,y2+dy),(x1-dx,y1+dy)],z,m)
def crest(x,y,w,h,z):
    # Curved wind-torn tops of the breakers.
    prev=None
    for i in range(24):
        t=i/23
        amp=sin(t*pi)**1.7
        a=x+w*t;b=y-h*amp*(1+.13*cos(t*19))+R(-.2,.2)*amp*h
        if prev:
            p,q=prev
            silhouette([(p,q),(a,b),(a,y),(p,y)],z,seaShade)
            beam(p,q,a,b,h*.34*amp,foam,z+.029)
            if i%3:beam(p,q-amp*h*.12,a,b-amp*h*.09,h*R(.06,.25),spray,z+.033)
        if i%2==0:
            beam(a,b,a-R(.06,.14)*w*amp,b-h*.15*amp,max(.4,h*.13*amp),foam,z+.032)
        prev=a,b
    for i in range(13):
        a=x+R(.07,.83)*w;b=y+R(-1.45,.25)*h
        beam(a,b,a+R(.2,.9)*h,b-R(-.14,.02)*h,R(.03,.148)*h,spray,z+.033)
for i in range(460):
    x=R(244,6496);y=R(293,546);r=(y-244)/224
    crest(x,y,R(21,115)*r,R(3.6,8)*r,-35+(y-294)*.004)
unlit(done('White horses'))
def wreck(x,y,scale,tilt,lean,cloth,z):
    def at(u,v):
        return (x+scale*(u*cos(tilt)-v*sin(tilt)),y+scale*(u*sin(tilt)+v*cos(tilt)))
    def poly(points,m,d):
        wet=[]
        a=at(*points[-1])
        for p in points:
            b=at(*p)
            if (a[1]>y)!=(b[1]>y):
                wet.append((a[0]+(b[0]-a[0])*(y-a[1])/(b[1]-a[1]),y))
            if b[1]<=y:wet.append(b)
            a=b
        if len(wet)>=3:silhouette(wet,z+d,m)
    def line(u,v,a,b,r,m,d):
        dx,dy=a-u,b-v;l=hypot(dx,dy);xx,yy=r*dy*.5/l,-r*dx*.5/l
        poly([(u+xx,v+yy),(a+xx,b+yy),(a-xx,b-yy),(u-xx,v-yy)],m,d)
    poly([(-151,-74),(-126,-69),(-117,-47),(-96,-36),(63,-34),(102,-44),(136,-76),(132,-46),(119,-37),(165,-29),(103,-18),(65,4),(-97,4),(-142,-36)],bay,.03)
    for i in range(3):
        line(-126,-40+i*13,116,-38+i*13,2.4,edgewood,.06)
    for i in range(19):
        u=-113+i*12
        line(u,-43,u+5,-27,2.5,edgewood,.064)
        line(u,-25,u+R(14,32),R(1,19),2.5,bay,.073)
    line(-18,-33,-18+lean,-213,7,bay,.04)
    line(-18+lean,-213,-23+lean,-229,3,bay,.04)
    line(-85+lean,-181,67+lean,-166,5,bay,.07)
    line(-115,-46,-18+lean,-212,1.7,bay,.01)
    line(124,-63,-18+lean,-212,1.8,bay,.015)
    line(-86+lean,-180,-49,-41,1.45,bay,.15)
    line(65+lean,-166,108,-40,1.65,bay,.154)
    for i in range(22):
        t=i/22;f=(i+1)/22
        if i in (4,5,13,20):continue
        low=R(.43,.79) if i not in (3,14,18) else .16
        def sail(s,j):
            return (-79+lean+141*s-.72*lean*j-19*sin(j*3.14),-179+14*s+140*j)
        for j in range(4):
            l=j/4;h=(j+1)/4
            color=cloth if i%6 or j>1 else edgewood
            poly([sail(t,l*low),sail(f,l*low),sail(f,h*low),sail(t,h*low)],color,.098)
        poly([sail(t,low),sail(f,low),sail(t,low+R(.04,.26))],cloth,.111)
    line(78,-32,173,-109,5.8,bay,.1)
    line(110,-29,186,-93,3.4,bay,.1)
    for j in range(24):
        a,b=at(R(-185,193),0);b=y+R(2,34)
        beam(a,b,a+R(11,47)*scale,b+R(-8,4),R(.8,4),bay,z+.23)
    for j in range(7):crest(x+scale*(-184+j*51),y+R(-4,13),R(62,145)*scale,R(7,18)*scale,z+.27+.09*j)
wreck(936,463,1.22,-.32,-69,canvas,-28)
wreck(3260,417,.83,.204,84,backcloth,-28)
wreck(3663,423,.55,-.12,-96,canvas,-28)
wreck(5660,403,1.07,.326,88,canvas,-28)
unlit(done('Sundered triremes'))
for x,y,r in [(777,474,1.19),(1058,466,1.23),(3108,438,.87),(3532,460,.87),(5741,467,1.18)]:
    for i in range(6):
        u=x+R(-39,39)*r;h=R(14,74)*r
        silhouette([(u-34*r,y),(u-16*r,y-.8*h),(u+2*r,y-h),(u+29*r,y)],-25.4,bay)
        silhouette([(u-34*r,y),(u-16*r,y-.8*h),(u+2*r,y-h)],-25.38,hull)
    for i in range(6):
        crest(x+R(-106,19)*r,y+R(-8,16)*r,R(41,157)*r,R(8,17)*r,-25+i*.07)
unlit(done('Shallow reefs'))

for leg in legs.values():
    for x,y in leg:
        u,v,_=world_to_camera_view(S,cam,P(x,y))
        assert abs((1-v)*1080-y)<.03 and abs(u*6720-x)<.03
S.render.filepath='//StormGates.png'
bpy.context.preferences.filepaths.save_version=0
if not draft:bpy.ops.wm.save_as_mainfile(filepath=str(base/'StormGates.blend'),compress=True)
S.render.filepath=str(base/'StormGates.png')
bpy.ops.render.render(write_still=True)

