"""Two portal stage kiosks. Blender 4.4, --background -P portal_stalls.py [-- Sea Rail].
Reuse stall.py geometry kit / flat original merchant, and regional_stalls.py
projection check. Measurements in shop_layout.json must stay within one pixel.
"""
from pathlib import Path
from textwrap import dedent
import sys, json

base=Path(__file__).resolve().parent
if '__portal_stall__' not in globals():
    source=Path(__file__).read_text(encoding='utf8')
    variants=[name for name in ('Sea','Rail') if name in sys.argv] or ['Sea','Rail']
    for name in variants:
        exec(compile(source,__file__,'exec'),{'__file__':__file__,'__portal_stall__':name})
else:
    title=__portal_stall__
    sea=title=='Sea'
    draft='draft' in sys.argv
    def snippet(file,a,b=None):
        code=(base/(file+'.py')).read_text(encoding='utf-8-sig')
        code=dedent(code[code.index(a):code.index(b) if b else None])
        exec(compile(code,file+'.py','exec'),globals())
    def reuse(a,b):snippet('stall',a,b)
    reuse('from pathlib',"group('10")
    snippet('regional_stalls','    china=mat','    hue=teal')
    snippet('regional_stalls','    def point','    def twig')
    S.name='纸海尽头 · 码头杂货摊' if sea else '末班车站 · 站台小卖部'
    if not sea:
        S.view_settings.exposure=-.15
        next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.085,.136,.28,1)
        for light in S.objects:
            if light.type=='LIGHT':
                light.data.energy*=.35
                light.data.color=(.51,.74,1)
        sun((2,4,6),2.24,.11,(.59,.75,1))
    signal=glow('Signal amber',(1,.254,.012),4.16)
    glass=glow('Crushed ice',(.106,.82,1),1.58)
    neon=glow('Ivory neon',(1,.73,.38),2.46)
    enamel=mat('Enamel scarlet',(.81,.019,.003),.24,.21,.04)
    slide=mat('Enameled carmine',(.35,.018,.009),.21,.23,.04)
    marine=mat('Liner trim',(.013,.165,.338),.15,.33,.19)
    canvas=mat('Dacron',(1,.926,.75),.0,.48,.16)
    cyan=mat('Ocean teal',(.007,.375,.423),.06,.387,.13)
    rail=mat('Pullman green',(.009,.064,.075),.56,.262,.09)
    iron=mat('Cast iron',(.026,.036,.075),.68,.27,.08)
    orange=mat('Waxed paper',(.94,.246,.039),0,.49,.07)
    rootTone=marine if sea else rail
    accent=cyan if sea else slide
    strut=walnut if sea else iron
    trim=bright if sea else brass
    group('10 · Chandlery' if sea else '10 · Waiting room')
    box(0,1.3,2.825,6.366,.154,5.148,canvas if sea else pale)
    for i in range(27):
        x=(i-13)*.237
        if abs(x)<1.7:box(x,1.185,2.93,.229,.062,4.886,bone if sea else pale)
    for s in (-1,1):
        for y in (-.258,1.223):
            x=s*3.25
            post(x,y,.05,5.311,.13,strut,n=16)
            for z,h,r,m in [(0,.21,.23,rootTone),(.212,.073,.234,trim),
                    (.311,.192,.203,strut),(.494,.083,.168,trim),
                    (1.43,.117,.166,accent),(4.68,.094,.164,trim),(5.05,.31,.195,rootTone)]:
                post(x,y,z,h,r,m,n=16)
            if sea:
                for i in range(6):
                    post(x,y,1.552+i*.06,.052,.153,twine,n=16)
            pole((x,y,4.46),(s*2.532,y,5.254),.076,strut,n=14)
            if not sea:ring(x-s*.196,y,4.994,.165,.04,trim)
        box(x,.07,5.334,.201,2.943,.255,strut)
        x=s*2.34
        box(x,1.139,3.077,1.519,.077,4.146,blue if sea else iron)
        for z in (1.424,2.433,3.442,4.46):
            box(x,.72,z,1.589,.819,.112,mid if sea else rail)
            box(x,.275,z,1.592,.072,.048,brass)
        for j in (-1,1):box(x+j*.762,.227,2.948,.103,.152,3.017,strut)
        for j in range(3):
            u=x+(j-1)*.431
            if sea:
                potion(u,.74,2.489,pick([aqua,duck,marine]),R(.72,1.24))
                jar(u,.67,3.511,.296,pick([teal,duck,marine,china]))
                box(u,.614,1.899,.382,.445,.735,oak)
            else:
                for z in (1.492,2.493):
                    post(u,.536,z,.694,.157,pick([red,rail,china,bronze]),n=18)
                    post(u,.536,z+.621,.109,.171,trim,n=18)
                    post(u,.536,z+.306,.246,.158,milk,n=18)
                for k in range(4):
                    box(u,.7,3.597+k*.151,.38,.551,.113,pick([mid,bronze,pale,wine,rail]))
                    box(u,.414,3.597+k*.151,.28,.055,.047,bright)
    box(0,-.216,5.363,7.366,.246,.196,strut)
    done('Shelves, joinery and provisions',.011)

    group('20 · Sailcloth and ship wheel' if sea else '20 · Station canopy and clock')
    if sea:
        # Striped awning, weathered rope side nets and a wheel above the counter.
        duck=cyan
        reuse("group('20", "for side in (-1,1):\n    x=side*2.709")
        for s in (-1,1):
            x=3.256*s
            line((x,-.69,5.477),(x,-.69,3.948),.026,twine)
            for i in range(12):
                ring(x,-.679,3.535,.478,.132,red if i%3==0 else canvas,
                     False,i*pi/6,(i+1)*pi/6,8)
            ring(x,-.64,3.535,.68,.019,twine)
            for i in range(7):
                q=3.27+i*.069
                line((s*q,-.27,5.212),(s*(q+.349),-.27,2.16),.013,twine)
            for j in range(10):
                line((s*(3.27+j*.032),-.282,5.19-.299*j),(s*(3.71+j*.032),-.282,5.21-.299*j),.014,twine)
            for j in range(3):
                a=s*(1.817+.423*j)
                cutxz([(a-.185,5.263),(a+.185,5.263),(a,4.83)],-.73,[red,canvas,marine][j])
        ring(0,-1.277,5.551,.608,.074,walnut)
        ring(0,-1.327,5.551,.608,.022,bright)
        for j in range(8):
            a=j*tau/8
            p=(.784*cos(a),-1.271,5.551+.784*sin(a))
            line((0,-1.271,5.551),p,.041,mid)
            orb(p,.07,brass)
        cov(0,-1.272,5.551,.208,.113,bright)
        cov(0,-1.395,5.551,.111,.081,bronze)
    else:
        # Layered steel eaves, lit ticket windows and a near-midnight station clock.
        for z,w,h,d,c in ((5.203,7.674,.11,3.11,brass),(5.428,7.635,.364,3.036,rail),
                          (5.656,7.797,.084,3.142,bright),(5.751,7.945,.101,3.295,iron)):
            box(0,.066,z,w,d,h,c)
        for i in range(23):
            u=(i-11)*.322
            box(u,-1.486,5.425,.274,.069,.227,neon if abs(i)>2 else wine)
        for i in range(22):
            x=(i-10.5)*.347
            pole((x,-1.455,5.816),(x,.22,6.078),.088,rail,n=12)
            pole((x,.22,6.078),(x,1.488,5.815),.088,iron,n=12)
            for dx in (-.09,.09):
                pole((x+dx,-1.455,5.811),(x+dx,.22,6.079),.093,teal,n=12)
                pole((x+dx,.22,6.079),(x+dx,1.488,5.815),.093,iron,n=12)
        cov(0,-1.426,5.53,.754,.183,iron,48)
        cov(0,-1.624,5.53,.693,.066,bright,48)
        cov(0,-1.703,5.53,.629,.031,neon,48)
        for j in range(12):
            a=j*pi/6
            loop([(r*sin(a),-1.757,5.53+r*cos(a)) for r in (.474,.565)],.021,iron,False)
        for a,h in [(-.53,.334),(-.866,.49)]:
            line((0,-1.775,5.53),(h*sin(a),-1.775,5.53+h*cos(a)),.032,iron)
        cov(0,-1.771,5.53,.078,.066,red)
        for s in (-1,1):
            x=s*3.583
            line((x,-.369,5.272),(x,-.369,4.745),.042,bronze)
            post(x,-.369,4.419,.312,.371,rail,.097,18)
            orb((x,-.369,4.372),.226,neon,1.26)
            point(x,-.52,4.182,43,(1,.63,.146))
            point(s*1.126,-1.42,4.131,57,(1,.684,.264))
            line((s*2.6,-.747,5.236),(s*2.6,-.747,4.512),.033,bright)
            box(s*2.6,-.747,4.246,1.045,.128,.648,rail)
            box(s*2.6,-.817,4.246,.931,.027,.525,pale)
            cutxz([(s*(2.6+u),4.246+h) for u,h in [(-.329,.056),(.066,.056),(.066,.195),(.342,0),
                    (.066,-.195),(.066,-.056),(-.329,-.056)]],-.841,rail)
    done('Wheel and floating rope' if sea else 'Enamel signs, warm bulbs and dial',.006)

    group('30 · Counter')
    for s in (-1,1):
        for y in (-1.614,-.37):
            box(s*3.206,y,.699,.251,.253,1.383,strut)
            box(s*3.206,y,.199,.284,.297,.208,brass)
        if sea:
            post(s*3.679,-.77,.089,1.118,.433,oak,n=12)
            for z in (.135,.399,.929,1.129):post(s*3.679,-.77,z,.083,.446,iron,n=12)
            for j in range(4):post(s*3.679,-.77,1.239+j*.077,.072,.347,twine,n=24)
        else:
            for j in range(2):
                x=s*3.633
                z=.312+j*.566
                box(x,-.524,z,.742,.614,.547,slide if j==1 else rail)
                for side in (-1,1):box(x+.223*side,-.53,z,.062,.627,.558,mid)
                box(x,-.86,z,.234,.052,.166,trim)
                box(x,-.524,z+.309,.285,.125,.091,iron)
    # Shared game hit areas and plinth proportions.
    frameWood=rootTone
    mist=sea
    snippet('regional_stalls','    for i in range(19):box','    group(\'40')
    group('40 · Harbor goods' if sea else '40 · Railway goods')
    if sea:
        # Flask in a rope sling.
        reset(tr(-2.161,-1.201,1.713))
        for z,h,r,t,m in [(0,.112,.318,.403,marine),(.11,.562,.403,.407,aqua),
                            (.667,.216,.407,.178,glass),(.878,.187,.178,.174,marine),
                            (1.015,.093,.217,.229,bright),(1.104,.148,.162,.186,cork)]:
            post(0,0,z,h,r,m,t,24)
        for z in (.144,.57):post(0,0,z,.056,.417,brass,n=24)
        for side in (-1,1):
            loop([(.371*side,-.216,.47),(.524*side,0,.76),(.496*side,.084,.97),(.165*side,.077,1.02)],.033,twine,False)
        cutxz([(0,.548),(-.111,.388),(-.123,.314),(-.066,.228),(0,.208),(.072,.228),(.129,.314),(.106,.389)],-.434,milk)
        done('Fresh water',.009)
        # Open chart. Actual coast, dotted crossing and compass on the parchment.
        reset(tr(0,-1.217,2.318)@rot(-.317,-.125,0))
        box(0,0,0,1.253,.093,1.026,pale)
        for s in (-1,1):
            post(.627*s,0,-.579,1.153,.094,bone,n=18)
            for z in (-.625,.57):post(.627*s,0,z,.061,.109,brass,n=14)
        cutxz([(-.501,.49),(.086,.49),(.019,.344),(-.138,.31),(-.187,.112),
                (-.261,.194),(-.406,.061),(-.501,.142)],-.061,cyan)
        cutxz([(.515,-.471),(.476,-.253),(.347,-.27),(.267,-.131),(.088,-.213),(.004,-.471)],-.061,teal)
        for j in range(12):
            t=j/13
            cov(-.402+.785*t,-.073,-.298+.439*t+.066*sin(t*8),.024,.024,slide,10)
        for s in (-1,1):line((.296,-.12,.196+s*.092),(.48,-.12,.196-s*.092),.028,red)
        ring(-.3,-.094,.31,.122,.015,walnut)
        rosette(-.3,-.121,.311,.138,bright)
        done('Coastal chart on brass rollers',.005)
        for s in (-1,1):post(s*.371,-1.156,1.698,.431,.043,walnut)
        done('Reading stand')
        # Amber signal lamp on a low enamelled base.
        reset(tr(2.161,-1.201,1.701))
        post(0,0,0,.211,.433,enamel,.31,18)
        post(0,0,.191,.083,.359,brass,n=18)
        post(0,0,.264,.69,.289,signal,.261,12)
        post(0,0,.953,.136,.376,enamel,.196,18)
        post(0,0,1.065,.083,.184,iron,n=16)
        for i in range(6):
            a=i*pi/3
            post(.298*cos(a),.298*sin(a),.216,.766,.028,bronze,n=12)
        post(0,0,.561,.041,.323,brass,n=18)
        ring(0,.018,.894,.465,.034,iron,False,-.431,pi+.431)
        for s in (-1,1):line((s*.42,0,.758),(s*.29,0,.164),.049,enamel)
        done('Signal lamp',.007)
        point(2.16,-1.715,2.31,21,(1,.379,.026))
    else:
        # Mug with a visible dark surface and three curls of hot steam.
        reset(tr(-2.183,-1.181,1.706))
        post(0,0,0,.104,.541,teal,.594,32)
        post(0,0,.107,.717,.303,enamel,.421,32)
        post(0,0,.818,.057,.437,canvas,n=32)
        post(0,0,.861,.023,.387,walnut,n=32)
        ring(.427,.022,.491,.254,.065,enamel)
        cov(0,-.377,.499,.164,.028,canvas,24)
        loop([(-.078,-.423,.564),(0,-.423,.436),(.084,-.423,.544)],.023,slide,False)
        for j in range(3):
            loop([((j-1)*.14+.04*sin(i*1.27+j),0,.963+i*.048+.044*(j%2)) for i in range(8)],.013,neon,False)
        done('Spiced hot drink',.006)
        # Die-cut paper ticket on a brass clip.
        box(0,-1.217,1.797,.955,.562,.143,iron)
        post(0,-1.155,1.807,.493,.061,trim)
        done('Ticket clip',.013)
        reset(tr(0,-1.229,2.388)@rot(-.177,-.22,0))
        shape=[(-.718,-.362),(.718,-.362),(.718,-.107),(.617,-.043),(.617,.043),
               (.718,.107),(.718,.362),(-.718,.362),(-.718,.107),(-.617,.043),(-.617,-.043),(-.718,-.107)]
        cutxz(shape,-.027,orange,.093)
        cutxz([(u*.921,v*.868) for u,v in shape],-.055,pale,.029)
        for i in range(5):box(.36,-.087,(i-2)*.123,.017,.012,.074,rail)
        for z in (-.263,.263):box(-.116,-.079,z,.865,.019,.034,slide)
        ring(-.258,-.095,0,.184,.017,rail)
        for x in (-.345,-.189):cov(x,-.116,-.082,.036,.012,rail)
        box(-.268,-.109,.029,.207,.02,.132,rail)
        box(-.253,-.13,.049,.129,.02,.063,pale)
        for j in range(4):box(.135,-.092,(j-1.5)*.074,.204,.019,.027,iron)
        for j in range(3):box(.476,-.112,(j-1)*.109,.072,.029,.068,slide)
        done('Last train ticket',.004)
        # Torch with an angled reflector.
        reset(tr(1.733,-1.214,1.968)@rot(.521,.672,0))
        post(0,0,-.105,.959,.184,rail,n=20)
        for j in range(8):post(0,0,.048+.067*j,.044,.199,iron,n=20)
        post(0,0,-.141,.124,.215,trim,n=20)
        post(0,0,.718,.134,.216,enamel,n=20)
        post(0,0,.845,.326,.221,steel,.374,20)
        post(0,0,1.164,.169,.382,iron,n=20)
        post(0,0,1.317,.046,.386,trim,n=24)
        post(0,0,1.358,.033,.327,neon,n=24)
        cov(0,-.19,.607,.078,.068,red,18)
        done('Railway torch',.008)
        for s in (-1,1):
            post(2.377+s*.119,-1.358,1.709,.543,.036,trim)
        done('Torch cradle')
        point(2.879,-1.992,2.921,26,(1,.671,.28))

    reuse("group('50", "scarf=glow")
    scarf=glow('Neckerchief',(.002,.245,.316) if sea else (.594,.014,.007),1.08)
    scarfhi=glow('Fold',(.018,.643,.629) if sea else (1,.296,.079),1.11)
    reuse("hat=glow","flat([(-.66,.405)")
    if sea:
        white=glow('White sailor cap',(.987,.942,.807),1.44)
        flat([(-.629,.197),(-.811,.606),(-.336,.739),(.356,.795),(.78,.631),(.611,.251)],.022,white,.067)
        flat([(-.631,.279),(-.62,.392),(.615,.479),(.612,.332)],.024,scarf,.07)
        flat([(-.665,.287),(-.915,.316),(-1.201,.179),(-1.085,.413),(-.812,.476),(-.589,.406)],.026,scarf,.097)
        flat([(.068,.347),(.188,.596),(.346,.397),(.164,.294)],.028,golden,.198)
    else:
        cap=glow('Bottle-green visor',(.004,.052,.062),1.11)
        flat([(-.707,.182),(-.843,.653),(-.544,.814),(.313,.884),(.773,.751),(.806,.558),(.586,.311)],.022,cap,.095)
        flat([(-.719,.279),(.617,.429),(.685,.566),(-.726,.43)],.024,scarf,.05)
        flat([(-.134,.341),(.617,.429),(.918,.36),(.664,.211)],.026,outline,.07)
        flat([(.055,.493),(.249,.697),(.431,.524),(.268,.365)],.028,golden,.138)
    reuse("paper=done","def compose(")
    snippet('regional_stalls','    spec=json.loads(')
