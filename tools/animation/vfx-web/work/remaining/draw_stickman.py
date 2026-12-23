"""Draw whole stick-figure cels against the original action poses.

The coordinates describe individual drawings, not a runtime rig. No source limb
is cut out, transformed or reused as a replacement for a complete pose.
Run --studies first and inspect the source/study pairs before the colour pass.
"""
from pathlib import Path
import argparse
import json
import tempfile

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
SCALE = 4
SIZE = 384
ART = HERE / "art"
BLACK = "#080909"
ORANGE = "#ff8b08"
BLUE = "#163fba"


def spartan_shield():
    """The same bronze shield drawing is used on the Spartan and all guards."""
    image=Image.new("RGBA",(128*SCALE,156*SCALE))
    d=ImageDraw.Draw(image)
    for box,color in [((0,0,127,155),"#724718"),((6,6,121,149),"#dca846"),
                      ((18,20,109,135),"#a6762a"),((48,58,80,98),"#f5d277")]:
        d.ellipse(tuple(v*SCALE for v in box),fill=color)
    return image

# head, shoulder, hip, far elbow/wrist, near elbow/wrist,
# far knee/ankle, near knee/ankle. The same canvas foot line is y=367.
POSES = {
    "ki-gather": [(202,139),(183,186),(173,268),(167,165),(193,142),(235,125),(224,77),(126,310),(102,355),(226,310),(257,355)],
    "ki-cast": [(212,141),(191,187),(173,268),(161,218),(174,242),(251,183),(306,175),(126,310),(102,355),(226,310),(257,355)],
    "ki-guide-up": [(194,137),(178,182),(170,266),(147,217),(166,239),(227,169),(257,115),(126,310),(102,355),(226,310),(257,355)],
    "ki-guide-down": [(216,151),(194,198),(177,270),(155,231),(169,250),(244,221),(269,262),(126,310),(102,355),(226,310),(257,355)],
    "idle": [(202,139),(183,186),(173,268),(139,227),(157,253),(230,227),(267,203),(126,310),(102,355),(226,310),(257,355)],
    "guard": [(199,139),(181,185),(170,268),(183,223),(224,200),(234,215),(274,235),(125,308),(102,355),(225,309),(256,355)],
    "ward": [(198,139),(180,185),(169,267),(156,225),(195,236),(231,218),(281,207),(124,308),(101,355),(225,309),(256,355)],
    "windup": [(195,137),(177,185),(170,269),(133,187),(112,214),(218,210),(256,193),(124,309),(100,355),(225,309),(256,355)],
    "strike": [(226,144),(201,188),(181,269),(157,207),(142,242),(262,192),(317,189),(121,312),(91,355),(247,307),(268,355)],
    "shield-impact": [(223,146),(197,190),(177,269),(148,211),(125,241),(242,213),(276,231),(119,315),(87,355),(237,308),(259,355)],
    "seal": [(197,140),(181,184),(174,271),(172,222),(211,213),(225,225),(211,213),(140,315),(130,355),(217,314),(229,355)],
    "dig": [(208,199),(182,237),(149,282),(193,273),(248,293),(233,263),(280,300),(106,324),(91,355),(228,319),(265,355)],
    "dig-recover": [(199,171),(181,218),(156,281),(143,270),(157,296),(234,240),(275,229),(120,334),(103,355),(230,286),(269,355)],
    "crossbow-load": [(196,140),(177,185),(166,267),(163,227),(229,250),(232,218),(275,241),(123,309),(99,355),(222,309),(254,355)],
    "crossbow": [(206,140),(186,185),(171,267),(230,235),(302,205),(236,214),(275,208),(123,308),(101,355),(227,309),(257,355)],
    "sword-ready": [(201,138),(182,183),(170,267),(149,220),(218,231),(221,211),(266,202),(122,310),(100,355),(225,310),(257,355)],
    "sword-strike": [(219,143),(196,188),(177,268),(206,221),(256,208),(235,201),(272,203),(120,314),(90,355),(239,307),(261,355)],
    "run-a": [(215,156),(192,202),(164,269),(145,224),(117,203),(231,204),(266,177),(109,287),(58,330),(224,299),(278,340)],
    "run-b": [(224,154),(201,201),(176,268),(158,214),(139,184),(241,229),(270,211),(133,308),(90,294),(241,308),(260,355)],
    "jump": [(194,137),(177,183),(167,261),(138,218),(153,244),(224,209),(248,184),(126,294),(147,327),(228,278),(258,318)],
    "dodge": [(207,217),(183,254),(157,293),(151,289),(133,322),(232,271),(273,290),(111,325),(91,355),(229,324),(265,355)],
    "awakened-idle": [(202,139),(183,186),(173,268),(143,220),(164,242),(230,223),(271,230),(126,310),(102,355),(226,310),(257,355)],
    "awakened-ward": [(211,145),(188,190),(169,268),(147,222),(161,241),(236,214),(275,232),(124,311),(96,355),(230,309),(258,355)],
    "awakened-strike": [(225,146),(198,191),(175,268),(156,209),(175,223),(252,207),(297,204),(119,314),(87,355),(238,308),(260,355)],
}
for name in ("idle", "run-a", "run-b"):
    POSES["sword-"+name] = list(POSES[name])
POSES["crossbow-down"] = list(POSES["crossbow"])
POSES["crossbow-down"][4] = (302,223)
POSES["crossbow-down"][6] = (275,214)
POSES["crossbow-up"] = list(POSES["crossbow"])
POSES["crossbow-up"][4] = (302,192)
POSES["crossbow-up"][6] = (275,204)
for name in ("crossbow", "crossbow-down", "crossbow-up"):
    POSES[name+"-empty"] = list(POSES[name])
for name,elbow,wrist in [
    ("potion-ready",(183,232),(226,248)),
    ("potion-lift",(192,225),(242,207)),
    ("potion-sip",(228,208),(252,159)),
    ("potion-sip-low",(228,208),(252,159)),
    ("potion-stow",(153,237),(169,271)),
]:
    POSES[name]=list(POSES["guard"])
    POSES[name][3]=elbow
    POSES[name][4]=wrist
    if "sip" in name:
        POSES[name][0]=(195,133)
for name in ("potion-ready","potion-lift"):
    POSES[name+"-empty"]=list(POSES[name])
POSES["ki-idle"]=list(POSES["idle"])
POSES["ki-coil"]=[(202,158),(181,206),(173,282),(160,177),(195,162),(234,192),(243,166),(115,320),(102,355),(236,322),(257,355)]
POSES["ki-sweep"]=list(POSES["ki-gather"])
POSES["ki-sweep"][5:7]=[(222,224),(255,251)]
POSES["ki-hurt"]=[(184,142),(188,191),(177,268),(145,202),(129,181),(223,213),(248,194),(128,310),(102,355),(231,309),(259,355)]
POSES["ki-hit-front"]=[(164,145),(180,198),(176,270),(144,198),(128,176),(213,221),(244,203),(130,310),(102,355),(235,304),(265,348)]
POSES["ki-hit-up"]=[(158,149),(179,189),(210,248),(142,203),(129,177),(205,209),(232,194),(229,282),(209,321),(273,258),(291,289)]
POSES["ki-hit-down"]=[(209,180),(197,219),(187,272),(160,247),(144,225),(239,236),(266,248),(151,318),(132,351),(230,315),(255,345)]
POSES["ki-hit-side"]=[(224,151),(206,201),(176,270),(171,197),(145,174),(232,210),(251,197),(130,310),(102,355),(235,304),(265,348)]
POSES["ki-blown"]=[(145,164),(175,201),(224,242),(149,239),(124,251),(203,174),(228,153),(222,285),(250,315),(272,270),(319,254)]

# Match the approved master's head-to-shoulder spacing after normalizing its
# 720 px canvas to this drawing's ground line. Armour crests are not anatomy.
for pose in POSES.values():
    pose[0] = (pose[0][0], pose[0][1]+15)


def draw_pose(name, study=False):
    points = POSES[name]
    head, shoulder, hip, fe, fw, ne, nw, fk, fa, nk, na = points
    image = Image.new("RGBA", (SIZE*SCALE,SIZE*SCALE))
    d = ImageDraw.Draw(image)

    def line(nodes, fill=BLACK, width=18):
        pts = [(int(x*SCALE),int(y*SCALE)) for x,y in nodes]
        d.line(pts, fill=fill, width=round(width*SCALE), joint="curve")
        r = width*SCALE/2
        for x,y in pts:
            d.ellipse((x-r,y-r,x+r,y+r),fill=fill)

    def polygon(nodes, fill):
        d.polygon([(round(x*SCALE),round(y*SCALE)) for x,y in nodes],fill=fill)

    def ellipse(center, rx, ry, fill):
        x,y = center
        d.ellipse(((x-rx)*SCALE,(y-ry)*SCALE,(x+rx)*SCALE,(y+ry)*SCALE),fill=fill)

    if study:
        line([head,shoulder,hip],"#72e2df",3)
        line([shoulder,fe,fw],"#a883eb",3)
        line([shoulder,ne,nw],"#e7b85b",3)
        line([hip,fk,fa],"#a883eb",3)
        line([hip,nk,na],"#e7b85b",3)
        for p in points:
            ellipse(p,4,4,"#eaf6ee")
        ellipse(head,23,29,"#a3d8d955")
        line([(50,367),(340,367)],"#7b8888",1)
    else:
        # Whole-body silhouette, then garment shapes and overlap edges.
        line([hip,fk,fa],BLACK,28)
        line([shoulder,fe,fw],BLACK,20)
        line([shoulder,hip],BLACK,49)
        line([hip,nk,na],BLACK,30)
        for ankle in [fa,na]:
            x,y=ankle
            polygon([(x-11,y-9),(x+11,y-8),(x+18,y+5),(x+29,y+9),(x+30,y+12),(x-17,y+12),(x-18,y+6)],BLACK)
            line([(x-9,y-7),(x+9,y-6)],BLUE,10)
        sx,sy=shoulder
        hx,hy=hip
        polygon([(sx-21,sy-12),(sx-8,sy-18),(sx+4,sy+7),(hx+5,hy-14),(hx-18,hy-5),(hx-30,hy+20),(hx-50,hy+15),(hx-25,hy-13),(sx-9,sy+24)],ORANGE)
        polygon([(sx+10,sy-17),(sx+30,sy-8),(sx+17,sy+11),(hx+7,hy-18),(hx+37,hy+12),(hx+52,hy+15),(hx+24,hy+27),(hx-5,hy+3)],ORANGE)
        line([(hx-22,hy-10),(hx+20,hy-11)],BLUE,11)
        polygon([(hx+2,hy-7),(hx+11,hy-8),(hx+8,hy+36),(hx-2,hy+29)],BLUE)
        line([shoulder,ne,nw],BLACK,22)
        for elbow,wrist in [(fe,fw),(ne,nw)]:
            wx,wy=wrist;ex,ey=elbow
            dx,dy=ex-wx,ey-wy
            length=(dx*dx+dy*dy)**.5 or 1
            cuff=(wx+dx/length*14,wy+dy/length*14)
            line([cuff,(cuff[0]+dx/length*5,cuff[1]+dy/length*5)],BLUE,23)
            ellipse(wrist,13,13,BLACK)
        line([(sx+2,sy-10),(head[0]-3,head[1]+20)],BLACK,22)
        ellipse(head,25,31,BLACK)
        x,y=head
        if name.startswith("awakened"):
            polygon([(x-26,y-8),(x-24,y-26),(x-8,y-36),(x+18,y-32),(x+31,y-13),(x+27,y+5),(x+16,y+6),(x+19,y+30),(x+9,y+27),(x+4,y-6)],"#cd9637")
            polygon([(x-22,y-7),(x-20,y-23),(x-6,y-31),(x+17,y-27),(x+25,y-15),(x+9,y-13)],"#f6ca5e")
            polygon([(x-29,y-19),(x-34,y-34),(x-26,y-46),(x-9,y-51),(x+11,y-45),(x+24,y-32),(x+11,y-31),(x-4,y-37),(x-19,y-32)],"#b4252a")
            polygon([(x-32,y-34),(x-24,y-44),(x-8,y-48),(x+12,y-40),(x-4,y-40),(x-21,y-36)],"#ef5140")
            polygon([(x+9,y-1),(x+25,y+1),(x+16,y+7)],"#fff5d5")
        else:
            # Spiky black head and one small white eye from the approved Goku master.
            polygon([(x-24,y+6),(x-48,y+4),(x-33,y-8),(x-61,y-12),(x-39,y-23),(x-48,y-34),(x-21,y-30),(x-21,y-55),(x-6,y-72),(x-8,y-42),(x+17,y-65),(x+9,y-39),(x+39,y-42),(x+25,y-22),(x+45,y-14),(x+26,y-9),(x+29,y+10),(x+15,y+25)],BLACK)
            polygon([(x+7,y-1),(x+23,y+6),(x+18,y+9)],"#f8f9ef")

    if name in {"ki-cast","ki-guide-up","ki-guide-down"}:
        wx,wy=nw
        ends={"ki-cast":[(wx+23,wy-2),(wx+20,wy+6)],"ki-guide-up":[(wx+8,wy-21),(wx+16,wy-15)],"ki-guide-down":[(wx+9,wy+22),(wx+16,wy+15)]}[name]
        for end in ends:
            line([nw,end],"#e7b85b" if study else BLACK,2 if study else 5)
    # Held objects are drawn with both palms in each complete drawing.
    weapon_color = "#93a4bb" if study else "#171b20"
    if name.startswith("sword-"):
        grip=nw
        tip=(359,174) if name=="sword-strike" else (min(375,nw[0]+75),nw[1]-31)
        gx,gy=grip;tx,ty=tip
        line([(gx-19,gy+6),(gx+8,gy-3)],"#b58229",7)
        polygon([(gx+5,gy-8),(tx-17,ty-8),(tx,ty),(tx-13,ty+6),(gx+10,gy+4)],"#f2d382" if not study else weapon_color)
        line([(gx-3,gy-14),(gx+11,gy+15)],"#a16c26",5)
    if name.startswith("crossbow"):
        if name!="crossbow-load":
            bow_name=name.removesuffix("-empty")
            def point(x,y):
                shift=.20*(x-280)+8 if bow_name=="crossbow-down" else -.30*(x-280)-6 if bow_name=="crossbow-up" else 0
                return (x,y+shift)
            line([point(254,220),point(281,194)],"#72502c",12)
            line([point(280,194),point(330,194)],"#72502c",12)
            line([point(309,167),point(317,194),point(309,224)],"#b49b6b",6)
            line([point(309,167),point(290,194),point(309,224)],"#b8d4d9",1.5)
            if not name.endswith("-empty"):
                line([point(282,191),point(334,191)],"#cce5e6",2)
        else:
            line([(222,250),(294,234)],"#72502c",13)
            line([(264,215),(276,242),(284,266)],"#b49b6b",6)
            line([(264,215),(247,247),(284,266)],"#b8d4d9",1.5)
    if name in {"dig","dig-recover"}:
        start,end=((214,253),(321,340)) if name=="dig" else ((281,184),(296,310))
        line([start,end],"#805735",7)
        ex,ey=end
        polygon([(ex-12,ey-2),(ex+11,ey-5),(ex+22,ey+16),(ex+11,ey+28),(ex-4,ey+23)],"#899aa8" if not study else weapon_color)
        line([(ex+1,ey),(ex+11,ey+17)],"#c3d0cf",2)
    if name.startswith("awakened"):
        grip = fw
        gx,gy=grip
        if name=="awakened-strike":
            start,tip=(125,228),(376,201)
        else:
            start,tip=(125,350),(231,68)
        line([start,tip],"#aa7637",5)
        tx,ty=tip
        if name=="awakened-strike":
            polygon([(tx-23,ty-6),(tx,ty),(tx-22,ty+6),(tx-16,ty)],"#e7e9da")
        else:
            polygon([(tx-6,ty+25),(tx,ty),(tx+6,ty+25),(tx,ty+19)],"#e7e9da")
        # Near forearm is behind its bronze shield. The rear palm wraps the shaft.
        if not study:
            shield=spartan_shield().resize((64*SCALE,78*SCALE),Image.Resampling.LANCZOS)
            image.alpha_composite(shield,(int((nw[0]-32)*SCALE),int((nw[1]-39)*SCALE)))
    if name.startswith("potion") and name!="potion-stow":
        import math
        potion_name=name.removesuffix("-empty")
        cx,cy,angle=(216,242,0) if potion_name=="potion-ready" else (232,200,0) if potion_name=="potion-lift" else (239,153,-2.11)
        def bottle_point(x,y):
            return (cx+x*math.cos(angle)-y*math.sin(angle),cy+x*math.sin(angle)+y*math.cos(angle))
        def bottle_polygon(nodes,fill):
            polygon([bottle_point(x,y) for x,y in nodes],fill)
        bottle_polygon([(-5,-22),(5,-22),(5,-10),(13,-4),(15,8),(10,17),(-10,17),(-15,8),(-13,-4),(-5,-10)],"#183239")
        bottle_polygon([(-3,-20),(3,-20),(3,-8),(11,-2),(12,8),(8,14),(-8,14),(-12,8),(-11,-2),(-3,-8)],"#b9e5df")
        empty=name=="potion-sip-low" or name.endswith("-empty")
        if not empty:
            bottle_polygon([(-11,-1),(11,-1),(11,8),(7,13),(-7,13),(-11,8)],"#e44866")
            bottle_polygon([(-10,-3),(10,-3),(10,7),(-10,7)],"#ff8da0")
        line([bottle_point(-8,-2),bottle_point(-8,5)],"#f2fff5",2)
        line([bottle_point(-6,-22),bottle_point(6,-22)],"#e7f6e6",3)
    return image.resize((SIZE,SIZE),Image.Resampling.LANCZOS)


def studies():
    folder=Path(tempfile.gettempdir())/"remaining-stickman-fix"/"studies"
    folder.mkdir(parents=True,exist_ok=True)
    for name in POSES:
        source=HERE/"warrior-refs"/("body-"+name+".webp")
        if not source.exists():
            source=HERE/"common-refs"/(name+".webp")
        if name.startswith("potion"):
            source=HERE/"warrior-refs/body-guard.webp"
        if name.startswith("ki-"):
            source=HERE/"tracking-reference"/({"ki-coil":"game-04.webp","ki-sweep":"game-20.webp","ki-gather":"game-00.webp","ki-cast":"game-30.webp","ki-guide-up":"game-51.webp","ki-guide-down":"game-60.webp","ki-hurt":"game-42.webp","ki-idle":"game-29.webp","ki-hit-front":"game-34.webp","ki-hit-up":"game-41.webp","ki-hit-down":"game-48.webp","ki-hit-side":"game-56.webp","ki-blown":"game-73.webp"}[name])
        pair=Image.new("RGBA",(768,384),(105,117,125,255))
        if source.exists():
            original=Image.open(source).convert("RGBA").resize((384,384))
            pair.alpha_composite(original,(0,0))
        pair.alpha_composite(draw_pose(name,True),(384,0))
        pair.save(folder/(name+".png"))
    print(folder)


def export():
    ART.mkdir(exist_ok=True)
    spartan_shield().resize((128,156),Image.Resampling.LANCZOS).save(ART/"shield.webp",lossless=True,exact=True)
    for name in POSES:
        draw_pose(name).save(ART/(name+".webp"),lossless=True,exact=True)
    (ART/"poses.json").write_text(json.dumps({
        "method":"Whole-pose direct drawing, with checked source pose studies",
        "canvas":[384,384],"anchor":[192,367],
        "style":"work/goku-v4/delivery/assets/goku_ssj_v4/body/normal-idle.png",
        "sourcePoses":"warrior-refs and common-refs, original project cels",
        "additionalSourcePoses":"ki-* uses DBFZ full frames in tracking-reference (pose intent, freely redrawn; not frame tracing)",
        "posePoints":POSES
    },ensure_ascii=False,indent=2),encoding="utf-8")


if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--studies",action="store_true")
    if parser.parse_args().studies:
        studies()
    else:
        export()
