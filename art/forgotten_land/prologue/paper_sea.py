"""纸海尽头 · Blender 4.4 -b --factory-startup -P paper_sea.py"""
from pathlib import Path
here=Path(__file__).resolve().parent
original=here.parent/'fracture'
sea_source=(original/'sea.py').read_text('utf8')
voyage=(original/'sea_route.py').read_text('utf8')
def excerpt(source,a,b):
    return source[source.index(a):source.index(b,source.index(a))]
def reuse(a,b):
    exec(excerpt(voyage,a,b),globals())

# 共用纸船材质和真实帆船网格。保留主甲板的局部空间，重新布置长卷。
exec(sea_source[:sea_source.index('bg=group(')],globals())
for old in (battle,piece):bpy.data.objects.remove(old,do_unlink=True)
exec((here/'portal_projection.py').read_text('utf8'),globals())
setup('纸海尽头 · 落日航线',30,22)
reuse('def post','start=(148')
exec(excerpt(sea_source,'wave=[','crest(12.1'),globals())
sun_x=4430
random.seed(97021)
S.view_settings.exposure=.03
group('01 · 铜版落日')
golden=glow('Sun disc',(1,.692,.286),6.4)
apricot=glow('Sun halo',(1,.389,.097),3.1)
skyline=glow('Cloudbank',(1,.473,.175),1.86)
def bgpoint(u,v,y):
    return ((u-W/2)/k,((H/2-v)/k-y*sin(pitch))/cos(pitch))
reuse('def silhouette','silhouette([(-12,-8)')
silhouette([(-50,-45),(W+50,-45),(W+50,500),(-50,500)],99,sky2)
# Nodes in the source sky are defined relative to its original sheet.
for n in sky2.node_tree.nodes:
    if n.type=='MAP_RANGE':
        n.inputs[1].default_value=bgpoint(0,225,99)[1]
        n.inputs[2].default_value=bgpoint(0,-55,99)[1]
for radius,y,m in [(164,96,apricot),(154,95,golden)]:
    x,z=bgpoint(sun_x,152,y)
    oval(x,y,z,radius/k,radius/k/cos(pitch),m,98)
for j in range(125):
    x=R(-80,W+80);v=R(-15,218);w=R(31,291);h=R(1,16)
    silhouette([(x-w,v),(x,v-h),(x+w,v),(x+.1*w,v+.24*h)],94-j*.008,pick([apricot,skyline,fawn]))
for i in range(3):
    m=glow('Barrier peaks %d'%i,[(.696,.254,.139),(.291,.139,.114),(.052,.104,.117)][i],1.11)
    bank=[]
    for x in range(-102,W+173,57):
        amp=abs(cos((x-650)/569))**1.27
        high=R(43,236)*(.45+.55*amp)*min(1,abs(x-sun_x)/(500+260*i))
        bank.append((x,206+i*11-high*(1-.23*i)))
    silhouette(bank+[(W+125,371),(-126,371)],89-i,m)
for u,v in [(695,97),(1780,68),(4070,61),(4780,69),(6010,95)]:
    for i in range(19):
        x=u+R(-273,251);y=v+R(-23,71);a=R(8,28)
        silhouette([(x-a,y-a*.31),(x-a*.41,y-a*.18),(x,y),(x+a*.42,y-.41*a),(x+a,y-.36*a),(x+.48*a,y-.201*a),(x,y+.14*a),(x-.4*a,y-.06*a)],83,ink)
shadowless(done('Terns over a copper horizon'))

group('02 · 层叠纸浪')
ripple=[paper('Wave %d'%i,shade((.008,.174,.207),.37+.083*i)) for i in range(13)]
for j in range(37):
    y=211+j*26
    level=-13.18+j*.093
    pts=[(-48+i*44,y+R(-.38,.38)*(10+j)) for i in range(157)]
    patch(pts+[(W+152,y+100),(-48,y+100)],level,pick(ripple[max(0,8-j//2):max(5,13-j//3)]))
    for i in range(54):
        x=R(-9,W+18);w=R(9,140);u=y+R(1,27)
        patch([(x,u),(x+w*.46,u-1),(x+w,u),(x+w*.32,u+R(.91,3.7))],level+.013,pick([navy,sea,teal,foam]))
    if y<800:
        for i in range(14):
            x=sun_x+R(-148,148);w=R(11,221);u=y+R(1,24)
            patch([(x-w*.56,u),(x,u-1),(x+w*.44,u),(x+w*.22,u+R(1,4.3))],level+.018,pick([strawGold,golden,straw,brass]))
done('Indigo troughs')
reuse('def wavelet','for u,v,w,h in')
for x,y,a,h in [(-220,480,655,405),(45,487,518,267),(689,285,204,71),(1558,417,-633,308),
                (2330,280,-391,146),(2428,476,734,365),(3890,482,-454,174),(4038,390,-330,178),
                (4970,343,469,206),(5698,560,-747,430),(6154,399,-561,264),(7030,399,-508,341)]:
    wavelet(x,y,a,h,sea,teal,jade,-8.2)
    if a>430 or a<-430:wavelet(x,y+66,a*.74,h*.78,navy,sea,teal,-6.9)
for x,y,a,h in [(-191,1160,906,458),(218,1170,669,282),(821,1000,445,203),(1626,1220,-776,378),
                (1545,1201,487,175),(2518,1140,-603,322),(2984,1107,-718,376),(3115,1100,-637,232),
                (3492,1118,761,350),(3828,1200,1143,441),(4672,1151,515,207),(4988,1110,531,324),
                (5834,1120,-695,298),(6055,1133,-710,405),(6847,1028,-871,497),(6773,1088,-367,275)]:
    wavelet(x,y,a,h,navy,sea,teal,-4.55)
    if h>290:wavelet(x+31,y+27,a*.71,h*.68,ink,navy,sea,-3.4)

group('03 · 海图双岔')
reuse("sheet=paper('Ivory chart'","path([(29,567)")
for i,chain in enumerate(paths):
    lane=chain if i!=6 else chain[:-2]+[[6123,505]]
    size=[];levels=[]
    for j,(x,y) in enumerate(lane):
        on_fork=i in (1,2,4,5)
        width=(13.4 if on_fork else 16.9)
        if abs(x-3510)<230:width=22
        if j==0 or j==len(lane)-1:width=14
        size.append(width*cos(radians(7))*(1+R(-.041,.058)))
        levels.append((-.12 if i in (2,5) else .03) if j in (0,len(lane)-1) else R(-.46,.41))
    path(lane,size,levels)
reuse('def mooring','for x,y,w,h in [(689')
for x,y,w,h in [(261,630,7.9,7.86),(880,630,7.4,6.92),(1800,392,8.8,8.49),(1800,762,7.55,7.4),
                (2820,580,7.71,7.84),(3510,591,12.24,13.12),(4600,397,8.19,8.74),(4600,773,7.85,7.8),(5640,628,9.06,8.41)]:
    mooring(x,y,w,h)
for u,v,scl in [(262,632,1.16),(2820,581,.83),(5640,625,.95)]:
    reset(tr(*P(u,v))@scale(scl))
    for r,m in [(4.09,ochre),(3.94,sheet)]:post(0,0,.553,.014+(4.09-r)*.16,r,m,n=48)
    for i in range(16):
        a=i*tau/16
        r=3.68 if i%4==0 else 2.89 if i%2==0 else 1.71
        for f,m in [(-1,ochre),(1,brass)]:
            prism([(0,0),(.84,.38*f),(r,0)],.601,.638,m,rot(0,0,a))
    done('Compass rose on chart')
group('04 · 望潮塔与漂流瓶')
for x0,y0,s in [(131,541,1.11),(2080,328,1.24),(5394,510,1.96)]:
    reset(tr(*P(x0,y0,-1.6))@scale(s))
    x=y=0
    reuse('for z,h,w,r,m in [(0,.5,2.39','x,y=XY(1271')
for x0,y0,s in [(1598,797,.57),(4820,794,.76)]:
    reset(tr(*P(x0,y0,.45))@rot(0,.16,0)@scale(s))
    x=y=0
    reuse("glass=paper('Bottle'","x,y=XY(982")
exec(excerpt(sea_source,"def folded","folded((-6.23"),globals())
reuse('def skiff','skiff(1159')
for x,y,s in [(717,352,.83),(1158,835,.96),(1743,542,.87),(2040,594,.59),(3166,746,.66),
              (3819,853,1.06),(4566,568,.89),(4930,215,.45),(5357,794,.75),(5857,855,1.16)]:
    skiff(x,y,s,R(-.3,.45))

# 末站就在大船甲板上，航线末端被船舷遮住。
group('05 · 扬帆')
exec(excerpt(sea_source,"group('30 ·","group('50 ·"),globals())
finish=(6352,483)
reuse("group('55 ·","group('60 ·")
for o in list(S.objects):
    if o.type!='MESH':continue
    if o.name in ['Indigo hull and gilded gunwale','Planked stage','Compass rose','Raked mast','Two sails','Cranes and lamps']:
        o.scale=(1.42,1.42,1.42)
        o.location=P(*finish)
    if o.name=='Tensioned vermilion sails and gilded spars':
        o.scale=(1.42,1.42,1.42)
        o.location=P(*finish)*(-.42)
# The reflected sails are visible through the openings of both causeways.
group('06 · 远航')
for u,v,s in [(547,273,.53),(1640,218,.49),(1761,260,.74),(3657,261,.91),(3418,227,.37),(4551,283,.43),(4843,219,.59),(5680,251,.41)]:
    reset(tr(*P(u,v,-10.9))@scale(s))
    cut([(-4,1),(-3.7,.6),(3.1,.6),(4.5,1.3),(3,-.4),(-2.7,-.44)],0,navy)
    for pos,size in [(-1.15,6.42),(1.48,4.81)]:
        post(pos,0,.4,size,.062,timber)
        cut([(pos,1.24),(pos-2.43,1.55),(pos,size+.22)],-.15,cloud)
        cut([(pos,1.24),(pos+1.82,1.77),(pos,size-.58)],-.15,straw)
        cut([(pos,size+.4),(pos+1.69,size),(pos,size-.44)],-.21,vermdeep)
    done('Silent cutter')
for x,y,a,h in [(5980,737,306,118),(6754,713,-411,149),(6604,703,-363,102)]:
    wavelet(x,y,a,h,navy,teal,sea,2.1)
finish_stage('PaperSea',11)
