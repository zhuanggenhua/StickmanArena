"""Two stage merchants. Blender 4.4, background only, -- [Court|Mist] [draft].
The product and character origins are fixed to the earlier shop_layout.json.
"""
from pathlib import Path
import sys, json

base=Path(__file__).resolve().parent
if '__regional_stall__' not in globals():
    variants=[name for name in ('Court','Mist') if name in sys.argv] or ['Court','Mist']
    source=Path(__file__).read_text(encoding='utf8')
    for name in variants:
        run={'__file__':__file__,'__regional_stall__':name}
        exec(compile(source,__file__,'exec'),run)
else:
    # Share the project's procedural low-level art kit and the one flat merchant.
    original=(base/'stall.py').read_text(encoding='utf-8-sig')
    def reuse(a,b):
        exec(compile(original[original.index(a):original.index(b)],'stall.py','exec'),globals())
    reuse('from pathlib',"group('10")
    title=__regional_stall__
    mist=title=='Mist'
    draft='draft' in sys.argv
    S.name='雾隐山道 · 林间行商' if mist else '武道大会 · 练功茶铺'
    if mist:
        next(n for n in S.world.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.122,.202,.318,1)
        for light in S.objects:
            if light.type=='LIGHT':
                light.data.energy*=.46
                light.data.color=(.55,.78,1)
        sun((-4,2,7),3.3,.14,(.64,.91,1))
        S.view_settings.exposure=-.07
    else:
        S.view_settings.exposure=.04
    china=mat('Glazed celadon',(.144,.61,.492),.22,.185,.04)
    pale=mat('Silk parchment',(1,.746,.383),0,.42,.18)
    pine=mat('Indigo pine',(.018,.075,.095),.12,.42,.19)
    teal=mat('Peacock glaze',(.014,.191,.231),.14,.28,.09)
    lacquer=mat('Vermilion pillars',(.655,.042,.008),.17,.27,.12)
    poppy=mat('Poppy silk',(.947,.034,.01),.08,.375,.29)
    asphalt=mat('Obsidian steel',(.016,.024,.052),.79,.26,.07)
    steel=mat('Blue steel',(.192,.273,.376),.69,.265,.045)
    silver=mat('Polished edges',(.759,.879,.964),.69,.211,.02)
    indigo=mat('Dusk hemp',(.036,.054,.123),.02,.72,.51)
    bamboo=mat('Rain on split bamboo',(.214,.322,.106),.14,.43,.42)
    leaf=mat('Bamboo shade',(.047,.181,.107),.07,.46,.42)
    twine=mat('Hemp cord',(.669,.428,.229),.01,.86,.42)
    ocher=mat('Ochre maple',(.923,.241,.019),.03,.73,.28)
    paper=glow('Lantern paper',(1,.39,.072),3.12)
    amber=glow('Dyed paper',(1,.046,.009),1.46)
    lip=glow('Lantern welt',(1,.251,.043),1.42)
    moon=glow('Moonlight',(.334,.852,1),1.7)
    hue=teal if mist else lacquer
    shaft=bamboo if mist else lacquer
    frameWood=walnut if mist else mid
    brassTrim=twine if mist else bright

    def point(x,y,z,energy,color):
        d=bpy.data.lights.new('warm spill','POINT')
        d.energy=energy;d.color=color;d.shadow_soft_size=.52
        obj('paper light',d).location=(x,y,z)
    def ring(x,y,z,r,w,m,closed=True,a=0,b=tau,n=36):
        pts=[(x+r*cos(a+(b-a)*i/n),y,z+r*sin(a+(b-a)*i/n)) for i in range(n+int(not closed))]
        loop(pts,w,m,closed)
    def twig(p,q,r,m):
        pole(p,q,r,m,r*.4,8)
    def maple(x,y,z,r,a,m):
        seq=[]
        for j in range(17):
            angle=a+(j-8)*.29
            w=r*(.4+.6*(1-abs(j-8)/8))*(.53 if j%2 else 1)
            seq.append((x+w*sin(angle),z+w*cos(angle)))
        cutxz([(x,z)]+seq,y,m,.01)
        for k in (4,8,12):
            u,v=seq[k]
            line((x,y-.007,z),(x+(u-x)*.76,y-.007,z+(v-z)*.76),.004,brass)
    def reed(x,y,z,dx,dz,r=.1,ma=bamboo):
        n=6
        u=V((x,y,z));v=V((dx,0,dz))/n
        for j in range(n):
            p=u+j*v
            pole(p,p+v,r,ma,n=11)
            pole(p+v*.91,p+v*.975,r*1.1,twine,n=11)
            pole(p+v*.97,p+v*1.04,r*1.14,leaf,n=11)
    def plum(x,y,z,r,m):
        for j in range(5):
            a=tau*j/5
            cov(x+r*.64*cos(a),y,z+r*.64*sin(a),r*.453,.023,m)
        cov(x,y-.02,z,r*.27,.025,brass)
    def oil(x,y,z):
        line((x,y,z+.41),(x,y,5.52),.024,twine)
        post(x,y,z-.39,.78,.266,paper,.266,8)
        for i in range(8):
            a=i*tau/8
            post(x+.266*cos(a),y+.266*sin(a),z-.39,.78,.014,walnut)
        for s in (-1,1):
            post(x,y,z+.403*s,.078,.306,frameWood,.31,8)
            post(x,y,z+.409*s,.024,.32,brass,n=8)
        post(x,y,z+.43,.14,.359,asphalt,.107,8)
        post(x,y,z-.52,.109,.092,bronze,.179,8)
        orb((x,y,z-.57),.088,brass)
        point(x,y-.25,z,52,(1,.44,.118))
    def lantern_court(x,y,z):
        line((x,y,z+.37),(x,y,5.38),.026,brass)
        orb((x,y,z),.401,amber,1.27,32)
        for j in range(-6,7):
            v=j*.067;r=.401*sqrt(1-(v/.51)**2)
            post(x,y,z+v,.013,r+.001,lip,n=32)
        for s in (-1,1):
            post(x,y,z+.441*s-.041,.079,.23,brass,n=17)
            post(x,y,z+.486*s-.039,.078,.178,bronze,n=17)
            post(x,y,z+.289*s,.023,.339,bright,n=24)
        plum(x,y-.398,z,.15,bright)
        orb((x,y,z-.562),.081,bright,.96)
        post(x,y,z-.851,.263,.066,poppy,.038,8)
        point(x,y-.153,z,21,(1,.184,.044))
    group('10 · bamboo & silk' if mist else '10 · pine lattice')
    # Joinery and light screen behind the flat actor.
    box(0,1.2,2.994,6.21,.082,4.905,pine if mist else bone)
    for i in range(24):
        x=(i-11.5)*.255
        if abs(x)<1.64:box(x,1.12,2.982,.257,.075,5.016,twine if mist else bone)
    for s in (-1,1):
        x=3.235*s
        for y in (-.256,1.197):
            if mist:reed(x,y,.263,0,5.193,.144)
            else:post(x,y,.213,5.235,.161,shaft,n=14)
            for z,h,r,m in [(0,.27,.241,pine),(.268,.098,.202,bronze),(.369,.081,.19,bright),(1.579,.146,.18,brassTrim),(4.917,.097,.19,brassTrim),(5.08,.235,.233,mid)]:
                post(x,y,z,h,r,m,n=12)
            for i in range(5):
                post(x,y,1.542+i*.052,.043,.183,brassTrim,n=16)
            pole((x,y,4.54),(x-s*.914,y,5.365),.085,frameWood)
        box(x,.322,5.39,.22,2.784,.189,frameWood)
        x=s*2.367
        box(x,1.006,3.271,1.492,.153,3.986,pine if mist else pale)
        for j in range(-3,4):
            box(x+j*.218,.911,3.237,.044,.055,3.874,frameWood)
        for j in range(-3,4):
            box(x,.895,3.144+j*.448,1.43,.089,.049,frameWood)
        for z in (1.63,2.698,3.833):
            box(x,.576,z,1.518,.859,.085,frameWood)
            box(x,.128,z,1.531,.062,.034,brassTrim)
        if mist:
            for j in range(-1,2):
                potion(x+.439*j,.48,2.746,pick([blue,bronze,duck]),R(.67,1.09))
            for j in range(4):box(x+(j-1.5)*.311,.46,1.951,.296,.351,.517,pick([walnut,oak,teal]))
        else:
            jar(x,.6,2.761,.493,duck)
            for j in (-1,1):
                jar(x+.432*j,.52,1.678,.334,china)
        for j in (-1,1):
            box(x+j*.733,.722,3.663,.113,.136,2.991,frameWood)
    box(0,-.188,5.29,7.333,.31,.235,hue)
    box(0,-.391,5.212,7.439,.21,.078,brassTrim)
    done('Lattice and porcelain jars',.011)
    group('20 · Roof')
    if not mist:
        # Sloped barrel tiles, capped eaves and cloud ends.
        def rise(x):return .196*(abs(x)/4.01)**4
        rails=[(-1.102,5.492),(-.711,5.532),(-.29,5.684),(.22,5.959),(.73,6.274),(1.64,5.642)]
        for j in range(26):
            x=(j-12.5)*.296
            r=rise(x)
            for i,((y,z),(u,v)) in enumerate(zip(rails,rails[1:])):
                a=(x-.148,y,z+rise(x-.148))
                b=(x+.148,y,z+rise(x+.148))
                c=(x+.148,u,v+rise(x+.148))
                d=(x-.148,u,v+rise(x-.148))
                add([a,b,c,d],[(0,1,2,3)],pine if i%2==0 else teal)
                pole(a,d,.101,teal,n=10)
                if j==25:pole(b,c,.104,teal,n=10)
                if i<4:line(a,b,.019,blue)
            cov(x-.148,-1.109,5.492+rise(x-.148),.109,.039,pine,15)
            cov(x-.148,-1.155,5.492+rise(x-.148),.055,.021,brass,15)
        for j,(y,z) in enumerate(((-1.048,5.313),(-1.073,5.415),(.733,6.39))):
            for i in range(30):
                a=(i-15)*.264;b=a+.264
                pole((a,y,z+rise(a)),(b,y,z+rise(b)),.102 if j==2 else .065,[lacquer,brass,pine][j],n=10)
        for s in (-1,1):
            line((s*3.866,-1.064,5.659),(s*4.119,-1.064,6.107),.064,bronze)
            orb((s*4.119,-1.064,6.107),.077,bright)
            for (y,z),(u,v) in zip(rails,rails[1:]):
                pole((s*3.909,y,z+.198),(s*3.909,u,v+.198),.079,bronze,n=12)
            lantern_court(s*2.718,-.741,4.399)
            # Decorative knot.
            x=3.772*s
            line((x,-1.034,5.564),(x,-1.034,4.879),.022,brass)
            loop([(x+.146*sin(i*pi/2),-1.034,4.727+.182*cos(i*pi/2)) for i in range(4)],.028,poppy)
            orb((x,-1.035,4.725),.071,bright)
            post(x,-1.034,4.106,.444,.091,red,.043)
        cov(0,-1.178,5.548,.321,.049,brass)
        cov(0,-1.231,5.548,.273,.054,wine)
        plum(0,-1.295,5.548,.182,bright)
        done('Glazed barrel tiles and festival lanterns')
    else:
        for i in range(18):
            x=(i-8.5)*.434
            for (y,z),(u,v) in zip([(-1.06,5.539),(.747,6.35)],[(.747,6.35),(1.686,5.824)]):
                pole((x-.123,y,z),(x-.123,u,v),.118,bamboo,n=8)
                pole((x+.111,y,z),(x+.111,u,v),.12,leaf,n=8)
                pole((x-.123,y,z),(x-.123,y-.064,z-.029),.073,walnut,n=8)
        # Swag cloth with wavy seams and cut ends.
        for i in range(8):
            l=(i-4)*.964
            pts=[(l+j*.117,-1.129+.064*sin(j*.77+i),5.679) for j in range(9)]
            v=pts+[(x,y+.06,5.09-.18*sin(j*pi/8)+.027*cos(j*1.72)-(.287 if i in (0,1,6,7) else 0)) for j,(x,y,z) in enumerate(pts)]
            add(v,[(j,j+1,j+10,j+9) for j in range(8)],indigo if i%3 else pine)
            loop([(x,y-.024,z+.067) for x,y,z in v[9:]],.014,twine,False)
            if i in (1,6):
                x=l+.47
                ring(x,-1.28,5.128,.217,.02,bone,False,-2.27,2.04)
                ring(x-.109,-1.28,5.128,.218,.024,bone,False,-1.61,1.591)
                rosette(x+.107,-1.284,5.239,.053,bright)
        for z,y in [(5.616,-1.222),(6.348,.76)]:
            pole((-4.096,y,z),(4.096,y,z),.099,bamboo,n=12)
            for x in (-3.896,-3.541,3.541,3.896):
                for j in range(3):pole((x-j*.049,y,z),(x+.04-j*.049,y,z),.109,twine,n=12)
        for s in (-1,1):oil(2.651*s,-.696,4.024)
        for s in (-1,1):
            p=(3.33*s,-1.361,5.37)
            for j in range(2 if s==1 else 4):
                q=(s*(3.91-j*.418),-1.38,5.71+sin(j*1.23)*.41)
                twig(p,q,.042,walnut)
                for a in range(4):
                    t=R(.61,1.17)
                    maple(p[0]+(q[0]-p[0])*t+R(-.16,.16),-1.402-.044*a,p[2]+(q[2]-p[2])*t+R(-.22,.112),R(.206,.364),R(-2.9,2.91),pick([poppy,wine,ocher]))
        done('Split bamboo shelter with dyed linen and autumn maple')

    group('30 · Counter')
    for s in (-1,1):
        for y in (-1.594,-.413):
            x=3.207*s
            box(x,y,.697,.206,.211,1.376,frameWood)
            box(x,y,.209,.244,.265,.218,bronze)
        if not mist:
            jar(s*3.64,-.74,.104,.535,china)
            for j in range(5):
                x=s*3.64+R(-.167,.167)
                p=V((x,-.727,.89));q=p+V((s*R(.04,.302),.139,R(.492,1.079)))
                twig(p,q,.021,mid)
                for a in (.77,.99):
                    w=p+(q-p)*a
                    plum(w.x,w.y-.04,w.z,R(.068,.133),poppy if j%2 else pale)
        else:
            sack(s*3.625,-.994,.433,.085)
            for j in range(4):reed(s*(3.529+.105*j),.176,.083,s*R(.21,.45),R(1.4,2.67),.111)
    for i in range(19):box((i-9)*.34,-1.643,.767,.33,.108,.955,frameWood)
    for z in (.317,1.162):box(0,-1.714,z,6.741,.131,.134,walnut)
    for j in range(5):box(0,-1.764+j*.32,1.307,6.941,.309,.147,mid if mist else pick(woods[1:]))
    box(0,-1.955,1.32,6.958,.103,.163,teal if mist else lacquer)
    for x in (-2.161,0.,2.161):
        m=indigo if mist else wine
        box(x,-1.162,1.398,1.719,1.662,.041,m)
        cutxz([(x-.842,1.396),(x+.842,1.396),(x+.842,.424),(x+.69,.307),(x-.69,.307),(x-.842,.424)],-2.039,m)
        for side in (-1,1):
            line((x+.78*side,-2.074,1.395),(x+.78*side,-2.074,.476),.018,bright)
            line((x+.78*side,-2.074,.476),(x+.643*side,-2.074,.365),.018,bright)
        line((x-.646,-2.074,.367),(x+.646,-2.074,.367),.019,bright)
        for z,h,w,d,ma in [(1.415,.093,1.584,1.127,walnut),(1.504,.053,1.477,1.066,brass),(1.56,.087,1.407,.985,frameWood),(1.639,.043,1.454,1.048,bright),(1.681,.042,1.381,.99,m)]:
            box(x,-1.201,z,w,d,h,ma)
    done('Three plinths and velvet runners',.018)
    goods=[(-2.161,-1.201,2.317),(0,-1.201,2.405),(2.161,-1.201,2.367)]
    group('40 · Regional keepsakes')
    if not mist:
        reset(tr(-2.161,-1.201,1.718))
        # Porcelain teapot with a gilt shoulder, bamboo handle, and spout.
        post(0,0,0,.058,.291,brass)
        orb((0,0,.36),.459,china,.792,32)
        post(0,0,.567,.066,.394,bright,.335,28)
        post(0,0,.637,.109,.369,teal,.192,28)
        orb((0,0,.787),.091,bright)
        ring(0,.067,.671,.487,.051,walnut,False,-.645,pi+.645)
        ring(0,.067,.671,.49,.058,twine,False,.821,pi-.821)
        for i in range(4):
            a=(-.339-i*.062,0,.394+.063*i)
            b=(-.401-i*.062,0,.461+.063*i)
            pole(a,b,.152-.016*i,china,.136-.016*i,16)
        pole((-.591,0,.631),(-.633,0,.676),.119,brass,.136,16)
        plum(.04,-.465,.361,.141,milk)
        done('Jade tea service',.005)
        reset(tr(-.482,-1.238,1.956)@rot(0,.865,0))
        # Brocade scroll with crimson cord and pendant.
        post(0,0,0,1.35,.201,pale,n=24)
        for i in (-1,1):
            z=.676+i*.651
            post(0,0,z-.142,.291,.225,teal,n=24)
            for j in (-.101,.101):post(0,0,z+j,.021,.229,bright,n=24)
            post(0,0,z+.181*i-.06,.124,.136,walnut,n=16)
            post(0,0,z+.245*i-.036,.062,.165,brass,n=16)
        for j in range(3):post(0,0,.574+j*.068,.063,.224,red)
        cov(0,-.213,.692,.157,.064,brass)
        rosette(0,-.289,.692,.103,poppy)
        done('Brocade scroll',.007)
        line((0,-1.475,2.39),(.298,-1.506,2.213),.018,red)
        post(.297,-1.504,1.886,.322,.067,poppy,.034)
        orb((.297,-1.504,2.178),.049,bright)
        for x in (-.281,.281):box(x,-1.126,1.812,.122,.176,.208,walnut)
        done('Scroll rest and tassel',.009)
        # A pair of leather sparring gloves.
        for i in (-1,1):
            reset(tr(2.16+i*.257,-1.206+.122*i,1.707+.01*i)@rot(.102,.235*i,.198*i))
            post(0,0,.061,.341,.251,wine,.25,18)
            for dz in (.059,.298):post(0,0,dz,.047,.257,brass,n=18)
            box(0,-.25,.209,.252,.071,.101,bone)
            orb((0,0,.746),.361,poppy,1.272,28)
            orb((-.197*i,-.208,.556),.156,red,1.4,22)
            for a in [-.09,.01,.11]:
                line((a,-.309,.956),(a+.028,-.334,.833),.013,red2)
            done('Vermilion sparring glove',.009)
    else:
        x,y,z=-2.161,-1.201,1.72
        turquoise=glow('Spirit medicine',(.013,.715,.64),1.3)
        for a,h,w,t,m in [(0,.076,.213,.294,brass),(.081,.117,.261,.414,teal),(.198,.283,.414,.449,aqua),(.481,.202,.449,.374,turquoise),(.683,.15,.374,.167,china),(.833,.192,.167,.179,teal),(.904,.062,.202,.209,brass),(.99,.094,.201,.222,bright),(1.074,.146,.17,.202,cork)]:
            post(x,y,z+a,h,w,m,t,18)
        post(x,y,z+.378,.064,.46,brass,n=18)
        cov(x,y-.445,z+.404,.158,.071,blue)
        maple(x,y-.533,z+.408,.125,.01,bright)
        orb((x-.169,y-.382,z+.646),.054,sunhit,1.76)
        orb((x-.077,y-.371,z+.722),.024,sunhit,1.22)
        done('Rain medicine',.005)
        for x in [-.347,.287]:
            box(x,-1.2,1.901,.095,.13,.323,steel)
        box(0,-1.201,1.777,1.109,.426,.117,asphalt)
        done('Blade cradle',.01)
        reset(tr(-.479,-1.242,1.957)@rot(0,.704,0))
        ring(0,0,0,.191,.048,silver)
        post(0,0,.172,.528,.084,asphalt,n=14)
        for i in range(6):
            post(0,0,.203+i*.071,.042,.089,red,n=12)
        post(0,0,.654,.061,.115,bright,n=12)
        for side in (-1,1):
            cutxz([(0,.709),(.298*side,.896),(0,1.756)],-.035,steel if side==1 else asphalt,.08)
            cutxz([(.247*side,.904),(.298*side,.896),(0,1.756)],-.062,silver)
            line((0,-.062,.708),(.293*side,-.062,.893),.021,silver)
        line((0,-.077,.696),(0,-.077,1.703),.011,china)
        done('Wrapped kunai',.004)
        # Forged four-point star with countersunk central hole.
        reset(tr(2.164,-1.233,2.393)@rot(-.07,.27,0))
        for j in range(4):
            tf=rot(0,j*pi/2,0)
            a=[(0,-.07,.717),(.124,-.055,.259),(.271,-.051,.123),(.088,-.071,.089)]
            add(a,[(0,1,2,3)],steel,tf)
            b=[(0,-.07,.717),(-.122,-.054,.253),(-.275,-.05,.119),(-.088,-.07,.089)]
            add(b,[(0,1,2,3)],asphalt,tf)
            add([(0,-.08,.717),(.124,-.068,.259),(.083,-.082,.248),(.012,-.082,.485)],[(0,1,2,3)],silver,tf)
            add([(0,-.08,.717),(-.122,-.068,.253),(-.082,-.084,.25),(-.012,-.082,.482)],[(0,1,2,3)],silver,tf)
            add([(.296*sin(i*pi/16),-.023,.296*cos(i*pi/16)) for i in range(9)]+[(.124*sin(i*pi/16),-.033,.124*cos(i*pi/16)) for i in range(9)],[(i,i+1,i+10,i+9) for i in range(8)],steel,tf)
            add([(0,-.084,.714),(-.071,-.119,.216),(.09,-.137,.184)],[(0,1,2)],steel,tf)
        ring(0,-.144,0,.14,.027,bright)
        ring(0,-.135,0,.244,.013,silver)
        for j in range(4):
            a=j*pi*.5
            orb((.206*sin(a),-.149,.206*cos(a)),.026,bright)
        done('Steel throwing star')
        for i in (-1,1):
            line((2.165+.316*i,-1.101,1.741),(2.163+.197*i,-1.28,2.251),.042,brass)
        done('Star prongs')

    reuse("group('50", "scarf=glow")
    scarf=glow('Headband',(.033,.064,.173) if mist else (.544,.018,.012),1.07)
    scarfhi=glow('Fold',(.084,.356,.493) if mist else (.981,.231,.037),1.18)
    reuse("hat=glow","flat([(-.66,.405)")
    if mist:
        flat([(-1.055,.283),(-.181,.915),(.106,.923),(.978,.429),(.278,.394),(-.483,.315)],.027,scarf,.073)
        flat([(-.934,.322),(-.133,.895),(-.489,.425)],.029,scarfhi,0)
        flat([(-1.071,.276),(.994,.45),(.917,.4),(-.954,.239)],.03,golden,0)
        flat([(.142,.439),(.853,.696),(1.17,.658),(.928,.641),(.997,.57),(.357,.36)],.019,scarf,.09)
    else:
        flat([(-.697,.239),(-.609,.424),(-.09,.556),(.542,.522),(.675,.385),(.434,.313),(-.368,.233)],.024,scarf,.087)
        flat([(-.555,.265),(-.172,.374),(.531,.436),(.653,.399),(.042,.352)],.026,scarfhi,0)
        flat([(-.574,.32),(-.952,.52),(-1.16,.841),(-1.188,.596),(-1.3,.652),(-1.09,.39),(-.748,.235)],.018,scarf,.071)
        flat([(-.088,.381),(.036,.489),(.149,.389),(.027,.28)],.028,golden,.123)
    reuse("paper=done","def compose(")
    spec=json.loads((base/'shop_layout.json').read_text(encoding='utf8'))
    def compose(label,angle,yaw,w,h):
        cam=camera(label,(0,-35,3+35*tan(radians(angle))),(0,0,3),50)
        cam.data.type='ORTHO'
        cam.location=tr(0,0,3)@rot(0,0,radians(yaw))@tr(0,0,-3)@cam.location
        cam.rotation_euler=(V((0,0,3))-cam.location).to_track_quat('-Z','Y').to_euler()
        merchant.rotation_euler=cam.rotation_euler
        bpy.context.view_layer.update()
        view=cam.matrix_world.inverted()
        S.camera=cam
        S.render.resolution_x=w;S.render.resolution_y=h
        S.render.resolution_percentage=51 if draft else 100
        close=label=='Shop'
        anchors=[merchant.location]+[V(g) for g in goods]
        projected=[view@p for p in anchors]
        desired=[spec['merchant' if close else 'mapMerchant']]+spec['goods' if close else 'mapGoods']
        # Solve the common orthographic scale and translation against all four anchors.
        u0=sum(p.x for p in projected)/4
        v0=sum(p.y for p in projected)/4
        u1=sum(x for x,y in desired)/4
        v1=sum(y for x,y in desired)/4
        pixels=sum((p.x-u0)*(x-u1)-(p.y-v0)*(y-v1) for p,(x,y) in zip(projected,desired))/sum((p.x-u0)**2+(p.y-v0)**2 for p in projected)
        cam.location+=cam.matrix_world.to_3x3()@V((u0+(w*.5-u1)/pixels,v0+(v1-h*.5)/pixels,0.))
        cam.data.ortho_scale=w/pixels
        bpy.context.view_layer.update()
        def uv(p):
            u,v,_=world_to_camera_view(S,cam,V(p))
            return round(u*w),round((1-v)*h)
        errors=[max(abs(i-j) for i,j in zip(uv(p),coords)) for p,coords in zip(anchors,desired)]
        print('ANCHORS',title,label,[uv(p) for p in anchors],errors,flush=True)
        assert max(errors)<=1
        view=cam.matrix_world.inverted()
        pts=[view@o.matrix_world@v.co for o in S.objects if o.type=='MESH' for v in o.data.vertices]
        print('BBOX',title,label,[round(min(p.x for p in pts)*pixels+w/2),round(max(p.x for p in pts)*pixels+w/2),round(h/2-max(p.y for p in pts)*pixels),round(h/2-min(p.y for p in pts)*pixels)],flush=True)
        assert all(0<p.x*pixels+w/2<w and 0<h/2-p.y*pixels<h for p in pts)
        S.render.filepath=str(base/(title+label+'.png'))
        bpy.ops.render.render(write_still=True)
    reuse("prefs=bpy.context.preferences.addons", "compose('Stall',")
    compose('Stall',23,-6,720,596)
    compose('Shop',10,0,1400,1100)
    if not draft:
        S.render.filepath='//'+title+'Shop.png'
        print('STATS',title,sum(len(f.vertices)-2 for o in S.objects if o.type=='MESH' for f in o.data.polygons),len({m.name for o in S.objects if o.type=='MESH' for m in o.data.materials}),flush=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(base/(title+'Stall.blend')),compress=True)
